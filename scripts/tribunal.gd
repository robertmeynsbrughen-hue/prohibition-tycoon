extends Node
## Le palais de justice du comté de Cook, au bout de State Street (côté nord, à l'ouest de la villa) : une colonnade
## sur un perron, et la salle d'audience en coupe (murs hauts au nord et à l'ouest, murets côté caméra).
## Le jour du procès fédéral, la caméra s'y rend et l'audience se joue : le juge ouvre l'audience, le procureur
## accuse, Kane témoigne à la barre, la défense plaide, le jury délibère, le verdict tombe. Puis le résultat s'applique.

const P := preload("res://scripts/props.gd")
const E := preload("res://scripts/empire_data.gd")
const BC := preload("res://scripts/boss_creator.gd")
const PERSON := preload("res://scripts/person.gd")

const ORIGIN := Vector3(30.0, 0, -54.9)       # centre de la salle ; façade (perron) tournée vers la ruelle O'Leary, au sud, à l'est de Maxwell Street
const FACADE_Z := ORIGIN.z + 14.5            # le pied du perron, au fond du parking du palais
const STALL_Z := FACADE_Z + 3.4              # les places du parking, en épi face au perron
const LANE_W := -28.7                        # la ruelle, voie vers l'ouest (côté palais)
const LANE_E := -26.6                        # la ruelle, voie vers l'est
const ALLEY_END := 50.0                      # le bout est de la ruelle, d'où vient et où repart le cortège

var main
var emp
var node: Node3D
var cast: Node3D
var bubble: Label3D
var playing := false
var _cb: Callable
var _won := false
var _step := 0
var _saved_cam := Vector3.ZERO
var _saved_size := 26.0
var _saved_speed := 1.0
var actors := {}


func setup(m, e) -> void:
	main = m
	emp = e


func _process(_d: float) -> void:
	if main == null or main.level0 == null or bool(main.in_title or main.booting):
		return
	if node == null or not is_instance_valid(node):
		_build()


# ------------------------------------------------------------------ le bâtiment

