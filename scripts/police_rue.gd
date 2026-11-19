extends Node
## Les voitures de police et du FBI qui passent sur State Street prennent un sens :
##  - la planque du FBI : une berline noire garée en face de Joe's, deux agents dans une chambre de la pension Lorraine
##    (la fenêtre reste allumée jour et nuit). Pendant la planque, le Salon Rouge, le tripot et le casino font monter
##    la pression deux fois plus vite. On ferme tout le temps qu'ils partent, ou on envoie un homme faire diversion.
##  - la patrouille qui tombe sur une livraison devant Joe's (avant 1933) : pression, voire caisses saisies ;
##    avec la protection achetée, l'agent fait un signe de la main.
##  - cliquer sur une voiture de police qui passe : glisser une enveloppe à l'agent (le FBI, lui, ne se corrompt pas).
##  - les courses-poursuites : parfois un de tes hommes (après un racket ou un braquage raté), parfois un homme d'une
##    famille rivale (arrêté, sa famille affaiblie) ; la Gazette en parle le lendemain.

const P := preload("res://scripts/props.gd")
const D := preload("res://scripts/data.gd")
const E := preload("res://scripts/empire_data.gd")
const PERSON := preload("res://scripts/person.gd")

const ROOM := Vector3(4.0, 0, 15.5)       # la chambre de la pension Lorraine, en face de Joe's (x 1-7, z 12,5-18,5)
const CAR_POS := Vector3(9.0, 0, 15.6)    # la berline, sur le parking de la pension, capot tourné vers Joe's
const LOT_X0 := 7.6                      # le parking de la pension Lorraine (x 7,6 → 20,2 ; z 12,4 → 18,6)
const LOT_X1 := 20.2

var main
var emp
var active := false
var until_day := 0
var lay_low := false                      # Salon Rouge, tripot et casino fermés le temps de la planque
var next_day := 20                        # pas de planque avant ce jour
var stakeouts := 0
var cops_off := false                     # les flics de la protection ont décampé pendant la planque
var raid_day := -1                        # descente du FBI prévue sur les flics restés à leur poste
var raid_hour := 0.0
var env_day := -1                         # prochaine enveloppe possible
var pending_news: Array = []              # [titre, texte] publiés le lendemain
var node: Node3D
var watch: Node3D                         # ce qui n'existe que pendant la planque (agents, voiture, étiquette)
var win_mat: StandardMaterial3D
var tag: Label3D
var _t := 0.0


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _era() -> float:
	return float(main.era_price_mult())


func feds() -> String:
	# avant 1935, le Bureau of Investigation ; ensuite le FBI
	return "le FBI" if int(main.cal_date()[0]) >= 1935 else "les fédéraux"


func agent_name() -> String:
	if emp != null and bool(emp.fed_active):
		return "l'" + E.FED_AGENT
	return "un agent du Bureau"


# ------------------------------------------------------------------ ce que les autres systèmes interrogent

func lying_low() -> bool:
	return active and lay_low


func cops_away() -> bool:
	return active and cops_off


func heat_x() -> float:
	return 2.0 if active and not lay_low else 1.0


# ------------------------------------------------------------------ 3D : la pension Lorraine (toujours là) et la planque

func _process(delta: float) -> void:
	if main == null or main.level0 == null or bool(main.in_title or main.booting):
		return
	if node == null or not is_instance_valid(node):
		_build()
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	_refresh_watch()


