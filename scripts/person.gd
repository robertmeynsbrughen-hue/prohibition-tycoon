extends Node3D
## Un personnage : passant, client, barman, serveuse, pianiste, distillateur ou policier.
## Il suit une liste de points (path). Quand il arrive au bout, il prévient le script principal.

var main                  # script principal (main.gd)
var kind := "passant"     # passant, barman, serveuse, pianiste, ouvrier, flic, hotesse, garde
var ctype := "ouvrier"    # type de client : ouvrier, gangster, chic
var speed := 1.3          # mètres par seconde (à vitesse x1)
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

var _phase := 0.0
var _leg_l: Node3D
var _leg_r: Node3D
var _body: Node3D
var _arm: Node3D
var _arm2: Node3D
var _sitting := false


func setup(m, k: String, coat: Color, hat_color: Color, hat_style := "fedora") -> void:
	main = m
	kind = k
	speed = randf_range(1.1, 1.6)
	_build(coat, hat_color, hat_style)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


func _mesh(mesh: Mesh, pos: Vector3, c: Color, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _mat(c)
	parent.add_child(mi)
	return mi


func _build(coat: Color, hat_color: Color, hat_style: String) -> void:
	_body = Node3D.new()
	add_child(_body)
	var skin := Color(0.85, 0.68, 0.52)
	var dress := kind == "serveuse" or kind == "hotesse"
	for i in 2:
		var pivot := Node3D.new()
		pivot.position = Vector3(-0.08 if i == 0 else 0.08, 0.5, 0)
		var lm := BoxMesh.new()
		lm.size = Vector3(0.09 if dress else 0.1, 0.5, 0.11)
		_mesh(lm, Vector3(0, -0.25, 0), skin.darkened(0.2) if dress else Color(0.08, 0.07, 0.06), pivot)
		var shoe := BoxMesh.new()
		shoe.size = Vector3(0.11, 0.06, 0.2)
		_mesh(shoe, Vector3(0, -0.48, 0.04), Color(0.05, 0.04, 0.03) if not dress else Color(0.3, 0.05, 0.05), pivot)
		_body.add_child(pivot)
		if i == 0:
			_leg_l = pivot
		else:
			_leg_r = pivot
	var tm := CylinderMesh.new()
	tm.top_radius = 0.16
	tm.bottom_radius = 0.3 if dress else 0.22
	tm.height = 0.7
	tm.radial_segments = 10
	_mesh(tm, Vector3(0, 0.85, 0), coat, _body)
	if kind == "serveuse":
		var apron := BoxMesh.new()
		apron.size = Vector3(0.28, 0.4, 0.04)
		_mesh(apron, Vector3(0, 0.78, 0.22), Color(0.95, 0.95, 0.92), _body)
	# bras (pour tenir un plateau ou jouer du piano)
	_arm = Node3D.new()
	_arm.position = Vector3(0.2, 1.1, 0)
	var am := BoxMesh.new()
	am.size = Vector3(0.08, 0.45, 0.08)
	_mesh(am, Vector3(0, -0.22, 0), coat, _arm)
	_body.add_child(_arm)
	_arm2 = Node3D.new()
	_arm2.position = Vector3(-0.2, 1.1, 0)
	_mesh(am, Vector3(0, -0.22, 0), coat, _arm2)
	_body.add_child(_arm2)
	# mains, et cravate ou col pour les hommes
	var hand := SphereMesh.new()
	hand.radius = 0.045
	hand.height = 0.09
	_mesh(hand, Vector3(0, -0.46, 0), skin, _arm)
	_mesh(hand, Vector3(0, -0.46, 0), skin, _arm2)
	if not dress:
		var shirt := BoxMesh.new()
		shirt.size = Vector3(0.1, 0.22, 0.02)
		_mesh(shirt, Vector3(0, 1.08, 0.175), Color(0.9, 0.88, 0.82), _body)
		var tie := BoxMesh.new()
		tie.size = Vector3(0.04, 0.2, 0.025)
		var tie_col := Color(0.45, 0.05, 0.06) if randf() < 0.5 else Color(0.12, 0.12, 0.3)
		_mesh(tie, Vector3(0, 1.06, 0.19), tie_col, _body)
	var hm := SphereMesh.new()
	hm.radius = 0.12
	hm.height = 0.24
	_mesh(hm, Vector3(0, 1.32, 0), skin, _body)
	match hat_style:
		"fedora":
			var bm := CylinderMesh.new()
			bm.top_radius = 0.2
			bm.bottom_radius = 0.2
			bm.height = 0.025
			bm.radial_segments = 12
			_mesh(bm, Vector3(0, 1.4, 0), hat_color, _body)
			var cm := CylinderMesh.new()
			cm.top_radius = 0.1
			cm.bottom_radius = 0.12
			cm.height = 0.13
			cm.radial_segments = 10
			_mesh(cm, Vector3(0, 1.47, 0), hat_color, _body)
		"cap":
			var cap := CylinderMesh.new()
			cap.top_radius = 0.14
			cap.bottom_radius = 0.13
			cap.height = 0.07
			cap.radial_segments = 10
			_mesh(cap, Vector3(0, 1.43, 0), hat_color, _body)
			var visor := BoxMesh.new()
			visor.size = Vector3(0.14, 0.02, 0.12)
			_mesh(visor, Vector3(0, 1.41, 0.15), hat_color.darkened(0.3), _body)
		"bun":
			var hair := SphereMesh.new()
			hair.radius = 0.13
			hair.height = 0.2
			_mesh(hair, Vector3(0, 1.38, -0.02), Color(0.25, 0.14, 0.08), _body)
			var b2 := SphereMesh.new()
			b2.radius = 0.07
			b2.height = 0.14
			_mesh(b2, Vector3(0, 1.4, -0.14), Color(0.25, 0.14, 0.08), _body)
		_:
			pass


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
	if kind == "pianiste" and main.pianist_playing():
		_arm.rotation.x = -1.2 + sin(Time.get_ticks_msec() * 0.02) * 0.25
	elif kind == "serveuse" and state == "deliver":
		_arm.rotation.x = -1.3
	else:
		_arm.rotation.x = lerpf(_arm.rotation.x, 0.0, 0.2)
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
	if dist <= step:
		position = Vector3(target_pos.x, position.y, target_pos.z)
		path.remove_at(0)
		if path.is_empty():
			main.on_person_arrived(self)
		return
	var dir := to / dist
	position += dir * step
	rotation.y = atan2(dir.x, dir.z)
	_phase += dt * speed * 6.0
	_leg_l.rotation.x = sin(_phase) * 0.5
	_leg_r.rotation.x = -sin(_phase) * 0.5
	_arm2.rotation.x = sin(_phase) * 0.4
