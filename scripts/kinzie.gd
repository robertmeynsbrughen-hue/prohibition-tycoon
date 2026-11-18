extends Node
## Kinzie Street : la rue industrielle derrière la ruelle O'Leary.
## La rue du Dock (à la place de l'entrepôt « Dock 7 ») la relie à la ruelle ; Maxwell Street la rejoint à l'ouest.
## Côté nord : la tonnellerie et le moulin (lots de commerces.gd), la conserverie, le grand hangar (transport.gd),
## les pompes de la flotte ; côté sud, adossées aux immeubles de la ruelle : la savonnerie et la fonderie.
## Tout au fond, la voie ferrée de desserte et ses wagons.

const P := preload("res://scripts/props.gd")
const D := preload("res://scripts/data.gd")
const PERSON := preload("res://scripts/person.gd")

const ROAD_Z0 := -78.0          # chaussée de Kinzie Street (nord)
const ROAD_Z1 := -70.0          # (sud)
const X_WEST := -20.0           # Maxwell Street
const X_EAST := 66.0            # le cul-de-sac, côté lac
const DOCK_X0 := 56.6           # la rue du Dock, de la ruelle à Kinzie
const DOCK_X1 := 62.6
const NORTH_FRONT := -80.3      # façade des bâtiments du côté nord (tournée vers la rue, vers la caméra)
const SOUTH_FRONT := -68.3      # façade des bâtiments du côté sud (tournée vers la rue, le dos vers la caméra)

var main
var node: Node3D


func setup(m) -> void:
	main = m


func _process(_delta: float) -> void:
	if main == null or main.level0 == null or bool(main.in_title or main.booting):
		return
	if node == null or not is_instance_valid(node):
		_build()


func _build() -> void:
	node = Node3D.new()
	node.name = "KinzieStreet"
	main.level0.add_child(node)
	var g := node
	var road: Material = main.road_mat
	var walk: Material = main.walk_mat
	var yellow := P.mat(Color(0.75, 0.68, 0.45))
	var cx := D.CROSS_X
	# chaussées : Kinzie, Maxwell prolongée, la rue du Dock, et le bout de ruelle élargi
	P.box(g, Vector3(X_EAST - X_WEST + 3.0, 0.1, ROAD_Z1 - ROAD_Z0), Vector3((X_WEST - 3.0 + X_EAST) / 2.0, -0.06, (ROAD_Z0 + ROAD_Z1) / 2.0), road)
	P.box(g, Vector3(6.0, 0.1, -55.0 - ROAD_Z1 + 0.2), Vector3(cx, -0.06, (-55.0 + ROAD_Z1) / 2.0), road)
	P.box(g, Vector3(DOCK_X1 - DOCK_X0, 0.1, -31.0 - ROAD_Z1), Vector3((DOCK_X0 + DOCK_X1) / 2.0, -0.055, (ROAD_Z1 - 31.0) / 2.0), road)
	for mx in range(int(X_WEST) + 4, int(X_EAST) - 2, 6):
		P.box(g, Vector3(2.5, 0.02, 0.15), Vector3(mx, 0.0, (ROAD_Z0 + ROAD_Z1) / 2.0), yellow)
	# trottoirs
	P.box(g, Vector3(DOCK_X0 - (cx + 5.0), 0.2, 2.0), Vector3((cx + 5.0 + DOCK_X0) / 2.0, 0.05, ROAD_Z1 + 1.0), walk)
	P.box(g, Vector3(X_EAST - DOCK_X1, 0.2, 2.0), Vector3((DOCK_X1 + X_EAST) / 2.0, 0.05, ROAD_Z1 + 1.0), walk)
	P.box(g, Vector3(X_EAST - (cx - 5.0), 0.2, 2.0), Vector3((cx - 5.0 + X_EAST) / 2.0, 0.05, ROAD_Z0 - 1.0), walk)
	for sx in [cx - 4.0, cx + 4.0]:
		P.box(g, Vector3(2.0, 0.2, -55.0 - ROAD_Z1), Vector3(sx, 0.05, (-55.0 + ROAD_Z1) / 2.0), walk)
	for dx in [DOCK_X0 - 0.5, DOCK_X1 + 0.5]:
		P.box(g, Vector3(1.0, 0.2, -33.2 - ROAD_Z1), Vector3(dx, 0.05, (ROAD_Z1 - 33.2) / 2.0), walk)
	# le cul-de-sac : mur de brique, barrière rayée, panneau
	var brick := P.tmat(Color(0.45, 0.26, 0.2), "brique", 1.5)
	P.box(g, Vector3(0.4, 2.2, 10.0), Vector3(X_EAST + 0.2, 1.1, (ROAD_Z0 + ROAD_Z1) / 2.0), brick)
	for k in 6:
		P.box(g, Vector3(0.12, 0.18, 1.2), Vector3(X_EAST - 0.4, 0.95, ROAD_Z0 + 1.0 + k * 1.2), P.mat(Color(0.75, 0.12, 0.1) if k % 2 == 0 else Color(0.92, 0.9, 0.85), 0.6))
	var ns := P.label(g, "KINZIE STREET", Vector3(cx + 4.5, 2.6, ROAD_Z1 + 1.6), 28, Color(0.95, 0.93, 0.85))
	ns.pixel_size = 0.006
	var nd := P.label(g, "DOCK STREET", Vector3(DOCK_X1 + 1.0, 2.6, -33.6), 28, Color(0.95, 0.93, 0.85))
	nd.pixel_size = 0.006
	# réverbères
	for lx in [-8.0, 10.0, 28.0, 46.0, 64.0]:
		main._lamp(Vector3(lx, 0.15, ROAD_Z0 - 1.6))
	for lz in [-42.0, -58.0]:
		main._lamp(Vector3(DOCK_X1 + 0.6, 0.15, lz))
	_savonnerie(g)
	_fonderie(g)
	_conserverie(g)
	_pumps(g)
	_railway(g)
	_parked(g)
	_workers(g)


