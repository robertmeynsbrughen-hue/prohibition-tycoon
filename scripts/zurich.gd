extends Node
## Ce que la fortune suisse permet (tout se paie en francs suisses, sur le compte numéroté) : les avocats de Zurich,
## la corruption invisible, le rachat de la Banque Lombard & Cie, des parts de casinos européens (Campione, Monte-Carlo),
## des hôtels sur la Riviera, l'internat du Rosey pour l'héritier et la retraite dorée en Suisse.

const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const LAWYERS_CHF := 40000.0           # honoraires par mois de jeu (30 jours)
const SECRET := {
	"senateur": {"nom": "Un sénateur de la commission de la Justice", "chf": 30000.0, "info": "La pression policière retombe 30 % plus vite : les budgets de la police fédérale fondent mystérieusement."},
	"juge":     {"nom": "Un juge fédéral de l'Illinois", "chf": 45000.0, "info": "+10 % de chances d'acquittement à chaque procès fédéral."},
	"fbi":      {"nom": "Un directeur adjoint du FBI", "chf": 60000.0, "info": "Les preuves montent 25 % moins vite et le dossier de Kane perd un demi-point par jour."},
}
const BANK_PRICE := 900000.0
const BANK_CAPS := [0.0, 5000.0, 20000.0, 50000.0, -1.0]
const CASINOS := {
	"campione": {"nom": "Casino de Campione d'Italia (lac de Lugano)", "chf": 400000.0, "jour": 1100.0, "annee": 1946, "prestige": 15, "info": "Une enclave italienne en territoire suisse : les banquiers de Lugano y jouent le samedi soir."},
	"monaco":   {"nom": "Parts de la Société des Bains de Mer de Monte-Carlo", "chf": 1200000.0, "jour": 3100.0, "annee": 1950, "prestige": 35, "info": "Le casino le plus célèbre du monde. Un armateur grec en rachète des parts lui aussi."},
}
const HOTELS := {
	"cannes":    {"nom": "Grand hôtel sur la Croisette, à Cannes", "chf": 260000.0, "jour": 650.0, "annee": 1946, "prestige": 10},
	"nice":      {"nom": "Palace de la promenade des Anglais, à Nice", "chf": 300000.0, "jour": 720.0, "annee": 1946, "prestige": 10},
	"portofino": {"nom": "Villa-hôtel sur le port de Portofino", "chf": 180000.0, "jour": 420.0, "annee": 1948, "prestige": 12},
}
const ROSEY_CHF := 150000.0
const RETIRE_CHF := 2000000.0

var main
var emp
var lawyers_until := 0
var secret := {}                # contact -> jour jusqu'auquel il est payé
var bank := false
var bank_cap_i := 1
var casinos: Array = []
var hotels: Array = []
var rosey := false
var rosey_name := ""             # l'enfant inscrit au Rosey
var today := 0.0


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _year() -> int:
	return int(main.cal_date()[0])


func _eur():
	return main.eur


func _chf() -> float:
	return float(_eur().chf) if _eur() != null else 0.0


func _pay(v: float) -> bool:
	var e = _eur()
	if e == null or not bool(e.account) or float(e.chf) < v:
		main.show_banner("Il faut %s CHF sur le compte numéroté." % _fmt(v))
		return false
	e.chf = float(e.chf) - v
	return true


func _fmt(v: float) -> String:
	return _eur()._chf(v) if _eur() != null else str(int(v))


# ================================================================== EFFETS SUR LE RESTE DU JEU

func has_lawyers() -> bool:
	return _day() < lawyers_until


func has_secret(id: String) -> bool:
	return _day() < int(secret.get(id, 0))


func trial_bonus() -> float:
	var b := 0.0
	if has_lawyers():
		b += 0.15
	if has_secret("juge"):
		b += 0.1
	return b


func evidence_mult() -> float:
	return 0.75 if has_secret("fbi") else 1.0


func heat_decay_mult() -> float:
	return 1.3 if has_secret("senateur") else 1.0


func bank_cap() -> float:
	if not bank:
		return 0.0
	var c := float(BANK_CAPS[bank_cap_i])
	return main.dirty_cash() if c < 0.0 else c


func fee_free() -> bool:
	return bank


func prestige() -> int:
	var p := 0
	for c in casinos:
		p += int(CASINOS[c]["prestige"])
	for h in hotels:
		p += int(HOTELS[h]["prestige"])
	if bank:
		p += 20
	return p


func respect_bonus() -> float:
	return 5.0 if rosey else 0.0


# ================================================================== LA JOURNÉE

