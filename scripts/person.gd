extends Node3D
## Un personnage : passant, client, barman, serveuse, pianiste, distillateur ou policier.
## Il suit une liste de points (path). Quand il arrive au bout, il prévient le script principal.

const GUNS := preload("res://scripts/guns.gd")
var main                  # script principal (main.gd)
var kind := "passant"     # passant, barman, serveuse, pianiste, ouvrier, flic, hotesse, garde
var ctype := "ouvrier"    # type de client : ouvrier, gangster, chic
var speed := 1.3          # mètres par seconde (à vitesse x1)
var climb := false        # suit aussi la hauteur des points (escalier de l'étage)
var path: Array[Vector3] = []
var state := "walk"       # walk, to_seat, wait_order, drinking, leaving, idle, work, deliver, return
var seat = ""             # clé de la place occupée (vide = aucune)
var timer := 0.0          # en minutes de jeu
var patience := 0.0       # en minutes de jeu
var waited := 0.0
var checked_door := false
var exit_point := Vector3.ZERO
var drinks := 0
var pref := "gin"         # alcool préféré du client
var target = null         # pour une serveuse : le client à servir
var home := Vector3.ZERO  # poste de travail
var look := {}            # apparence imposée (le boss) : peau, cheveux, moustache, cravate, cigare, cicatrice, lunettes, oeillet, manteau

var _phase := 0.0
var _leg_l: Node3D
var _leg_r: Node3D
var _body: Node3D
var _arm: Node3D
var _arm2: Node3D
var _fore: Node3D            # avant-bras droit (pour tenir une arme)
var _fore2: Node3D
var _gun: Node3D
var gun_id := ""
var pose := ""             # "" ou "mains" (mains en l'air : arrestation)
var _sitting := false


func setup(m, k: String, coat: Color, hat_color: Color, hat_style := "fedora") -> void:
	main = m
	kind = k
	add_to_group("persons")
	speed = randf_range(1.1, 1.6)
	_build(coat, hat_color, hat_style)


# ------------------------------------------------------------------ fabrication du personnage
# matériaux et maillages partagés entre tous les personnages (beaucoup plus léger pour la carte graphique)
static var _mat_cache := {}
static var _mesh_cache := {}


func _mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _mat_cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.85
		_mat_cache[key] = m
	return _mat_cache[key]


func _shape(kind_s: String, a: float, b := 0.0, c := 0.0) -> Mesh:
	var key := "%s_%.3f_%.3f_%.3f" % [kind_s, a, b, c]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var m: Mesh
	match kind_s:
		"box":
			var bm := BoxMesh.new()
			bm.size = Vector3(a, b, c)
			m = bm
		"cyl":
			var cm := CylinderMesh.new()
			cm.top_radius = a
			cm.bottom_radius = b
			cm.height = c
			cm.radial_segments = 12
			cm.rings = 1
			m = cm
		"cap":
			var pm := CapsuleMesh.new()
			pm.radius = a
			pm.height = b
			pm.radial_segments = 10
			pm.rings = 3
			m = pm
		_:
			var sm := SphereMesh.new()
			sm.radius = a
			sm.height = a * 2.0
			sm.radial_segments = 12
			sm.rings = 6
			m = sm
	_mesh_cache[key] = m
	return m