func _build() -> void:
	node = Node3D.new()
	node.name = "PalaisDeJustice"
	node.position = ORIGIN
	main.level0.add_child(node)
	var stone := P.tmat(Color(0.78, 0.75, 0.68), "pierre", 1.5)
	var stone_d := P.mat(Color(0.62, 0.6, 0.55), 0.9)
	var wood := P.tmat(Color(0.42, 0.26, 0.14), "planche", 1.2, 0.5)
	var panel := P.mat(Color(0.36, 0.22, 0.12), 0.6)
	var dark := P.mat(Color(0.25, 0.15, 0.08), 0.6)
	var brass := P.metal(Color(0.85, 0.68, 0.3), 0.3)
	var green := P.mat(Color(0.2, 0.3, 0.22), 0.8)
	# le parking du palais, entre le trottoir de la ruelle et le perron : six places en épi
	var pz := STALL_Z - ORIGIN.z
	P.box(node, Vector3(20.0, 0.04, 6.8), Vector3(0, 0.02, pz + 0.05), P.tmat(Color(0.2, 0.19, 0.19), "asphalte", 3.0))
	var white := P.mat(Color(0.85, 0.85, 0.8), 0.4)
	for i in 7:
		P.box(node, Vector3(0.1, 0.02, 4.6), Vector3(-9.0 + i * 3.0, 0.045, pz - 0.2), white)
	for sx in [-10.1, 10.1]:
		P.box(node, Vector3(0.25, 0.5, 6.8), Vector3(sx, 0.25, pz + 0.05), stone_d)        # murets de pierre sur les côtés
		P.cyl(node, 0.06, 3.8, Vector3(sx, 1.9, pz + 2.8), P.mat(Color(0.08, 0.08, 0.08), 0.5))
		P.sphere(node, 0.2, Vector3(sx, 3.9, pz + 2.8), P.emissive(Color(1.0, 0.86, 0.58), 2.0))
		P.light(node, Vector3(sx, 3.6, pz + 2.5), 8.0, Color(1.0, 0.85, 0.6), 1.0)
	var ps := P.label(node, "PARKING · COUR FÉDÉRALE", Vector3(-10.1, 1.0, pz + 3.3), 26, Color(0.95, 0.88, 0.6))
	ps.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	ps.pixel_size = 0.006
	# le perron (trois marches) et la colonnade côté ruelle
	for k in 3:
		P.box(node, Vector3(20.0 - k * 0.6, 0.3, 3.0 - k * 0.8), Vector3(0, 0.15 + k * 0.3, 13.0 - k * 0.4), stone_d)
	for cx in [-8.0, -4.8, -1.6, 1.6, 4.8, 8.0]:
		P.cyl(node, 0.42, 6.2, Vector3(cx, 4.0, 12.6), stone)
		P.box(node, Vector3(1.1, 0.35, 1.1), Vector3(cx, 7.25, 12.6), stone_d)
	P.box(node, Vector3(18.0, 0.5, 1.2), Vector3(0, 7.65, 12.6), stone)
	var pl := P.label(node, "PALAIS DE JUSTICE · COMTÉ DE COOK", Vector3(0, 7.65, 13.22), 40, Color(0.25, 0.2, 0.12))
	pl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	pl.pixel_size = 0.009
	# sol, murs hauts (nord, ouest) lambrissés, murets (sud, est)
	P.box(node, Vector3(20.0, 0.15, 23.0), Vector3(0, 0.08, 0), wood)
	P.box(node, Vector3(20.4, 8.0, 0.5), Vector3(0, 4.0, -11.75), stone)
	P.box(node, Vector3(0.5, 8.0, 23.0), Vector3(-10.25, 4.0, 0), stone)
	P.box(node, Vector3(20.0, 2.6, 0.1), Vector3(0, 1.45, -11.45), panel)
	P.box(node, Vector3(0.1, 2.6, 23.0), Vector3(-9.95, 1.45, 0), panel)
	for sx in [[-10.0, -2.0], [2.0, 10.0]]:
		P.box(node, Vector3(float(sx[1]) - float(sx[0]), 1.2, 0.4), Vector3((float(sx[0]) + float(sx[1])) / 2.0, 0.6, 11.5), stone)
	P.box(node, Vector3(0.4, 1.2, 23.0), Vector3(10.0, 0.6, 0), stone)
	# grandes fenêtres sur les murs hauts
	var win := P.emissive(Color(0.95, 0.85, 0.6), 0.6)
	for wz in [-6.0, 0.0, 6.0]:
		P.box(node, Vector3(0.06, 3.4, 1.8), Vector3(-9.98, 5.3, wz), win)
	for wx in [-7.0, 7.0]:
		P.box(node, Vector3(1.8, 3.4, 0.06), Vector3(wx, 5.3, -11.48), win)
	# le sceau du comté et l'inscription au-dessus du juge
	var seal := P.cyl(node, 1.1, 0.1, Vector3(0, 5.6, -11.4), brass)
	seal.rotation.x = PI / 2.0
	var sg := P.label(node, "IN GOD WE TRUST", Vector3(0, 6.9, -11.38), 40, Color(0.92, 0.82, 0.5))
	sg.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sg.pixel_size = 0.008
	# l'estrade du juge, le banc du greffier, le drapeau
	P.box(node, Vector3(5.0, 1.6, 2.2), Vector3(0, 0.8, -9.6), panel)
	P.box(node, Vector3(5.4, 0.15, 2.5), Vector3(0, 1.65, -9.6), dark)
	P.box(node, Vector3(1.2, 1.6, 0.25), Vector3(0, 2.2, -10.8), P.mat(Color(0.3, 0.08, 0.08), 0.6))
	P.box(node, Vector3(3.0, 0.9, 1.0), Vector3(-3.8, 0.5, -8.6), panel)
	P.cyl(node, 0.04, 4.0, Vector3(3.4, 2.0, -10.6), P.metal(Color(0.8, 0.8, 0.8), 0.3))
	P.box(node, Vector3(1.4, 0.9, 0.03), Vector3(4.1, 3.4, -10.6), P.mat(Color(0.7, 0.15, 0.15), 0.8))
	P.box(node, Vector3(0.6, 0.5, 0.04), Vector3(3.7, 3.6, -10.58), P.mat(Color(0.15, 0.2, 0.5), 0.8))
	# la barre des témoins
	P.box(node, Vector3(1.6, 1.1, 1.4), Vector3(4.4, 0.6, -7.2), panel)
	# le box du jury (deux rangées de six), côté est
	P.box(node, Vector3(3.6, 0.3, 9.0), Vector3(8.0, 0.25, -1.5), dark)
	P.box(node, Vector3(0.15, 1.0, 9.0), Vector3(6.1, 0.6, -1.5), panel)
	for r in 2:
		P.box(node, Vector3(0.8, 0.5, 8.6), Vector3(7.4 + r * 1.4, 0.55 + r * 0.25, -1.5), green)
	# les tables de la défense et de l'accusation
	for tx in [-4.2, 2.2]:
		P.box(node, Vector3(3.6, 0.1, 1.2), Vector3(tx, 0.85, -0.3), wood)
		for lx in [-1.6, 1.6]:
			P.box(node, Vector3(0.1, 0.75, 1.0), Vector3(tx + lx, 0.45, -0.3), dark)
		for d in 3:
			P.box(node, Vector3(0.35, 0.03, 0.25), Vector3(tx - 1.0 + d * 0.9, 0.92, -0.4), P.mat(Color(0.9, 0.88, 0.8), 0.9))
	# la barrière (« la barre ») et les bancs du public
	P.box(node, Vector3(15.0, 0.9, 0.12), Vector3(-2.5, 0.55, 2.4), panel)
	for row in 3:
		P.box(node, Vector3(13.0, 0.45, 0.6), Vector3(-3.0, 0.3, 4.6 + row * 2.0), wood)
		P.box(node, Vector3(13.0, 0.6, 0.1), Vector3(-3.0, 0.75, 4.9 + row * 2.0), wood)
	# lustres
	for lz in [-5.0, 3.0]:
		P.sphere(node, 0.35, Vector3(0, 6.0, lz), P.emissive(Color(1.0, 0.85, 0.55), 2.0))
		P.light(node, Vector3(0, 5.5, lz), 12.0, Color(1.0, 0.85, 0.6), 1.2)
	main._click_area(node, Vector3(0, 3.0, 0), Vector3(20.0, 6.0, 23.0), _on_click)