func _build() -> void:
	node = Node3D.new()
	node.name = "PensionLorraine"
	node.position = ROOM
	main.level0.add_child(node)
	var brick := P.tmat(Color(0.5, 0.3, 0.22), "brique", 1.0)
	var stone := P.mat(Color(0.75, 0.7, 0.6), 0.85)
	var floor_m := P.tmat(Color(0.45, 0.3, 0.18), "planche", 1.2, 0.6)
	var paper := P.mat(Color(0.62, 0.55, 0.4), 0.9)
	var wood := P.mat(Color(0.32, 0.2, 0.12), 0.6)
	# en coupe, comme les autres bâtiments : murs hauts côté rue (nord) et à l'ouest, murets côté caméra
	P.box(node, Vector3(6.0, 0.12, 6.0), Vector3(0, 0.16, 0), floor_m)
	# mur nord, percé d'une fenêtre qui donne sur Joe's
	P.box(node, Vector3(1.9, 3.4, 0.25), Vector3(-2.05, 1.7, -2.9), brick)
	P.box(node, Vector3(1.9, 3.4, 0.25), Vector3(2.05, 1.7, -2.9), brick)
	P.box(node, Vector3(2.2, 1.0, 0.25), Vector3(0, 0.5, -2.9), brick)
	P.box(node, Vector3(2.2, 1.1, 0.25), Vector3(0, 2.85, -2.9), brick)
	P.box(node, Vector3(2.4, 0.12, 0.4), Vector3(0, 1.0, -2.85), stone)
	win_mat = P.emissive(Color(1.0, 0.8, 0.45), 0.0)
	win_mat.albedo_color = Color(0.12, 0.13, 0.18)
	P.box(node, Vector3(2.2, 1.3, 0.06), Vector3(0, 1.65, -2.9), win_mat)
	for st in 2:
		P.box(node, Vector3(0.06, 1.3, 0.1), Vector3(-0.37 + st * 0.74, 1.65, -2.87), wood)
	P.box(node, Vector3(6.3, 0.25, 0.4), Vector3(0, 3.5, -2.9), stone)
	# mur ouest haut, murets sud et est
	P.box(node, Vector3(0.25, 3.4, 6.0), Vector3(-2.9, 1.7, 0), brick)
	P.box(node, Vector3(6.0, 1.0, 0.2), Vector3(0, 0.5, 2.9), brick)
	P.box(node, Vector3(0.2, 1.0, 6.0), Vector3(2.9, 0.5, 0), brick)
	# papier peint fatigué, lit de fer, table, lavabo, portemanteau
	P.box(node, Vector3(0.04, 2.2, 5.5), Vector3(-2.76, 1.4, 0), paper)
	P.box(node, Vector3(1.0, 0.45, 2.0), Vector3(2.1, 0.45, 1.6), P.mat(Color(0.88, 0.86, 0.8), 0.9))
	P.box(node, Vector3(1.05, 0.9, 0.06), Vector3(2.1, 0.6, 0.58), P.metal(Color(0.2, 0.2, 0.22), 0.5))
	P.box(node, Vector3(1.0, 0.06, 0.7), Vector3(-1.6, 0.8, 0.8), wood)
	for lx in [-2.0, -1.2]:
		P.box(node, Vector3(0.06, 0.68, 0.06), Vector3(lx, 0.46, 0.8), wood)
	P.box(node, Vector3(0.5, 0.15, 0.4), Vector3(-2.5, 1.0, -1.8), P.mat(Color(0.92, 0.92, 0.9), 0.3))
	var sg := P.label(node, "PENSION LORRAINE\nchambres à la semaine", Vector3(0, 3.95, -2.9), 30, Color(0.95, 0.88, 0.7))
	sg.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sg.pixel_size = 0.006
	main._click_area(node, Vector3(0, 1.5, 0), Vector3(6.0, 3.0, 6.0), _on_click_room)
	_build_lot()
	watch = null
	_refresh_watch()


