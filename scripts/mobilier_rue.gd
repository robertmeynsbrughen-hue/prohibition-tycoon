extends Node
## Le mobilier urbain des autres rues : bouches d'incendie, boîtes aux lettres, poubelles, bancs, distributeurs de journaux,
## arbres en bacs, et des voitures garées le long de State Street devant la villa et le parc.
## Purement décoratif. Les voitures garées suivent l'époque (reconstruites chaque année).

const P := preload("res://scripts/props.gd")
const D := preload("res://scripts/data.gd")
const NAT := preload("res://scripts/nature.gd")

const Y := 0.15                      # dessus des trottoirs

var main
var node: Node3D
var cars_node: Node3D
var smalls: Array = []               # petits objets masqués quand la caméra est très loin
var cars_year := -1
var _t := 0.0
var m_red: Material
var m_iron: Material
var m_wood: Material
var m_mail: Material
var m_bin: Material


func setup(m) -> void:
	main = m


func _process(delta: float) -> void:
	if main == null or main.level0 == null or bool(main.in_title or main.booting):
		return
	if node == null or not is_instance_valid(node):
		_build()
	_t -= delta
	if _t > 0.0:
		return
	_t = 2.0
	var y: int = int(main.cal_date()[0])
	if y != cars_year:
		cars_year = y
		_build_cars()


func _build() -> void:
	smalls = []
	node = Node3D.new()
	node.name = "MobilierUrbain"
	main.level0.add_child(node)
	m_red = P.mat(Color(0.72, 0.12, 0.08), 0.5)
	m_iron = P.metal(Color(0.12, 0.12, 0.13), 0.5)
	m_wood = P.mat(Color(0.45, 0.3, 0.17), 0.8)
	m_mail = P.mat(Color(0.2, 0.3, 0.22), 0.5)
	m_bin = P.metal(Color(0.3, 0.32, 0.31), 0.6)
	var cx := D.CROSS_X
	var bz := D.BACK_Z
	# ---- Maxwell Street, côté ouest (x = cx − 3,3) et côté est (x = cx + 3,3), au bord du trottoir
	for it in [[-48.0, "borne"], [-36.0, "poubelle"], [-18.0, "boite"], [-6.0, "banc_e"], [14.0, "borne"], [38.0, "poubelle"]]:
		_item(String(it[1]), Vector3(cx - 3.3, Y, float(it[0])), PI / 2.0)
	for it2 in [[-50.0, "poubelle"], [-38.0, "borne"], [-20.0, "journaux"], [-3.0, "poubelle"], [15.0, "banc_o"], [26.0, "borne"], [43.0, "poubelle"]]:
		_item(String(it2[1]), Vector3(cx + 3.3, Y, float(it2[0])), -PI / 2.0)
	# ---- la ruelle : poubelles en grappes, caisses, une bouche d'incendie
	for ax in [-50.0, -38.0, -27.0, 14.0, 30.0, 44.0]:
		_item("poubelle", Vector3(ax, Y, bz + 3.3), 0.0)
		_item("poubelle", Vector3(ax + 0.7, Y, bz + 3.4), 0.0)
		if int(ax) % 2 == 0:
			P.box(node, Vector3(0.7, 0.55, 0.6), Vector3(ax + 1.5, Y + 0.28, bz + 3.4), m_wood)
	for ax2 in [-45.0, -8.0, 44.0]:          # rien devant le palais de justice (x 19 à 41)
		_item("borne" if int(ax2) % 2 == 0 else "poubelle", Vector3(ax2, Y, bz - 3.3), PI)
	# ---- la ruelle O'Leary : réverbères des deux côtés, arbres d'alignement, une cabine téléphonique
	for lx in [-50.0, -26.0, 24.0, 46.0]:
		main._lamp(Vector3(lx, Y, bz + 3.4))
	for lx2 in [-42.0, -28.0, -2.0, 8.0, 45.5, 52.0]:
		main._lamp(Vector3(lx2, Y, bz - 3.4))
	for tx2 in [-52.0, -34.0, 4.0, 48.0]:
		_tree(Vector3(tx2, Y, bz - 4.0), 0.75)
	for tx3 in [-44.0, 36.0, 52.0]:
		_tree(Vector3(tx3, Y, bz + 4.2), 0.75)
	_phone_booth(Vector3(-5.0, Y, bz - 4.3))
	# ---- le trottoir d'en face de State Street, au bord de la chaussée
	for it3 in [[-57.0, "borne"], [-27.0, "borne"], [11.0, "boite"], [24.0, "poubelle"], [42.0, "borne"], [52.0, "journaux"]]:
		_item(String(it3[1]), Vector3(float(it3[0]), Y, 9.5), PI)
	# ---- State Street devant la villa et le parc : bancs tournés vers la rue, poubelles, bornes
	for bxp in [-102.0, -90.0, -78.0, -66.0]:
		_item("banc_n", Vector3(bxp, Y, 11.6), PI)
		_item("poubelle", Vector3(bxp + 1.4, Y, 11.7), 0.0)
	for it4 in [[-100.0, "boite"], [-95.0, "borne"], [-73.0, "borne"]]:
		_item(String(it4[1]), Vector3(float(it4[0]), Y, 1.4), 0.0)
	# ---- la rue de liaison : bancs face à la chaussée, arbres en bacs, une bouche d'incendie
	_item("borne", Vector3(-44.5, Y, 24.0), -PI / 2.0)
	_item("poubelle", Vector3(-44.5, Y, 31.0), -PI / 2.0)
	_item("boite", Vector3(-44.5, Y, 35.0), -PI / 2.0)
	# ---- Lakeside Avenue : bancs le long du parc, arbres et boîtes aux lettres devant les pavillons
	var az: float = 40.4              # Lakeside Avenue (PARK_Z1 + 4,4 dans main.gd)
	for bx2 in [-96.0, -81.0, -66.0, -54.0]:
		_item("banc_s", Vector3(bx2, Y, az - 4.2), 0.0)
	for tx in [-104.0, -92.0, -80.0, -68.0, -56.0]:
		_tree(Vector3(tx, Y, az + 3.4))
	for it5 in [[-98.0, "boite"], [-86.0, "borne"], [-62.0, "poubelle"], [-46.0, "borne"]]:
		_item(String(it5[1]), Vector3(float(it5[0]), Y, az + 3.4), PI)


