extends RefCounted
## Fabrique de modèles 3D simples (formes de base) : matériaux, véhicules d'époque, mobilier, appareils.
## Toutes les fonctions sont statiques : Props.box(parent, ...) etc.


# ================================================================== MATÉRIAUX

static func mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func metal(c: Color, rough := 0.25) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.85
	m.roughness = rough
	return m


static func emissive(c: Color, energy := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


# ================================================================== TEXTURES PROCÉDURALES
# images générées une seule fois puis gardées en cache ; matériaux en projection triplanaire « monde »

static var _tex_cache := {}


static func _val_noise(x: int, y: int, seed_v: int) -> float:
	var h := (x * 374761393 + y * 668265263 + seed_v * 1442695041) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h % 1000) / 1000.0


static func _make_tex(kind: String) -> Array:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var hgt := Image.create(n, n, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	match kind:
		"brique":
			var bw := 32
			var bh := 12
			var tones := {}
			for y in n:
				var row := int(y / bh)
				var off := (bw / 2) if row % 2 == 1 else 0
				for x in n:
					var col := int((x + off) / bw)
					var key := Vector2i(col % 4, row)
					if not tones.has(key):
						tones[key] = rng.randf_range(0.72, 1.0)
					var mortar := (y % bh) < 2 or ((x + off) % bw) < 2
					var nz := _val_noise(x, y, 3) * 0.12
					var v: float = 0.86 + nz if mortar else float(tones[key]) - nz
					img.set_pixel(x, y, Color(v, v * 0.97, v * 0.95))
					var hv := 0.2 if mortar else 0.8 + nz
					hgt.set_pixel(x, y, Color(hv, hv, hv))
		"planche":
			for y in n:
				var plank := int(y / 32)
				var base := 0.78 + 0.18 * _val_noise(plank, 0, 7)
				for x in n:
					var grain := sin(float(x) * 0.15 + sin(float(y) * 0.4 + plank) * 2.0) * 0.06
					var joint := (y % 32) < 1 or ((x + plank * 53) % 128) < 1
					var v := 0.45 if joint else base + grain + (_val_noise(x, y, 9) - 0.5) * 0.06
					img.set_pixel(x, y, Color(v, v, v))
					var hv := 0.1 if joint else 0.7
					hgt.set_pixel(x, y, Color(hv, hv, hv))
		"pave":
			var s := 16
			for y in n:
				var row := int(y / s)
				var off := (s / 2) if row % 2 == 1 else 0
				for x in n:
					var cx := ((x + off) % s) - s / 2
					var cy := (y % s) - s / 2
					var d := sqrt(float(cx * cx + cy * cy)) / (s / 2.0)
					var tone := 0.75 + 0.2 * _val_noise(int((x + off) / s), row, 5)
					var joint := d > 0.92
					var v := 0.35 if joint else tone - d * 0.12 + (_val_noise(x, y, 1) - 0.5) * 0.08
					img.set_pixel(x, y, Color(v, v, v))
					var hv := 0.0 if joint else 1.0 - d * d
					hgt.set_pixel(x, y, Color(hv, hv, hv))
		"dalle":
			for y in n:
				for x in n:
					var joint := (x % 64) < 2 or (y % 64) < 2
					var tone := 0.85 + 0.1 * _val_noise(int(x / 64), int(y / 64), 2)
					var v := 0.55 if joint else tone + (_val_noise(x, y, 4) - 0.5) * 0.08
					img.set_pixel(x, y, Color(v, v, v))
					var hv := 0.1 if joint else 0.8
					hgt.set_pixel(x, y, Color(hv, hv, hv))
		"pierre":
			for y in n:
				var row := int(y / 32)
				var off := 32 if row % 2 == 1 else 0
				for x in n:
					var joint := (y % 32) < 2 or ((x + off) % 64) < 2
					var tone := 0.75 + 0.2 * _val_noise(int((x + off) / 64), row, 8)
					var v := 0.5 if joint else tone + (_val_noise(x, y, 6) - 0.5) * 0.14
					img.set_pixel(x, y, Color(v, v, v))
					var hv := 0.1 if joint else 0.6 + _val_noise(int(x / 4), int(y / 4), 2) * 0.3
					hgt.set_pixel(x, y, Color(hv, hv, hv))
		"papier":
			# papier peint Art déco : rayures et losanges
			for y in n:
				for x in n:
					var stripe := (x % 32) < 3
					var dx := absi((x % 32) - 16)
					var dy := absi((y % 32) - 16)
					var losange := dx + dy < 7 and dx + dy > 4
					var v := 0.95 if stripe or losange else 0.72 + (_val_noise(x, y, 21) - 0.5) * 0.04
					img.set_pixel(x, y, Color(v, v, v))
					hgt.set_pixel(x, y, Color(0.5, 0.5, 0.5))
		"damier":
			for y in n:
				for x in n:
					var dark := ((x / 32) + (y / 32)) % 2 == 0
					var joint := (x % 32) < 1 or (y % 32) < 1
					var v := 0.4 if joint else (0.12 if dark else 0.92) + (_val_noise(x, y, 23) - 0.5) * 0.04
					img.set_pixel(x, y, Color(v, v, v))
					var hv := 0.2 if joint else 0.7
					hgt.set_pixel(x, y, Color(hv, hv, hv))
		_:
			# asphalte / terre : grain fin et taches
			for y in n:
				for x in n:
					var big := _val_noise(int(x / 16), int(y / 16), 11) * 0.12
					var v := 0.82 + big + (_val_noise(x, y, 12) - 0.5) * 0.22
					if kind == "asphalte" and _val_noise(x, y, 13) > 0.985:
						v = 0.6
					img.set_pixel(x, y, Color(v, v, v))
					hgt.set_pixel(x, y, Color(v, v, v))
	img.generate_mipmaps()
	hgt.bump_map_to_normal_map(4.0 if kind in ["brique", "pave", "pierre"] else 1.5)
	hgt.generate_mipmaps()
	return [ImageTexture.create_from_image(img), ImageTexture.create_from_image(hgt)]


static func tmat(c: Color, kind: String, tile := 1.0, rough := 0.9) -> StandardMaterial3D:
	if not _tex_cache.has(kind):
		_tex_cache[kind] = _make_tex(kind)
	var t: Array = _tex_cache[kind]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.albedo_texture = t[0]
	m.normal_enabled = true
	m.normal_texture = t[1]
	m.normal_scale = 0.8
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / tile
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


# ================================================================== FORMES DE BASE

static func box(parent: Node, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = m
	parent.add_child(mi)
	return mi


static func cyl(parent: Node, r: float, h: float, pos: Vector3, m: Material, r_top := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r if r_top < 0.0 else r_top
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 16
	mi.mesh = cm
	mi.position = pos
	mi.material_override = m
	parent.add_child(mi)
	return mi


static func sphere(parent: Node, r: float, pos: Vector3, m: Material, hemi := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * (1.0 if hemi else 2.0)
	sm.is_hemisphere = hemi
	sm.radial_segments = 20
	sm.rings = 10
	mi.mesh = sm
	mi.position = pos
	mi.material_override = m
	parent.add_child(mi)
	return mi


static func label(parent: Node, text: String, pos: Vector3, size := 48, col := Color(1, 0.9, 0.6)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true          # les étiquettes restent lisibles devant les poutres et les murs
	l.render_priority = 10
	l.outline_render_priority = 9
	l.modulate = col
	l.outline_size = 10
	l.position = pos
	parent.add_child(l)
	return l


static func light(parent: Node, pos: Vector3, rng: float, col: Color, energy: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.omni_range = rng
	l.light_color = col
	l.light_energy = energy
	parent.add_child(l)
	return l


# ================================================================== VÉHICULES D'ÉPOQUE

static func wheel(parent: Node3D, pos: Vector3, r: float, wheels: Array) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	parent.add_child(pivot)
	var tire := cyl(pivot, r, 0.2, Vector3.ZERO, mat(Color(0.04, 0.04, 0.04), 0.95))
	tire.rotation_degrees = Vector3(90, 0, 0)
	var rim := cyl(pivot, r * 0.72, 0.22, Vector3.ZERO, mat(Color(0.12, 0.12, 0.12), 0.6))
	rim.rotation_degrees = Vector3(90, 0, 0)
	var spoke_mat := metal(Color(0.75, 0.75, 0.72))
	for i in 8:
		var spoke := box(pivot, Vector3(r * 1.3, 0.035, 0.24), Vector3.ZERO, spoke_mat)
		spoke.rotation.z = i * PI / 8.0
	var hub := cyl(pivot, r * 0.22, 0.26, Vector3.ZERO, metal(Color(0.85, 0.85, 0.8)))
	hub.rotation_degrees = Vector3(90, 0, 0)
	wheels.append(pivot)


static func fender(parent: Node3D, pos: Vector3, length: float, m: Material) -> void:
	var f := sphere(parent, 0.5, pos, m, true)
	f.scale = Vector3(length, 0.9, 0.62)


static func front_end(car: Node3D, x: float, chrome: Material) -> void:
	box(car, Vector3(0.14, 0.82, 0.92), Vector3(x, 1.02, 0), chrome)
	box(car, Vector3(0.05, 0.66, 0.74), Vector3(x + 0.06, 1.02, 0), mat(Color(0.08, 0.08, 0.08), 0.5))
	for i in 7:
		box(car, Vector3(0.06, 0.64, 0.025), Vector3(x + 0.08, 1.02, -0.3 + i * 0.1), chrome)
	cyl(car, 0.06, 0.12, Vector3(x + 0.02, 1.48, 0), chrome)
	box(car, Vector3(0.05, 0.05, 1.2), Vector3(x + 0.12, 1.2, 0), chrome)
	for z in [-0.58, 0.58]:
		var lamp := cyl(car, 0.15, 0.16, Vector3(x + 0.18, 1.28, z), chrome)
		lamp.rotation_degrees = Vector3(0, 0, 90)
		var glass := cyl(car, 0.12, 0.02, Vector3(x + 0.27, 1.28, z), emissive(Color(1, 0.92, 0.7), 1.2))
		glass.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.1, 0.1, 1.75), Vector3(x + 0.3, 0.52, 0), chrome)
	for z2 in [-0.6, 0.6]:
		box(car, Vector3(0.22, 0.05, 0.05), Vector3(x + 0.18, 0.52, z2), chrome)


static func sedan(parent: Node3D, p: Vector3, col: Color, rot_y: float) -> Node3D:
	var glb := glb_car("sedan", parent, p, rot_y, col)
	if glb != null:
		return glb
	# berline type Ford Model A (1928-1931)
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var body := metal(col, 0.35)
	body.metallic = 0.4
	var black := mat(Color(0.03, 0.03, 0.03), 0.4)
	var chrome := metal(Color(0.85, 0.85, 0.82))
	var glass := mat(Color(0.12, 0.17, 0.22), 0.05)
	var wheels: Array = []
	for wx in [1.35, -1.3]:
		for wz in [-0.74, 0.74]:
			wheel(car, Vector3(wx, 0.38, wz), 0.38, wheels)
	box(car, Vector3(3.0, 0.5, 1.36), Vector3(-0.15, 0.88, 0), body)
	box(car, Vector3(1.25, 0.52, 0.96), Vector3(1.5, 1.0, 0), body)
	for i in 4:
		box(car, Vector3(0.5, 0.03, 0.02), Vector3(1.55, 0.95 + i * 0.07, 0.49), black)
		box(car, Vector3(0.5, 0.03, 0.02), Vector3(1.55, 0.95 + i * 0.07, -0.49), black)
	box(car, Vector3(1.8, 0.82, 1.32), Vector3(-0.45, 1.53, 0), body)
	box(car, Vector3(1.98, 0.07, 1.44), Vector3(-0.45, 1.97, 0), black)
	box(car, Vector3(0.6, 0.48, 1.34), Vector3(-0.85, 1.58, 0), glass)
	box(car, Vector3(0.6, 0.48, 1.34), Vector3(0.0, 1.58, 0), glass)
	box(car, Vector3(0.04, 0.5, 1.15), Vector3(0.47, 1.6, 0), glass)
	box(car, Vector3(0.05, 0.05, 1.36), Vector3(0.47, 1.87, 0), black)
	front_end(car, 2.13, chrome)
	box(car, Vector3(0.45, 0.55, 1.1), Vector3(-1.85, 0.95, 0), body)
	var spare := cyl(car, 0.36, 0.16, Vector3(-2.18, 1.0, 0), black)
	spare.rotation_degrees = Vector3(0, 0, 90)
	var spare_hub := cyl(car, 0.12, 0.18, Vector3(-2.2, 1.0, 0), chrome)
	spare_hub.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.08, 0.08, 1.6), Vector3(-2.32, 0.55, 0), chrome)
	for z3 in [-0.86, 0.86]:
		box(car, Vector3(1.6, 0.05, 0.24), Vector3(0.05, 0.5, z3), black)
	for fx in [[1.35, 1.25], [-1.3, 1.0]]:
		for fz in [-0.74, 0.74]:
			fender(car, Vector3(fx[0], 0.62, fz), fx[1], black)
	for z4 in [-0.56, 0.56]:
		box(car, Vector3(0.05, 0.08, 0.06), Vector3(-2.12, 0.98, z4), emissive(Color(1, 0.15, 0.1), 1.5))
	car.set_meta("wheels", wheels)
	return car


# ================================================================== LE TAXI (type Checker, damier sur les flancs)

const TAXI_ROOF := 1.92            # toit du taxi Checker (taxi.glb)
const TAXI50_ROOF := 1.755         # toit du taxi Checker A2 d'après-guerre (taxi50.glb)
const TAXI50_YEAR := 1947          # les taxis Checker A2 remplacent les Model K à partir de 1947
const TRUCK50_YEAR := 1948         # les camions Ford F-6 remplacent les Ford AA à partir de 1948


## année du calendrier de la partie (taxis et camions suivent l'époque) ; 1930 hors partie
static func _era_year(n: Node) -> int:
	if n != null and n.is_inside_tree():
		var sc: Node = n.get_tree().current_scene
		if sc != null and sc.has_method("cal_date"):
			var d: Array = sc.call("cal_date")
			return int(d[0])
	return 1930



static func taxi(parent: Node3D, p: Vector3, rot_y: float, col: Color, top: Color, ad: bool) -> Node3D:
	# taxi Checker de l'époque (Model K jusqu'en 1946, A2 ensuite) : caisse à la couleur de la compagnie, toit = col2,
	# puis le lumineux et la pub posés sur le pavillon
	var glb: Node3D = null
	if _era_year(parent) >= TAXI50_YEAR:
		glb = glb_car("taxi50", parent, p, rot_y, col, top)
	if glb != null:
		_taxi_roof(glb, ad, TAXI50_ROOF, 0.1)
		return glb
	glb = glb_car("taxi", parent, p, rot_y, col, top)
	if glb != null:
		_taxi_roof(glb, ad, TAXI_ROOF)
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var body := metal(col, 0.3)
	body.metallic = 0.35
	var topm := metal(top, 0.3)
	topm.metallic = 0.3
	var black := mat(Color(0.03, 0.03, 0.03), 0.4)
	var white := mat(Color(0.95, 0.94, 0.9), 0.5)
	var chrome := metal(Color(0.86, 0.86, 0.83))
	var glass := mat(Color(0.1, 0.14, 0.2), 0.04)
	glass.metallic = 0.5
	var wheels: Array = []
	for wx in [1.38, -1.38]:
		for wz in [-0.76, 0.76]:
			wheel(car, Vector3(wx, 0.38, wz), 0.38, wheels)
	# caisse basse, capot long et malle
	box(car, Vector3(4.2, 0.52, 1.6), Vector3(0, 0.82, 0), body)
	box(car, Vector3(1.35, 0.3, 1.46), Vector3(1.4, 1.2, 0), body)
	box(car, Vector3(0.85, 0.28, 1.46), Vector3(-1.62, 1.17, 0), body)
	# habitacle : montants, vitres teintées, pavillon
	box(car, Vector3(2.15, 0.08, 1.5), Vector3(-0.3, 1.11, 0), body)
	box(car, Vector3(2.05, 0.5, 1.4), Vector3(-0.3, 1.42, 0), glass)
	for px in [0.72, -0.25, -1.3]:
		box(car, Vector3(0.1, 0.5, 1.46), Vector3(px, 1.42, 0), topm)
	var ws := box(car, Vector3(0.05, 0.52, 1.36), Vector3(0.8, 1.42, 0), glass)
	ws.rotation.z = 0.35
	box(car, Vector3(2.25, 0.1, 1.5), Vector3(-0.3, 1.72, 0), topm)
	box(car, Vector3(2.05, 0.05, 1.4), Vector3(-0.3, 1.79, 0), topm)
	# le damier sur les flancs
	for side in [-1.0, 1.0]:
		for i in 14:
			for row in 2:
				var m: Material = black if (i + row) % 2 == 0 else white
				box(car, Vector3(0.2, 0.09, 0.02), Vector3(-1.3 + i * 0.2, 0.93 + row * 0.09, 0.805 * side), m)
		# poignées de portes et marchepieds
		for hx in [0.45, -0.55]:
			box(car, Vector3(0.14, 0.03, 0.03), Vector3(hx, 1.06, 0.82 * side), chrome)
		box(car, Vector3(1.9, 0.05, 0.22), Vector3(-0.05, 0.5, 0.88 * side), black)
	for fx in [1.38, -1.38]:
		for fz in [-0.76, 0.76]:
			fender(car, Vector3(fx, 0.66, fz), 1.15, body)
	front_end(car, 2.1, chrome)
	box(car, Vector3(0.1, 0.12, 1.78), Vector3(-2.15, 0.62, 0), chrome)
	for z in [-0.6, 0.6]:
		box(car, Vector3(0.05, 0.12, 0.12), Vector3(-2.11, 1.0, z), emissive(Color(1, 0.12, 0.08), 1.6))
	# le lumineux « TAXI » sur le pavillon
	var lamp_x := 0.45 if ad else -0.3
	box(car, Vector3(0.28, 0.2, 0.62), Vector3(lamp_x, 1.92, 0), emissive(Color(1.0, 0.88, 0.45), 1.5))
	for side2 in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = "TAXI"
		l.font_size = 30
		l.pixel_size = 0.004
		l.outline_size = 0
		l.modulate = Color(0.12, 0.08, 0.02)
		l.position = Vector3(lamp_x, 1.92, 0.32 * side2)
		l.rotation.y = 0.0 if side2 > 0.0 else PI
		car.add_child(l)
	if ad:
		# le panneau publicitaire « BAR CHEZ JOE », sur deux pieds chromés
		for sx in [-0.95, 0.0]:
			box(car, Vector3(0.04, 0.16, 0.04), Vector3(sx - 0.05, 1.89, 0), chrome)
		box(car, Vector3(1.25, 0.36, 0.08), Vector3(-0.5, 2.15, 0), mat(Color(0.14, 0.05, 0.04), 0.5))
		box(car, Vector3(1.3, 0.04, 0.1), Vector3(-0.5, 2.35, 0), emissive(Color(1.0, 0.78, 0.3), 1.8))
		box(car, Vector3(1.3, 0.04, 0.1), Vector3(-0.5, 1.95, 0), emissive(Color(1.0, 0.78, 0.3), 1.8))
		for side3 in [-1.0, 1.0]:
			var a := Label3D.new()
			a.text = "BAR CHEZ JOE"
			a.font_size = 36                 # ≈ 1,05 m de large : tient dans le panneau de 1,25 m
			a.pixel_size = 0.0042
			a.outline_size = 0
			a.modulate = Color(1.0, 0.86, 0.45)
			a.position = Vector3(-0.5, 2.15, 0.045 * side3)
			a.rotation.y = 0.0 if side3 > 0.0 else PI
			car.add_child(a)
	car.set_meta("wheels", wheels)
	return car


## semi-remorque de la distillerie (après la Prohibition) : tracteur Ford AA puis F-6, remorque fourgon au nom de la marque
static func semi(parent: Node3D, p: Vector3, rot_y: float, maker: String, cab_col := Color(0.3, 0.08, 0.06)) -> Node3D:
	var late := _era_year(parent) >= TRUCK50_YEAR
	var glb: Node3D = glb_car("semi50" if late else "semi", parent, p, rot_y, cab_col, Color(0.85, 0.8, 0.68))
	if glb == null:
		return truck(parent, p, rot_y, true, cab_col)
	# le nom peint sur les deux flancs de la caisse (centre, mi-hauteur et demi-largeur de la remorque)
	var cx := -5.25 if late else -4.55
	var cy := 2.57 if late else 2.22
	var hw := 1.215 if late else 1.165
	var txt := maker.to_upper() + "\nDISTILLING CO. · CHICAGO"
	var longest := maxi(maker.length(), 24)
	for sd in [1.0, -1.0]:
		var l := Label3D.new()
		l.text = txt
		l.font_size = 96
		l.pixel_size = minf(0.0065, 6.2 / (float(longest) * 58.0))
		l.modulate = Color(0.45, 0.07, 0.05)
		l.outline_size = 0
		l.double_sided = false
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector3(cx, cy, sd * hw)
		l.rotation.y = 0.0 if sd > 0.0 else PI
		glb.add_child(l)
	return glb


static func truck(parent: Node3D, p: Vector3, rot_y: float, loaded: bool, cab_col := Color(0.16, 0.22, 0.16)) -> Node3D:
	# camion de l'époque : Ford AA jusqu'en 1947, Ford F-6 ensuite ; « Chargement » affiché s'il est plein
	var glb: Node3D = null
	if _era_year(parent) >= TRUCK50_YEAR:
		glb = glb_car("truck50", parent, p, rot_y, cab_col)
	if glb == null:
		glb = glb_car("truck", parent, p, rot_y, cab_col)
	if glb != null:
		var load_n := glb.find_child("Chargement", true, false)
		if load_n != null:
			load_n.visible = loaded
		return glb
	# camion plateau type Ford Model AA, ridelles en bois
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var body := metal(cab_col, 0.5)
	body.metallic = 0.3
	var black := mat(Color(0.03, 0.03, 0.03), 0.4)
	var chrome := metal(Color(0.85, 0.85, 0.82))
	var wood := mat(Color(0.45, 0.32, 0.18))
	var wheels: Array = []
	wheel(car, Vector3(1.6, 0.4, -0.76), 0.4, wheels)
	wheel(car, Vector3(1.6, 0.4, 0.76), 0.4, wheels)
	for wz in [-0.82, -0.6, 0.6, 0.82]:
		wheel(car, Vector3(-1.5, 0.4, wz), 0.4, wheels)
	box(car, Vector3(3.8, 0.18, 1.0), Vector3(0.0, 0.62, 0), black)
	box(car, Vector3(1.1, 0.52, 0.94), Vector3(1.8, 1.02, 0), body)
	box(car, Vector3(1.0, 1.15, 1.4), Vector3(0.75, 1.42, 0), body)
	box(car, Vector3(1.08, 0.07, 1.5), Vector3(0.75, 2.02, 0), black)
	box(car, Vector3(0.5, 0.5, 1.42), Vector3(0.82, 1.6, 0), mat(Color(0.12, 0.17, 0.22), 0.05))
	front_end(car, 2.38, chrome)
	for fz in [-0.76, 0.76]:
		fender(car, Vector3(1.6, 0.66, fz), 1.15, black)
	box(car, Vector3(2.6, 0.1, 1.7), Vector3(-1.1, 0.96, 0), wood)
	for i in 6:
		var sx := -2.3 + i * 0.48
		for z in [-0.83, 0.83]:
			box(car, Vector3(0.06, 0.65, 0.06), Vector3(sx, 1.3, z), wood)
	for z2 in [-0.83, 0.83]:
		box(car, Vector3(2.6, 0.06, 0.05), Vector3(-1.1, 1.58, z2), wood)
		box(car, Vector3(2.6, 0.06, 0.05), Vector3(-1.1, 1.25, z2), wood)
	box(car, Vector3(0.05, 0.65, 1.7), Vector3(-2.4, 1.3, 0), wood)
	var cargo := Node3D.new()
	cargo.name = "Cargo"
	car.add_child(cargo)
	for i in 6:
		box(cargo, Vector3(0.6, 0.45, 0.6), Vector3(-2.0 + (i % 3) * 0.7, 1.24, -0.38 + int(i / 3) * 0.76), mat(Color(0.55, 0.4, 0.22)))
	cyl(cargo, 0.3, 0.7, Vector3(-0.3, 1.36, 0.4), wood)
	cargo.visible = loaded
	car.set_meta("wheels", wheels)
	return car


# ================================================================== VOITURES LOW-POLY (assets/models/cars/*.glb, générées par tools/carkit)
const CAR_GLB := "res://assets/models/cars/%s.glb"
const NO_COL2 := Color(0.25, 0.12, 0.08)      # valeur par défaut des anciennes fonctions = « garder la couleur du modèle »
static var _car_scenes := {}


static func glb_car(id: String, parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := NO_COL2) -> Node3D:
	# voiture à facettes chargée depuis un .glb ; null si le fichier manque (on retombe sur l'ancien modèle)
	var ps = _car_scenes.get(id)
	if ps == null:
		var path := CAR_GLB % id
		if not ResourceLoader.exists(path):
			return null
		ps = load(path)
		_car_scenes[id] = ps
	if not (ps is PackedScene):
		return null
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var inst: Node3D = ps.instantiate()
	car.add_child(inst)
	var wheels: Array = []
	_dress_car(inst, col, col2, col2 != NO_COL2, wheels)
	car.set_meta("wheels", wheels)
	return car


static func _dress_car(n: Node, col: Color, col2: Color, use2: bool, wheels: Array) -> void:
	# repeint la carrosserie (matières « Carrosserie » et « Carrosserie2 ») et repère les roues
	if n is MeshInstance3D and n.mesh != null:
		for i in n.mesh.get_surface_count():
			var m = n.mesh.surface_get_material(i)
			if m is BaseMaterial3D:
				var nm := String(m.resource_name)
				if nm == "Carrosserie" or (nm == "Carrosserie2" and use2):
					var dm: BaseMaterial3D = m.duplicate()
					dm.albedo_color = col if nm == "Carrosserie" else col2
					n.set_surface_override_material(i, dm)
	if n is Node3D and String(n.name).begins_with("Roue"):
		wheels.append(n)
	for c in n.get_children():
		_dress_car(c, col, col2, use2, wheels)


static func spin_wheels(car: Node3D, dist: float) -> void:
	if car.has_meta("wheels"):
		for w in car.get_meta("wheels"):
			w.rotation.z -= dist / 0.39


# ================================================================== MOBILIER DU BAR

static func table2(n: Node3D) -> void:
	cyl(n, 0.55, 0.06, Vector3(0, 0.8, 0), mat(Color(0.3, 0.18, 0.1), 0.5))
	cyl(n, 0.07, 0.8, Vector3(0, 0.4, 0), mat(Color(0.15, 0.1, 0.05)))
	cyl(n, 0.05, 0.22, Vector3(0.1, 0.94, 0), emissive(Color(1, 0.8, 0.4), 0.6))
	for s in [-0.85, 0.85]:
		cyl(n, 0.2, 0.5, Vector3(s, 0.25, 0), mat(Color(0.35, 0.2, 0.1)))


static func table4(n: Node3D) -> void:
	box(n, Vector3(1.0, 0.06, 1.0), Vector3(0, 0.8, 0), mat(Color(0.28, 0.16, 0.08), 0.45))
	box(n, Vector3(0.12, 0.8, 0.12), Vector3(0, 0.4, 0), mat(Color(0.15, 0.1, 0.05)))
	box(n, Vector3(0.9, 0.01, 0.9), Vector3(0, 0.835, 0), mat(Color(0.85, 0.82, 0.75)))    # nappe
	cyl(n, 0.05, 0.22, Vector3(0, 0.95, 0), emissive(Color(1, 0.8, 0.4), 0.6))
	for p in [Vector3(-0.85, 0, 0), Vector3(0.85, 0, 0), Vector3(0, 0, -0.85), Vector3(0, 0, 0.85)]:
		box(n, Vector3(0.4, 0.06, 0.4), p + Vector3(0, 0.48, 0), mat(Color(0.35, 0.2, 0.1)))
		box(n, Vector3(0.06, 0.48, 0.06), p + Vector3(0, 0.24, 0), mat(Color(0.2, 0.12, 0.06)))


static func banquette(n: Node3D) -> void:
	var leather := mat(Color(0.44, 0.054, 0.082), 0.46)
	var welt := mat(Color(0.53, 0.12, 0.13), 0.44)
	var wood := mat(Color(0.15, 0.07, 0.046), 0.51)
	box(n, Vector3(2.8, 0.18, 0.55), Vector3(0, 0.09, -0.2), wood)
	box(n, Vector3(2.8, 0.27, 0.55), Vector3(0, 0.31, -0.2), leather)
	box(n, Vector3(2.8, 0.75, 0.15), Vector3(0, 0.75, -0.42), leather)
	for i in 8:
		box(n, Vector3(0.038, 0.68, 0.034), Vector3(-1.21 + i * 0.345, 0.76, -0.335), welt)
	box(n, Vector3(2.2, 0.06, 0.55), Vector3(0, 0.78, 0.25), mat(Color(0.28, 0.16, 0.08), 0.45))
	box(n, Vector3(0.1, 0.78, 0.1), Vector3(0, 0.39, 0.25), mat(Color(0.15, 0.1, 0.05)))


static func plante(n: Node3D) -> void:
	cyl(n, 0.22, 0.4, Vector3(0, 0.2, 0), mat(Color(0.55, 0.3, 0.2)), 0.28)
	for i in 5:
		var leaf := sphere(n, 0.25, Vector3(cos(i * 1.26) * 0.12, 0.62 + (i % 2) * 0.12, sin(i * 1.26) * 0.12), mat(Color(0.15, 0.4, 0.15)))
		leaf.scale = Vector3(0.8, 1.2, 0.8)


static func palmier(n: Node3D) -> void:
	box(n, Vector3(0.6, 0.5, 0.6), Vector3(0, 0.25, 0), mat(Color(0.2, 0.15, 0.1)))
	cyl(n, 0.07, 1.5, Vector3(0, 1.2, 0), mat(Color(0.4, 0.3, 0.15)))
	for i in 7:
		var leaf := box(n, Vector3(0.9, 0.03, 0.22), Vector3(cos(i * 0.9) * 0.4, 1.95, sin(i * 0.9) * 0.4), mat(Color(0.18, 0.45, 0.18)))
		leaf.rotation = Vector3(0, -i * 0.9, -0.4)


static func lampe(n: Node3D) -> void:
	var brass := metal(Color(0.8, 0.65, 0.3))
	cyl(n, 0.2, 0.05, Vector3(0, 0.03, 0), brass)
	cyl(n, 0.03, 1.6, Vector3(0, 0.8, 0), brass)
	cyl(n, 0.08, 0.35, Vector3(0, 1.7, 0), emissive(Color(1, 0.85, 0.6), 1.5), 0.25)
	light(n, Vector3(0, 1.8, 0), 4.0, Color(1, 0.8, 0.55), 0.9)


static func paravent(n: Node3D) -> void:
	for i in 4:
		var panel := box(n, Vector3(0.48, 1.6, 0.04), Vector3(-0.75 + i * 0.5, 0.8, 0), mat(Color(0.5, 0.08, 0.06), 0.4))
		panel.rotation.y = 0.25 if i % 2 == 0 else -0.25
		box(n, Vector3(0.3, 0.3, 0.05), Vector3(-0.75 + i * 0.5, 1.1, 0.01), mat(Color(0.85, 0.7, 0.3)))


static func tapis(n: Node3D) -> void:
	box(n, Vector3(1.9, 0.02, 1.9), Vector3(0, 0.01, 0), mat(Color(0.5, 0.1, 0.1)))
	box(n, Vector3(1.6, 0.025, 1.6), Vector3(0, 0.012, 0), mat(Color(0.15, 0.15, 0.35)))
	box(n, Vector3(1.0, 0.03, 1.0), Vector3(0, 0.014, 0), mat(Color(0.75, 0.55, 0.25)))


static func jukebox(n: Node3D) -> void:
	box(n, Vector3(0.8, 1.3, 0.55), Vector3(0, 0.65, 0), mat(Color(0.35, 0.18, 0.08), 0.4))
	sphere(n, 0.4, Vector3(0, 1.3, 0), emissive(Color(1.0, 0.5, 0.15), 1.4), true)
	box(n, Vector3(0.6, 0.4, 0.02), Vector3(0, 0.95, 0.28), emissive(Color(0.9, 0.7, 0.3), 0.8))
	light(n, Vector3(0, 1.2, 0.5), 3.0, Color(1, 0.55, 0.2), 0.6)


# ================================================================== APPAREILS DE PRODUCTION
# style « Chicago Crown Distilling Co. » : cuivre à facettes, ferrures sombres, foyers en fonte dont la grille rougeoie

static func cyl8(parent: Node, r: float, h: float, pos: Vector3, m: Material, r_top := -1.0) -> MeshInstance3D:
	# cylindre à 8 pans (le cuivre martelé à facettes)
	var c := cyl(parent, r, h, pos, m, r_top)
	(c.mesh as CylinderMesh).radial_segments = 8
	return c


static func _pipe(parent: Node, a: Vector3, b: Vector3, r: float, m: Material) -> MeshInstance3D:
	# tuyau droit de a à b (dans un plan vertical x-y ou z-y)
	var d := b - a
	var p := cyl(parent, r, d.length(), (a + b) / 2.0, m)
	(p.mesh as CylinderMesh).radial_segments = 8
	if absf(d.z) > absf(d.x):
		p.rotation.x = atan2(d.z, d.y)
	else:
		p.rotation.z = -atan2(d.x, d.y)
	return p


static func _copper() -> StandardMaterial3D:
	var m := metal(Color(0.78, 0.42, 0.22), 0.3)
	m.metallic = 0.85
	return m


static func _iron() -> StandardMaterial3D:
	return mat(Color(0.14, 0.13, 0.12), 0.55)


static func _barrel(n: Node, pos: Vector3, r: float, h: float, lid := true) -> void:
	var wood := tmat(Color(0.5, 0.31, 0.16), "planche", 0.6, 0.7)
	cyl8(n, r * 0.9, h, pos + Vector3(0, h / 2.0, 0), wood)
	cyl8(n, r, h * 0.5, pos + Vector3(0, h / 2.0, 0), wood, r)
	for f in [0.12, 0.5, 0.88]:
		cyl8(n, r * (1.02 if f == 0.5 else 0.93), 0.05, pos + Vector3(0, h * f, 0), _iron())
	if lid:
		cyl8(n, r * 0.88, 0.04, pos + Vector3(0, h + 0.02, 0), mat(Color(0.86, 0.72, 0.42), 0.6))


static func _gauge(n: Node, pos: Vector3) -> void:
	# manomètre : cadran blanc cerclé de laiton, tourné vers l'avant
	var rim := cyl(n, 0.1, 0.04, pos, metal(Color(0.72, 0.55, 0.3), 0.3))
	rim.rotation.x = PI / 2.0
	var face := cyl(n, 0.08, 0.02, pos + Vector3(0, 0, 0.022), mat(Color(0.95, 0.93, 0.86), 0.5))
	face.rotation.x = PI / 2.0
	var nd := box(n, Vector3(0.012, 0.07, 0.01), pos + Vector3(0.01, 0.015, 0.036), mat(Color(0.1, 0.1, 0.1)))
	nd.rotation.z = -0.6


static func _firebox(n: Node, pos: Vector3, w: float, h: float, d: float, fire_m: Material) -> MeshInstance3D:
	# foyer en fonte : porte à grille dont les fentes rougeoient, et la lueur au ras du sol
	box(n, Vector3(w, h, d), pos + Vector3(0, h / 2.0, 0), mat(Color(0.2, 0.19, 0.18), 0.7))
	box(n, Vector3(w + 0.08, 0.06, d + 0.08), pos + Vector3(0, h + 0.03, 0), _iron())
	box(n, Vector3(w * 0.5, h * 0.42, 0.04), pos + Vector3(0, h * 0.45, d / 2.0 + 0.01), _iron())
	var first: MeshInstance3D = null
	for i in 4:
		var s := box(n, Vector3(w * 0.06, h * 0.26, 0.02), pos + Vector3(-w * 0.17 + i * w * 0.113, h * 0.45, d / 2.0 + 0.035), fire_m)
		if first == null:
			first = s
	box(n, Vector3(w * 0.96, 0.05, 0.02), pos + Vector3(0, 0.035, d / 2.0 + 0.012), fire_m)
	return first


static func alambic(n: Node3D) -> MeshInstance3D:
	# alambic à repasse : foyer en fonte, chaudière en cuivre à facettes, dôme riveté, manomètre,
	# col de cygne qui plonge dans la cuve de refroidissement en bois cerclée de fer
	var copper := _copper()
	var fire_m := emissive(Color(1, 0.45, 0.1), 0.0)
	var fire := _firebox(n, Vector3(-0.3, 0, 0), 1.2, 0.55, 1.2, fire_m)
	cyl8(n, 0.55, 0.15, Vector3(-0.3, 0.66, 0), copper, 0.45)
	cyl8(n, 0.58, 0.5, Vector3(-0.3, 0.98, 0), copper)
	cyl8(n, 0.6, 0.06, Vector3(-0.3, 1.24, 0), _iron())
	for k in 8:
		var a: float = k * TAU / 8.0 + TAU / 16.0
		sphere(n, 0.025, Vector3(-0.3 + cos(a) * 0.6, 1.24, sin(a) * 0.6), metal(Color(0.6, 0.5, 0.35), 0.3))
	var dome := sphere(n, 0.58, Vector3(-0.3, 1.27, 0), copper, true)
	(dome.mesh as SphereMesh).radial_segments = 8
	(dome.mesh as SphereMesh).rings = 3
	dome.scale = Vector3(1.0, 0.72, 1.0)
	_gauge(n, Vector3(-0.3, 1.05, 0.6))
	cyl8(n, 0.1, 0.22, Vector3(-0.3, 1.8, 0), copper)
	cyl8(n, 0.13, 0.05, Vector3(-0.3, 1.92, 0), _iron())
	# le col de cygne : un arc puis une descente dans la cuve
	var cx := 0.15
	var cy := 1.92
	var rr := 0.45
	var prev := Vector3(cx - rr, cy, 0)
	for k2 in range(1, 9):
		var t := PI - k2 * PI / 8.0
		var cur := Vector3(cx + cos(t) * rr, cy + sin(t) * rr * 0.8, 0)
		_pipe(n, prev, cur, 0.055, copper)
		prev = cur
	_pipe(n, prev, Vector3(0.6, 1.0, 0), 0.055, copper)
	_barrel(n, Vector3(0.6, 0, 0), 0.32, 0.95, false)
	cyl8(n, 0.29, 0.04, Vector3(0.6, 0.97, 0), _iron())
	_pipe(n, Vector3(0.6, 0.18, 0.3), Vector3(0.6, 0.18, 0.45), 0.03, metal(Color(0.72, 0.55, 0.3), 0.3))
	cyl8(n, 0.08, 0.1, Vector3(0.6, 0.05, 0.5), mat(Color(0.2, 0.45, 0.25), 0.4))
	return fire


static func colonne(n: Node3D) -> MeshInstance3D:
	# colonne de distillation : socle en fonte, petite chaudière à charbon, haute colonne en cuivre cerclée
	# de fer sur quatre pieds, chapeau pointu, et le tuyau de retour avec sa vanne rouge
	var copper := _copper()
	var fire_m := emissive(Color(1, 0.45, 0.1), 0.0)
	box(n, Vector3(1.8, 0.32, 1.8), Vector3(0, 0.16, 0), mat(Color(0.18, 0.17, 0.16), 0.7))
	box(n, Vector3(1.7, 0.05, 0.02), Vector3(0, 0.05, 0.91), fire_m)
	box(n, Vector3(0.02, 0.05, 1.7), Vector3(0.91, 0.05, 0), fire_m)
	var fire := _firebox(n, Vector3(-0.45, 0.32, 0.35), 0.62, 0.55, 0.62, fire_m)
	cyl(n, 0.3, 0.12, Vector3(-0.45, 0.98, 0.35), _iron())
	cyl(n, 0.08, 0.3, Vector3(-0.45, 1.18, 0.35), _iron())
	cyl(n, 0.12, 0.05, Vector3(-0.45, 1.35, 0.35), _iron())
	var cxz := Vector2(0.35, -0.2)
	for lx in [-0.26, 0.26]:
		for lz in [-0.26, 0.26]:
			var leg := box(n, Vector3(0.07, 0.6, 0.07), Vector3(cxz.x + lx, 0.6, cxz.y + lz), _iron())
			leg.rotation = Vector3(-lz * 0.4, 0, lx * 0.4)
	cyl8(n, 0.4, 0.25, Vector3(cxz.x, 0.95, cxz.y), copper, 0.33)
	cyl8(n, 0.33, 2.9, Vector3(cxz.x, 2.52, cxz.y), copper)
	for i in 6:
		cyl8(n, 0.35, 0.09, Vector3(cxz.x, 1.15 + i * 0.52, cxz.y), _iron())
	cyl8(n, 0.36, 0.12, Vector3(cxz.x, 4.0, cxz.y), _iron())
	cyl8(n, 0.33, 0.35, Vector3(cxz.x, 4.24, cxz.y), copper, 0.08)
	sphere(n, 0.06, Vector3(cxz.x, 4.45, cxz.y), copper)
	_pipe(n, Vector3(cxz.x + 0.3, 3.75, cxz.y), Vector3(cxz.x + 0.6, 3.75, cxz.y), 0.05, copper)
	_pipe(n, Vector3(cxz.x + 0.6, 3.75, cxz.y), Vector3(cxz.x + 0.6, 0.35, cxz.y), 0.05, copper)
	var red := mat(Color(0.75, 0.1, 0.08), 0.5)
	var wheel := cyl(n, 0.12, 0.03, Vector3(cxz.x + 0.6, 1.9, cxz.y + 0.1), red)
	wheel.rotation.x = PI / 2.0
	for s in 2:
		var sp := box(n, Vector3(0.2, 0.02, 0.02), Vector3(cxz.x + 0.6, 1.9, cxz.y + 0.12), red)
		sp.rotation.z = s * PI / 2.0
	_gauge(n, Vector3(cxz.x, 1.45, cxz.y + 0.34))
	return fire


static func cuve(n: Node3D) -> void:
	# cuve de fermentation : gros fût cerclé, couvercle de bois clair, une dame-jeanne posée dessus
	_barrel(n, Vector3.ZERO, 0.47, 1.25, true)
	var jug := mat(Color(0.85, 0.9, 0.88, 0.55), 0.1)
	jug.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cyl(n, 0.1, 0.22, Vector3(0.12, 1.4, 0.08), jug)
	cyl(n, 0.035, 0.1, Vector3(0.12, 1.56, 0.08), jug)


static func sack(n: Node, pos: Vector3, burlap: Color, stripe: Color, rot := 0.0) -> void:
	# sac de toile en forme d'oreiller, avec sa bande de couleur et sa ligature
	var s := Node3D.new()
	s.position = pos
	s.rotation.y = rot
	n.add_child(s)
	var m := mat(burlap, 0.95)
	box(s, Vector3(0.56, 0.26, 0.4), Vector3.ZERO, m)
	for e in [-1.0, 1.0]:
		box(s, Vector3(0.06, 0.2, 0.34), Vector3(e * 0.3, 0, 0), m)
	box(s, Vector3(0.1, 0.265, 0.405), Vector3(0.1, 0, 0), mat(stripe, 0.9))
	box(s, Vector3(0.04, 0.12, 0.12), Vector3(0.35, 0.02, 0), mat(burlap.darkened(0.3), 0.95))


static func pallet(n: Node, pos: Vector3, w := 1.2, d := 0.9) -> void:
	var wood := mat(Color(0.5, 0.36, 0.2), 0.85)
	box(n, Vector3(w, 0.03, d), pos + Vector3(0, 0.13, 0), wood)
	for z in [-d * 0.42, 0.0, d * 0.42]:
		box(n, Vector3(w, 0.08, 0.1), pos + Vector3(0, 0.07, z), wood)


static func etagere(n: Node3D) -> void:
	var wood := mat(Color(0.35, 0.24, 0.12))
	for x in [-0.9, 0.9]:
		box(n, Vector3(0.06, 2.0, 0.6), Vector3(x, 1.0, 0), wood)
	for y in [0.1, 0.75, 1.4, 1.95]:
		box(n, Vector3(1.86, 0.05, 0.6), Vector3(0, y, 0), wood)


static func palette(n: Node3D) -> void:
	# rayonnage lourd à palettes : deux niveaux de caisses filmées
	var steel := metal(Color(0.2, 0.35, 0.6), 0.5)
	var wood := mat(Color(0.55, 0.42, 0.25))
	for x in [-0.95, 0.95]:
		for z in [-0.85, 0.85]:
			box(n, Vector3(0.08, 2.6, 0.08), Vector3(x, 1.3, z), steel)
	for y in [0.15, 1.35]:
		box(n, Vector3(2.0, 0.08, 1.8), Vector3(0, y, 0), metal(Color(0.85, 0.45, 0.1), 0.5))
		box(n, Vector3(1.6, 0.12, 1.5), Vector3(0, y + 0.1, 0), wood)
		for i in 4:
			box(n, Vector3(0.7, 0.45, 0.65), Vector3(-0.38 + (i % 2) * 0.76, y + 0.4, -0.35 + int(i / 2) * 0.72), mat(Color(0.6, 0.45, 0.28)))


# ================================================================== BÂTIMENTS

static func lot_for_sale(n: Node3D) -> void:
	# terrain vague avec palissade et panneau « À vendre »
	box(n, Vector3(10, 0.05, 12), Vector3(0, 0.02, 0), mat(Color(0.22, 0.2, 0.15)))
	var wood := mat(Color(0.35, 0.26, 0.16))
	for i in 20:
		box(n, Vector3(0.45, 1.5, 0.06), Vector3(-4.75 + i * 0.5, 0.75, 5.9), wood)
	box(n, Vector3(0.12, 2.6, 0.12), Vector3(0, 1.3, 4.5), wood)
	box(n, Vector3(2.4, 0.9, 0.08), Vector3(0, 2.5, 4.55), mat(Color(0.5, 0.12, 0.08)))
	var l := Label3D.new()
	l.text = "À VENDRE\n400 $"
	l.font_size = 64
	l.pixel_size = 0.008
	l.position = Vector3(0, 2.5, 4.61)
	l.modulate = Color(0.95, 0.9, 0.8)
	n.add_child(l)
	for i in 4:
		box(n, Vector3(0.6, 0.5, 0.6), Vector3(-3 + i * 1.6, 0.25, -2 + (i % 2)), mat(Color(0.4, 0.3, 0.18)))


static func warehouse(n: Node3D, ext := false, sign_text := "") -> void:
	# entrepôt en coupe : murs bas côté rue et côtés, mur du fond haut, grande porte
	var brick := tmat(Color(0.52, 0.28, 0.21), "brique")
	var low := tmat(Color(0.42, 0.23, 0.17), "brique")
	box(n, Vector3(10, 0.1, 12), Vector3(0, 0.05, 0), tmat(Color(0.42, 0.41, 0.4), "dalle", 2.0, 0.95))
	if not ext:
		box(n, Vector3(10.4, 6, 0.4), Vector3(0, 3, -6.0), brick)
	else:
		# le mur du fond est percé : on passe dans l'agrandissement
		for x in [-4.8, 4.8]:
			box(n, Vector3(0.8, 6, 0.4), Vector3(x, 3, -6.0), brick)
		box(n, Vector3(10.4, 1.0, 0.4), Vector3(0, 5.5, -6.0), brick)
		box(n, Vector3(10, 0.1, 8), Vector3(0, 0.05, -10.0), tmat(Color(0.4, 0.39, 0.38), "dalle", 2.0, 0.95))
		box(n, Vector3(10.4, 6, 0.4), Vector3(0, 3, -14.0), brick)
		for x2 in [-5.0, 5.0]:
			box(n, Vector3(0.4, 0.8, 8), Vector3(x2, 0.4, -10.0), low)
		for lz in [-8.0, -12.0]:
			light(n, Vector3(0, 4.2, lz), 9.0, Color(1.0, 0.85, 0.6), 1.5)
			cyl(n, 0.3, 0.12, Vector3(0, 4.6, lz), emissive(Color(1, 0.85, 0.6), 2.0))
	box(n, Vector3(0.4, 0.8, 12), Vector3(-5.0, 0.4, 0), low)
	box(n, Vector3(0.4, 0.8, 12), Vector3(5.0, 0.4, 0), low)
	box(n, Vector3(3.0, 0.8, 0.4), Vector3(-3.5, 0.4, 6.0), low)
	box(n, Vector3(3.0, 0.8, 0.4), Vector3(3.5, 0.4, 6.0), low)
	for x in [-2.0, 2.0]:
		box(n, Vector3(0.3, 4.2, 0.3), Vector3(x, 2.1, 6.0), low)
	box(n, Vector3(4.3, 0.5, 0.35), Vector3(0, 4.2, 6.0), low)
	var sgn := Label3D.new()
	sgn.text = sign_text if sign_text != "" else "ENTREPÔT\nMORETTI & FILS"
	sgn.font_size = 72
	sgn.pixel_size = 0.008
	sgn.position = Vector3(0, 4.9, 6.2)
	sgn.modulate = Color(0.95, 0.85, 0.6)
	n.add_child(sgn)
	light(n, Vector3(-2, 4.5, -1), 9.0, Color(1, 0.85, 0.6), 1.4)
	light(n, Vector3(2.5, 4.5, -2), 9.0, Color(1, 0.85, 0.6), 1.4)


static func police_car(parent: Node3D, p: Vector3, rot_y: float) -> Node3D:
	# berline noire de la police de Chicago : portières blanches, gyrophare rouge sur le toit
	var car := glb_car("police_car", parent, p, rot_y, Color(0.04, 0.04, 0.05))
	var lowpoly := car != null
	if not lowpoly:
		car = sedan(parent, p, Color(0.04, 0.04, 0.05), rot_y)
	var white := mat(Color(0.92, 0.92, 0.88), 0.4)
	for z in [-0.675, 0.675]:
		if not lowpoly:
			box(car, Vector3(1.55, 0.42, 0.03), Vector3(-0.4, 1.0, z), white)
		var t := Label3D.new()
		t.text = "POLICE"
		t.font_size = 44
		t.pixel_size = 0.006
		t.modulate = Color(0.05, 0.05, 0.1)
		# modèle 3D (Ford A Fordor) : flanc à 0,71 m, portières blanches entre y 0,62 et 1,2
		t.position = Vector3(-0.3, 0.92, 0.74 if z > 0.0 else -0.74) if lowpoly else Vector3(-0.4, 1.0, z + (0.03 if z > 0.0 else -0.03))
		t.rotation.y = 0.0 if z > 0.0 else PI
		car.add_child(t)
	var siren := box(car, Vector3(0.22, 0.16, 0.22), Vector3(-0.3, 1.9 if lowpoly else 2.08, 0), emissive(Color(1, 0.1, 0.05), 0.0))
	car.set_meta("siren", siren)
	var siren_light := light(car, Vector3(-0.3, 2.4, 0), 6.0, Color(1, 0.15, 0.1), 0.0)
	car.set_meta("siren_light", siren_light)
	return car


static func _taxi_roof(car: Node3D, ad: bool, roof: float, lamp_ad_x := 0.35) -> void:
	# le lumineux « TAXI » et, si la pub est achetée, le panneau « BAR CHEZ JOE » posés sur le pavillon
	# (lamp_ad_x : place du lumineux devant le panneau, là où le pavillon est encore à la hauteur roof)
	var chrome := metal(Color(0.86, 0.86, 0.83))
	var lamp_x := lamp_ad_x if ad else -0.3
	box(car, Vector3(0.28, 0.2, 0.62), Vector3(lamp_x, roof + 0.1, 0), emissive(Color(1.0, 0.88, 0.45), 1.5))
	for side2 in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = "TAXI"
		l.font_size = 30
		l.pixel_size = 0.004
		l.outline_size = 0
		l.modulate = Color(0.12, 0.08, 0.02)
		l.position = Vector3(lamp_x, roof + 0.1, 0.32 * side2)
		l.rotation.y = 0.0 if side2 > 0.0 else PI
		car.add_child(l)
	if not ad:
		return
	for sx in [-0.95, 0.0]:
		box(car, Vector3(0.04, 0.2, 0.04), Vector3(sx - 0.05, roof + 0.09, 0), chrome)   # pieds posés sur le toit, jusque sous le panneau
	box(car, Vector3(1.25, 0.36, 0.08), Vector3(-0.5, roof + 0.36, 0), mat(Color(0.14, 0.05, 0.04), 0.5))
	box(car, Vector3(1.3, 0.04, 0.1), Vector3(-0.5, roof + 0.56, 0), emissive(Color(1.0, 0.78, 0.3), 1.8))
	box(car, Vector3(1.3, 0.04, 0.1), Vector3(-0.5, roof + 0.16, 0), emissive(Color(1.0, 0.78, 0.3), 1.8))
	for side3 in [-1.0, 1.0]:
		var a := Label3D.new()
		a.text = "BAR CHEZ JOE"
		a.font_size = 36
		a.pixel_size = 0.0042
		a.outline_size = 0
		a.modulate = Color(1.0, 0.86, 0.45)
		a.position = Vector3(-0.5, roof + 0.36, 0.045 * side3)
		a.rotation.y = 0.0 if side3 > 0.0 else PI
		car.add_child(a)


# ================================================================== ARRIÈRE-COUR ET MAISON CLOSE
# repère local : x de -6 à 6, z de -4.5 (côté ruelle) à +4.5 (côté bar)

static func annex_lot(n: Node3D, price: float) -> void:
	box(n, Vector3(12, 0.05, 9), Vector3(0, 0.02, 0), tmat(Color(0.32, 0.28, 0.2), "terre", 3.0))
	var wood := mat(Color(0.33, 0.25, 0.16))
	for i in 24:
		if i == 11 or i == 12:
			continue
		box(n, Vector3(0.45, 1.5, 0.06), Vector3(-5.75 + i * 0.5, 0.75, -4.4), wood)
	box(n, Vector3(0.12, 2.6, 0.12), Vector3(0, 1.3, -3.8), wood)
	box(n, Vector3(2.8, 1.0, 0.08), Vector3(0, 2.5, -3.8), mat(Color(0.5, 0.12, 0.08)))
	var l := label(n, "À VENDRE\nARRIÈRE-COUR · %d $" % int(price), Vector3(0, 3.4, -3.8), 56, Color(0.95, 0.9, 0.8))
	l.pixel_size = 0.008
	for i in 5:
		box(n, Vector3(0.6, 0.5, 0.6), Vector3(-4 + i * 1.9, 0.25, 1.0 + (i % 2) * 1.3), mat(Color(0.4, 0.3, 0.18)))
	for i in 7:
		var s := sphere(n, 0.25, Vector3(randf_range(-5, 5), 0.1, randf_range(-3.5, 4)), mat(Color(0.25, 0.35, 0.15)))
		s.scale = Vector3(1, 0.5, 1)


static func courtyard(n: Node3D) -> void:
	# cour pavée, murets, porte de service percée dans le mur du fond du bar
	box(n, Vector3(12, 0.06, 9), Vector3(0, 0.03, 0), tmat(Color(0.4, 0.39, 0.37), "pave", 1.0, 0.95))
	# un simple grillage de chaque côté de la cour (plus de muret de briques qui cachait le Salon Rouge)
	var post := metal(Color(0.3, 0.31, 0.33), 0.5)
	var mesh := StandardMaterial3D.new()
	mesh.albedo_color = Color(0.55, 0.57, 0.6, 0.28)
	mesh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.metallic = 0.5
	mesh.roughness = 0.4
	mesh.cull_mode = BaseMaterial3D.CULL_DISABLED
	for x in [-6.0, 6.0]:
		# côté gauche : un portillon ouvert (z 1,9 à 3,5) par où passent les artistes venus de la ruelle
		var segs: Array = [[-4.5, 1.9], [3.5, 4.5]] if x < 0.0 else [[-4.5, 4.5]]
		for sg in segs:
			var z0: float = sg[0]
			var z1: float = sg[1]
			var zc := (z0 + z1) / 2.0
			box(n, Vector3(0.03, 1.5, z1 - z0), Vector3(x, 0.8, zc), mesh)
			box(n, Vector3(0.05, 0.05, z1 - z0), Vector3(x, 1.55, zc), post)
			box(n, Vector3(0.05, 0.05, z1 - z0), Vector3(x, 0.1, zc), post)
		for i in 7:
			box(n, Vector3(0.07, 1.6, 0.07), Vector3(x, 0.8, -4.5 + i * 1.5), post)
	var door := mat(Color(0.22, 0.12, 0.06), 0.6)
	box(n, Vector3(1.0, 2.2, 0.06), Vector3(2.8, 1.1, 5.67), door)
	box(n, Vector3(1.0, 2.2, 0.06), Vector3(2.8, 1.1, 5.33), door)
	box(n, Vector3(0.3, 0.2, 0.2), Vector3(2.8, 2.5, 5.2), emissive(Color(1, 0.8, 0.5), 1.5))
	light(n, Vector3(2.8, 2.6, 4.6), 5.0, Color(1, 0.8, 0.5), 0.9)
	var barrel := mat(Color(0.35, 0.22, 0.1), 0.7)
	for p in [Vector3(-4.6, 0.45, 3.6), Vector3(-3.8, 0.45, 3.9), Vector3(-4.2, 0.45, 2.9)]:
		cyl(n, 0.32, 0.9, p, barrel)
	for i in 3:
		box(n, Vector3(0.6, 0.45, 0.5), Vector3(4.6, 0.23 + i * 0.46, 2.8), mat(Color(0.45, 0.33, 0.2)))


static func annex_shell(n: Node3D) -> void:
	# petit bâtiment vide côté ruelle, en attente d'aménagement
	var brick := tmat(Color(0.46, 0.33, 0.27), "brique")
	box(n, Vector3(11.6, 3.6, 5), Vector3(0, 1.8, -2), brick)
	box(n, Vector3(11.9, 0.3, 5.3), Vector3(0, 3.7, -2), tmat(Color(0.4, 0.3, 0.26), "pierre", 2.0))
	var plank := mat(Color(0.4, 0.3, 0.18))
	for zf in [-4.53, 0.53]:
		box(n, Vector3(1.2, 2.2, 0.06), Vector3(0, 1.1, zf), mat(Color(0.18, 0.1, 0.05)))
		for wx in [-3.8, -2.0, 2.0, 3.8]:
			box(n, Vector3(1.0, 1.0, 0.06), Vector3(wx, 1.9, zf), mat(Color(0.1, 0.1, 0.12)))
			box(n, Vector3(1.2, 0.15, 0.08), Vector3(wx, 1.9, zf + (0.03 if zf > 0.0 else -0.03)), plank)
	label(n, "LOCAL À AMÉNAGER\nclique ici : Salon Rouge (1 500 $)", Vector3(0, 4.4, -2), 40, Color(0.9, 0.8, 0.55))


static func salon(n: Node3D, aile := false, up: Array = []) -> Label3D:
	# « Le Salon Rouge » vu en coupe, comme une maison de poupée : le côté cour est ouvert.
	# Rez-de-chaussée : réception, escalier, bar et banquettes. 1er étage : galerie et trois chambres.
	# 2e étage (la nouvelle aile) : quatre suites, desservies par un second escalier.
	var brick := tmat(Color(0.58, 0.2, 0.18), "brique")
	var wallp := tmat(Color(0.78, 0.55, 0.42), "papier", 1.2)
	var wainscot := tmat(Color(0.36, 0.17, 0.09), "planche", 0.8, 0.4)
	var floor_m := tmat(Color(0.45, 0.24, 0.12), "planche", 1.6, 0.5)
	var wood := mat(Color(0.38, 0.18, 0.08), 0.45)
	var carpet := mat(Color(0.55, 0.08, 0.1), 0.9)
	var velvet := mat(Color(0.6, 0.07, 0.1), 0.8)
	var sheet := mat(Color(0.93, 0.9, 0.84), 0.8)
	var green := mat(Color(0.3, 0.42, 0.33), 0.85)
	var brass := metal(Color(0.85, 0.68, 0.3), 0.25)
	var lamp := emissive(Color(1.0, 0.8, 0.5), 1.8)
	var glow := emissive(Color(1.0, 0.55, 0.35), 1.1)
	var curtain := mat(Color(0.55, 0.05, 0.12))
	var floors := 3 if aile else 2
	var top := 3.3 * floors
	# ---- l'enveloppe : mur du fond (ruelle), murs de côté, sol
	box(n, Vector3(11.6, top, 0.3), Vector3(0, top / 2.0, -4.35), brick)
	for sx in [-5.65, 5.65]:
		box(n, Vector3(0.3, top, 4.9), Vector3(sx, top / 2.0, -2.05), brick)
		box(n, Vector3(0.4, top + 0.3, 0.4), Vector3(sx, (top + 0.3) / 2.0, 0.35), tmat(Color(0.82, 0.68, 0.55), "pierre", 1.5))
	box(n, Vector3(11.0, 0.1, 4.6), Vector3(0, 0.05, -2.05), floor_m)
	box(n, Vector3(11.9, 0.3, 0.5), Vector3(0, top + 0.15, -4.35), mat(Color(0.25, 0.09, 0.09)))
	for sx2 in [-5.65, 5.65]:
		box(n, Vector3(0.5, 0.3, 5.2), Vector3(sx2, top + 0.15, -2.05), mat(Color(0.25, 0.09, 0.09)))
	# papier peint, lambris et appliques à chaque niveau
	for f in floors:
		var y0 := f * 3.3
		box(n, Vector3(11.0, 3.1, 0.04), Vector3(0, y0 + 1.65, -4.18), wallp)
		box(n, Vector3(11.0, 0.9, 0.05), Vector3(0, y0 + 0.55, -4.16), wainscot)
		for sx3 in [-5.48, 5.48]:
			box(n, Vector3(0.04, 3.1, 4.5), Vector3(sx3, y0 + 1.65, -2.05), wallp)
			box(n, Vector3(0.05, 0.9, 4.5), Vector3(sx3 * 0.995, y0 + 0.55, -2.05), wainscot)
		light(n, Vector3(1.5, y0 + 2.7, -1.5), 7.0, Color(1.0, 0.65, 0.45), 1.3)
	# ---- façade côté ruelle (fenêtres, porte, marquise, lanternes, balcon)
	for f2 in floors:
		for c in 5:
			var wx := -4.6 + c * 2.3
			if f2 == 0 and absf(wx) < 1.0:
				continue
			var wy := 1.8 + f2 * 3.3
			box(n, Vector3(1.0, 1.3, 0.06), Vector3(wx, wy, -4.53), glow)
			box(n, Vector3(0.3, 1.4, 0.07), Vector3(wx - 0.4, wy, -4.56), curtain)
			box(n, Vector3(0.3, 1.4, 0.07), Vector3(wx + 0.4, wy, -4.56), curtain)
			if f2 > 0:
				# vues de l'intérieur : fenêtre éclairée et rideaux rouges
				box(n, Vector3(0.9, 1.2, 0.04), Vector3(wx, wy, -4.13), glow)
				box(n, Vector3(0.28, 1.4, 0.05), Vector3(wx - 0.55, wy, -4.11), curtain)
				box(n, Vector3(0.28, 1.4, 0.05), Vector3(wx + 0.55, wy, -4.11), curtain)
	box(n, Vector3(1.3, 2.3, 0.08), Vector3(0, 1.15, -4.56), mat(Color(0.3, 0.04, 0.06), 0.4))
	box(n, Vector3(1.2, 2.2, 0.06), Vector3(0, 1.1, -4.15), mat(Color(0.3, 0.04, 0.06), 0.4))
	box(n, Vector3(2.4, 0.1, 1.1), Vector3(0, 2.6, -5.0), mat(Color(0.45, 0.04, 0.08)))
	for lx in [-1.0, 1.0]:
		cyl(n, 0.02, 0.4, Vector3(lx, 2.35, -5.3), metal(Color(0.2, 0.2, 0.2)))
		sphere(n, 0.17, Vector3(lx, 2.05, -5.3), emissive(Color(1, 0.1, 0.1), 3.0))
	light(n, Vector3(0, 2.4, -5.6), 7.0, Color(1, 0.2, 0.25), 1.6)
	box(n, Vector3(4.4, 0.12, 0.9), Vector3(0, 3.5, -4.95), mat(Color(0.15, 0.15, 0.15)))
	for i in 12:
		box(n, Vector3(0.04, 0.6, 0.04), Vector3(-2.1 + i * 0.38, 3.85, -5.35), metal(Color(0.15, 0.15, 0.15)))
	box(n, Vector3(4.4, 0.05, 0.05), Vector3(0, 4.15, -5.35), metal(Color(0.15, 0.15, 0.15)))
	# ---- côté cour : soubassement bas et porte de service (on voit dedans)
	box(n, Vector3(4.2, 0.7, 0.3), Vector3(-3.4, 0.35, 0.35), brick)
	box(n, Vector3(2.6, 0.7, 0.3), Vector3(4.15, 0.35, 0.35), brick)
	for dx in [1.45, 2.55]:
		box(n, Vector3(0.12, 2.4, 0.3), Vector3(dx, 1.2, 0.35), wood)
	box(n, Vector3(1.2, 0.15, 0.3), Vector3(2.0, 2.45, 0.35), wood)
	sphere(n, 0.14, Vector3(2.0, 2.75, 0.6), emissive(Color(1, 0.1, 0.1), 2.5))
	light(n, Vector3(0, 4.5, 2.0), 8.0, Color(1, 0.3, 0.4), 0.8)
	# ================= REZ-DE-CHAUSSÉE
	box(n, Vector3(3.0, 0.02, 1.6), Vector3(-1.6, 0.11, -1.1), carpet)
	# réception : comptoir, lampe verte, sonnette, registre, casier à clés
	box(n, Vector3(1.8, 1.0, 0.6), Vector3(-4.4, 0.5, -1.5), wood)
	box(n, Vector3(1.9, 0.06, 0.7), Vector3(-4.4, 1.03, -1.5), mat(Color(0.2, 0.09, 0.04), 0.3))
	cyl(n, 0.03, 0.3, Vector3(-4.9, 1.2, -1.55), brass)
	box(n, Vector3(0.3, 0.1, 0.2), Vector3(-4.9, 1.38, -1.55), emissive(Color(0.4, 0.9, 0.4), 1.2))
	sphere(n, 0.07, Vector3(-3.8, 1.1, -1.4), brass, true)
	box(n, Vector3(0.5, 0.04, 0.35), Vector3(-4.3, 1.08, -1.45), sheet)
	box(n, Vector3(1.4, 1.2, 0.3), Vector3(-4.6, 1.9, -3.95), wood)
	for ky in 3:
		for kx in 4:
			box(n, Vector3(0.22, 0.22, 0.05), Vector3(-5.1 + kx * 0.33, 1.5 + ky * 0.35, -3.78), mat(Color(0.15, 0.07, 0.03)))
			box(n, Vector3(0.05, 0.12, 0.02), Vector3(-5.1 + kx * 0.33, 1.48 + ky * 0.35, -3.75), brass)
	cyl(n, 0.22, 0.45, Vector3(-5.0, 0.22, -0.3), mat(Color(0.8, 0.72, 0.6)))
	sphere(n, 0.42, Vector3(-5.0, 0.75, -0.3), mat(Color(0.18, 0.4, 0.18), 0.9))
	# escalier vers le 1er étage, contre le mur du fond, rampe en bois et tapis rouge
	var steps := 11
	for s in steps:
		var sx4 := -1.4 - s * 0.3
		var sy := 0.15 + s * 0.3
		box(n, Vector3(0.32, 0.3, 0.95), Vector3(sx4, sy, -3.68), wood)
		box(n, Vector3(0.3, 0.02, 0.6), Vector3(sx4, sy + 0.16, -3.68), carpet)
		cyl(n, 0.025, 0.9, Vector3(sx4, sy + 0.6, -3.24), wood)
	var rail := box(n, Vector3(4.3, 0.08, 0.08), Vector3(-2.9, 1.95, -3.24), wood)
	rail.rotation.z = -atan2(0.3, 0.3)
	box(n, Vector3(0.12, 1.2, 0.12), Vector3(-1.3, 0.6, -3.24), wood)
	# bar : comptoir, étagères de bouteilles, tabourets, seau à champagne
	box(n, Vector3(3.4, 1.05, 0.6), Vector3(2.6, 0.52, -2.9), wood)
	box(n, Vector3(3.5, 0.06, 0.7), Vector3(2.6, 1.08, -2.9), mat(Color(0.2, 0.09, 0.04), 0.3))
	for sh in 2:
		box(n, Vector3(3.0, 0.05, 0.25), Vector3(2.6, 1.6 + sh * 0.55, -4.05), wood)
		for b in 8:
			cyl(n, 0.05, 0.28, Vector3(1.3 + b * 0.37, 1.78 + sh * 0.55, -4.05), emissive([Color(0.6, 0.3, 0.1), Color(0.25, 0.5, 0.25), Color(0.85, 0.8, 0.6)][b % 3], 0.45))
	for st in 4:
		cyl(n, 0.2, 0.08, Vector3(1.3 + st * 0.85, 0.72, -2.25), velvet)
		cyl(n, 0.04, 0.7, Vector3(1.3 + st * 0.85, 0.36, -2.25), brass)
	if up.has("champagne"):
		cyl(n, 0.14, 0.25, Vector3(3.9, 1.22, -2.9), metal(Color(0.8, 0.8, 0.82), 0.2))
		cyl(n, 0.04, 0.35, Vector3(3.95, 1.4, -2.9), mat(Color(0.15, 0.3, 0.12), 0.2))
	# banquettes et tables aux bougies, devant la cour
	for bx in [-0.4, 4.4]:
		box(n, Vector3(1.6, 0.45, 0.6), Vector3(bx, 0.3, -1.3), velvet)
		box(n, Vector3(1.6, 0.6, 0.18), Vector3(bx, 0.7, -1.6), velvet)
		box(n, Vector3(1.6, 0.45, 0.6), Vector3(bx, 0.3, 0.0), velvet)
		box(n, Vector3(1.6, 0.6, 0.18), Vector3(bx, 0.7, 0.3), velvet)
		box(n, Vector3(1.1, 0.06, 0.6), Vector3(bx, 0.75, -0.65), wood)
		cyl(n, 0.05, 0.72, Vector3(bx, 0.36, -0.65), wood)
		box(n, Vector3(0.1, 0.12, 0.1), Vector3(bx, 0.84, -0.65), emissive(Color(1.0, 0.85, 0.5), 2.0))
	if up.has("musique"):
		box(n, Vector3(1.3, 1.2, 0.5), Vector3(-2.4, 0.6, -0.2), mat(Color(0.05, 0.04, 0.03), 0.2))
		box(n, Vector3(1.2, 0.05, 0.25), Vector3(-2.4, 0.78, 0.15), mat(Color(0.95, 0.95, 0.9), 0.3))
	# ================= 1er ÉTAGE (et 2e avec l'aile)
	for f3 in range(1, floors):
		var y := f3 * 3.3
		# plancher (ouvert au-dessus de l'escalier), poutre de rive avec bande rouge, balustrade
		if f3 == 1:
			box(n, Vector3(11.0, 0.2, 3.5), Vector3(0, y - 0.1, -1.4), floor_m)
			box(n, Vector3(6.5, 0.2, 1.1), Vector3(2.25, y - 0.1, -3.7), floor_m)
			box(n, Vector3(0.9, 0.2, 1.1), Vector3(-5.05, y - 0.1, -3.7), floor_m)
		else:
			# trémie du second escalier le long du mur de gauche
			box(n, Vector3(10.0, 0.2, 4.6), Vector3(0.5, y - 0.1, -1.95), floor_m)
		box(n, Vector3(11.0, 0.32, 0.12), Vector3(0, y - 0.25, 0.32), wood)
		box(n, Vector3(11.0, 0.1, 0.13), Vector3(0, y - 0.25, 0.33), carpet)
		box(n, Vector3(11.0, 0.07, 0.1), Vector3(0, y + 0.95, 0.3), wood)
		for bi in 28:
			box(n, Vector3(0.052, 0.9, 0.05), Vector3(-5.3 + bi * 0.39, y + 0.45, 0.3), brass)
		# galerie : tapis rouge et appliques
		box(n, Vector3(10.6, 0.02, 0.9), Vector3(0, y + 0.01, -0.3), carpet)
		# chambres : cloisons basses côté galerie (on voit les lits), portes
		var x_start := -1.0 if f3 == 1 else -4.2
		var nrooms := 3 if f3 == 1 else 4
		var rw := (5.5 - x_start) / nrooms
		box(n, Vector3(5.5 - x_start, 1.1, 0.1), Vector3((5.5 + x_start) / 2.0, y + 0.55, -0.85), wallp)
		box(n, Vector3(5.5 - x_start, 0.06, 0.14), Vector3((5.5 + x_start) / 2.0, y + 1.12, -0.85), wood)
		for r in nrooms:
			var rx := x_start + rw * (r + 0.5)
			box(n, Vector3(0.1, 3.1, 3.3), Vector3(x_start + rw * r, y + 1.55, -2.55), wallp)
			# lit (à baldaquin dans les suites)
			box(n, Vector3(1.3, 0.35, 1.9), Vector3(rx - 0.2, 0.25 + y, -3.1), wood)
			box(n, Vector3(1.25, 0.2, 1.85), Vector3(rx - 0.2, 0.52 + y, -3.1), sheet)
			box(n, Vector3(1.27, 0.08, 1.2), Vector3(rx - 0.2, 0.64 + y, -2.75), green if (r + f3) % 2 == 0 else velvet)
			box(n, Vector3(0.9, 0.12, 0.3), Vector3(rx - 0.2, 0.68 + y, -3.85), sheet)
			box(n, Vector3(1.3, 0.8, 0.1), Vector3(rx - 0.2, 0.75 + y, -4.08), wood)
			if f3 == 2 or up.has("suites"):
				for cx in [-0.85, 0.45]:
					cyl(n, 0.04, 1.9, Vector3(rx - 0.2 + cx, y + 0.95, -2.2), wood)
				box(n, Vector3(1.4, 0.06, 1.95), Vector3(rx - 0.2, y + 1.9, -3.1), velvet)
			# table de nuit et lampe
			box(n, Vector3(0.35, 0.45, 0.35), Vector3(rx + 0.7, 0.22 + y, -3.8), wood)
			cyl(n, 0.12, 0.2, Vector3(rx + 0.7, 0.6 + y, -3.8), lamp, 0.07)
			# porte de la chambre et applique dans la galerie
			box(n, Vector3(0.6, 2.0, 0.06), Vector3(rx + 0.6, y + 1.0, -0.84), mat(Color(0.35, 0.08, 0.06), 0.5))
			box(n, Vector3(0.12, 0.18, 0.08), Vector3(rx, y + 1.9, -0.82), lamp)
			# tableau
			box(n, Vector3(0.6, 0.45, 0.04), Vector3(rx - 0.2, y + 2.1, -4.14), brass)
		# palier gauche : fauteuil, plante, rambarde autour de la trémie de l'escalier
		if f3 == 1:
			box(n, Vector3(0.7, 0.45, 0.6), Vector3(-2.2, y + 0.25, -1.6), velvet)
			cyl(n, 0.18, 0.4, Vector3(-1.4, y + 0.2, -0.4), mat(Color(0.8, 0.72, 0.6)))
			sphere(n, 0.35, Vector3(-1.4, y + 0.65, -0.4), mat(Color(0.18, 0.4, 0.18), 0.9))
			box(n, Vector3(3.3, 0.07, 0.07), Vector3(-2.95, y + 0.95, -3.1), wood)
			for bj in 8:
				box(n, Vector3(0.05, 0.9, 0.05), Vector3(-4.4 + bj * 0.42, y + 0.45, -3.1), wood)
	# second escalier (aile) : du palier du 1er étage vers le 2e, le long du mur de gauche
	if aile:
		for s2 in steps:
			var sz := -3.6 + s2 * 0.33
			var sy2 := 3.3 + 0.15 + s2 * 0.3
			box(n, Vector3(0.9, 0.3, 0.35), Vector3(-5.0, sy2, sz), wood)
			box(n, Vector3(0.6, 0.02, 0.33), Vector3(-5.0, sy2 + 0.16, sz), carpet)
			cyl(n, 0.025, 0.9, Vector3(-4.52, sy2 + 0.6, sz), wood)
	# ---- enseigne néon sur le toit, sur deux poteaux
	for px in [-2.4, 2.4]:
		cyl(n, 0.05, 1.0, Vector3(px, top + 0.5, -4.2), metal(Color(0.2, 0.2, 0.2)))
	box(n, Vector3(5.6, 1.2, 0.12), Vector3(0, top + 1.0, -4.2), mat(Color(0.05, 0.02, 0.03)))
	var sgn := Label3D.new()
	sgn.text = "LE SALON ROUGE"
	sgn.font_size = 110
	sgn.pixel_size = 0.006
	sgn.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sgn.position = Vector3(0, top + 1.0, -4.0)
	sgn.modulate = Color(2.4, 0.4, 0.8)
	sgn.no_depth_test = true
	sgn.render_priority = 10
	n.add_child(sgn)
	return sgn


static func cadillac(parent: Node3D, p: Vector3, rot_y: float, col := Color(0.02, 0.02, 0.025)) -> Node3D:
	var glb := glb_car("cadillac", parent, p, rot_y, col)
	if glb != null:
		return glb
	# grande berline noire type Cadillac V-16 (1930) : long capot, calandre haute, roues de secours sur les ailes
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var body := metal(col, 0.15)
	body.metallic = 0.6
	var black := mat(Color(0.03, 0.03, 0.03), 0.4)
	var chrome := metal(Color(0.9, 0.9, 0.86), 0.15)
	var glass := mat(Color(0.1, 0.14, 0.18), 0.05)
	var white := mat(Color(0.92, 0.92, 0.88), 0.6)
	var wheels: Array = []
	for wx in [1.75, -1.6]:
		for wz in [-0.8, 0.8]:
			wheel(car, Vector3(wx, 0.42, wz), 0.42, wheels)
			var ww := cyl(car, 0.33, 0.21, Vector3(wx, 0.42, wz), white)
			ww.rotation_degrees = Vector3(90, 0, 0)
	# caisse basse, long capot à persiennes chromées
	box(car, Vector3(3.6, 0.5, 1.46), Vector3(-0.2, 0.92, 0), body)
	box(car, Vector3(1.9, 0.56, 1.0), Vector3(1.85, 1.06, 0), body)
	for i in 10:
		box(car, Vector3(0.04, 0.32, 0.02), Vector3(1.3 + i * 0.12, 1.05, 0.51), chrome)
		box(car, Vector3(0.04, 0.32, 0.02), Vector3(1.3 + i * 0.12, 1.05, -0.51), chrome)
	box(car, Vector3(1.9, 0.03, 0.04), Vector3(1.85, 1.35, 0), chrome)
	# habitacle à trois vitres
	box(car, Vector3(2.3, 0.86, 1.4), Vector3(-0.55, 1.6, 0), body)
	box(car, Vector3(2.46, 0.08, 1.52), Vector3(-0.55, 2.06, 0), black)
	for gx in [-1.3, -0.55, 0.2]:
		box(car, Vector3(0.62, 0.5, 1.42), Vector3(gx, 1.66, 0), glass)
	box(car, Vector3(0.04, 0.52, 1.2), Vector3(0.71, 1.66, 0), glass)
	box(car, Vector3(2.32, 0.04, 1.43), Vector3(-0.55, 1.36, 0), chrome)
	# calandre haute, bouchon de radiateur en mascotte
	box(car, Vector3(0.12, 1.0, 0.86), Vector3(2.82, 1.12, 0), chrome)
	box(car, Vector3(0.05, 0.84, 0.7), Vector3(2.88, 1.12, 0), mat(Color(0.06, 0.06, 0.06), 0.4))
	for i in 9:
		box(car, Vector3(0.06, 0.82, 0.02), Vector3(2.9, 1.12, -0.32 + i * 0.08), chrome)
	var mascot := box(car, Vector3(0.22, 0.12, 0.05), Vector3(2.8, 1.7, 0), chrome)
	mascot.rotation.z = 0.4
	for z in [-0.62, 0.62]:
		var lamp := cyl(car, 0.19, 0.2, Vector3(2.95, 1.35, z), chrome)
		lamp.rotation_degrees = Vector3(0, 0, 90)
		var lg := cyl(car, 0.15, 0.02, Vector3(3.06, 1.35, z), emissive(Color(1, 0.92, 0.7), 1.2))
		lg.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.08, 0.06, 1.3), Vector3(2.98, 1.35, 0), chrome)
	box(car, Vector3(0.12, 0.12, 1.9), Vector3(3.15, 0.55, 0), chrome)
	# ailes longues, marchepieds, roues de secours encastrées dans les ailes avant
	for fz in [-0.8, 0.8]:
		fender(car, Vector3(1.75, 0.68, fz), 1.5, body)
		fender(car, Vector3(-1.6, 0.68, fz), 1.2, body)
		box(car, Vector3(1.8, 0.05, 0.28), Vector3(0.1, 0.52, fz * 1.15), black)
		var sp := cyl(car, 0.38, 0.15, Vector3(0.95, 0.9, fz * 1.08), black)
		sp.rotation_degrees = Vector3(90, 0, 0)
		var sph := cyl(car, 0.2, 0.17, Vector3(0.95, 0.9, fz * 1.08), body)
		sph.rotation_degrees = Vector3(90, 0, 0)
	# malle arrière et pare-chocs
	box(car, Vector3(0.55, 0.6, 1.2), Vector3(-2.15, 1.0, 0), body)
	box(car, Vector3(0.6, 0.05, 1.25), Vector3(-2.15, 1.32, 0), chrome)
	box(car, Vector3(0.1, 0.1, 1.8), Vector3(-2.55, 0.55, 0), chrome)
	for z4 in [-0.62, 0.62]:
		box(car, Vector3(0.05, 0.1, 0.08), Vector3(-2.44, 1.0, z4), emissive(Color(1, 0.15, 0.1), 1.5))
	car.set_meta("wheels", wheels)
	return car


