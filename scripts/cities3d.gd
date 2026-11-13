extends Node
## Les villes en 3D : la base de la famille à Detroit (quais, rivière, pont, le Canada en face) et à New York (Bowery, métro aérien, gratte-ciel).

const P := preload("res://scripts/props.gd")
const ED := preload("res://scripts/empire_data.gd")
const PERSON := preload("res://scripts/person.gd")
const ORIGIN := {"detroit": -1200.0, "kansas": -2600.0, "newyork": -1900.0, "nola": -3300.0, "vegas": -4000.0, "havane": -4700.0}

var main
var nodes := {}
var _cur_city := ""


func setup(m) -> void:
	main = m


func refresh() -> void:
	for c in ORIGIN:
		if main.empire.city_open(c) and not nodes.has(c):
			_build(c)
	if main.ui.has("city_btn"):
		main.ui["city_btn"].visible = nodes.size() > 0


func cycle() -> void:
	# Joe's → Detroit → New York → Joe's
	var order := ["chicago"]
	for c in ["detroit", "kansas", "newyork", "nola", "vegas", "havane"]:
		if nodes.has(c):
			order.append(c)
	var cur := "chicago"
	for c2 in nodes:
		if absf(main.cam_pivot.position.x - float(ORIGIN[c2])) < 80.0:
			cur = c2
	var nxt: String = order[(order.find(cur) + 1) % order.size()]
	if nxt == "chicago":
		main.set_level(0)
		main.cam_bounds = Rect2(-45.0, -42.0, 90.0, 60.0)
		main.cam_pivot.position = Vector3(0, 0, -4)
		main.show_banner("Retour à Chicago, chez Joe's.")
		return
	focus(nxt)


func focus(c: String) -> void:
	if not nodes.has(c):
		return
	main.set_level(0)
	var x0: float = ORIGIN[c]
	main.cam_bounds = Rect2(x0 - 45.0, -40.0, 90.0, 75.0)
	main.cam_pivot.position = Vector3(x0, 0, -2)
	var home: String = ED.CITIES[c]["home"]
	main.show_banner("%s — ta base de %s." % [ED.CITIES[c]["nom"], ED.DISTRICTS[home]["nom"]])


func _build(c: String) -> void:
	var g := Node3D.new()
	main.level0.add_child(g)
	nodes[c] = g
	var x0: float = ORIGIN[c]
	_cur_city = c
	# sol, chaussée, trottoirs, marquages
	P.box(g, Vector3(120, 0.1, 72), Vector3(x0, -0.06, -24), main.road_mat)
	P.box(g, Vector3(110, 0.2, 3.0), Vector3(x0, 0.05, 0.4), main.walk_mat)
	P.box(g, Vector3(110, 0.2, 3.0), Vector3(x0, 0.05, 10.6), main.walk_mat)
	var yellow := P.mat(Color(0.75, 0.68, 0.45))
	for mx in range(-52, 54, 6):
		P.box(g, Vector3(2.5, 0.02, 0.15), Vector3(x0 + mx, 0.01, 5.5), yellow)
	for lx in [-30.0, -15.0, 0.0, 15.0, 30.0]:
		main._lamp(Vector3(x0 + lx, 0, 1.7))
	match c:
		"detroit":
			_detroit(g, x0)
		"kansas":
			_kansas(g, x0)
		"nola":
			_nola(g, x0)
		"vegas":
			_vegas(g, x0)
		"havane":
			_havane(g, x0)
		_:
			_newyork(g, x0)
	_traffic(g, x0, c)
	if main._after(1960, 1, 1):
		_modern_towers(g, x0, c)


func rebuild_all() -> void:
	# nouvelle décennie : les villes se mettent à jour (voitures, tours modernes)
	for c in nodes.keys():
		rebuild(c)


func _modern_towers(g: Node3D, x0: float, c: String) -> void:
	# années 60 : tours de verre et d'acier au fond, néons modernes
	var glass := P.metal(Color(0.35, 0.5, 0.6), 0.1)
	var frame := P.metal(Color(0.75, 0.76, 0.78), 0.3)
	var lit := P.emissive(Color(0.85, 0.95, 1.0), 0.7)
	var spots := [-34.0, 26.0, 40.0] if c != "vegas" else [-30.0, 30.0]
	for i in spots.size():
		var tx: float = x0 + float(spots[i])
		var th := 26.0 + i * 6.0 if c in ["newyork", "detroit"] else 18.0 + i * 4.0
		P.box(g, Vector3(9.0, th, 9.0), Vector3(tx, th / 2.0, -46.0 - i * 3.0), glass)
		var fl := 0
		while fl * 1.6 < th - 2.0:
			P.box(g, Vector3(9.1, 0.12, 9.1), Vector3(tx, 1.0 + fl * 1.6, -46.0 - i * 3.0), frame)
			if randf() < 0.5:
				P.box(g, Vector3(2.0, 0.9, 0.05), Vector3(tx - 3.0 + randi_range(0, 3) * 2.0, 1.6 + fl * 1.6, -41.47 - i * 3.0), lit)
			fl += 1
		P.box(g, Vector3(9.4, 0.6, 9.4), Vector3(tx, th + 0.3, -46.0 - i * 3.0), frame)


func _base_building(g: Node3D, x: float, name: String, col: Color, neon: Color, h: float) -> void:
	# la base de la famille : un immeuble dont le dernier étage est une suite de luxe vue en coupe (la planque)
	var brick := P.tmat(col, "brique")
	# sous la planque, les étages vus en coupe : le casino clandestin, puis la maison close (l'hôtel grandit d'autant)
	var bro: bool = main.empire.brothels.has(_cur_city)
	var cas: bool = main.empire.casinos.has(_cur_city)
	var extra := (1 if bro else 0) + (1 if cas else 0)
	var hm := h - 3.4                                   # hauteur de la partie pleine
	var hb := hm + 3.3 * extra                          # hauteur sous la suite
	P.box(g, Vector3(14, hm, 10), Vector3(x, hm / 2.0, -6.2), brick)
	P.box(g, Vector3(14.4, 0.3, 10.4), Vector3(x, hb + 0.15, -6.2), P.mat(Color(0.2, 0.18, 0.16)))
	var fy := hm
	if cas:
		P.box(g, Vector3(14.4, 0.2, 10.4), Vector3(x, fy + 0.1, -6.2), P.mat(Color(0.2, 0.18, 0.16)))
		_casino_floor(g, x, fy + 0.2, brick)
		fy += 3.3
	if bro:
		P.box(g, Vector3(14.4, 0.2, 10.4), Vector3(x, fy + 0.1, -6.2), P.mat(Color(0.2, 0.18, 0.16)))
		_brothel_floor(g, x, fy + 0.2, brick)
	var win := P.emissive(Color(1.0, 0.82, 0.5), 0.9)
	var fl := 0
	while 3.6 + fl * 3.2 + 0.85 < hm - 0.2:              # seulement les étages qui tiennent sous la corniche
		for wx in 5:
			P.box(g, Vector3(1.1, 1.5, 0.06), Vector3(x - 5.0 + wx * 2.5, 3.6 + fl * 3.2, -1.17), win if randf() < 0.7 else main.window_dark_mat)
		fl += 1
	P.box(g, Vector3(3.0, 2.6, 0.08), Vector3(x, 1.3, -1.15), P.mat(Color(0.2, 0.1, 0.05), 0.6))
	P.box(g, Vector3(6.0, 0.15, 1.6), Vector3(x, 2.9, -0.4), P.mat(Color(0.45, 0.06, 0.06), 0.8))
	var l := P.label(g, name, Vector3(x, hm - 0.75, -1.0), 64, neon)
	l.modulate = Color(neon.r * 2.0, neon.g * 2.0, neon.b * 2.0)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.no_depth_test = false
	P.light(g, Vector3(x, 3.6, 0.6), 8.0, neon, 1.2)
	# deux gardes en pardessus devant la porte
	for gx in [-2.2, 2.2]:
		var p = PERSON.new()
		g.add_child(p)
		p.setup(main, "gangster", Color(0.05, 0.05, 0.06), Color(0.02, 0.02, 0.02), "fedora")
		p.state = "idle"
		p.position = Vector3(x + gx, 0, 0.2)
	_penthouse(g, x, hb + 0.3, brick)


