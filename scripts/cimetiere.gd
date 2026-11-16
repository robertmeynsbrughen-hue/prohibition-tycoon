extends Node
## Le cimetière de Mount Carmel, sur State Street, à l'ouest (là où était le palais de justice).
## Quand la famille enterre un des siens, le cortège part du parking derrière Joe's : voiture ouvreuse,
## corbillard fleuri, les hommes à pied, la voiture du Parrain, la famille. Il prend la ruelle, descend
## Maxwell Street, remonte State Street vers l'ouest (rues fermées par la police) et entre au cimetière,
## où le cercueil est descendu dans la tombe.

const P := preload("res://scripts/props.gd")
const NAT := preload("res://scripts/nature.gd")
const PERSON := preload("res://scripts/person.gd")
const X0 := -117.0
const X1 := -95.5
const FRONT_Z := -1.2                 # la grille, au bord du trottoir nord de State Street
const BACK_Z := -27.0
const GATE_X := -106.0
const GRAVE := Vector3(-102.5, 0, -8.0)
const SPEED := 2.4                    # m/s : l'allure d'un cortège au pas
# le trajet : parking de Joe's → ruelle → Maxwell Street → State Street vers l'ouest → la grille → la tombe
const PATH := [Vector3(32.5, 0, -20.6), Vector3(32.5, 0, -26.6), Vector3(-18.2, 0, -26.6), Vector3(-18.2, 0, 5.4),
	Vector3(GATE_X, 0, 5.4), Vector3(GATE_X, 0, 0.5), Vector3(GATE_X, 0, -6.0), Vector3(GATE_X, 0, -18.0)]

var main
var emp
var node: Node3D
var pit: Node3D
var playing := false
var members: Array = []               # {n, off, side, walker}
var s := 0.0
var _len := 0.0
var _seg: Array = []
var _phase := ""
var _t := 0.0
var _names: Array = []


func setup(m, e) -> void:
	main = m
	emp = e
	var acc := 0.0
	for i in PATH.size() - 1:
		var l: float = (PATH[i + 1] as Vector3).distance_to(PATH[i])
		_seg.append([acc, l])
		acc += l
	_len = acc


func _process(delta: float) -> void:
	if main == null or main.level0 == null or bool(main.in_title) or bool(main.booting):
		return
	if node == null or not is_instance_valid(node):
		_build()
	if playing:
		_run(delta)


# ================================================================== LE CIMETIÈRE

