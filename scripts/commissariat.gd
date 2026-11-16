extends Node
## Le commissariat de Maxwell Street, sur State Street en face de Lakeside Park (l'ancien terrain de la villa).
## Quand le joueur achète la protection policière, ses deux voitures quittent la cour : la voiture pie
## va se garer dans le passage de Joe's, la berline banalisée (gyrophare sur le toit) en face de la villa.
## À la fin de la protection, elles rentrent se garer dans la cour du commissariat.

const P := preload("res://scripts/props.gd")
const PERSON := preload("res://scripts/person.gd")

const X0 := -68.0                    # le terrain, sur State Street (côté nord), en face de Lakeside Park
const X1 := -48.0
const FRONT_Z := -6.5                # façade principale, sur State Street (en face du parc)
const DEPTH := 10.0
const SPOT_JOE := Vector3(-65.0, 0, -3.6)
const SPOT_VILLA := Vector3(-51.0, 0, -3.6)
const JOE_PARK := Vector3(9.7, 0, -11.0)      # dans le passage de Joe's, devant la voiture du boss
const VILLA_PARK := Vector3(-84.0, 0.15, 10.6)  # sur le trottoir d'en face, devant le portail de la villa
const BZ := -28.0                    # la ruelle
const LANE_E := -26.5                # ruelle, vers l'est
const LANE_O := -29.5                # ruelle, vers l'ouest
const MAX_S := -18.5                 # Maxwell Street, vers le sud
const MAX_N := -15.5                 # Maxwell Street, vers le nord
const STATE_O := 5.4                 # State Street, vers l'ouest
const STATE_E := 7.0                 # State Street, vers l'est
const SPEED := 8.0

var main
var node: Node3D
var cars := {}                       # "joe" / "villa" -> {node, out, moving, light, blink}
var _t := 0.0
var _pmodel := "?"                   # le modèle de la voiture pie : on reconstruit quand la police change de voitures


func setup(m) -> void:
	main = m


func _process(delta: float) -> void:
	if main == null or main.level0 == null or bool(main.in_title or main.booting):
		return
	if node == null or not is_instance_valid(node):
		_build()
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	if main.police_model() != _pmodel and _cars_home():
		node.queue_free()
		node = null
		return
	var prot: bool = main.police_prot()
	# planque du FBI en face : les flics de la protection ont décampé (police_rue.gd)
	if main.flics != null and main.flics.cops_away():
		prot = false
	var villa: bool = prot and main.mnr != null and bool(main.mnr.owned)
	_want("joe", prot)
	_want("villa", villa)


func _cars_home() -> bool:
	for k in cars:
		if bool(cars[k]["out"]) or bool(cars[k]["moving"]):
			return false
	return true


func _want(k: String, out: bool) -> void:
	var c: Dictionary = cars[k]
	if bool(c["moving"]) or bool(c["out"]) == out:
		return
	c["moving"] = true
	var car: Node3D = c["node"]
	if main.view_level != 0:
		# on ne regarde pas la rue : la voiture se gare directement
		_place(k, out)
		c["moving"] = false
		return
	var path: Array
	if k == "joe":
		path = _joe_out() if out else _joe_back()
	else:
		path = _villa_out() if out else _villa_back()
	_blink(k, true)
	var tw := car.create_tween()
	var cur: Vector3 = car.position
	var rot: float = car.rotation.y
	for step in path:
		var p: Vector3 = step[0]
		var rev: bool = step[1]
		var d := p - cur
		var dist := d.length()
		if dist < 0.01:
			continue
		var th := atan2(-d.z, d.x) + (PI if rev else 0.0)
		rot = rot + wrapf(th - rot, -PI, PI)
		var tm := dist / (SPEED * (0.35 if rev else 1.0))
		tw.tween_property(car, "position", p, tm)
		tw.parallel().tween_property(car, "rotation:y", rot, minf(tm, 0.8))
		cur = p
	tw.tween_callback(func():
		c["out"] = out
		c["moving"] = false
		if not out:
			_blink(k, false)
	)


func _place(k: String, out: bool) -> void:
	var car: Node3D = cars[k]["node"]
	cars[k]["out"] = out
	if out:
		car.position = JOE_PARK if k == "joe" else VILLA_PARK
		car.rotation.y = -PI / 2.0 if k == "joe" else PI
	else:
		car.position = SPOT_JOE if k == "joe" else SPOT_VILLA
		car.rotation.y = -PI / 2.0
	_blink(k, out)


func _blink(k: String, on: bool) -> void:
	var c: Dictionary = cars[k]
	if c["blink"] != null and c["blink"].is_valid():
		c["blink"].kill()
	c["blink"] = null
	var lt: OmniLight3D = c["light"]
	if lt == null:
		return
	lt.light_energy = 0.0
	if on:
		var tw: Tween = c["node"].create_tween().set_loops()
		tw.tween_property(lt, "light_energy", 2.2, 0.35)
		tw.tween_property(lt, "light_energy", 0.0, 0.35)
		c["blink"] = tw


