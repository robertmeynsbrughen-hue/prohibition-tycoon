extends Node
## La vie de Lakeside Park : des visiteurs qui ont chacun une raison d'être là et qui vivent leur
## visite (flâner, s'asseoir sur un banc, nourrir les canards, pique-niquer en famille, promener le
## chien, jouer à chat, s'arrêter sur la passerelle en amoureux), selon l'heure, le jour, la saison
## et le temps. Les canards nagent et viennent vers qui leur jette du pain ; les pigeons s'envolent
## quand on passe trop près ; l'hiver, on patine sur le lac gelé et les enfants font un bonhomme de
## neige ; le dimanche d'été, la fanfare joue au kiosque et le public s'attroupe ; le soir, un agent
## fait sa ronde.

const PERSON := preload("res://scripts/person.gd")
const P := preload("res://scripts/props.gd")

# ---- les allées (graphe de points) : on marche toujours d'un point à un autre, jamais à travers les haies
const N := {
	"rue_o": Vector3(-76.0, 0, 10.6), "rue_e": Vector3(-56.0, 0, 10.6), "porte": Vector3(-66.0, 0, 11.2),
	"entree": Vector3(-66.0, 0, 13.6), "carrefour": Vector3(-66.0, 0, 17.0), "f_o": Vector3(-68.8, 0, 20.0), "f_e": Vector3(-63.2, 0, 20.0),
	"a1": Vector3(-73.0, 0, 20.0), "a2": Vector3(-79.0, 0, 20.0), "ponton_j": Vector3(-84.0, 0, 20.0), "a4": Vector3(-90.0, 0, 20.0),
	"a5": Vector3(-96.0, 0, 20.0), "kiosque_j": Vector3(-101.0, 0, 20.0), "a7": Vector3(-103.5, 0, 20.0),
	"k1": Vector3(-101.0, 0, 25.0), "kiosque": Vector3(-101.0, 0, 27.4),
	"b1": Vector3(-61.0, 0, 20.0), "b2": Vector3(-54.0, 0, 20.0), "c1": Vector3(-61.0, 0, 26.0),
	"pont_n": Vector3(-61.0, 0, 29.9), "pont": Vector3(-61.0, 0.45, 32.0), "pont_s": Vector3(-61.0, 0, 34.4),
	"ponton": Vector3(-84.0, 0.26, 24.0),
}
const E := [["rue_o", "porte"], ["rue_e", "porte"], ["porte", "entree"], ["entree", "carrefour"], ["carrefour", "f_o"], ["carrefour", "f_e"],
	["f_o", "a1"], ["a1", "a2"], ["a2", "ponton_j"], ["ponton_j", "a4"], ["a4", "a5"], ["a5", "kiosque_j"], ["kiosque_j", "a7"],
	["kiosque_j", "k1"], ["k1", "kiosque"], ["f_e", "b1"], ["b1", "b2"], ["b1", "c1"], ["c1", "pont_n"], ["pont_n", "pont"], ["pont", "pont_s"],
	["ponton_j", "ponton"]]
const LOOK_SPOTS := ["pont", "ponton", "kiosque", "carrefour", "a7", "b2", "pont_s"]   # où l'on s'arrête un moment
const BENCHES := [-96.0, -88.0, -79.0, -71.0]                                           # bancs de la grande allée (z 21,4)
const TABLES := [[Vector3(-100.0, 0, 16.0), 0.2], [Vector3(-93.0, 0, 16.5), -0.3], [Vector3(-73.0, 0, 15.8), 0.1],
	[Vector3(-57.5, 0, 15.6), -0.15], [Vector3(-55.0, 0, 27.5), 0.4], [Vector3(-94.0, 0, 23.5), 1.4]]
const LAKE := [[-84.0, 28.6, 6.0], [-77.5, 30.2, 4.4], [-90.5, 29.4, 4.0], [-84.5, 32.5, 3.8]]
const PLAY := Vector3(-85.5, 0, 17.0)       # la pelouse où les enfants jouent
const KIOSK := Vector3(-101.0, 0, 31.5)
const FEED := Vector3(-84.0, 0.1, 25.4)     # au bout du ponton, là où tombe le pain

const COATS_M := [Color(0.25, 0.22, 0.2), Color(0.32, 0.3, 0.26), Color(0.2, 0.22, 0.28), Color(0.4, 0.33, 0.24), Color(0.18, 0.18, 0.2), Color(0.45, 0.42, 0.36)]
const COATS_F := [Color(0.55, 0.2, 0.22), Color(0.3, 0.4, 0.55), Color(0.62, 0.55, 0.42), Color(0.35, 0.45, 0.32), Color(0.7, 0.68, 0.62), Color(0.42, 0.25, 0.4)]
const COATS_K := [Color(0.7, 0.2, 0.15), Color(0.2, 0.35, 0.6), Color(0.85, 0.7, 0.3), Color(0.3, 0.55, 0.3), Color(0.6, 0.6, 0.62)]

var main
var root: Node3D
var adj := {}
var agents: Array = []          # {p, plan, i, t, ...}
var bench_used := {}
var table_used := {}
var ducks: Array = []           # {n, tgt, t}
var pigeons: Array = []         # {n, state, v, t, home}
var dogs: Array = []            # {n, owner, ang, t}
var skaters: Array = []         # {p, a, r, w, c}
var band: Array = []
var boat: Node3D
var boat_t := 0.0
var snowman: Node3D
var feeding := 0.0              # minutes de pain jeté qui restent
var cop_day := -1
var _spawn_acc := 0.0
var _t := 0.0