func _build() -> void:
	node = Node3D.new()
	node.name = "CimetiereMountCarmel"
	main.level0.add_child(node)
	var w := X1 - X0
	var d := FRONT_Z - BACK_Z
	var cx := (X0 + X1) / 2.0
	var cz := (FRONT_Z + BACK_Z) / 2.0
	var stone := P.mat(Color(0.62, 0.6, 0.56), 0.9)
	var stone2 := P.mat(Color(0.5, 0.49, 0.46), 0.9)
	var marble := P.mat(Color(0.86, 0.85, 0.82), 0.6)
	var iron := P.metal(Color(0.06, 0.06, 0.07), 0.5)
	var bronze := P.metal(Color(0.32, 0.38, 0.3), 0.5)
	P.box(node, Vector3(w, 0.06, d), Vector3(cx, 0.0, cz), NAT.grass(Color(0.2, 0.3, 0.17)))
	# muret de pierre et grille en fer forgé sur State Street, porche d'entrée au milieu
	for side in [[X0, GATE_X - 1.6], [GATE_X + 1.6, X1]]:
		var a: float = side[0]
		var b: float = side[1]
		P.box(node, Vector3(b - a, 0.6, 0.4), Vector3((a + b) / 2.0, 0.3, FRONT_Z), stone)
		var k := 0
		var x := a + 0.2
		while x < b:
			P.box(node, Vector3(0.04, 1.4, 0.04), Vector3(x, 1.2, FRONT_Z), iron)
			P.sphere(node, 0.05, Vector3(x, 1.92, FRONT_Z), iron)
			x += 0.3
			k += 1
		P.box(node, Vector3(b - a, 0.05, 0.05), Vector3((a + b) / 2.0, 1.75, FRONT_Z), iron)
	# murs de côté et du fond
	P.box(node, Vector3(0.4, 1.8, d), Vector3(X0, 0.9, cz), stone2)
	P.box(node, Vector3(0.4, 1.8, d), Vector3(X1, 0.9, cz), stone2)
	P.box(node, Vector3(w, 2.2, 0.4), Vector3(cx, 1.1, BACK_Z), stone2)
	# le porche : deux piliers, une arche de fer, le nom du cimetière
	for px in [GATE_X - 1.6, GATE_X + 1.6]:
		P.box(node, Vector3(0.7, 2.6, 0.7), Vector3(px, 1.3, FRONT_Z), stone)
		P.box(node, Vector3(0.85, 0.2, 0.85), Vector3(px, 2.7, FRONT_Z), stone2)
		var urn := P.cyl(node, 0.22, 0.4, Vector3(px, 3.0, FRONT_Z), stone, 0.12)
		urn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k2 in 9:
		var ax := GATE_X - 1.3 + k2 * 0.325
		var hh := 0.4 * sin(PI * k2 / 8.0)
		P.box(node, Vector3(0.05, 0.6 + hh, 0.05), Vector3(ax, 2.9 + hh / 2.0, FRONT_Z), iron)
	P.box(node, Vector3(3.2, 0.08, 0.08), Vector3(GATE_X, 2.6, FRONT_Z), iron)
	var sign := P.label(node, "MOUNT CARMEL", Vector3(GATE_X, 3.6, FRONT_Z + 0.1), 40, Color(0.92, 0.88, 0.75))
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sign.pixel_size = 0.008
	# l'allée de gravier, de la grille à la chapelle
	P.box(node, Vector3(2.2, 0.07, d - 4.0), Vector3(GATE_X, 0.01, FRONT_Z - (d - 4.0) / 2.0), NAT.gravel(Color(0.68, 0.64, 0.56)))
	# la chapelle au fond, toit à deux pans, croix, porte de bois
	var ch := Vector3(GATE_X, 0, BACK_Z + 3.4)
	P.box(node, Vector3(4.6, 4.2, 5.0), ch + Vector3(0, 2.1, 0), stone)
	# toit à deux pans : faîtage de l'avant vers l'arrière, pignon triangulaire sur la façade (la croix au sommet)
	var slate := P.mat(Color(0.24, 0.26, 0.28), 0.8)
	for sx in [-1.0, 1.0]:
		var rf := P.box(node, Vector3(3.1, 0.18, 5.4), ch + Vector3(sx * 1.19, 5.09, 0), slate)
		rf.rotation.z = -sx * 0.65
	for gz in [2.5, -2.5]:
		for st in 6:
			var gw := 4.6 * (1.0 - (st + 0.5) / 6.0)
			P.box(node, Vector3(gw, 0.3, 0.14), ch + Vector3(0, 4.35 + st * 0.3, gz), stone)
	P.box(node, Vector3(0.12, 1.1, 0.12), ch + Vector3(0, 6.45, 2.5), stone)
	P.box(node, Vector3(0.6, 0.12, 0.12), ch + Vector3(0, 6.65, 2.5), stone)
	P.box(node, Vector3(1.2, 2.2, 0.08), ch + Vector3(0, 1.1, 2.52), P.mat(Color(0.3, 0.18, 0.1), 0.7))
	var rose := P.cyl(node, 0.5, 0.06, ch + Vector3(0, 3.3, 2.53), P.emissive(Color(0.9, 0.6, 0.3), 0.6))
	rose.rotation.x = PI / 2.0
	# les tombes : stèles, croix, obélisques, en rangées un peu de travers
	var rng := RandomNumberGenerator.new()
	rng.seed = 1931
	var z := FRONT_Z - 3.6
	while z > BACK_Z + 7.5:
		var x2 := X0 + 1.4
		while x2 < X1 - 1.0:
			if absf(x2 - GATE_X) > 1.9 and not (absf(x2 - GRAVE.x) < 1.6 and absf(z - GRAVE.z) < 1.8) and rng.randf() < 0.85:
				_tomb(Vector3(x2 + rng.randf_range(-0.2, 0.2), 0, z + rng.randf_range(-0.2, 0.2)), rng, stone, stone2, marble, bronze)
			x2 += 2.2
		z -= 2.6
	# deux mausolées de familles du milieu, au fond, de part et d'autre de la chapelle
	for mx in [X0 + 3.0, X1 - 3.0]:
		P.box(node, Vector3(3.0, 2.8, 3.0), Vector3(mx, 1.4, BACK_Z + 2.6), marble)
		P.box(node, Vector3(3.4, 0.3, 3.4), Vector3(mx, 2.95, BACK_Z + 2.6), stone)
		for cl in [-0.9, 0.9]:
			P.cyl(node, 0.16, 2.4, Vector3(mx + cl, 1.2, BACK_Z + 4.2), marble)
		P.box(node, Vector3(1.0, 1.8, 0.06), Vector3(mx, 0.9, BACK_Z + 4.12), bronze)
	# cyprès sombres le long des murs
	for tz in [-4.0, -10.0, -16.0, -22.0]:
		for tx in [X0 + 0.9, X1 - 0.9]:
			for f in 3:
				NAT.cone(node, 0.7 - f * 0.18, 1.6, Vector3(tx, 0.8 + f * 1.2, tz), Color(0.08, 0.2, 0.12).lightened(f * 0.04))
	# la neige, quand il neige
	if main.snow_cover != null and is_instance_valid(main.snow_cover):
		P.box(main.snow_cover, Vector3(w - 0.5, 0.02, d - 0.5), Vector3(cx, 0.07, cz), P.mat(Color(0.93, 0.94, 0.98), 0.9))
	main._click_area(node, Vector3(GATE_X, 1.5, FRONT_Z - 1.0), Vector3(4.0, 3.0, 2.0), func(): main.show_banner("Le cimetière de Mount Carmel. La famille y enterre les siens."))


