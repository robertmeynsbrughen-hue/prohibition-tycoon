extends Node
## La villa Bellavista : un manoir au bout de State Street, après la blanchisserie, derrière une grille en fer forgé.
## Le Parrain l'achète sur son propre compte et y vit : gardes à la grille, chien, fontaine, et une grande cour pavée
## où l'on voit six de ses voitures, choisies par le joueur. Chaque matin, il part de chez lui pour Joe's.

const E := preload("res://scripts/empire_data.gd")
const P := preload("res://scripts/props.gd")
const PERSON := preload("res://scripts/person.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const GREEN := Color(0.55, 0.9, 0.5)
const RED := Color(1.0, 0.45, 0.35)

const NAME := "Villa Bellavista"
const PRICE := 40000.0
const GUARDS := 4
const CENTER := Vector3(-66.0, 0, -12.5)      # au bout de State Street, côté nord, bien après la blanchisserie
const GATE := Vector3(-66.0, 0, -1.5)
const SLOTS := 6
const SPOTS := [Vector3(-10.8, 0, 2.6), Vector3(-10.8, 0, 5.6), Vector3(-10.8, 0, 8.6), Vector3(10.8, 0, 2.6), Vector3(10.8, 0, 5.6), Vector3(10.8, 0, 8.6)]

var main
var emp
var owned := false
var shown: Array = []               # voitures exposées dans la cour : "g:<id>" (garage) ou "c:<id>" (collection)
var node: Node3D


func setup(m, e) -> void:
	main = m
	emp = e
	call_deferred("refresh_visuals")


func _era() -> float:
	return float(main.era_price_mult())


func price() -> float:
	return PRICE * _era()


func upkeep() -> float:
	return 12.0 * GUARDS * float(main.wage_mult())


func respect_bonus() -> float:
	return 8.0 if owned else 0.0


func prestige() -> int:
	return 30 if owned else 0


## les voitures disponibles : celles du garage de la famille et celles de la collection du Parrain
func choices() -> Array:
	var out: Array = []
	for id in emp.owned_cars:
		if E.VEHICLES.has(id):
			out.append(["g:" + String(id), String(E.VEHICLES[id]["nom"])])
	for c in emp.collection:
		if main.coll_car_spec(String(c)).size() > 0:
			out.append(["c:" + String(c), main.coll_name(String(c)).split(" (")[0]])
	return out


func buy() -> void:
	if owned or float(emp.parrain) < price():
		return
	emp.parrain = float(emp.parrain) - price()
	owned = true
	if shown.is_empty():
		for ch in choices():
			if shown.size() < SLOTS:
				shown.append(ch[0])
	main.headline("LE PATRON DE JOE'S S'INSTALLE À LA VILLA BELLAVISTA", "Une grille en fer forgé, des gardes en pardessus et une cour pleine de voitures de luxe : le bout de State Street a un nouveau voisin, et les voisins ne posent pas de questions.")
	refresh_visuals()
	emp.refresh()


func toggle_car(key: String) -> void:
	if shown.has(key):
		shown.erase(key)
	elif shown.size() < SLOTS:
		shown.append(key)
	else:
		main.show_banner("La cour ne tient que %d voitures : retires-en une d'abord." % SLOTS)
		return
	refresh_visuals()
	emp.refresh()


func on_day() -> String:
	if party_day >= 0 and int(main.day) > party_day:
		party_day = -1
		_party_end()
	if not owned:
		return ""
	main.pay_dirty_first(upkeep())
	main.book("hommes", -upkeep())
	return ""


## le point de départ du Parrain le matin (vide s'il n'habite pas ici)
func morning_start() -> Vector3:
	return GATE + Vector3(0, 0, -3.0) if owned else Vector3.ZERO


# ================================================================== LE DÉCOR

const CREAM_STONE := Color(0.88, 0.84, 0.76)


func _win(p: Node3D, pos: Vector3, w: float, h: float, ry: float, lit: bool, stone_d: Material) -> void:
	# grande fenêtre cintrée : vitre éclairée, demi-lune, encadrement et clé de voûte, balconnet
	var f := Node3D.new()
	f.position = pos
	f.rotation.y = ry
	p.add_child(f)
	var glass: Material = win_a if lit else win_b
	P.box(f, Vector3(w, h, 0.06), Vector3(0, 0, 0.0), glass)
	var arch := P.cyl(f, w / 2.0, 0.06, Vector3(0, h / 2.0, 0), glass)
	arch.rotation.x = PI / 2.0
	P.box(f, Vector3(w + 0.24, 0.12, 0.16), Vector3(0, -h / 2.0 - 0.06, 0.06), stone_d)
	for s in [-1.0, 1.0]:
		P.box(f, Vector3(0.12, h, 0.12), Vector3(s * (w / 2.0 + 0.06), 0, 0.05), stone_d)
	P.box(f, Vector3(0.18, 0.26, 0.14), Vector3(0, h / 2.0 + w / 2.0 + 0.05, 0.05), stone_d)
	P.box(f, Vector3(0.05, h * 0.9, 0.07), Vector3(0, 0, 0.03), P.mat(Color(0.9, 0.88, 0.82), 0.6))


func _balustrade(p: Node3D, a: Vector3, b: Vector3, m: Material) -> void:
	var d := b - a
	var L := d.length()
	var r := P.box(p, Vector3(L, 0.1, 0.3), (a + b) / 2.0 + Vector3(0, 0.75, 0), m)
	r.rotation.y = -atan2(d.z, d.x)
	var base := P.box(p, Vector3(L, 0.12, 0.34), (a + b) / 2.0 + Vector3(0, 0.06, 0), m)
	base.rotation.y = -atan2(d.z, d.x)
	var n := int(L / 0.35)
	for i in n + 1:
		var q := a + d * (float(i) / maxf(1.0, n))
		P.cyl(p, 0.07, 0.6, q + Vector3(0, 0.42, 0), m, 0.05)


func _quoins(p: Node3D, pos: Vector3, h: float, m: Material) -> void:
	var k := int(h / 0.6)
	for i in k:
		var wq := 0.5 if i % 2 == 0 else 0.34
		P.box(p, Vector3(wq, 0.28, wq), pos + Vector3(0, 0.3 + i * 0.6, 0), m)


func refresh_visuals() -> void:
	if main.level0 == null:
		return
	if node != null and is_instance_valid(node):
		node.queue_free()
	node = Node3D.new()
	node.position = CENTER
	main.level0.add_child(node)
	var stone := P.mat(CREAM_STONE, 0.8)
	var stone_d := P.mat(Color(0.74, 0.69, 0.6), 0.8)
	var marble := P.mat(Color(0.94, 0.93, 0.9), 0.25)
	var iron := P.mat(Color(0.06, 0.06, 0.07), 0.5)
	var gold := P.metal(Color(0.88, 0.7, 0.3), 0.2)
	var copper := P.mat(Color(0.32, 0.52, 0.46), 0.6)
	var hedge := P.mat(Color(0.12, 0.3, 0.13), 0.95)
	var lawn := P.mat(Color(0.2, 0.37, 0.17), 0.95)
	var brick := P.tmat(Color(0.5, 0.28, 0.2), "brique", 1.0)
	# (la chaussée et les trottoirs devant le domaine sont tracés par main.gd : State Street va jusqu'à WEST_END)
	# ---- le parc : pelouse, mur d'enceinte en pierre surmonté d'une grille aux pointes dorées
	P.box(node, Vector3(42.0, 0.08, 22.0), Vector3(-6.0, 0.04, 0), lawn)
	var fence_z := 11.0
	# grille sur muret côté rue (de part et d'autre du portail), murs de côté, grand mur du fond
	_fence(node, Vector3(2.5, 0, fence_z), Vector3(15.0, 0, fence_z), stone, iron, gold)
	_fence(node, Vector3(-27.0, 0, fence_z), Vector3(-2.5, 0, fence_z), stone, iron, gold)
	_fence(node, Vector3(15.0, 0, -10.8), Vector3(15.0, 0, fence_z), stone, iron, gold)
	_fence(node, Vector3(-27.0, 0, -10.8), Vector3(-27.0, 0, fence_z), stone, iron, gold)
	for pp in [Vector3(15.0, 0, fence_z), Vector3(15.0, 0, 0.0), Vector3(15.0, 0, -10.8), Vector3(-15.0, 0, fence_z), Vector3(-27.0, 0, fence_z), Vector3(-27.0, 0, 0.0), Vector3(-27.0, 0, -10.8)]:
		P.box(node, Vector3(0.8, 2.8, 0.8), pp + Vector3(0, 1.4, 0), stone)
		P.cyl(node, 0.3, 0.45, pp + Vector3(0, 3.0, 0), stone_d, 0.18)
	P.box(node, Vector3(42.4, 3.0, 0.45), Vector3(-6.0, 1.5, -11.0), stone)
	_west_garden(stone, stone_d, marble, hedge, gold, iron)
	# le portail monumental : piliers à bossages, lanternes, battants ouverts, le nom en lettres dorées
	for gx in [-2.8, 2.8]:
		P.box(node, Vector3(1.1, 3.8, 1.1), Vector3(gx, 1.9, fence_z), stone)
		_quoins(node, Vector3(gx, 0, fence_z), 3.6, stone_d)
		P.box(node, Vector3(1.3, 0.25, 1.3), Vector3(gx, 3.9, fence_z), stone_d)
		P.cyl(node, 0.35, 0.6, Vector3(gx, 4.3, fence_z), stone_d, 0.22)
		P.sphere(node, 0.2, Vector3(gx, 4.75, fence_z), gold)
		P.box(node, Vector3(0.3, 0.5, 0.3), Vector3(gx, 3.2, fence_z + 0.7), iron)
		P.box(node, Vector3(0.22, 0.38, 0.22), Vector3(gx, 3.2, fence_z + 0.7), P.emissive(Color(1.0, 0.85, 0.55), 2.2))
		P.light(node, Vector3(gx, 3.2, fence_z + 1.2), 6.0, Color(1.0, 0.85, 0.55), 1.3)
	P.box(node, Vector3(5.6, 0.5, 0.2), Vector3(0, 4.15, fence_z), iron)
	var plate := P.label(node, NAME.to_upper(), Vector3(0, 4.15, fence_z + 0.12), 46, Color(1.0, 0.82, 0.4))
	plate.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	plate.pixel_size = 0.0055
	for s2 in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(s2 * 2.2, 0, fence_z)
		leaf.rotation.y = s2 * 1.25
		node.add_child(leaf)
		for k3 in 9:
			var bar_h: float = 2.6 + 0.35 * sin(float(k3) / 8.0 * PI)
			P.box(leaf, Vector3(0.04, bar_h, 0.04), Vector3(-s2 * (0.1 + k3 * 0.24), bar_h / 2.0, 0), iron)
			P.cyl(leaf, 0.04, 0.12, Vector3(-s2 * (0.1 + k3 * 0.24), bar_h + 0.06, 0), gold, 0.0)
		P.box(leaf, Vector3(2.1, 0.06, 0.06), Vector3(-s2 * 1.05, 0.25, 0), iron)
		P.box(leaf, Vector3(2.1, 0.06, 0.06), Vector3(-s2 * 1.05, 1.4, 0), iron)
		P.sphere(leaf, 0.2, Vector3(-s2 * 1.05, 1.9, 0), gold)
	if not owned:
		var fs := P.label(node, "À VENDRE · %s\n(compte du Parrain)" % main._usd(price()), Vector3(0, 1.5, fence_z + 0.5), 34, Color(0.95, 0.9, 0.75))
		fs.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		fs.pixel_size = 0.0045
	# ---- la cour d'honneur : pavés, allée circulaire, fontaine à statue, réverbères, buis taillés
	P.box(node, Vector3(14.0, 0.06, 14.0), Vector3(0, 0.1, 4.0), P.tmat(Color(0.62, 0.57, 0.5), "pave", 1.6))
	for side3 in [-1.0, 1.0]:
		P.box(node, Vector3(6.5, 0.06, 10.0), Vector3(side3 * 11.0, 0.1, 5.0), P.tmat(Color(0.55, 0.52, 0.48), "pave", 1.6))
	P.cyl(node, 3.6, 0.07, Vector3(0, 0.12, 4.5), P.mat(Color(0.2, 0.35, 0.16), 0.95))
	P.cyl(node, 2.4, 0.55, Vector3(0, 0.38, 4.5), marble)
	P.cyl(node, 2.2, 0.06, Vector3(0, 0.66, 4.5), P.mat(Color(0.25, 0.42, 0.58, 0.85), 0.05))
	P.cyl(node, 0.35, 1.4, Vector3(0, 1.3, 4.5), marble)
	P.cyl(node, 1.0, 0.18, Vector3(0, 2.05, 4.5), marble, 0.7)
	P.cyl(node, 0.22, 0.9, Vector3(0, 2.55, 4.5), marble)
	P.sphere(node, 0.28, Vector3(0, 3.15, 4.5), gold)
	for lx in [-6.2, 6.2]:
		for lz in [0.0, 9.5]:
			P.cyl(node, 0.07, 3.0, Vector3(lx, 1.5, lz), iron)
			P.sphere(node, 0.2, Vector3(lx, 3.1, lz), P.emissive(Color(1.0, 0.88, 0.6), 2.4))
			P.light(node, Vector3(lx, 3.0, lz), 7.0, Color(1.0, 0.85, 0.6), 1.0)
	for tx in [-6.6, -4.4, 4.4, 6.6]:
		P.cyl(node, 0.3, 0.4, Vector3(tx, 0.3, 10.2), stone_d)
		P.cyl(node, 0.32, 1.4, Vector3(tx, 1.15, 10.2), hedge, 0.02)
	# ---- le château : corps central à trois étages et toit à la Mansart en cuivre vert-de-gris,
	# deux ailes en avancée, portique à six colonnes, fronton, balcon, perron monumental
	var house := Node3D.new()
	node.add_child(house)
	# corps central
	P.box(house, Vector3(14.0, 10.2, 7.0), Vector3(0, 5.1, -6.5), stone)
	P.box(house, Vector3(14.4, 0.5, 7.4), Vector3(0, 10.45, -6.5), stone_d)
	P.box(house, Vector3(13.4, 2.4, 6.4), Vector3(0, 11.9, -6.5), copper)
	P.box(house, Vector3(12.2, 0.25, 5.2), Vector3(0, 13.2, -6.5), copper)
	for dx in [-4.8, -2.4, 0.0, 2.4, 4.8]:
		P.box(house, Vector3(1.1, 1.3, 0.8), Vector3(dx, 12.0, -3.1), stone)
		P.box(house, Vector3(0.7, 0.8, 0.05), Vector3(dx, 11.95, -2.68), win_a)
		var dr := P.box(house, Vector3(1.3, 0.12, 1.0), Vector3(dx, 12.75, -3.1), copper)
		dr.rotation.x = 0.0
	for chx in [-5.8, 5.8]:
		P.box(house, Vector3(0.9, 2.2, 0.9), Vector3(chx, 13.6, -6.5), brick)
		P.box(house, Vector3(1.1, 0.2, 1.1), Vector3(chx, 14.75, -6.5), stone_d)
	_balustrade(house, Vector3(-7.0, 10.7, -3.0), Vector3(7.0, 10.7, -3.0), stone_d)
	for qx in [-7.0, 7.0]:
		_quoins(house, Vector3(qx, 0, -3.0), 10.0, stone_d)
	# les cordons de pierre entre les étages
	for fy in [3.4, 6.8]:
		P.box(house, Vector3(14.3, 0.18, 0.2), Vector3(0, fy, -2.95), stone_d)
	for fl in 3:
		for wx in 6:
			var x := -6.0 + wx * 2.4
			if absf(x) < 3.0 and fl < 2:
				continue
			_win(house, Vector3(x, 1.5 + fl * 3.4, -2.97), 1.1, 1.9, 0.0, (wx + fl) % 4 != 0, stone_d)
	# portique : six colonnes, entablement, fronton triangulaire, balcon au-dessus, porte d'entrée
	for cx in [-2.75, -1.65, -0.55, 0.55, 1.65, 2.75]:
		P.cyl(house, 0.28, 0.3, Vector3(cx, 1.05, -1.4), stone_d)
		P.cyl(house, 0.24, 5.6, Vector3(cx, 4.0, -1.4), marble)
		P.box(house, Vector3(0.62, 0.22, 0.62), Vector3(cx, 6.9, -1.4), stone_d)
	P.box(house, Vector3(6.6, 0.6, 2.6), Vector3(0, 7.3, -1.9), stone_d)
	for s4 in [-1.0, 1.0]:
		var ped := P.box(house, Vector3(3.7, 0.3, 2.7), Vector3(s4 * 1.6, 8.15, -1.9), stone)
		ped.rotation.z = -s4 * 0.38
	P.box(house, Vector3(6.4, 0.25, 0.2), Vector3(0, 7.65, -0.62), stone_d)
	P.sphere(house, 0.35, Vector3(0, 8.65, -0.7), gold)
	P.box(house, Vector3(1.8, 3.0, 0.1), Vector3(0, 1.6 + 0.9, -2.95), P.mat(Color(0.25, 0.12, 0.06), 0.35))
	var fan := P.cyl(house, 0.9, 0.1, Vector3(0, 4.1, -2.95), win_a)
	fan.rotation.x = PI / 2.0
	P.box(house, Vector3(0.12, 0.12, 0.12), Vector3(0.5, 2.4, -2.88), gold)
	# perron monumental en marbre
	for st in 5:
		P.box(house, Vector3(7.6 - st * 0.4, 0.2, 3.2 - st * 0.35), Vector3(0, 0.1 + st * 0.2, -1.3 - st * 0.17), marble)
	for s5 in [-1.0, 1.0]:
		P.box(house, Vector3(0.5, 1.4, 3.2), Vector3(s5 * 3.95, 0.7, -1.3), stone_d)
		P.cyl(house, 0.35, 0.5, Vector3(s5 * 3.95, 1.65, -0.2), stone_d, 0.25)
		P.sphere(house, 0.25, Vector3(s5 * 3.95, 2.05, -0.2), P.mat(Color(0.2, 0.42, 0.18), 0.9))
	# les deux ailes, à deux étages, avec terrasse à balustres
	for s6 in [-1.0, 1.0]:
		var wx0: float = s6 * 10.0
		P.box(house, Vector3(6.0, 6.8, 10.0), Vector3(wx0, 3.4, -5.0), stone)
		P.box(house, Vector3(6.3, 0.4, 10.3), Vector3(wx0, 7.0, -5.0), stone_d)
		_balustrade(house, Vector3(wx0 - 3.0, 7.2, 0.0), Vector3(wx0 + 3.0, 7.2, 0.0), stone_d)
		_balustrade(house, Vector3(wx0 + s6 * 3.0, 7.2, 0.0), Vector3(wx0 + s6 * 3.0, 7.2, -10.0), stone_d)
		for qx2 in [wx0 - 3.0, wx0 + 3.0]:
			_quoins(house, Vector3(qx2, 0, 0.0), 6.6, stone_d)
		P.box(house, Vector3(6.2, 0.18, 0.2), Vector3(wx0, 3.4, 0.05), stone_d)
		for fl2 in 2:
			for k4 in 2:
				_win(house, Vector3(wx0 - 1.4 + k4 * 2.8, 1.5 + fl2 * 3.4, 0.03), 1.1, 1.9, 0.0, (k4 + fl2) % 3 != 0, stone_d)
			# fenêtres sur la cour d'honneur
			for k5 in 2:
				_win(house, Vector3(wx0 - s6 * 3.03, 1.5 + fl2 * 3.4, -2.0 - k5 * 2.6), 1.0, 1.9, -s6 * PI / 2.0, k5 % 2 == fl2 % 2, stone_d)
	P.light(house, Vector3(0, 3.0, 0.5), 9.0, Color(1.0, 0.85, 0.6), 1.6)
	# ---- les aires de stationnement : marquage au sol et candélabres à trois globes entre les places
	var paint := P.mat(Color(0.92, 0.9, 0.82), 0.6)
	for sx in [-1.0, 1.0]:
		for lz in [1.1, 4.1, 7.1, 10.1]:
			var line := P.box(node, Vector3(4.2, 0.02, 0.08), Vector3(sx * 10.8, 0.14, lz), paint)
			line.rotation.y = -sx * 0.25
		for pz in [1.1, 4.1, 7.1, 10.1]:
			var px: float = sx * 13.6
			P.cyl(node, 0.22, 0.3, Vector3(px, 0.25, pz), stone_d)
			P.cyl(node, 0.06, 3.2, Vector3(px, 1.8, pz), iron)
			P.box(node, Vector3(0.9, 0.05, 0.05), Vector3(px - sx * 0.3, 3.3, pz), iron)
			for gl in [-0.35, 0.0, 0.35]:
				P.sphere(node, 0.15, Vector3(px - sx * 0.3 + gl * sx, 3.45 + (0.12 if gl == 0.0 else 0.0), pz), P.emissive(Color(1.0, 0.9, 0.65), 2.4))
			P.light(node, Vector3(px - sx * 1.4, 3.1, pz), 6.5, Color(1.0, 0.88, 0.62), 1.3)
	# ---- les voitures : trois de chaque côté, sur les aires pavées devant les ailes, rangées en épi vers la fontaine
	if owned:
		var i := 0
		for key in shown:
			if i >= SPOTS.size():
				break
			var pos: Vector3 = SPOTS[i]
			var rot := 0.25 if pos.x < 0.0 else PI - 0.25
			var k := String(key)
			if k.begins_with("g:"):
				main.make_car(k.substr(2), node, pos, rot)
			elif k.begins_with("c:"):
				main._coll_car(k.substr(2), node, pos, rot)
			i += 1
		# le chauffeur près des voitures, les gardes à la grille et dans la cour, la guérite, le chien
		P.box(node, Vector3(1.3, 2.4, 1.3), Vector3(4.6, 1.2, fence_z - 1.4), stone)
		P.box(node, Vector3(1.5, 0.2, 1.5), Vector3(4.6, 2.5, fence_z - 1.4), copper)
		P.box(node, Vector3(0.7, 0.8, 0.05), Vector3(4.6, 1.5, fence_z - 0.73), win_a)
		for gp in [[Vector3(-3.6, 0, fence_z + 0.8), 0.0, "thompson"], [Vector3(3.6, 0, fence_z + 0.8), 0.0, "pompe"], [Vector3(-6.8, 0, 4.5), 1.4, "revolver"], [Vector3(6.8, 0, 2.0), -1.6, "revolver"], [Vector3(-1.2, 1.0, -0.9), 0.0, "thompson"]]:
			var gd = PERSON.new()
			node.add_child(gd)
			gd.setup(main, "gangster", Color(0.13, 0.13, 0.15), Color(0.1, 0.1, 0.1), "fedora")
			gd.state = "idle"
			gd.position = gp[0]
			gd.rotation.y = gp[1]
			gd.set_weapon(String(gp[2]))
		var drv = PERSON.new()
		node.add_child(drv)
		drv.setup(main, "passant", Color(0.08, 0.08, 0.1), Color(0.08, 0.08, 0.1), "cap")
		drv.state = "idle"
		drv.position = Vector3(-8.0, 0, 9.8)
		drv.rotation.y = 0.4
		var dog := Node3D.new()
		dog.position = Vector3(-1.8, 0, fence_z + 1.0)
		node.add_child(dog)
		var fur := P.mat(Color(0.1, 0.08, 0.06), 0.9)
		P.box(dog, Vector3(0.6, 0.25, 0.22), Vector3(0, 0.4, 0), fur)
		P.box(dog, Vector3(0.2, 0.2, 0.18), Vector3(0.36, 0.55, 0), fur)
		for lx2 in [-0.22, 0.22]:
			for lz2 in [-0.08, 0.08]:
				P.box(dog, Vector3(0.05, 0.28, 0.05), Vector3(lx2, 0.14, lz2), fur)
	main._click_area(node, Vector3(0, 2.0, fence_z), Vector3(8.0, 4.0, 1.5), func(): emp.open("manoir"))


# ================================================================== LA VIE DE LA VILLA

var win_a := _glass_mat()           # fenêtres du soir (s'éteignent vers 1 h)
var win_b := _glass_mat()           # fenêtres de la nuit (le Parrain veille tard)
var party_day := -1                 # jour de la réception en cours
var party_cd := 0
var guests_had: Array = []          # invités d'honneur déjà reçus (juge, commissaire, maire, lieutenant)
var party_nodes: Array = []
var receptions := 0
var _lt := 0.0


static func _glass_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.12, 0.14, 0.2)
	m.roughness = 0.15
	m.emission_enabled = true
	m.emission = Color(1.0, 0.78, 0.4)
	m.emission_energy_multiplier = 0.0
	return m


