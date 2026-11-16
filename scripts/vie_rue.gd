extends Node
## Un peu de vie dans les rues du quartier de Joe's, sans effet sur le jeu :
## le crieur de journaux au coin de Maxwell Street, la charrette du marchand de hot-dogs, le cireur de chaussures,
## des groupes qui bavardent, des gamins qui jouent à la marelle, un musicien de rue le soir devant Joe's,
## des pigeons qui picorent et s'envolent, de la vapeur qui sort des plaques d'égout, un chat dans la ruelle la nuit,
## et, à l'aube, la charrette à cheval du laitier (jusqu'à la fin des années 40).
## Chaque scène n'apparaît qu'à ses heures, et la pluie ou la neige vident les trottoirs.

const P := preload("res://scripts/props.gd")
const D := preload("res://scripts/data.gd")
const PERSON := preload("res://scripts/person.gd")

const SOUTH_Z := 10.6                # milieu du trottoir d'en face (côté sud de State Street)

var main
var node: Node3D
var scenes := {}                     # nom -> {node, h0, h1, wet (visible sous la pluie ?), winter}
var pigeons: Array = []              # {node, home, phase, fly}
var flock_t := 20.0
var flock_home := Vector3.ZERO
var flying := 0.0
var kids: Array = []
var musician
var wagon: Node3D
var wagon_day := -1
var _t := 0.0


func setup(m) -> void:
	main = m


func _process(delta: float) -> void:
	if main == null or main.level0 == null or bool(main.in_title or main.booting):
		return
	if node == null or not is_instance_valid(node):
		_build()
	var spd: float = maxf(0.0, float(main.speed_mult))
	_animate(delta, spd)
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	_schedule()


func _person(parent: Node3D, p: Vector3, rot: float, coat: Color, hat := "fedora", hat_col := Color(0.12, 0.1, 0.08), seated := false, scale_f := 1.0):
	var pp = PERSON.new()
	parent.add_child(pp)
	pp.setup(main, "passant", coat, hat_col, hat)
	pp.state = "idle"
	pp.position = p
	pp.rotation.y = rot
	if scale_f != 1.0:
		pp.scale = Vector3.ONE * scale_f
	if seated:
		pp.sit(true)
	return pp


func _scene(nm: String, h0: float, h1: float, wet := false, winter := true) -> Node3D:
	var s := Node3D.new()
	s.name = nm
	node.add_child(s)
	scenes[nm] = {"node": s, "h0": h0, "h1": h1, "wet": wet, "winter": winter}
	return s


func _on_hours(h: float, h0: float, h1: float) -> bool:
	if h0 <= h1:
		return h >= h0 and h < h1
	return h >= h0 or h < h1          # plage qui passe minuit


func _schedule() -> void:
	var h: float = main.hour()
	var wet: bool = String(main.weather) != "clair"
	var winter: bool = main.season() == "hiver"
	var on0: bool = int(main.view_level) == 0 and not bool(main.street_closed)
	for k in scenes:
		var sc: Dictionary = scenes[k]
		var vis: bool = on0 and _on_hours(h, float(sc["h0"]), float(sc["h1"]))
		if wet and not bool(sc["wet"]):
			vis = false
		if winter and not bool(sc["winter"]):
			vis = false
		# le stand de hot-dogs et le cireur achetés dans le Quartier prennent la place de la charrette et du cireur ambulants
		if main.qrt != null and ((k == "hotdogs" and main.qrt.owned.has("hotdog")) or (k == "cireur" and main.qrt.owned.has("cireur"))):
			vis = false
		(sc["node"] as Node3D).visible = vis
	# la charrette du laitier passe une fois par matin, de 5 h à 7 h, tant qu'il y a encore des chevaux en ville
	var y: int = int(main.cal_date()[0])
	if wagon == null and y < 1948 and h >= 5.0 and h < 7.0 and wagon_day != int(main.day) and on0:
		wagon_day = int(main.day)
		_spawn_wagon()


