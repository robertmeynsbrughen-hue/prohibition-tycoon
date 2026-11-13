extends Node
## Tous les dix ans, Joe's et toute la rue font des travaux et se mettent au goût du jour :
## années 30 (Prohibition, Art déco), années 40 (guerre, néons verticaux), années 50 (chromes, néons géants, formica).

const P := preload("res://scripts/props.gd")
const PERSON := preload("res://scripts/person.gd")
const WORK_DAYS := 2

var main
var era := 30                   # décennie appliquée à la rue
var works_until := -1           # journée de fin des travaux en cours (-1 : pas de travaux)
var target := 30
var layer: Node3D               # éléments ajoutés par l'époque (enseignes, drapeaux, réverbères…)
var works: Node3D               # échafaudages pendant les travaux

const SIGNS := {
	40: [["DINER", Color(2.4, 0.4, 0.5)], ["RADIO · TSF", Color(0.5, 1.8, 2.4)], ["DRUGSTORE", Color(0.4, 2.4, 1.2)], ["BARBIER", Color(0.4, 1.6, 2.4)],
		["CINÉMA", Color(2.4, 2.0, 0.6)], ["BOWLING", Color(2.2, 0.5, 1.8)], ["HÔTEL", Color(2.4, 1.4, 0.4)], ["QUINCAILLERIE", Color(2.2, 2.0, 0.5)],
		["TAILLEUR", Color(0.6, 2.2, 0.8)], ["CAFÉ", Color(2.4, 1.6, 0.6)], ["BOXE", Color(2.4, 0.5, 0.4)], ["DANCING", Color(1.2, 0.6, 2.4)]],
	50: [["MOTEL", Color(2.6, 0.3, 1.2)], ["TV · RADIO", Color(0.3, 2.0, 2.6)], ["DINER 24 H", Color(2.6, 0.4, 0.4)], ["LAVERIE", Color(0.4, 2.2, 2.4)],
		["DISQUES", Color(2.4, 0.6, 2.2)], ["BOWLING", Color(2.6, 1.0, 0.3)], ["COCKTAILS", Color(2.6, 0.3, 1.0)], ["SODA FOUNTAIN", Color(0.5, 2.4, 1.4)],
		["AUTO-ÉCOLE", Color(2.4, 2.2, 0.4)], ["DRIVE-IN", Color(2.6, 1.6, 0.3)], ["CINÉMASCOPE", Color(2.6, 2.2, 0.6)], ["COIFFEUR", Color(0.4, 1.4, 2.6)]],
	60: [["DISCOTHÈQUE", Color(2.6, 0.4, 2.2)], ["TV COULEUR", Color(0.4, 2.4, 2.6)], ["SNACK-BAR", Color(2.6, 1.2, 0.3)], ["MOTEL", Color(2.6, 0.3, 1.2)],
		["DISQUES 45 T", Color(2.4, 0.6, 2.2)], ["BOWLING", Color(2.6, 1.0, 0.3)], ["COCKTAILS", Color(2.6, 0.3, 1.0)], ["PIZZERIA", Color(0.5, 2.4, 0.6)],
		["LAVERIE", Color(0.4, 2.2, 2.4)], ["AGENCE DE VOYAGES", Color(2.4, 2.2, 0.4)], ["CINÉMA", Color(2.6, 2.2, 0.6)], ["COIFFURE", Color(1.4, 0.6, 2.6)]],
}
const POSTERS := {
	40: [["ACHETEZ DES\nBONS DE GUERRE", Color(0.12, 0.2, 0.45)], ["RATIONNEMENT :\nPARTAGEZ !", Color(0.55, 0.12, 0.1)], ["L'ARMÉE\nVOUS ATTEND", Color(0.2, 0.3, 0.2)],
		["SODA KOLA\n5 ¢", Color(0.75, 0.15, 0.1)], ["SILENCE !\nL'ENNEMI ÉCOUTE", Color(0.25, 0.22, 0.18)], ["BOXE\nSAMEDI 20 H", Color(0.7, 0.6, 0.2)]],
	50: [["ROCK'N'ROLL\nSAMEDI SOIR", Color(0.85, 0.2, 0.45)], ["LA TÉLÉVISION\nPOUR TOUS", Color(0.2, 0.55, 0.65)], ["SODA KOLA\nGLACÉ", Color(0.8, 0.12, 0.12)],
		["DRIVE-IN\nCE SOIR", Color(0.9, 0.6, 0.15)], ["NOUVEAUX\nMODÈLES 195X", Color(0.3, 0.6, 0.45)], ["LESSIVE\nTIDY", Color(0.3, 0.45, 0.85)]],
	60: [["CE SOIR :\nTWIST !", Color(0.9, 0.3, 0.6)], ["LA CONQUÊTE\nDE L'ESPACE", Color(0.15, 0.25, 0.55)], ["SODA KOLA\nLE GOÛT JEUNE", Color(0.8, 0.12, 0.12)],
		["VOTEZ\nKENNEDY", Color(0.2, 0.3, 0.6)], ["CONCERT\nROCK SAMEDI", Color(0.85, 0.5, 0.1)], ["TV COULEUR\nEN VITRINE", Color(0.3, 0.6, 0.55)]],
}


