extends Node
## Les trafics des années 30-40 : marché noir du rationnement (et l'OPA), racket des docks et Opération Underworld,
## loterie clandestine (« numbers »), prêt usuraire, racket syndical et contrats militaires détournés.

const E := preload("res://scripts/empire_data.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const RATION_START := [1942, 1, 5]        # premiers tickets (pneus), puis sucre, essence, viande…
const RATION_END := [1946, 6, 30]
const UNDERWORLD_DATE := [1942, 3, 1]     # après l'incendie du Normandie dans le port de New York
const MILITARY_DATE := [1941, 12, 8]
const BORROWERS := ["Sol Bernstein, tailleur", "Mme Kowalczyk, épicière", "Angelo Rizzo, cordonnier", "Herb Lindqvist, quincaillier", "Wong Lee, blanchisseur",
	"Gus Papadakis, restaurateur", "Mme O'Hara, pension de famille", "Fritz Bauer, boulanger", "Leroy Hayes, garagiste", "Ida Marchetti, fleuriste"]
const UNIONS := {
	"cinema":   {"nom": "Syndicat des projectionnistes de cinéma", "prix": 1500.0, "jour": 110.0, "quartiers": 5, "annee": [1934, 1, 1], "info": "Les salles de tout le Midwest paient pour éviter « une grève surprise ». Hollywood tremble."},
	"batiment": {"nom": "Syndicat du bâtiment et des terrassiers", "prix": 2500.0, "jour": 170.0, "quartiers": 7, "annee": [1936, 1, 1], "info": "Chaque chantier de la ville verse sa dîme. Pendant la guerre, usines et casernes poussent partout : recettes ×1,5."},
}

var main
var emp
# marché noir
var press := 0                 # niveau de l'imprimerie de faux tickets (0 = aucune)
var resale := false            # réseau de revente (bas nylon, cigarettes, viande…)
var opa := 0.0                 # soupçons de l'OPA (Office of Price Administration)
var tanker_cd := 0
# docks
var underworld := ""           # "" : pas proposé ; "propose" ; "oui" ; "non"
# numbers
var runners := {}              # quartier -> true
var numbers_today := 0.0
# prêts
var loans: Array = []          # {nom, capital, du, jour, etat}
var borrowers: Array = []
# syndicats et armée
var unions: Array = []
var army := false
var divert_cd := 0
var last_txt := ""


func setup(m, e) -> void:
	main = m
	emp = e
	_new_borrowers()


func _era() -> float:
	return float(main.era_price_mult())


func _d(a: Array) -> bool:
	return main._after(int(a[0]), int(a[1]), int(a[2]))


func rationing() -> bool:
	return _d(RATION_START) and not _d(RATION_END)


func at_war() -> bool:
	return main._after(1941, 12, 7) and not main._after(1945, 8, 15)


# ------------------------------------------------------------------ la journée

func on_day() -> String:
	var parts := []
	var dirty_in := 0.0
	var clean_in := 0.0
	# marché noir
	if rationing() and press > 0:
		var g := (90.0 + 70.0 * (press - 1)) * _era() * randf_range(0.8, 1.2)
		dirty_in += g
		main.book("marche_noir", g)
		opa += 2.0 * press * _opa_mult()
	if rationing() and resale:
		var g2: float = (40.0 + 12.0 * emp.owned().size()) * _era() * randf_range(0.7, 1.3)
		dirty_in += g2
		main.book("marche_noir", g2)
		opa += 1.5 * _opa_mult()
	opa = maxf(0.0, opa - (2.0 if not rationing() else 0.5))
	if opa >= 100.0:
		_opa_raid()
	# docks de New York
	for k in ["chelsea", "brooklyn_docks"]:
		if emp.districts.has(k) and emp.districts[k]["owner"] == "joueur":
			dirty_in += 120.0 * _era() * (1.5 if at_war() else 1.0)
			main.book("docks", 120.0 * _era() * (1.5 if at_war() else 1.0))
	if underworld == "" and _d(UNDERWORLD_DATE) and emp.city_open("newyork") and not main.ui["dialog"].visible:
		_offer_underworld()
	# loterie clandestine
	numbers_today = 0.0
	for k2 in runners.keys():
		if not emp.districts.has(k2) or emp.districts[k2]["owner"] != "joueur":
			runners.erase(k2)
			continue
		var r := int(E.DISTRICTS[k2]["richesse"])
		numbers_today += (30.0 + 10.0 * (3 - r)) * _era() * randf_range(0.6, 1.4)
	if not runners.is_empty() and randf() < 0.04:
		var payout := numbers_today * randf_range(2.0, 4.0)
		numbers_today -= payout
		parts.append("le numéro gagnant est tombé : la banque paie %s" % main._usd(payout))
	dirty_in += numbers_today
	if numbers_today != 0.0:
		main.book("loterie", numbers_today)
	if not runners.is_empty():
		main.heat = minf(100.0, float(main.heat) + 0.3 * runners.size() * main.heat_mult())
	# prêts
	_loans_day()
	# syndicats
	for u in unions:
		var ug := float(UNIONS[u]["jour"]) * _era() * (1.5 if u == "batiment" and at_war() else 1.0)
		dirty_in += ug
		main.book("syndicats", ug)
	# armée
	if army:
		if at_war():
			clean_in += 150.0 * _era()
			main.book("armee", 150.0 * _era())
		else:
			army = false
			parts.append("fin de la guerre : le contrat avec l'armée s'arrête")
	if dirty_in != 0.0:
		main.money += dirty_in
		emp.dirty_income(maxf(0.0, dirty_in))
		parts.append("trafics %s" % main._usd(dirty_in))
	if clean_in > 0.0:
		main.money += clean_in
		parts.append("contrat de l'armée +%s" % main._usd(clean_in))
	var st := _surplus_day()
	if st != "":
		parts.append(st)
	if borrowers.size() < 3:
		_new_borrowers()
	last_txt = ", ".join(parts)
	return last_txt


func _opa_mult() -> float:
	return (0.5 if main.pol.has_contact("opa") else 1.0)


func _opa_raid() -> void:
	opa = 25.0
	var lost := ""
	if press > 0:
		press = maxi(0, press - 1)
		lost = "Une presse a été saisie. "
	var fine := 600.0 * _era()
	main.money -= fine
	emp.evidence = minf(100.0, emp.evidence + 12.0)
	main.headline("L'OPA DÉMANTÈLE UN RÉSEAU DE FAUX TICKETS", "Les inspecteurs de l'Office of Price Administration ont saisi des milliers de faux tickets d'essence et de sucre dans un entrepôt du South Side. L'enquête remonterait « très haut ».")
	main.show_banner("Descente de l'OPA ! %sAmende de %s, dossier fédéral +12." % [lost, main._usd(fine)])


# ------------------------------------------------------------------ marché noir du rationnement

func buy_press() -> void:
	var cost := press_cost()
	if press >= 3 or main.dirty_cash() < cost or not rationing():
		return
	main.pay_dirty(cost)
	press += 1
	main.xp_gain("investissement")
	main.show_banner("Une presse de plus tourne la nuit dans une imprimerie de Cicero : faux tickets d'essence, de sucre et de viande.")
	emp.refresh()


func press_cost() -> float:
	return (1200.0 + 800.0 * press) * _era()


func buy_resale() -> void:
	var cost := 900.0 * _era()
	if resale or main.dirty_cash() < cost or not rationing():
		return
	main.pay_dirty(cost)
	resale = true
	main.show_banner("Ton réseau revend bas nylon, cigarettes, café et viande à prix d'or dans tous tes quartiers.")
	emp.refresh()


func hijack_tanker() -> void:
	var team: Array = emp.men_at("libre")
	if team.size() < 2 or int(main.day) < tanker_cd or not rationing():
		return
	tanker_cd = int(main.day) + 3
	var pw: float = emp.power(team.slice(0, 3))
	var ch := clampf(0.45 + pw / 60.0, 0.4, 0.9)
	if randf() < ch:
		var gain := randf_range(400.0, 750.0) * _era()
		main.money += gain
		main.book("marche_noir", gain)
		emp.dirty_income(gain)
		opa += 6.0 * _opa_mult()
		main.play_sfx("cash")
		main.show_banner("Un camion-citerne de l'armée « s'est perdu » sur la route 66 : 8 000 litres d'essence revendus sous le manteau (+%s)." % main._usd(gain))
	else:
		var m: Dictionary = team[randi() % team.size()]
		var atxt: String = emp._arrest(m, "un dépôt de carburant")
		opa += 12.0 * _opa_mult()
		main.show_banner("La police militaire gardait le dépôt ! " + atxt)
	emp.refresh()


# ------------------------------------------------------------------ docks et Opération Underworld

func _offer_underworld() -> void:
	underworld = "propose"
	main._event_dialog("Un officier de la Navy au Bowery Social Club", "Le capitaine de corvette Haffenden, du renseignement naval, a demandé à te voir. Depuis l'incendie du paquebot Normandie, la Navy craint les saboteurs nazis sur les quais.\n\n« Vos hommes tiennent les docks. Ouvrez l'œil pour nous, et Washington saura s'en souvenir. »", [
		["Accepter (Opération Underworld)", func(): _underworld_answer(true)],
		["Refuser poliment", func(): _underworld_answer(false)]])


func _underworld_answer(yes: bool) -> void:
	underworld = "oui" if yes else "non"
	if yes:
		emp.evidence = maxf(0.0, emp.evidence - 20.0)
		main.headline("SABOTAGE DÉJOUÉ SUR LES QUAIS DE BROOKLYN", "Grâce à un « renseignement anonyme », deux agents ennemis ont été arrêtés près d'un cargo de munitions. La Navy remercie « des citoyens patriotes ».")
		main.show_banner("La Navy te couvre : le dossier fédéral baisse de 20, et les fédéraux trouvent 25 % de preuves en moins tant que dure la guerre.")
	emp.refresh()


func evidence_mult() -> float:
	return 0.75 if underworld == "oui" and at_war() else 1.0


# ------------------------------------------------------------------ loterie clandestine

func runner_cost(k: String) -> float:
	return (80.0 + 40.0 * int(E.DISTRICTS[k]["richesse"])) * _era()


func hire_runners(k: String) -> void:
	if runners.has(k) or emp.districts[k]["owner"] != "joueur" or main.dirty_cash() < runner_cost(k):
		return
	main.pay_dirty(runner_cost(k))
	runners[k] = true
	main.show_banner("Des « runners » ramassent les paris à %s : un nickel, un dime, et l'espoir de toucher 600 fois la mise." % E.DISTRICTS[k]["nom"])
	emp.refresh()


# ------------------------------------------------------------------ prêt usuraire

func _new_borrowers() -> void:
	var names := BORROWERS.duplicate()
	names.shuffle()
	borrowers = []
	for i in 3:
		borrowers.append({"nom": names[i], "montant": snappedf(randf_range(200.0, 1500.0) * _era(), 50.0), "risque": randf_range(0.08, 0.35)})


func lend(i: int) -> void:
	if i >= borrowers.size():
		return
	var b: Dictionary = borrowers[i]
	if main.dirty_cash() < float(b["montant"]):
		return
	main.pay_dirty(float(b["montant"]))
	main.book("prets", -float(b["montant"]))
	loans.append({"nom": b["nom"], "capital": float(b["montant"]), "du": float(b["montant"]) * 1.6, "jour": int(main.day) + 14, "risque": float(b["risque"]), "etat": "en cours"})
	borrowers.remove_at(i)
	main.show_banner("Prêté à %s. Il doit rembourser %s dans 14 jours (« six pour cinq »)." % [b["nom"], main._usd(float(b["montant"]) * 1.6)])
	emp.refresh()


func _loans_day() -> void:
	for l in loans.duplicate():
		if l["etat"] != "en cours" or int(main.day) < int(l["jour"]):
			continue
		if randf() > float(l["risque"]):
			main.money += float(l["du"])
			main.book("prets", float(l["du"]))
			emp.dirty_income(float(l["du"]) - float(l["capital"]))
			main.show_banner("%s a remboursé son prêt : %s." % [l["nom"], main._usd(float(l["du"]))])
			loans.erase(l)
		else:
			l["etat"] = "defaut"
			main.show_banner("%s ne peut pas payer. Envoie tes hommes le « convaincre » (Famille → Trafics)." % l["nom"])


func collect(i: int) -> void:
	if i >= loans.size():
		return
	var l: Dictionary = loans[i]
	var team: Array = emp.men_at("libre")
	if l["etat"] != "defaut" or team.is_empty():
		return
	var m: Dictionary = team[0]
	main.heat = minf(100.0, float(main.heat) + 4.0)
	if randf() < 0.7 + int(m["combat"]) * 0.02:
		main.money += float(l["du"])
		main.book("prets", float(l["du"]))
		emp.dirty_income(float(l["du"]) - float(l["capital"]))
		main.show_banner("%s est passé voir %s avec une batte de baseball. L'argent est revenu : %s." % [m["nom"], l["nom"], main._usd(float(l["du"]))])
	else:
		main.show_banner("%s a pris un train pour la Californie. Le prêt est perdu." % l["nom"])
	loans.erase(l)
	emp.refresh()


# ------------------------------------------------------------------ syndicats et armée

func buy_union(id: String) -> void:
	var u: Dictionary = UNIONS[id]
	var cost := float(u["prix"]) * _era()
	if unions.has(id) or main.dirty_cash() < cost or emp.owned().size() < int(u["quartiers"]) or not _d(u["annee"]):
		return
	main.pay_dirty(cost)
	unions.append(id)
	main.xp_gain("investissement")
	main.headline("NOUVELLE DIRECTION AU %s" % String(u["nom"]).to_upper(), "Le congrès extraordinaire a élu, à main levée et sous le regard de « délégués » en pardessus, un bureau entièrement renouvelé.")
	emp.refresh()


func sign_army() -> void:
	var cost := 1000.0 * _era()
	if army or not at_war() or main.dirty_cash() < cost or not main.warehouse_owned or int(main.fleet()) <= 0:
		return
	main.pay_dirty(cost)
	army = true
	main.show_banner("Ton entreprise de transport livre désormais l'intendance de Fort Sheridan : +%s propres par jour." % main._usd(150.0 * _era()))
	emp.refresh()


func divert() -> void:
	if not army or int(main.day) < divert_cd:
		return
	divert_cd = int(main.day) + 5
	if randf() < (0.95 if main.pol.has_contact("general") else 0.75):
		var stored: Array = []
		var eur = main.eur
		if eur != null and bool(eur.exp_wh):
			# le chargement file au hangar EU Export (s'il y a de la place) : il partira pour l'Europe
			var y: float = float(main.cal_date()[0]) + float(main.cal_date()[1]) / 12.0
			var loot := {"cigarettes": randi_range(1, 3), "sucre": randi_range(1, 2), "cafe": randi_range(0, 2), "nylon": randi_range(0, 1)}
			if y >= 1944.4 and randf() < 0.4:
				loot["penicilline"] = 1
			for g in loot:
				var room: int = int(eur.EXP_CAP_VAL) - int(eur.exp_total())
				var n: int = mini(int(loot[g]), room)
				if n > 0:
					eur.exp_stock[g] = int(eur.exp_stock.get(g, 0)) + n
					stored.append("%d %s" % [n, String(g)])
			eur._fill_crates()
		if not stored.is_empty():
			main.show_banner("Un chargement de l'armée « tombe du camion » et file au hangar EU Export : %s (en lots)." % ", ".join(stored))
		else:
			var gain := randf_range(600.0, 1100.0) * _era()
			main.money += gain
			main.book("armee", gain)
			emp.dirty_income(gain)
			main.show_banner("Un chargement de rations, de pneus et de cigarettes de l'armée « tombe du camion » : +%s au marché noir." % main._usd(gain))
	else:
		army = false
		emp.evidence = minf(100.0, emp.evidence + 20.0)
		main.headline("SCANDALE DANS L'INTENDANCE DE FORT SHERIDAN", "La police militaire enquête sur la disparition de dizaines de caisses de matériel. Le contrat du transporteur est résilié.")
	emp.refresh()


# ------------------------------------------------------------------ l'onglet

func tab(c: VBoxContainer) -> void:
	var cal: Array = main.cal_date()
	c.add_child(main._lbl("Les trafics", 22, GOLD))
	c.add_child(main._wrap("La Prohibition ne dure pas éternellement : une famille qui veut durer diversifie ses affaires.", 13, MUTED))
	# loterie
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("La loterie clandestine (« numbers »)", 18, GOLD))
	c.add_child(main._wrap("Un pari quotidien à quelques cents sur trois chiffres. Les « runners » ramassent les mises dans tes quartiers : les plus pauvres jouent le plus. De temps en temps, le bon numéro sort et la banque paie. Hier : %s." % main._usd(numbers_today), 12, MUTED))
	var rg := GridContainer.new()
	rg.columns = 3
	rg.add_theme_constant_override("h_separation", 8)
	for k in emp.owned(false):
		var kk: String = k
		if runners.has(k):
			rg.add_child(main._lbl("✓ %s" % E.DISTRICTS[k]["nom"], 13, GREEN))
		else:
			var b = main._btn_s("Runners à %s · %s" % [E.DISTRICTS[k]["nom"], main._usd(runner_cost(k))], func(): hire_runners(kk), 12)
			b.disabled = main.dirty_cash() < runner_cost(k)
			rg.add_child(b)
	c.add_child(rg)
	# prêts
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Le prêt usuraire (« six pour cinq »)", 18, GOLD))
	c.add_child(main._wrap("Des commerçants aux abois empruntent à 60 % sur deux semaines. Certains ne rembourseront pas… sans une visite de tes hommes.", 12, MUTED))
	for i in borrowers.size():
		var bi: int = i
		var bd: Dictionary = borrowers[i]
		var b2 = main._btn_s("Prêter %s à %s (risque %d %%)" % [main._usd(float(bd["montant"])), bd["nom"], int(float(bd["risque"]) * 100)], func(): lend(bi), 13)
		b2.disabled = main.dirty_cash() < float(bd["montant"])
		c.add_child(b2)
	for j in loans.size():
		var lj: int = j
		var ld: Dictionary = loans[j]
		if ld["etat"] == "defaut":
			var cb = main._btn("%s doit %s et ne paie pas : envoyer un homme" % [ld["nom"], main._usd(float(ld["du"]))], func(): collect(lj), 13)
			cb.disabled = emp.men_at("libre").is_empty()
			c.add_child(cb)
		else:
			c.add_child(main._lbl("%s : %s à rembourser le jour %d" % [ld["nom"], main._usd(float(ld["du"])), int(ld["jour"])], 13, CREAM))
	# syndicats
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Le racket syndical", 18, GOLD))
	for id in UNIONS:
		var uid: String = id
		var u: Dictionary = UNIONS[id]
		if unions.has(id):
			c.add_child(main._lbl("✓ %s : +%s par jour" % [u["nom"], main._usd(float(u["jour"]) * _era() * (1.5 if id == "batiment" and at_war() else 1.0))], 14, GREEN))
			continue
		var ub = main._btn_s("Prendre le %s · %s (%d quartiers)" % [u["nom"], main._usd(float(u["prix"]) * _era()), int(u["quartiers"])], func(): buy_union(uid), 13)
		ub.disabled = main.dirty_cash() < float(u["prix"]) * _era() or emp.owned().size() < int(u["quartiers"]) or not _d(u["annee"])
		c.add_child(ub)
		c.add_child(main._wrap(String(u["info"]) + ("" if _d(u["annee"]) else " (à partir de %d)" % int(u["annee"][0])), 12, MUTED))
	# marché noir
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Le marché noir du rationnement (1942-1946)", 18, GOLD))
	if not rationing():
		c.add_child(main._wrap("Pas encore de rationnement : il commencera quand l'Amérique sera en guerre (janvier 1942)." if not _d(RATION_START) else "Le rationnement est terminé.", 12, MUTED))
	else:
		c.add_child(main._lbl("Soupçons de l'OPA (le bureau fédéral des prix) : %d / 100%s" % [int(opa), " · l'inspecteur est payé" if main.pol.has_contact("opa") else ""], 14, RED if opa > 70.0 else CREAM))
		var pb = main._btn_s(("Ajouter une presse à faux tickets (%d / 3) · %s" % [press, main._usd(press_cost())]) if press < 3 else "Imprimerie au maximum (3 presses)", buy_press, 13)
		pb.disabled = press >= 3 or main.money < press_cost()
		c.add_child(pb)
		if not resale:
			var rb = main._btn_s("Monter un réseau de revente (nylon, cigarettes, viande) · %s" % main._usd(900.0 * _era()), buy_resale, 13)
			rb.disabled = main.money < 900.0 * _era()
			c.add_child(rb)
		else:
			c.add_child(main._lbl("✓ Réseau de revente actif dans tes %d quartiers." % emp.owned().size(), 13, GREEN))
		var tb = main._btn("Détourner un camion-citerne d'essence (2 hommes libres)", hijack_tanker, 13)
		tb.disabled = emp.men_at("libre").size() < 2 or int(main.day) < tanker_cd
		c.add_child(tb)
		c.add_child(main._wrap("Quand les soupçons atteignent 100, l'OPA fait une descente : une presse saisie, une amende et le dossier fédéral qui grossit. Un inspecteur de l'OPA s'achète dans l'onglet Corruption.", 12, MUTED))
	# armée
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Les contrats de l'armée (1941-1945)", 18, GOLD))
	if not at_war():
		c.add_child(main._wrap("Seulement pendant la guerre.", 12, MUTED))
	elif not army:
		var ab = main._btn_s("Décrocher le contrat de transport de Fort Sheridan · %s de « commission »" % main._usd(1000.0 * _era()), sign_army, 13)
		ab.disabled = main.money < 1000.0 * _era() or not main.warehouse_owned or int(main.fleet()) <= 0
		c.add_child(ab)
		c.add_child(main._wrap("Il faut l'entrepôt et au moins un camion. Rapporte 150 $ propres par jour, et des chargements à « égarer ».", 12, MUTED))
	else:
		c.add_child(main._lbl("✓ Contrat de l'armée : +%s propres par jour." % main._usd(150.0 * _era()), 13, GREEN))
		var db = main._btn("Détourner un chargement (%d %% de risque de perdre le contrat)" % (5 if main.pol.has_contact("general") else 25), divert, 13)
		db.disabled = int(main.day) < divert_cd
		c.add_child(db)
	# docks
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Les docks de New York", 18, GOLD))
	var docks := 0
	for k3 in ["chelsea", "brooklyn_docks"]:
		if emp.districts.has(k3) and emp.districts[k3]["owner"] == "joueur":
			docks += 1
	c.add_child(main._wrap("Chaque quai tenu à New York (Chelsea, Brooklyn) rapporte %s par jour : débardeurs, chargements et « assurances »%s. Tu en tiens %d." % [main._usd(120.0 * _era()), " (×1,5 pendant la guerre)" if at_war() else "", docks], 12, MUTED))
	match underworld:
		"oui":
			c.add_child(main._lbl("Opération Underworld : la Navy te couvre (preuves −25 % pendant la guerre).", 13, GREEN))
		"non":
			c.add_child(main._lbl("Tu as refusé l'offre de la Navy.", 13, MUTED))
	_surplus_tab(c)
	if main.fif != null:
		main.fif.tab(c)
	if main.s60 != null:
		main.s60.tab(c)
	# lois sur les armes
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Les lois sur les armes", 18, GOLD))
	for cid in E.CITIES:
		c.add_child(main._wrap("%s : %s" % [E.CITIES[cid]["nom"], E.CITIES[cid]["armes"]], 12, CREAM))
	if main.pol.law("armes"):
		c.add_child(main._lbl("✓ Loi sur les permis spéciaux : tes hommes portent leurs armes légalement partout.", 13, GREEN))
	c.add_child(main._wrap("Loi fédérale (National Firearms Act, juin 1934) : chaque arme automatique est taxée 200 $ : au marché noir, les mitraillettes coûtent 50 % de plus.", 12, CREAM))