func setup(m) -> void:
	main = m
	for e in E:
		for k in [0, 1]:
			var a: String = e[k]
			var b: String = e[1 - k]
			if not adj.has(a):
				adj[a] = []
			adj[a].append(b)


func _ready_root() -> bool:
	if main.level0 == null:
		return false
	if root == null or not is_instance_valid(root):
		root = Node3D.new()
		root.name = "VieDuParc"
		main.level0.add_child(root)
		agents = []
		dogs = []
		skaters = []
		band = []
		bench_used = {}
		table_used = {}
		_build_ducks()
		_build_pigeons()
	return true


# ================================================================== LA BOUCLE

func _process(delta: float) -> void:
	if main == null or bool(main.in_title) or bool(main.booting) or not _ready_root():
		return
	root.visible = int(main.view_level) == 0
	var spd := float(main.speed_mult)
	if spd <= 0.0:
		return
	var gm := delta * float(main.min_per_sec) * spd       # minutes de jeu
	var dt := delta * spd
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		_spawn_tick(0.5 * float(main.min_per_sec) * spd)
		_seasonal()
	for a in agents.duplicate():
		_agent(a, gm)
	_animals(dt, gm)
	_skate(dt)
	_row(dt)


func _hour() -> float:
	return float(main.hour())


func _sunday() -> bool:
	# Zeller : 1 = dimanche
	var dt: Array = main.cal_date()
	var y := int(dt[0])
	var m := int(dt[1])
	var d := int(dt[2])
	if m < 3:
		m += 12
		y -= 1
	var k := y % 100
	var j := int(y / 100.0)
	var h := (d + int(13 * (m + 1) / 5.0) + k + int(k / 4.0) + int(j / 4.0) + 5 * j) % 7
	return h == 1


func _wet() -> bool:
	return String(main.weather) == "pluie"


func _snowy() -> bool:
	return main.snow_cover != null and bool(main.snow_cover.visible)


## combien de visiteurs on attend en ce moment : l'heure, le jour, la saison, le temps
func _wanted() -> float:
	var h := _hour()
	var base := 0.0
	if h >= 7.0 and h < 10.0:
		base = 4.0
	elif h >= 10.0 and h < 12.0:
		base = 7.0
	elif h >= 12.0 and h < 14.0:
		base = 10.0
	elif h >= 14.0 and h < 18.5:
		base = 13.0
	elif h >= 18.5 and h < 21.0:
		base = 7.0
	elif h >= 21.0 and h < 23.0:
		base = 2.0
	var s := String(main.season())
	base *= {"été": 1.35, "printemps": 1.1, "automne": 0.85, "hiver": 0.55}.get(s, 1.0)
	if _sunday():
		base *= 1.45
	if _wet():
		base *= 0.2
	elif _snowy():
		base *= 0.6
	return base * float(main.passants_mult())


func _spawn_tick(gm: float) -> void:
	var want := _wanted()
	if agents.size() >= int(ceil(want)) or agents.size() > 26:
		return
	# une arrivée de temps en temps, pas toutes d'un coup
	_spawn_acc += gm * maxf(0.0, want - agents.size()) / 25.0
	if _spawn_acc < 1.0:
		return
	_spawn_acc = 0.0
	_new_visit()


# ================================================================== LES VISITES

func _person(kind: String, coat: Color, hat: String, sc := 1.0) -> Node3D:
	var p = PERSON.new()
	root.add_child(p)
	p.setup(main, kind, coat, Color(0.12, 0.1, 0.08) if hat != "none" else coat, hat)
	p.state = "idle"
	p.climb = true
	if sc != 1.0:
		p.scale = Vector3.ONE * sc
	return p


func _adult(woman: bool) -> Node3D:
	if woman:
		return _person("hotesse", COATS_F[randi() % COATS_F.size()], "none")
	return _person("passant", COATS_M[randi() % COATS_M.size()], ["fedora", "fedora", "cap", "none"][randi() % 4])


func _kid() -> Node3D:
	var k := _person("passant", COATS_K[randi() % COATS_K.size()], "cap" if randf() < 0.5 else "none", 0.62)
	k.speed = 1.5
	return k


func _route(from: String, to: String) -> Array:
	# plus court chemin dans les allées (BFS)
	if from == to:
		return [N[to]]
	var prev := {from: ""}
	var q: Array = [from]
	while not q.is_empty():
		var c: String = q.pop_front()
		if c == to:
			break
		for nb in adj[c]:
			if not prev.has(nb):
				prev[nb] = c
				q.append(nb)
	var out: Array = []
	var c2 := to
	while c2 != "" and c2 != from:
		out.push_front(N[c2])
		c2 = String(prev.get(c2, ""))
	return out


func _near_alley(x: float) -> String:
	var best := "a1"
	var bd := 1e9
	for k in ["f_o", "a1", "a2", "ponton_j", "a4", "a5", "kiosque_j", "a7", "f_e", "b1", "b2"]:
		var d := absf((N[k] as Vector3).x - x)
		if d < bd:
			bd = d
			best = k
	return best


func _offset(pts: Array, o: Vector3) -> Array:
	var out: Array = []
	for v in pts:
		out.append((v as Vector3) + o)
	return out