static func poker_corner(n: Node3D) -> void:
	# tripot sous un auvent dans la cour : table de poker au tapis vert, tabourets, lampe basse
	var c := Vector3(-1.2, 0, 2.6)
	cyl(n, 0.85, 0.06, c + Vector3(0, 0.78, 0), mat(Color(0.08, 0.35, 0.15), 0.9))
	cyl(n, 0.9, 0.05, c + Vector3(0, 0.74, 0), mat(Color(0.3, 0.18, 0.08), 0.5))
	cyl(n, 0.1, 0.74, c + Vector3(0, 0.37, 0), mat(Color(0.2, 0.12, 0.06)))
	for i in 4:
		var a := i * PI / 2.0
		cyl(n, 0.2, 0.45, c + Vector3(sin(a) * 1.15, 0.22, cos(a) * 1.15), mat(Color(0.3, 0.2, 0.1)))
	for i2 in 6:
		box(n, Vector3(0.06, 0.01, 0.09), c + Vector3(randf_range(-0.4, 0.4), 0.82, randf_range(-0.4, 0.4)), mat(Color(0.95, 0.95, 0.9)))
		cyl(n, 0.04, 0.03 + i2 * 0.015, c + Vector3(-0.15 + i2 * 0.07, 0.82, 0.2), mat([Color(0.8, 0.1, 0.1), Color(0.1, 0.1, 0.8), Color(0.9, 0.9, 0.9)][i2 % 3]))
	var wood := mat(Color(0.3, 0.2, 0.1))
	for p in [Vector3(-1.4, 0, -1.4), Vector3(1.4, 0, -1.4), Vector3(-1.4, 0, 1.4), Vector3(1.4, 0, 1.4)]:
		cyl(n, 0.05, 2.6, c + p + Vector3(0, 1.3, 0), wood)
	var canopy := box(n, Vector3(3.2, 0.06, 3.2), c + Vector3(0, 2.6, 0), mat(Color(0.45, 0.12, 0.1), 0.95))
	canopy.rotation.z = 0.06
	cyl(n, 0.02, 0.6, c + Vector3(0, 2.25, 0), metal(Color(0.2, 0.2, 0.2)))
	cyl(n, 0.3, 0.18, c + Vector3(0, 1.9, 0), emissive(Color(0.9, 0.85, 0.4), 1.4), 0.12)
	light(n, c + Vector3(0, 1.8, 0), 4.0, Color(1, 0.85, 0.5), 1.4)
	var sg := label(n, "♠ ♥ TRIPOT ♣ ♦", c + Vector3(0, 3.0, 0), 34, Color(0.95, 0.85, 0.5))
	sg.pixel_size = 0.008


