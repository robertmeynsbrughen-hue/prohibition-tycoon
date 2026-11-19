extends Node
## Les courses-poursuites mises en scène : le fuyard traverse le quartier (State Street, Maxwell, la ruelle,
## la rue du Dock, Kinzie, Lakeside), la police aux trousses, et tout se termine quelque part :
##   - « pit » : la voiture de tête le pousse au pare-chocs arrière, il part en tête-à-queue, sort mains en l'air ;
##   - « fusillade » : bandits contre policiers. Devant un bâtiment gardé par tes hommes, ils aident la police ;
##     les deux agents de la protection, en faction devant Joe's, aussi ;
##   - « defense » : c'est un de tes hommes qui est suivi et il finit devant tes gardes : eux le défendent ;
##   - « pardon » : c'est un de tes hommes et tu paies la protection : les flics le reconnaissent, s'excusent et s'en vont ;
##   - « fuite » : il les sème.
## Le journal sort après la scène, avec le nom de la rue et le bilan s'il y a eu du sang.

const P := preload("res://scripts/props.gd")
const E := preload("res://scripts/empire_data.gd")
const PERSON := preload("res://scripts/person.gd")

# le réseau des rues (x, z des axes de chaussée)
const NODES := {
	"W": Vector2(-112.0, 6.2), "L": Vector2(-47.6, 6.2), "X": Vector2(-17.0, 6.2), "E": Vector2(58.0, 6.2),
	"LW": Vector2(-112.0, 40.4), "LL": Vector2(-47.6, 40.4),
	"R": Vector2(-17.0, -28.0), "K": Vector2(-17.0, -74.0),
	"RD": Vector2(59.6, -28.0), "KD": Vector2(59.6, -74.0), "KE": Vector2(64.5, -74.0),
}
# [de, à, nom pour le titre, « où » dans l'article, demi-écart entre les deux files, demi-largeur de la chaussée]
const EDGES := [
	["W", "L", "STATE STREET", "sur State Street", 0.8, 3.8], ["L", "X", "STATE STREET", "sur State Street", 0.8, 3.8], ["X", "E", "STATE STREET", "sur State Street", 0.8, 3.8],
	["L", "LL", "LA RUE DE LIAISON", "dans la rue de liaison, près du parc", 1.4, 2.9], ["LL", "LW", "LAKESIDE AVENUE", "sur Lakeside Avenue, devant les pavillons", 1.5, 3.0],
	["X", "R", "MAXWELL STREET", "sur Maxwell Street", 1.5, 3.0], ["R", "K", "MAXWELL STREET", "sur Maxwell Street, côté usines", 1.5, 3.0],
	["R", "RD", "LA RUELLE O'LEARY", "dans la ruelle O'Leary", 1.5, 3.0], ["RD", "KD", "LA RUE DU DOCK", "dans la rue du Dock", 1.5, 3.0],
	["K", "KD", "KINZIE STREET", "sur Kinzie Street", 1.8, 4.0], ["KD", "KE", "KINZIE STREET", "au fond du cul-de-sac de Kinzie Street", 1.8, 4.0],
]
const SIDEWALK := 1.4         # les gens peuvent aller jusque-là au-delà de la chaussée (le trottoir), pas plus loin
const ENTRIES := ["W", "E", "LW"]
const V_MAX := 15.0
const COP_COAT := Color(0.12, 0.17, 0.3)
const COP_HAT := Color(0.1, 0.12, 0.2)

var main
var emp
var active := false
var kind := ""              # civil, rival, mien
var rival := ""
var man: Dictionary = {}
var ending := ""            # pit, fusillade, defense, pardon, fuite
var follow := false
var saved_cam := Vector3.ZERO
var phase := ""
var t := 0.0
var acc := 0.0

# le tracé
var pts: Array = []         # Vector2
var cum: Array = []         # longueur cumulée
var offs: Array = []        # demi-écart des files au point
var hws: Array = []         # demi-largeur de la chaussée au point
var total := 0.0            # là où le fuyard s'arrête
var path_len := 0.0         # le tracé continue un peu au-delà (pour repartir)
var fleeing: Array = []     # piétons qui fuient : {node, pos, path, speed, dir, t}
var end_edge: Array = []

# les véhicules : {node, s, lat, v, cop, gap, free (hors tracé), pos (Vector2), vel, w, yaw_off}
var cars: Array = []
var thief: Dictionary = {}
var people: Array = []
var gang: Array = []        # le camp du fuyard (personnes)
var police: Array = []      # le camp de la police
var helpers: Array = []     # [personne, camp, rotation d'origine, arme d'origine, est un garde à moi]
var falls: Array = []
var dead_cops := 0
var dead_gang := 0
var dead_mine := 0          # tes gardes tombés
var gang_n := 0
var police_won := true
var helped := ""            # "" | "police" (tes gardes ou les agents ont aidé la police) | "gang" (tes gardes ont défendu ton homme)
var cop_guards_helped := false
var bubble: Label3D
var hidden_veh: Array = []  # véhicules de la circulation escamotés autour de la scène, réaffichés à la fin
var clear_t := 0.0
var news: Array = []        # [titre, texte] : la Une sort quand la scène est finie


func setup(m, e) -> void:
	main = m
	emp = e


func busy() -> bool:
	return active


## les voitures de la scène, pour que la circulation s'arrête derrière
func vehicles() -> Array:
	var out: Array = []
	for c in cars:
		if is_instance_valid(c["node"]):
			out.append(c["node"])
	return out


## un véhicule de la circulation près de la poursuite se range et attend que ça passe
func yield_near(n: Node3D) -> bool:
	if not active or phase == "fade":
		return false
	for c in cars:
		var cn: Node3D = c["node"]
		if cn == n:
			return false
	for c in cars:
		var cn2: Node3D = c["node"]
		if is_instance_valid(cn2) and cn2.position.distance_to(n.position) < 22.0:
			return true
	return false


# ================================================================== lancement