func _item(kind: String, p: Vector3, rot: float) -> void:
	var g := Node3D.new()
	g.position = p
	g.rotation.y = rot
	node.add_child(g)
	smalls.append(g)
	g.visible = not bool(main.far_view)
	match kind:
		"borne":
			# bouche d'incendie rouge
			P.cyl(g, 0.13, 0.55, Vector3(0, 0.28, 0), m_red)
			P.sphere(g, 0.14, Vector3(0, 0.56, 0), m_red, true)
			P.cyl(g, 0.17, 0.06, Vector3(0, 0.05, 0), m_red)
			for s in [-1.0, 1.0]:
				var nz := P.cyl(g, 0.05, 0.12, Vector3(s * 0.16, 0.38, 0), m_red)
				nz.rotation.z = PI / 2.0
		"boite":
			# boîte aux lettres de l'U.S. Mail, sur pieds
			P.box(g, Vector3(0.48, 0.75, 0.42), Vector3(0, 0.75, 0), m_mail)
			var top := P.cyl(g, 0.21, 0.48, Vector3(0, 1.12, 0), m_mail)
			top.rotation.z = PI / 2.0
			for lx in [-0.18, 0.18]:
				P.box(g, Vector3(0.05, 0.4, 0.05), Vector3(lx, 0.2, 0), m_iron)
			P.box(g, Vector3(0.3, 0.04, 0.02), Vector3(0, 0.98, 0.22), m_iron)
			var l := P.label(g, "U.S. MAIL", Vector3(0, 0.75, 0.215), 22, Color(0.95, 0.9, 0.7))
			l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			l.pixel_size = 0.004
		"poubelle":
			# corbeille grillagée
			P.cyl(g, 0.24, 0.75, Vector3(0, 0.38, 0), m_bin, 0.21)
			P.cyl(g, 0.25, 0.04, Vector3(0, 0.76, 0), m_iron)
		"journaux":
			# distributeur de journaux à pièces
			P.box(g, Vector3(0.45, 0.85, 0.4), Vector3(0, 0.43, 0), P.mat(Color(0.15, 0.25, 0.45), 0.5))
			P.box(g, Vector3(0.36, 0.3, 0.02), Vector3(0, 0.62, 0.21), P.mat(Color(0.8, 0.85, 0.9, 1.0), 0.1))
			P.box(g, Vector3(0.3, 0.02, 0.24), Vector3(0, 0.55, 0.06), P.mat(Color(0.92, 0.9, 0.84), 0.9))
		"banc_n", "banc_s", "banc_e", "banc_o":
			# banc public : lattes de bois, pieds en fonte (la rotation du nœud le tourne vers la rue)
			for k in 3:
				P.box(g, Vector3(1.6, 0.05, 0.12), Vector3(0, 0.45, -0.12 + k * 0.13), m_wood)
			for k2 in 2:
				P.box(g, Vector3(1.6, 0.1, 0.04), Vector3(0, 0.62 + k2 * 0.16, -0.24), m_wood)
			for lx2 in [-0.7, 0.7]:
				P.box(g, Vector3(0.06, 0.45, 0.4), Vector3(lx2, 0.22, -0.05), m_iron)
				P.box(g, Vector3(0.06, 0.45, 0.04), Vector3(lx2, 0.62, -0.26), m_iron)