static func harley(parent: Node3D, p: Vector3, rot_y: float, col := Color(0.33, 0.35, 0.22)) -> Node3D:
	# Harley-Davidson WLA de l'armée : kaki, étoile blanche sur le réservoir, sacoches en cuir, phare rond
	var bike := Node3D.new()
	bike.position = p
	bike.rotation.y = rot_y
	parent.add_child(bike)
	var khaki := mat(col, 0.8)
	var black := mat(Color(0.04, 0.04, 0.04), 0.5)
	var chrome := metal(Color(0.8, 0.8, 0.78))
	var leather := mat(Color(0.3, 0.2, 0.1), 0.8)
	var wheels: Array = []
	for wx in [0.72, -0.72]:
		wheel(bike, Vector3(wx, 0.34, 0), 0.34, wheels)
		var fend := box(bike, Vector3(0.62, 0.05, 0.16), Vector3(wx, 0.72, 0), khaki)
		fend.rotation.z = -0.15 if wx > 0.0 else 0.15
	box(bike, Vector3(1.25, 0.07, 0.07), Vector3(0.0, 0.5, 0), black)
	box(bike, Vector3(0.42, 0.34, 0.26), Vector3(0.0, 0.5, 0), mat(Color(0.18, 0.18, 0.17), 0.5))
	for cz in [-0.08, 0.08]:
		var cy := cyl(bike, 0.07, 0.3, Vector3(0.02 + cz, 0.75, 0), chrome)
		cy.rotation.z = cz * 4.0
	box(bike, Vector3(0.5, 0.2, 0.26), Vector3(0.18, 0.9, 0), khaki)
	for side in [-1.0, 1.0]:
		var st := Label3D.new()
		st.text = "★"
		st.font_size = 64
		st.pixel_size = 0.0025
		st.outline_size = 0
		st.modulate = Color(0.95, 0.95, 0.92)
		st.position = Vector3(0.18, 0.9, 0.132 * side)
		st.rotation.y = 0.0 if side > 0.0 else PI
		bike.add_child(st)
	box(bike, Vector3(0.42, 0.08, 0.24), Vector3(-0.28, 0.86, 0), leather)
	var fork := box(bike, Vector3(0.06, 0.62, 0.16), Vector3(0.62, 0.66, 0), chrome)
	fork.rotation.z = 0.35
	box(bike, Vector3(0.05, 0.05, 0.72), Vector3(0.52, 1.06, 0), black)
	for hz in [-0.36, 0.36]:
		box(bike, Vector3(0.1, 0.05, 0.05), Vector3(0.48, 1.06, hz), black)
	var hl := cyl(bike, 0.09, 0.08, Vector3(0.7, 0.98, 0), chrome)
	hl.rotation.z = PI / 2.0
	var hg := cyl(bike, 0.07, 0.02, Vector3(0.745, 0.98, 0), emissive(Color(1.0, 0.92, 0.7), 1.2))
	hg.rotation.z = PI / 2.0
	for sz in [-0.2, 0.2]:
		box(bike, Vector3(0.36, 0.28, 0.12), Vector3(-0.6, 0.66, sz), leather)
	var ex := cyl(bike, 0.035, 0.9, Vector3(-0.3, 0.3, 0.16), chrome)
	ex.rotation.z = PI / 2.0
	box(bike, Vector3(0.05, 0.08, 0.1), Vector3(-1.0, 0.72, 0), emissive(Color(1, 0.12, 0.08), 1.2))
	bike.set_meta("wheels", wheels)
	return bike