func _build_lot() -> void:
	# le parking des clients de la pension, à côté : quelques voitures, et la place du FBI quand il se planque
	var lot := Node3D.new()
	lot.name = "ParkingLorraine"
	lot.position = -ROOM
	node.add_child(lot)
	var asphalt := P.tmat(Color(0.19, 0.18, 0.18), "asphalte", 3.0)
	var white := P.mat(Color(0.85, 0.85, 0.8), 0.6)
	var cx := (LOT_X0 + LOT_X1) / 2.0
	P.box(lot, Vector3(LOT_X1 - LOT_X0, 0.06, 6.2), Vector3(cx, 0.03, 15.5), asphalt)
	for k in 6:
		P.box(lot, Vector3(0.1, 0.02, 4.4), Vector3(LOT_X0 + 0.1 + k * 2.6, 0.07, 16.2), white)
	# bordure et petite haie côté brasserie, poteaux d'éclairage
	P.box(lot, Vector3(LOT_X1 - LOT_X0, 0.25, 0.25), Vector3(cx, 0.12, 18.5), P.mat(Color(0.6, 0.58, 0.52), 0.9))
	P.box(lot, Vector3(LOT_X1 - LOT_X0 - 0.4, 0.7, 0.5), Vector3(cx, 0.45, 18.9), P.mat(Color(0.14, 0.3, 0.15), 0.95))
	P.box(lot, Vector3(0.25, 0.25, 6.0), Vector3(LOT_X1 - 0.1, 0.12, 15.5), P.mat(Color(0.6, 0.58, 0.52), 0.9))
	# l'entrée depuis State Street : le trottoir abaissé, et l'enseigne
	P.box(lot, Vector3(2.6, 0.03, 3.0), Vector3(18.8, 0.16, 10.6), asphalt)
	P.cyl(lot, 0.07, 3.2, Vector3(17.2, 1.75, 12.6), P.mat(Color(0.12, 0.12, 0.12), 0.5))
	P.box(lot, Vector3(2.2, 0.8, 0.1), Vector3(17.2, 3.3, 12.6), P.mat(Color(0.1, 0.18, 0.32), 0.6))
	var sl := P.label(lot, "PENSION LORRAINE\nPARKING CLIENTS", Vector3(17.2, 3.3, 12.67), 26, Color(0.95, 0.9, 0.7))
	sl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sl.pixel_size = 0.005
	main.shop_neons.append({"label": sl, "col": Color(2.2, 1.9, 1.2), "flick": false})
	# des voitures de clients (la première place, côté pension, reste libre pour la berline du FBI)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1934
	for sx in [11.6, 14.2, 16.8]:
		if rng.randf() < 0.7:
			main.street_car(main.street_model(), lot, Vector3(sx + 0.3, 0, 15.6), PI / 2.0, main.civilian_traffic_color())


func _refresh_watch() -> void:
	if node == null or not is_instance_valid(node):
		return
	# la fenêtre de la planque reste allumée jour et nuit
	win_mat.emission_energy_multiplier = 2.4 if active else 0.0
	win_mat.albedo_color = Color(1.0, 0.8, 0.45) if active else Color(0.12, 0.13, 0.18)
	if active and (watch == null or not is_instance_valid(watch)):
		_build_watch()
	elif not active and watch != null and is_instance_valid(watch):
		watch.queue_free()
		watch = null
	# les flics de la protection sont restés : la descente du FBI tombe à l'heure prévue
	if active and raid_day >= 0 and (_day() > raid_day or (_day() == raid_day and float(main.hour()) >= raid_hour)):
		raid_day = -1
		_fbi_raid()
	if active and tag != null and is_instance_valid(tag):
		var left := maxi(0, until_day - _day())
		tag.text = "🕶 PLANQUE %s\n%s%s" % ["DU FBI" if feds() == "le FBI" else "DES FÉDÉRAUX", "encore %d jour(s)" % left if left > 0 else "ils partent ce soir", " · tout est fermé" if lay_low else ""]


