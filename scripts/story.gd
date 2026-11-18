extends Node
## La campagne en sept actes : du petit bar de 1930 au Parrain de l'Amérique, jusqu'à la fin des années 60, dans une seule partie, avec une fin, un bilan et une fin de partie possible.

const ED := preload("res://scripts/empire_data.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const ACTS := [
	{"titre": "Acte I — Le petit bar", "une": "UN NOUVEAU BAR CLANDESTIN SUR MAXWELL STREET",
		"texte": "Derrière la façade d'une épicerie fermée, un certain Joe's sert du gin « maison » aux ouvriers du quartier. La police assure ne rien savoir. Les familles du quartier, elles, ont déjà remarqué le nouveau venu.",
		"buts": [["argent", "Avoir 1 500 $ en caisse", 1500], ["verres", "Servir 150 verres", 150], ["hommes", "Réunir 4 hommes de main", 4], ["quartiers", "Contrôler un premier quartier", 1]],
		"prime": 300.0},
	{"titre": "Acte II — Le caïd du quartier", "une": "MAXWELL STREET A UN NOUVEAU PATRON",
		"texte": "Les commerçants de plusieurs rues paient désormais leur « protection » à la même famille. Dans les arrière-salles, on chuchote le nom du propriétaire de Joe's. Les familles rivales affûtent leurs couteaux.",
		"buts": [["quartiers", "Tenir 4 quartiers", 4], ["speakeasies", "Ouvrir 2 speakeasies", 2], ["facades", "Acheter une façade de blanchiment", 1], ["annexe", "Ouvrir le Salon Rouge ou un tripot", 1]],
		"prime": 800.0},
	{"titre": "Acte III — Le patron du Syndicat", "une": "GUERRE DES GANGS : CHICAGO RETIENT SON SOUFFLE",
		"texte": "Fusillades, camions détournés, cadavres dans la rivière : la presse parle d'un nouveau « Syndicat » qui dévore la ville quartier par quartier. À Detroit, de l'autre côté du lac, le whisky canadien attend preneur.",
		"buts": [["quartiers_chicago", "Tenir 7 quartiers à Chicago", 7], ["chefs", "Éliminer un chef rival", 1], ["fortune", "Amasser 10 000 $", 10000], ["detroit", "S'installer à Detroit", 1]],
		"prime": 2500.0},
	{"titre": "Acte IV — Le roi de Chicago", "une": "LE SYNDICAT TEND LA MAIN VERS NEW YORK",
		"texte": "Ses rivaux de Chicago tombent un à un. Les quais de Detroit lui obéissent. Et voilà qu'à New York, les vieilles familles s'inquiètent de voir arriver « l'homme de Chicago ».",
		"buts": [["rivaux_chicago", "Faire tomber toutes les familles de Chicago", 3], ["quartiers_detroit", "Tenir 4 quartiers à Detroit", 4], ["quartiers_newyork", "Tenir 3 quartiers à New York", 3], ["fortune", "Amasser 50 000 $", 50000]],
		"prime": 10000.0},
	{"titre": "Acte V — Le Syndicat national", "une": "LA GUERRE EST FINIE, LE SYNDICAT, LUI, CONTINUE",
		"texte": "Les GI rentrent au pays, les usines tournent à plein et l'Amérique a soif de tout. L'homme de Chicago s'assoit désormais à la table des grandes familles. À Washington, un sénateur du Tennessee commence à poser des questions.",
		"buts": [["commission", "Siéger à la Commission", 1], ["parrain", "Placer 50 000 $ sur le compte du Parrain", 50000], ["quartiers_newyork", "Tenir 6 quartiers à New York", 6], ["collection", "Posséder 4 objets de collection", 4]],
		"prime": 20000.0},
	{"titre": "Acte VI — Le Parrain de l'Amérique", "une": "LE PARRAIN DES TROIS VILLES DÉFIE LE SÉNAT",
		"texte": "Chromes, néons et rock'n'roll : l'argent coule à flots. Les casinos poussent dans le désert du Nevada et sur le Malecón de La Havane. Le FBI, lui, jure toujours que la Mafia n'existe pas.",
		"buts": [["fortune", "Amasser 150 000 $", 150000], ["parrain", "Placer 200 000 $ sur le compte du Parrain", 200000], ["quartiers", "Tenir 20 quartiers", 20], ["respect", "Atteindre 75 de respect", 75]],
		"prime": 50000.0},
	{"titre": "Acte VII — L'empire face aux Kennedy", "une": "LE NOUVEAU MINISTRE DE LA JUSTICE A UNE LISTE",
		"texte": "Un jeune président, son frère à la Justice, et une Amérique qui découvre à la télévision le mot « Cosa Nostra ». L'empire doit se moderniser — fonds de pension, Bahamas, autoroutes — ou mourir.",
		"buts": [["annees60", "Ouvrir 4 affaires des années 60", 4], ["fortune", "Amasser 400 000 $", 400000], ["parrain", "Placer 500 000 $ sur le compte du Parrain", 500000], ["respect", "Atteindre 80 de respect", 80]],
		"prime": 100000.0},
]
const LAST := 7                 # dernier acte : la partie continue jusqu'à la fin des années 60