func _process(delta: float) -> void:
	if main == null or main.in_title:
		return
	_lt -= delta
	if _lt > 0.0:
		return
	_lt = 1.0
	# les fenêtres s'allument au crépuscule, la plupart s'éteignent vers 1 h, quelques-unes veillent jusqu'à l'aube
	var h: float = main.hour()
	var nf: float = main.night_factor()
	var party: bool = party_day == int(main.day) and (h >= 19.0 or h < 3.0)
	var evening := h >= 17.0 or h < 1.0 or party
	var late := h >= 17.0 or h < 6.0
	win_a.emission_energy_multiplier = 1.6 * nf if evening else 0.0
	win_b.emission_energy_multiplier = 1.4 * nf if late else 0.0
	win_a.albedo_color = Color(0.95, 0.8, 0.5) if evening and nf > 0.2 else Color(0.12, 0.14, 0.2)
	win_b.albedo_color = Color(0.95, 0.8, 0.5) if late and nf > 0.2 else Color(0.12, 0.14, 0.2)
	# protection policière achetée : une voiture banalisée et deux inspecteurs en civil en face du portail
	var want: bool = owned and main.police_prot()
	var has: bool = police_watch != null and is_instance_valid(police_watch)
	if want and not has:
		_build_police_watch()
	elif has and not want:
		police_watch.queue_free()
		police_watch = null
	# la réception commence à 20 h : les invités arrivent en limousine
	if party_day == int(main.day) and host_away() != "":
		party_day = -1
		_party_end()
	if party_day == int(main.day) and h >= 20.0 and party_nodes.is_empty():
		_party_arrivals()


