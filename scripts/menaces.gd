extends Node
## Ennemis qui s'enrichissent avec toi : plus ta fortune grandit, plus le fisc, le FBI et les familles rivales
## s'organisent. Contrôles fiscaux, informateurs du FBI infiltrés parmi tes hommes, coalitions de familles.

const E := preload("res://scripts/empire_data.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const TIERS := [
	[0.0, "Discret", "Personne ne s'intéresse à un petit patron de bar."],
	[60000.0, "Remarqué", "Le fisc ouvre un dossier, les familles rivales parlent de toi."],
	[150000.0, "Dans le viseur", "Contrôles fiscaux fréquents, le FBI cherche un informateur parmi tes hommes, les familles envisagent de s'unir."],
	[400000.0, "Ennemi public", "Le FBI place des taupes, les familles montent des coalitions contre toi."],
	[1000000.0, "Cible n° 1", "Tout le monde veut ta peau et ta fortune."],
]

var main
var emp
var audit_cd := 0
var coal_cd := 0
var moles := {}                 # id de l'homme -> jour d'infiltration
var turned := {}                # id -> true : taupes retournées (désinformation)
var coalition := {}             # {rivals: [], jour}
var audits := 0
var moles_found := 0
var coal_won := 0
var probe_cd := 0
# notre homme dans l'équipe de Kane
const INSIDER := "l'agent spécial Leo Marchetti"
var ins_state := ""             # "" : pas approché · "actif" · "grille" (démasqué, perdu)
var ins_susp := 0.0             # soupçons de Kane envers lui (0-100)
var ins_cd := 0                 # prochaine tentative d'approche / prochain grand ménage
var ins_wiped := 0.0            # preuves effacées au total


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func wealth() -> float:
	var w := float(main.money) + float(main.dirty_cash()) + float(emp.parrain)
	if main.bourse != null:
		w += float(main.bourse.visible_value())
	return w


func tier() -> int:
	var w := wealth()
	var t := 0
	for i in TIERS.size():
		if w >= float(TIERS[i][0]):
			t = i
	return t


func on_day() -> String:
	var t := tier()
	var out: Array = []
	# taupes du FBI : chaque jour, elles nourrissent le dossier
	for id in moles.keys():
		var m := _man(int(id))
		if m.is_empty():
			moles.erase(id)
			continue
		if turned.has(id):
			emp.evidence = maxf(0.0, float(emp.evidence) - 0.3)
		else:
			emp.evidence = minf(100.0, float(emp.evidence) + 0.4 + 0.1 * t)
			if main.pol.has_lt("securite") and randf() < 0.03:
				_mole_found(int(id))
	_insider_day()
	if main.ui["dialog"].visible:
		return ""
	# coalition annoncée : le jour venu, elle frappe
	if not coalition.is_empty() and _day() >= int(coalition["jour"]):
		_coalition_strike()
	elif t >= 1 and _day() >= audit_cd and randf() < 0.025 * t * (0.5 if main.pol.has_lt("comptable") else 1.0):
		_audit(t)
	elif t >= 2 and randf() < 0.02 * t and moles.size() < t - 1:
		_plant_mole()
	elif t >= 2 and coalition.is_empty() and _day() >= coal_cd and randf() < 0.03 * t:
		_coalition_warn(t)
	return ", ".join(out)


func _man(id: int) -> Dictionary:
	for m in emp.men:
		if int(m["id"]) == id:
			return m
	return {}


# ------------------------------------------------------------------ le fisc

func _audit(t: int) -> void:
	audit_cd = _day() + 20
	var due := snappedf(maxf(500.0, float(main.money) * (0.05 + 0.03 * t)), 50.0)
	var txt: String = "Deux inspecteurs de l'Internal Revenue Service épluchent tes livres de comptes. « Votre train de vie ne correspond pas à vos déclarations, monsieur. » Redressement réclamé : %s." % main._usd(due)
	var opts: Array = [["Payer le redressement (propre)", func(): _audit_answer(due, 0)]]
	if main.pol.has_lt("comptable"):
		opts.append(["Envoyer ton comptable (60 %% : ramené à 30 %%)", func(): _audit_answer(due, 1)])
	opts.append(["Acheter l'inspecteur (40 %% en sale, 25 %% de risque)", func(): _audit_answer(due, 2)])
	opts.append(["Contester avec des avocats (%s en sale, 50 %%)" % main._usd(due * 0.15), func(): _audit_answer(due, 3)])
	main._event_dialog("Contrôle fiscal", txt, opts)


