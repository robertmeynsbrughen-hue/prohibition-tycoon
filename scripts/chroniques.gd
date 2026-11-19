extends Node
## Les grands moments de la famille et de l'époque :
## mariages et baptêmes (les enveloppes des autres familles, la paix négociée entre deux danses, les photographes du FBI),
## diriger depuis la prison (l'avocat messager, la cellule de luxe, les ordres du parloir),
## la commission Kefauver (1950-1951) et la réunion d'Apalachin (novembre 1957).

const E := preload("res://scripts/empire_data.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const FEAST := {
	"simple":     {"nom": "Une belle fête au restaurant", "prix": 3000.0, "mult": 1.0, "photo": 4.0},
	"grandiose":  {"nom": "Une fête grandiose (orchestre, salle de bal)", "prix": 12000.0, "mult": 1.7, "photo": 6.0},
}
const ORDERS := {
	"calmer":  {"nom": "Calmer les lieutenants (ambition −15)", "prix": 1500.0},
	"geler":   {"nom": "Geler la caisse : plus personne ne se sert (15 jours)", "prix": 800.0},
	"loyaute": {"nom": "Enveloppes aux hommes (loyauté +8)", "prix": 2000.0},
	"recrue":  {"nom": "Faire embaucher un détenu libéré", "prix": 600.0},
}

var main
var emp
# fêtes
var feast_kind := "simple"
var guard_parking := false
var peace_with := ""
var feasts := 0
var feast_cd := 0
var last_feast := ""
# prison
var lawyer := false
var luxury := false
var orders: Array = []          # {id, jour}
var frozen_until := 0
var recruit_cd := 0
var prison_earned := 0.0
# Kefauver
var kef := ""                   # "" · "cite" · "temoin" · "menti" · "parjure" · "cinquieme" · "fuite"
var kef_resp := 0.0
var kef_back := false
# Apalachin
var apa := ""                   # "" · "invite" · "alle" · "consig" · "decline"
var apa_raid := false


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _y() -> float:
	var d: Array = main.cal_date()
	return float(d[0]) + (float(d[1]) - 1.0) / 12.0


func _em() -> float:
	return float(main.era_price_mult())


func _dyn():
	return main.dyn


func _pay(v: float) -> bool:
	if float(main.money) < v:
		main.show_banner("Il faut %s." % main._usd(v))
		return false
	main.pay_dirty_first(v)
	main.book("famille", -v)
	return true


func _rivals() -> Array:
	var out: Array = []
	for r in emp.rivals:
		if emp.rivals[r]["alive"] and emp.rival_known(r) and main.pol.rel.has(r):
			out.append(r)
	return out


func _opinion(r: String, v: float) -> void:
	main.pol.rel[r]["opinion"] = clampf(float(main.pol.rel[r]["opinion"]) + v, -100.0, 100.0)


func respect_bonus() -> float:
	return minf(10.0, feasts * 2.0) + kef_resp


# ================================================================== LA JOURNÉE

func on_day() -> String:
	var out: Array = []
	# prison : l'avocat, la cellule de luxe, les ordres qui arrivent au parloir
	if emp.boss_in_prison():
		var cost := (60.0 if lawyer else 0.0) + (90.0 if luxury else 0.0)
		if cost > 0.0:
			main.pay_dirty_first(cost * _em())
			main.book("famille", -cost * _em())
		if luxury:
			var g := 70.0 * _em() * randf_range(0.7, 1.3)
			main.money += g
			main.book("racket", g)
			emp.dirty_income(g)
			prison_earned += g
	for o in orders.duplicate():
		if _day() >= int(o["jour"]):
			orders.erase(o)
			_exec_order(String(o["id"]))
	# Kefauver : la citation à comparaître
	if kef == "" and _y() >= 1950.35 and not emp.boss_in_prison():
		kef = "cite"
		_kefauver()
	if kef == "fuite" and not kef_back and main.eur != null and not main.eur.on_vacation():
		kef_back = true
		emp.evidence = minf(100.0, float(emp.evidence) + 8.0)
		for r in _rivals():
			_opinion(r, 10.0)
		main.headline("LE PATRON DE JOE'S EST RENTRÉ DE SUISSE", "Cité pour outrage au Congrès, il sourit aux photographes : « J'étais souffrant. » Les autres familles admirent ; le Sénat beaucoup moins.")
	# Apalachin
	if apa == "" and _y() >= 1957.8 and not emp.boss_in_prison():
		apa = "invite"
		_apalachin()
	# naissance : un baptême à organiser
	var dy = _dyn()
	if dy != null:
		for k in dy.kids:
			if not bool(k.get("baptise", false)) and dy._year() - int(k["ne"]) <= 1 and not bool(k.get("bapt_note", false)):
				k["bapt_note"] = true
				main.show_banner("Un baptême à organiser pour %s : onglet Boss → Fêtes, prison & audiences." % k["nom"])
	return ", ".join(out)