# ------------------------------------------------------------------ les itinéraires
# chaque étape : [point, marche arrière ?]

func _from_spot(spot: Vector3, lane: float) -> Array:
	# elle sort de la cour, capot en avant, et s'engage sur State Street
	return [[Vector3(spot.x, 0, 1.2), false], [Vector3(spot.x + (1.5 if lane == STATE_E else -1.5), 0, lane), false]]


func _into_spot(spot: Vector3, from_east: bool) -> Array:
	# elle dépasse sa place sur State Street, puis recule dans la cour du commissariat
	var lane := STATE_O if from_east else STATE_E
	var dx := -4.5 if from_east else 4.5
	return [[Vector3(spot.x + dx, 0, lane), false], [Vector3(spot.x, 0, 1.2), true], [spot, true]]


func _joe_out() -> Array:
	var p := _from_spot(SPOT_JOE, STATE_E)
	p.append([Vector3(MAX_N, 0, STATE_E), false])           # State Street vers l'est jusqu'à Maxwell
	p.append([Vector3(MAX_N, 0, LANE_E), false])            # Maxwell vers le nord jusqu'à la ruelle
	p.append([Vector3(JOE_PARK.x, 0, LANE_E), false])
	p.append([JOE_PARK, false])                             # elle descend le passage, capot vers la voiture du boss
	return p


func _joe_back() -> Array:
	var p: Array = [[Vector3(JOE_PARK.x, 0, LANE_O + 1.0), true]]     # elle remonte le passage en marche arrière
	p.append([Vector3(JOE_PARK.x - 3.0, 0, LANE_O), false])
	p.append([Vector3(MAX_S, 0, LANE_O), false])
	p.append([Vector3(MAX_S, 0, STATE_O), false])
	p.append_array(_into_spot(SPOT_JOE, true))
	return p


func _villa_out() -> Array:
	var p := _from_spot(SPOT_VILLA, STATE_O)
	p.append([Vector3(VILLA_PARK.x + 5.0, 0, STATE_O), false])     # State Street vers l'ouest
	p.append([Vector3(VILLA_PARK.x + 1.5, 0.15, VILLA_PARK.z), false])
	p.append([VILLA_PARK, false])
	return p


func _villa_back() -> Array:
	# demi-tour sur State Street, puis retour vers l'est jusqu'au commissariat
	var p: Array = [[Vector3(VILLA_PARK.x - 4.0, 0, 9.4), false], [Vector3(VILLA_PARK.x - 7.0, 0, 7.4), false],
		[Vector3(VILLA_PARK.x - 7.0, 0, 4.4), false], [Vector3(VILLA_PARK.x - 3.0, 0, 3.6), false],
		[Vector3(VILLA_PARK.x + 4.0, 0, STATE_E), false]]
	p.append_array(_into_spot(SPOT_VILLA, false))
	return p


# ------------------------------------------------------------------ le bâtiment