func rebuild(c: String) -> void:
	if nodes.has(c):
		var old: Node3D = nodes[c]
		nodes.erase(c)
		if is_instance_valid(old):
			old.queue_free()
	if main.empire.city_open(c):
		_build(c)


func _casino_floor(g: Node3D, x: float, y: float, brick: Material) -> void:
	# le casino clandestin, un étage de l'hôtel vu en coupe : lumineux, doré, plein de joueurs
	var wall := P.tmat(Color(0.35, 0.1, 0.12), "papier", 1.2)
	var wood := P.tmat(Color(0.32, 0.16, 0.08), "planche", 1.0, 0.45)
	var felt := P.mat(Color(0.06, 0.38, 0.18), 0.95)
	var gold := P.metal(Color(0.92, 0.75, 0.32), 0.18)
	var s := Node3D.new()
	s.position = Vector3(x, y, -6.2)
	g.add_child(s)
	P.box(s, Vector3(13.6, 0.06, 9.6), Vector3(0, 0.03, 0), P.mat(Color(0.8, 0.65, 0.3), 0.4))
	P.box(s, Vector3(13.2, 0.06, 9.2), Vector3(0, 0.05, 0), P.tmat(Color(0.5, 0.07, 0.08), "damier", 3.0, 0.95))
	P.box(s, Vector3(14, 3.2, 0.3), Vector3(0, 1.6, -4.85), brick)
	P.box(s, Vector3(13.4, 3.0, 0.04), Vector3(0, 1.6, -4.68), wall)
	for sx in [-6.85, 6.85]:
		P.box(s, Vector3(0.3, 3.2, 10), Vector3(sx, 1.6, 0), brick)
		P.box(s, Vector3(0.04, 3.0, 9.4), Vector3(sx * 0.975, 1.6, 0), wall)
		P.box(s, Vector3(0.3, 3.2, 0.3), Vector3(sx, 1.6, 4.85), brick)
	P.box(s, Vector3(14, 0.8, 0.3), Vector3(0, 0.4, 4.85), brick)
	P.box(s, Vector3(14, 0.06, 0.1), Vector3(0, 0.82, 4.85), gold)
	# néon et miroirs au fond
	var ns := P.label(s, "♦ CASINO ♠", Vector3(0, 2.5, -4.6), 80, Color(1.0, 0.8, 0.4))
	ns.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	ns.modulate = Color(2.4, 1.7, 0.6)
	for mx in [-4.5, 4.5]:
		P.box(s, Vector3(2.4, 1.4, 0.05), Vector3(mx, 1.8, -4.62), P.metal(Color(0.85, 0.85, 0.88), 0.05))
	# roulette
	P.box(s, Vector3(2.6, 0.85, 1.2), Vector3(-3.6, 0.45, -1.8), wood)
	P.box(s, Vector3(2.4, 0.04, 1.0), Vector3(-3.6, 0.89, -1.8), felt)
	var wheel := P.cyl(s, 0.4, 0.06, Vector3(-4.4, 1.0, -1.8), P.mat(Color(0.55, 0.06, 0.06), 0.5))
	var tw := wheel.create_tween().set_loops()
	tw.tween_property(wheel, "rotation:y", TAU, 2.5).from(0.0)
	P.cyl(s, 0.06, 0.18, Vector3(-4.4, 1.1, -1.8), gold)
	# blackjack et baccara
	for bx in [0.3, 3.6]:
		P.cyl(s, 0.95, 0.85, Vector3(bx, 0.45, -1.4), wood)
		P.cyl(s, 0.88, 0.04, Vector3(bx, 0.89, -1.4), felt)
		for i in 5:
			P.box(s, Vector3(0.12, 0.005, 0.17), Vector3(bx - 0.5 + i * 0.25, 0.92, -1.0), P.mat(Color(0.95, 0.93, 0.87)))
	# bandits manchots le long du mur de droite
	for i2 in 5:
		var m := Node3D.new()
		m.position = Vector3(6.2, 0.05, -3.6 + i2 * 0.9)
		m.rotation.y = -PI / 2.0
		s.add_child(m)
		P.box(m, Vector3(0.6, 1.0, 0.5), Vector3(0, 0.5, 0), P.mat(Color(0.55, 0.08, 0.08), 0.4))
		P.box(m, Vector3(0.62, 0.5, 0.52), Vector3(0, 1.25, 0), P.metal(Color(0.85, 0.85, 0.88), 0.15))
		P.box(m, Vector3(0.42, 0.22, 0.04), Vector3(0, 1.28, 0.27), P.emissive(Color(1.0, 0.95, 0.75), 1.8))
		P.box(m, Vector3(0.6, 0.14, 0.5), Vector3(0, 1.57, 0), P.emissive(Color(1.0, 0.5, 0.2), 1.5))
	# caisse aux jetons
	P.box(s, Vector3(1.4, 1.1, 0.8), Vector3(-6.0, 0.55, 2.8), wood)
	for bb in 5:
		P.cyl(s, 0.015, 0.9, Vector3(-6.4 + bb * 0.2, 1.55, 2.5), gold)
	# lustres : beaucoup de lumière
	for lp in [Vector3(-3.5, 2.6, -0.8), Vector3(2.0, 2.6, -0.8), Vector3(0, 2.6, 2.6)]:
		P.light(s, lp, 8.0, Color(1.0, 0.85, 0.6), 2.2)
		P.sphere(s, 0.25, lp + Vector3(0, 0.2, 0), P.emissive(Color(1.0, 0.9, 0.65), 3.0))
		for k in 6:
			var a := k * TAU / 6.0
			P.sphere(s, 0.06, lp + Vector3(cos(a) * 0.4, 0.1, sin(a) * 0.4), P.emissive(Color(1.0, 0.95, 0.85), 3.5))
	# croupiers et joueurs
	var ppl := [[Vector3(-3.6, 0.06, -2.7), 0.0, "croupier"], [Vector3(0.3, 0.06, -2.5), 0.0, "croupier"], [Vector3(3.6, 0.06, -2.5), 0.0, "croupier"],
		[Vector3(-3.0, 0.06, -0.8), PI, "joueur"], [Vector3(-4.2, 0.06, -0.8), PI, "joueur"], [Vector3(0.9, 0.06, -0.2), PI + 0.4, "joueur"],
		[Vector3(-0.3, 0.06, -0.2), PI - 0.4, "joueur"], [Vector3(3.6, 0.06, -0.1), PI, "joueur"], [Vector3(5.4, 0.06, -1.8), PI / 2.0, "joueur"]]
	for pp in ppl:
		var pr = PERSON.new()
		s.add_child(pr)
		if pp[2] == "croupier":
			pr.setup(main, "barman", Color(0.08, 0.08, 0.09), Color(0, 0, 0), "none")
		else:
			pr.setup(main, "passant", [Color(0.15, 0.15, 0.2), Color(0.4, 0.3, 0.2), Color(0.6, 0.05, 0.15)][randi() % 3], Color(0.1, 0.1, 0.1), "fedora" if randf() < 0.6 else "none")
		pr.state = "idle"
		pr.position = pp[0]
		pr.rotation.y = pp[1]