# ================================================================== MARIAGES ET BAPTÊMES

func feast_targets() -> Array:
	# [kid, "bapteme" | "mariage"]
	var out: Array = []
	var dy = _dyn()
	if dy == null:
		return out
	for k in dy.kids:
		var age: int = dy._year() - int(k["ne"])
		if age <= 2 and not bool(k.get("baptise", false)):
			out.append([k, "bapteme"])
		elif age >= 18 and not bool(k.get("marie", false)):
			out.append([k, "mariage"])
	return out


func feast_cost() -> float:
	return float(FEAST[feast_kind]["prix"]) * _em() + (1500.0 * _em() if guard_parking else 0.0)


func set_feast(what: String, v) -> void:
	match what:
		"kind":
			feast_kind = String(v)
		"parking":
			guard_parking = not guard_parking
		"peace":
			peace_with = "" if peace_with == String(v) else String(v)
	emp.refresh()


func hold_feast(kname: String, kind: String) -> void:
	var dy = _dyn()
	if dy == null or _day() < feast_cd:
		return
	var kid: Dictionary = {}
	for k in dy.kids:
		if String(k["nom"]) == kname:
			kid = k
	if kid.is_empty() or not _pay(feast_cost()):
		return
	feast_cd = _day() + 10
	feasts += 1
	var fd: Dictionary = FEAST[feast_kind]
	var mult := float(fd["mult"])
	if kind == "bapteme":
		kid["baptise"] = true
	else:
		kid["marie"] = true
	var lines: Array = []
	var envelopes := 0.0
	var guests := 0
	for r in _rivals():
		if main.pol.at_war(r) and r != peace_with:
			continue
		guests += 1
		var env := randf_range(1500.0, 4000.0) * _em() * mult * (1.3 if kind == "mariage" else 1.0)
		envelopes += env
		_opinion(r, 5.0 * mult)
	if envelopes > 0.0:
		main.money += envelopes
		main.book("famille", envelopes)
		emp.dirty_income(envelopes)
	lines.append("%d famille(s) invitée(s) ont apporté %s en enveloppes." % [guests, main._usd(envelopes)])
	for m in emp.men:
		m["loyaute"] = minf(100.0, float(m["loyaute"]) + 3.0 * mult)
	lines.append("Tes hommes dansent avec leurs femmes : loyauté +%d." % int(3.0 * mult))
	if peace_with != "" and main.pol.rel.has(peace_with):
		var chance := 0.55 + (0.2 if feast_kind == "grandiose" else 0.0)
		if randf() < chance:
			main.pol.rel[peace_with]["etat"] = "treve"
			main.pol.rel[peace_with]["until"] = _day() + 30
			_opinion(peace_with, 15.0)
			lines.append("Entre deux danses, %s a accepté ta main tendue : trêve de 30 jours." % main.empire.boss_of(peace_with))
		else:
			lines.append("%s est venu, a mangé, et il est reparti sans rien promettre." % main.empire.boss_of(peace_with))
		peace_with = ""
	var ph := float(fd["photo"]) * (0.25 if guard_parking else 1.0)
	emp.evidence = minf(100.0, float(emp.evidence) + ph)
	lines.append(("Tes hommes ont chassé les photographes du parking : le FBI n'a presque rien (dossier +%d)." if guard_parking else "Dans une camionnette garée en face, le FBI a photographié toutes les plaques (dossier +%d).") % int(ph))
	var what := ("le baptême de %s" if kind == "bapteme" else "le mariage de %s") % kid["nom"]
	last_feast = what
	main.headline(("TOUT LE MILIEU AU BAPTÊME DU PETIT %s" if kind == "bapteme" else "LE MARIAGE DE L'ANNÉE À CHICAGO : %s") % String(kid["nom"]).to_upper(), "Les grosses voitures noires faisaient la queue devant l'église. On a reconnu des visages de New York, de Detroit et de Kansas City.")
	main._event_dialog(what.substr(0, 1).to_upper() + what.substr(1), "\n".join(lines), [["Salute !", func(): pass]])
	emp.refresh()


