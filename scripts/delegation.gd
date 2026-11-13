extends Node
## La délégation : des hommes de confiance prennent en charge les routines, contre un salaire quotidien.
## Le comptable envoie l'excédent d'argent en Suisse, le consigliere signe les contrats de la marque,
## l'expéditeur renvoie un colis vers l'Europe quand le hangar est plein, le chef d'atelier écoule les voitures maquillées.

const D := preload("res://scripts/data.gd")
const EUR := preload("res://scripts/europe.gd")
const RG := preload("res://scripts/recel_garage.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const GREEN := Color(0.55, 0.9, 0.5)
const RED := Color(1.0, 0.45, 0.35)

const JOBS := {
	"comptable":  {"nom": "Le comptable : l'excédent part en Suisse", "salaire": 40.0},
	"consig":     {"nom": "Le consigliere : contrats de la marque", "salaire": 60.0},
	"expediteur": {"nom": "L'expéditeur : colis automatique vers l'Europe", "salaire": 30.0},
	"atelier":    {"nom": "Le chef d'atelier : voitures maquillées", "salaire": 50.0},
}
const DIRTY_STEPS := [20000.0, 50000.0, 100000.0, 250000.0]
const PARRAIN_STEPS := [25000.0, 50000.0, 100000.0, 250000.0]
const HANGAR_STEPS := [10, 20, 40, 60]

var main
var emp
var on := {}                        # tâche -> actif
var dirty_keep := 50000.0           # le comptable garde cette somme en liquide sale, et envoie le reste
var parrain_keep := 50000.0         # idem sur le compte du Parrain (virement)
var swiss_parrain := true
var swiss_dirty := true
var hangar_min := 20                # l'expéditeur part quand le hangar contient au moins ce nombre de lots
var dest := "naples"
var atelier_mode := "gary"
var atelier_take := true          # le chef d'atelier récupère aussi les voitures volées par tes hommes          # "gary" : vente locale · "europe" : traversées de 4 voitures
var log_lines: Array = []           # dernières actions


func setup(m, e) -> void:
	main = m
	emp = e


func _era() -> float:
	return float(main.era_price_mult())


func wage(id: String) -> float:
	return float(JOBS[id]["salaire"]) * _era()


func available(id: String) -> String:
	# "" si la tâche peut être confiée, sinon la raison
	match id:
		"comptable":
			if main.eur == null or not bool(main.eur.account):
				return "Il faut un compte en Suisse (Outre-mer → Suisse)."
		"consig":
			if main.brand == null or not main.brand.active():
				return "Il faut une marque d'alcool (L'empire légal → Marque)."
			if not main.pol.lts.has("consigliere"):
				return "Il faut un consigliere (La famille → Organigramme & lieutenants)."
		"expediteur":
			if main.eur == null or not bool(main.eur.exp_wh):
				return "Il faut le hangar EU Export (Outre-mer → Commerce transatlantique)."
		"atelier":
			if main.rg == null or int(main.rg.level) == 0:
				return "Il faut le garage Kowalski (Les affaires → Voitures)."
	return ""


func auto_take() -> bool:
	return bool(on.get("atelier", false)) and atelier_take and available("atelier") == ""


func toggle(id: String) -> void:
	on[id] = not bool(on.get(id, false))
	emp.refresh()


func set_opt(what: String, v) -> void:
	match what:
		"dirty":
			dirty_keep = float(v)
		"parrain":
			parrain_keep = float(v)
		"sw_dirty":
			swiss_dirty = not swiss_dirty
		"sw_parrain":
			swiss_parrain = not swiss_parrain
		"hangar":
			hangar_min = int(v)
		"dest":
			dest = String(v)
		"atelier":
			atelier_mode = String(v)
		"take":
			atelier_take = not atelier_take
	emp.refresh()


func _note(t: String) -> void:
	log_lines.push_front("Jour %d · %s" % [int(main.day), t])
	while log_lines.size() > 8:
		log_lines.pop_back()


# ================================================================== LA JOURNÉE

func on_day() -> String:
	var out: Array = []
	var wages := 0.0
	for id in JOBS:
		if bool(on.get(id, false)) and available(id) == "":
			wages += wage(id)
			var t := ""
			match id:
				"comptable":
					t = _comptable()
				"consig":
					t = _consigliere()
				"expediteur":
					t = _expediteur()
				"atelier":
					t = _atelier()
			if t != "":
				out.append(t)
				_note(t)
	if wages > 0.0:
		main.pay_dirty_first(wages)
		main.book("personnel", -wages)
	return ", ".join(out)


func _comptable() -> String:
	var e = main.eur
	var parts: Array = []
	var before := float(e.chf)
	if swiss_dirty:
		var extra: float = float(main.dirty_cash()) - dirty_keep
		if extra >= 1000.0:
			e.deposit(snappedf(extra, 100.0))
	if swiss_parrain:
		var extra2: float = float(emp.parrain) - parrain_keep
		if extra2 >= 1000.0:
			e.from_parrain(snappedf(extra2, 100.0))
	var got := float(e.chf) - before
	if got > 0.0:
		parts.append("le comptable envoie %s CHF à Zurich" % e._chf(got))
	return ", ".join(parts)


func _consigliere() -> String:
	var b = main.brand
	var signed: Array = []
	var cap: int = 2 + int(b.label_lvl)
	while b.contracts.size() < cap and not b.offers.is_empty():
		# la meilleure offre que la production peut tenir (au moins la moitié du volume en stock)
		var best := -1
		var best_v := 0.0
		for i in b.offers.size():
			var o: Dictionary = b.offers[i]
			var sp: String = o["sp"]
			var stock: int = int(main.wh_bottles.get(sp, 0)) + int(main.verres.get(sp, 0)) / 10
			var need := int(o["qte"]) * int(o["jours"])
			var v := float(o["prix"]) * need
			if stock >= need / 2 and v > best_v:
				best = i
				best_v = v
		if best < 0:
			break
		var who := String(b.offers[best]["client"])
		b.accept(best)
		signed.append(who)
	if signed.is_empty():
		return ""
	return "le consigliere signe avec %s" % ", ".join(signed)


func _expediteur() -> String:
	var e = main.eur
	if int(e.exp_total()) < hangar_min or not e.parcels.is_empty() or not e.dest_open(dest):
		return ""
	var routes: Array = e.routes()
	if routes.is_empty():
		return ""
	var cargo: bool = e._route() == "cargo"
	var goods := {}
	for g in e.exp_stock:
		var n: int = mini(int(e.exp_stock[g]), 10)
		if n <= 0 or not e.good_open(g):
			continue
		if bool(EUR.GOODS[g].get("cargo", false)) and not cargo:
			continue
		goods[g] = n
	if goods.is_empty():
		return ""
	var keep := [e.sel_dest, e.sel_goods, e.sel_bribe, e.sel_mode]
	e.sel_dest = dest
	e.sel_goods = goods
	e.sel_bribe = 1
	e.sel_mode = "chf" if bool(e.account) else "usd"
	var n_before: int = e.parcels.size()
	e.send()
	var sent: bool = e.parcels.size() > n_before
	e.sel_dest = keep[0]
	e.sel_goods = {} if sent else keep[1]
	e.sel_bribe = keep[2]
	e.sel_mode = keep[3]
	if not sent:
		return ""
	var lots := 0
	for g2 in goods:
		lots += int(goods[g2])
	return "l'expéditeur envoie %d lots vers %s" % [lots, String(EUR.DESTS[dest]["nom"]).split(" (")[0]]


func _atelier() -> String:
	var r = main.rg
	var took := 0
	if atelier_take and main.coups != null:
		while not main.coups.stolen.is_empty() and r.can_take():
			var o: Dictionary = main.coups.stolen[0]
			main.coups.stolen.remove_at(0)
			r.take(o)
			took += 1
	if r.ready_cars.is_empty():
		return ("le chef d'atelier récupère %d voiture(s) volée(s)" % took) if took > 0 else ""
	if atelier_mode == "europe" and r.concession():
		if r.ready_cars.size() < RG.SHIP_MAX:
			return ""
		r.sel.clear()
		for i in RG.SHIP_MAX:
			r.sel.append(i)
		r.ship()
		return "le chef d'atelier embarque %d voitures pour l'Europe" % RG.SHIP_MAX
	var n: int = r.ready_cars.size()
	for k in n:
		r.sell_local(0)
	return "le chef d'atelier écoule %d voiture(s) à Gary" % n


# ================================================================== L'ONGLET

func _row(c: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	c.add_child(r)
	return r


func _choice(r: HBoxContainer, label: String, current, values: Array, fmt: Callable, what: String) -> void:
	r.add_child(main._lbl(label, 13, CREAM))
	for v in values:
		var vv = v
		r.add_child(main._btn(("✓ " if v == current else "") + String(fmt.call(v)), func(): set_opt(what, vv), 12))


func tab(c: VBoxContainer) -> void:
	c.add_child(main._lbl("Délégation", 22, GOLD))
	c.add_child(main._wrap("Des hommes de confiance s'occupent des routines chaque matin, contre un salaire quotidien payé en argent sale. Chacun s'active seulement si l'affaire qu'il gère existe.", 12, MUTED))
	for id in JOBS:
		var jid: String = id
		c.add_child(HSeparator.new())
		var head := _row(c)
		var act: bool = bool(on.get(id, false))
		var why := available(id)
		var b = main._btn(("● ACTIF" if act else "○ inactif"), func(): toggle(jid), 13)
		head.add_child(b)
		head.add_child(main._lbl(String(JOBS[id]["nom"]), 16, GOLD if act else CREAM))
		head.add_child(main._lbl("· %s/jour" % main._usd(wage(id)), 12, MUTED))
		if why != "":
			c.add_child(main._lbl("⚠ " + why, 12, RED if act else MUTED))
		match id:
			"comptable":
				c.add_child(main._wrap("Chaque matin, ce qui dépasse le seuil part à Zurich : l'argent sale par valise (6 % de commission, sauf avec la banque Lombard ou le Clipper), le compte du Parrain par virement (3 %).", 12, MUTED))
				var r1 := _row(c)
				r1.add_child(main._btn(("✓ " if swiss_dirty else "") + "Argent sale", func(): set_opt("sw_dirty", 0), 12))
				_choice(r1, "  garder", dirty_keep, DIRTY_STEPS, func(v): return main._usd(float(v)), "dirty")
				var r2 := _row(c)
				r2.add_child(main._btn(("✓ " if swiss_parrain else "") + "Compte du Parrain", func(): set_opt("sw_parrain", 0), 12))
				_choice(r2, "  garder", parrain_keep, PARRAIN_STEPS, func(v): return main._usd(float(v)), "parrain")
			"consig":
				c.add_child(main._wrap("Il signe la meilleure offre de contrat dès qu'une place se libère, à condition que tes stocks tiennent au moins la moitié des livraisons.", 12, MUTED))
			"expediteur":
				c.add_child(main._wrap("Quand le hangar EU Export atteint le seuil et qu'aucun colis n'est en route, il envoie jusqu'à 10 lots de chaque marchandise, avec une liasse pour la police militaire, payés sur le compte suisse.", 12, MUTED))
				var r3 := _row(c)
				_choice(r3, "Partir à", hangar_min, HANGAR_STEPS, func(v): return "%d lots" % int(v), "hangar")
				var r4 := _row(c)
				_choice(r4, "Vers", dest, EUR.DESTS.keys(), func(v): return String(EUR.DESTS[v]["nom"]).split(" (")[0], "dest")
			"atelier":
				c.add_child(main._wrap("Les voitures repeintes ne restent pas au garage : il les vend à Gary dès qu'elles sont prêtes, ou, avec la concession, les embarque pour l'Europe par quatre.", 12, MUTED))
				var r5 := _row(c)
				_choice(r5, "Mode", atelier_mode, ["gary", "europe"], func(v): return "Vendre à Gary" if v == "gary" else "Exporter par 4 (concession)", "atelier")
				var r6 := _row(c)
				r6.add_child(main._btn(("✓ " if atelier_take else "") + "Récupérer aussi les voitures volées par tes hommes (Les affaires → Coups)", func(): set_opt("take", 0), 12))
	if not log_lines.is_empty():
		c.add_child(HSeparator.new())
		c.add_child(main._lbl("Derniers comptes rendus", 16, GOLD))
		for l in log_lines:
			c.add_child(main._lbl("· " + String(l), 12, CREAM))


func save_data() -> Dictionary:
	return {"on": on, "dirty_keep": dirty_keep, "parrain_keep": parrain_keep, "sw_dirty": swiss_dirty, "sw_parrain": swiss_parrain,
		"hangar_min": hangar_min, "dest": dest, "atelier": atelier_mode, "take": atelier_take, "log": log_lines}


func load_data(d: Dictionary) -> void:
	on = {}
	var o0 = d.get("on", {})
	if typeof(o0) == TYPE_DICTIONARY:
		for k in o0:
			if JOBS.has(String(k)):
				on[String(k)] = bool(o0[k])
	dirty_keep = float(d.get("dirty_keep", 50000.0))
	parrain_keep = float(d.get("parrain_keep", 50000.0))
	swiss_dirty = bool(d.get("sw_dirty", true))
	swiss_parrain = bool(d.get("sw_parrain", true))
	hangar_min = int(d.get("hangar_min", 20))
	dest = String(d.get("dest", "naples"))
	if not EUR.DESTS.has(dest):
		dest = "naples"
	atelier_mode = String(d.get("atelier", "gary"))
	atelier_take = bool(d.get("take", true))
	log_lines = []
	for l in d.get("log", []):
		log_lines.append(String(l))