func _brothel_floor(g: Node3D, x: float, y: float, brick: Material) -> void:
	# la maison close, à l'étage juste sous la planque : vue en coupe comme un hôtel de poupée
	var wall := P.tmat(Color(0.62, 0.3, 0.3), "papier", 1.2)
	var dark_wood := P.tmat(Color(0.32, 0.15, 0.08), "planche", 0.8, 0.35)
	var velvet := P.mat(Color(0.55, 0.05, 0.12), 0.85)
	var gold := P.metal(Color(0.85, 0.68, 0.3), 0.25)
	var sheet := P.mat(Color(0.92, 0.85, 0.85), 0.8)
	var s := Node3D.new()
	s.position = Vector3(x, y, -6.2)
	g.add_child(s)
	# plancher, plafond (le sol de la planque passe au-dessus), murs
	P.box(s, Vector3(13.6, 0.08, 9.6), Vector3(0, 0.04, 0), P.tmat(Color(0.4, 0.22, 0.12), "planche", 1.6, 0.5))
	P.box(s, Vector3(14, 3.2, 0.3), Vector3(0, 1.6, -4.85), brick)
	P.box(s, Vector3(13.4, 3.0, 0.04), Vector3(0, 1.6, -4.68), wall)
	P.box(s, Vector3(0.3, 3.2, 10), Vector3(-6.85, 1.6, 0), brick)
	P.box(s, Vector3(0.04, 3.0, 9.4), Vector3(-6.68, 1.6, 0), wall)
	P.box(s, Vector3(0.3, 3.2, 10), Vector3(6.85, 1.6, 0), brick)
	P.box(s, Vector3(0.04, 3.0, 9.4), Vector3(6.68, 1.6, 0), wall)
	# façade coupée : allège basse avec rambarde dorée, et deux piliers
	P.box(s, Vector3(14, 0.8, 0.3), Vector3(0, 0.4, 4.85), brick)
	P.box(s, Vector3(14, 0.05, 0.08), Vector3(0, 1.1, 4.85), gold)
	for bx in range(-6, 7, 1):
		P.cyl(s, 0.03, 0.3, Vector3(bx, 0.95, 4.85), gold)
	for px in [-6.85, 6.85]:
		P.box(s, Vector3(0.3, 3.2, 0.3), Vector3(px, 1.6, 4.85), brick)
	# trois chambres au fond, séparées par des cloisons, porte vers le couloir
	for rx in [-4.4, 0.0, 4.4]:
		if rx > -4.0:
			P.box(s, Vector3(0.12, 3.0, 4.0), Vector3(rx - 2.2, 1.5, -2.7), wall)
		P.box(s, Vector3(1.6, 0.45, 2.1), Vector3(rx - 0.5, 0.3, -3.5), sheet)
		P.box(s, Vector3(1.7, 0.3, 2.2), Vector3(rx - 0.5, 0.15, -3.5), dark_wood)
		P.box(s, Vector3(1.7, 0.9, 0.12), Vector3(rx - 0.5, 0.75, -4.55), dark_wood)
		P.box(s, Vector3(1.6, 0.1, 1.2), Vector3(rx - 0.5, 0.56, -3.0), velvet)
		P.box(s, Vector3(0.45, 0.12, 0.3), Vector3(rx - 0.5, 0.6, -4.25), sheet)
		P.box(s, Vector3(0.45, 0.5, 0.45), Vector3(rx + 0.8, 0.25, -4.3), dark_wood)
		P.cyl(s, 0.15, 0.25, Vector3(rx + 0.8, 0.75, -4.3), P.emissive(Color(1.0, 0.45, 0.5), 1.6))
		P.box(s, Vector3(1.0, 1.0, 0.04), Vector3(rx + 0.6, 1.9, -4.64), P.emissive(Color(1.0, 0.75, 0.5), 0.7))
		P.box(s, Vector3(0.3, 1.2, 0.05), Vector3(rx + 0.15, 1.9, -4.6), velvet)
		P.box(s, Vector3(0.3, 1.2, 0.05), Vector3(rx + 1.05, 1.9, -4.6), velvet)
		P.box(s, Vector3(0.9, 2.1, 0.06), Vector3(rx + 1.2, 1.05, -0.72), P.mat(Color(0.35, 0.08, 0.08), 0.5))
	# cloison des chambres côté couloir
	P.box(s, Vector3(13.4, 3.0, 0.12), Vector3(-0.0, 1.5, -0.7), wall)
	P.box(s, Vector3(13.4, 0.1, 0.14), Vector3(0, 2.6, -0.62), gold)
	# le salon d'accueil : banquettes rouges, petit bar, piano droit, lanternes
	P.box(s, Vector3(3.6, 0.45, 0.9), Vector3(-3.6, 0.3, 0.0), velvet)
	P.box(s, Vector3(3.6, 0.7, 0.2), Vector3(-3.6, 0.6, -0.4), velvet)
	P.box(s, Vector3(0.9, 0.45, 2.4), Vector3(-6.0, 0.3, 1.8), velvet)
	P.cyl(s, 0.45, 0.06, Vector3(-3.6, 0.6, 1.3), P.mat(Color(0.15, 0.08, 0.05), 0.2))
	P.cyl(s, 0.06, 0.6, Vector3(-3.6, 0.3, 1.3), gold)
	P.box(s, Vector3(2.6, 1.1, 0.7), Vector3(3.6, 0.55, 2.6), dark_wood)
	P.box(s, Vector3(2.7, 0.06, 0.8), Vector3(3.6, 1.12, 2.6), P.mat(Color(0.12, 0.06, 0.04), 0.3))
	for i in 6:
		P.cyl(s, 0.05, 0.28, Vector3(2.6 + i * 0.4, 1.3, 2.6), P.emissive([Color(0.7, 0.35, 0.1), Color(0.9, 0.85, 0.6), Color(0.6, 0.1, 0.2)][i % 3], 0.5))
	P.box(s, Vector3(1.4, 1.2, 0.5), Vector3(5.9, 0.6, 0.0), P.mat(Color(0.06, 0.04, 0.03), 0.2))
	for lp in [Vector3(-1.5, 2.5, 1.5), Vector3(2.0, 2.5, 1.5)]:
		P.cyl(s, 0.01, 0.5, lp + Vector3(0, 0.25, 0), gold)
		P.sphere(s, 0.18, lp, P.emissive(Color(1.0, 0.15, 0.2), 2.5))
	P.light(s, Vector3(0, 2.4, 1.5), 9.0, Color(1.0, 0.3, 0.4), 1.6)
	P.light(s, Vector3(0, 2.2, -2.8), 8.0, Color(1.0, 0.45, 0.5), 1.0)
	# les cinq filles : trois au salon, deux dans les chambres
	var dresses := [Color(0.65, 0.05, 0.15), Color(0.35, 0.05, 0.4), Color(0.1, 0.1, 0.12), Color(0.85, 0.75, 0.6), Color(0.2, 0.3, 0.55)]
	var spots := [[Vector3(-4.4, 0.08, 0.6), 0.2], [Vector3(-2.6, 0.08, 1.0), -0.3], [Vector3(2.4, 0.08, 1.9), 0.0], [Vector3(-3.2, 0.08, -2.0), 0.4], [Vector3(1.6, 0.08, -2.2), -0.4]]
	for i2 in 5:
		var h = PERSON.new()
		s.add_child(h)
		h.setup(main, "hotesse", dresses[i2], Color(0, 0, 0), "bun")
		h.state = "idle"
		h.position = spots[i2][0]
		h.rotation.y = spots[i2][1]
	# lanterne rouge en façade
	P.sphere(s, 0.25, Vector3(6.4, 2.6, 5.2), P.emissive(Color(1.0, 0.08, 0.1), 3.5))


