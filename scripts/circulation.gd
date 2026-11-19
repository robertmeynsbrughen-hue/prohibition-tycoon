extends Node
## Le code de la route.
## - Carrefour State Street × Maxwell Street : feux tricolores (vert / orange / rouge, puis tout rouge pour vider le carrefour).
## - Carrefour ruelle O'Leary × Maxwell Street : STOP pour la ruelle (marquer l'arrêt, puis passer si c'est libre) ;
##   Maxwell Street est prioritaire.
## - Partout : on n'entre pas dans un carrefour occupé par un véhicule qui le traverse.
## main._blocked() (camions, taxis, police…) et la conduite souple des voitures (main) demandent ici
## à quelle distance le véhicule doit s'arrêter.

const P := preload("res://scripts/props.gd")
const D := preload("res://scripts/data.gd")

# phases des feux : 0 State vert, 1 State orange, 2 tout rouge, 3 Maxwell vert, 4 Maxwell orange, 5 tout rouge
const PHASES := [14.0, 3.0, 1.5, 9.0, 3.0, 1.5]
const STOP_WAIT := 900                  # ms d'arrêt marqué au STOP

var main
var inters: Array = []
var phase := 0
var phase_t := 0.0
var node: Node3D
var lamps := {"x": [], "z": []}         # [rouge, orange, vert] par tête de feu, selon l'axe qu'elle règle
var lamp_on: Array = []
var lamp_off: Material


func setup(m) -> void:
	main = m
	var cx := float(D.CROSS_X)
	inters = [
		{"id": "state", "x0": cx - 3.2, "x1": cx + 3.2, "z0": 1.9, "z1": 9.1, "kind": "feux"},
		{"id": "ruelle", "x0": cx - 3.2, "x1": cx + 3.2, "z0": float(D.BACK_Z) - 3.1, "z1": float(D.BACK_Z) + 3.1, "kind": "stop_x"},
	]


func _process(delta: float) -> void:
	if main == null or main.level0 == null or bool(main.in_title or main.booting):
		return
	if node == null or not is_instance_valid(node):
		_build()
	phase_t += delta * maxf(0.0, float(main.speed_mult))
	if phase_t >= float(PHASES[phase]):
		phase_t = 0.0
		phase = (phase + 1) % PHASES.size()
		_show_lamps()


## la couleur du feu pour un axe : "vert", "orange" ou "rouge"
func light(axis: String) -> String:
	if axis == "x":
		return ["vert", "orange", "rouge", "rouge", "rouge", "rouge"][phase]
	return ["rouge", "rouge", "rouge", "vert", "orange", "rouge"][phase]


## dans le carrefour, sur les voies de circulation (pas les voitures garées au bord du trottoir)
func _inside_lanes(p: Vector3, it: Dictionary) -> bool:
	var cx := (float(it["x0"]) + float(it["x1"])) / 2.0
	var cz := (float(it["z0"]) + float(it["z1"])) / 2.0
	var hx := (float(it["x1"]) - float(it["x0"])) / 2.0 + 0.6
	var hz := (float(it["z1"]) - float(it["z0"])) / 2.0 + 0.6
	if String(it["id"]) == "state":
		return absf(p.x - cx) < hx and p.z > 4.2 and p.z < 8.4
	return absf(p.x - cx) < hx and absf(p.z - cz) < hz


## un véhicule qui traverse le carrefour dans l'autre sens l'occupe-t-il ?
func _box_busy(it: Dictionary, n: Node3D, axis: String) -> bool:
	for m in main._veh_list():
		if m == n or not is_instance_valid(m):
			continue
		var mp: Vector3 = (m as Node3D).position
		if not _inside_lanes(mp, it):
			continue
		var mf: Vector3 = (m as Node3D).global_transform.basis.x
		var max_ := "x" if absf(mf.x) > absf(mf.z) else "z"
		if max_ != axis:
			return true
	return false