func _part(mesh: Mesh, pos: Vector3, c: Color, parent: Node3D, scl := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scl
	mi.rotation = rot
	mi.material_override = _mat(c)
	parent.add_child(mi)
	return mi


func _mp_marks() -> void:
	# police militaire : brassard noir « MP », ceinturon et baudrier blancs, matraque
	var white := Color(0.95, 0.95, 0.92)
	_part(_shape("box", 0.25, 0.04, 0.24), Vector3(0, 0.82, 0), white, _body)
	_part(_shape("box", 0.04, 0.42, 0.012), Vector3(0.0, 1.0, 0.115), white, _body, Vector3.ONE, Vector3(0, 0, 0.5))
	if _arm2 != null:
		_part(_shape("cyl", 0.05, 0.05, 0.07), Vector3(0, -0.1, 0), Color(0.08, 0.08, 0.08), _arm2)
		var al := Label3D.new()
		al.text = "MP"
		al.font_size = 30
		al.pixel_size = 0.002
		al.outline_size = 0
		al.modulate = Color(0.95, 0.95, 0.92)
		al.position = Vector3(0.055, -0.1, 0)
		al.rotation.y = PI / 2.0
		_arm2.add_child(al)
	_part(_shape("cyl", 0.018, 0.018, 0.4), Vector3(0.14, 0.7, 0.04), Color(0.2, 0.13, 0.07), _body)


func _police_marks() -> void:
	# on doit reconnaître un policier au premier coup d'œil : étoile dorée, brassard blanc et « POLICE » dans le dos
	var gold := Color(0.95, 0.78, 0.25)
	for r in [0.0, PI / 4.0]:
		_part(_shape("box", 0.05, 0.05, 0.012), Vector3(-0.075, 1.03, 0.112), gold, _body, Vector3.ONE, Vector3(0, 0, r))
	_part(_shape("sph", 0.012), Vector3(-0.075, 1.03, 0.12), gold.lightened(0.3), _body)
	if _arm2 != null:
		_part(_shape("cyl", 0.05, 0.05, 0.06), Vector3(0, -0.1, 0), Color(0.95, 0.95, 0.92), _arm2)
	var l := Label3D.new()
	l.text = "POLICE"
	l.font_size = 40
	l.pixel_size = 0.0028
	l.outline_size = 6
	l.modulate = Color(1.0, 0.95, 0.75)
	l.position = Vector3(0, 0.98, -0.112)
	l.rotation.y = PI
	l.double_sided = false
	_body.add_child(l)


func _build(coat: Color, hat_color: Color, hat_style: String) -> void:
	_body = Node3D.new()
	add_child(_body)
	var skins := [Color(0.88, 0.71, 0.56), Color(0.8, 0.6, 0.45), Color(0.62, 0.44, 0.3), Color(0.92, 0.76, 0.62)]
	var skin: Color = skins[int(look["peau"]) % skins.size()] if look.has("peau") else skins[randi() % skins.size()]
	var hair_cols := [Color(0.12, 0.08, 0.05), Color(0.3, 0.18, 0.08), Color(0.55, 0.38, 0.18), Color(0.08, 0.07, 0.07), Color(0.6, 0.6, 0.58)]
	var hair: Color = hair_cols[int(look["cheveux"]) % hair_cols.size()] if look.has("cheveux") else hair_cols[randi() % hair_cols.size()]
	var dress := kind == "serveuse" or kind == "hotesse"
	var trousers := coat.darkened(0.35) if kind in ["passant", "flic", "garde", "gangster"] else Color(0.1, 0.09, 0.08)
	if kind == "barman":
		trousers = Color(0.08, 0.08, 0.09)
	var suit := kind in ["passant", "client", "garde", "gangster", "pianiste"]
	var long_coat := hat_style == "fedora" and suit and randf() < 0.6
	if look.has("manteau"):
		long_coat = bool(look["manteau"]) and not dress
	# ---- jambes : cuisse, mollet et chaussure, articulées à la hanche
	for i in 2:
		var pivot := Node3D.new()
		pivot.position = Vector3(-0.075 if i == 0 else 0.075, 0.52, 0)
		_body.add_child(pivot)
		if dress:
			_part(_shape("cap", 0.04, 0.5), Vector3(0, -0.25, 0), skin.darkened(0.1), pivot)
			_part(_shape("box", 0.075, 0.07, 0.16), Vector3(0, -0.49, 0.03), Color(0.25, 0.04, 0.05), pivot)
		else:
			_part(_shape("cap", 0.062, 0.32), Vector3(0, -0.13, 0), trousers, pivot)
			_part(_shape("cap", 0.052, 0.3), Vector3(0, -0.35, 0), trousers, pivot)
			_part(_shape("box", 0.095, 0.065, 0.2), Vector3(0, -0.5, 0.035), Color(0.05, 0.04, 0.03), pivot)
		if i == 0:
			_leg_l = pivot
		else:
			_leg_r = pivot
	# ---- bassin et buste (section ovale, épaules larges et taille plus fine)
	if dress:
		_part(_shape("cyl", 0.12, 0.27, 0.52), Vector3(0, 0.46, 0), coat, _body, Vector3(1, 1, 0.8))
		_part(_shape("cyl", 0.15, 0.11, 0.4), Vector3(0, 0.9, 0), coat, _body, Vector3(1, 1, 0.68))
		_part(_shape("cyl", 0.115, 0.115, 0.05), Vector3(0, 0.71, 0), coat.darkened(0.4), _body, Vector3(1, 1, 0.72))
		_part(_shape("cap", 0.055, 0.34), Vector3(0, 1.07, 0), coat, _body, Vector3(1, 1, 0.75), Vector3(0, 0, PI / 2.0))
		if kind == "serveuse":
			_part(_shape("box", 0.26, 0.38, 0.02), Vector3(0, 0.6, 0.2), Color(0.96, 0.96, 0.93), _body)
			_part(_shape("box", 0.3, 0.03, 0.18), Vector3(0, 0.72, 0.1), Color(0.96, 0.96, 0.93), _body)
	else:
		_part(_shape("box", 0.27, 0.14, 0.17), Vector3(0, 0.56, 0), trousers, _body)
		_part(_shape("cyl", 0.17, 0.135, 0.5), Vector3(0, 0.86, 0), coat, _body, Vector3(1, 1, 0.64))
		_part(_shape("cap", 0.068, 0.46), Vector3(0, 1.07, 0), coat, _body, Vector3(1, 1, 0.8), Vector3(0, 0, PI / 2.0))
		if long_coat:
			_part(_shape("cyl", 0.173, 0.202, 0.47), Vector3(0, 0.40, 0), coat, _body, Vector3(1, 1, 0.72))
			_part(_shape("box", 0.024, 0.41, 0.018), Vector3(0.032, 0.43, 0.14), coat.darkened(0.26), _body)
		if suit:
			_part(_shape("box", 0.079, 0.026, 0.016), Vector3(-0.108, 0.962, 0.105), coat.lightened(0.24), _body)
		if kind == "barman":
			_part(_shape("cyl", 0.172, 0.137, 0.34), Vector3(0, 0.82, 0), Color(0.15, 0.1, 0.08), _body, Vector3(1, 1, 0.65))
		# chemise, cravate et revers de veste
		_part(_shape("box", 0.085, 0.17, 0.02), Vector3(0, 1.0, 0.1), Color(0.92, 0.9, 0.84), _body)
		var tie_col := Color(0.45, 0.05, 0.06) if randf() < 0.5 else Color(0.12, 0.12, 0.3)
		if look.has("cravate"):
			tie_col = look["cravate"]
		if kind == "barman":
			_part(_shape("box", 0.09, 0.035, 0.02), Vector3(0, 1.08, 0.112), Color(0.05, 0.05, 0.05), _body)
		else:
			_part(_shape("box", 0.035, 0.17, 0.02), Vector3(0, 0.99, 0.113), tie_col, _body)
		for side in [-1.0, 1.0]:
			_part(_shape("box", 0.050, 0.23, 0.022), Vector3(0.063 * side, 0.985, 0.113), coat.lightened(0.11), _body, Vector3.ONE, Vector3(0, 0, -0.32 * side))
		_part(_shape("sph", 0.012), Vector3(0, 0.84, 0.105), Color(0.1, 0.1, 0.1), _body)
		_part(_shape("sph", 0.012), Vector3(0, 0.76, 0.1), Color(0.1, 0.1, 0.1), _body)
	# ---- bras : épaule, bras, avant-bras légèrement plié, main
	var workwear := kind in ["distillateur", "ouvrier"]
	var sleeve := coat if kind != "barman" else Color(0.94, 0.93, 0.9)
	for j in 2:
		var sh := Node3D.new()
		sh.position = Vector3(0.215 if j == 0 else -0.215, 1.08, 0)
		_body.add_child(sh)
		_part(_shape("cap", 0.05, 0.3), Vector3(0, -0.13, 0), sleeve, sh)
		var elbow := Node3D.new()
		elbow.position = Vector3(0, -0.27, 0)
		elbow.rotation.x = -0.18
		sh.add_child(elbow)
		if kind == "barman" or workwear:
			_part(_shape("cap", 0.047, 0.13), Vector3(0, -0.057, 0), sleeve, elbow)
			_part(_shape("cap", 0.038, 0.15), Vector3(0, -0.175, 0), skin, elbow)
		else:
			_part(_shape("cap", 0.043, 0.27), Vector3(0, -0.12, 0), sleeve, elbow)
		_part(_shape("sph", 0.042), Vector3(0, -0.27, 0.01), skin, elbow, Vector3(0.85, 1.1, 0.9))
		if j == 0:
			_arm = sh
			_fore = elbow
		else:
			_arm2 = sh
			_fore2 = elbow
	if kind == "flic":
		_police_marks()
	elif kind == "mp":
		_mp_marks()
	if workwear:
		var apron := Color(0.47, 0.34, 0.22) if kind == "distillateur" else Color(0.20, 0.31, 0.34)
		_part(_shape("box", 0.24, 0.37, 0.036), Vector3(0, 0.81, 0.117), apron, _body)
		_part(_shape("box", 0.27, 0.16, 0.035), Vector3(0, 0.58, 0.119), apron.darkened(0.16), _body)
		_part(_shape("box", 0.105, 0.084, 0.025), Vector3(-0.04, 0.80, 0.14), apron.lightened(0.13), _body)
		for side in [-1.0, 1.0]:
			_part(_shape("box", 0.034, 0.22, 0.026), Vector3(side * 0.086, 1.055, 0.108), apron.darkened(0.21), _body)
			_part(_shape("sph", 0.019), Vector3(side * 0.086, 0.957, 0.143), Color(0.72, 0.55, 0.27), _body)
	# ---- cou et tête : visage ovale, nez, yeux, oreilles
	_part(_shape("cyl", 0.045, 0.05, 0.09), Vector3(0, 1.16, 0), skin, _body)
	_part(_shape("sph", 0.105), Vector3(0, 1.3, 0), skin, _body, Vector3(0.9, 1.12, 0.98))
	_part(_shape("box", 0.024, 0.045, 0.035), Vector3(0, 1.29, 0.1), skin.darkened(0.08), _body)
	for ex in [-0.035, 0.035]:
		_part(_shape("sph", 0.012), Vector3(ex, 1.325, 0.092), Color(0.08, 0.06, 0.05), _body)
		_part(_shape("sph", 0.024), Vector3(ex * 2.85, 1.3, 0.0), skin.darkened(0.05), _body, Vector3(0.5, 1.0, 0.8))
	var mst := randf() < 0.3
	if look.has("moustache"):
		mst = bool(look["moustache"])
	if not dress and mst:
		_part(_shape("box", 0.07, 0.015, 0.012), Vector3(0, 1.255, 0.098), hair, _body)        # moustache
	if bool(look.get("cigare", false)):
		_part(_shape("cyl", 0.008, 0.008, 0.11), Vector3(0.03, 1.24, 0.15), Color(0.35, 0.2, 0.1), _body, Vector3.ONE, Vector3(PI / 2.0, 0.3, 0))
		_part(_shape("sph", 0.009), Vector3(0.045, 1.24, 0.205), Color(1.0, 0.45, 0.1), _body)
	if bool(look.get("cicatrice", false)):
		_part(_shape("box", 0.008, 0.06, 0.006), Vector3(0.055, 1.29, 0.085), skin.darkened(0.35), _body, Vector3.ONE, Vector3(0, 0, 0.4))
	if bool(look.get("lunettes", false)):
		for gx in [-0.035, 0.035]:
			_part(_shape("box", 0.04, 0.025, 0.01), Vector3(gx, 1.325, 0.1), Color(0.03, 0.03, 0.03), _body)
		_part(_shape("box", 0.03, 0.006, 0.01), Vector3(0, 1.33, 0.1), Color(0.03, 0.03, 0.03), _body)
	if bool(look.get("oeillet", false)) and not dress:
		_part(_shape("sph", 0.022), Vector3(-0.09, 1.04, 0.115), Color(0.85, 0.08, 0.1), _body)
	# ---- coiffure et chapeau
	match hat_style:
		"fedora":
			_part(_shape("sph", 0.108), Vector3(0, 1.33, -0.01), hair, _body, Vector3(0.95, 0.7, 1.0))
			_part(_shape("cyl", 0.2, 0.2, 0.02), Vector3(0, 1.4, 0), hat_color, _body, Vector3(1, 1, 0.92))
			_part(_shape("cyl", 0.095, 0.115, 0.13), Vector3(0, 1.47, 0), hat_color, _body, Vector3(1, 1, 0.88))
			_part(_shape("cyl", 0.117, 0.117, 0.03), Vector3(0, 1.425, 0), Color(0.08, 0.06, 0.05) if hat_color.v > 0.3 else Color(0.35, 0.1, 0.08), _body, Vector3(1, 1, 0.88))
		"cap":
			_part(_shape("sph", 0.108), Vector3(0, 1.33, -0.01), hair, _body, Vector3(0.95, 0.7, 1.0))
			_part(_shape("cyl", 0.135, 0.125, 0.07), Vector3(0, 1.425, -0.01), hat_color, _body)
			_part(_shape("box", 0.15, 0.02, 0.12), Vector3(0, 1.4, 0.14), hat_color.darkened(0.3), _body)
		"casque_mp":
			# casque de la police militaire, peint en blanc, « MP » sur le devant
			_part(_shape("sph", 0.108), Vector3(0, 1.33, -0.01), hair, _body, Vector3(0.95, 0.7, 1.0))
			_part(_shape("sph", 0.14), Vector3(0, 1.4, 0), Color(0.95, 0.95, 0.92), _body, Vector3(1.0, 0.72, 1.08))
			_part(_shape("cyl", 0.15, 0.15, 0.015), Vector3(0, 1.36, 0), Color(0.92, 0.92, 0.88), _body)
			var hm := Label3D.new()
			hm.text = "MP"
			hm.font_size = 40
			hm.pixel_size = 0.0025
			hm.outline_size = 0
			hm.modulate = Color(0.08, 0.08, 0.08)
			hm.position = Vector3(0, 1.43, 0.15)
			_body.add_child(hm)
		"calot":
			# calot de l'armée, posé de travers
			_part(_shape("sph", 0.108), Vector3(0, 1.33, -0.01), hair, _body, Vector3(0.95, 0.7, 1.0))
			_part(_shape("box", 0.11, 0.05, 0.26), Vector3(0.02, 1.43, 0), hat_color, _body, Vector3.ONE, Vector3(0, 0, 0.12))
		"marin":
			# bonnet blanc de la Navy
			_part(_shape("sph", 0.108), Vector3(0, 1.33, -0.01), hair, _body, Vector3(0.95, 0.7, 1.0))
			_part(_shape("cyl", 0.12, 0.1, 0.07), Vector3(0, 1.43, 0), hat_color, _body)
			_part(_shape("cyl", 0.135, 0.135, 0.025), Vector3(0, 1.465, 0), hat_color, _body)
		"bun":
			var hc := hair if randf() < 0.7 else Color(0.85, 0.7, 0.35)
			_part(_shape("sph", 0.115), Vector3(0, 1.345, -0.015), hc, _body, Vector3(1.0, 0.85, 1.0))
			_part(_shape("sph", 0.065), Vector3(0, 1.38, -0.13), hc, _body)
		_:
			_part(_shape("sph", 0.11), Vector3(0, 1.345, -0.012), hair, _body, Vector3(0.96, 0.72, 1.0))


func set_weapon(id: String) -> void:
	# l'arme portée, visible en main (avant-bras relevé, canon vers l'avant)
	if id == gun_id and (id == "" or (_gun != null and is_instance_valid(_gun))):
		return
	gun_id = id
	if _gun != null and is_instance_valid(_gun):
		_gun.queue_free()
	_gun = null
	if _fore == null:
		return
	if id == "":
		_fore.rotation.x = -0.18
		if _fore2 != null:
			_fore2.rotation.x = -0.18
		return
	_gun = GUNS.build(_fore, id)
	_gun.position = Vector3(0, -0.27, 0.03)
	_gun.rotation.x = PI / 2.0
	if GUNS.is_long(id):
		# arme longue tenue à deux mains, en travers de la poitrine
		_fore.rotation.x = -1.25
		_fore.rotation.z = 0.35
		if _fore2 != null:
			_fore2.rotation.x = -1.35
			_fore2.rotation.z = -0.55
	else:
		# arme de poing tenue le long du corps, canon vers le sol en avant
		_fore.rotation.x = -0.9


func sit(on: bool) -> void:
	_sitting = on
	if on:
		_leg_l.rotation.x = -1.4
		_leg_r.rotation.x = -1.4
		_body.position.y = -0.05
	else:
		_body.position.y = 0.0


func go(points: Array) -> void:
	path.clear()
	for p in points:
		path.append(p)


func _process(delta: float) -> void:
	if main == null:
		return
	var spd: float = main.speed_mult
	if spd <= 0.0:
		return
	var gdt: float = delta * main.min_per_sec * spd
	if path.size() > 0:
		_walk(delta * spd)
	elif not _sitting:
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, 0.2)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, 0.2)
	if pose == "mains":
		_arm.rotation.x = lerpf(_arm.rotation.x, -2.85, 0.2)
		_arm2.rotation.x = lerpf(_arm2.rotation.x, -2.85, 0.2)
		if _fore != null:
			_fore.rotation.x = lerpf(_fore.rotation.x, -0.25, 0.2)
		if _fore2 != null:
			_fore2.rotation.x = lerpf(_fore2.rotation.x, -0.25, 0.2)
	elif kind == "pianiste" and main.pianist_playing():
		_arm.rotation.x = -1.2 + sin(Time.get_ticks_msec() * 0.02) * 0.25
	elif kind == "serveuse" and state == "deliver":
		_arm.rotation.x = -1.3
	else:
		_arm.rotation.x = lerpf(_arm.rotation.x, 0.0, 0.2)
		if state == "scene" and path.is_empty():
			_arm2.rotation.x = lerpf(_arm2.rotation.x, 0.0, 0.2)
	match state:
		"wait_order":
			waited += gdt
			if waited > patience:
				main.on_client_gave_up(self)
		"drinking":
			timer -= gdt
			if timer <= 0.0:
				main.on_client_finished_drink(self)


func _walk(dt: float) -> void:
	var target_pos: Vector3 = path[0]
	var to := target_pos - position
	to.y = 0.0
	var dist := to.length()
	var step := speed * dt
	if climb:
		if dist <= step or dist < 0.001:
			position.y = target_pos.y
		else:
			position.y += (target_pos.y - position.y) * step / dist
	if dist <= step:
		position = Vector3(target_pos.x, position.y, target_pos.z)
		path.remove_at(0)
		if path.is_empty():
			main.on_person_arrived(self)
		return
	var dir := to / dist
	if main.circ != null and main.circ.ped_wait(self, dir):
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, 0.2)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, 0.2)
		return                                       # il attend que le feu passe au rouge pour les voitures de Maxwell
	position += dir * step
	rotation.y = atan2(dir.x, dir.z)
	_phase += dt * speed * 6.0
	_leg_l.rotation.x = sin(_phase) * 0.5
	_leg_r.rotation.x = -sin(_phase) * 0.5
	if pose == "":
		_arm2.rotation.x = sin(_phase) * 0.4
