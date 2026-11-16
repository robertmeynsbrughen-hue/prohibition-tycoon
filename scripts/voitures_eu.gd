extends RefCounted
## Les voitures européennes importées par la concession Hudson · Kowalski : des modèles à part,
## construits en volumes simples (avant +x, largeur sur z), qu'on ne croise nulle part ailleurs.
## 2CV, 4CV, Traction Avant, Coccinelle, MG TD, DS, Fiat 500, Austin-Healey 100, Land Rover, Mini.

const P := preload("res://scripts/props.gd")


static func build(kind: String, parent: Node3D, pos: Vector3, rot: float, col: Color) -> Node3D:
	var car := Node3D.new()
	car.position = pos
	car.rotation.y = rot
	parent.add_child(car)
	var body := P.metal(col, 0.35)
	body.metallic = 0.45
	match kind:
		"2cv":
			_2cv(car, body)
		"4cv":
			_4cv(car, body)
		"traction":
			_traction(car, body)
		"beetle":
			_beetle(car, body)
		"mgtd":
			_mgtd(car, body)
		"ds":
			_ds(car, body)
		"fiat500":
			_fiat500(car, body)
		"healey":
			_healey(car, body)
		"landrover":
			_landrover(car, body, col)
		"mini":
			_mini(car, body)
		_:
			_beetle(car, body)
	return car


# ------------------------------------------------------------------ petites pièces

static func _glass() -> StandardMaterial3D:
	return P.mat(Color(0.1, 0.14, 0.19), 0.05)


static func _black() -> StandardMaterial3D:
	return P.mat(Color(0.03, 0.03, 0.03), 0.6)


static func _chrome() -> StandardMaterial3D:
	return P.metal(Color(0.86, 0.86, 0.83))


## ellipsoïde aux dimensions données (sphère étirée) ; « hemi » : seulement la moitié haute (base à pos, hauteur size.y / 2)
static func _ell(car: Node3D, size: Vector3, pos: Vector3, m: Material, hemi := false) -> MeshInstance3D:
	var s := P.sphere(car, 0.5, pos, m, hemi)
	s.scale = size
	# peu de facettes : même style que les autres voitures du jeu (pas de « soucoupes » trop lisses)
	(s.mesh as SphereMesh).radial_segments = 12
	(s.mesh as SphereMesh).rings = 6 if not hemi else 4
	return s


static func _wheel(car: Node3D, x: float, z: float, r: float, hub: Material, wire := false) -> void:
	var t := P.cyl(car, r, 0.17, Vector3(x, r, z), P.mat(Color(0.04, 0.04, 0.04), 0.95))
	t.rotation.x = PI / 2.0
	var h := P.cyl(car, r * (0.75 if wire else 0.55), 0.19, Vector3(x, r, z), hub)
	h.rotation.x = PI / 2.0
	if wire:
		for i in 6:
			var sp := P.box(car, Vector3(r * 1.4, 0.02, 0.2), Vector3(x, r, z), P.metal(Color(0.7, 0.7, 0.68), 0.4))
			sp.rotation.z = i * PI / 6.0


static func _lamp(car: Node3D, pos: Vector3, r: float) -> void:
	var ring := P.cyl(car, r, 0.1, pos, _chrome())
	ring.rotation.z = PI / 2.0
	var gl := P.cyl(car, r * 0.8, 0.02, pos + Vector3(0.05, 0, 0), P.emissive(Color(1.0, 0.94, 0.75), 0.6))
	gl.rotation.z = PI / 2.0


static func _tail(car: Node3D, pos: Vector3) -> void:
	P.box(car, Vector3(0.04, 0.08, 0.1), pos, P.emissive(Color(0.9, 0.1, 0.06), 0.4))