func _on_click() -> void:
	if playing:
		_finish()
		return
	if emp.in_trial():
		main.show_banner("Le procès fédéral s'ouvrira ici le jour %d à %d h. (Famille → Fédéraux & fisc pour préparer la défense)" % [int(emp.trial["jour"]), int(emp.trial.get("h", 10))])
	else:
		main.show_banner("Le palais de justice du comté de Cook. Pour l'instant, personne ne t'y attend.")


# ------------------------------------------------------------------ l'audience

func _actor(id: String, p: Vector3, rot: float, coat: Color, hat := "none", seated := false, kind := "passant") -> Node3D:
	var a = PERSON.new()
	cast.add_child(a)
	a.setup(main, kind, coat, Color(0.1, 0.1, 0.1), hat)
	a.state = "idle"
	a.position = p
	a.rotation.y = rot
	if seated:
		a.sit(true)
	actors[id] = a
	return a


func _build_cast() -> void:
	if cast != null and is_instance_valid(cast):
		cast.queue_free()
	cast = Node3D.new()
	node.add_child(cast)
	actors.clear()
	_actor("juge", Vector3(0, 1.7, -10.1), 0.0, Color(0.05, 0.05, 0.06), "none", true)
	_actor("greffier", Vector3(-3.8, 0.15, -9.3), 0.0, Color(0.25, 0.28, 0.35), "none", true)
	_actor("huissier", Vector3(-8.2, 0.15, -6.5), PI / 2.0, Color(0.12, 0.17, 0.3), "fedora", false, "flic")
	var boss: Node3D = BC.make_person(main, emp.boss_profile())
	cast.add_child(boss)
	boss.position = Vector3(-4.2, 0.15, 0.6)
	boss.rotation.y = PI
	if boss.has_method("sit"):
		boss.sit(true)
	actors["boss"] = boss
	_actor("avocat1", Vector3(-5.6, 0.15, 0.6), PI, Color(0.23, 0.25, 0.3), "none", true)
	_actor("avocat2", Vector3(-2.8, 0.15, 0.6), PI, Color(0.3, 0.26, 0.22), "none", true)
	_actor("procureur", Vector3(1.4, 0.15, 0.6), PI, Color(0.17, 0.17, 0.19), "none", true)
	_actor("kane", Vector3(3.0, 0.15, 0.6), PI, Color(0.23, 0.23, 0.2), "fedora", true)
	var jc := [Color(0.35, 0.35, 0.4), Color(0.42, 0.32, 0.25), Color(0.25, 0.32, 0.35), Color(0.45, 0.38, 0.3), Color(0.3, 0.3, 0.26), Color(0.38, 0.26, 0.26)]
	for r in 2:
		for k in 6:
			_actor("jure%d" % (r * 6 + k), Vector3(7.4 + r * 1.4, 0.4 + r * 0.25, -5.0 + k * 1.4), -PI / 2.0, jc[(k + r) % 6], "none", true)
	for i in 10:
		_actor("public%d" % i, Vector3(-8.5 + (i % 5) * 2.6, 0.15, 5.0 + int(i / 5) * 2.0), PI, [Color(0.3, 0.3, 0.3), Color(0.4, 0.33, 0.25), Color(0.22, 0.28, 0.35)][i % 3], "fedora" if i % 2 == 0 else "none", true)
	bubble = P.label(cast, "", Vector3.ZERO, 34, Color(0.18, 0.1, 0.05))
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.no_depth_test = true
	bubble.pixel_size = 0.009
	bubble.outline_size = 0
	bubble.modulate = Color(0.15, 0.09, 0.04)
	bubble.visible = false