func _windows(g: Node3D, x0: float, x1: float, z: float, ys: Array, lit_every := 3) -> void:
	var dark := P.mat(Color(0.1, 0.12, 0.14), 0.3)
	var n := int((x1 - x0) / 1.6)
	for y in ys:
		for i in n:
			var lit: bool = (i + int(y)) % lit_every == 0
			P.box(g, Vector3(1.0, 1.2, 0.06), Vector3(x0 + 0.8 + i * 1.6, y, z), main.window_lit_mat if lit else dark)


func _painted(g: Node3D, text: String, pos: Vector3, px := 0.012, col := Color(0.92, 0.88, 0.75)) -> void:
	var l := P.label(g, text, pos, 64, col)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.no_depth_test = false
	l.pixel_size = px
	l.outline_size = 0


func _savonnerie(g: Node3D) -> void:
	# côté sud : longue bâtisse de brique claire à toit en dents de scie ; on la voit de dos (côté cour)
	var x0 := -12.0
	var x1 := 8.0
	var zf := SOUTH_FRONT
	var zb := zf + 12.0
	var h := 6.0
	var brick := P.tmat(Color(0.62, 0.42, 0.32), "brique", 1.0)
	P.box(g, Vector3(x1 - x0, h, zb - zf), Vector3((x0 + x1) / 2.0, h / 2.0, (zf + zb) / 2.0), brick)
	var tin := P.metal(Color(0.45, 0.47, 0.47), 0.5)
	var glass := P.mat(Color(0.7, 0.8, 0.85), 0.15)
	for k in 5:
		var tx := x0 + 2.0 + k * 4.0
		var t := P.box(g, Vector3(4.2, 0.12, zb - zf), Vector3(tx, h + 1.0, (zf + zb) / 2.0), tin)
		t.rotation.z = -0.45
		P.box(g, Vector3(0.08, 1.7, zb - zf - 0.4), Vector3(tx + 1.9, h + 0.85, (zf + zb) / 2.0), glass)
	_windows(g, x0, x1, zb + 0.04, [1.6, 4.0])
	_painted(g, "SAVONNERIE KIRK & CO.", Vector3((x0 + x1) / 2.0, h - 0.7, zb + 0.08), 0.011)
	P.cyl(g, 0.6, 12.0, Vector3(x0 + 2.0, 6.0, zf + 3.0), brick, 0.45)
	# cour arrière : fûts de soude, palettes
	var drum := P.mat(Color(0.25, 0.32, 0.42), 0.6)
	for k2 in 6:
		P.cyl(g, 0.32, 0.9, Vector3(x0 + 2.0 + (k2 % 3) * 0.75, 0.45, zb + 1.4 + (k2 / 3) * 0.75), drum)