func _penthouse(g: Node3D, x: float, y: float, brick: Material) -> void:
	# la suite du dernier étage, sans toit et avec des murs bas côté rue (comme Joe's) : on voit dedans
	var wall := P.tmat(Color(0.5, 0.42, 0.3), "papier", 1.2)
	var dark_wood := P.tmat(Color(0.3, 0.16, 0.08), "planche", 0.8, 0.35)
	var gold := P.metal(Color(0.85, 0.68, 0.3), 0.25)
	var velvet := P.mat(Color(0.45, 0.05, 0.08), 0.85)
	var cream := P.mat(Color(0.88, 0.84, 0.74), 0.8)
	var s := Node3D.new()
	s.position = Vector3(x, y, -6.2)
	g.add_child(s)
	# sol : parquet et grand tapis
	P.box(s, Vector3(13.6, 0.08, 9.6), Vector3(0, 0.04, 0), P.tmat(Color(0.42, 0.26, 0.14), "planche", 1.6, 0.5))
	P.box(s, Vector3(7.0, 0.02, 4.6), Vector3(0.5, 0.09, 0.4), velvet)
	P.box(s, Vector3(6.6, 0.025, 4.2), Vector3(0.5, 0.095, 0.4), P.mat(Color(0.6, 0.12, 0.12), 0.9))
	# murs : fond et gauche pleine hauteur (papier peint), droite et façade basses
	P.box(s, Vector3(14, 3.2, 0.3), Vector3(0, 1.6, -4.85), brick)
	P.box(s, Vector3(13.4, 3.0, 0.04), Vector3(0, 1.6, -4.68), wall)
	P.box(s, Vector3(0.3, 3.2, 10), Vector3(-6.85, 1.6, 0), brick)
	P.box(s, Vector3(0.04, 3.0, 9.4), Vector3(-6.68, 1.6, 0), wall)
	P.box(s, Vector3(0.3, 0.8, 10), Vector3(6.85, 0.4, 0), brick)
	P.box(s, Vector3(14, 0.8, 0.3), Vector3(0, 0.4, 4.85), brick)
	for bx in range(-6, 7, 2):
		P.cyl(s, 0.04, 0.5, Vector3(bx, 1.05, 4.85), gold)
	P.box(s, Vector3(14, 0.05, 0.08), Vector3(0, 1.32, 4.85), gold)
	# moulures et tableau
	P.box(s, Vector3(13.4, 0.12, 0.08), Vector3(0, 3.0, -4.64), gold)
	P.box(s, Vector3(2.0, 1.3, 0.06), Vector3(-2.5, 1.9, -4.62), gold)
	P.box(s, Vector3(1.8, 1.1, 0.07), Vector3(-2.5, 1.9, -4.6), P.mat(Color(0.25, 0.32, 0.22), 0.8))
	# lit à baldaquin
	P.box(s, Vector3(2.4, 0.5, 2.8), Vector3(4.2, 0.35, -3.0), cream)
	P.box(s, Vector3(2.5, 0.35, 2.9), Vector3(4.2, 0.18, -3.0), dark_wood)
	P.box(s, Vector3(2.6, 1.4, 0.15), Vector3(4.2, 0.8, -4.5), velvet)
	for cx in [3.0, 5.4]:
		P.cyl(s, 0.06, 2.4, Vector3(cx, 1.2, -4.4), dark_wood)
		P.cyl(s, 0.06, 2.4, Vector3(cx, 1.2, -1.7), dark_wood)
	P.box(s, Vector3(2.6, 0.08, 2.9), Vector3(4.2, 2.4, -3.05), velvet)
	for pz in [-4.1, -3.6]:
		P.box(s, Vector3(0.7, 0.18, 0.4), Vector3(4.2 + (pz + 3.85) * 2.0, 0.68, pz), cream)
	# salon : canapé, fauteuils, table basse, bar roulant
	P.box(s, Vector3(3.0, 0.45, 0.9), Vector3(0.5, 0.33, -1.6), velvet)
	P.box(s, Vector3(3.0, 0.7, 0.25), Vector3(0.5, 0.65, -2.0), velvet)
	for ax in [-1.6, 2.6]:
		P.box(s, Vector3(0.9, 0.45, 0.9), Vector3(ax, 0.33, 0.6), velvet)
		P.box(s, Vector3(0.9, 0.6, 0.2), Vector3(ax, 0.6, 0.9 if ax < 0.0 else 0.25), velvet)
	P.box(s, Vector3(1.6, 0.08, 0.9), Vector3(0.5, 0.45, 0.4), P.mat(Color(0.12, 0.1, 0.1), 0.15))
	P.box(s, Vector3(1.4, 0.35, 0.7), Vector3(0.5, 0.25, 0.4), dark_wood)
	P.box(s, Vector3(0.5, 0.12, 0.35), Vector3(0.3, 0.55, 0.4), P.mat(Color(0.3, 0.5, 0.25), 0.8))   # liasses de billets
	P.box(s, Vector3(1.0, 0.8, 0.5), Vector3(-5.6, 0.45, -3.8), dark_wood)
	for i in 5:
		P.cyl(s, 0.05, 0.28, Vector3(-5.95 + i * 0.17, 1.0, -3.8), P.emissive([Color(0.6, 0.35, 0.1), Color(0.75, 0.75, 0.7), Color(0.2, 0.45, 0.2)][i % 3], 0.4))
	# bureau et coffre-fort
	P.box(s, Vector3(1.8, 0.08, 0.9), Vector3(-4.6, 0.8, -1.2), dark_wood)
	P.box(s, Vector3(1.7, 0.75, 0.8), Vector3(-4.6, 0.4, -1.2), dark_wood)
	P.box(s, Vector3(0.8, 1.0, 0.7), Vector3(-6.1, 0.5, 2.6), P.metal(Color(0.22, 0.24, 0.26), 0.4))
	var dial := P.cyl(s, 0.12, 0.04, Vector3(-5.73, 0.6, 2.6), gold)
	dial.rotation_degrees = Vector3(0, 0, 90)
	# plantes, lampes et lustre
	for pp in [Vector3(-6.0, 0, -4.1), Vector3(6.1, 0, 4.0)]:
		P.cyl(s, 0.22, 0.45, pp + Vector3(0, 0.22, 0), P.mat(Color(0.75, 0.72, 0.65)))
		P.sphere(s, 0.45, pp + Vector3(0, 0.8, 0), P.mat(Color(0.15, 0.35, 0.15), 0.9))
	for lp in [Vector3(-2.0, 0, -0.6), Vector3(2.8, 0, -1.2)]:
		P.cyl(s, 0.03, 1.4, lp + Vector3(0, 0.7, 0), gold)
		P.cyl(s, 0.22, 0.25, lp + Vector3(0, 1.45, 0), P.emissive(Color(1.0, 0.85, 0.6), 1.4))
	P.light(s, Vector3(0, 2.6, -0.5), 9.0, Color(1.0, 0.8, 0.55), 1.4)
	# deux gardes armés à l'intérieur de la suite
	for gp in [[Vector3(-3.4, 0.08, 2.8), 0.5], [Vector3(5.6, 0.08, 1.6), -0.6]]:
		var gd = PERSON.new()
		s.add_child(gd)
		gd.setup(main, "garde", Color(0.04, 0.04, 0.05), Color(0.02, 0.02, 0.02), "fedora")
		gd.state = "idle"
		gd.position = gp[0]
		gd.rotation.y = gp[1]
		gd.set_weapon("thompson")