func set_far(far: bool) -> void:
	for g in smalls:
		if is_instance_valid(g):
			(g as Node3D).visible = not far


func _tree(p: Vector3, s := 1.0) -> void:
	# un arbre d'alignement dans son bac de pierre
	P.box(node, Vector3(1.1, 0.35, 1.1) * s, p + Vector3(0, 0.17 * s, 0), P.mat(Color(0.62, 0.58, 0.5), 0.9))
	P.box(node, Vector3(0.95 * s, 0.05, 0.95 * s), p + Vector3(0, 0.36 * s, 0), P.mat(Color(0.25, 0.18, 0.12), 0.95))
	P.cyl(node, 0.12 * s, 2.2 * s, p + Vector3(0, 1.4 * s, 0), P.mat(Color(0.3, 0.22, 0.15), 0.95))
	NAT.leaf(node, 1.3 * s, p + Vector3(0, 3.0 * s, 0), Color(0.2, 0.4, 0.17))
	NAT.leaf(node, 0.9 * s, p + Vector3(0.5, 2.6, 0.3) * s, Color(0.24, 0.44, 0.19))


func _phone_booth(p: Vector3) -> void:
	# cabine téléphonique en bois verni, vitrée, avec son enseigne éclairée « TELEPHONE »
	var g := Node3D.new()
	g.position = p
	node.add_child(g)
	var wood := P.mat(Color(0.35, 0.2, 0.1), 0.5)
	var glass := P.mat(Color(0.75, 0.85, 0.95, 0.3), 0.1)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for cx in [-0.45, 0.45]:
		for cz in [-0.45, 0.45]:
			P.box(g, Vector3(0.1, 2.3, 0.1), Vector3(cx, 1.15, cz), wood)
	P.box(g, Vector3(1.0, 0.25, 1.0), Vector3(0, 2.38, 0), wood)
	P.box(g, Vector3(1.0, 0.35, 1.0), Vector3(0, 0.18, 0), wood)
	for side in [[Vector3(0.9, 1.8, 0.03), Vector3(0, 1.25, 0.47)], [Vector3(0.9, 1.8, 0.03), Vector3(0, 1.25, -0.47)], [Vector3(0.03, 1.8, 0.9), Vector3(0.47, 1.25, 0)], [Vector3(0.03, 1.8, 0.9), Vector3(-0.47, 1.25, 0)]]:
		P.box(g, side[0], side[1], glass)
	P.box(g, Vector3(0.3, 0.4, 0.12), Vector3(0, 1.5, -0.38), P.mat(Color(0.1, 0.1, 0.1), 0.4))
	P.box(g, Vector3(0.9, 0.18, 0.03), Vector3(0, 2.25, 0.5), P.emissive(Color(0.95, 0.92, 0.75), 1.4))
	var l := P.label(g, "TELEPHONE", Vector3(0, 2.25, 0.53), 24, Color(0.15, 0.2, 0.45))
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.pixel_size = 0.004
	P.light(g, Vector3(0, 2.0, 0), 3.0, Color(1.0, 0.9, 0.7), 0.6)


func _build_cars() -> void:
	# voitures garées le long de State Street, devant la villa et le parc (pas devant le portail de la villa)
	if cars_node != null and is_instance_valid(cars_node):
		cars_node.queue_free()
	cars_node = Node3D.new()
	cars_node.name = "VoituresGarees"
	node.add_child(cars_node)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + cars_year
	for x in [-108.0, -101.5, -95.0, -77.0, -71.0]:
		if rng.randf() < 0.75:
			main.street_car(main.street_model(), cars_node, Vector3(x, 0, 2.9), PI, main.civilian_traffic_color())
	for x2 in [-106.0, -99.5, -93.0, -74.0, -67.5, -61.5]:
		if rng.randf() < 0.75:
			main.street_car(main.street_model(), cars_node, Vector3(x2, 0, 8.6), 0.0, main.civilian_traffic_color())