# ================================================================== DIRIGER DEPUIS LA PRISON

func calm_mult() -> float:
	# appelé par les lieutenants : avec l'avocat comme messager, l'ambition monte deux fois moins vite
	return 0.5 if lawyer else 1.0


func skim_mult() -> float:
	return 0.0 if _day() < frozen_until else (0.5 if lawyer else 1.0)


func order_delay() -> int:
	return (2 if lawyer else 4) - (1 if luxury else 0)


func toggle(what: String) -> void:
	match what:
		"lawyer":
			lawyer = not lawyer
		"luxury":
			luxury = not luxury
	emp.refresh()


func give_order(id: String) -> void:
	if not emp.boss_in_prison() or not _pay(float(ORDERS[id]["prix"]) * _em()):
		return
	if id == "recrue" and _day() < recruit_cd:
		return
	if not lawyer and randf() < 0.2:
		emp.evidence = minf(100.0, float(emp.evidence) + 2.0)
		main.show_banner("Le FBI a lu la lettre au parloir : l'ordre n'arrivera jamais, et le dossier s'épaissit. Un avocat, lui, est protégé par le secret professionnel.")
		emp.refresh()
		return
	orders.append({"id": id, "jour": _day() + order_delay()})
	main.show_banner("L'ordre sort du parloir. Il arrivera dans %d jour(s)." % order_delay())
	emp.refresh()


func _exec_order(id: String) -> void:
	match id:
		"calmer":
			for role in main.pol.lts:
				main.pol.lts[role]["ambition"] = maxf(0.0, float(main.pol.lts[role]["ambition"]) - 15.0)
			if main.org != null:
				main.org.sotto_amb = maxf(0.0, float(main.org.sotto_amb) - 15.0)
			main.show_banner("Ton message est lu à voix haute dans l'arrière-salle : « Le patron revient. Il n'oublie rien. » Les lieutenants se calment.")
		"geler":
			frozen_until = _day() + 15
			main.show_banner("Ordre du parloir : le comptable tient la caisse sous clé. Pendant 15 jours, personne ne se sert.")
		"loyaute":
			for m in emp.men:
				m["loyaute"] = minf(100.0, float(m["loyaute"]) + 8.0)
			main.show_banner("Chaque homme reçoit une enveloppe « de la part du patron ». Ils n'ont pas oublié qui les paie.")
		"recrue":
			recruit_cd = _day() + 15
			var m: Dictionary = emp._random_man(randi_range(5, 7))
			m["loyaute"] = randf_range(70.0, 85.0)
			emp.men.append(m)
			main.show_banner("%s, rencontré dans la cour du pénitencier, vient d'être libéré. Il se présente à Joe's de ta part." % m["nom"])
	emp.refresh()


# ================================================================== LA COMMISSION KEFAUVER

func _kefauver() -> void:
	var swiss: bool = main.eur != null and bool(main.eur.manor)
	var opts: Array = [
		["Témoigner (et mentir)", func(): _kef_answer("temoin")],
		["Invoquer le 5e amendement", func(): _kef_answer("cinquieme")]]
	if swiss:
		opts.append(["Fuir à la villa en Suisse (4 mois)", func(): _kef_answer("fuite")])
	main.headline("LE SÉNAT CONVOQUE LES PARRAINS", "La commission du sénateur Kefauver sur le crime organisé tient ses audiences à Chicago. Elles seront retransmises à la télévision dans tout le pays.")
	main._event_dialog("La commission Kefauver", "Un huissier du Sénat t'a remis une citation à comparaître. Les audiences sont filmées : trente millions d'Américains vont regarder.\n\nTémoigner et mentir : si ça passe, l'Amérique découvre un honnête homme d'affaires (respectabilité +8) ; sinon, c'est le parjure (dossier +15).\nLe 5e amendement : tu refuses de répondre à chaque question. Les familles respectent ton silence (opinion +5), le public beaucoup moins (dossier +5, pression +10)." + ("\nFuir en Suisse : quatre mois à la villa, injoignable. Au retour, l'outrage au Congrès (dossier +8), mais les familles admirent (opinion +10)." if swiss else "\n(Avec une villa en Suisse, tu pourrais aussi fuir.)"), opts)