# chaque acte a son époque : le calendrier avance plus ou moins vite pour que l'acte se termine vers la fin de son époque
const ERAS := {1: [1931, 12, 31], 2: [1933, 12, 31], 3: [1938, 12, 31], 4: [1945, 9, 2], 5: [1952, 12, 31], 6: [1959, 12, 31], 7: [1969, 12, 31]}
const ERA_NAMES := {1: "1930-1931", 2: "1932-1933", 3: "1934-1938", 4: "1939-1945", 5: "1946-1952", 6: "1953-1959", 7: "1960-1969"}
const EXPECT_DAYS := {1: 18, 2: 30, 3: 55, 4: 80, 5: 70, 6: 80, 7: 90}
# un acte ne peut pas se terminer avant cette date, même si ses objectifs sont remplis :
# la campagne suit l'Histoire (on ne peut pas être dans les années 60 en 1943)
const ACT_MIN_END := {1: [1931, 6, 1], 2: [1933, 6, 1], 3: [1938, 1, 1], 4: [1945, 5, 8], 5: [1952, 1, 1], 6: [1959, 1, 1], 7: [1969, 1, 1]}
# l'acte qui correspond à chaque époque (pour remettre une partie trop en avance à sa place)
const ACT_START := {1: [1930, 1, 1], 2: [1931, 6, 1], 3: [1933, 6, 1], 4: [1938, 1, 1], 5: [1945, 5, 8], 6: [1952, 1, 1], 7: [1959, 1, 1]}
var best_act := 1               # le plus loin atteint : pas de prime deux fois pour le même acte     # journées de jeu prévues par acte (≈ 15 h de campagne)

var main
var act_day := 0                # journée où l'acte en cours a commencé
var act := 1                    # 1 à 6 ; 7 = campagne terminée
var done: Array = []            # buts atteints de l'acte en cours
var sandbox := false            # après la victoire : partie sans fin
var game_over := ""             # raison de la fin de partie (vide si la partie continue)
var intro_shown := false
var ui := {}


func setup(m) -> void:
	main = m
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.anchor_right = 1.0
	dim.anchor_bottom = 1.0
	dim.visible = false
	layer.add_child(dim)
	ui["dim"] = dim
	var p = main._panel(layer)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -420
	p.offset_right = 420
	p.offset_top = -300
	p.offset_bottom = 300
	p.visible = false
	ui["end"] = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	ui["end_title"] = main._lbl("", 34, GOLD)
	ui["end_title"].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ui["end_title"])
	ui["end_text"] = main._wrap("", 16, CREAM, 800)
	v.add_child(ui["end_text"])
	v.add_child(HSeparator.new())
	ui["end_stats"] = main._wrap("", 15, CREAM, 800)
	v.add_child(ui["end_stats"])
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	ui["end_btns"] = h


func cal_pace() -> int:
	# jours de calendrier par journée de jeu : on vise la fin de l'époque de l'acte au bout du temps prévu
	if act > LAST or sandbox:
		return 7
	var e: Array = ERAS[act]
	var rem_cal: int = main.days_from_date(int(e[0]), int(e[1]), int(e[2])) - int(main.cal_days)
	if rem_cal <= 0:
		return 1                 # l'époque est finie mais l'acte non : le temps ralentit jusqu'à ce que tu le termines
	var elapsed := int(main.day) - act_day
	var rem_days := maxi(int(EXPECT_DAYS[act] * 0.3), int(EXPECT_DAYS[act]) - elapsed)
	return clampi(int(round(float(rem_cal) / float(rem_days))), 3, 40)


func act_data() -> Dictionary:
	return ACTS[clampi(act, 1, LAST) - 1]