## l'habitacle : vitres latérales, pare-brise et lunette inclinés, toit plat peint (plus de dôme en « soucoupe »)
static func _bubble(car: Node3D, size: Vector3, pos: Vector3, roof: Material, roof_scale := 0.86) -> void:
	var gl := size.x * 0.62
	var gh := size.y * 0.36
	var gw := size.z * 0.86
	var base := pos.y
	P.box(car, Vector3(gl, gh, gw), Vector3(pos.x, base + gh / 2.0, 0), _glass())
	P.box(car, Vector3(gl * roof_scale + 0.25, 0.08, gw + 0.04), Vector3(pos.x - 0.05, base + gh + 0.04, 0), roof)
	# pare-brise penché vers l'arrière, lunette arrière fuyante, montant central peint
	var ws := P.box(car, Vector3(0.05, gh * 1.25, gw - 0.04), Vector3(pos.x + gl / 2.0 + gh * 0.3, base + gh / 2.0, 0), _glass())
	ws.rotation.z = 0.6
	var rw := P.box(car, Vector3(0.05, gh * 1.35, gw - 0.04), Vector3(pos.x - gl / 2.0 - gh * 0.4, base + gh / 2.0, 0), roof)
	rw.rotation.z = -0.75
	for z in [-gw / 2.0, gw / 2.0]:
		P.box(car, Vector3(0.07, gh, 0.05), Vector3(pos.x, base + gh / 2.0, z), roof)


# ------------------------------------------------------------------ Citroën 2CV (1949) : le « parapluie sur quatre roues »

static func _2cv(car: Node3D, body: Material) -> void:
	var hub := P.mat(Color(0.75, 0.75, 0.72), 0.5)
	for wx in [1.18, -1.22]:
		for wz in [-0.62, 0.62]:
			_wheel(car, wx, wz, 0.33, hub)
	P.box(car, Vector3(2.5, 0.45, 1.3), Vector3(-0.25, 0.68, 0), body)
	# capot ondulé qui plonge vers l'avant
	var hood := P.box(car, Vector3(1.05, 0.38, 1.0), Vector3(1.32, 0.78, 0), body)
	hood.rotation.z = -0.18
	for k in 5:
		var rib := P.box(car, Vector3(0.9, 0.03, 0.04), Vector3(1.3, 0.99 - 0.0, -0.36 + k * 0.18), body)
		rib.rotation.z = -0.18
	P.box(car, Vector3(0.05, 0.3, 0.6), Vector3(1.86, 0.72, 0), P.mat(Color(0.75, 0.75, 0.72), 0.4))   # la calandre aux chevrons
	# la cabine haute et bombée, toit en toile roulé
	# la cabine haute, aux flancs droits, toit en toile roulé
	P.box(car, Vector3(1.9, 0.55, 1.24), Vector3(-0.4, 1.17, 0), _glass())
	for px in [0.55, -0.4, -1.35]:
		P.box(car, Vector3(0.08, 0.55, 1.28), Vector3(px, 1.17, 0), body)
	P.box(car, Vector3(2.05, 0.08, 1.3), Vector3(-0.4, 1.48, 0), body)
	P.box(car, Vector3(1.4, 0.05, 0.9), Vector3(-0.35, 1.54, 0), P.mat(Color(0.12, 0.12, 0.12), 0.9))   # la toile
	# ailes rondes à l'avant, jupes sur les roues arrière
	for wz in [-0.6, 0.6]:
		_ell(car, Vector3(1.1, 0.55, 0.38), Vector3(1.18, 0.62, wz), body, true)
		_ell(car, Vector3(1.0, 0.5, 0.36), Vector3(-1.22, 0.6, wz), body, true)
	# deux phares ronds sur une barre, au-dessus des ailes
	P.box(car, Vector3(0.05, 0.04, 1.0), Vector3(1.7, 1.0, 0), _chrome())
	for z in [-0.45, 0.45]:
		_lamp(car, Vector3(1.75, 1.0, z), 0.12)
		_tail(car, Vector3(-1.52, 0.75, z))


# ------------------------------------------------------------------ Renault 4CV (1947) : la « motte de beurre »

