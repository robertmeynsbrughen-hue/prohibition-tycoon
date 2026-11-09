extends Node3D
## Prohibition Tycoon — prototype n°2
## Une rue de Chicago en 3D isométrique, le bar clandestin « Joe's » et son sous-sol :
## bureau (catalogue, production, personnel, stocks) et atelier de distillation.
## Tout est construit par le code : pas besoin de modèles 3D pour ce prototype.

const PERSON := preload("res://scripts/person.gd")

# ------------------------------------------------------------------ temps
var min_per_sec := 2.0          # minutes de jeu par seconde réelle (à x1)
var speed_mult := 1.0           # 0 = pause, 1, 2, 4
var game_min := 17.0 * 60.0     # on commence à 17 h
var day := 1

# ------------------------------------------------------------------ niveaux
const BASE_Y := -4.5            # altitude du sol du sous-sol
var view_level := 0             # 0 = rez-de-chaussée, 1 = sous-sol
var level0: Node3D              # la rue et le bar
var level1: Node3D              # le sous-sol
var build_root: Node3D          # où les fonctions _box / _cyl ajoutent les objets

# ------------------------------------------------------------------ économie
var money := 250.0
const SPIRITS := ["gin", "whisky"]
const SPIRIT_NAME := {"gin": "Gin", "whisky": "Whisky"}
const REF_PRICE := {"gin": 0.30, "whisky": 0.40}
var verres := {"gin": 60, "whisky": 60}          # verres disponibles (1 bouteille = 10 verres)
var prices := {"gin": 0.30, "whisky": 0.40}
var barmen := 1
var distillers := 0
const BARMAN_WAGE := 4.0
const DISTILLER_WAGE := 5.0
const RENT := 6.0
var is_open := true
var closed_until := -1.0
var heat := 0.0
var satisfaction := 0.7
var reputation := 1.0
var today := {"clients": 0, "verres": 0, "recette": 0.0, "partis": 0, "produit": 0}

# matières premières (en unités du catalogue)
var raw := {"sucre": 2, "mais": 0, "levure": 1, "genievre": 1, "charbon": 1, "bouteilles": 1}
const ITEMS := {
	"sucre":      {"nom": "Sac de sucre (25 kg)",            "prix": 3.0,  "info": "Base de tous les alcools"},
	"mais":       {"nom": "Sac de maïs (25 kg)",             "prix": 2.0,  "info": "Pour le whisky de maïs"},
	"levure":     {"nom": "Paquet de levure",                "prix": 0.5,  "info": "Fait fermenter le moût"},
	"genievre":   {"nom": "Sac de baies de genièvre",        "prix": 2.0,  "info": "Donne son goût au gin"},
	"charbon":    {"nom": "Sac de charbon",                  "prix": 1.0,  "info": "Chauffe l'alambic"},
	"bouteilles": {"nom": "Caisse de 12 bouteilles vides",   "prix": 1.2,  "info": "Pour mettre en bouteille"},
	"whisky_ca":  {"nom": "Caisse de whisky canadien (12)",  "prix": 30.0, "info": "Contrebande, prêt à servir"},
	"alambic":    {"nom": "Alambic en cuivre",               "prix": 60.0, "info": "Un poste de production de plus (4 max)"},
}
const RECIPES := {
	"gin":    {"nom": "Gin de baignoire", "duree": 120.0, "sortie": 12, "besoin": {"sucre": 2, "levure": 1, "genievre": 1, "charbon": 1, "bouteilles": 1}},
	"whisky": {"nom": "Whisky de maïs",   "duree": 180.0, "sortie": 12, "besoin": {"mais": 3, "sucre": 1, "levure": 1, "charbon": 1, "bouteilles": 1}},
}
var stills: Array = []          # [{recipe, running, t, auto, node, fire, label}]
const STILL_SLOTS := [Vector3(0.6, 0, -11.2), Vector3(3.6, 0, -11.2), Vector3(0.6, 0, -7.6), Vector3(3.6, 0, -7.6)]
var cart := {}                  # panier du catalogue

# ------------------------------------------------------------------ monde
var people: Array = []
var seats: Array = []
var order_queue: Array = []
var serving: Array = []
var barman_nodes: Array = []
var worker_nodes: Array = []
var trucks: Array = []
var cars: Array = []
var spawn_acc := 0.0
var car_acc := 0.0
var storage_node: Node3D
var storage_dirty := true
var areas0: Array = []
var areas1: Array = []

const STREET_Z := 0.6
const STREET_END := 46.0
const DOOR_X := 0.0
var door_front := Vector3(DOOR_X, 0, STREET_Z)
var door_in := Vector3(DOOR_X, 0, -2.2)

var window_lit_mat: StandardMaterial3D
var window_dark_mat: StandardMaterial3D
var neon_mats: Array = []
var lamps: Array = []

var sun: DirectionalLight3D
var moon: DirectionalLight3D
var env: Environment

# ------------------------------------------------------------------ caméra
var cam_pivot: Node3D
var cam: Camera3D
var cam_target_rot := 0.0
var cam_target_y := 0.0
var dragging := false

# ------------------------------------------------------------------ interface
var ui := {}
var banner_t := 0.0
var office_tab := "catalogue"


func _ready() -> void:
	randomize()
	get_viewport().physics_object_picking = true
	level0 = Node3D.new()
	level0.name = "RezDeChaussee"
	add_child(level0)
	level1 = Node3D.new()
	level1.name = "SousSol"
	add_child(level1)
	_build_environment()
	build_root = level0
	_build_street()
	_build_bar()
	build_root = level1
	_build_basement()
	build_root = level0
	_build_camera()
	_build_ui()
	_add_still()
	set_level(0)
	for i in 10:
		_spawn_passerby(true)
	show_banner("Chicago, 1930 — Descends au sous-sol (Tab) pour distiller tes premières bouteilles")


# ================================================================== OUTILS DE CONSTRUCTION

func _mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _metal(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.85
	m.roughness = 0.25
	return m


func _emissive(c: Color, energy := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node = null) -> MeshInstance3D:
	if parent == null:
		parent = build_root
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _cyl(r: float, h: float, pos: Vector3, mat: Material, parent: Node = null, r_top := -1.0) -> MeshInstance3D:
	if parent == null:
		parent = build_root
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r if r_top < 0.0 else r_top
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 16
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _sphere(r: float, pos: Vector3, mat: Material, parent: Node = null, hemi := false) -> MeshInstance3D:
	if parent == null:
		parent = build_root
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * (1.0 if hemi else 2.0)
	sm.is_hemisphere = hemi
	sm.radial_segments = 20
	sm.rings = 10
	mi.mesh = sm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _label(text: String, pos: Vector3, size := 48, col := Color(1, 0.9, 0.6), parent: Node = null) -> Label3D:
	if parent == null:
		parent = build_root
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = col
	l.outline_size = 10
	l.position = pos
	parent.add_child(l)
	return l


func _click_area(pos: Vector3, size: Vector3, cb: Callable, parent: Node = null) -> void:
	if parent == null:
		parent = build_root
	var a := Area3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	a.add_child(cs)
	a.position = pos
	parent.add_child(a)
	if level1.is_ancestor_of(a):
		areas1.append(a)
	else:
		areas0.append(a)
	a.input_ray_pickable = view_level == (1 if level1.is_ancestor_of(a) else 0)
	a.input_event.connect(func(_c, ev, _p, _n, _i):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			cb.call()
	)


# ================================================================== ENVIRONNEMENT ET RUE

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.6)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.15
	env.glow_hdr_threshold = 0.9
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 220.0
	add_child(sun)
	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.light_energy = 0.0
	moon.rotation_degrees = Vector3(-50, -30, 0)
	add_child(moon)
	window_lit_mat = _emissive(Color(1.0, 0.78, 0.4), 1.5)
	window_dark_mat = _mat(Color(0.12, 0.14, 0.2), 0.2)


func _build_street() -> void:
	_box(Vector3(120, 0.1, 60), Vector3(0, -0.06, 10), _mat(Color(0.13, 0.12, 0.12)))
	_box(Vector3(120, 0.2, 3.0), Vector3(0, 0.05, 0.4), _mat(Color(0.36, 0.33, 0.3)))
	_box(Vector3(120, 0.2, 3.0), Vector3(0, 0.05, 10.6), _mat(Color(0.36, 0.33, 0.3)))
	for z in [4.3, 5.7]:
		_box(Vector3(120, 0.03, 0.12), Vector3(0, 0.01, z), _mat(Color(0.45, 0.42, 0.4), 0.3))
	for mx in range(-56, 60, 6):
		_box(Vector3(2.5, 0.02, 0.15), Vector3(mx, 0.01, 7.4), _mat(Color(0.75, 0.68, 0.45)))
	var cols := [Color(0.42, 0.2, 0.15), Color(0.35, 0.28, 0.22), Color(0.3, 0.3, 0.32), Color(0.5, 0.42, 0.33), Color(0.25, 0.2, 0.18)]
	var x := -STREET_END
	while x < STREET_END:
		var w := randf_range(6.0, 10.0)
		if x < 6.5 and x + w > -6.5:
			x = 6.5
			continue
		var h := randf_range(6.0, 16.0)
		if x > 0.0 and x < 30.0:
			h = randf_range(3.2, 4.5)
		_building(x + w / 2.0, w - 0.3, h, cols[randi() % cols.size()])
		x += w
	x = -STREET_END
	while x < STREET_END:
		var w2 := randf_range(7.0, 11.0)
		_box(Vector3(w2 - 0.4, 1.2, 6), Vector3(x + w2 / 2.0, 0.6, 15.5), _mat(Color(0.28, 0.24, 0.2)))
		x += w2
	for lx in range(-42, 46, 12):
		_lamp(Vector3(lx, 0, 1.7))
		_lamp(Vector3(lx + 6, 0, 9.3))
	_sedan(Vector3(-14, 0, 9.0), Color(0.08, 0.08, 0.08), 0.0, level0)
	_sedan(Vector3(18, 0, 9.0), Color(0.3, 0.1, 0.08), 0.0, level0)
	_truck(Vector3(-26, 0, 9.0), 0.0, level0, false)


