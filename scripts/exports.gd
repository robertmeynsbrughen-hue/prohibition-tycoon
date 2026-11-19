extends Node
## Les exportations de contrebande (menu Contrebande) : cigarettes, pénicilline et bas nylon envoyés au Mexique,
## au Canada (où le tabac est lourdement taxé) ou à Cuba. La marchandise vient d'abord des stocks (cartouches de
## l'entrepôt, hangar EU Export), sinon elle est achetée en gros au départ.

const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const GOODS := {
	"cigarettes":  {"nom": "Cigarettes (50 cartouches)", "achat": 90.0, "de": 1930.0},
	"nylon":       {"nom": "Bas nylon (100 paires)", "achat": 120.0, "de": 1940.0},
	"penicilline": {"nom": "Pénicilline (100 doses)", "achat": 300.0, "de": 1945.0},
}
const DESTS := {
	"juarez":   {"nom": "Mexique : Ciudad Juárez (par El Paso)", "jours": 4, "risque": 0.12, "prix": {"cigarettes": 250.0, "nylon": 380.0, "penicilline": 1400.0}, "info": "Des camions de « matériel agricole » passent le pont international. Les douaniers mexicains acceptent la mordida."},
	"veracruz": {"nom": "Mexique : Veracruz (par La Nouvelle-Orléans)", "jours": 5, "risque": 0.08, "prix": {"cigarettes": 230.0, "nylon": 400.0, "penicilline": 1600.0}, "ville": "nola", "info": "Un caboteur bananier fait la navette dans le golfe du Mexique."},
	"windsor":  {"nom": "Canada : Windsor (par Detroit)", "jours": 2, "risque": 0.15, "prix": {"cigarettes": 310.0, "nylon": 300.0, "penicilline": 650.0}, "ville": "detroit", "info": "Le Canada taxe lourdement le tabac : les cigarettes américaines y valent de l'or. Le chemin inverse de l'alcool."},
	"havane":   {"nom": "Cuba : La Havane", "jours": 4, "risque": 0.07, "prix": {"cigarettes": 200.0, "nylon": 340.0, "penicilline": 1100.0}, "ville": "havane", "info": "Pour les hôtels et les casinos de la capitale, par les vedettes de rhum qui repartent à vide."},
}

var main
var emp
var sel_dest := "juarez"
var sel := {}
var mordida := false
var sends: Array = []           # {dest, goods, jour, valeur, mordida}
var earned := 0.0
var cuba_runs: Array = []       # {id, jour, valeur} : vedettes cubaines payées en roubles
var cuba_cd := 0
var cuba_earned := 0.0

## après la révolution, Cuba vit sous perfusion soviétique : le rouble transférable (monnaie du bloc de l'Est) y achète tout.
## Depuis l'embargo de février 1962, cigares et rhum cubains sont de la contrebande aux États-Unis.
const CUBA_ON := 1962.1
const CUBA_GOODS := {
	"cigares": {"nom": "Cigares de La Havane (Partagás, H. Upmann)", "rub": 2000.0, "vente": 4650.0},
	"rhum":    {"nom": "Rhum cubain (Havana Club)", "rub": 1300.0, "vente": 2550.0},
	"sucre":   {"nom": "Sucre de canne (pour les alambics de Floride)", "rub": 800.0, "vente": 1425.0},
}


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _y() -> float:
	var d: Array = main.cal_date()
	return float(d[0]) + (float(d[1]) - 1.0) / 12.0


func dest_ok(d: String) -> bool:
	var v := String(DESTS[d].get("ville", ""))
	return v == "" or emp.city_open(v)


func good_ok(g: String) -> bool:
	return _y() >= float(GOODS[g]["de"])


func _from_stock(g: String) -> int:
	# lots disponibles sans rien acheter
	var n := 0
	if main.eur != null:
		n += int(main.eur.exp_stock.get(g, 0))
	if g == "cigarettes" and main.coups != null:
		n += int(main.coups.cig_stock) / 50
	return n