func _build_watch() -> void:
	watch = Node3D.new()
	watch.name = "Planque"
	node.add_child(watch)
	# l'agent aux jumelles, à la fenêtre
	var a1 = PERSON.new()
	watch.add_child(a1)
	a1.setup(main, "passant", Color(0.2, 0.2, 0.22), Color(0.12, 0.12, 0.13), "fedora")
	a1.state = "idle"
	a1.position = Vector3(0, 0.2, -2.2)
	a1.rotation.y = PI
	for bx in [-0.06, 0.06]:
		var bn := P.cyl(a1, 0.04, 0.16, Vector3(bx, 1.62, 0.22), P.metal(Color(0.08, 0.08, 0.08), 0.4))
		bn.rotation.x = PI / 2.0
	# l'agent aux écoutes, casque sur les oreilles, devant l'enregistreur à fil
	var a2 = PERSON.new()
	watch.add_child(a2)
	a2.setup(main, "passant", Color(0.25, 0.26, 0.3), Color(0.1, 0.1, 0.1), "none")
	a2.state = "idle"
	a2.position = Vector3(-1.6, 0.2, 1.45)
	a2.rotation.y = PI
	a2.sit(true)
	P.box(a2, Vector3(0.36, 0.08, 0.1), Vector3(0, 1.72, 0), P.mat(Color(0.1, 0.1, 0.1), 0.5))
	P.box(watch, Vector3(0.5, 0.2, 0.35), Vector3(-1.6, 0.93, 0.7), P.mat(Color(0.3, 0.28, 0.25), 0.5))
	for rx in [-0.13, 0.13]:
		var reel := P.cyl(watch, 0.09, 0.03, Vector3(-1.6 + rx, 1.05, 0.7), P.metal(Color(0.7, 0.7, 0.72), 0.3))
		reel.rotation.x = 0.0
	# le fil des écoutes, qui sort par la fenêtre
	P.box(watch, Vector3(0.02, 0.02, 3.4), Vector3(-1.1, 1.1, -1.0), P.mat(Color(0.05, 0.05, 0.05), 0.5))
	# l'appareil photo sur trépied, braqué sur Joe's ; la lampe de bureau, des tasses, un cendrier plein
	for k in 3:
		var leg := P.box(watch, Vector3(0.03, 1.4, 0.03), Vector3(1.2 + cos(k * TAU / 3.0) * 0.18, 0.85, -2.1 + sin(k * TAU / 3.0) * 0.18), P.metal(Color(0.2, 0.2, 0.2), 0.4))
		leg.rotation.z = cos(k * TAU / 3.0) * 0.15
	P.box(watch, Vector3(0.28, 0.2, 0.18), Vector3(1.2, 1.6, -2.1), P.mat(Color(0.08, 0.08, 0.08), 0.4))
	var lens := P.cyl(watch, 0.06, 0.2, Vector3(1.2, 1.6, -2.3), P.metal(Color(0.15, 0.15, 0.15), 0.3))
	lens.rotation.x = PI / 2.0
	P.cyl(watch, 0.04, 0.3, Vector3(-1.95, 1.0, 0.95), P.metal(Color(0.15, 0.3, 0.2), 0.4))
	P.sphere(watch, 0.12, Vector3(-1.95, 1.2, 0.95), P.emissive(Color(1.0, 0.85, 0.5), 2.0))
	for c in 2:
		P.cyl(watch, 0.05, 0.08, Vector3(-1.3 + c * 0.15, 0.87, 1.0), P.mat(Color(0.9, 0.9, 0.88), 0.4))
	P.light(watch, Vector3(-1.2, 2.0, 0.5), 5.0, Color(1.0, 0.85, 0.6), 1.3)
	# la berline noire garée en face de Joe's (gyrophare bleu éteint), un troisième agent qui fume contre l'aile
	var car: Node3D = main.street_car(main.fbi_model(), watch, CAR_POS - ROOM, PI / 2.0, Color(0.03, 0.03, 0.035))
	var bb: AABB = main._local_aabb(car)
	P.box(car, Vector3(0.22, 0.16, 0.22), Vector3(-0.3, (bb.end.y if bb.size.y > 0.5 else 1.87) + 0.08, 0), P.mat(Color(0.1, 0.2, 0.6), 0.4))
	main._click_area(car, Vector3(0, 1.0, 0), Vector3(4.6, 2.0, 2.0), _on_click_room)
	var a3 = PERSON.new()
	watch.add_child(a3)
	a3.setup(main, "passant", Color(0.16, 0.16, 0.18), Color(0.1, 0.1, 0.1), "fedora")
	a3.state = "idle"
	a3.position = CAR_POS - ROOM + Vector3(-1.2, 0.05, -1.4)
	a3.rotation.y = PI
	# l'étiquette au-dessus de la pension : on comprend tout de suite ce qui se passe
	tag = P.label(watch, "", Vector3(0, 5.0, 0), 34, Color(0.6, 0.75, 1.0))
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.pixel_size = 0.008
	tag.outline_size = 8


# ------------------------------------------------------------------ la planque, jour après jour