func _building(cx: float, w: float, h: float, col: Color) -> void:
	var depth := 10.0
	var front_z := -1.2
	_box(Vector3(w, h, depth), Vector3(cx, h / 2.0, front_z - depth / 2.0), _mat(col))
	_box(Vector3(w + 0.3, 0.35, depth + 0.3), Vector3(cx, h + 0.15, front_z - depth / 2.0), _mat(col.darkened(0.35)))
	var floors := int((h - 1.5) / 2.6)
	var ncols := int(w / 1.8)
	for f in floors:
		for c in ncols:
			var wx := cx - w / 2.0 + (c + 0.5) * w / ncols
			_box(Vector3(0.8, 1.2, 0.06), Vector3(wx, 2.4 + f * 2.6, front_z + 0.02), window_lit_mat if randf() < 0.45 else window_dark_mat)
	_box(Vector3(w * 0.7, 1.4, 0.06), Vector3(cx, 0.95, front_z + 0.03), window_lit_mat if randf() < 0.6 else window_dark_mat)


func _lamp(p: Vector3) -> void:
	_cyl(0.07, 4.2, p + Vector3(0, 2.1, 0), _mat(Color(0.08, 0.08, 0.08), 0.4))
	var bulb := _cyl(0.22, 0.4, p + Vector3(0, 4.3, 0), _emissive(Color(1.0, 0.85, 0.55), 2.5))
	var l := OmniLight3D.new()
	l.position = p + Vector3(0, 4.0, 0)
	l.omni_range = 8.0
	l.light_color = Color(1.0, 0.8, 0.5)
	l.light_energy = 0.0
	level0.add_child(l)
	lamps.append({"light": l, "bulb": bulb})


# ================================================================== VÉHICULES D'ÉPOQUE

func _wheel(parent: Node3D, pos: Vector3, r: float, wheels: Array) -> void:
	# roue à rayons façon années 30 : pneu, jante, 8 rayons et enjoliveur chromé
	var pivot := Node3D.new()
	pivot.position = pos
	parent.add_child(pivot)
	var tire := _cyl(r, 0.2, Vector3.ZERO, _mat(Color(0.04, 0.04, 0.04), 0.95), pivot)
	tire.rotation_degrees = Vector3(90, 0, 0)
	var rim := _cyl(r * 0.72, 0.22, Vector3.ZERO, _mat(Color(0.12, 0.12, 0.12), 0.6), pivot)
	rim.rotation_degrees = Vector3(90, 0, 0)
	for i in 8:
		var spoke := _box(Vector3(r * 1.3, 0.035, 0.24), Vector3.ZERO, _metal(Color(0.75, 0.75, 0.72)), pivot)
		spoke.rotation.z = i * PI / 8.0
	var hub := _cyl(r * 0.22, 0.26, Vector3.ZERO, _metal(Color(0.85, 0.85, 0.8)), pivot)
	hub.rotation_degrees = Vector3(90, 0, 0)
	wheels.append(pivot)


func _fender(parent: Node3D, pos: Vector3, length: float, mat: Material) -> void:
	# aile bombée : demi-sphère étirée au-dessus de la roue
	var f := _sphere(0.5, pos, mat, parent, true)
	f.scale = Vector3(length, 0.9, 0.62)


func _front_end(car: Node3D, x: float, body: Material, chrome: Material) -> void:
	# calandre chromée verticale, phares ronds sur barre, pare-chocs
	_box(Vector3(0.14, 0.82, 0.92), Vector3(x, 1.02, 0), chrome, car)
	_box(Vector3(0.05, 0.66, 0.74), Vector3(x + 0.06, 1.02, 0), _mat(Color(0.08, 0.08, 0.08), 0.5), car)
	for i in 7:
		_box(Vector3(0.06, 0.64, 0.025), Vector3(x + 0.08, 1.02, -0.3 + i * 0.1), chrome, car)
	_cyl(0.06, 0.12, Vector3(x + 0.02, 1.48, 0), chrome, car)                      # bouchon de radiateur
	_box(Vector3(0.05, 0.05, 1.2), Vector3(x + 0.12, 1.2, 0), chrome, car)         # barre des phares
	for z in [-0.58, 0.58]:
		var lamp := _cyl(0.15, 0.16, Vector3(x + 0.18, 1.28, z), chrome, car)
		lamp.rotation_degrees = Vector3(0, 0, 90)
		var glass := _cyl(0.12, 0.02, Vector3(x + 0.27, 1.28, z), _emissive(Color(1, 0.92, 0.7), 1.2), car)
		glass.rotation_degrees = Vector3(0, 0, 90)
	_box(Vector3(0.1, 0.1, 1.75), Vector3(x + 0.3, 0.52, 0), chrome, car)           # pare-chocs
	for z2 in [-0.6, 0.6]:
		_box(Vector3(0.22, 0.05, 0.05), Vector3(x + 0.18, 0.52, z2), chrome, car)


func _sedan(p: Vector3, col: Color, rot_y: float, parent: Node3D) -> Node3D:
	# berline type Ford Model A (1928-1931)
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var body := _metal(col)
	body.metallic = 0.4
	body.roughness = 0.35
	var black := _mat(Color(0.03, 0.03, 0.03), 0.4)
	var chrome := _metal(Color(0.85, 0.85, 0.82))
	var glass := _mat(Color(0.12, 0.17, 0.22), 0.05)
	var wheels: Array = []
	for wx in [1.35, -1.3]:
		for wz in [-0.74, 0.74]:
			_wheel(car, Vector3(wx, 0.38, wz), 0.38, wheels)
	_box(Vector3(3.0, 0.5, 1.36), Vector3(-0.15, 0.88, 0), body, car)                # caisse
	_box(Vector3(1.25, 0.52, 0.96), Vector3(1.5, 1.0, 0), body, car)                 # capot
	for i in 4:
		_box(Vector3(0.5, 0.03, 0.02), Vector3(1.55, 0.95 + i * 0.07, 0.49), black, car)   # ouïes du capot
		_box(Vector3(0.5, 0.03, 0.02), Vector3(1.55, 0.95 + i * 0.07, -0.49), black, car)
	_box(Vector3(1.8, 0.82, 1.32), Vector3(-0.45, 1.53, 0), body, car)               # habitacle
	_box(Vector3(1.98, 0.07, 1.44), Vector3(-0.45, 1.97, 0), black, car)             # toit
	_box(Vector3(0.6, 0.48, 1.34), Vector3(-0.85, 1.58, 0), glass, car)              # vitres arrière
	_box(Vector3(0.6, 0.48, 1.34), Vector3(0.0, 1.58, 0), glass, car)                # vitres avant
	_box(Vector3(0.04, 0.5, 1.15), Vector3(0.47, 1.6, 0), glass, car)                # pare-brise vertical
	_box(Vector3(0.05, 0.05, 1.36), Vector3(0.47, 1.87, 0), black, car)              # visière
	_front_end(car, 2.13, body, chrome)
	_box(Vector3(0.45, 0.55, 1.1), Vector3(-1.85, 0.95, 0), body, car)               # malle arrière
	var spare := _cyl(0.36, 0.16, Vector3(-2.18, 1.0, 0), black, car)                # roue de secours
	spare.rotation_degrees = Vector3(0, 0, 90)
	var spare_hub := _cyl(0.12, 0.18, Vector3(-2.2, 1.0, 0), chrome, car)
	spare_hub.rotation_degrees = Vector3(0, 0, 90)
	_box(Vector3(0.08, 0.08, 1.6), Vector3(-2.32, 0.55, 0), chrome, car)             # pare-chocs arrière
	for z3 in [-0.86, 0.86]:
		_box(Vector3(1.6, 0.05, 0.24), Vector3(0.05, 0.5, z3), black, car)           # marchepieds
	for fx in [[1.35, 1.25], [-1.3, 1.0]]:
		for fz in [-0.74, 0.74]:
			_fender(car, Vector3(fx[0], 0.62, fz), fx[1], black)
	for z4 in [-0.56, 0.56]:
		_box(Vector3(0.05, 0.08, 0.06), Vector3(-2.12, 0.98, z4), _emissive(Color(1, 0.15, 0.1), 1.5), car)  # feux
	car.set_meta("wheels", wheels)
	return car