func cost() -> float:
	var c := 0.0
	for g in sel:
		var n := int(sel[g])
		var free := mini(n, _from_stock(g))
		c += float(GOODS[g]["achat"]) * (n - free)
	c *= float(main.era_price_mult())
	var lots := 0
	for g2 in sel:
		lots += int(sel[g2])
	c += 60.0 * lots                                # transport
	if mordida:
		c += value() * 0.08
	return c


func value() -> float:
	var v := 0.0
	var pr: Dictionary = DESTS[sel_dest]["prix"]
	for g in sel:
		v += float(pr[g]) * int(sel[g])
	return v * float(main.era_price_mult())


func adj(g: String, d: int) -> void:
	sel[g] = clampi(int(sel.get(g, 0)) + d, 0, 20)
	emp.refresh()


func set_dest(d: String) -> void:
	sel_dest = d
	emp.refresh()


func toggle_mordida() -> void:
	mordida = not mordida
	emp.refresh()


func send() -> void:
	var lots := 0
	for g in sel:
		lots += int(sel[g])
	if lots <= 0 or not dest_ok(sel_dest):
		return
	var c := cost()
	if main.dirty_cash() < c:
		main.show_banner("Il faut %s d'argent sale." % main._usd(c))
		return
	main.pay_dirty(c)
	main.book("contrebande", -c)
	# on vide d'abord les stocks : hangar EU Export, puis cartouches de l'entrepôt
	for g2 in sel:
		var need := int(sel[g2])
		if main.eur != null:
			var take: int = mini(need, int(main.eur.exp_stock.get(g2, 0)))
			if take > 0:
				main.eur.exp_stock[g2] = int(main.eur.exp_stock[g2]) - take
				need -= take
		if g2 == "cigarettes" and need > 0 and main.coups != null:
			var take2: int = mini(int(main.coups.cig_stock), need * 50)
			main.coups.cig_stock = int(main.coups.cig_stock) - take2
	if main.eur != null:
		main.eur._fill_crates()
	var goods := sel.duplicate()
	sends.append({"dest": sel_dest, "goods": goods, "jour": _day() + int(DESTS[sel_dest]["jours"]), "valeur": value(), "mordida": mordida})
	sel = {}
	main.show_banner("La cargaison part pour %s." % String(DESTS[sends[-1]["dest"]]["nom"]))
	emp._show_missions()
	emp.refresh()


func mission_lines() -> Array:
	var out: Array = []
	for s in sends:
		out.append("Export vers %s · ≈ %s · %s" % [String(DESTS[s["dest"]]["nom"]).split(" (")[0], main._usd(float(s["valeur"])), main.arrive_txt(int(s["jour"]))])
	for cr in cuba_runs:
		out.append("Vedette cubaine (%s) · arrivée en Floride le jour %d" % [String(CUBA_GOODS[cr["id"]]["nom"]).split(" (")[0], int(cr["jour"])])
	return out


func _seize(s: Dictionary) -> void:
	emp.evidence = minf(100.0, float(emp.evidence) + 2.0)
	main.show_banner("La cargaison pour %s a été saisie à la frontière." % String(DESTS[s["dest"]]["nom"]).split(" (")[0])


func _deliver(s: Dictionary) -> float:
	var g := float(s["valeur"]) * randf_range(0.85, 1.15)
	main.money += g
	main.book("contrebande", g)
	emp.dirty_income(g)
	earned += g
	return g


func on_day() -> String:
	var out: Array = []
	for s in sends.duplicate():
		if _day() >= int(s["jour"]):
			sends.erase(s)
			var d: Dictionary = DESTS[s["dest"]]
			var risk := float(d["risque"]) * (0.4 if bool(s["mordida"]) else 1.0)
			if randf() < risk:
				if main.bribes != null:
					main.bribes.customs("la frontière (%s)" % String(d["nom"]).split(" (")[0], float(s["valeur"]), _deliver.bind(s), _seize.bind(s))
				else:
					_seize(s)
				continue
			out.append("export %s" % main._usd(_deliver(s)))
	for cr in cuba_runs.duplicate():
		if _day() >= int(cr["jour"]):
			cuba_runs.erase(cr)
			var ct := _cuba_arrive(cr)
			if ct != "":
				out.append(ct)
	if not out.is_empty():
		emp._show_missions()
	return ", ".join(out)


