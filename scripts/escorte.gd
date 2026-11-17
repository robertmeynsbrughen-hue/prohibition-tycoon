extends Node
## L'escorte du Parrain : à partir de 1947, quand le dossier fédéral atteint 80, deux berlines noires
## de la famille attendent sur le trottoir devant la villa. Le matin, elles suivent la voiture du Parrain ;
## au parking de Joe's, l'une se range sur la place voisine de la sienne (la place est réservée à partir
## de 1947), l'autre recule dans le passage entre le bar et l'entrepôt. Quatre hommes descendent : deux gardent
## les voitures, deux suivent le Parrain jusqu'au bar. Le soir, tout le monde rentre avec lui.

const PERSON := preload("res://scripts/person.gd")
const GAP := 7.0                         # distance gardée avec la voiture de devant
const SPEED := 8.0
const REV_SPEED := 3.2
const YEAR := 1947
const ON_AT := 80.0
const OFF_AT := 70.0                     # en dessous, l'escorte est levée (pas de clignotement autour de 80)
const BLACK := Color(0.03, 0.03, 0.035)
const COAT := Color(0.08, 0.08, 0.09)
const VILLA_SPOTS := [Vector3(-79.5, 0, 0.4), Vector3(-74.0, 0, 0.4)]   # trottoir nord, à l'est du portail
const SLOT_A := Vector3(30.5, 0, -20.6)  # la place voisine de celle du Parrain (32.5, -20.6), dans le parking
const SLOT_A_ROT := -PI / 2.0            # nez vers le fond du parking, comme la voiture du Parrain
const GUARD_A := Vector3(31.5, 0, -24.2) # sur le trottoir de la ruelle, derrière les deux voitures
const SLOT_B := Vector3(7.6, 0, -8.6)    # le passage entre Joe's et l'entrepôt, à côté de sa voiture du garage

var main
var emp
var active := false
var mode := ""                           # "", "villa", "follow", "bar", "home"
var cars: Array = []                     # {node, wp:[[Vector3, recul]], i, leader, started, done, rot, guard, body}
var men: Array = []
var _t := 0.0


func setup(m, e) -> void:
	main = m
	emp = e


func _model() -> String:
	var y := int(main.cal_date()[0])
	if y < 1952:
		return "ford41"
	if y < 1958:
		return "belair55"
	return "impala58" if y < 1963 else "impala64"


func _car(p: Vector3, rot: float) -> Node3D:
	var c: Node3D = main.street_car(_model(), main.level0, p, rot, BLACK)
	main.car_lights(c)
	return c


func _clear() -> void:
	for c in cars:
		if is_instance_valid(c["node"]):
			(c["node"] as Node3D).queue_free()
	for m in men:
		if is_instance_valid(m):
			m.queue_free()
	cars = []
	men = []
	mode = ""


# ================================================================== CHAQUE SECONDE

func _process(delta: float) -> void:
	if main == null or main.level0 == null or bool(main.in_title) or bool(main.booting):
		return
	_t -= delta
	if _t <= 0.0:
		_t = 1.0
		_check()
	if mode == "follow":
		_drive(delta * float(main.speed_mult))


func _check() -> void:
	var y := int(main.cal_date()[0])
	var ev := float(emp.evidence)
	active = y >= YEAR and (ev >= ON_AT or (active and ev >= OFF_AT)) and not emp.boss_in_prison()
	var villa: bool = main.mnr != null and bool(main.mnr.owned)
	var home: bool = main.arrival.is_empty() and String(main.parrain_away_key) == "" and not (villa and main.mnr.is_driving_home())
	if mode == "bar" and float(main.hour()) >= 23.0:
		on_boss_leaves()
	if mode == "villa" and (not active or not villa):
		_clear()
	elif mode == "" and active and villa and home:
		mode = "villa"
		for sp in VILLA_SPOTS:
			cars.append({"node": _car(sp, 0.0)})


# ================================================================== LE MATIN