func _new_visit() -> void:
	var h := _hour()
	var wet := _wet()
	var winter := String(main.season()) == "hiver"
	var warm := not winter and not wet
	var opts: Array = [["flaneur", 4.0]]
	if not wet:
		opts.append(["banc", 3.0 if h >= 11.0 and h < 19.0 else 1.5])
		opts.append(["canards", 2.0 if not _snowy() else 0.0])
		opts.append(["chien", 2.0 if h < 10.0 or h > 17.0 else 1.0])
	if warm and h >= 11.0 and h < 17.0 and table_used.size() < TABLES.size():
		opts.append(["piquenique", 2.0 if _sunday() else 1.0])
	if not wet and h >= 9.0 and h < 18.0:
		opts.append(["enfants", 1.5 if not _snowy() else 2.5])
	if not wet and h >= 17.0:
		opts.append(["couple", 3.0])
	if band.size() > 0:
		opts.append(["concert", 6.0])
	var tot := 0.0
	for o in opts:
		tot += float(o[1])
	var r := randf() * tot
	var pick := "flaneur"
	for o in opts:
		r -= float(o[1])
		if r <= 0.0:
			pick = String(o[0])
			break
	var gate := "rue_o" if randf() < 0.5 else "rue_e"
	var leave := "rue_e" if randf() < 0.5 else "rue_o"
	match pick:
		"flaneur":
			_v_stroll(gate, leave)
		"banc":
			_v_bench(gate, leave)
		"canards":
			_v_ducks(gate, leave)
		"chien":
			_v_dog(gate, leave)
		"piquenique":
			_v_picnic(gate, leave)
		"enfants":
			_v_kids(gate, leave)
		"couple":
			_v_couple(gate, leave)
		"concert":
			_v_concert(gate, leave)


func _start_pos(gate: String) -> Vector3:
	return N[gate] + Vector3(randf_range(-6.0, 6.0) * (1.0 if gate == "rue_o" else -1.0), 0, randf_range(-0.6, 0.6))


class Ag extends RefCounted:
	var p
	var plan: Array = []
	var i := -1
	var t := 0.0
	var it := false              # au jeu du chat : c'est lui qui « l'est »
	var mates: Array = []


func _add(p: Node3D, plan: Array) -> Ag:
	var a := Ag.new()
	a.p = p
	a.plan = plan
	agents.append(a)
	return a


## un flâneur : quelques allées au hasard, un arrêt là où il fait bon, puis la sortie
func _wander_plan(gate: String, leave: String, hops: int, stops := true) -> Array:
	var plan: Array = []
	var cur := "porte"
	plan.append(["walk", [N["porte"], N["entree"]]])
	cur = "entree"
	var prev := "porte"
	for k in hops:
		var nbs: Array = (adj[cur] as Array).filter(func(x): return x != prev and not String(x).begins_with("rue") and x != "porte")
		if nbs.is_empty():
			nbs = [prev]
		var nx: String = nbs[randi() % nbs.size()]
		plan.append(["walk", [N[nx]]])
		prev = cur
		cur = nx
		if stops and cur in LOOK_SPOTS and randf() < 0.6:
			plan.append(["look", randf_range(4.0, 14.0), _look_dir(cur)])
	plan.append(["walk", _route(cur, "porte")])
	plan.append(["walk", [N[leave] + Vector3(randf_range(-8.0, 8.0) * (1.0 if leave == "rue_o" else -1.0), 0, 0)]])
	plan.append(["leave"])
	return plan


func _look_dir(spot: String) -> float:
	match spot:
		"pont", "pont_n", "pont_s":
			return [PI / 2.0, -PI / 2.0][randi() % 2]       # on regarde couler le ruisseau
		"ponton":
			return 0.0                                     # vers le lac
		"kiosque":
			return 0.0
	return randf() * TAU


func _v_stroll(gate: String, leave: String) -> void:
	var p := _adult(randf() < 0.45)
	p.position = _start_pos(gate)
	p.speed = randf_range(0.9, 1.25) * (1.6 if _wet() else 1.0)
	var plan := [["walk", [N[gate]]]]
	plan.append_array(_wander_plan(gate, leave, randi_range(3, 7)))
	_add(p, plan)


func _v_bench(gate: String, leave: String) -> void:
	var free: Array = []
	for b in BENCHES:
		if not bench_used.has(b):
			free.append(b)
	if free.is_empty():
		_v_stroll(gate, leave)
		return
	var bx: float = free[randi() % free.size()]
	bench_used[bx] = true
	var p := _adult(randf() < 0.5)
	p.position = _start_pos(gate)
	p.speed = randf_range(0.8, 1.1)
	var al := _near_alley(bx)
	var plan := [["walk", [N[gate], N["porte"], N["entree"]]], ["walk", _route("entree", al)], ["walk", [Vector3(bx + randf_range(-0.4, 0.4), 0, 20.6)]],
		["sit", Vector3(bx + randf_range(-0.45, 0.45), 0, 21.3), PI, randf_range(25.0, 90.0)], ["free_bench", bx],
		["walk", [Vector3(bx, 0, 20.4)]], ["walk", _route(al, "porte")], ["walk", [N[leave]]], ["leave"]]
	_add(p, plan)


func _v_ducks(gate: String, leave: String) -> void:
	var p := _adult(randf() < 0.55)
	p.position = _start_pos(gate)
	p.speed = randf_range(0.9, 1.2)
	var plan := [["walk", [N[gate], N["porte"], N["entree"]]], ["walk", _route("entree", "ponton")],
		["walk", [N["ponton"] + Vector3(randf_range(-0.4, 0.4), 0, 0.3)]], ["feed", randf_range(10.0, 25.0)],
		["walk", _route("ponton", "porte")], ["walk", [N[leave]]], ["leave"]]
	_add(p, plan)
	# un enfant l'accompagne parfois
	if randf() < 0.45:
		var k := _kid()
		k.position = p.position + Vector3(0.8, 0, 0.4)
		k.speed = p.speed
		var kp: Array = []
		for st in plan:
			if String(st[0]) == "walk":
				kp.append(["walk", _offset(st[1], Vector3(0.7, 0, 0.3))])
			elif String(st[0]) == "feed":
				kp.append(["look", float(st[1]), 0.0])
			else:
				kp.append(st)
		_add(k, kp)