func _truck(p: Vector3, rot_y: float, parent: Node3D, loaded: bool) -> Node3D:
	# camion plateau type Ford Model AA, ridelles en bois
	var car := Node3D.new()
	car.position = p
	car.rotation.y = rot_y
	parent.add_child(car)
	var body := _metal(Color(0.16, 0.22, 0.16))
	body.metallic = 0.3
	body.roughness = 0.5
	var black := _mat(Color(0.03, 0.03, 0.03), 0.4)
	var chrome := _metal(Color(0.85, 0.85, 0.82))
	var wood := _mat(Color(0.45, 0.32, 0.18))
	var wheels: Array = []
	_wheel(car, Vector3(1.6, 0.4, -0.76), 0.4, wheels)
	_wheel(car, Vector3(1.6, 0.4, 0.76), 0.4, wheels)
	for wz in [-0.82, -0.6, 0.6, 0.82]:
		_wheel(car, Vector3(-1.5, 0.4, wz), 0.4, wheels)                              # roues jumelées
	_box(Vector3(3.8, 0.18, 1.0), Vector3(0.0, 0.62, 0), black, car)                  # châssis
	_box(Vector3(1.1, 0.52, 0.94), Vector3(1.8, 1.02, 0), body, car)                  # capot
	_box(Vector3(1.0, 1.15, 1.4), Vector3(0.75, 1.42, 0), body, car)                  # cabine
	_box(Vector3(1.08, 0.07, 1.5), Vector3(0.75, 2.02, 0), black, car)
	_box(Vector3(0.5, 0.5, 1.42), Vector3(0.82, 1.6, 0), _mat(Color(0.12, 0.17, 0.22), 0.05), car)
	_front_end(car, 2.38, body, chrome)
	for fz in [-0.76, 0.76]:
		_fender(car, Vector3(1.6, 0.66, fz), 1.15, black)
	_box(Vector3(2.6, 0.1, 1.7), Vector3(-1.1, 0.96, 0), wood, car)                   # plateau
	for i in 6:
		var sx := -2.3 + i * 0.48
		for z in [-0.83, 0.83]:
			_box(Vector3(0.06, 0.65, 0.06), Vector3(sx, 1.3, z), wood, car)           # ridelles
	for z2 in [-0.83, 0.83]:
		_box(Vector3(2.6, 0.06, 0.05), Vector3(-1.1, 1.58, z2), wood, car)
		_box(Vector3(2.6, 0.06, 0.05), Vector3(-1.1, 1.25, z2), wood, car)
	_box(Vector3(0.05, 0.65, 1.7), Vector3(-2.4, 1.3, 0), wood, car)
	if loaded:
		for i in 6:
			_box(Vector3(0.6, 0.45, 0.6), Vector3(-2.0 + (i % 3) * 0.7, 1.24, -0.38 + (i / 3) * 0.76), _mat(Color(0.55, 0.4, 0.22)), car)
		_cyl(0.3, 0.7, Vector3(-0.3, 1.36, 0.4), wood, car)
	car.set_meta("wheels", wheels)
	return car


func _spin_wheels(car: Node3D, dist: float) -> void:
	if car.has_meta("wheels"):
		for w in car.get_meta("wheels"):
			w.rotation.z -= dist / 0.39


# ================================================================== LE BAR (REZ-DE-CHAUSSÉE)

func _build_bar() -> void:
	var wall := _mat(Color(0.45, 0.22, 0.16))
	var low := _mat(Color(0.32, 0.16, 0.12))
	_box(Vector3(12, 0.1, 12), Vector3(0, 0.05, -7), _mat(Color(0.35, 0.22, 0.12), 0.6))
	for i in 12:
		_box(Vector3(0.04, 0.11, 12), Vector3(-5.5 + i, 0.06, -7), _mat(Color(0.25, 0.15, 0.08)))
	_box(Vector3(12, 4, 0.3), Vector3(0, 2, -13), wall)
	_box(Vector3(0.3, 4, 12), Vector3(-6, 2, -7), wall)
	_box(Vector3(0.3, 0.6, 12), Vector3(6, 0.3, -7), low)
	_box(Vector3(5.2, 0.6, 0.3), Vector3(-3.4, 0.3, -1), low)
	_box(Vector3(5.2, 0.6, 0.3), Vector3(3.4, 0.3, -1), low)
	_box(Vector3(0.15, 3.2, 0.15), Vector3(-0.8, 1.6, -1), low)
	_box(Vector3(0.15, 3.2, 0.15), Vector3(0.8, 1.6, -1), low)
	_box(Vector3(7, 1.1, 0.9), Vector3(-2, 0.55, -10.6), _mat(Color(0.3, 0.17, 0.08), 0.5))
	_box(Vector3(7.1, 0.08, 1.0), Vector3(-2, 1.12, -10.6), _mat(Color(0.15, 0.1, 0.05), 0.3))
	for s in 3:
		_box(Vector3(7, 0.06, 0.4), Vector3(-2, 1.6 + s * 0.6, -12.7), _mat(Color(0.25, 0.15, 0.08)))
		for b in 16:
			var c: Color = [Color(0.6, 0.35, 0.1), Color(0.2, 0.45, 0.2), Color(0.75, 0.75, 0.7)][randi() % 3]
			_cyl(0.06, 0.32, Vector3(-5.2 + b * 0.42, 1.8 + s * 0.6, -12.7), _emissive(c, 0.35))
	for i in 5:
		var sx := -4.8 + i * 1.3
		_cyl(0.22, 0.08, Vector3(sx, 0.75, -9.7), _mat(Color(0.5, 0.1, 0.08), 0.5))
		_cyl(0.05, 0.75, Vector3(sx, 0.37, -9.7), _mat(Color(0.2, 0.2, 0.2), 0.3))
		seats.append({"pos": Vector3(sx, 0, -9.3), "taken": null})
	var tables := [Vector3(-3.5, 0, -6.2), Vector3(0.5, 0, -6.2), Vector3(3.2, 0, -8.8), Vector3(1.8, 0, -3.6), Vector3(-3.5, 0, -3.2)]
	for t in tables:
		_cyl(0.55, 0.06, t + Vector3(0, 0.8, 0), _mat(Color(0.3, 0.18, 0.1), 0.5))
		_cyl(0.07, 0.8, t + Vector3(0, 0.4, 0), _mat(Color(0.15, 0.1, 0.05)))
		_cyl(0.06, 0.25, t + Vector3(0.1, 0.95, 0), _emissive(Color(1, 0.8, 0.4), 0.6))
		for side in [-1.0, 1.0]:
			var sp: Vector3 = t + Vector3(side * 0.9, 0, 0)
			_cyl(0.2, 0.5, sp + Vector3(0, 0.25, 0), _mat(Color(0.35, 0.2, 0.1)))
			seats.append({"pos": sp, "taken": null})
	_box(Vector3(1.6, 1.3, 0.7), Vector3(4.6, 0.65, -12.3), _mat(Color(0.05, 0.05, 0.05), 0.2))
	_box(Vector3(1.0, 1.6, 0.6), Vector3(-5.3, 0.8, -1.9), _emissive(Color(0.9, 0.4, 0.15), 0.8))
	for lp in [Vector3(-2, 3.2, -9), Vector3(2.5, 3.2, -5)]:
		var l := OmniLight3D.new()
		l.position = lp
		l.omni_range = 7.0
		l.light_color = Color(1.0, 0.7, 0.4)
		l.light_energy = 1.4
		level0.add_child(l)
		_cyl(0.25, 0.15, lp + Vector3(0, 0.2, 0), _emissive(Color(1, 0.75, 0.4), 2.0))
	# trappe et escalier vers le sous-sol (coin est)
	_box(Vector3(1.4, 0.12, 2.6), Vector3(4.9, 0.06, -5.3), _mat(Color(0.02, 0.02, 0.02)))
	for i in 5:
		_box(Vector3(1.2, 0.08, 0.4), Vector3(4.9, -0.05 - i * 0.3, -4.3 - i * 0.45), _mat(Color(0.3, 0.2, 0.1)))
	_box(Vector3(0.06, 0.9, 2.6), Vector3(4.15, 0.45, -5.3), _mat(Color(0.2, 0.12, 0.06)))
	_label("▼ Sous-sol", Vector3(4.9, 1.4, -5.3), 36, Color(0.9, 0.8, 0.5))
	_click_area(Vector3(4.9, 0.6, -5.3), Vector3(1.6, 1.4, 2.8), func(): set_level(1))
	# enseigne néon
	_box(Vector3(3.6, 1.0, 0.1), Vector3(0, 3.6, -1), _mat(Color(0.05, 0.03, 0.03)))
	var neon_sign := Label3D.new()
	neon_sign.text = "JOE'S"
	neon_sign.font_size = 140
	neon_sign.pixel_size = 0.006
	neon_sign.position = Vector3(0, 3.6, -0.9)
	neon_sign.modulate = Color(2.4, 0.5, 0.4)
	level0.add_child(neon_sign)
	neon_mats.append(neon_sign)
	_update_staff()


# ================================================================== LE SOUS-SOL