## kind : civil (un voleur), rival (un homme d'une famille rivale), mien (un de tes hommes : m) ; false si la scène ne peut pas se jouer
func start(k: String, r := "", m := {}) -> bool:
	if active or main.level0 == null or int(main.view_level) != 0 or bool(main.in_title) or bool(main.street_closed):
		return false
	kind = k
	rival = r
	man = m
	helped = ""
	cop_guards_helped = false
	dead_cops = 0
	dead_gang = 0
	dead_mine = 0
	police_won = true
	falls = []
	gang = []
	police = []
	helpers = []
	people = []
	cars = []
	# comment ça va finir
	var spots := _guard_spots()
	var at_spot := false
	if kind == "mien":
		if bool(main.police_prot()):
			ending = "pardon"
		elif not spots.is_empty() and randf() < 0.6:
			ending = "defense"
			at_spot = true
		else:
			ending = "pit" if randf() < 0.55 else "fuite"
	else:
		ending = "fusillade" if randf() < (0.5 if kind == "rival" else 0.3) else "pit"
		at_spot = not spots.is_empty() and randf() < 0.35
	var ok := false
	for attempt in 8:
		if ending == "fuite":
			ok = _route_escape()
		elif at_spot:
			ok = _route_to_spot(spots[randi() % spots.size()])
		else:
			ok = _route_random()
		if ok:
			break
	if not ok:
		return false
	_spawn_cars()
	active = true
	phase = "drive"
	t = 0.0
	main.play_sfx("siren", -8.0)
	var where := String(_edge_at(0.0)[3])
	if kind == "civil":
		main.notif("histoire", "🚨", "Course-poursuite", "Un fuyard, la police aux trousses, %s." % where, "Suivre", func(): _follow_on())
	else:
		_follow_on()
		var who := "Un homme de %s" % _rival_name() if kind == "rival" else String(man.get("nom", "Ton homme"))
		main.notif("alerte" if kind == "mien" else "histoire", "🚨", "Course-poursuite", "%s, la police aux trousses, %s." % [who, where])
	return true


func _rival_name() -> String:
	if rival == "" or not E.RIVALS.has(rival):
		return "la pègre"
	return String(E.RIVALS[rival]["nom"])


func _follow_on() -> void:
	if follow or not active:
		return
	follow = true
	saved_cam = main.cam_pivot.position


## là où tes hommes (ou les deux agents de la protection) montent la garde le long de State Street
func _guard_spots() -> Array:
	var out: Array = []
	for g in _my_guards() + _cop_guards():
		var p: Vector3 = (g as Node3D).global_position
		if p.x > -44.0 and p.x < 55.0 and absf(p.z - 6.2) < 9.0:
			out.append(p)
	return out


func _my_guards() -> Array:
	var out: Array = []
	for g in main.guards + main.extra_guards:
		if g != null and is_instance_valid(g) and (g as Node3D).is_visible_in_tree():
			out.append(g)
	return out


func _cop_guards() -> Array:
	var out: Array = []
	for g in main.police_guards:
		if g != null and is_instance_valid(g) and (g as Node3D).is_visible_in_tree():
			out.append(g)
	return out


# ================================================================== tracés

func _neighbors(n: String) -> Array:
	var out: Array = []
	for e in EDGES:
		if e[0] == n:
			out.append(e[1])
		elif e[1] == n:
			out.append(e[0])
	return out


func _edge(a: String, b: String) -> Array:
	for e in EDGES:
		if (e[0] == a and e[1] == b) or (e[0] == b and e[1] == a):
			return e
	return []


## plus court chemin (en nombre de rues) de a vers b sans passer par « avoid »
func _bfs(a: String, b: String, avoid: String) -> Array:
	var prev := {a: ""}
	var q: Array = [a]
	while not q.is_empty():
		var n: String = q.pop_front()
		if n == b:
			var path: Array = []
			var c := n
			while c != "":
				path.push_front(c)
				c = String(prev[c])
			return path
		var nb := _neighbors(n)
		nb.shuffle()
		for x in nb:
			if not prev.has(x) and x != avoid:
				prev[x] = n
				q.append(x)
	return []


func _entries_shuffled() -> Array:
	var es: Array = ENTRIES.duplicate()
	es.shuffle()
	return es


## arrivée sur la rue a→b, arrêt à la fraction f
func _route_to(a: String, b: String, f: float) -> bool:
	for en in _entries_shuffled():
		if en == b:
			continue
		var path := _bfs(en, a, b)
		if path.is_empty():
			continue
		var raw: Array = []
		for n in path:
			raw.append(NODES[n])
		var pa: Vector2 = NODES[a]
		var pb: Vector2 = NODES[b]
		raw.append(pa.lerp(pb, f))
		var ln := 0.0
		for i in range(1, raw.size()):
			ln += (raw[i] as Vector2).distance_to(raw[i - 1])
		if ln < 60.0:
			continue
		var names: Array = []
		for i in range(1, path.size()):
			names.append(_edge(path[i - 1], path[i]))
		names.append(_edge(a, b))
		end_edge = _edge(a, b)
		_build_path(raw, names, pb)
		return true
	return false


func _route_random() -> bool:
	var e: Array = EDGES[randi() % EDGES.size()]
	var flip := randf() < 0.5
	var a: String = e[1] if flip else e[0]
	var b: String = e[0] if flip else e[1]
	var f := randf_range(0.35, 0.75)
	if b == "KE":
		f = 0.85
	elif a == "KE":
		return false
	if ENTRIES.has(b) and f > 0.6:
		f = 0.5
	if (NODES[a] as Vector2).distance_to(NODES[b]) * f < 14.0:
		return false
	return _route_to(a, b, f)


func _route_to_spot(p: Vector3) -> bool:
	for e in EDGES:
		var a: Vector2 = NODES[e[0]]
		var b: Vector2 = NODES[e[1]]
		if absf(a.y - 6.2) > 0.1 or absf(b.y - 6.2) > 0.1:
			continue
		var lo := minf(a.x, b.x)
		var hi := maxf(a.x, b.x)
		if p.x < lo + 3.0 or p.x > hi - 3.0:
			continue
		var flip := randf() < 0.5
		var na: String = e[1] if flip else e[0]
		var nb: String = e[0] if flip else e[1]
		var pa: Vector2 = NODES[na]
		var pb: Vector2 = NODES[nb]
		var f := (p.x - pa.x) / (pb.x - pa.x)
		if _route_to(na, nb, f):
			return true
		return _route_to(nb, na, 1.0 - f)
	return false


func _route_escape() -> bool:
	var es := _entries_shuffled()
	var a: String = es[0]
	var b: String = es[1]
	var path := _bfs(a, b, "")
	if path.size() < 3:
		return false
	var raw: Array = []
	var names: Array = []
	for i in path.size():
		raw.append(NODES[path[i]])
		if i > 0:
			names.append(_edge(path[i - 1], path[i]))
	end_edge = names[names.size() - 1]
	_build_path(raw, names)
	return true