func setup(m) -> void:
	main = m


func decade() -> int:
	var y := int(main.cal_date()[0])
	if y >= 1960:
		return 60
	if y >= 1950:
		return 50
	if y >= 1940:
		return 40
	return 30


# ------------------------------------------------------------------ chaque matin

func on_day() -> void:
	target = decade()
	if works_until >= 0 and int(main.day) >= works_until:
		works_until = -1
		_clear_works()
		apply(target)
		if main.c3d != null:
			main.c3d.rebuild_all()
		main.headline(_done_title(target), _done_text(target))
		return
	if works_until < 0 and target != era:
		works_until = int(main.day) + WORK_DAYS
		_build_works()
		main.headline("TRAVAUX SUR STATE STREET", "Échafaudages, bétonnières et peintres : Joe's et ses voisins se refont une beauté pour les années %d. Le bar reste ouvert pendant les travaux." % (1900 + target))


func _done_title(e: int) -> String:
	return {30: "JOE'S RETROUVE SON CHARME D'AVANT-GUERRE", 40: "JOE'S FAIT PEAU NEUVE POUR LES ANNÉES 40", 50: "JOE'S ENTRE DANS LES ANNÉES 50", 60: "JOE'S PASSE AUX ANNÉES 60"}.get(e, "JOE'S FAIT PEAU NEUVE")


func _done_text(e: int) -> String:
	match e:
		40:
			return "Une grande enseigne verticale au néon, des murs bordeaux, un parquet sombre et une radio pour suivre les nouvelles du front. Dans la rue, drapeaux étoilés et affiches des bons de guerre."
		50:
			return "Néon rose géant, comptoir en formica rouge cerclé de chrome, carrelage en damier et télévision au-dessus du bar. La rue s'est couverte de néons et de réverbères modernes."
		60:
			return "Les néons changent de couleur, les affiches parlent de twist et de conquête spatiale, et un juke-box tout neuf joue la musique de la jeunesse. La rue entre dans l'ère moderne."
	return "La rue retrouve ses enseignes d'avant-guerre."


func force_now() -> void:
	# menu développeur : appliquer tout de suite l'époque du calendrier
	target = decade()
	works_until = -1
	_clear_works()
	apply(target)
	if main.c3d != null:
		main.c3d.rebuild_all()


# ------------------------------------------------------------------ appliquer une époque

func apply(e: int) -> void:
	era = e
	if layer != null and is_instance_valid(layer):
		layer.queue_free()
	layer = Node3D.new()
	main.level0.add_child(layer)
	_restyle_signs()
	_restyle_posters()
	_restyle_awnings()
	_restyle_lamps()
	_restyle_bar()
	main._apply_decor()


func _restyle_signs() -> void:
	var i := 0
	for sn in main.street_signs:
		var l = sn.get("label")
		if l == null or not is_instance_valid(l):
			continue
		if not sn.has("orig"):
			sn["orig"] = [l.text, sn["col"], l.font_size]
		if era == 30:
			l.text = sn["orig"][0]
			sn["col"] = sn["orig"][1]
			l.font_size = int(sn["orig"][2])
		else:
			var lst: Array = SIGNS[era]
			var e: Array = lst[(i * 7 + 3) % lst.size()]
			l.text = e[0]
			sn["col"] = e[1]
			l.font_size = 64 if era >= 50 else 58
			if era >= 50:
				# cadre de néon autour de l'enseigne
				var p: Vector3 = l.position
				var c: Color = e[1]
				var m := P.emissive(Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0)), 1.6)
				var w := 0.12 * String(e[0]).length() + 0.5
				for dy in [-0.22, 0.22]:
					P.box(layer, Vector3(w, 0.03, 0.03), p + Vector3(0, dy, -0.02), m)
		i += 1