func _build_basement() -> void:
	var y := BASE_Y
	var stone := _mat(Color(0.33, 0.32, 0.3))
	var stone_low := _mat(Color(0.26, 0.25, 0.24))
	_box(Vector3(12.4, 0.2, 12.4), Vector3(0, y - 0.1, -7), _mat(Color(0.22, 0.21, 0.2), 0.95))   # dalle
	for i in 6:
		_box(Vector3(12.2, 0.01, 0.03), Vector3(0, y + 0.005, -12 + i * 2.0), _mat(Color(0.15, 0.15, 0.15)))
	_box(Vector3(12.4, 3.6, 0.4), Vector3(0, y + 1.8, -13.2), stone)        # mur du fond
	_box(Vector3(0.4, 3.6, 12.4), Vector3(-6.2, y + 1.8, -7), stone)        # mur ouest
	_box(Vector3(0.4, 0.5, 12.4), Vector3(6.2, y + 0.25, -7), stone_low)    # mur est (coupé)
	_box(Vector3(12.4, 0.5, 0.4), Vector3(0, y + 0.25, -0.8), stone_low)    # mur avant (coupé)
	for px in [-1.5, 2.1]:
		_box(Vector3(0.35, 3.6, 0.35), Vector3(px, y + 1.8, -6.2), _mat(Color(0.4, 0.38, 0.35)))    # piliers
	for bz in [-11.0, -7.0, -3.0]:
		_box(Vector3(12.0, 0.25, 0.3), Vector3(0, y + 3.5, bz), _mat(Color(0.3, 0.2, 0.12)))         # poutres

	# ---------- le bureau (coin nord-ouest)
	_box(Vector3(0.12, 1.2, 5.4), Vector3(-1.6, y + 0.6, -10.4), _mat(Color(0.35, 0.22, 0.12)))    # cloison basse
	_box(Vector3(0.06, 1.0, 5.4), Vector3(-1.6, y + 1.7, -10.4), _mat(Color(0.7, 0.75, 0.75, 0.35), 0.05))
	_box(Vector3(4.2, 0.02, 4.8), Vector3(-3.9, y + 0.01, -10.5), _mat(Color(0.45, 0.08, 0.08)))    # tapis
	_box(Vector3(2.0, 0.08, 1.0), Vector3(-3.8, y + 0.85, -10.6), _mat(Color(0.32, 0.18, 0.08), 0.4))  # bureau
	for dx in [-0.85, 0.85]:
		_box(Vector3(0.3, 0.8, 0.9), Vector3(-3.8 + dx, y + 0.4, -10.6), _mat(Color(0.28, 0.16, 0.07)))
	_box(Vector3(0.5, 0.06, 0.35), Vector3(-4.2, y + 0.9, -10.5), _mat(Color(0.9, 0.85, 0.75)))       # registre
	_cyl(0.06, 0.3, Vector3(-3.2, y + 1.04, -10.8), _metal(Color(0.7, 0.6, 0.3)))                     # lampe
	_sphere(0.16, Vector3(-3.2, y + 1.2, -10.8), _emissive(Color(0.2, 0.8, 0.3), 0.8), null, true)
	_box(Vector3(0.2, 0.1, 0.25), Vector3(-4.5, y + 0.94, -10.9), _mat(Color(0.05, 0.05, 0.05), 0.3))  # téléphone
	_box(Vector3(0.6, 0.06, 0.6), Vector3(-3.8, y + 0.55, -9.7), _mat(Color(0.35, 0.08, 0.06)))       # fauteuil
	_box(Vector3(0.6, 0.7, 0.08), Vector3(-3.8, y + 0.9, -9.4), _mat(Color(0.35, 0.08, 0.06)))
	_box(Vector3(0.9, 1.1, 0.8), Vector3(-5.5, y + 0.55, -12.5), _metal(Color(0.25, 0.27, 0.3)))     # coffre-fort
	var dial := _cyl(0.15, 0.05, Vector3(-5.5, y + 0.65, -12.08), _metal(Color(0.8, 0.7, 0.3)))
	dial.rotation_degrees = Vector3(90, 0, 0)
	_box(Vector3(0.7, 1.5, 0.6), Vector3(-2.3, y + 0.75, -12.6), _mat(Color(0.3, 0.32, 0.3), 0.6))    # classeur
	var ol := OmniLight3D.new()
	ol.position = Vector3(-3.6, y + 2.6, -10.4)
	ol.omni_range = 5.5
	ol.light_color = Color(1.0, 0.8, 0.5)
	ol.light_energy = 1.5
	level1.add_child(ol)
	_label("BUREAU", Vector3(-3.8, y + 2.4, -10.6), 44, Color(1, 0.85, 0.5))
	_click_area(Vector3(-3.8, y + 0.8, -10.5), Vector3(3.0, 1.8, 2.4), func(): open_office("catalogue"))

	# ---------- l'atelier : établi d'embouteillage et étagère des bouteilles pleines
	_box(Vector3(2.4, 0.9, 0.8), Vector3(2.0, y + 0.45, -3.2), _mat(Color(0.4, 0.28, 0.15)))
	for i in 8:
		_cyl(0.05, 0.3, Vector3(1.0 + i * 0.28, y + 1.05, -3.2), _mat(Color(0.3, 0.5, 0.3, 0.8), 0.1))
	_box(Vector3(0.5, 2.2, 3.0), Vector3(5.6, y + 1.1, -9.0), _mat(Color(0.3, 0.2, 0.1)))             # étagère
	_label("ATELIER", Vector3(2.2, y + 3.0, -9.3), 44, Color(1, 0.85, 0.5))
	var wl := OmniLight3D.new()
	wl.position = Vector3(2.2, y + 3.0, -8.0)
	wl.omni_range = 8.0
	wl.light_color = Color(1.0, 0.75, 0.45)
	wl.light_energy = 1.6
	level1.add_child(wl)

	# ---------- stockage des matières premières (coin sud-ouest)
	_label("RÉSERVE", Vector3(-3.9, y + 2.4, -4.2), 40, Color(0.9, 0.8, 0.5))
	storage_node = Node3D.new()
	level1.add_child(storage_node)

	# ---------- escalier qui remonte
	for i in 8:
		_box(Vector3(1.2, 0.2, 0.42), Vector3(4.9, y + 0.1 + i * 0.5, -1.6 - i * 0.42), _mat(Color(0.3, 0.2, 0.1)))
	_label("▲ Bar", Vector3(4.9, y + 1.6, -2.6), 36, Color(0.9, 0.8, 0.5))
	_click_area(Vector3(4.9, y + 1.0, -2.8), Vector3(1.6, 2.0, 3.0), func(): set_level(0))


func _rebuild_storage() -> void:
	storage_dirty = false
	for c in storage_node.get_children():
		c.queue_free()
	var y := BASE_Y
	var looks := {
		"sucre": [Color(0.92, 0.9, 0.85), "sac"], "mais": [Color(0.85, 0.7, 0.3), "sac"], "genievre": [Color(0.3, 0.35, 0.55), "sac"],
		"charbon": [Color(0.1, 0.1, 0.1), "sac"], "levure": [Color(0.8, 0.75, 0.6), "boite"], "bouteilles": [Color(0.55, 0.42, 0.25), "caisse"]}
	var col := 0
	for k in looks:
		var n: int = mini(raw[k], 9)
		for i in n:
			var x := -5.4 + col * 0.75
			var z := -1.8 - (i % 3) * 0.75
			var h := float(i / 3) * 0.42
			var c: Color = looks[k][0]
			if looks[k][1] == "sac":
				var s := _sphere(0.3, Vector3(x, y + 0.22 + h, z), _mat(c), storage_node)
				s.scale = Vector3(1.0, 0.7, 0.8)
			elif looks[k][1] == "boite":
				_box(Vector3(0.35, 0.25, 0.35), Vector3(x, y + 0.13 + h * 0.6, z), _mat(c), storage_node)
			else:
				_box(Vector3(0.6, 0.38, 0.5), Vector3(x, y + 0.19 + h, z), _mat(c), storage_node)
		col += 1
	# bouteilles pleines sur l'étagère
	var full := 0
	for sp in SPIRITS:
		full += int(verres[sp] / 10)
	for i in mini(full, 60):
		var bc := Color(0.75, 0.75, 0.7) if i % 2 == 0 else Color(0.6, 0.35, 0.1)
		_cyl(0.05, 0.3, Vector3(5.45, y + 0.4 + (i / 15) * 0.5, -10.3 + (i % 15) * 0.18), _emissive(bc, 0.2), storage_node)


# ------------------------------------------------------------------ alambics

func _add_still() -> void:
	if stills.size() >= STILL_SLOTS.size():
		return
	var slot: Vector3 = STILL_SLOTS[stills.size()]
	var y := BASE_Y
	var root := Node3D.new()
	root.position = Vector3(slot.x, y, slot.z)
	level1.add_child(root)
	var copper := _metal(Color(0.78, 0.45, 0.25))
	_box(Vector3(1.1, 0.5, 1.1), Vector3(0, 0.25, 0), _mat(Color(0.2, 0.18, 0.16)), root)          # foyer en briques
	var fire := _box(Vector3(0.5, 0.25, 0.05), Vector3(0, 0.22, 0.56), _emissive(Color(1, 0.45, 0.1), 0.0), root)
	_cyl(0.5, 0.9, Vector3(0, 0.95, 0), copper, root)                                                # cuve
	_sphere(0.5, Vector3(0, 1.4, 0), copper, root, true)                                             # dôme
	_cyl(0.08, 0.6, Vector3(0, 2.05, 0), copper, root)                                               # col de cygne
	var pipe := _cyl(0.06, 1.2, Vector3(0.55, 2.2, 0), copper, root)
	pipe.rotation_degrees = Vector3(0, 0, 70)
	_cyl(0.32, 1.1, Vector3(1.15, 0.85, 0), _mat(Color(0.4, 0.28, 0.16)), root)                    # tonneau refroidisseur
	for i in 4:
		var coil := _cyl(0.34, 0.05, Vector3(1.15, 0.5 + i * 0.25, 0), copper, root)
		coil.scale = Vector3(1.02, 1, 1.02)
	_cyl(0.12, 0.22, Vector3(1.15, 0.11, 0.42), _mat(Color(0.3, 0.5, 0.3, 0.8), 0.1), root)         # bocal de récupération
	var lbl := _label("", Vector3(0.3, 2.9, 0), 40, Color(1, 0.9, 0.6), root)
	var st := {"recipe": "gin", "running": false, "t": 0.0, "auto": true, "node": root, "fire": fire, "label": lbl}
	stills.append(st)
	var idx := stills.size() - 1
	_click_area(Vector3(0.5, 1.0, 0), Vector3(2.2, 2.2, 1.4), func(): open_office("production"), root)
	_update_still_label(idx)


