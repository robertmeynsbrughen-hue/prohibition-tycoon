extends Node
## La présidence de la Commission (en test) : la dîme des familles membres, les arbitrages, les feux verts à vendre,
## les contrats votés par la Commission et les règles mises au vote. Actif seulement quand le boss préside.

const E := preload("res://scripts/empire_data.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const RATES := {"legere": [0.5, 0.0, "légère"], "normale": [1.0, -2.0, "normale"], "lourde": [1.7, -6.0, "lourde"]}
const RULES := {
	"drogue":  {"nom": "Pas de drogue", "info": "Aucune famille ne touche à la drogue. Respectabilité +3. Si ta propre filière marseillaise tourne, il faudra choisir."},
	"vegas":   {"nom": "Las Vegas, ville ouverte", "info": "Pas de guerre sur le Strip : aucune famille n'attaque plus tes quartiers de Las Vegas.", "ville": "vegas"},
	"cuba":    {"nom": "Les casinos de La Havane", "info": "Les familles se partagent les casinos de La Havane : ta part, environ 380 $ sales par jour, jusqu'à la révolution de 1959.", "ville": "havane"},
	"flics":   {"nom": "On ne touche ni aux flics ni aux journalistes", "info": "Moins de bruit pour tout le monde : la pression policière baisse d'un point de plus chaque jour."},
}

var main
var emp
var rate := "normale"
var next_tithe := 0
var last_tithe := 0.0
var arb_cd := 0
var gl_cd := 0
var contract_cd := 0
var rules: Array = []
var rule_cd := 0
var stats := {"dime": 0.0, "arbitrages": 0, "feux": 0, "contrats": 0}


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _era() -> float:
	return float(main.era_price_mult())


func active() -> bool:
	return main.dyn != null and bool(main.dyn.chef) and String(main.dyn.commission) == "membre"


func members() -> Array:
	return main.dyn.members() if main.dyn != null else []


func rule(id: String) -> bool:
	return rules.has(id)


func protects(k: String) -> bool:
	# appelé avant chaque attaque d'une famille contre un de tes quartiers
	return rule("vegas") and active() and String(E.DISTRICTS[k].get("ville", "")) == "vegas"


func respect_bonus() -> float:
	return 3.0 if rule("drogue") and active() else 0.0


func _op(r: String, d: float) -> void:
	main.pol.rel[r]["opinion"] = clampf(float(main.pol.rel[r]["opinion"]) + d, -100.0, 100.0)


func _nm(r: String) -> String:
	return String(E.RIVALS[r]["nom"])


func _gain(v: float, cat := "commission") -> void:
	main.money += v
	main.book(cat, v)
	emp.dirty_income(v)


# ================================================================== LA JOURNÉE

func on_day() -> String:
	if not active():
		return ""
	var out: Array = []
	if next_tithe == 0:
		next_tithe = _day() + 10
	# 1) la dîme
	if _day() >= next_tithe:
		next_tithe = _day() + 10
		var tot := 0.0
		for r in members():
			var n_k: int = emp._rival_districts(r).size()
			var v := (float(emp.rivals[r]["men"]) * 12.0 + n_k * 25.0) * _era() * float(RATES[rate][0])
			tot += v
			_op(r, float(RATES[rate][1]))
		if tot > 0.0:
			_gain(tot)
			last_tithe = tot
			stats["dime"] = float(stats["dime"]) + tot
			out.append("dîme de la Commission %s" % main._usd(tot))
	# 5) les règles
	if rule("cuba") and int(main.cal_date()[0]) < 1959:
		_gain(380.0 * _era())
	elif rule("cuba"):
		rules.erase("cuba")
		main.headline("CASTRO ENTRE À LA HAVANE", "Les révolutionnaires ferment les casinos et chassent les « gangsters yankees ». Les familles américaines ont tout perdu à Cuba.")
	if rule("flics"):
		main.heat = maxf(0.0, float(main.heat) - 1.0)
	if main.ui["dialog"].visible:
		return ", ".join(out)
	# 2) les arbitrages
	if _day() >= arb_cd and members().size() >= 2 and randf() < 0.3:
		arb_cd = _day() + 6
		_arbitration()
	# 3) les feux verts à vendre
	elif _day() >= gl_cd and members().size() >= 2 and randf() < 0.25:
		gl_cd = _day() + 5
		_green_request()
	return ", ".join(out)


# ================================================================== 2) LES ARBITRAGES

func _pair() -> Array:
	var ms: Array = members()
	ms.shuffle()
	# de préférence deux familles de la même ville
	for a in ms:
		for b in ms:
			if a != b and emp.rival_city(a) == emp.rival_city(b):
				return [a, b]
	return [ms[0], ms[1]]


func _arbitration() -> void:
	var p := _pair()
	var a: String = p[0]
	var b: String = p[1]
	var kind := randi() % 3
	var disputed := ""
	var txt := ""
	match kind:
		0:
			var ks: Array = emp._rival_districts(b)
			if ks.is_empty():
				kind = 1
			else:
				disputed = ks[randi() % ks.size()]
				txt = "%s réclame le quartier de %s, tenu par %s : « Mon père y avait ses tables de jeu avant la guerre. »" % [_nm(a), E.DISTRICTS[disputed]["nom"], _nm(b)]
	if kind == 1:
		txt = "%s accuse %s de ne pas avoir payé une cargaison de whisky : 30 000 $ de dette, selon lui. L'autre jure qu'elle était coupée à l'eau." % [_nm(a), _nm(b)]
	elif kind == 2:
		txt = "Un neveu de %s a été abattu dans un restaurant. Tout le monde accuse %s. Le sang appelle le sang." % [_nm(a), _nm(b)]
	var fee := snappedf(randf_range(1500.0, 4000.0) * _era(), 50.0)
	main._event_dialog("Arbitrage de la Commission (en test)", txt + "\n\nLes deux familles attendent ton jugement. Celle qui gagne te remerciera (%s). Celle qui perd s'en souviendra… et si elle est plus forte, elle pourrait déclencher une guerre." % main._usd(fee), [
		["Donner raison à %s" % _nm(a), func(): _rule_for(a, b, disputed, fee)],
		["Donner raison à %s" % _nm(b), func(): _rule_for(b, a, "", fee)],
		["Couper la poire en deux (pas d'argent, respect)", func(): _split(a, b)]])


func _rule_for(win: String, lose: String, k: String, fee: float) -> void:
	stats["arbitrages"] = int(stats["arbitrages"]) + 1
	_gain(fee)
	_op(win, 12.0)
	_op(lose, -15.0)
	if k != "" and emp.districts.has(k) and String(emp.districts[k]["owner"]) == lose:
		emp.districts[k]["owner"] = win
	var txt := "%s gagne l'arbitrage et te remercie (%s)." % [_nm(win), main._usd(fee)]
	if float(emp.rivals[lose]["men"]) > float(emp.rivals[win]["men"]) * 1.2 and randf() < 0.45:
		txt += " Mais %s refuse le verdict : la guerre éclate entre les deux familles." % _nm(lose)
		for i in 3:
			emp._rival_vs_rival(lose, win)
			emp._rival_vs_rival(win, lose)
		main.heat = minf(100.0, float(main.heat) + 6.0)
	main.show_banner(txt)
	emp.refresh()


func _split(a: String, b: String) -> void:
	stats["arbitrages"] = int(stats["arbitrages"]) + 1
	_op(a, 3.0)
	_op(b, 3.0)
	if main.qrt != null:
		main.qrt.charity = minf(30.0, float(main.qrt.charity) + 2.0)
	main.show_banner("Tu coupes la poire en deux. Personne n'est content, mais tout le monde respecte la décision.")


# ================================================================== 3) LES FEUX VERTS À VENDRE

func _green_request() -> void:
	var p := _pair()
	var a: String = p[0]
	var x: String = p[1]
	var price := snappedf(randf_range(800.0, 3000.0) * _era() * (1.0 + float(emp.rivals[a]["men"]) / 20.0), 50.0)
	main._event_dialog("Une famille demande le feu vert (en test)", "%s veut régler ses comptes avec %s et demande l'accord du président. Une enveloppe de %s t'attend." % [_nm(a), _nm(x), main._usd(price)], [
		["Accorder le feu vert (%s)" % main._usd(price), func(): _grant(a, x, price)],
		["Refuser et protéger %s" % _nm(x), func(): _deny(a, x)]])


func _grant(a: String, x: String, price: float) -> void:
	stats["feux"] = int(stats["feux"]) + 1
	_gain(price)
	_op(a, 6.0)
	for i in 2:
		emp._rival_vs_rival(a, x)
	if randf() < 0.3:
		_op(x, -12.0)
		main.show_banner("%s a attaqué %s avec ta bénédiction (%s). %s a appris d'où venait l'autorisation." % [_nm(a), _nm(x), main._usd(price), _nm(x)])
	else:
		main.show_banner("%s a attaqué %s avec ta bénédiction (%s)." % [_nm(a), _nm(x), main._usd(price)])
	emp.refresh()


func _deny(a: String, x: String) -> void:
	_op(a, -6.0)
	_op(x, 8.0)
	main.show_banner("Pas de feu vert : %s ravale sa colère, %s te doit une faveur." % [_nm(a), _nm(x)])


# ================================================================== 4) LES CONTRATS DE LA COMMISSION

func votes(target: String) -> Array:
	var yes := 1          # ta voix
	var tot := 1
	for r in members():
		if r == target:
			continue
		tot += 1
		if float(main.pol.eff_opinion(r)) >= 0.0 or float(main.pol.eff_opinion(target)) < float(main.pol.eff_opinion(r)) - 30.0:
			yes += 1
	return [yes, tot]


func contract_price() -> float:
	return 5000.0 * _era()


func vote_contract(target: String) -> void:
	if not active() or _day() < contract_cd or main.dirty_cash() < contract_price():
		return
	main.pay_dirty(contract_price())
	main.book("commission", -contract_price())
	contract_cd = _day() + 30
	var v := votes(target)
	if int(v[0]) * 2 <= int(v[1]):
		for r in members():
			_op(r, -5.0)
		main._event_dialog("Le contrat est rejeté", "La Commission refuse d'éliminer le patron de %s (%d voix pour, sur %d). Tes enveloppes sont perdues, et tout le monde se demande si tu n'en fais pas trop." % [_nm(target), int(v[0]), int(v[1])], [["Ce n'est que partie remise", func(): pass]])
		return
	stats["contrats"] = int(stats["contrats"]) + 1
	var rd: Dictionary = emp.rivals[target]
	rd["men"] = float(rd["men"]) * 0.5
	rd["gen"] = int(rd.get("gen", 0)) + 1
	var lost: Array = []
	var ks: Array = emp._rival_districts(target)
	ks.shuffle()
	var others: Array = members()
	others.erase(target)
	for i in mini(randi_range(1, 3), ks.size()):
		var nk: String = ks[i]
		var heir: String = others[randi() % others.size()] if not others.is_empty() and randf() < 0.6 else "neutre"
		emp.districts[nk]["owner"] = heir
		lost.append(String(E.DISTRICTS[nk]["nom"]))
	_op(target, -50.0)
	main.heat = minf(100.0, float(main.heat) + 10.0)
	emp.evidence = minf(100.0, float(emp.evidence) + 3.0)
	main.headline("%s ABATTU DEVANT CHEZ LUI" % String(main.empire.boss_of(target)).to_upper(), "Le patron de %s a été criblé de balles en sortant d'un restaurant. Personne n'a rien vu. Sa famille est en plein chaos et perd %s." % [_nm(target), ", ".join(lost) if not lost.is_empty() else "ses meilleurs hommes"])
	main._event_dialog("Le contrat est exécuté", "La Commission a voté (%d voix pour, sur %d). D'autres familles se sont chargées du travail : %s est décapitée, ses hommes réduits de moitié.\n\nUn neveu reprend le nom… et sait qui a fait voter le contrat." % [int(v[0]), int(v[1]), _nm(target)], [["La Commission a parlé", func(): pass]])
	emp.refresh()


# ================================================================== 5) LES RÈGLES MISES AU VOTE

func rule_votes() -> Array:
	var yes := 1
	var tot := 1
	for r in members():
		tot += 1
		if float(main.pol.eff_opinion(r)) >= -10.0:
			yes += 1
	return [yes, tot]


func propose_rule(id: String) -> void:
	var cost := 2000.0 * _era()
	if not active() or rule(id) or _day() < rule_cd or main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	main.book("commission", -cost)
	rule_cd = _day() + 8
	var v := rule_votes()
	if int(v[0]) * 2 <= int(v[1]):
		main.show_banner("La Commission rejette « %s » (%d voix sur %d). Achète d'abord quelques amitiés." % [RULES[id]["nom"], int(v[0]), int(v[1])])
		return
	rules.append(id)
	main.show_banner("La Commission adopte « %s » (%d voix sur %d)." % [RULES[id]["nom"], int(v[0]), int(v[1])])
	if id == "drogue" and main.apg != null and String(main.apg.heroin) == "oui":
		main.apg._commission_ban()
	emp.refresh()


func repeal_rule(id: String) -> void:
	rules.erase(id)
	main.show_banner("La règle « %s » est abolie." % RULES[id]["nom"])
	emp.refresh()


# ================================================================== L'ONGLET

func _row(c: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	c.add_child(r)
	return r


func set_rate(id: String) -> void:
	rate = id
	emp.refresh()


func tab(c: VBoxContainer) -> void:
	c.add_child(main._lbl("👑 La présidence de la Commission (en test)", 20, GOLD))
	if not active():
		c.add_child(main._wrap("Réservé au président de la Commission : prends-en la tête dans Famille & Commission. La présidence donne alors la dîme des familles, les arbitrages, les feux verts à vendre, les contrats votés et les règles du milieu.", 13, MUTED))
		return
	c.add_child(main._wrap("Bilan : %s de dîme encaissés, %d arbitrages, %d feux verts vendus, %d contrats exécutés." % [main._usd(float(stats["dime"])), int(stats["arbitrages"]), int(stats["feux"]), int(stats["contrats"])], 12, CREAM))
	# 1) la dîme
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("La dîme", 17, GOLD))
	c.add_child(main._wrap("Tous les 10 jours, chaque famille membre verse sa part au président (argent sale), selon ses hommes et ses quartiers. Plus elle est lourde, plus les familles grincent des dents. Dernière dîme : %s · prochaine le jour %d." % [main._usd(last_tithe), next_tithe], 12, MUTED))
	var rr := _row(c)
	for id in RATES:
		var ii: String = id
		rr.add_child(main._btn(("✓ " if rate == id else "") + "Dîme %s (×%.1f, opinion %+d)" % [RATES[id][2], float(RATES[id][0]), int(RATES[id][1])], func(): set_rate(ii), 12))
	# 2-3)
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Arbitrages et feux verts", 17, GOLD))
	c.add_child(main._wrap("Régulièrement, deux familles viennent te demander de trancher une dispute (un quartier, une dette, une vendetta), ou une famille te demande l'autorisation d'en attaquer une autre contre une enveloppe. Ces demandes arrivent d'elles-mêmes, en fenêtre.", 12, MUTED))
	# 4) contrats
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Les contrats de la Commission", 17, GOLD))
	c.add_child(main._wrap("Fais voter l'élimination du patron d'une famille (%s d'enveloppes). Si la majorité vote pour, d'autres familles exécutent le contrat : la famille visée perd la moitié de ses hommes et jusqu'à trois quartiers. Les familles qui t'aiment votent pour ; celles qui te détestent moins que la cible aussi. Un contrat tous les 30 jours." % main._usd(contract_price()), 12, MUTED))
	for r in members():
		var r2: String = r
		var v := votes(r)
		var row := _row(c)
		row.add_child(main._fixed(main._lbl("%s (%d hommes) — %d voix sur %d" % [_nm(r), int(emp.rivals[r]["men"]), int(v[0]), int(v[1])], 13, GREEN if int(v[0]) * 2 > int(v[1]) else CREAM), 470))
		var b = main._btn("Faire voter un contrat", func(): vote_contract(r2), 12)
		b.disabled = _day() < contract_cd or main.dirty_cash() < contract_price()
		if _day() < contract_cd:
			b.text = "prochain contrat le jour %d" % contract_cd
		row.add_child(b)
	# 5) règles
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Les règles du milieu", 17, GOLD))
	var rv := rule_votes()
	c.add_child(main._wrap("Mettre une règle au vote coûte %s d'enveloppes ; elle passe si la majorité ne te déteste pas trop (opinion ≥ −10). Aujourd'hui : %d voix sur %d. Un vote tous les 8 jours." % [main._usd(2000.0 * _era()), int(rv[0]), int(rv[1])], 12, MUTED))
	for id2 in RULES:
		var rid: String = id2
		var rd: Dictionary = RULES[id2]
		var row2 := _row(c)
		row2.add_child(main._fixed(main._lbl(("✓ " if rule(id2) else "") + String(rd["nom"]), 14, GREEN if rule(id2) else CREAM), 380))
		if rule(id2):
			row2.add_child(main._btn("Abolir", func(): repeal_rule(rid), 12))
		else:
			var bb = main._btn("Mettre au vote", func(): propose_rule(rid), 12)
			bb.disabled = _day() < rule_cd or main.dirty_cash() < 2000.0 * _era() or (id2 == "cuba" and int(main.cal_date()[0]) >= 1959)
			row2.add_child(bb)
		c.add_child(main._wrap("      " + String(rd["info"]), 11, MUTED))


func save_data() -> Dictionary:
	return {"rate": rate, "next_tithe": next_tithe, "last_tithe": last_tithe, "arb_cd": arb_cd, "gl_cd": gl_cd, "contract_cd": contract_cd, "rules": rules, "rule_cd": rule_cd, "stats": stats}


func load_data(d: Dictionary) -> void:
	rate = String(d.get("rate", "normale"))
	if not RATES.has(rate):
		rate = "normale"
	next_tithe = int(d.get("next_tithe", 0))
	last_tithe = float(d.get("last_tithe", 0.0))
	arb_cd = int(d.get("arb_cd", 0))
	gl_cd = int(d.get("gl_cd", 0))
	contract_cd = int(d.get("contract_cd", 0))
	rules = []
	for r in d.get("rules", []):
		if RULES.has(String(r)):
			rules.append(String(r))
	rule_cd = int(d.get("rule_cd", 0))
	var st = d.get("stats", {})
	if typeof(st) == TYPE_DICTIONARY:
		for k in stats:
			if st.has(k):
				stats[k] = st[k]