func _v_dog(gate: String, leave: String) -> void:
	var p := _adult(randf() < 0.4)
	p.position = _start_pos(gate)
	p.speed = randf_range(1.0, 1.3)
	var plan := [["walk", [N[gate]]]]
	plan.append_array(_wander_plan(gate, leave, randi_range(4, 8)))
	_add(p, plan)
	_make_dog(p)


func _v_picnic(gate: String, leave: String) -> void:
	var free: Array = []
	for ti in TABLES.size():
		if not table_used.has(ti):
			free.append(ti)
	if free.is_empty():
		_v_stroll(gate, leave)
		return
	var ti: int = free[randi() % free.size()]
	table_used[ti] = true
	var tc: Vector3 = TABLES[ti][0]
	var tr: float = TABLES[ti][1]
	var al := _near_alley(tc.x)
	var dur := randf_range(60.0, 140.0)
	var members: Array = [_adult(false), _adult(true)]
	for k in randi_range(1, 2):
		members.append(_kid())
	var seats := [Vector3(-0.5, 0, -0.85), Vector3(0.5, 0, 0.85), Vector3(0.5, 0, -0.85), Vector3(-0.5, 0, 0.85)]
	var start := _start_pos(gate)
	for i in members.size():
		var p: Node3D = members[i]
		var o := Vector3(float(i % 2) * 0.8 - 0.4, 0, float(int(i / 2.0)) * 0.9)
		p.position = start + o
		p.speed = 0.95
		var ls: Vector3 = seats[i]
		var seat := tc + ls.rotated(Vector3.UP, tr)
		var face := tr + (0.0 if ls.z < 0.0 else PI)
		var plan := [["walk", _offset([N[gate], N["porte"], N["entree"]], o)], ["walk", _offset(_route("entree", al), o)],
			["walk", [seat + (seat - tc).normalized() * 0.6]], ["sit", seat, face, dur]]
		if i == 0:
			plan.append(["free_table", ti])
		plan.append_array([["walk", _offset([N[al]], o)], ["walk", _offset(_route(al, "porte"), o)], ["walk", [N[leave] + o]], ["leave"]])
		_add(p, plan)


func _v_kids(gate: String, leave: String) -> void:
	var parent := _adult(randf() < 0.7)
	parent.position = _start_pos(gate)
	parent.speed = 1.0
	var dur := randf_range(25.0, 50.0)
	var snow := _snowy()
	var watch := PLAY + Vector3(2.6, 0, -2.2)
	_add(parent, [["walk", [N[gate], N["porte"], N["entree"], N["carrefour"], N["f_o"], N["a1"], N["a2"]]], ["walk", [watch]],
		["look", dur + 2.0, atan2(PLAY.x - watch.x, PLAY.z - watch.z)],
		["walk", [N["a2"], N["a1"], N["f_o"], N["carrefour"], N["entree"], N["porte"], N[leave]]], ["leave"]])
	var kids: Array = []
	for k in randi_range(2, 3):
		var kd := _kid()
		kd.position = parent.position + Vector3(randf_range(-0.8, 0.8), 0, 0.6)
		kd.speed = 1.0
		var o := Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.5, 0.5))
		var a := _add(kd, [["walk", _offset([N[gate], N["porte"], N["entree"], N["carrefour"], N["f_o"], N["a1"], N["a2"]], o)],
			["walk", [PLAY + o]], ["snowman" if snow else "play", dur],
			["walk", [N["a2"], N["a1"], N["f_o"], N["carrefour"], N["entree"], N["porte"], N[leave]]], ["leave"]])
		kids.append(a)
	for a in kids:
		a.mates = kids


func _v_couple(gate: String, leave: String) -> void:
	var m := _adult(false)
	var w := _adult(true)
	var start := _start_pos(gate)
	m.position = start
	w.position = start + Vector3(0, 0, 0.55)
	m.speed = 0.85
	w.speed = 0.85
	var plan := [["walk", [N[gate], N["porte"], N["entree"]]], ["walk", _route("entree", "pont")], ["look", randf_range(8.0, 20.0), PI / 2.0]]
	var bench_x := 0.0
	var found := false
	for b in BENCHES:
		if not bench_used.has(b):
			bench_x = b
			found = true
	if found and randf() < 0.7:
		bench_used[bench_x] = true
		var al := _near_alley(bench_x)
		plan.append_array([["walk", _route("pont", al)], ["walk", [Vector3(bench_x, 0, 20.6)]], ["sit", Vector3(bench_x, 0, 21.3), PI, randf_range(20.0, 50.0)],
			["free_bench", bench_x], ["walk", _route(al, "porte")]])
	else:
		plan.append(["walk", _route("pont", "porte")])
	plan.append_array([["walk", [N[leave]]], ["leave"]])
	_add(m, plan)
	var wp: Array = []
	for st in plan:
		match String(st[0]):
			"walk":
				wp.append(["walk", _offset(st[1], Vector3(0.45, 0, 0.35))])
			"sit":
				wp.append(["sit", (st[1] as Vector3) + Vector3(0.55, 0, 0), st[2], st[3]])
			"free_bench":
				pass
			_:
				wp.append(st)
	_add(w, wp)