func goal_value(id: String) -> int:
	var emp = main.empire
	match id:
		"argent":
			return int(main.money)
		"fortune":
			return int(main.total_cash())
		"verres":
			return int(main.obj_stat("verres"))
		"hommes":
			return emp.men.size()
		"quartiers":
			return emp.owned().size()
		"speakeasies", "facades":
			return int(main.obj_stat(id))
		"annexe":
			return 1 if (main.annex_level >= 2 or main.tripot) else 0
		"chefs":
			return int(main.stats.get("chefs", 0))
		"detroit":
			return 1 if emp.city_open("detroit") else 0
		"quartiers_chicago", "quartiers_detroit", "quartiers_newyork":
			var c: String = id.substr(10)
			var n := 0
			for k in emp.owned():
				if emp.city_of(k) == c:
					n += 1
			return n
		"commission":
			return 1 if main.dyn != null and String(main.dyn.commission) == "membre" else 0
		"annees60":
			return main.s60.owned.size() if main.s60 != null else 0
		"parrain":
			return int(emp.parrain)
		"collection":
			return emp.collection.size()
		"respect":
			return int(main.dyn.respect()) if main.dyn != null else 0
		"rivaux_chicago":
			var fallen := 0
			for r in emp.rivals:
				# les clans mineurs ne comptent pas : seules les grandes familles de Chicago
				if emp.rival_city(r) == "chicago" and not bool(ED.RIVALS[r].get("mineur", false)) and not emp.rivals[r]["alive"]:
					fallen += 1
			return fallen
	return 0


func tick() -> void:
	if game_over != "":
		return
	if not intro_shown:
		intro_shown = true
		if act <= LAST and not sandbox:
			_une(act_data())
	if act > LAST:
		return
	var ad := act_data()
	var all_ok := true
	for g in ad["buts"]:
		var gid: String = g[0]
		if done.has(gid):
			continue
		if goal_value(gid) >= int(g[2]):
			done.append(gid)
			main.play_sfx("chime")
			main.show_banner("Campagne : « %s » ✓" % g[1])
		else:
			all_ok = false
	if all_ok:
		if _too_early():
			if not waiting:
				waiting = true
				main.show_banner("Campagne : tous les objectifs de l'acte sont remplis ! L'acte se terminera le %s : d'ici là, consolide ton empire." % _min_end_text())
		else:
			waiting = false
			_next_act()
	_refresh_panel()


var waiting := false


func _too_early() -> bool:
	if not ACT_MIN_END.has(act):
		return false
	var d: Array = ACT_MIN_END[act]
	return not main._after(int(d[0]), int(d[1]), int(d[2]))


func _all_goals_done() -> bool:
	if act > LAST:
		return false
	for g in act_data()["buts"]:
		if not done.has(String(g[0])):
			return false
	return true


func _days_to_min_end() -> int:
	var d: Array = ACT_MIN_END[act]
	return maxi(0, int(main.days_from_date(int(d[0]), int(d[1]), int(d[2]))) - int(main.cal_days))


func _min_end_text() -> String:
	var d: Array = ACT_MIN_END[act]
	var months := ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"]
	return "%d %s %d" % [int(d[2]), months[int(d[1]) - 1], int(d[0])]


func era_act() -> int:
	# l'acte qui correspond à la date du calendrier
	var a := 1
	for k in ACT_START:
		var d: Array = ACT_START[k]
		if main._after(int(d[0]), int(d[1]), int(d[2])):
			a = maxi(a, int(k))
	return a


func _une(ad: Dictionary) -> void:
	main.headline(ad["une"], ad["texte"] + "\n\n" + String(ad["titre"]).to_upper())


func _next_act() -> void:
	var ad := act_data()
	var prime := float(ad["prime"]) * float(main.era_price_mult())
	if act < best_act:
		prime = 0.0                                   # acte déjà terminé une fois : pas de seconde prime
	main.money += prime
	main.book("primes", prime)
	main.empire.add_xp("quartier", 1.5 + act * 0.5)
	act += 1
	best_act = maxi(best_act, act)
	act_day = int(main.day)
	done = []
	main.play_sfx("cash")
	if act == 5:
		_victory_40s()
		return
	if act > LAST:
		victory()
		return
	main.show_banner("%s terminé ! Prime : %s." % [String(ad["titre"]).split(" — ")[0], main._usd(prime)])
	_une(act_data())