func on_day() -> String:
	today = 0.0
	_rosey_day()
	var e = _eur()
	if e == null:
		return ""
	var g := 0.0
	for c in casinos:
		g += float(CASINOS[c]["jour"]) * randf_range(0.8, 1.25)
	for h in hotels:
		var mo := int(main.cal_date()[1])
		g += float(HOTELS[h]["jour"]) * randf_range(0.85, 1.15) * (1.6 if mo in [7, 8] else 1.0)
	if bank and _day() % 30 == 0:
		g += float(e.chf) * 0.01                # la banque rapporte : un pour cent de plus par mois
	if g > 0.0:
		e.chf = float(e.chf) + g
		today = g
	if has_secret("fbi"):
		emp.evidence = maxf(0.0, float(emp.evidence) - 0.5)
	return ("Europe +%s CHF" % _fmt(g)) if g > 0.0 else ""


# ================================================================== ACTIONS

func hire_lawyers() -> void:
	if _pay(LAWYERS_CHF):
		lawyers_until = maxi(lawyers_until, _day()) + 30
		main.show_banner("Le cabinet Bär, Vischer & Associés (Zurich) assure ta défense pour 30 jours. Ses avocats new-yorkais sont déjà dans l'avion.")
		emp.refresh()


func pay_secret(id: String) -> void:
	if _pay(float(SECRET[id]["chf"])):
		secret[id] = maxi(int(secret.get(id, 0)), _day()) + 30
		main.show_banner("Un virement de Zurich vers un compte numéroté : %s est à toi pour 30 jours. Aucune trace, aucune preuve." % String(SECRET[id]["nom"]).to_lower())
		emp.refresh()


func buy_bank() -> void:
	if bank or not _pay(BANK_PRICE):
		return
	bank = true
	main.headline("LA BANQUE LOMBARD & CIE CHANGE DE MAINS", "Un groupe d'investisseurs « américains » rachète la vénérable banque privée zurichoise. Le secret bancaire, assure la direction, « reste absolu ».")
	if main.succ != null:
		main.succ.unlock("suisse")
	emp.refresh()


func set_bank_cap(i: int) -> void:
	bank_cap_i = clampi(i, 0, BANK_CAPS.size() - 1)
	emp.refresh()


func buy_casino(id: String) -> void:
	if casinos.has(id) or _year() < int(CASINOS[id]["annee"]) or not _pay(float(CASINOS[id]["chf"])):
		return
	casinos.append(id)
	main.show_banner("%s : la famille entre au capital. Les recettes tombent chaque soir sur le compte de Zurich." % CASINOS[id]["nom"])
	emp.refresh()


func buy_hotel(id: String) -> void:
	if hotels.has(id) or _year() < int(HOTELS[id]["annee"]) or not _pay(float(HOTELS[id]["chf"])):
		return
	hotels.append(id)
	main.show_banner("%s est à toi. Les starlettes du festival y auront leur suite." % HOTELS[id]["nom"])
	emp.refresh()


const ROSEY_AGE := 8
const ROSEY_OUT := 16
# rosey (vrai) = l'enfant a terminé sa scolarité au Rosey ; rosey_state suit le parcours
var rosey_state := ""           # "" · "prepaye" (payé d'avance) · "eleve" (à l'internat) · "diplome"


func _kid(nm: String) -> Dictionary:
	if main.dyn == null:
		return {}
	for k in main.dyn.kids:
		if String(k["nom"]) == nm:
			return k
	return {}


## jour du calendrier où l'enfant atteint cet âge (date de naissance exacte si connue, sinon le 1er juin)
func _birthday(k: Dictionary, age: int) -> int:
	var ne := int(k["ne"])
	var m := 6
	var dd := 1
	if k.has("ne_j"):
		var dt: Array = main.date_from_days(int(k["ne_j"]))
		m = int(dt[1])
		dd = mini(int(dt[2]), 28)
	return int(main.days_from_date(ne + age, m, dd))


## l'enfant qu'on peut inscrire : celui désigné dans le testament, sinon l'aîné ; on peut payer dès la naissance
func rosey_kid() -> Dictionary:
	var dy = main.dyn
	if dy == null:
		return {}
	var tn := String(dy.testament.get("heir", ""))
	var best: Dictionary = {}
	for k in dy.kids:
		if dy._year() - int(k["ne"]) >= ROSEY_OUT:
			continue
		if tn != "" and String(k["nom"]) == tn:
			return k
		if best.is_empty() or int(k["ne"]) < int(best["ne"]):
			best = k
	return best