var police_watch: Node3D = null


func _build_police_watch() -> void:
	if main.level0 == null:
		return
	police_watch = Node3D.new()
	main.level0.add_child(police_watch)
	# sur le trottoir d'en face, entre deux réverbères, le capot tourné vers l'ouest
	var at := Vector3(GATE.x, 0.15, 10.6)
	var car: Node3D = P.glb_car("sedan", police_watch, at, PI, Color(0.03, 0.03, 0.035))
	var lowpoly := car != null
	if not lowpoly:
		car = P.sedan(police_watch, at, Color(0.03, 0.03, 0.035), PI)
	# gyrophare rouge posé sur le toit (aimanté : c'est une voiture banalisée)
	var dome := P.sphere(car, 0.13, Vector3(-0.3, 1.9 if lowpoly else 2.04, 0), P.emissive(Color(1.0, 0.1, 0.05), 2.5), true)
	var lt := P.light(car, Vector3(-0.3, 2.3, 0), 7.0, Color(1.0, 0.15, 0.1), 0.0)
	var tw: Tween = police_watch.create_tween().set_loops()
	tw.tween_property(lt, "light_energy", 2.2, 0.35)
	tw.parallel().tween_property(dome, "scale", Vector3.ONE * 1.15, 0.35)
	tw.tween_property(lt, "light_energy", 0.0, 0.35)
	tw.parallel().tween_property(dome, "scale", Vector3.ONE * 0.85, 0.35)
	# deux inspecteurs en civil : imperméable, chapeau mou, les yeux sur le portail
	var coats := [Color(0.42, 0.36, 0.27), Color(0.3, 0.3, 0.32)]
	for k in 2:
		var cop = PERSON.new()
		police_watch.add_child(cop)
		cop.setup(main, "garde", coats[k], Color(0.15, 0.13, 0.11), "fedora")
		cop.state = "idle"
		cop.position = Vector3(GATE.x + 3.2 + k * 0.9, 0.15, 10.0 + k * 0.6)
		cop.rotation.y = PI + (0.25 if k == 0 else -0.2)


