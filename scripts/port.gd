extends Node
## La rive du lac Michigan, au bout de State Street et de la ruelle : un quai, une jetée, un phare,
## et le Santa Rosalia amarré le long du quai une fois acheté (onglet Négoce, negoce.gd).

const P := preload("res://scripts/props.gd")
const PERSON := preload("res://scripts/person.gd")
const NAT := preload("res://scripts/nature.gd")

const QUAY_X := 74.0                 # bord du quai, côté eau
const SHIP_X := 79.6                 # axe du cargo, amarré parallèle au quai
const SHIP_Z := -6.0

var main
var node: Node3D
var ship_node: Node3D
var ship_shown := false
var _t := 0.0


func setup(m) -> void:
	main = m


func _process(delta: float) -> void:
	if main == null or main.level0 == null or bool(main.in_title or main.booting):
		return
	if node == null or not is_instance_valid(node):
		_build()
		ship_shown = false
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	var want: bool = main.neg != null and bool(main.neg.ship) and (main.eur == null or main.eur.ship_free())
	if want != ship_shown or (want and (ship_node == null or not is_instance_valid(ship_node))):
		if ship_node != null and is_instance_valid(ship_node):
			ship_node.queue_free()
		ship_node = null
		ship_shown = want
		if want:
			_build_ship()