func _v_concert(gate: String, leave: String) -> void:
	var p := _adult(randf() < 0.5)
	p.position = _start_pos(gate)
	var ang := randf_range(-1.2, 1.2) - PI / 2.0
	var spot := KIOSK + Vector3(cos(ang), 0, sin(ang)) * randf_range(4.3, 6.0)
	_add(p, [["walk", [N[gate], N["porte"], N["entree"]]], ["walk", _route("entree", "kiosque")], ["walk", [spot]],
		["concert", randf_range(20.0, 60.0), atan2(KIOSK.x - spot.x, KIOSK.z - spot.z)],
		["walk", [N["kiosque"]]], ["walk", _route("kiosque", "porte")], ["walk", [N[leave]]], ["leave"]])


# ================================================================== CHAQUE VISITEUR, PAS À PAS

func _agent(a: Ag, gm: float) -> void:
	var p = a.p
	if not is_instance_valid(p):
		agents.erase(a)
		return
	var plan: Array = a.plan
	var i := int(a.i)
	if i >= 0 and i < plan.size():
		var st: Array = plan[i]
		match String(st[0]):
			"walk":
				if not p.path.is_empty():
					return
			"sit", "look", "feed", "concert":
				a.t = float(a.t) - gm
				if String(st[0]) == "feed":
					feeding = maxf(feeding, 2.0)
					p._arm.rotation.x = -0.9 + sin(Time.get_ticks_msec() * 0.006) * 0.5
				if float(a.t) > 0.0:
					# la pluie fait partir tout le monde un peu plus tôt
					if _wet() and String(st[0]) in ["sit", "look"]:
						a.t = float(a.t) - gm * 2.0
					return
				if String(st[0]) == "sit":
					p.sit(false)
			"play":
				a.t = float(a.t) - gm
				if float(a.t) > 0.0:
					_play(a)
					return
				p.speed = 1.0
			"snowman":
				a.t = float(a.t) - gm
				if float(a.t) > 0.0:
					_snowman_work(a, gm)
					return
	# l'étape suivante
	i += 1
	a.i = i
	if i >= plan.size():
		p.queue_free()
		agents.erase(a)
		return
	var nx: Array = plan[i]
	match String(nx[0]):
		"walk":
			p.go(nx[1])
		"sit":
			p.position = nx[1]
			p.rotation.y = float(nx[2])
			p.sit(true)
			a.t = float(nx[3])
		"look", "concert":
			p.rotation.y = float(nx[2])
			a.t = float(nx[1])
		"feed":
			p.rotation.y = 0.0
			a.t = float(nx[1])
		"play", "snowman":
			a.t = float(nx[1])
		"free_bench":
			bench_used.erase(float(nx[1]))
			_agent(a, 0.0)
		"free_table":
			table_used.erase(int(nx[1]))
			_agent(a, 0.0)
		"leave":
			p.queue_free()
			agents.erase(a)


func _play(a: Ag) -> void:
	# jeu du chat : celui qui « l'est » court après le plus proche ; quand il le touche, les rôles s'échangent
	var p = a.p
	if not p.path.is_empty():
		return
	var mates: Array = a.mates
	var chaser = null
	for m in mates:
		if m.it and is_instance_valid(m.p):
			chaser = m
	if chaser == null and not mates.is_empty():
		mates[0].it = true
		chaser = mates[0]
	p.speed = 2.4
	if is_same(chaser, a):
		var best = null
		var bd := 1e9
		for m in mates:
			if not is_same(m, a) and is_instance_valid(m.p):
				var d: float = (m.p as Node3D).position.distance_to(p.position)
				if d < bd:
					bd = d
					best = m
		if best != null:
			if bd < 0.6:
				a.it = false
				best.it = true
				p.go([PLAY + Vector3(randf_range(-2.2, 2.2), 0, randf_range(-1.8, 1.8))])
			else:
				p.speed = 2.6
				p.go([(best.p as Node3D).position])
	else:
		p.go([PLAY + Vector3(randf_range(-2.4, 2.4), 0, randf_range(-1.9, 1.9))])


func _snowman_work(a: Ag, gm: float) -> void:
	# les enfants roulent des boules et le bonhomme grandit ; il reste là jusqu'au dégel
	var p = a.p
	if snowman == null or not is_instance_valid(snowman):
		snowman = Node3D.new()
		snowman.position = PLAY
		snowman.scale = Vector3.ONE * 0.15
		root.add_child(snowman)
		var snow := P.mat(Color(0.95, 0.96, 1.0), 0.9)
		P.sphere(snowman, 0.55, Vector3(0, 0.45, 0), snow)
		P.sphere(snowman, 0.4, Vector3(0, 1.15, 0), snow)
		P.sphere(snowman, 0.28, Vector3(0, 1.65, 0), snow)
		var nose := P.cyl(snowman, 0.04, 0.22, Vector3(0, 1.67, 0.3), P.mat(Color(0.95, 0.5, 0.1), 0.7))
		nose.rotation.x = PI / 2.0
		P.cyl(snowman, 0.17, 0.3, Vector3(0, 1.97, 0), P.mat(Color(0.05, 0.05, 0.05), 0.6))
	snowman.scale = Vector3.ONE * minf(1.0, snowman.scale.x + gm * 0.012)
	if p.path.is_empty():
		var ang := randf() * TAU
		p.speed = 0.8
		p.go([PLAY + Vector3(cos(ang), 0, sin(ang)) * 1.0])