static func _4cv(car: Node3D, body: Material) -> void:
	var hub := _chrome()
	for wx in [1.05, -1.05]:
		for wz in [-0.62, 0.62]:
			_wheel(car, wx, wz, 0.3, hub)
	P.box(car, Vector3(2.6, 0.3, 1.24), Vector3(0, 0.5, 0), body)
	_ell(car, Vector3(3.6, 0.85, 1.3), Vector3(0, 0.74, 0), body)
	_bubble(car, Vector3(2.0, 0.85, 1.3), Vector3(-0.15, 0.95, 0), body)
	# les « moustaches » chromées à l'avant, phares encastrés
	for k in 6:
		P.box(car, Vector3(0.04, 0.025, 0.6), Vector3(1.72, 0.62 + k * 0.05, 0), _chrome())
	for z in [-0.5, 0.5]:
		_lamp(car, Vector3(1.6, 0.85, z), 0.1)
		_tail(car, Vector3(-1.78, 0.8, z))
	P.box(car, Vector3(3.4, 0.04, 0.02), Vector3(0, 0.75, 0.715), _chrome())
	P.box(car, Vector3(3.4, 0.04, 0.02), Vector3(0, 0.75, -0.715), _chrome())


# ------------------------------------------------------------------ Citroën Traction Avant 11 CV : la voiture des gangsters français

static func _traction(car: Node3D, body: Material) -> void:
	var hub := P.mat(Color(0.75, 0.72, 0.6), 0.5)
	for wx in [1.45, -1.45]:
		for wz in [-0.74, 0.74]:
			_wheel(car, wx, wz, 0.38, hub)
	P.box(car, Vector3(3.3, 0.42, 1.36), Vector3(-0.1, 0.66, 0), body)
	P.box(car, Vector3(1.6, 0.5, 0.98), Vector3(1.25, 0.95, 0), body)        # le long capot
	P.box(car, Vector3(2.1, 0.72, 1.44), Vector3(-0.6, 1.22, 0), body)       # la cabine basse
	P.box(car, Vector3(1.9, 0.38, 1.46), Vector3(-0.6, 1.3, 0), _glass())
	P.box(car, Vector3(2.0, 0.08, 1.44), Vector3(-0.6, 1.6, 0), body)
	_ell(car, Vector3(1.0, 0.9, 1.4), Vector3(-1.6, 1.05, 0), body)         # la malle arrondie
	# la calandre aux doubles chevrons
	P.box(car, Vector3(0.06, 0.48, 0.7), Vector3(2.07, 0.9, 0), P.mat(Color(0.08, 0.08, 0.08), 0.5))
	for k in 2:
		for s in [-1.0, 1.0]:
			var ch := P.box(car, Vector3(0.04, 0.04, 0.38), Vector3(2.1, 0.98 + k * 0.12, s * 0.16), _chrome())
			ch.rotation.x = s * 0.5
	# ailes séparées et marchepieds
	for wz in [-0.72, 0.72]:
		_ell(car, Vector3(1.4, 0.6, 0.42), Vector3(1.45, 0.7, wz), body, true)
		_ell(car, Vector3(1.25, 0.55, 0.4), Vector3(-1.45, 0.68, wz), body, true)
		P.box(car, Vector3(1.6, 0.05, 0.22), Vector3(0.0, 0.42, wz * 1.08), _black())
	for z in [-0.55, 0.55]:
		_lamp(car, Vector3(1.95, 1.08, z), 0.16)
		_tail(car, Vector3(-2.12, 0.92, z))


# ------------------------------------------------------------------ Volkswagen Coccinelle

