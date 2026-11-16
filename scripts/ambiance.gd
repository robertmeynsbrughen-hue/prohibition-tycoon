extends Node
## L'ambiance visuelle de la ville, au fil des saisons et des années (purement décoratif) :
##  - la vie des toits : antennes de télévision (à partir de 1948), linge qui sèche, pigeons sur les corniches ;
##  - des silhouettes qui passent derrière les fenêtres allumées ;
##  - les feuilles mortes en automne (parc, avenue, trottoirs) ;
##  - la neige qui tient : chaussée boueuse avec traces de pneus, congères le long des bordures ;
##  - les décorations de State Street : guirlandes de Noël au-dessus de la rue, fanions du 4 juillet et de la Saint-Patrick ;
##  - les affiches de l'époque sur des panneaux, déchirées et taguées dans la ruelle (plus propres après 1953) ;
##  - la fumée des cheminées, plus épaisse en hiver.

const P := preload("res://scripts/props.gd")
const D := preload("res://scripts/data.gd")

var main
var node: Node3D
var roofs: Node3D
var deco: Node3D
var posters: Node3D
var leaves: MultiMeshInstance3D
var slush: Node3D
var sil: Array = []                  # {node, base, ph, mat}
var sil_mat: StandardMaterial3D
var bulbs_a: StandardMaterial3D
var bulbs_b: StandardMaterial3D
var pigeons: Node3D
var laundry: Node3D
var _year := -1
var _month := -1
var _deco_key := ""
var _t := 0.0
var _blink := 0.0


func setup(m) -> void:
	main = m


func _process(delta: float) -> void:
	if main == null or main.level0 == null or bool(main.in_title or main.booting):
		return
	if node == null or not is_instance_valid(node):
		_build()
	_animate(delta)
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	_update()


func _build() -> void:
	node = Node3D.new()
	node.name = "Ambiance"
	main.level0.add_child(node)
	sil_mat = StandardMaterial3D.new()
	sil_mat.albedo_color = Color(0.06, 0.05, 0.05, 0.85)
	sil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulbs_a = P.emissive(Color(1.0, 0.85, 0.45), 2.5)
	bulbs_b = P.emissive(Color(1.0, 0.3, 0.2), 0.4)
	_build_silhouettes()
	_build_leaves()
	_build_slush()
	_year = -1
	_month = -1
	_deco_key = "?"


func _update() -> void:
	var dt: Array = main.cal_date()
	var y: int = int(dt[0])
	var mo: int = int(dt[1])
	if y != _year:
		_year = y
		_build_roofs()
		_build_posters()
	var season: String = main.season()
	var wet := String(main.weather) == "pluie"
	var snowy := String(main.weather) == "neige"
	var on0 := int(main.view_level) == 0
	node.visible = on0
	if leaves != null:
		leaves.visible = season == "automne" and not snowy
	if slush != null:
		slush.visible = snowy
	if laundry != null:
		laundry.visible = not wet and not snowy and season != "hiver" and not bool(main.far_view)
	if posters != null and is_instance_valid(posters):
		posters.visible = not bool(main.far_view)
	var h: float = main.hour()
	if pigeons != null:
		pigeons.visible = h >= 6.0 and h < 20.0 and not wet and not snowy and not bool(main.far_view)
	# fumée plus épaisse en hiver
	for sm in main.smokes.duplicate():
		if not is_instance_valid(sm):
			main.smokes.erase(sm)
			continue
		(sm as GPUParticles3D).amount_ratio = 1.0 if season == "hiver" else 0.55
	# décorations de saison (reconstruites quand la période change)
	var key := ""
	if mo == 12 or (mo == 1 and int(dt[2]) <= 6):
		key = "noel"
	elif mo == 7 and int(dt[2]) <= 6 or (mo == 6 and int(dt[2]) >= 28):
		key = "juillet"
	elif mo == 3 and int(dt[2]) >= 14 and int(dt[2]) <= 18:
		key = "stpatrick"
	if key != _deco_key:
		_deco_key = key
		_build_deco(key)
	_month = mo


# ------------------------------------------------------------------ toits