# ================================================================== LE CHIEN

func _make_dog(owner: Node3D) -> void:
	var d := Node3D.new()
	root.add_child(d)
	var fur: Material = P.mat([Color(0.45, 0.3, 0.18), Color(0.12, 0.1, 0.09), Color(0.85, 0.8, 0.7), Color(0.6, 0.45, 0.25)][randi() % 4], 0.9)
	var body := P.box(d, Vector3(0.18, 0.18, 0.5), Vector3(0, 0.32, 0), fur)
	body.name = "corps"
	P.box(d, Vector3(0.16, 0.16, 0.2), Vector3(0, 0.45, 0.3), fur)
	P.box(d, Vector3(0.08, 0.07, 0.1), Vector3(0, 0.42, 0.43), fur)
	for lx in [-0.06, 0.06]:
		for lz in [-0.18, 0.18]:
			var leg := P.box(d, Vector3(0.05, 0.24, 0.05), Vector3(lx, 0.12, lz), fur)
			leg.name = "patte"
	var tail := P.box(d, Vector3(0.04, 0.04, 0.2), Vector3(0, 0.42, -0.3), fur)
	tail.name = "queue"
	tail.rotation.x = -0.6
	d.position = owner.position + Vector3(0.8, 0, 0)
	dogs.append({"n": d, "owner": owner, "ang": randf() * TAU, "t": 0.0, "tgt": d.position, "sniff": 0.0})


func _dog(dg: Dictionary, dt: float, gm: float) -> void:
	var d: Node3D = dg["n"]
	var o = dg["owner"]
	if not is_instance_valid(o):
		d.queue_free()
		dogs.erase(dg)
		return
	var op: Vector3 = (o as Node3D).position
	dg["t"] = float(dg["t"]) - gm
	var walking: bool = not o.path.is_empty()
	if float(dg["sniff"]) > 0.0:
		dg["sniff"] = float(dg["sniff"]) - gm
	elif float(dg["t"]) <= 0.0:
		# il trotte autour de son maître, s'arrête renifler une touffe d'herbe, revient
		dg["t"] = randf_range(0.6, 2.0)
		var ang := randf() * TAU
		dg["tgt"] = op + Vector3(cos(ang), 0, sin(ang)) * (randf_range(0.8, 1.6) if walking else randf_range(1.0, 3.0))
		if randf() < 0.2:
			dg["sniff"] = randf_range(0.5, 1.5)
	var tgt: Vector3 = dg["tgt"]
	if walking:
		tgt = tgt.lerp(op + (o as Node3D).global_transform.basis.z * 1.0, 0.5)
	var to := tgt - d.position
	to.y = 0.0
	var dist := to.length()
	var leash := d.position.distance_to(op)
	var spd := 1.8 if leash < 3.5 else 3.2
	var tail := d.get_node_or_null("queue") as Node3D
	if tail != null:
		tail.rotation.y = sin(Time.get_ticks_msec() * 0.02) * 0.6
	if dist > 0.15 and float(dg["sniff"]) <= 0.0:
		var step := minf(dist, spd * dt)
		d.position += to / dist * step
		d.rotation.y = lerp_angle(d.rotation.y, atan2(to.x, to.z), minf(1.0, dt * 8.0))
		var ph := Time.get_ticks_msec() * 0.03
		var k := 0
		for c in d.get_children():
			if c.name.begins_with("patte"):
				(c as Node3D).rotation.x = sin(ph + k * PI) * 0.5
				k += 1


# ================================================================== CANARDS ET PIGEONS

func _duck_mesh(col: Color) -> Node3D:
	var d := Node3D.new()
	root.add_child(d)
	var m := P.mat(col, 0.8)
	var b := P.sphere(d, 0.16, Vector3.ZERO, m)
	b.scale = Vector3(1.0, 0.8, 1.5)
	P.sphere(d, 0.09, Vector3(0, 0.14, 0.18), m)
	P.box(d, Vector3(0.05, 0.03, 0.09), Vector3(0, 0.13, 0.28), P.mat(Color(0.95, 0.6, 0.15), 0.6))
	return d


func _lake_point() -> Vector3:
	var l: Array = LAKE[randi() % LAKE.size()]
	var ang := randf() * TAU
	var r := sqrt(randf()) * (float(l[2]) - 0.8)
	return Vector3(float(l[0]) + cos(ang) * r, 0.12, float(l[1]) + sin(ang) * r)


func _build_ducks() -> void:
	ducks = []
	var cols := [Color(0.95, 0.94, 0.9), Color(0.42, 0.32, 0.22), Color(0.42, 0.32, 0.22), Color(0.2, 0.4, 0.25), Color(0.95, 0.94, 0.9)]
	for i in cols.size():
		var d := _duck_mesh(cols[i])
		d.position = _lake_point()
		ducks.append({"n": d, "tgt": _lake_point(), "t": randf_range(0.0, 3.0)})
	# deux canetons qui suivent leur mère
	for k in 2:
		var c := _duck_mesh(Color(0.75, 0.68, 0.35))
		c.scale = Vector3.ONE * 0.5
		c.position = (ducks[1]["n"] as Node3D).position
		ducks.append({"n": c, "follow": ducks[1], "k": k})


func _build_pigeons() -> void:
	pigeons = []
	var grey := P.mat(Color(0.5, 0.52, 0.56), 0.8)
	for i in 9:
		var g := Node3D.new()
		root.add_child(g)
		var b := P.sphere(g, 0.09, Vector3(0, 0.09, 0), grey)
		b.scale = Vector3(0.8, 0.8, 1.3)
		P.sphere(g, 0.05, Vector3(0, 0.17, 0.09), grey)
		g.position = _pigeon_spot()
		g.rotation.y = randf() * TAU
		pigeons.append({"n": g, "state": "sol", "v": Vector3.ZERO, "t": 0.0})