static func _beetle(car: Node3D, body: Material) -> void:
	# caisse étroite entre les ailes, capot avant et compartiment moteur arrière bombés, cabine en dôme
	var hub := _chrome()
	for wx in [1.2, -1.2]:
		for wz in [-0.68, 0.68]:
			_wheel(car, wx, wz, 0.33, hub)
	P.box(car, Vector3(2.9, 0.32, 1.08), Vector3(0, 0.55, 0), body)
	_ell(car, Vector3(1.7, 0.8, 1.08), Vector3(1.1, 0.62, 0), body)          # le capot avant qui plonge
	_ell(car, Vector3(1.8, 0.92, 1.12), Vector3(-1.05, 0.66, 0), body)       # l'arrière arrondi (le moteur)
	_bubble(car, Vector3(2.0, 1.36, 1.16), Vector3(-0.1, 0.86, 0), body, 0.86)
	# les quatre ailes, bien détachées de la caisse, au-dessus des roues ; marchepieds entre elles
	for wz in [-0.68, 0.68]:
		_ell(car, Vector3(1.15, 0.9, 0.44), Vector3(1.2, 0.42, wz), body, true)
		_ell(car, Vector3(1.2, 0.95, 0.46), Vector3(-1.2, 0.42, wz), body, true)
		P.box(car, Vector3(1.3, 0.04, 0.22), Vector3(0.0, 0.4, wz), _black())
	for z in [-0.66, 0.66]:
		_lamp(car, Vector3(1.62, 0.8, z), 0.1)
		_tail(car, Vector3(-1.78, 0.78, z))
	P.box(car, Vector3(0.05, 0.05, 1.5), Vector3(1.92, 0.45, 0), _chrome())
	P.box(car, Vector3(0.05, 0.05, 1.5), Vector3(-1.92, 0.45, 0), _chrome())


# ------------------------------------------------------------------ MG TD : le petit roadster anglais à calandre droite

static func _mgtd(car: Node3D, body: Material) -> void:
	var hub := P.metal(Color(0.78, 0.78, 0.75), 0.4)
	for wx in [1.3, -1.2]:
		for wz in [-0.64, 0.64]:
			_wheel(car, wx, wz, 0.37, hub, true)
	P.box(car, Vector3(2.4, 0.52, 1.0), Vector3(-0.35, 0.86, 0), body)
	P.box(car, Vector3(1.2, 0.48, 0.74), Vector3(1.35, 0.98, 0), body)        # le capot étroit
	# la calandre verticale chromée, à barreaux
	P.box(car, Vector3(0.1, 0.62, 0.52), Vector3(2.0, 1.0, 0), _chrome())
	for k in 7:
		P.box(car, Vector3(0.04, 0.54, 0.02), Vector3(2.06, 1.0, -0.21 + k * 0.07), P.mat(Color(0.1, 0.1, 0.1), 0.5))
	# ailes en arc et marchepied continu
	for wz in [-0.64, 0.64]:
		var f := _ell(car, Vector3(1.3, 0.56, 0.34), Vector3(1.3, 0.72, wz), body, true)
		f.rotation.z = -0.1
		_ell(car, Vector3(1.0, 0.5, 0.34), Vector3(-1.2, 0.72, wz), body, true)
		P.box(car, Vector3(1.4, 0.05, 0.3), Vector3(0.05, 0.5, wz), body)
	# pare-brise droit, deux sièges en cuir, roue de secours à l'arrière
	P.box(car, Vector3(0.04, 0.42, 0.95), Vector3(0.65, 1.33, 0), _glass())
	P.box(car, Vector3(0.05, 0.05, 0.98), Vector3(0.65, 1.55, 0), _chrome())
	for z in [-0.24, 0.24]:
		P.box(car, Vector3(0.45, 0.4, 0.4), Vector3(-0.35, 1.22, z), P.mat(Color(0.45, 0.25, 0.15), 0.7))
	var sp := P.cyl(car, 0.34, 0.16, Vector3(-1.62, 0.95, 0), _black())
	sp.rotation.z = PI / 2.0
	for z in [-0.5, 0.5]:
		_lamp(car, Vector3(1.95, 1.18, z), 0.15)
		_tail(car, Vector3(-1.58, 0.84, z))