func _build_roofs() -> void:
	if roofs != null and is_instance_valid(roofs):
		roofs.queue_free()
	roofs = Node3D.new()
	node.add_child(roofs)
	laundry = Node3D.new()
	roofs.add_child(laundry)
	pigeons = Node3D.new()
	roofs.add_child(pigeons)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var iron := P.metal(Color(0.3, 0.3, 0.32), 0.5)
	var grey := P.mat(Color(0.5, 0.52, 0.56), 0.8)
	var tv := _year >= 1948
	for r in main.roof_spots:
		var c: Vector3 = r["c"]
		var w: float = r["w"]
		var dd: float = r["d"]
		var fz: float = r["front"]
		# antennes de télévision, de plus en plus nombreuses avec les années
		if tv and rng.randf() < clampf(0.25 + (_year - 1948) * 0.08, 0.0, 0.85):
			var ap := c + Vector3(rng.randf_range(-w * 0.35, w * 0.35), 0, rng.randf_range(-dd * 0.3, dd * 0.3))
			P.cyl(roofs, 0.03, 2.2, ap + Vector3(0, 1.1, 0), iron)
			for k in 3:
				P.box(roofs, Vector3(1.2 - k * 0.25, 0.03, 0.03), ap + Vector3(0, 1.6 + k * 0.28, 0), iron)
		else:
			rng.randf()
		# un fil à linge avec des draps et des chemises
		if rng.randf() < 0.3 and w > 5.0:
			var lz := c.z + rng.randf_range(-dd * 0.2, dd * 0.2)
			var lx0 := c.x - w * 0.35
			var lx1 := c.x + w * 0.35
			for px in [lx0, lx1]:
				P.cyl(laundry, 0.03, 1.5, Vector3(px, c.y + 0.75, lz), iron)
			P.box(laundry, Vector3(lx1 - lx0, 0.015, 0.015), Vector3(c.x, c.y + 1.45, lz), P.mat(Color(0.8, 0.8, 0.75), 0.9))
			var cols := [Color(0.95, 0.95, 0.92), Color(0.6, 0.7, 0.85), Color(0.85, 0.75, 0.6), Color(0.75, 0.3, 0.25)]
			var n := int((lx1 - lx0) / 0.7)
			for k2 in n:
				if rng.randf() < 0.7:
					var cl := P.box(laundry, Vector3(0.45, rng.randf_range(0.4, 0.8), 0.02), Vector3(lx0 + 0.35 + k2 * 0.7, c.y + 1.2, lz), P.mat(cols[k2 % 4], 0.9))
					cl.position.y = c.y + 1.45 - cl.scale.y * 0.3 - 0.25
		# des pigeons alignés sur la corniche, côté rue
		if rng.randf() < 0.35:
			for k3 in rng.randi_range(2, 5):
				var b := Node3D.new()
				b.position = Vector3(c.x + rng.randf_range(-w * 0.4, w * 0.4), c.y + 0.05, fz - 0.15)
				b.rotation.y = rng.randf_range(-0.6, 0.6)
				pigeons.add_child(b)
				P.box(b, Vector3(0.1, 0.1, 0.2), Vector3(0, 0.08, 0), grey)
				P.sphere(b, 0.045, Vector3(0, 0.16, 0.09), P.mat(Color(0.3, 0.45, 0.42), 0.6))


# ------------------------------------------------------------------ silhouettes derrière les fenêtres

func _build_silhouettes() -> void:
	sil.clear()
	var g := Node3D.new()
	node.add_child(g)
	for e in main.window_people:
		var s := Node3D.new()
		s.position = e["pos"]
		g.add_child(s)
		P.sphere(s, 0.13, Vector3(0, 0.12, 0), sil_mat)
		var sh := P.box(s, Vector3(0.44, 0.34, 0.01), Vector3(0, -0.2, 0), sil_mat)
		sh.scale = Vector3.ONE
		sil.append({"node": s, "base": Vector3(e["pos"]), "ph": randf() * TAU, "mat": e["mat"]})


