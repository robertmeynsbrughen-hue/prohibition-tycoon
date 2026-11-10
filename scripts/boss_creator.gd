extends Node
## Création et modification du personnage du boss : identité, parcours (un petit bonus) et apparence, avec aperçu 3D.

const PERSON := preload("res://scripts/person.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)

const PARCOURS := {
	"boxeur":    {"nom": "Ancien boxeur", "info": "Le boss frappe fort : +15 % de force au combat."},
	"comptable": {"nom": "Ancien comptable", "info": "Il connaît les chiffres : blanchiment +15 %."},
	"flic":      {"nom": "Ancien flic ripou", "info": "Il connaît la maison : la pression policière monte 10 % moins vite."},
	"docker":    {"nom": "Ancien docker", "info": "Un homme du peuple : les hommes de main coûtent 10 % de moins."},
	"barman":    {"nom": "Ancien barman", "info": "Il sait servir : les clients acceptent des prix 5 % plus hauts."},
}
const SUITS := [["Noir", Color(0.04, 0.04, 0.05)], ["Anthracite", Color(0.18, 0.18, 0.2)], ["Bleu nuit", Color(0.07, 0.09, 0.2)], ["Brun", Color(0.25, 0.15, 0.08)], ["Crème", Color(0.82, 0.78, 0.66)], ["Gris perle", Color(0.55, 0.55, 0.56)], ["Bordeaux", Color(0.3, 0.05, 0.08)]]
const HATS := [["Feutre noir", "fedora", Color(0.03, 0.03, 0.03)], ["Feutre gris", "fedora", Color(0.35, 0.35, 0.37)], ["Feutre crème", "fedora", Color(0.85, 0.8, 0.68)], ["Feutre brun", "fedora", Color(0.3, 0.2, 0.1)], ["Casquette", "cap", Color(0.25, 0.22, 0.2)], ["Tête nue", "none", Color(0, 0, 0)]]
const TIES := [["Rouge", Color(0.45, 0.05, 0.06)], ["Bleu", Color(0.12, 0.12, 0.3)], ["Or", Color(0.75, 0.6, 0.2)], ["Noir", Color(0.03, 0.03, 0.03)], ["Blanc", Color(0.9, 0.9, 0.88)]]
const SKINS := ["Claire", "Mate", "Foncée", "Rosée"]
const HAIRS := ["Brun foncé", "Châtain", "Blond", "Noir", "Gris"]
const SURNAMES := ["le Patron", "Gros Bonnet", "la Classe", "le Parrain", "Main de Fer", "l'Élégant", "Sourire", "le Lion"]

var main
var ui := {}
var draft := {}
var free_edit := true
var preview
var viewport: SubViewport


static func default_profile() -> Dictionary:
	return {"prenom": "Joe", "nom": "Malone", "surnom": "le Patron", "parcours": "barman", "peau": 0, "cheveux": 0, "costume": 0, "chapeau": 0, "cravate": 0,
		"moustache": true, "cigare": true, "cicatrice": false, "lunettes": false, "oeillet": true, "manteau": true}


static func full_name(p: Dictionary) -> String:
	var sn := String(p.get("surnom", ""))
	return "%s %s%s" % [p.get("prenom", "Joe"), ("« %s » " % sn) if sn != "" else "", p.get("nom", "Malone")]


static func make_person(m, p: Dictionary) -> Node3D:
	var b = PERSON.new()
	b.look = {"peau": int(p.get("peau", 0)), "cheveux": int(p.get("cheveux", 0)), "moustache": bool(p.get("moustache", true)), "cigare": bool(p.get("cigare", false)),
		"cicatrice": bool(p.get("cicatrice", false)), "lunettes": bool(p.get("lunettes", false)), "oeillet": bool(p.get("oeillet", false)), "manteau": bool(p.get("manteau", false)),
		"cravate": TIES[int(p.get("cravate", 0)) % TIES.size()][1]}
	var hat: Array = HATS[int(p.get("chapeau", 0)) % HATS.size()]
	b.setup(m, "gangster", SUITS[int(p.get("costume", 0)) % SUITS.size()][1], hat[2], hat[1])
	b.state = "idle"
	b.speed = 0.0
	return b


func setup(m) -> void:
	main = m
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.01, 0.85)
	dim.anchor_right = 1.0
	dim.anchor_bottom = 1.0
	dim.visible = false
	layer.add_child(dim)
	ui["dim"] = dim
	var p = main._panel(layer)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -560
	p.offset_right = 560
	p.offset_top = -330
	p.offset_bottom = 330
	p.visible = false
	ui["win"] = p
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	p.add_child(h)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(640, 0)
	left.add_theme_constant_override("separation", 7)
	h.add_child(left)
	ui["form"] = left
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	h.add_child(right)
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(400, 540)
	svc.stretch = true
	right.add_child(svc)
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = false
	viewport.size = Vector2i(400, 540)
	svc.add_child(viewport)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.14, 0.1, 0.08)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.45, 0.4)
	e.ambient_light_energy = 0.6
	env.environment = e
	viewport.add_child(env)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.05, 2.3)
	cam.fov = 32.0
	viewport.add_child(cam)
	cam.look_at(Vector3(0, 0.9, 0), Vector3.UP)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 30, 0)
	key.light_energy = 1.2
	key.light_color = Color(1.0, 0.88, 0.7)
	viewport.add_child(key)
	var spot := OmniLight3D.new()
	spot.position = Vector3(-1.2, 1.6, 1.0)
	spot.omni_range = 4.0
	spot.light_energy = 0.8
	spot.light_color = Color(1.0, 0.6, 0.4)
	viewport.add_child(spot)
	var floor_m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.7
	cm.bottom_radius = 0.7
	cm.height = 0.04
	floor_m.mesh = cm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.35, 0.08, 0.08)
	floor_m.material_override = fm
	floor_m.position = Vector3(0, -0.02, 0)
	viewport.add_child(floor_m)
	right.add_child(main._lbl("Fais tourner l'aperçu avec ◀ ▶", 12, MUTED))
	var rot := HBoxContainer.new()
	rot.alignment = BoxContainer.ALIGNMENT_CENTER
	rot.add_child(main._btn("◀", func(): _turn(-0.5), 14))
	rot.add_child(main._btn("▶", func(): _turn(0.5), 14))
	right.add_child(rot)