func _refresh_panel() -> void:
	if not main.ui.has("camp_title"):
		return
	if act > LAST:
		main.ui["camp_title"].text = "Campagne terminée — partie sans fin" if sandbox else "Campagne terminée"
		main.ui["camp_goals"].text = ""
		return
	var ad := act_data()
	main.ui["camp_title"].text = "%s (%s)" % [ad["titre"], ERA_NAMES[act]]
	var lines := []
	if waiting or (_all_goals_done() and _too_early()):
		# objectifs remplis mais le calendrier bloque : on affiche la date exacte du passage d'acte
		main.ui["camp_title"].text = "%s (%s) — objectifs remplis" % [ad["titre"], ERA_NAMES[act]]
		lines.append("⏳ L'acte se terminera le %s (dans %d jour(s) de calendrier)." % [_min_end_text(), _days_to_min_end()])
	for g in ad["buts"]:
		var gid: String = g[0]
		var ok := done.has(gid)
		var cur := mini(goal_value(gid), int(g[2]))
		lines.append(("✓ " if ok else "• ") + String(g[1]) + ("" if ok or int(g[2]) <= 1 else "  (%d / %d)" % [cur, int(g[2])]))
		if gid == "commission" and not ok and main.dyn != null:
			match String(main.dyn.commission):
				"exclu":
					var rd: int = main.dyn.readmit_day()
					lines.append("    ↳ exclu : réintégration dans La famille → Famille & Commission" + (" à partir du jour %d" % rd if rd > int(main.day) else "") + " (%s d'argent sale)" % main._usd(main.dyn.readmit_price()))
				"refus":
					lines.append("    ↳ demande à rejoindre la Commission dans La famille → Famille & Commission")
	if main.chrono != null:
		lines.append_array(main.chrono.wait_lines())   # objectifs facultatifs pendant l'attente
	main.ui["camp_goals"].text = "\n".join(lines)


# ------------------------------------------------------------------ fin de la campagne et fin de partie

func _bilan() -> String:
	var emp = main.empire
	var days := int(main.day)
	var lines := [
		"Le boss : %s" % emp.boss_name(),
		"Jours de règne : %d (jusqu'au %s)" % [days, main.date_text()],
		"Fortune : %s en caisse · %s sur le compte du Parrain · argent sale : %s" % [main._usd(main.money), main._usd(emp.parrain), main._usd(emp.dirty)],
		"Prestige du Parrain : %d (%d objet(s) de collection)" % [emp.parrain_score(), emp.collection.size()],
		"Quartiers tenus : %d (Chicago %d · Detroit %d · New York %d)" % [emp.owned(false).size(), goal_value("quartiers_chicago") + 1, goal_value("quartiers_detroit"), goal_value("quartiers_newyork")],
		"Hommes de main : %d · boss niveau %d" % [emp.men.size(), emp.level],
		"Verres servis : %d · chefs rivaux éliminés : %d" % [int(main.obj_stat("verres")), int(main.stats.get("chefs", 0))],
		"Procès : %d acquittement(s), %d condamnation(s)" % [int(main.stats.get("acquittements", 0)), int(emp.convictions)],
	]
	return "\n".join(lines)


func _victory_40s() -> void:
	# fin de la guerre : la partie continue dans les années 50 (même empire, mêmes hommes, même argent)
	_show_end("LE ROI DE CHICAGO", "Chicago est à toi, Detroit t'obéit et New York compte avec ta famille. La guerre est finie et l'Amérique entre dans une nouvelle ère.\n\nLa partie continue : l'acte V t'emmène dans l'après-guerre et les années 50, avec ton empire tel qu'il est.", GOLD,
		[["Continuer dans les années 50", func(): _continue_50s()], ["Partie sans fin", func(): _continue_sandbox()], ["Écran titre", func(): main.back_to_title()]])
	main.headline("LE ROI DE CHICAGO", "Ni la police, ni les fédéraux, ni les vieilles familles n'ont pu l'arrêter. L'homme de Maxwell Street règne désormais sur trois villes.")


func _continue_50s() -> void:
	act = 5
	act_day = int(main.day)
	done = []
	_hide_end()
	_refresh_panel()
	_une(act_data())
	main.show_banner("Acte V : l'après-guerre commence. Nouvelles voitures en vue !")


func victory() -> void:
	act = LAST + 1
	_show_end("LE PARRAIN DE L'AMÉRIQUE", "Quarante ans après l'ouverture d'un petit bar sur Maxwell Street, ta famille tient Chicago, Detroit et New York, siège à la Commission et dort sur une fortune. Les commissions du Sénat, Robert Kennedy et le FBI sont passés : personne n'a rien prouvé.\n\nTu as gagné la campagne !", GOLD,
		[["Continuer à régner (partie sans fin)", func(): _continue_sandbox()], ["Écran titre", func(): main.back_to_title()]])
	main.headline("LE PARRAIN DE L'AMÉRIQUE", "Les journaux l'appellent « l'homme qui a survécu à tout » : la Prohibition, la guerre, les fédéraux et les sénateurs.")