func _detroit(g: Node3D, x0: float) -> void:
	var cols := [Color(0.42, 0.22, 0.17), Color(0.36, 0.3, 0.25), Color(0.5, 0.36, 0.26)]
	main._fill_buildings([[x0 - 52.0, x0 - 9.0], [x0 + 9.0, x0 + 52.0]], -1.2, 5.0, 11.0, Vector2(0, 0), cols)
	_base_building(g, x0, "CORKTOWN HOTEL", Color(0.45, 0.26, 0.2), Color(0.35, 0.8, 1.0), 13.0)
	# usines automobiles au fond : halls et cheminées qui fument
	for i in 4:
		var fx := x0 - 36.0 + i * 24.0
		P.box(g, Vector3(18, 8, 12), Vector3(fx, 4, -30), P.tmat(Color(0.4, 0.38, 0.36), "brique"))
		for sx in [-5.0, 5.0]:
			P.cyl(g, 0.9, 22, Vector3(fx + sx, 11, -33), P.tmat(Color(0.45, 0.25, 0.2), "brique"))
			if randf() < 0.6:
				main._smoke(Vector3(fx + sx, 22.5, -33))
	var factory := P.label(g, "MOTOR CITY", Vector3(x0, 10.5, -23.8), 90, Color(0.9, 0.85, 0.7))
	factory.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	factory.no_depth_test = false
	# la rivière Detroit, les quais et le Canada en face
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.12, 0.22, 0.32)
	water.metallic = 0.4
	water.roughness = 0.15
	P.box(g, Vector3(120, 0.05, 40), Vector3(x0, -0.3, 32), water)
	P.box(g, Vector3(120, 1.0, 1.0), Vector3(x0, -0.2, 12.4), P.tmat(Color(0.45, 0.43, 0.4), "pierre"))
	for px in [-24.0, 8.0]:
		P.box(g, Vector3(4, 0.25, 12), Vector3(x0 + px, 0.1, 18), P.tmat(Color(0.4, 0.3, 0.2), "planche", 1.0))
		for k in 6:
			P.box(g, Vector3(0.8, 0.8, 0.8), Vector3(x0 + px + randf_range(-1.2, 1.2), 0.65, 14 + k * 1.6), P.mat(Color(0.55, 0.4, 0.22)))
	P.box(g, Vector3(120, 1.2, 14), Vector3(x0, 0.4, 58), P.mat(Color(0.25, 0.32, 0.2)))
	var can := Color(0.35, 0.33, 0.35)
	for i2 in 10:
		var bh := randf_range(3.0, 9.0)
		P.box(g, Vector3(randf_range(5, 9), bh, 6), Vector3(x0 - 50 + i2 * 11, bh / 2.0 + 1.0, 60), P.mat(can))
	var cl := P.label(g, "CANADA · WINDSOR", Vector3(x0 + 20, 12, 57), 110, Color(0.95, 0.4, 0.35))
	cl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	cl.no_depth_test = false
	P.box(g, Vector3(8, 6, 6), Vector3(x0 - 28, 4, 60), P.tmat(Color(0.55, 0.45, 0.35), "brique"))
	var dl := P.label(g, "DISTILLERIE DE WINDSOR", Vector3(x0 - 28, 8, 56.8), 60, Color(1.0, 0.85, 0.5))
	dl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	# le pont suspendu (ouvert en 1929)
	var steel := P.metal(Color(0.25, 0.42, 0.5), 0.5)
	var bx := x0 + 40.0
	for tz in [16.0, 50.0]:
		for tx in [-2.0, 2.0]:
			P.box(g, Vector3(0.8, 26, 0.8), Vector3(bx + tx, 13, tz), steel)
		P.box(g, Vector3(4.8, 1.0, 1.0), Vector3(bx, 25.5, tz), steel)
	P.box(g, Vector3(4.0, 0.6, 64), Vector3(bx, 9, 33), steel)
	for side in [-2.0, 2.0]:
		for k2 in 16:
			var zz := 16.0 + k2 * 2.2
			var hh := 9.0 + 16.0 * pow((zz - 33.0) / 17.0, 2.0)
			P.box(g, Vector3(0.12, 0.12, 2.3), Vector3(bx + side, hh, zz), steel)
			P.box(g, Vector3(0.05, hh - 9.0, 0.05), Vector3(bx + side, 9.0 + (hh - 9.0) / 2.0, zz), steel)
	# vedettes de contrebandiers qui traversent la rivière
	for i3 in 3:
		var boat := _boat(g, Vector3(x0 - 40 + i3 * 30, -0.1, 22 + i3 * 9), Color(0.12 + i3 * 0.1, 0.1, 0.08))
		var tw := boat.create_tween().set_loops()
		var span := randf_range(30.0, 50.0)
		tw.tween_property(boat, "position:x", boat.position.x + span, randf_range(14.0, 22.0)).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func(): boat.rotation.y = PI)
		tw.tween_property(boat, "position:x", boat.position.x, randf_range(14.0, 22.0)).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func(): boat.rotation.y = 0.0)


func _boat(g: Node3D, pos: Vector3, col: Color) -> Node3D:
	var b := Node3D.new()
	b.position = pos
	g.add_child(b)
	P.box(b, Vector3(5.0, 0.7, 1.6), Vector3(0, 0.35, 0), P.mat(col, 0.4))
	P.box(b, Vector3(1.4, 0.7, 1.2), Vector3(-0.4, 1.05, 0), P.mat(Color(0.85, 0.8, 0.7)))
	P.box(b, Vector3(0.05, 0.5, 1.1), Vector3(0.32, 1.1, 0), P.mat(Color(0.15, 0.2, 0.25), 0.1))
	for k in 3:
		P.box(b, Vector3(0.6, 0.45, 0.6), Vector3(1.4, 0.92, -0.35 + k * 0.35), P.mat(Color(0.5, 0.36, 0.2)))
	return b