func tab(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Exporter : cigarettes, pénicilline et nylon", 20, GOLD))
	c.add_child(main._wrap("Dans l'autre sens : ce qui manque au Mexique, au Canada ou à Cuba se vend une fortune. La marchandise est prise d'abord dans tes stocks (hangar EU Export, cartouches de l'entrepôt), sinon achetée en gros au départ. La mordida (8 %% de la valeur) divise le risque de saisie par 2,5. Déjà rapporté : %s." % main._usd(earned), 12, MUTED))
	var rd := HBoxContainer.new()
	rd.add_theme_constant_override("separation", 6)
	for d in DESTS:
		var dd: String = d
		var b = main._btn(("✓ " if sel_dest == d else "") + String(DESTS[d]["nom"]), func(): set_dest(dd), 12)
		b.disabled = not dest_ok(d)
		if not dest_ok(d):
			b.tooltip_text = "Il faut tenir la ville de départ."
		rd.add_child(b)
	c.add_child(rd)
	c.add_child(main._wrap(String(DESTS[sel_dest]["info"]) + " Délai : %d jours, risque de saisie %d %%." % [int(DESTS[sel_dest]["jours"]), int(float(DESTS[sel_dest]["risque"]) * 100)], 11, MUTED))
	for g in GOODS:
		var gg: String = g
		if not good_ok(g) and not main.menu_all():
			continue
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		r.add_child(main._fixed(main._lbl(String(GOODS[g]["nom"]), 13, CREAM if good_ok(g) else MUTED), 230))
		r.add_child(main._fixed(main._lbl("vente ≈ %s le lot · en stock : %d" % [main._usd(float(DESTS[sel_dest]["prix"][g]) * float(main.era_price_mult())), _from_stock(g)], 12, MUTED), 290))
		if good_ok(g):
			r.add_child(main._btn("−", func(): adj(gg, -1), 12))
			r.add_child(main._fixed(main._lbl(str(int(sel.get(g, 0))), 14, GOLD), 26))
			r.add_child(main._btn("+", func(): adj(gg, 1), 12))
		else:
			r.add_child(main._lbl("🔒 dès %d" % int(GOODS[g]["de"]), 12, MUTED))
		c.add_child(r)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 8)
	r2.add_child(main._btn(("✓ " if mordida else "") + "Payer la mordida", func(): toggle_mordida(), 12))
	var lots := 0
	for g3 in sel:
		lots += int(sel[g3])
	var sb = main._btn_s("Expédier · coût %s → ≈ %s" % [main._usd(cost()), main._usd(value())], func(): send(), 14)
	sb.disabled = lots <= 0 or not dest_ok(sel_dest) or main.dirty_cash() < cost()
	r2.add_child(sb)
	c.add_child(r2)
	cuba_tab(c)
	for s in sends:
		c.add_child(main._lbl("   🚚 vers %s · %s" % [String(DESTS[s["dest"]]["nom"]).split(" (")[0], main.arrive_txt(int(s["jour"]))], 12, CREAM))


func cuba_on() -> bool:
	return _y() >= CUBA_ON


func buy_cuba(id: String) -> void:
	var b = main.berlin
	if not cuba_on() or b == null or _day() < cuba_cd or float(b.rub) < float(CUBA_GOODS[id]["rub"]):
		return
	b.rub = float(b.rub) - float(CUBA_GOODS[id]["rub"])
	cuba_cd = _day() + 3
	var val := float(CUBA_GOODS[id]["vente"]) * float(main.era_price_mult())
	cuba_runs.append({"id": id, "jour": _day() + 5, "valeur": val})
	main.show_banner("Payé en roubles transférables sur les quais de La Havane : une vedette part de nuit vers les Keys de Floride.")
	emp._show_missions()
	emp.refresh()