func _build() -> void:
	node = Node3D.new()
	node.name = "Port"
	main.level0.add_child(node)
	var g := node
	var water := NAT.water(Color(0.05, 0.15, 0.24), Color(0.16, 0.34, 0.43), "lake")
	var conc := P.mat(Color(0.52, 0.5, 0.46), 0.95)
	var conc_d := P.mat(Color(0.4, 0.38, 0.35), 0.95)
	var iron := P.mat(Color(0.08, 0.08, 0.09), 0.5)
	var wood := P.mat(Color(0.38, 0.27, 0.17), 0.85)
	var rust := P.mat(Color(0.5, 0.26, 0.14), 0.8)
	# le lac, jusqu'à l'horizon
	P.box(g, Vector3(260.0, 0.1, 340.0), Vector3(QUAY_X + 130.0, -0.1, 0.0), water)
	# le quai : dalle de béton, arête de pierre, bollards et échelles
	P.box(g, Vector3(QUAY_X - 64.0, 0.32, 110.0), Vector3((QUAY_X + 64.0) / 2.0, -0.02, -5.0), conc)
	P.box(g, Vector3(0.6, 1.1, 110.0), Vector3(QUAY_X - 0.3, -0.4, -5.0), conc_d)
	for bz in range(-55, 50, 7):
		P.cyl(g, 0.22, 0.6, Vector3(QUAY_X - 0.8, 0.4, float(bz)), iron, 0.28)
	for lz in [-40.0, -12.0, 16.0, 38.0]:
		for k in 5:
			P.box(g, Vector3(0.06, 0.06, 0.6), Vector3(QUAY_X + 0.05, -0.5 + k * 0.25, lz), iron)
	# rails du quai et une grue sur portique
	for rx in [67.5, 71.0]:
		P.box(g, Vector3(0.12, 0.06, 110.0), Vector3(rx, 0.17, -5.0), iron)
	var crane := Node3D.new()
	crane.position = Vector3(69.25, 0.14, -14.0)
	g.add_child(crane)
	var yellow := P.mat(Color(0.82, 0.62, 0.12), 0.6)
	for lx in [-1.75, 1.75]:
		for lz2 in [-1.6, 1.6]:
			P.box(crane, Vector3(0.35, 7.0, 0.35), Vector3(lx, 3.5, lz2), yellow)
	P.box(crane, Vector3(4.0, 0.5, 3.6), Vector3(0, 7.0, 0), yellow)
	P.box(crane, Vector3(2.4, 2.0, 2.4), Vector3(0.4, 8.2, 0), yellow)
	var jib := P.box(crane, Vector3(14.0, 0.45, 0.45), Vector3(7.0, 9.8, 0), yellow)
	jib.rotation.z = 0.32
	P.box(crane, Vector3(0.05, 6.0, 0.05), Vector3(12.2, 8.6, 0), iron)
	P.box(crane, Vector3(0.8, 0.5, 0.8), Vector3(12.2, 5.5, 0), iron)
	# hangar de transit en tôle, caisses et fûts sur le quai
	# (au nord de State Street, à côté du parking : au sud, il bouchait l'accès des camions à la brasserie)
	P.box(g, Vector3(5.4, 5.0, 8.4), Vector3(67.3, 2.65, -7.4), P.metal(Color(0.42, 0.44, 0.42), 0.6))
	var sh := P.label(g, "PORT DE CHICAGO · QUAI 7", Vector3(70.05, 4.4, -7.4), 26, Color(0.95, 0.92, 0.82))
	sh.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sh.rotation.y = PI / 2.0
	sh.pixel_size = 0.008
	for c in [[Vector3(70.5, 0.7, 10.0), wood], [Vector3(71.6, 0.7, 10.0), wood], [Vector3(71.0, 1.8, 10.0), wood], [Vector3(70.4, 0.7, -26.0), rust], [Vector3(71.6, 0.7, -27.2), wood]]:
		P.box(g, Vector3(1.0, 1.1, 1.0), c[0], c[1])
	for k2 in 4:
		P.cyl(g, 0.32, 0.95, Vector3(68.0 + k2 * 0.7, 0.62, -30.0), P.mat(Color(0.25, 0.32, 0.22), 0.7))
	# réverbères du quai
	for qz in [-36.0, -18.0, 0.0, 18.0, 36.0]:
		main._lamp(Vector3(QUAY_X - 1.6, 0.15, qz))
	# la jetée et son petit phare rouge, au nord
	P.box(g, Vector3(26.0, 0.9, 3.0), Vector3(QUAY_X + 13.0, -0.2, -44.0), conc_d)
	var lh := Vector3(QUAY_X + 24.5, 0.25, -44.0)
	P.cyl(g, 1.1, 5.5, lh + Vector3(0, 2.75, 0), P.mat(Color(0.75, 0.12, 0.1), 0.6), 0.8)
	P.cyl(g, 0.9, 0.9, lh + Vector3(0, 5.95, 0), P.emissive(Color(1.0, 0.92, 0.6), 2.5))
	P.cyl(g, 1.0, 0.5, lh + Vector3(0, 6.65, 0), iron, 0.2)
	P.light(g, lh + Vector3(0, 6.0, 0), 14.0, Color(1.0, 0.9, 0.6), 1.5)
	# barques de pêcheurs amarrées au sud
	for fb in [Vector3(QUAY_X + 2.2, -0.12, 30.0), Vector3(QUAY_X + 2.4, -0.12, 34.5)]:
		var b := Node3D.new()
		b.position = fb
		b.rotation.y = PI / 2.0 + randf_range(-0.1, 0.1)
		g.add_child(b)
		P.box(b, Vector3(3.6, 0.5, 1.3), Vector3(0, 0.15, 0), P.mat(Color(0.85, 0.82, 0.72), 0.7))
		P.box(b, Vector3(3.2, 0.1, 1.1), Vector3(0, 0.42, 0), wood)
		P.box(b, Vector3(0.9, 0.8, 0.9), Vector3(-0.6, 0.8, 0), P.mat(Color(0.2, 0.35, 0.45), 0.7))
	_build_parking(g)
	_build_sheds(g)
	# le bout de State Street et de la ruelle : barrières rayées face à l'eau
	var red := P.mat(Color(0.75, 0.12, 0.1), 0.6)
	var white := P.mat(Color(0.9, 0.88, 0.82), 0.6)
	for bar in [[5.5, 6.0], [-28.0, 4.0]]:
		for k3 in 6:
			P.box(g, Vector3(0.12, 0.25, float(bar[1]) / 6.0), Vector3(QUAY_X - 2.6, 0.95, float(bar[0]) - float(bar[1]) / 2.0 + (k3 + 0.5) * float(bar[1]) / 6.0), red if k3 % 2 == 0 else white)


# ------------------------------------------------------------------ le parking municipal, entre State Street et la ruelle