## appelé quand la voiture du Parrain démarre (main._start_arrival)
func on_departure(boss_car: Node3D, from_villa: bool) -> void:
	if not active:
		return
	if mode != "villa":
		_clear()
	var starts: Array = []
	if from_villa and cars.size() == 2:
		starts = [cars[0]["node"], cars[1]["node"]]
	elif from_villa:
		_clear()
		starts = [_car(VILLA_SPOTS[0], 0.0), _car(VILLA_SPOTS[1], 0.0)]
	else:
		_clear()
		starts = [_car(Vector3(70.0, 0, 6.3), PI), _car(Vector3(78.0, 0, 6.3), PI)]
	cars = []
	var east := from_villa                                  # de la villa, on roule vers l'est sur State Street
	var lane := 7.0 if east else 6.3
	var pa: Array = []
	var pb: Array = []
	if from_villa:
		pa.append([Vector3((starts[0] as Node3D).position.x + 5.0, 0, lane), false])
		pb.append([Vector3((starts[1] as Node3D).position.x + 5.0, 0, lane), false])
	if bool(main.parking):
		# A : la ruelle derrière le Parrain, puis elle s'écarte vers l'autre trottoir pour prendre large
		# et entre au pas, bien droite, sur la place voisine de la sienne (les places font 2 m de large)
		pa.append_array([[Vector3(-18.2, 0, lane), false], [Vector3(-18.2, 0, -26.6), false], [Vector3(22.0, 0, -28.8), false],
			[Vector3(27.5, 0, -29.4), false], [Vector3(29.6, 0, -29.0), false, true], [Vector3(30.5, 0, -27.8), false, true],
			[SLOT_A, false, true]])
		_free_bay()
	else:
		pa.append_array([[Vector3(-5.0, 0, lane), false], [Vector3(-5.0, 0, 3.2), false]])
	# B : passe le passage, puis recule dedans (nez vers State Street)
	if east:
		pb.append_array([[Vector3(13.0, 0, lane), false], [Vector3(7.6, 0, 0.8), true], [SLOT_B, true]])
	else:
		pb.append_array([[Vector3(4.0, 0, lane), false], [Vector3(7.6, 0, 0.8), true], [SLOT_B, true]])
	var a := {"node": starts[0], "wp": pa, "i": 0, "leader": boss_car, "started": false, "done": false,
		"rot": SLOT_A_ROT if bool(main.parking) else PI / 2.0, "villa": from_villa}
	var b := {"node": starts[1], "wp": pb, "i": 0, "leader": a, "started": false, "done": false,
		"rot": -PI / 2.0, "villa": from_villa}
	if bool(main.parking):
		a["guard"] = GUARD_A
		a["exits"] = [SLOT_A + Vector3(-0.5, 0, -2.9), SLOT_A + Vector3(0.5, 0, -2.9)]   # entre les voitures serrées : on descend par l'arrière
		a["body"] = [Vector3(31.2, 0, -24.3), Vector3(0.6, 0, -24.3), Vector3(0.0, 0, -23.4), Vector3(0.0, 0, -19.0), Vector3(0.0, 0, -13.0),
			Vector3(-0.8, 0, -7.0), Vector3(0.0, 0, -2.0), Vector3(0.0, 0, 0.6), Vector3(-1.2, 0, 1.6)]
	else:
		a["guard"] = Vector3(-5.0, 0, 0.4)
		a["body"] = [Vector3(-3.6, 0, 1.4), Vector3(-1.2, 0, 1.6)]
	b["guard"] = SLOT_B + Vector3(0, 0, 3.4)
	b["body"] = [SLOT_B + Vector3(0, 0, 3.0), Vector3(7.0, 0, 1.3), Vector3(2.8, 0, 1.6)]
	cars = [a, b]
	mode = "follow"


func _leader_pos(c: Dictionary) -> Vector3:
	var l = c["leader"]
	if l is Dictionary:
		return ((l as Dictionary)["node"] as Node3D).position
	return (l as Node3D).position if l != null and is_instance_valid(l) else Vector3(1e6, 0, 1e6)


