extends Node
## Le garage de recel de Chicago : un atelier des années 40-50 où l'on repeint et replaque les voitures volées
## (3 jours de maquillage). Deux améliorations : la cabine de peinture et le pont élévateur, puis la concession
## Hudson, qui exporte les voitures volées vers l'Europe (4 par traversée, une semaine de mer) et importe des
## voitures européennes par la Suisse. Les prix sont des valeurs d'équilibrage.

const P := preload("res://scripts/props.gd")
const E := preload("res://scripts/empire_data.gd")
const PERSON := preload("res://scripts/person.gd")
const ACT := preload("res://scripts/activites.gd")
const VG := preload("res://scripts/villa_garage.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const GREEN := Color(0.55, 0.9, 0.5)
const RED := Color(1.0, 0.45, 0.35)

const NAME := "Garage Kowalski, Archer Avenue"
const BRAND := "HUDSON"
const LEVELS := [
	{"nom": "L'atelier de maquillage", "prix": 15000.0, "places": 2, "info": "Un garage de quartier sur Archer Avenue : deux voitures volées à la fois, repeintes et replaquées en trois jours."},
	{"nom": "Cabine de peinture et pont élévateur", "prix": 25000.0, "places": 4, "info": "Une vraie cabine de peinture et un pont hydraulique : quatre voitures à la fois, et un travail que même la police d'État ne repère pas."},
	{"nom": "La concession " + BRAND, "prix": 50000.0, "places": 4, "info": "Un hall d'exposition vitré et la carte de concessionnaire " + BRAND + " : exporter les voitures volées vers l'Europe, importer des voitures européennes par la Suisse, et blanchir 600 $ par jour."},
]
const MAKEUP_DAYS := 3
const SEA_DAYS := 7
const SHIP_MAX := 4
const DESTS := {"naples": {"nom": "Naples", "mult": 1.0}, "marseille": {"nom": "Marseille", "mult": 0.95}}
const IMPORTS := {
	"vw":     {"nom": "Volkswagen Coccinelle", "chf": 4500.0, "vente": 1600.0, "annee": [1949, 1, 1], "model": "sedan", "col": Color(0.45, 0.5, 0.55)},
	"mgtd":   {"nom": "MG TD (roadster anglais)", "chf": 7000.0, "vente": 2400.0, "annee": [1950, 1, 1], "model": "ferrari166", "col": Color(0.15, 0.3, 0.2)},
	"jaguar": {"nom": "Jaguar XK120", "chf": 14000.0, "vente": 4800.0, "annee": [1949, 6, 1], "model": "jaguarxk120", "col": Color(0.82, 0.8, 0.74)},
	"merc":   {"nom": "Mercedes-Benz 180 « Ponton »", "chf": 12000.0, "vente": 4000.0, "annee": [1953, 9, 1], "model": "adenauer300", "col": Color(0.2, 0.22, 0.25)},
}

var main
var emp
var level := 0                      # 0 : pas de garage · 1 atelier · 2 cabine et pont · 3 concession
var shop: Array = []                # voitures en cours de maquillage : {model, nom, prime, jour}
var ready_cars: Array = []               # voitures maquillées : {model, nom, prime}
var sel: Array = []                 # indices des voitures prêtes choisies pour la traversée
var dest := "naples"
var voyages: Array = []             # {cars: [..], dest, jour}
var imports: Array = []             # {id, n, jour}
var showroom: Array = []            # voitures européennes en vitrine, vendues une par jour : ids
var thief_cd := 0
var earned := 0.0


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _era() -> float:
	return float(main.era_price_mult())


func _year() -> int:
	return int(main.cal_date()[0])


func places() -> int:
	return int(LEVELS[level - 1]["places"]) if level > 0 else 0


func concession() -> bool:
	return level >= 3


func launder_bonus() -> float:
	return 600.0 if concession() else 0.0


func _pay(v: float) -> bool:
	if float(main.money) < v:
		main.show_banner("Il faut %s." % main._usd(v))
		return false
	main.pay_dirty_first(v)
	main.book("recel", -v)
	return true


func _gain(v: float) -> void:
	main.money += v
	main.book("recel", v)
	emp.dirty_income(v)
	earned += v


# ================================================================== L'ATELIER

func upgrade() -> void:
	if level >= LEVELS.size():
		return
	var cost := float(LEVELS[level]["prix"]) * _era()
	if not _pay(cost):
		return
	level += 1
	if main.com != null:
		main.com.rebuild()
	main.show_banner("%s : %s." % [NAME, LEVELS[level - 1]["nom"]])
	if concession():
		main.headline("UNE CONCESSION %s OUVRE SUR ARCHER AVENUE" % BRAND, "Un hall vitré, des voitures neuves sous les projecteurs et un patron souriant. Les voisins se demandent d'où sortent les voitures d'occasion du fond de la cour.")
	emp.refresh()


func can_take() -> bool:
	return level > 0 and shop.size() < places()


func take(o: Dictionary) -> bool:
	# une voiture volée entre à l'atelier (depuis les coups ou les voleurs du quartier)
	if not can_take():
		return false
	shop.append({"model": String(o.get("model", "sedan")), "nom": String(o.get("nom", "voiture")), "prime": float(o.get("prime", 600.0)), "jour": _day() + MAKEUP_DAYS})
	main.show_banner("La %s entre à l'atelier : décapage, peinture neuve, numéros de châssis limés et plaques de l'Indiana. Prête dans %d jours." % [o.get("nom", "voiture"), MAKEUP_DAYS])
	emp.refresh()
	return true


func thief_price() -> float:
	return 350.0 * _era()


func buy_from_thieves() -> void:
	if not can_take() or _day() < thief_cd or not _pay(thief_price()):
		return
	thief_cd = _day() + (1 if level >= 2 else 2)
	var pool: Array = []
	for c in ACT.CAR_TARGETS:
		var age: int = _year() - int(c[3])
		if age >= 0 and age <= 18:
			pool.append(c)
	if pool.is_empty():
		pool = [ACT.CAR_TARGETS[0]]
	var c2: Array = pool[randi() % pool.size()]
	var prime: float = snappedf(float([400.0, 900.0, 1800.0][int(c2[2]) - 1]) * _era() * randf_range(0.8, 1.1), 10.0)
	take({"model": c2[0], "nom": c2[1], "prime": prime})


func sell_local(i: int) -> void:
	if i < 0 or i >= ready_cars.size():
		return
	var o: Dictionary = ready_cars[i]
	ready_cars.remove_at(i)
	sel.clear()
	var v := float(o["prime"]) * 1.3
	_gain(v)
	main.show_banner("La %s, méconnaissable, part chez un revendeur de Gary : +%s." % [o["nom"], main._usd(v)])
	emp.refresh()


func toggle_sel(i: int) -> void:
	if sel.has(i):
		sel.erase(i)
	elif sel.size() < SHIP_MAX:
		sel.append(i)
	emp.refresh()


func set_dest(d: String) -> void:
	dest = d
	emp.refresh()


func ship_fee() -> float:
	# la cale du Santa Rosalia ne coûte rien ; sinon il faut affréter une place sur un cargo
	return 0.0 if main.neg != null and bool(main.neg.ship) else 600.0 * _era() * sel.size()


func ship() -> void:
	if not concession() or sel.is_empty() or not _pay(ship_fee()):
		return
	var cars: Array = []
	var idx := sel.duplicate()
	idx.sort()
	idx.reverse()
	for i in idx:
		if i < ready_cars.size():
			cars.append(ready_cars[i])
			ready_cars.remove_at(i)
	sel.clear()
	voyages.append({"cars": cars, "dest": dest, "jour": _day() + SEA_DAYS})
	main.show_banner("%d voiture(s) maquillée(s) embarquent à Brooklyn pour %s%s. Arrivée dans %d jours." % [cars.size(), DESTS[dest]["nom"], " dans la cale du Santa Rosalia" if ship_fee() == 0.0 else "", SEA_DAYS])
	if emp.has_method("_show_missions"):
		emp._show_missions()
	emp.refresh()


func order_import(id: String, n: int) -> void:
	var e = main.eur
	if not concession() or e == null or not bool(e.account) or not E.era_ok(IMPORTS[id], main.cal_date()):
		return
	var cost := float(IMPORTS[id]["chf"]) * n
	if float(e.chf) < cost:
		main.show_banner("Il faut %s CHF sur le compte suisse." % e._chf(cost))
		return
	e.chf = float(e.chf) - cost
	imports.append({"id": id, "n": n, "jour": _day() + SEA_DAYS + 3})
	main.show_banner("%d %s commandée(s) à Genève, payées en francs suisses : arrivée à la concession dans %d jours." % [n, IMPORTS[id]["nom"], SEA_DAYS + 3])
	if emp.has_method("_show_missions"):
		emp._show_missions()
	emp.refresh()


func on_day() -> String:
	if level == 0:
		return ""
	var out: Array = []
	for s in shop.duplicate():
		if _day() >= int(s["jour"]):
			shop.erase(s)
			ready_cars.append({"model": s["model"], "nom": s["nom"], "prime": s["prime"]})
			out.append("%s maquillée" % s["nom"])
	for v in voyages.duplicate():
		if _day() >= int(v["jour"]):
			voyages.erase(v)
			var risk := 0.12
			if main.neg != null:
				risk *= float(main.neg.risk_mult(String(v["dest"])))
			if randf() < risk:
				emp.evidence = minf(100.0, float(emp.evidence) + 4.0)
				main.show_banner("Les douaniers de %s ont relevé les vrais numéros de châssis : %d voiture(s) saisie(s)." % [DESTS[v["dest"]]["nom"], v["cars"].size()])
				continue
			var g := 0.0
			for c in v["cars"]:
				g += float(c["prime"]) * 2.4 * float(DESTS[v["dest"]]["mult"]) * randf_range(0.9, 1.1)
			var e = main.eur
			if e != null and bool(e.account):
				e.chf = float(e.chf) + g * float(e.rate())
				earned += g
				main.show_banner("%d voiture(s) américaine(s) vendue(s) à %s : %s CHF versés à Zurich." % [v["cars"].size(), DESTS[v["dest"]]["nom"], e._chf(g * float(e.rate()))])
			else:
				_gain(g)
				main.show_banner("%d voiture(s) américaine(s) vendue(s) à %s : +%s." % [v["cars"].size(), DESTS[v["dest"]]["nom"], main._usd(g)])
			out.append("voitures vendues à %s" % DESTS[v["dest"]]["nom"])
	for im in imports.duplicate():
		if _day() >= int(im["jour"]):
			imports.erase(im)
			for k in int(im["n"]):
				showroom.append(String(im["id"]))
			main.show_banner("Arrivage à la concession : %d %s en vitrine." % [int(im["n"]), IMPORTS[im["id"]]["nom"]])
	if not showroom.is_empty():
		var id: String = showroom.pop_front()
		var sv := float(IMPORTS[id]["vente"]) * _era() * randf_range(0.95, 1.1)
		main.money += sv
		main.book("recel", sv)
		if main.com != null:
			main.com.declare(sv)
		earned += sv
		out.append("%s vendue en concession %s" % [IMPORTS[id]["nom"], main._usd(sv)])
	return ", ".join(out)


func mission_lines() -> Array:
	var out: Array = []
	for s in shop:
		out.append("Atelier : %s en maquillage · prête le jour %d" % [s["nom"], int(s["jour"])])
	for v in voyages:
		out.append("%d voiture(s) volée(s) en mer vers %s · arrivée le jour %d" % [v["cars"].size(), DESTS[v["dest"]]["nom"], int(v["jour"])])
	for im in imports:
		out.append("Import : %d %s · arrivée le jour %d" % [int(im["n"]), IMPORTS[im["id"]]["nom"], int(im["jour"])])
	return out


# ================================================================== LE DÉCOR 3D DE L'ATELIER

func _scene(c: VBoxContainer) -> void:
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(700, 300)
	svc.stretch = true
	c.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(700, 300)
	vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.06, 0.05, 0.05)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.42, 0.38)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	vp.add_child(env)
	var g := Node3D.new()
	vp.add_child(g)
	var conc := P.mat(Color(0.42, 0.41, 0.39), 0.95)
	var brick := P.tmat(Color(0.5, 0.27, 0.2), "brique", 2.0)
	var wood := P.mat(Color(0.4, 0.27, 0.15), 0.8)
	var steel := P.metal(Color(0.45, 0.47, 0.5), 0.4)
	# sol en béton taché d'huile, murs de briques, poutres de charpente
	P.box(g, Vector3(14, 0.1, 9), Vector3(0, -0.05, 0), conc)
	for i in 7:
		var st := P.cyl(g, randf_range(0.25, 0.6), 0.01, Vector3(randf_range(-5, 5), 0.005, randf_range(-3, 3)), P.mat(Color(0.12, 0.11, 0.1, 0.8), 0.2))
		st.scale = Vector3(1.0, 1.0, randf_range(0.5, 1.0))
	P.box(g, Vector3(14, 4.2, 0.3), Vector3(0, 2.1, -4.5), brick)
	P.box(g, Vector3(0.3, 4.2, 9), Vector3(-7, 2.1, 0), brick)
	for bx in [-4.5, -1.5, 1.5, 4.5]:
		P.box(g, Vector3(0.25, 0.3, 9), Vector3(bx, 4.1, 0), wood)
	# établi, panneau d'outils, pneus empilés, bidons d'huile
	P.box(g, Vector3(3.0, 0.1, 0.8), Vector3(-4.5, 0.95, -3.9), wood)
	for lx in [-5.9, -3.1]:
		P.box(g, Vector3(0.1, 0.95, 0.7), Vector3(lx, 0.47, -3.9), wood)
	P.box(g, Vector3(3.0, 1.2, 0.05), Vector3(-4.5, 2.0, -4.32), P.mat(Color(0.55, 0.45, 0.3), 0.9))
	for k in 9:
		var tool := P.box(g, Vector3(0.05, randf_range(0.25, 0.5), 0.04), Vector3(-5.7 + k * 0.3, 2.0 + randf_range(-0.2, 0.2), -4.28), steel)
		tool.rotation.z = randf_range(-0.4, 0.4)
	for k2 in 4:
		var tire := P.cyl(g, 0.36, 0.2, Vector3(-6.3, 0.1 + k2 * 0.21, -1.5), P.mat(Color(0.04, 0.04, 0.04), 0.9))
		tire.rotation.x = 0.0
	for k3 in 3:
		P.cyl(g, 0.22, 0.6, Vector3(-6.2 + k3 * 0.5, 0.3, 2.8), P.mat([Color(0.6, 0.12, 0.08), Color(0.15, 0.3, 0.55), Color(0.65, 0.55, 0.12)][k3], 0.6))
	# les plaques d'immatriculation de l'Indiana, en pile sur l'établi
	for k4 in 4:
		P.box(g, Vector3(0.3, 0.02, 0.15), Vector3(-4.0 + k4 * 0.05, 1.01 + k4 * 0.02, -3.8), P.mat(Color(0.85, 0.75, 0.2), 0.5))
	# lampes suspendues
	for lx2 in [-3.5, 0.5, 4.0]:
		P.cyl(g, 0.02, 1.0, Vector3(lx2, 3.5, 0.2), steel)
		P.cyl(g, 0.35, 0.2, Vector3(lx2, 2.95, 0.2), P.mat(Color(0.2, 0.3, 0.22), 0.5), 0.08)
		P.sphere(g, 0.1, Vector3(lx2, 2.85, 0.2), P.emissive(Color(1.0, 0.85, 0.55), 2.5))
		P.light(g, Vector3(lx2, 2.6, 0.2), 7.0, Color(1.0, 0.85, 0.6), 1.6)
	# la cabine de peinture et le pont élévateur
	if level >= 2:
		var booth := P.mat(Color(0.85, 0.85, 0.8, 0.25), 0.3)
		booth.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		P.box(g, Vector3(0.05, 2.6, 3.0), Vector3(1.6, 1.3, -2.6), booth)
		P.box(g, Vector3(3.2, 2.6, 0.05), Vector3(3.2, 1.3, -1.1), booth)
		P.box(g, Vector3(3.2, 0.1, 3.0), Vector3(3.2, 2.6, -2.6), steel)
		P.cyl(g, 0.4, 0.15, Vector3(3.2, 2.7, -3.0), steel)
		for px in [-1.6, -0.2]:
			for pz in [1.3, 2.7]:
				P.box(g, Vector3(0.15, 1.1, 0.15), Vector3(px, 0.55, pz), P.mat(Color(0.75, 0.55, 0.1), 0.5))
	# le hall d'exposition de la concession, à droite derrière une vitrine
	if concession():
		var glass := P.mat(Color(0.6, 0.75, 0.85, 0.2), 0.05)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		P.box(g, Vector3(0.05, 3.2, 5.0), Vector3(5.6, 1.6, 1.5), glass)
		P.box(g, Vector3(2.8, 0.06, 5.0), Vector3(6.6, 0.03, 1.5), P.mat(Color(0.85, 0.85, 0.82), 0.15))
		var sign := Label3D.new()
		sign.text = BRAND + "\nCONCESSIONNAIRE"
		sign.font_size = 64
		sign.pixel_size = 0.006
		sign.modulate = Color(2.4, 0.5, 0.4)
		sign.position = Vector3(3.5, 3.6, -4.3)
		g.add_child(sign)
		P.glb_car("hudson51", g, Vector3(6.6, 0, 1.5), -0.6, Color(0.1, 0.3, 0.45), Color(0.85, 0.82, 0.72))
		P.light(g, Vector3(6.6, 3.0, 1.5), 6.0, Color(1.0, 0.95, 0.85), 2.0)
	else:
		var sign2 := Label3D.new()
		sign2.text = "GARAGE · RÉPARATIONS"
		sign2.font_size = 56
		sign2.pixel_size = 0.006
		sign2.modulate = Color(1.0, 0.85, 0.45)
		sign2.position = Vector3(0, 3.6, -4.3)
		g.add_child(sign2)
	# les voitures en maquillage : apprêt gris, papier de masquage sur les vitres, sans plaques
	var spots := [Vector3(-3.3, 0, 0.6), Vector3(-0.9, 0, 2.0), Vector3(3.2, 0, -2.6), Vector3(0.9, 0, -1.6)]
	var n := 0
	for s in shop:
		if n >= spots.size():
			break
		var car = P.glb_car(String(s["model"]), g, spots[n], 0.3 - n * 0.2, Color(0.55, 0.56, 0.55), P.NO_COL2)
		if car != null:
			var paper := P.box(car, Vector3(1.4, 0.35, 1.5), Vector3(-0.3, 1.35, 0), P.mat(Color(0.9, 0.86, 0.72), 0.95))
			paper.scale = Vector3(1.0, 1.0, 1.0)
		n += 1
	for r in ready_cars:
		if n >= spots.size():
			break
		P.glb_car(String(r["model"]), g, spots[n], 0.3 - n * 0.2, [Color(0.08, 0.1, 0.18), Color(0.4, 0.08, 0.06), Color(0.1, 0.25, 0.15), Color(0.85, 0.82, 0.72)][n % 4], P.NO_COL2)
		n += 1
	# le peintre au pistolet
	if not shop.is_empty():
		var painter = PERSON.new()
		g.add_child(painter)
		painter.setup(main, "passant", Color(0.75, 0.72, 0.62), Color(0.2, 0.2, 0.2), "cap")
		painter.position = spots[0] + Vector3(1.4, 0, 1.1)
		painter.rotation.y = -2.2
		painter.set_process(false)
	var cam := Camera3D.new()
	cam.fov = 42.0
	cam.position = Vector3(5.5, 5.2, 8.5)
	vp.add_child(cam)
	cam.look_at(Vector3(-0.5, 0.6, -0.5), Vector3.UP)


