extends Node
## Les villes en 3D : la base de la famille à Detroit (quais, rivière, pont, le Canada en face) et à New York (Bowery, métro aérien, gratte-ciel).

const P := preload("res://scripts/props.gd")
const ED := preload("res://scripts/empire_data.gd")
const PERSON := preload("res://scripts/person.gd")
const ORIGIN := {"detroit": -1200.0, "newyork": -1900.0}

var main
var nodes := {}


func setup(m) -> void:
	main = m


func refresh() -> void:
	for c in ORIGIN:
		if main.empire.city_open(c) and not nodes.has(c):
			_build(c)
	if main.ui.has("city_btn"):
		main.ui["city_btn"].visible = nodes.size() > 0


func cycle() -> void:
	# Joe's → Detroit → New York → Joe's
	var order := ["chicago"]
	for c in ["detroit", "newyork"]:
		if nodes.has(c):
			order.append(c)
	var cur := "chicago"
	for c2 in nodes:
		if absf(main.cam_pivot.position.x - float(ORIGIN[c2])) < 80.0:
			cur = c2
	var nxt: String = order[(order.find(cur) + 1) % order.size()]
	if nxt == "chicago":
		main.set_level(0)
		main.cam_bounds = Rect2(-45.0, -42.0, 90.0, 60.0)
		main.cam_pivot.position = Vector3(0, 0, -4)
		main.show_banner("Retour à Chicago, chez Joe's.")
		return
	focus(nxt)


func focus(c: String) -> void:
	if not nodes.has(c):
		return
	main.set_level(0)
	var x0: float = ORIGIN[c]
	main.cam_bounds = Rect2(x0 - 45.0, -40.0, 90.0, 75.0)
	main.cam_pivot.position = Vector3(x0, 0, -2)
	var home: String = ED.CITIES[c]["home"]
	main.show_banner("%s — ta base de %s." % [ED.CITIES[c]["nom"], ED.DISTRICTS[home]["nom"]])


func _build(c: String) -> void:
	var g := Node3D.new()
	main.level0.add_child(g)
	nodes[c] = g
	var x0: float = ORIGIN[c]
	# sol, chaussée, trottoirs, marquages
	P.box(g, Vector3(120, 0.1, 72), Vector3(x0, -0.06, -24), main.road_mat)
	P.box(g, Vector3(110, 0.2, 3.0), Vector3(x0, 0.05, 0.4), main.walk_mat)
	P.box(g, Vector3(110, 0.2, 3.0), Vector3(x0, 0.05, 10.6), main.walk_mat)
	var yellow := P.mat(Color(0.75, 0.68, 0.45))
	for mx in range(-52, 54, 6):
		P.box(g, Vector3(2.5, 0.02, 0.15), Vector3(x0 + mx, 0.01, 5.5), yellow)
	for lx in [-30.0, -15.0, 0.0, 15.0, 30.0]:
		main._lamp(Vector3(x0 + lx, 0, 1.7))
	if c == "detroit":
		_detroit(g, x0)
	else:
		_newyork(g, x0)
	_traffic(g, x0, c)


func _base_building(g: Node3D, x: float, name: String, col: Color, neon: Color, h: float) -> void:
	# la base de la famille : un immeuble dont le dernier étage est une suite de luxe vue en coupe (la planque)
	var brick := P.tmat(col, "brique")
	var hb := h - 3.4                                   # hauteur sous la suite
	P.box(g, Vector3(14, hb, 10), Vector3(x, hb / 2.0, -6.2), brick)
	P.box(g, Vector3(14.4, 0.3, 10.4), Vector3(x, hb + 0.15, -6.2), P.mat(Color(0.2, 0.18, 0.16)))
	var win := P.emissive(Color(1.0, 0.82, 0.5), 0.9)
	var fl := 0
	while 3.6 + fl * 3.2 + 0.85 < hb - 0.2:              # seulement les étages qui tiennent sous la corniche
		for wx in 5:
			P.box(g, Vector3(1.1, 1.5, 0.06), Vector3(x - 5.0 + wx * 2.5, 3.6 + fl * 3.2, -1.17), win if randf() < 0.7 else main.window_dark_mat)
		fl += 1
	P.box(g, Vector3(3.0, 2.6, 0.08), Vector3(x, 1.3, -1.15), P.mat(Color(0.2, 0.1, 0.05), 0.6))
	P.box(g, Vector3(6.0, 0.15, 1.6), Vector3(x, 2.9, -0.4), P.mat(Color(0.45, 0.06, 0.06), 0.8))
	var l := P.label(g, name, Vector3(x, hb - 0.75, -1.0), 64, neon)
	l.modulate = Color(neon.r * 2.0, neon.g * 2.0, neon.b * 2.0)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.no_depth_test = false
	P.light(g, Vector3(x, 3.6, 0.6), 8.0, neon, 1.2)
	# deux gardes en pardessus devant la porte
	for gx in [-2.2, 2.2]:
		var p = PERSON.new()
		g.add_child(p)
		p.setup(main, "gangster", Color(0.05, 0.05, 0.06), Color(0.02, 0.02, 0.02), "fedora")
		p.state = "idle"
		p.position = Vector3(x + gx, 0, 0.2)
	_penthouse(g, x, hb + 0.3, brick)