func _audit_answer(due: float, ch: int) -> void:
	audits += 1
	match ch:
		0:
			main.money -= due
			main.book("impots", -due)
			main.show_banner("Redressement payé. Les inspecteurs rangent leurs dossiers… pour cette année.")
		1:
			if randf() < 0.6:
				main.money -= due * 0.3
				main.book("impots", -due * 0.3)
				main.show_banner("%s a noyé les inspecteurs sous les factures : redressement ramené à %s." % [main.pol.lts["comptable"]["nom"], main._usd(due * 0.3)])
			else:
				main.money -= due
				main.book("impots", -due)
				main.show_banner("Les inspecteurs n'ont rien voulu entendre : redressement complet.")
		2:
			main.pay_dirty_first(due * 0.4)
			main.book("corruption", -due * 0.4)
			if randf() < 0.25:
				emp.evidence = minf(100.0, float(emp.evidence) + 10.0)
				main.headline("UN INSPECTEUR DU FISC ARRÊTÉ", "L'agent a avoué avoir reçu une enveloppe d'un « commerçant de Maxwell Street ». Le FBI ajoute la pièce au dossier.")
			else:
				main.show_banner("L'inspecteur a trouvé tes comptes « parfaitement en ordre ».")
		_:
			main.pay_dirty_first(due * 0.15)     # les avocats, payés en liquide
			main.book("corruption", -due * 0.15)
			if randf() < 0.5:
				main.show_banner("Tes avocats ont fait annuler le redressement pour vice de procédure.")
			else:
				main.money -= due * 1.3
				main.book("impots", -due * 1.3)
				main.show_banner("Le tribunal fiscal donne raison à l'IRS, avec des pénalités : %s." % main._usd(due * 1.3))
	if main.succ != null and audits >= 3:
		main.succ.unlock("fisc")


# ------------------------------------------------------------------ le FBI et ses taupes

func _plant_mole() -> void:
	var cands: Array = []
	for m in emp.men:
		if not moles.has(int(m["id"])) and float(m["loyaute"]) < 75.0:
			cands.append(m)
	if cands.is_empty():
		return
	var m2: Dictionary = cands[randi() % cands.size()]
	moles[int(m2["id"])] = _day()
	# le joueur ne sait pas qui : il ne voit que les fuites


func probe_price() -> float:
	return 2000.0 * (1.0 + tier())


func probe_chance() -> float:
	var c := 0.45
	if main.pol.has_lt("securite"):
		c += 0.2
	if main.pol.has_lt("consigliere"):
		c += 0.1
	if main.org != null and main.org.has_sotto():
		c += 0.1
	return minf(0.9, c)


func probe() -> void:
	var cost := probe_price()
	if main.dirty_cash() < cost or _day() < probe_cd:
		return
	main.pay_dirty(cost)
	probe_cd = _day() + 5
	var hidden: Array = []
	for id in moles:
		if not turned.has(id):
			hidden.append(int(id))
	if hidden.is_empty() or randf() > probe_chance():
		main.show_banner("Filatures, faux renseignements, écoutes : l'enquête interne ne trouve rien%s." % ("" if hidden.is_empty() else "… pour l'instant"))
		for m in emp.men:
			m["loyaute"] = maxf(0.0, float(m["loyaute"]) - 2.0)
		emp.refresh()
		return
	_mole_found(hidden[randi() % hidden.size()])


func _mole_found(id: int) -> void:
	var m := _man(id)
	if m.is_empty():
		moles.erase(id)
		return
	moles_found += 1
	if main.succ != null:
		main.succ.unlock("taupe")
	main._event_dialog("La taupe", "On a tendu un piège avec une fausse livraison : seul %s était au courant, et les fédéraux étaient là. Il porte un micro sous sa chemise.\n\nIl travaille pour le FBI depuis le jour %d." % [m["nom"], int(moles[id])], [
		["Le faire disparaître (pression +12)", func(): _mole_answer(id, 0)],
		["Le retourner : il renseignera le FBI de travers", func(): _mole_answer(id, 1)],
		["Le chasser de la famille", func(): _mole_answer(id, 2)]])