func _tomb(p: Vector3, rng: RandomNumberGenerator, stone: Material, stone2: Material, marble: Material, bronze: Material) -> void:
	var kind := rng.randi() % 6
	var m: Material = [stone, stone2, marble][rng.randi() % 3]
	match kind:
		0, 1:
			var st := P.box(node, Vector3(0.7, 0.9, 0.16), p + Vector3(0, 0.45, 0), m)
			st.rotation.z = rng.randf_range(-0.06, 0.06)
			var top := P.cyl(node, 0.35, 0.16, p + Vector3(0, 0.9, 0), m)
			top.rotation.x = PI / 2.0
		2:
			P.box(node, Vector3(0.12, 1.2, 0.12), p + Vector3(0, 0.6, 0), m)
			P.box(node, Vector3(0.6, 0.12, 0.12), p + Vector3(0, 0.9, 0), m)
			P.box(node, Vector3(0.5, 0.2, 0.3), p + Vector3(0, 0.1, 0), stone2)
		3:
			P.box(node, Vector3(0.45, 0.4, 0.45), p + Vector3(0, 0.2, 0), stone2)
			P.cyl(node, 0.18, 1.6, p + Vector3(0, 1.2, 0), m, 0.04)
		4:
			P.box(node, Vector3(0.9, 0.25, 1.9), p + Vector3(0, 0.12, -0.8), m)
			P.box(node, Vector3(0.8, 0.7, 0.14), p + Vector3(0, 0.6, 0.1), m)
		_:
			P.box(node, Vector3(0.7, 0.8, 0.16), p + Vector3(0, 0.4, 0), m)
			var ang := P.sphere(node, 0.16, p + Vector3(0, 1.05, 0), bronze)
			ang.scale = Vector3(1.0, 1.5, 0.8)
	if rng.randf() < 0.3:
		P.sphere(node, 0.1, p + Vector3(0.2, 0.08, 0.3), P.mat([Color(0.85, 0.1, 0.15), Color(0.95, 0.95, 0.9), Color(0.95, 0.8, 0.2)][rng.randi() % 3], 0.8))