func _fonderie(g: Node3D) -> void:
	# côté sud : la fonderie Calumet, haute et noire de suie, deux cheminées, la gueule du four qui rougeoie
	var x0 := 42.0
	var x1 := 54.8
	var zf := SOUTH_FRONT
	var zb := zf + 14.0
	var h := 9.0
	var soot := P.tmat(Color(0.28, 0.2, 0.17), "brique", 1.0)
	P.box(g, Vector3(x1 - x0, h, zb - zf), Vector3((x0 + x1) / 2.0, h / 2.0, (zf + zb) / 2.0), soot)
	P.box(g, Vector3(x1 - x0 + 0.3, 0.4, zb - zf + 0.3), Vector3((x0 + x1) / 2.0, h + 0.2, (zf + zb) / 2.0), P.mat(Color(0.12, 0.1, 0.09), 0.8))
	for cx in [45.0, 51.5]:
		P.cyl(g, 0.9, 20.0, Vector3(cx, 10.0, zf + 6.0), soot, 0.7)
		P.cyl(g, 0.8, 0.5, Vector3(cx, 20.1, zf + 6.0), P.mat(Color(0.12, 0.12, 0.12), 0.7), 0.85)
		main._smoke(Vector3(cx, 20.6, zf + 6.0), g)
	var glow := P.emissive(Color(1.0, 0.45, 0.12), 2.6)
	P.box(g, Vector3(3.2, 3.4, 0.08), Vector3((x0 + x1) / 2.0, 1.7, zb + 0.05), glow)
	P.light(g, Vector3((x0 + x1) / 2.0, 1.8, zb + 1.5), 9.0, Color(1.0, 0.5, 0.2), 1.6)
	_windows(g, x0, x1, zb + 0.04, [5.6], 2)
	_painted(g, "FONDERIE CALUMET", Vector3((x0 + x1) / 2.0, h - 1.2, zb + 0.08), 0.011)
	var slag := P.mat(Color(0.18, 0.17, 0.17), 0.95)
	for k in 3:
		P.sphere(g, 1.1 - k * 0.2, Vector3(x0 + 1.5 + k * 1.6, 0.0, zb + 2.0), slag, true)


func _conserverie(g: Node3D) -> void:
	# côté nord, façade sur la rue : la conserverie, quai à wagons à l'arrière, château d'eau sur le toit
	var x0 := 0.5
	var x1 := 17.5
	var zf := NORTH_FRONT
	var zb := zf - 18.0
	var h := 7.0
	var brick := P.tmat(Color(0.52, 0.3, 0.22), "brique", 1.0)
	P.box(g, Vector3(x1 - x0, h, zf - zb), Vector3((x0 + x1) / 2.0, h / 2.0, (zf + zb) / 2.0), brick)
	P.box(g, Vector3(x1 - x0 + 0.3, 0.35, zf - zb + 0.3), Vector3((x0 + x1) / 2.0, h + 0.15, (zf + zb) / 2.0), P.mat(Color(0.25, 0.15, 0.1), 0.8))
	_windows(g, x0, x1, zf + 0.04, [1.7, 4.4])
	var door := P.metal(Color(0.38, 0.4, 0.42), 0.5)
	for dx in [4.0, 13.0]:
		P.box(g, Vector3(2.8, 3.0, 0.06), Vector3(x0 + dx, 1.5, zf + 0.06), door)
	P.box(g, Vector3(x1 - x0 - 1.0, 1.3, 0.1), Vector3((x0 + x1) / 2.0, h - 0.9, zf + 0.06), P.mat(Color(0.12, 0.14, 0.18), 0.6))
	_painted(g, "CHICAGO PACKING · CONSERVES", Vector3((x0 + x1) / 2.0, h - 0.9, zf + 0.13), 0.0095, Color(0.95, 0.82, 0.45))
	# château d'eau sur le toit
	var wood := P.tmat(Color(0.45, 0.33, 0.22), "planche", 1.2)
	var steel := P.metal(Color(0.2, 0.21, 0.22), 0.5)
	var wt := Vector3(x0 + 4.0, h, zb + 5.0)
	for a in 4:
		P.box(g, Vector3(0.15, 3.0, 0.15), wt + Vector3(cos(a * PI / 2.0 + PI / 4.0), 1.5, sin(a * PI / 2.0 + PI / 4.0)), steel)
	P.cyl(g, 1.4, 2.4, wt + Vector3(0, 4.2, 0), wood)
	P.cyl(g, 1.55, 0.9, wt + Vector3(0, 5.8, 0), P.mat(Color(0.3, 0.3, 0.3), 0.7), 0.1)
	P.cyl(g, 0.5, 9.0, Vector3(x1 - 2.0, h + 4.5, zb + 3.0), brick, 0.4)
	main._smoke(Vector3(x1 - 2.0, h + 9.2, zb + 3.0), g)