func _mole_answer(id: int, ch: int) -> void:
	var m := _man(id)
	if m.is_empty():
		return
	match ch:
		0:
			emp.men.erase(m)
			moles.erase(id)
			main.heat = minf(100.0, float(main.heat) + 12.0)
			emp.evidence = maxf(0.0, float(emp.evidence) - 6.0)
			main.headline("UN INFORMATEUR DU FBI DISPARAÎT", "Les fédéraux ont perdu la trace d'un témoin clé dans l'enquête sur la famille de Joe's.")
		1:
			turned[id] = true
			emp.evidence = maxf(0.0, float(emp.evidence) - 10.0)
			main.show_banner("%s raconte désormais aux fédéraux ce que tu veux qu'ils entendent." % m["nom"])
		_:
			emp.men.erase(m)
			moles.erase(id)
			main.show_banner("%s est chassé. Le FBI a perdu ses oreilles chez toi." % m["nom"])
	emp.refresh()


# ------------------------------------------------------------------ l'agent corrompu dans l'équipe de Kane

func ins_pay() -> float:
	return 40.0 * float(main.wage_mult())


func ins_chance() -> float:
	var c := 0.55
	if main.pol.has_lt("consigliere"):
		c += 0.15
	if main.pol.has_contact("fbi"):
		c += 0.1
	return minf(0.9, c)


func ins_approach() -> void:
	if ins_state != "" or _day() < ins_cd or not bool(emp.fed_active) or main.dirty_cash() < 3000.0:
		return
	main.pay_dirty(3000.0)
	main.book("corruption", -3000.0)
	if randf() < ins_chance():
		ins_state = "actif"
		ins_susp = 0.0
		ins_cd = _day() + 3
		main._event_dialog("Un ami chez les fédéraux", "Leo Marchetti doit 11 000 $ à un bookmaker de Cicero, et sa femme vient d'avoir des jumeaux. Il prend l'enveloppe sans compter.\n\n« De temps en temps, une pièce du dossier pourra s'égarer. Pas trop souvent. Kane n'est pas idiot. »\n\nIl coûte %s par jour. Plus tu lui en demandes, plus Kane le soupçonne." % main._usd(ins_pay()), [["Bienvenue dans la famille", func(): pass]])
	else:
		ins_cd = _day() + 30
		emp.evidence = minf(100.0, float(emp.evidence) + 8.0)
		main.show_banner("Marchetti a refusé l'enveloppe… et l'a rapportée à Kane. Preuves +8. Pas de nouvelle tentative avant 30 jours.")
	emp.refresh()


func ins_clean() -> void:
	# le grand ménage : on lui demande de faire disparaître un carton entier
	if ins_state != "actif" or _day() < ins_cd or main.dirty_cash() < 1500.0:
		return
	main.pay_dirty(1500.0)
	main.book("corruption", -1500.0)
	var v := randf_range(12.0, 20.0)
	emp.evidence = maxf(0.0, float(emp.evidence) - v)
	ins_wiped += v
	ins_susp = minf(100.0, ins_susp + 18.0)
	ins_cd = _day() + 7
	main.show_banner("Un carton d'archives du FBI a « brûlé dans la chaudière ». Preuves −%d. Kane fulmine." % int(v))
	emp.refresh()


func _insider_day() -> void:
	if ins_state != "actif":
		return
	main.pay_dirty_first(ins_pay())
	main.book("corruption", -ins_pay())
	ins_susp = maxf(0.0, ins_susp - 1.0)
	# de temps en temps, il égare une pièce de lui-même
	if float(emp.evidence) > 5.0 and randf() < 0.1:
		var v := randf_range(3.0, 8.0)
		emp.evidence = maxf(0.0, float(emp.evidence) - v)
		ins_wiped += v
		ins_susp = minf(100.0, ins_susp + 6.0)
		main.show_banner("Marchetti a fait disparaître une pièce du dossier de Kane. Preuves −%d." % int(v))
	if ins_susp > 40.0 and randf() < (ins_susp - 40.0) / 250.0 and not main.ui["dialog"].visible:
		_insider_caught()


