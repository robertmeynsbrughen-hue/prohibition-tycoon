extends Node
## Le garage de la villa Belvédère, à Montreux : des voitures allemandes de prestige achetées en francs suisses,
## qui restent en Suisse (prestige du Parrain), et les sportives européennes de 1949-1952 achetées en Europe puis
## expédiées dans la collection de Chicago (elles arrivent dans le garage du Parrain et peuvent l'amener le matin).
## Tous les prix sont des valeurs d'équilibrage, à ajuster.

const E := preload("res://scripts/empire_data.gd")
const P := preload("res://scripts/props.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const GREEN := Color(0.55, 0.9, 0.5)
const RED := Color(1.0, 0.45, 0.35)

# les voitures du garage de Montreux (elles restent en Suisse)
const CARS := {
	"bmw327":   {"nom": "BMW 327 Cabriolet (1938)", "chf": 48000.0, "annee": [1937, 6, 1], "model": "bmw327", "col": Color(0.06, 0.08, 0.16), "col2": Color(0.72, 0.68, 0.58), "prestige": 10,
				 "info": "Un exemplaire d'avant-guerre proposé d'occasion par un garage de Lausanne : la Suisse neutre a gardé ses belles allemandes. Long capot, double calandre, capote repliée."},
	"adenauer": {"nom": "Mercedes-Benz 300 « Adenauer » (1951)", "chf": 95000.0, "annee": [1951, 4, 1], "model": "adenauer300", "col": Color(0.02, 0.02, 0.025), "col2": Color(0.25, 0.12, 0.08), "prestige": 14,
				 "info": "La limousine du chancelier de la nouvelle Allemagne : six cylindres, banquette en cuir, et une étoile qui en impose aux banquiers de Genève."},
	"bmw501":   {"nom": "BMW 501 « Ange baroque » (1952)", "chf": 72000.0, "annee": [1952, 1, 1], "model": "bmw501", "col": Color(0.32, 0.33, 0.35), "col2": Color(0.25, 0.12, 0.08), "prestige": 9,
				 "info": "La première BMW d'après-guerre : des rondeurs de cathédrale, fabriquée presque à la main à Munich."},
	"gullwing": {"nom": "Mercedes-Benz 300 SL « Gullwing » (1954)", "chf": 165000.0, "annee": [1954, 3, 1], "model": "mercedes300sl", "col": Color(0.6, 0.62, 0.65), "col2": Color(0.25, 0.12, 0.08), "prestige": 28,
				 "info": "Des portes papillon et 260 km/h : la voiture de course de la route. Sur les lacets du col du Pillon, personne ne la suit."},
	"bmw503":   {"nom": "BMW 503 Coupé (1956)", "chf": 125000.0, "annee": [1956, 5, 1], "model": "bmw503", "col": Color(0.58, 0.6, 0.62), "col2": Color(0.25, 0.12, 0.08), "prestige": 16,
				 "info": "Le grand coupé dessiné par le comte Goertz, moteur V8 en aluminium. Quatre cents exemplaires à peine."},
	"bmw507":   {"nom": "BMW 507 Roadster (1956)", "chf": 210000.0, "annee": [1956, 11, 1], "model": "bmw507", "col": Color(0.82, 0.8, 0.74), "col2": Color(0.25, 0.12, 0.08), "prestige": 34,
				 "info": "Le roadster le plus élégant d'Europe : 252 exemplaires, et Elvis Presley en voudra un. Sur la route de la corniche, au bord du Léman, c'est la plus belle voiture du monde."},
}
# les sportives européennes de 1949-1952 : achetées en Europe, puis expédiées dans la collection de Chicago
const EXPORT := {
	"silverwraith": {"chf": 160000.0, "fab": 30},       # carrosserie sur mesure : 30 jours de fabrication avant l'expédition
	"aston2l":    {"chf": 70000.0},
	"porsche356": {"chf": 45000.0},
	"porsche356c": {"chf": 50000.0},
	"aureliab20": {"chf": 85000.0},
	"ferrari166": {"chf": 110000.0},
	"astondb2":   {"chf": 80000.0},
	"bentleyrc":  {"chf": 150000.0},
}
const SHIP_CHF := 6000.0            # transport et assurance jusqu'à Chicago

var main
var emp
var owned: Array = []               # voitures du garage de Montreux
var shipments: Array = []           # {id, jour}
var sel := ""                       # voiture affichée dans l'aperçu 3D


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _eur():
	return main.eur


func _chf(v: float) -> String:
	return _eur()._chf(v) if _eur() != null else str(int(v))


func available(d: Dictionary) -> bool:
	return E.era_ok(d, main.cal_date())


func _date_txt(d: Dictionary) -> String:
	var a: Array = d.get("annee", [1930, 1, 1])
	return "%s %d" % [["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"][int(a[1]) - 1], int(a[0])]


func prestige() -> int:
	var p := 0
	for id in owned:
		if CARS.has(id):
			p += int(CARS[id]["prestige"])
	return p


func _can_pay(v: float) -> bool:
	var e = _eur()
	var ok: bool = e != null and (bool(e.manor) or (main.rg != null and main.rg.concession()))
	return ok and float(e.chf) >= v


func buy(id: String) -> void:
	if not CARS.has(id) or owned.has(id) or not available(CARS[id]) or not bool(_eur().manor) or not _can_pay(float(CARS[id]["chf"])):
		return
	_eur().chf = float(_eur().chf) - float(CARS[id]["chf"])
	owned.append(id)
	sel = id
	main.play_sfx("cash")
	main.show_banner("%s rejoint le garage de la villa Belvédère, à Montreux." % CARS[id]["nom"])
	if int(CARS[id]["prestige"]) >= 25:
		main.headline("UNE %s POUR LE PATRON DE JOE'S" % String(CARS[id]["nom"]).split(" (")[0].to_upper(), "On l'a vue garée devant le casino de Montreux. " + String(CARS[id]["info"]))
	emp.refresh()


func shipping(id: String) -> bool:
	for s in shipments:
		if String(s["id"]) == id:
			return true
	return false


func buy_export(id: String) -> void:
	if not EXPORT.has(id) or not E.COLLECTION.has(id) or emp.collection.has(id) or shipping(id) or not available(E.COLLECTION[id]):
		return
	var cost := float(EXPORT[id]["chf"]) + SHIP_CHF
	if not _can_pay(cost):
		return
	_eur().chf = float(_eur().chf) - cost
	var air: bool = bool(_eur().clipper)
	var fab := int(EXPORT[id].get("fab", 0))
	shipments.append({"id": id, "jour": _day() + fab + (3 if air else 12)})
	if fab > 0:
		main.show_banner("%s est commandée sur mesure : %d jours de carrosserie, puis l'expédition vers Chicago %s." % [String(E.COLLECTION[id]["nom"]).split(" (")[0], fab, "dans la soute du Clipper" if air else "à bord d'un cargo"])
	else:
		main.show_banner("%s est achetée en Europe et part pour Chicago %s." % [main.coll_name(id).split(" (")[0], "dans la soute du Clipper" if air else "à bord d'un cargo, depuis Le Havre"])
	if emp.has_method("_show_missions"):
		emp._show_missions()
	emp.refresh()


func on_day() -> String:
	var out: Array = []
	for s in shipments.duplicate():
		if _day() >= int(s["jour"]):
			shipments.erase(s)
			var id := String(s["id"])
			if not emp.collection.has(id):
				emp.collection.append(id)
				var cd: Dictionary = E.COLLECTION[id]
				if cd.has("rep"):
					main.reputation = minf(1.5, float(main.reputation) + float(cd["rep"]))
				main.notif("bon", "🚢", "Livraison arrivée", "%s est arrivée à Chicago : elle attend le Parrain dans son garage." % cd["nom"], "Voir", func(): emp.open("parrain"))
				if int(cd["prestige"]) >= 30:
					main.headline("LE PATRON DE JOE'S S'OFFRE %s" % String(cd["une"]).to_upper(), String(cd["info"]))
				out.append("arrivée %s" % String(cd["nom"]).split(" (")[0])
	return ", ".join(out)


func mission_lines() -> Array:
	var out: Array = []
	for s in shipments:
		out.append("%s en route vers Chicago · %s" % [String(E.COLLECTION[s["id"]]["nom"]).split(" (")[0], main.arrive_txt(int(s["jour"]))])
	return out


func view(id: String) -> void:
	sel = "" if sel == id else id
	emp.refresh()


# ================================================================== L'AFFICHAGE

func _model_of(id: String) -> Array:
	# [modèle GLB, couleur, couleur 2] pour l'aperçu
	if CARS.has(id):
		return [CARS[id]["model"], CARS[id]["col"], CARS[id]["col2"]]
	var cs: Array = main.coll_car_spec(id)
	if not cs.is_empty():
		return cs
	return ["sedan", Color(0.1, 0.1, 0.1), P.NO_COL2]


func _preview(c: VBoxContainer, id: String) -> void:
	# aperçu 3D tournant, même mise en scène que l'aperçu du garage de Chicago
	var md := _model_of(id)
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(520, 210)
	svc.stretch = true
	c.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(520, 210)
	vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.1, 0.12, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.55, 0.6)
	e.ambient_light_energy = 0.7
	env.environment = e
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, 35, 0)
	key.light_energy = 1.3
	key.light_color = Color(1.0, 0.95, 0.88)
	vp.add_child(key)
	P.cyl(vp, 4.2, 0.05, Vector3(0, -0.03, 0), P.mat(Color(0.3, 0.3, 0.32), 0.95))
	var pivot := Node3D.new()
	vp.add_child(pivot)
	var car = P.glb_car(String(md[0]), pivot, Vector3.ZERO, 0.0, md[1], md[2])
	if car == null:
		P.cadillac(pivot, Vector3.ZERO, 0.0, md[1])
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(6.2, 2.6, 6.2)
	vp.add_child(cam)
	cam.look_at(Vector3(0, 0.75, 0), Vector3.UP)
	var tw := pivot.create_tween().set_loops()
	tw.tween_property(pivot, "rotation:y", TAU, 9.0).from(0.0)


