extends Node
## Le grand chantier de Las Vegas (à partir de 1946) : un hôtel-casino construit en plusieurs étapes très chères,
## avec dépassements de budget, grèves, sabotages et un associé qui se sert dans la caisse. Une fois ouvert,
## il rapporte gros (propre et, si on écrème, sale) et peut encore s'agrandir.

const E := preload("res://scripts/empire_data.gd")
const P := preload("res://scripts/props.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const NAME := "LE MIRAGE D'OR"
const PARTNER := "Bernie « le Flamant » Seligman"
const STAGES := [
	{"nom": "Le terrain sur le Strip", "prix": 20000.0, "jours": 3, "info": "Vingt hectares de sable au sud de la ville, achetés à un éleveur qui ne pose pas de questions."},
	{"nom": "Le gros œuvre", "prix": 55000.0, "jours": 8, "info": "Béton, acier, climatisation : construire dans le désert coûte une fortune, et l'après-guerre manque de tout."},
	{"nom": "La salle de jeux", "prix": 45000.0, "jours": 6, "info": "Cent machines à sous, vingt tables, une salle des comptes sans fenêtre."},
	{"nom": "L'hôtel et la piscine", "prix": 40000.0, "jours": 6, "info": "Trois cents chambres, une piscine en forme de haricot et des palmiers en pot."},
	{"nom": "L'inauguration", "prix": 15000.0, "jours": 1, "info": "Les journalistes de Los Angeles, des starlettes, et une vedette en tête d'affiche."},
]
const STARS := {
	"crooner": {"nom": "Frankie Valetti, le crooner de Hoboken", "prix": 12000.0, "mult": 1.3},
	"soeurs":  {"nom": "Les Sœurs Lane et leur grand orchestre", "prix": 6000.0, "mult": 1.15},
	"comique": {"nom": "Dino Martell et son numéro comique", "prix": 9000.0, "mult": 1.22},
	"aucune":  {"nom": "Un orchestre de Los Angeles", "prix": 0.0, "mult": 1.0},
}
const UPGRADES := {
	"showroom": {"nom": "Showroom de 800 places", "prix": 30000.0, "jour": 450.0, "annee": 1948},
	"golf":     {"nom": "Parcours de golf et country-club", "prix": 45000.0, "jour": 500.0, "annee": 1951},
	"tour":     {"nom": "Tour de 15 étages (500 chambres en plus)", "prix": 90000.0, "jour": 1100.0, "annee": 1955},
	"neon":     {"nom": "Enseigne géante au néon (visible depuis l'autoroute)", "prix": 18000.0, "jour": 250.0, "annee": 1950},
	"convention": {"nom": "Centre de congrès", "prix": 70000.0, "jour": 800.0, "annee": 1959},
}

var main
var emp
var stage := 0                  # étapes terminées (5 = ouvert)
var building := false           # une étape est en cours
var stage_end := 0
var paused := false
var overrun := 0.0              # facture de dépassement à régler pour reprendre
var invested := 0.0
var skimmed := 0.0              # ce que l'associé s'est mis dans la poche
var partner_alive := true
var star := ""
var skim_on := false            # écrémage de la salle des comptes
var ups: Array = []
var today := 0.0
var ev_cd := 0
var permit := ""                # licence de jeu du comté de Clark : "" · "dossier" (instruction en cours) · "ok"
var permit_day := 0             # fin de l'instruction officielle


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _year() -> int:
	return int(main.cal_date()[0])


func is_open() -> bool:
	return stage >= STAGES.size()


func available() -> String:
	if _year() < 1946:
		return "à partir de 1946"
	if not emp.city_open("vegas"):
		return "ouvre d'abord Las Vegas (carte)"
	return ""


func stage_price() -> float:
	return float(STAGES[stage]["prix"]) + (float(STARS.get(star, {"prix": 0.0})["prix"]) if stage == 4 else 0.0)


func start_stage(dirty: bool) -> void:
	if is_open() or building or available() != "":
		return
	if stage == 4 and star == "":
		main.show_banner("Choisis d'abord la vedette de l'inauguration.")
		return
	if stage == 4 and permit != "ok":
		main.show_banner("Pas d'inauguration sans licence de jeu du comté de Clark.")
		return
	var cost := stage_price()
	if not _pay(cost, dirty):
		return
	building = true
	stage_end = _day() + int(STAGES[stage]["jours"])
	main.show_banner("Chantier du Mirage d'Or : « %s » commence (%d jours)." % [STAGES[stage]["nom"], int(STAGES[stage]["jours"])])
	if main.c3d != null:
		main.c3d.rebuild("vegas")
	emp.refresh()


func _pay(cost: float, dirty: bool) -> bool:
	if dirty:
		if main.dirty_cash() < cost:
			main.show_banner("Pas assez d'argent sale.")
			return false
		main.pay_dirty(cost)
		# du béton coulé avec de l'argent sale : ça blanchit, mais les fédéraux comptent les sacs de ciment
		emp.evidence = minf(100.0, float(emp.evidence) + cost / 20000.0)
	else:
		if main.money < cost:
			main.show_banner("Pas assez d'argent propre.")
			return false
		main.money -= cost
	main.book("vegas", -cost)
	invested += cost
	return true


func pay_overrun(dirty: bool) -> void:
	if overrun <= 0.0:
		return
	if _pay(overrun, dirty):
		overrun = 0.0
		paused = false
		main.show_banner("Le dépassement est réglé : le chantier reprend.")
		emp.refresh()


func pick_star(id: String) -> void:
	star = id
	emp.refresh()


func toggle_skim() -> void:
	skim_on = not skim_on
	emp.refresh()


func buy_up(id: String, dirty: bool) -> void:
	if ups.has(id) or not is_open():
		return
	if _pay(float(UPGRADES[id]["prix"]), dirty):
		ups.append(id)
		main.show_banner("%s ouvre au Mirage d'Or." % UPGRADES[id]["nom"])
		emp.refresh()


func income_clean() -> float:
	var v := 1600.0 * float(STARS.get(star, {"mult": 1.0})["mult"])
	for u in ups:
		v += float(UPGRADES[u]["jour"])
	return v


func on_day() -> String:
	today = 0.0
	if is_open():
		var g := income_clean() * randf_range(0.85, 1.15)
		var dirty_part := 0.0
		if skim_on:
			dirty_part = g * 0.35
			g -= dirty_part * 0.6           # on ne déclare plus tout
			emp.evidence = minf(100.0, float(emp.evidence) + 0.35)
		main.money += g
		main.book("vegas", g)
		if main.com != null:
			main.com.declare(g)
		if dirty_part > 0.0:
			main.money += dirty_part
			main.book("vegas", dirty_part)
			emp.dirty_income(dirty_part)
		if partner_alive:
			skimmed += (g + dirty_part) * 0.03
		today = g + dirty_part
		_partner_check()
		return "Mirage d'Or %s" % main._usd(today)
	if permit == "dossier" and _day() >= permit_day:
		_permit_verdict()
	if not building:
		return ""
	if paused:
		stage_end += 1
		return ""
	if partner_alive:
		skimmed += stage_price() * randf_range(0.01, 0.03)
	if _day() >= ev_cd and randf() < 0.22 and not main.ui["dialog"].visible:
		ev_cd = _day() + 3
		_event()
	_partner_check()
	if _day() >= stage_end and not paused:
		building = false
		stage += 1
		if is_open():
			_grand_opening()
		else:
			main.notif("progres", "🏗", "Mirage d'Or : « %s » terminé" % STAGES[stage - 1]["nom"], "Étape suivante : %s." % STAGES[stage]["nom"], "Chantier", func(): emp.open("strip"))
			if stage == 4 and permit != "ok":
				_permit_dialog()
		if main.c3d != null:
			main.c3d.rebuild("vegas")
	return ""


# ------------------------------------------------------------------ la licence de jeu
# avant l'inauguration, il faut la licence du comté de Clark : l'instruction officielle est longue et incertaine,
# une enveloppe au maire de Las Vegas règle tout en une soirée… presque toujours.

func bribe_price() -> float:
	var p := 12000.0
	if main.pol.has_contact("juge") or main.pol.has_contact("echevin"):
		p *= 0.75
	return snappedf(p, 500.0)


func _permit_dialog() -> void:
	if permit != "" or main.ui["dialog"].visible:
		return
	main._event_dialog("La licence de jeu", "Le Mirage d'Or est presque prêt, mais sans licence du comté de Clark, pas une roulette ne tournera. La commission promet d'« étudier le dossier »… dans trois semaines, et elle n'aime pas les noms qui finissent en -o.\n\nLe maire de Las Vegas, lui, dîne ce soir au Golden Nugget. Il paraît qu'il apprécie les enveloppes épaisses.", [
		["Glisser une enveloppe au maire (%s sale, 90 %%)" % main._usd(bribe_price()), func(): bribe_mayor()],
		["Déposer le dossier officiel (20 jours, 25 % de refus)", func(): file_permit()]])


func file_permit() -> void:
	if permit != "":
		return
	permit = "dossier"
	permit_day = _day() + 20
	main.show_banner("Le dossier de licence est déposé à la commission du comté de Clark : réponse dans 20 jours.")
	emp.refresh()


func bribe_mayor() -> void:
	if permit == "ok":
		return
	var cost := bribe_price()
	if main.dirty_cash() < cost:
		main.show_banner("Pas assez d'argent sale pour l'enveloppe.")
		if permit == "":
			file_permit()
		return
	main.pay_dirty(cost)
	main.book("corruption", -cost)
	var risk := 0.1 * (0.5 if main.pol.has_contact("juge") else 1.0)
	if randf() < risk:
		emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
		main.show_banner("Le maire a pris l'enveloppe… puis a eu peur d'un journaliste du Review-Journal. Licence toujours en attente, dossier fédéral +5.")
		if permit == "":
			file_permit()
	else:
		permit = "ok"
		main.show_banner("Le maire de Las Vegas a signé la licence de jeu entre le dessert et le cigare. Le Mirage d'Or peut ouvrir.")
	emp.refresh()


func _permit_verdict() -> void:
	if randf() < 0.25:
		permit = ""
		main.notif("alerte", "🎲", "Licence de jeu refusée", "La commission du comté de Clark parle d'« associations douteuses ». Il faut tout recommencer.", "Chantier", func(): emp.open("strip"))
	else:
		permit = "ok"
		main.notif("bon", "🎲", "Licence de jeu accordée", "La commission du comté de Clark dit oui au Mirage d'Or.", "Chantier", func(): emp.open("strip"))


func _event() -> void:
	var cost := stage_price()
	var roll := randi() % 4
	match roll:
		0:
			overrun = snappedf(cost * randf_range(0.2, 0.45), 100.0)
			main._event_dialog("Dépassement de budget", "L'entrepreneur pose la facture sur la table : « Le béton a doublé, le cuivre aussi, et mes gars veulent une prime pour la chaleur. » Il manque %s pour continuer « %s »." % [main._usd(overrun), STAGES[stage]["nom"]], [
				["Payer (argent propre)", func(): pay_overrun(false)],
				["Payer (argent sale)", func(): pay_overrun(true)],
				["Lui « expliquer » qu'il se trompe (50 %%, pression +10)", func(): _squeeze()],
				["Attendre (le chantier s'arrête)", func(): _halt()]])
		1:
			if main.pol.biz.has("syndicat"):
				main.show_banner("Grève des Teamsters sur le chantier ? Pas chez toi : le syndicat te doit tout.")
				return
			stage_end += 3
			main.notif("alerte", "🏗", "Grève des Teamsters", "Plus un camion de ciment ne rentre au Mirage d'Or : trois jours de retard.", "", Callable(), "strip_retard")
		2:
			var cast := "castellano"
			if emp.rivals.has(cast) and emp.rivals[cast]["alive"]:
				var trib := snappedf(cost * 0.15, 100.0)
				main._event_dialog("Le Strip a déjà des propriétaires", "%s fait savoir que « personne ne construit sur le Strip sans saluer la famille ». Un échafaudage s'est effondré cette nuit." % main.empire.boss_of(cast), [
					["Payer le salut (%s sale)" % main._usd(trib), func(): _tribute(trib)],
					["Envoyer des hommes garder le chantier (risque)", func(): _guard_site(cast)]])
			else:
				stage_end += 2
				main.notif("progres", "🏜", "Tempête de sable", "Le chantier du Mirage d'Or prend deux jours de retard.", "", Callable(), "strip_retard")
		_:
			var bm := snappedf(cost * 0.12, 100.0)
			main._event_dialog("Pénurie d'après-guerre", "Il n'y a plus d'acier pour les poutres. Un marchand de Reno en a, « tombé d'un train militaire », pour %s." % main._usd(bm), [
				["Acheter au marché noir (argent sale)", func(): _blackmarket(bm)],
				["Attendre les livraisons officielles (+4 jours)", func(): _wait(4)]])


func _halt() -> void:
	paused = true
	main.notif("alerte", "🏗", "Mirage d'Or à l'arrêt", "Dépassement de budget à régler dans l'onglet du chantier.", "Régler", func(): emp.open("strip"))


func _squeeze() -> void:
	main.heat = minf(100.0, float(main.heat) + 10.0)
	if randf() < 0.5:
		overrun = 0.0
		main.show_banner("L'entrepreneur a « revu ses calculs ». Le dépassement disparaît.")
	else:
		paused = true
		main.show_banner("L'entrepreneur a pris peur et a filé à Phoenix avec ses ouvriers : le chantier est à l'arrêt tant que le dépassement n'est pas payé.")


func _tribute(v: float) -> void:
	if main.dirty_cash() >= v:
		main.pay_dirty(v)
		main.book("vegas", -v)
		invested += v
		main.pol.rel["castellano"]["opinion"] = float(main.pol.rel["castellano"]["opinion"]) + 10.0
		main.show_banner("Castellano a reçu son salut. Les échafaudages tiennent debout.")
	else:
		_guard_site("castellano")


func _guard_site(r: String) -> void:
	var idle: Array = emp.men_at("libre")
	var pw: float = emp.power(idle)
	if pw > float(emp.rivals[r]["men"]) * 3.0 * randf_range(0.6, 1.2):
		emp.rivals[r]["men"] = maxf(0.0, float(emp.rivals[r]["men"]) - 2.0)
		main.show_banner("Les hommes de %s sont revenus de nuit : tes gars les attendaient. Le chantier continue." % E.RIVALS[r]["nom"])
	else:
		stage_end += 4
		for m in idle:
			if emp.dies(m, 0.15):
				emp._casualty(m, "en gardant le chantier de Las Vegas")
		main.notif("alerte", "🔥", "Sabotage au Mirage d'Or", "Un incendie ravage le chantier : quatre jours de retard.")


func _blackmarket(v: float) -> void:
	if main.dirty_cash() >= v:
		main.pay_dirty(v)
		main.book("vegas", -v)
		invested += v
		main.show_banner("L'acier « militaire » arrive de Reno. Personne ne demande d'où.")
	else:
		_wait(4)


func _wait(d: int) -> void:
	stage_end += d
	main.notif("progres", "🏗", "Mirage d'Or en retard", "Le chantier attend ses livraisons : %d jours de retard." % d, "", Callable(), "strip_retard")


func _partner_check() -> void:
	if not partner_alive or skimmed < 3000.0 or main.ui["dialog"].visible:
		return
	var found := randf() < (0.15 if main.pol.has_lt("comptable") else 0.05)
	if not found:
		return
	main._event_dialog("L'associé se sert", "%s, ton associé à Las Vegas, s'est fait construire une villa à Beverly Hills. Ton comptable a refait les calculs : %s du chantier et des recettes ont disparu dans ses poches." % [PARTNER, main._usd(skimmed)], [
		["Le faire disparaître dans le désert (récupère l'argent, pression +15)", func(): _partner_answer(0)],
		["Exiger qu'il rembourse la moitié", func(): _partner_answer(1)],
		["Fermer les yeux : il connaît tout le monde à Hollywood", func(): _partner_answer(2)]])


func _partner_answer(ch: int) -> void:
	match ch:
		0:
			main.money += skimmed
			partner_alive = false
			main.heat = minf(100.0, float(main.heat) + 15.0)
			emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
			main.headline("L'HOMME QUI A INVENTÉ LAS VEGAS ABATTU", "%s a été tué de neuf balles dans son salon de Beverly Hills. Le Mirage d'Or, lui, continue de tourner." % PARTNER)
		1:
			main.money += skimmed * 0.5
			main.show_banner("%s rend %s en jurant qu'il ne recommencera pas." % [PARTNER, main._usd(skimmed * 0.5)])
		_:
			main.show_banner("%s continue de se servir… et de remplir le Mirage de stars." % PARTNER)
	skimmed = 0.0
	emp.refresh()


func _grand_opening() -> void:
	var st: Dictionary = STARS.get(star, STARS["aucune"])
	main.headline("LE MIRAGE D'OR ILLUMINE LE DÉSERT", "Soirée d'ouverture sur le Strip : %s en tête d'affiche, des voitures jusqu'à Fremont Street, et un mystérieux propriétaire venu de Chicago." % st["nom"])
	main._event_dialog("Le Mirage d'Or est ouvert !", "Après %s investis, l'hôtel-casino ouvre ses portes.\n\nIl rapportera environ %s propres par jour. Tu peux activer l'écrémage de la salle des comptes : plus d'argent sale, plus d'attention des fédéraux. Et le Mirage peut encore grandir (showroom, golf, tour…)." % [main._usd(invested), main._usd(income_clean())], [["Que la fête commence", func(): pass]])
	main.play_sfx("cash")
	if main.succ != null:
		main.succ.unlock("mirage")


# ------------------------------------------------------------------ 3D : le chantier, puis l'hôtel, à Las Vegas

func build_3d(g: Node3D, x0: float) -> void:
	if stage == 0 and not building:
		return
	var base := Vector3(x0, 0, -38)
	var conc := P.mat(Color(0.75, 0.72, 0.66), 0.8)
	var steel := P.metal(Color(0.45, 0.3, 0.2))
	var floors := 0
	if stage >= 2:
		floors = 8
	elif stage == 1 or (stage == 0 and building):
		floors = 0 if stage == 0 else 3
	if stage < 5:
		# palissade, grue et squelette de béton
		P.box(g, Vector3(60, 2.0, 0.3), base + Vector3(0, 1.0, 16), P.mat(Color(0.6, 0.45, 0.3)))
		P.label(g, "CHANTIER · " + NAME, base + Vector3(0, 2.6, 16.3), 34, Color(1.0, 0.85, 0.4))
		for f in floors:
			P.box(g, Vector3(40, 0.4, 14), base + Vector3(0, 0.2 + f * 3.4, 0), conc)
			for px in [-19.0, -10.0, 0.0, 10.0, 19.0]:
				P.box(g, Vector3(0.5, 3.4, 0.5), base + Vector3(px, 1.9 + f * 3.4, 6.5), steel)
		var ch := maxf(12.0, floors * 3.4 + 8.0)
		P.box(g, Vector3(1.0, ch, 1.0), base + Vector3(24, ch / 2.0, 0), P.mat(Color(0.9, 0.7, 0.15)))
		P.box(g, Vector3(26, 0.8, 0.8), base + Vector3(16, ch, 0), P.mat(Color(0.9, 0.7, 0.15)))
		return
	# l'hôtel terminé : un bloc blanc, des fenêtres allumées et une enseigne géante
	var white := P.mat(Color(0.95, 0.93, 0.88), 0.6)
	var h := 26.0 + (20.0 if ups.has("tour") else 0.0)
	P.box(g, Vector3(40, h, 14), base + Vector3(0, h / 2.0, 0), white)
	var win := P.emissive(Color(1.0, 0.85, 0.55), 0.9)
	for f2 in int(h / 3.2):
		for k in 10:
			if randf() < 0.75:
				P.box(g, Vector3(2.2, 1.3, 0.1), base + Vector3(-17 + k * 3.8, 2.0 + f2 * 3.2, 7.05), win)
	P.box(g, Vector3(46, 4, 18), base + Vector3(0, 2, 10), P.mat(Color(0.85, 0.75, 0.55), 0.6))
	var neon_h := 18.0 if ups.has("neon") else 10.0
	P.label(g, NAME, base + Vector3(0, h + 3.0, 7.2), 120 if ups.has("neon") else 80, Color(1.0, 0.75, 0.2))
	P.box(g, Vector3(2, neon_h, 2), base + Vector3(-26, neon_h / 2.0, 14), P.emissive(Color(1.0, 0.35, 0.6), 1.5))
	P.light(g, base + Vector3(0, h + 4.0, 12), 40.0, Color(1.0, 0.75, 0.4), 4.0)
	# piscine
	P.box(g, Vector3(12, 0.1, 6), base + Vector3(-12, 0.06, 22), P.emissive(Color(0.25, 0.75, 0.95), 0.6))


# ------------------------------------------------------------------ l'onglet

func tab(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🏗 Le grand chantier de Las Vegas : %s" % NAME, 20, GOLD))
	c.add_child(main._wrap("Un hôtel-casino sur le Strip, construit en cinq étapes très chères. Paie en argent propre, ou en argent sale (ça blanchit… mais chaque tranche de 20 000 $ ajoute 1 point de preuve). Attends-toi aux dépassements, aux grèves, aux sabotages et à un associé, %s, qui se sert dans la caisse." % PARTNER, 12, MUTED))
	var why := available()
	if why != "" and stage == 0 and not building:
		c.add_child(main._lbl("🔒 " + why, 15, RED))
		return
	c.add_child(main._lbl("Investi jusqu'ici : %s" % main._usd(invested), 14, CREAM))
	for i in STAGES.size():
		var s: Dictionary = STAGES[i]
		var col := GREEN if i < stage else (GOLD if i == stage else MUTED)
		var st_txt := "✓ terminé" if i < stage else ("en cours, fin le jour %d" % stage_end if (i == stage and building) else "")
		c.add_child(main._lbl("%d. %s — %s  %s" % [i + 1, s["nom"], main._usd(float(s["prix"])), st_txt], 15, col))
		c.add_child(main._wrap("      " + String(s["info"]), 11, MUTED))
	if paused:
		c.add_child(main._lbl("⛔ Chantier arrêté : dépassement de %s à régler" % main._usd(overrun), 15, RED))
		var r0 := HBoxContainer.new()
		r0.add_child(main._btn("Payer (propre)", func(): pay_overrun(false), 13))
		r0.add_child(main._btn("Payer (sale)", func(): pay_overrun(true), 13))
		c.add_child(r0)
	if not is_open() and not building:
		if stage == 4:
			# la licence de jeu
			if permit == "ok":
				c.add_child(main._lbl("✓ Licence de jeu du comté de Clark accordée.", 14, GREEN))
			else:
				c.add_child(main._lbl("🎲 Licence de jeu : " + ("dossier à l'étude, réponse le jour %d" % permit_day if permit == "dossier" else "pas encore demandée"), 14, RED))
				var rp := HBoxContainer.new()
				rp.add_theme_constant_override("separation", 6)
				var bb = main._btn("Enveloppe au maire de Las Vegas · %s sale (90 %%)" % main._usd(bribe_price()), func(): bribe_mayor(), 12)
				bb.disabled = main.dirty_cash() < bribe_price()
				rp.add_child(bb)
				if permit == "":
					rp.add_child(main._btn("Déposer le dossier officiel (20 jours, 25 % de refus)", func(): file_permit(), 12))
				c.add_child(rp)
			c.add_child(main._lbl("Vedette de l'inauguration :", 14, GOLD))
			var rs := HBoxContainer.new()
			rs.add_theme_constant_override("separation", 6)
			for sid in STARS:
				var ss: String = sid
				var b = main._btn(("✓ " if star == sid else "") + "%s (%s, recettes ×%.2f)" % [STARS[sid]["nom"], main._usd(float(STARS[sid]["prix"])), float(STARS[sid]["mult"])], func(): pick_star(ss), 12)
				rs.add_child(b)
			c.add_child(rs)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		var cost := stage_price()
		var b1 = main._btn("Lancer « %s » · argent propre %s" % [STAGES[stage]["nom"], main._usd(cost)], func(): start_stage(false), 13)
		b1.disabled = main.money < cost or (stage == 4 and (star == "" or permit != "ok"))
		r.add_child(b1)
		var b2 = main._btn("· argent sale %s" % main._usd(cost), func(): start_stage(true), 13)
		b2.disabled = main.dirty_cash() < cost or (stage == 4 and (star == "" or permit != "ok"))
		r.add_child(b2)
		c.add_child(r)
	if is_open():
		c.add_child(HSeparator.new())
		c.add_child(main._lbl("Le Mirage d'Or est ouvert : ≈ %s propres par jour (hier : %s)" % [main._usd(income_clean()), main._usd(today)], 16, GREEN))
		var sk = main._btn(("✓ " if skim_on else "") + "Écrémer la salle des comptes (≈ 35 % des recettes en argent sale, preuves +0,35/jour)", func(): toggle_skim(), 13)
		c.add_child(sk)
		if not partner_alive:
			c.add_child(main._lbl("%s n'est plus là pour se servir." % PARTNER, 12, MUTED))
		c.add_child(main._lbl("Agrandissements", 15, GOLD))
		for uid in UPGRADES:
			var u: Dictionary = UPGRADES[uid]
			if not ups.has(uid) and _year() < int(u["annee"]) and not main.menu_all():
				continue
			var uu: String = uid
			var ru := HBoxContainer.new()
			ru.add_theme_constant_override("separation", 8)
			ru.add_child(main._fixed(main._lbl(("✓ " if ups.has(uid) else "") + String(u["nom"]), 13, GREEN if ups.has(uid) else CREAM), 420))
			ru.add_child(main._fixed(main._lbl("+%s/j" % main._usd(float(u["jour"])), 12, GREEN), 90))
			if not ups.has(uid):
				if _year() < int(u["annee"]):
					ru.add_child(main._lbl("🔒 dès %d" % int(u["annee"]), 12, MUTED))
				else:
					var bp = main._btn("Propre %s" % main._usd(float(u["prix"])), func(): buy_up(uu, false), 12)
					bp.disabled = main.money < float(u["prix"])
					ru.add_child(bp)
					var bd = main._btn("Sale", func(): buy_up(uu, true), 12)
					bd.disabled = main.dirty_cash() < float(u["prix"])
					ru.add_child(bd)
			c.add_child(ru)


func save_data() -> Dictionary:
	return {"stage": stage, "building": building, "stage_end": stage_end, "paused": paused, "overrun": overrun, "invested": invested, "skimmed": skimmed,
		"partner": partner_alive, "star": star, "skim_on": skim_on, "ups": ups, "ev_cd": ev_cd, "permit": permit, "permit_day": permit_day}


func load_data(d: Dictionary) -> void:
	stage = int(d.get("stage", 0))
	building = bool(d.get("building", false))
	stage_end = int(d.get("stage_end", 0))
	paused = bool(d.get("paused", false))
	overrun = float(d.get("overrun", 0.0))
	invested = float(d.get("invested", 0.0))
	skimmed = float(d.get("skimmed", 0.0))
	partner_alive = bool(d.get("partner", true))
	star = String(d.get("star", ""))
	skim_on = bool(d.get("skim_on", false))
	ups = []
	for u in d.get("ups", []):
		if UPGRADES.has(String(u)):
			ups.append(String(u))
	ev_cd = int(d.get("ev_cd", 0))
	# anciennes sauvegardes : un chantier déjà à l'inauguration (ou ouvert) garde sa licence
	permit = String(d.get("permit", "ok" if (stage >= 4 and building) or stage >= 5 else ""))
	permit_day = int(d.get("permit_day", 0))
