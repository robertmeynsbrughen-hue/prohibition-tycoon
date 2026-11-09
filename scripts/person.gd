extends Node3D
## Un personnage : passant, client du bar, barman ou policier.
## Il suit une liste de points (path). Quand il arrive au bout, il prévient le script principal.

var main                  # script principal (main.gd)
var kind := "passant"     # passant, barman, flic
var speed := 1.3          # mètres par seconde (à vitesse x1)
var path: Array[Vector3] = []
var state := "walk"       # walk, to_seat, wait_order, drinking, leaving, exit, idle
var seat := -1
var timer := 0.0          # en minutes de jeu
var patience := 0.0       # en minutes de jeu
var waited := 0.0
var checked_door := false
var exit_point := Vector3.ZERO
var drinks := 0
var pref := "gin"         # alcool préféré du client

var _phase := 0.0
var _leg_l: Node3D
var _leg_r: Node3D
var _body: Node3D
var _sitting := false


func setup(m: Node, k: String, coat: Color, hat_color: Color, with_hat := true) -> void:
	main = m
	kind = k
	speed = randf_range(1.1, 1.6)
	_build(coat, hat_color, with_hat)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


func _build(coat: Color, hat_color: Color, with_hat: bool) -> void:
	_body = Node3D.new()
	add_child(_body)
	var skin := _mat(Color(0.85, 0.68, 0.52))
	# jambes (pivot à la hanche pour pouvoir les balancer)
	for i in 2:
		var pivot := Node3D.new()
		pivot.position = Vector3(-0.08 if i == 0 else 0.08, 0.5, 0)
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.1, 0.5, 0.12)
		leg.mesh = lm
		leg.position = Vector3(0, -0.25, 0)
		leg.material_override = _mat(Color(0.08, 0.07, 0.06))
		pivot.add_child(leg)
		_body.add_child(pivot)
		if i == 0:
			_leg_l = pivot
		else:
			_leg_r = pivot
	# manteau
	var torso := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.16
	tm.bottom_radius = 0.22
	tm.height = 0.7
	tm.radial_segments = 10
	torso.mesh = tm
	torso.position = Vector3(0, 0.85, 0)
	torso.material_override = _mat(coat)
	_body.add_child(torso)
	# tête
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.12
	hm.height = 0.24
	head.mesh = hm
	head.position = Vector3(0, 1.32, 0)
	head.material_override = skin
	_body.add_child(head)
	# chapeau (fedora ou casquette de flic)
	if with_hat:
		var brim := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.2
		bm.bottom_radius = 0.2
		bm.height = 0.025
		bm.radial_segments = 12
		brim.mesh = bm
		brim.position = Vector3(0, 1.4, 0)
		brim.material_override = _mat(hat_color)
		_body.add_child(brim)
		var crown := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.1
		cm.bottom_radius = 0.12
		cm.height = 0.13
		cm.radial_segments = 10
		crown.mesh = cm
		crown.position = Vector3(0, 1.47, 0)
		crown.material_override = _mat(hat_color)
		_body.add_child(crown)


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
	var gdt: float = delta * main.min_per_sec * spd   # minutes de jeu écoulées
	if path.size() > 0:
		_walk(delta * spd)
	else:
		if not _sitting:
			_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, 0.2)
			_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, 0.2)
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
	var target: Vector3 = path[0]
	var to := target - position
	to.y = 0.0
	var dist := to.length()
	var step := speed * dt
	if dist <= step:
		position = Vector3(target.x, position.y, target.z)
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