func _restyle_posters() -> void:
	var i := 0
	for ps in main.street_posters:
		var b = ps.get("board")
		var l = ps.get("label")
		if b == null or l == null or not is_instance_valid(b) or not is_instance_valid(l):
			continue
		if not ps.has("orig"):
			ps["orig"] = [l.text, b.material_override]
		if era == 30:
			l.text = ps["orig"][0]
			b.material_override = ps["orig"][1]
		else:
			var lst: Array = POSTERS[era]
			var e: Array = lst[(i * 5 + 1) % lst.size()]
			l.text = e[0]
			b.material_override = P.mat(e[1], 0.9)
		i += 1


func _restyle_awnings() -> void:
	for aw in main.street_awnings:
		var n = aw.get("node")
		if n == null or not is_instance_valid(n):
			continue
		n.visible = era != 50
		if era >= 50:
			# auvent plat moderne en aluminium, avec un liseré de néon
			var p: Vector3 = aw["pos"]
			var w: float = aw["w"]
			P.box(layer, Vector3(w, 0.08, 0.9), p + Vector3(0, 0.12, 0.45), P.metal(Color(0.78, 0.8, 0.82), 0.3))
			P.box(layer, Vector3(w, 0.04, 0.04), p + Vector3(0, 0.08, 0.9), P.emissive(Color(0.4, 0.9, 1.0), 1.4))
	if era == 40:
		# drapeaux étoilés aux façades
		var k := 0
		for aw2 in main.street_awnings:
			k += 1
			if k % 3 != 0:
				continue
			var p2: Vector3 = aw2["pos"]
			_flag(p2 + Vector3(aw2["w"] * 0.5, 1.4, 0.3))


func _flag(p: Vector3) -> void:
	var pole := P.cyl(layer, 0.025, 1.2, p, P.metal(Color(0.8, 0.8, 0.78), 0.3))
	pole.rotation.x = 0.6
	var f := Node3D.new()
	layer.add_child(f)
	f.position = p + Vector3(0, 0.35, 0.45)
	for i in 7:
		P.box(f, Vector3(0.7, 0.06, 0.02), Vector3(0.35, -i * 0.06, 0), P.mat(Color(0.7, 0.08, 0.1) if i % 2 == 0 else Color(0.95, 0.95, 0.92)))
	P.box(f, Vector3(0.3, 0.2, 0.025), Vector3(0.15, -0.08, 0.005), P.mat(Color(0.1, 0.15, 0.4)))


func _restyle_lamps() -> void:
	for lh in main.lamp_heads:
		var n = lh.get("node")
		if n == null or not is_instance_valid(n):
			continue
		n.visible = era != 50
		if era >= 50:
			# réverbère « tête de cobra » : bras courbé et tête plate
			var p: Vector3 = lh["pos"]
			var side := 1.0 if p.z < 5.0 else -1.0
			var arm := P.box(layer, Vector3(0.08, 0.08, 1.2), p + Vector3(0, 4.35, 0.55 * side), P.metal(Color(0.6, 0.62, 0.64), 0.4))
			arm.rotation.x = -0.25 * side
			P.box(layer, Vector3(0.35, 0.12, 0.6), p + Vector3(0, 4.45, 1.15 * side), P.metal(Color(0.65, 0.67, 0.7), 0.4))
			P.box(layer, Vector3(0.3, 0.03, 0.5), p + Vector3(0, 4.38, 1.15 * side), P.emissive(Color(0.9, 0.95, 1.0), 2.5))