func _pumps(g: Node3D) -> void:
	# les pompes de la flotte, entre le hangar et le cul-de-sac
	var red := P.mat(Color(0.7, 0.12, 0.08), 0.5)
	P.box(g, Vector3(4.0, 0.05, 9.0), Vector3(64.0, 0.03, NORTH_FRONT - 5.0), P.tmat(Color(0.45, 0.44, 0.41), "beton", 2.0))
	for k in 2:
		var p := Vector3(63.2 + k * 1.8, 0, NORTH_FRONT - 3.0)
		P.box(g, Vector3(0.5, 1.5, 0.4), p + Vector3(0, 0.75, 0), red)
		P.sphere(g, 0.2, p + Vector3(0, 1.7, 0), P.emissive(Color(1.0, 0.95, 0.85), 0.9))
	P.box(g, Vector3(3.6, 0.1, 2.4), Vector3(64.0, 3.3, NORTH_FRONT - 3.0), P.mat(Color(0.85, 0.83, 0.78), 0.6))
	for px in [62.4, 65.6]:
		P.box(g, Vector3(0.12, 3.3, 0.12), Vector3(px, 1.65, NORTH_FRONT - 3.0), P.metal(Color(0.2, 0.21, 0.22), 0.5))
	var l := P.label(g, "GASOIL", Vector3(64.0, 3.55, NORTH_FRONT - 1.75), 24, Color(0.95, 0.85, 0.4))
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.pixel_size = 0.008


func _railway(g: Node3D) -> void:
	# la voie ferrée de desserte, derrière les usines : traverses, rails, wagons couverts, butoir
	var z := -108.0
	var ballast := P.tmat(Color(0.32, 0.3, 0.27), "terre", 2.0)
	var iron := P.mat(Color(0.12, 0.12, 0.13), 0.4)
	var ties := P.mat(Color(0.25, 0.18, 0.12), 0.9)
	P.box(g, Vector3(100.0, 0.12, 3.6), Vector3(22.0, 0.04, z), ballast)
	for k in 84:
		P.box(g, Vector3(0.22, 0.08, 2.4), Vector3(-27.0 + k * 1.2, 0.12, z), ties)
	for rz in [z - 0.72, z + 0.72]:
		P.box(g, Vector3(100.0, 0.1, 0.08), Vector3(22.0, 0.2, rz), iron)
	var cols := [Color(0.48, 0.2, 0.13), Color(0.42, 0.24, 0.16), Color(0.35, 0.3, 0.24)]
	for i in 6:
		var wx := -18.0 + i * 11.5
		if i == 3:
			continue
		var car := Node3D.new()
		car.position = Vector3(wx, 0, z)
		g.add_child(car)
		var c: Color = cols[i % cols.size()]
		P.box(car, Vector3(10.0, 3.0, 2.8), Vector3(0, 2.4, 0), P.tmat(c, "planche", 1.0))
		P.box(car, Vector3(10.2, 0.18, 3.0), Vector3(0, 3.98, 0), P.mat(c.darkened(0.4), 0.8))
		P.box(car, Vector3(2.0, 2.4, 0.06), Vector3(0, 2.2, 1.43), P.mat(c.darkened(0.25), 0.8))
		for ax in [-3.6, 3.6]:
			for wz in [-0.72, 0.72]:
				var w := P.cyl(car, 0.42, 0.12, Vector3(ax, 0.42, wz), iron)
				w.rotation.x = PI / 2.0
		P.box(car, Vector3(10.4, 0.2, 0.3), Vector3(0, 0.85, 0), iron)
	P.box(g, Vector3(0.6, 1.2, 2.2), Vector3(72.3, 0.6, z), P.mat(Color(0.7, 0.12, 0.08), 0.6))


func _parked(g: Node3D) -> void:
	# quelques véhicules garés le long des trottoirs, et un camion à quai devant la conserverie
	P.truck(g, Vector3(9.0, 0, ROAD_Z0 + 1.1), 0.0, true, Color(0.25, 0.3, 0.38))
	P.sedan(g, Vector3(-6.0, 0, ROAD_Z1 - 1.1), Color(0.08, 0.08, 0.1), PI)
	P.sedan(g, Vector3(36.0, 0, ROAD_Z1 - 1.1), Color(0.4, 0.08, 0.06), PI)


func _workers(g: Node3D) -> void:
	# des ouvriers en bleu de travail devant les usines
	var spots := [Vector3(2.0, 0, NORTH_FRONT + 1.2), Vector3(14.0, 0, NORTH_FRONT + 1.0), Vector3(49.0, 0, SOUTH_FRONT + 15.0), Vector3(-4.0, 0, SOUTH_FRONT + 13.5)]
	for i in spots.size():
		var w = PERSON.new()
		g.add_child(w)
		w.setup(main, "ouvrier", Color(0.2, 0.26, 0.4), Color(0.18, 0.18, 0.2), "cap")
		w.state = "idle"
		w.position = spots[i]
		w.rotation.y = float(i) * 1.3