func on_day() -> String:
	# les nouvelles de la veille
	for n in pending_news:
		main.headline(String(n[0]), String(n[1]))
	pending_news.clear()
	if active:
		if bool(emp.fed_active) and not lay_low:
			emp.evidence = minf(100.0, float(emp.evidence) + 0.8)
		if _day() >= until_day:
			_end("La berline noire a quitté State Street : la chambre de la pension Lorraine est vide. %s" % ("Tu peux rouvrir le Salon Rouge, le tripot et le casino." if lay_low else ""))
		return ""
	if _day() < next_day or not _something_to_watch() or bool(main.repealed()) and not (bool(main.tripot) or bool(main.casino) or int(main.annex_level) >= 2):
		return ""
	var p := 0.03 + float(main.heat) / 100.0 * 0.06 + (0.04 if bool(emp.fed_active) else 0.0)
	if randf() < p:
		_start()
	return ""


func _something_to_watch() -> bool:
	return int(main.annex_level) >= 2 or bool(main.tripot) or bool(main.casino)


func _start() -> void:
	active = true
	lay_low = false
	cops_off = false
	raid_day = -1
	until_day = _day() + randi_range(1, 3)
	stakeouts += 1
	_refresh_watch()
	main.auto_pause("un agent du FBI s'installe en planque à la pension Lorraine")
	if main.suivi != null:
		main.suivi.note_first("planque", "🕵", "Le FBI installe sa première planque en face de Joe's")
	main.play_sfx("horn", -14.0)
	if main.police_prot():
		_cop_choice()
	else:
		_dialog(true)


func _cop_choice() -> void:
	main._event_dialog("🚓 Tes flics sont garés juste en face", "La berline du FBI vient de se garer en face de Joe's… à vingt mètres de la voiture pie que le commissariat poste devant chez toi, payée par ta protection.\n\nSi les fédéraux comprennent que des agents en uniforme montent la garde devant un bar clandestin, ce sont eux qui tomberont, et ta protection avec.",
		[["Prévenir le commissariat : qu'ils décampent", func(): _cops_leave()], ["Les laisser à leur poste", func(): _cops_stay()]])


func _cops_leave() -> void:
	cops_off = true
	main.show_banner("Un coup de fil au commissariat : la voiture pie quitte discrètement le passage de Joe's. Elle reviendra quand la berline sera partie.")
	_dialog(true)


func _cops_stay() -> void:
	if randf() < 0.5:
		# la descente aura lieu pendant la planque, à une heure au hasard
		var span := maxi(1, until_day - _day())
		raid_day = _day() + randi_range(0, span - 1)
		raid_hour = randf_range(10.0, 23.0)
		if raid_day == _day():
			raid_hour = maxf(raid_hour, float(main.hour()) + 1.0)
	main.show_banner("Les flics restent à leur poste. Ils ont l'air de trouver ça drôle.")
	_dialog(true)


func _fbi_raid() -> void:
	# quatre berlines du FBI déboulent, gyrophares bleus : les deux flics devant Joe's sont menottés
	main.play_sfx("siren", -4.0)
	for k in 4:
		var stop_x := 14.0 - k * 5.5
		var wp := [Vector3(56.0 + k * 8.0, 0, 5.4), Vector3(stop_x, 0, 5.4), Vector3(-112.0, 0, 5.4)]
		var car: Node3D = main.make_fbi_car(wp[0], PI)
		main._add_route_car(car, wp, {"speed": 12.0, "siren": true, "hold_i": 1, "hold": 16.0 - k * 0.8, "delay": k * 0.7})
	var g := Node3D.new()
	g.name = "Arrestation"
	main.level0.add_child(g)
	for k2 in 2:
		var cop = PERSON.new()
		g.add_child(cop)
		cop.setup(main, "flic", Color(0.12, 0.17, 0.3), Color(0.1, 0.12, 0.2), "fedora")
		cop.state = "idle"
		cop.position = Vector3(8.8 + k2 * 1.6, 0.15, 0.5)
		cop.rotation.y = PI * 0.15
		var ag = PERSON.new()
		g.add_child(ag)
		ag.setup(main, "passant", Color(0.16, 0.16, 0.18), Color(0.1, 0.1, 0.1), "fedora")
		ag.state = "idle"
		ag.position = Vector3(8.8 + k2 * 1.6, 0.15, 1.6)
		ag.rotation.y = PI
		ag.set_weapon("revolver")
	main.get_tree().create_timer(18.0).timeout.connect(g.queue_free)
	# la protection est perdue, la pression monte, le dossier fédéral grossit
	main.police_prot_until = _day()
	main.heat = minf(100.0, float(main.heat) + 15.0)
	if bool(emp.fed_active):
		emp.evidence = minf(100.0, float(emp.evidence) + 8.0)
	main.headline("DES POLICIERS CORROMPUS ARRÊTÉS PAR LE FBI", "Quatre voitures fédérales ont encerclé hier deux agents en uniforme qui montaient la garde devant un bar de State Street. Le commissariat de Maxwell Street nie toute « protection organisée ». Le préfet promet une enquête.")
	main.show_banner("Descente du FBI devant Joe's : les deux flics de ta protection sont menottés. Plus de protection, pression +15.")


