extends Node
## Le quartier : petits commerces qui sortent de terre sur le trottoir d'en face (un peu d'argent propre, des services
## pour les habitants) et œuvres de charité (dépenser de l'argent, même sale, contre de la réputation et du respect).

const P := preload("res://scripts/props.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const GREEN := Color(0.55, 0.9, 0.5)

# x sur le trottoir sud ; jour = recette propre par jour ; service = ce que ça apporte au quartier
const SHOPS := {
	"kiosque":  {"nom": "Kiosque à journaux", "x": -60.0, "prix": 250.0, "jour": 18.0, "passants": 0.03, "col": Color(0.2, 0.35, 0.25), "service": "les habitants lisent les nouvelles (une Une favorable de temps en temps)"},
	"cireur":   {"nom": "Cireur de chaussures", "x": -9.5, "prix": 120.0, "jour": 9.0, "passants": 0.02, "col": Color(0.45, 0.25, 0.12), "service": "un gamin du quartier gagne sa vie (et ouvre l'œil pour toi)"},
	"hotdog":   {"nom": "Stand de hot-dogs", "x": 9.0, "prix": 300.0, "jour": 22.0, "passants": 0.04, "col": Color(0.75, 0.2, 0.12), "service": "les ouvriers mangent pour pas cher"},
	"fleuriste": {"nom": "Fleuriste", "x": 15.0, "prix": 350.0, "jour": 20.0, "passants": 0.03, "col": Color(0.35, 0.55, 0.3), "service": "des fleurs pour les mariages, les fêtes… et les enterrements"},
	"glaces":   {"nom": "Marchand de glaces", "x": 46.0, "prix": 280.0, "jour": 24.0, "passants": 0.04, "col": Color(0.85, 0.8, 0.9), "service": "les enfants du quartier adorent (surtout l'été)"},
	"cabine":   {"nom": "Cabine téléphonique et bureau de change", "x": -53.0, "prix": 450.0, "jour": 26.0, "passants": 0.02, "col": Color(0.6, 0.12, 0.1), "service": "téléphoner au pays, envoyer de l'argent à la famille", "annee": 1935},
}
const CHARITY := {
	"soupe":     {"nom": "Ouvrir une soupe populaire", "prix": 300.0, "rep": 0.04, "respect": 2.0, "cd": 8, "info": "Une file d'attente qui fait le tour du pâté de maisons : tout le quartier sait qui paie le pain."},
	"funerailles": {"nom": "Payer les funérailles d'un voisin", "prix": 200.0, "rep": 0.02, "respect": 1.0, "cd": 5, "info": "La veuve n'avait pas de quoi. Toi, si."},
	"orphelinat": {"nom": "Don à l'orphelinat Saint-Vincent", "prix": 800.0, "rep": 0.06, "respect": 3.0, "cd": 12, "info": "Les sœurs prient pour toi. Le curé aussi, à sa façon."},
	"bourses":   {"nom": "Bourses d'études pour les gamins du quartier", "prix": 1200.0, "rep": 0.07, "respect": 4.0, "cd": 20, "info": "Des futurs avocats, médecins… et peut-être un futur juge reconnaissant."},
	"hopital":   {"nom": "Financer une aile de l'hôpital du comté", "prix": 3500.0, "rep": 0.12, "respect": 8.0, "cd": 40, "info": "Une plaque de cuivre à ton nom dans le hall. Le Tribune en parle."},
	"fetes":     {"nom": "Dindes de Thanksgiving et jouets de Noël", "prix": 600.0, "rep": 0.06, "respect": 2.0, "cd": 25, "mois": [11, 12], "info": "Un camion entier distribué dans les rues. Les photographes sont là."},
}

var main
var emp
var owned := {}                 # commerce -> true
var cd := {}                    # œuvre -> jour où elle redevient possible
var charity := 0.0              # points de charité (respectabilité, plafonnés)
var nodes := {}
var today := 0.0


func setup(m, e) -> void:
	main = m
	emp = e


func _era() -> float:
	return float(main.era_price_mult())


func _year() -> int:
	return int(main.cal_date()[0])


func available(id: String) -> bool:
	return _year() >= int(SHOPS[id].get("annee", 1930))


func price(id: String) -> float:
	return snappedf(float(SHOPS[id]["prix"]) * _era(), 5.0)


func passants_bonus() -> float:
	var b := 1.0
	for id in owned:
		b += float(SHOPS[id]["passants"])
	return b


func respect_bonus() -> float:
	return minf(20.0, charity)


func buy(id: String) -> void:
	if owned.has(id) or not available(id) or main.money < price(id):
		return
	main.money -= price(id)
	main.book("achats", -price(id))
	owned[id] = true
	_build(id, true)
	main.show_banner("Le %s sort de terre en face de Joe's : %s." % [String(SHOPS[id]["nom"]).to_lower(), SHOPS[id]["service"]])
	main._refresh_office()


func on_day() -> String:
	today = 0.0
	for id in owned:
		var g := float(SHOPS[id]["jour"]) * _era() * randf_range(0.8, 1.2)
		if id == "glaces":
			var mo := int(main.cal_date()[1])
			g *= 2.0 if mo in [6, 7, 8] else (0.3 if mo in [12, 1, 2] else 1.0)
		today += g
	if today > 0.0:
		main.money += today
		main.book("quartier", today)
		if main.com != null:
			main.com.declare(today)
	charity = maxf(0.0, charity - 0.05)          # la générosité s'oublie peu à peu
	if owned.has("kiosque") and randf() < 0.05:
		main.heat = maxf(0.0, float(main.heat) - 3.0)
	return ("petits commerces %s" % main._usd(today)) if today > 0.0 else ""


func give(id: String, dirty: bool) -> void:
	var c: Dictionary = CHARITY[id]
	if int(main.day) < int(cd.get(id, 0)):
		return
	if c.has("mois") and not (int(main.cal_date()[1]) in c["mois"]):
		return
	var cost := snappedf(float(c["prix"]) * _era(), 5.0)
	if dirty:
		if main.dirty_cash() < cost:
			return
		main.pay_dirty(cost)
		# donner de l'argent sale, c'est aussi une manière discrète de s'en débarrasser… mais ça se remarque un peu
		emp.evidence = minf(100.0, float(emp.evidence) + 0.5)
	else:
		if main.money < cost:
			return
		main.money -= cost
	main.book("charite", -cost)
	cd[id] = int(main.day) + int(c["cd"])
	main.reputation = minf(1.5, float(main.reputation) + float(c["rep"]))
	charity = minf(30.0, charity + float(c["respect"]))
	main.heat = maxf(0.0, float(main.heat) - 4.0)
	if id == "hopital":
		main.headline("UNE NOUVELLE AILE POUR L'HÔPITAL DU COMTÉ", "Grâce à un généreux donateur de Maxwell Street, quarante lits de plus. « Un homme de cœur », dit le directeur. D'autres disent autre chose.")
	else:
		main.show_banner("%s : réputation +%d %%, respectabilité en hausse." % [c["nom"], int(float(c["rep"]) * 100)])
	main._refresh_office()


# ------------------------------------------------------------------ 3D : les petits commerces sur le trottoir sud

func rebuild() -> void:
	for id in nodes.keys():
		if is_instance_valid(nodes[id]):
			nodes[id].queue_free()
	nodes = {}
	for id in owned:
		_build(id, false)


func _build(id: String, rise: bool) -> void:
	if main.level0 == null:
		return
	var d: Dictionary = SHOPS[id]
	var g := Node3D.new()
	g.position = Vector3(float(d["x"]), 0, 11.4)
	main.level0.add_child(g)
	nodes[id] = g
	var col: Color = d["col"]
	var wood := P.mat(Color(0.4, 0.25, 0.12), 0.6)
	var white := P.mat(Color(0.92, 0.9, 0.85), 0.7)
	match id:
		"kiosque":
			P.box(g, Vector3(1.8, 2.2, 1.4), Vector3(0, 1.1, 0), P.mat(col, 0.5))
			P.box(g, Vector3(2.2, 0.15, 1.8), Vector3(0, 2.3, 0), P.mat(col.darkened(0.3), 0.5))
			for i in 4:
				P.box(g, Vector3(0.35, 0.45, 0.04), Vector3(-0.6 + i * 0.4, 1.4, -0.72), white)
			P.box(g, Vector3(1.6, 0.3, 0.5), Vector3(0, 0.95, -0.9), wood)
		"cireur":
			P.box(g, Vector3(0.9, 0.5, 0.6), Vector3(0, 0.25, 0), wood)
			P.box(g, Vector3(0.6, 0.12, 0.6), Vector3(0, 0.9, 0.4), P.mat(Color(0.5, 0.1, 0.08), 0.6))
			P.box(g, Vector3(0.06, 0.4, 0.06), Vector3(0, 0.7, 0.4), wood)
		"hotdog":
			P.box(g, Vector3(1.6, 1.0, 0.8), Vector3(0, 0.6, 0), P.metal(Color(0.8, 0.8, 0.82), 0.3))
			P.box(g, Vector3(1.8, 0.06, 1.0), Vector3(0, 2.0, 0), P.mat(col, 0.6))
			for sx in [-0.8, 0.8]:
				P.cyl(g, 0.03, 1.4, Vector3(sx, 1.4, 0), P.metal(Color(0.6, 0.6, 0.6), 0.4))
			for w in [-0.6, 0.6]:
				var wh := P.cyl(g, 0.22, 0.08, Vector3(w, 0.22, -0.42), P.mat(Color(0.1, 0.1, 0.1)))
				wh.rotation_degrees = Vector3(90, 0, 0)
		"fleuriste":
			P.box(g, Vector3(1.8, 0.8, 0.9), Vector3(0, 0.4, 0), wood)
			for i in 8:
				P.sphere(g, 0.13, Vector3(-0.75 + i * 0.21, 0.92, -0.1 + (i % 2) * 0.2), P.mat([Color(0.85, 0.1, 0.15), Color(0.95, 0.85, 0.2), Color(0.9, 0.5, 0.7), Color(0.95, 0.95, 0.95)][i % 4], 0.7))
			P.box(g, Vector3(2.0, 0.06, 1.2), Vector3(0, 2.0, 0), P.mat(Color(0.2, 0.45, 0.25), 0.6))
			for sx2 in [-0.9, 0.9]:
				P.cyl(g, 0.03, 1.2, Vector3(sx2, 1.4, -0.5), wood)
		"glaces":
			P.box(g, Vector3(1.3, 0.9, 0.8), Vector3(0, 0.55, 0), white)
			P.cyl(g, 0.9, 0.05, Vector3(0, 2.1, 0), P.mat(Color(0.85, 0.3, 0.4), 0.6), 0.02)
			P.cyl(g, 0.03, 1.5, Vector3(0, 1.35, 0), P.metal(Color(0.7, 0.7, 0.7), 0.4))
			for w2 in [-0.5, 0.5]:
				var wh2 := P.cyl(g, 0.25, 0.08, Vector3(w2, 0.25, -0.42), P.mat(Color(0.15, 0.15, 0.15)))
				wh2.rotation_degrees = Vector3(90, 0, 0)
		"cabine":
			P.box(g, Vector3(1.0, 2.4, 1.0), Vector3(0, 1.2, 0), P.mat(col, 0.4))
			var glass := StandardMaterial3D.new()
			glass.albedo_color = Color(0.8, 0.9, 1.0, 0.3)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			P.box(g, Vector3(0.7, 1.4, 0.04), Vector3(0, 1.3, -0.51), glass)
			P.box(g, Vector3(0.9, 0.2, 0.05), Vector3(0, 2.25, -0.52), P.emissive(Color(1.0, 0.95, 0.8), 1.2))
	# plus de nom flottant au-dessus des stands : on les reconnaît à leur forme (le nom reste au survol du Bureau)
	if rise:
		# le commerce « sort de terre » dans un nuage de poussière
		g.position.y = -2.6
		var tw := g.create_tween()
		tw.tween_property(g, "position:y", 0.0, 2.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var dust := CPUParticles3D.new()
		dust.amount = 80
		dust.lifetime = 1.6
		dust.one_shot = true
		dust.explosiveness = 0.6
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		dust.emission_box_extents = Vector3(1.2, 0.1, 0.8)
		dust.direction = Vector3(0, 1, 0)
		dust.spread = 60.0
		dust.initial_velocity_min = 0.8
		dust.initial_velocity_max = 2.0
		dust.gravity = Vector3(0, -1.2, 0)
		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.24
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(0.6, 0.55, 0.45, 0.6)
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.material = dm
		dust.mesh = sm
		dust.position = Vector3(float(d["x"]), 0.1, 11.4)
		main.level0.add_child(dust)
		dust.emitting = true
		var tw2 := dust.create_tween()
		tw2.tween_interval(3.0)
		tw2.tween_callback(dust.queue_free)


# ------------------------------------------------------------------ l'onglet

func tab(box: VBoxContainer) -> void:
	if main.bourse != null:
		main.bourse.tab_rescue(box)
	box.add_child(main._lbl("🏪 Petits commerces du quartier", 18, GOLD))
	box.add_child(main._wrap("Ils s'installent sur le trottoir d'en face : un peu d'argent propre chaque jour, un service pour les habitants, et un peu plus de passants dans la rue (+%d %% pour l'instant)." % int((passants_bonus() - 1.0) * 100), 12, MUTED))
	for id in SHOPS:
		var sid: String = id
		var d: Dictionary = SHOPS[id]
		if not owned.has(id) and not available(id) and not main.menu_all():
			continue
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		box.add_child(r)
		var lb = main._lbl(("✓ " if owned.has(id) else "") + String(d["nom"]), 14, GREEN if owned.has(id) else CREAM)
		lb.custom_minimum_size.x = 300
		r.add_child(lb)
		r.add_child(main._lbl("+%s/j · %s" % [main._usd(float(d["jour"]) * _era()), d["service"]], 12, MUTED))
		if not owned.has(id):
			if available(id):
				var b = main._btn("Acheter · %s" % main._usd(price(id)), func(): buy(sid), 12)
				b.disabled = main.money < price(id)
				r.add_child(b)
			else:
				r.add_child(main._lbl("🔒 dès %d" % int(d["annee"]), 12, MUTED))
	box.add_child(HSeparator.new())
	box.add_child(main._lbl("🕊 Œuvres de charité", 18, GOLD))
	box.add_child(main._wrap("Donne, et le quartier s'en souviendra : réputation du bar, respectabilité (+%d pour l'instant, jusqu'à +20, s'efface lentement) et pression policière un peu plus basse. On peut payer en argent sale : c'est une manière discrète de s'en débarrasser… presque." % int(respect_bonus()), 12, MUTED))
	for id2 in CHARITY:
		var cid: String = id2
		var c: Dictionary = CHARITY[id2]
		var cost := snappedf(float(c["prix"]) * _era(), 5.0)
		var r2 := HBoxContainer.new()
		r2.add_theme_constant_override("separation", 8)
		box.add_child(r2)
		var lb2 = main._lbl(String(c["nom"]), 14, CREAM)
		lb2.custom_minimum_size.x = 300
		r2.add_child(lb2)
		if int(main.day) < int(cd.get(id2, 0)):
			r2.add_child(main._lbl("de nouveau possible le jour %d" % int(cd[id2]), 12, MUTED))
		elif c.has("mois") and not (int(main.cal_date()[1]) in c["mois"]):
			r2.add_child(main._lbl("en novembre et décembre", 12, MUTED))
		else:
			var b1 = main._btn("Argent propre · %s" % main._usd(cost), func(): give(cid, false), 12)
			b1.disabled = main.money < cost
			r2.add_child(b1)
			var b2 = main._btn("Argent sale · %s" % main._usd(cost), func(): give(cid, true), 12)
			b2.disabled = main.dirty_cash() < cost
			r2.add_child(b2)
		box.add_child(main._wrap("      " + String(c["info"]), 11, MUTED))


func save_data() -> Dictionary:
	return {"owned": owned.keys(), "cd": cd, "charity": charity}


func load_data(d: Dictionary) -> void:
	owned = {}
	for k in d.get("owned", []):
		if SHOPS.has(String(k)):
			owned[String(k)] = true
	cd = {}
	var c = d.get("cd", {})
	if typeof(c) == TYPE_DICTIONARY:
		for k2 in c:
			cd[String(k2)] = int(c[k2])
	charity = float(d.get("charity", 0.0))
	rebuild()