func _penthouse(g: Node3D, x: float, y: float, brick: Material) -> void:
	# la suite du dernier étage, sans toit et avec des murs bas côté rue (comme Joe's) : on voit dedans
	var wall := P.tmat(Color(0.5, 0.42, 0.3), "papier", 1.2)
	var dark_wood := P.tmat(Color(0.3, 0.16, 0.08), "planche", 0.8, 0.35)
	var gold := P.metal(Color(0.85, 0.68, 0.3), 0.25)
	var velvet := P.mat(Color(0.45, 0.05, 0.08), 0.85)
	var cream := P.mat(Color(0.88, 0.84, 0.74), 0.8)
	var s := Node3D.new()
	s.position = Vector3(x, y, -6.2)
	g.add_child(s)
	# sol : parquet et grand tapis
	P.box(s, Vector3(13.6, 0.08, 9.6), Vector3(0, 0.04, 0), P.tmat(Color(0.42, 0.26, 0.14), "planche", 1.6, 0.5))
	P.box(s, Vector3(7.0, 0.02, 4.6), Vector3(0.5, 0.09, 0.4), velvet)
	P.box(s, Vector3(6.6, 0.025, 4.2), Vector3(0.5, 0.095, 0.4), P.mat(Color(0.6, 0.12, 0.12), 0.9))
	# murs : fond et gauche pleine hauteur (papier peint), droite et façade basses
	P.box(s, Vector3(14, 3.2, 0.3), Vector3(0, 1.6, -4.85), brick)
	P.box(s, Vector3(13.4, 3.0, 0.04), Vector3(0, 1.6, -4.68), wall)
	P.box(s, Vector3(0.3, 3.2, 10), Vector3(-6.85, 1.6, 0), brick)
	P.box(s, Vector3(0.04, 3.0, 9.4), Vector3(-6.68, 1.6, 0), wall)
	P.box(s, Vector3(0.3, 0.8, 10), Vector3(6.85, 0.4, 0), brick)
	P.box(s, Vector3(14, 0.8, 0.3), Vector3(0, 0.4, 4.85), brick)
	for bx in range(-6, 7, 2):
		P.cyl(s, 0.04, 0.5, Vector3(bx, 1.05, 4.85), gold)
	P.box(s, Vector3(14, 0.05, 0.08), Vector3(0, 1.32, 4.85), gold)
	# moulures et tableau
	P.box(s, Vector3(13.4, 0.12, 0.08), Vector3(0, 3.0, -4.64), gold)
	P.box(s, Vector3(2.0, 1.3, 0.06), Vector3(-2.5, 1.9, -4.62), gold)
	P.box(s, Vector3(1.8, 1.1, 0.07), Vector3(-2.5, 1.9, -4.6), P.mat(Color(0.25, 0.32, 0.22), 0.8))
	# lit à baldaquin
	P.box(s, Vector3(2.4, 0.5, 2.8), Vector3(4.2, 0.35, -3.0), cream)
	P.box(s, Vector3(2.5, 0.35, 2.9), Vector3(4.2, 0.18, -3.0), dark_wood)
	P.box(s, Vector3(2.6, 1.4, 0.15), Vector3(4.2, 0.8, -4.5), velvet)
	for cx in [3.0, 5.4]:
		P.cyl(s, 0.06, 2.4, Vector3(cx, 1.2, -4.4), dark_wood)
		P.cyl(s, 0.06, 2.4, Vector3(cx, 1.2, -1.7), dark_wood)
	P.box(s, Vector3(2.6, 0.08, 2.9), Vector3(4.2, 2.4, -3.05), velvet)
	for pz in [-4.1, -3.6]:
		P.box(s, Vector3(0.7, 0.18, 0.4), Vector3(4.2 + (pz + 3.85) * 2.0, 0.68, pz), cream)
	# salon : canapé, fauteuils, table basse, bar roulant
	P.box(s, Vector3(3.0, 0.45, 0.9), Vector3(0.5, 0.33, -1.6), velvet)
	P.box(s, Vector3(3.0, 0.7, 0.25), Vector3(0.5, 0.65, -2.0), velvet)
	for ax in [-1.6, 2.6]:
		P.box(s, Vector3(0.9, 0.45, 0.9), Vector3(ax, 0.33, 0.6), velvet)
		P.box(s, Vector3(0.9, 0.6, 0.2), Vector3(ax, 0.6, 0.9 if ax < 0.0 else 0.25), velvet)
	P.box(s, Vector3(1.6, 0.08, 0.9), Vector3(0.5, 0.45, 0.4), P.mat(Color(0.12, 0.1, 0.1), 0.15))
	P.box(s, Vector3(1.4, 0.35, 0.7), Vector3(0.5, 0.25, 0.4), dark_wood)
	P.box(s, Vector3(0.5, 0.12, 0.35), Vector3(0.3, 0.55, 0.4), P.mat(Color(0.3, 0.5, 0.25), 0.8))   # liasses de billets
	P.box(s, Vector3(1.0, 0.8, 0.5), Vector3(-5.6, 0.45, -3.8), dark_wood)
	for i in 5:
		P.cyl(s, 0.05, 0.28, Vector3(-5.95 + i * 0.17, 1.0, -3.8), P.emissive([Color(0.6, 0.35, 0.1), Color(0.75, 0.75, 0.7), Color(0.2, 0.45, 0.2)][i % 3], 0.4))
	# bureau et coffre-fort
	P.box(s, Vector3(1.8, 0.08, 0.9), Vector3(-4.6, 0.8, -1.2), dark_wood)
	P.box(s, Vector3(1.7, 0.75, 0.8), Vector3(-4.6, 0.4, -1.2), dark_wood)
	P.box(s, Vector3(0.8, 1.0, 0.7), Vector3(-6.1, 0.5, 2.6), P.metal(Color(0.22, 0.24, 0.26), 0.4))
	var dial := P.cyl(s, 0.12, 0.04, Vector3(-5.73, 0.6, 2.6), gold)
	dial.rotation_degrees = Vector3(0, 0, 90)
	# plantes, lampes et lustre
	for pp in [Vector3(-6.0, 0, -4.1), Vector3(6.1, 0, 4.0)]:
		P.cyl(s, 0.22, 0.45, pp + Vector3(0, 0.22, 0), P.mat(Color(0.75, 0.72, 0.65)))
		P.sphere(s, 0.45, pp + Vector3(0, 0.8, 0), P.mat(Color(0.15, 0.35, 0.15), 0.9))
	for lp in [Vector3(-2.0, 0, -0.6), Vector3(2.8, 0, -1.2)]:
		P.cyl(s, 0.03, 1.4, lp + Vector3(0, 0.7, 0), gold)
		P.cyl(s, 0.22, 0.25, lp + Vector3(0, 1.45, 0), P.emissive(Color(1.0, 0.85, 0.6), 1.4))
	P.light(s, Vector3(0, 2.6, -0.5), 9.0, Color(1.0, 0.8, 0.55), 1.4)
	# deux gardes armés à l'intérieur de la suite
	for gp in [[Vector3(-3.4, 0.08, 2.8), 0.5], [Vector3(5.6, 0.08, 1.6), -0.6]]:
		var gd = PERSON.new()
		s.add_child(gd)
		gd.setup(main, "garde", Color(0.04, 0.04, 0.05), Color(0.02, 0.02, 0.02), "fedora")
		gd.state = "idle"
		gd.position = gp[0]
		gd.rotation.y = gp[1]
		gd.set_weapon("thompson")