## courbes de Bézier dans les virages, échantillonnées tous les ~1,5 m
func _build_path(raw: Array, names: Array, ext_to = null) -> void:
	pts = []
	offs = []
	hws = []
	var seg_names: Array = []
	for i in raw.size() - 1:
		var a: Vector2 = raw[i]
		var b: Vector2 = raw[i + 1]
		var ln := a.distance_to(b)
		var d := (b - a) / ln
		var r_in := 0.0 if i == 0 else minf(6.0, ln * 0.45)
		var r_out := 0.0 if i == raw.size() - 2 else minf(6.0, ln * 0.45)
		var off: float = float(names[i][4])
		var n := maxi(2, int((ln - r_in - r_out) / 1.5))
		for k in n + 1:
			var q := a + d * (r_in + (ln - r_in - r_out) * float(k) / float(n))
			pts.append(q)
			offs.append(off)
			hws.append(float(names[i][5]))
			seg_names.append(names[i])
		if r_out > 0.0:
			var c: Vector2 = raw[i + 1]
			var nxt: Vector2 = raw[i + 2]
			var d2 := (nxt - c).normalized()
			var r2 := minf(6.0, c.distance_to(nxt) * 0.45)
			var s0 := c - d * r_out
			var e0 := c + d2 * r2
			for k in range(1, 6):
				var u := float(k) / 6.0
				pts.append(s0.lerp(c, u).lerp(c.lerp(e0, u), u))
				offs.append(lerpf(off, float(names[i + 1][4]), u))
				hws.append(maxf(float(names[i][5]), float(names[i + 1][5])) + 1.5)
				seg_names.append(names[i])
	cum = [0.0]
	for i in range(1, pts.size()):
		cum.append(float(cum[i - 1]) + (pts[i] as Vector2).distance_to(pts[i - 1]))
	total = float(cum[cum.size() - 1])
	# le prolongement jusqu'au bout de la rue, pour repartir
	if ext_to != null:
		var last: Vector2 = pts[pts.size() - 1]
		var tip: Vector2 = ext_to
		var ln2 := last.distance_to(tip)
		var lastname: Array = names[names.size() - 1]
		var k2 := 1
		while float(k2) * 1.5 < ln2 - 2.0:
			pts.append(last.lerp(tip, float(k2) * 1.5 / ln2))
			offs.append(float(lastname[4]))
			hws.append(float(lastname[5]))
			seg_names.append(lastname)
			cum.append(float(cum[cum.size() - 1]) + 1.5)
			k2 += 1
	path_len = float(cum[cum.size() - 1])
	set_meta("names", seg_names)


func _idx(s: float) -> int:
	s = clampf(s, 0.0, path_len)
	var lo := 0
	var hi := cum.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if float(cum[mid]) <= s:
			lo = mid
		else:
			hi = mid
	return lo


## [position (x, z), direction, demi-écart des files]
func _at(s: float) -> Array:
	var i := _idx(s)
	var j := mini(i + 1, pts.size() - 1)
	var a: Vector2 = pts[i]
	var b: Vector2 = pts[j]
	var seg := maxf(0.001, float(cum[j]) - float(cum[i]))
	var u := clampf((s - float(cum[i])) / seg, 0.0, 1.0)
	var d := (b - a).normalized() if j != i else (a - (pts[i - 1] as Vector2)).normalized()
	return [a.lerp(b, u), d, lerpf(float(offs[i]), float(offs[j]), u)]


func _edge_at(s: float) -> Array:
	var nm: Array = get_meta("names", [])
	if nm.is_empty():
		return ["STATE STREET", "STATE STREET", "STATE STREET", "sur State Street", 0.8]
	return nm[clampi(_idx(s), 0, nm.size() - 1)]


## le point du tracé le plus proche : [indice, point, direction, décalage latéral, abscisse le long]
func _nearest(p: Vector3) -> Array:
	var q := Vector2(p.x, p.z)
	var bi := 0
	var bd := INF
	for i in pts.size():
		var d2 := q.distance_squared_to(pts[i])
		if d2 < bd:
			bd = d2
			bi = i
	var a: Vector2 = pts[maxi(0, bi - 1)]
	var b: Vector2 = pts[mini(pts.size() - 1, bi + 1)]
	var d := (b - a).normalized()
	var right := Vector2(-d.y, d.x)
	var rel := q - (pts[bi] as Vector2)
	return [bi, pts[bi], d, rel.dot(right), rel.dot(d)]


## ramène un point sur la chaussée (margin < 0 : en retrait des trottoirs, pour une voiture)
## ou au plus sur le trottoir (margin = SIDEWALK, pour quelqu'un à pied) : jamais dans un bâtiment
func _keep(p: Vector3, margin: float) -> Vector3:
	if pts.is_empty():
		return p
	var n := _nearest(p)
	var c: Vector2 = n[1]
	var d: Vector2 = n[2]
	var right := Vector2(-d.y, d.x)
	var lim := maxf(0.3, float(hws[int(n[0])]) + margin)
	var perp := clampf(float(n[3]), -lim, lim)
	var q := c + d * float(n[4]) + right * perp
	return Vector3(q.x, p.y, q.y)


func _curvy(s: float) -> bool:
	var d0: Vector2 = _at(s)[1]
	var d1: Vector2 = _at(s + 9.0)[1]
	return d0.dot(d1) < 0.85


# ================================================================== les voitures

func _spawn_cars() -> void:
	var a0 := _at(0.0)
	var p0: Vector2 = a0[0]
	var col: Color = main.civilian_traffic_color() if kind == "civil" else [Color(0.05, 0.05, 0.05), Color(0.08, 0.06, 0.05), Color(0.1, 0.1, 0.12)][randi() % 3]
	var tn: Node3D = main.street_car(main.street_model(), main.level0, Vector3(p0.x, 0, p0.y), 0.0, col)
	main.car_lights(tn)
	thief = {"node": tn, "s": 0.0, "lat": 1.0, "v": 0.0, "cop": false, "gap": 0.0, "free": false}
	cars.append(thief)
	var ncop := 2 if (kind != "civil" or randf() < 0.5) else 1
	for i in ncop:
		var cn: Node3D = main.make_police_car(main.level0, Vector3(p0.x, 0, p0.y), 0.0)
		main.car_lights(cn)
		cars.append({"node": cn, "s": -10.0 - 8.0 * i, "lat": 1.0, "v": 0.0, "cop": true, "gap": 10.0 + 7.5 * i, "free": false})
	for c in cars:
		_place(c, 0.0)
		(c["node"] as Node3D).visible = float(c["s"]) >= 0.0