## distance (avant du véhicule → ligne d'arrêt) à laquelle le code de la route l'arrête ; INF si la voie est libre
func stop_dist(n: Node3D, fwd: Vector3, front: float) -> float:
	if n.has_meta("prioritaire"):
		return INF                                     # sirène, cortège, escorte du patron
	var axis := "x" if absf(fwd.x) > absf(fwd.z) else "z"
	if absf(fwd.x) < 0.85 and absf(fwd.z) < 0.85:
		return INF                                     # en train de tourner (quai, ruelle de service…)
	var p := n.position
	var best := INF
	for it in inters:
		var d := INF
		if axis == "x":
			if p.z < float(it["z0"]) or p.z > float(it["z1"]):
				continue
			var fx := p.x + fwd.x * front
			d = (float(it["x0"]) - fx) if fwd.x > 0.0 else (fx - float(it["x1"]))
		else:
			if p.x < float(it["x0"]) or p.x > float(it["x1"]):
				continue
			var fz := p.z + fwd.z * front
			d = (float(it["z0"]) - fz) if fwd.z > 0.0 else (fz - float(it["z1"]))
		if d < -0.3 or d > 30.0:
			if d < -0.3 and n.has_meta("stop_" + String(it["id"])):
				n.remove_meta("stop_" + String(it["id"]))
			continue                                   # déjà engagé dans le carrefour, ou encore loin
		var must := false
		match String(it["kind"]):
			"feux":
				var l := light(axis)
				if l == "rouge" or (l == "orange" and d > 3.5):
					must = true
			"stop_x":
				if axis == "x":
					var key := "stop_" + String(it["id"])
					var now := Time.get_ticks_msec()
					if d < 1.6:
						if not n.has_meta(key):
							n.set_meta(key, now)
						if now - int(n.get_meta(key)) < STOP_WAIT:
							must = true
					else:
						must = true                    # il approche : il ralentira jusqu'à la ligne
						if d >= 1.6 and n.has_meta(key):
							n.remove_meta(key)
		if not must and d < 4.0 and _box_busy(it, n, axis):
			must = true
		if must:
			best = minf(best, maxf(0.0, d - 0.3))
	# les piétons qui traversent devant lui
	best = minf(best, maxf(0.0, ped_dist(n, fwd, front)))
	return best


# ================================================================== le décor : feux, panneaux STOP, lignes d'arrêt

func _build() -> void:
	node = Node3D.new()
	node.name = "CodeDeLaRoute"
	main.level0.add_child(node)
	var white := P.mat(Color(0.9, 0.9, 0.86), 0.6)
	lamp_off = P.mat(Color(0.12, 0.12, 0.1), 0.4)
	lamp_on = [P.emissive(Color(1.0, 0.12, 0.08), 3.0), P.emissive(Color(1.0, 0.65, 0.1), 3.0), P.emissive(Color(0.25, 1.0, 0.45), 3.0)]
	var cx := float(D.CROSS_X)
	var st: Dictionary = inters[0]
	# lignes d'arrêt de State Street (file vers l'ouest z 5,4, file vers l'est z 7,0) et de Maxwell Street
	P.box(node, Vector3(0.35, 0.02, 1.7), Vector3(float(st["x1"]) + 0.5, 0.012, 5.2), white)
	P.box(node, Vector3(0.35, 0.02, 1.7), Vector3(float(st["x0"]) - 0.5, 0.012, 7.2), white)
	P.box(node, Vector3(2.6, 0.02, 0.35), Vector3(cx - 1.5, 0.012, float(st["z0"]) - 0.5), white)
	P.box(node, Vector3(2.6, 0.02, 0.35), Vector3(cx + 1.5, 0.012, float(st["z1"]) + 0.5), white)
	# deux poteaux de feux, sur les coins opposés ; chaque poteau porte une tête par axe
	var green_pole := P.metal(Color(0.16, 0.24, 0.17), 0.5)
	var housing := P.metal(Color(0.62, 0.55, 0.18), 0.45)
	for corner in [[Vector3(cx + 3.8, 0, 1.2), 1], [Vector3(cx - 3.8, 0, 9.8), -1]]:
		var base: Vector3 = corner[0]
		var sg: int = corner[1]
		P.cyl(node, 0.07, 3.6, base + Vector3(0, 1.8, 0), green_pole)
		P.cyl(node, 0.18, 0.3, base + Vector3(0, 0.15, 0), green_pole)
		# tête pour State Street (face aux voitures qui arrivent le long de x), tête pour Maxwell (le long de z)
		_head(base + Vector3(0, 3.0, 0), Vector3(float(sg), 0, 0), housing, "x")
		_head(base + Vector3(0, 3.0, 0), Vector3(0, 0, -float(sg)), housing, "z")
	# STOP de la ruelle : jaune et noir avant 1954, rouge et blanc ensuite
	var rl: Dictionary = inters[1]
	var red_sign := int(main.cal_date()[0]) >= 1954
	var face := P.mat(Color(0.75, 0.1, 0.08) if red_sign else Color(0.92, 0.78, 0.15), 0.6)
	for sgn in [[float(rl["x1"]) + 1.2, float(D.BACK_Z) - 3.6, 1.0], [float(rl["x0"]) - 1.2, float(D.BACK_Z) + 3.6, -1.0]]:
		var px: float = sgn[0]
		var pz: float = sgn[1]
		P.cyl(node, 0.04, 2.2, Vector3(px, 1.1, pz), P.metal(Color(0.5, 0.5, 0.5), 0.5))
		var oct := P.cyl(node, 0.34, 0.03, Vector3(px, 2.15, pz), face)
		oct.rotation.z = PI / 2.0
		var l := P.label(node, "STOP", Vector3(px + 0.03 * float(sgn[2]), 2.15, pz), 22, Color(0.98, 0.98, 0.95) if red_sign else Color(0.05, 0.05, 0.05))
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.rotation.y = PI / 2.0 * float(sgn[2])
		l.pixel_size = 0.006
		l.outline_size = 0
		P.box(node, Vector3(0.3, 0.02, 2.6), Vector3(float(rl["x1"]) + 0.5 if sgn[2] > 0.0 else float(rl["x0"]) - 0.5, 0.012, float(D.BACK_Z) + (1.5 if sgn[2] < 0.0 else -1.5)), white)
	_show_lamps()


