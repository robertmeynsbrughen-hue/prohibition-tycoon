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
			out.append(["c:" + String(c), String(E.COLLECTION[c]["nom"]).split(" (")[0]])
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
	var glass: Material = main.window_lit_mat if lit else main.window_dark_mat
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
	# ---- la rue prolongée jusqu'au domaine (chaussée et trottoirs au-delà du bout de State Street)
	var road := P.mat(Color(0.17, 0.16, 0.16), 0.9)
	var walk := P.mat(Color(0.48, 0.45, 0.41), 0.9)
	P.box(node, Vector3(12.0, 0.1, 7.2), Vector3(-10.0, -0.06, 18.0), road)
	P.box(node, Vector3(22.0, 0.2, 3.0), Vector3(-5.0, 0.05, 12.9), walk)
	P.box(node, Vector3(22.0, 0.2, 3.0), Vector3(-5.0, 0.05, 23.1), walk)
	# ---- le parc : pelouse, mur d'enceinte en pierre surmonté d'une grille aux pointes dorées
	P.box(node, Vector3(30.0, 0.08, 22.0), Vector3(0, 0.04, 0), lawn)
	var fence_z := 11.0
	for side in [-1.0, 1.0]:
		var x0: float = side * 8.75
		P.box(node, Vector3(12.5, 0.8, 0.45), Vector3(x0, 0.4, fence_z), stone)
		P.box(node, Vector3(0.45, 0.8, 22.0), Vector3(side * 15.0, 0.4, 0), stone)
		for k in 25:
			P.box(node, Vector3(0.04, 1.6, 0.04), Vector3(x0 - 6.0 + k * 0.5, 1.6, fence_z), iron)
			P.cyl(node, 0.04, 0.12, Vector3(x0 - 6.0 + k * 0.5, 2.45, fence_z), gold, 0.0)
		P.box(node, Vector3(12.5, 0.05, 0.06), Vector3(x0, 2.25, fence_z), iron)
		for k2 in 44:
			P.box(node, Vector3(0.04, 1.6, 0.04), Vector3(side * 15.0, 1.6, -10.8 + k2 * 0.5), iron)
		for pz in [fence_z, 0.0, -10.8]:
			P.box(node, Vector3(0.8, 2.8, 0.8), Vector3(side * 15.0, 1.4, pz), stone)
			P.cyl(node, 0.3, 0.45, Vector3(side * 15.0, 3.0, pz), stone_d, 0.18)
		P.box(node, Vector3(30.4, 3.0, 0.45), Vector3(0, 1.5, -11.0), stone)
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
		P.box(house, Vector3(0.7, 0.8, 0.05), Vector3(dx, 11.95, -2.68), main.window_lit_mat)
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
	var fan := P.cyl(house, 0.9, 0.1, Vector3(0, 4.1, -2.95), main.window_lit_mat)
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
		P.box(node, Vector3(0.7, 0.8, 0.05), Vector3(4.6, 1.5, fence_z - 0.73), main.window_lit_mat)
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


# ================================================================== L'ONGLET

func tab(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🏛 %s" % NAME, 22, GOLD))
	c.add_child(main._wrap("Un manoir de pierre au bout de State Street, après la blanchisserie : grille en fer forgé, fontaine, cyprès, et une grande cour pavée où sont exposées six voitures du Parrain. Il y vit : chaque matin, sa voiture sort du portail pour rejoindre Joe's. Quatre gardes et un chien veillent jour et nuit (%s/jour). Respectabilité +8, prestige du Parrain +30, et sa famille est à l'abri des enlèvements." % main._usd(upkeep()), 12, MUTED))
	if not owned:
		var b = main._btn("Acheter la villa · %s sur le compte du Parrain" % main._usd(price()), func(): buy(), 14)
		b.disabled = float(emp.parrain) < price()
		c.add_child(b)
		return
	c.add_child(main._lbl("✓ Le Parrain vit à la villa.", 15, GREEN))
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
	return {"owned": owned, "shown": shown}


func load_data(d: Dictionary) -> void:
	owned = bool(d.get("owned", false))
	shown = []
	for k in d.get("shown", []):
		shown.append(String(k))
	refresh_visuals()