func _place(c: Dictionary, dt: float) -> void:
	var n: Node3D = c["node"]
	if not is_instance_valid(n):
		return
	var old := n.position
	if bool(c["free"]):
		var pp: Vector2 = c["pos"]
		n.position = Vector3(pp.x, 0, pp.y)
		n.rotation.y += float(c["w"]) * dt
		return
	var s := maxf(0.0, float(c["s"]))
	var a := _at(s)
	var p: Vector2 = a[0]
	var d: Vector2 = a[1]
	var right := Vector2(-d.y, d.x)
	var q := p + right * float(a[2]) * float(c["lat"])
	n.position = Vector3(q.x, 0, q.y)
	var mv := n.position - old
	mv.y = 0.0
	var yaw := atan2(-d.y, d.x)
	if mv.length() > 0.02:
		yaw = atan2(-mv.z, mv.x)
	yaw += float(c.get("yaw_off", 0.0))
	if dt <= 0.0:
		n.rotation.y = yaw
	else:
		n.rotation.y = lerp_angle(n.rotation.y, yaw, minf(1.0, dt * 8.0))
	if dt > 0.0:
		P.spin_wheels(n, mv.length())


## voie : sa file (1), ou celle d'en face (-1) pour doubler un véhicule arrêté devant
func _steer(c: Dictionary, dt: float) -> void:
	var want := 1.0
	var n: Node3D = c["node"]
	var fwd := n.global_transform.basis.x
	fwd.y = 0.0
	for m in main._veh_list():
		if m == n or not is_instance_valid(m) or _is_scene_car(m):
			continue
		var rel: Vector3 = (m as Node3D).position - n.position
		rel.y = 0.0
		var ahead := rel.dot(fwd.normalized())
		if ahead > 0.0 and ahead < 18.0 and (rel - fwd.normalized() * ahead).length() < 1.6:
			want = -1.0
			break
	c["lat"] = move_toward(float(c["lat"]), want, dt * 2.2)


func _is_scene_car(m) -> bool:
	for c in cars:
		if c["node"] == m:
			return true
	return false


# ================================================================== le déroulé

func _process(delta: float) -> void:
	if not active:
		return
	if main.level0 == null or not is_instance_valid(thief.get("node")):
		_cleanup()
		return
	var dt: float = delta if float(main.speed_mult) > 0.0 else 0.0
	if dt <= 0.0:
		return
	t += dt
	for c in cars:
		if bool(c["cop"]) and phase != "leave" and phase != "fade":
			main._route_siren({"node": c["node"], "siren": true})
	# la scène reste dégagée : ce qui s'en approche est escamoté
	if phase in ["spin", "stop", "arrest", "pardon", "fight", "after"]:
		clear_t -= dt
		if clear_t <= 0.0:
			clear_t = 0.4
			_clear_traffic()
			_scare_peds()
	elif phase == "drive" and ending != "fuite" and float(thief.get("s", 0.0)) > total - 35.0:
		clear_t -= dt
		if clear_t <= 0.0:
			clear_t = 0.4
			_clear_traffic(18.0, true)
			_scare_peds()
	for f in fleeing:
		var fn = f["node"]
		if fn != null and is_instance_valid(fn) and (fn as Node3D).visible:
			f["t"] = float(f["t"]) + dt
			if float(f["t"]) > 2.6:
				(fn as Node3D).visible = false          # hors de vue : il attend que ça se calme
				fn.speed = 0.0
	match phase:
		"drive":
			_drive(dt)
		"spin":
			_spin(dt)
		"stop":
			_stopping(dt)
		"arrest", "pardon":
			_scene_hands(dt)
		"fight":
			_fight(dt)
		"after":
			_after(dt)
		"leave":
			_leave(dt)
		"fade":
			_fade(dt)
	if follow and is_instance_valid(thief.get("node")):
		var tp: Vector3 = (thief["node"] as Node3D).position
		var pv: Vector3 = main.cam_pivot.position
		main.cam_pivot.position = pv.lerp(Vector3(tp.x, pv.y, tp.z), minf(1.0, dt * 3.0))


func _drive(dt: float) -> void:
	var s_t := float(thief["s"])
	var brake_at := total - (0.0 if ending == "fuite" else 2.0)
	# le fuyard : à fond dans les lignes droites, il ralentit dans les virages et freine à la fin
	var vt := V_MAX * (0.6 if _curvy(s_t) else 1.0)
	if ending != "fuite":
		vt = minf(vt, sqrt(maxf(0.0, 2.0 * 11.0 * (brake_at - s_t))))
	thief["v"] = move_toward(float(thief["v"]), vt, dt * 9.0)
	thief["s"] = s_t + float(thief["v"]) * dt
	_steer(thief, dt)
	var pit_zone := ending == "pit" and s_t > total - 60.0
	for c in cars:
		if not bool(c["cop"]):
			continue
		var gap := float(c["gap"])
		if pit_zone and is_same(c, cars[1]):
			gap = 3.2
		var target := float(thief["s"]) - gap
		var v := float(thief["v"]) + (float(target) - float(c["s"])) * 1.6
		if ending != "fuite":
			var stop_s := total - 6.5 - (float(c["gap"]) - 10.0)
			v = minf(v, sqrt(maxf(0.0, 2.0 * 11.0 * (stop_s - float(c["s"])))))
		c["v"] = clampf(v, 0.0, V_MAX * 1.25)
		c["s"] = float(c["s"]) + float(c["v"]) * dt
		(c["node"] as Node3D).visible = float(c["s"]) >= 0.0
		if pit_zone and is_same(c, cars[1]):
			c["lat"] = move_toward(float(c["lat"]), float(thief["lat"]) - 0.9, dt * 1.5)
		else:
			_steer(c, dt)
	for c in cars:
		_place(c, dt)
	# la manœuvre : contact pare-chocs contre aile arrière, tête-à-queue
	if pit_zone and float(cars[1]["s"]) > float(thief["s"]) - 3.6 and float(thief["v"]) > 5.0:
		var n: Node3D = thief["node"]
		var d: Vector2 = _at(float(thief["s"]))[1]
		thief["free"] = true
		thief["pos"] = Vector2(n.position.x, n.position.z)
		thief["vel"] = d * float(thief["v"]) + Vector2(-d.y, d.x) * 2.5
		thief["w"] = 3.4
		main.play_sfx("brake", -2.0)
		phase = "spin"
		t = 0.0
		_clear_traffic()
		return
	if ending == "fuite" and float(thief["s"]) >= total - 0.5:
		phase = "fade"
		t = 0.0
		_resolve()
		return
	if ending != "fuite" and float(thief["s"]) >= brake_at - 1.0 and float(thief["v"]) < 0.6:
		main.play_sfx("brake", -4.0)
		phase = "stop"
		t = 0.0
		_clear_traffic()