func _newyork(g: Node3D, x0: float) -> void:
	var cols := [Color(0.45, 0.3, 0.24), Color(0.38, 0.25, 0.2), Color(0.55, 0.45, 0.35), Color(0.3, 0.28, 0.3)]
	main._fill_buildings([[x0 - 52.0, x0 - 9.0], [x0 + 9.0, x0 + 52.0]], -1.2, 9.0, 16.0, Vector2(0, 0), cols)
	_base_building(g, x0, "BOWERY SOCIAL CLUB", Color(0.4, 0.22, 0.18), Color(1.0, 0.45, 0.65), 15.0)
	# escaliers de secours sur les façades
	# l'autre côté de la rue : trottoir et immeubles bas
	P.box(g, Vector3(120, 0.1, 40), Vector3(x0, -0.06, 32), main.road_mat)
	for i0 in 12:
		var th := randf_range(6.0, 12.0)
		P.box(g, Vector3(8.6, th, 8), Vector3(x0 - 52 + i0 * 9.5, th / 2.0, 17), P.tmat(cols[i0 % cols.size()], "brique"))
	var iron := P.mat(Color(0.08, 0.08, 0.08), 0.5)
	for i in 8:
		var ex := x0 - 48 + i * 12 + (0 if i < 4 else 9)
		for fl in 3:
			P.box(g, Vector3(3.0, 0.08, 0.9), Vector3(ex, 4.0 + fl * 3.2, -0.75), iron)
			P.box(g, Vector3(3.0, 0.9, 0.04), Vector3(ex, 4.45 + fl * 3.2, -0.32), iron)
	# le métro aérien (« El ») au-dessus de la Bowery
	var girder := P.metal(Color(0.2, 0.25, 0.22), 0.6)
	for px in range(-54, 56, 9):
		for pz in [3.6, 7.4]:
			P.box(g, Vector3(0.35, 7.2, 0.35), Vector3(x0 + px, 3.6, pz), girder)
	P.box(g, Vector3(112, 0.6, 4.6), Vector3(x0, 7.5, 5.5), girder)
	for rz in [4.5, 6.5]:
		P.box(g, Vector3(112, 0.12, 0.12), Vector3(x0, 7.9, rz), P.metal(Color(0.6, 0.6, 0.6), 0.3))
	var train := Node3D.new()
	g.add_child(train)
	train.position = Vector3(x0 - 70, 8.0, 5.5)
	for car_i in 3:
		P.box(train, Vector3(9.0, 2.6, 2.8), Vector3(car_i * 9.4, 1.3, 0), P.mat(Color(0.3, 0.12, 0.08), 0.6))
		for w in 6:
			P.box(train, Vector3(0.9, 0.7, 2.85), Vector3(car_i * 9.4 - 3.4 + w * 1.35, 1.6, 0), P.emissive(Color(1.0, 0.85, 0.55), 0.8))
	var tw := train.create_tween().set_loops()
	tw.tween_property(train, "position:x", x0 + 60, 16.0)
	tw.tween_interval(4.0)
	tw.tween_property(train, "position:x", x0 - 70, 16.0)
	tw.tween_interval(4.0)
	# la ligne d'horizon de Manhattan au fond
	var sky := P.mat(Color(0.32, 0.32, 0.36), 0.8)
	for i2 in 14:
		var bh := randf_range(25.0, 55.0)
		P.box(g, Vector3(randf_range(6, 10), bh, 8), Vector3(x0 - 60 + i2 * 9.5, bh / 2.0, -55 - randf_range(0, 15)), sky)
	# un gratte-ciel Art déco à flèche (1931) et une couronne à chevrons (1930)
	var deco := P.mat(Color(0.6, 0.58, 0.55), 0.6)
	var esx := x0 + 18.0
	P.box(g, Vector3(14, 50, 12), Vector3(esx, 25, -62), deco)
	P.box(g, Vector3(10, 25, 9), Vector3(esx, 62, -62), deco)
	P.box(g, Vector3(6, 14, 6), Vector3(esx, 81, -62), deco)
	P.cyl(g, 1.2, 10, Vector3(esx, 93, -62), P.metal(Color(0.8, 0.8, 0.82), 0.3))
	P.cyl(g, 0.15, 8, Vector3(esx, 102, -62), P.metal(Color(0.8, 0.8, 0.82), 0.3))
	var csx := x0 - 22.0
	P.box(g, Vector3(10, 55, 10), Vector3(csx, 27.5, -58), deco)
	for k in 5:
		var s := 8.0 - k * 1.5
		P.box(g, Vector3(s, 3.0, s), Vector3(csx, 56.5 + k * 3.0, -58), P.metal(Color(0.85, 0.85, 0.88), 0.2))
	P.cyl(g, 0.2, 10, Vector3(csx, 76, -58), P.metal(Color(0.85, 0.85, 0.88), 0.2))
	for k2 in 6:
		P.box(g, Vector3(0.4, 0.4, 0.06), Vector3(csx - 2 + (k2 % 3) * 2, 58 + int(k2 / 3) * 3, -52.9), P.emissive(Color(1, 0.9, 0.6), 1.5))


func _traffic(g: Node3D, x0: float, c: String) -> void:
	for i in 4:
		var dir := 1.0 if i % 2 == 0 else -1.0
		var z := 4.3 if dir > 0.0 else 6.8
		var slot := Node3D.new()
		slot.position = Vector3(x0 - 55.0 * dir, 0, z)
		g.add_child(slot)
		var taxi := c == "newyork" and i == 3
		_spawn_traffic_vehicle(slot, dir, taxi)
		var tw := slot.create_tween().set_loops()
		tw.tween_interval(i * 3.5)
		tw.tween_property(slot, "position:x", x0 + 55.0 * dir, randf_range(10.0, 15.0))
		tw.tween_callback(func():
			slot.get_child(0).queue_free()
			slot.position.x = x0 - 55.0 * dir
			_spawn_traffic_vehicle(slot, dir, taxi)
		)


func _spawn_traffic_vehicle(slot: Node3D, dir: float, taxi: bool) -> void:
	var rot := 0.0 if dir > 0.0 else PI
	var color: Color = main.civilian_traffic_color()
	if taxi:
		var yellow := Color(0.95, 0.75, 0.10)
		P.taxi(slot, Vector3.ZERO, rot, yellow, yellow, false)
	elif randf() < 0.20:
		P.truck(slot, Vector3.ZERO, rot, randf() < 0.5, color)
	else:
		main.street_car(main.street_model(), slot, Vector3.ZERO, rot, color)


# ================================================================== NOUVELLES VILLES

func _palm(g: Node3D, pos: Vector3, h := 6.0) -> void:
	var trunk := P.mat(Color(0.45, 0.35, 0.22), 0.9)
	for i in 6:
		var seg := P.cyl(g, 0.16 - i * 0.012, h / 6.0 + 0.05, pos + Vector3(i * 0.06, h / 12.0 + i * h / 6.0, 0), trunk)
		seg.rotation.z = -0.06
	var leaf := P.mat(Color(0.18, 0.42, 0.18), 0.8)
	for k in 7:
		var f := Node3D.new()
		f.position = pos + Vector3(0.36, h, 0)
		f.rotation.y = k * TAU / 7.0
		g.add_child(f)
		var b := P.box(f, Vector3(2.2, 0.06, 0.45), Vector3(1.0, -0.3, 0), leaf)
		b.rotation.z = -0.4