func send_rosey() -> void:
	var k := rosey_kid()
	if rosey_state != "" or k.is_empty() or not _pay(ROSEY_CHF):
		return
	rosey_name = String(k["nom"])
	if int(main.cal_days) >= _birthday(k, ROSEY_AGE):
		_rosey_enter(k)
	else:
		rosey_state = "prepaye"
		var dt: Array = main.date_from_days(_birthday(k, ROSEY_AGE))
		main.show_banner("La scolarité de %s au Rosey est réglée d'avance. Une place l'attend à Rolle le jour de ses 8 ans (%02d/%02d/%d)." % [rosey_name, int(dt[2]), int(dt[1]), int(dt[0])])
	emp.refresh()


func _rosey_enter(k: Dictionary) -> void:
	rosey_state = "eleve"
	main.headline("LA PETITE %s PART POUR LA SUISSE" % String(k["nom"]).to_upper() if not bool(k["garcon"]) else "LE PETIT %s PART POUR LA SUISSE" % String(k["nom"]).to_upper(), "Pour ses 8 ans, l'enfant du patron de Joe's entre à l'Institut Le Rosey, à Rolle : le pensionnat des princes et des armateurs. Ski à Gstaad l'hiver.")
	main.show_banner("%s entre au Rosey. Retour prévu pour ses %d ans, avec des manières… et des contacts." % [k["nom"], ROSEY_OUT])


func _rosey_day() -> void:
	if rosey_state == "" or rosey_state == "diplome":
		return
	var k := _kid(rosey_name)
	if k.is_empty():
		return
	if rosey_state == "prepaye" and int(main.cal_days) >= _birthday(k, ROSEY_AGE):
		_rosey_enter(k)
	elif rosey_state == "eleve" and int(main.cal_days) >= _birthday(k, ROSEY_OUT):
		rosey_state = "diplome"
		rosey = true
		emp.heir_points = int(emp.heir_points) + 5
		main._event_dialog("Retour du Rosey", "%s rentre de Suisse à %d ans : trois langues, des manières de diplomate et un carnet d'adresses où l'on trouve des fils de rois et d'armateurs.\n\n5 points de formation d'héritier, respectabilité +5." % [k["nom"], ROSEY_OUT], [["Bienvenue à la maison", func(): pass]])


func rosey_status(nm: String) -> String:
	if nm != rosey_name:
		return ""
	match rosey_state:
		"prepaye":
			return "Rosey payé d'avance"
		"eleve":
			return "au Rosey"
		"diplome":
			return "ancien élève du Rosey" if bool(_kid(nm).get("garcon", false)) else "ancienne élève du Rosey"
	return ""


func can_retire_swiss() -> bool:
	return _eur() != null and bool(_eur().manor) and _chf() >= RETIRE_CHF and emp.trial.is_empty() and not emp.boss_in_prison()


func retire_swiss() -> void:
	if not can_retire_swiss():
		return
	main.dyn.retired = true
	var fortune := _chf()
	main.story.swiss_ending("Un matin de printemps, le Parrain a pris le train de Montreux et n'est jamais revenu. Il vit à la villa Belvédère, entre le lac et les vignes, avec %s CHF à l'abri du secret bancaire. Les fédéraux ont classé le dossier ; les familles de Chicago envoient encore des fleurs à son anniversaire.\n\nFin « suisse » : tu as gagné, et personne ne viendra te chercher." % _fmt(fortune))
	main.headline("UN RICHE AMÉRICAIN S'INSTALLE AU BORD DU LÉMAN", "L'ancien patron d'un bar de Maxwell Street coule des jours paisibles à Montreux. Il ne donne pas d'interviews.")


# ================================================================== L'ONGLET

func _row(c: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	c.add_child(r)
	return r


func _sec(c: VBoxContainer, t: String, info: String) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl(t, 18, GOLD))
	c.add_child(main._wrap(info, 12, MUTED))