func _spin(dt: float) -> void:
	var vel: Vector2 = thief["vel"]
	vel = vel.move_toward(Vector2.ZERO, dt * 11.0)
	thief["vel"] = vel
	var np: Vector2 = (thief["pos"] as Vector2) + vel * dt
	var kp := _keep(Vector3(np.x, 0, np.y), -1.0)
	if Vector2(kp.x, kp.z).distance_to(np) > 0.01:
		thief["vel"] = vel * 0.4                    # il tape le trottoir : il s'arrête là
		thief["w"] = float(thief["w"]) * 0.6
	thief["pos"] = Vector2(kp.x, kp.z)
	thief["w"] = move_toward(float(thief["w"]), 0.0, dt * 2.6)
	_place(thief, dt)
	# les policiers freinent derrière, la voiture de tête un peu en travers
	for c in cars:
		if bool(c["cop"]):
			c["v"] = move_toward(float(c["v"]), 0.0, dt * 12.0)
			c["s"] = float(c["s"]) + float(c["v"]) * dt
			c["yaw_off"] = move_toward(float(c.get("yaw_off", 0.0)), 0.35 if is_same(c, cars[1]) else -0.2, dt * 0.6)
			_place(c, dt)
	if vel.length() < 0.2 and absf(float(thief["w"])) < 0.2 and float(cars[1]["v"]) < 0.3:
		phase = "stop"
		t = 0.0


func _stopping(dt: float) -> void:
	# les voitures arrêtées, les portières s'ouvrent
	for c in cars:
		if bool(c["cop"]) and not bool(c["free"]):
			c["v"] = move_toward(float(c["v"]), 0.0, dt * 12.0)
			c["s"] = float(c["s"]) + float(c["v"]) * dt
			if ending in ["fusillade", "defense"]:
				c["yaw_off"] = move_toward(float(c.get("yaw_off", 0.0)), 0.5 if is_same(c, cars[1]) else -0.45, dt * 1.2)
			_place(c, dt)
	if t < 0.7:
		return
	_spawn_people()
	t = 0.0
	match ending:
		"pit":
			phase = "arrest"
		"pardon":
			phase = "pardon"
		_:
			phase = "fight"
			main.play_sfx("burst")


# ================================================================== les gens sortent

func _person(k: String, coat: Color, hat: Color, pos: Vector3, gun: String):
	var g = PERSON.new()
	main.level0.add_child(g)
	g.setup(main, k, coat, hat, "fedora")
	g.state = "scene"
	g.speed = 2.4
	g.position = pos
	if gun != "":
		g.set_weapon(gun)
	people.append(g)
	return g


func _face(g, to: Vector3) -> void:
	if g == null or not is_instance_valid(g):
		return
	var d: Vector3 = to - (g as Node3D).global_position
	if Vector2(d.x, d.z).length() > 0.05:
		(g as Node3D).global_rotation.y = atan2(d.x, d.z)


func _side(c: Dictionary, sgn: float, along := 0.3) -> Vector3:
	var n: Node3D = c["node"]
	return _keep(n.to_global(Vector3(along, 0, 1.35 * sgn)), SIDEWALK)


func _spawn_people() -> void:
	var tn: Node3D = thief["node"]
	# le camp du fuyard
	var coat := Color(0.05, 0.05, 0.06)
	if kind == "rival" and E.RIVALS.has(rival):
		coat = emp._rival_coat(rival)
	elif kind == "civil":
		coat = [Color(0.3, 0.25, 0.2), Color(0.22, 0.24, 0.27), Color(0.35, 0.3, 0.22)][randi() % 3]
	gang_n = 1
	if ending == "fusillade":
		gang_n = randi_range(2, 3) if kind == "rival" else randi_range(1, 2)
	var gun_t := "thompson" if kind == "rival" else "revolver"
	for i in gang_n:
		var p := _side(thief, -1.0 if i % 2 == 0 else 1.0, 0.4 - 1.1 * int(i / 2))
		var g = _person("gangster", coat, Color(0.04, 0.03, 0.03), p, "" if ending in ["pit", "pardon"] else gun_t)
		gang.append(g)
	# les policiers
	for c in cars:
		if not bool(c["cop"]):
			continue
		for sgn in [-1.0, 1.0]:
			var g2 = _person("flic", COP_COAT, COP_HAT, _side(c, sgn), "revolver")
			police.append(g2)
	for g3 in police:
		_face(g3, tn.position)
	for g4 in gang:
		_face(g4, (cars[1]["node"] as Node3D).position)
		if ending in ["pit", "pardon"]:
			g4.pose = "mains"
	# les renforts : tes gardes et les agents en faction, s'ils sont tout près
	if ending in ["fusillade", "defense"]:
		for g5 in _my_guards():
			if (g5 as Node3D).global_position.distance_to(tn.position) < 16.0:
				var side := "gang" if ending == "defense" else "police"
				helpers.append([g5, side, (g5 as Node3D).rotation, String(g5.gun_id), true])
				g5.set_weapon("thompson")
				helped = side
		if ending == "fusillade":
			for g6 in _cop_guards():
				if (g6 as Node3D).global_position.distance_to(tn.position) < 18.0:
					helpers.append([g6, "police", (g6 as Node3D).rotation, String(g6.gun_id), false])
					cop_guards_helped = true
					if helped == "":
						helped = "police"
	if ending in ["fusillade", "defense"]:
		_plan_fight()


# ------------------------------------------------------------------ arrestation et excuses

func _scene_hands(dt: float) -> void:
	var g = gang[0] if not gang.is_empty() else null
	if g == null or not is_instance_valid(g):
		_finish()
		return
	var gp: Vector3 = (g as Node3D).position
	# les policiers s'approchent, arme au poing
	if t < 0.2:
		for i in police.size():
			var cp = police[i]
			var ang := PI * 0.6 + float(i) * 0.5
			var dst := _keep(gp + Vector3(cos(ang), 0, sin(ang)) * (2.6 if i < 2 else 4.0), SIDEWALK)
			var from: Vector3 = (cp as Node3D).position
			cp.go([from.lerp(dst, 0.5), dst])
	for cp2 in police:
		if cp2.path.is_empty():
			_face(cp2, gp)
	if phase == "arrest":
		if t > 4.0 and t - dt <= 4.0:
			# menotté, il est conduit à la voiture de tête
			var cc: Node3D = cars[1]["node"]
			var dest := _side(cars[1], 1.0, -0.6)
			g.go([dest])
			if not police.is_empty():
				police[0].go([_keep(dest + (dest - cc.position).normalized() * 0.8, SIDEWALK)])
		if t > 7.5:
			_finish()
	else:
		if t > 2.6 and bubble == null and not police.is_empty():
			var nm := String(man.get("nom", "")).split(" ")
			var sur: String = nm[nm.size() - 1] if nm.size() > 0 else ""
			bubble = P.label(police[0], "Oh… pardon, monsieur %s !\nOn ne vous avait pas reconnu." % sur, Vector3(0, 2.3, 0), 30, Color(1, 0.95, 0.8))
			bubble.pixel_size = 0.006
			for cp3 in police:
				cp3.set_weapon("")
			g.pose = ""
		if t > 5.0 and t - dt <= 5.0:
			# les policiers remontent en voiture
			for i in police.size():
				var ci: Dictionary = cars[1 + int(i / 2)] if 1 + int(i / 2) < cars.size() else cars[1]
				police[i].go([_side(ci, -1.0 if i % 2 == 0 else 1.0)])
		if t > 7.0 and t - dt <= 7.0:
			for cp4 in police:
				cp4.visible = false
			if bubble != null and is_instance_valid(bubble):
				bubble.queue_free()
			g.go([_side(thief, -1.0)])
			phase = "leave"
			t = 0.0
			_resolve()