func _kef_answer(ch: String) -> void:
	match ch:
		"temoin":
			if randf() < 0.35:
				kef = "parjure"
				emp.evidence = minf(100.0, float(emp.evidence) + 15.0)
				main.headline("PARJURE EN DIRECT À LA TÉLÉVISION", "Le patron de Joe's s'est contredit trois fois devant les caméras. Le sénateur Kefauver transmet le dossier au procureur.")
			else:
				kef = "menti"
				kef_resp = 8.0
				main.headline("« JE SUIS UN HONNÊTE HOMME D'AFFAIRES »", "Calme, souriant, le patron de Joe's a répondu à toutes les questions. Les caméras n'ont filmé que ses mains, qui ne tremblaient pas.")
		"cinquieme":
			kef = "cinquieme"
			emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
			main.heat = minf(100.0, float(main.heat) + 10.0)
			for r in _rivals():
				_opinion(r, 5.0)
			main.headline("« JE REFUSE DE RÉPONDRE »", "Le patron de Joe's a invoqué le 5e amendement à 142 reprises. Les téléspectateurs sont scandalisés ; dans le milieu, on salue un homme qui sait se taire.")
		"fuite":
			kef = "fuite"
			if main.eur != null:
				main.eur.flee(120)
			main.headline("LE PATRON DE JOE'S INTROUVABLE", "Cité à comparaître devant la commission Kefauver, il aurait pris l'avion pour Genève. Son avocat parle d'un « séjour de repos ».")
	emp.refresh()


# ================================================================== LA RÉUNION D'APALACHIN

func _apalachin() -> void:
	var chef: bool = _dyn() != null and bool(_dyn().chef)
	var opts: Array = [["Y aller", func(): _apa_answer("alle")], ["Envoyer le consigliere", func(): _apa_answer("consig")]]
	if not chef:
		opts.append(["Décliner", func(): _apa_answer("decline")])
	main._event_dialog("Un sommet à la campagne", "Toutes les familles du pays sont conviées à un grand sommet, le 14 novembre 1957, dans la propriété d'un ami à Apalachin, dans l'État de New York. On y parlera des territoires, de Cuba, et de la succession de plusieurs patrons.\n\nTon consigliere n'aime pas ça : « Cent voitures de luxe dans un village de campagne, ça se remarque. »\n\nY aller : si tout se passe bien, les familles t'en sauront gré (opinion +10). Si la police s'en mêle…\nEnvoyer le consigliere : moins de risques, moins d'égards.\nDécliner : les autres se demanderont ce que tu savais." + ("\n\nPrésident de la Commission, tu ne peux pas te dérober." if chef else ""), opts)


func _apa_answer(ch: String) -> void:
	apa = ch
	apa_raid = randf() < 0.7
	var rv := _rivals()
	if apa_raid:
		main.headline("DESCENTE DE POLICE CHEZ LES PARRAINS", "Un sergent de la police d'État a remarqué des dizaines de limousines à Apalachin. Barrages sur les routes : soixante hommes d'affaires « venus voir un ami malade » sont fichés. Certains ont fui à travers bois en costume.")
	match ch:
		"alle":
			if apa_raid:
				emp.evidence = minf(100.0, float(emp.evidence) + 12.0)
				main.heat = minf(100.0, float(main.heat) + 15.0)
				main._event_dialog("Apalachin", "Les barrages de police t'ont attrapé sur la route, comme tous les autres. Ton nom est dans tous les journaux : le FBI ne peut plus dire que la Mafia n'existe pas.\n\nDossier +12, pression +15. Au moins, personne ne doute de ta loyauté.", [["Sale journée", func(): pass]])
			else:
				for r in rv:
					_opinion(r, 10.0)
				main._event_dialog("Apalachin", "Le sommet s'est déroulé sans incident. Les territoires sont redessinés, et ta voix a compté. Opinion de toutes les familles +10.", [["Bien", func(): pass]])
		"consig":
			if apa_raid:
				emp.evidence = minf(100.0, float(emp.evidence) + 4.0)
				main._event_dialog("Apalachin", "Ton consigliere a été arrêté au barrage avec les autres. Il n'a rien dit, mais son nom te relie au sommet. Dossier +4.", [["Il tiendra", func(): pass]])
			else:
				for r in rv:
					_opinion(r, 3.0)
				main._event_dialog("Apalachin", "Le sommet s'est bien passé. Ton consigliere rapporte que certains ont remarqué ton absence. Opinion +3.", [["Bien", func(): pass]])
		_:
			for r in rv:
				_opinion(r, -5.0 if apa_raid else -10.0)
			main._event_dialog("Apalachin", ("Tu n'y étais pas, et tu as évité la rafle. Mais dans le milieu, on murmure : « Il savait. » Opinion −5." if apa_raid else "Le sommet s'est tenu sans toi. Les autres familles se sont partagé les sujets du jour et se demandent ce que tu caches. Opinion −10."), [["Tant pis", func(): pass]])
	emp.refresh()