func _build_parking(g: Node3D) -> void:
	var x0 := 47.6
	var x1 := 63.4
	var z0 := -24.4
	var z1 := -2.6
	var cx := (x0 + x1) / 2.0
	var cz := (z0 + z1) / 2.0
	var asphalt := P.tmat(Color(0.2, 0.19, 0.19), "asphalte", 3.0)
	var white := P.mat(Color(0.85, 0.85, 0.8), 0.6)
	var brick := P.tmat(Color(0.5, 0.28, 0.21), "brique", 1.0)
	P.box(g, Vector3(x1 - x0, 0.03, z1 - z0), Vector3(cx, 0.015, cz), asphalt)
	# muret de brique tout autour, ouvert sur State Street pour l'entrée
	P.box(g, Vector3(0.3, 0.7, z1 - z0), Vector3(x0, 0.35, cz), brick)
	P.box(g, Vector3(0.3, 0.7, z1 - z0), Vector3(x1, 0.35, cz), brick)
	P.box(g, Vector3(x1 - x0, 0.7, 0.3), Vector3(cx, 0.35, z0), brick)
	P.box(g, Vector3(57.0 - x0, 0.7, 0.3), Vector3((x0 + 57.0) / 2.0, 0.35, z1), brick)
	# deux rangées de places, une allée au milieu
	var rows := [-8.6, -18.4]
	for rz in rows:
		for k in 7:
			P.box(g, Vector3(0.1, 0.02, 4.6), Vector3(49.0 + k * 2.4, 0.035, rz), white)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1931
	var cols := [Color(0.08, 0.08, 0.1), Color(0.4, 0.08, 0.06), Color(0.12, 0.22, 0.14), Color(0.13, 0.18, 0.33), Color(0.7, 0.66, 0.55), Color(0.32, 0.33, 0.35)]
	for ri in rows.size():
		for k2 in 6:
			if rng.randf() < 0.3:
				continue
			var pos := Vector3(50.2 + k2 * 2.4, 0, float(rows[ri]))
			# capot vers l'allée centrale
			P.sedan(g, pos, cols[rng.randi() % cols.size()], -PI / 2.0 if ri == 0 else PI / 2.0)
	# l'entrée : guérite, barrière levante, panneau, et le gardien
	var booth := Vector3(61.2, 0, -4.2)
	P.box(g, Vector3(1.8, 2.3, 1.8), booth + Vector3(0, 1.15, 0), P.mat(Color(0.88, 0.85, 0.76), 0.8))
	P.box(g, Vector3(2.2, 0.18, 2.2), booth + Vector3(0, 2.4, 0), P.mat(Color(0.12, 0.25, 0.18), 0.7))
	P.box(g, Vector3(1.3, 0.8, 0.05), booth + Vector3(0, 1.5, 0.92), main.window_lit_mat)
	P.box(g, Vector3(0.05, 0.8, 1.2), booth + Vector3(-0.92, 1.5, 0), main.window_lit_mat)
	P.light(g, booth + Vector3(0, 2.2, 1.4), 5.0, Color(1.0, 0.88, 0.65), 0.8)
	P.box(g, Vector3(0.35, 1.0, 0.35), Vector3(59.6, 0.5, -3.2), P.mat(Color(0.3, 0.3, 0.32), 0.6))
	for k3 in 6:
		P.box(g, Vector3(0.5, 0.1, 0.1), Vector3(59.1 - k3 * 0.5, 0.95, -3.2), P.mat(Color(0.75, 0.12, 0.1) if k3 % 2 == 0 else Color(0.92, 0.9, 0.85), 0.6))
	P.box(g, Vector3(0.1, 2.8, 0.1), Vector3(62.6, 1.4, -2.9), P.mat(Color(0.1, 0.1, 0.1), 0.5))
	P.box(g, Vector3(1.9, 0.9, 0.06), Vector3(62.6, 2.8, -2.86), P.mat(Color(0.1, 0.18, 0.36), 0.6))
	var sl := P.label(g, "PARKING MUNICIPAL\n25¢ L'HEURE", Vector3(62.6, 2.8, -2.8), 22, Color(0.95, 0.93, 0.85))
	sl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sl.pixel_size = 0.006
	var gd = PERSON.new()
	g.add_child(gd)
	gd.setup(main, "garde", Color(0.16, 0.2, 0.3), Color(0.12, 0.14, 0.22), "cap")
	gd.state = "idle"
	gd.position = booth + Vector3(-1.4, 0, 1.0)
	gd.rotation.y = 0.3
	main._lamp(Vector3(55.0, 0, -13.5))