# ================================================================== L'ONGLET

func _row(c: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	c.add_child(r)
	return r


func tab(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🔧 %s" % NAME, 20, GOLD))
	c.add_child(main._wrap("Les voitures volées y sont décapées, repeintes et replaquées en %d jours, puis revendues dans la région (prime × 1,3) ou, avec la concession, envoyées en Europe où les belles américaines valent une fortune (prime × 2,4, %d par traversée, %d jours de mer). Déjà rapporté : %s." % [MAKEUP_DAYS, SHIP_MAX, SEA_DAYS, main._usd(earned)], 12, MUTED))
	if level < LEVELS.size():
		var nx: Dictionary = LEVELS[level]
		var cost := float(nx["prix"]) * _era()
		var b = main._btn(("Acheter le garage" if level == 0 else "Améliorer : %s" % nx["nom"]) + " · %s" % main._usd(cost), func(): upgrade(), 14)
		b.disabled = float(main.money) < cost
		c.add_child(b)
		c.add_child(main._wrap(String(nx["info"]), 12, MUTED))
	if level == 0:
		return
	c.add_child(main._lbl("Niveau : %s · %d place(s) à l'atelier" % [LEVELS[level - 1]["nom"], places()], 14, GREEN))
	_scene(c)
	# entrées à l'atelier
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("À l'atelier (%d / %d)" % [shop.size(), places()], 16, GOLD))
	for s in shop:
		c.add_child(main._lbl("🎨 %s · prête le jour %d" % [s["nom"], int(s["jour"])], 13, CREAM))
	var rt := _row(c)
	var bt = main._btn("Acheter une voiture aux voleurs du quartier · %s" % main._usd(thief_price()), func(): buy_from_thieves(), 12)
	bt.disabled = not can_take() or _day() < thief_cd or float(main.money) < thief_price()
	rt.add_child(bt)
	if main.coups != null and not main.coups.stolen.is_empty():
		for i in main.coups.stolen.size():
			var ii: int = i
			var o: Dictionary = main.coups.stolen[i]
			var bs = main._btn("Faire entrer la %s volée" % o["nom"], func(): _from_coups(ii), 12)
			bs.disabled = not can_take()
			rt.add_child(bs)
	# voitures prêtes
	c.add_child(main._lbl("Prêtes, repeintes et replaquées (%d)" % ready_cars.size(), 16, GOLD))
	for j in ready_cars.size():
		var jj: int = j
		var o2: Dictionary = ready_cars[j]
		var r := _row(c)
		r.add_child(main._fixed(main._lbl("🚗 %s" % o2["nom"], 13, CREAM), 260))
		r.add_child(main._btn("Vendre à Gary · %s" % main._usd(float(o2["prime"]) * 1.3), func(): sell_local(jj), 12))
		if concession():
			r.add_child(main._btn(("✓ " if sel.has(j) else "") + "Pour l'Europe", func(): toggle_sel(jj), 12))
	if concession():
		c.add_child(HSeparator.new())
		c.add_child(main._lbl("🚢 Exporter vers l'Europe (%d max par traversée)" % SHIP_MAX, 16, GOLD))
		var rd := _row(c)
		for d in DESTS:
			var dd: String = d
			rd.add_child(main._btn(("✓ " if dest == d else "") + String(DESTS[d]["nom"]), func(): set_dest(dd), 12))
		var shipped: bool = main.neg != null and bool(main.neg.ship)
		var bsh = main._btn("Embarquer %d voiture(s)%s" % [sel.size(), " dans la cale du Santa Rosalia" if shipped else " · fret %s" % main._usd(ship_fee())], func(): ship(), 13)
		bsh.disabled = sel.is_empty() or float(main.money) < ship_fee()
		rd.add_child(bsh)
		for v in voyages:
			c.add_child(main._lbl("   🚢 %d voiture(s) vers %s · arrivée le jour %d" % [v["cars"].size(), DESTS[v["dest"]]["nom"], int(v["jour"])], 12, CREAM))
		# imports européens par la Suisse
		c.add_child(HSeparator.new())
		c.add_child(main._lbl("🇨🇭 Importer des voitures européennes par la Suisse", 16, GOLD))
		var e = main.eur
		if e == null or not bool(e.account):
			c.add_child(main._lbl("Il faut un compte en Suisse.", 12, MUTED))
		else:
			c.add_child(main._wrap("Commandées à Genève et payées en francs suisses, elles arrivent en %d jours et se vendent en vitrine, une par jour, en argent propre. En vitrine : %d." % [SEA_DAYS + 3, showroom.size()], 12, MUTED))
			for id in IMPORTS:
				var iid: String = id
				var im: Dictionary = IMPORTS[id]
				var ri := _row(c)
				ri.add_child(main._fixed(main._lbl(String(im["nom"]), 13, CREAM), 260))
				ri.add_child(main._fixed(main._lbl("%s CHF · vendue ≈ %s" % [e._chf(float(im["chf"])), main._usd(float(im["vente"]) * _era())], 12, MUTED), 220))
				if not E.era_ok(im, main.cal_date()):
					ri.add_child(main._lbl("🔒 dès %d" % int(im["annee"][0]), 12, MUTED))
				else:
					for n in [1, 4]:
						var nn: int = n
						var bi = main._btn("×%d" % n, func(): order_import(iid, nn), 12)
						bi.disabled = float(e.chf) < float(im["chf"]) * n
						ri.add_child(bi)
			# les sportives de collection européennes passent aussi par la concession
			if main.vg != null:
				c.add_child(main._lbl("Sportives de collection pour le Parrain (Ferrari, Aston Martin, Bentley)", 13, GOLD))
				for x in VG.EXPORT:
					var xid: String = x
					var cd: Dictionary = E.COLLECTION.get(x, {})
					if cd.is_empty():
						continue
					var rx := _row(c)
					rx.add_child(main._fixed(main._lbl(String(cd["nom"]), 13, CREAM), 300))
					if emp.collection.has(x):
						rx.add_child(main._lbl("✓ dans la collection", 12, GREEN))
					elif main.vg.shipping(x):
						rx.add_child(main._lbl("🚢 en route", 12, GOLD))
					elif not E.era_ok(cd, main.cal_date()):
						rx.add_child(main._lbl("🔒 à venir", 12, MUTED))
					else:
						var price := float(VG.EXPORT[x]["chf"]) + VG.SHIP_CHF
						var bx = main._btn("%s CHF" % e._chf(price), func(): main.vg.buy_export(xid), 12)
						bx.disabled = float(e.chf) < price
						rx.add_child(bx)


func _from_coups(i: int) -> void:
	if main.coups == null or i < 0 or i >= main.coups.stolen.size() or not can_take():
		return
	var o: Dictionary = main.coups.stolen[i]
	main.coups.stolen.remove_at(i)
	take(o)


func save_data() -> Dictionary:
	return {"level": level, "shop": shop, "ready": ready_cars, "dest": dest, "voyages": voyages, "imports": imports, "showroom": showroom, "thief_cd": thief_cd, "earned": earned}


func load_data(d: Dictionary) -> void:
	level = clampi(int(d.get("level", 0)), 0, LEVELS.size())
	dest = String(d.get("dest", "naples"))
	if not DESTS.has(dest):
		dest = "naples"
	thief_cd = int(d.get("thief_cd", 0))
	earned = float(d.get("earned", 0.0))
	shop = []
	for s in d.get("shop", []):
		if typeof(s) == TYPE_DICTIONARY:
			shop.append({"model": String(s.get("model", "sedan")), "nom": String(s.get("nom", "voiture")), "prime": float(s.get("prime", 600.0)), "jour": int(s.get("jour", 0))})
	ready_cars = []
	for r in d.get("ready", []):
		if typeof(r) == TYPE_DICTIONARY:
			ready_cars.append({"model": String(r.get("model", "sedan")), "nom": String(r.get("nom", "voiture")), "prime": float(r.get("prime", 600.0))})
	voyages = []
	for v in d.get("voyages", []):
		if typeof(v) == TYPE_DICTIONARY and DESTS.has(String(v.get("dest", ""))):
			var cars: Array = []
			for c in v.get("cars", []):
				if typeof(c) == TYPE_DICTIONARY:
					cars.append({"model": String(c.get("model", "sedan")), "nom": String(c.get("nom", "voiture")), "prime": float(c.get("prime", 600.0))})
			voyages.append({"cars": cars, "dest": String(v["dest"]), "jour": int(v.get("jour", 0))})
	imports = []
	for im in d.get("imports", []):
		if typeof(im) == TYPE_DICTIONARY and IMPORTS.has(String(im.get("id", ""))):
			imports.append({"id": String(im["id"]), "n": int(im.get("n", 1)), "jour": int(im.get("jour", 0))})
	showroom = []
	for sr in d.get("showroom", []):
		if IMPORTS.has(String(sr)):
			showroom.append(String(sr))