var street: Node3D                     # les voitures du cortège et ceux qui en descendent, devant le palais
var convoy: Array = []                 # {car, kind, spot}
const SPOTS := [37.5, 34.5, 31.5, 28.5, 25.5, 22.5]     # les six places du parking devant le perron (le cortège entier)


func play_trial(won: bool, cb: Callable) -> void:
	# 1) le cortège arrive devant le palais, chacun descend et entre ; 2) l'audience dans la salle en coupe ;
	# 3) acquitté : le boss ressort, remonte en voiture et repart vers Joe's avec ses gardes et sa famille
	if node == null or not is_instance_valid(node) or main.level0 == null:
		cb.call()
		return
	playing = true
	_won = won
	_cb = cb
	_step = 0
	_saved_cam = main.cam_pivot.position
	_saved_size = main.cam.size
	_saved_speed = float(main.speed_mult)
	main.set_speed(0.0)
	if int(main.view_level) != 0:
		main.set_level(0)
	main.close_office()
	emp.close()
	if main.mobilier != null and main.mobilier.cars_node != null and is_instance_valid(main.mobilier.cars_node):
		main.mobilier.cars_node.visible = false
	main.cam_pivot.position = Vector3(ORIGIN.x - 4.0, main.cam_pivot.position.y, FACADE_Z + 3.5)
	main.cam.size = 24.0
	if street != null and is_instance_valid(street):
		street.queue_free()
	street = Node3D.new()
	main.level0.add_child(street)
	convoy.clear()
	main.show_banner("Jour du procès fédéral : tout le monde arrive au palais de justice. (Clique sur le tribunal pour passer)")
	var order := ["fbi", "police", "boss", "garde", "garde", "famille"]
	for i in order.size():
		main.get_tree().create_timer(0.4 + i * 3.2, true).timeout.connect(_arrive.bind(String(order[i]), i))
	main.get_tree().create_timer(0.4 + order.size() * 3.2 + 4.5, true).timeout.connect(_enter_court)


func _car_for(kind: String) -> Node3D:
	var start := Vector3(ALLEY_END, 0, LANE_W)
	match kind:
		"fbi":
			return main.make_fbi_car(start, PI)
		"police":
			var pc: Node3D = main.make_police_car(street, start, PI)
			return pc
		"boss":
			return main.make_car(String(emp.boss_car), street, start, PI)
		"famille":
			return main.street_car("sedan", street, start, PI, Color(0.02, 0.02, 0.025))
		_:
			return main.street_car(main.street_model(), street, start, PI, Color(0.06, 0.06, 0.07))


func _arrive(kind: String, i: int) -> void:
	if not playing:
		return
	var car := _car_for(kind)
	if car.get_parent() != street:
		car.get_parent().remove_child(car)
		street.add_child(car)
	var spot := Vector3(float(SPOTS[i]), 0, STALL_Z)
	convoy.append({"car": car, "kind": kind, "spot": spot})
	# il remonte la ruelle, tourne dans le parking et se gare nez vers le perron
	var tw := car.create_tween()
	tw.tween_property(car, "position", Vector3(spot.x + 2.5, 0, LANE_W), 2.4)
	tw.tween_property(car, "position", Vector3(spot.x, 0, LANE_W - 1.6), 0.6)
	tw.parallel().tween_property(car, "rotation:y", PI / 2.0, 0.6)
	tw.tween_property(car, "position", spot, 0.9)
	tw.tween_callback(_unload.bind(kind, spot))