func _detroit(g: Node3D, x0: float) -> void:
	var cols := [Color(0.42, 0.22, 0.17), Color(0.36, 0.3, 0.25), Color(0.5, 0.36, 0.26)]
	main._fill_buildings([[x0 - 52.0, x0 - 9.0], [x0 + 9.0, x0 + 52.0]], -1.2, 5.0, 11.0, Vector2(0, 0), cols)
	_base_building(g, x0, "CORKTOWN HOTEL", Color(0.45, 0.26, 0.2), Color(0.35, 0.8, 1.0), 13.0)
	# usines automobiles au fond : halls et cheminées qui fument
	for i in 4:
		var fx := x0 - 36.0 + i * 24.0
		P.box(g, Vector3(18, 8, 12), Vector3(fx, 4, -30), P.tmat(Color(0.4, 0.38, 0.36), "brique"))
		for sx in [-5.0, 5.0]:
			P.cyl(g, 0.9, 22, Vector3(fx + sx, 11, -33), P.tmat(Color(0.45, 0.25, 0.2), "brique"))
			if randf() < 0.6:
				main._smoke(Vector3(fx + sx, 22.5, -33))
	var factory := P.label(g, "MOTOR CITY", Vector3(x0, 10.5, -23.8), 90, Color(0.9, 0.85, 0.7))
	factory.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	factory.no_depth_test = false
	# la rivière Detroit, les quais et le Canada en face
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.12, 0.22, 0.32)
	water.metallic = 0.4
	water.roughness = 0.15
	P.box(g, Vector3(120, 0.05, 40), Vector3(x0, -0.3, 32), water)
	P.box(g, Vector3(120, 1.0, 1.0), Vector3(x0, -0.2, 12.4), P.tmat(Color(0.45, 0.43, 0.4), "pierre"))
	for px in [-24.0, 8.0]:
		P.box(g, Vector3(4, 0.25, 12), Vector3(x0 + px, 0.1, 18), P.tmat(Color(0.4, 0.3, 0.2), "planche", 1.0))
		for k in 6:
			P.box(g, Vector3(0.8, 0.8, 0.8), Vector3(x0 + px + randf_range(-1.2, 1.2), 0.65, 14 + k * 1.6), P.mat(Color(0.55, 0.4, 0.22)))
	P.box(g, Vector3(120, 1.2, 14), Vector3(x0, 0.4, 58), P.mat(Color(0.25, 0.32, 0.2)))
	var can := Color(0.35, 0.33, 0.35)
	for i2 in 10:
		var bh := randf_range(3.0, 9.0)
		P.box(g, Vector3(randf_range(5, 9), bh, 6), Vector3(x0 - 50 + i2 * 11, bh / 2.0 + 1.0, 60), P.mat(can))
	var cl := P.label(g, "CANADA · WINDSOR", Vector3(x0 + 20, 12, 57), 110, Color(0.95, 0.4, 0.35))
	cl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	cl.no_depth_test = false
	P.box(g, Vector3(8, 6, 6), Vector3(x0 - 28, 4, 60), P.tmat(Color(0.55, 0.45, 0.35), "brique"))
	var dl := P.label(g, "DISTILLERIE DE WINDSOR", Vector3(x0 - 28, 8, 56.8), 60, Color(1.0, 0.85, 0.5))
	dl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	# le pont suspendu (ouvert en 1929)
	var steel := P.metal(Color(0.25, 0.42, 0.5), 0.5)
	var bx := x0 + 40.0
	for tz in [16.0, 50.0]:
		for tx in [-2.0, 2.0]:
			P.box(g, Vector3(0.8, 26, 0.8), Vector3(bx + tx, 13, tz), steel)
		P.box(g, Vector3(4.8, 1.0, 1.0), Vector3(bx, 25.5, tz), steel)
	P.box(g, Vector3(4.0, 0.6, 64), Vector3(bx, 9, 33), steel)
	for side in [-2.0, 2.0]:
		for k2 in 16:
			var zz := 16.0 + k2 * 2.2
			var hh := 9.0 + 16.0 * pow((zz - 33.0) / 17.0, 2.0)
			P.box(g, Vector3(0.12, 0.12, 2.3), Vector3(bx + side, hh, zz), steel)
			P.box(g, Vector3(0.05, hh - 9.0, 0.05), Vector3(bx + side, 9.0 + (hh - 9.0) / 2.0, zz), steel)
	# vedettes de contrebandiers qui traversent la rivière
	for i3 in 3:
		var boat := _boat(g, Vector3(x0 - 40 + i3 * 30, -0.1, 22 + i3 * 9), Color(0.12 + i3 * 0.1, 0.1, 0.08))
		var tw := boat.create_tween().set_loops()
		var span := randf_range(30.0, 50.0)
		tw.tween_property(boat, "position:x", boat.position.x + span, randf_range(14.0, 22.0)).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func(): boat.rotation.y = PI)
		tw.tween_property(boat, "position:x", boat.position.x, randf_range(14.0, 22.0)).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func(): boat.rotation.y = 0.0)