func open(first_time: bool) -> void:
	free_edit = first_time
	draft = main.empire.boss_profile().duplicate()
	ui["dim"].visible = true
	ui["win"].visible = true
	main.speed_mult = 0.0
	_refresh()


func is_open() -> bool:
	return ui.has("win") and ui["win"].visible


func _turn(a: float) -> void:
	if preview != null and is_instance_valid(preview):
		preview.rotation.y += a


func _rebuild_preview() -> void:
	var ry := 0.4
	if preview != null and is_instance_valid(preview):
		ry = preview.rotation.y
		preview.queue_free()
	preview = make_person(main, draft)
	preview.main = null          # pas d'animation de marche dans l'aperçu
	viewport.add_child(preview)
	preview.rotation.y = ry


func _setv(key: String, v) -> void:
	draft[key] = v
	_refresh()


func _cycle(key: String, n: int, d: int) -> void:
	draft[key] = (int(draft.get(key, 0)) + d + n) % n
	_refresh()


func _refresh() -> void:
	var f: VBoxContainer = ui["form"]
	for c in f.get_children():
		c.queue_free()
	f.add_child(main._lbl("Le Boss" if not free_edit else "Qui es-tu, patron ?", 26, GOLD))
	f.add_child(main._wrap("Choisis ton nom, ton passé et ton allure. Tu pourras repasser chez le tailleur plus tard (onglet Le Boss)." if free_edit else "Le tailleur de Maxwell Street prend tes mesures : un nouveau costume, une nouvelle allure. Le parcours ne se change pas.", 13, MUTED, 630))
	var names := HBoxContainer.new()
	names.add_theme_constant_override("separation", 8)
	for e in [["prenom", "Prénom", 120], ["surnom", "Surnom", 170], ["nom", "Nom", 150]]:
		var vb := VBoxContainer.new()
		vb.add_child(main._lbl(e[1], 12, MUTED))
		var le := LineEdit.new()
		le.text = String(draft.get(e[0], ""))
		le.custom_minimum_size = Vector2(float(e[2]), 0)
		le.max_length = 24
		var k: String = e[0]
		le.text_changed.connect(func(t): draft[k] = t.strip_edges())
		vb.add_child(le)
		names.add_child(vb)
	var rnd = main._btn("Surnom au hasard", func(): _setv("surnom", SURNAMES[randi() % SURNAMES.size()]), 12)
	names.add_child(rnd)
	f.add_child(names)
	if free_edit:
		f.add_child(main._lbl("Parcours", 15, GOLD))
		var pg := GridContainer.new()
		pg.columns = 3
		pg.add_theme_constant_override("h_separation", 6)
		pg.add_theme_constant_override("v_separation", 4)
		for id in PARCOURS:
			var pid: String = id
			var b = main._btn(PARCOURS[id]["nom"], func(): _setv("parcours", pid), 13)
			b.toggle_mode = true
			b.button_pressed = draft.get("parcours", "") == id
			pg.add_child(b)
		f.add_child(pg)
		f.add_child(main._wrap(PARCOURS[draft.get("parcours", "barman")]["info"], 13, Color(0.55, 0.9, 0.5), 630))
	else:
		f.add_child(main._lbl("Parcours : %s — %s" % [PARCOURS[draft.get("parcours", "barman")]["nom"], PARCOURS[draft.get("parcours", "barman")]["info"]], 13, MUTED))
	f.add_child(main._lbl("Allure", 15, GOLD))
	for e2 in [["costume", "Costume", SUITS], ["chapeau", "Chapeau", HATS], ["cravate", "Cravate", TIES]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var key2: String = e2[0]
		var arr: Array = e2[2]
		row.add_child(_fx(main._lbl(e2[1], 14), 110))
		row.add_child(main._btn("◀", func(): _cycle(key2, arr.size(), -1), 13))
		row.add_child(_fx(main._lbl(String(arr[int(draft.get(key2, 0)) % arr.size()][0]), 14, CREAM), 150))
		row.add_child(main._btn("▶", func(): _cycle(key2, arr.size(), 1), 13))
		f.add_child(row)
	for e3 in [["peau", "Teint", SKINS], ["cheveux", "Cheveux", HAIRS]]:
		var row2 := HBoxContainer.new()
		row2.add_theme_constant_override("separation", 6)
		var key3: String = e3[0]
		var arr2: Array = e3[2]
		row2.add_child(_fx(main._lbl(e3[1], 14), 110))
		row2.add_child(main._btn("◀", func(): _cycle(key3, arr2.size(), -1), 13))
		row2.add_child(_fx(main._lbl(String(arr2[int(draft.get(key3, 0)) % arr2.size()]), 14, CREAM), 150))
		row2.add_child(main._btn("▶", func(): _cycle(key3, arr2.size(), 1), 13))
		f.add_child(row2)
	var opts := HBoxContainer.new()
	opts.add_theme_constant_override("separation", 6)
	for e4 in [["moustache", "Moustache"], ["cigare", "Cigare"], ["cicatrice", "Cicatrice"], ["lunettes", "Lunettes"], ["oeillet", "Œillet"], ["manteau", "Pardessus"]]:
		var key4: String = e4[0]
		var cb := CheckBox.new()
		cb.text = e4[1]
		cb.button_pressed = bool(draft.get(key4, false))
		cb.toggled.connect(func(on): _setv(key4, on))
		opts.add_child(cb)
	f.add_child(opts)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	f.add_child(sp)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 10)
	if free_edit:
		bh.add_child(main._btn("C'est moi. Ouvrir Joe's !", _validate, 17))
	else:
		var cost := tailor_cost()
		var ok = main._btn("Payer le tailleur · %s" % main._usd(cost), _validate, 16)
		ok.disabled = main.money < cost
		bh.add_child(ok)
		bh.add_child(main._btn("Annuler", _close, 15))
	f.add_child(bh)
	_rebuild_preview()


func _fx(n: Control, w: float) -> Control:
	n.custom_minimum_size.x = w
	return n


func tailor_cost() -> float:
	return 50.0 * float(main.era_price_mult())


func _validate() -> void:
	if String(draft.get("prenom", "")) == "":
		draft["prenom"] = "Joe"
	if String(draft.get("nom", "")) == "":
		draft["nom"] = "Malone"
	if not free_edit:
		var cost := tailor_cost()
		if main.money < cost:
			return
		main.money -= cost
	main.empire.boss["profil"] = draft.duplicate()
	main.refresh_boss_figure()
	_close()
	main.show_banner("%s prend les commandes de Joe's." % full_name(draft) if free_edit else "Nouveau costume : %s a fière allure." % full_name(draft))


func _close() -> void:
	ui["dim"].visible = false
	ui["win"].visible = false
	if preview != null and is_instance_valid(preview):
		preview.queue_free()
	preview = null
	main.speed_mult = 1.0
