extends Node
## L'ancien entrepôt de la 12e rue, vidé par le déménagement dans la brasserie industrielle.
## Le joueur le transforme, une fois pour toutes, en :
##   - QG de la famille (façade : Bellavista Olive Oil Import Co.) : huile d'olive importée chaque jour (argent propre),
##     loyauté des hommes et des capos en hausse, ambitions des lieutenants en baisse, réunions avec les autres familles
##     (opinion en hausse, rancune en baisse). Entretien : 1 000 $ d'argent sale par mois.
##   - Armurerie (façade : Chicago Rod & Gun, chasse et pêche) : armes volées à l'armée et importées d'Europe,
##     revendues contre de l'argent sale ; la boutique de façade rapporte un peu d'argent propre.

const P := preload("res://scripts/props.gd")
const PERSON := preload("res://scripts/person.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN_C := Color(0.55, 0.9, 0.5)

const UPKEEP := 1000.0              # QG : entretien mensuel, argent sale
const ARMY_CD := 5                  # jours entre deux vols au dépôt de l'armée
const ARMY_QTY := 12
const ARMY_RISK := 0.12             # la police militaire tombe sur le coup
const EU_QTY := 25
const EU_DAYS := 10
const EU_RISK := 0.125              # une caisse sur huit saisie par la douane
const MEET_CD := 30

var main
var emp
var mode := ""                      # "", "qg" ou "arm"
var since := 0                      # jour de la transformation
var upkeep_day := 0                 # prochain prélèvement de l'entretien du QG
var stock := 0                      # armes en réserve (armurerie)
var pending := {}                   # cargaison d'Europe en mer : {jour, qte}
var army_day := 0                   # prochain vol possible au dépôt
var meet_day := 0                   # prochaine réunion possible des familles
var meetings := 0
var sold := 0
var earned := 0.0


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _era() -> float:
	return float(main.era_price_mult())


func _y() -> float:
	var d: Array = main.cal_date()
	return float(d[0]) + (float(d[1]) - 1.0) / 12.0


func available() -> bool:
	return bool(main.warehouse_owned) and bool(main.brewery)


func convert_price() -> float:
	return snappedf(6000.0 * _era(), 100.0)


func gun_price() -> float:
	return snappedf(200.0 * _era(), 5.0)


func army_cost() -> float:
	return snappedf(1200.0 * _era(), 50.0)


func eu_cost() -> float:
	return snappedf(2000.0 * _era(), 50.0)


func meet_cost() -> float:
	return snappedf(1500.0 * _era(), 50.0)


func eu_open() -> bool:
	# pendant la guerre, plus personne ne vend d'armes en Europe pour l'Amérique
	var y := _y()
	return not (y >= 1939.7 and y < 1945.5)


# ------------------------------------------------------------------ la transformation

func convert_to(m: String) -> void:
	var dirty := m == "arm"                     # une armurerie se paie en liquide sale ; le QG passe par une société d'import
	if mode != "" or not available() or (main.dirty_cash() if dirty else main.money) < convert_price():
		return
	if dirty:
		main.pay_dirty(convert_price())
	else:
		main.money -= convert_price()
	main.book("achats", -convert_price())
	mode = m
	since = _day()
	upkeep_day = _day() + 30
	army_day = _day()
	meet_day = _day()
	main.xp_gain("investissement")
	main.play_sfx("cash")
	if m == "qg":
		main.headline("UNE MAISON D'IMPORT D'HUILE D'OLIVE S'INSTALLE SUR STATE STREET", "Bellavista Olive Oil Import Co. a repris l'ancienne distillerie de la 12e rue. Les voisins remarquent surtout les grosses berlines garées devant, et les messieurs qui n'achètent jamais d'huile.")
		main.show_banner("L'ancien entrepôt devient le QG de la famille : salle du conseil au fond, antichambre et bureaux de l'huilerie à l'avant.")
	else:
		main.headline("CHICAGO ROD & GUN OUVRE SES PORTES", "Fusils de chasse, cannes à pêche et cartouches : la nouvelle boutique de la 12e rue promet « tout pour le chasseur de l'Illinois ». L'arrière-boutique reste fermée au public.")
		main.show_banner("L'ancien entrepôt devient une armurerie : boutique de chasse et de pêche à l'avant, réserve et stand de tir à l'arrière.")
	_rebuild()
	main._refresh_office()


func _rebuild() -> void:
	if main.level0 == null:
		return
	if main.brand != null and String(main.brand.brand_name) != "":
		main.brand._sign()
	else:
		main._build_site()


func front_sign() -> String:
	if mode == "qg":
		return "IMPORT · EXPORT\nBellavista Olive Oil Co."
	if mode == "arm":
		return "CHICAGO ROD & GUN\narticles de chasse et de pêche"
	return ""


func mid_sign() -> String:
	if mode == "qg":
		return "BELLAVISTA OLIVE OIL IMPORT Co."
	if mode == "arm":
		return "RÉSERVÉ AU PERSONNEL"
	return ""


# ------------------------------------------------------------------ chaque jour

func on_day() -> String:
	if mode == "" or not available():
		return ""
	if mode == "qg":
		_qg_day()
	else:
		_arm_day()
	return ""


func _qg_day() -> void:
	# l'huile d'olive arrive toute seule de Sicile : la façade rapporte de l'argent propre
	var oil := snappedf(150.0 * _era() * randf_range(0.85, 1.15), 1.0)
	main.money += oil
	main.book("commerces", oil)
	earned += oil
	# les hommes se sentent chez eux : loyauté en hausse (les capos encore plus), ambitions en baisse
	var capo_ids := []
	if main.org != null:
		for c in main.org.capos:
			capo_ids.append(int(main.org.capos[c]))
	for m in emp.men:
		var up := 0.8 if capo_ids.has(int(m["id"])) else 0.4
		m["loyaute"] = minf(100.0, float(m["loyaute"]) + up)
	if main.pol != null:
		for role in main.pol.lts:
			var l: Dictionary = main.pol.lts[role]
			l["loyaute"] = minf(100.0, float(l.get("loyaute", 60.0)) + 0.3)
			l["ambition"] = maxf(0.0, float(l.get("ambition", 0.0)) - 0.6)
	if main.org != null:
		main.org.sotto_amb = maxf(0.0, float(main.org.sotto_amb) - 0.5)
	# l'entretien du QG, chaque mois, en liquide
	if _day() >= upkeep_day:
		upkeep_day = _day() + 30
		main.pay_dirty_first(UPKEEP)
		main.book("loyers", -UPKEEP)
		main.show_banner("QG de la famille : entretien du mois payé en liquide (−%s)." % main._usd(UPKEEP))


func _arm_day() -> void:
	# la boutique de chasse et de pêche : de vrais clients, de l'argent propre
	var shop := snappedf(70.0 * _era() * randf_range(0.7, 1.3), 1.0)
	main.money += shop
	main.book("commerces", shop)
	earned += shop
	# la cargaison d'Europe arrive
	if not pending.is_empty() and _day() >= int(pending.get("jour", 0)):
		var q := int(pending.get("qte", 0))
		pending = {}
		if randf() < EU_RISK:
			main.show_banner("Les douaniers ont ouvert les caisses « machines agricoles » venues d'Europe : toute la cargaison d'armes est saisie.")
			main.headline("SAISIE D'ARMES SUR LES QUAIS", "Des mitraillettes européennes cachées dans des caisses de pièces agricoles ont été découvertes par les douanes. Le destinataire reste introuvable.")
		else:
			stock += q
			main.show_banner("La cargaison d'Europe est arrivée à l'armurerie : %d armes de plus dans la réserve." % q)
	# les ventes discrètes de l'arrière-boutique, payées en argent sale
	if stock > 0:
		var n := mini(stock, randi_range(1, 4))
		var g := gun_price() * n * randf_range(0.9, 1.1)
		stock -= n
		sold += n
		main.money += g
		main.book("armes", g)
		emp.dirty_income(g)
		earned += g


func mission_lines() -> Array:
	var out: Array = []
	if mode == "arm" and not pending.is_empty():
		out.append("Armes d'Europe en mer · %d pièces · %s" % [int(pending.get("qte", 0)), main.arrive_txt(int(pending.get("jour", 0)))])
	return out


# ------------------------------------------------------------------ actions de l'armurerie

func steal_army() -> void:
	if mode != "arm" or _day() < army_day or main.dirty_cash() < army_cost():
		return
	main.pay_dirty(army_cost())
	main.book("armes", -army_cost())
	army_day = _day() + ARMY_CD
	if randf() < ARMY_RISK:
		main.heat = minf(100.0, float(main.heat) + 8.0)
		main._event_dialog("La police militaire", "Les MP attendaient le camion à la sortie du dépôt. Tes hommes ont filé à temps, mais les caisses sont perdues et le sergent-fourrier a disparu avec l'enveloppe.\n\nLa police a entendu parler de l'affaire (chaleur +8).", [["Tant pis", func(): pass]])
	else:
		stock += ARMY_QTY
		main.show_banner("Un sergent-fourrier a « égaré » %d armes au dépôt : elles sont dans la réserve de l'armurerie." % ARMY_QTY)
	main._refresh_office()


func order_europe() -> void:
	if mode != "arm" or not pending.is_empty() or not eu_open() or main.dirty_cash() < eu_cost():
		return
	main.pay_dirty(eu_cost())
	main.book("armes", -eu_cost())
	pending = {"jour": _day() + EU_DAYS, "qte": EU_QTY}
	main.show_banner("Commande passée à un marchand d'Anvers : %d armes en route, déclarées comme machines agricoles (arrivée dans %d jours)." % [EU_QTY, EU_DAYS])
	main._refresh_office()


# ------------------------------------------------------------------ la réunion des familles au QG

func _meet_targets() -> Array:
	var out := []
	for r in emp._alive_rivals():
		if emp.rival_known(r):
			out.append(r)
	return out


func hold_meeting() -> void:
	if mode != "qg" or _day() < meet_day or main.dirty_cash() < meet_cost():
		return
	var rs := _meet_targets()
	if rs.is_empty():
		return
	main.pay_dirty(meet_cost())
	main.book("famille", -meet_cost())
	meet_day = _day() + MEET_CD
	meetings += 1
	for r in rs:
		if main.pol != null and main.pol.rel.has(r):
			main.pol.rel[r]["opinion"] = minf(100.0, float(main.pol.rel[r].get("opinion", 0.0)) + 10.0)
		emp.rivals[r]["rancune"] = maxf(0.0, float(emp.rivals[r].get("rancune", 0.0)) - 25.0)
	main.reputation = minf(1.5, float(main.reputation) * 1.03)
	main.headline("RÉUNION AU SOMMET CHEZ UN IMPORTATEUR D'HUILE", "Une dizaine de limousines devant Bellavista Olive Oil, sur State Street. Officiellement, une « réunion de la chambre de commerce italienne ».")
	main._event_dialog("La réunion des familles", "Autour de la grande table du QG, %d familles ont écouté ce que tu avais à dire : partage des territoires, respect des livraisons, pas de sang dans les rues.\n\nOpinion de chaque famille +10, rancune −25, popularité de Joe's +3 %%." % rs.size(), [["Salute", func(): pass]])
	emp.refresh()
	main._refresh_office()


# ------------------------------------------------------------------ le Bureau (onglet Bâtiments)

func office(box: VBoxContainer) -> void:
	if not available():
		return
	var title := "🏚 L'ancien entrepôt de la 12e rue (vide)"
	if mode == "qg":
		title = "🎩 QG de la famille · Bellavista Olive Oil Import Co."
	elif mode == "arm":
		title = "🔫 Armurerie · Chicago Rod & Gun"
	box = main._fold(box, "ancien", title)
	if mode == "":
		box.add_child(main._wrap("Toute la production est partie dans la brasserie. Tu peux transformer l'ancien bâtiment, une fois pour toutes, pour %s :" % main._usd(convert_price()), 12, MUTED))
		var b1: Button = main._btn("🎩 En faire le QG de la famille · %s" % main._usd(convert_price()), func(): convert_to("qg"), 15)
		b1.disabled = main.money < convert_price()
		box.add_child(b1)
		box.add_child(main._wrap("Façade : Bellavista Olive Oil Import Co., qui vend chaque jour de l'huile d'olive importée (argent propre). Loyauté des hommes et des capos en hausse, ambitions des lieutenants en baisse. Réunions avec les autres familles (tous les %d jours) : opinion en hausse, rancune en baisse. Entretien : %s d'argent sale par mois." % [MEET_CD, main._usd(UPKEEP)], 12, MUTED))
		var b2: Button = main._btn_s("🔫 En faire une armurerie · %s" % main._usd(convert_price()), func(): convert_to("arm"), 15)
		b2.disabled = main.dirty_cash() < convert_price()
		box.add_child(b2)
		box.add_child(main._wrap("Façade : Chicago Rod & Gun, articles de chasse et de pêche (un peu d'argent propre). Dans l'arrière-boutique, des armes volées à l'armée ou importées d'Europe, revendues contre de l'argent sale (%s pièce)." % main._usd(gun_price()), 12, MUTED))
		return
	if mode == "qg":
		box.add_child(main._wrap("Huile d'olive importée chaque jour (argent propre). Hommes : loyauté +0,4 par jour (capos +0,8). Lieutenants : loyauté +0,3 et ambition −0,6 par jour. Entretien : %s d'argent sale par mois (prochain dans %d jours). Rapporté depuis l'ouverture : %s." % [main._usd(UPKEEP), maxi(0, upkeep_day - _day()), main._usd(earned)], 12, MUTED))
		var rs := _meet_targets()
		var mb: Button = main._btn("🍷 Réunir les familles au QG · %s d'argent sale" % main._usd(meet_cost()), hold_meeting, 15)
		mb.disabled = _day() < meet_day or main.dirty_cash() < meet_cost() or rs.is_empty()
		if rs.is_empty():
			mb.tooltip_text = "Aucune famille connue à inviter pour l'instant."
		elif _day() < meet_day:
			mb.tooltip_text = "Prochaine réunion possible dans %d jours." % (meet_day - _day())
		box.add_child(mb)
		var why := ""
		if rs.is_empty():
			why = "Aucune famille connue à inviter pour l'instant."
		elif _day() < meet_day:
			why = "Prochaine réunion possible dans %d jours." % (meet_day - _day())
		else:
			why = "%d familles invitées : opinion +10 et rancune −25 pour chacune, popularité +3 %%." % rs.size()
		box.add_child(main._wrap(why + " Réunions tenues : %d." % meetings, 12, MUTED))
		return
	box.add_child(main._wrap("Réserve : %d armes. L'arrière-boutique en écoule 1 à 4 par jour à %s pièce (argent sale) ; la boutique de chasse et de pêche rapporte un peu d'argent propre. Vendues : %d · rapporté : %s." % [stock, main._usd(gun_price()), sold, main._usd(earned)], 12, MUTED))
	var ab: Button = main._btn("🪖 Faire voler %d armes au dépôt de l'armée · %s d'argent sale" % [ARMY_QTY, main._usd(army_cost())], steal_army, 15)
	ab.disabled = _day() < army_day or main.dirty_cash() < army_cost()
	if _day() < army_day:
		ab.tooltip_text = "Prochain coup possible dans %d jours." % (army_day - _day())
	box.add_child(ab)
	box.add_child(main._wrap(("Prochain coup possible dans %d jours. " % (army_day - _day()) if _day() < army_day else "") + "Un sergent-fourrier se fait payer pour fermer les yeux. Risque : %d %% de tomber sur la police militaire (lot perdu, chaleur +8)." % int(ARMY_RISK * 100.0), 12, MUTED))
	var eb: Button = main._btn("🚢 Commander %d armes en Europe · %s d'argent sale" % [EU_QTY, main._usd(eu_cost())], order_europe, 15)
	eb.disabled = not pending.is_empty() or not eu_open() or main.dirty_cash() < eu_cost()
	if not pending.is_empty():
		eb.tooltip_text = "Une cargaison est déjà en mer."
	elif not eu_open():
		eb.tooltip_text = "La guerre ferme l'Europe : plus de commandes avant la paix."
	box.add_child(eb)
	var et := "Livraison en %d jours par cargo, déclarée comme machines agricoles. Une cargaison sur huit est saisie par la douane." % EU_DAYS
	if not pending.is_empty():
		et = "Une cargaison de %d armes est en mer : arrivée dans %d jours." % [int(pending.get("qte", 0)), maxi(0, int(pending.get("jour", 0)) - _day())]
	elif not eu_open():
		et = "La guerre ferme l'Europe : plus de commandes avant la paix."
	box.add_child(main._wrap(et, 12, MUTED))


# ------------------------------------------------------------------ le décor 3D, dans le repère de l'entrepôt
# (x de −5 à 5 ; façade sur State Street en z = 6 ; fond en z = −6, ou −14 avec l'agrandissement)

func dress(n: Node3D, ext: bool) -> void:
	if mode == "":
		return
	var g := Node3D.new()
	g.name = "Amenagement"
	n.add_child(g)
	var zb := -14.0 if ext else -6.0          # mur du fond
	var zm := -6.0 if ext else 0.0            # arche entre la salle du fond et la salle de devant
	var zf := 6.0
	if not ext:
		# une cloison basse avec une arche, pour séparer les deux salles
		var brick := P.tmat(Color(0.52, 0.28, 0.21), "brique")
		for x in [-4.4, 4.4]:
			P.box(g, Vector3(1.0, 4.6, 0.35), Vector3(x, 2.3, zm), brick)
		P.box(g, Vector3(9.8, 0.7, 0.35), Vector3(0, 4.45, zm), brick)
	var sg := P.label(g, mid_sign(), Vector3(0, 4.45 if not ext else 5.5, zm + 0.25), 40, Color(0.95, 0.88, 0.69))
	sg.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sg.pixel_size = 0.0075
	if mode == "qg":
		_dress_qg(g, zb, zm, zf, ext)
	else:
		_dress_arm(g, zb, zm, zf, ext)
	main._click_area(g, Vector3(0, 1.5, (zb + zf) / 2.0), Vector3(10.0, 3.0, zf - zb), func(): main.open_office("batiments"))


func _person(g: Node3D, p: Vector3, rot: float, coat: Color, kind := "gangster", hat := "fedora", weapon := "", seated := false) -> void:
	var pp = PERSON.new()
	g.add_child(pp)
	pp.setup(main, kind, coat, Color(0.1, 0.1, 0.1), hat)
	pp.state = "idle"
	pp.position = p
	pp.rotation.y = rot
	if weapon != "":
		pp.set_weapon(weapon)
	if seated:
		pp.sit(true)


func _chair(g: Node3D, p: Vector3, wood: Material, leather: Material, rot: float) -> void:
	var c := Node3D.new()
	c.position = p
	c.rotation.y = rot
	g.add_child(c)
	P.box(c, Vector3(0.5, 0.08, 0.5), Vector3(0, 0.48, 0), leather)
	P.box(c, Vector3(0.5, 0.6, 0.08), Vector3(0, 0.8, -0.22), leather)
	for lx in [-0.2, 0.2]:
		for lz in [-0.2, 0.2]:
			P.box(c, Vector3(0.05, 0.46, 0.05), Vector3(lx, 0.23, lz), wood)


func _dress_qg(g: Node3D, zb: float, zm: float, zf: float, ext: bool) -> void:
	var wood := P.mat(Color(0.28, 0.16, 0.09), 0.5)
	var wood_l := P.mat(Color(0.42, 0.26, 0.14), 0.6)
	var leather := P.mat(Color(0.35, 0.12, 0.08), 0.55)
	var rug := P.mat(Color(0.48, 0.11, 0.12), 0.95)
	var brass := P.metal(Color(0.8, 0.62, 0.3), 0.3)
	var zc := (zb + zm) / 2.0
	# ---- la salle du conseil : tapis rouge, grande table, fauteuil du Parrain, coffre, bar à liqueurs, carte de Chicago
	P.box(g, Vector3(7.0, 0.02, (zm - zb) - 1.6), Vector3(0, 0.11, zc), rug)
	P.box(g, Vector3(4.4, 0.1, 1.5), Vector3(0, 0.8, zc), wood)
	for lx in [-2.0, 2.0]:
		for lz in [-0.6, 0.6]:
			P.box(g, Vector3(0.12, 0.75, 0.12), Vector3(lx, 0.4, zc + lz), wood)
	for k in 3:
		var cx := -1.4 + k * 1.4
		_chair(g, Vector3(cx, 0.1, zc - 1.15), wood, leather, 0.0)
		_chair(g, Vector3(cx, 0.1, zc + 1.15), wood, leather, PI)
	# le fauteuil du Parrain, en bout de table
	var arm := Node3D.new()
	arm.position = Vector3(-2.85, 0.1, zc)
	arm.rotation.y = PI / 2.0
	g.add_child(arm)
	P.box(arm, Vector3(0.8, 0.45, 0.75), Vector3(0, 0.25, 0), leather)
	P.box(arm, Vector3(0.8, 1.2, 0.18), Vector3(0, 0.75, -0.32), leather)
	for ax in [-0.38, 0.38]:
		P.box(arm, Vector3(0.12, 0.35, 0.7), Vector3(ax, 0.6, 0), leather)
	# des verres, un cendrier, un dossier sur la table
	for k2 in 4:
		P.cyl(g, 0.04, 0.1, Vector3(-1.2 + k2 * 0.8, 0.9, zc + (0.35 if k2 % 2 == 0 else -0.35)), P.mat(Color(0.7, 0.5, 0.2), 0.1))
	P.cyl(g, 0.1, 0.03, Vector3(0.3, 0.86, zc), P.mat(Color(0.2, 0.2, 0.22), 0.4))
	P.box(g, Vector3(0.4, 0.02, 0.3), Vector3(-0.6, 0.86, zc - 0.1), P.mat(Color(0.85, 0.8, 0.65), 0.9))
	# le bureau à lampe verte, dans l'angle
	P.box(g, Vector3(1.8, 0.8, 0.9), Vector3(3.4, 0.5, zb + 1.3), wood)
	P.cyl(g, 0.04, 0.35, Vector3(3.9, 1.08, zb + 1.2), brass)
	P.box(g, Vector3(0.35, 0.12, 0.18), Vector3(3.9, 1.3, zb + 1.2), P.emissive(Color(0.2, 0.55, 0.3), 1.2))
	P.light(g, Vector3(3.9, 1.6, zb + 1.5), 3.5, Color(0.9, 1.0, 0.8), 0.9)
	_chair(g, Vector3(3.4, 0.1, zb + 2.2), wood, leather, PI)
	# le coffre-fort et le bar à liqueurs contre le mur du fond
	P.box(g, Vector3(0.9, 1.2, 0.8), Vector3(-4.1, 0.7, zb + 0.8), P.metal(Color(0.15, 0.16, 0.17), 0.4))
	var knob := P.cyl(g, 0.14, 0.05, Vector3(-4.1, 0.85, zb + 1.22), brass)
	knob.rotation.x = PI / 2.0
	P.box(g, Vector3(2.0, 1.6, 0.5), Vector3(-1.2, 0.9, zb + 0.55), wood_l)
	for b in 6:
		P.cyl(g, 0.05, 0.28, Vector3(-2.0 + b * 0.32, 1.84, zb + 0.55), P.mat([Color(0.5, 0.3, 0.1), Color(0.2, 0.35, 0.15), Color(0.6, 0.55, 0.4)][b % 3], 0.15))
	# la carte de Chicago sur un chevalet
	P.box(g, Vector3(0.06, 1.7, 0.06), Vector3(4.3, 0.95, zc + 1.6), wood)
	P.box(g, Vector3(0.06, 1.0, 1.4), Vector3(4.2, 1.5, zc + 1.6), P.mat(Color(0.88, 0.84, 0.68), 0.9))
	for pin in [Vector3(4.15, 1.7, zc + 1.3), Vector3(4.15, 1.4, zc + 1.9), Vector3(4.15, 1.2, zc + 1.5)]:
		P.sphere(g, 0.04, pin, P.mat(Color(0.8, 0.1, 0.1), 0.4))
	P.light(g, Vector3(0, 3.2, zc), 7.0, Color(1.0, 0.82, 0.55), 1.3)
	# les hommes autour de la table, un garde à l'arche
	_person(g, Vector3(-1.4, 0.1, zc - 1.0), 0.0, Color(0.16, 0.16, 0.18), "gangster", "fedora", "", true)
	_person(g, Vector3(0.0, 0.1, zc + 1.0), PI, Color(0.22, 0.2, 0.18), "gangster", "fedora", "", true)
	_person(g, Vector3(1.4, 0.1, zc - 1.0), 0.0, Color(0.12, 0.13, 0.16), "gangster", "", "", true)
	_person(g, Vector3(3.6, 0.1, zm - 0.6), PI * 0.85, Color(0.1, 0.1, 0.12), "gangster", "fedora", "thompson")
	# ---- l'antichambre et les bureaux de l'huilerie
	var zc2 := (zm + zf) / 2.0
	# parquet ciré dans tout le QG
	P.box(g, Vector3(9.6, 0.02, zf - zb - 0.4), Vector3(0, 0.105, (zb + zf) / 2.0), P.tmat(Color(0.46, 0.27, 0.14), "planche", 1.4, 0.45))
	# deux canapés et une table basse
	for sx in [-3.6, -1.6]:
		P.box(g, Vector3(1.6, 0.45, 0.8), Vector3(sx, 0.33, zc2 - 1.0), leather)
		P.box(g, Vector3(1.6, 0.55, 0.2), Vector3(sx, 0.75, zc2 - 1.35), leather)
	P.box(g, Vector3(1.2, 0.4, 0.6), Vector3(-2.6, 0.3, zc2 + 0.1), wood)
	# le bureau de la secrétaire, sa machine à écrire, le standard téléphonique
	P.box(g, Vector3(1.6, 0.8, 0.8), Vector3(1.4, 0.5, zc2 - 0.6), wood_l)
	P.box(g, Vector3(0.45, 0.18, 0.35), Vector3(1.3, 1.0, zc2 - 0.6), P.mat(Color(0.08, 0.08, 0.09), 0.4))
	_person(g, Vector3(1.4, 0.1, zc2 - 1.3), 0.0, Color(0.35, 0.18, 0.22), "passant", "", "", true)
	P.box(g, Vector3(0.5, 1.6, 1.4), Vector3(-4.5, 0.9, zm + 1.4), P.mat(Color(0.2, 0.15, 0.1), 0.6))
	for jk in 12:
		P.sphere(g, 0.04, Vector3(-4.23, 0.9 + int(jk / 4) * 0.3, zm + 0.9 + (jk % 4) * 0.33), brass)
	# les caisses d'huile d'olive et les bidons verts, près de la porte
	var crate := P.tmat(Color(0.52, 0.38, 0.22), "planche", 1.0)
	for k3 in 5:
		P.box(g, Vector3(0.9, 0.7, 0.7), Vector3(2.6 + (k3 % 2) * 1.0, 0.45 + int(k3 / 2) * 0.72, zf - 1.6), crate)
	var cl := P.label(g, "OLIO D'OLIVA\nBELLAVISTA · PALERMO", Vector3(3.1, 0.6, zf - 1.22), 22, Color(0.2, 0.32, 0.12))
	cl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	cl.pixel_size = 0.004
	for k4 in 6:
		P.cyl(g, 0.18, 0.45, Vector3(2.1 + k4 * 0.42, 0.33, zf - 2.6), P.metal(Color(0.2, 0.38, 0.18), 0.45))
	P.light(g, Vector3(0, 3.2, zc2), 7.0, Color(1.0, 0.85, 0.6), 1.2)
	# deux gardes à l'entrée
	_person(g, Vector3(-2.6, 0.1, zf - 0.6), 0.0, Color(0.13, 0.13, 0.15), "gangster", "fedora", "revolver")
	_person(g, Vector3(2.6, 0.1, zf + 0.9), 0.2, Color(0.18, 0.17, 0.16), "gangster", "fedora", "")


func _dress_arm(g: Node3D, zb: float, zm: float, zf: float, ext: bool) -> void:
	var wood := P.mat(Color(0.3, 0.2, 0.12), 0.6)
	var steel := P.metal(Color(0.12, 0.12, 0.13), 0.35)
	var olive := P.mat(Color(0.3, 0.34, 0.2), 0.8)
	var conc := P.mat(Color(0.45, 0.44, 0.42), 0.95)
	var zc := (zb + zm) / 2.0
	# ---- l'armurerie secrète : sol de béton, râtelier mural, établi, caisses de munitions, stand de tir
	P.box(g, Vector3(9.6, 0.02, (zm - zb) - 0.4), Vector3(0, 0.11, zc), conc)
	P.box(g, Vector3(8.0, 1.8, 0.12), Vector3(0, 1.6, zb + 0.35), wood)
	for k in 14:
		var gx := -3.6 + k * 0.55
		P.box(g, Vector3(0.07, 1.25, 0.08), Vector3(gx, 1.6, zb + 0.48), steel)
		P.box(g, Vector3(0.09, 0.35, 0.1), Vector3(gx, 1.05, zb + 0.48), wood)
	# l'établi et son étau, des outils
	P.box(g, Vector3(2.6, 0.12, 0.9), Vector3(-2.9, 0.9, zb + 1.6), wood)
	for lx in [-4.0, -1.8]:
		P.box(g, Vector3(0.1, 0.8, 0.8), Vector3(lx, 0.5, zb + 1.6), wood)
	P.box(g, Vector3(0.3, 0.25, 0.25), Vector3(-2.0, 1.08, zb + 1.4), steel)
	P.box(g, Vector3(1.0, 0.05, 0.08), Vector3(-3.2, 0.98, zb + 1.6), steel)
	_person(g, Vector3(-2.9, 0.1, zb + 2.4), PI, Color(0.32, 0.28, 0.22), "ouvrier", "cap")
	# les caisses de munitions vert olive
	for k2 in 6:
		P.box(g, Vector3(0.8, 0.5, 0.55), Vector3(2.4 + (k2 % 3) * 0.85, 0.36 + int(k2 / 3) * 0.52, zb + 1.0), olive)
	var al := P.label(g, "U.S. ARMY · CAL .45", Vector3(3.25, 0.4, zb + 1.3), 22, Color(0.9, 0.88, 0.75))
	al.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	al.pixel_size = 0.004
	# le stand de tir : un comptoir, une cible au fond, un tireur
	var lane_z := zm - 1.0
	P.box(g, Vector3(0.12, 1.0, 1.2), Vector3(-0.6, 0.6, lane_z), wood)
	P.box(g, Vector3(0.08, 1.2, 0.9), Vector3(4.6, 1.3, lane_z), P.mat(Color(0.9, 0.88, 0.8), 0.9))
	for ring in 3:
		var rc := P.cyl(g, 0.38 - ring * 0.12, 0.02, Vector3(4.5 - ring * 0.01, 1.35, lane_z), P.mat(Color(0.1, 0.1, 0.1) if ring % 2 == 0 else Color(0.9, 0.88, 0.8), 0.9))
		rc.rotation.z = PI / 2.0
	P.box(g, Vector3(5.0, 0.03, 0.06), Vector3(2.0, 0.12, lane_z - 0.6), P.mat(Color(0.8, 0.65, 0.15), 0.6))
	P.box(g, Vector3(5.0, 0.03, 0.06), Vector3(2.0, 0.12, lane_z + 0.6), P.mat(Color(0.8, 0.65, 0.15), 0.6))
	_person(g, Vector3(-1.1, 0.1, lane_z), PI / 2.0, Color(0.15, 0.15, 0.17), "gangster", "fedora", "thompson")
	if ext:
		# la berline blindée, plaques d'acier rivetées, qu'on prépare pour les livraisons
		P.sedan(g, Vector3(1.6, 0.1, zb + 3.0), Color(0.12, 0.13, 0.14), 0.0)
		for px in [0.6, 2.6]:
			P.box(g, Vector3(0.9, 0.5, 0.04), Vector3(px, 0.9, zb + 3.92), steel)
	P.light(g, Vector3(0, 3.2, zc), 7.0, Color(1.0, 0.85, 0.65), 1.2)
	# ---- la boutique de chasse et de pêche
	var zc2 := (zm + zf) / 2.0
	P.box(g, Vector3(9.6, 0.02, (zf - zm) - 0.4), Vector3(0, 0.105, zc2), P.tmat(Color(0.55, 0.42, 0.26), "planche", 1.2, 0.7))
	var glass := P.mat(Color(0.7, 0.85, 0.95, 0.3), 0.1)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# le comptoir vitré
	P.box(g, Vector3(3.6, 0.9, 0.8), Vector3(1.6, 0.55, zc2 - 0.4), wood)
	P.box(g, Vector3(3.6, 0.1, 0.8), Vector3(1.6, 1.05, zc2 - 0.4), glass)
	for k3 in 5:
		P.box(g, Vector3(0.4, 0.06, 0.15), Vector3(0.2 + k3 * 0.7, 0.95, zc2 - 0.4), P.mat(Color(0.75, 0.6, 0.25), 0.5))
	_person(g, Vector3(1.6, 0.1, zc2 - 1.2), 0.0, Color(0.38, 0.3, 0.2), "passant", "")
	# le râtelier des fusils de chasse, sur le mur ouest
	P.box(g, Vector3(0.12, 1.6, (zf - zm) - 3.0), Vector3(-4.75, 1.4, zc2 - 0.6), wood)
	for k4 in 6:
		P.box(g, Vector3(0.06, 1.3, 0.07), Vector3(-4.62, 1.4, zm + 1.2 + k4 * 0.5), P.mat(Color(0.35, 0.22, 0.12), 0.5))
	# le présentoir de cannes à pêche
	for k5 in 5:
		P.cyl(g, 0.02, 2.4, Vector3(-1.6 + k5 * 0.2, 1.3, zf - 2.2), P.mat(Color(0.75, 0.68, 0.45), 0.6))
	P.box(g, Vector3(1.2, 0.2, 0.4), Vector3(-1.2, 0.2, zf - 2.2), wood)
	# l'étal de cartouches
	P.box(g, Vector3(1.4, 0.7, 0.6), Vector3(3.6, 0.45, zf - 1.5), wood)
	for k6 in 8:
		P.box(g, Vector3(0.25, 0.12, 0.18), Vector3(3.1 + (k6 % 4) * 0.32, 0.86, zf - 1.65 + int(k6 / 4) * 0.25), P.mat([Color(0.7, 0.15, 0.1), Color(0.15, 0.3, 0.55)][k6 % 2], 0.6))
	P.light(g, Vector3(0, 3.2, zc2), 7.0, Color(1.0, 0.88, 0.65), 1.2)
	# deux clients, un chasseur et un pêcheur
	_person(g, Vector3(0.6, 0.1, zc2 + 0.6), PI, Color(0.35, 0.3, 0.18), "passant", "cap")
	_person(g, Vector3(-1.6, 0.1, zf - 1.2), PI * 0.9, Color(0.28, 0.32, 0.36), "passant", "fedora")


# ------------------------------------------------------------------ sauvegarde

func save_data() -> Dictionary:
	return {"mode": mode, "since": since, "upkeep_day": upkeep_day, "stock": stock, "pending": pending, "army_day": army_day,
		"meet_day": meet_day, "meetings": meetings, "sold": sold, "earned": earned}


func load_data(d: Dictionary) -> void:
	mode = String(d.get("mode", ""))
	since = int(d.get("since", 0))
	upkeep_day = int(d.get("upkeep_day", 0))
	stock = int(d.get("stock", 0))
	var pd = d.get("pending", {})
	pending = pd if typeof(pd) == TYPE_DICTIONARY else {}
	army_day = int(d.get("army_day", 0))
	meet_day = int(d.get("meet_day", 0))
	meetings = int(d.get("meetings", 0))
	sold = int(d.get("sold", 0))
	earned = float(d.get("earned", 0.0))
