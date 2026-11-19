extends Node
## Trois nouvelles affaires :
##  - le casino flottant : le « Lakeshore Queen », un vieux vapeur à roues racheté et amarré au port. Chaque soir il
##    part au large, hors des eaux de l'État, et revient à l'aube avec la recette (argent sale). Tempêtes et
##    garde-côtes sont les deux risques ;
##  - l'aéroport Midway (à partir de 1946) : un hangar et un pilote ; des vols de nuit ramènent cigares et rhum de
##    La Havane ou whisky de Montréal en deux jours au lieu de deux semaines. La douane peut ouvrir les caisses ;
##  - la fausse monnaie : un graveur et une presse dans l'arrière-salle d'une imprimerie. Plus on imprime, plus les
##    Services secrets s'intéressent aux billets qui circulent : au bout du compte, la presse est saisie.

const P := preload("res://scripts/props.gd")
const PERSON := preload("res://scripts/person.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const MUTED := Color(0.66, 0.6, 0.48)
const CREAM := Color(0.93, 0.89, 0.78)
const GREEN := Color(0.55, 0.9, 0.5)
const RED := Color(1.0, 0.45, 0.35)

const BOAT_X := 82.6                  # le vapeur, amarré au sud du Santa Rosalia
const BOAT_Z := 29.0

var main
var emp

# ---- casino flottant
var boat := false
var boat_band := false                # orchestre de jazz à bord : +30 % de recette
var boat_damaged_until := 0
var boat_earned := 0.0
var boat_node: Node3D
var _boat_off := 0.0                  # 0 = à quai, 1 = au large

# ---- aéroport Midway
var hangar := false
var flights: Array = []               # {cargo, jour}
var customs_paid_until := 0           # douanier de Midway acheté (risque réduit)
var air_earned := 0.0

# ---- fausse monnaie
var press := false
var press_level := 0                  # 0 arrêtée · 1 prudent · 2 normal · 3 à plein régime
var suspicion := 0.0                  # intérêt des Services secrets (0-100)
var fake_earned := 0.0
var press_seized := 0

var plane: Node3D
var _t := 0.0

const CARGOS := {
	"cigares": {"nom": "Cigares de La Havane", "from": "La Havane", "cout": 2200.0, "vente": 5200.0},
	"rhum": {"nom": "Rhum cubain", "from": "La Havane", "cout": 1800.0, "vente": 4300.0},
	"whisky": {"nom": "Whisky canadien", "from": "Montréal", "cout": 2600.0, "vente": 5600.0},
}


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _era() -> float:
	return float(main.era_price_mult())


func _y() -> int:
	return int(main.cal_date()[0])


# ================================================================== le casino flottant

func boat_price() -> float:
	return snappedf(30000.0 * _era(), 500.0)


func band_price() -> float:
	return snappedf(4000.0 * _era(), 100.0)


func buy_boat() -> void:
	# un casino clandestin : il ne se paie qu'en argent sale
	if boat or main.dirty_cash() < boat_price():
		return
	main.pay_dirty(boat_price())
	main.book("achats", -boat_price())
	boat = true
	main.headline("UN CASINO SUR LE LAC", "Le vieux vapeur « Lakeshore Queen » a été repeint, illuminé et amarré au port de Chicago. Chaque soir, il prend le large au-delà des eaux de l'État… où la police de Chicago n'a plus rien à dire.")
	main.show_banner("Le Lakeshore Queen est à toi : chaque soir il part au large avec les joueurs, et revient à l'aube avec la recette.")
	_rebuild_boat()
	emp.refresh()


func buy_band() -> void:
	if not boat or boat_band or main.dirty_cash() < band_price():
		return
	main.pay_dirty(band_price())
	main.book("achats", -band_price())
	boat_band = true
	main.show_banner("Un orchestre de jazz joue désormais sur le pont du Lakeshore Queen : les joueurs restent plus tard et misent plus gros.")
	emp.refresh()


func _boat_night() -> String:
	# appelé chaque matin : la recette de la nuit passée au large
	if not boat or _day() < boat_damaged_until:
		return ""
	var wx := String(main.weather)
	if wx != "clair" and randf() < 0.25:
		if randf() < 0.15:
			boat_damaged_until = _day() + 5
			var rep := snappedf(2500.0 * _era(), 50.0)
			main.pay_dirty_first(rep)
			main.book("lac", -rep)
			main.show_banner("Tempête sur le lac : le Lakeshore Queen a dû rentrer en catastrophe, une roue à aubes cassée. Cinq jours de réparations (−%s)." % main._usd(rep))
			return ""
		return "casino flottant resté à quai (mauvais temps)"
	if randf() < 0.05:
		# les garde-côtes montent à bord : la recette de la nuit est saisie
		main.heat = minf(100.0, float(main.heat) + 5.0)
		main.headline("LES GARDE-CÔTES ARRAISONNENT UN CASINO FLOTTANT", "Des tables de roulette jetées par-dessus bord à l'approche de la vedette : la recette de la nuit a été saisie, mais le capitaine soutient qu'il organisait « une croisière dansante ».")
		return "casino flottant arraisonné par les garde-côtes"
	var g := 1100.0 * _era() * float(main.reputation) * randf_range(0.75, 1.25) * (1.3 if boat_band else 1.0)
	if main.season() == "été":
		g *= 1.25
	elif main.season() == "hiver":
		g *= 0.6
	g = snappedf(g, 1.0)
	main.money += g
	main.book("lac", g)
	emp.dirty_income(g)
	boat_earned += g
	return "casino flottant %s" % main._usd(g)


func _rebuild_boat() -> void:
	if boat_node != null and is_instance_valid(boat_node):
		boat_node.queue_free()
	boat_node = null
	if not boat or main.level0 == null:
		return
	# un vapeur à roues blanc, deux ponts aux fenêtres éclairées, deux cheminées, l'enseigne au néon sur le toit
	var s := Node3D.new()
	s.name = "LakeshoreQueen"
	s.position = Vector3(BOAT_X, 0, BOAT_Z)
	main.level0.add_child(s)
	boat_node = s
	var white := P.mat(Color(0.93, 0.92, 0.88), 0.6)
	var red := P.mat(Color(0.6, 0.1, 0.08), 0.7)
	var deck := P.mat(Color(0.5, 0.38, 0.25), 0.85)
	var black := P.mat(Color(0.08, 0.08, 0.09), 0.6)
	var L := 24.0
	var B := 7.0
	P.box(s, Vector3(B, 1.4, L), Vector3(0, 0.3, 0), white)
	P.box(s, Vector3(B + 0.05, 0.3, L + 0.05), Vector3(0, -0.25, 0), red)
	P.box(s, Vector3(B * 0.7, 0.4, 3.0), Vector3(0, 0.6, -L / 2.0 - 1.0), white)        # la proue
	P.box(s, Vector3(B, 0.08, L), Vector3(0, 1.05, 0), deck)
	# premier et second pont, fenêtres en bandeau
	P.box(s, Vector3(B - 0.6, 2.2, L - 4.0), Vector3(0, 2.2, 0.5), white)
	P.box(s, Vector3(B - 1.6, 1.8, L - 8.0), Vector3(0, 4.2, 1.0), white)
	var win := P.emissive(Color(1.0, 0.8, 0.45), 1.6)
	for side in [-1.0, 1.0]:
		for k in 9:
			P.box(s, Vector3(0.05, 0.8, 1.2), Vector3(side * (B - 0.6) / 2.0, 2.3, -8.0 + k * 2.1), win)
		for k2 in 6:
			P.box(s, Vector3(0.05, 0.7, 1.2), Vector3(side * (B - 1.6) / 2.0, 4.3, -5.0 + k2 * 2.2), win)
	# les deux cheminées noires et la roue à aubes rouge à l'arrière
	for fz in [-2.0, 1.5]:
		P.cyl(s, 0.45, 3.2, Vector3(0, 6.6, fz), black)
		P.cyl(s, 0.55, 0.3, Vector3(0, 8.3, fz), P.mat(Color(0.75, 0.6, 0.2), 0.4))
	var wheel := P.cyl(s, 2.0, 4.0, Vector3(0, 1.3, L / 2.0 + 1.2), red)
	wheel.rotation.z = PI / 2.0
	wheel.name = "Roue"
	# guirlandes d'ampoules du mât à la proue et à la poupe, et l'enseigne
	var bulbs := P.emissive(Color(1.0, 0.85, 0.5), 2.4)
	for k3 in 16:
		var t := float(k3) / 15.0
		P.sphere(s, 0.08, Vector3(0, 8.0 - sin(t * PI) * 0.0 - absf(t - 0.5) * 9.0, -L / 2.0 - 1.5 + t * (L + 3.0)), bulbs)
	P.box(s, Vector3(0.15, 1.1, 8.0), Vector3(0, 5.8, 1.0), P.mat(Color(0.08, 0.1, 0.2), 0.5))
	for side2 in [-1.0, 1.0]:
		var l := P.label(s, "LAKESHORE QUEEN\nCASINO · DANCING", Vector3(side2 * 0.1, 5.8, 1.0), 48, Color(1.0, 0.45, 0.65))
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.rotation.y = side2 * PI / 2.0
		l.pixel_size = 0.009
		main.shop_neons.append({"label": l, "col": Color(2.6, 0.7, 1.4), "flick": false})
	P.light(s, Vector3(0, 6.0, 0), 16.0, Color(1.0, 0.8, 0.55), 1.5)
	# la passerelle vers le quai (seulement quand il est à quai) et deux marins
	var gw := P.box(s, Vector3(BOAT_X - B / 2.0 - 74.0, 0.12, 1.4), Vector3(-(BOAT_X - 74.0 + B / 2.0) / 2.0 - 0.0 + 0.0, 1.0, -4.0), deck)
	gw.position.x = -(B / 2.0 + (BOAT_X - B / 2.0 - 74.0) / 2.0)
	gw.name = "Passerelle"
	for mz in [-5.0, 6.0]:
		var sailor = PERSON.new()
		s.add_child(sailor)
		sailor.setup(main, "passant", Color(0.9, 0.9, 0.92), Color(0.9, 0.9, 0.92), "cap")
		sailor.state = "idle"
		sailor.position = Vector3(-B / 2.0 + 0.6, 1.1, mz)
		sailor.rotation.y = -PI / 2.0
	main._click_area(s, Vector3(0, 2.5, 0), Vector3(B, 5.0, L), func(): emp.open("a_contre"))


func _animate_boat(delta: float) -> void:
	if boat_node == null or not is_instance_valid(boat_node):
		return
	var h: float = main.hour()
	var out := (h >= 21.5 or h < 3.0) and _day() >= boat_damaged_until and not (String(main.weather) != "clair" and false)
	var target := 1.0 if out else 0.0
	_boat_off = move_toward(_boat_off, target, delta * float(maxf(0.05, main.speed_mult)) * 0.05)
	boat_node.position.x = BOAT_X + _boat_off * 90.0
	boat_node.rotation.y = sin(_boat_off * PI) * 0.4
	var wheel: Node3D = boat_node.get_node_or_null("Roue")
	if wheel != null and _boat_off > 0.0 and _boat_off < 1.0:
		wheel.rotation.x += delta * 2.0
	var gw: Node3D = boat_node.get_node_or_null("Passerelle")
	if gw != null:
		gw.visible = _boat_off < 0.01
	boat_node.visible = int(main.view_level) == 0 and _boat_off < 0.98


func tab_boat(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🛳 Le casino flottant", 18, GOLD))
	c.add_child(main._wrap("Un vieux vapeur à roues, repeint et illuminé, amarré au port. Chaque soir à 21 h 30, il emmène les joueurs au large, au-delà des eaux de l'État où la police de Chicago ne peut rien, et rentre avant l'aube. Recette en argent sale, meilleure l'été. Risques : les tempêtes (il reste à quai, ou casse une roue) et les garde-côtes fédéraux (recette saisie).", 12, MUTED))
	if not boat:
		var b: Button = main._btn("Racheter le Lakeshore Queen · %s d'argent sale" % main._usd(boat_price()), buy_boat, 15)
		b.disabled = main.dirty_cash() < boat_price()
		c.add_child(b)
		return
	if _day() < boat_damaged_until:
		c.add_child(main._lbl("En réparation : de nouveau en service dans %d jours." % (boat_damaged_until - _day()), 14, RED))
	else:
		c.add_child(main._lbl("En service chaque nuit · rapporté depuis l'achat : %s" % main._usd(boat_earned), 14, GREEN))
	if not boat_band:
		var bb: Button = main._btn_s("Engager un orchestre de jazz à bord · %s (recette +30 %%)" % main._usd(band_price()), buy_band, 14)
		bb.disabled = main.dirty_cash() < band_price()
		c.add_child(bb)
	else:
		c.add_child(main._lbl("🎺 L'orchestre joue sur le pont (recette +30 %).", 13, CREAM))


# ================================================================== l'aéroport Midway

func air_open() -> bool:
	return _y() >= 1946


func hangar_price() -> float:
	return snappedf(15000.0 * _era(), 500.0)


func customs_price() -> float:
	return snappedf(1500.0 * _era(), 50.0)


func buy_hangar() -> void:
	if hangar or not air_open() or main.dirty_cash() < hangar_price():
		return
	main.pay_dirty(hangar_price())
	main.book("achats", -hangar_price())
	hangar = true
	main.show_banner("Un hangar à Midway, un Beechcraft bimoteur et un ancien pilote de l'Air Force qui ne pose pas de questions : la ligne est ouverte.")
	emp.refresh()


func cargo_cost(id: String) -> float:
	return snappedf(float(CARGOS[id]["cout"]) * _era(), 50.0)


func fly(id: String) -> void:
	if not hangar or flights.size() >= 2 or main.dirty_cash() < cargo_cost(id):
		return
	main.pay_dirty(cargo_cost(id))
	main.book("midway", -cargo_cost(id))
	flights.append({"cargo": id, "jour": _day() + 2})
	main.show_banner("Le Beechcraft décolle de nuit pour %s : retour dans deux jours avec %s." % [CARGOS[id]["from"], CARGOS[id]["nom"]])
	emp.refresh()


func buy_customs() -> void:
	if not hangar or main.dirty_cash() < customs_price():
		return
	main.pay_dirty(customs_price())
	main.book("corruption", -customs_price())
	customs_paid_until = _day() + 30
	main.show_banner("Le chef des douanes de Midway regardera ailleurs pendant un mois.")
	emp.refresh()


func _flights_day() -> String:
	var out: Array = []
	for f in flights.duplicate():
		if _day() < int(f["jour"]):
			continue
		flights.erase(f)
		var id := String(f["cargo"])
		var val := snappedf(float(CARGOS[id]["vente"]) * _era() * randf_range(0.9, 1.15), 1.0)
		_fly_over()
		var risk := 0.04 if _day() < customs_paid_until else 0.15
		if randf() < risk:
			if main.bribes != null:
				main.bribes.customs("Midway", val, _cargo_sold.bind(id, val), _cargo_seized.bind(id))
			else:
				_cargo_seized(id)
			continue
		_cargo_sold(id, val)
		out.append("%s arrivés par avion %s" % [CARGOS[id]["nom"], main._usd(val)])
	return ", ".join(out)


func _cargo_sold(id: String, val: float) -> void:
	main.money += val
	main.book("midway", val)
	emp.dirty_income(val)
	air_earned += val


func _cargo_seized(id: String) -> void:
	main.heat = minf(100.0, float(main.heat) + 6.0)
	main.show_banner("Les douaniers de Midway ont ouvert les caisses : %s saisis." % CARGOS[id]["nom"])


func _fly_over() -> void:
	# un bimoteur qui traverse le ciel de la ville, train sorti, vers Midway (au sud-ouest)
	if main.level0 == null or int(main.view_level) != 0:
		return
	if plane != null and is_instance_valid(plane):
		plane.queue_free()
	plane = Node3D.new()
	main.level0.add_child(plane)
	var silver := P.metal(Color(0.75, 0.77, 0.8), 0.3)
	P.box(plane, Vector3(9.0, 1.1, 1.1), Vector3.ZERO, silver)
	P.box(plane, Vector3(2.2, 0.15, 14.0), Vector3(0.5, 0, 0), silver)
	P.box(plane, Vector3(1.2, 0.12, 4.5), Vector3(-4.2, 0.2, 0), silver)
	P.box(plane, Vector3(1.0, 1.8, 0.12), Vector3(-4.2, 1.0, 0), silver)
	for ez in [-3.0, 3.0]:
		var eng := P.cyl(plane, 0.45, 2.2, Vector3(1.0, -0.1, ez), silver)
		eng.rotation.z = PI / 2.0
	P.sphere(plane, 0.12, Vector3(0.5, -0.1, 7.0), P.emissive(Color(0.1, 1.0, 0.2), 3.0))
	P.sphere(plane, 0.12, Vector3(0.5, -0.1, -7.0), P.emissive(Color(1.0, 0.1, 0.1), 3.0))
	plane.position = Vector3(110.0, 32.0, -60.0)
	plane.rotation.y = atan2(-(60.0 - -60.0), -110.0 - 110.0)
	var tw := plane.create_tween()
	tw.tween_property(plane, "position", Vector3(-130.0, 22.0, 60.0), 22.0)
	tw.tween_callback(plane.queue_free)


func tab_air(c: VBoxContainer) -> void:
	c.add_child(main._lbl("✈ L'aéroport Midway", 18, GOLD))
	c.add_child(main._wrap("Un hangar à Midway et un bimoteur : des vols de nuit ramènent cigares et rhum de La Havane, ou whisky de Montréal, en deux jours au lieu de deux semaines par bateau. Payé et revendu en argent sale. Une cargaison sur sept est ouverte par la douane, une sur vingt-cinq si le chef des douanes est acheté.", 12, MUTED))
	if not air_open():
		c.add_child(main._lbl("Les vols privés reprennent après la guerre (1946).", 13, MUTED))
		return
	if not hangar:
		var b: Button = main._btn_s("Louer un hangar et un bimoteur à Midway · %s" % main._usd(hangar_price()), buy_hangar, 15)
		b.disabled = main.dirty_cash() < hangar_price()
		c.add_child(b)
		return
	c.add_child(main._lbl("Vols en cours : %d / 2 · rapporté : %s" % [flights.size(), main._usd(air_earned)], 14, GREEN))
	for f in flights:
		c.add_child(main._lbl("   ✈ %s · %s" % [CARGOS[String(f["cargo"])]["nom"], main.arrive_txt(int(f["jour"]))], 13, CREAM))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 6)
	c.add_child(g)
	for id in CARGOS:
		var cid: String = id
		var b2: Button = main._btn("%s (%s) · %s sale → ~%s" % [CARGOS[cid]["nom"], CARGOS[cid]["from"], main._usd(cargo_cost(cid)), main._usd(float(CARGOS[cid]["vente"]) * _era())], func(): fly(cid), 13)
		b2.disabled = flights.size() >= 2 or main.dirty_cash() < cargo_cost(cid)
		b2.custom_minimum_size = Vector2(340, 0)
		g.add_child(b2)
	if _day() < customs_paid_until:
		c.add_child(main._lbl("Le chef des douanes est acheté encore %d jours." % (customs_paid_until - _day()), 13, GREEN))
	else:
		var cb: Button = main._btn("Acheter le chef des douanes pour un mois · %s sale" % main._usd(customs_price()), buy_customs, 13)
		cb.disabled = main.dirty_cash() < customs_price()
		c.add_child(cb)


# ================================================================== la fausse monnaie

func press_price() -> float:
	return snappedf(9000.0 * _era(), 100.0)


func buy_press() -> void:
	if press or main.dirty_cash() < press_price():
		return
	main.pay_dirty(press_price())
	main.book("fausse", -press_price())
	press = true
	press_level = 0
	main.show_banner("Un graveur de génie et une presse offset, cachés dans l'arrière-salle de l'imprimerie Kessler : prêts à imprimer.")
	emp.refresh()


func set_level(l: int) -> void:
	press_level = clampi(l, 0, 3)
	emp.refresh()


func _press_day() -> String:
	if not press:
		return ""
	if press_level == 0:
		suspicion = maxf(0.0, suspicion - 2.0)
		return ""
	var out := snappedf(press_level * 450.0 * _era() * randf_range(0.85, 1.15), 1.0)
	main.money += out
	main.book("fausse", out)
	emp.dirty_income(out)
	fake_earned += out
	# les faux billets passés au casino flottant se perdent dans la recette : moins de soupçons
	var up: float = [0.0, 0.8, 2.2, 4.5][press_level] * (0.7 if boat else 1.0)
	var before := suspicion
	suspicion = minf(100.0, suspicion + up)
	if before < 60.0 and suspicion >= 60.0:
		main.headline("FAUX BILLETS EN CIRCULATION", "Les banques de Chicago signalent des billets de 20 $ d'une qualité « remarquable ». Le Secret Service a ouvert une enquête.")
		main.show_banner("Les Services secrets enquêtent sur tes faux billets : ralentis la presse, ou elle finira saisie.")
	if suspicion >= 100.0:
		_press_raid()
		return "presse saisie"
	return "fausse monnaie %s" % main._usd(out)


func _press_raid() -> void:
	press = false
	press_level = 0
	suspicion = 30.0
	press_seized += 1
	main.heat = minf(100.0, float(main.heat) + 20.0)
	emp.evidence = minf(100.0, float(emp.evidence) + 15.0)
	main.headline("LE SECRET SERVICE SAISIT UNE PRESSE À FAUX BILLETS", "Dans l'arrière-salle d'une imprimerie du South Side, les agents ont saisi une presse offset, des plaques gravées et pour plus de cent mille dollars de faux billets. Le graveur s'est volatilisé.")
	main._event_dialog("La presse est saisie", "Le Secret Service a fait une descente à l'imprimerie Kessler : presse, plaques et billets saisis. Le graveur a filé à temps.\n\nPression +20, dossier fédéral +15. Il faudra tout racheter pour recommencer… plus discrètement.", [["Maudits fédéraux", func(): pass]])


func tab_fake(c: VBoxContainer) -> void:
	c.add_child(main._lbl("💵 La fausse monnaie", 18, GOLD))
	c.add_child(main._wrap("Un graveur et une presse offset dans l'arrière-salle d'une imprimerie. Les faux billets s'ajoutent à ton argent sale chaque jour ; plus tu imprimes, plus le Secret Service s'y intéresse. À 100, la presse est saisie. Si tu as le casino flottant, une partie des billets se perd dans sa recette (soupçons −30 %).", 12, MUTED))
	if not press:
		var b: Button = main._btn("Acheter la presse et engager le graveur · %s sale" % main._usd(press_price()), buy_press, 15)
		b.disabled = main.dirty_cash() < press_price()
		c.add_child(b)
		if press_seized > 0:
			c.add_child(main._lbl("Presses déjà saisies : %d. Soupçons actuels : %d." % [press_seized, int(suspicion)], 12, RED))
		return
	var col := GREEN if suspicion < 40.0 else (GOLD if suspicion < 70.0 else RED)
	c.add_child(main._lbl("Soupçons du Secret Service : %d / 100 · imprimé depuis l'achat : %s" % [int(suspicion), main._usd(fake_earned)], 14, col))
	var bar := ProgressBar.new()
	bar.max_value = 100
	bar.value = suspicion
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(500, 8)
	c.add_child(bar)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	c.add_child(hb)
	var labels := ["Arrêtée", "Prudent · ~%s/j" % main._usd(450.0 * _era()), "Normal · ~%s/j" % main._usd(900.0 * _era()), "À plein régime · ~%s/j" % main._usd(1350.0 * _era())]
	for i in 4:
		var li: int = i
		var lb: Button = main._btn(labels[i], func(): set_level(li), 13)
		lb.toggle_mode = true
		lb.button_pressed = press_level == i
		hb.add_child(lb)


# ================================================================== chaque jour, sauvegarde

func on_day() -> String:
	var out: Array = []
	for s in [_boat_night(), _flights_day(), _press_day()]:
		if String(s) != "":
			out.append(String(s))
	return ", ".join(out)


func _process(delta: float) -> void:
	if main == null or main.level0 == null or bool(main.in_title or main.booting):
		return
	if boat and (boat_node == null or not is_instance_valid(boat_node)):
		_rebuild_boat()
	_animate_boat(delta)


func mission_lines() -> Array:
	var out: Array = []
	for f in flights:
		out.append("Vol de Midway · %s · %s" % [CARGOS[String(f["cargo"])]["nom"], main.arrive_txt(int(f["jour"]))])
	return out


func save_data() -> Dictionary:
	return {"boat": boat, "band": boat_band, "boat_dmg": boat_damaged_until, "boat_earned": boat_earned,
		"hangar": hangar, "flights": flights, "customs": customs_paid_until, "air_earned": air_earned,
		"press": press, "press_level": press_level, "suspicion": suspicion, "fake_earned": fake_earned, "seized": press_seized}


func load_data(d: Dictionary) -> void:
	boat = bool(d.get("boat", false))
	boat_band = bool(d.get("band", false))
	boat_damaged_until = int(d.get("boat_dmg", 0))
	boat_earned = float(d.get("boat_earned", 0.0))
	hangar = bool(d.get("hangar", false))
	flights = []
	for f in d.get("flights", []):
		if typeof(f) == TYPE_DICTIONARY and CARGOS.has(String(f.get("cargo", ""))):
			flights.append({"cargo": String(f["cargo"]), "jour": int(f.get("jour", 0))})
	customs_paid_until = int(d.get("customs", 0))
	air_earned = float(d.get("air_earned", 0.0))
	press = bool(d.get("press", false))
	press_level = int(d.get("press_level", 0))
	suspicion = float(d.get("suspicion", 0.0))
	fake_earned = float(d.get("fake_earned", 0.0))
	press_seized = int(d.get("seized", 0))
