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
const NAT := preload("res://scripts/nature.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const GREEN := Color(0.55, 0.9, 0.5)
const RED := Color(1.0, 0.45, 0.35)

const NAME := "Garage Kowalski, Maxwell Street"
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
const EUC := preload("res://scripts/voitures_eu.gd")
const IMPORTS := {
	"vw":     {"nom": "Volkswagen Coccinelle", "chf": 4500.0, "vente": 1600.0, "annee": [1949, 1, 1], "model": "eu:beetle", "col": Color(0.45, 0.5, 0.55)},
	"mgtd":   {"nom": "MG TD (roadster anglais)", "chf": 7000.0, "vente": 2400.0, "annee": [1950, 1, 1], "model": "eu:mgtd", "col": Color(0.15, 0.3, 0.2)},
	"jaguar": {"nom": "Jaguar XK120", "chf": 14000.0, "vente": 4800.0, "annee": [1949, 6, 1], "model": "jaguarxk120", "col": Color(0.82, 0.8, 0.74)},
	"merc":   {"nom": "Mercedes-Benz 180 « Ponton »", "chf": 12000.0, "vente": 4000.0, "annee": [1953, 9, 1], "model": "merc180", "col": Color(0.2, 0.22, 0.25)},
	"4cv":    {"nom": "Renault 4CV", "chf": 3800.0, "vente": 1350.0, "annee": [1948, 6, 1], "model": "eu:4cv", "col": Color(0.82, 0.74, 0.5)},
	"traction": {"nom": "Citroën Traction Avant 11 CV", "chf": 6500.0, "vente": 2300.0, "annee": [1948, 1, 1], "model": "eu:traction", "col": Color(0.04, 0.04, 0.05)},
	"landrover": {"nom": "Land Rover Series I", "chf": 7500.0, "vente": 2600.0, "annee": [1949, 1, 1], "model": "eu:landrover", "col": Color(0.33, 0.42, 0.3)},
	"2cv":    {"nom": "Citroën 2CV", "chf": 3200.0, "vente": 1150.0, "annee": [1949, 10, 1], "model": "eu:2cv", "col": Color(0.56, 0.58, 0.6)},
	"healey": {"nom": "Austin-Healey 100", "chf": 12000.0, "vente": 4100.0, "annee": [1953, 10, 1], "model": "eu:healey", "col": Color(0.6, 0.74, 0.84)},
	"ds":     {"nom": "Citroën DS 19 « la Déesse »", "chf": 16000.0, "vente": 5500.0, "annee": [1955, 10, 1], "model": "eu:ds", "col": Color(0.86, 0.82, 0.7)},
	"fiat500": {"nom": "Fiat Nuova 500", "chf": 2800.0, "vente": 1000.0, "annee": [1957, 7, 1], "model": "eu:fiat500", "col": Color(0.55, 0.74, 0.84)},
	"mini":   {"nom": "Austin Mini", "chf": 3000.0, "vente": 1100.0, "annee": [1959, 9, 1], "model": "eu:mini", "col": Color(0.72, 0.1, 0.1)},
}

var main
var emp
var level := 0                      # 0 : pas de garage · 1 atelier · 2 cabine et pont · 3 concession
var shop: Array = []                # voitures en cours de maquillage : {model, nom, prime, jour}
var ready_cars: Array = []               # voitures maquillées : {model, nom, prime}
var sel: Array = []                 # indices des voitures prêtes choisies pour la traversée
var dest := "naples"
var voyages: Array = []             # {cars: [..], dest, jour}
var imports: Array = []             # {id, n, jour, m} : arrive le jour « jour », « m » minutes après 6 h (début de la journée de jeu)
var showroom: Array = []            # voitures européennes en vitrine, vendues une par jour : ids
var thief_cd := 0
var earned := 0.0


func setup(m, e) -> void:
	main = m
	emp = e
	call_deferred("refresh_visuals")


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
	refresh_visuals()
	main.show_banner("%s : %s." % [NAME, LEVELS[level - 1]["nom"]])
	if concession():
		main.headline("UNE CONCESSION %s OUVRE SUR MAXWELL STREET" % BRAND, "Un hall vitré, des voitures neuves sous les projecteurs et un patron souriant. Les voisins se demandent d'où sortent les voitures d'occasion du fond de la cour.")
	emp.refresh()


func can_take() -> bool:
	return level > 0 and shop.size() < places()


func take(o: Dictionary) -> bool:
	# une voiture volée entre à l'atelier (depuis les coups ou les voleurs du quartier)
	if not can_take():
		return false
	shop.append({"model": String(o.get("model", "sedan")), "nom": String(o.get("nom", "voiture")), "prime": float(o.get("prime", 600.0)), "jour": _day() + MAKEUP_DAYS, "m": _stamp()})
	drive_in.append(shop[-1])
	main.show_banner("La %s entre à l'atelier : décapage, peinture neuve, numéros de châssis limés et plaques de l'Indiana. Prête dans %d jours." % [o.get("nom", "voiture"), MAKEUP_DAYS])
	refresh_visuals()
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
	refresh_visuals()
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
	voyages.append({"cars": cars, "dest": dest, "jour": _day() + SEA_DAYS, "m": _stamp()})
	main.show_banner("%d voiture(s) maquillée(s) embarquent à Brooklyn pour %s%s. Arrivée dans %d jours." % [cars.size(), DESTS[dest]["nom"], " dans la cale du Santa Rosalia" if ship_fee() == 0.0 else "", SEA_DAYS])
	if emp.has_method("_show_missions"):
		emp._show_missions()
	refresh_visuals()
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
	imports.append({"id": id, "n": n, "jour": _day() + SEA_DAYS + 3, "m": _stamp()})
	main.show_banner("%d %s commandée(s) à Genève, payées en francs suisses : arrivée à la concession dans %d jours." % [n, IMPORTS[id]["nom"], SEA_DAYS + 3])
	if emp.has_method("_show_missions"):
		emp._show_missions()
	emp.refresh()


## les minutes écoulées depuis 6 h (la journée de jeu commence à 6 h du matin)
func _now_rel() -> float:
	return fposmod(float(main.game_min) - 360.0, 1440.0)


## l'heure de la commande ou de l'envoi, arrondie à la demi-heure supérieure (18 h 12 → 18 h 30, 17 h 30 → 17 h 30)
func _stamp() -> int:
	return mini(1410, int(ceil(_now_rel() / 30.0)) * 30)


func _due(e: Dictionary) -> bool:
	var j := int(e["jour"])
	return _day() > j or (_day() == j and _now_rel() >= float(e.get("m", 0)))


## « prête demain à 17h30 », « livrée aujourd'hui à 18h », sinon « arrivée le jour 132 à 20h30 »
func when(e: Dictionary, verb: String) -> String:
	var m := int(e.get("m", 0))
	var hh := (6 + int(m / 60.0)) % 24
	var mm := m % 60
	var at := ("%dh%02d" % [hh, mm]) if mm > 0 else ("%dh" % hh)
	var j := int(e["jour"])
	if j <= _day():
		return "%s aujourd'hui à %s" % [verb, at]
	if j == _day() + 1:
		return "%s demain à %s" % [verb, at]
	return "%s le jour %d à %s" % [verb, j, at]


## l'atelier, les cargos et les camions de la concession arrivent à leur heure (chaque heure, et chaque matin)
func _check_due() -> Array:
	var out: Array = []
	for s in shop.duplicate():
		if _due(s):
			shop.erase(s)
			ready_cars.append({"model": s["model"], "nom": s["nom"], "prime": s["prime"], "lieu": "atelier"})
			out.append("%s maquillée" % s["nom"])
	for v in voyages.duplicate():
		if _due(v):
			voyages.erase(v)
			var risk := 0.12
			if main.neg != null:
				risk *= float(main.neg.risk_mult(String(v["dest"])))
			if randf() < risk:
				if main.bribes != null:
					main.bribes.customs("%s" % DESTS[v["dest"]]["nom"], _voyage_value(v), _voyage_sold.bind(v), _voyage_seized.bind(v))
				else:
					_voyage_seized(v)
				continue
			_voyage_sold(v)
			out.append("voitures vendues à %s" % DESTS[v["dest"]]["nom"])
	for im in imports.duplicate():
		if _due(im):
			imports.erase(im)
			for k in int(im["n"]):
				showroom.append(String(im["id"]))
			main.notif("bon", "🚢", "Arrivage à la concession", "%d %s en vitrine." % [int(im["n"]), IMPORTS[im["id"]]["nom"]], "Voir", func(): main.empire.open("recel_garage"), "arrivage")
	return out


func on_hour() -> void:
	if level == 0 or (imports.is_empty() and shop.is_empty() and voyages.is_empty()):
		return
	var n0 := imports.size() + shop.size() + voyages.size()
	var out := _check_due()
	if not out.is_empty():
		main.show_banner("Garage de recel : %s." % ", ".join(PackedStringArray(out)))
	if imports.size() + shop.size() + voyages.size() != n0:
		refresh_visuals()
		if emp.has_method("_show_missions"):
			emp._show_missions()


## une voiture d'import : les modèles européens à part (voitures_eu.gd), sinon un modèle .glb
func import_car(im: Dictionary, parent: Node3D, pos: Vector3, rot: float) -> Node3D:
	var m := String(im["model"])
	if m.begins_with("eu:"):
		# modèle à facettes (tools/carkit, Lot 7) ; les maquettes en volumes simples restent en secours
		var g := P.glb_car("eu_" + m.substr(3), parent, pos, rot, im["col"], P.NO_COL2)
		if g != null:
			return g
		return EUC.build(m.substr(3), parent, pos, rot, im["col"])
	return P.glb_car(m, parent, pos, rot, im["col"], P.NO_COL2)


func daily_sales() -> int:
	return clampi(1 + int(showroom.size() / 6.0), 1, 4)


func _sold(sv: float) -> void:
	main.money += sv
	main.book("recel", sv)
	if main.com != null:
		main.com.declare(sv)
	earned += sv


## solder une voiture de la vitrine tout de suite, à −25 %, pour faire de la place
func clearance(id: String) -> void:
	if not showroom.has(id):
		return
	showroom.erase(id)
	var sv := float(IMPORTS[id]["vente"]) * _era() * 0.75
	_sold(sv)
	main.show_banner("%s soldée à un client pressé : +%s." % [IMPORTS[id]["nom"], main._usd(sv)])
	refresh_visuals()
	emp.refresh()


func on_day() -> String:
	if level == 0:
		return ""
	var out: Array = _check_due()
	if _stash() > 0:
		out.append("voitures maquillées rangées dans la planque")
	var rk := _atelier_risk()
	if rk != "":
		out.append(rk)
	# plus le parking est plein, plus les vendeurs se démènent : 1 voiture par jour, jusqu'à 4 quand il déborde
	for k in daily_sales():
		if showroom.is_empty():
			break
		var id: String = showroom.pop_front()
		var sv := float(IMPORTS[id]["vente"]) * _era() * randf_range(0.95, 1.1)
		_sold(sv)
		out.append("%s vendue en concession %s" % [IMPORTS[id]["nom"], main._usd(sv)])
	refresh_visuals()
	return ", ".join(out)


func _chassis_ok(r: Dictionary) -> void:
	main.show_banner("L'inspecteur a déchiré sa page de carnet. La %s reste au garage." % r["nom"])


func _chassis_seized(r: Dictionary) -> void:
	if not ready_cars.has(r):
		return
	ready_cars.erase(r)
	sel.clear()
	emp.evidence = minf(100.0, float(emp.evidence) + 3.0)
	main.show_banner("Un inspecteur de la police d'État a relevé le vrai numéro de châssis de la %s, au garage Kowalski : voiture saisie, dossier +3." % r["nom"])
	refresh_visuals()


func _voyage_value(v: Dictionary) -> float:
	var g := 0.0
	for c in v["cars"]:
		g += float(c["prime"]) * 2.4 * float(DESTS[v["dest"]]["mult"])
	return g


func _voyage_seized(v: Dictionary) -> void:
	emp.evidence = minf(100.0, float(emp.evidence) + 4.0)
	main.show_banner("Les douaniers de %s ont relevé les vrais numéros de châssis : %d voiture(s) saisie(s)." % [DESTS[v["dest"]]["nom"], v["cars"].size()])


func _voyage_sold(v: Dictionary) -> void:
	var g := _voyage_value(v) * randf_range(0.9, 1.1)
	var e = main.eur
	if e != null and bool(e.account):
		e.chf = float(e.chf) + g * float(e.rate())
		earned += g
		main.show_banner("%d voiture(s) américaine(s) vendue(s) à %s : %s CHF versés à Zurich." % [v["cars"].size(), DESTS[v["dest"]]["nom"], e._chf(g * float(e.rate()))])
	else:
		_gain(g)
		main.show_banner("%d voiture(s) américaine(s) vendue(s) à %s : +%s." % [v["cars"].size(), DESTS[v["dest"]]["nom"], main._usd(g)])


func mission_lines() -> Array:
	var out: Array = []
	for s in shop:
		out.append("Atelier : %s en maquillage · %s" % [s["nom"], when(s, "prête")])
	for v in voyages:
		out.append("%d voiture(s) volée(s) en mer vers %s · %s" % [v["cars"].size(), DESTS[v["dest"]]["nom"], when(v, "arrivée")])
	for im in imports:
		out.append("Import : %d %s · %s" % [int(im["n"]), IMPORTS[im["id"]]["nom"], when(im, "livrée")])
	return out


# ================================================================== LE BÂTIMENT DANS LA RUE
# Sur Maxwell Street, côté ouest, au sud du club de boxe : l'atelier vu en coupe comme le bar (pas de toit,
# murs bas côté caméra), les voitures en apprêt sous le papier de masquage, le peintre au pistolet,
# la cabine de peinture et le pont élévateur (niveau 2), puis le hall d'exposition Hudson (niveau 3), à l'ouest.

const POS := Vector3(-27.0, 0, 39.0)
const BAYS := [-3.9, -1.3, 1.3, 3.9]
var node: Node3D
var drive_in: Array = []            # voitures qui viennent d'entrer : elles arrivent par Maxwell Street


func _lbl3(parent: Node, text: String, pos: Vector3, size: int, col: Color, ry := PI / 2.0, px := 0.006) -> Label3D:
	var l := P.label(parent, text, pos, size, col)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.no_depth_test = false
	l.rotation.y = ry
	l.pixel_size = px
	return l


func refresh_visuals() -> void:
	if main.level0 == null:
		return
	refresh_hangar()
	main.refresh_malone()
	if node != null and is_instance_valid(node):
		node.queue_free()
	node = Node3D.new()
	node.position = POS
	main.level0.add_child(node)
	_import_lot()
	var brick := P.tmat(Color(0.47, 0.27, 0.2), "brique", 2.0)
	var dark := P.mat(Color(0.12, 0.1, 0.09), 0.8)
	var conc := P.mat(Color(0.42, 0.41, 0.39), 0.95)
	var wood := P.mat(Color(0.4, 0.27, 0.15), 0.8)
	var steel := P.metal(Color(0.45, 0.47, 0.5), 0.4)
	var stone := P.mat(Color(0.7, 0.67, 0.6), 0.85)
	# le terrain : 9 m sur Maxwell Street (x = +4.5), 11 m de profondeur le long de la rue (z de -5.5 à 5.5)
	P.box(node, Vector3(9.0, 0.1, 11.0), Vector3(0, 0.05, 0), conc)
	if level == 0:
		# à vendre : un vieux garage fermé, façade murée de planches
		P.box(node, Vector3(9.0, 4.6, 11.0), Vector3(0, 2.3, 0), brick)
		P.box(node, Vector3(9.3, 0.25, 11.3), Vector3(0, 4.7, 0), dark)
		for i in 4:
			var pl := P.box(node, Vector3(0.06, 0.3, 5.5), Vector3(4.55, 0.8 + i * 0.55, 0), wood)
			pl.rotation.x = 0.05 if i % 2 == 0 else -0.04
		P.box(node, Vector3(0.06, 1.0, 3.2), Vector3(4.6, 3.5, 0), P.mat(Color(0.88, 0.84, 0.72), 0.9))
		var fs: Label3D = _lbl3(node, "À VENDRE\nGARAGE · %s" % main._usd(float(LEVELS[0]["prix"]) * _era()), Vector3(4.65, 3.5, 0), 30, Color(0.55, 0.12, 0.08), PI / 2.0, 0.0045)
		fs.outline_size = 0
		main._click_area(node, Vector3(4.6, 2.0, 0), Vector3(1.0, 4.0, 10.0), func(): emp.open("recel_garage"))
		return
	# ---- l'atelier en coupe : murs hauts au nord et à l'ouest, murets côté sud (caméra), façade ouverte sur la rue
	var brick_t := P.mat(Color(0.47, 0.27, 0.2, 0.18), 0.85)        # mur nord transparent : on voit la concession derrière
	brick_t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	P.box(node, Vector3(9.0, 4.6, 0.35), Vector3(0, 2.3, -5.5), brick_t)
	P.box(node, Vector3(0.35, 4.6, 11.0), Vector3(-4.5, 2.3, 0), brick)
	P.box(node, Vector3(9.0, 0.9, 0.35), Vector3(0, 0.45, 5.5), brick)
	P.box(node, Vector3(9.1, 0.12, 0.45), Vector3(0, 0.95, 5.5), stone)
	# façade sur Maxwell Street : deux piliers, la grande porte roulante relevée, l'enseigne
	for pz in [-4.9, 4.9]:
		P.box(node, Vector3(0.45, 4.6, 1.2), Vector3(4.5, 2.3, pz), brick)
	P.box(node, Vector3(0.45, 0.9, 11.0), Vector3(4.5, 4.15, 0), brick)
	P.box(node, Vector3(0.3, 0.55, 8.6), Vector3(4.45, 3.45, 0), P.metal(Color(0.38, 0.4, 0.42), 0.45))   # rideau roulant relevé
	var dealer := concession()
	P.box(node, Vector3(0.12, 0.8, 7.4), Vector3(4.78, 4.15, 0), P.mat(Color(0.1, 0.17, 0.19) if dealer else Color(0.22, 0.12, 0.08), 0.6))
	_lbl3(node, "GARAGE KOWALSKI", Vector3(4.86, 4.28, 0), 46, Color(1.0, 0.84, 0.55))
	_lbl3(node, "CARROSSERIE · PEINTURE · RÉPARATIONS", Vector3(4.86, 3.95, 0), 20, Color(0.85, 0.82, 0.75), PI / 2.0, 0.005)
	P.light(node, Vector3(5.6, 4.4, 0), 6.0, Color(1.0, 0.85, 0.6), 1.0)
	# l'intérieur : établi et panneau d'outils contre le mur ouest, pneus, bidons, plaques de l'Indiana, lampes
	P.box(node, Vector3(0.8, 0.1, 3.0), Vector3(-3.8, 0.95, 0), wood)
	for lz in [-1.4, 1.4]:
		P.box(node, Vector3(0.7, 0.95, 0.1), Vector3(-3.8, 0.47, lz), wood)
	P.box(node, Vector3(0.05, 1.2, 3.0), Vector3(-4.28, 2.0, 0), P.mat(Color(0.55, 0.45, 0.3), 0.9))
	for k in 8:
		var tool := P.box(node, Vector3(0.04, 0.3 + (k % 3) * 0.08, 0.05), Vector3(-4.22, 2.0, -1.2 + k * 0.33), steel)
		tool.rotation.x = (k % 3 - 1) * 0.3
	for k2 in 4:
		P.box(node, Vector3(0.15, 0.02, 0.3), Vector3(-3.7 + k2 * 0.02, 1.01 + k2 * 0.02, 0.8), P.mat(Color(0.85, 0.75, 0.2), 0.5))
	for k3 in 4:
		P.cyl(node, 0.36, 0.2, Vector3(-3.9, 0.1 + k3 * 0.21, -4.9), P.mat(Color(0.04, 0.04, 0.04), 0.9))
	for k4 in 3:
		P.cyl(node, 0.22, 0.6, Vector3(-3.9, 0.3, 4.6 - k4 * 0.5), P.mat([Color(0.6, 0.12, 0.08), Color(0.15, 0.3, 0.55), Color(0.65, 0.55, 0.12)][k4], 0.6))
	# poutres et lampes suspendues
	for bz in [-2.6, 0.0, 2.6]:
		P.box(node, Vector3(9.0, 0.22, 0.2), Vector3(0, 4.45, bz), dark)
	for lz2 in [-2.6, 0.0, 2.6]:
		P.cyl(node, 0.02, 0.8, Vector3(0.4, 4.0, lz2), steel)
		P.cyl(node, 0.32, 0.18, Vector3(0.4, 3.55, lz2), P.mat(Color(0.2, 0.3, 0.22), 0.5), 0.07)
		P.sphere(node, 0.09, Vector3(0.4, 3.45, lz2), P.emissive(Color(1.0, 0.85, 0.55), 2.5))
		P.light(node, Vector3(0.4, 3.2, lz2), 6.5, Color(1.0, 0.85, 0.6), 1.2)
	# niveau 2 : pont élévateur (première travée) et cabine de peinture (dernière travée)
	if level >= 2:
		for px in [-1.0, 2.2]:
			for pz2 in [BAYS[0] - 0.95, BAYS[0] + 0.95]:
				P.box(node, Vector3(0.15, 1.3, 0.15), Vector3(px, 0.65, pz2), P.mat(Color(0.75, 0.55, 0.1), 0.5))
		var booth := P.mat(Color(0.85, 0.85, 0.8, 0.22), 0.3)
		booth.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		P.box(node, Vector3(5.4, 2.8, 0.05), Vector3(0.6, 1.4, BAYS[3] - 1.25), booth)
		P.box(node, Vector3(5.4, 0.1, 2.4), Vector3(0.6, 2.8, BAYS[3]), steel)
		P.cyl(node, 0.35, 1.6, Vector3(0.6, 3.6, BAYS[3]), steel)
	# les voitures : en apprêt gris et papier de masquage pendant le maquillage, puis repeintes
	var n := 0
	var painter_bay := -1
	for s in shop:
		if n >= mini(BAYS.size(), places()):
			break
		var lift := level >= 2 and n == 0
		var car = P.glb_car(String(s["model"]), node, Vector3(0.6, 1.0 if lift else 0.0, BAYS[n]), 0.0, Color(0.55, 0.56, 0.55), P.NO_COL2)
		if car != null:
			P.box(car, Vector3(1.4, 0.35, 1.5), Vector3(-0.3, 1.35, 0), P.mat(Color(0.9, 0.86, 0.72), 0.95))
			_maybe_drive_in(car, s)
		if painter_bay < 0 and not lift:
			painter_bay = n
		n += 1
	for i in ready_cars.size():
		if n >= BAYS.size():
			break
		var r: Dictionary = ready_cars[i]
		if String(r.get("lieu", "atelier")) == "hangar":
			continue
		P.glb_car(String(r["model"]), node, Vector3(0.6, 0.0, BAYS[n]), 0.0, car_color(r), P.NO_COL2)
		n += 1
	# le peintre au pistolet, dans un nuage de peinture
	if painter_bay >= 0:
		var pt = PERSON.new()
		node.add_child(pt)
		pt.setup(main, "passant", Color(0.78, 0.75, 0.66), Color(0.25, 0.25, 0.25), "cap")
		pt.position = Vector3(-2.2, 0, BAYS[painter_bay] + 0.3)
		pt.rotation.y = PI / 2.0
		pt.state = "idle"
		var mist := P.mat(Color(0.75, 0.75, 0.78, 0.25), 0.9)
		mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var cloud := P.sphere(node, 0.55, Vector3(-1.3, 1.2, BAYS[painter_bay] + 0.3), mist)
		var tw := cloud.create_tween().set_loops()
		tw.tween_property(cloud, "scale", Vector3(1.3, 1.1, 1.3), 1.2)
		tw.tween_property(cloud, "scale", Vector3(0.8, 0.8, 0.8), 1.2)
	var mech = PERSON.new()
	node.add_child(mech)
	mech.setup(main, "passant", Color(0.2, 0.25, 0.4), Color(0.2, 0.25, 0.4), "cap")
	mech.position = Vector3(5.3, 0, 3.0)
	mech.rotation.y = PI / 2.0
	mech.state = "idle"
	if dealer:
		_showroom()
	main._click_area(node, Vector3(4.6, 2.0, 0), Vector3(1.0, 4.0, 10.0), func(): emp.open("recel_garage"))


# ---- niveau 3 : la concession, sur le terrain voisin au nord (l'ancienne salle de boxe), grande vitrine sur Maxwell Street
func _import_lot() -> void:
	# derrière la concession, jusqu'à la rue qui longe le parc : le parking des voitures importées qui attendent
	# d'être vendues (celles qui ne tiennent pas dans la vitrine). Sans concession : un jardinet clôturé.
	var g := Node3D.new()
	g.name = "ParkingImport"
	g.position = -POS                                   # coordonnées du monde
	node.add_child(g)
	var ax0 := -43.5
	var ax1 := -36.2
	var az0 := 18.6
	var az1 := 45.0
	var white := P.mat(Color(0.92, 0.9, 0.86), 0.7)
	if not concession():
		var grass: Material = NAT.grass(Color(0.28, 0.42, 0.2), false)
		P.box(g, Vector3(ax1 - ax0, 0.12, az1 - az0), Vector3((ax0 + ax1) / 2.0, 0.0, (az0 + az1) / 2.0), grass)
		P.box(g, Vector3(4.6, 0.12, az1 - 33.4), Vector3(-33.9, 0.0, (33.4 + az1) / 2.0), grass)
		for k in int((az1 - az0) / 0.35):
			P.box(g, Vector3(0.06, 0.8, 0.08), Vector3(ax0 + 0.12, 0.45, az0 + 0.2 + k * 0.35), white)
		P.box(g, Vector3(0.05, 0.06, az1 - az0), Vector3(ax0 + 0.12, 0.65, (az0 + az1) / 2.0), white)
		for tp in [Vector3(-40.0, 0, 24.0), Vector3(-39.5, 0, 33.0), Vector3(-34.0, 0, 40.0)]:
			P.cyl(g, 0.18, 2.4, tp + Vector3(0, 1.2, 0), P.mat(Color(0.3, 0.22, 0.15), 0.95))
			NAT.leaf(g, 1.8, tp + Vector3(0, 3.3, 0), Color(0.2, 0.42, 0.18))
			NAT.leaf(g, 1.2, tp + Vector3(0.7, 2.8, 0.8), Color(0.24, 0.46, 0.2))
		return
	var asphalt := P.tmat(Color(0.2, 0.2, 0.2), "asphalte", 3.0)
	var steel := P.metal(Color(0.5, 0.52, 0.55), 0.4)
	# concession agrandie : le terrain le long de State Street (libéré par la tonnellerie, le barbier et la boulangerie),
	# celui qui longe la rue du parc et celui derrière la vitrine
	az0 = 12.5
	P.box(g, Vector3(ax1 - ax0, 0.08, az1 - az0), Vector3((ax0 + ax1) / 2.0, 0.02, (az0 + az1) / 2.0), asphalt)
	P.box(g, Vector3(-22.3 - ax1, 0.08, 21.3 - az0), Vector3((ax1 - 22.3) / 2.0, 0.02, (az0 + 21.3) / 2.0), asphalt)
	P.box(g, Vector3(4.6, 0.08, az1 - 33.4), Vector3(-33.9, 0.02, (33.4 + az1) / 2.0), asphalt)
	var slots: Array = []
	# 9 places en épi face à State Street, capot vers la rue (la vitrine extérieure de la concession)
	for k0 in 9:
		var fx := -42.1 + k0 * 2.35
		P.box(g, Vector3(0.1, 0.02, 4.8), Vector3(fx - 1.17, 0.07, 16.6), white)
		slots.append([Vector3(fx, 0.06, 16.4), PI / 2.0])
	P.box(g, Vector3(0.1, 0.02, 4.8), Vector3(-42.1 + 9 * 2.35 - 1.17, 0.07, 16.6), white)
	# 9 places le long de la rue du parc
	for k in 9:
		var sz := 22.6 + k * 2.45
		P.box(g, Vector3(4.6, 0.02, 0.1), Vector3(-39.6, 0.07, sz - 1.22), white)
		slots.append([Vector3(-39.4, 0.06, sz), 0.0])
	# 4 places derrière la vitrine (deux colonnes, deux rangs)
	for k2 in 2:
		for r2 in 2:
			slots.append([Vector3(-35.1 + k2 * 2.4, 0.06, 36.4 + r2 * 5.4), PI / 2.0])
	P.box(g, Vector3(0.1, 0.02, 10.8), Vector3(-33.9, 0.07, 39.1), white)
	# chaînes basses le long du trottoir de State Street
	for bx in 11:
		P.cyl(g, 0.06, 0.6, Vector3(-43.2 + bx * 2.08, 0.32, 12.7), steel)
	P.box(g, Vector3(20.9, 0.03, 0.03), Vector3(-32.8, 0.5, 12.7), P.metal(Color(0.7, 0.6, 0.3), 0.3))
	# grillage côté rue, avec le portail ouvert (l'entrée par la rue qui longe le parc), deux lampadaires
	for fz in [[az0, 25.6], [29.4, az1]]:
		var z0f: float = fz[0]
		var z1f: float = fz[1]
		P.box(g, Vector3(0.05, 1.6, z1f - z0f), Vector3(ax0 + 0.1, 0.95, (z0f + z1f) / 2.0), P.mat(Color(0.55, 0.57, 0.6, 0.55), 0.5))
		var n_posts := int((z1f - z0f) / 2.5) + 1
		for p in n_posts:
			P.box(g, Vector3(0.08, 1.8, 0.08), Vector3(ax0 + 0.1, 0.9, z0f + p * (z1f - z0f) / maxf(1.0, n_posts - 1)), steel)
	var gate := P.box(g, Vector3(0.05, 1.5, 3.6), Vector3(ax0 + 1.8, 0.9, 27.5), steel)
	gate.rotation.y = PI * 0.42
	# deux lampadaires (propres au parking : il est reconstruit chaque jour, pas question de les ajouter à ceux de la ville)
	for lz in [22.0, 38.0]:
		P.cyl(g, 0.07, 4.2, Vector3(ax1 - 0.4, 2.1, lz), P.mat(Color(0.1, 0.1, 0.1), 0.5))
		P.sphere(g, 0.22, Vector3(ax1 - 0.4, 4.3, lz), main.street_lamp_glass if main.street_lamp_glass != null else P.emissive(Color(1.0, 0.85, 0.55), 1.5))
	# l'enseigne au-dessus de l'entrée
	P.cyl(g, 0.07, 3.6, Vector3(ax0 + 0.2, 1.8, 25.4), steel)
	P.cyl(g, 0.07, 3.6, Vector3(ax0 + 0.2, 1.8, 29.6), steel)
	P.box(g, Vector3(0.12, 0.9, 4.4), Vector3(ax0 + 0.2, 3.85, 27.5), P.mat(Color(0.06, 0.1, 0.16), 0.5))
	var sl := _lbl3(g, "HUDSON · KOWALSKI & FILS\nVOITURES D'IMPORT", Vector3(ax0 + 0.12, 3.85, 27.5), 30, Color(1.0, 0.85, 0.5), -PI / 2.0, 0.006)
	main.shop_neons.append({"label": sl, "col": Color(2.4, 1.9, 1.0), "flick": false})
	# les voitures en attente : tout ce qui ne tient pas dans la vitrine (deux places)
	var i := 0
	for sid in showroom.slice(2):
		if i >= slots.size():
			break
		var im: Dictionary = IMPORTS.get(String(sid), {})
		if im.is_empty():
			continue
		var sp: Array = slots[i]
		import_car(im, g, sp[0], float(sp[1]))
		i += 1
	# une étiquette de prix sur le pare-brise de la première, et un vendeur qui fait le tour
	if i > 0:
		var v = PERSON.new()
		g.add_child(v)
		v.setup(main, "passant", Color(0.2, 0.22, 0.3), Color(0.12, 0.12, 0.12), "fedora")
		v.state = "idle"
		v.position = Vector3(-37.0, 0.06, 21.5)
		v.rotation.y = -PI / 2.0


func _showroom() -> void:
	var h := Node3D.new()
	h.position = Vector3(-2.25, 0, -12.0)            # 13,5 m sur 11 m, de x = -9 à 4,5 et de z = -5,5 à 5,5
	node.add_child(h)
	var W := 13.5
	var D := 11.0
	var x0 := -6.75
	var x1 := 6.75
	var marble_w := P.mat(Color(0.92, 0.9, 0.86), 0.12)
	var marble_b := P.mat(Color(0.08, 0.08, 0.09), 0.12)
	var chrome := P.metal(Color(0.85, 0.86, 0.84), 0.15)
	var brass := P.metal(Color(0.85, 0.68, 0.3), 0.25)
	var cream := P.mat(Color(0.86, 0.8, 0.68), 0.8)
	var velvet := P.mat(Color(0.55, 0.06, 0.08), 0.8)
	var navy := P.mat(Color(0.06, 0.1, 0.16), 0.5)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.65, 0.8, 0.9, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	# sol en damier de marbre
	for ix in 13:
		for iz in 11:
			P.box(h, Vector3(W / 13.0, 0.06, 1.0), Vector3(x0 + (ix + 0.5) * W / 13.0, 0.04, -5.0 + iz), marble_w if (ix + iz) % 2 == 0 else marble_b)
	# murs du fond (ouest et nord) crème à pilastres ; côté sud un muret ; façade est entièrement vitrée
	P.box(h, Vector3(0.3, 5.0, D), Vector3(x0, 2.5, 0), cream)
	P.box(h, Vector3(W, 5.0, 0.3), Vector3(0, 2.5, -D / 2.0), cream)
	P.box(h, Vector3(W, 0.9, 0.3), Vector3(0, 0.45, D / 2.0), cream)
	for pz in [-3.6, -1.2, 1.2, 3.6]:
		P.box(h, Vector3(0.12, 5.0, 0.4), Vector3(x0 + 0.2, 2.5, pz), P.mat(Color(0.75, 0.68, 0.55), 0.6))
	for px in [-4.5, -1.5, 1.5, 4.5]:
		P.box(h, Vector3(0.4, 5.0, 0.12), Vector3(px, 2.5, -D / 2.0 + 0.2), P.mat(Color(0.75, 0.68, 0.55), 0.6))
	P.box(h, Vector3(0.05, 4.2, D), Vector3(x1, 2.1, 0), glass)
	for gz in [-5.4, -3.2, -1.1, 1.1, 3.2, 5.4]:
		P.box(h, Vector3(0.1, 4.2, 0.1), Vector3(x1, 2.1, gz), chrome)
	P.box(h, Vector3(0.14, 0.12, D), Vector3(x1, 4.22, 0), chrome)
	P.box(h, Vector3(0.3, 0.35, D), Vector3(x1, 0.18, 0), marble_b)
	# l'auvent chromé au-dessus de l'entrée et les portes vitrées
	P.box(h, Vector3(1.6, 0.12, 4.0), Vector3(x1 + 0.8, 3.2, 0), chrome)
	P.box(h, Vector3(0.06, 2.6, 2.2), Vector3(x1 + 0.02, 1.3, 0), P.mat(Color(0.75, 0.88, 0.95, 0.3), 0.05))
	# l'emblème Hudson sur le mur du fond, dans un cadre doré, tourné vers la vitrine
	P.box(h, Vector3(0.08, 1.6, 4.4), Vector3(x0 + 0.25, 3.5, 0), navy)
	P.box(h, Vector3(0.05, 1.8, 4.6), Vector3(x0 + 0.21, 3.5, 0), brass)
	_lbl3(h, "HUDSON", Vector3(x0 + 0.32, 3.7, 0), 96, Color(1.0, 0.85, 0.5))
	_lbl3(h, "Concessionnaire agréé · Kowalski & Fils", Vector3(x0 + 0.32, 3.15, 0), 26, Color(0.9, 0.88, 0.8), PI / 2.0, 0.005)
	# la vedette sur son plateau tournant, deux Hudson de part et d'autre, les importées en vitrine
	var turn := Node3D.new()
	turn.position = Vector3(-1.5, 0, 0)
	h.add_child(turn)
	P.cyl(turn, 2.7, 0.18, Vector3(0, 0.12, 0), chrome)
	P.cyl(turn, 2.5, 0.04, Vector3(0, 0.23, 0), P.mat(Color(0.15, 0.15, 0.17), 0.3))
	P.glb_car("hudson51", turn, Vector3(0, 0.25, 0), 0.0, Color(0.55, 0.06, 0.06), Color(0.9, 0.87, 0.78))
	var tw := turn.create_tween().set_loops()
	tw.tween_property(turn, "rotation:y", TAU, 14.0).from(0.0)
	P.glb_car("hudson51", h, Vector3(-3.6, 0.07, -3.6), 0.25, Color(0.08, 0.22, 0.38), Color(0.88, 0.85, 0.76))
	P.glb_car("hudson51", h, Vector3(-3.6, 0.07, 3.6), -0.25, Color(0.85, 0.82, 0.72), Color(0.2, 0.25, 0.3))
	var shown := 0
	for sid in showroom:
		if shown >= 2:
			break
		var im: Dictionary = IMPORTS.get(String(sid), {})
		if im.is_empty():
			continue
		import_car(im, h, Vector3(3.6, 0.07, -3.0 + shown * 6.0), PI / 2.0 + (0.3 if shown == 0 else -0.3))
		shown += 1
	# cordons de velours sur poteaux dorés autour du plateau
	for a in 10:
		var ang := a * TAU / 10.0
		var pp := Vector3(-1.5 + cos(ang) * 3.2, 0, sin(ang) * 3.2)
		P.cyl(h, 0.04, 0.9, pp + Vector3(0, 0.45, 0), brass)
		P.sphere(h, 0.07, pp + Vector3(0, 0.92, 0), brass)
		var nx := Vector3(-1.5 + cos(ang + TAU / 10.0) * 3.2, 0, sin(ang + TAU / 10.0) * 3.2)
		var rope := P.box(h, Vector3(0.04, 0.04, pp.distance_to(nx)), (pp + nx) / 2.0 + Vector3(0, 0.75, 0), velvet)
		var dv := nx - pp
		rope.rotation.y = atan2(dv.x, dv.z)
	# trois lustres
	for cz in [-3.0, 0.0, 3.0]:
		P.cyl(h, 0.02, 0.9, Vector3(-1.5, 4.55, cz), brass)
		P.sphere(h, 0.28, Vector3(-1.5, 4.0, cz), P.emissive(Color(1.0, 0.92, 0.75), 2.2))
		for k in 6:
			var ka := k * TAU / 6.0
			P.sphere(h, 0.06, Vector3(-1.5 + cos(ka) * 0.45, 3.9, cz + sin(ka) * 0.45), P.emissive(Color(1.0, 0.9, 0.7), 2.5))
		P.light(h, Vector3(-1.5, 3.6, cz), 9.0, Color(1.0, 0.94, 0.82), 2.0)
	# le bureau du vendeur, deux fauteuils, des palmiers en pot
	P.box(h, Vector3(0.8, 0.8, 1.6), Vector3(x0 + 1.3, 0.45, -4.0), P.mat(Color(0.3, 0.16, 0.08), 0.35))
	P.box(h, Vector3(0.9, 0.05, 1.7), Vector3(x0 + 1.3, 0.87, -4.0), P.mat(Color(0.12, 0.08, 0.05), 0.2))
	for fz in [-4.5, -3.4]:
		P.box(h, Vector3(0.6, 0.5, 0.6), Vector3(x0 + 2.4, 0.3, fz), velvet)
	var seller = PERSON.new()
	h.add_child(seller)
	seller.setup(main, "passant", Color(0.82, 0.8, 0.74), Color(0.85, 0.82, 0.74), "fedora")
	seller.position = Vector3(x0 + 0.7, 0.07, -4.0)
	seller.rotation.y = PI / 2.0
	seller.state = "idle"
	for pz2 in [-4.8, 4.8]:
		for px2 in [x0 + 0.6, x1 - 0.6]:
			P.cyl(h, 0.3, 0.55, Vector3(px2, 0.35, pz2), P.mat(Color(0.75, 0.4, 0.2), 0.6))
			for f in 5:
				var leaf := P.box(h, Vector3(0.12, 0.9, 0.04), Vector3(px2, 1.0, pz2), P.mat(Color(0.15, 0.4, 0.15), 0.8))
				leaf.rotation = Vector3(0.6 * cos(f * 1.25), f * 1.25, 0.6 * sin(f * 1.25))
	# fanions tendus le long de la vitrine
	for k2 in 16:
		var fc: Color = [Color(0.7, 0.1, 0.1), Color(0.92, 0.9, 0.85), Color(0.1, 0.25, 0.55)][k2 % 3]
		var fl := P.box(h, Vector3(0.02, 0.35, 0.3), Vector3(x1 + 0.25, 4.5, -5.2 + k2 * 0.69), P.mat(fc, 0.8))
		fl.rotation.x = PI / 4.0
	# la grande enseigne néon au-dessus de la vitrine, et le pylône au coin du trottoir
	P.box(h, Vector3(0.2, 1.4, 8.0), Vector3(x1 + 0.1, 5.6, 0), navy)
	P.box(h, Vector3(0.25, 0.08, 8.2), Vector3(x1 + 0.1, 6.32, 0), chrome)
	for sz in [-3.6, 3.6]:
		P.box(h, Vector3(0.15, 1.4, 0.15), Vector3(x1 + 0.1, 4.6, sz), steel_mat())
	var big := _lbl3(h, "HUDSON", Vector3(x1 + 0.22, 5.65, 0), 120, Color(2.6, 0.55, 0.45), PI / 2.0, 0.0085)
	main.shop_neons.append({"label": big, "col": Color(2.6, 0.55, 0.45), "flick": false})
	P.light(h, Vector3(x1 + 1.5, 5.6, 0), 8.0, Color(1.0, 0.45, 0.35), 1.6)
	var py := Node3D.new()
	py.position = Vector3(x1 + 2.2, 0, D / 2.0 + 0.2)
	h.add_child(py)
	P.box(py, Vector3(0.5, 6.0, 0.5), Vector3(0, 3.0, 0), navy)
	P.box(py, Vector3(1.6, 2.6, 0.12), Vector3(0, 5.0, 0), navy)
	for sd in [-1.0, 1.0]:
		var vl := _lbl3(py, "H\nU\nD\nS\nO\nN", Vector3(0, 5.0, 0.07 * sd), 44, Color(2.4, 0.9, 0.5), 0.0 if sd > 0.0 else PI, 0.006)
		main.shop_neons.append({"label": vl, "col": Color(2.4, 0.9, 0.5), "flick": false})
	P.sphere(py, 0.22, Vector3(0, 6.5, 0), P.emissive(Color(1.0, 0.85, 0.5), 3.0))
	# éclairage de la vitrine depuis le trottoir
	for lz in [-3.5, 3.5]:
		P.light(h, Vector3(x1 + 1.2, 1.2, lz), 6.0, Color(1.0, 0.92, 0.78), 1.2)
	main._click_area(h, Vector3(x1, 2.0, 0), Vector3(1.0, 4.0, D), func(): emp.open("recel_garage"))


func steel_mat() -> StandardMaterial3D:
	return P.metal(Color(0.45, 0.47, 0.5), 0.4)


func _maybe_drive_in(car: Node3D, s: Dictionary) -> void:
	# une voiture qui vient d'être volée arrive par Maxwell Street, tourne et entre dans l'atelier
	if not drive_in.has(s):
		return
	drive_in.erase(s)
	var target: Vector3 = car.position
	car.position = Vector3(10.0, 0, -13.0)
	car.rotation.y = -PI / 2.0                     # descend Maxwell Street depuis State Street
	var tw := car.create_tween()
	tw.tween_property(car, "position", Vector3(10.0, 0, target.z), 2.5)
	tw.tween_property(car, "rotation:y", 0.0, 0.6)  # se met face à la rue…
	tw.tween_property(car, "position", target, 2.0).set_ease(Tween.EASE_OUT)   # … et entre en marche arrière


# ================================================================== LA PLANQUE DERRIÈRE LE HANGAR EU EXPORT
# Un petit hangar en tôle ondulée, caché derrière « EU Export Limited Inc. » : les voitures maquillées y attendent
# leur traversée sous des bâches, au lieu de rester dans l'atelier où un policier curieux peut relever un numéro.

const HANGAR_PRICE := 12000.0
const HANGAR_CAP := 4
const HANGAR_POS := Vector3(3.2, 0, 27.0)
const ATELIER_RISK := 0.02           # par voiture maquillée laissée à l'atelier, et par jour
var hangar := false
var hangar_node: Node3D


func hangar_ok() -> bool:
	return main.eur != null and bool(main.eur.exp_wh)


func in_hangar() -> int:
	var n := 0
	for r in ready_cars:
		if String(r.get("lieu", "atelier")) == "hangar":
			n += 1
	return n


func buy_hangar() -> void:
	if hangar or level == 0 or not hangar_ok() or not _pay(HANGAR_PRICE * _era()):
		return
	hangar = true
	_stash()
	main.show_banner("Un hangar en tôle, derrière EU Export : les voitures maquillées y dorment sous des bâches en attendant le bateau.")
	refresh_visuals()
	emp.refresh()


func _stash() -> int:
	# les voitures prêtes passent de l'atelier à la planque tant qu'il reste de la place
	if not hangar:
		return 0
	var moved := 0
	for r in ready_cars:
		if String(r.get("lieu", "atelier")) != "hangar" and in_hangar() < HANGAR_CAP:
			r["lieu"] = "hangar"
			to_hangar.append(r)
			moved += 1
	return moved


func _atelier_risk() -> String:
	# une voiture maquillée qui traîne à l'atelier finit par attirer l'attention
	for r in ready_cars.duplicate():
		if String(r.get("lieu", "atelier")) == "atelier" and randf() < ATELIER_RISK:
			if main.bribes != null:
				main.bribes.offer("Le numéro de châssis", "Un inspecteur de la police d'État s'attarde au garage Kowalski, devant la %s. Il a relevé le vrai numéro de châssis… et il a des enfants à nourrir." % r["nom"],
					snappedf(maxf(60.0, float(r["prime"]) * 0.5), 5.0), "sergent", _chassis_ok.bind(r), _chassis_seized.bind(r), "Le laisser saisir la voiture (dossier +3)", "Lui faire oublier le numéro")
				return "un inspecteur au garage"
			_chassis_seized(r)
			return "%s saisie au garage" % r["nom"]
	return ""


func refresh_hangar() -> void:
	if hangar_node != null and is_instance_valid(hangar_node):
		hangar_node.queue_free()
	hangar_node = null
	if not hangar or main.level0 == null:
		return
	var g := Node3D.new()
	g.position = HANGAR_POS
	main.level0.add_child(g)
	hangar_node = g
	var tin := P.metal(Color(0.5, 0.52, 0.5), 0.6)
	var tin_dark := P.metal(Color(0.36, 0.38, 0.37), 0.6)
	var rust := P.mat(Color(0.45, 0.25, 0.14), 0.9)
	P.box(g, Vector3(10.0, 0.1, 10.0), Vector3(0, 0.05, 0), P.mat(Color(0.38, 0.37, 0.35), 0.95))
	# en coupe : murs hauts au fond (nord) et à l'ouest (contre EU Export), muret côté est ;
	# la façade sud, sur l'impasse, est grande ouverte
	for i in 25:
		P.box(g, Vector3(0.38, 3.2, 0.06), Vector3(-4.8 + i * 0.4, 1.6, -5.0), tin if i % 2 == 0 else tin_dark)
	for j in 25:
		P.box(g, Vector3(0.06, 3.2, 0.38), Vector3(-5.0, 1.6, -4.8 + j * 0.4), tin if j % 2 == 0 else tin_dark)
	P.box(g, Vector3(0.06, 0.8, 10.0), Vector3(5.0, 0.4, 0), tin_dark)
	for px in [-4.9, 4.9]:
		P.box(g, Vector3(0.25, 3.2, 0.25), Vector3(px, 1.6, 5.0), tin_dark)
	# l'ossature en arc (le toit est retiré pour la vue en coupe), quelques plaques de rouille
	for rz in [-4.0, -1.3, 1.3, 4.0]:
		for k in 6:
			var a0 := PI * k / 6.0
			var a1 := PI * (k + 1) / 6.0
			var p0 := Vector3(-5.0 * cos(a0), 3.2 + 1.8 * sin(a0), rz)
			var p1 := Vector3(-5.0 * cos(a1), 3.2 + 1.8 * sin(a1), rz)
			var rib := P.box(g, Vector3(p0.distance_to(p1), 0.1, 0.1), (p0 + p1) / 2.0, P.mat(Color(0.2, 0.2, 0.2), 0.6))
			rib.rotation.z = atan2(p1.y - p0.y, p1.x - p0.x)
	for rp in [Vector3(-2.0, 2.2, -4.96), Vector3(-4.96, 1.1, 2.0)]:
		P.box(g, Vector3(0.9, 0.6, 0.02) if rp.z < -4.0 else Vector3(0.02, 0.6, 0.9), rp, rust)
	# la porte coulissante repoussée contre le mur ouest, et le panneau sur le linteau
	P.box(g, Vector3(0.08, 2.8, 3.0), Vector3(-4.85, 1.4, 3.4), tin)
	var sg := P.label(g, "PROPRIÉTÉ PRIVÉE · DÉFENSE D'ENTRER", Vector3(0, 3.0, 5.1), 24, Color(0.85, 0.2, 0.15))
	sg.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sg.outline_size = 0
	P.box(g, Vector3(9.8, 0.35, 0.12), Vector3(0, 3.0, 5.0), tin_dark)
	P.light(g, Vector3(0, 3.6, 0), 10.0, Color(1.0, 0.85, 0.6), 1.2)
	P.sphere(g, 0.1, Vector3(0, 3.9, 0), P.emissive(Color(1.0, 0.85, 0.55), 2.5))
	# quatre places : les voitures maquillées, garées en marche arrière, capot vers l'impasse
	var n := 0
	for r in ready_cars:
		if String(r.get("lieu", "atelier")) != "hangar" or n >= SPOTS.size():
			continue
		var car = P.glb_car(String(r["model"]), g, SPOTS[n], -PI / 2.0, car_color(r), P.NO_COL2)
		if car != null and to_hangar.has(r):
			_drive_to_hangar(car, SPOTS[n], to_hangar.find(r))
		n += 1
	to_hangar.clear()
	# un gardien et son chien, à la porte
	var gd = PERSON.new()
	g.add_child(gd)
	gd.setup(main, "gangster", Color(0.25, 0.22, 0.18), Color(0.15, 0.12, 0.1), "cap")
	gd.state = "idle"
	gd.position = Vector3(6.0, 0, 5.7)
	gd.rotation.y = 0.4
	gd.set_weapon("pompe")
	var dog := Node3D.new()
	dog.position = Vector3(6.8, 0, 6.0)
	g.add_child(dog)
	var fur := P.mat(Color(0.18, 0.13, 0.08), 0.9)
	P.box(dog, Vector3(0.55, 0.22, 0.2), Vector3(0, 0.35, 0), fur)
	P.box(dog, Vector3(0.18, 0.18, 0.16), Vector3(0.33, 0.48, 0), fur)
	for lx in [-0.2, 0.2]:
		for lz in [-0.07, 0.07]:
			P.box(dog, Vector3(0.05, 0.25, 0.05), Vector3(lx, 0.13, lz), fur)
	main._click_area(g, Vector3(0, 1.5, 0), Vector3(10.0, 3.0, 10.0), func(): emp.open("recel_garage"))


const SPOTS := [Vector3(-3.75, 0, -1.6), Vector3(-1.25, 0, -1.6), Vector3(1.25, 0, -1.6), Vector3(3.75, 0, -1.6)]
const CAR_COLS := [Color(0.08, 0.08, 0.1), Color(0.45, 0.06, 0.06), Color(0.1, 0.22, 0.14), Color(0.12, 0.18, 0.36), Color(0.78, 0.74, 0.62),
	Color(0.35, 0.36, 0.38), Color(0.5, 0.3, 0.16), Color(0.55, 0.62, 0.68), Color(0.2, 0.12, 0.25), Color(0.85, 0.83, 0.78)]
var to_hangar: Array = []           # voitures qui viennent de passer en planque : elles y roulent depuis l'atelier


func car_color(r: Dictionary) -> Color:
	# chaque voiture maquillée reçoit sa nouvelle couleur une fois pour toutes (gardée dans la sauvegarde)
	if not r.has("col"):
		r["col"] = (CAR_COLS[randi() % CAR_COLS.size()] as Color).to_html(false)
	return Color.html(String(r["col"]))


func _drive_to_hangar(car: Node3D, spot: Vector3, order: int) -> void:
	# elle sort de l'atelier Kowalski, traverse Maxwell Street, remonte l'impasse,
	# dépasse sa place puis recule en braquant jusqu'au fond de la planque
	var hz: float = 36.3 - HANGAR_POS.z                # main.IMPASSE_Z
	var start := POS + Vector3(2.0, 0, -2.7) - HANGAR_POS
	var final_pos := car.position
	car.position = start
	car.rotation.y = 0.0
	car.visible = false
	var tw := car.create_tween()
	tw.tween_interval(1.0 + order * 7.0)
	tw.tween_callback(func(): car.visible = true)
	tw.tween_property(car, "position", Vector3(start.x + 6.0, 0, hz), 1.6).set_ease(Tween.EASE_IN)
	tw.tween_property(car, "position", Vector3(spot.x + 4.6, 0, hz + 0.4), (spot.x + 4.6 - start.x - 6.0) / 6.0)
	tw.tween_interval(0.5)
	# marche arrière : l'arrière pivote vers la porte
	tw.tween_property(car, "rotation:y", -PI / 2.0, 1.6)
	tw.parallel().tween_property(car, "position", Vector3(spot.x, 0, 6.2), 1.6)
	tw.tween_property(car, "position", final_pos, 2.4).set_ease(Tween.EASE_OUT)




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
		var b = main._btn_m(("Acheter le garage" if level == 0 else "Améliorer : %s" % nx["nom"]) + " · %s" % main._usd(cost), func(): upgrade(), 14)
		b.disabled = float(main.money) < cost
		c.add_child(b)
		c.add_child(main._wrap(String(nx["info"]), 12, MUTED))
	if level == 0:
		return
	c.add_child(main._lbl("Niveau : %s · %d place(s) à l'atelier" % [LEVELS[level - 1]["nom"], places()], 14, GREEN))
	# entrées à l'atelier
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("À l'atelier (%d / %d)" % [shop.size(), places()], 16, GOLD))
	for s in shop:
		c.add_child(main._lbl("🎨 %s · %s" % [s["nom"], when(s, "prête")], 13, CREAM))
	var rt := _row(c)
	var bt = main._btn_m("Acheter une voiture aux voleurs du quartier · %s" % main._usd(thief_price()), func(): buy_from_thieves(), 12)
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
	# la planque derrière le hangar EU Export
	if hangar:
		c.add_child(main._wrap("🛡 Planque derrière EU Export : %d / %d voitures garées à l'abri, au bout de l'impasse Kowalski. Celles qui restent à l'atelier risquent chaque jour d'être repérées (%d %%)." % [in_hangar(), HANGAR_CAP, int(ATELIER_RISK * 100)], 12, MUTED))
	else:
		c.add_child(main._wrap("Une voiture maquillée qui traîne à l'atelier risque chaque jour d'être repérée par un inspecteur (%d %% par voiture). Un petit hangar en tôle caché derrière EU Export les mettrait à l'abri (%d places) en attendant leur export." % [int(ATELIER_RISK * 100), HANGAR_CAP], 12, MUTED))
		var bh = main._btn_m("Construire la planque derrière EU Export · %s" % main._usd(HANGAR_PRICE * _era()), func(): buy_hangar(), 13)
		bh.disabled = not hangar_ok() or float(main.money) < HANGAR_PRICE * _era()
		if not hangar_ok():
			bh.tooltip_text = "Il faut d'abord le hangar EU Export (Outre-mer → Commerce transatlantique)."
		c.add_child(bh)
	for j in ready_cars.size():
		var jj: int = j
		var o2: Dictionary = ready_cars[j]
		var r := _row(c)
		var at_h := String(o2.get("lieu", "atelier")) == "hangar"
		r.add_child(main._fixed(main._lbl(("🛡 %s · planque" if at_h else "🚗 %s · atelier") % o2["nom"], 13, CREAM if at_h else Color(1.0, 0.75, 0.5)), 300))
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
		var bsh = main._btn_m("Embarquer %d voiture(s)%s" % [sel.size(), " dans la cale du Santa Rosalia" if shipped else " · fret %s" % main._usd(ship_fee())], func(): ship(), 13)
		bsh.disabled = sel.is_empty() or float(main.money) < ship_fee()
		rd.add_child(bsh)
		for v in voyages:
			c.add_child(main._lbl("   🚢 %d voiture(s) vers %s · %s" % [v["cars"].size(), DESTS[v["dest"]]["nom"], when(v, "arrivée")], 12, CREAM))
		# imports européens par la Suisse
		c.add_child(HSeparator.new())
		c.add_child(main._lbl("🇨🇭 Importer des voitures européennes par la Suisse", 16, GOLD))
		var e = main.eur
		if e == null or not bool(e.account):
			c.add_child(main._lbl("Il faut un compte en Suisse.", 12, MUTED))
		else:
			c.add_child(main._wrap("Commandées à Genève et payées en francs suisses, elles arrivent en %d jours et se vendent en argent propre : une par jour, jusqu'à 4 par jour quand le parking déborde. En stock : %d (%d vente(s) par jour en ce moment)." % [SEA_DAYS + 3, showroom.size(), daily_sales()], 12, MUTED))
			if not showroom.is_empty():
				var counts := {}
				for sid in showroom:
					counts[sid] = int(counts.get(sid, 0)) + 1
				c.add_child(main._lbl("Solder tout de suite (−25 %) :", 12, MUTED))
				var rs := HFlowContainer.new()             # passe à la ligne si beaucoup de modèles
				rs.add_theme_constant_override("h_separation", 6)
				c.add_child(rs)
				for sid2 in counts:
					var cid: String = sid2
					rs.add_child(main._btn("%s ×%d" % [String(IMPORTS[cid]["nom"]).split(" (")[0].split(" «")[0], int(counts[cid])], func(): clearance(cid), 11))
			for id in IMPORTS:
				var iid: String = id
				var im: Dictionary = IMPORTS[id]
				if not E.era_ok(im, main.cal_date()) and not main.menu_all():
					continue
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
				c.add_child(main._lbl("Voitures européennes de collection pour le Parrain (Rolls-Royce, Porsche, Lancia, Ferrari, Aston Martin, Bentley)", 13, GOLD))
				for x in VG.EXPORT:
					var xid: String = x
					var cd: Dictionary = E.COLLECTION.get(x, {})
					if cd.is_empty():
						continue
					if not emp.collection.has(x) and not main.vg.shipping(x) and not E.era_ok(cd, main.cal_date()) and not main.menu_all():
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
	return {"level": level, "shop": shop, "ready": ready_cars, "dest": dest, "voyages": voyages, "imports": imports, "showroom": showroom, "thief_cd": thief_cd, "earned": earned, "hangar": hangar}


