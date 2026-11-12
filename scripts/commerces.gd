extends Node
## Les commerces légaux de State Street (la rue de départ à Chicago).
## Deux familles : les façades de blanchiment (l'argent sale y ressort propre) et les usines de transformation
## (on achète la matière brute pour presque rien et on fabrique soi-même les matières premières de la distillerie).

const P := preload("res://scripts/props.gd")
const E := preload("res://scripts/empire_data.gd")
const D := preload("res://scripts/data.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const GREEN := Color(0.55, 0.9, 0.5)
const RED := Color(1.0, 0.45, 0.35)

# emplacement sur State Street (centre x, largeur, hauteur), côté du bar
const LOTS := {
	"blanchisserie": [-43.0, 5.7, 6.5],
	"raffinerie": [-37.0, 5.7, 7.5],
	"malterie": [-31.0, 5.7, 6.0],
	"verrerie": [-25.0, 5.7, 5.5],
	"garage": [23.0, 6.8, 4.2],
	"cinema": [30.1, 6.8, 4.4],
}
const LOOK := {
	"blanchisserie": {"col": Color(0.42, 0.2, 0.15), "neon": Color(0.5, 1.8, 2.4), "enseigne": "BLANCHISSERIE WONG"},
	"raffinerie": {"col": Color(0.5, 0.42, 0.33), "neon": Color(2.4, 2.2, 1.6), "enseigne": "SUCRES KESSLER"},
	"malterie": {"col": Color(0.35, 0.28, 0.22), "neon": Color(2.2, 1.6, 0.5), "enseigne": "MALTERIE KOWALSKI"},
	"verrerie": {"col": Color(0.3, 0.3, 0.32), "neon": Color(0.6, 2.2, 2.0), "enseigne": "VERRERIE LINDQVIST"},
	"garage": {"col": Color(0.5, 0.42, 0.33), "neon": Color(2.4, 1.0, 0.3), "enseigne": "GARAGE HUDSON & FILS"},
	"cinema": {"col": Color(0.45, 0.16, 0.14), "neon": Color(2.4, 2.0, 0.6), "enseigne": "CINÉMA LE PARADIS"},
}
# usines : n unités brutes -> sorties ; « cap » = fournées par jour ; « frais » = salaires et charbon par jour
const FACTORIES := {
	"raffinerie": {"nom": "Raffinerie de sucre Kessler", "prix": 1200.0, "frais": 12.0, "cap": 30,
		"entree": "Ballot de canne à sucre", "entree_prix": 0.6, "ratio": 2, "sorties": {"sucre": 1.0, "melasse": 0.5},
		"info": "Arrivée de Louisiane par le rail, la canne est broyée et cuite ici : sucre blanc, et la mélasse en prime pour le rhum. En 1942, quand le sucre est rationné, elle vaut de l'or."},
	"malterie": {"nom": "Malterie Kowalski", "prix": 1000.0, "frais": 10.0, "cap": 30,
		"entree": "Sac d'orge brute", "entree_prix": 0.4, "ratio": 2, "sorties": {"orge": 1.0},
		"info": "L'orge du Wisconsin germe sur les aires de séchage puis passe au four : de l'orge maltée pour la bière, officiellement pour « l'extrait de malt de cuisine »."},
	"verrerie": {"nom": "Verrerie Lindqvist", "prix": 1500.0, "frais": 14.0, "cap": 40,
		"entree": "Tombereau de sable et calcin", "entree_prix": 0.15, "ratio": 3, "sorties": {"bouteilles": 1.0},
		"info": "Le four tourne jour et nuit : des caisses de bouteilles neuves, sans étiquette et sans questions."},
}
const SELL_RATE := 0.6          # le surplus que l'entrepôt ne peut pas stocker est vendu en gros (argent propre)

var main
var emp
var owned: Array = []           # usines possédées (les façades sont dans emp.fronts)
var inputs := {}                # usine -> matière brute en stock
var auto := {}                  # usine -> achat automatique de la matière brute
var frac := {}                  # "usine:sortie" -> fraction de production accumulée
var report := {}                # usine -> {"fait": n, "vendu": $, "produits": {k: n}}
var nodes := {}                 # id -> Node3D du bâtiment
var built := {}                 # id -> état (possédé ou non) du bâtiment construit
var smoked := {}


func setup(m, e) -> void:
	main = m
	emp = e


func is_front(id: String) -> bool:
	return E.FRONTS.has(id)


func has(id: String) -> bool:
	return emp.fronts.has(id) if is_front(id) else owned.has(id)


func shop_name(id: String) -> String:
	return String(E.FRONTS[id]["nom"]) if is_front(id) else String(FACTORIES[id]["nom"])


func shop_price(id: String) -> float:
	return float(E.FRONTS[id]["prix"]) if is_front(id) else float(FACTORIES[id]["prix"])


func buy(id: String) -> void:
	if has(id):
		return
	if is_front(id):
		emp.buy_front(id)
	else:
		var cost := shop_price(id)
		if main.money < cost:
			return
		main.money -= cost
		owned.append(id)
		auto[id] = true
		inputs[id] = 0
		main.book("achats", -cost)
		main.play_sfx("cash", -6.0)
		emp.add_xp("investissement")
		main.show_banner("%s est à toi. Achète de la matière brute : l'usine produit chaque jour et livre %s." % [shop_name(id), "l'entrepôt" if main.warehouse_owned else "la cave"])
	rebuild()
	main._refresh_office()


func buy_input(id: String, n: int) -> void:
	var f: Dictionary = FACTORIES[id]
	var cost: float = float(f["entree_prix"]) * n
	if main.money < cost:
		main.show_banner("Pas assez d'argent.")
		return
	main.money -= cost
	main.book("matieres", -cost)
	inputs[id] = int(inputs.get(id, 0)) + n
	main.play_sfx("cash", -12.0)
	main._refresh_office()


func toggle_auto(id: String) -> void:
	auto[id] = not bool(auto.get(id, false))
	main._refresh_office()


func dest() -> String:
	return "entrepot" if main.warehouse_owned else "cave"


# ------------------------------------------------------------------ la journée

func on_day() -> String:
	var made := 0
	var sold := 0.0
	for id in owned:
		var f: Dictionary = FACTORIES[id]
		var ratio := int(f["ratio"])
		var cap := int(f["cap"])
		# le fournisseur passe chaque matin compléter la matière brute pour deux jours de production
		if bool(auto.get(id, false)):
			var want: int = cap * ratio * 2 - int(inputs.get(id, 0))
			var unit: float = float(f["entree_prix"])
			if want > 0 and unit > 0.0:
				var n := mini(want, int(floor(maxf(0.0, float(main.money) - 50.0) / unit)))
				if n > 0:
					main.money -= n * unit
					main.book("matieres", -n * unit)
					inputs[id] = int(inputs.get(id, 0)) + n
		var batches := mini(cap, int(inputs.get(id, 0)) / ratio)
		main.money -= float(f["frais"])
		main.book("loyers", -float(f["frais"]))
		var rep := {"fait": batches, "vendu": 0.0, "produits": {}}
		if batches > 0:
			inputs[id] = int(inputs[id]) - batches * ratio
			var loc := dest()
			for k in f["sorties"]:
				var key := "%s:%s" % [id, k]
				var amount: float = float(frac.get(key, 0.0)) + float(f["sorties"][k]) * batches
				var whole := int(floor(amount))
				frac[key] = amount - whole
				if whole <= 0:
					continue
				var free: int = maxi(0, int(main._capacity(loc)) - int(main._stored(loc)))
				var put := mini(whole, free)
				main.raw[loc][k] = int(main.raw[loc][k]) + put
				rep["produits"][k] = put
				var extra := whole - put
				if extra > 0:
					var gain: float = extra * float(main.item_price(k)) * SELL_RATE
					main.money += gain
					main.book("commerces", gain)
					rep["vendu"] = float(rep["vendu"]) + gain
					sold += gain
				made += whole
		report[id] = rep
	if made <= 0 and sold <= 0.0:
		return ""
	return "usines : %d unités%s" % [made, (" (surplus vendu %s)" % main._usd(sold)) if sold > 0.0 else ""]


# ------------------------------------------------------------------ l'onglet du Bureau

func tab(box: VBoxContainer) -> void:
	box.add_child(main._lbl("Les commerces de State Street", 20, GOLD))
	box.add_child(main._wrap("Des affaires parfaitement légales, juste à côté de Joe's. Les façades de blanchiment transforment chaque jour ton argent sale en argent propre. Les usines fabriquent tes matières premières à partir de matière brute bon marché et livrent %s ; ce qui ne rentre pas est vendu en gros (argent propre). Clique sur un bâtiment dans la rue pour revenir ici." % ("l'entrepôt" if main.warehouse_owned else "la cave (achète l'entrepôt pour stocker davantage)"), 13, MUTED))
	box.add_child(main._lbl("Capacité de blanchiment totale : %s par jour · argent sale en attente : %s" % [main._usd(emp.launder_capacity()), main._usd(emp.dirty)], 14, GREEN))
	for id in LOTS:
		var sid: String = id
		box.add_child(HSeparator.new())
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 12)
		r.add_child(main._fixed(main._lbl(("✓ " if has(id) else "") + shop_name(id), 17, GREEN if has(id) else CREAM), 330))
		if is_front(id):
			r.add_child(main._fixed(main._lbl("Blanchiment : %s par jour" % main._usd(float(E.FRONTS[id]["par_jour"]) * float(main.era_price_mult())), 13, GOLD), 300))
		else:
			r.add_child(main._fixed(main._lbl(_recipe(id), 13, GOLD), 420))
		if not has(id):
			var b = main._btn("Acheter · %s" % main._usd(shop_price(id)), func(): buy(sid), 14)
			b.disabled = main.money < shop_price(id)
			r.add_child(b)
		box.add_child(r)
		box.add_child(main._wrap("      " + (String(E.FRONTS[id]["info"]) if is_front(id) else String(FACTORIES[id]["info"])), 12, MUTED))
		if has(id) and not is_front(id):
			_factory_rows(box, id)