# ------------------------------------------------------------------ Citroën DS 19 (1955) : la « Déesse »

static func _ds(car: Node3D, body: Material) -> void:
	var hub := P.mat(Color(0.8, 0.8, 0.78), 0.4)
	for wx in [1.5, -1.45]:
		for wz in [-0.72, 0.72]:
			_wheel(car, wx, wz, 0.33, hub)
	P.box(car, Vector3(3.3, 0.48, 1.74), Vector3(-0.25, 0.68, 0), body)
	_ell(car, Vector3(1.8, 0.56, 1.72), Vector3(1.55, 0.66, 0), body)        # le nez de requin plongeant
	_ell(car, Vector3(1.4, 0.56, 1.62), Vector3(-1.95, 0.72, 0), body)       # la poupe effilée
	# jupes sur les roues arrière, toit clair, grand pare-brise courbe
	for wz in [-0.82, 0.82]:
		P.box(car, Vector3(0.9, 0.34, 0.06), Vector3(-1.45, 0.62, wz), body)
	P.box(car, Vector3(2.2, 0.5, 1.5), Vector3(-0.45, 1.14, 0), _glass())
	P.box(car, Vector3(2.3, 0.07, 1.52), Vector3(-0.5, 1.42, 0), P.mat(Color(0.92, 0.9, 0.85), 0.5))
	for z in [-0.6, 0.6]:
		_lamp(car, Vector3(2.38, 0.74, z), 0.1)
		var t := P.cyl(car, 0.06, 0.12, Vector3(-0.95, 1.38, z * 1.18), P.emissive(Color(0.9, 0.12, 0.06), 0.4))   # clignotants « cornets » du toit
		t.rotation.x = PI / 2.0
	P.box(car, Vector3(0.05, 0.04, 1.4), Vector3(2.42, 0.55, 0), _chrome())


# ------------------------------------------------------------------ Fiat Nuova 500 (1957)

static func _fiat500(car: Node3D, body: Material) -> void:
	var hub := _chrome()
	for wx in [0.92, -0.92]:
		for wz in [-0.57, 0.57]:
			_wheel(car, wx, wz, 0.26, hub)
	P.box(car, Vector3(2.1, 0.26, 1.12), Vector3(0, 0.42, 0), body)
	_ell(car, Vector3(2.9, 0.78, 1.2), Vector3(0, 0.62, 0), body)
	_bubble(car, Vector3(1.65, 0.95, 1.2), Vector3(-0.15, 0.78, 0), body, 0.82)
	P.box(car, Vector3(0.8, 0.03, 0.6), Vector3(-0.15, 1.28, 0), P.mat(Color(0.1, 0.1, 0.1), 0.9))   # le toit ouvrant en toile
	for k in 2:
		P.box(car, Vector3(0.03, 0.03, 0.36), Vector3(1.47, 0.6 + k * 0.05, 0), _chrome())   # les moustaches
	for z in [-0.42, 0.42]:
		_lamp(car, Vector3(1.38, 0.74, z), 0.08)
		_tail(car, Vector3(-1.46, 0.66, z))


# ------------------------------------------------------------------ Austin-Healey 100 (1953)