# ------------------------------------------------------------------ les entrepôts bas du port, de l'autre côté de la ruelle

func _build_sheds(g: Node3D) -> void:
	var front := -33.2
	var sheds := [[47.6, 55.2, "ENTREPÔT FRIGORIFIQUE", Color(0.56, 0.54, 0.5)], [56.0, 63.4, "DOCK 7 · STOCKAGE", Color(0.48, 0.32, 0.24)]]
	for s in sheds:
		var a: float = s[0]
		var b: float = s[1]
		var w := b - a
		var cx := (a + b) / 2.0
		var h := 4.6
		var d := 13.0
		var col: Color = s[3]
		P.box(g, Vector3(w, h, d), Vector3(cx, h / 2.0, front - d / 2.0), P.tmat(col, "brique", 1.0))
		P.box(g, Vector3(w + 0.3, 0.3, d + 0.3), Vector3(cx, h + 0.15, front - d / 2.0), P.mat(col.darkened(0.4), 0.8))
		# deux portes de chargement à rideau, un quai surélevé
		for dx in [-w * 0.25, w * 0.25]:
			P.box(g, Vector3(2.4, 2.8, 0.06), Vector3(cx + dx, 1.6, front + 0.03), P.metal(Color(0.38, 0.4, 0.42), 0.5))
			for k in 7:
				P.box(g, Vector3(2.4, 0.04, 0.08), Vector3(cx + dx, 0.4 + k * 0.4, front + 0.07), P.mat(Color(0.25, 0.26, 0.28), 0.6))
		P.box(g, Vector3(w - 0.4, 0.4, 1.0), Vector3(cx, 0.2, front + 0.5), P.mat(Color(0.5, 0.48, 0.44), 0.95))
		P.box(g, Vector3(w * 0.8, 0.6, 0.08), Vector3(cx, h - 0.6, front + 0.05), P.mat(Color(0.12, 0.12, 0.13), 0.6))
		var l := P.label(g, String(s[2]), Vector3(cx, h - 0.6, front + 0.11), 30, Color(0.92, 0.88, 0.75))
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.pixel_size = 0.0065
		P.light(g, Vector3(cx, h - 1.2, front + 1.2), 6.0, Color(1.0, 0.85, 0.6), 0.7)
	# palettes et caisses devant les quais
	var wood := P.mat(Color(0.45, 0.33, 0.2), 0.85)
	for c in [Vector3(50.0, 0.55, -31.6), Vector3(51.1, 0.55, -31.4), Vector3(60.5, 0.55, -31.7)]:
		P.box(g, Vector3(1.0, 1.0, 1.0), c, wood)