func _insider_caught() -> void:
	main._event_dialog("Kane a trouvé la fuite", "Kane a piégé son équipe avec un faux mémo : seul Marchetti l'a vu, et il s'est retrouvé chez toi. Il est convoqué demain par l'inspection interne du Bureau.\n\nS'il parle, ton dossier va exploser.", [
		["L'exfiltrer à La Havane (5 000 $ sale)", func(): _caught_answer(0)],
		["Le faire taire pour de bon (pression +15)", func(): _caught_answer(1)],
		["Le laisser tomber", func(): _caught_answer(2)]])


func _caught_answer(ch: int) -> void:
	ins_state = "grille"
	match ch:
		0:
			if main.dirty_cash() >= 5000.0:
				main.pay_dirty(5000.0)
				main.book("corruption", -5000.0)
				main.show_banner("Marchetti prend le premier avion pour La Havane. Kane n'a plus de témoin… ni de taupe chez lui.")
			else:
				_caught_answer(2)
				return
		1:
			main.heat = minf(100.0, float(main.heat) + 15.0)
			emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
			main.headline("UN AGENT FÉDÉRAL RETROUVÉ MORT", "Leo Marchetti, de l'équipe de l'agent Kane, a été abattu devant chez lui. Le Bureau promet que « les coupables paieront ».")
		_:
			var add := 15.0 + (10.0 if randf() < 0.4 else 0.0)
			emp.evidence = minf(100.0, float(emp.evidence) + add)
			main.headline("UN AGENT DU FBI ARRÊTÉ POUR CORRUPTION", "Leo Marchetti aurait fait disparaître des pièces du dossier visant la famille de Joe's. Il coopère avec l'enquête. Preuves +%d." % int(add))
	emp.refresh()


