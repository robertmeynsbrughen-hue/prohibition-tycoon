extends Node
## La société de transport et son dépôt : le grand hangar de Kinzie Street (vu en coupe, comme la brasserie).
## À vendre tant que personne ne l'a acheté ; ensuite, l'atelier, le parking de la flotte, le bureau du répartiteur,
## le coin des chauffeurs et le quai de chargement. La flotte au repos (camions et semi-remorques) s'y gare.
## La société prend des contrats de transport (argent propre), paie ses chauffeurs, et sert de façade de blanchiment.

const P := preload("res://scripts/props.gd")
const PERSON := preload("res://scripts/person.gd")
const DD := preload("res://scripts/data.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const GREEN := Color(0.55, 0.9, 0.5)
const RED := Color(1.0, 0.45, 0.35)

const ORIGIN := Vector3(19.0, 0, -103.5)     # coin nord-ouest du hangar ; x 0..42 vers l'est, z 0..23 vers la rue (Kinzie)
const W := 42.0
const DEPTH := 23.0
const HH := 8.0
const BAYS := [17.4, 21.8, 26.2, 30.6]        # places du parking (x local), capot vers la porte
const NAMES := ["Lakeshore Trucking Co.", "Kinzie Freight Lines", "Windy City Haulers", "Great Lakes Transport", "Midwest Express Lines"]
const DRIVER_WAGE := 5.0
const MECHANIC_WAGE := 7.0
const DISPATCH_WAGE := 8.0
const UPKEEP := 18.0

var main
var emp
var owned := false
var company := ""
var drivers := 0
var mechanic := false
var dispatcher := false
var contracts: Array = []      # {client, kind ("camion"/"semi"), n, jour, reste}
var offers: Array = []
var offers_day := -99
var earned := 0.0
var done_count := 0
var today := 0.0
var node: Node3D
var parked: Node3D
var _sig := ""
var _built_state := ""


func setup(m, e) -> void:
	main = m
	emp = e


func _era() -> float:
	return float(main.era_price_mult())


func price() -> float:
	return snappedf(12000.0 * _era(), 100.0)


func _year() -> int:
	return int(main.cal_date()[0])


# ================================================================== la flotte

func reserved(kind: String) -> int:
	var n := 0
	for c in contracts:
		if String(c["kind"]) == kind:
			n += int(c["n"])
	return n


func free_trucks() -> int:
	return int(main.own_trucks) - reserved("camion")


func free_semis() -> int:
	return int(main.own_semis) - reserved("semi")


func launder_bonus() -> float:
	return (200.0 + 40.0 * contracts.size()) if owned else 0.0


func buy() -> void:
	if owned or main.money < price():
		return
	main.money -= price()
	main.book("achats", -price())
	owned = true
	if company == "":
		company = NAMES[0]
	drivers = maxi(drivers, 1)
	main.xp_gain("investissement")
	main.headline("UNE NOUVELLE COMPAGNIE DE CAMIONNAGE SUR KINZIE STREET", "« %s » s'installe dans le grand hangar de Kinzie Street. Atelier, répartiteur et chauffeurs : la compagnie promet des livraisons à l'heure dans tout le Midwest." % company)
	_rebuild()
	main._yard_refresh(true)
	emp.refresh()


func rename(n: String) -> void:
	n = n.strip_edges().substr(0, 30)
	if n == "":
		return
	company = n
	_rebuild()
	emp.refresh()


# ================================================================== les contrats

func _clients() -> Array:
	var y := _year()
	var out: Array = [["Épiceries A&P", "camion", 1.0], ["Marshall Field's (grand magasin)", "camion", 1.1], ["Union Stock Yards (viande)", "camion", 1.0], ["Port de Chicago", "semi", 1.0]]
	if main.traf != null and main.traf.at_war():
		out.append(["Armée : convois de Fort Sheridan", "semi", 1.6])
		out.append(["Usine d'armement de Melrose Park", "camion", 1.4])
	if y >= 1946:
		out.append(["Sears, Roebuck (ventes par catalogue)", "semi", 1.2])
		out.append(["Montgomery Ward", "camion", 1.1])
	if y >= 1956:
		out.append(["Inter-États : Chicago – Detroit", "semi", 1.4])
		out.append(["Inter-États : Chicago – St. Louis", "semi", 1.4])
	return out


func _new_offers() -> void:
	offers = []
	var pool := _clients()
	pool.shuffle()
	for i in mini(3, pool.size()):
		var cl: Array = pool[i]
		var kind := String(cl[1])
		var n := randi_range(1, 2 if kind == "semi" else 3)
		var base := randf_range(90.0, 140.0) if kind == "semi" else randf_range(40.0, 70.0)
		offers.append({"client": cl[0], "kind": kind, "n": n, "jour": snappedf(base * n * float(cl[2]) * _era(), 5.0), "reste": randi_range(8, 25)})
	offers_day = int(main.day)


func can_accept(o: Dictionary) -> String:
	var n := int(o["n"])
	if String(o["kind"]) == "semi":
		if free_semis() < n:
			return "Il faut %d semi-remorque(s) libre(s)." % n
	else:
		var keep := 1 if bool(main.warehouse_owned) else 0          # un camion reste pour la navette du bar
		if free_trucks() - keep < n:
			return "Il faut %d camion(s) libre(s) (un camion reste pour livrer le bar)." % n
	if reserved("camion") + reserved("semi") + n > drivers:
		return "Pas assez de chauffeurs : embauches-en."
	return ""


func accept(i: int) -> void:
	if i < 0 or i >= offers.size() or can_accept(offers[i]) != "":
		return
	contracts.append(offers[i].duplicate())
	main.show_banner("Contrat signé avec %s : %s par jour pendant %d jours." % [offers[i]["client"], main._usd(float(offers[i]["jour"])), int(offers[i]["reste"])])
	offers.remove_at(i)
	main._yard_refresh()
	emp.refresh()


func daily_costs() -> float:
	if not owned:
		return 0.0
	return (DRIVER_WAGE * drivers + (MECHANIC_WAGE if mechanic else 0.0) + (DISPATCH_WAGE if dispatcher else 0.0) + UPKEEP) * _era()


func on_day() -> String:
	if not owned:
		return ""
	var cost := daily_costs()
	main.money -= cost
	main.book("transport", -cost)
	var pay := 0.0
	var free_drivers := drivers
	var breaks := 0
	for c in contracts.duplicate():
		var n := int(c["n"])
		var run := 0
		for k in n:
			if free_drivers <= 0:
				break
			free_drivers -= 1
			if randf() < (0.012 if mechanic else 0.04):
				breaks += 1
				var rep := 20.0 * _era()
				main.money -= rep
				main.book("transport", -rep)
			else:
				run += 1
		var p := float(c["jour"]) * float(run) / float(n) * (1.15 if dispatcher else 1.0)
		pay += p
		c["reste"] = int(c["reste"]) - 1
		if int(c["reste"]) <= 0:
			contracts.erase(c)
			done_count += 1
			main.notif("bon", "🚚", "Contrat terminé", "%s a fini le contrat avec %s." % [company, c["client"]], "Voir", func(): emp.open("transport"), "contrat_fin")
	if pay > 0.0:
		main.money += pay
		main.book("transport", pay)
		earned += pay
	today = pay - cost
	if breaks > 0:
		main.notif("alerte", "🔧", "%d panne(s) chez %s" % [breaks, company], "" if mechanic else "Un mécanicien les éviterait.", "Voir", func(): emp.open("transport"), "pannes")
	if int(main.day) - offers_day >= 5 or offers.is_empty():
		_new_offers()
	main._yard_refresh()
	return "transport %s%s" % ["+" if today >= 0.0 else "−", main._usd(absf(today))]


# ================================================================== le hangar

func _process(_delta: float) -> void:
	if main == null or main.level0 == null or bool(main.in_title or main.booting):
		return
	var st := "%s/%s/%s" % [owned, mechanic, company]
	if node == null or not is_instance_valid(node) or st != _built_state:
		_rebuild()


func _rebuild() -> void:
	if main.level0 == null:
		return
	if node != null and is_instance_valid(node):
		node.queue_free()
	_built_state = "%s/%s/%s" % [owned, mechanic, company]
	node = Node3D.new()
	node.name = "HangarKinzie"
	node.position = ORIGIN
	main.level0.add_child(node)
	parked = null
	_sig = ""
	if owned:
		_build_open(node)
		refresh_parked(true)
	else:
		_build_for_sale(node)
	main._click_area(node, Vector3(W / 2.0, 2.0, DEPTH / 2.0), Vector3(W, 4.0, DEPTH), func(): emp.open("transport"))


func _tin_walls(g: Node3D, full: bool) -> void:
	var tin := P.metal(Color(0.55, 0.57, 0.56), 0.55)
	var tin_d := P.metal(Color(0.42, 0.44, 0.44), 0.55)
	for i in int(W / 0.5):
		P.box(g, Vector3(0.48, HH, 0.08), Vector3(0.25 + i * 0.5, HH / 2.0, 0.0), tin if i % 2 == 0 else tin_d)
	for j in int(DEPTH / 0.5):
		P.box(g, Vector3(0.08, HH, 0.48), Vector3(0.0, HH / 2.0, 0.25 + j * 0.5), tin if j % 2 == 0 else tin_d)
	if full:
		P.box(g, Vector3(W, HH, 0.1), Vector3(W / 2.0, HH / 2.0, DEPTH), tin_d)
		P.box(g, Vector3(0.1, HH, DEPTH), Vector3(W, HH / 2.0, DEPTH / 2.0), tin)


func _build_for_sale(g: Node3D) -> void:
	# le hangar fermé, vitres sales, grandes portes coulissantes, panneau « À VENDRE »
	_tin_walls(g, true)
	P.box(g, Vector3(W + 0.6, 0.3, DEPTH + 0.6), Vector3(W / 2.0, HH + 0.15, DEPTH / 2.0), P.metal(Color(0.3, 0.31, 0.3), 0.6))
	var door := P.metal(Color(0.35, 0.37, 0.38), 0.5)
	P.box(g, Vector3(14.0, 5.0, 0.1), Vector3(W / 2.0, 2.5, DEPTH + 0.08), door)
	P.box(g, Vector3(0.08, 5.0, 0.12), Vector3(W / 2.0, 2.5, DEPTH + 0.12), P.mat(Color(0.1, 0.1, 0.1), 0.5))
	var dirty := P.mat(Color(0.32, 0.36, 0.38), 0.3)
	for k in 8:
		P.box(g, Vector3(2.0, 1.0, 0.06), Vector3(2.5 + k * 5.0, 6.4, DEPTH + 0.08), dirty)
	P.box(g, Vector3(6.4, 1.8, 0.1), Vector3(W / 2.0, 6.0, DEPTH + 0.15), P.mat(Color(0.85, 0.82, 0.72), 0.7))
	var l := P.label(g, "À VENDRE\nHANGAR DE 1 000 m² · %s" % main._usd(price()), Vector3(W / 2.0, 6.0, DEPTH + 0.22), 40, Color(0.15, 0.1, 0.08))
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.no_depth_test = false
	l.outline_size = 0
	l.pixel_size = 0.0075


func _build_open(g: Node3D) -> void:
	var conc := P.tmat(Color(0.47, 0.49, 0.46), "beton", 3.0)
	var yel := P.mat(Color(0.85, 0.66, 0.12), 0.6)
	var white := P.mat(Color(0.86, 0.85, 0.8), 0.6)
	var steel := P.metal(Color(0.2, 0.21, 0.23), 0.4)
	var brick := P.tmat(Color(0.5, 0.27, 0.2), "brique", 1.0)
	var wood := P.mat(Color(0.45, 0.32, 0.18), 0.85)
	var black := P.mat(Color(0.03, 0.03, 0.035), 0.7)
	var green := P.mat(Color(0.2, 0.32, 0.22), 0.5)
	var red := P.mat(Color(0.62, 0.1, 0.07), 0.5)
	var blue := P.mat(Color(0.13, 0.22, 0.42), 0.6)
	var oil := P.mat(Color(0.1, 0.095, 0.09), 0.2)
	P.box(g, Vector3(W, 0.1, DEPTH), Vector3(W / 2.0, 0.04, DEPTH / 2.0), conc)
	P.box(g, Vector3(15.4, 0.04, 3.5), Vector3(17.5, 0.02, DEPTH + 1.75), P.tmat(Color(0.2, 0.19, 0.19), "asphalte", 3.0))
	for z in [DEPTH - 2.4, DEPTH - 2.6]:
		P.box(g, Vector3(W - 2.0, 0.02, 0.1), Vector3(W / 2.0, 0.1, z), yel)
	for k in 5:
		P.box(g, Vector3(0.1, 0.02, 13.5), Vector3(15.2 + k * 4.4, 0.1, 9.6), white)
	# murs : hauts au nord et à l'ouest, murets côté caméra, la grande porte à rideau relevé
	_tin_walls(g, false)
	var tin_d := P.metal(Color(0.42, 0.44, 0.44), 0.55)
	P.box(g, Vector3(10.0, 1.0, 0.12), Vector3(5.0, 0.5, DEPTH), tin_d)
	P.box(g, Vector3(17.0, 1.0, 0.12), Vector3(33.5, 0.5, DEPTH), tin_d)
	P.box(g, Vector3(0.12, 1.0, DEPTH), Vector3(W, 0.5, DEPTH / 2.0), tin_d)
	for px in [9.8, 25.2]:
		P.box(g, Vector3(0.35, 4.8, 0.3), Vector3(px, 2.4, DEPTH), steel)
		for st in 5:
			P.box(g, Vector3(0.37, 0.3, 0.32), Vector3(px, 0.35 + st * 0.6, DEPTH), yel if st % 2 == 0 else steel)
	# ossature, fermes, lampes suspendues
	for k in 8:
		var fx := 0.5 + k * (W - 1.0) / 7.0
		P.box(g, Vector3(0.3, HH, 0.3), Vector3(fx, HH / 2.0, 0.3), steel)
		P.box(g, Vector3(0.25, 0.3, DEPTH), Vector3(fx, HH, DEPTH / 2.0), steel)
		for d in 5:
			var diag := P.box(g, Vector3(0.12, 1.4, 0.12), Vector3(fx, HH + 0.7, 1.5 + d * (DEPTH - 3.0) / 4.0), steel)
			diag.rotation.x = 0.6 if d % 2 == 0 else -0.6
	P.box(g, Vector3(W, 0.25, 0.25), Vector3(W / 2.0, HH, 0.3), steel)
	for k2 in 5:
		for lz in [6.0, 16.0]:
			var lp := Vector3(3.0 + k2 * 9.0, 0, lz)
			P.box(g, Vector3(0.03, 1.8, 0.03), lp + Vector3(0, 7.0, 0), steel)
			P.cyl(g, 0.55, 0.3, lp + Vector3(0, 6.0, 0), green, 0.15)
			P.sphere(g, 0.15, lp + Vector3(0, 5.82, 0), P.emissive(Color(1.0, 0.92, 0.72), 2.0))
	for k3 in 3:
		P.light(g, Vector3(6.0 + k3 * 15.0, 6.0, DEPTH / 2.0), 15.0, Color(1.0, 0.9, 0.75), 1.5)
	# le nom de la compagnie, peint en haut du mur du fond
	P.box(g, Vector3(26.0, 1.5, 0.1), Vector3(W / 2.0, HH - 1.0, 0.1), P.mat(Color(0.1, 0.12, 0.18), 0.6))
	var sg := P.label(g, "%s · DÉPÔT DE KINZIE STREET" % company.to_upper(), Vector3(W / 2.0, HH - 1.0, 0.2), 64, Color(0.95, 0.82, 0.45))
	sg.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sg.pixel_size = 0.0095
	main.shop_neons.append({"label": sg, "col": Color(2.4, 1.9, 0.9), "flick": false})
	# l'atelier : fosse, pont roulant et moteur suspendu, établi et panneau à outils, pneus, compresseur, soudure, fûts
	P.box(g, Vector3(1.4, 0.02, 7.5), Vector3(5.0, 0.1, 10.0), P.mat(Color(0.05, 0.05, 0.05), 0.9))
	for fz in [6.2, 13.8]:
		P.box(g, Vector3(1.6, 0.03, 0.12), Vector3(5.0, 0.12, fz), yel)
	for zr in [3.5, 16.5]:
		P.box(g, Vector3(12.5, 0.3, 0.3), Vector3(6.5, 6.6, zr), yel)
	P.box(g, Vector3(0.4, 0.4, 13.4), Vector3(7.0, 6.9, 10.0), yel)
	P.box(g, Vector3(0.04, 3.8, 0.04), Vector3(7.0, 5.0, 10.0), steel)
	P.box(g, Vector3(0.9, 0.7, 0.7), Vector3(7.0, 2.8, 10.0), black)
	P.box(g, Vector3(7.0, 0.9, 0.9), Vector3(6.0, 0.45, 0.8), wood)
	P.box(g, Vector3(7.0, 1.6, 0.06), Vector3(6.0, 1.9, 0.12), wood)
	for k4 in 9:
		P.box(g, Vector3(0.08, 0.6, 0.03), Vector3(3.0 + k4 * 0.75, 1.9, 0.17), black)
	var tire := P.mat(Color(0.04, 0.04, 0.045), 0.9)
	for k5 in 5:
		for h in 3:
			P.cyl(g, 0.48, 0.3, Vector3(12.0 + (k5 % 2) * 1.0, 0.25 + h * 0.36, 1.2 + k5 * 0.9), tire, 0.48)
	var comp := P.cyl(g, 0.38, 1.2, Vector3(1.2, 0.6, 5.0), red)
	comp.rotation.z = PI / 2.0
	P.box(g, Vector3(0.8, 1.4, 0.6), Vector3(11.5, 0.7, 19.5), steel)
	P.sphere(g, 0.1, Vector3(11.0, 0.9, 19.5), P.emissive(Color(0.5, 0.75, 1.0), 4.0))
	P.light(g, Vector3(11.0, 1.2, 19.8), 4.0, Color(0.55, 0.75, 1.0), 1.0)
	var drums := [red, blue, red, green, blue]
	for k6 in 5:
		P.cyl(g, 0.3, 0.9, Vector3(1.0 + (k6 % 2) * 0.7, 0.45, 18.0 + k6 * 0.75), drums[k6])
	for st2 in [[4.6, 15.5, 0.9], [9.0, 8.0, 0.6], [21.0, 12.0, 0.8], [29.0, 6.0, 0.7]]:
		P.cyl(g, float(st2[2]), 0.01, Vector3(float(st2[0]), 0.1, float(st2[1])), oil)
	if mechanic:
		P.truck(g, Vector3(5.0, 0, 10.0), -PI / 2.0, false, Color(0.35, 0.1, 0.08))
	# le bureau du répartiteur : rez-de-chaussée en brique, étage vitré éclairé, escalier, carte du Midwest
	P.box(g, Vector3(7.6, 3.0, 7.0), Vector3(38.0, 1.5, 3.5), brick)
	P.box(g, Vector3(5.5, 1.1, 0.05), Vector3(38.0, 1.6, 7.02), main.window_lit_mat)
	P.box(g, Vector3(8.0, 0.15, 7.4), Vector3(38.0, 3.05, 3.5), steel)
	var glass := P.mat(Color(0.95, 0.85, 0.6, 0.45), 0.1)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.emission_enabled = true
	glass.emission = Color(0.9, 0.7, 0.35)
	glass.emission_energy_multiplier = 0.5
	P.box(g, Vector3(7.6, 2.2, 0.05), Vector3(38.0, 4.3, 7.15), glass)
	P.box(g, Vector3(0.05, 2.2, 7.0), Vector3(34.1, 4.3, 3.5), glass)
	P.box(g, Vector3(8.0, 0.15, 7.4), Vector3(38.0, 5.5, 3.5), steel)
	P.box(g, Vector3(5.0, 2.2, 0.04), Vector3(38.0, 4.4, 0.14), P.mat(Color(0.82, 0.76, 0.58), 0.8))
	for k7 in 12:
		P.sphere(g, 0.05, Vector3(36.0 + (k7 * 37 % 40) / 10.0, 3.6 + (k7 * 13 % 15) / 10.0, 0.17), red)
	for k8 in 9:
		P.box(g, Vector3(1.0, 0.06, 0.32), Vector3(33.2, 0.2 + k8 * 0.33, 7.6 - k8 * 0.42), steel)
	P.light(g, Vector3(38.0, 4.2, 6.0), 6.0, Color(1.0, 0.85, 0.6), 0.9)
	# le coin des chauffeurs : casiers, table de cartes, poêle
	for k9 in 6:
		P.box(g, Vector3(0.58, 2.0, 0.5), Vector3(35.0 + k9 * 0.62, 1.0, 8.0), green)
	P.box(g, Vector3(1.6, 0.08, 1.0), Vector3(38.5, 0.75, 11.0), wood)
	P.box(g, Vector3(0.1, 0.7, 0.1), Vector3(38.5, 0.37, 11.0), wood)
	P.cyl(g, 0.35, 1.4, Vector3(41.0, 0.7, 11.5), black)
	P.cyl(g, 0.08, 4.4, Vector3(41.0, 3.5, 11.5), black)
	# le quai de chargement : palettes, cartons, tonneaux, chariot élévateur (à partir des années 40)
	P.box(g, Vector3(5.0, 1.2, 7.0), Vector3(39.5, 0.6, 18.0), conc)
	P.box(g, Vector3(0.12, 0.02, 7.0), Vector3(37.0, 1.21, 18.0), yel)
	var carton := P.mat(Color(0.6, 0.48, 0.3), 0.9)
	for k10 in 4:
		var pp := Vector3(39.0 + (k10 % 2) * 1.4, 0, 15.6 + (k10 / 2) * 1.4)
		P.box(g, Vector3(1.2, 0.12, 1.2), pp + Vector3(0, 1.27, 0), wood)
		P.box(g, Vector3(1.0, 0.9, 1.0), pp + Vector3(0, 1.75, 0), carton)
	for k11 in 4:
		P.cyl(g, 0.32, 0.9, Vector3(40.8, 1.65, 19.0 + k11 * 0.8), wood)
	if _year() >= 1940:
		P.box(g, Vector3(1.6, 0.9, 1.0), Vector3(34.5, 0.6, 17.0), yel)
		P.box(g, Vector3(0.1, 2.6, 0.9), Vector3(33.5, 1.4, 17.0), steel)
		P.box(g, Vector3(1.0, 0.05, 0.8), Vector3(33.0, 0.15, 17.0), steel)
	# des gens : mécanos en bleu, chauffeurs à la table
	var people := [[6.0, 1.6, Color(0.2, 0.26, 0.42)], [11.6, 18.9, Color(0.2, 0.26, 0.42)], [37.6, 11.0, Color(0.3, 0.22, 0.15)], [39.3, 11.0, Color(0.12, 0.12, 0.14)]]
	if dispatcher:
		people.append([38.0, 4.2, Color(0.3, 0.3, 0.33)])
	for i in people.size():
		var pw = PERSON.new()
		g.add_child(pw)
		pw.setup(main, "ouvrier", people[i][2], Color(0.15, 0.15, 0.16), "cap")
		pw.state = "idle"
		pw.position = Vector3(float(people[i][0]), 3.2 if i == 4 else 0.0, float(people[i][1]))
		pw.rotation.y = float(i) * 1.7


## la flotte au repos se gare dans le hangar (semi-remorques d'abord, puis camions), au plus quatre véhicules
func refresh_parked(force := false) -> void:
	if not owned or node == null or not is_instance_valid(node):
		return
	var busy_t := 0
	var busy_s := 0
	for t in main.trucks:
		if bool(t.get("semi", false)):
			busy_s += 1
		elif String(t["kind"]) == "shuttle":
			busy_t += 1
	var ns := clampi(free_semis() - busy_s, 0, 4)
	var nt := clampi(free_trucks() - busy_t, 0, 4 - ns)
	var sig := "%d/%d/%d" % [ns, nt, 1 if _year() >= 1948 else 0]
	if sig == _sig and not force and parked != null and is_instance_valid(parked):
		return
	_sig = sig
	if parked != null and is_instance_valid(parked):
		parked.queue_free()
	parked = Node3D.new()
	node.add_child(parked)
	var b := 0
	for i in ns:
		P.semi(parked, Vector3(BAYS[b], 0, 12.9), -PI / 2.0, main.semi_maker())
		b += 1
	for j in nt:
		P.truck(parked, Vector3(BAYS[b], 0, 13.5), -PI / 2.0, false, Color(0.35, 0.1, 0.08))
		b += 1


# ================================================================== l'onglet

func _row(c: VBoxContainer) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	c.add_child(r)
	return r


func tab(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🚚 La compagnie de transport", 20, GOLD))
	c.add_child(main._wrap("Le grand hangar de Kinzie Street, derrière la ruelle O'Leary : un dépôt pour ta flotte, un atelier, un répartiteur et des chauffeurs. La compagnie prend des contrats de transport payés en argent propre, et ses factures blanchissent un peu d'argent sale. Les camions et semi-remorques au repos s'y garent ; ceux qui sont sous contrat sont sur la route.", 12, MUTED))
	if not owned:
		var b: Button = main._btn("Acheter le hangar et fonder la compagnie · %s" % main._usd(price()), buy, 15)
		b.disabled = main.money < price()
		c.add_child(b)
		c.add_child(main._lbl("Le hangar est au nord de Kinzie Street (rue du Dock, depuis la ruelle). Une fois la compagnie fondée, c'est ici que tu embauches les chauffeurs, le mécanicien et le répartiteur.", 12, MUTED))
		return
	var r0 := _row(c)
	r0.add_child(main._lbl("Nom :", 14, CREAM))
	var le := LineEdit.new()
	le.text = company
	le.custom_minimum_size.x = 280
	le.text_submitted.connect(func(t): rename(t))
	r0.add_child(le)
	r0.add_child(main._lbl("(Entrée pour valider)", 11, MUTED))
	c.add_child(main._lbl("Contrats terminés : %d · gagné : %s · hier : %s · blanchiment : %s par jour" % [done_count, main._usd(earned), main._usd(today), main._usd(launder_bonus() * _era())], 13, GREEN if today >= 0.0 else RED))
	# la flotte
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("La flotte", 17, GOLD))
	c.add_child(main._lbl("Camions : %d (%d sous contrat) · semi-remorques : %d (%d sous contrat)" % [int(main.own_trucks), reserved("camion"), int(main.own_semis), reserved("semi")], 14, CREAM))
	var rf := _row(c)
	var bt: Button = main._btn("Acheter un camion · %s" % main._usd(float(DD.TRUCK_PRICE)), func(): main.buy_truck(); emp.refresh(), 13)
	bt.disabled = main.money < float(DD.TRUCK_PRICE)
	rf.add_child(bt)
	if main.repealed():
		var bs: Button = main._btn("Acheter une semi-remorque · %s" % main._usd(float(main.semi_price())), func(): main.buy_semi(); emp.refresh(), 13)
		bs.disabled = main.money < float(main.semi_price())
		rf.add_child(bs)
	# le personnel
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Le personnel · %s par jour avec l'entretien du hangar" % main._usd(daily_costs()), 17, GOLD))
	var rd := _row(c)
	rd.add_child(main._lbl("Chauffeurs : %d (%s/jour chacun)" % [drivers, main._usd(DRIVER_WAGE * _era())], 14, CREAM))
	rd.add_child(main._btn("👷 Embaucher un chauffeur", func(): drivers += 1; emp.refresh(), 13))
	var bl: Button = main._btn("Licencier un chauffeur", func(): drivers = maxi(0, drivers - 1); emp.refresh(), 12)
	bl.disabled = drivers <= 0
	rd.add_child(bl)
	var need := reserved("camion") + reserved("semi")
	if need > drivers:
		c.add_child(main._lbl("⚠ %d véhicule(s) sous contrat pour %d chauffeur(s) : ceux sans chauffeur ne rapportent rien." % [need, drivers], 12, RED))
	var rm := _row(c)
	rm.add_child(main._btn(("✓ " if mechanic else "") + "Mécanicien · %s/jour (pannes divisées par trois)" % main._usd(MECHANIC_WAGE * _era()), func(): mechanic = not mechanic; emp.refresh(), 13))
	rm.add_child(main._btn(("✓ " if dispatcher else "") + "Répartiteur · %s/jour (+15 %% sur les contrats)" % main._usd(DISPATCH_WAGE * _era()), func(): dispatcher = not dispatcher; emp.refresh(), 13))
	# les contrats
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Contrats en cours", 17, GOLD))
	if contracts.is_empty():
		c.add_child(main._lbl("Aucun : la flotte attend au dépôt.", 13, MUTED))
	for ct in contracts:
		c.add_child(main._lbl("• %s · %d %s · %s/jour · encore %d jours" % [ct["client"], int(ct["n"]), "semi(s)" if String(ct["kind"]) == "semi" else "camion(s)", main._usd(float(ct["jour"])), int(ct["reste"])], 13, CREAM))
	if offers.is_empty():
		_new_offers()
	c.add_child(main._lbl("Propositions (renouvelées tous les 5 jours)", 17, GOLD))
	for i in offers.size():
		var o: Dictionary = offers[i]
		var ro := _row(c)
		var ii := i
		ro.add_child(main._fixed(main._lbl("%s · %d %s · %d jours" % [o["client"], int(o["n"]), "semi(s)" if String(o["kind"]) == "semi" else "camion(s)", int(o["reste"])], 13, CREAM), 470))
		var why := can_accept(o)
		var ba: Button = main._btn("Signer · %s/jour" % main._usd(float(o["jour"])), func(): accept(ii), 12)
		ba.disabled = why != ""
		ba.tooltip_text = why
		ro.add_child(ba)
		if why != "":
			ro.add_child(main._lbl(why, 11, MUTED))


# ================================================================== sauvegarde

func save_data() -> Dictionary:
	return {"owned": owned, "nom": company, "chauffeurs": drivers, "mecano": mechanic, "repartiteur": dispatcher,
		"contrats": contracts, "offres": offers, "offres_jour": offers_day, "gagne": earned, "termines": done_count}


func load_data(d: Dictionary) -> void:
	owned = bool(d.get("owned", false))
	company = String(d.get("nom", ""))
	drivers = int(d.get("chauffeurs", 0))
	mechanic = bool(d.get("mecano", false))
	dispatcher = bool(d.get("repartiteur", false))
	contracts = []
	for ct in d.get("contrats", []):
		if typeof(ct) == TYPE_DICTIONARY and ct.has("kind") and ct.has("n"):
			contracts.append(ct)
	offers = []
	for o in d.get("offres", []):
		if typeof(o) == TYPE_DICTIONARY and o.has("kind"):
			offers.append(o)
	offers_day = int(d.get("offres_jour", -99))
	earned = float(d.get("gagne", 0.0))
	done_count = int(d.get("termines", 0))
	_built_state = ""