func _leader_done(c: Dictionary) -> bool:
	var l = c["leader"]
	if l is Dictionary:
		return bool((l as Dictionary)["done"])
	if l == null or not is_instance_valid(l):
		return true
	if main.arrival.is_empty():
		return true
	return int(main.arrival.get("i", 0)) >= (main.arrival["wp"] as Array).size()


func _drive(dt: float) -> void:
	if dt <= 0.0:
		return
	var all_done := true
	for c in cars:
		var n: Node3D = c["node"]
		if not is_instance_valid(n):
			continue
		if bool(c["done"]):
			n.rotation.y = lerp_angle(n.rotation.y, float(c["rot"]), minf(1.0, dt * 3.0))
			continue
		all_done = false
		var lp := _leader_pos(c)
		var gap_ok := _leader_done(c) or Vector2(lp.x - n.position.x, lp.z - n.position.z).length() > GAP
		if not bool(c["started"]):
			var l = c["leader"]
			if l is Dictionary and not bool((l as Dictionary)["started"]):
				continue
			if bool(c["villa"]) and not (l is Dictionary):
				# au départ de la villa : on attend que le Parrain soit passé sur State Street
				if not (lp.z > 4.0 and lp.x > n.position.x + GAP):
					continue
			elif not gap_ok:
				continue
			c["started"] = true
		var wp: Array = c["wp"]
		var i := int(c["i"])
		var tgt: Vector3 = wp[i][0]
		var rev: bool = wp[i][1]
		var slow: bool = (wp[i] as Array).size() > 2 and bool(wp[i][2])   # au pas : la voiture a le temps de se redresser
		if not rev and not gap_ok:
			continue
		var to := tgt - n.position
		to.y = 0.0
		var dist := to.length()
		var step := (REV_SPEED if rev or slow else SPEED) * dt
		if dist <= step:
			n.position = tgt
			c["i"] = i + 1
			if i + 1 >= wp.size():
				c["done"] = true
				_straighten(n, float(c["rot"]))
				_unload(c)
			continue
		var dir := to / dist
		n.position += dir * step
		var face := atan2(dir.z, -dir.x) if rev else atan2(-dir.z, dir.x)
		n.rotation.y = lerp_angle(n.rotation.y, face, minf(1.0, dt * (3.0 if rev else 6.0)))
	if all_done:
		mode = "bar"