# ------------------------------------------------------------------ construction

func _build() -> void:
	node = Node3D.new()
	node.name = "VieDeRue"
	node.visible = not bool(main.far_view)
	main.level0.add_child(node)
	scenes.clear()
	pigeons.clear()
	kids.clear()
	wagon = null
	var wood := P.mat(Color(0.42, 0.28, 0.16), 0.8)
	var iron := P.metal(Color(0.12, 0.12, 0.13), 0.5)
	var white := P.mat(Color(0.92, 0.9, 0.84), 0.8)
	# ---- le crieur de journaux, au coin de Maxwell Street (matin et fin d'après-midi)
	var nw := _scene("crieur", 6.0, 19.5, false)
	var np := Vector3(D.CROSS_X + 4.6, 0.15, 9.9)
	P.box(nw, Vector3(0.9, 0.7, 0.6), np + Vector3(0.9, 0.35, 0.2), wood)
	for k in 4:
		P.box(nw, Vector3(0.55, 0.06, 0.4), np + Vector3(0.9, 0.73 + k * 0.06, 0.2), white)
	P.box(nw, Vector3(0.06, 0.9, 0.7), np + Vector3(1.38, 0.8, 0.2), P.mat(Color(0.95, 0.92, 0.8), 0.9))
	var hl := P.label(nw, "EXTRA !\nTRIBUNE", np + Vector3(1.42, 0.85, 0.2), 26, Color(0.1, 0.08, 0.06))
	hl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	hl.rotation.y = PI / 2.0
	hl.pixel_size = 0.004
	var boy = _person(nw, np, 0.4, Color(0.42, 0.36, 0.28), "cap", Color(0.25, 0.22, 0.18), false, 0.82)
	P.box(boy, Vector3(0.3, 0.04, 0.22), Vector3(0.18, 1.1, 0.28), white)
	# ---- la charrette du marchand de hot-dogs, en face de Joe's
	var hd := _scene("hotdogs", 10.0, 21.5, false)
	var hp := Vector3(12.0, 0.15, 10.9)
	P.box(hd, Vector3(1.8, 0.9, 0.9), hp + Vector3(0, 0.65, 0), white)
	P.box(hd, Vector3(1.85, 0.12, 0.95), hp + Vector3(0, 1.15, 0), P.metal(Color(0.7, 0.7, 0.72), 0.3))
	for wx in [-0.6, 0.6]:
		var wh := P.cyl(hd, 0.3, 0.06, hp + Vector3(wx, 0.3, 0.48), iron)
		wh.rotation.x = PI / 2.0
	P.cyl(hd, 0.03, 1.4, hp + Vector3(0, 1.85, 0), iron)
	var umb := P.cyl(hd, 1.1, 0.25, hp + Vector3(0, 2.6, 0), P.mat(Color(0.8, 0.15, 0.12), 0.7), 0.05)
	umb.name = "Parasol"
	var hl2 := P.label(hd, "HOT DOGS 5¢", hp + Vector3(0, 0.75, 0.47), 30, Color(0.75, 0.12, 0.1))
	hl2.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	hl2.pixel_size = 0.005
	var steam := _steam(hd, hp + Vector3(0.4, 1.25, 0), 8, 0.6)
	steam.name = "Vapeur"
	_person(hd, hp + Vector3(0, 0, -0.8), 0.0, Color(0.92, 0.9, 0.86), "none")         # le marchand, derrière sa charrette
	_person(hd, hp + Vector3(-1.2, 0, 0.6), PI * 0.75, Color(0.3, 0.26, 0.22), "cap")   # un client
	# ---- le cireur de chaussures et son client
	var sh := _scene("cireur", 8.0, 18.0, false)
	var sp := Vector3(-4.5, 0.15, 11.4)
	P.box(sh, Vector3(0.9, 0.5, 0.6), sp + Vector3(0, 0.25, 0), wood)
	P.box(sh, Vector3(0.9, 0.5, 0.15), sp + Vector3(0, 0.75, 0.25), wood)
	_person(sh, sp + Vector3(0, 0.45, 0), PI, Color(0.2, 0.2, 0.24), "fedora", Color(0.1, 0.1, 0.1), true)
	_person(sh, sp + Vector3(0, -0.15, -0.75), 0.0, Color(0.38, 0.3, 0.2), "cap", Color(0.2, 0.18, 0.15), true, 0.85)
	P.box(sh, Vector3(0.35, 0.25, 0.25), sp + Vector3(0.5, 0.12, -0.6), P.mat(Color(0.25, 0.15, 0.08), 0.6))
	# ---- deux groupes qui bavardent (ouvriers en journée, gens chics le soir)
	_group("bavards_jour", Vector3(36.0, 0.15, SOUTH_Z), 7.5, 18.0, [Color(0.35, 0.33, 0.3), Color(0.3, 0.27, 0.22), Color(0.4, 0.36, 0.3)], "cap")
	_group("bavards_soir", Vector3(-31.0, 0.15, SOUTH_Z), 18.0, 23.5, [Color(0.08, 0.08, 0.1), Color(0.5, 0.12, 0.18), Color(0.12, 0.12, 0.16)], "fedora")
	_group("bavards_maxwell", Vector3(D.CROSS_X - 4.8, 0.15, -9.0), 9.0, 21.0, [Color(0.28, 0.22, 0.16), Color(0.22, 0.24, 0.3)], "fedora", PI / 2.0)
	# ---- la ruelle O'Leary : l'échoppe du cireur, des voisins qui causent, quelqu'un au téléphone
	var as_ := _scene("cireur_ruelle", 7.5, 19.0, false)
	var ap := Vector3(12.5, 0.15, D.BACK_Z - 4.3)                 # trottoir sud de la ruelle, tourné vers la caméra
	P.box(as_, Vector3(1.6, 2.2, 0.08), ap + Vector3(0, 1.1, -0.55), P.mat(Color(0.3, 0.2, 0.12), 0.7))      # la planche du fond
	P.box(as_, Vector3(1.8, 0.1, 1.2), ap + Vector3(0, 2.25, -0.1), P.mat(Color(0.2, 0.35, 0.25), 0.7))      # l'auvent
	var sl := P.label(as_, "SHINE 5¢", ap + Vector3(0, 1.85, -0.5), 30, Color(0.95, 0.85, 0.5))
	sl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sl.pixel_size = 0.005
	P.box(as_, Vector3(0.9, 0.5, 0.6), ap + Vector3(0, 0.25, -0.2), wood)
	_person(as_, ap + Vector3(0, 0.45, -0.2), 0.0, Color(0.25, 0.2, 0.15), "fedora", Color(0.1, 0.1, 0.1), true)
	_person(as_, ap + Vector3(0, -0.15, 0.55), PI, Color(0.32, 0.3, 0.25), "cap", Color(0.2, 0.18, 0.15), true, 0.85)
	_group("bavards_ruelle", Vector3(-31.0, 0.15, D.BACK_Z - 4.4), 8.0, 21.0, [Color(0.3, 0.3, 0.28), Color(0.45, 0.2, 0.18)], "none")
	var ph := _scene("telephone", 9.0, 23.0, false)
	_person(ph, Vector3(-5.0, 0.15, D.BACK_Z - 4.3), PI, Color(0.4, 0.32, 0.22), "fedora")
	# ---- les gamins et leur marelle tracée à la craie
	var kd := _scene("gamins", 10.0, 18.5, false, false)
	var kp := Vector3(30.8, 0.155, 11.2)
	var chalk := P.mat(Color(0.95, 0.95, 0.9), 0.9)
	for i in 6:
		var cx := kp.x - 2.0 + i * 0.6
		P.box(kd, Vector3(0.56, 0.005, 0.03), Vector3(cx, kp.y, kp.z - 0.28), chalk)
		P.box(kd, Vector3(0.56, 0.005, 0.03), Vector3(cx, kp.y, kp.z + 0.28), chalk)
		P.box(kd, Vector3(0.03, 0.005, 0.56), Vector3(cx - 0.28, kp.y, kp.z), chalk)
	for k2 in 2:
		var kid = _person(kd, kp + Vector3(-1.4 + k2 * 2.2, 0, 0.0 if k2 == 0 else 0.8), -PI / 2.0 if k2 == 0 else PI, [Color(0.55, 0.2, 0.15), Color(0.2, 0.3, 0.5)][k2], "cap" if k2 == 0 else "none", Color(0.3, 0.25, 0.2), false, 0.62)
		kids.append({"node": kid, "base": kid.position, "ph": k2 * 1.7, "hop": k2 == 0})
	var ball := P.sphere(kd, 0.12, kp + Vector3(1.6, 0.12, 0.5), P.mat(Color(0.85, 0.2, 0.15), 0.6))
	ball.name = "Balle"
	# ---- le musicien de rue, le soir, devant Joe's (côté trottoir)
	var mu := _scene("musicien", 18.5, 0.5, false)
	var mp := Vector3(-9.6, 0.15, 1.5)
	musician = _person(mu, mp, 0.0, Color(0.3, 0.12, 0.1), "fedora", Color(0.15, 0.1, 0.08))
	P.box(musician, Vector3(0.45, 0.32, 0.22), Vector3(0, 1.05, 0.28), P.mat(Color(0.65, 0.1, 0.1), 0.5))    # l'accordéon
	P.box(musician, Vector3(0.47, 0.34, 0.05), Vector3(0, 1.05, 0.4), white)
	P.cyl(mu, 0.2, 0.08, mp + Vector3(0.7, 0.04, 0.4), P.mat(Color(0.12, 0.1, 0.08), 0.8), 0.24)          # le chapeau pour les pièces
	for c in 4:
		P.cyl(mu, 0.035, 0.01, mp + Vector3(0.65 + c * 0.04, 0.07, 0.38 + (c % 2) * 0.05), P.metal(Color(0.85, 0.75, 0.4), 0.3))
	# ---- les pigeons, sur le trottoir d'en face
	var pg := _scene("pigeons", 6.5, 19.0, false)
	flock_home = Vector3(-36.0, 0.15, 10.4)
	var grey := P.mat(Color(0.5, 0.52, 0.56), 0.8)
	var neck := P.mat(Color(0.3, 0.45, 0.42), 0.6)
	for i2 in 7:
		var b := Node3D.new()
		var off := Vector3(randf_range(-1.4, 1.4), 0, randf_range(-0.8, 0.8))
		b.position = flock_home + off
		b.rotation.y = randf() * TAU
		pg.add_child(b)
		P.box(b, Vector3(0.12, 0.12, 0.26), Vector3(0, 0.1, 0), grey)
		var head := Node3D.new()
		head.position = Vector3(0, 0.18, 0.13)
		b.add_child(head)
		P.sphere(head, 0.055, Vector3.ZERO, neck)
		P.box(head, Vector3(0.02, 0.02, 0.05), Vector3(0, -0.01, 0.06), P.mat(Color(0.2, 0.15, 0.1), 0.6))
		pigeons.append({"node": b, "head": head, "off": off, "ph": randf() * TAU})
	# ---- la vapeur des plaques d'égout (toujours là, plus visible la nuit et l'hiver)
	var st := _scene("egouts", 0.0, 24.0, true)
	for mx in [-58.0, 24.5, 40.0]:          # pas sur les plaques fumantes du décor (main.gd : x −34 et 14)
		P.cyl(st, 0.45, 0.02, Vector3(mx, 0.0, 6.2), P.metal(Color(0.2, 0.2, 0.21), 0.5))
		_steam(st, Vector3(mx, 0.05, 6.2), 10, 1.6)
	# ---- le chat de gouttière, la nuit, sur une poubelle de la ruelle
	var ct := _scene("chat", 20.0, 6.0, false)
	var cp := Vector3(6.5, 0.0, D.BACK_Z + 2.8)
	P.cyl(ct, 0.28, 0.75, cp + Vector3(0, 0.38, 0), P.metal(Color(0.35, 0.36, 0.36), 0.6))
	var fur := P.mat(Color(0.12, 0.1, 0.09), 0.9)
	P.box(ct, Vector3(0.18, 0.22, 0.3), cp + Vector3(0, 0.88, 0), fur)
	P.sphere(ct, 0.09, cp + Vector3(0, 1.04, 0.12), fur)
	for ex in [-0.04, 0.04]:
		P.sphere(ct, 0.015, cp + Vector3(ex, 1.06, 0.2), P.emissive(Color(0.8, 0.9, 0.3), 2.0))
	var tail := P.box(ct, Vector3(0.04, 0.04, 0.3), cp + Vector3(0, 0.8, -0.25), fur)
	tail.rotation.x = 0.6
	_schedule()