func _animate(delta: float) -> void:
	var tm := Time.get_ticks_msec() * 0.001
	var spd: float = maxf(0.2, float(main.speed_mult))
	for e in sil:
		var s: Node3D = e["node"]
		if not is_instance_valid(s):
			continue
		var m: StandardMaterial3D = e["mat"]
		var lit := m != null and m.emission_energy_multiplier > 0.5
		var ph: float = e["ph"]
		# la silhouette traverse la pièce, puis disparaît un moment
		var cyc := sin(tm * 0.12 * spd + ph)
		s.visible = lit and cyc > -0.2
		var base: Vector3 = e["base"]
		s.position.x = base.x + sin(tm * 0.35 * spd + ph * 2.0) * 0.22
	# guirlandes qui clignotent
	_blink += delta
	if _blink > 0.5:
		_blink = 0.0
		var t := bulbs_a.emission_energy_multiplier
		bulbs_a.emission_energy_multiplier = bulbs_b.emission_energy_multiplier
		bulbs_b.emission_energy_multiplier = t


# ------------------------------------------------------------------ feuilles mortes

func _build_leaves() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(0.18, 0.12)
	q.orientation = PlaneMesh.FACE_Y
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	mm.mesh = q
	var zones := [[-108.0, -51.0, 12.5, 35.5, 700], [-110.0, -50.0, 35.8, 45.0, 260], [-110.0, -45.0, 9.2, 12.0, 160], [-50.0, 58.0, 9.2, 12.0, 220], [-58.0, 58.0, -1.0, 1.8, 160], [-58.0, 58.0, D.BACK_Z - 5.0, D.BACK_Z + 5.0, 220]]
	var total := 0
	for z in zones:
		total += int(z[4])
	mm.instance_count = total
	var cols := [Color(0.85, 0.45, 0.12), Color(0.7, 0.3, 0.1), Color(0.9, 0.65, 0.2), Color(0.55, 0.3, 0.12), Color(0.75, 0.2, 0.08)]
	var i := 0
	for z in zones:
		for k in int(z[4]):
			var t := Transform3D(Basis(Vector3.UP, randf() * TAU), Vector3(randf_range(z[0], z[1]), 0.0, randf_range(z[2], z[3])))
			# un peu au-dessus du sol (trottoir ou pelouse)
			var on_walk: bool = absf(t.origin.z - 10.6) < 1.6 or absf(t.origin.z - 0.4) < 1.6 or absf(t.origin.z - (D.BACK_Z + 4.0)) < 1.1 or absf(t.origin.z - (D.BACK_Z - 4.0)) < 1.1
			t.origin.y = 0.16 if on_walk else 0.14
			if t.origin.z > 12.4 and t.origin.z < 35.6:
				t.origin.y = 0.14
			mm.set_instance_transform(i, t)
			mm.set_instance_color(i, cols[randi() % cols.size()])
			i += 1
	leaves = MultiMeshInstance3D.new()
	leaves.multimesh = mm
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leaves.visible = false
	node.add_child(leaves)


# ------------------------------------------------------------------ neige qui tient sur la chaussée