func _fence(p: Node3D, a: Vector3, b: Vector3, stone: Material, iron: Material, gold: Material) -> void:
	# muret de pierre surmonté d'une grille en fer forgé aux pointes dorées
	var d := b - a
	var L := d.length()
	var ry := -atan2(d.z, d.x)
	var mw := P.box(p, Vector3(L, 0.8, 0.45), (a + b) / 2.0 + Vector3(0, 0.4, 0), stone)
	mw.rotation.y = ry
	var top := P.box(p, Vector3(L, 0.05, 0.06), (a + b) / 2.0 + Vector3(0, 2.25, 0), iron)
	top.rotation.y = ry
	var n := int(L / 0.5)
	for i in n + 1:
		var q := a + d * (float(i) / maxf(1.0, n))
		P.box(p, Vector3(0.04, 1.6, 0.04), q + Vector3(0, 1.6, 0), iron)
		P.cyl(p, 0.04, 0.12, q + Vector3(0, 2.45, 0), gold, 0.0)


func _west_garden(stone: Material, stone_d: Material, marble: Material, hedge: Material, gold: Material, iron: Material) -> void:
	# à l'ouest du château : la piscine et la roseraie, derrière une haie
	P.box(node, Vector3(0.9, 1.3, 20.0), Vector3(-15.6, 0.65, 0.0), hedge)
	# la piscine : margelle de marbre, eau turquoise, plongeoir, transats et parasols, cabine de bain
	var pool := Vector3(-21.0, 0, -4.0)
	P.box(node, Vector3(6.6, 0.25, 11.0), pool + Vector3(0, 0.12, 0), marble)
	var water := P.mat(Color(0.2, 0.6, 0.72, 0.9), 0.05)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.emission_enabled = true
	water.emission = Color(0.1, 0.5, 0.6)
	water.emission_energy_multiplier = 0.4
	P.box(node, Vector3(5.6, 0.06, 10.0), pool + Vector3(0, 0.24, 0), water)
	P.box(node, Vector3(0.5, 0.1, 1.8), pool + Vector3(0, 0.75, -5.2), P.mat(Color(0.95, 0.95, 0.92), 0.5))
	P.box(node, Vector3(0.5, 0.75, 0.3), pool + Vector3(0, 0.37, -5.9), stone_d)
	for lz in [-2.0, 0.5, 3.0]:
		for sd in [-1.0, 1.0]:
			var ch := P.box(node, Vector3(0.6, 0.12, 1.7), pool + Vector3(sd * 4.2, 0.3, lz), P.mat(Color(0.95, 0.92, 0.85), 0.7))
			ch.rotation.x = -0.15
	for pz in [-0.8, 4.2]:
		P.cyl(node, 0.04, 2.4, pool + Vector3(-4.2, 1.2, pz), iron)
		P.cyl(node, 1.1, 0.35, pool + Vector3(-4.2, 2.45, pz), P.mat(Color(0.75, 0.12, 0.12) if pz < 0.0 else Color(0.95, 0.93, 0.88), 0.8), 0.05)
	P.box(node, Vector3(2.4, 2.4, 1.8), pool + Vector3(3.6, 1.2, -7.5), stone)
	P.box(node, Vector3(2.6, 0.2, 2.0), pool + Vector3(3.6, 2.5, -7.5), P.mat(Color(0.32, 0.52, 0.46), 0.6))
	# la roseraie : parterres en buis, rosiers rouges et roses, pergola, statue au centre
	var rose := Vector3(-21.0, 0, 7.0)
	var red := P.mat(Color(0.75, 0.08, 0.12), 0.7)
	var pink := P.mat(Color(0.92, 0.5, 0.6), 0.7)
	for bx in [-2.0, 2.0]:
		for bz in [-1.4, 1.4]:
			P.box(node, Vector3(2.8, 0.45, 1.8), rose + Vector3(bx, 0.22, bz), hedge)
			for k in 5:
				P.sphere(node, 0.18, rose + Vector3(bx - 1.0 + k * 0.5, 0.55, bz + (0.3 if k % 2 == 0 else -0.3)), red if (k + int(bx)) % 2 == 0 else pink)
	P.cyl(node, 0.5, 0.6, rose + Vector3(0, 0.3, 0), stone_d)
	P.cyl(node, 0.18, 1.2, rose + Vector3(0, 1.2, 0), marble)
	P.sphere(node, 0.22, rose + Vector3(0, 1.95, 0), marble)
	for gx in [-2.5, 2.5]:
		for gz in [3.0, 4.6]:
			P.box(node, Vector3(0.18, 2.6, 0.18), rose + Vector3(gx, 1.3, gz - 0.8), P.mat(Color(0.95, 0.94, 0.9), 0.6))
	for k2 in 6:
		P.box(node, Vector3(5.4, 0.1, 0.12), rose + Vector3(0, 2.65, 2.0 + k2 * 0.3), P.mat(Color(0.95, 0.94, 0.9), 0.6))
	for k3 in 8:
		P.sphere(node, 0.15, rose + Vector3(-2.5 + k3 * 0.7, 2.75, 2.2 + (k3 % 3) * 0.6), red)