# ------------------------------------------------------------------ 1945 : le recel des surplus militaires

const SURPLUS_START := [1945, 8, 15]
const SURPLUS_LOTS := [
	["Jeeps Willys de l'armée", "garage", 900.0], ["Camions GMC « Jimmy »", "garage", 1400.0], ["Motos Harley-Davidson WLA", "garage", 600.0],
	["Pneus neufs de l'intendance", "entrepot", 500.0], ["Couvertures et uniformes", "entrepot", 350.0], ["Radios de campagne", "entrepot", 700.0],
	["Caisses de rations et de café", "entrepot", 400.0], ["Moteurs d'avion en caisse", "entrepot", 1600.0], ["Postes de soudure et outillage", "entrepot", 800.0],
	["Parachutes en soie (pour les couturières)", "entrepot", 450.0],
]

var surplus_offers: Array = []    # {nom, lieu, prix, revente, sur, risque}
var surplus_stock: Array = []     # lots achetés en attente de revente : {nom, revente, jour, sur, risque}


func surplus_on() -> bool:
	return _d(SURPLUS_START)


func _surplus_day() -> String:
	if not surplus_on():
		return ""
	var out := ""
	var sold := 0.0
	for lot in surplus_stock.duplicate():
		if int(main.day) < int(lot["jour"]):
			continue
		surplus_stock.erase(lot)
		if not bool(lot["sur"]) and randf() < float(lot["risque"]) * (0.25 if main.pol.has_contact("general") else 1.0):
			emp.evidence = minf(100.0, emp.evidence + 18.0)
			emp.fed_active = true
			main.headline("DES SURPLUS VOLÉS RETROUVÉS CHEZ UN RECELEUR", "Les numéros de série des « %s » correspondent à un dépôt de l'armée cambriolé l'an dernier. L'%s s'intéresse de très près au revendeur." % [lot["nom"], E.FED_AGENT])
			out = "un lot douteux a été saisi"
			continue
		sold += float(lot["revente"])
		if not bool(lot["sur"]):
			emp.dirty_income(float(lot["revente"]))
	if sold > 0.0:
		main.money += sold
		main.book("surplus", sold)
		out = "surplus revendus +%s" % main._usd(sold)
	surplus_offers = []
	var pool := SURPLUS_LOTS.duplicate()
	pool.shuffle()
	for i in 3:
		var e: Array = pool[i]
		var base := float(e[2]) * _era() * randf_range(0.8, 1.2)
		var sur := randf() < 0.5
		var margin := randf_range(1.2, 1.35) if sur else randf_range(1.8, 2.5)
		surplus_offers.append({"nom": e[0], "lieu": e[1], "prix": snappedf(base, 10.0), "revente": snappedf(base * margin, 10.0), "sur": sur,
			"risque": 0.0 if sur else randf_range(0.15, 0.4)})
	return out