func _walker(p: Vector3, coat: Color, hat: String, kind := "passant", s := 1.0) -> Node3D:
	var w = PERSON.new()
	street.add_child(w)
	w.setup(main, kind, coat, Color(0.1, 0.1, 0.1), hat)
	w.state = "idle"
	w.position = p
	w.rotation.y = PI
	if s != 1.0:
		w.scale = Vector3.ONE * s
	return w


func _unload(kind: String, spot: Vector3) -> void:
	if not playing:
		return
	var people: Array = []
	var p0 := spot + Vector3(1.1, 0.0, 0.4)         # on descend à côté de la portière
	match kind:
		"fbi":
			people = [_walker(p0, Color(0.23, 0.23, 0.2), "fedora"), _walker(p0 + Vector3(0.9, 0, 0), Color(0.16, 0.16, 0.18), "fedora")]
		"police":
			people = [_walker(p0, Color(0.12, 0.17, 0.3), "fedora", "flic"), _walker(p0 + Vector3(0.9, 0, 0), Color(0.12, 0.17, 0.3), "fedora", "flic")]
		"boss":
			var b: Node3D = BC.make_person(main, emp.boss_profile())
			street.add_child(b)
			b.position = p0
			b.rotation.y = PI
			people = [b, _walker(p0 + Vector3(0.9, 0, 0), Color(0.23, 0.25, 0.3), "none")]      # le boss et son avocat
		"garde":
			people = [_walker(p0, Color(0.1, 0.1, 0.12), "fedora", "gangster"), _walker(p0 + Vector3(0.9, 0, 0), Color(0.14, 0.13, 0.12), "fedora", "gangster")]
		"famille":
			people = [_walker(p0, Color(0.45, 0.12, 0.18), "none"), _walker(p0 + Vector3(0.8, 0, 0), Color(0.25, 0.3, 0.45), "cap", "passant", 0.62), _walker(p0 + Vector3(1.5, 0, 0), Color(0.5, 0.35, 0.4), "none", "passant", 0.55)]
	var k := 0
	for w in people:
		var tw: Tween = (w as Node3D).create_tween()
		tw.tween_interval(k * 0.25)
		tw.tween_property(w, "position", Vector3(ORIGIN.x - 0.6 + k * 0.5, 0.15, FACADE_Z + 0.1), 1.6)
		tw.tween_property(w, "position", Vector3(ORIGIN.x - 0.6 + k * 0.5, 0.9, ORIGIN.z + 12.0), 1.2)
		tw.tween_callback((w as Node3D).queue_free)
		k += 1


func _enter_court() -> void:
	# on bascule dans la salle d'audience, vue en coupe
	if not playing:
		return
	main.cam_pivot.position = Vector3(ORIGIN.x + 1.0, main.cam_pivot.position.y, ORIGIN.z + 1.0)
	main.cam.size = 18.0
	_build_cast()
	_next()


func _say(id: String, txt: String) -> void:
	if not actors.has(id) or not is_instance_valid(actors[id]):
		bubble.visible = false
		return
	var a: Node3D = actors[id]
	bubble.text = txt
	bubble.position = a.position + Vector3(0, 2.6, 0)
	bubble.modulate = Color(1.0, 0.95, 0.8)
	bubble.outline_size = 10
	bubble.outline_modulate = Color(0.1, 0.06, 0.03)
	bubble.visible = true


func _next() -> void:
	if not playing:
		return
	match _step:
		0:
			_say("juge", "« Silence ! L'audience est ouverte. »")
		1:
			_say("procureur", "« Cet homme dirige la pègre de State Street ! »")
		2:
			var k: Node3D = actors["kane"]
			k.sit(false)
			var tw := k.create_tween()
			tw.tween_property(k, "position", Vector3(4.4, 0.15, -6.3), 1.4)
			_say("kane", "« Des carnets, des témoins, des chiffres. »")
		3:
			_say("avocat1", "« Mon client ? Un honnête restaurateur. »")
		4:
			_say("jure0", "Le jury délibère…")
		5:
			_say("juge", "« Non coupable. L'accusé est libre. »" if _won else "« Coupable ! »")
		6:
			if _won:
				var b: Node3D = actors["boss"]
				if b.has_method("sit"):
					b.sit(false)
				var tw2 := b.create_tween()
				tw2.tween_property(b, "position", Vector3(-1.0, 0.15, 3.2), 1.2)
				tw2.tween_property(b, "position", Vector3(0.0, 0.6, 12.0), 1.4)
				_say("boss", "« Messieurs… à ce soir, chez Joe's. »")
			else:
				var h: Node3D = actors["huissier"]
				var tw3 := h.create_tween()
				tw3.tween_property(h, "position", Vector3(-4.2, 0.15, 1.5), 1.6)
				_say("kane", "« Dix ans que j'attendais ça. »")
		_:
			_leave()
			return
	_step += 1
	main.get_tree().create_timer(2.8, true).timeout.connect(_next)