func insider_panel(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🕵 Un homme dans l'équipe de Kane", 16, GOLD))
	match ins_state:
		"":
			if not bool(emp.fed_active):
				c.add_child(main._wrap("Tant que le FBI ne s'intéresse pas à toi, il n'y a personne à corrompre.", 12, MUTED))
				return
			c.add_child(main._wrap("Leo Marchetti, l'un des agents de Kane, croule sous les dettes de jeu. Une enveloppe de 3 000 $ (argent sale) pourrait en faire ton homme : de temps en temps, il égarera une pièce du dossier, et tu pourras lui demander un grand ménage. S'il refuse, il prévient Kane (preuves +8). Chances : %d %%." % int(ins_chance() * 100), 12, MUTED))
			var b = main._btn_s("Approcher Marchetti · 3 000 $", func(): ins_approach(), 13)
			b.disabled = main.dirty_cash() < 3000.0 or _day() < ins_cd
			if _day() < ins_cd:
				b.text = "Approcher Marchetti (possible le jour %d)" % ins_cd
			c.add_child(b)
		"actif":
			c.add_child(main._wrap("Marchetti travaille pour toi (%s/jour). Il a déjà fait disparaître %d points de preuves. Soupçons de Kane : %d %%. Au-delà de 40 %%, il risque d'être démasqué ; les soupçons retombent doucement si on le laisse tranquille." % [main._usd(ins_pay()), int(ins_wiped), int(ins_susp)], 12, RED if ins_susp > 40.0 else CREAM))
			var b2 = main._btn_s("Grand ménage dans le dossier (1 500 $, preuves −12 à −20, soupçons +18)", func(): ins_clean(), 13)
			b2.disabled = main.dirty_cash() < 1500.0 or _day() < ins_cd
			if _day() < ins_cd:
				b2.text = "Grand ménage possible le jour %d" % ins_cd
			c.add_child(b2)
		_:
			c.add_child(main._wrap("Marchetti est grillé. Kane ne se fera pas avoir deux fois.", 12, MUTED))


# ------------------------------------------------------------------ les coalitions de familles

func _coalition_warn(t: int) -> void:
	var alive: Array = []
	for r in emp._alive_rivals():
		if not main.pol.at_peace(r):
			alive.append(r)
	if alive.size() < 2:
		return
	alive.shuffle()
	var n := mini(alive.size(), 2 + (1 if t >= 3 else 0))
	var rs: Array = alive.slice(0, n)
	coalition = {"rivals": rs, "jour": _day() + 2}
	coal_cd = _day() + 30
	var names: Array = []
	for r2 in rs:
		names.append(String(E.RIVALS[r2]["nom"]))
	var trib := snappedf(wealth() * 0.08, 100.0)
	main._event_dialog("Les familles s'unissent contre toi", "Ton informateur au Drake Hotel est formel : %s se sont réunis hier soir. Ta fortune les rend fous. Dans deux jours, ils frappent ensemble tes quartiers." % ", ".join(names), [
		["Payer un tribut pour dissoudre la coalition (%s)" % main._usd(trib), func(): _coal_answer(0, trib)],
		["Acheter la défection d'une famille (%s sale)" % main._usd(trib * 0.35), func(): _coal_answer(1, trib * 0.35)],
		["Renforcer les garnisons et les attendre", func(): _coal_answer(2, 0.0)]])


func _coal_answer(ch: int, v: float) -> void:
	match ch:
		0:
			main.pay_dirty_first(v)
			main.book("corruption", -v)
			for r in coalition.get("rivals", []):
				main.pol.rel[r]["opinion"] = float(main.pol.rel[r]["opinion"]) + 10.0
			coalition = {}
			main.show_banner("Le tribut est versé. Les familles retournent à leurs affaires… en se disant que tu as peur.")
		1:
			if main.dirty_cash() >= v and not coalition.get("rivals", []).is_empty():
				main.pay_dirty(v)
				var gone: String = coalition["rivals"].pop_back()
				main.pol.rel[gone]["opinion"] = float(main.pol.rel[gone]["opinion"]) + 15.0
				main.show_banner("%s quitte la coalition contre une valise de billets." % E.RIVALS[gone]["nom"])
				if coalition["rivals"].size() < 2:
					coalition = {}
			else:
				main.show_banner("Pas assez d'argent sale : la coalition tient.")
		_:
			main.show_banner("Tes hommes se préparent. Poste des garnisons dans tes quartiers (carte) avant l'attaque.")


func _coalition_strike() -> void:
	var rs: Array = coalition.get("rivals", [])
	coalition = {}
	var before: Array = emp.owned()
	var hits := 0
	for r in rs:
		if not emp.rivals.has(r) or not emp.rivals[r]["alive"]:
			continue
		var mine: Array = emp.owned()
		if mine.is_empty():
			break
		for i in randi_range(1, 2):
			emp._rival_attacks_district(r, mine[randi() % mine.size()])
			hits += 1
	var lost: int = before.size() - emp.owned().size()
	if hits > 0 and lost == 0:
		coal_won += 1
		main.headline("LA COALITION BRISÉE", "Les familles alliées contre Joe's ont attaqué sur tous les fronts… et ont été repoussées partout. Personne n'ose plus bouger.")
		for r2 in rs:
			if emp.rivals.has(r2):
				emp.rivals[r2]["men"] = maxf(0.0, float(emp.rivals[r2]["men"]) - 2.0)
		if main.succ != null:
			main.succ.unlock("coalition")
	elif hits > 0:
		main.headline("NUIT SANGLANTE À CHICAGO", "Plusieurs familles ont attaqué ensemble les territoires de Joe's : %d quartier(s) ont changé de mains." % lost)
	main.refresh_speakeasy_sites()
	emp.update_guards()


# ------------------------------------------------------------------ l'onglet

func tab(c: VBoxContainer) -> void:
	var t := tier()
	c.add_child(main._lbl("⚠ Ceux qui veulent ta fortune", 20, GOLD))
	c.add_child(main._wrap("Fortune visible (caisse propre, argent sale, compte du Parrain, portefeuille à ton nom — pas le coffre, la Suisse ni ce qui est au nom du prête-nom) : %s." % main._usd(wealth()), 13, CREAM))
	for i in TIERS.size():
		var on := i == t
		c.add_child(main._lbl(("▶ " if on else "   ") + "%s (dès %s) — %s" % [TIERS[i][1], main._usd(float(TIERS[i][0])), TIERS[i][2]], 14 if on else 12, RED if on and i >= 2 else (GOLD if on else MUTED)))
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Le fisc", 16, GOLD))
	var risks: Array = ["nul", "faible", "moyen", "élevé", "très élevé"]
	c.add_child(main._wrap("Risque de contrôle : %s. Contrôles subis : %d. Un comptable dans la famille divise le risque par deux et peut faire baisser la note." % [risks[mini(t, 4)], audits], 12, MUTED))
	c.add_child(main._lbl("Le FBI", 16, GOLD))
	var leak := 0
	for id in moles:
		if not turned.has(id):
			leak += 1
	c.add_child(main._wrap(("Des fuites : les fédéraux savent des choses qu'ils ne devraient pas savoir. Il y a une taupe parmi tes hommes." if leak > 0 else "Pas de fuite constatée.") + " Taupes démasquées : %d, retournées : %d." % [moles_found, turned.size()], 12, RED if leak > 0 else MUTED))
	var r := HBoxContainer.new()
	var b = main._btn("Enquête interne · %s sale (%d %%)" % [main._usd(probe_price()), int(probe_chance() * 100)], func(): probe(), 13)
	b.disabled = main.dirty_cash() < probe_price() or _day() < probe_cd
	b.tooltip_text = "Filatures et faux renseignements. Si rien n'est trouvé, tes hommes se sentent soupçonnés (loyauté −2)."
	r.add_child(b)
	c.add_child(r)
	insider_panel(c)
	c.add_child(main._lbl("Les familles", 16, GOLD))
	for rx in emp.rivals:
		var rdx: Dictionary = emp.rivals[rx]
		if rdx.has("exil"):
			c.add_child(main._wrap("🧳 %s, chassée de %s, se reconstruit à %s : retour possible à partir du jour %d, avec bien plus d'hommes." % [E.RIVALS[rx]["nom"], E.CITIES[emp.rival_city(rx)]["nom"], E.CITIES[String(rdx["exil"])]["nom"], int(rdx["exil_back"])], 12, RED))
	if not coalition.is_empty():
		var names: Array = []
		for r2 in coalition["rivals"]:
			names.append(String(E.RIVALS[r2]["nom"]))
		c.add_child(main._wrap("COALITION en marche : %s frappent le jour %d. Renforce tes garnisons !" % [", ".join(names), int(coalition["jour"])], 14, RED))
	else:
		c.add_child(main._wrap("Coalitions repoussées : %d. Les familles en trêve, alliées ou liées par un mariage ne rejoignent pas les coalitions." % coal_won, 12, MUTED))


func save_data() -> Dictionary:
	var mo := {}
	for id in moles:
		mo[str(id)] = int(moles[id])
	var tu: Array = []
	for id2 in turned:
		tu.append(int(id2))
	return {"audit_cd": audit_cd, "coal_cd": coal_cd, "moles": mo, "turned": tu, "coalition": coalition, "audits": audits, "moles_found": moles_found, "coal_won": coal_won, "probe_cd": probe_cd, "ins_state": ins_state, "ins_susp": ins_susp, "ins_cd": ins_cd, "ins_wiped": ins_wiped}


func load_data(d: Dictionary) -> void:
	audit_cd = int(d.get("audit_cd", 0))
	coal_cd = int(d.get("coal_cd", 0))
	moles = {}
	var mo = d.get("moles", {})
	if typeof(mo) == TYPE_DICTIONARY:
		for k in mo:
			moles[int(k)] = int(mo[k])
	turned = {}
	for id in d.get("turned", []):
		turned[int(id)] = true
	coalition = {}
	var co = d.get("coalition", {})
	if typeof(co) == TYPE_DICTIONARY and co.has("rivals"):
		var rs: Array = []
		for r in co["rivals"]:
			if E.RIVALS.has(String(r)):
				rs.append(String(r))
		coalition = {"rivals": rs, "jour": int(co.get("jour", 0))}
	audits = int(d.get("audits", 0))
	moles_found = int(d.get("moles_found", 0))
	coal_won = int(d.get("coal_won", 0))
	probe_cd = int(d.get("probe_cd", 0))
	ins_state = String(d.get("ins_state", ""))
	ins_susp = float(d.get("ins_susp", 0.0))
	ins_cd = int(d.get("ins_cd", 0))
	ins_wiped = float(d.get("ins_wiped", 0.0))