func _recipe(id: String) -> String:
	var f: Dictionary = FACTORIES[id]
	var outs := []
	for k in f["sorties"]:
		var q: float = f["sorties"][k]
		outs.append(("%d %s" % [int(q), D.ITEMS[k]["nom"]]) if q >= 1.0 else ("½ %s" % D.ITEMS[k]["nom"]))
	return "%d × %s (%s) → %s · jusqu'à %d fournées/jour" % [int(f["ratio"]), f["entree"], main._usd(float(f["entree_prix"])), " + ".join(outs), int(f["cap"])]


func _factory_rows(box: VBoxContainer, id: String) -> void:
	var f: Dictionary = FACTORIES[id]
	var sid := id
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	r.add_child(main._lbl("      Matière brute : %d" % int(inputs.get(id, 0)), 14, CREAM))
	for n in [50, 200]:
		var nn: int = n
		var b = main._btn("+%d (%s)" % [n, main._usd(float(f["entree_prix"]) * n)], func(): buy_input(sid, nn), 12)
		b.disabled = main.money < float(f["entree_prix"]) * n
		r.add_child(b)
	var ab = main._btn("Livraison auto chaque matin : " + ("OUI" if bool(auto.get(id, false)) else "non"), func(): toggle_auto(sid), 12)
	ab.toggle_mode = true
	ab.button_pressed = bool(auto.get(id, false))
	r.add_child(ab)
	box.add_child(r)
	var rep: Dictionary = report.get(id, {})
	var txt := "      Frais : %s/jour." % main._usd(float(f["frais"]))
	if not rep.is_empty():
		var parts := []
		for k in rep["produits"]:
			parts.append("%d %s" % [int(rep["produits"][k]), D.ITEMS[k]["nom"]])
		txt += "  Hier : %d fournées%s%s." % [int(rep["fait"]), (" → " + ", ".join(parts)) if not parts.is_empty() else "", (", surplus vendu %s" % main._usd(float(rep["vendu"]))) if float(rep["vendu"]) > 0.0 else ""]
	var saved := 0.0
	for k in f["sorties"]:
		saved += float(f["sorties"][k]) * float(main.item_price(k))
	saved -= float(f["entree_prix"]) * int(f["ratio"])
	txt += "  Économie par fournée : %s." % main._usd(saved)
	box.add_child(main._wrap(txt, 12, MUTED))