# ================================================================== MISSIONS EN COURS

func mission_lines() -> Array:
	var out: Array = []
	for o in orders:
		out.append("Ordre du parloir : %s · arrive le jour %d" % [String(ORDERS[o["id"]]["nom"]).split(" (")[0], int(o["jour"])])
	return out


# ================================================================== L'ONGLET

func _row(c: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	c.add_child(r)
	return r


func _sec(c: VBoxContainer, title: String, info: String) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl(title, 17, GOLD))
	c.add_child(main._wrap(info, 12, MUTED))


func tab(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🎉 Fêtes, prison & audiences", 20, GOLD))
	# fêtes
	_sec(c, "💒 Mariages et baptêmes", "Toutes les familles en paix avec toi viennent avec une enveloppe et repartent avec une meilleure opinion de toi. C'est l'occasion d'inviter un ennemi pour négocier une trêve entre deux danses. Mais le FBI photographie les plaques des voitures, sauf si tes hommes gardent le parking. Fêtes déjà données : %d (respectabilité +%d)." % [feasts, int(minf(10.0, feasts * 2.0))])
	var tg := feast_targets()
	if _dyn() == null or not _dyn().married():
		c.add_child(main._lbl("Il faut d'abord fonder une famille (onglet Famille & Commission).", 12, MUTED))
	elif tg.is_empty():
		c.add_child(main._lbl("Aucun baptême ni mariage à organiser pour l'instant (un baptême jusqu'à 2 ans, un mariage dès 18 ans).", 12, MUTED))
	else:
		var rk := _row(c)
		for k in FEAST:
			var kk: String = k
			rk.add_child(main._btn(("✓ " if feast_kind == k else "") + "%s · %s" % [FEAST[k]["nom"], main._usd(float(FEAST[k]["prix"]) * _em())], func(): set_feast("kind", kk), 12))
		c.add_child(main._btn(("✓ " if guard_parking else "") + "Faire garder le parking contre les photographes · %s" % main._usd(1500.0 * _em()), func(): set_feast("parking", ""), 12))
		var enemies: Array = []
		for r in _rivals():
			if main.pol.at_war(r) or float(main.pol.rel[r]["opinion"]) < 0.0:
				enemies.append(r)
		if not enemies.is_empty():
			var re := _row(c)
			re.add_child(main._lbl("Inviter pour négocier :", 13, CREAM))
			for r2 in enemies:
				var rr: String = r2
				re.add_child(main._btn(("✓ " if peace_with == r2 else "") + String(E.RIVALS[r2]["nom"]), func(): set_feast("peace", rr), 12))
		for t in tg:
			var kd: Dictionary = t[0]
			var kn: String = kd["nom"]
			var kind: String = t[1]
			var b = main._btn_m(("Baptiser %s" if kind == "bapteme" else "Marier %s") % kn + " · %s" % main._usd(feast_cost()), func(): hold_feast(kn, kind), 13)
			b.disabled = float(main.money) < feast_cost() or _day() < feast_cd
			c.add_child(b)
	# prison
	_sec(c, "⛓ Diriger depuis la prison", "Quand le boss est au pénitencier, ses ordres passent par le parloir. Les lettres de la famille sont lues par le FBI (un ordre sur cinq est intercepté) ; un avocat, protégé par le secret professionnel, fait passer les ordres plus vite et calme les lieutenants (ambition et vols divisés par deux). Une cellule de luxe, avec les gardiens payés, raccourcit les délais et fait tourner un petit racket au pénitencier (déjà rapporté : %s)." % main._usd(prison_earned))
	var ro := _row(c)
	ro.add_child(main._btn(("✓ " if lawyer else "") + "Avocat messager · %s/jour" % main._usd(60.0 * _em()), func(): toggle("lawyer"), 12))
	ro.add_child(main._btn(("✓ " if luxury else "") + "Cellule de luxe · %s/jour" % main._usd(90.0 * _em()), func(): toggle("luxury"), 12))
	if emp.boss_in_prison():
		c.add_child(main._lbl("Le boss est au pénitencier : ordres livrés en %d jour(s)%s." % [order_delay(), " · caisse gelée jusqu'au jour %d" % frozen_until if _day() < frozen_until else ""], 13, CREAM))
		for id in ORDERS:
			var oi: String = id
			var bo = main._btn_m("%s · %s" % [ORDERS[id]["nom"], main._usd(float(ORDERS[id]["prix"]) * _em())], func(): give_order(oi), 12)
			bo.disabled = float(main.money) < float(ORDERS[id]["prix"]) * _em() or (id == "recrue" and _day() < recruit_cd)
			c.add_child(bo)
	else:
		c.add_child(main._lbl("Le boss est libre. Ces réglages s'appliqueront s'il tombe (ils ne coûtent rien tant qu'il est dehors).", 12, MUTED))
	# Kefauver
	_sec(c, "📺 La commission Kefauver (1950-1951)", "Le Sénat enquête sur le crime organisé, et les audiences sont télévisées. Le moment venu, une citation à comparaître t'obligera à choisir : témoigner, te taire, ou fuir en Suisse si tu as la villa.")
	var kt := {"": "pas encore convoqué", "cite": "citation reçue", "menti": "tu as témoigné et tout le monde t'a cru (respectabilité +8)", "parjure": "parjure (dossier +15)", "cinquieme": "tu as invoqué le 5e amendement", "fuite": "tu as fui en Suisse" + (" (rentré)" if kef_back else "")}
	c.add_child(main._lbl(String(kt.get(kef, "")), 13, CREAM if kef != "" else MUTED))
	# Apalachin
	_sec(c, "🏡 La réunion d'Apalachin (novembre 1957)", "Un grand sommet de toutes les familles, dans une propriété de la campagne new-yorkaise.")
	var at := {"": "pas encore d'invitation", "invite": "invitation reçue", "alle": "tu y étais", "consig": "tu as envoyé ton consigliere", "decline": "tu as décliné"}
	c.add_child(main._lbl(String(at.get(apa, "")) + (" · la police a fait une descente" if apa in ["alle", "consig", "decline"] and apa_raid else ""), 13, CREAM if apa != "" else MUTED))


func save_data() -> Dictionary:
	return {"feast_kind": feast_kind, "guard_parking": guard_parking, "feasts": feasts, "feast_cd": feast_cd, "lawyer": lawyer, "luxury": luxury,
		"orders": orders, "frozen_until": frozen_until, "recruit_cd": recruit_cd, "prison_earned": prison_earned,
		"kef": kef, "kef_resp": kef_resp, "kef_back": kef_back, "apa": apa, "apa_raid": apa_raid}


func load_data(d: Dictionary) -> void:
	feast_kind = String(d.get("feast_kind", "simple"))
	if not FEAST.has(feast_kind):
		feast_kind = "simple"
	guard_parking = bool(d.get("guard_parking", false))
	feasts = int(d.get("feasts", 0))
	feast_cd = int(d.get("feast_cd", 0))
	lawyer = bool(d.get("lawyer", false))
	luxury = bool(d.get("luxury", false))
	frozen_until = int(d.get("frozen_until", 0))
	recruit_cd = int(d.get("recruit_cd", 0))
	prison_earned = float(d.get("prison_earned", 0.0))
	kef = String(d.get("kef", ""))
	kef_resp = float(d.get("kef_resp", 0.0))
	kef_back = bool(d.get("kef_back", false))
	apa = String(d.get("apa", ""))
	apa_raid = bool(d.get("apa_raid", false))
	orders = []
	for o in d.get("orders", []):
		if typeof(o) == TYPE_DICTIONARY and ORDERS.has(String(o.get("id", ""))):
			orders.append({"id": String(o["id"]), "jour": int(o.get("jour", 0))})