func _build_ship() -> void:
	# le Santa Rosalia : un cargo de type Liberty, coque noire, ligne de flottaison rouge,
	# château blanc à l'arrière, mâts de charge et cales ouvertes
	var s := Node3D.new()
	s.position = Vector3(SHIP_X, 0, SHIP_Z)
	node.add_child(s)
	ship_node = s
	var hull := P.mat(Color(0.08, 0.08, 0.09), 0.6)
	var red := P.mat(Color(0.6, 0.12, 0.08), 0.7)
	var white := P.mat(Color(0.9, 0.88, 0.82), 0.6)
	var deck := P.mat(Color(0.45, 0.36, 0.25), 0.85)
	var iron := P.mat(Color(0.12, 0.12, 0.13), 0.5)
	var L := 40.0
	var B := 6.4
	# coque (axe le long de z), étrave en pointe vers le nord
	P.box(s, Vector3(B, 0.6, L - 6.0), Vector3(0, -0.15, 1.0), red)
	P.box(s, Vector3(B, 3.0, L - 6.0), Vector3(0, 1.65, 1.0), hull)
	for k in 4:
		var wdt := B * (1.0 - (k + 1) * 0.22)
		P.box(s, Vector3(wdt, 3.0 + k * 0.15, 1.5), Vector3(0, 1.65 + k * 0.08, -16.75 - k * 1.5), hull)
		P.box(s, Vector3(wdt, 0.6, 1.5), Vector3(0, -0.15, -16.75 - k * 1.5), red)
	P.box(s, Vector3(B - 0.4, 0.1, L - 6.0), Vector3(0, 3.2, 1.0), deck)
	P.box(s, Vector3(B * 0.7, 0.12, 4.0), Vector3(0, 3.35, -18.0), deck)
	# cales et panneaux
	for hz in [-12.0, -5.0, 6.0]:
		P.box(s, Vector3(3.6, 0.5, 4.0), Vector3(0, 3.5, hz), P.mat(Color(0.2, 0.28, 0.22), 0.8))
	# mâts de charge
	for mz in [-8.5, 2.5]:
		P.cyl(s, 0.18, 9.0, Vector3(0, 7.7, mz), iron, 0.12)
		for side in [-1.0, 1.0]:
			var boom := P.box(s, Vector3(0.12, 0.12, 6.0), Vector3(side * 0.9, 5.6, mz + 2.4), iron)
			boom.rotation.x = 0.55
	# le château à l'arrière, la passerelle et la cheminée
	P.box(s, Vector3(B - 0.6, 2.4, 7.0), Vector3(0, 4.45, 12.5), white)
	P.box(s, Vector3(B - 1.2, 1.8, 4.0), Vector3(0, 6.55, 12.0), white)
	P.box(s, Vector3(B - 0.2, 0.15, 4.4), Vector3(0, 7.5, 12.0), white)
	for wz in range(5):
		P.box(s, Vector3(B - 1.15, 0.5, 0.5), Vector3(0, 6.9, 10.3 + wz * 0.8), main.window_lit_mat)
	P.cyl(s, 1.0, 3.2, Vector3(0, 8.7, 14.2), P.mat(Color(0.12, 0.12, 0.13), 0.6))
	P.cyl(s, 1.02, 0.6, Vector3(0, 9.5, 14.2), P.mat(Color(0.85, 0.65, 0.2), 0.6))
	# nom à la poupe et à la proue
	for nm in [[Vector3(B / 2.0 + 0.02, 2.4, -13.0), PI / 2.0], [Vector3(B / 2.0 + 0.02, 2.4, 15.0), PI / 2.0]]:
		var l := P.label(s, "SANTA ROSALIA", nm[0], 48, Color(0.95, 0.93, 0.88))
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.rotation.y = nm[1]
		l.pixel_size = 0.009
	# aussières vers les bollards
	for az in [-15.0, 15.0]:
		var rope := P.box(s, Vector3(5.0, 0.06, 0.06), Vector3(-B / 2.0 - 2.1, 2.0, az), P.mat(Color(0.7, 0.62, 0.45), 0.9))
		rope.rotation.z = -0.45
	# la passerelle d'embarquement et deux dockers
	var plank := P.box(s, Vector3(4.2, 0.1, 1.0), Vector3(-B / 2.0 - 1.6, 1.8, 4.0), P.mat(Color(0.45, 0.36, 0.25), 0.8))
	plank.rotation.z = 0.42
	for dk in [[Vector3(QUAY_X - 1.8, 0.15, -2.0), 0.4], [Vector3(QUAY_X - 3.2, 0.15, -0.6), -0.5]]:
		var d = PERSON.new()
		s.add_child(d)
		d.setup(main, "passant", Color(0.25, 0.27, 0.35), Color(0.2, 0.2, 0.25), "cap")
		d.state = "idle"
		d.position = (dk[0] as Vector3) - s.position
		d.rotation.y = dk[1]
	main._click_area(s, Vector3(0, 3.0, 0), Vector3(B, 6.0, L), func(): main.empire.open("m_transat"))