# ------------------------------------------------------------------ les bâtiments dans la rue

func rebuild() -> void:
	if main.level0 == null:
		return
	for id in LOTS:
		var st := has(id)
		if built.has(id) and bool(built[id]) == st and nodes.has(id) and is_instance_valid(nodes[id]):
			continue
		if nodes.has(id) and is_instance_valid(nodes[id]):
			nodes[id].queue_free()
		built[id] = st
		nodes[id] = _build_lot(id, st)


func _build_lot(id: String, mine: bool) -> Node3D:
	var lot: Array = LOTS[id]
	var lk: Dictionary = LOOK[id]
	var x: float = lot[0]
	var w: float = lot[1]
	var h: float = lot[2]
	var fz := -1.2
	var depth := 9.0
	var n := Node3D.new()
	main.level0.add_child(n)
	var col: Color = lk["col"]
	P.box(n, Vector3(w, h, depth), Vector3(x, h / 2.0, fz - depth / 2.0), P.tmat(col.lightened(0.15), "brique"))
	P.box(n, Vector3(w + 0.3, 0.35, depth + 0.3), Vector3(x, h + 0.15, fz - depth / 2.0), P.mat(col.darkened(0.35)))
	P.box(n, Vector3(w + 0.08, 0.18, 0.12), Vector3(x, 2.4, fz + 0.06), P.tmat(Color(0.7, 0.67, 0.6), "pierre", 2.0))
	# fenêtres d'étage
	var floors := int((h - 2.6) / 2.4)
	for fl in floors:
		for c in 2:
			var wx := x - w / 4.0 + c * w / 2.0
			P.box(n, Vector3(0.9, 1.1, 0.06), Vector3(wx, 3.4 + fl * 2.4, fz + 0.02), main.window_lit_mat if (mine and randf() < 0.7) else main.window_dark_mat)
	# rez-de-chaussée
	var wood := P.tmat(Color(0.45, 0.33, 0.2), "planche", 1.2)
	if mine:
		P.box(n, Vector3(w * 0.62, 1.5, 0.06), Vector3(x - w * 0.12, 1.05, fz + 0.03), main.window_lit_mat)
		P.box(n, Vector3(0.95, 2.1, 0.07), Vector3(x + w * 0.33, 1.05, fz + 0.035), P.mat(Color(0.25, 0.14, 0.08)))
		_awning(n, Vector3(x, 2.2, fz), w * 0.85, col)
		var s := P.label(n, String(lk["enseigne"]), Vector3(x, 2.75, fz + 0.12), 44, Color(1, 1, 1))
		s.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		s.no_depth_test = false
		s.pixel_size = 0.0055
		main.shop_neons.append({"label": s, "col": lk["neon"], "flick": false})
		_details(n, id, x, w, h, fz)
	else:
		# boutique fermée : vitrines condamnées et panneau « À vendre »
		P.box(n, Vector3(w * 0.62, 1.5, 0.06), Vector3(x - w * 0.12, 1.05, fz + 0.03), main.window_dark_mat)
		for i in 3:
			var pl := P.box(n, Vector3(w * 0.66, 0.16, 0.04), Vector3(x - w * 0.12, 0.55 + i * 0.5, fz + 0.08), wood)
			pl.rotation.z = (0.08 if i % 2 == 0 else -0.06)
		P.box(n, Vector3(0.95, 2.1, 0.07), Vector3(x + w * 0.33, 1.05, fz + 0.035), wood)
		P.box(n, Vector3(2.3, 0.9, 0.05), Vector3(x, 2.85, fz + 0.1), P.mat(Color(0.88, 0.84, 0.72), 0.9))
		var l := P.label(n, "À VENDRE\n%s · %s" % [shop_name(id), main._usd(shop_price(id))], Vector3(x, 2.85, fz + 0.16), 26, Color(0.55, 0.12, 0.08))
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.no_depth_test = false
		l.pixel_size = 0.0042
		l.outline_size = 0
	main._click_area(n, Vector3(x, 1.5, fz - 0.5), Vector3(w, 3.0, 1.6), func(): main.open_office("commerces"))
	return n