func _row(c: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	c.add_child(r)
	return r


func tab(c: VBoxContainer) -> void:
	var e = _eur()
	if e == null:
		return
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🚗 Le garage de la villa", 17, GOLD))
	if not bool(e.manor):
		c.add_child(main._lbl("Il faut d'abord la villa Belvédère.", 12, MUTED))
		return
	c.add_child(main._wrap("Des voitures allemandes de prestige, payées en francs suisses : elles restent à Montreux et font la réputation du Parrain au bord du Léman (prestige). Les prix sont des valeurs d'équilibrage.", 12, MUTED))
	for id in CARS:
		var cid: String = id
		_car_row(c, cid, String(CARS[cid]["nom"]), float(CARS[cid]["chf"]), CARS[cid], owned.has(cid), "✓ au garage de Montreux", func(): buy(cid))
	c.add_child(main._lbl("🇪🇺 Voitures européennes, à expédier à Chicago", 15, GOLD))
	c.add_child(main._wrap("Achetées chez les concessionnaires de Genève et de Lausanne, puis expédiées dans la collection de Chicago (%s CHF de transport et d'assurance, 12 jours en cargo ou 3 jours dans la soute du Clipper)." % _chf(SHIP_CHF), 12, MUTED))
	for id2 in EXPORT:
		if not E.COLLECTION.has(id2):
			continue
		var cd: Dictionary = E.COLLECTION[id2]
		var st := ""
		if emp.collection.has(id2):
			st = "✓ dans ta collection, à Chicago"
		elif shipping(id2):
			st = "🚢 en route vers Chicago"
		var xid: String = id2
		_car_row(c, xid, main.coll_name(xid) + (" · sur mesure, +%d jours" % int(EXPORT[xid]["fab"]) if EXPORT[xid].has("fab") else ""), float(EXPORT[xid]["chf"]) + SHIP_CHF, cd, st != "", st, func(): buy_export(xid))
	if sel != "":
		_preview(c, sel)


func _car_row(c: VBoxContainer, id: String, nom: String, price: float, d: Dictionary, done: bool, done_txt: String, cb: Callable) -> void:
	if not done and not available(d) and not main.menu_all():
		return
	var r := _row(c)
	r.add_child(main._fixed(main._lbl(nom, 14, GREEN if done else CREAM), 330))
	r.add_child(main._fixed(main._lbl("%s CHF" % _chf(price), 13, GOLD), 120))
	if done:
		r.add_child(main._fixed(main._lbl(done_txt, 12, GREEN), 230))
	elif not available(d):
		r.add_child(main._fixed(main._lbl("🔒 à venir : %s" % _date_txt(d), 12, MUTED), 230))
	else:
		var b = main._btn("Acheter", cb, 12)
		b.disabled = not _can_pay(price)
		var wrap := HBoxContainer.new()
		wrap.add_child(b)
		wrap.add_child(main._lbl("disponible", 12, GREEN))
		r.add_child(main._fixed(wrap, 230))
	r.add_child(main._btn(("▾ " if sel == id else "▸ ") + "Voir", func(): view(id), 11))
	c.add_child(main._wrap(String(d["info"]), 11, MUTED, 760))


func save_data() -> Dictionary:
	return {"owned": owned, "shipments": shipments}


func load_data(d: Dictionary) -> void:
	owned = []
	for id in d.get("owned", []):
		if CARS.has(String(id)):
			owned.append(String(id))
	shipments = []
	for s in d.get("shipments", []):
		if typeof(s) == TYPE_DICTIONARY and EXPORT.has(String(s.get("id", ""))):
			shipments.append({"id": String(s["id"]), "jour": int(s.get("jour", 0))})