func _end(msg: String) -> void:
	active = false
	lay_low = false
	cops_off = false
	raid_day = -1
	next_day = _day() + randi_range(12, 25)
	_refresh_watch()
	main.show_banner(msg)


func _on_click_room() -> void:
	if active:
		_dialog(false)
	else:
		main.show_banner("La pension Lorraine : des chambres meublées à la semaine, en face de Joe's. Le genre d'endroit où personne ne pose de questions.")


func diversion_cost() -> float:
	return snappedf(400.0 * _era(), 10.0)


func _dialog(first: bool) -> void:
	var left := maxi(0, until_day - _day())
	var txt := ""
	if first:
		txt = "Une berline noire s'est garée en face de Joe's, et la fenêtre de la pension Lorraine reste allumée jour et nuit. Derrière, %s : %s surveille la porte, les camions et la ruelle.\n\n" % [feds(), agent_name()]
	txt += "La planque doit durer encore %d jour(s). Pendant ce temps, le Salon Rouge, le tripot et le casino font monter la pression deux fois plus vite%s.\n\nOn ne corrompt pas un agent fédéral. Mais on peut faire profil bas, ou lui donner autre chose à suivre." % [maxi(1, left), " (et le dossier fédéral grossit chaque jour)" if bool(emp.fed_active) else ""]
	var opts: Array = []
	if not lay_low:
		opts.append(["Tout fermer le temps qu'ils partent", func(): set_lay_low(true)])
	else:
		opts.append(["Rouvrir malgré tout", func(): set_lay_low(false)])
	var idle: Array = emp.men_at("libre")
	if not idle.is_empty() and main.dirty_cash() >= diversion_cost():
		opts.append(["Envoyer un homme faire diversion · %s sale" % main._usd(diversion_cost()), func(): diversion()])
	opts.append(["Laisser faire", func(): pass])
	main._event_dialog("🕶 La planque de la pension Lorraine", txt, opts)


func set_lay_low(on: bool) -> void:
	lay_low = on and active
	_refresh_watch()
	if lay_low:
		main.show_banner("Rideaux tirés : le Salon Rouge, le tripot et le casino restent fermés tant que la berline est en face.")
	else:
		main.show_banner("Le Salon Rouge, le tripot et le casino rouvrent… sous l'œil de la pension Lorraine.")
	main._refresh_office()


func diversion() -> void:
	var idle: Array = emp.men_at("libre")
	if idle.is_empty() or main.dirty_cash() < diversion_cost() or not active:
		return
	main.pay_dirty(diversion_cost())
	main.book("corruption", -diversion_cost())
	var m: Dictionary = idle[randi() % idle.size()]
	if randf() < 0.65:
		main.headline("UNE PACKARD SÈME LES FÉDÉRAUX JUSQU'À GARY", "Les agents qui surveillaient un bar de State Street ont pris en chasse une voiture « suspecte » jusqu'à l'Indiana. Elle ne transportait que des sacs de farine.")
		_end("%s a fait passer une Packard bourrée de « caisses » sous le nez des agents : la berline a démarré en trombe derrière lui. La planque est levée." % String(m["nom"]))
	else:
		var t: String = emp._arrest(m, "Gary (Indiana)")
		main.heat = minf(100.0, float(main.heat) + 5.0)
		main.show_banner("La diversion tourne court : les agents n'ont pas bougé, mais une patrouille a arrêté %s plus loin. %s" % [String(m["nom"]), t])
	emp.refresh()