func _group(nm: String, c: Vector3, h0: float, h1: float, coats: Array, hat: String, rot0 := 0.0) -> void:
	var g := _scene(nm, h0, h1, false)
	var n := coats.size()
	for i in n:
		var a := rot0 + TAU * float(i) / float(n) + 0.3
		var p := c + Vector3(cos(a), 0, sin(a)) * 0.55
		var to := c - p
		_person(g, p, atan2(to.x, to.z), coats[i], hat)


func _steam(parent: Node3D, p: Vector3, amount: int, height: float) -> CPUParticles3D:
	var s := CPUParticles3D.new()
	s.position = p
	s.amount = amount
	s.lifetime = 2.4
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	s.emission_sphere_radius = 0.25
	s.direction = Vector3(0, 1, 0)
	s.spread = 12.0
	s.gravity = Vector3(0.15, 0.0, 0.0)
	s.initial_velocity_min = height * 0.35
	s.initial_velocity_max = height * 0.55
	s.scale_amount_min = 0.6
	s.scale_amount_max = 1.3
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 1.6))
	s.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.35))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	s.color_ramp = grad
	var qm := QuadMesh.new()
	qm.size = Vector2(0.5, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.85, 0.87, 0.9, 1.0)
	qm.material = m
	s.mesh = qm
	parent.add_child(s)
	return s