func _missing_for(recipe: String) -> Array:
	var miss := []
	var need: Dictionary = RECIPES[recipe]["besoin"]
	for k in need:
		if raw[k] < need[k]:
			miss.append("%s (%d/%d)" % [ITEMS[k]["nom"], raw[k], need[k]])
	return miss


func start_still(i: int) -> bool:
	var st: Dictionary = stills[i]
	if st["running"]:
		return false
	if not _missing_for(st["recipe"]).is_empty():
		return false
	var need: Dictionary = RECIPES[st["recipe"]]["besoin"]
	for k in need:
		raw[k] -= need[k]
	st["running"] = true
	st["t"] = 0.0
	storage_dirty = true
	return true


func _production(gdt: float) -> void:
	var capacity := distillers * 2          # un distillateur s'occupe de deux alambics
	var active := 0
	for i in stills.size():
		var st: Dictionary = stills[i]
		if not st["running"] and st["auto"] and active < capacity:
			start_still(i)
		if st["running"]:
			active += 1
			if active <= capacity:
				st["t"] += gdt
				heat = minf(100.0, heat + gdt * 0.01)
				var r: Dictionary = RECIPES[st["recipe"]]
				if st["t"] >= r["duree"]:
					st["running"] = false
					verres[st["recipe"]] += int(r["sortie"]) * 10
					today["produit"] += int(r["sortie"])
					storage_dirty = true
					if view_level == 1:
						_float_text(st["node"].global_position + Vector3(0, 3.2, 0), "+%d bouteilles de %s" % [r["sortie"], SPIRIT_NAME[st["recipe"]].to_lower()], Color(0.6, 1, 0.5))
					else:
						show_banner("Production terminée : %d bouteilles de %s" % [r["sortie"], SPIRIT_NAME[st["recipe"]].to_lower()])
		var on: bool = st["running"] and active <= capacity
		var fm: StandardMaterial3D = st["fire"].material_override
		fm.emission_energy_multiplier = (2.5 + randf() * 1.5) if on else 0.0
		_update_still_label(i)


func _update_still_label(i: int) -> void:
	var st: Dictionary = stills[i]
	var r: Dictionary = RECIPES[st["recipe"]]
	var txt := ""
	if st["running"]:
		txt = "%s · %d %%" % [r["nom"], int(st["t"] / r["duree"] * 100.0)]
		if distillers * 2 < _running_index(i) + 1:
			txt += "\n(pas de distillateur)"
	else:
		var miss := _missing_for(st["recipe"])
		txt = "%s · à l'arrêt" % r["nom"] if miss.is_empty() else "%s · il manque des ingrédients" % r["nom"]
	st["label"].text = txt


func _running_index(i: int) -> int:
	var n := 0
	for j in i:
		if stills[j]["running"]:
			n += 1
	return n


# ------------------------------------------------------------------ personnel

func _update_staff() -> void:
	while barman_nodes.size() < barmen:
		var b = PERSON.new()
		level0.add_child(b)
		b.setup(self, "barman", Color(0.92, 0.9, 0.85), Color(0.1, 0.1, 0.1), false)
		b.state = "idle"
		b.position = Vector3(-4.5 + barman_nodes.size() * 2.0, 0, -11.6)
		barman_nodes.append(b)
	while barman_nodes.size() > barmen:
		barman_nodes.pop_back().queue_free()
	while worker_nodes.size() < distillers:
		var w = PERSON.new()
		level1.add_child(w)
		w.setup(self, "ouvrier", Color(0.35, 0.3, 0.22), Color(0.25, 0.2, 0.15), true)
		w.state = "work"
		w.position = Vector3(2.0, BASE_Y, -5.0)
		worker_nodes.append({"node": w, "t": 0.0})
	while worker_nodes.size() > distillers:
		worker_nodes.pop_back()["node"].queue_free()


func _workers(dt: float) -> void:
	for wd in worker_nodes:
		var w = wd["node"]
		if w.path.is_empty():
			wd["t"] -= dt
			if wd["t"] <= 0.0:
				wd["t"] = randf_range(3.0, 7.0)
				var spots := []
				for st in stills:
					var sp: Vector3 = st["node"].position + Vector3(0.0, 0, 1.0)
					spots.append(sp)
				spots.append(Vector3(2.0, BASE_Y, -2.6))
				w.go([spots[randi() % spots.size()] + Vector3(randf_range(-0.3, 0.3), 0, 0)])


# ================================================================== CAMÉRA ET NIVEAUX

func _build_camera() -> void:
	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0, 0, -4)
	add_child(cam_pivot)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 26.0
	cam.near = 0.5
	cam.far = 400.0
	cam_pivot.add_child(cam)
	cam.position = Vector3(40, 40, 40)
	cam.look_at(cam_pivot.global_position, Vector3.UP)