func _leave() -> void:
	# retour dans la rue : acquitté, le boss redescend le perron, monte dans sa voiture et repart vers Joe's,
	# ses gardes et sa famille derrière lui ; condamné, la voiture de police l'emmène
	if not playing:
		return
	if bubble != null and is_instance_valid(bubble):
		bubble.visible = false
	if cast != null and is_instance_valid(cast):
		cast.queue_free()
	main.cam_pivot.position = Vector3(ORIGIN.x - 4.0, main.cam_pivot.position.y, FACADE_Z + 3.5)
	main.cam.size = 24.0
	var boss_car: Dictionary = {}
	var cop_car: Dictionary = {}
	for cv in convoy:
		if String(cv["kind"]) == "boss":
			boss_car = cv
		elif String(cv["kind"]) == "police":
			cop_car = cv
	var who := boss_car if _won else cop_car
	if not who.is_empty():
		var b: Node3D = BC.make_person(main, emp.boss_profile())
		street.add_child(b)
		b.position = Vector3(ORIGIN.x, 0.9, ORIGIN.z + 12.5)
		var target: Vector3 = Vector3(who["spot"]) + Vector3(1.1, 0.0, 0.4)
		var tw := b.create_tween()
		tw.tween_property(b, "position", Vector3(ORIGIN.x, 0.15, FACADE_Z + 0.1), 1.0)
		tw.tween_property(b, "position", target, 1.6)
		tw.tween_callback(b.queue_free)
	main.show_banner("Acquitté ! Le boss redescend les marches du palais sous les flashes et rentre à ses affaires." if _won else "Condamné : la voiture de police emmène le boss au pénitencier.")
	main.get_tree().create_timer(3.0, true).timeout.connect(_drive_off)


func _drive_off() -> void:
	# tout le monde repart vers l'est, par la ruelle, à la file
	var i := 0
	var order := ["boss", "garde", "famille", "fbi", "police"] if _won else ["police", "fbi", "boss", "garde", "famille"]
	for kd in order:
		for cv in convoy:
			if String(cv["kind"]) != kd or bool(cv.get("gone", false)):
				continue
			cv["gone"] = true
			var car: Node3D = cv["car"]
			if not is_instance_valid(car):
				continue
			var tw := car.create_tween()
			tw.tween_interval(i * 1.0)
			# marche arrière hors de la place, puis cap à l'est par la ruelle
			tw.tween_property(car, "position", Vector3(float(cv["spot"].x) - 1.5, 0, LANE_E - 0.6), 1.2)
			tw.parallel().tween_property(car, "rotation:y", PI / 2.0 - 0.6, 1.2)
			tw.tween_property(car, "rotation:y", 0.0, 0.5)
			tw.tween_property(car, "position", Vector3(ALLEY_END, 0, LANE_E), 3.0)
			tw.tween_callback(car.queue_free)
			i += 1
	main.get_tree().create_timer(i * 1.0 + 6.0, true).timeout.connect(_finish)


func _finish() -> void:
	if not playing:
		return
	playing = false
	if bubble != null and is_instance_valid(bubble):
		bubble.visible = false
	if cast != null and is_instance_valid(cast):
		cast.queue_free()
	if street != null and is_instance_valid(street):
		street.queue_free()
	if main.mobilier != null and main.mobilier.cars_node != null and is_instance_valid(main.mobilier.cars_node):
		main.mobilier.cars_node.visible = true
	main.cam_pivot.position = _saved_cam
	main.cam.size = _saved_size
	main.set_speed(_saved_speed if _saved_speed > 0.0 else 1.0)
	if _cb.is_valid():
		_cb.call()