static func _healey(car: Node3D, body: Material) -> void:
	var hub := P.metal(Color(0.78, 0.78, 0.75), 0.4)
	for wx in [1.25, -1.2]:
		for wz in [-0.66, 0.66]:
			_wheel(car, wx, wz, 0.33, hub, true)
	_ell(car, Vector3(3.9, 0.66, 1.52), Vector3(0, 0.6, 0), body)
	P.box(car, Vector3(2.6, 0.3, 1.46), Vector3(-0.2, 0.72, 0), body)
	# l'ouverture de l'habitacle, le pare-brise rabattable bas, deux sièges
	P.box(car, Vector3(1.0, 0.06, 1.1), Vector3(-0.35, 0.88, 0), P.mat(Color(0.08, 0.08, 0.08), 0.8))
	var ws := P.box(car, Vector3(0.04, 0.26, 1.1), Vector3(0.25, 1.0, 0), _glass())
	ws.rotation.z = 0.5
	for z in [-0.28, 0.28]:
		P.box(car, Vector3(0.4, 0.32, 0.38), Vector3(-0.45, 1.0, z), P.mat(Color(0.12, 0.12, 0.14), 0.7))
	# la calandre ovale, les phares dans les ailes
	var gr := _ell(car, Vector3(0.1, 0.24, 0.42), Vector3(1.93, 0.6, 0), _chrome())
	gr.rotation.z = 0.0
	for z in [-0.55, 0.55]:
		_lamp(car, Vector3(1.75, 0.72, z), 0.09)
		_tail(car, Vector3(-1.93, 0.66, z))


# ------------------------------------------------------------------ Land Rover Series I (1948)

static func _landrover(car: Node3D, body: Material, col: Color) -> void:
	var hub := P.mat(col.darkened(0.2), 0.6)
	for wx in [1.1, -1.1]:
		for wz in [-0.66, 0.66]:
			_wheel(car, wx, wz, 0.4, hub)
	P.box(car, Vector3(3.3, 0.5, 1.5), Vector3(0, 0.9, 0), body)
	P.box(car, Vector3(1.0, 0.42, 1.0), Vector3(1.1, 1.36, 0), body)          # le capot plat
	for wz in [-0.66, 0.66]:
		P.box(car, Vector3(1.1, 0.08, 0.32), Vector3(1.1, 1.18, wz), body)   # les ailes plates
	# la grille entre les ailes, phares au milieu, roue de secours sur le capot
	P.box(car, Vector3(0.04, 0.5, 0.7), Vector3(1.62, 1.25, 0), P.mat(Color(0.15, 0.15, 0.15), 0.7))
	for z in [-0.3, 0.3]:
		_lamp(car, Vector3(1.64, 1.25, z), 0.09)
		_tail(car, Vector3(-1.66, 0.95, z * 2.0))
	var sp := P.cyl(car, 0.36, 0.16, Vector3(1.1, 1.66, 0), _black())
	sp.rotation.z = 0.0
	# pare-brise plat, bâche en toile sur l'arrière
	P.box(car, Vector3(0.05, 0.5, 1.4), Vector3(0.55, 1.65, 0), _glass())
	P.box(car, Vector3(1.85, 0.85, 1.5), Vector3(-0.65, 1.58, 0), P.mat(Color(0.48, 0.45, 0.32), 0.95))


# ------------------------------------------------------------------ Austin Mini (1959)

static func _mini(car: Node3D, body: Material) -> void:
	var hub := _chrome()
	for wx in [1.05, -1.05]:
		for wz in [-0.6, 0.6]:
			_wheel(car, wx, wz, 0.25, hub)
	P.box(car, Vector3(3.0, 0.55, 1.38), Vector3(0, 0.6, 0), body)
	_ell(car, Vector3(0.5, 0.55, 1.38), Vector3(1.38, 0.6, 0), body)
	_ell(car, Vector3(0.4, 0.55, 1.38), Vector3(-1.42, 0.6, 0), body)
	P.box(car, Vector3(1.9, 0.46, 1.28), Vector3(-0.15, 1.1, 0), _glass())
	P.box(car, Vector3(1.95, 0.06, 1.32), Vector3(-0.15, 1.36, 0), P.mat(Color(0.95, 0.94, 0.9), 0.5))   # le toit blanc
	P.box(car, Vector3(0.04, 0.22, 0.6), Vector3(1.62, 0.62, 0), _chrome())   # la calandre moustache
	for z in [-0.5, 0.5]:
		_lamp(car, Vector3(1.55, 0.78, z), 0.09)
		_tail(car, Vector3(-1.62, 0.7, z))