# ================================================================== LE CORTÈGE

func _point(dist: float) -> Array:
	# la position et la direction sur le trajet, à cette distance du départ
	dist = clampf(dist, 0.0, _len)
	for i in _seg.size():
		var a: float = _seg[i][0]
		var l: float = _seg[i][1]
		if dist <= a + l or i == _seg.size() - 1:
			var p0: Vector3 = PATH[i]
			var p1: Vector3 = PATH[i + 1]
			var t := clampf((dist - a) / maxf(0.001, l), 0.0, 1.0)
			return [p0.lerp(p1, t), (p1 - p0).normalized()]
	return [PATH[0], Vector3(1, 0, 0)]


func start(names: Array) -> void:
	if playing or main.level0 == null:
		return
	if node == null or not is_instance_valid(node):
		_build()
	playing = true
	_names = names
	_phase = "route"
	main._close_street(true, true)
	var g := Node3D.new()
	main.level0.add_child(g)
	members = []
	# voiture ouvreuse avec la croix, corbillard fleuri
	var lead: Node3D = P.sedan(g, Vector3.ZERO, Color(0.03, 0.03, 0.035), 0.0)
	var cross := P.label(lead, "✝", Vector3(0.0, 2.25, 0), 50, Color(0.95, 0.95, 0.9))
	cross.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	members.append({"n": lead, "off": 0.0, "stop": _len})                         # jusque devant la chapelle
	var hearse: Node3D = P.cadillac(g, Vector3.ZERO, 0.0, Color(0.02, 0.02, 0.02))
	for i in 10:
		P.sphere(hearse, 0.18, Vector3(-1.6 + i * 0.36, 2.15, randf_range(-0.4, 0.4)), P.mat([Color(0.9, 0.1, 0.15), Color(1, 1, 1), Color(0.95, 0.85, 0.2)][i % 3]))
	members.append({"n": hearse, "off": 7.0, "stop": float(_seg[6][0]) + 2.0})      # à côté de la tombe
	# les hommes de la famille, à pied, deux par deux
	var walkers := mini(8, 3 + names.size() * 2)
	for j in walkers:
		var p = PERSON.new()
		g.add_child(p)
		p.setup(main, "gangster", Color(0.03, 0.03, 0.04), Color(0.02, 0.02, 0.02), "fedora")
		p.state = "idle"
		var off := 11.5 + int(j / 2.0) * 1.4
		members.append({"n": p, "off": off, "side": -0.55 if j % 2 == 0 else 0.55, "walker": true, "stop": float(_seg[6][0]) - (off - 11.5) * 0.8})
	var back := 11.5 + int((walkers + 1) / 2.0) * 1.4 + 3.5
	# le Parrain dans sa voiture, puis la limousine de la famille
	var mine: Array = main._parrain_cars()
	var boss_car: Node3D = main.make_car(String(emp.boss_car), g, Vector3.ZERO, 0.0) if mine.is_empty() else main._coll_car(String(mine[randi() % mine.size()]), g, Vector3.ZERO, 0.0)
	members.append({"n": boss_car, "off": back, "stop": float(_seg[4][0]) - 3.0})       # garée dans State Street, devant la grille
	var fam: Node3D = main.street_car("sedan", g, Vector3.ZERO, 0.0, Color(0.02, 0.02, 0.025))
	members.append({"n": fam, "off": back + 6.0, "stop": float(_seg[4][0]) - 9.0})
	for mb in members:
		(mb["n"] as Node3D).visible = false
	if main.boss_figure != null and is_instance_valid(main.boss_figure):
		main.boss_figure.visible = false
	node.set_meta("cortege", g)
	s = 0.0
	main.show_banner("Obsèques de %s : la ruelle, Maxwell Street et State Street sont fermées. Le cortège part du parking de Joe's pour le cimetière de Mount Carmel." % ", ".join(names))