## une fois arrêtée, la voiture finit de se redresser (le mode "bar" ne la fait plus tourner)
func _straighten(n: Node3D, rot: float) -> void:
	var to := n.rotation.y + wrapf(rot - n.rotation.y, -PI, PI)
	n.create_tween().tween_property(n, "rotation:y", to, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## la voiture du décor garée sur la place voisine du Parrain (partie chargée avant 1947) laisse la place
func _free_bay() -> void:
	var d = main.get("lot_bay_car")
	if d != null and is_instance_valid(d):
		(d as Node3D).visible = false


func _man(p: Vector3) -> Node3D:
	var w = PERSON.new()
	main.level0.add_child(w)
	w.setup(main, "garde", COAT, Color(0.06, 0.06, 0.06), "fedora")
	w.state = "idle"
	w.speed = 1.6
	w.position = p
	men.append(w)
	return w


func _unload(c: Dictionary) -> void:
	# deux hommes descendent : l'un garde la voiture, l'autre suit le Parrain jusqu'au bar
	var n: Node3D = c["node"]
	var ex: Array = c.get("exits", [n.position + Vector3(0.9, 0, 0.6), n.position + Vector3(-0.9, 0, 0.6)])
	var g := _man(ex[0])
	g.go([c["guard"]])
	var b := _man(ex[1])
	b.go(c["body"])


# ================================================================== LE SOIR

## appelé quand le Parrain repart du bar (23 h) : les hommes remontent, les voitures partent devant lui
func on_boss_leaves() -> void:
	if mode != "bar" and mode != "follow":
		return
	for m in men:
		if is_instance_valid(m):
			m.queue_free()
	men = []
	var villa: bool = main.mnr != null and bool(main.mnr.owned)
	var k := 0
	for c in cars:
		var n: Node3D = c["node"]
		if not is_instance_valid(n):
			continue
		var wps: Array = []
		if n.position.z < -12.0:
			wps = [[Vector3(n.position.x, 0, -27.6), true]]          # sort de sa place en marche arrière jusqu'à la ruelle
			wps.append_array([Vector3(-18.2, 0, -27.0), Vector3(-18.2, 0, 5.4)] if villa else [Vector3(60.0, 0, -27.0)])
		else:
			wps = [Vector3(n.position.x, 0, 0.8)]
			wps.append(Vector3(n.position.x - 2.0, 0, 5.4) if villa else Vector3(n.position.x + 3.0, 0, 7.0))
			if not villa:
				wps.append(Vector3(60.0, 0, 7.0))
		var spot: Vector3 = VILLA_SPOTS[k % 2]
		if villa:
			wps.append_array([Vector3(spot.x + 4.0, 0, 5.4), spot])
		_tween_path(n, wps, 0.6 * k, villa)
		k += 1
	cars = []
	mode = "home"


func _tween_path(n: Node3D, wps: Array, delay: float, keep: bool) -> void:
	var tw := n.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	var cur := n.position
	var ang := n.rotation.y
	for w0 in wps:
		var rev := false
		var w: Vector3
		if w0 is Array:
			w = (w0 as Array)[0]
			rev = bool((w0 as Array)[1])
		else:
			w = w0
		var to: Vector3 = w - cur
		to.y = 0.0
		if to.length() < 0.05:
			continue
		var face := atan2(to.z, -to.x) if rev else atan2(-to.z, to.x)
		var na := ang + wrapf(face - ang, -PI, PI)            # toujours par le plus court
		if absf(na - ang) > 0.01:
			tw.tween_property(n, "rotation:y", na, 0.4)
		ang = na
		tw.tween_property(n, "position", w, to.length() / (REV_SPEED if rev else 9.0))
		cur = w
	if keep:
		tw.tween_property(n, "rotation:y", ang + wrapf(0.0 - ang, -PI, PI), 0.5)
		tw.tween_callback(_parked_home.bind(n))
	else:
		tw.tween_callback(n.queue_free)
		tw.tween_callback(_gone)


func _parked_home(n: Node3D) -> void:
	if mode == "home":
		mode = "villa"
	if cars.size() < 2:
		cars.append({"node": n})


func _gone() -> void:
	if mode == "home":
		mode = ""


# ================================================================== SAUVEGARDE

func save_data() -> Dictionary:
	return {"bar": mode == "bar" or mode == "follow"}


func load_data(d: Dictionary) -> void:
	_clear()
	if bool(d.get("bar", false)):
		call_deferred("_restore_bar")


## chargement d'une partie en pleine journée : l'escorte est déjà garée chez Joe's, ses hommes à leur poste
func _restore_bar() -> void:
	if main == null or main.level0 == null:
		return
	var h := float(main.hour())
	if h < 7.0 or h >= 23.0 or emp.boss_in_prison():
		return
	_clear()                               # (au cas où l'escorte serait déjà réapparue devant la villa)
	var park := bool(main.parking)
	var sa: Vector3 = SLOT_A if park else Vector3(-5.0, 0, 3.2)
	var ra: float = SLOT_A_ROT if park else PI / 2.0
	if park:
		_free_bay()
	var a_car := _car(sa, ra)
	var b_car := _car(SLOT_B, -PI / 2.0)
	cars = [{"node": a_car, "done": true, "rot": ra}, {"node": b_car, "done": true, "rot": -PI / 2.0}]
	_man(GUARD_A if park else Vector3(-5.0, 0, 0.4))
	_man(SLOT_B + Vector3(0, 0, 3.4))
	_man(Vector3(-1.2, 0, 1.6))
	_man(Vector3(2.8, 0, 1.6))
	mode = "bar"