func set_level(l: int) -> void:
	view_level = l
	level0.visible = l == 0
	level1.visible = l == 1
	cam_target_y = BASE_Y if l == 1 else 0.0
	if ui.has("banner"):
		show_banner("Sous-sol de Joe's : bureau, atelier et réserve" if l == 1 else "Retour au bar")
	for a in areas0:
		a.input_ray_pickable = l == 0
	for a in areas1:
		a.input_ray_pickable = l == 1
	if l == 1:
		cam_pivot.position.x = 0.0
		cam_pivot.position.z = -6.5
		cam.size = minf(cam.size, 20.0)
	if ui.has("lvl0"):
		ui["lvl0"].button_pressed = l == 0
		ui["lvl1"].button_pressed = l == 1


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k: Key = (event as InputEventKey).keycode
		if k == KEY_TAB:
			set_level(1 - view_level)
			get_viewport().set_input_as_handled()
		elif k == KEY_PAGEDOWN:
			set_level(1)
			get_viewport().set_input_as_handled()
		elif k == KEY_PAGEUP:
			set_level(0)
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			cam.size = clampf(cam.size * 0.9, 8.0, 60.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			cam.size = clampf(cam.size * 1.1, 8.0, 60.0)
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			dragging = mb.pressed
	elif event is InputEventMouseMotion and dragging:
		var mm := event as InputEventMouseMotion
		var k := cam.size / get_viewport().get_visible_rect().size.y
		_pan(Vector2(-mm.relative.x, -mm.relative.y) * k * 1.4)
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if not ke.pressed or ke.echo:
			return
		if ke.physical_keycode == KEY_Q:
			cam_target_rot += PI / 2.0
		elif ke.physical_keycode == KEY_E:
			cam_target_rot -= PI / 2.0
		elif ke.physical_keycode == KEY_SPACE:
			set_speed(0.0 if speed_mult > 0.0 else 1.0)
		elif ke.keycode == KEY_ESCAPE:
			close_office()
		elif ke.keycode == KEY_F11:
			var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _pan(v: Vector2) -> void:
	var right := cam.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	cam_pivot.position += right * v.x - fwd * v.y
	if view_level == 1:
		cam_pivot.position.x = clampf(cam_pivot.position.x, -8.0, 8.0)
		cam_pivot.position.z = clampf(cam_pivot.position.z, -14.0, 1.0)
	else:
		cam_pivot.position.x = clampf(cam_pivot.position.x, -45.0, 45.0)
		cam_pivot.position.z = clampf(cam_pivot.position.z, -15.0, 15.0)


func _camera_process(delta: float) -> void:
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1
	if v != Vector2.ZERO:
		_pan(v.normalized() * delta * cam.size * 0.9)
	cam_pivot.rotation.y = lerp_angle(cam_pivot.rotation.y, cam_target_rot, minf(1.0, delta * 8.0))
	cam_pivot.position.y = lerpf(cam_pivot.position.y, cam_target_y, minf(1.0, delta * 6.0))


# ================================================================== BOUCLE DE JEU

func _process(delta: float) -> void:
	_camera_process(delta)
	var gdt := delta * min_per_sec * speed_mult
	if gdt > 0.0:
		_advance_time(gdt)
		_spawn(gdt)
		_serve(gdt)
		_production(gdt)
		_workers(delta * speed_mult)
		_move_vehicles(delta * speed_mult)
		heat = maxf(0.0, heat - gdt * 0.03)
		if heat >= 100.0:
			_police_raid()
	if storage_dirty:
		_rebuild_storage()
	_day_night()
	_update_ui(delta)


func _advance_time(gdt: float) -> void:
	var before := game_min
	game_min += gdt
	if fmod(before, 1440.0) < 360.0 and fmod(game_min, 1440.0) >= 360.0:
		var cost := barmen * BARMAN_WAGE + distillers * DISTILLER_WAGE + RENT
		money -= cost
		show_banner("Jour %d terminé : %d clients, %s de recette, %d bouteilles produites, %s de frais" % [day, today["clients"], _usd(today["recette"]), today["produit"], _usd(cost)])
		day += 1
		today = {"clients": 0, "verres": 0, "recette": 0.0, "partis": 0, "produit": 0}
	if closed_until > 0.0 and game_min >= closed_until:
		closed_until = -1.0
		show_banner("La police est partie. Joe's peut rouvrir.")


func hour() -> float:
	return fmod(game_min, 1440.0) / 60.0


func night_factor() -> float:
	var h := hour()
	if h >= 20.0 or h < 5.0:
		return 1.0
	if h >= 7.0 and h < 18.0:
		return 0.0
	if h < 7.0:
		return 1.0 - (h - 5.0) / 2.0
	return (h - 18.0) / 2.0


func _day_night() -> void:
	var n := night_factor()
	var h := hour()
	var elev := sin((h - 6.0) / 12.0 * PI)
	sun.rotation = Vector3(-maxf(0.08, elev) * 1.2, deg_to_rad(-30.0 + (h - 12.0) * 6.0), 0)
	sun.light_energy = clampf(elev * 1.3, 0.0, 1.2) if view_level == 0 else 0.0
	sun.light_color = Color(1.0, 0.95, 0.85).lerp(Color(1.0, 0.55, 0.3), clampf(1.0 - elev * 2.0, 0.0, 1.0))
	moon.light_energy = n * 0.25 if view_level == 0 else 0.0
	if view_level == 1:
		env.background_color = Color(0.02, 0.02, 0.025)
		env.ambient_light_color = Color(0.45, 0.42, 0.4)
		env.ambient_light_energy = 0.35
	else:
		env.background_color = Color(0.55, 0.68, 0.85).lerp(Color(0.03, 0.04, 0.09), n)
		env.ambient_light_color = Color(0.75, 0.75, 0.8).lerp(Color(0.25, 0.3, 0.5), n)
		env.ambient_light_energy = lerpf(0.55, 0.3, n)
	window_lit_mat.emission_energy_multiplier = lerpf(0.05, 1.6, n)
	for l in lamps:
		l["light"].light_energy = n * 2.2
	var flick := 1.0 if randf() > 0.01 else 0.3
	for s in neon_mats:
		s.modulate = Color(0.6, 0.15, 0.12).lerp(Color(2.4, 0.5, 0.4), maxf(n, 0.2) * flick) if bar_open() else Color(0.2, 0.08, 0.08)


func bar_open() -> bool:
	return is_open and closed_until < 0.0


# ------------------------------------------------------------------ passants et clients

func _spawn(gdt: float) -> void:
	var h := hour()
	var rate := 0.18
	if h >= 18.0 or h < 2.0:
		rate = 0.32
	elif h >= 2.0 and h < 7.0:
		rate = 0.05
	spawn_acc += gdt * rate
	while spawn_acc >= 1.0:
		spawn_acc -= 1.0
		_spawn_passerby(false)
	car_acc += gdt * 0.06
	if car_acc >= 1.0:
		car_acc = 0.0
		_spawn_car()


func _spawn_passerby(anywhere: bool) -> void:
	if people.size() > 60:
		return
	var p = PERSON.new()
	level0.add_child(p)
	var coats := [Color(0.25, 0.2, 0.15), Color(0.2, 0.2, 0.24), Color(0.35, 0.3, 0.25), Color(0.12, 0.12, 0.12), Color(0.4, 0.15, 0.2), Color(0.2, 0.3, 0.35)]
	var hats := [Color(0.08, 0.07, 0.06), Color(0.25, 0.2, 0.15), Color(0.3, 0.3, 0.32)]
	p.setup(self, "passant", coats[randi() % coats.size()], hats[randi() % hats.size()], randf() < 0.85)
	p.pref = SPIRITS[randi() % SPIRITS.size()]
	var left := randf() < 0.5
	var z := STREET_Z + randf_range(-0.5, 0.6)
	var start := Vector3(-STREET_END if left else STREET_END, 0, z)
	var end := Vector3(STREET_END if left else -STREET_END, 0, z)
	if anywhere:
		start.x = randf_range(-STREET_END, STREET_END)
	p.position = start
	p.exit_point = end
	if (left and start.x < DOOR_X) or (not left and start.x > DOOR_X):
		p.go([Vector3(DOOR_X, 0, z)])
	else:
		p.checked_door = true
		p.go([end])
	people.append(p)


func _price_factor() -> float:
	var f := 0.0
	for sp in SPIRITS:
		f += clampf(1.6 - (prices[sp] - REF_PRICE[sp] + 0.05) / 0.35, 0.05, 1.6)
	return f / SPIRITS.size()


func _entry_chance() -> float:
	if not bar_open():
		return 0.0
	var h := hour()
	var hf := 0.25
	if h >= 18.0 or h < 2.0:
		hf = 1.0
	elif h >= 2.0 and h < 6.0:
		hf = 0.4
	return clampf(0.32 * hf * _price_factor() * reputation, 0.0, 0.92)


func _free_seat() -> int:
	var opts := []
	for i in seats.size():
		if seats[i]["taken"] == null:
			opts.append(i)
	if opts.is_empty():
		return -1
	return opts[randi() % opts.size()]


func on_person_arrived(p) -> void:
	match p.state:
		"walk":
			if not p.checked_door:
				p.checked_door = true
				var s := _free_seat()
				if s >= 0 and randf() < _entry_chance():
					seats[s]["taken"] = p
					p.seat = s
					p.state = "to_seat"
					p.go([door_front, door_in, seats[s]["pos"]])
					today["clients"] += 1
					return
				p.go([p.exit_point])
			else:
				_remove(p)
		"to_seat":
			p.state = "wait_order"
			p.waited = 0.0
			p.patience = randf_range(20.0, 40.0)
			p.sit(true)
			order_queue.append(p)
		"leaving":
			_remove(p)


func _serve(gdt: float) -> void:
	for s in serving.duplicate():
		s["t"] -= gdt
		if s["t"] <= 0.0:
			serving.erase(s)
			var c = s["client"]
			if is_instance_valid(c) and c.state == "wait_order":
				var sp: String = c.pref
				if verres[sp] <= 0:
					sp = "whisky" if sp == "gin" else "gin"
				if verres[sp] > 0:
					verres[sp] -= 1
					var pr: float = prices[sp]
					money += pr
					today["verres"] += 1
					today["recette"] += pr
					heat = minf(100.0, heat + 0.45)
					c.drinks += 1
					var happy := clampf(1.15 - c.waited / c.patience * 0.6 - maxf(0.0, pr - REF_PRICE[sp]) * 0.9 - (0.15 if sp != c.pref else 0.0), 0.0, 1.0)
					satisfaction = lerpf(satisfaction, happy, 0.08)
					c.state = "drinking"
					c.timer = randf_range(15.0, 35.0)
					if int(verres[sp]) % 10 == 0:
						storage_dirty = true
					_float_text(c.global_position + Vector3(0, 2.0, 0), "%s +%s" % [SPIRIT_NAME[sp], _usd(pr)], Color(0.6, 1.0, 0.5))
				else:
					_float_text(c.global_position + Vector3(0, 2.0, 0), "Plus d'alcool !", Color(1, 0.4, 0.3))
					_client_leaves(c)
	while serving.size() < barmen and not order_queue.is_empty():
		var c2 = order_queue.pop_front()
		if is_instance_valid(c2) and c2.state == "wait_order":
			serving.append({"client": c2, "t": 3.0})
	reputation = lerpf(reputation, 0.5 + satisfaction, 0.002)


func on_client_finished_drink(c) -> void:
	if c.drinks < 4 and randf() < 0.4 * satisfaction and bar_open():
		c.state = "wait_order"
		c.waited = 0.0
		order_queue.append(c)
	else:
		_client_leaves(c)


func on_client_gave_up(c) -> void:
	satisfaction = lerpf(satisfaction, 0.0, 0.1)
	today["partis"] += 1
	_float_text(c.global_position + Vector3(0, 2.0, 0), "Trop long !", Color(1, 0.5, 0.3))
	_client_leaves(c)


func _client_leaves(c) -> void:
	order_queue.erase(c)
	if c.seat >= 0:
		seats[c.seat]["taken"] = null
		c.seat = -1
	c.sit(false)
	c.state = "leaving"
	c.go([door_in, door_front, c.exit_point])


func _remove(p) -> void:
	people.erase(p)
	order_queue.erase(p)
	p.queue_free()


# ------------------------------------------------------------------ circulation et livraisons

func _spawn_car() -> void:
	var dir := 1.0 if randf() < 0.5 else -1.0
	var cols := [Color(0.06, 0.06, 0.06), Color(0.06, 0.06, 0.06), Color(0.3, 0.08, 0.06), Color(0.1, 0.2, 0.12), Color(0.1, 0.12, 0.25), Color(0.4, 0.35, 0.25)]
	var z := 6.6 if dir > 0.0 else 3.4
	var c: Node3D
	if randf() < 0.2:
		c = _truck(Vector3(-55.0 * dir, 0, z), 0.0 if dir > 0.0 else PI, level0, randf() < 0.5)
	else:
		c = _sedan(Vector3(-55.0 * dir, 0, z), cols[randi() % cols.size()], 0.0 if dir > 0.0 else PI, level0)
	cars.append({"node": c, "dir": dir, "speed": randf_range(6.0, 9.0)})


func _move_vehicles(dt: float) -> void:
	for c in cars.duplicate():
		var n: Node3D = c["node"]
		var d: float = c["speed"] * dt
		n.position.x += c["dir"] * d
		_spin_wheels(n, d)
		if absf(n.position.x) > 58.0:
			n.queue_free()
			cars.erase(c)
	for t in trucks.duplicate():
		var n2: Node3D = t["node"]
		match t["state"]:
			"in":
				var before := n2.position.x
				n2.position.x = move_toward(n2.position.x, 2.5, 9.0 * dt)
				_spin_wheels(n2, n2.position.x - before)
				if is_equal_approx(n2.position.x, 2.5):
					t["state"] = "unload"
					t["t"] = 2.5
			"unload":
				t["t"] -= dt
				if t["t"] <= 0.0:
					var cargo: Dictionary = t["cargo"]
					for k in cargo:
						if k == "whisky_ca":
							verres["whisky"] += int(cargo[k]) * 120
						elif k == "alambic":
							for i in int(cargo[k]):
								_add_still()
						else:
							raw[k] += int(cargo[k])
					storage_dirty = true
					_float_text(n2.global_position + Vector3(0, 3, 0), "Livraison déchargée", Color(1, 0.85, 0.4))
					show_banner("La livraison est arrivée au sous-sol.")
					t["state"] = "out"
			"out":
				n2.position.x += 9.0 * dt
				_spin_wheels(n2, 9.0 * dt)
				if n2.position.x > 58.0:
					n2.queue_free()
					trucks.erase(t)


func cart_total() -> float:
	var tot := 0.0
	for k in cart:
		tot += ITEMS[k]["prix"] * cart[k]
	return tot


func place_order() -> void:
	var tot := cart_total()
	if cart.is_empty() or tot <= 0.0:
		return
	if money < tot:
		show_banner("Pas assez d'argent pour cette commande.")
		return
	money -= tot
	var truck := _truck(Vector3(-55, 0, 2.6), 0.0, level0, true)
	trucks.append({"node": truck, "state": "in", "t": 0.0, "cargo": cart.duplicate()})
	cart.clear()
	show_banner("Commande passée (%s). Le camion est en route." % _usd(tot))
	_refresh_office()


# ------------------------------------------------------------------ police

func _police_raid() -> void:
	heat = 25.0
	var fine := maxf(20.0, money * 0.25)
	money -= fine
	var seized := 0
	for sp in SPIRITS:
		var s := int(verres[sp] * 0.7)
		verres[sp] -= s
		seized += s
	for st in stills:
		st["running"] = false
	storage_dirty = true
	closed_until = game_min + 180.0
	for p in people.duplicate():
		if p.state in ["to_seat", "wait_order", "drinking"]:
			_client_leaves(p)
	order_queue.clear()
	serving.clear()
	for i in 3:
		var cop = PERSON.new()
		level0.add_child(cop)
		cop.setup(self, "flic", Color(0.12, 0.17, 0.3), Color(0.1, 0.12, 0.2), true)
		cop.position = Vector3(-6.0 + i * 3.0, 0, STREET_Z)
		cop.state = "leaving"
		cop.exit_point = Vector3(STREET_END, 0, STREET_Z)
		cop.go([door_front, door_in + Vector3(i - 1, 0, -2), door_front, cop.exit_point])
		people.append(cop)
	show_banner("DESCENTE DE POLICE ! Amende %s, %d verres saisis, alambics arrêtés, fermé 3 h." % [_usd(fine), seized])


func bribe() -> void:
	if money < 15.0:
		return
	money -= 15.0
	heat = maxf(0.0, heat - 35.0)
	show_banner("L'inspecteur O'Malley regardera ailleurs… (-35 de pression)")


# ================================================================== INTERFACE

const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)


