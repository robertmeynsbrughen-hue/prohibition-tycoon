extends RefCounted
## Décors Art déco du quartier de Joe's, en coordonnées locales des bâtiments.

const P := preload("res://scripts/props.gd")
const STONE := Color(0.78, 0.68, 0.53)
const BLACK := Color(0.075, 0.085, 0.09)
const GOLD := Color(0.82, 0.57, 0.27)


static func _band(parent: Node3D, p: Vector3, size: Vector3, material: Material) -> void:
	P.box(parent, size, p, material)


static func pier(parent: Node3D, p: Vector3, height: float, width: float, material: Material) -> void:
	_band(parent, p + Vector3(0, height / 2.0, 0), Vector3(width, height, width * 0.64), material)
	_band(parent, p + Vector3(0, 0.19, 0), Vector3(width * 1.16, 0.38, width * 0.84), material)
	for i in 2:
		_band(parent, p + Vector3(0, height + 0.13 * i, 0), Vector3(width * (1.22 - 0.15 * i), 0.15, width * 0.84), material)


static func _plaque(parent: Node3D, p: Vector3, width: float, height: float, title: String, background: Material) -> void:
	var stone := P.mat(STONE)
	_band(parent, p, Vector3(width, height, 0.22), stone)
	_band(parent, p + Vector3(0, 0, 0.12), Vector3(width - 0.19, height - 0.17, 0.06), background)
	var label := P.label(parent, title, p + Vector3(0, 0, 0.17), 56, Color(1.0, 0.87, 0.63))
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.no_depth_test = false
	label.pixel_size = minf((width - 0.35) / (maxi(1, title.length()) * 38.0), 0.010)
	label.outline_size = 0


static func _window(parent: Node3D, p: Vector3, width: float, height: float, glass: Material, frame: Material, columns: int) -> void:
	_band(parent, p, Vector3(width + 0.15, height + 0.15, 0.13), frame)
	_band(parent, p + Vector3(0, 0, 0.075), Vector3(width, height, 0.05), glass)
	for i in range(1, columns):
		_band(parent, p + Vector3(width * (float(i) / columns - 0.5), 0, 0.115), Vector3(0.064, height, 0.075), frame)
	_band(parent, p + Vector3(0, height * 0.17, 0.115), Vector3(width, 0.068, 0.075), frame)


## fenêtre d'atelier en acier : une grille de petits carreaux
static func _sash(parent: Node3D, p: Vector3, width: float, height: float, glass: Material, frame: Material, cols: int, rows: int) -> void:
	_band(parent, p, Vector3(width + 0.14, height + 0.14, 0.1), frame)
	_band(parent, p + Vector3(0, 0, 0.06), Vector3(width, height, 0.04), glass)
	for i in range(1, cols):
		_band(parent, p + Vector3(width * (float(i) / cols - 0.5), 0, 0.09), Vector3(0.035, height, 0.04), frame)
	for j in range(1, rows):
		_band(parent, p + Vector3(0, height * (float(j) / rows - 0.5), 0.09), Vector3(width, 0.035, 0.04), frame)
	_band(parent, p + Vector3(0, -height / 2.0 - 0.1, 0.12), Vector3(width + 0.2, 0.08, 0.2), P.mat(STONE))