func _neon_pylon(g: Node3D, pos: Vector3, text: String, col: Color, h := 9.0) -> void:
	# grand panneau lumineux sur pylône (casinos, clubs)
	P.box(g, Vector3(0.5, h, 0.5), pos + Vector3(0, h / 2.0, 0), P.metal(Color(0.3, 0.3, 0.32), 0.5))
	P.box(g, Vector3(0.4 + text.length() * 0.42, 1.8, 0.3), pos + Vector3(0, h + 0.6, 0), P.mat(Color(0.06, 0.05, 0.08)))
	var l := P.label(g, text, pos + Vector3(0, h + 0.6, 0.2), 120, col)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.no_depth_test = false
	l.modulate = Color(col.r * 2.2, col.g * 2.2, col.b * 2.2)
	main.neon_signs.append(l)
	var bulbs := P.emissive(Color(1.0, 0.85, 0.5), 2.2)
	var w := 0.4 + text.length() * 0.42
	for i in int(w / 0.4):
		P.sphere(g, 0.07, pos + Vector3(-w / 2.0 + 0.2 + i * 0.4, h - 0.35, 0.16), bulbs)
		P.sphere(g, 0.07, pos + Vector3(-w / 2.0 + 0.2 + i * 0.4, h + 1.55, 0.16), bulbs)


func _water(g: Node3D, x0: float, z: float, col := Color(0.12, 0.22, 0.32)) -> void:
	var water := StandardMaterial3D.new()
	water.albedo_color = col
	water.metallic = 0.4
	water.roughness = 0.15
	P.box(g, Vector3(120, 0.05, 50), Vector3(x0, -0.3, z), water)


func _kansas(g: Node3D, x0: float) -> void:
	var cols := [Color(0.5, 0.26, 0.2), Color(0.42, 0.3, 0.22), Color(0.55, 0.4, 0.3)]
	main._fill_buildings([[x0 - 52.0, x0 - 9.0], [x0 + 9.0, x0 + 52.0]], -1.2, 5.0, 12.0, Vector2(0, 0), cols)
	_base_building(g, x0, "HOTEL CROSSROADS", Color(0.48, 0.3, 0.22), Color(0.4, 0.7, 1.0), 13.0)
	# en face : clubs de jazz de la 18e rue
	P.box(g, Vector3(120, 0.1, 40), Vector3(x0, -0.06, 32), main.road_mat)
	for i in 10:
		var th := randf_range(5.0, 9.0)
		P.box(g, Vector3(10, th, 8), Vector3(x0 - 48 + i * 10.6, th / 2.0, 17), P.tmat(cols[i % 3], "brique"))
	_neon_pylon(g, Vector3(x0 - 20, 0, 13.0), "CLUB DE LA 18e · JAZZ", Color(0.4, 0.8, 1.0), 6.0)
	_neon_pylon(g, Vector3(x0 + 22, 0, 13.0), "BLUE ROOM", Color(0.3, 0.5, 1.0), 6.0)
	# la grande gare au fond, avec son horloge
	var stone := P.tmat(Color(0.72, 0.66, 0.55), "pierre", 2.0)
	P.box(g, Vector3(60, 14, 14), Vector3(x0, 7, -38), stone)
	for k in 5:
		P.box(g, Vector3(4.0, 7.0, 0.2), Vector3(x0 - 20 + k * 10, 6.5, -30.9), P.emissive(Color(1.0, 0.85, 0.55), 0.6))
	var clock := P.cyl(g, 1.6, 0.3, Vector3(x0, 15.5, -31), P.mat(Color(0.95, 0.92, 0.85)))
	clock.rotation_degrees = Vector3(90, 0, 0)
	var gl := P.label(g, "UNION STATION", Vector3(x0, 12.5, -30.8), 110, Color(0.95, 0.9, 0.75))
	gl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	gl.no_depth_test = false
	# silos à grain
	for i2 in 4:
		P.cyl(g, 2.2, 18, Vector3(x0 + 36 + i2 * 4.6, 9, -50), P.mat(Color(0.75, 0.72, 0.66)))
	# train de marchandises à vapeur sur les voies, en face
	for rz in [24.0, 25.6]:
		P.box(g, Vector3(120, 0.1, 0.12), Vector3(x0, 0.05, rz), P.metal(Color(0.5, 0.5, 0.5), 0.4))
	var train := Node3D.new()
	g.add_child(train)
	train.position = Vector3(x0 - 70, 0, 24.8)
	P.box(train, Vector3(6, 2.4, 2.4), Vector3(0, 1.6, 0), P.mat(Color(0.08, 0.08, 0.08), 0.5))
	P.cyl(train, 0.3, 1.2, Vector3(2.2, 3.2, 0), P.mat(Color(0.08, 0.08, 0.08)))
	for w in 5:
		P.box(train, Vector3(7, 2.8, 2.6), Vector3(-7.6 - w * 7.6, 1.8, 0), P.mat([Color(0.45, 0.18, 0.12), Color(0.3, 0.3, 0.32)][w % 2], 0.8))
	var tw := train.create_tween().set_loops()
	tw.tween_property(train, "position:x", x0 + 110, 30.0)
	tw.tween_callback(func(): train.position.x = x0 - 70)