static func jeep(parent: Node3D, p: Vector3, rot_y: float, col: Color) -> Node3D:
	var glb := glb_car("jeep", parent, p, rot_y, col)
	if glb != null:
		return glb
	# jeep de reconnaissance façon Willys : caisse plate et anguleuse, calandre à fentes verticales,
	# ailes plates, pare-brise droit, sièges en toile, roue de secours et jerrican à l'arrière
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var body := mat(col, 0.85)
	var dark := mat(col.darkened(0.45), 0.9)
	var black := mat(Color(0.04, 0.04, 0.04), 0.9)
	var canvas := mat(Color(0.42, 0.38, 0.26), 0.95)
	var metal_d := metal(Color(0.25, 0.25, 0.25), 0.5)
	var wheels: Array = []
	for wx in [1.0, -1.0]:
		for wz in [-0.74, 0.74]:
			wheel(car, Vector3(wx, 0.42, wz), 0.42, wheels)
			# pneu « tout-terrain » plus épais
			var tire := cyl(car, 0.43, 0.26, Vector3(wx, 0.42, wz * 1.02), black)
			tire.rotation_degrees = Vector3(90, 0, 0)
			var hub := cyl(car, 0.22, 0.28, Vector3(wx, 0.42, wz * 1.02), body)
			hub.rotation_degrees = Vector3(90, 0, 0)
	# châssis et caisse en baignoire, flancs bien droits
	box(car, Vector3(2.9, 0.12, 1.0), Vector3(0, 0.55, 0), black)
	box(car, Vector3(1.9, 0.5, 1.3), Vector3(-0.42, 0.88, 0), body)
	box(car, Vector3(1.9, 0.04, 1.32), Vector3(-0.42, 1.12, 0), dark)
	# capot plat et calandre à neuf fentes, phares encastrés
	box(car, Vector3(1.0, 0.36, 1.0), Vector3(0.95, 0.98, 0), body)
	box(car, Vector3(1.02, 0.03, 1.02), Vector3(0.95, 1.17, 0), dark)
	box(car, Vector3(0.06, 0.62, 1.04), Vector3(1.47, 0.93, 0), body)
	for k in 9:
		box(car, Vector3(0.02, 0.36, 0.045), Vector3(1.505, 0.92, -0.28 + k * 0.07), black)
	for hz in [-0.4, 0.4]:
		var hl := cyl(car, 0.085, 0.04, Vector3(1.505, 1.08, hz), emissive(Color(1, 0.92, 0.7), 0.8))
		hl.rotation_degrees = Vector3(0, 0, 90)
		var rim := cyl(car, 0.1, 0.03, Vector3(1.495, 1.08, hz), metal_d)
		rim.rotation_degrees = Vector3(0, 0, 90)
	# ailes avant plates, marchepieds et pare-chocs
	for fz in [-0.76, 0.76]:
		box(car, Vector3(0.95, 0.045, 0.32), Vector3(1.0, 0.88, fz), body)
		var slope := box(car, Vector3(0.3, 0.045, 0.32), Vector3(1.55, 0.8, fz), body)
		slope.rotation.z = -0.5
		box(car, Vector3(0.75, 0.04, 0.3), Vector3(-1.0, 0.9, fz), body)
		box(car, Vector3(0.35, 0.035, 0.18), Vector3(0.12, 0.62, fz * 1.02), black)
	box(car, Vector3(0.12, 0.13, 1.55), Vector3(1.58, 0.6, 0), metal_d)
	box(car, Vector3(0.1, 0.12, 1.4), Vector3(-1.4, 0.6, 0), metal_d)
	# pare-brise droit dans son cadre
	box(car, Vector3(0.05, 0.05, 1.28), Vector3(0.42, 1.18, 0), body)
	box(car, Vector3(0.05, 0.05, 1.28), Vector3(0.42, 1.68, 0), body)
	for wz2 in [-0.62, 0.0, 0.62]:
		box(car, Vector3(0.05, 0.5, 0.05), Vector3(0.42, 1.43, wz2), body)
	box(car, Vector3(0.02, 0.44, 1.18), Vector3(0.42, 1.43, 0), mat(Color(0.55, 0.65, 0.7, 0.35), 0.05))
	# volant, sièges en toile, capote repliée
	var sw := cyl(car, 0.15, 0.025, Vector3(0.18, 1.38, 0.3), black)
	sw.rotation_degrees = Vector3(0, 0, 60)
	for sz in [-0.3, 0.3]:
		box(car, Vector3(0.38, 0.1, 0.38), Vector3(-0.1, 1.12, sz), canvas)
		box(car, Vector3(0.08, 0.38, 0.38), Vector3(-0.3, 1.3, sz), canvas)
	box(car, Vector3(0.4, 0.1, 1.05), Vector3(-0.85, 1.12, 0), canvas)
	box(car, Vector3(0.28, 0.14, 1.25), Vector3(-1.25, 1.2, 0), canvas)
	# roue de secours, jerrican et étoile blanche
	var sp := cyl(car, 0.4, 0.2, Vector3(-1.5, 1.0, 0.28), black)
	sp.rotation_degrees = Vector3(0, 0, 90)
	var sph := cyl(car, 0.2, 0.22, Vector3(-1.5, 1.0, 0.28), body)
	sph.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.12, 0.42, 0.28), Vector3(-1.44, 0.98, -0.4), dark)
	for side in [-1.0, 1.0]:
		var star := label(car, "★", Vector3(-0.42, 0.88, 0.665 * side), 70, Color(0.95, 0.95, 0.9))
		star.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		star.no_depth_test = false
		star.outline_size = 0
		star.rotation.y = 0.0 if side > 0.0 else PI
	var hood_star := label(car, "★", Vector3(0.95, 1.19, 0), 80, Color(0.95, 0.95, 0.9))
	hood_star.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	hood_star.no_depth_test = false
	hood_star.outline_size = 0
	hood_star.rotation_degrees = Vector3(-90, 0, 0)
	car.set_meta("wheels", wheels)
	return car