func _awning(parent: Node3D, p: Vector3, w: float, col: Color) -> void:
	var pivot := Node3D.new()
	pivot.position = p + Vector3(0, 0, 0.5)
	pivot.rotation.x = 0.38
	parent.add_child(pivot)
	var a := P.mat(col.darkened(0.1), 0.95)
	var b := P.mat(Color(0.9, 0.86, 0.75), 0.95)
	var k := int(w / 0.5)
	for i in k:
		P.box(pivot, Vector3(w / k, 0.04, 1.0), Vector3(-w / 2.0 + (i + 0.5) * w / k, 0, 0), a if i % 2 == 0 else b)


func _details(n: Node3D, id: String, x: float, w: float, h: float, fz: float) -> void:
	var sack := P.mat(Color(0.75, 0.68, 0.52), 0.95)
	match id:
		"raffinerie", "malterie", "verrerie":
			# cheminée d'usine qui fume, sacs ou caisses devant la porte
			var chx := x - w * 0.3
			P.box(n, Vector3(0.8, 4.0, 0.8), Vector3(chx, h + 2.0, fz - 6.0), P.tmat(Color(0.35, 0.2, 0.16), "brique"))
			if not smoked.has(id):
				smoked[id] = true
				main._smoke(Vector3(chx, h + 4.2, fz - 6.0))
			for i in 4:
				var m := sack
				if id == "verrerie":
					m = P.tmat(Color(0.5, 0.36, 0.22), "planche", 1.0)
				P.box(n, Vector3(0.55, 0.35, 0.4), Vector3(x + w * 0.1 + (i % 2) * 0.6, 0.38 + 0.36 * int(i / 2), fz + 0.6), m)
		"blanchisserie":
			# cordes à linge et paniers
			P.box(n, Vector3(0.7, 0.45, 0.5), Vector3(x + w * 0.1, 0.4, fz + 0.6), P.tmat(Color(0.6, 0.5, 0.32), "planche", 1.0))
			P.box(n, Vector3(w * 0.8, 0.015, 0.015), Vector3(x, 3.3, fz + 0.4), P.mat(Color(0.8, 0.8, 0.75)))
			for i in 4:
				P.box(n, Vector3(0.45, 0.6, 0.02), Vector3(x - w * 0.3 + i * w * 0.2, 2.98, fz + 0.4), P.mat(Color(0.92, 0.92, 0.88)))
		"garage":
			P.box(n, Vector3(3.0, 2.6, 0.08), Vector3(x - w * 0.12, 1.3, fz + 0.06), P.metal(Color(0.3, 0.32, 0.34), 0.5))
			P.cyl(n, 0.35, 1.8, Vector3(x + w * 0.42, 0.9, fz + 0.7), P.mat(Color(0.75, 0.15, 0.1), 0.4))
		"cinema":
			# marquise lumineuse
			P.box(n, Vector3(w * 0.9, 0.6, 1.4), Vector3(x, 2.6, fz + 0.7), P.mat(Color(0.12, 0.1, 0.08)))
			var bulbs := P.mat(Color(1.0, 0.85, 0.5))
			bulbs.emission_enabled = true
			bulbs.emission = Color(1.0, 0.8, 0.4)
			bulbs.emission_energy_multiplier = 2.0
			for i in 12:
				P.box(n, Vector3(0.08, 0.08, 0.08), Vector3(x - w * 0.42 + i * w * 0.075, 2.28, fz + 1.42), bulbs)
			var t := P.label(n, "CE SOIR : SCARFACE", Vector3(x, 2.6, fz + 1.43), 30, Color(0.95, 0.9, 0.75))
			t.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			t.no_depth_test = false
			t.pixel_size = 0.004


# ------------------------------------------------------------------ sauvegarde

func save_data() -> Dictionary:
	return {"owned": owned, "inputs": inputs, "auto": auto, "frac": frac}


func load_data(d: Dictionary) -> void:
	owned = []
	for o in d.get("owned", []):
		if FACTORIES.has(String(o)):
			owned.append(String(o))
	inputs = {}
	var di: Dictionary = d.get("inputs", {})
	for k in di:
		inputs[String(k)] = int(di[k])
	auto = {}
	var da: Dictionary = d.get("auto", {})
	for k2 in da:
		auto[String(k2)] = bool(da[k2])
	frac = {}
	var df: Dictionary = d.get("frac", {})
	for k3 in df:
		frac[String(k3)] = float(df[k3])
	rebuild()