# ------------------------------------------------------------------ les patrouilles qui passent

func on_patrol_pass() -> bool:
	# une voiture de police va passer devant Joe's : renvoie true si l'agent salue (protection achetée)
	var unloading := false
	var truck_d: Dictionary = {}
	for t in main.trucks:
		if String(t.get("state", "")) == "unload" and is_instance_valid(t["node"]):
			var x: float = (t["node"] as Node3D).position.x
			if x > -12.0 and x < 25.0:
				unloading = true
				truck_d = t
				break
	if main.police_prot():
		if unloading:
			main.show_banner("La patrouille ralentit devant le camion qui décharge… l'agent fait un signe de la main et donne un coup de klaxon. La protection, ça sert.")
			main.play_sfx("horn", -8.0)
		return true
	if not unloading or bool(main.repealed()):
		return false
	var r := randf()
	if r < 0.25:
		var lost := false
		if truck_d.has("cargo") and typeof(truck_d["cargo"]) == TYPE_DICTIONARY and not (truck_d["cargo"] as Dictionary).is_empty():
			truck_d["cargo"] = {}
			lost = true
		elif truck_d.has("load") and typeof(truck_d["load"]) == TYPE_DICTIONARY:
			for sp in truck_d["load"]:
				truck_d["load"][sp] = 0
			lost = true
		main.heat = minf(100.0, float(main.heat) + 10.0)
		main.show_banner("Une patrouille est tombée sur le camion en plein déchargement devant Joe's : %spression +10." % ("caisses saisies, " if lost else ""))
	elif r < 0.75:
		main.heat = minf(100.0, float(main.heat) + 6.0)
		main.show_banner("Une patrouille a ralenti devant le camion qui déchargeait chez Joe's. L'agent a noté le numéro… (pression +6)")
	return false


func envelope_cost() -> float:
	return snappedf(150.0 * _era(), 5.0)


func click_car(fbi: bool) -> void:
	if fbi:
		main._event_dialog("🕶 Une berline du Bureau", "Dans la voiture, %s. On ne corrompt pas un agent fédéral : une enveloppe finirait dans son dossier, et toi devant un juge." % agent_name(), [["Compris", func(): pass]])
		return
	if main.police_prot():
		main.show_banner("L'agent te reconnaît et touche son képi : tu paies déjà la protection du commissariat.")
		return
	if _day() < env_day:
		main.show_banner("Tu as déjà glissé une enveloppe aujourd'hui : trop d'enveloppes, ça finit par se voir.")
		return
	var c := envelope_cost()
	var opts: Array = [["Lui glisser une enveloppe · %s sale" % main._usd(c), func(): _give_envelope()], ["Le laisser passer", func(): pass]]
	main._event_dialog("🚓 La patrouille de State Street", "La voiture de police ralentit devant Joe's. L'agent baisse sa vitre, l'air de rien.\n\nUne enveloppe de %s fait baisser un peu la pression (une par jour au plus)." % main._usd(c), opts)


func _give_envelope() -> void:
	var c := envelope_cost()
	if main.dirty_cash() < c:
		main.show_banner("Pas assez d'argent sale pour l'enveloppe.")
		return
	main.pay_dirty(c)
	main.book("corruption", -c)
	env_day = _day() + 1
	main.heat = maxf(0.0, float(main.heat) - 6.0)
	main.show_banner("L'enveloppe disparaît dans la poche de l'agent. « Belle soirée, monsieur. » (pression −6)")


# ------------------------------------------------------------------ les courses-poursuites

func random_chase() -> void:
	# une course-poursuite mise en scène quelque part dans le quartier (poursuite.gd) ; parfois c'est un homme
	# d'une famille rivale qui fuit. Si la scène ne peut pas se jouer, la police passe seulement devant Joe's.
	var rs: Array = []
	for r in emp._alive_rivals():
		if emp.rival_known(r):
			rs.append(r)
	var r2 := ""
	if not rs.is_empty() and randf() < 0.35:
		r2 = String(rs[randi() % rs.size()])
	if main.pursuit != null and main.pursuit.start("rival" if r2 != "" else "civil", r2):
		return
	main._spawn_chase()
	if r2 != "":
		var rn: String = E.RIVALS[r2]["nom"]
		emp.rivals[r2]["men"] = maxf(1.0, float(emp.rivals[r2]["men"]) - 2.0)
		pending_news.append(["COURSE-POURSUITE SUR STATE STREET", "Un homme de %s a été arrêté après une course folle devant un bar de la 12e rue. Ses complices se terrent : la bande est affaiblie." % rn])