static func ford_v8(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("ford_v8", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(1.25, 0.36, -0.72), 0.36, wheels)
	wheel(car, Vector3(1.25, 0.36, 0.72), 0.36, wheels)
	wheel(car, Vector3(-1.25, 0.36, -0.72), 0.36, wheels)
	wheel(car, Vector3(-1.25, 0.36, 0.72), 0.36, wheels)
	box(car, Vector3(2.7, 0.42, 1.3), Vector3(-0.1, 0.78, 0.0), B)
	box(car, Vector3(1.35, 0.46, 0.9), Vector3(1.25, 0.9, 0.0), B)
	box(car, Vector3(1.37, 0.03, 0.92), Vector3(1.25, 1.14, 0.0), CH)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(0.85, 0.92, 0.455), BL)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(0.85, 0.92, -0.455), BL)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(0.95, 0.92, 0.455), BL)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(0.95, 0.92, -0.455), BL)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(1.05, 0.92, 0.455), BL)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(1.05, 0.92, -0.455), BL)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(1.15, 0.92, 0.455), BL)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(1.15, 0.92, -0.455), BL)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(1.25, 0.92, 0.455), BL)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(1.25, 0.92, -0.455), BL)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(1.35, 0.92, 0.455), BL)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(1.35, 0.92, -0.455), BL)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(1.45, 0.92, 0.455), BL)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(1.45, 0.92, -0.455), BL)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(1.55, 0.92, 0.455), BL)
	box(car, Vector3(0.05, 0.24, 0.02), Vector3(1.55, 0.92, -0.455), BL)
	n = box(car, Vector3(0.1, 0.68, 0.78), Vector3(1.95, 0.95, 0.0), B)
	n.rotation.z = -0.18
	n = box(car, Vector3(0.04, 0.56, 0.66), Vector3(2.0, 0.95, 0.0), BL)
	n.rotation.z = -0.18
	n = box(car, Vector3(0.05, 0.54, 0.02), Vector3(2.02, 0.95, -0.27), CH)
	n.rotation.z = -0.18
	n = box(car, Vector3(0.05, 0.54, 0.02), Vector3(2.02, 0.95, -0.18), CH)
	n.rotation.z = -0.18
	n = box(car, Vector3(0.05, 0.54, 0.02), Vector3(2.02, 0.95, -0.09), CH)
	n.rotation.z = -0.18
	n = box(car, Vector3(0.05, 0.54, 0.02), Vector3(2.02, 0.95, 0.0), CH)
	n.rotation.z = -0.18
	n = box(car, Vector3(0.05, 0.54, 0.02), Vector3(2.02, 0.95, 0.09), CH)
	n.rotation.z = -0.18
	n = box(car, Vector3(0.05, 0.54, 0.02), Vector3(2.02, 0.95, 0.18), CH)
	n.rotation.z = -0.18
	n = box(car, Vector3(0.05, 0.54, 0.02), Vector3(2.02, 0.95, 0.27), CH)
	n.rotation.z = -0.18
	box(car, Vector3(1.35, 0.7, 1.22), Vector3(-0.25, 1.38, 0.0), B)
	box(car, Vector3(1.45, 0.07, 1.3), Vector3(-0.25, 1.76, 0.0), BL)
	n = box(car, Vector3(0.04, 0.44, 1.05), Vector3(0.42, 1.42, 0.0), GL)
	n.rotation.z = 0.12
	box(car, Vector3(0.7, 0.4, 1.24), Vector3(-0.3, 1.44, 0.0), GL)
	n = box(car, Vector3(0.9, 0.45, 1.15), Vector3(-1.25, 0.98, 0.0), B)
	n.rotation.z = 0.25
	box(car, Vector3(0.1, 0.1, 1.5), Vector3(2.18, 0.5, 0.0), CH)
	box(car, Vector3(0.1, 0.1, 1.45), Vector3(-1.72, 0.52, 0.0), CH)
	n = cyl(car, 0.13, 0.14, Vector3(2.02, 1.18, -0.5), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.1, 1.18, -0.5), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.13, 0.14, Vector3(2.02, 1.18, 0.5), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.1, 1.18, 0.5), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = sphere(car, 0.5, Vector3(1.25, 0.6, -0.72), B, true)
	n.scale = Vector3(1.15, 0.82, 0.55)
	n = sphere(car, 0.5, Vector3(-1.25, 0.6, -0.72), B, true)
	n.scale = Vector3(1.0, 0.82, 0.55)
	box(car, Vector3(1.4, 0.04, 0.22), Vector3(0.0, 0.46, -0.8424), BL)
	n = sphere(car, 0.5, Vector3(1.25, 0.6, 0.72), B, true)
	n.scale = Vector3(1.15, 0.82, 0.55)
	n = sphere(car, 0.5, Vector3(-1.25, 0.6, 0.72), B, true)
	n.scale = Vector3(1.0, 0.82, 0.55)
	box(car, Vector3(1.4, 0.04, 0.22), Vector3(0.0, 0.46, 0.8424), BL)
	box(car, Vector3(0.05, 0.08, 0.05), Vector3(-1.7, 0.95, 0.5), E2)
	box(car, Vector3(0.05, 0.08, 0.05), Vector3(-1.7, 0.95, -0.5), E2)
	car.set_meta("wheels", wheels)
	return car