func _spawn_wagon() -> void:
	# la charrette blanche du laitier, tirée par un cheval, le long du trottoir d'en face (vers l'ouest)
	wagon = Node3D.new()
	wagon.position = Vector3(56.0, 0, 8.6)
	wagon.rotation.y = -PI / 2.0
	node.add_child(wagon)
	var horse := P.mat(Color(0.35, 0.22, 0.13), 0.8)
	var white := P.mat(Color(0.93, 0.92, 0.88), 0.7)
	var dark := P.mat(Color(0.1, 0.1, 0.1), 0.6)
	# le cheval (vers +z dans le repère de la charrette, qui avance vers l'ouest)
	P.box(wagon, Vector3(0.55, 0.6, 1.5), Vector3(0, 1.15, 1.6), horse)
	var hn := P.box(wagon, Vector3(0.3, 0.6, 0.35), Vector3(0, 1.6, 2.35), horse)
	hn.rotation.x = 0.5
	P.box(wagon, Vector3(0.25, 0.25, 0.5), Vector3(0, 1.75, 2.6), horse)
	var legs := []
	for lx in [-0.18, 0.18]:
		for lz in [1.05, 2.15]:
			var lg := Node3D.new()
			lg.position = Vector3(lx, 0.85, lz)
			wagon.add_child(lg)
			P.box(lg, Vector3(0.12, 0.85, 0.12), Vector3(0, -0.42, 0), horse)
			legs.append(lg)
	wagon.set_meta("legs", legs)
	# la caisse de la charrette et ses bouteilles de lait
	P.box(wagon, Vector3(1.4, 1.3, 2.0), Vector3(0, 1.25, -0.7), white)
	P.box(wagon, Vector3(1.5, 0.1, 2.1), Vector3(0, 1.95, -0.7), dark)
	var l1 := P.label(wagon, "BOWMAN DAIRY\nLAIT FRAIS", Vector3(0.72, 1.3, -0.7), 30, Color(0.15, 0.3, 0.55))
	l1.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l1.rotation.y = PI / 2.0
	l1.pixel_size = 0.005
	for wz in [-1.4, 0.0]:
		for wx in [-0.72, 0.72]:
			var wh := P.cyl(wagon, 0.42, 0.06, Vector3(wx, 0.42, wz), dark)
			wh.rotation.z = PI / 2.0
	var milk = _person(wagon, Vector3(0, 1.5, 0.4), 0.0, Color(0.92, 0.92, 0.9), "cap", Color(0.92, 0.92, 0.9), true)
	milk.scale = Vector3.ONE * 0.95