func _style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(12)
	return sb


func _lbl(text: String, size := 16, col := CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _btn(text: String, cb: Callable, size := 15) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	# ---------- barre du haut
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", _style(Color(0.08, 0.06, 0.04, 0.92), Color(0.79, 0.64, 0.29)))
	top.position = Vector2(12, 12)
	layer.add_child(top)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 24)
	top.add_child(hb)
	ui["money"] = _lbl("", 26, GOLD)
	ui["clock"] = _lbl("", 18)
	ui["stock"] = _lbl("", 18)
	ui["sat"] = _lbl("", 18)
	for k in ["money", "clock", "stock", "sat"]:
		hb.add_child(ui[k])
	var speeds := HBoxContainer.new()
	for s in [[0.0, "❚❚"], [1.0, "▶"], [2.0, "▶▶"], [4.0, "▶▶▶"]]:
		var sv: float = s[0]
		speeds.add_child(_btn(s[1], func(): set_speed(sv)))
	hb.add_child(speeds)
	var lv := HBoxContainer.new()
	ui["lvl0"] = _btn("Bar", func(): set_level(0))
	ui["lvl1"] = _btn("Sous-sol", func(): set_level(1))
	for k in ["lvl0", "lvl1"]:
		ui[k].toggle_mode = true
		lv.add_child(ui[k])
	hb.add_child(lv)
	hb.add_child(_btn("Bureau", func(): open_office(office_tab)))

	# ---------- panneau de droite : le bar
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color(0.08, 0.06, 0.04, 0.94), Color(0.79, 0.64, 0.29)))
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -340
	panel.offset_right = -12
	panel.offset_top = 12
	layer.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	panel.add_child(vb)
	vb.add_child(_lbl("JOE'S — bar clandestin", 22, GOLD))
	ui["state"] = _lbl("", 15)
	vb.add_child(ui["state"])
	vb.add_child(_btn("Ouvrir / Fermer le bar", func(): is_open = not is_open))
	vb.add_child(HSeparator.new())
	vb.add_child(_lbl("Prix du verre", 16, GOLD))
	for sp in SPIRITS:
		var row := HBoxContainer.new()
		var spn: String = sp
		row.add_child(_lbl("%-7s" % SPIRIT_NAME[sp], 16))
		row.add_child(_btn("−", func(): prices[spn] = maxf(0.1, snappedf(prices[spn] - 0.05, 0.05))))
		ui["price_" + sp] = _lbl("", 18)
		row.add_child(ui["price_" + sp])
		row.add_child(_btn("+", func(): prices[spn] = minf(2.0, snappedf(prices[spn] + 0.05, 0.05))))
		vb.add_child(row)
	ui["entry"] = _lbl("", 13, MUTED)
	vb.add_child(ui["entry"])
	vb.add_child(HSeparator.new())
	vb.add_child(_lbl("Réserve d'alcool", 16, GOLD))
	ui["stock2"] = _lbl("", 15)
	vb.add_child(ui["stock2"])
	vb.add_child(_btn("Descendre au sous-sol", func(): set_level(1)))
	vb.add_child(HSeparator.new())
	vb.add_child(_lbl("Police", 16, GOLD))
	ui["heat"] = ProgressBar.new()
	ui["heat"].max_value = 100
	ui["heat"].show_percentage = false
	ui["heat"].custom_minimum_size = Vector2(0, 14)
	vb.add_child(ui["heat"])
	vb.add_child(_btn("Pot-de-vin à l'inspecteur (15 $)", bribe))
	vb.add_child(HSeparator.new())
	ui["today"] = _lbl("", 14, Color(0.75, 0.7, 0.6))
	ui["today"].autowrap_mode = TextServer.AUTOWRAP_WORD
	ui["today"].custom_minimum_size = Vector2(300, 0)
	vb.add_child(ui["today"])

	# ---------- aide et bandeau
	var help := _lbl("ZQSD / clic droit : déplacer · Molette : zoom · A / E : tourner · Tab : bar ⇄ sous-sol · Clic sur le bureau ou un alambic : gérer · Espace : pause · F11 : plein écran", 13, Color(0.8, 0.75, 0.65))
	help.anchor_top = 1.0
	help.anchor_bottom = 1.0
	help.offset_top = -30
	help.offset_left = 14
	layer.add_child(help)
	ui["banner"] = _lbl("", 22, Color(1, 0.9, 0.6))
	ui["banner"].anchor_right = 1.0
	ui["banner"].offset_top = 90
	ui["banner"].offset_right = -350
	ui["banner"].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui["banner"].add_theme_color_override("font_outline_color", Color(0, 0, 0))
	ui["banner"].add_theme_constant_override("outline_size", 6)
	layer.add_child(ui["banner"])

	# ---------- la fenêtre du bureau
	var office := PanelContainer.new()
	office.add_theme_stylebox_override("panel", _style(Color(0.1, 0.075, 0.05, 0.97), Color(0.91, 0.78, 0.45)))
	office.anchor_left = 0.5
	office.anchor_right = 0.5
	office.anchor_top = 0.5
	office.anchor_bottom = 0.5
	office.offset_left = -470
	office.offset_right = 470
	office.offset_top = -300
	office.offset_bottom = 300
	office.visible = false
	layer.add_child(office)
	ui["office"] = office
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 10)
	office.add_child(ov)
	var oh := HBoxContainer.new()
	oh.add_theme_constant_override("separation", 8)
	oh.add_child(_lbl("Le bureau de Joe", 24, GOLD))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oh.add_child(spacer)
	for tab in [["catalogue", "Catalogue"], ["production", "Production"], ["personnel", "Personnel"], ["stocks", "Stocks"]]:
		var tid: String = tab[0]
		var tb := _btn(tab[1], func(): open_office(tid), 16)
		tb.toggle_mode = true
		ui["tab_" + tid] = tb
		oh.add_child(tb)
	oh.add_child(_btn("✕", close_office, 16))
	ov.add_child(oh)
	ov.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ov.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	scroll.add_child(content)
	ui["office_content"] = content


func open_office(tab: String) -> void:
	office_tab = tab
	ui["office"].visible = true
	for t in ["catalogue", "production", "personnel", "stocks"]:
		ui["tab_" + t].button_pressed = t == tab
	_refresh_office()


func close_office() -> void:
	ui["office"].visible = false


func _row(parent: Node, cells: Array) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	for c in cells:
		r.add_child(c)
	parent.add_child(r)
	return r


func _fixed(l: Control, w: float) -> Control:
	l.custom_minimum_size = Vector2(w, 0)
	return l