static func packard(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("packard", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(1.95, 0.45, -0.84), 0.45, wheels)
	wheel(car, Vector3(1.95, 0.45, 0.84), 0.45, wheels)
	wheel(car, Vector3(-1.75, 0.45, -0.84), 0.45, wheels)
	wheel(car, Vector3(-1.75, 0.45, 0.84), 0.45, wheels)
	box(car, Vector3(4.2, 0.6, 1.6), Vector3(-0.15, 1.0, 0.0), B)
	box(car, Vector3(1.8, 0.6, 1.1), Vector3(2.0, 1.15, 0.0), B)
	box(car, Vector3(2.9, 1.0, 1.56), Vector3(-0.75, 1.8, 0.0), B)
	box(car, Vector3(3.0, 0.1, 1.66), Vector3(-0.75, 2.35, 0.0), BL)
	box(car, Vector3(0.45, 0.18, 1.58), Vector3(-1.85, 1.98, 0.0), GL)
	box(car, Vector3(0.45, 0.18, 1.58), Vector3(-1.05, 1.98, 0.0), GL)
	box(car, Vector3(0.45, 0.18, 1.58), Vector3(-0.25, 1.98, 0.0), GL)
	box(car, Vector3(0.45, 0.18, 1.58), Vector3(0.45, 1.98, 0.0), GL)
	box(car, Vector3(0.62, 0.5, 0.04), Vector3(-1.85, 1.55, 0.79), AR)
	n = sphere(car, 0.025, Vector3(-2.1, 1.35, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(-2.1, 1.75, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(-1.6, 1.35, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(-1.6, 1.75, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	box(car, Vector3(0.62, 0.5, 0.04), Vector3(-1.85, 1.55, -0.79), AR)
	n = sphere(car, 0.025, Vector3(-2.1, 1.35, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(-2.1, 1.75, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(-1.6, 1.35, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(-1.6, 1.75, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	box(car, Vector3(0.62, 0.5, 0.04), Vector3(-1.05, 1.55, 0.79), AR)
	n = sphere(car, 0.025, Vector3(-1.3, 1.35, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(-1.3, 1.75, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(-0.8, 1.35, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(-0.8, 1.75, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	box(car, Vector3(0.62, 0.5, 0.04), Vector3(-1.05, 1.55, -0.79), AR)
	n = sphere(car, 0.025, Vector3(-1.3, 1.35, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(-1.3, 1.75, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(-0.8, 1.35, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(-0.8, 1.75, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	box(car, Vector3(0.62, 0.5, 0.04), Vector3(-0.25, 1.55, 0.79), AR)
	n = sphere(car, 0.025, Vector3(-0.5, 1.35, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(-0.5, 1.75, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(0.0, 1.35, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(0.0, 1.75, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	box(car, Vector3(0.62, 0.5, 0.04), Vector3(-0.25, 1.55, -0.79), AR)
	n = sphere(car, 0.025, Vector3(-0.5, 1.35, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(-0.5, 1.75, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(0.0, 1.35, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(0.0, 1.75, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	box(car, Vector3(0.62, 0.5, 0.04), Vector3(0.45, 1.55, 0.79), AR)
	n = sphere(car, 0.025, Vector3(0.2, 1.35, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(0.2, 1.75, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(0.7, 1.35, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(0.7, 1.75, 0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	box(car, Vector3(0.62, 0.5, 0.04), Vector3(0.45, 1.55, -0.79), AR)
	n = sphere(car, 0.025, Vector3(0.2, 1.35, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(0.2, 1.75, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(0.7, 1.35, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = sphere(car, 0.025, Vector3(0.7, 1.75, -0.8137), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	box(car, Vector3(0.16, 1.1, 0.95), Vector3(2.92, 1.2, 0.0), CH)
	box(car, Vector3(0.05, 0.92, 0.8), Vector3(2.99, 1.18, 0.0), BL)
	n = sphere(car, 0.48, Vector3(2.92, 1.72, 0.0), CH, true)
	n.scale = Vector3(0.16, 0.35, 1.0)
	box(car, Vector3(0.03, 0.9, 0.03), Vector3(3.01, 1.18, -0.3), CH)
	box(car, Vector3(0.03, 0.9, 0.03), Vector3(3.01, 1.18, -0.18), CH)
	box(car, Vector3(0.03, 0.9, 0.03), Vector3(3.01, 1.18, -0.06), CH)
	box(car, Vector3(0.03, 0.9, 0.03), Vector3(3.01, 1.18, 0.06), CH)
	box(car, Vector3(0.03, 0.9, 0.03), Vector3(3.01, 1.18, 0.18), CH)
	box(car, Vector3(0.03, 0.9, 0.03), Vector3(3.01, 1.18, 0.3), CH)
	box(car, Vector3(0.22, 0.22, 2.1), Vector3(3.25, 0.6, 0.0), CH)
	box(car, Vector3(0.22, 0.22, 2.0), Vector3(-2.4, 0.6, 0.0), CH)
	box(car, Vector3(0.6, 0.75, 1.4), Vector3(-2.25, 1.05, 0.0), B)
	n = cyl(car, 0.2, 0.22, Vector3(3.05, 1.45, -0.65), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.16, 0.02, Vector3(3.17, 1.45, -0.65), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.1, 0.08), Vector3(-2.56, 1.05, -0.65), E2)
	n = cyl(car, 0.2, 0.22, Vector3(3.05, 1.45, 0.65), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.16, 0.02, Vector3(3.17, 1.45, 0.65), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.1, 0.08), Vector3(-2.56, 1.05, 0.65), E2)
	n = sphere(car, 0.55, Vector3(1.95, 0.75, -0.84), B, true)
	n.scale = Vector3(1.6, 0.95, 0.62)
	n = sphere(car, 0.55, Vector3(-1.75, 0.75, -0.84), B, true)
	n.scale = Vector3(1.35, 0.95, 0.62)
	box(car, Vector3(2.0, 0.06, 0.32), Vector3(0.1, 0.55, -0.9912), BL)
	n = cyl(car, 0.42, 0.18, Vector3(1.05, 1.0, -0.9072), BL)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.22, 0.2, Vector3(1.05, 1.0, -0.9072), AR)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = sphere(car, 0.55, Vector3(1.95, 0.75, 0.84), B, true)
	n.scale = Vector3(1.6, 0.95, 0.62)
	n = sphere(car, 0.55, Vector3(-1.75, 0.75, 0.84), B, true)
	n.scale = Vector3(1.35, 0.95, 0.62)
	box(car, Vector3(2.0, 0.06, 0.32), Vector3(0.1, 0.55, 0.9912), BL)
	n = cyl(car, 0.42, 0.18, Vector3(1.05, 1.0, 0.9072), BL)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.22, 0.2, Vector3(1.05, 1.0, 0.9072), AR)
	n.rotation_degrees = Vector3(90, 0, 0)
	car.set_meta("wheels", wheels)
	return car


static func duesenberg(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("duesenberg", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(2.05, 0.44, -0.82), 0.44, wheels)
	n = cyl(car, 0.34, 0.21, Vector3(2.05, 0.44, -0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(2.05, 0.44, 0.82), 0.44, wheels)
	n = cyl(car, 0.34, 0.21, Vector3(2.05, 0.44, 0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.75, 0.44, -0.82), 0.44, wheels)
	n = cyl(car, 0.34, 0.21, Vector3(-1.75, 0.44, -0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.75, 0.44, 0.82), 0.44, wheels)
	n = cyl(car, 0.34, 0.21, Vector3(-1.75, 0.44, 0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	box(car, Vector3(4.0, 0.45, 1.42), Vector3(-0.05, 0.88, 0.0), B)
	box(car, Vector3(4.02, 0.12, 1.44), Vector3(-0.05, 1.16, 0.0), B2)
	box(car, Vector3(2.3, 0.52, 1.0), Vector3(1.75, 1.0, 0.0), B)
	box(car, Vector3(2.32, 0.03, 1.02), Vector3(1.75, 1.27, 0.0), CH)
	box(car, Vector3(0.07, 0.07, 0.6), Vector3(1.2, 0.98, 0.55), CH)
	n = cyl(car, 0.035, 0.5, Vector3(1.2, 0.8, 0.62), CH)
	box(car, Vector3(0.07, 0.07, 0.6), Vector3(1.42, 0.98, 0.55), CH)
	n = cyl(car, 0.035, 0.5, Vector3(1.42, 0.8, 0.62), CH)
	box(car, Vector3(0.07, 0.07, 0.6), Vector3(1.64, 0.98, 0.55), CH)
	n = cyl(car, 0.035, 0.5, Vector3(1.64, 0.8, 0.62), CH)
	box(car, Vector3(0.07, 0.07, 0.6), Vector3(1.86, 0.98, 0.55), CH)
	n = cyl(car, 0.035, 0.5, Vector3(1.86, 0.8, 0.62), CH)
	box(car, Vector3(0.12, 1.0, 0.8), Vector3(2.95, 1.08, 0.0), CH)
	box(car, Vector3(0.05, 0.86, 0.66), Vector3(3.0, 1.08, 0.0), BL)
	box(car, Vector3(0.05, 0.84, 0.02), Vector3(3.03, 1.08, -0.28), CH)
	box(car, Vector3(0.05, 0.84, 0.02), Vector3(3.03, 1.08, -0.2), CH)
	box(car, Vector3(0.05, 0.84, 0.02), Vector3(3.03, 1.08, -0.12), CH)
	box(car, Vector3(0.05, 0.84, 0.02), Vector3(3.03, 1.08, -0.04), CH)
	box(car, Vector3(0.05, 0.84, 0.02), Vector3(3.03, 1.08, 0.04), CH)
	box(car, Vector3(0.05, 0.84, 0.02), Vector3(3.03, 1.08, 0.12), CH)
	box(car, Vector3(0.05, 0.84, 0.02), Vector3(3.03, 1.08, 0.2), CH)
	box(car, Vector3(0.05, 0.84, 0.02), Vector3(3.03, 1.08, 0.28), CH)
	n = box(car, Vector3(0.2, 0.08, 0.05), Vector3(2.92, 1.66, 0.0), CH)
	n.rotation.z = 0.35
	n = box(car, Vector3(0.04, 0.4, 1.2), Vector3(0.6, 1.42, 0.0), GL)
	n.rotation.z = 0.2
	box(car, Vector3(0.06, 0.06, 1.25), Vector3(0.62, 1.62, 0.0), CH)
	box(car, Vector3(1.3, 0.12, 1.3), Vector3(-0.4, 1.08, 0.0), LE)
	box(car, Vector3(0.12, 0.4, 1.2), Vector3(-0.15, 1.3, 0.0), LE)
	box(car, Vector3(0.12, 0.4, 1.2), Vector3(-0.95, 1.3, 0.0), LE)
	box(car, Vector3(0.5, 0.22, 1.3), Vector3(-1.45, 1.3, 0.0), B2)
	box(car, Vector3(0.55, 0.55, 1.1), Vector3(-2.2, 0.95, 0.0), B)
	box(car, Vector3(0.1, 0.1, 1.75), Vector3(3.2, 0.55, 0.0), CH)
	box(car, Vector3(0.1, 0.1, 1.7), Vector3(-2.55, 0.55, 0.0), CH)
	n = cyl(car, 0.21, 0.24, Vector3(3.05, 1.35, -0.62), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.17, 0.02, Vector3(3.18, 1.35, -0.62), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.1, 0.07), Vector3(-2.47, 0.98, -0.62), E2)
	n = cyl(car, 0.21, 0.24, Vector3(3.05, 1.35, 0.62), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.17, 0.02, Vector3(3.18, 1.35, 0.62), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.1, 0.07), Vector3(-2.47, 0.98, 0.62), E2)
	n = sphere(car, 0.55, Vector3(2.05, 0.72, -0.82), B2, true)
	n.scale = Vector3(1.75, 0.9, 0.6)
	n = sphere(car, 0.55, Vector3(-1.75, 0.72, -0.82), B2, true)
	n.scale = Vector3(1.35, 0.9, 0.6)
	box(car, Vector3(1.8, 0.05, 0.3), Vector3(0.15, 0.5, -0.9594), B2)
	n = cyl(car, 0.4, 0.17, Vector3(1.0, 0.95, -0.902), BL)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.3, 0.18, Vector3(1.0, 0.95, -0.902), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.12, 0.2, Vector3(1.0, 0.95, -0.902), CH)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = sphere(car, 0.55, Vector3(2.05, 0.72, 0.82), B2, true)
	n.scale = Vector3(1.75, 0.9, 0.6)
	n = sphere(car, 0.55, Vector3(-1.75, 0.72, 0.82), B2, true)
	n.scale = Vector3(1.35, 0.9, 0.6)
	box(car, Vector3(1.8, 0.05, 0.3), Vector3(0.15, 0.5, 0.9594), B2)
	n = cyl(car, 0.4, 0.17, Vector3(1.0, 0.95, 0.902), BL)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.3, 0.18, Vector3(1.0, 0.95, 0.902), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.12, 0.2, Vector3(1.0, 0.95, 0.902), CH)
	n.rotation_degrees = Vector3(90, 0, 0)
	car.set_meta("wheels", wheels)
	return car



static func ford41(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("ford41", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(1.45, 0.38, -0.78), 0.38, wheels)
	wheel(car, Vector3(1.45, 0.38, 0.78), 0.38, wheels)
	wheel(car, Vector3(-1.45, 0.38, -0.78), 0.38, wheels)
	wheel(car, Vector3(-1.45, 0.38, 0.78), 0.38, wheels)
	box(car, Vector3(3.9, 0.5, 1.58), Vector3(-0.05, 0.78, 0.0), B)
	box(car, Vector3(1.6, 0.42, 1.2), Vector3(1.25, 1.08, 0.0), B)
	n = sphere(car, 0.62, Vector3(1.95, 1.0, 0.0), B, true)
	n.scale = Vector3(0.5, 0.55, 1.0)
	box(car, Vector3(1.62, 0.025, 0.08), Vector3(1.25, 1.3, 0.0), CH)
	n = box(car, Vector3(0.06, 0.5, 0.62), Vector3(2.2, 0.95, 0.0), BL)
	n.rotation.z = -0.25
	n = box(car, Vector3(0.04, 0.48, 0.02), Vector3(2.23, 0.95, -0.28), CH)
	n.rotation.z = -0.25
	n = box(car, Vector3(0.04, 0.48, 0.02), Vector3(2.23, 0.95, -0.21), CH)
	n.rotation.z = -0.25
	n = box(car, Vector3(0.04, 0.48, 0.02), Vector3(2.23, 0.95, -0.14), CH)
	n.rotation.z = -0.25
	n = box(car, Vector3(0.04, 0.48, 0.02), Vector3(2.23, 0.95, -0.07), CH)
	n.rotation.z = -0.25
	n = box(car, Vector3(0.04, 0.48, 0.02), Vector3(2.23, 0.95, 0.0), CH)
	n.rotation.z = -0.25
	n = box(car, Vector3(0.04, 0.48, 0.02), Vector3(2.23, 0.95, 0.07), CH)
	n.rotation.z = -0.25
	n = box(car, Vector3(0.04, 0.48, 0.02), Vector3(2.23, 0.95, 0.14), CH)
	n.rotation.z = -0.25
	n = box(car, Vector3(0.04, 0.48, 0.02), Vector3(2.23, 0.95, 0.21), CH)
	n.rotation.z = -0.25
	n = box(car, Vector3(0.04, 0.48, 0.02), Vector3(2.23, 0.95, 0.28), CH)
	n.rotation.z = -0.25
	box(car, Vector3(0.06, 0.12, 1.2), Vector3(2.22, 0.66, 0.0), CH)
	box(car, Vector3(1.9, 0.6, 1.44), Vector3(-0.35, 1.32, 0.0), B)
	n = sphere(car, 0.95, Vector3(-0.35, 1.38, 0.0), B, true)
	n.scale = Vector3(1.05, 0.42, 0.78)
	box(car, Vector3(1.55, 0.3, 1.46), Vector3(-0.38, 1.43, 0.0), GL)
	n = box(car, Vector3(0.04, 0.36, 1.28), Vector3(0.62, 1.42, 0.0), GL)
	n.rotation.z = 0.35
	n = sphere(car, 0.8, Vector3(-1.45, 0.98, 0.0), B, true)
	n.scale = Vector3(1.05, 0.68, 0.96)
	n = sphere(car, 0.5, Vector3(1.45, 0.75, -0.78), B, true)
	n.scale = Vector3(1.3, 0.82, 0.5)
	n = sphere(car, 0.5, Vector3(-1.45, 0.75, -0.78), B, true)
	n.scale = Vector3(1.35, 0.8, 0.5)
	box(car, Vector3(1.2, 0.04, 0.2), Vector3(0.0, 0.48, -0.897), BL)
	n = sphere(car, 0.5, Vector3(1.45, 0.75, 0.78), B, true)
	n.scale = Vector3(1.3, 0.82, 0.5)
	n = sphere(car, 0.5, Vector3(-1.45, 0.75, 0.78), B, true)
	n.scale = Vector3(1.35, 0.8, 0.5)
	box(car, Vector3(1.2, 0.04, 0.2), Vector3(0.0, 0.48, 0.897), BL)
	n = cyl(car, 0.12, 0.1, Vector3(2.02, 0.95, -0.62), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.08, 0.95, -0.62), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.12, 0.06), Vector3(-2.0, 0.92, -0.62), E2)
	n = cyl(car, 0.12, 0.1, Vector3(2.02, 0.95, 0.62), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.08, 0.95, 0.62), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.12, 0.06), Vector3(-2.0, 0.92, 0.62), E2)
	box(car, Vector3(0.12, 0.12, 1.8), Vector3(2.3, 0.5, 0.0), CH)
	box(car, Vector3(0.12, 0.12, 1.75), Vector3(-2.25, 0.52, 0.0), CH)
	car.set_meta("wheels", wheels)
	return car


static func cadillac41(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(1.65, 0.4, -0.82), 0.4, wheels)
	n = cyl(car, 0.29, 0.2, Vector3(1.65, 0.4, -0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(1.65, 0.4, 0.82), 0.4, wheels)
	n = cyl(car, 0.29, 0.2, Vector3(1.65, 0.4, 0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.6, 0.4, -0.82), 0.4, wheels)
	n = cyl(car, 0.29, 0.2, Vector3(-1.6, 0.4, -0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.6, 0.4, 0.82), 0.4, wheels)
	n = cyl(car, 0.29, 0.2, Vector3(-1.6, 0.4, 0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	box(car, Vector3(4.6, 0.55, 1.66), Vector3(0.0, 0.8, 0.0), B)
	box(car, Vector3(1.9, 0.42, 1.3), Vector3(1.5, 1.13, 0.0), B)
	box(car, Vector3(1.92, 0.025, 0.1), Vector3(1.5, 1.35, 0.0), CH)
	n = sphere(car, 0.7, Vector3(2.2, 1.0, 0.0), B, true)
	n.scale = Vector3(0.4, 0.6, 1.0)
	box(car, Vector3(0.05, 0.42, 1.3), Vector3(2.34, 0.86, 0.0), BL)
	box(car, Vector3(0.05, 0.025, 1.3), Vector3(2.36, 0.68, 0.0), CH)
	box(car, Vector3(0.05, 0.025, 1.3), Vector3(2.36, 0.77, 0.0), CH)
	box(car, Vector3(0.05, 0.025, 1.3), Vector3(2.36, 0.86, 0.0), CH)
	box(car, Vector3(0.05, 0.025, 1.3), Vector3(2.36, 0.95, 0.0), CH)
	box(car, Vector3(0.05, 0.025, 1.3), Vector3(2.36, 1.04, 0.0), CH)
	box(car, Vector3(0.05, 0.42, 0.025), Vector3(2.36, 0.86, -0.6), CH)
	box(car, Vector3(0.05, 0.42, 0.025), Vector3(2.36, 0.86, -0.45), CH)
	box(car, Vector3(0.05, 0.42, 0.025), Vector3(2.36, 0.86, -0.3), CH)
	box(car, Vector3(0.05, 0.42, 0.025), Vector3(2.36, 0.86, -0.15), CH)
	box(car, Vector3(0.05, 0.42, 0.025), Vector3(2.36, 0.86, 0.0), CH)
	box(car, Vector3(0.05, 0.42, 0.025), Vector3(2.36, 0.86, 0.15), CH)
	box(car, Vector3(0.05, 0.42, 0.025), Vector3(2.36, 0.86, 0.3), CH)
	box(car, Vector3(0.05, 0.42, 0.025), Vector3(2.36, 0.86, 0.45), CH)
	box(car, Vector3(0.05, 0.42, 0.025), Vector3(2.36, 0.86, 0.6), CH)
	box(car, Vector3(2.0, 0.62, 1.5), Vector3(-0.3, 1.38, 0.0), B)
	n = sphere(car, 1.0, Vector3(-0.3, 1.44, 0.0), B, true)
	n.scale = Vector3(1.0, 0.4, 0.78)
	box(car, Vector3(1.65, 0.3, 1.52), Vector3(-0.32, 1.48, 0.0), GL)
	n = box(car, Vector3(0.04, 0.36, 1.34), Vector3(0.72, 1.48, 0.0), GL)
	n.rotation.z = 0.38
	box(car, Vector3(1.1, 0.5, 1.56), Vector3(-1.95, 1.02, 0.0), B)
	n = sphere(car, 0.55, Vector3(1.65, 0.8, -0.82), B, true)
	n.scale = Vector3(1.4, 0.84, 0.52)
	n = sphere(car, 0.55, Vector3(-1.6, 0.8, -0.82), B, true)
	n.scale = Vector3(1.5, 0.8, 0.5)
	box(car, Vector3(1.0, 0.36, 0.04), Vector3(-1.6, 0.64, -0.9676), B)
	box(car, Vector3(1.6, 0.035, 0.06), Vector3(0.0, 0.92, -0.8364), CH)
	n = sphere(car, 0.55, Vector3(1.65, 0.8, 0.82), B, true)
	n.scale = Vector3(1.4, 0.84, 0.52)
	n = sphere(car, 0.55, Vector3(-1.6, 0.8, 0.82), B, true)
	n.scale = Vector3(1.5, 0.8, 0.5)
	box(car, Vector3(1.0, 0.36, 0.04), Vector3(-1.6, 0.64, 0.9676), B)
	box(car, Vector3(1.6, 0.035, 0.06), Vector3(0.0, 0.92, 0.8364), CH)
	n = cyl(car, 0.13, 0.1, Vector3(2.25, 1.02, -0.66), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.11, 0.02, Vector3(2.31, 1.02, -0.66), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.06, 0.14, 0.07), Vector3(-2.52, 1.02, -0.66), E2)
	n = sphere(car, 0.1, Vector3(2.48, 0.55, -0.462), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = cyl(car, 0.13, 0.1, Vector3(2.25, 1.02, 0.66), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.11, 0.02, Vector3(2.31, 1.02, 0.66), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.06, 0.14, 0.07), Vector3(-2.52, 1.02, 0.66), E2)
	n = sphere(car, 0.1, Vector3(2.48, 0.55, 0.462), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	box(car, Vector3(0.14, 0.14, 1.95), Vector3(2.45, 0.52, 0.0), CH)
	box(car, Vector3(0.14, 0.14, 1.9), Vector3(-2.55, 0.54, 0.0), CH)
	car.set_meta("wheels", wheels)
	return car


static func lincoln40(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("lincoln40", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(1.7, 0.4, -0.8), 0.4, wheels)
	wheel(car, Vector3(1.7, 0.4, 0.8), 0.4, wheels)
	wheel(car, Vector3(-1.5, 0.4, -0.8), 0.4, wheels)
	wheel(car, Vector3(-1.5, 0.4, 0.8), 0.4, wheels)
	box(car, Vector3(4.5, 0.5, 1.6), Vector3(0.05, 0.8, 0.0), B)
	box(car, Vector3(2.3, 0.44, 1.2), Vector3(1.35, 1.08, 0.0), B)
	n = sphere(car, 0.62, Vector3(2.45, 0.98, 0.0), B, true)
	n.scale = Vector3(0.35, 0.55, 1.0)
	box(car, Vector3(2.32, 0.025, 0.06), Vector3(1.35, 1.31, 0.0), CH)
	box(car, Vector3(0.04, 0.03, 0.42), Vector3(2.55, 0.68, -0.28), CH)
	box(car, Vector3(0.04, 0.03, 0.42), Vector3(2.55, 0.68, 0.28), CH)
	box(car, Vector3(0.04, 0.03, 0.42), Vector3(2.55, 0.75, -0.28), CH)
	box(car, Vector3(0.04, 0.03, 0.42), Vector3(2.55, 0.75, 0.28), CH)
	box(car, Vector3(0.04, 0.03, 0.42), Vector3(2.55, 0.82, -0.28), CH)
	box(car, Vector3(0.04, 0.03, 0.42), Vector3(2.55, 0.82, 0.28), CH)
	box(car, Vector3(0.04, 0.03, 0.42), Vector3(2.55, 0.89, -0.28), CH)
	box(car, Vector3(0.04, 0.03, 0.42), Vector3(2.55, 0.89, 0.28), CH)
	box(car, Vector3(0.04, 0.03, 0.42), Vector3(2.55, 0.96, -0.28), CH)
	box(car, Vector3(0.04, 0.03, 0.42), Vector3(2.55, 0.96, 0.28), CH)
	box(car, Vector3(1.4, 0.52, 1.42), Vector3(-0.6, 1.3, 0.0), B)
	box(car, Vector3(1.45, 0.1, 1.44), Vector3(-0.65, 1.62, 0.0), B2)
	box(car, Vector3(1.2, 0.28, 1.45), Vector3(-0.55, 1.42, 0.0), GL)
	n = box(car, Vector3(0.04, 0.34, 1.3), Vector3(0.12, 1.42, 0.0), GL)
	n.rotation.z = 0.3
	box(car, Vector3(1.0, 0.48, 1.5), Vector3(-1.75, 1.0, 0.0), B)
	n = cyl(car, 0.44, 0.22, Vector3(-2.35, 1.05, 0.0), B)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.18, 0.24, Vector3(-2.37, 1.05, 0.0), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = sphere(car, 0.52, Vector3(1.7, 0.78, -0.8), B, true)
	n.scale = Vector3(1.45, 0.82, 0.5)
	n = sphere(car, 0.52, Vector3(-1.5, 0.78, -0.8), B, true)
	n.scale = Vector3(1.35, 0.8, 0.5)
	n = sphere(car, 0.52, Vector3(1.7, 0.78, 0.8), B, true)
	n.scale = Vector3(1.45, 0.82, 0.5)
	n = sphere(car, 0.52, Vector3(-1.5, 0.78, 0.8), B, true)
	n.scale = Vector3(1.35, 0.8, 0.5)
	box(car, Vector3(0.05, 0.12, 0.18), Vector3(2.5, 1.0, -0.6), E)
	box(car, Vector3(0.05, 0.1, 0.06), Vector3(-2.25, 0.82, -0.66), E2)
	box(car, Vector3(0.05, 0.12, 0.18), Vector3(2.5, 1.0, 0.6), E)
	box(car, Vector3(0.05, 0.1, 0.06), Vector3(-2.25, 0.82, 0.66), E2)
	box(car, Vector3(0.12, 0.12, 1.75), Vector3(2.6, 0.5, 0.0), CH)
	box(car, Vector3(0.12, 0.12, 1.7), Vector3(-2.2, 0.5, 0.0), CH)
	car.set_meta("wheels", wheels)
	return car


static func dodge_wc(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("dodge_wc", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(1.35, 0.46, -0.84), 0.46, wheels)
	wheel(car, Vector3(1.35, 0.46, 0.84), 0.46, wheels)
	wheel(car, Vector3(-1.2, 0.46, -0.84), 0.46, wheels)
	wheel(car, Vector3(-1.2, 0.46, 0.84), 0.46, wheels)
	box(car, Vector3(3.0, 0.55, 1.6), Vector3(-0.35, 1.02, 0.0), B)
	box(car, Vector3(1.3, 0.5, 1.2), Vector3(1.4, 1.17, 0.0), B)
	box(car, Vector3(0.08, 0.62, 1.12), Vector3(2.08, 1.12, 0.0), BL)
	box(car, Vector3(0.03, 0.6, 0.04), Vector3(2.12, 1.12, -0.49), B)
	box(car, Vector3(0.03, 0.6, 0.04), Vector3(2.12, 1.12, -0.35), B)
	box(car, Vector3(0.03, 0.6, 0.04), Vector3(2.12, 1.12, -0.21), B)
	box(car, Vector3(0.03, 0.6, 0.04), Vector3(2.12, 1.12, -0.07), B)
	box(car, Vector3(0.03, 0.6, 0.04), Vector3(2.12, 1.12, 0.07), B)
	box(car, Vector3(0.03, 0.6, 0.04), Vector3(2.12, 1.12, 0.21), B)
	box(car, Vector3(0.03, 0.6, 0.04), Vector3(2.12, 1.12, 0.35), B)
	box(car, Vector3(0.03, 0.6, 0.04), Vector3(2.12, 1.12, 0.49), B)
	n = cyl(car, 0.2, 0.012, Vector3(1.4, 1.43, 0.0), WH)
	box(car, Vector3(1.0, 0.05, 0.42), Vector3(1.4, 1.0, -0.84), B)
	box(car, Vector3(0.06, 0.45, 0.42), Vector3(0.9, 0.78, -0.84), B)
	box(car, Vector3(0.95, 0.05, 0.38), Vector3(-1.2, 1.03, -0.84), B)
	box(car, Vector3(1.0, 0.05, 0.42), Vector3(1.4, 1.0, 0.84), B)
	box(car, Vector3(0.06, 0.45, 0.42), Vector3(0.9, 0.78, 0.84), B)
	box(car, Vector3(0.95, 0.05, 0.38), Vector3(-1.2, 1.03, 0.84), B)
	box(car, Vector3(0.05, 0.55, 1.55), Vector3(0.7, 1.6, 0.0), B)
	box(car, Vector3(0.03, 0.45, 1.42), Vector3(0.71, 1.6, 0.0), GL)
	box(car, Vector3(2.1, 0.07, 1.62), Vector3(-0.65, 2.12, 0.0), B2)
	box(car, Vector3(0.05, 0.75, 0.05), Vector3(0.3, 1.72, -0.78), B2)
	box(car, Vector3(0.05, 0.75, 0.05), Vector3(0.3, 1.72, 0.78), B2)
	box(car, Vector3(0.05, 0.75, 0.05), Vector3(-0.65, 1.72, -0.78), B2)
	box(car, Vector3(0.05, 0.75, 0.05), Vector3(-0.65, 1.72, 0.78), B2)
	box(car, Vector3(0.05, 0.75, 0.05), Vector3(-1.6, 1.72, -0.78), B2)
	box(car, Vector3(0.05, 0.75, 0.05), Vector3(-1.6, 1.72, 0.78), B2)
	box(car, Vector3(0.55, 0.35, 1.35), Vector3(0.15, 1.35, 0.0), LE)
	box(car, Vector3(0.55, 0.35, 1.35), Vector3(-1.1, 1.35, 0.0), LE)
	n = cyl(car, 0.42, 0.2, Vector3(0.0, 1.05, 0.92), BL)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.2, 0.21, Vector3(0.0, 1.05, 0.92), B)
	n.rotation_degrees = Vector3(90, 0, 0)
	box(car, Vector3(0.16, 0.16, 1.95), Vector3(2.2, 0.62, 0.0), BL)
	box(car, Vector3(0.14, 0.14, 1.85), Vector3(-1.95, 0.65, 0.0), BL)
	n = cyl(car, 0.12, 0.12, Vector3(2.1, 1.38, -0.5), BL)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.17, 1.38, -0.5), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.12, 0.12, Vector3(2.1, 1.38, 0.5), BL)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.17, 1.38, 0.5), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	car.set_meta("wheels", wheels)
	return car



static func mercedes40(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("mercedes40", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(1.75, 0.42, -0.78), 0.42, wheels)
	n = cyl(car, 0.3, 0.2, Vector3(1.75, 0.42, -0.78), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(1.75, 0.42, 0.78), 0.42, wheels)
	n = cyl(car, 0.3, 0.2, Vector3(1.75, 0.42, 0.78), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.55, 0.42, -0.78), 0.42, wheels)
	n = cyl(car, 0.3, 0.2, Vector3(-1.55, 0.42, -0.78), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.55, 0.42, 0.78), 0.42, wheels)
	n = cyl(car, 0.3, 0.2, Vector3(-1.55, 0.42, 0.78), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	box(car, Vector3(2.3, 0.5, 1.0), Vector3(1.25, 1.1, 0.0), B)
	box(car, Vector3(2.32, 0.03, 0.06), Vector3(1.25, 1.36, 0.0), CH)
	box(car, Vector3(0.1, 0.78, 0.82), Vector3(2.42, 1.08, 0.0), CH)
	box(car, Vector3(0.05, 0.62, 0.68), Vector3(2.47, 1.08, 0.0), BL)
	box(car, Vector3(0.05, 0.6, 0.025), Vector3(2.49, 1.08, -0.27), CH)
	box(car, Vector3(0.05, 0.6, 0.025), Vector3(2.49, 1.08, -0.18), CH)
	box(car, Vector3(0.05, 0.6, 0.025), Vector3(2.49, 1.08, -0.09), CH)
	box(car, Vector3(0.05, 0.6, 0.025), Vector3(2.49, 1.08, 0.0), CH)
	box(car, Vector3(0.05, 0.6, 0.025), Vector3(2.49, 1.08, 0.09), CH)
	box(car, Vector3(0.05, 0.6, 0.025), Vector3(2.49, 1.08, 0.18), CH)
	box(car, Vector3(0.05, 0.6, 0.025), Vector3(2.49, 1.08, 0.27), CH)
	n = sphere(car, 0.06, Vector3(2.44, 1.5, 0.0), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = cyl(car, 0.012, 0.18, Vector3(2.44, 1.58, 0.0), CH)
	box(car, Vector3(0.03, 0.25, 0.01), Vector3(0.6, 1.12, -0.505), CH)
	box(car, Vector3(0.03, 0.25, 0.01), Vector3(0.75, 1.12, -0.505), CH)
	box(car, Vector3(0.03, 0.25, 0.01), Vector3(0.9, 1.12, -0.505), CH)
	box(car, Vector3(0.03, 0.25, 0.01), Vector3(1.05, 1.12, -0.505), CH)
	box(car, Vector3(0.03, 0.25, 0.01), Vector3(1.2, 1.12, -0.505), CH)
	box(car, Vector3(0.03, 0.25, 0.01), Vector3(1.35, 1.12, -0.505), CH)
	n = box(car, Vector3(0.62, 0.065, 0.065), Vector3(1.0, 0.98, -0.5353), CH)
	n.rotation.z = -0.55
	n = box(car, Vector3(0.62, 0.065, 0.065), Vector3(1.22, 0.98, -0.5353), CH)
	n.rotation.z = -0.55
	n = box(car, Vector3(0.62, 0.065, 0.065), Vector3(1.44, 0.98, -0.5353), CH)
	n.rotation.z = -0.55
	box(car, Vector3(0.03, 0.25, 0.01), Vector3(0.6, 1.12, 0.505), CH)
	box(car, Vector3(0.03, 0.25, 0.01), Vector3(0.75, 1.12, 0.505), CH)
	box(car, Vector3(0.03, 0.25, 0.01), Vector3(0.9, 1.12, 0.505), CH)
	box(car, Vector3(0.03, 0.25, 0.01), Vector3(1.05, 1.12, 0.505), CH)
	box(car, Vector3(0.03, 0.25, 0.01), Vector3(1.2, 1.12, 0.505), CH)
	box(car, Vector3(0.03, 0.25, 0.01), Vector3(1.35, 1.12, 0.505), CH)
	n = box(car, Vector3(0.62, 0.065, 0.065), Vector3(1.0, 0.98, 0.5353), CH)
	n.rotation.z = -0.55
	n = box(car, Vector3(0.62, 0.065, 0.065), Vector3(1.22, 0.98, 0.5353), CH)
	n.rotation.z = -0.55
	n = box(car, Vector3(0.62, 0.065, 0.065), Vector3(1.44, 0.98, 0.5353), CH)
	n.rotation.z = -0.55
	box(car, Vector3(2.0, 0.55, 1.45), Vector3(-0.6, 0.9, 0.0), B)
	n = box(car, Vector3(0.04, 0.36, 1.25), Vector3(0.15, 1.4, 0.0), GL)
	n.rotation.z = 0.35
	n = box(car, Vector3(0.06, 0.4, 0.05), Vector3(0.15, 1.38, -0.64), CH)
	n.rotation.z = 0.35
	n = box(car, Vector3(0.06, 0.4, 0.05), Vector3(0.15, 1.38, 0.64), CH)
	n.rotation.z = 0.35
	box(car, Vector3(0.9, 0.25, 1.3), Vector3(-0.45, 1.22, 0.0), LE)
	box(car, Vector3(0.75, 0.3, 1.35), Vector3(-1.35, 1.32, 0.0), B2)
	n = sphere(car, 0.8, Vector3(-1.6, 0.88, 0.0), B, true)
	n.scale = Vector3(1.1, 0.62, 0.9)
	n = sphere(car, 0.5, Vector3(1.75, 0.8, -0.78), B, true)
	n.scale = Vector3(1.6, 0.75, 0.45)
	n = sphere(car, 0.5, Vector3(-1.55, 0.8, -0.78), B, true)
	n.scale = Vector3(1.3, 0.75, 0.45)
	box(car, Vector3(1.6, 0.05, 0.3), Vector3(0.1, 0.52, -0.858), BL)
	n = cyl(car, 0.4, 0.18, Vector3(0.85, 0.92, -0.741), BL)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.3, 0.19, Vector3(0.85, 0.92, -0.741), B)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = sphere(car, 0.5, Vector3(1.75, 0.8, 0.78), B, true)
	n.scale = Vector3(1.6, 0.75, 0.45)
	n = sphere(car, 0.5, Vector3(-1.55, 0.8, 0.78), B, true)
	n.scale = Vector3(1.3, 0.75, 0.45)
	box(car, Vector3(1.6, 0.05, 0.3), Vector3(0.1, 0.52, 0.858), BL)
	n = cyl(car, 0.4, 0.18, Vector3(0.85, 0.92, 0.741), BL)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.3, 0.19, Vector3(0.85, 0.92, 0.741), B)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.17, 0.15, Vector3(2.3, 1.17, -0.6), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.14, 0.02, Vector3(2.38, 1.17, -0.6), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.1, 0.07), Vector3(-2.38, 0.95, -0.6), E2)
	n = cyl(car, 0.17, 0.15, Vector3(2.3, 1.17, 0.6), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.14, 0.02, Vector3(2.38, 1.17, 0.6), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.1, 0.07), Vector3(-2.38, 0.95, 0.6), E2)
	box(car, Vector3(0.12, 0.12, 1.7), Vector3(2.7, 0.55, 0.0), CH)
	box(car, Vector3(0.12, 0.12, 1.6), Vector3(-2.4, 0.55, 0.0), CH)
	car.set_meta("wheels", wheels)
	return car


# ------------------------------------------------------------------ voitures des années 50 (la suite de la partie après 1945)


static func eldorado53(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("eldorado53", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(1.75, 0.38, -0.82), 0.38, wheels)
	n = cyl(car, 0.27, 0.2, Vector3(1.75, 0.38, -0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(1.75, 0.38, 0.82), 0.38, wheels)
	n = cyl(car, 0.27, 0.2, Vector3(1.75, 0.38, 0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.7, 0.38, -0.82), 0.38, wheels)
	n = cyl(car, 0.27, 0.2, Vector3(-1.7, 0.38, -0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.7, 0.38, 0.82), 0.38, wheels)
	n = cyl(car, 0.27, 0.2, Vector3(-1.7, 0.38, 0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	box(car, Vector3(5.3, 0.55, 1.78), Vector3(0.0, 0.72, 0.0), B)
	box(car, Vector3(2.0, 0.18, 1.7), Vector3(1.6, 1.08, 0.0), B)
	box(car, Vector3(1.9, 0.2, 1.7), Vector3(-1.7, 1.08, 0.0), B)
	n = box(car, Vector3(0.06, 0.36, 1.5), Vector3(0.55, 1.32, 0.0), GL)
	n.rotation.z = 0.6
	box(car, Vector3(0.9, 0.25, 1.6), Vector3(-0.3, 1.12, 0.0), LE)
	box(car, Vector3(0.8, 0.22, 1.6), Vector3(-0.95, 1.2, 0.0), B2)
	box(car, Vector3(0.1, 0.32, 1.6), Vector3(2.66, 0.75, 0.0), CH)
	box(car, Vector3(5.32, 0.04, 0.05), Vector3(0.0, 0.88, -0.9), CH)
	box(car, Vector3(5.32, 0.04, 0.05), Vector3(0.0, 0.88, 0.9), CH)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.7, 0.75, -0.6), BL)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.7, 0.75, -0.4), BL)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.7, 0.75, -0.2), BL)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.7, 0.75, 0.0), BL)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.7, 0.75, 0.2), BL)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.7, 0.75, 0.4), BL)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.7, 0.75, 0.6), BL)
	n = sphere(car, 0.13, Vector3(2.75, 0.62, -0.45), CH, true)
	n.scale = Vector3(1.6, 1.0, 1.0)
	n = sphere(car, 0.13, Vector3(2.75, 0.62, 0.45), CH, true)
	n.scale = Vector3(1.6, 1.0, 1.0)
	n = box(car, Vector3(0.9, 0.3, 0.06), Vector3(-2.25, 1.25, -0.78), B)
	n.rotation.z = -0.35
	n = cyl(car, 0.12, 0.08, Vector3(2.62, 0.98, -0.663), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.67, 0.98, -0.663), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.12, 0.08), Vector3(-2.68, 1.3, -0.78), E2)
	n = box(car, Vector3(0.9, 0.3, 0.06), Vector3(-2.25, 1.25, 0.78), B)
	n.rotation.z = -0.35
	n = cyl(car, 0.12, 0.08, Vector3(2.62, 0.98, 0.663), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.67, 0.98, 0.663), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.12, 0.08), Vector3(-2.68, 1.3, 0.78), E2)
	box(car, Vector3(0.14, 0.16, 1.85), Vector3(2.72, 0.45, 0.0), CH)
	box(car, Vector3(0.14, 0.16, 1.85), Vector3(-2.7, 0.45, 0.0), CH)
	car.set_meta("wheels", wheels)
	return car


static func belair55(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("belair55", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(1.55, 0.36, -0.78), 0.36, wheels)
	n = cyl(car, 0.25, 0.2, Vector3(1.55, 0.36, -0.78), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(1.55, 0.36, 0.78), 0.36, wheels)
	n = cyl(car, 0.25, 0.2, Vector3(1.55, 0.36, 0.78), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.5, 0.36, -0.78), 0.36, wheels)
	n = cyl(car, 0.25, 0.2, Vector3(-1.5, 0.36, -0.78), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.5, 0.36, 0.78), 0.36, wheels)
	n = cyl(car, 0.25, 0.2, Vector3(-1.5, 0.36, 0.78), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	box(car, Vector3(4.7, 0.55, 1.7), Vector3(0.0, 0.7, 0.0), B)
	box(car, Vector3(1.8, 0.16, 1.62), Vector3(1.45, 1.04, 0.0), B)
	box(car, Vector3(1.3, 0.2, 1.62), Vector3(-1.6, 1.04, 0.0), B)
	box(car, Vector3(1.9, 0.55, 1.55), Vector3(-0.25, 1.28, 0.0), B2)
	box(car, Vector3(1.95, 0.08, 1.58), Vector3(-0.25, 1.58, 0.0), B2)
	box(car, Vector3(1.7, 0.34, 1.57), Vector3(-0.25, 1.3, 0.0), GL)
	n = box(car, Vector3(0.05, 0.38, 1.45), Vector3(0.75, 1.3, 0.0), GL)
	n.rotation.z = 0.5
	box(car, Vector3(0.06, 0.34, 1.3), Vector3(2.37, 0.78, 0.0), BL)
	box(car, Vector3(4.72, 0.05, 0.04), Vector3(0.0, 0.85, -0.86), CH)
	box(car, Vector3(4.72, 0.05, 0.04), Vector3(0.0, 0.85, 0.86), CH)
	box(car, Vector3(0.05, 0.08, 0.22), Vector3(2.39, 0.68, -0.5), CH)
	box(car, Vector3(0.05, 0.08, 0.22), Vector3(2.39, 0.79, -0.5), CH)
	box(car, Vector3(0.05, 0.08, 0.22), Vector3(2.39, 0.9, -0.5), CH)
	box(car, Vector3(0.05, 0.08, 0.22), Vector3(2.39, 0.68, -0.25), CH)
	box(car, Vector3(0.05, 0.08, 0.22), Vector3(2.39, 0.79, -0.25), CH)
	box(car, Vector3(0.05, 0.08, 0.22), Vector3(2.39, 0.9, -0.25), CH)
	box(car, Vector3(0.05, 0.08, 0.22), Vector3(2.39, 0.68, 0.0), CH)
	box(car, Vector3(0.05, 0.08, 0.22), Vector3(2.39, 0.79, 0.0), CH)
	box(car, Vector3(0.05, 0.08, 0.22), Vector3(2.39, 0.9, 0.0), CH)
	box(car, Vector3(0.05, 0.08, 0.22), Vector3(2.39, 0.68, 0.25), CH)
	box(car, Vector3(0.05, 0.08, 0.22), Vector3(2.39, 0.79, 0.25), CH)
	box(car, Vector3(0.05, 0.08, 0.22), Vector3(2.39, 0.9, 0.25), CH)
	box(car, Vector3(0.05, 0.08, 0.22), Vector3(2.39, 0.68, 0.5), CH)
	box(car, Vector3(0.05, 0.08, 0.22), Vector3(2.39, 0.79, 0.5), CH)
	box(car, Vector3(0.05, 0.08, 0.22), Vector3(2.39, 0.9, 0.5), CH)
	n = cyl(car, 0.13, 0.08, Vector3(2.33, 0.95, -0.7), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.11, 0.02, Vector3(2.38, 0.95, -0.7), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = box(car, Vector3(0.6, 0.12, 0.05), Vector3(-2.1, 1.18, -0.735), B)
	n.rotation.z = -0.25
	box(car, Vector3(0.05, 0.16, 0.1), Vector3(-2.38, 1.05, -0.7), E2)
	n = cyl(car, 0.13, 0.08, Vector3(2.33, 0.95, 0.7), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.11, 0.02, Vector3(2.38, 0.95, 0.7), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = box(car, Vector3(0.6, 0.12, 0.05), Vector3(-2.1, 1.18, 0.735), B)
	n.rotation.z = -0.25
	box(car, Vector3(0.05, 0.16, 0.1), Vector3(-2.38, 1.05, 0.7), E2)
	box(car, Vector3(0.14, 0.16, 1.78), Vector3(2.45, 0.48, 0.0), CH)
	box(car, Vector3(0.14, 0.16, 1.78), Vector3(-2.42, 0.48, 0.0), CH)
	car.set_meta("wheels", wheels)
	return car


static func tbird55(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("tbird55", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(1.35, 0.35, -0.74), 0.35, wheels)
	n = cyl(car, 0.24, 0.2, Vector3(1.35, 0.35, -0.74), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(1.35, 0.35, 0.74), 0.35, wheels)
	n = cyl(car, 0.24, 0.2, Vector3(1.35, 0.35, 0.74), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.3, 0.35, -0.74), 0.35, wheels)
	n = cyl(car, 0.24, 0.2, Vector3(-1.3, 0.35, -0.74), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.3, 0.35, 0.74), 0.35, wheels)
	n = cyl(car, 0.24, 0.2, Vector3(-1.3, 0.35, 0.74), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	box(car, Vector3(4.3, 0.5, 1.6), Vector3(0.0, 0.68, 0.0), B)
	box(car, Vector3(1.9, 0.14, 1.5), Vector3(1.2, 0.98, 0.0), B)
	box(car, Vector3(0.7, 0.12, 0.5), Vector3(1.1, 1.1, 0.0), B)
	box(car, Vector3(1.2, 0.16, 1.5), Vector3(-1.5, 0.98, 0.0), B)
	n = box(car, Vector3(0.05, 0.32, 1.35), Vector3(0.3, 1.2, 0.0), GL)
	n.rotation.z = 0.6
	box(car, Vector3(0.7, 0.24, 1.4), Vector3(-0.3, 1.05, 0.0), LE)
	box(car, Vector3(0.9, 0.36, 1.45), Vector3(-0.55, 1.32, 0.0), B2)
	n = cyl(car, 0.12, 1.47, Vector3(-0.55, 1.36, 0.0), GL)
	n.rotation_degrees = Vector3(90, 0, 0)
	box(car, Vector3(0.06, 0.3, 1.2), Vector3(2.17, 0.72, 0.0), BL)
	box(car, Vector3(0.05, 0.28, 0.03), Vector3(2.2, 0.72, -0.5), CH)
	box(car, Vector3(0.05, 0.28, 0.03), Vector3(2.2, 0.72, -0.3), CH)
	box(car, Vector3(0.05, 0.28, 0.03), Vector3(2.2, 0.72, -0.1), CH)
	box(car, Vector3(0.05, 0.28, 0.03), Vector3(2.2, 0.72, 0.1), CH)
	box(car, Vector3(0.05, 0.28, 0.03), Vector3(2.2, 0.72, 0.3), CH)
	box(car, Vector3(0.05, 0.28, 0.03), Vector3(2.2, 0.72, 0.5), CH)
	n = cyl(car, 0.12, 0.08, Vector3(2.12, 0.88, -0.68), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.17, 0.88, -0.68), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.08, 0.06, Vector3(-2.17, 0.85, -0.68), E2)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.12, 0.08, Vector3(2.12, 0.88, 0.68), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.17, 0.88, 0.68), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.08, 0.06, Vector3(-2.17, 0.85, 0.68), E2)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.12, 0.14, 1.65), Vector3(2.25, 0.45, 0.0), CH)
	box(car, Vector3(0.12, 0.14, 1.6), Vector3(-2.22, 0.45, 0.0), CH)
	car.set_meta("wheels", wheels)
	return car


static func mercury49(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("mercury49", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(1.5, 0.36, -0.78), 0.36, wheels)
	wheel(car, Vector3(1.5, 0.36, 0.78), 0.36, wheels)
	wheel(car, Vector3(-1.45, 0.36, -0.78), 0.36, wheels)
	wheel(car, Vector3(-1.45, 0.36, 0.78), 0.36, wheels)
	box(car, Vector3(4.6, 0.6, 1.72), Vector3(0.0, 0.7, 0.0), B)
	box(car, Vector3(1.7, 0.12, 1.6), Vector3(1.35, 1.03, 0.0), B)
	box(car, Vector3(1.6, 0.34, 1.5), Vector3(-0.35, 1.18, 0.0), B)
	box(car, Vector3(1.4, 0.24, 1.52), Vector3(-0.3, 1.18, 0.0), GL)
	n = box(car, Vector3(0.04, 0.26, 1.4), Vector3(0.47, 1.17, 0.0), GL)
	n.rotation.z = 0.7
	n = box(car, Vector3(1.2, 0.16, 1.6), Vector3(-1.65, 1.0, 0.0), B)
	n.rotation.z = -0.12
	box(car, Vector3(0.06, 0.3, 1.3), Vector3(2.31, 0.72, 0.0), CH)
	box(car, Vector3(0.05, 0.24, 0.03), Vector3(2.34, 0.72, -0.56), CH)
	box(car, Vector3(0.05, 0.24, 0.03), Vector3(2.34, 0.72, -0.42), CH)
	box(car, Vector3(0.05, 0.24, 0.03), Vector3(2.34, 0.72, -0.28), CH)
	box(car, Vector3(0.05, 0.24, 0.03), Vector3(2.34, 0.72, -0.14), CH)
	box(car, Vector3(0.05, 0.24, 0.03), Vector3(2.34, 0.72, 0.0), CH)
	box(car, Vector3(0.05, 0.24, 0.03), Vector3(2.34, 0.72, 0.14), CH)
	box(car, Vector3(0.05, 0.24, 0.03), Vector3(2.34, 0.72, 0.28), CH)
	box(car, Vector3(0.05, 0.24, 0.03), Vector3(2.34, 0.72, 0.42), CH)
	box(car, Vector3(0.05, 0.24, 0.03), Vector3(2.34, 0.72, 0.56), CH)
	n = sphere(car, 0.48, Vector3(1.5, 0.62, -0.78), B, true)
	n.scale = Vector3(1.2, 0.75, 0.6)
	n = sphere(car, 0.48, Vector3(-1.45, 0.62, -0.78), B, true)
	n.scale = Vector3(1.25, 0.75, 0.6)
	box(car, Vector3(0.04, 0.08, 0.08), Vector3(-2.32, 0.9, -0.624), E2)
	n = sphere(car, 0.48, Vector3(1.5, 0.62, 0.78), B, true)
	n.scale = Vector3(1.2, 0.75, 0.6)
	n = sphere(car, 0.48, Vector3(-1.45, 0.62, 0.78), B, true)
	n.scale = Vector3(1.25, 0.75, 0.6)
	box(car, Vector3(0.04, 0.08, 0.08), Vector3(-2.32, 0.9, 0.624), E2)
	n = cyl(car, 0.12, 0.08, Vector3(2.28, 0.92, -0.62), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.33, 0.92, -0.62), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.12, 0.08, Vector3(2.28, 0.92, 0.62), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.33, 0.92, 0.62), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.12, 0.14, 1.8), Vector3(2.38, 0.45, 0.0), CH)
	box(car, Vector3(0.12, 0.14, 1.78), Vector3(-2.33, 0.45, 0.0), CH)
	car.set_meta("wheels", wheels)
	return car


static func hudson51(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("hudson51", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(1.55, 0.36, -0.8), 0.36, wheels)
	wheel(car, Vector3(1.55, 0.36, 0.8), 0.36, wheels)
	wheel(car, Vector3(-1.5, 0.36, -0.8), 0.36, wheels)
	wheel(car, Vector3(-1.5, 0.36, 0.8), 0.36, wheels)
	box(car, Vector3(4.9, 0.55, 1.78), Vector3(0.0, 0.68, 0.0), B)
	box(car, Vector3(1.8, 0.12, 1.66), Vector3(1.45, 0.99, 0.0), B)
	box(car, Vector3(1.9, 0.5, 1.6), Vector3(-0.35, 1.2, 0.0), B)
	box(car, Vector3(1.75, 0.32, 1.62), Vector3(-0.35, 1.22, 0.0), GL)
	n = box(car, Vector3(0.04, 0.36, 1.5), Vector3(0.62, 1.2, 0.0), GL)
	n.rotation.z = 0.55
	n = box(car, Vector3(1.4, 0.3, 1.6), Vector3(-1.6, 1.03, 0.0), B)
	n.rotation.z = -0.32
	box(car, Vector3(4.92, 0.05, 0.04), Vector3(0.0, 0.85, -0.9), CH)
	box(car, Vector3(4.92, 0.05, 0.04), Vector3(0.0, 0.85, 0.9), CH)
	box(car, Vector3(0.06, 0.22, 1.4), Vector3(2.46, 0.72, 0.0), BL)
	box(car, Vector3(0.08, 0.05, 1.5), Vector3(2.48, 0.72, 0.0), CH)
	n = sphere(car, 0.12, Vector3(2.48, 0.73, 0.0), CH, true)
	n.scale = Vector3(1.0, 1.0, 1.0)
	n = cyl(car, 0.12, 0.08, Vector3(2.42, 0.88, -0.68), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.47, 0.88, -0.68), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.12, 0.12), Vector3(-2.46, 0.85, -0.68), E2)
	n = cyl(car, 0.12, 0.08, Vector3(2.42, 0.88, 0.68), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.47, 0.88, 0.68), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.12, 0.12), Vector3(-2.46, 0.85, 0.68), E2)
	box(car, Vector3(0.12, 0.14, 1.85), Vector3(2.5, 0.45, 0.0), CH)
	box(car, Vector3(0.12, 0.14, 1.85), Vector3(-2.48, 0.45, 0.0), CH)
	car.set_meta("wheels", wheels)
	return car


static func continental56(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("continental56", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(1.8, 0.37, -0.82), 0.37, wheels)
	wheel(car, Vector3(1.8, 0.37, 0.82), 0.37, wheels)
	wheel(car, Vector3(-1.65, 0.37, -0.82), 0.37, wheels)
	wheel(car, Vector3(-1.65, 0.37, 0.82), 0.37, wheels)
	box(car, Vector3(5.4, 0.55, 1.82), Vector3(0.0, 0.7, 0.0), B)
	box(car, Vector3(2.2, 0.1, 1.74), Vector3(1.55, 1.02, 0.0), B)
	box(car, Vector3(1.8, 0.12, 1.74), Vector3(-1.75, 1.02, 0.0), B)
	box(car, Vector3(1.8, 0.48, 1.66), Vector3(-0.45, 1.25, 0.0), B2)
	box(car, Vector3(1.65, 0.32, 1.68), Vector3(-0.4, 1.26, 0.0), GL)
	n = box(car, Vector3(0.04, 0.36, 1.56), Vector3(0.5, 1.25, 0.0), GL)
	n.rotation.z = 0.55
	n = cyl(car, 0.42, 0.12, Vector3(-2.0, 1.06, 0.0), B)
	box(car, Vector3(0.06, 0.28, 1.5), Vector3(2.71, 0.75, 0.0), BL)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.73, 0.75, -0.65), CH)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.73, 0.75, -0.506), CH)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.73, 0.75, -0.362), CH)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.73, 0.75, -0.218), CH)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.73, 0.75, -0.074), CH)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.73, 0.75, 0.07), CH)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.73, 0.75, 0.214), CH)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.73, 0.75, 0.358), CH)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.73, 0.75, 0.502), CH)
	box(car, Vector3(0.05, 0.26, 0.03), Vector3(2.73, 0.75, 0.646), CH)
	n = cyl(car, 0.12, 0.08, Vector3(2.67, 0.92, -0.75), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.72, 0.92, -0.75), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.24, 0.1), Vector3(-2.71, 0.85, -0.75), E2)
	n = cyl(car, 0.12, 0.08, Vector3(2.67, 0.92, 0.75), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.1, 0.02, Vector3(2.72, 0.92, 0.75), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.24, 0.1), Vector3(-2.71, 0.85, 0.75), E2)
	box(car, Vector3(0.12, 0.14, 1.9), Vector3(2.75, 0.45, 0.0), CH)
	box(car, Vector3(0.12, 0.14, 1.9), Vector3(-2.73, 0.45, 0.0), CH)
	car.set_meta("wheels", wheels)
	return car