func _build() -> void:
	node = Node3D.new()
	node.name = "Commissariat"
	main.level0.add_child(node)
	var g := node
	var w := X1 - X0
	var cx := (X0 + X1) / 2.0
	var stone := P.tmat(Color(0.62, 0.58, 0.5), "pierre", 2.0)
	var stone_d := P.mat(Color(0.5, 0.47, 0.41), 0.85)
	var brick := P.tmat(Color(0.45, 0.27, 0.2), "brique", 1.0)
	var iron := P.mat(Color(0.06, 0.06, 0.07), 0.5)
	var asphalt := P.mat(Color(0.22, 0.22, 0.23), 0.95)
	# la cour : asphalte et places marquées
	P.box(g, Vector3(w, 0.03, -1.1 - FRONT_Z), Vector3(cx, 0.01, (FRONT_Z - 1.1) / 2.0), asphalt)
	var white := P.mat(Color(0.85, 0.85, 0.8), 0.6)
	for lx in [SPOT_JOE.x - 1.6, SPOT_JOE.x + 1.6, SPOT_VILLA.x - 1.6, SPOT_VILLA.x + 1.6]:
		P.box(g, Vector3(0.1, 0.02, 4.4), Vector3(lx, 0.03, SPOT_JOE.z), white)
	# le bâtiment : trois étages en brique, soubassement et chaînages de pierre, corniche
	var h := 11.0
	var bz := FRONT_Z - DEPTH / 2.0
	P.box(g, Vector3(w, h, DEPTH), Vector3(cx, h / 2.0, bz), brick)
	P.box(g, Vector3(w + 0.2, 1.4, DEPTH + 0.2), Vector3(cx, 0.7, bz), stone)
	P.box(g, Vector3(w + 0.6, 0.5, DEPTH + 0.6), Vector3(cx, h + 0.25, bz), stone_d)
	P.box(g, Vector3(w + 0.3, 0.25, 0.3), Vector3(cx, 3.7, FRONT_Z + 0.1), stone)
	for qx in [X0 + 0.3, X1 - 0.3]:
		P.box(g, Vector3(0.7, h, 0.3), Vector3(qx, h / 2.0, FRONT_Z + 0.1), stone)
	var lit: Material = main.window_lit_mat
	var dark: Material = main.window_dark_mat
	for f in 3:
		for k in 7:
			var wx := X0 + 1.9 + k * 2.7
			if f == 0 and absf(wx - cx) < 2.5:
				continue
			P.box(g, Vector3(1.0, 1.5, 0.08), Vector3(wx, 2.3 + f * 3.0, FRONT_Z + 0.04), lit if (k + f) % 3 != 0 else dark)
			P.box(g, Vector3(1.25, 0.15, 0.2), Vector3(wx, 1.45 + f * 3.0, FRONT_Z + 0.1), stone)
	# l'entrée : perron, colonnes, fronton, porte à double battant
	P.box(g, Vector3(6.0, 0.3, 2.4), Vector3(cx, 0.15, FRONT_Z + 1.2), stone_d)
	P.box(g, Vector3(5.0, 0.3, 1.6), Vector3(cx, 0.45, FRONT_Z + 0.8), stone_d)
	for colx in [-1.9, 1.9]:
		P.cyl(g, 0.3, 3.4, Vector3(cx + colx, 2.3, FRONT_Z + 1.1), stone)
	P.box(g, Vector3(5.2, 0.5, 1.6), Vector3(cx, 4.2, FRONT_Z + 0.9), stone)
	P.box(g, Vector3(2.2, 2.8, 0.1), Vector3(cx, 2.0, FRONT_Z + 0.05), P.mat(Color(0.2, 0.13, 0.08), 0.7))
	var plate := P.label(g, "POLICE", Vector3(cx, 4.22, FRONT_Z + 1.72), 52, Color(0.95, 0.9, 0.78))
	plate.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	plate.pixel_size = 0.008
	var name_l := P.label(g, "MAXWELL STREET POLICE STATION · 7TH DISTRICT", Vector3(cx, 7.3, FRONT_Z + 0.12), 26, Color(0.9, 0.86, 0.74))
	name_l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	name_l.pixel_size = 0.008
	# les globes verts des commissariats de Chicago, de part et d'autre du perron
	var green := P.emissive(Color(0.35, 1.0, 0.45), 2.2)
	for gx in [-3.4, 3.4]:
		P.cyl(g, 0.08, 2.6, Vector3(cx + gx, 1.3, FRONT_Z + 2.2), iron)
		P.sphere(g, 0.3, Vector3(cx + gx, 2.8, FRONT_Z + 2.2), green)
		P.light(g, Vector3(cx + gx, 2.8, FRONT_Z + 2.6), 5.0, Color(0.5, 1.0, 0.6), 0.8)
	# mât et drapeau sur le toit
	P.cyl(g, 0.06, 4.0, Vector3(cx, h + 2.5, bz + 2.0), iron)
	var flag := P.box(g, Vector3(1.6, 0.9, 0.03), Vector3(cx + 0.85, h + 4.0, bz + 2.0), P.mat(Color(0.75, 0.12, 0.12), 0.8))
	P.box(flag, Vector3(0.7, 0.45, 0.04), Vector3(-0.45, 0.22, 0), P.mat(Color(0.12, 0.2, 0.5), 0.8))
	# deux agents en faction sur le perron
	for ax in [-1.2, 1.2]:
		var cop = PERSON.new()
		g.add_child(cop)
		cop.setup(main, "flic", Color(0.12, 0.17, 0.3), Color(0.1, 0.12, 0.2), "fedora")
		cop.state = "idle"
		cop.position = Vector3(cx + ax, 0.6, FRONT_Z + 1.5)
	# les deux voitures : la voiture pie (pour Joe's) et la berline banalisée (pour la villa)
	var pie: Node3D = main.make_police_car(g, SPOT_JOE, -PI / 2.0)
	_pmodel = main.police_model()
	var pie_l: OmniLight3D = pie.get_meta("siren_light") if pie.has_meta("siren_light") else null
	var ban: Node3D = P.glb_car("sedan", g, SPOT_VILLA, -PI / 2.0, Color(0.03, 0.03, 0.035))
	var low := ban != null
	if not low:
		ban = P.sedan(g, SPOT_VILLA, Color(0.03, 0.03, 0.035), -PI / 2.0)
	P.sphere(ban, 0.13, Vector3(-0.3, 1.9 if low else 2.04, 0), P.emissive(Color(1.0, 0.1, 0.05), 2.5), true)
	var ban_l := P.light(ban, Vector3(-0.3, 2.3, 0), 7.0, Color(1.0, 0.15, 0.1), 0.0)
	cars = {"joe": {"node": pie, "out": false, "moving": false, "light": pie_l, "blink": null},
		"villa": {"node": ban, "out": false, "moving": false, "light": ban_l, "blink": null}}
	# au chargement, les voitures sont déjà là où elles doivent être
	var prot: bool = main.police_prot()
	_place("joe", prot)
	_place("villa", prot and main.mnr != null and bool(main.mnr.owned))