func _build_slush() -> void:
	slush = Node3D.new()
	node.add_child(slush)
	var sm := P.mat(Color(0.82, 0.83, 0.86, 0.8), 0.8)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var track := P.mat(Color(0.22, 0.22, 0.24, 0.85), 0.5)
	track.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var x0: float = -112.0
	var x1: float = 60.0
	# la chaussée de State Street, blanchie, et les traces noires des pneus dans chaque voie
	P.box(slush, Vector3(x1 - x0, 0.01, 6.8), Vector3((x0 + x1) / 2.0, 0.012, 5.6), sm)
	for lz in [5.4, 7.0]:
		for off in [-0.7, 0.7]:
			P.box(slush, Vector3(x1 - x0, 0.012, 0.32), Vector3((x0 + x1) / 2.0, 0.02, lz + off), track)
	# la ruelle
	P.box(slush, Vector3(116.0, 0.01, 5.6), Vector3(0, 0.012, D.BACK_Z), sm)
	for lz2 in [D.BACK_Z - 1.5, D.BACK_Z + 1.5]:
		P.box(slush, Vector3(116.0, 0.012, 0.3), Vector3(0, 0.02, lz2), track)
	# congères le long des bordures, poussées par les chasse-neige
	var bank := P.mat(Color(0.93, 0.94, 0.97), 0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1931
	for k in 60:
		var bx := rng.randf_range(x0 + 2.0, x1 - 2.0)
		if absf(bx - D.CROSS_X) < 4.0:
			continue
		var bz := 2.35 if k % 2 == 0 else 8.85
		var b := P.sphere(slush, rng.randf_range(0.35, 0.6), Vector3(bx, 0.0, bz), bank, true)
		b.scale = Vector3(rng.randf_range(1.6, 3.2), 0.6, 0.8)
	slush.visible = false


# ------------------------------------------------------------------ décorations de saison sur State Street

func _build_deco(key: String) -> void:
	if deco != null and is_instance_valid(deco):
		deco.queue_free()
	deco = null
	if key == "":
		return
	deco = Node3D.new()
	node.add_child(deco)
	var wire := P.mat(Color(0.1, 0.1, 0.1), 0.6)
	var flag_cols: Array = []
	if key == "juillet":
		flag_cols = [Color(0.8, 0.1, 0.12), Color(0.95, 0.95, 0.95), Color(0.12, 0.2, 0.6)]
	elif key == "stpatrick":
		flag_cols = [Color(0.1, 0.6, 0.2), Color(0.95, 0.95, 0.9), Color(0.95, 0.55, 0.15)]
	# des guirlandes (ou des fanions) tendues au-dessus de State Street, d'un réverbère à l'autre
	var lx := -102
	while lx <= 42:
		var a := Vector3(lx, 4.3, 1.7)
		var b := Vector3(lx + 3, 4.3, 9.3)
		var n := 16
		for i in n + 1:
			var t := float(i) / n
			var p := a.lerp(b, t)
			p.y -= sin(t * PI) * 0.9
			if i < n:
				var q := a.lerp(b, float(i + 1) / n)
				q.y -= sin(float(i + 1) / n * PI) * 0.9
				var seg := P.box(deco, Vector3(0.02, 0.02, p.distance_to(q)), (p + q) / 2.0, wire)
				seg.look_at_from_position((p + q) / 2.0, q, Vector3.UP)
			if key == "noel":
				P.sphere(deco, 0.08, p, bulbs_a if i % 2 == 0 else bulbs_b)
			elif i % 1 == 0 and i < n:
				var fl := P.box(deco, Vector3(0.02, 0.36, 0.3), p + Vector3(0, -0.2, 0.0), P.mat(flag_cols[i % flag_cols.size()], 0.8))
				fl.rotation.x = PI / 4.0
		if key == "noel":
			# une couronne de houx sur chaque réverbère
			for cp in [Vector3(lx, 3.2, 1.75), Vector3(lx + 3, 3.2, 9.25)]:
				var wr := P.cyl(deco, 0.32, 0.12, cp, P.mat(Color(0.1, 0.35, 0.15), 0.8))
				wr.rotation.x = PI / 2.0
				P.sphere(deco, 0.09, cp + Vector3(0, -0.28, 0.06), P.mat(Color(0.8, 0.1, 0.1), 0.5))
		lx += 12
	if key == "noel":
		# un grand sapin illuminé au coin de Maxwell Street (côté ouest)
		var tp := Vector3(-25.0, 0.15, 11.0)
		for j in 5:
			P.cyl(deco, 1.3 - j * 0.24, 1.0, tp + Vector3(0, 0.6 + j * 0.75, 0), P.mat(Color(0.08, 0.32, 0.14), 0.8), 0.05)
		for k in 18:
			var a2 := k * 2.4
			var hh := 0.6 + (k % 6) * 0.6
			var rr := 1.2 - hh * 0.25
			P.sphere(deco, 0.08, tp + Vector3(cos(a2) * rr, hh, sin(a2) * rr), bulbs_a if k % 2 == 0 else bulbs_b)
		P.sphere(deco, 0.18, tp + Vector3(0, 4.6, 0), P.emissive(Color(1.0, 0.9, 0.4), 3.0))


# ------------------------------------------------------------------ affiches de l'époque

const ADS := [
	[1930, 1933, "VOTEZ\nCERMAK", Color(0.15, 0.2, 0.45)],
	[1930, 1934, "EXPOSITION\nCENTURY OF PROGRESS", Color(0.15, 0.35, 0.6)],
	[1930, 1940, "SODA KOLA\n5 ¢", Color(0.75, 0.15, 0.1)],
	[1933, 1941, "LE NEW DEAL\nVOUS EMPLOIE", Color(0.25, 0.35, 0.25)],
	[1934, 1945, "BOXE\nSAMEDI 20 H", Color(0.7, 0.6, 0.2)],
	[1942, 1945, "BUY\nWAR BONDS", Color(0.7, 0.12, 0.12)],
	[1942, 1945, "UNCLE SAM\nWANTS YOU", Color(0.15, 0.2, 0.5)],
	[1946, 1965, "NOUVELLE\nHUDSON", Color(0.1, 0.15, 0.3)],
	[1948, 1965, "TÉLÉVISEURS\nMOTOROLA", Color(0.2, 0.2, 0.25)],
	[1952, 1956, "I LIKE\nIKE", Color(0.75, 0.15, 0.15)],
	[1955, 1965, "ROCK'N'ROLL\nCE SOIR", Color(0.85, 0.45, 0.1)],
	[1960, 1965, "KENNEDY\nPRÉSIDENT", Color(0.15, 0.25, 0.55)],
	[1930, 1965, "CUBS\nWRIGLEY FIELD", Color(0.1, 0.3, 0.6)],
]


func _build_posters() -> void:
	if posters != null and is_instance_valid(posters):
		posters.queue_free()
	posters = Node3D.new()
	node.add_child(posters)
	var pool: Array = []
	for a in ADS:
		if _year >= int(a[0]) and _year <= int(a[1]):
			pool.append(a)
	if pool.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = _year
	var wood := P.mat(Color(0.3, 0.22, 0.14), 0.8)
	var shabby := _year < 1953                     # avant 1953, la ruelle est décrépie ; ensuite le quartier se refait une beauté
	# panneaux d'affichage le long de la ruelle (côté caméra) et de Maxwell Street
	var spots := [Vector3(-46.0, 0.15, D.BACK_Z - 4.85), Vector3(-25.5, 0.15, D.BACK_Z - 4.85), Vector3(-11.0, 0.15, D.BACK_Z - 4.85), Vector3(11.2, 0.15, D.BACK_Z - 4.85)]   # pas devant le palais de justice (x 19 à 41)
	for sp in spots:
		P.box(posters, Vector3(3.4, 2.0, 0.08), sp + Vector3(0, 1.6, 0), wood)
		for k in 3:
			var ad: Array = pool[rng.randi() % pool.size()]
			var pp: Vector3 = sp + Vector3(-1.1 + k * 1.1, 1.6, 0.06)
			var pb := P.box(posters, Vector3(1.0, 1.4, 0.02), pp, P.mat((ad[3] as Color).darkened(0.25 if shabby else 0.0), 0.95))
			if shabby:
				pb.rotation.z = rng.randf_range(-0.06, 0.06)
				if rng.randf() < 0.4:
					# un coin arraché
					var tear := P.box(posters, Vector3(0.35, 0.35, 0.025), pp + Vector3(0.35, -0.5, 0.01), wood)
					tear.rotation.z = 0.785
			var l := Label3D.new()
			l.text = String(ad[2])
			l.font_size = 34
			l.pixel_size = 0.004
			l.modulate = Color(0.95, 0.92, 0.82) if not shabby else Color(0.85, 0.82, 0.72)
			l.outline_size = 4
			l.position = pp + Vector3(0, 0, 0.02)
			posters.add_child(l)
		if shabby and rng.randf() < 0.6:
			# un tag à la craie sur la planche
			var tg := Label3D.new()
			tg.text = ["J.D. ❤ ROSIE", "CUBS!", "O'LEARY GANG", "VIVE JOE"][rng.randi() % 4]
			tg.font_size = 30
			tg.pixel_size = 0.004
			tg.modulate = Color(0.95, 0.95, 0.9, 0.8)
			tg.position = sp + Vector3(0.6, 0.75, 0.06)
			tg.rotation.z = rng.randf_range(-0.15, 0.15)
			posters.add_child(tg)