func _restyle_bar() -> void:
	var neon: Label3D = main.joe_neon
	var board: MeshInstance3D = main.joe_board
	if neon == null or not is_instance_valid(neon):
		return
	match era:
		30:
			neon.text = "JOE'S"
			neon.font_size = 140
			neon.modulate = Color(2.4, 0.5, 0.4)
			neon.position = Vector3(0, 3.6, -0.9)
			if board != null:
				board.visible = true
		40:
			# grande enseigne verticale au néon sur le coin de la façade, et « BAR & GRILL »
			neon.text = "BAR & GRILL"
			neon.font_size = 90
			neon.modulate = Color(2.4, 2.0, 1.4)
			neon.position = Vector3(0, 3.6, -0.9)
			if board != null:
				board.visible = true
			var shell := P.metal(Color(0.53, 0.23, 0.11), 0.42)
			var backing := P.mat(Color(0.20, 0.034, 0.041), 0.48)
			P.box(layer, Vector3(1.35, 3.98, 0.24), Vector3(-5.2, 4.35, -0.56), shell)
			P.box(layer, Vector3(1.23, 3.81, 0.13), Vector3(-5.2, 4.35, -0.39), backing)
			for dy in [-2.00, 2.00]:
				P.box(layer, Vector3(0.94, 0.25, 0.27), Vector3(-5.2, 4.35 + dy, -0.52), shell)
			var tubing := P.emissive(Color(1.0, 0.20, 0.12), 1.7)
			for sx in [-5.72, -4.68]:
				P.box(layer, Vector3(0.047, 3.68, 0.045), Vector3(sx, 4.35, -0.30), tubing)
			for sy in [2.52, 6.18]:
				P.box(layer, Vector3(1.08, 0.047, 0.045), Vector3(-5.2, sy, -0.30), tubing)
			var v := Label3D.new()
			v.text = "J\nO\nE\n'\nS"
			v.font_size = 90
			v.pixel_size = 0.006
			v.line_spacing = -18.0
			v.position = Vector3(-5.2, 4.35, -0.28)
			v.modulate = Color(2.6, 0.4, 0.35)
			layer.add_child(v)
			main.neon_signs.append(v)
			_flag(Vector3(5.4, 3.2, -0.8))
		50, 60:
			# néon rose géant en écriture cursive, flèche lumineuse « COCKTAILS » et bandeau de chrome
			neon.text = "Joe's"
			neon.font_size = 190
			neon.modulate = Color(2.8, 0.45, 1.6)
			neon.position = Vector3(-0.6, 3.75, -0.85)
			if board != null:
				board.visible = false
			P.box(layer, Vector3(12.2, 0.18, 0.12), Vector3(0, 3.05, -0.92), P.metal(Color(0.85, 0.86, 0.88), 0.15))
			var c := Label3D.new()
			c.text = "COCKTAILS ►"
			c.font_size = 64
			c.pixel_size = 0.005
			c.position = Vector3(3.6, 3.55, -0.85)
			c.modulate = Color(0.5, 2.2, 2.6)
			layer.add_child(c)
			main.neon_signs.append(c)
			var bulbs := P.emissive(Color(1.0, 0.85, 0.5), 2.2)
			for i in 9:
				P.sphere(layer, 0.05, Vector3(2.5 + i * 0.28, 3.28, -0.82), bulbs)
	_bar_interior()


func _bar_interior() -> void:
	# objets d'époque à l'intérieur de Joe's
	match era:
		40:
			# grosse radio de salon sur le comptoir et affiches de guerre au mur du fond
			P.box(layer, Vector3(0.5, 0.45, 0.3), Vector3(0.9, 1.4, -10.6), P.tmat(Color(0.42, 0.25, 0.12), "planche", 1.0))
			P.box(layer, Vector3(0.36, 0.2, 0.02), Vector3(0.9, 1.45, -10.44), P.emissive(Color(1.0, 0.75, 0.4), 0.8))
			for x in [-3.8, 2.6]:
				P.box(layer, Vector3(0.7, 0.95, 0.02), Vector3(x, 2.6, -12.83), P.mat(Color(0.12, 0.2, 0.45)))
				var t := Label3D.new()
				t.text = "BONS DE\nGUERRE"
				t.font_size = 34
				t.pixel_size = 0.004
				t.position = Vector3(x, 2.6, -12.8)
				t.modulate = Color(0.95, 0.92, 0.85)
				layer.add_child(t)
		50, 60:
			# télévision au-dessus du bar et horloge au néon
			P.box(layer, Vector3(0.7, 0.55, 0.45), Vector3(-5.2, 3.2, -10.2), P.mat(Color(0.35, 0.22, 0.12), 0.4))
			P.box(layer, Vector3(0.5, 0.4, 0.02), Vector3(-5.2, 3.22, -9.97), P.emissive(Color(0.6, 0.75, 0.9), 1.0))
			var ring := P.cyl(layer, 0.38, 0.04, Vector3(2.2, 3.1, -12.82), P.emissive(Color(0.4, 0.9, 1.0), 2.0))
			ring.rotation_degrees = Vector3(90, 0, 0)
			var face := P.cyl(layer, 0.33, 0.05, Vector3(2.2, 3.1, -12.8), P.mat(Color(0.95, 0.95, 0.92)))
			face.rotation_degrees = Vector3(90, 0, 0)