func _run(delta: float) -> void:
	var dt := delta * minf(float(main.speed_mult), 2.0)
	if dt <= 0.0:
		return
	match _phase:
		"route":
			s += SPEED * dt
			var done := true
			for mb in members:
				var n: Node3D = mb["n"]
				if not is_instance_valid(n):
					continue
				var my_s: float = s - float(mb["off"])
				# les voitures restent dans la rue, seul le corbillard et la voiture ouvreuse entrent dans le cimetière
				var stop_at: float = float(mb["stop"])
				my_s = minf(my_s, stop_at)
				if my_s < stop_at:
					done = false
				n.visible = my_s > 0.0
				var pd := _point(my_s)
				var pos: Vector3 = pd[0]
				var dir: Vector3 = pd[1]
				if mb.has("side"):
					pos += Vector3(-dir.z, 0, dir.x) * float(mb["side"])
				n.position = pos + Vector3(0, 0.0, 0)
				if bool(mb.get("walker", false)):
					n.rotation.y = atan2(dir.x, dir.z)
					n._phase += dt * 6.0
					n._leg_l.rotation.x = sin(n._phase) * 0.4
					n._leg_r.rotation.x = -sin(n._phase) * 0.4
				else:
					n.rotation.y = lerp_angle(n.rotation.y, atan2(-dir.z, dir.x), minf(1.0, dt * 5.0))
			if done:
				_ceremony()
		"ceremony":
			_t -= dt
			if _t <= 0.0:
				_finish()


func _ceremony() -> void:
	# les hommes se rangent autour de la tombe ; le cercueil descend ; une minute de silence
	_phase = "ceremony"
	_t = 14.0
	if pit != null and is_instance_valid(pit):
		pit.queue_free()
	pit = Node3D.new()
	node.add_child(pit)
	P.box(pit, Vector3(1.2, 0.02, 2.3), GRAVE + Vector3(0, 0.04, 0), P.mat(Color(0.08, 0.06, 0.05), 0.95))
	var mound := P.sphere(pit, 0.6, GRAVE + Vector3(1.4, 0.0, 0), P.mat(Color(0.32, 0.22, 0.14), 0.95), true)
	mound.scale = Vector3(1.2, 0.6, 2.0)
	var coffin := P.box(pit, Vector3(0.7, 0.45, 2.0), GRAVE + Vector3(0, 0.6, 0), P.mat(Color(0.35, 0.2, 0.1), 0.4))
	P.box(coffin, Vector3(0.72, 0.04, 2.02), Vector3(0, 0.24, 0), P.metal(Color(0.8, 0.65, 0.3), 0.3))
	for f in 6:
		P.sphere(coffin, 0.12, Vector3(randf_range(-0.2, 0.2), 0.3, -0.6 + f * 0.24), P.mat([Color(0.9, 0.1, 0.15), Color(1, 1, 1)][f % 2], 0.8))
	var tw := coffin.create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(coffin, "position:y", GRAVE.y - 0.9, 5.0)
	var k := 0
	var walkers: Array = []
	for mb in members:
		if bool(mb.get("walker", false)):
			walkers.append(mb["n"])
	for w in walkers:
		var ang := PI * 0.15 + float(k) / maxf(1.0, walkers.size() - 1) * PI * 0.7
		var spot := GRAVE + Vector3(-cos(ang) * 2.2, 0, sin(ang) * 2.0)
		(w as Node3D).go([spot])
		k += 1
	main.show_banner("Mount Carmel : un prêtre bénit le cercueil de %s. Les hommes ôtent leur chapeau." % ", ".join(_names))


func _finish() -> void:
	playing = false
	_phase = ""
	if node != null and node.has_meta("cortege"):
		var g = node.get_meta("cortege")
		if is_instance_valid(g):
			(g as Node3D).queue_free()
		node.remove_meta("cortege")
	members = []
	if pit != null and is_instance_valid(pit):
		var keep := pit
		pit = null
		# la tombe fraîchement fleurie reste quelques jours… puis devient une tombe comme les autres
		keep.get_tree().create_timer(60.0, false).timeout.connect(keep.queue_free)
	main._close_street(false)
	main.refresh_boss_figure()