func _pigeon_spot() -> Vector3:
	return Vector3(randf_range(-80.0, -56.0), 0.0, randf_range(19.2, 20.8)) if randf() < 0.75 else Vector3(-66.0, 0, 15.0) + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-1.5, 1.5))


func _animals(dt: float, gm: float) -> void:
	var frozen := _snowy()
	# les canards : promenade au hasard, ou tous vers le pain
	feeding = maxf(0.0, feeding - gm)
	for dk in ducks:
		var d: Node3D = dk["n"]
		d.visible = not frozen
		if frozen:
			continue
		var tgt: Vector3
		if dk.has("follow"):
			var mom: Node3D = dk["follow"]["n"]
			tgt = mom.position - mom.global_transform.basis.z * (0.45 + 0.3 * int(dk["k"]))
		else:
			dk["t"] = float(dk["t"]) - gm
			if feeding > 0.0:
				if float(dk["t"]) <= 0.0:
					dk["tgt"] = FEED + Vector3(randf_range(-1.2, 1.2), 0.02, randf_range(0.2, 1.6))
					dk["t"] = randf_range(1.0, 3.0)
			elif float(dk["t"]) <= 0.0 or d.position.distance_to(dk["tgt"]) < 0.2:
				dk["tgt"] = _lake_point()
				dk["t"] = randf_range(8.0, 30.0)
			tgt = dk["tgt"]
		var to := tgt - d.position
		to.y = 0.0
		var dist := to.length()
		if dist > 0.05:
			var sp := (0.7 if feeding > 0.0 else 0.25) * dt
			d.position += to / dist * minf(dist, sp)
			d.rotation.y = lerp_angle(d.rotation.y, atan2(to.x, to.z), minf(1.0, dt * 3.0))
		d.position.y = 0.12 + sin(Time.get_ticks_msec() * 0.003 + d.position.x) * 0.012
	# les pigeons : ils picorent, s'envolent quand quelqu'un approche, se reposent plus loin
	for pg in pigeons:
		var n: Node3D = pg["n"]
		n.visible = not _wet() and _hour() >= 6.0 and _hour() < 20.5
		match String(pg["state"]):
			"sol":
				n.rotation.x = 0.35 if fmod(Time.get_ticks_msec() * 0.002 + n.position.x, 1.0) < 0.3 else 0.0
				for a in agents:
					var ap = a.p
					if is_instance_valid(ap) and (ap as Node3D).position.distance_to(n.position) < 2.0:
						pg["state"] = "vol"
						pg["t"] = randf_range(1.2, 2.2)
						var away := n.position - (ap as Node3D).position
						away.y = 0.0
						pg["v"] = away.normalized() * randf_range(2.0, 3.0) + Vector3(0, 2.5, 0)
						pg["land"] = _pigeon_spot()
						break
				for dg in dogs:
					if (dg["n"] as Node3D).position.distance_to(n.position) < 2.5 and String(pg["state"]) == "sol":
						pg["state"] = "vol"
						pg["t"] = 1.5
						pg["v"] = Vector3(randf_range(-2, 2), 3.0, randf_range(-2, 2))
						pg["land"] = _pigeon_spot()
			"vol":
				pg["t"] = float(pg["t"]) - dt
				n.position += (pg["v"] as Vector3) * dt
				n.rotation.x = 0.0
				if float(pg["t"]) <= 0.0:
					pg["state"] = "retour"
			"retour":
				var land: Vector3 = pg["land"]
				var to2 := land + Vector3(0, 0, 0) - n.position
				var d2 := to2.length()
				if d2 < 0.15:
					n.position = land
					pg["state"] = "sol"
				else:
					n.position += to2 / d2 * minf(d2, 4.0 * dt)
					n.rotation.y = atan2(to2.x, to2.z)
	for dg in dogs.duplicate():
		_dog(dg, dt, gm)


# ================================================================== SAISONS : PATINEURS, BARQUE, FANFARE, RONDE