# ---- le retour du soir : la voiture du Parrain remonte State Street jusqu'au portail
func drive_home(car: Node3D, from_parking: bool) -> void:
	if car == null or not is_instance_valid(car):
		return
	var wps: Array = []
	if from_parking:
		wps = [Vector3(32.5, 0, -26.6), Vector3(-18.2, 0, -26.6), Vector3(-18.2, 0, 5.4)]
	wps.append_array([Vector3(GATE.x, 0, 5.4), GATE + Vector3(0, 0, -1.0), GATE + Vector3(0, 0, -6.0)])
	var tw := car.create_tween()
	var cur := car.position
	for w in wps:
		var to: Vector3 = w - cur
		to.y = 0.0
		if to.length() < 0.05:
			continue
		var ang := atan2(-to.z, to.x)
		tw.tween_property(car, "rotation:y", ang, 0.5)
		tw.tween_property(car, "position", w, to.length() / 9.0)
		cur = w
	tw.tween_callback(car.queue_free)


# ---- les réceptions
func party_price() -> float:
	return 4000.0 * _era()


## le Parrain doit être là pour recevoir : pas de réception s'il est en Suisse, en prison ou en attente de procès
func host_away() -> String:
	if main.eur != null and main.eur.on_vacation():
		return "Le Parrain est en Suisse : pas de réception sans le maître de maison."
	if emp.boss_in_prison():
		return "Le Parrain est en prison : pas de réception."
	if not emp.trial.is_empty():
		return "Le Parrain attend son procès : une réception ferait mauvais effet."
	return ""