func tab(c: VBoxContainer) -> void:
	var e = _eur()
	c.add_child(main._lbl("La fortune suisse", 20, GOLD))
	if e == null or not bool(e.account):
		c.add_child(main._wrap("Il faut d'abord un compte numéroté à Zurich (onglet Suisse).", 13, MUTED))
		return
	c.add_child(main._lbl("Compte numéroté : %s CHF · revenus européens d'hier : %s CHF" % [_fmt(_chf()), _fmt(today)], 15, GREEN))
	# avocats
	_sec(c, "⚖ Les avocats de Zurich", "Le cabinet Bär, Vischer & Associés dirige ta défense depuis l'étranger : +15 %% de chances d'acquittement à chaque procès fédéral, tant que les honoraires sont payés (%s CHF par mois de jeu). Le fisc américain n'en voit jamais la couleur." % _fmt(LAWYERS_CHF))
	var r1 := _row(c)
	r1.add_child(main._lbl(("✓ Engagés jusqu'au jour %d" % lawyers_until) if has_lawyers() else "Pas d'avocats suisses", 14, GREEN if has_lawyers() else CREAM))
	var b1 = main._btn(("Prolonger" if has_lawyers() else "Engager") + " 30 jours · %s CHF" % _fmt(LAWYERS_CHF), func(): hire_lawyers(), 13)
	b1.disabled = _chf() < LAWYERS_CHF
	r1.add_child(b1)
	# corruption invisible
	_sec(c, "🕶 La corruption invisible", "Des pots-de-vin versés de compte numéroté à compte numéroté : aucune enveloppe, aucun témoin, aucune preuve pour Kane. Chaque protection dure 30 jours.")
	for id in SECRET:
		var ii: String = id
		var s: Dictionary = SECRET[id]
		var r2 := _row(c)
		r2.add_child(main._fixed(main._lbl(("✓ " if has_secret(id) else "") + String(s["nom"]), 14, GREEN if has_secret(id) else CREAM), 380))
		var b2 = main._btn(("Prolonger" if has_secret(id) else "Acheter") + " · %s CHF" % _fmt(float(s["chf"])), func(): pay_secret(ii), 12)
		b2.disabled = _chf() < float(s["chf"])
		r2.add_child(b2)
		if has_secret(id):
			r2.add_child(main._lbl("jusqu'au jour %d" % int(secret[id]), 12, MUTED))
		c.add_child(main._wrap("      " + String(s["info"]), 11, MUTED))
	# banque
	_sec(c, "🏦 La Banque Lombard & Cie", "Racheter la banque : la famille devient banquière. Le blanchiment se fait par la banque, sans frais et à la hauteur que tu choisis ; les valises, virements et prêts suisses ne coûtent plus de commission ; et la banque rapporte 1 %% de plus par mois. Prestige du Parrain +20.")
	if bank:
		c.add_child(main._lbl("✓ La banque est à toi.", 14, GREEN))
		var r3 := _row(c)
		r3.add_child(main._lbl("Blanchiment par la banque chaque matin :", 13, CREAM))
		var labels := ["rien", "5 000 $", "20 000 $", "50 000 $", "tout l'argent sale"]
		for i in BANK_CAPS.size():
			var ii2: int = i
			r3.add_child(main._btn(("✓ " if bank_cap_i == i else "") + String(labels[i]), func(): set_bank_cap(ii2), 12))
	else:
		var b3 = main._btn("Racheter la banque · %s CHF" % _fmt(BANK_PRICE), func(): buy_bank(), 14)
		b3.disabled = _chf() < BANK_PRICE
		c.add_child(b3)
	# casinos
	_sec(c, "🎰 Les casinos européens", "Des parts de casinos légaux : les recettes tombent chaque soir sur le compte de Zurich, en francs suisses.")
	for cid in CASINOS:
		var cc: String = cid
		var cd: Dictionary = CASINOS[cid]
		if not casinos.has(cid) and _year() < int(cd["annee"]) and not main.menu_all():
			continue
		var r4 := _row(c)
		r4.add_child(main._fixed(main._lbl(("✓ " if casinos.has(cid) else "") + String(cd["nom"]), 14, GREEN if casinos.has(cid) else CREAM), 420))
		r4.add_child(main._fixed(main._lbl("≈ %s CHF/jour" % _fmt(float(cd["jour"])), 12, GREEN), 140))
		if not casinos.has(cid):
			if _year() < int(cd["annee"]):
				r4.add_child(main._lbl("🔒 dès %d" % int(cd["annee"]), 12, MUTED))
			else:
				var b4 = main._btn("%s CHF" % _fmt(float(cd["chf"])), func(): buy_casino(cc), 12)
				b4.disabled = _chf() < float(cd["chf"])
				r4.add_child(b4)
		c.add_child(main._wrap("      " + String(cd["info"]), 11, MUTED))
	# hôtels
	_sec(c, "🌴 Les hôtels de la Riviera", "Des palaces pour les stars et les familles d'après-guerre. Revenus en CHF (60 % de plus en juillet et août) et prestige pour le Parrain.")
	for hid in HOTELS:
		var hh: String = hid
		var hd: Dictionary = HOTELS[hid]
		if not hotels.has(hid) and _year() < int(hd["annee"]) and not main.menu_all():
			continue
		var r5 := _row(c)
		r5.add_child(main._fixed(main._lbl(("✓ " if hotels.has(hid) else "") + String(hd["nom"]), 14, GREEN if hotels.has(hid) else CREAM), 420))
		r5.add_child(main._fixed(main._lbl("≈ %s CHF/jour" % _fmt(float(hd["jour"])), 12, GREEN), 140))
		if not hotels.has(hid):
			if _year() < int(hd["annee"]):
				r5.add_child(main._lbl("🔒 dès %d" % int(hd["annee"]), 12, MUTED))
			else:
				var b5 = main._btn("%s CHF" % _fmt(float(hd["chf"])), func(): buy_hotel(hh), 12)
				b5.disabled = _chf() < float(hd["chf"])
				r5.add_child(b5)
	# Rosey
	_sec(c, "🎓 L'Institut Le Rosey", "L'enfant désigné dans le testament (sinon l'aîné) part en pension le jour de ses 8 ans dans l'internat le plus cher du monde, à Rolle (et à Gstaad l'hiver), et en revient à 16 ans avec des manières et des contacts : 5 points de formation d'héritier et +5 de respectabilité. On peut payer la scolarité d'avance, dès la naissance.")
	var rk0 := _kid(rosey_name)
	match rosey_state:
		"diplome":
			c.add_child(main._lbl("✓ %s a fait ses classes au Rosey." % (rosey_name if rosey_name != "" else "L'héritier"), 14, GREEN))
		"prepaye":
			var d1: Array = main.date_from_days(_birthday(rk0, ROSEY_AGE)) if not rk0.is_empty() else [0, 0, 0]
			c.add_child(main._lbl("✓ Payé d'avance : %s entrera au Rosey le jour de ses 8 ans (%02d/%02d/%d)." % [rosey_name, int(d1[2]), int(d1[1]), int(d1[0])], 14, GREEN))
		"eleve":
			var d2: Array = main.date_from_days(_birthday(rk0, ROSEY_OUT)) if not rk0.is_empty() else [0, 0, 0]
			c.add_child(main._lbl("🎓 %s est pensionnaire au Rosey · retour pour ses %d ans (%02d/%02d/%d)." % [rosey_name, ROSEY_OUT, int(d2[2]), int(d2[1]), int(d2[0])], 14, CREAM))
		_:
			var rk := rosey_kid()
			var b6 = main._btn(("Inscrire %s · %s CHF (payable dès la naissance)" % [rk["nom"], _fmt(ROSEY_CHF)]) if not rk.is_empty() else "L'inscrire · %s CHF" % _fmt(ROSEY_CHF), func(): send_rosey(), 14)
			b6.disabled = rk.is_empty() or _chf() < ROSEY_CHF
			if rk.is_empty():
				b6.tooltip_text = "Il faut un enfant de moins de %d ans (Famille & Commission). L'enfant désigné dans le testament passe en priorité, sinon l'aîné." % ROSEY_OUT
			c.add_child(b6)
	# retraite
	_sec(c, "🏔 La retraite dorée", "Fin de partie « suisse » : le Parrain se retire à la villa Belvédère avec sa fortune à l'abri. Il faut la villa, au moins %s CHF sur le compte, et aucun procès en cours." % _fmt(RETIRE_CHF))
	var b7 = main._btn("Partir pour Montreux et ne jamais revenir", func(): retire_swiss(), 15)
	b7.disabled = not can_retire_swiss()
	c.add_child(b7)


func save_data() -> Dictionary:
	return {"lawyers": lawyers_until, "secret": secret, "bank": bank, "bank_cap": bank_cap_i, "casinos": casinos, "hotels": hotels, "rosey": rosey, "rosey_name": rosey_name, "rosey_state": rosey_state}


func load_data(d: Dictionary) -> void:
	lawyers_until = int(d.get("lawyers", 0))
	secret = {}
	var s = d.get("secret", {})
	if typeof(s) == TYPE_DICTIONARY:
		for k in s:
			secret[String(k)] = int(s[k])
	bank = bool(d.get("bank", false))
	bank_cap_i = int(d.get("bank_cap", 1))
	casinos = []
	for c in d.get("casinos", []):
		if CASINOS.has(String(c)):
			casinos.append(String(c))
	hotels = []
	for h in d.get("hotels", []):
		if HOTELS.has(String(h)):
			hotels.append(String(h))
	rosey = bool(d.get("rosey", false))
	rosey_name = String(d.get("rosey_name", ""))
	rosey_state = String(d.get("rosey_state", "diplome" if rosey else ""))