func load_data(d: Dictionary) -> void:
	level = clampi(int(d.get("level", 0)), 0, LEVELS.size())
	dest = String(d.get("dest", "naples"))
	if not DESTS.has(dest):
		dest = "naples"
	thief_cd = int(d.get("thief_cd", 0))
	hangar = bool(d.get("hangar", false))
	earned = float(d.get("earned", 0.0))
	shop = []
	for s in d.get("shop", []):
		if typeof(s) == TYPE_DICTIONARY:
			shop.append({"model": String(s.get("model", "sedan")), "nom": String(s.get("nom", "voiture")), "prime": float(s.get("prime", 600.0)), "jour": int(s.get("jour", 0)), "m": int(s.get("m", 0))})
	ready_cars = []
	for r in d.get("ready", []):
		if typeof(r) == TYPE_DICTIONARY:
			var rc := {"model": String(r.get("model", "sedan")), "nom": String(r.get("nom", "voiture")), "prime": float(r.get("prime", 600.0)), "lieu": String(r.get("lieu", "atelier"))}
			if r.has("col"):
				rc["col"] = String(r["col"])
			ready_cars.append(rc)
	voyages = []
	for v in d.get("voyages", []):
		if typeof(v) == TYPE_DICTIONARY and DESTS.has(String(v.get("dest", ""))):
			var cars: Array = []
			for c in v.get("cars", []):
				if typeof(c) == TYPE_DICTIONARY:
					cars.append({"model": String(c.get("model", "sedan")), "nom": String(c.get("nom", "voiture")), "prime": float(c.get("prime", 600.0))})
			voyages.append({"cars": cars, "dest": String(v["dest"]), "jour": int(v.get("jour", 0)), "m": int(v.get("m", 0))})
	imports = []
	for im in d.get("imports", []):
		if typeof(im) == TYPE_DICTIONARY and IMPORTS.has(String(im.get("id", ""))):
			imports.append({"id": String(im["id"]), "n": int(im.get("n", 1)), "jour": int(im.get("jour", 0)), "m": int(im.get("m", (int(im.get("h", 6)) - 6) * 60))})
	showroom = []
	for sr in d.get("showroom", []):
		if IMPORTS.has(String(sr)):
			showroom.append(String(sr))
	refresh_visuals()