func my_man_chase(m: Dictionary, where: String) -> void:
	# un de tes hommes, pris en chasse après un coup raté : on lui ouvre le passage derrière Joe's, ou pas
	if m.is_empty() or int(main.view_level) != 0:
		return
	var nm := String(m.get("nom", "ton homme"))
	if main.pursuit != null and main.police_prot() and main.pursuit.start("mien", "", m):
		return                                   # la protection : les agents le reconnaîtront au bout de la course
	main._spawn_chase()
	main._event_dialog("🚨 %s a la police aux trousses" % nm, "Après le coup raté à %s, %s arrive sur State Street à toute allure, deux voitures de police derrière lui.\n\nOn peut lui ouvrir le passage derrière Joe's et refermer la grille : il s'en sortira, mais la police saura où chercher (pression +8). Sinon, il se débrouille." % [where, nm],
		[["Ouvrir le passage derrière Joe's", func(): _hide_man(m)], ["Le laisser filer", func(): _let_go(m)]])


func _hide_man(m: Dictionary) -> void:
	main.heat = minf(100.0, float(main.heat) + 8.0)
	main.show_banner("La grille du passage se referme derrière la voiture de %s : les sirènes filent tout droit. (pression +8)" % String(m.get("nom", "")))
	pending_news.append(["LE FUYARD DE STATE STREET S'ÉVAPORE", "La police a perdu la trace d'une voiture prise en chasse hier soir, quelque part près d'un bar de la 12e rue. « Il ne s'est pas envolé », grogne un sergent."])


func _let_go(m: Dictionary) -> void:
	# la scène décide : arrêté (PIT), semé, ou défendu par tes gardes s'il finit devant chez toi
	if main.pursuit != null and not main.pursuit.busy():
		for c in main.route_cars.duplicate():
			if c.has("siren") or (is_instance_valid(c["node"]) and float(c.get("speed", 0.0)) >= 14.0):
				if is_instance_valid(c["node"]):
					(c["node"] as Node).queue_free()
				main.route_cars.erase(c)
		if main.pursuit.start("mien", "", m):
			return
	if randf() < 0.55:
		var t: String = emp._arrest(m, "State Street")
		main.show_banner("%s s'est fait coincer au bout de Maxwell Street. %s" % [String(m.get("nom", "")), t])
		pending_news.append(["ARRESTATION APRÈS UNE COURSE-POURSUITE", "%s, un homme connu des services de police, a été arrêté hier soir après une course-poursuite sur State Street." % String(m.get("nom", "Un homme"))])
	else:
		main.show_banner("%s a semé la police dans les rues de Bridgeport. Il reviendra quand ça se sera calmé." % String(m.get("nom", "")))
		pending_news.append(["LA POLICE BREDOUILLE", "Une voiture prise en chasse sur State Street a semé ses poursuivants dans les rues de Bridgeport."])
	emp.refresh()


# ------------------------------------------------------------------ sauvegarde

func save_data() -> Dictionary:
	return {"active": active, "until": until_day, "lay_low": lay_low, "next": next_day, "n": stakeouts, "env": env_day, "news": pending_news,
		"cops_off": cops_off, "raid_day": raid_day, "raid_hour": raid_hour}


func load_data(d: Dictionary) -> void:
	active = bool(d.get("active", false))
	until_day = int(d.get("until", 0))
	lay_low = bool(d.get("lay_low", false))
	next_day = int(d.get("next", 20))
	stakeouts = int(d.get("n", 0))
	env_day = int(d.get("env", -1))
	var nw = d.get("news", [])
	pending_news = nw if typeof(nw) == TYPE_ARRAY else []
	cops_off = bool(d.get("cops_off", false))
	raid_day = int(d.get("raid_day", -1))
	raid_hour = float(d.get("raid_hour", 0.0))