## une voiture arrêtée (en travers, après un tête-à-queue…) reprend la route en suivant la chaussée
func _to_path(c: Dictionary) -> void:
	if c.has("on_path"):
		return
	var n: Node3D = c["node"]
	var nr := _nearest(n.position)
	var i := int(nr[0])
	c["s"] = float(cum[i]) + float(nr[4])
	c["lat"] = clampf(float(nr[3]) / maxf(0.5, float(offs[i])), -1.4, 1.4)
	c["free"] = false
	c["on_path"] = true


func _drive_on(c: Dictionary, vmax: float, lat: float, dt: float) -> void:
	_to_path(c)
	var room := path_len - 1.0 - float(c["s"])
	c["v"] = minf(move_toward(float(c.get("v", 0.0)), vmax, dt * 4.0), sqrt(maxf(0.0, 2.0 * 8.0 * room)))
	c["s"] = float(c["s"]) + float(c["v"]) * dt
	c["lat"] = move_toward(float(c["lat"]), lat, dt * 1.2)
	c["yaw_off"] = move_toward(float(c.get("yaw_off", 0.0)), 0.0, dt * 1.5)
	_place(c, dt)


func _leave(dt: float) -> void:
	# les voitures de police repartent par la voie d'en face (elles doublent), puis la berline de ton homme
	for i in range(1, cars.size()):
		_drive_on(cars[i], 8.0, -1.0, dt)
	if t > 2.0 and not gang.is_empty() and is_instance_valid(gang[0]) and gang[0].visible:
		gang[0].visible = false
	if t > 2.5:
		_drive_on(thief, 9.0, 1.0, dt)
	if t > 5.0:
		phase = "fade"
		t = 0.0


# ------------------------------------------------------------------ la fusillade

func _plan_fight() -> void:
	var gang_side: Array = gang.duplicate()
	var police_side: Array = police.duplicate()
	for h in helpers:
		if h[1] == "gang":
			gang_side.append(h[0])
		else:
			police_side.append(h[0])
	var pw := float(police.size()) + 1.3 * float(police_side.size() - police.size())
	var gw := float(gang.size()) * (1.2 if kind == "rival" else 0.9) + 1.3 * float(gang_side.size() - gang.size())
	police_won = randf() < pw / (pw + gw) * 1.1
	var p_gang := clampf(0.32 * pw / gw, 0.12, 0.85)
	var p_cop := clampf(0.22 * gw / pw, 0.05, 0.6)
	for g in gang:
		if randf() < p_gang:
			falls.append({"t": randf_range(0.7, 4.0), "g": g, "camp": "gang"})
	for g2 in police:
		if randf() < p_cop:
			falls.append({"t": randf_range(0.7, 4.0), "g": g2, "camp": "flic"})
	for h2 in helpers:
		if bool(h2[4]) and randf() < (0.2 if h2[1] == "gang" else 0.06) and _bar_men().size() > dead_mine_planned():
			falls.append({"t": randf_range(1.0, 4.0), "g": h2[0], "camp": "mien"})
	# le camp qui perd n'est pas anéanti pour autant : au moins un survivant pour lever les mains ou filer
	var gang_falls := 0
	for f in falls:
		if f["camp"] == "gang":
			gang_falls += 1
	if police_won and gang_falls == 0 and randf() < 0.5:
		falls.append({"t": randf_range(1.5, 3.5), "g": gang[randi() % gang.size()], "camp": "gang"})


func dead_mine_planned() -> int:
	var n := 0
	for f in falls:
		if f["camp"] == "mien":
			n += 1
	return n


func _bar_men() -> Array:
	return emp.men_at("bar") if emp.has_method("men_at") else []


func _alive(arr: Array) -> Array:
	var out: Array = []
	for g in arr:
		if g != null and is_instance_valid(g) and not g.has_meta("mort"):
			out.append(g)
	return out


func _muzzle(g) -> Vector3:
	var n: Node3D = g
	var fwd := n.global_transform.basis.z
	fwd.y = 0.0
	return n.global_position + Vector3(0, 1.1, 0) + fwd.normalized() * 0.35


func _fight(dt: float) -> void:
	for f in falls.duplicate():
		if t >= float(f["t"]):
			falls.erase(f)
			var g = f["g"]
			if g == null or not is_instance_valid(g) or g.has_meta("mort"):
				continue
			g.set_meta("mort", true)
			emp._fall(g)
			match String(f["camp"]):
				"gang":
					dead_gang += 1
				"flic":
					dead_cops += 1
				"mien":
					dead_mine += 1
	var side_g: Array = gang.duplicate()
	var side_p: Array = police.duplicate()
	for h in helpers:
		if h[1] == "gang":
			side_g.append(h[0])
		else:
			side_p.append(h[0])
	side_g = _alive(side_g)
	side_p = _alive(side_p)
	acc += dt
	while acc >= 0.08:
		acc -= 0.08
		if side_g.is_empty() or side_p.is_empty():
			break
		var shooter = side_g[randi() % side_g.size()] if randf() < 0.5 else side_p[randi() % side_p.size()]
		var foes: Array = side_p if side_g.has(shooter) else side_g
		var tgt = foes[randi() % foes.size()]
		_face(shooter, (tgt as Node3D).global_position)
		emp._shoot(_muzzle(shooter), (tgt as Node3D).global_position + Vector3(randf_range(-0.3, 0.3), randf_range(0.6, 1.4), randf_range(-0.3, 0.3)))
	if fmod(t, 0.8) < dt:
		main.play_sfx("burst", -3.0)
	if t > 4.6 or side_g.is_empty() or side_p.is_empty():
		for f2 in falls:
			var g2 = f2["g"]
			if g2 != null and is_instance_valid(g2) and not g2.has_meta("mort"):
				g2.set_meta("mort", true)
				emp._fall(g2)
				match String(f2["camp"]):
					"gang":
						dead_gang += 1
					"flic":
						dead_cops += 1
					"mien":
						dead_mine += 1
		falls = []
		var ga := _alive(gang)
		var pa := _alive(police)
		if ga.is_empty():
			police_won = true
		elif pa.is_empty() and helpers.is_empty():
			police_won = false
		# les survivants : mains en l'air (la police gagne) ou ils remontent en voiture (le fuyard gagne)
		for g3 in ga:
			if police_won:
				g3.set_weapon("")
				g3.pose = "mains"
			else:
				g3.go([_side(thief, -1.0)])
		phase = "after"
		t = 0.0
		_resolve()