## l'invité d'honneur de la réception : chacun rapporte quelque chose
const GUESTS := {
	"juge": ["⚖ Un juge fédéral", "Il repart avec une montre en or : le dossier de l'agent Kane perd 25 points de preuves."],
	"commissaire": ["🚓 Le commissaire du quartier", "Une semaine de protection policière offerte : pression à 0, deux agents à la porte de Joe's et une voiture banalisée devant la villa."],
	"maire": ["🏛 Le maire", "Photographié au bras du Parrain : le dossier de chantage avance de 50 % (et un maire hostile redevient neutre)."],
	"lieutenant": ["🎩 Ton lieutenant le plus ambitieux", "Un dîner en tête-à-tête et une conversation dans la bibliothèque : son ambition retombe à 0, sa loyauté monte au maximum."],
}


func ambitious_lt() -> String:
	var best := ""
	var amb := -1.0
	for role in main.pol.lts:
		var a := float(main.pol.lts[role].get("ambition", 0.0))
		if a > amb:
			amb = a
			best = String(role)
	return best


func guest_block(g: String) -> String:
	match g:
		"juge":
			if float(emp.evidence) <= 0.0:
				return "Le dossier de Kane est vide."
		"commissaire":
			pass
		"maire":
			if main.civ == null:
				return "Pas de maire."
			if String(main.civ.relation) == "tenu":
				return "Le maire est déjà tenu."
		"lieutenant":
			if ambitious_lt() == "":
				return "Aucun lieutenant."
	return ""