func base_mat(slot: String):
	# matières « d'origine » du bar selon l'époque (si le joueur n'a pas choisi de décoration)
	match era:
		40:
			match slot:
				"murs":
					return P.tmat(Color(0.47, 0.13, 0.12), "papier", 1.2)
				"sol":
					return P.tmat(Color(0.45, 0.25, 0.14), "planche", 1.6, 0.49)
				"comptoir":
					return [P.tmat(Color(0.32, 0.18, 0.09), "planche", 0.8, 0.4), P.metal(Color(0.57, 0.39, 0.24), 0.33)]
		50, 60:
			match slot:
				"murs":
					return P.mat(Color(0.55, 0.78, 0.74), 0.5)
				"sol":
					return P.tmat(Color(1, 1, 1), "damier", 1.2, 0.3)
				"comptoir":
					return [P.mat(Color(0.75, 0.1, 0.1), 0.3), P.metal(Color(0.88, 0.89, 0.9), 0.12)]
	return null


# ------------------------------------------------------------------ les travaux

func _build_works() -> void:
	_clear_works()
	works = Node3D.new()
	main.level0.add_child(works)
	var pole := P.metal(Color(0.45, 0.45, 0.45), 0.5)
	var plank := P.tmat(Color(0.55, 0.42, 0.25), "planche", 1.0)
	# échafaudage sur la façade de Joe's
	_scaffold(Vector3(0, 0, -0.4), 12.0, 4.6, pole, plank)
	P.box(works, Vector3(2.4, 0.7, 0.05), Vector3(-3.0, 1.2, 0.35), P.mat(Color(0.95, 0.75, 0.1)))
	var l := P.label(works, "TRAVAUX\nBAR OUVERT", Vector3(-3.0, 1.2, 0.4), 36, Color(0.1, 0.08, 0.05))
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.no_depth_test = false
	l.outline_size = 0
	# bétonnière et sacs de ciment
	var mixer := P.cyl(works, 0.45, 0.8, Vector3(4.2, 0.8, 1.2), P.mat(Color(0.85, 0.45, 0.1), 0.5))
	mixer.rotation.z = 0.6
	for i in 3:
		P.box(works, Vector3(0.5, 0.18, 0.35), Vector3(3.0, 0.1 + i * 0.18, 1.3), P.mat(Color(0.8, 0.78, 0.7), 0.95))
	# quelques façades voisines aussi en chantier
	var k := 0
	for aw in main.street_awnings:
		k += 1
		if k % 4 != 1:
			continue
		var p: Vector3 = aw["pos"]
		_scaffold(Vector3(p.x, 0, p.z + 0.2), float(aw["w"]) + 1.0, 4.0, pole, plank)
	# deux ouvriers
	for x in [-1.8, 2.2]:
		var w = PERSON.new()
		works.add_child(w)
		w.setup(main, "gangster", Color(0.35, 0.3, 0.22), Color(0.6, 0.55, 0.4), "cap")
		w.state = "idle"
		w.position = Vector3(x, 0, 0.9)
		w.rotation.y = PI


func _scaffold(c: Vector3, w: float, h: float, pole: Material, plank: Material) -> void:
	var n := int(w / 2.0) + 1
	for i in n:
		var x := c.x - w / 2.0 + i * w / float(n - 1)
		for z in [c.z, c.z + 0.9]:
			P.cyl(works, 0.04, h, Vector3(x, h / 2.0, z), pole)
	for lv in [1.5, 3.0, h - 0.1]:
		P.box(works, Vector3(w, 0.05, 0.9), Vector3(c.x, lv, c.z + 0.45), plank)
		P.box(works, Vector3(w, 0.04, 0.04), Vector3(c.x, lv + 0.5, c.z + 0.9), pole)


func _clear_works() -> void:
	if works != null and is_instance_valid(works):
		works.queue_free()
	works = null


func save_data() -> Dictionary:
	return {"era": era, "works": works_until}


func load_data(d: Dictionary) -> void:
	works_until = int(d.get("works", -1))
	var e := int(d.get("era", 30))
	apply(e)
	if works_until >= 0:
		_build_works()