func _seasonal() -> void:
	var h := _hour()
	var s := String(main.season())
	# l'hiver, sur le lac gelé, l'après-midi
	var skate := _snowy() and h >= 10.0 and h < 18.0
	if skate and skaters.size() < 5 and randf() < 0.15:
		var sp := _adult(randf() < 0.5) if randf() < 0.7 else _kid()
		var l: Array = LAKE[0]
		skaters.append({"p": sp, "a": randf() * TAU, "r": randf_range(1.5, 4.5), "w": randf_range(0.25, 0.5) * (1.0 if randf() < 0.7 else -1.0),
			"c": Vector3(float(l[0]) + randf_range(-1.5, 1.5), 0.14, float(l[1]) + randf_range(-0.8, 0.8)), "t": randf_range(20.0, 60.0)})
	if not skate:
		for sk in skaters:
			if is_instance_valid(sk["p"]):
				(sk["p"] as Node3D).queue_free()
		skaters = []
	if not _snowy() and snowman != null and is_instance_valid(snowman):
		snowman.queue_free()                  # le dégel
		snowman = null
	# la barque : l'après-midi des beaux jours
	var row := (s in ["été", "printemps"]) and not _wet() and h >= 13.0 and h < 19.0
	if row and boat == null:
		_make_boat()
	elif not row and boat != null:
		boat.queue_free()
		boat = null
	# la fanfare : le dimanche d'été, de 15 h à 18 h
	var music := _sunday() and (s == "été") and not _wet() and h >= 15.0 and h < 18.0
	if music and band.is_empty():
		for k in 5:
			var ang := k * TAU / 5.0
			var mu := _person("passant", Color(0.55, 0.12, 0.12), "cap")
			mu.position = KIOSK + Vector3(cos(ang) * 1.6, 0.6, sin(ang) * 1.6)
			mu.rotation.y = atan2(-cos(ang), -sin(ang)) + PI
			var horn := P.cyl(mu, 0.07, 0.35, Vector3(0, 1.25, 0.25), P.metal(Color(0.85, 0.7, 0.3), 0.3), 0.03)
			horn.rotation.x = PI / 2.0
			band.append(mu)
	elif not music and not band.is_empty():
		for mu in band:
			if is_instance_valid(mu):
				mu.queue_free()
		band = []
	for k2 in band.size():
		var mu2: Node3D = band[k2]
		if is_instance_valid(mu2):
			mu2.position.y = 0.6 + absf(sin(Time.get_ticks_msec() * 0.004 + k2)) * 0.04
	# la ronde du soir : un agent traverse le parc avec sa lampe
	var day := int(main.day)
	if h >= 21.0 and h < 22.0 and cop_day != day:
		cop_day = day
		var cop := _person("flic", Color(0.12, 0.17, 0.3), "fedora")
		cop.position = N["rue_e"]
		cop.speed = 0.9
		P.light(cop, Vector3(0.3, 1.0, 0.4), 4.0, Color(1.0, 0.85, 0.55), 0.8)
		_add(cop, [["walk", [N["porte"], N["entree"]]], ["walk", _route("entree", "a7")], ["look", 3.0, PI / 2.0], ["walk", _route("a7", "pont")],
			["look", 2.0, 0.0], ["walk", _route("pont", "porte")], ["walk", [N["rue_o"]]], ["leave"]])


func _skate(dt: float) -> void:
	for sk in skaters.duplicate():
		var p = sk["p"]
		if not is_instance_valid(p):
			skaters.erase(sk)
			continue
		sk["a"] = float(sk["a"]) + float(sk["w"]) * dt
		var a := float(sk["a"])
		var c: Vector3 = sk["c"]
		var r := float(sk["r"])
		(p as Node3D).position = c + Vector3(cos(a) * r, 0, sin(a) * r * 0.7)
		var tang := Vector3(-sin(a), 0, cos(a) * 0.7) * signf(float(sk["w"]))
		(p as Node3D).rotation.y = atan2(tang.x, tang.z)
		# une glissade : jambes écartées qui alternent doucement
		p._leg_l.rotation.x = sin(a * 3.0) * 0.35
		p._leg_r.rotation.x = -sin(a * 3.0) * 0.35
		p._body.rotation.z = sin(a * 3.0) * 0.08


func _make_boat() -> void:
	boat = Node3D.new()
	root.add_child(boat)
	var wood := P.mat(Color(0.5, 0.33, 0.2), 0.8)
	P.box(boat, Vector3(0.9, 0.28, 2.2), Vector3(0, 0.12, 0), wood)
	P.box(boat, Vector3(0.7, 0.06, 1.9), Vector3(0, 0.26, 0), P.mat(Color(0.32, 0.2, 0.12), 0.8))
	var rower := _person("passant", COATS_M[randi() % COATS_M.size()], "none")
	root.remove_child(rower)
	boat.add_child(rower)
	rower.position = Vector3(0, 0.05, -0.2)
	rower.rotation.y = PI
	rower.sit(true)
	if randf() < 0.6:
		var lady := _person("hotesse", COATS_F[randi() % COATS_F.size()], "none")
		root.remove_child(lady)
		boat.add_child(lady)
		lady.position = Vector3(0, 0.05, 0.6)
		lady.sit(true)
		# une ombrelle
		P.cyl(lady, 0.012, 0.8, Vector3(0.15, 1.5, 0), P.mat(Color(0.3, 0.2, 0.1), 0.8))
		P.cyl(lady, 0.45, 0.12, Vector3(0.15, 1.92, 0), P.mat(Color(0.95, 0.9, 0.85), 0.9), 0.02)
	for sx in [-1.0, 1.0]:
		var oar := P.box(boat, Vector3(1.4, 0.04, 0.08), Vector3(sx * 0.75, 0.32, -0.1), P.mat(Color(0.32, 0.2, 0.12), 0.8))
		oar.name = "rame"
	boat.set_meta("rower", rower)
	boat_t = randf() * TAU


func _row(dt: float) -> void:
	if boat == null or not is_instance_valid(boat):
		return
	boat_t += dt * 0.06
	var c := Vector3(-84.0, 0.06, 30.0)
	boat.position = c + Vector3(cos(boat_t) * 4.6, 0, sin(boat_t) * 2.6)
	var tang := Vector3(-sin(boat_t) * 4.6, 0, cos(boat_t) * 2.6)
	boat.rotation.y = atan2(tang.x, tang.z)
	var stroke := sin(Time.get_ticks_msec() * 0.003)
	for o in boat.get_children():
		if o.name.begins_with("rame"):
			(o as Node3D).rotation.y = stroke * 0.5 * signf((o as Node3D).position.x)
	var rw = boat.get_meta("rower")
	if is_instance_valid(rw):
		rw._arm.rotation.x = -1.2 + stroke * 0.4
		rw._arm2.rotation.x = -1.2 + stroke * 0.4