func _boat(g: Node3D, pos: Vector3, col: Color) -> Node3D:
	var b := Node3D.new()
	b.position = pos
	g.add_child(b)
	P.box(b, Vector3(5.0, 0.7, 1.6), Vector3(0, 0.35, 0), P.mat(col, 0.4))
	P.box(b, Vector3(1.4, 0.7, 1.2), Vector3(-0.4, 1.05, 0), P.mat(Color(0.85, 0.8, 0.7)))
	P.box(b, Vector3(0.05, 0.5, 1.1), Vector3(0.32, 1.1, 0), P.mat(Color(0.15, 0.2, 0.25), 0.1))
	for k in 3:
		P.box(b, Vector3(0.6, 0.45, 0.6), Vector3(1.4, 0.92, -0.35 + k * 0.35), P.mat(Color(0.5, 0.36, 0.2)))
	return b


func _newyork(g: Node3D, x0: float) -> void:
	var cols := [Color(0.45, 0.3, 0.24), Color(0.38, 0.25, 0.2), Color(0.55, 0.45, 0.35), Color(0.3, 0.28, 0.3)]
	main._fill_buildings([[x0 - 52.0, x0 - 9.0], [x0 + 9.0, x0 + 52.0]], -1.2, 9.0, 16.0, Vector2(0, 0), cols)
	_base_building(g, x0, "BOWERY SOCIAL CLUB", Color(0.4, 0.22, 0.18), Color(1.0, 0.45, 0.65), 15.0)
	# escaliers de secours sur les façades
	# l'autre côté de la rue : trottoir et immeubles bas
	P.box(g, Vector3(120, 0.1, 40), Vector3(x0, -0.06, 32), main.road_mat)
	for i0 in 12:
		var th := randf_range(6.0, 12.0)
		P.box(g, Vector3(8.6, th, 8), Vector3(x0 - 52 + i0 * 9.5, th / 2.0, 17), P.tmat(cols[i0 % cols.size()], "brique"))
	var iron := P.mat(Color(0.08, 0.08, 0.08), 0.5)
	for i in 8:
		var ex := x0 - 48 + i * 12 + (0 if i < 4 else 9)
		for fl in 3:
			P.box(g, Vector3(3.0, 0.08, 0.9), Vector3(ex, 4.0 + fl * 3.2, -0.75), iron)
			P.box(g, Vector3(3.0, 0.9, 0.04), Vector3(ex, 4.45 + fl * 3.2, -0.32), iron)
	# le métro aérien (« El ») au-dessus de la Bowery
	var girder := P.metal(Color(0.2, 0.25, 0.22), 0.6)
	for px in range(-54, 56, 9):
		for pz in [3.6, 7.4]:
			P.box(g, Vector3(0.35, 7.2, 0.35), Vector3(x0 + px, 3.6, pz), girder)
	P.box(g, Vector3(112, 0.6, 4.6), Vector3(x0, 7.5, 5.5), girder)
	for rz in [4.5, 6.5]:
		P.box(g, Vector3(112, 0.12, 0.12), Vector3(x0, 7.9, rz), P.metal(Color(0.6, 0.6, 0.6), 0.3))
	var train := Node3D.new()
	g.add_child(train)
	train.position = Vector3(x0 - 70, 8.0, 5.5)
	for car_i in 3:
		P.box(train, Vector3(9.0, 2.6, 2.8), Vector3(car_i * 9.4, 1.3, 0), P.mat(Color(0.3, 0.12, 0.08), 0.6))
		for w in 6:
			P.box(train, Vector3(0.9, 0.7, 2.85), Vector3(car_i * 9.4 - 3.4 + w * 1.35, 1.6, 0), P.emissive(Color(1.0, 0.85, 0.55), 0.8))
	var tw := train.create_tween().set_loops()
	tw.tween_property(train, "position:x", x0 + 60, 16.0)
	tw.tween_interval(4.0)
	tw.tween_property(train, "position:x", x0 - 70, 16.0)
	tw.tween_interval(4.0)
	# la ligne d'horizon de Manhattan au fond
	var sky := P.mat(Color(0.32, 0.32, 0.36), 0.8)
	for i2 in 14:
		var bh := randf_range(25.0, 55.0)
		P.box(g, Vector3(randf_range(6, 10), bh, 8), Vector3(x0 - 60 + i2 * 9.5, bh / 2.0, -55 - randf_range(0, 15)), sky)
	# un gratte-ciel Art déco à flèche (1931) et une couronne à chevrons (1930)
	var deco := P.mat(Color(0.6, 0.58, 0.55), 0.6)
	var esx := x0 + 18.0
	P.box(g, Vector3(14, 50, 12), Vector3(esx, 25, -62), deco)
	P.box(g, Vector3(10, 25, 9), Vector3(esx, 62, -62), deco)
	P.box(g, Vector3(6, 14, 6), Vector3(esx, 81, -62), deco)
	P.cyl(g, 1.2, 10, Vector3(esx, 93, -62), P.metal(Color(0.8, 0.8, 0.82), 0.3))
	P.cyl(g, 0.15, 8, Vector3(esx, 102, -62), P.metal(Color(0.8, 0.8, 0.82), 0.3))
	var csx := x0 - 22.0
	P.box(g, Vector3(10, 55, 10), Vector3(csx, 27.5, -58), deco)
	for k in 5:
		var s := 8.0 - k * 1.5
		P.box(g, Vector3(s, 3.0, s), Vector3(csx, 56.5 + k * 3.0, -58), P.metal(Color(0.85, 0.85, 0.88), 0.2))
	P.cyl(g, 0.2, 10, Vector3(csx, 76, -58), P.metal(Color(0.85, 0.85, 0.88), 0.2))
	for k2 in 6:
		P.box(g, Vector3(0.4, 0.4, 0.06), Vector3(csx - 2 + (k2 % 3) * 2, 58 + int(k2 / 3) * 3, -52.9), P.emissive(Color(1, 0.9, 0.6), 1.5))


func _traffic(g: Node3D, x0: float, c: String) -> void:
	var cols := [Color(0.05, 0.05, 0.06), Color(0.25, 0.08, 0.06), Color(0.1, 0.18, 0.12), Color(0.85, 0.7, 0.1)]
	for i in 4:
		var dir := 1.0 if i % 2 == 0 else -1.0
		var z := 4.3 if dir > 0.0 else 6.8
		var col: Color = cols[i % cols.size()]
		if c == "newyork" and i == 3:
			col = Color(0.95, 0.75, 0.1)          # un taxi jaune
		var car: Node3D
		if main._after(1940, 10, 1):
			car = P.ford41(g, Vector3(x0 - 55.0 * dir, 0, z), 0.0 if dir > 0.0 else PI, col)
		else:
			car = P.ford_v8(g, Vector3(x0 - 55.0 * dir, 0, z), 0.0 if dir > 0.0 else PI, col)
		var tw := car.create_tween().set_loops()
		tw.tween_interval(i * 3.5)
		tw.tween_property(car, "position:x", x0 + 55.0 * dir, randf_range(10.0, 15.0))
		tw.tween_callback(func(): car.position.x = x0 - 55.0 * dir)