func _head(at: Vector3, facing: Vector3, housing: Material, axis: String) -> void:
	# boîtier vertical à trois feux, orienté vers les voitures qui arrivent
	var h := Node3D.new()
	h.position = at + facing * 0.22
	node.add_child(h)
	P.box(h, Vector3(0.3, 0.95, 0.3), Vector3.ZERO, housing)
	var heads: Array = []
	for k in 3:
		var s := P.sphere(h, 0.09, facing * 0.16 + Vector3(0, 0.3 - k * 0.3, 0), lamp_off)
		heads.append(s)
		P.box(h, Vector3(0.24 if absf(facing.z) > 0.5 else 0.12, 0.04, 0.12 if absf(facing.z) > 0.5 else 0.24), facing * 0.2 + Vector3(0, 0.42 - k * 0.3, 0), housing)
	lamps[axis].append(heads)


func _show_lamps() -> void:
	for axis in ["x", "z"]:
		var l := light(axis)
		var idx: int = int({"rouge": 0, "orange": 1, "vert": 2}[l])
		for hd in lamps[axis]:
			for k in 3:
				var s: MeshInstance3D = hd[k]
				if is_instance_valid(s):
					s.material_override = lamp_on[k] if k == idx else lamp_off


# ================================================================== les virages (voitures de la circulation)

## la coordonnée de la file : z de la file pour un axe x, x de la file pour un axe z
func lane(it: Dictionary, axis: String, dir: float) -> float:
	if axis == "x":
		if String(it["id"]) == "state":
			return 7.0 if dir > 0.0 else 5.4
		return float(D.BACK_Z) + (1.5 if dir > 0.0 else -1.5)
	return float(D.CROSS_X) + (-1.5 if dir > 0.0 else 1.5)


func _heading(axis: String, dir: float) -> Vector3:
	return Vector3(dir, 0, 0) if axis == "x" else Vector3(0, 0, dir)