func _after(dt: float) -> void:
	if not police_won and t > 1.6:
		for g in _alive(gang):
			g.visible = false
		_drive_on(thief, 12.0, 1.0, dt)
	if t > 5.5:
		phase = "fade"
		t = 0.0


func _finish() -> void:
	_resolve()
	phase = "fade"
	t = 0.0


func _fade(dt: float) -> void:
	var a := clampf(1.0 - t / 1.5, 0.0, 1.0)
	for c in cars:
		if is_instance_valid(c["node"]):
			main._fade_vehicle(c, a)
	if t > 1.6:
		_cleanup()


## dégage la scène : les voitures de la circulation sont retirées, les camions, taxis et passages spéciaux
## (qui ont un rôle dans le jeu) sont seulement cachés le temps de la scène
func _clear_traffic(r := 26.0, end_only := false) -> void:
	var centers: Array = []
	var a := _at(total)
	var pe: Vector2 = a[0]
	centers.append(Vector3(pe.x, 0, pe.y))
	if not end_only:
		for c in cars:
			if is_instance_valid(c["node"]):
				centers.append((c["node"] as Node3D).position)
	var near := func(n: Node3D) -> bool:
		for cp in centers:
			if Vector2(n.position.x - (cp as Vector3).x, n.position.z - (cp as Vector3).z).length() < r:
				return true
		return false
	for c2 in main.cars.duplicate():
		var n2: Node3D = c2["node"]
		if is_instance_valid(n2) and near.call(n2):
			n2.queue_free()
			main.cars.erase(c2)
	for lst in [main.route_cars, main.taxis, main.trucks]:
		for d in lst:
			var n3 = d.get("node")
			if n3 != null and is_instance_valid(n3) and (n3 as Node3D).visible and near.call(n3):
				(n3 as Node3D).visible = false
				hidden_veh.append(n3)


## les passants autour de la fin s'enfuient le long du trottoir (jamais à travers un bâtiment), puis disparaissent
## jusqu'à la fin de la scène ; ils reprennent ensuite là où ils en étaient
func _scare_peds() -> void:
	var a := _at(total)
	var pe: Vector2 = a[0]
	var center := Vector3(pe.x, 0, pe.y)
	var skip: Array = people.duplicate()
	for h in helpers:
		skip.append(h[0])
	skip.append_array(main.guards)
	skip.append_array(main.extra_guards)
	skip.append_array(main.police_guards)
	for f in fleeing:
		skip.append(f["node"])
	for pn in get_tree().get_nodes_in_group("persons"):
		var p3 := pn as Node3D
		if p3 == null or not p3.is_visible_in_tree() or skip.has(pn) or String(pn.kind) == "garde" or bool(pn._sitting):
			continue
		var gp := p3.global_position
		if gp.y > 0.6 or Vector2(gp.x - center.x, gp.z - center.z).length() > 26.0:
			continue
		var nr := _nearest(gp)
		if absf(float(nr[3])) > float(hws[int(nr[0])]) + SIDEWALK + 0.6:
			continue                                   # dans un bâtiment (le bar, une boutique) : il ne voit rien
		var d: Vector2 = nr[2]
		var away := signf(Vector2(gp.x - center.x, gp.z - center.z).dot(d))
		if away == 0.0:
			away = 1.0 if randf() < 0.5 else -1.0
		var tgt := _keep(gp + Vector3(d.x, 0, d.y) * away * 14.0, SIDEWALK)
		fleeing.append({"node": pn, "pos": p3.position, "path": pn.path.duplicate(), "speed": float(pn.speed), "t": 0.0})
		pn.speed = 5.0
		var par := p3.get_parent() as Node3D
		pn.go([par.to_local(tgt) if par != null else tgt])


func _restore_peds() -> void:
	for f in fleeing:
		var pn = f["node"]
		if pn == null or not is_instance_valid(pn):
			continue
		(pn as Node3D).position = f["pos"]
		pn.speed = float(f["speed"])
		pn.go(f["path"])
		(pn as Node3D).visible = true
	fleeing = []


func _cleanup() -> void:
	for c in cars:
		if is_instance_valid(c["node"]):
			(c["node"] as Node).queue_free()
	for g in people:
		if g != null and is_instance_valid(g):
			g.queue_free()
	if bubble != null and is_instance_valid(bubble):
		bubble.queue_free()
	bubble = null
	# tes gardes et les agents reprennent leur poste
	for h in helpers:
		var g2 = h[0]
		if g2 != null and is_instance_valid(g2):
			if g2.has_meta("mort"):
				g2.remove_meta("mort")
			(g2 as Node3D).rotation = h[2]
			(g2 as Node3D).position.y = 0.0
			g2.set_weapon(String(h[3]))
	helpers = []
	for hv in hidden_veh:
		if hv != null and is_instance_valid(hv):
			(hv as Node3D).visible = true
	hidden_veh = []
	_restore_peds()
	cars = []
	people = []
	gang = []
	police = []
	thief = {}
	active = false
	phase = ""
	if not news.is_empty():
		main.headline(String(news[0]), String(news[1]))
	news = []
	if follow:
		follow = false
		main.cam_pivot.position = saved_cam
	if emp != null and emp.has_method("update_guards"):
		emp.update_guards()


# ================================================================== le bilan et le journal