static func impala58(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("impala58", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(1.65, 0.36, -0.82), 0.36, wheels)
	n = cyl(car, 0.252, 0.2, Vector3(1.65, 0.36, -0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(1.65, 0.36, 0.82), 0.36, wheels)
	n = cyl(car, 0.252, 0.2, Vector3(1.65, 0.36, 0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.55, 0.36, -0.82), 0.36, wheels)
	n = cyl(car, 0.252, 0.2, Vector3(-1.55, 0.36, -0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.55, 0.36, 0.82), 0.36, wheels)
	n = cyl(car, 0.252, 0.2, Vector3(-1.55, 0.36, 0.82), WH)
	n.rotation_degrees = Vector3(90, 0, 0)
	box(car, Vector3(5.1, 0.52, 1.86), Vector3(0.0, 0.68, 0.0), B)
	box(car, Vector3(1.9, 0.12, 1.78), Vector3(1.55, 0.98, 0.0), B)
	box(car, Vector3(1.6, 0.14, 1.82), Vector3(-1.75, 0.98, 0.0), B)
	box(car, Vector3(1.8, 0.42, 1.7), Vector3(-0.35, 1.18, 0.0), B2)
	box(car, Vector3(1.6, 0.3, 1.72), Vector3(-0.3, 1.18, 0.0), GL)
	n = box(car, Vector3(0.04, 0.32, 1.6), Vector3(0.58, 1.17, 0.0), GL)
	n.rotation.z = 0.55
	box(car, Vector3(0.06, 0.3, 1.6), Vector3(2.56, 0.72, 0.0), BL)
	box(car, Vector3(0.05, 0.04, 1.5), Vector3(2.58, 0.62, 0.0), CH)
	box(car, Vector3(0.05, 0.04, 1.5), Vector3(2.58, 0.69, 0.0), CH)
	box(car, Vector3(0.05, 0.04, 1.5), Vector3(2.58, 0.76, 0.0), CH)
	box(car, Vector3(0.05, 0.04, 1.5), Vector3(2.58, 0.83, 0.0), CH)
	n = box(car, Vector3(1.6, 0.08, 0.06), Vector3(-1.75, 1.08, -0.88), B)
	n.rotation.z = 0.2
	box(car, Vector3(5.1, 0.05, 0.04), Vector3(0.0, 0.82, -0.9152), CH)
	n = box(car, Vector3(1.6, 0.08, 0.06), Vector3(-1.75, 1.08, 0.88), B)
	n.rotation.z = 0.2
	box(car, Vector3(5.1, 0.05, 0.04), Vector3(0.0, 0.82, 0.9152), CH)
	n = cyl(car, 0.08, 0.04, Vector3(-2.56, 0.82, -0.7), E2)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.08, 0.04, Vector3(-2.56, 0.82, -0.45), E2)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.08, 0.04, Vector3(-2.56, 0.82, -0.2), E2)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.08, 0.04, Vector3(-2.56, 0.82, 0.2), E2)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.08, 0.04, Vector3(-2.56, 0.82, 0.45), E2)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.08, 0.04, Vector3(-2.56, 0.82, 0.7), E2)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.09, 0.06, Vector3(2.55, 0.88, -0.78), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.075, 0.02, Vector3(2.59, 0.88, -0.78), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.09, 0.06, Vector3(2.55, 0.88, -0.55), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.075, 0.02, Vector3(2.59, 0.88, -0.55), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.09, 0.06, Vector3(2.55, 0.88, 0.55), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.075, 0.02, Vector3(2.59, 0.88, 0.55), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.09, 0.06, Vector3(2.55, 0.88, 0.78), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.075, 0.02, Vector3(2.59, 0.88, 0.78), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.12, 0.14, 1.95), Vector3(2.6, 0.45, 0.0), CH)
	box(car, Vector3(0.12, 0.14, 1.95), Vector3(-2.58, 0.45, 0.0), CH)
	car.set_meta("wheels", wheels)
	return car