## à l'approche d'un carrefour, la voiture choisit : tout droit (55 %), à droite ou à gauche ; renvoie le virage
## à commencer maintenant (courbe de Bézier S → C → E), ou un dictionnaire vide
func turn_for(c: Dictionary) -> Dictionary:
	var n: Node3D = c["node"]
	var axis := String(c["axis"])
	var dir := float(c["dir"])
	var p := n.position
	var h := _heading(axis, dir)
	for it in inters:
		var key := "plan_" + String(it["id"])
		var inside_lane := (p.z > float(it["z0"]) and p.z < float(it["z1"])) if axis == "x" else (p.x > float(it["x0"]) and p.x < float(it["x1"]))
		if not inside_lane:
			continue
		var center := Vector3((float(it["x0"]) + float(it["x1"])) / 2.0, 0, (float(it["z0"]) + float(it["z1"])) / 2.0)
		var to_c := (center - p).dot(h)
		if to_c < -4.0 or to_c > 30.0:
			continue
		if not c.has(key):
			var r := randf()
			c[key] = "droit" if r < 0.55 else ("droite" if r < 0.78 else "gauche")
		var plan := String(c[key])
		if plan == "droit":
			continue
		var right := Vector3(-h.z, 0, h.x)
		var nh := right if plan == "droite" else -right
		var naxis := "x" if absf(nh.x) > 0.5 else "z"
		var ndir := nh.x if naxis == "x" else nh.z
		var corner := Vector3(lane(it, naxis, ndir), 0, p.z) if axis == "x" else Vector3(p.x, 0, lane(it, naxis, ndir))
		# entrée du carrefour le long de l'ancien axe : le virage commence après la ligne d'arrêt
		var edge_in := Vector3(float(it["x0"]) if dir > 0.0 else float(it["x1"]), 0, p.z) if axis == "x" else Vector3(p.x, 0, float(it["z0"]) if dir > 0.0 else float(it["z1"]))
		var avail := (corner - edge_in).dot(h)
		var r2 := clampf(avail - 0.2, 1.0, 1.5) if plan == "droite" else clampf(avail - 0.2, 1.2, 4.0)
		var s0 := corner - h * r2
		if (s0 - p).dot(h) > 0.05:
			continue                                   # pas encore au point de braquage
		c.erase(key)
		var e0 := corner + nh * r2
		var length := 0.0
		var prev := s0
		for k in range(1, 9):
			var q := _bez(s0, corner, e0, float(k) / 8.0)
			length += q.distance_to(prev)
			prev = q
		return {"s": s0, "c": corner, "e": e0, "len": maxf(0.5, length), "t": 0.0, "axis": naxis, "dir": ndir}
	return {}


func _bez(a: Vector3, b: Vector3, e: Vector3, t: float) -> Vector3:
	return a * (1.0 - t) * (1.0 - t) + b * 2.0 * (1.0 - t) * t + e * t * t


## avance une voiture de d mètres dans son virage ; vrai quand il est fini
func turn_step(c: Dictionary, d: float) -> bool:
	var tr: Dictionary = c["turn"]
	var n: Node3D = c["node"]
	var t := minf(1.0, float(tr["t"]) + d / float(tr["len"]))
	tr["t"] = t
	var pos := _bez(tr["s"], tr["c"], tr["e"], t)
	var tan: Vector3 = (Vector3(tr["c"]) - Vector3(tr["s"])) * 2.0 * (1.0 - t) + (Vector3(tr["e"]) - Vector3(tr["c"])) * 2.0 * t
	n.position = Vector3(pos.x, n.position.y, pos.z)
	if tan.length() > 0.001:
		n.rotation.y = atan2(-tan.z, tan.x)
	if t >= 1.0:
		c["axis"] = tr["axis"]
		c["dir"] = tr["dir"]
		n.rotation.y = 0.0 if String(c["axis"]) == "x" and float(c["dir"]) > 0.0 else (PI if String(c["axis"]) == "x" else (-PI / 2.0 if float(c["dir"]) > 0.0 else PI / 2.0))
		c.erase("turn")
		return true
	return false


# ================================================================== les piétons

## la distance (avant du véhicule → piéton sur sa voie) ; INF si personne
func ped_dist(n: Node3D, fwd: Vector3, front: float) -> float:
	var best := INF
	for p in main.people:
		if not is_instance_valid(p) or not (p as Node3D).visible:
			continue
		var pp: Vector3 = (p as Node3D).global_position
		if pp.y > 0.6:
			continue
		var rel := pp - n.position
		rel.y = 0.0
		var ahead := rel.dot(fwd)
		if ahead < front - 0.5 or ahead > front + 9.0:
			continue
		if (rel - fwd * ahead).length() > 1.4:
			continue
		best = minf(best, ahead - front - 0.9)
	return best


## un passant qui va traverser Maxwell Street au grand carrefour attend que les voitures de Maxwell aient le rouge
func ped_wait(p: Node3D, dir: Vector3) -> bool:
	if absf(dir.x) < 0.6:
		return false
	var it: Dictionary = inters[0]
	var z := p.position.z
	if not ((z > 9.1 and z < 12.4) or (z > -1.2 and z < 1.9)):
		return false
	var x := p.position.x
	var x0 := float(it["x0"])
	var x1 := float(it["x1"])
	var about := (dir.x > 0.0 and x < x0 and x > x0 - 0.9) or (dir.x < 0.0 and x > x1 and x < x1 + 0.9)
	return about and light("z") != "rouge"