func retire_ending() -> void:
	act = LAST + 1
	_show_end("L'HOMME D'AFFAIRES RESPECTABLE", "Tu as tout vendu au bon moment : les tripots, les speakeasies, les camions. Il reste des casinos légaux, des immeubles, une fondation qui porte ton nom et une loge à l'opéra. Les fédéraux n'ont jamais rien pu prouver.\n\nFin « respectable » : tu as gagné, et tu as gardé les mains propres… officiellement.", GOLD,
		[["Continuer quand même (partie sans fin)", func(): _continue_sandbox()], ["Écran titre", func(): main.back_to_title()]])
	main.headline("UN GÉNÉREUX MÉCÈNE INAUGURE UNE AILE DE L'HÔPITAL", "Ancien patron d'un modeste bar de Maxwell Street, le philanthrope a remis un chèque record au maire, sous les applaudissements.")


func swiss_ending(text: String) -> void:
	act = LAST + 1
	_show_end("LA RETRAITE DORÉE", text, GOLD, [["Continuer quand même (partie sans fin)", func(): _continue_sandbox()], ["Écran titre", func(): main.back_to_title()]])


func _continue_sandbox() -> void:
	sandbox = true
	_hide_end()
	_refresh_panel()
	main.show_banner("Partie sans fin : ton empire continue de tourner.")


func lose(reason: String) -> void:
	game_over = reason
	_show_end("FIN DE PARTIE", reason, RED, [["Nouvelle partie", func(): main.start_new_after_loss()], ["Écran titre", func(): main.back_to_title()]])


func _show_end(title: String, text: String, col: Color, buttons: Array) -> void:
	ui["end_title"].text = title
	ui["end_title"].add_theme_color_override("font_color", col)
	ui["end_text"].text = text
	ui["end_stats"].text = "BILAN\n" + _bilan()
	for c in ui["end_btns"].get_children():
		c.queue_free()
	for b in buttons:
		ui["end_btns"].add_child(main._btn(b[0], b[1], 17))
	if main.suivi != null:
		main.suivi.note("👑", title)
		ui["end_btns"].add_child(main._btn("📖 La chronique de la famille", main.suivi.open_book, 17))
	ui["dim"].visible = true
	ui["end"].visible = true
	main.speed_mult = 0.0


func _hide_end() -> void:
	ui["dim"].visible = false
	ui["end"].visible = false
	main.speed_mult = 1.0


func save_data() -> Dictionary:
	return {"v": 2, "best": best_act, "act": act, "act_day": act_day, "done": done, "sandbox": sandbox, "game_over": game_over, "intro": intro_shown}


func load_data(d: Dictionary) -> void:
	act = clampi(int(d.get("act", 1)), 1, LAST + 1)
	best_act = maxi(act, int(d.get("best", act)))
	act_day = int(d.get("act_day", 0))
	done = []
	for g in d.get("done", []):
		done.append(String(g))
	sandbox = bool(d.get("sandbox", false))
	game_over = String(d.get("game_over", ""))
	intro_shown = bool(d.get("intro", false))
	if int(d.get("v", 1)) < 2 and act == 5 and game_over == "":
		# ancienne sauvegarde où la campagne était finie en 1945 : elle continue dans les années 50
		sandbox = false
		done = []


func after_load() -> void:
	if game_over != "":
		lose(game_over)
	best_act = maxi(best_act, act)
	# partie trop en avance sur l'Histoire (ancienne version) : on revient à l'acte de l'époque.
	# Une campagne terminée (victoire, retraite respectable, départ en Suisse : acte LAST + 1),
	# avec ou sans partie sans fin, n'est jamais ramenée en arrière.
	if game_over == "" and act > era_act() and act <= LAST:
		sandbox = false
		act = era_act()
		done = []
		waiting = false
		main.headline("LA CAMPAGNE SUIT L'HISTOIRE", "Ton empire est en avance sur son temps. La campagne reprend à l'%s : les primes des actes déjà gagnés ne seront pas versées deux fois." % String(act_data()["titre"]).split(" — ")[0].to_lower())
	_refresh_panel()