# ------------------------------------------------------------------ animations

func _animate(delta: float, spd: float) -> void:
	var tm := Time.get_ticks_msec() * 0.001
	if spd <= 0.0:
		return
	# les pigeons picorent ; de temps en temps tout le groupe s'envole, fait un tour et se repose
	if not pigeons.is_empty() and scenes.has("pigeons") and (scenes["pigeons"]["node"] as Node3D).visible:
		if flying > 0.0:
			flying -= delta * spd
			var k := 1.0 - absf(flying / 3.0 - 0.5) * 2.0          # 0 → 1 → 0
			for pgn in pigeons:
				var b: Node3D = pgn["node"]
				var ang := tm * 2.5 + float(pgn["ph"])
				b.position = flock_home + Vector3(pgn["off"]) + Vector3(cos(ang) * 3.0 * k, 2.8 * k + sin(ang * 3.0) * 0.15 * k, sin(ang) * 1.5 * k)
				b.rotation.y = -ang
		else:
			flock_t -= delta * spd
			if flock_t <= 0.0:
				flock_t = randf_range(25.0, 60.0)
				flying = 3.0
			for pgn2 in pigeons:
				var hd: Node3D = pgn2["head"]
				hd.rotation.x = maxf(0.0, sin(tm * 3.0 + float(pgn2["ph"]))) * 0.9
				var b2: Node3D = pgn2["node"]
				b2.position = flock_home + Vector3(pgn2["off"])
	# les gamins sautent à cloche-pied sur la marelle, l'autre attend son tour en dansant d'un pied sur l'autre
	for kd in kids:
		var n: Node3D = kd["node"]
		if not is_instance_valid(n):
			continue
		var ph := tm * 4.0 + float(kd["ph"])
		if bool(kd["hop"]):
			var x := fmod(tm * 0.6 + float(kd["ph"]), 2.0)
			var base: Vector3 = kd["base"]
			n.position = base + Vector3(x * 1.4, absf(sin(ph * 1.5)) * 0.18, 0)
		else:
			n.rotation.y = PI + sin(ph * 0.5) * 0.3
	# le musicien joue de l'accordéon : il se balance
	if musician != null and is_instance_valid(musician) and (musician.get_parent() as Node3D).visible:
		musician.rotation.z = sin(tm * 2.2) * 0.05
		musician._arm.rotation.x = -1.2 + sin(tm * 4.4) * 0.25
		musician._arm2.rotation.x = -1.2 - sin(tm * 4.4) * 0.25
	# la charrette du laitier avance au pas
	if wagon != null and is_instance_valid(wagon):
		wagon.position.x -= 2.2 * delta * spd
		var legs: Array = wagon.get_meta("legs", [])
		for i in legs.size():
			(legs[i] as Node3D).rotation.x = sin(tm * 6.0 + i * PI * 0.5) * 0.35
		wagon.visible = int(main.view_level) == 0
		if wagon.position.x < -110.0:
			wagon.queue_free()
			wagon = null