func throw_party(guest := "") -> void:
	if not owned or int(main.day) < party_cd or float(emp.parrain) < party_price() or host_away() != "" or (guest != "" and guest_block(guest) != ""):
		if host_away() != "":
			main.show_banner(host_away())
		return
	emp.parrain = float(emp.parrain) - party_price()
	var gmsg := _guest_effect(guest)
	if guest != "" and not guests_had.has(guest):
		guests_had.append(guest)
	party_cd = int(main.day) + 12
	party_day = int(main.day)
	receptions += 1
	for r in main.pol.rel:
		main.pol.rel[r]["opinion"] = clampf(float(main.pol.rel[r]["opinion"]) + 6.0, -100.0, 100.0)
	main.reputation = minf(1.5, float(main.reputation) + 0.03)
	main.headline("SOIRÉE DE GALA À LA VILLA BELLAVISTA", "Des limousines jusqu'au bout de State Street, un orchestre dans la cour d'honneur et du champagne jusqu'à l'aube. On a reconnu un juge, deux échevins et la moitié du milieu de Chicago.")
	main.show_banner("Réception ce soir à 20 h : les familles apprécient l'invitation (opinion +6)." + gmsg)
	if float(main.hour()) >= 20.0 or float(main.hour()) < 3.0:
		_party_arrivals()
	emp.refresh()


func _party_arrivals() -> void:
	if not party_nodes.is_empty() or node == null or not is_instance_valid(node):
		return
	# guirlandes lumineuses dans la cour d'honneur, orchestre sur le perron
	var string_n := Node3D.new()
	node.add_child(string_n)
	party_nodes.append(string_n)
	var cols := [Color(1, 0.85, 0.4), Color(1, 0.4, 0.3), Color(0.5, 0.8, 1.0), Color(0.6, 1.0, 0.5)]
	for k in 26:
		var t := float(k) / 25.0
		P.sphere(string_n, 0.08, Vector3(-6.0 + t * 12.0, 3.6 - sin(t * PI) * 0.6, 9.8), P.emissive(cols[k % 4], 2.6))
		P.sphere(string_n, 0.08, Vector3(-6.0 + t * 12.0, 3.4 - sin(t * PI) * 0.6, 1.0), P.emissive(cols[(k + 2) % 4], 2.6))
	for mx in [-2.0, -0.7, 0.7, 2.0]:
		var mus = PERSON.new()
		string_n.add_child(mus)
		mus.setup(main, "passant", Color(0.05, 0.05, 0.06), Color(0.05, 0.05, 0.06), "none")
		mus.position = Vector3(mx, 1.0, -2.2)
		mus.state = "idle"
	# deux limousines noires se garent le long du trottoir de State Street, entre les réverbères ;
	# la limousine blanche de l'invité d'honneur entre dans la cour et s'arrête à côté de la fontaine
	var curb := [Vector3(-75.0, 0, 2.4), Vector3(-57.0, 0, 2.4)]
	for i in 2:
		var limo: Node3D = P.cadillac(main.level0, Vector3(70.0 + i * 14.0, 0, 5.4), PI, Color(0.02, 0.02, 0.025))
		party_nodes.append(limo)
		var stop: Vector3 = curb[i]
		var tw := limo.create_tween()
		tw.tween_property(limo, "position", Vector3(stop.x + 3.0, 0, 5.4), (70.0 + i * 14.0 - stop.x) / 14.0)
		tw.tween_property(limo, "position", stop, 1.5)
		tw.tween_callback(_drop_guests.bind(stop + Vector3(0, 0, -1.2)))
	var white: Node3D = P.cadillac(main.level0, Vector3(100.0, 0, 5.4), PI, Color(0.93, 0.91, 0.86))
	party_nodes.append(white)
	var tw2 := white.create_tween()
	tw2.tween_property(white, "position", Vector3(GATE.x, 0, 5.4), (100.0 - GATE.x) / 14.0)
	tw2.tween_property(white, "rotation:y", PI / 2.0, 0.5)
	tw2.tween_property(white, "position", CENTER + Vector3(0, 0, 9.0), 1.5)
	tw2.tween_property(white, "position", CENTER + Vector3(-5.0, 0, 8.0), 1.0)
	tw2.tween_property(white, "position", CENTER + Vector3(-5.0, 0, 4.5), 1.6)
	tw2.tween_callback(_drop_guests.bind(CENTER + Vector3(-3.6, 0, 3.0)))