func _nola(g: Node3D, x0: float) -> void:
	var cols := [Color(0.85, 0.6, 0.6), Color(0.9, 0.82, 0.55), Color(0.55, 0.72, 0.8), Color(0.6, 0.78, 0.6), Color(0.82, 0.7, 0.85)]
	main._fill_buildings([[x0 - 52.0, x0 - 9.0], [x0 + 9.0, x0 + 52.0]], -1.2, 6.0, 9.0, Vector2(0, 0), cols)
	_base_building(g, x0, "HÔTEL DU MARIGNY", Color(0.75, 0.5, 0.45), Color(1.0, 0.5, 0.8), 12.0)
	# balcons en fer forgé du Vieux Carré
	var iron := P.mat(Color(0.08, 0.1, 0.08), 0.5)
	for i in 10:
		var bx := x0 - 50 + i * 10.6 + (0.0 if i < 5 else 6.0)
		if absf(bx - x0) < 8.0:
			continue
		for fl in 2:
			var y := 3.4 + fl * 3.0
			P.box(g, Vector3(7.0, 0.1, 1.2), Vector3(bx, y, -0.6), iron)
			P.box(g, Vector3(7.0, 0.06, 0.06), Vector3(bx, y + 0.9, 0.0), iron)
			for k in 8:
				P.box(g, Vector3(0.04, 0.9, 0.04), Vector3(bx - 3.4 + k * 0.97, y + 0.45, 0.0), iron)
	# la cathédrale au fond
	var white := P.mat(Color(0.92, 0.9, 0.85), 0.7)
	P.box(g, Vector3(18, 12, 10), Vector3(x0 - 6, 6, -36), white)
	for sx in [-7.0, 0.0, 7.0]:
		var hh := 22.0 if sx == 0.0 else 17.0
		P.box(g, Vector3(3, hh, 3), Vector3(x0 - 6 + sx, hh / 2.0, -31.5), white)
		P.cyl(g, 1.5, 4, Vector3(x0 - 6 + sx, hh + 2, -31.5), P.mat(Color(0.25, 0.25, 0.28)), 0.05)
	# le Mississippi et un bateau à aubes
	_water(g, x0, 35, Color(0.25, 0.28, 0.2))
	P.box(g, Vector3(120, 1.0, 1.0), Vector3(x0, -0.2, 12.4), P.tmat(Color(0.45, 0.43, 0.4), "pierre"))
	var boat := Node3D.new()
	g.add_child(boat)
	boat.position = Vector3(x0 - 40, 0, 28)
	P.box(boat, Vector3(18, 1.2, 5), Vector3(0, 0.3, 0), P.mat(Color(0.92, 0.9, 0.85)))
	P.box(boat, Vector3(14, 1.6, 4.4), Vector3(-1, 1.7, 0), P.mat(Color(0.95, 0.94, 0.9)))
	P.box(boat, Vector3(9, 1.4, 3.6), Vector3(-1.5, 3.2, 0), P.mat(Color(0.95, 0.94, 0.9)))
	for sx2 in [-0.8, 0.8]:
		P.cyl(boat, 0.35, 6, Vector3(3, 6, sx2), P.mat(Color(0.1, 0.1, 0.1)))
	var wheel := P.cyl(boat, 2.2, 3.0, Vector3(-9.5, 1.2, 0), P.mat(Color(0.7, 0.12, 0.1)))
	wheel.rotation_degrees = Vector3(90, 0, 0)
	for wl in 2:
		P.box(boat, Vector3(12, 0.5, 0.05), Vector3(-1, 1.5 + wl * 1.5, 2.21), P.emissive(Color(1.0, 0.85, 0.5), 0.8))
	var tw := boat.create_tween().set_loops()
	tw.tween_property(boat, "position:x", x0 + 40, 40.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(boat, "position:x", x0 - 40, 40.0).set_trans(Tween.TRANS_SINE)
	_palm(g, Vector3(x0 - 12, 0, 1.0), 5.5)
	_palm(g, Vector3(x0 + 12, 0, 1.0), 6.0)


func _vegas(g: Node3D, x0: float) -> void:
	var sand := P.tmat(Color(0.72, 0.6, 0.42), "terre", 4.0)
	P.box(g, Vector3(200, 0.08, 120), Vector3(x0, -0.1, 30), sand)
	P.box(g, Vector3(200, 0.08, 60), Vector3(x0, -0.1, -60), sand)
	var cols := [Color(0.85, 0.75, 0.6), Color(0.8, 0.65, 0.5), Color(0.9, 0.85, 0.75)]
	main._fill_buildings([[x0 - 52.0, x0 - 9.0], [x0 + 9.0, x0 + 52.0]], -1.2, 4.0, 7.0, Vector2(0, 0), cols)
	_base_building(g, x0, "HÔTEL OASIS", Color(0.8, 0.68, 0.55), Color(1.0, 0.4, 0.75), 12.0)
	# casinos et leurs grands panneaux au néon, en face
	_neon_pylon(g, Vector3(x0 - 30, 0, 14.0), "GOLDEN SADDLE", Color(1.0, 0.75, 0.2), 10.0)
	_neon_pylon(g, Vector3(x0, 0, 16.0), "DESERT STAR ★", Color(0.3, 0.9, 1.0), 12.0)
	_neon_pylon(g, Vector3(x0 + 30, 0, 14.0), "PALM ROYALE", Color(1.0, 0.35, 0.6), 10.0)
	if main.strip != null:
		main.strip.build_3d(g, x0)
	for cx in [-30.0, 0.0, 30.0]:
		P.box(g, Vector3(22, 5, 12), Vector3(x0 + cx, 2.5, 24), P.mat(Color(0.92, 0.88, 0.8), 0.6))
		for k in 8:
			P.box(g, Vector3(1.6, 1.2, 0.1), Vector3(x0 + cx - 9 + k * 2.6, 2.4, 17.95), P.emissive(Color(1.0, 0.8, 0.5), 0.9))
	# palmiers, cactus et montagnes du désert
	for px in [-44.0, -16.0, 16.0, 44.0]:
		_palm(g, Vector3(x0 + px, 0, 10.6), 6.5)
	var cactus := P.mat(Color(0.25, 0.45, 0.2), 0.8)
	for i in 6:
		var cp := Vector3(x0 - 50 + i * 20, 0, 36 + randf_range(-4, 6))
		P.cyl(g, 0.3, 3, cp + Vector3(0, 1.5, 0), cactus)
		P.cyl(g, 0.2, 1.2, cp + Vector3(0.5, 1.8, 0), cactus)
	var rock := P.mat(Color(0.55, 0.38, 0.28), 0.95)
	for i2 in 7:
		var m := P.cyl(g, 12.0, randf_range(10, 20), Vector3(x0 - 70 + i2 * 23, 5, -75), rock, 6)
		m.scale = Vector3(1.6, 1.0, 1.0)


func _havane(g: Node3D, x0: float) -> void:
	var cols := [Color(0.95, 0.75, 0.6), Color(0.6, 0.85, 0.8), Color(0.95, 0.9, 0.6), Color(0.85, 0.65, 0.75), Color(0.7, 0.8, 0.95)]
	main._fill_buildings([[x0 - 52.0, x0 - 9.0], [x0 + 9.0, x0 + 52.0]], -1.2, 6.0, 10.0, Vector2(0, 0), cols)
	_base_building(g, x0, "HOTEL CARIBE · CASINO", Color(0.9, 0.82, 0.7), Color(1.0, 0.75, 0.3), 14.0)
	# arcades coloniales au rez-de-chaussée
	var white := P.mat(Color(0.95, 0.93, 0.88), 0.7)
	for i in 22:
		var ax := x0 - 52 + i * 5.0
		if absf(ax - x0) < 8.0:
			continue
		P.box(g, Vector3(0.5, 3.0, 0.5), Vector3(ax, 1.5, 0.9), white)
	P.box(g, Vector3(40, 0.4, 2.2), Vector3(x0 - 30, 3.1, 0.0), white)
	P.box(g, Vector3(40, 0.4, 2.2), Vector3(x0 + 30, 3.1, 0.0), white)
	# le Malecón, la mer et le phare du Morro
	P.box(g, Vector3(120, 1.2, 1.4), Vector3(x0, 0.4, 13.0), white)
	_water(g, x0, 38, Color(0.12, 0.38, 0.5))
	var tower := P.mat(Color(0.85, 0.8, 0.65), 0.8)
	P.box(g, Vector3(16, 6, 12), Vector3(x0 + 40, 3, 58), P.tmat(Color(0.7, 0.62, 0.48), "pierre", 2.0))
	P.cyl(g, 1.6, 16, Vector3(x0 + 40, 14, 58), tower)
	P.cyl(g, 1.2, 1.6, Vector3(x0 + 40, 22.8, 58), P.emissive(Color(1.0, 0.95, 0.7), 2.5))
	_neon_pylon(g, Vector3(x0 - 26, 0, 11.0), "CASINO MARIANAO", Color(1.0, 0.4, 0.5), 7.0)
	_neon_pylon(g, Vector3(x0 + 24, 0, 11.0), "CABARET TROPICAL", Color(0.4, 1.0, 0.6), 7.0)
	for px in [-46.0, -36.0, 34.0, 46.0]:
		_palm(g, Vector3(x0 + px, 0, 11.0), 7.0)