func _refresh_office() -> void:
	if not ui.has("office") or not ui["office"].visible:
		return
	var box: VBoxContainer = ui["office_content"]
	for c in box.get_children():
		c.queue_free()
	match office_tab:
		"catalogue":
			box.add_child(_lbl("Fournisseur : Moretti & Fils, import-export. Livraison par camion dans la rue, déchargée au sous-sol.", 14, MUTED))
			for k in ITEMS:
				var key: String = k
				var it: Dictionary = ITEMS[k]
				var q: int = cart.get(k, 0)
				var owned := ""
				if raw.has(k):
					owned = "en réserve : %d" % raw[k]
				elif k == "alambic":
					owned = "installés : %d/%d" % [stills.size(), STILL_SLOTS.size()]
				var minus := _btn("−", func(): _cart_add(key, -1))
				var plus := _btn("+", func(): _cart_add(key, 1))
				var plus5 := _btn("+5", func(): _cart_add(key, 5))
				if k == "alambic" and stills.size() + q >= STILL_SLOTS.size():
					plus.disabled = true
					plus5.disabled = true
				_row(box, [_fixed(_lbl(it["nom"], 16), 330), _fixed(_lbl(_usd(it["prix"]), 16, GOLD), 80), _fixed(_lbl(owned, 13, MUTED), 130),
					minus, _fixed(_lbl(str(q), 18), 30), plus, plus5])
				box.add_child(_lbl("      " + it["info"], 12, MUTED))
			box.add_child(HSeparator.new())
			var tot := cart_total()
			var order := _btn("Passer commande · " + _usd(tot), place_order, 18)
			order.disabled = cart.is_empty() or money < tot
			_row(box, [_lbl("Total du panier : " + _usd(tot), 18, GOLD), order, _btn("Vider", _cart_clear)])
		"production":
			box.add_child(_lbl("Chaque alambic produit 12 bouteilles par fournée (1 bouteille = 10 verres). Un distillateur s'occupe de deux alambics.", 14, MUTED))
			for r in RECIPES:
				var rec: Dictionary = RECIPES[r]
				var parts := []
				for k in rec["besoin"]:
					parts.append("%d × %s" % [rec["besoin"][k], ITEMS[k]["nom"]])
				box.add_child(_lbl("%s (%d h) : %s" % [rec["nom"], int(rec["duree"] / 60.0), ", ".join(parts)], 13, CREAM))
			box.add_child(HSeparator.new())
			for i in stills.size():
				var idx: int = i
				var st: Dictionary = stills[i]
				var rec2: Dictionary = RECIPES[st["recipe"]]
				var status := ""
				if st["running"]:
					status = "En cours : %d %%" % int(st["t"] / rec2["duree"] * 100.0)
				else:
					var miss := _missing_for(st["recipe"])
					status = "Prêt à lancer" if miss.is_empty() else "Il manque : " + ", ".join(miss)
				var rg := _btn("Gin", func(): _set_recipe(idx, "gin"))
				var rw := _btn("Whisky", func(): _set_recipe(idx, "whisky"))
				rg.toggle_mode = true
				rw.toggle_mode = true
				rg.button_pressed = st["recipe"] == "gin"
				rw.button_pressed = st["recipe"] == "whisky"
				rg.disabled = st["running"]
				rw.disabled = st["running"]
				var auto := CheckBox.new()
				auto.text = "Relancer tout seul"
				auto.focus_mode = Control.FOCUS_NONE
				auto.button_pressed = st["auto"]
				auto.toggled.connect(func(on): stills[idx]["auto"] = on)
				var go := _btn("Lancer", func(): _launch(idx))
				go.disabled = st["running"]
				_row(box, [_fixed(_lbl("Alambic n°%d" % (i + 1), 17, GOLD), 120), rg, rw, auto, go])
				var sl := _lbl("      " + status, 13, MUTED)
				sl.autowrap_mode = TextServer.AUTOWRAP_WORD
				sl.custom_minimum_size = Vector2(880, 0)
				box.add_child(sl)
			if distillers == 0:
				box.add_child(_lbl("⚠ Aucun distillateur : embauche-en un dans l'onglet Personnel, sinon rien ne chauffe.", 15, Color(1, 0.55, 0.4)))
		"personnel":
			_row(box, [_fixed(_lbl("Barmans (au bar)", 17, GOLD), 260), _fixed(_lbl("%d · %s / jour chacun" % [barmen, _usd(BARMAN_WAGE)], 15), 260),
				_btn("Embaucher", func(): _hire("barman", 1)), _btn("Renvoyer", func(): _hire("barman", -1))])
			box.add_child(_lbl("      Servent les clients. Sans assez de barmans, les clients attendent et partent fâchés.", 12, MUTED))
			_row(box, [_fixed(_lbl("Distillateurs (sous-sol)", 17, GOLD), 260), _fixed(_lbl("%d · %s / jour chacun" % [distillers, _usd(DISTILLER_WAGE)], 15), 260),
				_btn("Embaucher", func(): _hire("distiller", 1)), _btn("Renvoyer", func(): _hire("distiller", -1))])
			box.add_child(_lbl("      Font tourner les alambics : un distillateur pour deux alambics.", 12, MUTED))
			box.add_child(HSeparator.new())
			box.add_child(_lbl("Frais quotidiens (payés à 6 h) : %s" % _usd(barmen * BARMAN_WAGE + distillers * DISTILLER_WAGE + RENT), 16, CREAM))
		"stocks":
			box.add_child(_lbl("Matières premières", 18, GOLD))
			for k in raw:
				_row(box, [_fixed(_lbl(ITEMS[k]["nom"], 15), 330), _lbl(str(raw[k]), 16, GOLD)])
			box.add_child(HSeparator.new())
			box.add_child(_lbl("Alcool prêt à servir", 18, GOLD))
			for sp in SPIRITS:
				_row(box, [_fixed(_lbl(SPIRIT_NAME[sp], 15), 330), _lbl("%d bouteilles (%d verres)" % [int(verres[sp] / 10), verres[sp]], 16, GOLD)])
			box.add_child(HSeparator.new())
			var cost_gin := _batch_cost("gin") / 120.0
			var cost_wh := _batch_cost("whisky") / 120.0
			box.add_child(_lbl("Coût de revient d'un verre : gin %s, whisky %s (sans les salaires)." % [_usd(cost_gin), _usd(cost_wh)], 14, MUTED))


func _batch_cost(recipe: String) -> float:
	var c := 0.0
	var need: Dictionary = RECIPES[recipe]["besoin"]
	for k in need:
		c += ITEMS[k]["prix"] * need[k]
	return c


func _cart_clear() -> void:
	cart.clear()
	_refresh_office()


func _cart_add(k: String, d: int) -> void:
	var q: int = maxi(0, cart.get(k, 0) + d)
	if k == "alambic":
		q = mini(q, STILL_SLOTS.size() - stills.size())
	if q == 0:
		cart.erase(k)
	else:
		cart[k] = q
	_refresh_office()


func _set_recipe(i: int, r: String) -> void:
	if not stills[i]["running"]:
		stills[i]["recipe"] = r
		_update_still_label(i)
	_refresh_office()


func _launch(i: int) -> void:
	if not start_still(i):
		show_banner("Impossible de lancer : il manque des ingrédients.")
	elif distillers == 0:
		show_banner("Fournée lancée… mais il faut un distillateur pour chauffer l'alambic.")
	_refresh_office()


func _hire(kind: String, d: int) -> void:
	if kind == "barman":
		barmen = clampi(barmen + d, 0, 4)
	else:
		distillers = clampi(distillers + d, 0, 4)
	_update_staff()
	_refresh_office()


func set_speed(s: float) -> void:
	speed_mult = s


var _office_refresh_t := 0.0


func _update_ui(delta: float) -> void:
	var h := int(hour())
	var m := int(fmod(game_min, 60.0))
	ui["money"].text = _usd(money)
	ui["clock"].text = "Jour %d · %02d:%02d %s" % [day, h, m, "☾" if night_factor() > 0.5 else "☀"]
	ui["stock"].text = "Gin : %d · Whisky : %d bouteilles" % [int(verres["gin"] / 10), int(verres["whisky"] / 10)]
	ui["sat"].text = "Satisfaction : %d %%" % int(satisfaction * 100)
	for sp in SPIRITS:
		ui["price_" + sp].text = "  %s  " % _usd(prices[sp])
	ui["entry"].text = "Chance qu'un passant entre : %d %%" % int(_entry_chance() * 100)
	var occ := 0
	for s in seats:
		if s["taken"] != null:
			occ += 1
	if closed_until > 0.0:
		ui["state"].text = "Fermé par la police"
	else:
		ui["state"].text = ("Ouvert" if is_open else "Fermé") + " · %d/%d places · %d en attente" % [occ, seats.size(), order_queue.size()]
	ui["stock2"].text = "Gin : %d verres · Whisky : %d verres" % [verres["gin"], verres["whisky"]]
	ui["heat"].value = heat
	ui["today"].text = "Aujourd'hui : %d clients · %d verres · %s · %d bouteilles produites · %d partis fâchés" % [today["clients"], today["verres"], _usd(today["recette"]), today["produit"], today["partis"]]
	if banner_t > 0.0:
		banner_t -= delta
		ui["banner"].modulate.a = clampf(banner_t, 0.0, 1.0)
	# la page Production se met à jour toute seule (barres d'avancement)
	_office_refresh_t -= delta
	if _office_refresh_t <= 0.0 and ui["office"].visible and office_tab == "production":
		_office_refresh_t = 1.0
		_refresh_office()


func show_banner(t: String) -> void:
	ui["banner"].text = t
	banner_t = 6.0


func _float_text(pos: Vector3, t: String, col: Color) -> void:
	var l := Label3D.new()
	l.text = t
	l.font_size = 48
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = col
	l.outline_size = 8
	l.position = pos
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position", pos + Vector3(0, 1.5, 0), 1.4)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.4)
	tw.tween_callback(l.queue_free)


func _usd(v: float) -> String:
	var neg := v < 0.0
	var s := "%.2f" % absf(v)
	return ("-" if neg else "") + "$" + s.replace(".", ",")