func _drop_guests(at: Vector3) -> void:
	for k in 2:
		var g = PERSON.new()
		main.level0.add_child(g)
		party_nodes.append(g)
		var chic := k == 0
		g.setup(main, "passant", Color(0.7, 0.05, 0.12) if not chic else Color(0.04, 0.04, 0.05), Color(0.05, 0.05, 0.05), "fedora" if chic else "bun")
		g.position = at + Vector3(0.6 * k, 0, 0)
		g.state = "idle"
		g.speed = 1.0
		var path: Array = []
		if at.z > CENTER.z + 10.0:
			# depuis le trottoir : par le portail, puis l'allée
			path = [Vector3(GATE.x - 0.5 + k, 0, GATE.z + 1.0), Vector3(GATE.x - 0.5 + k, 0, GATE.z - 2.0), CENTER + Vector3(-3.0 + k * 6.0, 0, 7.5)]
		path.append_array([CENTER + Vector3(-1.2 + k * 2.4, 0, 1.6), CENTER + Vector3(-0.3 + k * 0.6, 0, 0.6)])
		g.go(path)


func _guest_effect(guest: String) -> String:
	match guest:
		"juge":
			emp.evidence = maxf(0.0, float(emp.evidence) - 25.0)
			return " Le juge est l'invité d'honneur : le dossier de Kane perd 25 points (%d / 100)." % int(emp.evidence)
		"commissaire":
			main.police_prot_until = maxi(int(main.police_prot_until), int(main.day)) + 7
			main.heat = 0.0
			main.refresh_police_guards()
			return " Le commissaire est l'invité d'honneur : une semaine de protection policière offerte."
		"maire":
			main.civ.dossier = minf(100.0, float(main.civ.dossier) + 50.0)
			if String(main.civ.relation) == "ennemi":
				main.civ.relation = "neutre"
			return " Le maire est l'invité d'honneur : les photos de la soirée valent de l'or (dossier %d %%)." % int(main.civ.dossier)
		"lieutenant":
			var role := ambitious_lt()
			var l: Dictionary = main.pol.lts[role]
			l["ambition"] = 0.0
			l["loyaute"] = 100.0
			return " %s a dîné en tête-à-tête avec le Parrain : il a compris le message. Ambition 0, loyauté 100." % String(l.get("nom", role))
	return ""


func _party_end() -> void:
	for pn in party_nodes:
		if is_instance_valid(pn):
			pn.queue_free()
	party_nodes = []


# ================================================================== L'ONGLET

func tab(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🏛 %s" % NAME, 22, GOLD))
	c.add_child(main._wrap("Un manoir de pierre au bout de State Street, après la blanchisserie : grille en fer forgé, fontaine, cyprès, et une grande cour pavée où sont exposées six voitures du Parrain. Il y vit : chaque matin, sa voiture sort du portail pour rejoindre Joe's. Quatre gardes et un chien veillent jour et nuit (%s/jour). Respectabilité +8, prestige du Parrain +30, et sa famille est à l'abri des enlèvements." % main._usd(upkeep()), 12, MUTED))
	if not owned:
		var b = main._btn("Acheter la villa · %s sur le compte du Parrain" % main._usd(price()), func(): buy(), 14)
		b.disabled = float(emp.parrain) < price()
		c.add_child(b)
		return
	c.add_child(main._lbl("✓ Le Parrain vit à la villa. Chaque matin il en part pour Joe's, et il y rentre vers 23 h.", 15, GREEN))
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🥂 Les réceptions", 17, GOLD))
	c.add_child(main._wrap("Une soirée de gala : à 20 h, deux limousines noires se garent sur State Street et la limousine blanche de l'invité d'honneur entre dans la cour, un orchestre joue sur le perron, des guirlandes illuminent la cour. Toutes les familles apprécient l'invitation (opinion +6) et ta réputation monte un peu. Payée sur le compte du Parrain, une fois tous les 12 jours. Réceptions données : %d." % receptions, 12, MUTED))
	var why := host_away()
	if why == "" and int(main.day) < party_cd:
		why = "Prochaine réception possible le jour %d." % party_cd
	elif why == "" and float(emp.parrain) < party_price():
		why = "Pas assez d'argent sur le compte du Parrain."
	if why != "":
		c.add_child(main._lbl(why, 12, RED))
	c.add_child(main._lbl("Choisis l'invité d'honneur (%s la soirée) :" % main._usd(party_price()), 13, CREAM))
	var bp = main._btn("Réception mondaine, sans invité particulier", func(): throw_party(), 12)
	bp.disabled = why != ""
	c.add_child(bp)
	for gk in GUESTS:
		var g: String = gk
		var block := guest_block(g)
		var label := String(GUESTS[g][0])
		if g == "lieutenant" and block == "":
			var lt: Dictionary = main.pol.lts[ambitious_lt()]
			label += " : %s (ambition %d)" % [String(lt.get("nom", "")), int(lt.get("ambition", 0))]
		var gb = main._btn(label, func(): throw_party(g), 12)
		gb.disabled = why != "" or block != ""
		gb.tooltip_text = block if block != "" else String(GUESTS[g][1])
		c.add_child(gb)
		c.add_child(main._wrap("   " + String(GUESTS[g][1]), 11, MUTED))
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Les voitures de la cour (%d / %d)" % [shown.size(), SLOTS], 17, GOLD))
	var list := choices()
	if list.is_empty():
		c.add_child(main._lbl("Aucune voiture pour l'instant (garage de la famille ou collection du Parrain).", 12, MUTED))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	c.add_child(grid)
	for ch in list:
		var key: String = ch[0]
		var on: bool = shown.has(key)
		var b2 = main._btn(("✓ " if on else "") + String(ch[1]) + ("  · collection" if key.begins_with("c:") else ""), func(): toggle_car(key), 12)
		b2.custom_minimum_size = Vector2(360, 0)
		grid.add_child(b2)


func save_data() -> Dictionary:
	return {"owned": owned, "shown": shown, "party_cd": party_cd, "receptions": receptions, "invites": guests_had}


func load_data(d: Dictionary) -> void:
	owned = bool(d.get("owned", false))
	party_cd = int(d.get("party_cd", 0))
	receptions = int(d.get("receptions", 0))
	guests_had = []
	for gk in d.get("invites", []):
		guests_had.append(String(gk))
	shown = []
	for k in d.get("shown", []):
		shown.append(String(k))
	refresh_visuals()