func _cuba_arrive(r: Dictionary) -> String:
	if randf() < 0.125:
		emp.evidence = minf(100.0, float(emp.evidence) + 2.0)
		main.show_banner("Les garde-côtes ont arraisonné la vedette au large de Key West : %s jetés par-dessus bord." % String(CUBA_GOODS[r["id"]]["nom"]).split(" (")[0].to_lower())
		return ""
	var g := float(r["valeur"]) * randf_range(0.85, 1.2)
	main.money += g
	main.book("contrebande", g)
	emp.dirty_income(g)
	cuba_earned += g
	main.show_banner("%s débarqués à Miami et revendus sous le manteau : +%s." % [String(CUBA_GOODS[r["id"]]["nom"]).split(" (")[0], main._usd(g)])
	return "Cuba %s" % main._usd(g)


func cuba_tab(c: VBoxContainer) -> void:
	if not cuba_on() and not main.menu_all():
		return
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🇨🇺 La filière cubaine, payée en roubles transférables (dès 1962)", 20, GOLD))
	c.add_child(main._wrap("Depuis la révolution, Cuba vit de l'aide soviétique et l'embargo américain fait des cigares et du rhum cubains une contrebande recherchée. Le rouble transférable, la monnaie des échanges entre pays de l'Est, y achète tout : tu en obtiens à Berlin (onglet Berlin, passages après le Mur). Une vedette tous les 3 jours, 5 jours jusqu'aux Keys de Floride, les garde-côtes en arraisonnent une sur huit. Déjà rapporté : %s." % main._usd(cuba_earned), 12, MUTED))
	if not cuba_on():
		c.add_child(main._lbl("🔒 À partir de l'embargo, en février 1962.", 13, MUTED))
		return
	var b = main.berlin
	var have := float(b.rub) if b != null else 0.0
	c.add_child(main._lbl("Roubles transférables disponibles : %d ₽" % int(have), 15, GOLD))
	for id in CUBA_GOODS:
		var ii: String = id
		var gd: Dictionary = CUBA_GOODS[id]
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		r.add_child(main._fixed(main._lbl(String(gd["nom"]), 13, CREAM), 330))
		var bb = main._btn("%d ₽ → ≈ %s" % [int(gd["rub"]), main._usd(float(gd["vente"]) * float(main.era_price_mult()))], func(): buy_cuba(ii), 12)
		bb.disabled = have < float(gd["rub"]) or _day() < cuba_cd
		r.add_child(bb)
		c.add_child(r)
	if _day() < cuba_cd:
		c.add_child(main._lbl("Prochaine vedette disponible le jour %d." % cuba_cd, 12, MUTED))


func save_data() -> Dictionary:
	return {"dest": sel_dest, "mordida": mordida, "sends": sends, "earned": earned, "cuba_runs": cuba_runs, "cuba_cd": cuba_cd, "cuba_earned": cuba_earned}


func load_data(d: Dictionary) -> void:
	sel_dest = String(d.get("dest", "juarez"))
	if not DESTS.has(sel_dest):
		sel_dest = "juarez"
	mordida = bool(d.get("mordida", false))
	sends = []
	for s in d.get("sends", []):
		if typeof(s) == TYPE_DICTIONARY and DESTS.has(String(s.get("dest", ""))):
			var gd := {}
			var g0 = s.get("goods", {})
			if typeof(g0) == TYPE_DICTIONARY:
				for g in g0:
					if GOODS.has(String(g)):
						gd[String(g)] = int(g0[g])
			sends.append({"dest": String(s["dest"]), "goods": gd, "jour": int(s.get("jour", 0)), "valeur": float(s.get("valeur", 0.0)), "mordida": bool(s.get("mordida", false))})
	earned = float(d.get("earned", 0.0))
	cuba_cd = int(d.get("cuba_cd", 0))
	cuba_earned = float(d.get("cuba_earned", 0.0))
	cuba_runs = []
	for cr in d.get("cuba_runs", []):
		if typeof(cr) == TYPE_DICTIONARY and CUBA_GOODS.has(String(cr.get("id", ""))):
			cuba_runs.append({"id": String(cr["id"]), "jour": int(cr.get("jour", 0)), "valeur": float(cr.get("valeur", 0.0))})