# ------------------------------------------------------------------ voitures de collection du Parrain (arrivée du matin)

static func rolls_phantom(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("rolls_phantom", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(2.05, 0.46, -0.82), 0.46, wheels)
	n = cyl(car, 0.253, 0.22, Vector3(2.05, 0.46, -0.82), CH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(2.05, 0.46, 0.82), 0.46, wheels)
	n = cyl(car, 0.253, 0.22, Vector3(2.05, 0.46, 0.82), CH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.75, 0.46, -0.82), 0.46, wheels)
	n = cyl(car, 0.253, 0.22, Vector3(-1.75, 0.46, -0.82), CH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.75, 0.46, 0.82), 0.46, wheels)
	n = cyl(car, 0.253, 0.22, Vector3(-1.75, 0.46, 0.82), CH)
	n.rotation_degrees = Vector3(90, 0, 0)
	box(car, Vector3(4.6, 0.5, 1.5), Vector3(0.0, 0.95, 0.0), B)
	box(car, Vector3(2.0, 0.62, 1.0), Vector3(1.85, 1.32, 0.0), B)
	box(car, Vector3(2.02, 0.03, 1.02), Vector3(1.85, 1.64, 0.0), CH)
	box(car, Vector3(0.12, 0.8, 0.86), Vector3(2.9, 1.3, 0.0), CH)
	box(car, Vector3(0.04, 0.66, 0.72), Vector3(2.95, 1.3, 0.0), BL)
	box(car, Vector3(0.08, 0.12, 0.08), Vector3(2.92, 1.78, 0.0), CH)
	box(car, Vector3(2.2, 1.0, 1.5), Vector3(-0.55, 1.7, 0.0), B2)
	box(car, Vector3(2.3, 0.08, 1.56), Vector3(-0.55, 2.22, 0.0), BL)
	n = box(car, Vector3(0.04, 0.5, 1.3), Vector3(0.58, 1.86, 0.0), GL)
	n.rotation.z = 0.06
	box(car, Vector3(1.8, 0.42, 1.52), Vector3(-0.55, 1.86, 0.0), GL)
	box(car, Vector3(0.5, 0.6, 1.2), Vector3(-1.95, 1.4, 0.0), BL)
	box(car, Vector3(0.12, 0.12, 1.7), Vector3(3.0, 0.65, 0.0), CH)
	box(car, Vector3(0.12, 0.12, 1.6), Vector3(-2.3, 0.65, 0.0), CH)
	n = sphere(car, 0.6, Vector3(2.05, 0.82, -0.82), B, true)
	n.scale = Vector3(1.25, 0.7, 0.5)
	n = sphere(car, 0.6, Vector3(-1.75, 0.82, -0.82), B, true)
	n.scale = Vector3(1.2, 0.7, 0.5)
	box(car, Vector3(2.6, 0.05, 0.32), Vector3(0.15, 0.6, -0.8856), BL)
	n = sphere(car, 0.6, Vector3(2.05, 0.82, 0.82), B, true)
	n.scale = Vector3(1.25, 0.7, 0.5)
	n = sphere(car, 0.6, Vector3(-1.75, 0.82, 0.82), B, true)
	n.scale = Vector3(1.2, 0.7, 0.5)
	box(car, Vector3(2.6, 0.05, 0.32), Vector3(0.15, 0.6, 0.8856), BL)
	n = cyl(car, 0.45, 0.2, Vector3(1.0, 0.95, 0.98), B)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.25, 0.22, Vector3(1.0, 0.95, 0.98), CH)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.16, 0.18, Vector3(2.75, 1.55, -0.55), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.13, 0.02, Vector3(2.85, 1.55, -0.55), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.08, 0.06), Vector3(-2.22, 1.05, -0.715), E2)
	n = cyl(car, 0.16, 0.18, Vector3(2.75, 1.55, 0.55), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.13, 0.02, Vector3(2.85, 1.55, 0.55), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.08, 0.06), Vector3(-2.22, 1.05, 0.715), E2)
	car.set_meta("wheels", wheels)
	return car


static func hispano_j12(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var glb := glb_car("hispano_j12", parent, p, rot_y, col, col2)
	if glb != null:
		return glb
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(2.15, 0.44, -0.8), 0.44, wheels)
	n = cyl(car, 0.242, 0.22, Vector3(2.15, 0.44, -0.8), CH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(2.15, 0.44, 0.8), 0.44, wheels)
	n = cyl(car, 0.242, 0.22, Vector3(2.15, 0.44, 0.8), CH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.6, 0.44, -0.8), 0.44, wheels)
	n = cyl(car, 0.242, 0.22, Vector3(-1.6, 0.44, -0.8), CH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.6, 0.44, 0.8), 0.44, wheels)
	n = cyl(car, 0.242, 0.22, Vector3(-1.6, 0.44, 0.8), CH)
	n.rotation_degrees = Vector3(90, 0, 0)
	box(car, Vector3(4.4, 0.45, 1.42), Vector3(0.0, 0.9, 0.0), B)
	box(car, Vector3(2.5, 0.55, 0.96), Vector3(1.75, 1.2, 0.0), B)
	box(car, Vector3(2.52, 0.03, 0.98), Vector3(1.75, 1.49, 0.0), CH)
	n = box(car, Vector3(0.1, 0.72, 0.82), Vector3(3.05, 1.2, 0.0), CH)
	n.rotation.z = -0.08
	n = box(car, Vector3(0.04, 0.6, 0.7), Vector3(3.1, 1.2, 0.0), BL)
	n.rotation.z = -0.08
	box(car, Vector3(0.1, 0.14, 0.04), Vector3(3.08, 1.62, 0.0), CH)
	box(car, Vector3(1.4, 0.55, 1.4), Vector3(-0.15, 1.4, 0.0), B2)
	n = box(car, Vector3(0.04, 0.42, 1.2), Vector3(0.6, 1.85, 0.0), GL)
	n.rotation.z = 0.15
	box(car, Vector3(1.0, 0.18, 1.3), Vector3(-0.2, 1.4, 0.0), LE)
	n = box(car, Vector3(1.2, 0.5, 1.3), Vector3(-1.45, 1.15, 0.0), B2)
	n.rotation.z = -0.35
	box(car, Vector3(0.12, 0.12, 1.6), Vector3(3.15, 0.62, 0.0), CH)
	n = sphere(car, 0.58, Vector3(2.15, 0.8, -0.8), B, true)
	n.scale = Vector3(1.3, 0.68, 0.5)
	n = sphere(car, 0.58, Vector3(-1.6, 0.8, -0.8), B, true)
	n.scale = Vector3(1.2, 0.68, 0.5)
	box(car, Vector3(2.2, 0.05, 0.3), Vector3(0.3, 0.58, -0.864), BL)
	n = sphere(car, 0.58, Vector3(2.15, 0.8, 0.8), B, true)
	n.scale = Vector3(1.3, 0.68, 0.5)
	n = sphere(car, 0.58, Vector3(-1.6, 0.8, 0.8), B, true)
	n.scale = Vector3(1.2, 0.68, 0.5)
	box(car, Vector3(2.2, 0.05, 0.3), Vector3(0.3, 0.58, 0.864), BL)
	n = cyl(car, 0.15, 0.16, Vector3(2.9, 1.45, -0.5), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.12, 0.02, Vector3(2.99, 1.45, -0.5), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.08, 0.06), Vector3(-2.05, 0.95, -0.5), E2)
	n = cyl(car, 0.15, 0.16, Vector3(2.9, 1.45, 0.5), CH)
	n.rotation_degrees = Vector3(0, 0, 90)
	n = cyl(car, 0.12, 0.02, Vector3(2.99, 1.45, 0.5), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.08, 0.06), Vector3(-2.05, 0.95, 0.5), E2)
	car.set_meta("wheels", wheels)
	return car


# la Bugatti du Parrain : le modèle low-poly fourni (assets/models/bugatti_atlantic.glb) ; repli sur la version en formes simples
const BUGATTI_GLB := "res://assets/models/bugatti_atlantic.glb"


static func bugatti_atlantic(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	if ResourceLoader.exists(BUGATTI_GLB):
		var ps = load(BUGATTI_GLB)
		if ps is PackedScene:
			var car := Node3D.new()
			car.position = p
			car.rotation.y = rot_y
			parent.add_child(car)
			var m: Node3D = ps.instantiate()
			m.rotation.y = PI            # le modèle regarde vers −x, nos voitures vers +x
			car.add_child(m)
			car.set_meta("wheels", [])
			return car
	return bugatti_atlantic_simple(parent, p, rot_y, col, col2)


static func bugatti_atlantic_simple(parent: Node3D, p: Vector3, rot_y: float, col: Color, col2 := Color(0.25, 0.12, 0.08)) -> Node3D:
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var B := metal(col, 0.2)
	B.metallic = 0.55
	var B2 := metal(col2, 0.25)
	B2.metallic = 0.5
	var BL := mat(Color(0.03, 0.03, 0.03), 0.4)
	var CH := metal(Color(0.9, 0.9, 0.86), 0.15)
	var GL := mat(Color(0.1, 0.14, 0.18), 0.05)
	var WH := mat(Color(0.92, 0.92, 0.88), 0.6)
	var LE := mat(Color(0.55, 0.35, 0.18), 0.7)
	var AR := metal(Color(0.32, 0.33, 0.34), 0.45)
	var E := emissive(Color(1, 0.92, 0.7), 1.2)
	var E2 := emissive(Color(1, 0.15, 0.1), 1.5)
	var wheels: Array = []
	var n: MeshInstance3D
	wheel(car, Vector3(1.38, 0.4, -0.68), 0.4, wheels)
	n = cyl(car, 0.32, 0.205, Vector3(1.38, 0.4, -0.68), AR)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.288, 0.21, Vector3(1.38, 0.4, -0.68), BL)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.08, 0.25, Vector3(1.38, 0.4, -0.68), CH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(1.38, 0.4, 0.68), 0.4, wheels)
	n = cyl(car, 0.32, 0.205, Vector3(1.38, 0.4, 0.68), AR)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.288, 0.21, Vector3(1.38, 0.4, 0.68), BL)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.08, 0.25, Vector3(1.38, 0.4, 0.68), CH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.45, 0.4, -0.68), 0.4, wheels)
	n = cyl(car, 0.32, 0.205, Vector3(-1.45, 0.4, -0.68), AR)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.288, 0.21, Vector3(-1.45, 0.4, -0.68), BL)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.08, 0.25, Vector3(-1.45, 0.4, -0.68), CH)
	n.rotation_degrees = Vector3(90, 0, 0)
	wheel(car, Vector3(-1.45, 0.4, 0.68), 0.4, wheels)
	n = cyl(car, 0.32, 0.205, Vector3(-1.45, 0.4, 0.68), AR)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.288, 0.21, Vector3(-1.45, 0.4, 0.68), BL)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = cyl(car, 0.08, 0.25, Vector3(-1.45, 0.4, 0.68), CH)
	n.rotation_degrees = Vector3(90, 0, 0)
	n = sphere(car, 1.0, Vector3(0.5, 0.68, 0.0), B)
	n.scale = Vector3(1.75, 0.3, 0.5)
	n = sphere(car, 1.0, Vector3(1.2, 0.9, 0.0), B)
	n.scale = Vector3(0.98, 0.32, 0.36)
	box(car, Vector3(0.035, 0.16, 0.012), Vector3(1.05, 0.93, -0.355), BL)
	box(car, Vector3(0.035, 0.16, 0.012), Vector3(1.05, 0.93, 0.355), BL)
	box(car, Vector3(0.035, 0.16, 0.012), Vector3(1.14, 0.93, -0.355), BL)
	box(car, Vector3(0.035, 0.16, 0.012), Vector3(1.14, 0.93, 0.355), BL)
	box(car, Vector3(0.035, 0.16, 0.012), Vector3(1.23, 0.93, -0.355), BL)
	box(car, Vector3(0.035, 0.16, 0.012), Vector3(1.23, 0.93, 0.355), BL)
	box(car, Vector3(0.035, 0.16, 0.012), Vector3(1.32, 0.93, -0.355), BL)
	box(car, Vector3(0.035, 0.16, 0.012), Vector3(1.32, 0.93, 0.355), BL)
	box(car, Vector3(0.035, 0.16, 0.012), Vector3(1.41, 0.93, -0.355), BL)
	box(car, Vector3(0.035, 0.16, 0.012), Vector3(1.41, 0.93, 0.355), BL)
	box(car, Vector3(0.035, 0.16, 0.012), Vector3(1.5, 0.93, -0.355), BL)
	box(car, Vector3(0.035, 0.16, 0.012), Vector3(1.5, 0.93, 0.355), BL)
	n = sphere(car, 1.0, Vector3(-0.6, 0.8, 0.0), B)
	n.scale = Vector3(1.3, 0.42, 0.58)
	n = sphere(car, 1.0, Vector3(-1.55, 0.8, 0.0), B)
	n.scale = Vector3(0.95, 0.5, 0.5)
	n.rotation.z = 0.28
	n = sphere(car, 1.0, Vector3(-0.38, 1.18, 0.0), GL)
	n.scale = Vector3(0.72, 0.26, 0.6)
	n = sphere(car, 1.0, Vector3(0.2, 1.12, 0.0), GL)
	n.scale = Vector3(0.25, 0.22, 0.5)
	n = sphere(car, 1.0, Vector3(-0.55, 1.24, 0.0), B)
	n.scale = Vector3(0.92, 0.3, 0.5)
	n = box(car, Vector3(0.2023, 0.06, 0.05), Vector3(0.24, 1.4262, 0.0), B2)
	n.rotation.z = -0.5
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(0.32, 1.4175, 0.0), CH)
	n = box(car, Vector3(0.187, 0.06, 0.05), Vector3(0.08, 1.4938, 0.0), B2)
	n.rotation.z = -0.291
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(0.16, 1.5048, 0.0), CH)
	n = box(car, Vector3(0.1828, 0.06, 0.05), Vector3(-0.08, 1.5328, 0.0), B2)
	n.rotation.z = -0.187
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(0.0, 1.5527, 0.0), CH)
	n = box(car, Vector3(0.181, 0.06, 0.05), Vector3(-0.24, 1.557, 0.0), B2)
	n.rotation.z = -0.113
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(-0.16, 1.583, 0.0), CH)
	n = box(car, Vector3(0.1802, 0.06, 0.05), Vector3(-0.4, 1.5702, 0.0), B2)
	n.rotation.z = -0.051
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(-0.32, 1.6011, 0.0), CH)
	n = box(car, Vector3(0.18, 0.06, 0.05), Vector3(-0.56, 1.5741, 0.0), B2)
	n.rotation.z = 0.003
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(-0.48, 1.6093, 0.0), CH)
	n = box(car, Vector3(0.1803, 0.06, 0.05), Vector3(-0.72, 1.5693, 0.0), B2)
	n.rotation.z = 0.057
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(-0.64, 1.6089, 0.0), CH)
	n = box(car, Vector3(0.1813, 0.06, 0.05), Vector3(-0.88, 1.5547, 0.0), B2)
	n.rotation.z = 0.125
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(-0.8, 1.5998, 0.0), CH)
	n = box(car, Vector3(0.1831, 0.06, 0.05), Vector3(-1.04, 1.5288, 0.0), B2)
	n.rotation.z = 0.195
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(-0.96, 1.5796, 0.0), CH)
	n = box(car, Vector3(0.188, 0.06, 0.05), Vector3(-1.2, 1.4874, 0.0), B2)
	n.rotation.z = 0.31
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(-1.12, 1.548, 0.0), CH)
	n = box(car, Vector3(0.2048, 0.06, 0.05), Vector3(-1.36, 1.4155, 0.0), B2)
	n.rotation.z = 0.524
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(-1.28, 1.4968, 0.0), CH)
	n = box(car, Vector3(0.1826, 0.06, 0.05), Vector3(-1.52, 1.3548, 0.0), B2)
	n.rotation.z = 0.179
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(-1.44, 1.4043, 0.0), CH)
	n = box(car, Vector3(0.186, 0.06, 0.05), Vector3(-1.68, 1.3182, 0.0), B2)
	n.rotation.z = 0.27
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(-1.6, 1.3753, 0.0), CH)
	n = box(car, Vector3(0.1914, 0.06, 0.05), Vector3(-1.84, 1.2653, 0.0), B2)
	n.rotation.z = 0.367
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(-1.76, 1.331, 0.0), CH)
	n = box(car, Vector3(0.2001, 0.06, 0.05), Vector3(-2.0, 1.1931, 0.0), B2)
	n.rotation.z = 0.477
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(-1.92, 1.2695, 0.0), CH)
	n = box(car, Vector3(0.2134, 0.06, 0.05), Vector3(-2.16, 1.0975, 0.0), B2)
	n.rotation.z = 0.596
	box(car, Vector3(0.025, 0.025, 0.065), Vector3(-2.08, 1.1868, 0.0), CH)
	n = sphere(car, 1.0, Vector3(1.38, 0.36, -0.68), B, true)
	n.scale = Vector3(0.85, 0.72, 0.3)
	n = sphere(car, 1.0, Vector3(0.0, 0.42, -0.6936), B)
	n.scale = Vector3(0.75, 0.1, 0.2)
	n = sphere(car, 1.0, Vector3(-1.42, 0.6, -0.6596), B)
	n.scale = Vector3(0.95, 0.54, 0.31)
	n.rotation.z = 0.1
	box(car, Vector3(0.1, 0.03, 0.05), Vector3(-0.2, 0.98, -0.5848), CH)
	n = sphere(car, 1.0, Vector3(1.38, 0.36, 0.68), B, true)
	n.scale = Vector3(0.85, 0.72, 0.3)
	n = sphere(car, 1.0, Vector3(0.0, 0.42, 0.6936), B)
	n.scale = Vector3(0.75, 0.1, 0.2)
	n = sphere(car, 1.0, Vector3(-1.42, 0.6, 0.6596), B)
	n.scale = Vector3(0.95, 0.54, 0.31)
	n.rotation.z = 0.1
	box(car, Vector3(0.1, 0.03, 0.05), Vector3(-0.2, 0.98, 0.5848), CH)
	n = sphere(car, 1.0, Vector3(2.0, 0.98, -0.44), CH)
	n.scale = Vector3(0.13, 0.15, 0.15)
	n = cyl(car, 0.12, 0.02, Vector3(2.13, 0.98, -0.44), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.2, 0.05), Vector3(1.98, 0.8, -0.44), CH)
	box(car, Vector3(0.04, 0.06, 0.07), Vector3(-2.45, 0.7, -0.264), E2)
	n = sphere(car, 1.0, Vector3(2.0, 0.98, 0.44), CH)
	n.scale = Vector3(0.13, 0.15, 0.15)
	n = cyl(car, 0.12, 0.02, Vector3(2.13, 0.98, 0.44), E)
	n.rotation_degrees = Vector3(0, 0, 90)
	box(car, Vector3(0.05, 0.2, 0.05), Vector3(1.98, 0.8, 0.44), CH)
	box(car, Vector3(0.04, 0.06, 0.07), Vector3(-2.45, 0.7, 0.264), E2)
	box(car, Vector3(0.05, 0.05, 0.9), Vector3(2.0, 0.74, 0.0), CH)
	n = sphere(car, 1.0, Vector3(2.18, 0.8, 0.0), CH)
	n.scale = Vector3(0.07, 0.46, 0.27)
	n = sphere(car, 1.0, Vector3(2.2, 0.81, 0.0), BL)
	n.scale = Vector3(0.07, 0.41, 0.22)
	box(car, Vector3(0.02, 0.62, 0.015), Vector3(2.26, 0.83, -0.15), CH)
	box(car, Vector3(0.02, 0.62, 0.015), Vector3(2.26, 0.83, -0.1), CH)
	box(car, Vector3(0.02, 0.62, 0.015), Vector3(2.26, 0.83, -0.05), CH)
	box(car, Vector3(0.02, 0.62, 0.015), Vector3(2.26, 0.83, 0.0), CH)
	box(car, Vector3(0.02, 0.62, 0.015), Vector3(2.26, 0.83, 0.05), CH)
	box(car, Vector3(0.02, 0.62, 0.015), Vector3(2.26, 0.83, 0.1), CH)
	box(car, Vector3(0.02, 0.62, 0.015), Vector3(2.26, 0.83, 0.15), CH)
	n = cyl(car, 0.035, 0.06, Vector3(2.14, 1.28, 0.0), CH)
	n = cyl(car, 0.05, 0.02, Vector3(2.27, 1.12, 0.0), E2)
	n.rotation_degrees = Vector3(0, 0, 90)
	car.set_meta("wheels", wheels)
	return car