func _resolve() -> void:
	var e := end_edge if not end_edge.is_empty() else _edge_at(total)
	var street := String(e[2])
	var where := String(e[3])
	var rn := _rival_name()
	var nm := String(man.get("nom", "Un homme"))
	var title := ""
	var text := ""
	match ending:
		"pit":
			if kind == "rival":
				emp.rivals[rival]["men"] = maxf(1.0, float(emp.rivals[rival]["men"]) - 2.0)
				title = "COURSE-POURSUITE SUR %s" % street
				text = "Un homme de %s a été arrêté après une course folle %s : la voiture de patrouille l'a envoyé en tête-à-queue d'un coup de pare-chocs, et il est sorti les mains en l'air. Ses complices se terrent : la bande est affaiblie." % [rn, where]
			elif kind == "mien":
				var tx: String = emp._arrest(man, street.capitalize())
				main.notif("alerte", "🚔", "%s arrêté" % nm, tx, "Hommes", func(): emp.open("hommes"))
				title = "ARRESTATION APRÈS UNE COURSE-POURSUITE"
				text = "%s, un homme connu des services de police, a été arrêté hier soir %s après une course-poursuite : la patrouille l'a envoyé dans le décor d'un coup de pare-chocs." % [nm, where]
			else:
				main.notif("bon", "🚔", "Le fuyard est arrêté", "La patrouille l'a coincé %s." % where)
		"fuite":
			if kind == "mien":
				main.notif("bon", "🏎", "%s a semé la police" % nm, "Il reviendra quand ça se sera calmé.")
				title = "LA POLICE BREDOUILLE"
				text = "Une voiture prise en chasse %s a semé ses poursuivants à la sortie du quartier. « Il ne s'est pas envolé », grogne un sergent." % where
		"pardon":
			main.notif("bon", "🎩", "La protection, ça sert", "Les agents ont reconnu %s %s, se sont excusés et sont repartis." % [nm, where])
		"fusillade", "defense":
			title = _fight_news(street, where, rn, nm)
			text = String(get_meta("fight_text", ""))
	news = [title, text] if title != "" else []


func _fight_news(street: String, where: String, rn: String, nm: String) -> String:
	var total_dead := dead_cops + dead_gang + dead_mine
	var w1 := "homme de %s" % rn if kind == "rival" else ("malfaiteur" if kind == "civil" else "membre de la pègre")
	var wn := "hommes de %s" % rn if kind == "rival" else ("malfaiteurs" if kind == "civil" else "membres de la pègre")
	var parts: Array = []
	if dead_cops > 0:
		parts.append("%d policier%s" % [dead_cops, "s" if dead_cops > 1 else ""])
	var dg := dead_gang + dead_mine
	if dg > 0:
		parts.append("%d %s" % [dg, wn if dg > 1 else w1])
	var bilan := "pas de mort, mais des impacts de balles plein les façades"
	if not parts.is_empty():
		bilan = " et ".join(PackedStringArray(parts)) + (" tués" if total_dead > 1 else " tué")
	var lines: Array = []
	# conséquences
	match kind:
		"rival":
			var lost := dead_gang + (_alive(gang).size() if police_won else 0)
			emp.rivals[rival]["men"] = maxf(1.0, float(emp.rivals[rival]["men"]) - float(lost))
			if helped == "police" and not _my_helpers().is_empty():
				emp.rivals[rival]["rancune"] = minf(100.0, float(emp.rivals[rival].get("rancune", 0.0)) + 12.0)
				main.heat = maxf(0.0, float(main.heat) - 8.0)
				main.notif("bon", "🤝", "Tes gardes ont aidé la police", "Fusillade contre %s %s : pression −8, mais la rancune de la famille monte." % [rn, where])
		"civil":
			if helped == "police" and not _my_helpers().is_empty():
				main.heat = maxf(0.0, float(main.heat) - 5.0)
				main.notif("bon", "🤝", "Tes gardes ont aidé la police", "Pression −5.")
		"mien":
			main.heat = minf(100.0, float(main.heat) + 15.0 + 10.0 * float(dead_cops))
			if bool(emp.fed_active):
				emp.evidence = minf(100.0, float(emp.evidence) + 3.0 * float(dead_cops) + 2.0)
			if dead_gang > 0:
				emp._kill_man(man, "abattu par la police " + where)
			elif police_won:
				emp._arrest(man, street.capitalize())
			main.notif("alerte", "🔫", "Tes gardes ont tiré sur la police", "%s %s. Pression +%d." % [nm, ("est mort" if dead_gang > 0 else ("est arrêté" if police_won else "s'en sort")), 15 + 10 * dead_cops])
	# tes gardes tombés
	var bm := _bar_men()
	for i in mini(dead_mine, bm.size()):
		emp._kill_man(bm[i], "abattu dans la fusillade " + where)
	# l'article
	var start := "Une course-poursuite s'est terminée par une fusillade %s." % where
	match kind:
		"rival":
			start = "La police a pris en chasse une voiture d'hommes de %s ; la course s'est terminée par une fusillade %s." % [rn, where]
		"mien":
			start = "Une voiture prise en chasse par la police s'est arrêtée net %s, et des coups de feu ont éclaté." % where
	lines.append(start)
	lines.append("Bilan : %s." % bilan)
	if helped == "police":
		if not _my_helpers().is_empty():
			lines.append("Des hommes en costume sombre, postés devant un établissement voisin, ont ouvert le feu sur les bandits. « Sans eux, on y passait tous », reconnaît un sergent.")
		if cop_guards_helped:
			lines.append("Deux agents en faction devant un bar de la 12e rue sont venus prêter main-forte à leurs collègues.")
	elif helped == "gang":
		lines.append("Selon des témoins, des hommes armés postés devant un bar de la rue ont ouvert le feu sur les policiers pour couvrir le fuyard.")
	if police_won:
		var surv := _alive(gang).size()
		if surv > 0:
			lines.append("%s survivant%s, les mains en l'air, %s été embarqué%s." % ["Le" if surv == 1 else "Les %d" % surv, "" if surv == 1 else "s", "a" if surv == 1 else "ont", "" if surv == 1 else "s"])
	else:
		lines.append("Les tireurs ont pris la fuite avant l'arrivée des renforts.")
	set_meta("fight_text", " ".join(PackedStringArray(lines)))
	if total_dead >= 3:
		var t_opts := ["UNE COURSE-POURSUITE QUI FINIT MAL", "BAIN DE SANG SUR %s" % street.trim_prefix("LA "), "CARNAGE APRÈS UNE COURSE-POURSUITE"]
		if dead_cops >= 2:
			t_opts.append("%d POLICIERS TUÉS %s" % [dead_cops, where.to_upper()])
		return String(t_opts[randi() % t_opts.size()])
	if dead_cops > 0:
		return "UN POLICIER TUÉ APRÈS UNE COURSE-POURSUITE"
	return "FUSILLADE APRÈS UNE COURSE-POURSUITE SUR %s" % street


func _my_helpers() -> Array:
	var out: Array = []
	for h in helpers:
		if bool(h[4]):
			out.append(h[0])
	return out
