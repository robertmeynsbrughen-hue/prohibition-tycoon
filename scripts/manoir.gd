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
const CENTER := Vector3(-58.0, 0, -12.0)      # au bout de State Street, côté nord, après la blanchisserie
const GATE := Vector3(-58.0, 0, -1.4)
const SLOTS := 6
const SPOTS := [Vector3(-6.0, 0, -1.5), Vector3(-6.0, 0, 1.5), Vector3(-6.0, 0, 4.5), Vector3(6.0, 0, -1.5), Vector3(6.0, 0, 1.5), Vector3(6.0, 0, 4.5)]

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

func refresh_visuals() -> void:
	if main.level0 == null:
		return
	if node != null and is_instance_valid(node):
		node.queue_free()
	node = Node3D.new()
	node.position = CENTER
	main.level0.add_child(node)
	var stone := P.mat(Color(0.82, 0.78, 0.7), 0.85)
	var stone_d := P.mat(Color(0.62, 0.58, 0.52), 0.85)
	var iron := P.mat(Color(0.08, 0.08, 0.09), 0.5)
	var gold := P.metal(Color(0.85, 0.68, 0.3), 0.25)
	var hedge := P.mat(Color(0.14, 0.3, 0.14), 0.95)
	var lawn := P.mat(Color(0.2, 0.36, 0.17), 0.95)
	# le terrain : 22 m de large sur State Street, 22 m de profondeur jusqu'à la ruelle
	P.box(node, Vector3(22.0, 0.08, 21.0), Vector3(0, 0.04, 0), lawn)
	# mur d'enceinte en pierre surmonté d'une grille, piliers coiffés de vases, grand portail
	for side in [-1.0, 1.0]:
		var x0: float = side * 6.75
		P.box(node, Vector3(8.5, 0.7, 0.4), Vector3(x0, 0.35, 10.4), stone)
		for k in 17:
			P.box(node, Vector3(0.04, 1.4, 0.04), Vector3(x0 - 4.0 + k * 0.5, 1.4, 10.4), iron)
		P.box(node, Vector3(8.5, 0.05, 0.06), Vector3(x0, 2.1, 10.4), iron)
		P.box(node, Vector3(0.4, 0.7, 21.0), Vector3(side * 11.0, 0.35, 0), stone)
		for k2 in 41:
			P.box(node, Vector3(0.04, 1.4, 0.04), Vector3(side * 11.0, 1.4, -10.0 + k2 * 0.5), iron)
		for pz in [10.4, 0.0, -10.2]:
			P.box(node, Vector3(0.7, 2.6, 0.7), Vector3(side * 11.0, 1.3, pz), stone)
			P.sphere(node, 0.28, Vector3(side * 11.0, 2.85, pz), stone_d)
	for gx in [-2.5, 2.5]:
		P.box(node, Vector3(0.9, 3.2, 0.9), Vector3(gx, 1.6, 10.4), stone)
		P.cyl(node, 0.32, 0.5, Vector3(gx, 3.45, 10.4), stone_d, 0.2)
		P.sphere(node, 0.18, Vector3(gx, 3.85, 10.4), gold)
		P.light(node, Vector3(gx, 3.6, 10.9), 5.0, Color(1.0, 0.85, 0.55), 1.2)
		P.sphere(node, 0.15, Vector3(gx, 3.3, 10.9), P.emissive(Color(1.0, 0.85, 0.55), 2.5))
	# le portail ouvert, battants rabattus
	for s2 in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(s2 * 2.0, 0, 10.4)
		leaf.rotation.y = s2 * 1.2
		node.add_child(leaf)
		for k3 in 8:
			P.box(leaf, Vector3(0.04, 2.4, 0.04), Vector3(-s2 * (0.12 + k3 * 0.24), 1.3, 0), iron)
		P.box(leaf, Vector3(1.95, 0.06, 0.06), Vector3(-s2 * 0.98, 2.5, 0), iron)
		P.box(leaf, Vector3(1.95, 0.06, 0.06), Vector3(-s2 * 0.98, 0.2, 0), iron)
	var plate := P.label(node, NAME.to_upper(), Vector3(0, 4.3, 10.5), 52, Color(1.0, 0.85, 0.5))
	plate.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	plate.pixel_size = 0.006
	P.box(node, Vector3(5.6, 0.08, 0.08), Vector3(0, 3.9, 10.4), iron)
	if not owned:
		var fs := P.label(node, "À VENDRE · %s\n(compte du Parrain)" % main._usd(price()), Vector3(0, 1.4, 10.8), 34, Color(0.95, 0.9, 0.75))
		fs.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		fs.pixel_size = 0.0045
	# la cour pavée, l'allée, la fontaine
	P.box(node, Vector3(15.0, 0.06, 11.0), Vector3(0, 0.09, 3.5), P.tmat(Color(0.55, 0.5, 0.45), "pave", 1.6))
	P.cyl(node, 1.8, 0.5, Vector3(0, 0.3, 3.0), stone)
	P.cyl(node, 1.6, 0.06, Vector3(0, 0.52, 3.0), P.mat(Color(0.25, 0.4, 0.55, 0.85), 0.05))
	P.cyl(node, 0.25, 1.3, Vector3(0, 0.9, 3.0), stone)
	P.cyl(node, 0.75, 0.15, Vector3(0, 1.6, 3.0), stone_d)
	P.sphere(node, 0.22, Vector3(0, 1.85, 3.0), gold)
	# haies taillées et cyprès
	for hx in [-9.5, 9.5]:
		P.box(node, Vector3(1.2, 1.1, 9.0), Vector3(hx, 0.55, 4.0), hedge)
		for cz in [-5.0, -7.5]:
			P.cyl(node, 0.45, 2.6, Vector3(hx, 1.3, cz), hedge, 0.08)
	# le manoir : trois niveaux en pierre claire, portique à colonnes, toit d'ardoise, fenêtres éclairées
	var house := Node3D.new()
	house.position = Vector3(0, 0, -5.8)
	node.add_child(house)
	P.box(house, Vector3(16.0, 9.0, 7.5), Vector3(0, 4.5, -0.5), stone)
	P.box(house, Vector3(16.6, 0.4, 8.1), Vector3(0, 9.2, -0.5), stone_d)
	var roof := P.box(house, Vector3(16.4, 2.4, 6.2), Vector3(0, 10.5, -0.5), P.mat(Color(0.2, 0.22, 0.26), 0.6))
	roof.scale = Vector3(1.0, 1.0, 1.0)
	for fl in 3:
		for wx in 7:
			var x := -6.6 + wx * 2.2
			if fl == 0 and absf(x) < 2.0:
				continue
			P.box(house, Vector3(1.0, 1.6, 0.06), Vector3(x, 1.6 + fl * 2.9, 3.27), main.window_lit_mat if (wx + fl) % 3 != 0 else main.window_dark_mat)
			P.box(house, Vector3(1.2, 0.12, 0.2), Vector3(x, 0.72 + fl * 2.9, 3.35), stone_d)
	# portique : perron, quatre colonnes, fronton
	P.box(house, Vector3(5.6, 0.45, 2.2), Vector3(0, 0.22, 4.2), stone_d)
	for cx in [-2.2, -0.75, 0.75, 2.2]:
		P.cyl(house, 0.25, 4.6, Vector3(cx, 2.75, 4.9), stone)
	P.box(house, Vector3(5.8, 0.5, 1.6), Vector3(0, 5.3, 4.6), stone_d)
	P.box(house, Vector3(1.4, 2.4, 0.08), Vector3(0, 1.65, 3.27), P.mat(Color(0.3, 0.16, 0.08), 0.4))
	P.light(house, Vector3(0, 3.0, 5.2), 7.0, Color(1.0, 0.85, 0.6), 1.4)
	# les voitures exposées dans la cour
	if owned:
		var i := 0
		for key in shown:
			if i >= SPOTS.size():
				break
			var pos: Vector3 = SPOTS[i]
			var rot := PI / 2.0 if pos.x < 0.0 else -PI / 2.0
			var k := String(key)
			if k.begins_with("g:"):
				main.make_car(k.substr(2), node, pos, rot)
			elif k.begins_with("c:"):
				main._coll_car(k.substr(2), node, pos, rot)
			i += 1
		# les gardes : deux à la grille, deux qui font les cent pas dans la cour, et le chien
		for gp in [[Vector3(-3.4, 0, 11.2), 0.0, "thompson"], [Vector3(3.4, 0, 11.2), 0.0, "pompe"], [Vector3(-8.0, 0, -1.0), 1.2, "revolver"], [Vector3(8.0, 0, 7.0), -2.0, "revolver"]]:
			var gd = PERSON.new()
			node.add_child(gd)
			gd.setup(main, "gangster", Color(0.13, 0.13, 0.15), Color(0.1, 0.1, 0.1), "fedora")
			gd.state = "idle"
			gd.position = gp[0]
			gd.rotation.y = gp[1]
			gd.set_weapon(String(gp[2]))
		var dog := Node3D.new()
		dog.position = Vector3(-1.6, 0, 11.4)
		node.add_child(dog)
		var fur := P.mat(Color(0.1, 0.08, 0.06), 0.9)
		P.box(dog, Vector3(0.6, 0.25, 0.22), Vector3(0, 0.4, 0), fur)
		P.box(dog, Vector3(0.2, 0.2, 0.18), Vector3(0.36, 0.55, 0), fur)
		for lx in [-0.22, 0.22]:
			for lz in [-0.08, 0.08]:
				P.box(dog, Vector3(0.05, 0.28, 0.05), Vector3(lx, 0.14, lz), fur)
	main._click_area(node, Vector3(0, 2.0, 10.4), Vector3(8.0, 4.0, 1.5), func(): emp.open("manoir"))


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