static func _pipe(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> void:
	var axis := b - a
	var piece := P.cyl(parent, radius, axis.length(), (a + b) / 2.0, material)
	piece.quaternion = Quaternion(Vector3.UP, axis.normalized())


static func _fan(parent: Node3D, p: Vector3, radius: float, material: Material) -> void:
	for i in 7:
		var angle := deg_to_rad(18.0 + 24.0 * i)
		var ray := Vector3(cos(angle), sin(angle), 0) * radius
		var rib := P.box(parent, Vector3(radius, 0.032, 0.035), p + ray * 0.5, material)
		rib.rotation.z = angle


static func joes(parent: Node3D, lit: Material, dark: Material) -> void:
	var stone := P.mat(STONE)
	var enamel := P.mat(Color(0.065, 0.15, 0.17), 0.46)
	var gold := P.metal(GOLD, 0.42)
	var walnut := P.tmat(Color(0.22, 0.105, 0.066), "planche", 1.2, 0.46)
	var burgundy := P.mat(Color(0.40, 0.065, 0.085), 0.64)
	for x in [-5.83, -0.92, 0.92, 5.83]:
		pier(parent, Vector3(x, 0, -0.96), 3.14, 0.33, stone)
	for x in [-3.36, 3.36]:
		_band(parent, Vector3(x, 0.39, -0.795), Vector3(4.69, 0.57, 0.15), enamel)
		_band(parent, Vector3(x, 0.69, -0.80), Vector3(4.72, 0.075, 0.18), gold)
		_band(parent, Vector3(x, 2.88, -0.92), Vector3(4.74, 0.24, 0.27), enamel)
		_band(parent, Vector3(x, 2.96, -0.75), Vector3(4.73, 0.044, 0.06), gold)
	for x in [-4.55, -1.25, 1.25, 4.55]:
		_fan(parent, Vector3(x, 0.70, -0.74), 0.50, gold)
	_band(parent, Vector3(0, 3.18, -0.96), Vector3(2.54, 0.28, 0.54), stone)
	_band(parent, Vector3(0, 0.04, -0.74), Vector3(1.48, 0.08, 0.55), stone)
	# Le lambris et le rétroéclairage restent derrière les objets et les places existants.
	for x in [-5.53, 1.69]:
		pier(parent, Vector3(x, 0, -12.64), 3.78, 0.24, gold)
	_band(parent, Vector3(0, 3.86, -12.79), Vector3(11.86, 0.23, 0.34), walnut)
	_band(parent, Vector3(0, 3.73, -12.59), Vector3(11.82, 0.051, 0.09), gold)
	for x in [2.92, 4.72]:
		_band(parent, Vector3(x, 2.75, -12.80), Vector3(1.35, 1.62, 0.065), gold)
		_band(parent, Vector3(x, 2.75, -12.75), Vector3(1.24, 1.51, 0.055), burgundy)
		_fan(parent, Vector3(x, 2.41, -12.71), 0.56, gold)
	_band(parent, Vector3(-2, 2.25, -12.815), Vector3(7.1, 2.05, 0.08), walnut)
	for y in [1.53, 2.13, 2.73, 3.16]:
		_band(parent, Vector3(-2, y, -12.47), Vector3(7.06, 0.035, 0.048), gold)
	for x in [-4.55, -2.84, -1.13, 0.58]:
		_band(parent, Vector3(x, 0.56, -10.128), Vector3(1.54, 0.85, 0.065), walnut)
		_fan(parent, Vector3(x, 0.22, -10.074), 0.48, gold)
	for x in [-4.35, 0.35]:
		_band(parent, Vector3(x, 3.51, -12.77), Vector3(0.58, 0.26, 0.17), dark)
		_band(parent, Vector3(x, 3.50, -12.66), Vector3(0.44, 0.16, 0.055), lit)


static func salon(parent: Node3D, top: float, lit: Material) -> void:
	var stone := P.mat(STONE)
	var burgundy := P.tmat(Color(0.32, 0.075, 0.09), "brique")
	var gold := P.metal(GOLD, 0.43)
	# La corniche à gradins est au fond de la coupe, au-dessus des chambres.
	_band(parent, Vector3(0, top + 0.39, -4.35), Vector3(7.8, 0.58, 0.32), burgundy)
	_band(parent, Vector3(0, top + 0.69, -4.35), Vector3(5.8, 0.30, 0.31), burgundy)
	_band(parent, Vector3(0, top + 0.86, -4.35), Vector3(3.3, 0.16, 0.33), stone)
	for x in [-5.65, 5.65]:
		pier(parent, Vector3(x, 0, 0.42), top + 0.31, 0.54, stone)
		for y in [2.1, 5.3]:
			_band(parent, Vector3(x, y, 0.64), Vector3(0.24, 0.42, 0.12), gold)
			_band(parent, Vector3(x, y, 0.72), Vector3(0.15, 0.28, 0.05), lit)
	_band(parent, Vector3(0, top + 0.64, -4.13), Vector3(3.65, 0.055, 0.06), gold)


static func distillery(parent: Node3D, expanded: bool, lit: Material, dark: Material) -> void:
	var stone := P.mat(STONE)
	var iron := P.metal(BLACK, 0.55)
	var copper := P.metal(Color(0.76, 0.42, 0.20), 0.37)
	for x in [-4.95, 4.95]:
		pier(parent, Vector3(x, 0, -5.64), 6.15, 0.56, stone)
		pier(parent, Vector3(x, 0, 5.87), 1.22, 0.46, stone)
		_band(parent, Vector3(x, 0.88, 0), Vector3(0.49, 0.18, 11.87), stone)
	var back := -14.0 if expanded else -6.0
	_band(parent, Vector3(0, 5.15, back + 0.25), Vector3(10.35, 0.18, 0.17), stone)
	if expanded:
		for x in [-4.95, 4.95]:
			pier(parent, Vector3(x, 0, back + 0.37), 6.14, 0.54, stone)
	for x in [-3.25, 0.0, 3.25]:
		_window(parent, Vector3(x, 3.18, back + 0.25), 1.83, 2.38, lit, iron, 4)
		_band(parent, Vector3(x, 1.93, back + 0.34), Vector3(2.04, 0.14, 0.29), stone)
		_band(parent, Vector3(x, 4.43, back + 0.35), Vector3(2.04, 0.18, 0.29), stone)
	_pipe(parent, Vector3(-4.53, 4.72, back + 0.51), Vector3(4.53, 4.72, back + 0.51), 0.09, copper)
	for x in [-4.5, -1.63, 1.63, 4.5]:
		_pipe(parent, Vector3(x, 1.0, back + 0.51), Vector3(x, 4.72, back + 0.51), 0.073, copper)
		P.cyl(parent, 0.15, 0.11, Vector3(x, 2.2, back + 0.51), iron)
	for x in [-3.5, 3.5]:
		_band(parent, Vector3(x, 0.86, 6.0), Vector3(3.0, 0.18, 0.48), stone)
		_band(parent, Vector3(x, 0.43, 6.22), Vector3(2.68, 0.46, 0.06), dark)
	for x in [-2.0, 2.0]:
		pier(parent, Vector3(x, 0, 6), 4.17, 0.37, stone)
	_band(parent, Vector3(0, 4.23, 6.04), Vector3(4.33, 0.24, 0.49), iron)
	_band(parent, Vector3(0, 4.42, 6.04), Vector3(4.37, 0.15, 0.53), stone)


static func lot_frame(parent: Node3D, width: float, height: float, depth: float, strong: bool) -> void:
	var stone := P.mat(STONE)
	var coping := P.mat(STONE.darkened(0.17))
	var rib := 0.47 if strong else 0.29
	for z in [0.02, -depth + 0.03]:
		for x in [-width / 2.0 + 0.16, width / 2.0 - 0.16]:
			pier(parent, Vector3(x, 0, z), height + 0.25, rib, stone)
	for z in [0.12, -depth - 0.12]:
		_band(parent, Vector3(0, height + 0.41, z), Vector3(width + 0.18, 0.20, 0.28), coping)
	for x in [-width / 2.0 - 0.10, width / 2.0 + 0.10]:
		_band(parent, Vector3(x, height + 0.40, -depth / 2.0), Vector3(0.24, 0.19, depth), coping)
	_band(parent, Vector3(0, 0.23, 0.12), Vector3(width, 0.46, 0.15), coping)


static func _industrial_walls(parent: Node3D, width: float, height: float, depth: float,
		glass: Material, frame: Material) -> void:
	# La caméra expose aussi le dos des bâtiments du trottoir sud.
	var stone := P.mat(STONE)
	for side in [-1.0, 1.0]:
		var wall := Node3D.new()
		wall.position = Vector3(side * width / 2.0, 0, -depth / 2.0)
		wall.rotation.y = side * PI / 2.0
		parent.add_child(wall)
		for bay in [-1.0, 0.0, 1.0]:
			var x: float = bay * depth * 0.28
			_window(wall, Vector3(x, 1.66, 0.04), 1.03, 1.60, glass, frame, 3)
			_band(wall, Vector3(x, 0.79, 0.14), Vector3(1.24, 0.11, 0.27), stone)
			if height > 5.0:
				_window(wall, Vector3(x, 3.82, 0.04), 0.95, 1.20, glass, frame, 3)
	var rear := Node3D.new()
	rear.position.z = -depth
	rear.rotation.y = PI
	parent.add_child(rear)
	for x in [-width * 0.30, 0.0, width * 0.30]:
		_window(rear, Vector3(x, 1.65, 0.05), 1.02, 1.62, glass, frame, 3)
	_band(rear, Vector3(0, 0.74, 0.11), Vector3(width - 0.38, 0.12, 0.24), stone)


static func factory(parent: Node3D, id: String, width: float, height: float, depth: float,
		active: bool, title: String, lit: Material, dark: Material) -> void:
	var stone := P.mat(STONE)
	var brick := P.tmat(Color(0.40, 0.19, 0.13), "brique")
	var iron := P.metal(BLACK, 0.55)
	var metal := P.metal(Color(0.42, 0.40, 0.35), 0.55)
	var wood := P.tmat(Color(0.40, 0.23, 0.12), "planche")
	# verre d'atelier : petits carreaux d'acier, lumière tamisée et jaunâtre (pas des vitrines de magasin)
	var glass: Material = P.emissive(Color(0.86, 0.66, 0.36), 0.45) if active else P.mat(Color(0.16, 0.18, 0.18), 0.25)
	_industrial_walls(parent, width, height, depth, glass, iron)
	var concrete := P.mat(Color(0.55, 0.53, 0.5), 0.95)
	var rubber := P.mat(Color(0.05, 0.05, 0.05), 0.9)
	# l'enseigne peinte à même la brique, en haut de la façade, un peu passée
	_band(parent, Vector3(0, height - 0.72, 0.03), Vector3(width - 0.7, 0.9, 0.02), P.mat(Color(0.2, 0.12, 0.09), 0.95))
	var sign := P.label(parent, title, Vector3(0, height - 0.72, 0.06), 64, Color(0.92, 0.86, 0.72, 0.92))
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sign.no_depth_test = false
	sign.outline_size = 0
	sign.pixel_size = minf((width - 1.0) / (maxi(1, title.length()) * 40.0), 0.011)
	# la grande porte de chargement à lattes, sous un linteau d'acier riveté
	var door_w := width * 0.42
	var door_h := minf(height - 1.9, 3.0)
	var dx := -width * 0.12
	_band(parent, Vector3(dx, door_h + 0.14, 0.12), Vector3(door_w + 0.5, 0.26, 0.2), iron)
	for k in 4:
		var rivet := P.cyl(parent, 0.035, 0.05, Vector3(dx - door_w / 2.0 + 0.2 + k * (door_w - 0.4) / 3.0, door_h + 0.14, 0.24), metal)
		rivet.rotation.x = PI / 2.0
	var door_col := P.mat(Color(0.32, 0.3, 0.26), 0.7) if active else P.tmat(Color(0.38, 0.28, 0.18), "planche")
	_band(parent, Vector3(dx, door_h / 2.0, 0.05), Vector3(door_w, door_h, 0.06), door_col)
	for k in int(door_h / 0.22):
		_band(parent, Vector3(dx, 0.11 + k * 0.22, 0.09), Vector3(door_w, 0.03, 0.03), iron)     # les lattes du rideau
	if active:
		# entrouverte : on voit la lueur de l'atelier sous le rideau
		_band(parent, Vector3(dx, 0.35, 0.08), Vector3(door_w - 0.1, 0.5, 0.02), P.emissive(Color(1.0, 0.62, 0.25), 0.9))
	# le quai de chargement en béton, avec ses butoirs
	_band(parent, Vector3(dx, 0.42, 0.75), Vector3(door_w + 0.9, 0.84, 1.4), concrete)
	for bx in [-door_w * 0.3, door_w * 0.3]:
		_band(parent, Vector3(dx + bx, 0.5, 1.48), Vector3(0.3, 0.4, 0.12), rubber)
	for st in 3:
		_band(parent, Vector3(dx + door_w / 2.0 + 0.6, 0.14 + st * 0.28, 0.3 + st * 0.0), Vector3(0.5, 0.28, 0.9 - st * 0.25), concrete)
	# la petite porte du personnel, avec sa lampe à abat-jour émaillé
	var px := width * 0.33
	_band(parent, Vector3(px, 1.08, 0.05), Vector3(0.85, 2.15, 0.07), P.mat(Color(0.18, 0.22, 0.2), 0.6))
	_band(parent, Vector3(px, 2.24, 0.1), Vector3(1.05, 0.12, 0.16), stone)
	for lx in [dx, px]:
		var arm := Vector3(lx, 2.75 if lx == px else door_h + 0.75, 0.0)
		_pipe(parent, arm, arm + Vector3(0, 0, 0.55), 0.03, iron)
		P.cyl(parent, 0.22, 0.14, arm + Vector3(0, -0.08, 0.6), P.mat(Color(0.12, 0.25, 0.2), 0.5), 0.06)
		P.sphere(parent, 0.07, arm + Vector3(0, -0.16, 0.6), P.emissive(Color(1.0, 0.85, 0.55), 2.0 if active else 0.0))
		if active:
			P.light(parent, arm + Vector3(0, -0.3, 0.8), 4.0, Color(1.0, 0.8, 0.5), 0.6)
	# fenêtres d'usine : hautes, à petits carreaux (allège haute, on ne voit pas dedans de la rue)
	_sash(parent, Vector3(px, 3.0 if height > 4.6 else 2.75, 0.1), 1.1, 0.7, glass, iron, 4, 2)
	if height > 5.0:
		for wx in [-width * 0.3, 0.0, width * 0.3]:
			_sash(parent, Vector3(wx, height - 2.0, 0.1), width * 0.24, 1.0, glass, iron, 4, 3)
	# la descente d'eau pluviale, en fonte
	P.cyl(parent, 0.06, height, Vector3(width / 2.0 - 0.45, height / 2.0, 0.12), iron)
	if not active:
		_plaque(parent, Vector3(dx, 1.6, 0.2), 1.4, 0.46, "À VENDRE", wood)
		for i in 2:
			var pl := P.box(parent, Vector3(door_w * 0.9, 0.16, 0.04), Vector3(dx, 0.8 + i * 0.9, 0.13), wood)
			pl.rotation.z = 0.12 if i == 0 else -0.1
	var roof := height + 0.34
	match id:
		"raffinerie":
			var stack := Vector3(-1.56, roof, -depth * 0.58)
			P.cyl(parent, 0.61, 3.42, stack + Vector3(0, 1.71, 0), brick, 0.48)
			for y in [0.24, 1.4, 2.65, 3.38]:
				P.cyl(parent, lerpf(0.67, 0.55, y / 3.42), 0.17, stack + Vector3(0, y, 0), metal)
			_pipe(parent, stack + Vector3(0, 0.78, 0.58), Vector3(1.65, roof + 0.78, stack.z + 0.58), 0.13, metal)
			_pipe(parent, Vector3(1.65, roof + 0.1, stack.z + 0.58), Vector3(1.65, roof + 0.78, stack.z + 0.58), 0.13, metal)
		"malterie":
			var kiln := Vector3(0, roof, -depth * 0.50)
			P.cyl(parent, 1.34, 0.74, kiln + Vector3(0, 0.37, 0), brick)
			P.cyl(parent, 1.43, 1.43, kiln + Vector3(0, 1.43, 0), metal, 0.47)
			P.cyl(parent, 0.49, 0.55, kiln + Vector3(0, 2.39, 0), iron)
			P.cyl(parent, 0.68, 0.18, kiln + Vector3(0, 2.72, 0), metal)
			for y in [2.24, 2.45, 2.61]:
				P.cyl(parent, 0.54, 0.045, kiln + Vector3(0, y, 0), stone)
		"verrerie":
			for i in 3:
				var p := Vector3(0, roof + 0.40, -2.0 - i * 2.25)
				var slope := P.box(parent, Vector3(width - 0.64, 0.18, 2.30), p, iron)
				slope.rotation.x = 0.32
				var skylight := P.box(parent, Vector3(width - 0.94, 0.095, 0.93), p + Vector3(0, 0.30, 0.24), glass)
				skylight.rotation.x = 0.32
				for x in [-1.48, -0.74, 0.0, 0.74, 1.48]:
					var bar := P.box(parent, Vector3(0.072, 0.11, 0.96), skylight.position + Vector3(x, 0.052, 0.018), iron)
					bar.rotation.x = skylight.rotation.x
			if active:
				var furnace := P.emissive(Color(1.0, 0.32, 0.08), 1.8)
				_band(parent, Vector3(0, 1.35, 0.37), Vector3(1.03, 0.92, 0.08), furnace)
				P.light(parent, Vector3(0, 1.68, 0.65), 2.4, Color(1.0, 0.39, 0.12), 0.55)
		"tonnellerie":
			for i in 5:
				var center := Vector3(width * 0.33 - float(i % 3) * 0.61, 0.36 + floorf(i / 3.0) * 0.65, 0.50)
				P.cyl(parent, 0.29, 0.65, center, wood)
				for dy in [-0.22, 0.22]:
					P.cyl(parent, 0.298, 0.063, center + Vector3(0, dy, 0), iron)
			_band(parent, Vector3(-width * 0.28, roof + 0.15, -1.45), Vector3(1.8, 0.28, 1.7), iron)
			for i in 5:
				_band(parent, Vector3(-width * 0.28 - 0.72 + i * 0.36, roof + 0.34, -1.45),
					Vector3(0.28, 0.13, 1.61), wood)
		"moulin":
			var silo := Vector3(width * 0.29, roof, -depth * 0.55)
			P.cyl(parent, 1.12, 2.18, silo + Vector3(0, 1.09, 0), metal)
			P.cyl(parent, 1.2, 0.53, silo + Vector3(0, 2.44, 0), iron, 0.24)
			for y in [0.19, 0.71, 1.23, 1.75, 2.15]:
				P.cyl(parent, 1.15, 0.079, silo + Vector3(0, y, 0), iron)
			_pipe(parent, silo + Vector3(-0.91, 1.49, 0), silo + Vector3(-2.7, 0.22, 0), 0.22, metal)


static func garage(parent: Node3D, width: float, height: float, depth: float,
		stage: int, lit: Material, dark: Material) -> void:
	var dealer := stage >= 3
	var trim := P.metal(Color(0.66, 0.69, 0.67) if dealer else GOLD, 0.47)
	var enamel := P.mat(Color(0.08, 0.22, 0.24) if dealer else Color(0.25, 0.11, 0.074), 0.5)
	var stone := P.mat(STONE)
	var title := "KOWALSKI · HUDSON" if dealer else "GARAGE KOWALSKI"
	_industrial_walls(parent, width, height, depth, lit if dealer else dark, trim)
	_band(parent, Vector3(0, height + 0.46, 0.10), Vector3(width * 0.68, 0.39, 0.29), enamel)
	_band(parent, Vector3(0, height + 0.72, 0.10), Vector3(width * 0.43, 0.15, 0.34), stone)
	_plaque(parent, Vector3(0, height - 0.60, 0.15), width - 0.61, 0.88, title, enamel)
	_band(parent, Vector3(0, 2.93, 0.24), Vector3(width - 0.43, 0.18, 0.42), trim)
	for x in [-width * 0.23, width * 0.23]:
		_window(parent, Vector3(x, 1.40, 0.16), width * 0.41, 2.46, lit if dealer else dark, trim, 3)
		if not dealer:
			var panel_height := 1.86 if stage >= 2 else 2.17
			_band(parent, Vector3(x, panel_height / 2.0, 0.29), Vector3(width * 0.39, panel_height, 0.10), enamel)
			for i in 4:
				_band(parent, Vector3(x, (i + 1) * panel_height / 5.0, 0.36), Vector3(width * 0.38, 0.038, 0.036), trim)
	pier(parent, Vector3(0, 0, 0.21), 2.86, 0.33, stone)
	if dealer:
		for x in [-width * 0.23, width * 0.23]:
			_band(parent, Vector3(x, 2.72, 0.46), Vector3(width * 0.39, 0.075, 0.14), trim)
		P.light(parent, Vector3(0, 2.80, 0.90), 4.0, Color(1.0, 0.81, 0.56), 0.47)