func buy_surplus(i: int) -> void:
	if i >= surplus_offers.size():
		return
	var o: Dictionary = surplus_offers[i]
	# lot en règle : argent propre ; lot douteux : payé en liquide (argent sale)
	var sure := bool(o["sur"])
	if (main.money if sure else main.dirty_cash()) < float(o["prix"]):
		main.show_banner("Pas assez d'argent %s pour ce lot." % ("propre" if sure else "sale"))
		return
	if o["lieu"] == "entrepot" and not main.warehouse_owned:
		return
	if sure:
		main.money -= float(o["prix"])
	else:
		main.pay_dirty(float(o["prix"]))
	main.book("surplus", -float(o["prix"]))
	surplus_offers.remove_at(i)
	surplus_stock.append({"nom": o["nom"], "revente": o["revente"], "jour": int(main.day) + randi_range(2, 4), "sur": o["sur"], "risque": o["risque"]})
	main.show_banner("Lot acheté : %s. Revente prévue dans quelques jours (%s)." % [o["nom"], main._usd(float(o["revente"]))])
	emp.refresh()


func _surplus_tab(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Le recel des surplus militaires (après la guerre)", 18, GOLD))
	if not surplus_on():
		c.add_child(main._wrap("À la fin de la guerre, l'armée liquide des montagnes de matériel. Ton garage et ton entrepôt pourront en profiter.", 12, MUTED))
		return
	c.add_child(main._wrap("Chaque matin, trois lots arrivent sur le marché. Ceux « en règle » rapportent peu mais sans risque. Les lots « de provenance douteuse » se revendent jusqu'à 2,5 fois leur prix… mais peuvent ressortir dans le dossier de Kane. Les véhicules passent par le garage, le reste par l'entrepôt.", 12, MUTED))
	for i in surplus_offers.size():
		var oi: int = i
		var o: Dictionary = surplus_offers[i]
		var lbl := "%s (%s) · achat %s → revente %s · %s" % [o["nom"], "garage" if o["lieu"] == "garage" else "entrepôt", main._usd(float(o["prix"])), main._usd(float(o["revente"])),
			"papiers en règle" if o["sur"] else "provenance douteuse (risque %d %%)" % int(float(o["risque"]) * 100)]
		if not bool(o["sur"]) and main.pol.has_contact("general"):
			lbl += " → faux papiers du général : %d %%" % int(float(o["risque"]) * 25)
		var b = main._btn(lbl, func(): buy_surplus(oi), 13)
		b.disabled = main.money < float(o["prix"]) or (o["lieu"] == "entrepot" and not main.warehouse_owned)
		if not bool(o["sur"]):
			b.add_theme_color_override("font_color", Color(1.0, 0.7, 0.4))
		c.add_child(b)
	for lot in surplus_stock:
		c.add_child(main._lbl("En stock : %s · revente le jour %d (%s)%s" % [lot["nom"], int(lot["jour"]), main._usd(float(lot["revente"])), "" if lot["sur"] else " · douteux"], 12, CREAM))


func save_data() -> Dictionary:
	return {"press": press, "resale": resale, "opa": opa, "tanker_cd": tanker_cd, "underworld": underworld, "runners": runners.keys(), "loans": loans,
		"borrowers": borrowers, "unions": unions, "army": army, "divert_cd": divert_cd,
		"surplus_offers": surplus_offers, "surplus_stock": surplus_stock}


func load_data(d: Dictionary) -> void:
	press = int(d.get("press", 0))
	resale = bool(d.get("resale", false))
	opa = float(d.get("opa", 0.0))
	tanker_cd = int(d.get("tanker_cd", 0))
	underworld = String(d.get("underworld", ""))
	runners = {}
	for k in d.get("runners", []):
		if E.DISTRICTS.has(String(k)):
			runners[String(k)] = true
	loans = []
	for l in d.get("loans", []):
		if typeof(l) == TYPE_DICTIONARY and l.has("du"):
			loans.append(l)
	var bw = d.get("borrowers", [])
	if typeof(bw) == TYPE_ARRAY and bw.size() > 0:
		borrowers = bw
	unions = []
	for u in d.get("unions", []):
		if UNIONS.has(String(u)):
			unions.append(String(u))
	army = bool(d.get("army", false))
	divert_cd = int(d.get("divert_cd", 0))
	surplus_offers = []
	for so in d.get("surplus_offers", []):
		if typeof(so) == TYPE_DICTIONARY and so.has("prix"):
			surplus_offers.append(so)
	surplus_stock = []
	for ss in d.get("surplus_stock", []):
		if typeof(ss) == TYPE_DICTIONARY and ss.has("revente"):
			surplus_stock.append(ss)
