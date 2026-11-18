extends Node
## Les commerces légaux de State Street (la rue de départ à Chicago).
## Deux familles : les façades de blanchiment (l'argent sale y ressort propre) et les usines de transformation
## (on achète la matière brute pour presque rien et on fabrique soi-même les matières premières de la distillerie).

const P := preload("res://scripts/props.gd")
const STREET_ART := preload("res://scripts/state_street_art.gd")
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
	"garage": [26.0, 6.8, 4.2],
	"cinema": [43.8, 6.8, 5.6],          # échangé avec le terrain Malone (main.gd), plus haut pour son enseigne
	# en face, côté sud (bâtiments bas pour ne pas cacher la rue)
	# sur Kinzie Street, la rue industrielle derrière la ruelle O'Leary (kinzie.gd), façade tournée vers la rue
	"tonnellerie": [-12.5, 7.0, 5.0, "kinzie"],
	"moulin": [-4.5, 7.0, 6.0, "kinzie"],
	"coiffeur": [-2.75, 6.6, 3.6, "sud"],
	"boulangerie": [-9.0, 5.8, 3.6, "sud"],
	"restaurant": [24.0, 6.6, 3.8, "sud"],
	"pompes": [32.0, 6.6, 3.8, "sud"],
}
const LOOK := {
	"blanchisserie": {"col": Color(0.42, 0.2, 0.15), "neon": Color(0.5, 1.8, 2.4), "enseigne": "BLANCHISSERIE WONG"},
	"raffinerie": {"col": Color(0.5, 0.42, 0.33), "neon": Color(2.4, 2.2, 1.6), "enseigne": "SUCRES KESSLER"},
	"malterie": {"col": Color(0.35, 0.28, 0.22), "neon": Color(2.2, 1.6, 0.5), "enseigne": "MALTERIE KOWALSKI"},
	"verrerie": {"col": Color(0.3, 0.3, 0.32), "neon": Color(0.6, 2.2, 2.0), "enseigne": "VERRERIE LINDQVIST"},
	"garage": {"col": Color(0.5, 0.42, 0.33), "neon": Color(2.4, 1.0, 0.3), "enseigne": "GARAGE HUDSON & FILS"},
	"cinema": {"col": Color(0.45, 0.16, 0.14), "neon": Color(2.4, 2.0, 0.6), "enseigne": "CINÉMA LE PARADIS"},
	"tonnellerie": {"col": Color(0.4, 0.3, 0.2), "neon": Color(2.2, 1.4, 0.5), "enseigne": "TONNELLERIE DUBOIS"},
	"moulin": {"col": Color(0.55, 0.47, 0.36), "neon": Color(2.4, 2.1, 0.8), "enseigne": "MOULIN HENDERSON"},
	"coiffeur": {"col": Color(0.3, 0.32, 0.4), "neon": Color(2.4, 0.6, 0.6), "enseigne": "BARBIER MARCHETTI"},
	"boulangerie": {"col": Color(0.6, 0.48, 0.32), "neon": Color(2.4, 1.9, 0.9), "enseigne": "BOULANGERIE BAUER"},
	"restaurant": {"col": Color(0.4, 0.15, 0.12), "neon": Color(0.6, 2.4, 0.8), "enseigne": "DA MARIO · RISTORANTE"},
	"pompes": {"col": Color(0.2, 0.2, 0.22), "neon": Color(1.6, 1.6, 2.2), "enseigne": "POMPES FUNÈBRES DELANEY"},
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
	"tonnellerie": {"nom": "Tonnellerie Dubois", "prix": 1100.0, "frais": 10.0, "cap": 12,
		"entree": "Lot de douelles de chêne", "entree_prix": 1.0, "ratio": 2, "sorties": {"fut": 1.0},
		"info": "Un vieux tonnelier cajun cintre les douelles au feu : des fûts de chêne neufs pour vieillir le bourbon."},
	"moulin": {"nom": "Moulin Henderson", "prix": 900.0, "frais": 8.0, "cap": 30,
		"entree": "Charrette d'épis de maïs", "entree_prix": 0.35, "ratio": 2, "sorties": {"mais": 1.0},
		"info": "Les épis de l'Illinois sont égrenés et concassés ici : des sacs de maïs pour le whisky. En 1942, le maïs aussi devient cher."},
}
const LVL_MULT := [1.0, 1.5, 2.2]       # production selon le niveau de l'usine
const WORKER_WAGE := 5.0                # salaire d'un ouvrier par jour
const TAX_HONEST := 0.20                # impôt sur les revenus déclarés
const TAX_DOUBLE := 0.05                # avec la double comptabilité
const SELL_RATE := 0.6          # le surplus que l'entrepôt ne peut pas stocker est vendu en gros (argent propre)

var main
var emp
var owned: Array = []           # usines possédées (les façades sont dans emp.fronts)
var inputs := {}                # usine -> matière brute en stock
var auto := {}                  # usine -> achat automatique de la matière brute
var frac := {}                  # "usine:sortie" -> fraction de production accumulée
var report := {}                # usine -> {"fait": n, "vendu": $, "produits": {k: n}}
var nodes := {}                 # id -> Node3D du bâtiment
var garage_stage := -1
var built := {}                 # id -> état (possédé ou non) du bâtiment construit
var lvl := {}                   # usine -> niveau (1 à 3)
var workers := {}               # usine -> ouvriers embauchés
var compta := "honnete"         # « honnete » ou « double » (double comptabilité)
var week_income := 0.0          # revenus légaux déclarables depuis la dernière déclaration
var last_tax := ""
var audits := 0
var pending: Array = []         # livraisons d'usine en attente : {"id", "cargo": {matière: n}}
var last_send := -999.0         # heure de jeu (minutes) du dernier départ de camion
const SEND_GAP := 25.0          # minutes de jeu entre deux départs
const TARGET_MARGIN := 1.1      # les usines livrent au plus la quantité voulue du réappro + 10 %
const SELL_HOUR := 10.0         # le surplus des usines est vendu chaque jour à 10 h
var surplus := {}               # usine -> {matière: unités en attente de vente}
var sold_day := -1
var pm_day := -1                # deuxième livraison de la journée (équipe de l'après-midi) déjà faite ce jour
const PM_HOUR := 14.0
var fl_amount := {}             # usine -> somme à blanchir chaque jour (choisie par le joueur)
var fl_today := 0.0
var last_sale := ""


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


func cap_of(id: String) -> int:
	var f: Dictionary = FACTORIES[id]
	return int(float(f["cap"]) * LVL_MULT[clampi(int(lvl.get(id, 1)), 1, 3) - 1] * (1.0 + 0.25 * int(workers.get(id, 0))))


func max_workers(id: String) -> int:
	return 2 * clampi(int(lvl.get(id, 1)), 1, 3)


func upgrade_cost(id: String) -> float:
	return float(FACTORIES[id]["prix"]) * 0.8 * int(lvl.get(id, 1))


func upgrade(id: String) -> void:
	var l := int(lvl.get(id, 1))
	if l >= 3 or main.money < upgrade_cost(id):
		return
	main.money -= upgrade_cost(id)
	main.book("achats", -upgrade_cost(id))
	lvl[id] = l + 1
	main.play_sfx("cash", -6.0)
	main.show_banner("%s passe au niveau %d : production ×%s, jusqu'à %d ouvriers." % [shop_name(id), l + 1, str(LVL_MULT[l]), max_workers(id)])
	main._refresh_office()


func hire(id: String, d: int) -> void:
	workers[id] = clampi(int(workers.get(id, 0)) + d, 0, max_workers(id))
	main._refresh_office()


# ------------------------------------------------------------------ impôts : déclaration honnête ou double comptabilité

func declare(amount: float) -> void:
	week_income += maxf(0.0, amount)


func set_compta(c: String) -> void:
	compta = c
	main.show_banner("Comptabilité : %s." % ("honnête, impôt de 20 %" if c == "honnete" else "double comptabilité, impôt de 5 %… et des preuves pour Kane"))
	main._refresh_office()


func _taxes_day() -> String:
	if int(main.day) % 7 != 0 or week_income < 50.0:
		return ""
	var due := week_income * TAX_HONEST
	var txt: String = ""
	if compta == "honnete":
		main.money -= due
		main.book("impots", -due)
		last_tax = "Impôts payés : %s sur %s de revenus déclarés." % [main._usd(due), main._usd(week_income)]
		txt = "impôts %s" % main._usd(due)
	else:
		var paid := week_income * TAX_DOUBLE
		var hidden := due - paid
		main.money -= paid
		main.book("impots", -paid)
		# les livres truqués laissent des traces : c'est ce qui a fait tomber Capone
		emp.evidence = minf(100.0, float(emp.evidence) + 2.0 + minf(6.0, hidden / 300.0))
		var chance := 0.12 * (0.4 if main.pol != null and main.pol.has_contact("fisc") else 1.0)
		if randf() < chance:
			audits += 1
			var fine := hidden * 3.0 + 200.0
			if main.bribes != null:
				main.bribes.offer("Le contrôle fiscal arrangé", "Deux inspecteurs du Trésor épluchent les registres des commerces de State Street. Le plus âgé, à six mois de la retraite, pourrait conclure que « tout est en ordre ». Sinon, l'amende sera de %s." % main._usd(fine),
					snappedf(fine * 0.35, 5.0), "fisc", _audit_closed, _audit_fine.bind(fine), "Payer l'amende (%s, preuves +10)" % main._usd(fine), "Acheter l'inspecteur")
				txt = "contrôle fiscal"
			else:
				_audit_fine(fine)
				txt = "contrôle fiscal −%s" % main._usd(fine)
		else:
			last_tax = "Impôts payés : %s au lieu de %s (double comptabilité). Preuves en hausse." % [main._usd(paid), main._usd(due)]
			txt = "impôts %s" % main._usd(paid)
	week_income = 0.0
	return txt


func _audit_closed() -> void:
	last_tax = "Contrôle fiscal classé sans suite : l'inspecteur a été « convaincu »."
	main.show_banner("Le contrôle fiscal est classé sans suite.")


func _audit_fine(fine: float) -> void:
	main.money -= fine
	main.book("impots", -fine)
	emp.evidence = minf(100.0, float(emp.evidence) + 10.0)
	main.headline("CONTRÔLE FISCAL CHEZ JOE'S", "Des inspecteurs du Trésor ont saisi les registres des commerces de State Street. Amende : %s. L'agent Kane se frotte les mains." % main._usd(fine))
	last_tax = "Contrôle fiscal ! Amende de %s, preuves +10." % main._usd(fine)


# ------------------------------------------------------------------ camions des usines (un par usine, à tour de rôle)

func _queue(id: String, k: String, n: int) -> void:
	for pd in pending:
		if String(pd["id"]) == id:
			pd["cargo"][k] = int(pd["cargo"].get(k, 0)) + n
			return
	pending.append({"id": id, "cargo": {k: n}})


func in_transit(k: String) -> int:
	# marchandise produite mais pas encore déchargée (file d'attente + camions sur la route)
	var n := 0
	for pd in pending:
		n += int(pd["cargo"].get(k, 0))
	for t in main.trucks:
		if t.has("factory") and t["state"] != "out":     # « out » : déjà déchargé
			n += int(t["cargo"].get(k, 0))
	return n


func transit_total() -> int:
	var n := 0
	for k in ["sucre", "melasse", "orge", "bouteilles", "fut", "mais"]:
		n += in_transit(k)
	return n


func _factory_truck_busy() -> bool:
	for t in main.trucks:
		if t.has("factory") and t["state"] != "out":
			return true
	return false


func _process(_delta: float) -> void:
	if main == null or main.in_title or main.booting or main.level0 == null:
		return
	if sold_day != int(main.day) and float(main.hour()) >= SELL_HOUR:
		_sell_surplus()
	if pm_day != int(main.day) and float(main.hour()) >= PM_HOUR:
		pm_day = int(main.day)
		_afternoon_shift()
	if pending.is_empty():
		return
	if _factory_truck_busy() or float(main.game_min) - last_send < SEND_GAP:
		return
	var pd: Dictionary = pending.pop_front()
	_send_truck(String(pd["id"]), pd["cargo"])


func _low(k: String) -> bool:
	# stock bas : sous la moitié de la quantité voulue (ou sous 20 sans quantité voulue), marchandise en route comprise
	var loc := dest()
	var have := int(main.raw[loc].get(k, 0)) + in_transit(k)
	var tgt := int(main.wh_targets.get(k, 0)) if loc == "entrepot" else 0
	return have < (int(tgt * 0.5) if tgt > 0 else 20)


func _afternoon_shift() -> void:
	# deuxième livraison : si l'entrepôt manque d'une matière, l'équipe de l'après-midi fait une demi-journée de production en plus
	var loc := dest()
	var shipped := 0
	for id in owned:
		var f: Dictionary = FACTORIES[id]
		var needed := false
		for k in f["sorties"]:
			if _low(String(k)):
				needed = true
		if not needed:
			continue
		var ratio := int(f["ratio"])
		var batches := mini(int(ceil(cap_of(id) / 2.0)), int(inputs.get(id, 0)) / ratio)
		if batches <= 0:
			continue
		inputs[id] = int(inputs[id]) - batches * ratio
		for k2 in f["sorties"]:
			var whole := int(floor(float(f["sorties"][k2]) * batches))
			var free: int = maxi(0, int(main._capacity(loc)) - int(main._stored(loc)) - transit_total())
			var tgt := int(main.wh_targets.get(k2, 0)) if loc == "entrepot" else 0
			var put := mini(whole, free)
			if tgt > 0:
				put = mini(put, maxi(0, int(ceil(tgt * TARGET_MARGIN)) - int(main.raw[loc][k2]) - in_transit(k2)))
			if put > 0:
				_queue(id, String(k2), put)
				shipped += put
	if shipped > 0:
		main.show_banner("Stock bas : les usines envoient une deuxième livraison cet après-midi (%d unités)." % shipped)


func _sell_surplus() -> void:
	# chaque jour à 10 h : le grossiste rachète le surplus des usines (argent propre, déclaré)
	sold_day = int(main.day)
	if surplus.is_empty():
		return
	var total := 0.0
	var parts := []
	for id in surplus:
		var gain := 0.0
		for k in surplus[id]:
			gain += int(surplus[id][k]) * float(main.item_price(k)) * SELL_RATE
		if gain <= 0.0:
			continue
		total += gain
		parts.append("%s %s" % [shop_name(id), main._usd(gain)])
		if report.has(id):
			report[id]["vendu"] = gain
	surplus = {}
	if total <= 0.0:
		return
	main.money += total
	main.book("commerces", total)
	declare(total)
	main.play_sfx("cash", -10.0)
	last_sale = "Surplus vendu à 10 h : %s (%s)." % [main._usd(total), ", ".join(parts)]
	main.show_banner("10 h : le grossiste rachète le surplus des usines, %s d'argent propre." % main._usd(total))
	main._refresh_office()


func surplus_value() -> float:
	var v := 0.0
	for id in surplus:
		for k in surplus[id]:
			v += int(surplus[id][k]) * float(main.item_price(k)) * SELL_RATE
	return v


func _send_truck(id: String, cargo: Dictionary) -> void:
	last_send = float(main.game_min)
	var lot: Array = LOTS.get(id, [-40.0])
	var lk: Dictionary = LOOK.get(id, {"col": Color(0.4, 0.3, 0.2), "enseigne": shop_name(id)})
	var loc := dest()
	# devant la porte de l'entrepôt (comme les camions du grossiste), ou de la cave de Joe's
	var stop: float = float(main.wh_stop_x()) if loc == "entrepot" else 2.5
	var probe := {"dest": loc, "stop": stop}
	main._route_to_brewery(probe)              # brasserie construite : au quai de chargement du hangar
	stop = float(probe["stop"])
	var x0: float = float(lot[0])
	if lot.size() > 3 and String(lot[3]) == "kinzie":
		x0 = float(D.CROSS_X)               # de Kinzie Street, il descend Maxwell Street
	var from_east := x0 > stop
	var start := Vector3(x0, 0, float(main.TRUCK_Z))
	var truck: Node3D = P.truck(main.level0, start, PI if from_east else 0.0, true, Color(lk["col"]).lightened(0.1))
	main.car_lights(truck, 5.0)
	_truck_logo(truck, String(lk["enseigne"]), cargo, lk.get("neon", Color(2.2, 1.6, 0.5)))
	var td := {"node": truck, "state": "in", "t": 0.0, "kind": "delivery", "cargo": cargo, "dest": loc, "stop": stop, "end": -112.0 if from_east else 58.0, "factory": id, "east_lane": not from_east}
	if probe.has("dock"):
		td["dock"] = true
	main.trucks.append(td)


func _truck_logo(truck: Node3D, name: String, cargo: Dictionary, neon: Color) -> void:
	# panneau peint sur les ridelles : nom de l'usine et ce qu'il transporte
	var what := []
	for k in cargo:
		what.append("%d %s" % [int(cargo[k]), String(D.ITEMS[k]["nom"]).split(" (")[0].to_lower()])
	var c := Color(minf(neon.r, 1.0) * 0.8, minf(neon.g, 1.0) * 0.8, minf(neon.b, 1.0) * 0.8)
	for z in [0.83, -0.83]:
		P.box(truck, Vector3(2.1, 0.5, 0.02), Vector3(-1.45, 1.12, z), P.mat(Color(0.92, 0.9, 0.82), 0.8))
		P.box(truck, Vector3(2.1, 0.06, 0.025), Vector3(-1.45, 1.4, z), P.mat(c, 0.6))
		var l := Label3D.new()
		l.text = "%s\n%s" % [name, ", ".join(what)]
		l.font_size = 30
		l.pixel_size = 0.0045
		l.modulate = Color(0.12, 0.08, 0.05)
		l.outline_size = 0
		l.position = Vector3(-1.45, 1.12, z + (0.02 if z > 0.0 else -0.02))
		l.rotation.y = 0.0 if z > 0.0 else PI
		truck.add_child(l)


func dest() -> String:
	return "entrepot" if main.warehouse_owned else "cave"


# ------------------------------------------------------------------ la journée

func factory_launder_cap(id: String) -> float:
	# une usine peut gonfler ses ventes : plus elle est grande, plus elle « vend »
	return snappedf(250.0 * float(main.era_price_mult()) * float(LVL_MULT[clampi(int(lvl.get(id, 1)), 1, 3) - 1]), 10.0)


func set_launder(id: String, v: float) -> void:
	fl_amount[id] = clampf(v, 0.0, factory_launder_cap(id))


func _factory_launder() -> String:
	# 12 % de frais (fausses factures, transporteurs payés pour rien) ; trop gonfler les ventes attire le fisc
	fl_today = 0.0
	var fee_total := 0.0
	for id in owned:
		var want := minf(float(fl_amount.get(id, 0.0)), factory_launder_cap(id))
		var amt := minf(want, float(emp.dirty))
		if amt <= 0.0:
			continue
		var fee := amt * 0.12
		emp.dirty = float(emp.dirty) - amt
		main.money += amt - fee
		main.book("blanchiment", -fee)
		declare(amt)
		fl_today += amt
		fee_total += fee
		if amt >= factory_launder_cap(id) * 0.9:
			emp.evidence = minf(100.0, float(emp.evidence) + 0.4)
	if fl_today <= 0.0:
		return ""
	return "usines : %s blanchis (frais %s)" % [main._usd(fl_today), main._usd(fee_total)]


var marquee: Label3D
const FILMS := {1930: "ALL QUIET ON THE WESTERN FRONT", 1931: "LITTLE CAESAR", 1932: "SCARFACE", 1933: "KING KONG",
	1934: "IT HAPPENED ONE NIGHT", 1935: "TOP HAT", 1936: "MODERN TIMES", 1937: "SNOW WHITE", 1938: "ANGELS WITH DIRTY FACES",
	1939: "GONE WITH THE WIND", 1940: "THE GRAPES OF WRATH", 1941: "CITIZEN KANE", 1942: "CASABLANCA", 1943: "FOR WHOM THE BELL TOLLS",
	1944: "DOUBLE INDEMNITY", 1945: "MILDRED PIERCE", 1946: "THE BIG SLEEP", 1947: "MIRACLE ON 34TH STREET", 1948: "KEY LARGO",
	1949: "WHITE HEAT", 1950: "SUNSET BOULEVARD", 1951: "A STREETCAR NAMED DESIRE", 1952: "SINGIN' IN THE RAIN", 1953: "ROMAN HOLIDAY",
	1954: "ON THE WATERFRONT", 1955: "REBEL WITHOUT A CAUSE", 1956: "THE TEN COMMANDMENTS", 1957: "THE BRIDGE ON THE RIVER KWAI",
	1958: "VERTIGO", 1959: "SOME LIKE IT HOT", 1960: "PSYCHO", 1961: "WEST SIDE STORY", 1962: "LAWRENCE OF ARABIA",
	1963: "THE GREAT ESCAPE", 1964: "GOLDFINGER", 1965: "THE SOUND OF MUSIC"}


func film_of_year() -> String:
	# le film à l'affiche suit l'année en cours
	var y: int = clampi(int(main.cal_date()[0]), 1930, 1965)
	return String(FILMS.get(y, "SCARFACE"))


func on_day() -> String:
	if marquee != null and is_instance_valid(marquee):
		marquee.text = "CE SOIR : " + film_of_year()
	var made := 0
	var sold := 0.0
	var fl_txt := _factory_launder()
	for id in owned:
		var f: Dictionary = FACTORIES[id]
		var ratio := int(f["ratio"])
		var cap := cap_of(id)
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
		var charges: float = float(f["frais"]) + WORKER_WAGE * int(workers.get(id, 0))
		main.money -= charges
		main.book("loyers", -charges)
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
				var free: int = maxi(0, int(main._capacity(loc)) - int(main._stored(loc)) - transit_total())
				var put := mini(whole, free)
				# pas plus que la quantité voulue du réappro automatique (+10 %), stock et marchandise en route compris
				var tgt := int(main.wh_targets.get(k, 0)) if loc == "entrepot" else 0
				if tgt > 0:
					var room := int(ceil(tgt * TARGET_MARGIN)) - int(main.raw[loc][k]) - in_transit(k)
					put = mini(put, maxi(0, room))
				if put > 0:
					_queue(id, k, put)                 # le camion de l'usine l'apporte à l'entrepôt dans la matinée
				rep["produits"][k] = put
				var extra := whole - put
				if extra > 0:
					# le surplus reste à l'usine : il part en gros à 10 h (argent propre)
					var sd: Dictionary = surplus.get(id, {})
					sd[k] = int(sd.get(k, 0)) + extra
					surplus[id] = sd
					rep["surplus"] = int(rep.get("surplus", 0)) + extra
				made += whole
		report[id] = rep
	var tax_txt := _taxes_day()
	if fl_txt != "":
		tax_txt = (tax_txt + ", " + fl_txt) if tax_txt != "" else fl_txt
	if made <= 0 and sold <= 0.0:
		return tax_txt
	return ("%s, " % tax_txt if tax_txt != "" else "") + "usines : %d unités%s" % [made, (" (surplus vendu %s)" % main._usd(sold)) if sold > 0.0 else ""]


# ------------------------------------------------------------------ l'onglet du Bureau

func tab(box: VBoxContainer) -> void:
	box.add_child(main._lbl("Les commerces de State Street", 20, GOLD))
	box.add_child(main._wrap("Des affaires parfaitement légales, juste à côté de Joe's. Les façades de blanchiment transforment chaque jour ton argent sale en argent propre. Les usines fabriquent tes matières premières à partir de matière brute bon marché ; chaque usine a son camion de livraison, et les camions apportent la production à %s à tour de rôle dans la matinée. Ce qui ne rentrerait pas est vendu en gros (argent propre). Clique sur un bâtiment dans la rue pour revenir ici." % ("l'entrepôt" if main.warehouse_owned else "la cave (achète l'entrepôt pour stocker davantage)"), 13, MUTED))
	box.add_child(main._wrap("Les usines ne livrent pas plus que les quantités voulues du réappro automatique de l'entrepôt (+10 %%). Le reste est vendu au grossiste chaque jour à 10 h, en argent propre. Surplus en attente : %s.%s" % [main._usd(surplus_value()), ("  " + last_sale) if last_sale != "" else ""], 12, GOLD))
	box.add_child(main._lbl("Capacité de blanchiment totale : %s par jour · argent sale en attente : %s" % [main._usd(emp.launder_capacity()), main._usd(emp.dirty)], 14, GREEN))
	box.add_child(HSeparator.new())
	box.add_child(main._lbl("Impôts (déclaration chaque semaine)", 16, GOLD))
	box.add_child(main._wrap("L'argent blanchi par les façades, les ventes des usines et de ta marque sont des revenus déclarés. Honnête : 20 % d'impôt. Double comptabilité : 5 % seulement, mais chaque semaine les livres truqués donnent des preuves à Kane, et un contrôle fiscal (12 %, moins avec un inspecteur du fisc dans ta poche) coûte trois fois l'impôt évité.", 12, MUTED))
	var tr := HBoxContainer.new()
	tr.add_theme_constant_override("separation", 8)
	for cm in [["honnete", "Comptabilité honnête"], ["double", "Double comptabilité"]]:
		var cid: String = cm[0]
		var cb = main._btn(String(cm[1]), func(): set_compta(cid), 13)
		cb.toggle_mode = true
		cb.button_pressed = compta == cid
		tr.add_child(cb)
	tr.add_child(main._lbl("  À déclarer cette semaine : %s%s" % [main._usd(week_income), ("  ·  contrôles subis : %d" % audits) if audits > 0 else ""], 13, CREAM))
	box.add_child(tr)
	if last_tax != "":
		box.add_child(main._lbl(last_tax, 12, MUTED))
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
			_launder_row(box, id)


func _launder_row(box: VBoxContainer, id: String) -> void:
	# blanchir une somme choisie à travers les ventes de l'usine
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	box.add_child(r)
	r.add_child(main._lbl("      💵 Blanchir chaque jour via l'usine :", 13, GOLD))
	var sb := SpinBox.new()
	sb.min_value = 0.0
	sb.max_value = factory_launder_cap(id)
	sb.step = 10.0
	sb.value = float(fl_amount.get(id, 0.0))
	sb.prefix = "$"
	sb.custom_minimum_size = Vector2(130, 0)
	sb.value_changed.connect(func(v: float): set_launder(id, v))     # (bind ajoutait l'id APRÈS la valeur : rien n'était enregistré)
	r.add_child(sb)
	r.add_child(main._lbl("(max %s · frais 12 %% · au maximum, un peu de preuves pour Kane)" % main._usd(factory_launder_cap(id)), 12, MUTED))


func _recipe(id: String) -> String:
	var f: Dictionary = FACTORIES[id]
	var outs := []
	for k in f["sorties"]:
		var q: float = f["sorties"][k]
		outs.append(("%d %s" % [int(q), D.ITEMS[k]["nom"]]) if q >= 1.0 else ("½ %s" % D.ITEMS[k]["nom"]))
	return "%d × %s (%s) → %s" % [int(f["ratio"]), f["entree"], main._usd(float(f["entree_prix"])), " + ".join(outs)]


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
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 8)
	var l := int(lvl.get(id, 1))
	r2.add_child(main._lbl("      Niveau %d · %d fournées/jour · ouvriers %d/%d" % [l, cap_of(id), int(workers.get(id, 0)), max_workers(id)], 14, CREAM))
	var hm = main._btn("−", func(): hire(sid, -1), 12)
	hm.disabled = int(workers.get(id, 0)) <= 0
	r2.add_child(hm)
	var hp = main._btn("+ ouvrier (%s/j)" % main._usd(WORKER_WAGE), func(): hire(sid, 1), 12)
	hp.disabled = int(workers.get(id, 0)) >= max_workers(id)
	r2.add_child(hp)
	if l < 3:
		var ub = main._btn("Agrandir (niveau %d) · %s" % [l + 1, main._usd(upgrade_cost(id))], func(): upgrade(sid), 12)
		ub.disabled = main.money < upgrade_cost(id)
		r2.add_child(ub)
	box.add_child(r2)
	var rep: Dictionary = report.get(id, {})
	var txt: String = "      Frais : %s/jour." % main._usd(float(f["frais"]) + WORKER_WAGE * int(workers.get(id, 0)))
	if not rep.is_empty():
		var parts := []
		for k in rep["produits"]:
			parts.append("%d %s" % [int(rep["produits"][k]), D.ITEMS[k]["nom"]])
		txt += "  Hier : %d fournées%s%s%s." % [int(rep["fait"]), (" → " + ", ".join(parts) + " livrés") if not parts.is_empty() else "", (", %d en surplus" % int(rep.get("surplus", 0))) if int(rep.get("surplus", 0)) > 0 else "", (", surplus vendu %s" % main._usd(float(rep["vendu"]))) if float(rep["vendu"]) > 0.0 else ""]
	var saved := 0.0
	for k in f["sorties"]:
		saved += float(f["sorties"][k]) * float(main.item_price(k))
	saved -= float(f["entree_prix"]) * int(f["ratio"])
	txt += "  Économie par fournée : %s." % main._usd(saved)
	box.add_child(main._wrap(txt, 12, MUTED))


# ------------------------------------------------------------------ les bâtiments dans la rue

func _service_station(n: Node3D, w: float, depth: float) -> void:
	# une fois la concession Hudson ouverte sur Maxwell Street, le vieux garage laisse place à une
	# station-service basse : un auvent sur deux pompes, une petite boutique au fond, on voit le parking derrière
	var conc := P.mat(Color(0.55, 0.54, 0.5), 0.95)
	var white := P.mat(Color(0.92, 0.9, 0.84), 0.6)
	var teal := P.mat(Color(0.08, 0.3, 0.32), 0.5)
	var red := P.mat(Color(0.78, 0.1, 0.08), 0.5)
	P.box(n, Vector3(w, 0.05, depth), Vector3(0, 0.025, -depth / 2.0), conc)
	# la boutique, basse, au fond du terrain
	P.box(n, Vector3(w - 2.0, 2.6, 2.6), Vector3(0, 1.3, -depth + 1.4), white)
	P.box(n, Vector3(w - 1.8, 0.3, 2.8), Vector3(0, 2.75, -depth + 1.4), teal)
	P.box(n, Vector3(w * 0.45, 1.2, 0.05), Vector3(-0.6, 1.2, -depth + 2.72), main.window_lit_mat)
	P.box(n, Vector3(0.9, 2.0, 0.05), Vector3(w * 0.3, 1.0, -depth + 2.72), P.mat(Color(0.2, 0.13, 0.08), 0.7))
	# l'auvent sur ses deux poteaux, et les pompes à globe
	for px in [-w * 0.32, w * 0.32]:
		P.box(n, Vector3(0.22, 3.4, 0.22), Vector3(px, 1.7, -3.2), white)
	P.box(n, Vector3(w - 0.6, 0.25, 3.4), Vector3(0, 3.5, -3.2), teal)
	P.box(n, Vector3(w - 0.5, 0.12, 3.5), Vector3(0, 3.68, -3.2), white)
	var s := P.label(n, "HUDSON · SERVICE", Vector3(0, 3.5, -1.48), 40, Color(1.0, 0.95, 0.85))
	s.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	s.no_depth_test = false
	s.pixel_size = 0.005
	main.shop_neons.append({"label": s, "col": Color(2.0, 2.2, 2.4), "flick": false})
	P.box(n, Vector3(2.4, 0.2, 0.9), Vector3(0, 0.1, -3.2), conc)
	for px2 in [-0.75, 0.75]:
		P.box(n, Vector3(0.45, 1.5, 0.4), Vector3(px2, 0.95, -3.2), red)
		P.sphere(n, 0.2, Vector3(px2, 1.95, -3.2), P.emissive(Color(1.0, 0.95, 0.85), 1.4))
	P.light(n, Vector3(0, 3.2, -3.2), 6.0, Color(1.0, 0.92, 0.8), 0.9)
	# le panneau rond sur son mât, au coin du trottoir
	P.cyl(n, 0.07, 4.2, Vector3(w / 2.0 - 0.4, 2.1, -0.4), P.mat(Color(0.1, 0.1, 0.1), 0.5))
	var disc := P.cyl(n, 0.65, 0.1, Vector3(w / 2.0 - 0.4, 4.4, -0.4), red)
	disc.rotation.x = PI / 2.0
	var g2 := P.label(n, "ESSENCE", Vector3(w / 2.0 - 0.4, 4.4, -0.33), 30, Color(1, 1, 1))
	g2.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	g2.pixel_size = 0.005
	main._click_area(n, Vector3(0, 1.5, -1.0), Vector3(w, 3.0, 2.0), func(): main.open_office("commerces"))


func rebuild() -> void:
	if main.level0 == null:
		return
	for lot_key in LOTS:
		var id := String(lot_key)
		var st := has(id)
		var stage := 1 if (main.rg != null and main.rg.concession()) else 0     # concession ouverte : station-service
		var facelift: bool = id == "garage" and garage_stage != stage
		if not facelift and built.has(id) and bool(built[id]) == st and nodes.has(id) and is_instance_valid(nodes[id]):
			continue
		if nodes.has(id) and is_instance_valid(nodes[id]):
			nodes[id].queue_free()
		built[id] = st
		nodes[id] = _build_lot(id, st)
		if id == "garage":
			garage_stage = stage


func _build_lot(id: String, mine: bool) -> Node3D:
	var lot: Array = LOTS[id]
	var lk: Dictionary = LOOK[id]
	var w: float = lot[1]
	var h: float = lot[2]
	var south := lot.size() > 3 and String(lot[3]) == "sud"
	var kinzie := lot.size() > 3 and String(lot[3]) == "kinzie"
	var depth := 6.0 if south else 9.0
	var n := Node3D.new()
	main.level0.add_child(n)
	# tout est construit en coordonnées locales : façade en z = 0, tournée vers la rue
	n.position = Vector3(float(lot[0]), 0, 12.3 if south else (-80.3 if kinzie else -1.2))
	if south:
		n.rotation.y = PI
	var x := 0.0
	var fz := 0.0
	var col: Color = lk["col"]
	if id == "garage" and main.rg != null and main.rg.concession():
		_service_station(n, w, depth)
		return n
	P.box(n, Vector3(w, h, depth), Vector3(x, h / 2.0, fz - depth / 2.0), P.tmat(col.lightened(0.15), "brique"))
	P.box(n, Vector3(w + 0.3, 0.35, depth + 0.3), Vector3(x, h + 0.15, fz - depth / 2.0), P.mat(col.darkened(0.35)))
	main._art_snow_roof(n, Vector3(0, h + 0.325, -depth / 2.0), w, depth)
	var factory := FACTORIES.has(id)
	STREET_ART.lot_frame(n, w, h, depth, factory or id == "garage")
	if factory:
		STREET_ART.factory(n, id, w, h, depth, mine, String(lk["enseigne"]), main.window_lit_mat, main.window_dark_mat)
		if mine:
			_details(n, id, x, w, h, fz)
		main._click_area(n, Vector3(x, 1.5, fz - 0.5), Vector3(w, 3.0, 1.6), func(): main.open_office("commerces"))
		return n
	var recel_level := 0                  # l'atelier Kowalski a son propre bâtiment sur Maxwell Street (recel_garage.gd)
	if id == "garage":
		STREET_ART.garage(n, w, h, depth, recel_level, main.window_lit_mat, main.window_dark_mat)
		main._click_area(n, Vector3(0, 1.5, -0.5), Vector3(w, 3.0, 1.6), func():
			if recel_level > 0:
				main.empire.open("recel_garage")
			else:
				main.open_office("commerces"))
		return n
	if id == "cinema":
		_cinema_blade(n, x, w, h, fz, mine)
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
		_icon(n, id, x, w, h, fz)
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


func _cinema_blade(n: Node3D, x: float, w: float, h: float, fz: float, lit: bool) -> void:
	# la grande enseigne verticale « PARADIS » en drapeau sur la façade, un fronton Art déco, des affiches éclairées
	var dark := P.mat(Color(0.1, 0.08, 0.07), 0.6)
	var gold := P.metal(Color(0.85, 0.65, 0.3), 0.35)
	# fronton à gradins au-dessus de la corniche
	for k in 3:
		P.box(n, Vector3(w * (0.7 - k * 0.2), 0.45, 0.4), Vector3(x, h + 0.55 + k * 0.45, fz - 0.2), P.tmat(Color(0.55, 0.22, 0.18), "brique"))
		P.box(n, Vector3(w * (0.7 - k * 0.2) + 0.1, 0.08, 0.45), Vector3(x, h + 0.78 + k * 0.45, fz - 0.2), gold)
	# l'enseigne-drapeau, perpendiculaire à la façade (lisible depuis la rue et depuis la caméra)
	var bx := x + w * 0.36
	P.box(n, Vector3(0.18, 5.2, 1.1), Vector3(bx, h - 0.2, fz + 0.75), dark)
	P.box(n, Vector3(0.22, 5.3, 0.06), Vector3(bx, h - 0.2, fz + 1.3), gold)
	P.box(n, Vector3(0.22, 0.06, 1.15), Vector3(bx, h + 2.42, fz + 0.75), gold)
	P.box(n, Vector3(0.22, 0.06, 1.15), Vector3(bx, h - 2.82, fz + 0.75), gold)
	for side in [-1.0, 1.0]:
		var l := P.label(n, "P\nA\nR\nA\nD\nI\nS", Vector3(bx + side * 0.1, h - 0.2, fz + 0.75), 72, Color(1.0, 0.35, 0.6) if lit else Color(0.4, 0.3, 0.32))
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.rotation.y = side * PI / 2.0
		l.pixel_size = 0.0085
		l.line_spacing = -18.0
		l.no_depth_test = false
		if lit:
			main.shop_neons.append({"label": l, "col": Color(2.6, 0.5, 1.4), "flick": false})
	if not lit:
		return
	# des ampoules qui « courent » le long de l'enseigne et sous la marquise
	var a := P.emissive(Color(1.0, 0.82, 0.45), 2.5)
	var b := P.emissive(Color(1.0, 0.82, 0.45), 0.2)
	for i in 14:
		var bz := fz + 0.2 + (i % 2) * 1.1
		P.sphere(n, 0.06, Vector3(bx, h + 2.2 - int(i / 2) * 0.7, bz), a if i % 4 < 2 else b)
	for i2 in 16:
		P.sphere(n, 0.055, Vector3(x - w * 0.45 + i2 * w * 0.06, 2.28, fz + 1.42), a if i2 % 2 == 0 else b)
	var tm := Timer.new()
	tm.wait_time = 0.35
	tm.autostart = true
	n.add_child(tm)
	tm.timeout.connect(_chase_bulbs.bind(a, b))
	# deux vitrines d'affiches éclairées de part et d'autre de l'entrée
	for px in [x - w * 0.36, x - w * 0.1]:
		P.box(n, Vector3(0.9, 1.3, 0.08), Vector3(px, 1.2, fz + 0.06), gold)
		P.box(n, Vector3(0.75, 1.15, 0.04), Vector3(px, 1.2, fz + 0.11), P.emissive(Color(0.85, 0.75, 0.55), 0.8))
	P.light(n, Vector3(x, 3.0, fz + 2.0), 7.0, Color(1.0, 0.75, 0.5), 1.4)


func _chase_bulbs(a: StandardMaterial3D, b: StandardMaterial3D) -> void:
	var t := a.emission_energy_multiplier
	a.emission_energy_multiplier = b.emission_energy_multiplier
	b.emission_energy_multiplier = t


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
		"coiffeur":
			pass                              # l'enseigne tournante est dans _icon
		"boulangerie":
			P.box(n, Vector3(0.9, 0.5, 0.5), Vector3(x - w * 0.15, 0.25, fz + 0.5), P.tmat(Color(0.55, 0.4, 0.25), "planche", 1.0))
			for b in 5:
				var br := P.sphere(n, 0.1, Vector3(x - w * 0.15 - 0.3 + b * 0.15, 0.55, fz + 0.5), P.mat(Color(0.75, 0.5, 0.22), 0.8))
				br.scale = Vector3(1.6, 0.8, 0.8)
		"restaurant":
			for tx in [-0.9, 0.9]:
				P.cyl(n, 0.35, 0.05, Vector3(x + tx - 0.6, 0.75, fz + 0.9), P.mat(Color(0.95, 0.95, 0.92), 0.6))
				P.cyl(n, 0.04, 0.72, Vector3(x + tx - 0.6, 0.37, fz + 0.9), P.metal(Color(0.2, 0.2, 0.2), 0.4))
				P.box(n, Vector3(0.05, 0.25, 0.05), Vector3(x + tx - 0.6, 0.9, fz + 0.9), P.emissive(Color(1.0, 0.8, 0.4), 1.5))
		"pompes":
			P.box(n, Vector3(0.5, 0.35, 1.6), Vector3(x - w * 0.12, 0.35, fz + 0.5), P.mat(Color(0.3, 0.16, 0.08), 0.3))
			P.box(n, Vector3(0.55, 0.06, 1.65), Vector3(x - w * 0.12, 0.55, fz + 0.5), P.metal(Color(0.8, 0.65, 0.3), 0.3))
		"raffinerie", "malterie", "verrerie", "tonnellerie", "moulin":
			match id:
				"raffinerie":
					main._smoke(Vector3(-1.56, h + 3.84, -5.22), n)
				"malterie":
					main._smoke(Vector3(0, h + 3.18, -4.5), n)
				"verrerie":
					main._smoke(Vector3(2.05, h + 1.92, -6.35), n)
			for i in 4:
				var m := sack
				if id == "verrerie" or id == "tonnellerie":
					m = P.tmat(Color(0.5, 0.36, 0.22), "planche", 1.0)
				# posés sur le quai de chargement (state_street_art.gd), à côté de la porte
				P.box(n, Vector3(0.55, 0.35, 0.4), Vector3(x - w * 0.12 - 0.75 + (i % 2) * 0.6, 1.02 + 0.36 * int(i / 2), fz + 0.85), m)
		"blanchisserie":
			# cordes à linge et paniers
			P.box(n, Vector3(0.7, 0.45, 0.5), Vector3(x + w * 0.1, 0.4, fz + 0.6), P.tmat(Color(0.6, 0.5, 0.32), "planche", 1.0))
			P.box(n, Vector3(w * 0.8, 0.015, 0.015), Vector3(x, 3.3, fz + 0.4), P.mat(Color(0.8, 0.8, 0.75)))
			for i in 4:
				P.box(n, Vector3(0.45, 0.6, 0.02), Vector3(x - w * 0.3 + i * w * 0.2, 2.98, fz + 0.4), P.mat(Color(0.92, 0.92, 0.88)))
		"cinema":
			# marquise lumineuse
			P.box(n, Vector3(w * 0.9, 0.6, 1.4), Vector3(x, 2.6, fz + 0.7), P.mat(Color(0.12, 0.1, 0.08)))
			var bulbs := P.mat(Color(1.0, 0.85, 0.5))
			bulbs.emission_enabled = true
			bulbs.emission = Color(1.0, 0.8, 0.4)
			bulbs.emission_energy_multiplier = 2.0
			for i in 12:
				P.box(n, Vector3(0.08, 0.08, 0.08), Vector3(x - w * 0.42 + i * w * 0.075, 2.28, fz + 1.42), bulbs)
			var t := P.label(n, "CE SOIR : " + film_of_year(), Vector3(x, 2.6, fz + 1.43), 30, Color(0.95, 0.9, 0.75))
			marquee = t
			t.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			t.no_depth_test = false
			t.pixel_size = 0.004


# ------------------------------------------------------------------ ce que chaque bâtiment produit ou vend, en grand

func _torus(parent: Node3D, r_in: float, r_out: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var tm := TorusMesh.new()
	tm.inner_radius = r_in
	tm.outer_radius = r_out
	tm.rings = 16
	tm.ring_segments = 8
	var mi := MeshInstance3D.new()
	mi.mesh = tm
	mi.position = pos
	mi.material_override = m
	parent.add_child(mi)
	return mi


func _spin(node: Node3D, secs: float) -> void:
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "rotation:y", TAU, secs).from(0.0)


func _hanging_sign(n: Node3D, p: Vector3) -> Node3D:
	# potence en fer forgé accrochée à la façade, d'où pend l'emblème
	var iron := P.metal(Color(0.12, 0.12, 0.13), 0.5)
	P.box(n, Vector3(0.05, 0.05, 0.9), p + Vector3(0, 0.3, 0.45), iron)
	P.box(n, Vector3(0.04, 0.3, 0.04), p + Vector3(0, 0.15, 0.85), iron)
	var s := Node3D.new()
	s.position = p + Vector3(0, -0.15, 0.85)
	n.add_child(s)
	return s


func _icon(n: Node3D, id: String, x: float, w: float, h: float, fz: float) -> void:
	var roof := Vector3(x + w * 0.15, h + 0.35, fz - 3.0)
	match id:
		"verrerie":
			# une bouteille géante sur le toit
			var glass := P.mat(Color(0.2, 0.55, 0.3), 0.08)
			glass.metallic = 0.3
			P.cyl(n, 0.7, 2.4, roof + Vector3(0, 1.2, 0), glass)
			P.cyl(n, 0.25, 0.7, roof + Vector3(0, 2.75, 0), glass, 0.7)
			P.cyl(n, 0.24, 0.6, roof + Vector3(0, 3.4, 0), glass)
			P.cyl(n, 0.27, 0.2, roof + Vector3(0, 3.75, 0), P.metal(Color(0.85, 0.7, 0.3), 0.3))
			P.box(n, Vector3(1.0, 0.7, 0.05), roof + Vector3(0, 1.2, 0.69), P.mat(Color(0.95, 0.9, 0.75), 0.8))
		"tonnellerie":
			# un tonneau géant couché sur le toit
			var bar := Node3D.new()
			bar.position = roof + Vector3(0, 0.9, 0)
			bar.rotation.z = PI / 2.0
			n.add_child(bar)
			P.cyl(bar, 0.85, 2.2, Vector3.ZERO, P.tmat(Color(0.5, 0.3, 0.15), "planche", 1.0), 0.85)
			for hy in [-0.8, -0.35, 0.35, 0.8]:
				P.cyl(bar, 0.88 if absf(hy) < 0.5 else 0.82, 0.08, Vector3(0, hy, 0), P.metal(Color(0.25, 0.25, 0.27), 0.4))
		"raffinerie":
			# morceaux de sucre géants et un sac « SUGAR »
			var white := P.mat(Color(0.97, 0.97, 0.95), 0.6)
			for i in 3:
				var cb := P.box(n, Vector3(0.9, 0.9, 0.9), roof + Vector3(-0.6 + i * 0.6, 0.45 + (0.9 if i == 1 else 0.0), 0.2 * i), white)
				cb.rotation.y = 0.3 * i
			var sk := P.box(n, Vector3(1.1, 1.4, 0.7), roof + Vector3(1.4, 0.7, 0), P.mat(Color(0.8, 0.72, 0.55), 0.95))
			sk.rotation.y = -0.3
			var sl := P.label(n, "SUCRE", roof + Vector3(1.5, 0.8, 0.4), 30, Color(0.55, 0.12, 0.08))
			sl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		"malterie":
			# une gerbe d'orge dorée
			var straw := P.mat(Color(0.88, 0.72, 0.3), 0.8)
			for i in 9:
				var a := TAU * i / 9.0
				var st := P.cyl(n, 0.05, 2.4, roof + Vector3(cos(a) * 0.18, 1.2, sin(a) * 0.18), straw)
				st.rotation = Vector3(sin(a) * 0.18, 0, cos(a) * 0.18)
				P.sphere(n, 0.13, roof + Vector3(cos(a) * 0.4, 2.45, sin(a) * 0.4), straw).scale = Vector3(0.6, 1.6, 0.6)
			P.cyl(n, 0.25, 0.25, roof + Vector3(0, 1.0, 0), P.mat(Color(0.6, 0.15, 0.1), 0.8))
		"moulin":
			# un épi de maïs géant
			var cob := P.sphere(n, 0.55, roof + Vector3(0, 1.6, 0), P.mat(Color(0.98, 0.8, 0.2), 0.7))
			cob.scale = Vector3(0.75, 2.2, 0.75)
			for s in [-1.0, 1.0]:
				var leaf := P.box(n, Vector3(0.5, 2.2, 0.06), roof + Vector3(0.45 * s, 1.1, 0), P.mat(Color(0.35, 0.6, 0.2), 0.8))
				leaf.rotation.z = -0.35 * s
		"garage":
			# un pneu géant sur le toit
			var tire := _torus(n, 0.45, 0.9, roof + Vector3(0, 0.95, 0), P.mat(Color(0.08, 0.08, 0.08), 0.7))
			tire.rotation.x = PI / 2.0
			P.cyl(n, 0.45, 0.25, roof + Vector3(0, 0.95, 0), P.metal(Color(0.75, 0.75, 0.78), 0.3)).rotation.x = PI / 2.0
		"coiffeur":
			# l'enseigne de barbier : cylindre de verre, rayures rouges, blanches et bleues qui tournent
			var pole := Node3D.new()
			pole.position = Vector3(x - w * 0.42, 1.75, fz + 0.3)
			n.add_child(pole)
			P.cyl(n, 0.2, 0.12, pole.position + Vector3(0, 0.8, 0), P.metal(Color(0.85, 0.72, 0.35), 0.2))
			P.cyl(n, 0.2, 0.12, pole.position + Vector3(0, -0.8, 0), P.metal(Color(0.85, 0.72, 0.35), 0.2))
			P.sphere(n, 0.14, pole.position + Vector3(0, 0.95, 0), P.metal(Color(0.85, 0.72, 0.35), 0.2))
			P.box(n, Vector3(0.05, 0.05, 0.3), pole.position + Vector3(0, 0, -0.15), P.metal(Color(0.2, 0.2, 0.2), 0.4))
			P.cyl(pole, 0.15, 1.5, Vector3.ZERO, P.mat(Color(0.97, 0.97, 0.97), 0.3))
			var cols := [Color(0.85, 0.08, 0.08), Color(0.12, 0.22, 0.75)]
			for i in 10:
				var band := P.box(pole, Vector3(0.32, 0.07, 0.06), Vector3(0, -0.66 + i * 0.145, 0), P.mat(cols[i % 2], 0.4))
				band.rotation.y = i * 0.6
				band.rotation.z = 0.35
			_spin(pole, 3.0)
			P.light(n, pole.position + Vector3(0, 0, 0.3), 2.5, Color(1, 0.9, 0.85), 0.6)
		"boulangerie":
			# un bretzel doré pend à une potence
			var s2 := _hanging_sign(n, Vector3(x + w * 0.42, 2.6, fz))
			var gold := P.mat(Color(0.75, 0.48, 0.18), 0.6)
			_torus(s2, 0.12, 0.3, Vector3(-0.17, -0.35, 0), gold).rotation.x = PI / 2.0
			_torus(s2, 0.12, 0.3, Vector3(0.17, -0.35, 0), gold).rotation.x = PI / 2.0
			_torus(s2, 0.1, 0.24, Vector3(0, -0.15, 0), gold).rotation.x = PI / 2.0
		"restaurant":
			# une assiette de spaghetti et une fourchette géantes
			var s3 := _hanging_sign(n, Vector3(x + w * 0.42, 2.6, fz))
			P.cyl(s3, 0.42, 0.06, Vector3(0, -0.45, 0), P.mat(Color(0.96, 0.96, 0.93), 0.4)).rotation.x = PI / 2.0
			P.sphere(s3, 0.26, Vector3(0, -0.45, 0.05), P.mat(Color(0.95, 0.82, 0.45), 0.8)).scale = Vector3(1.0, 1.0, 0.35)
			P.sphere(s3, 0.12, Vector3(0, -0.42, 0.12), P.mat(Color(0.7, 0.12, 0.08), 0.6)).scale = Vector3(1.0, 1.0, 0.4)
			var fork := P.box(s3, Vector3(0.05, 0.75, 0.03), Vector3(0.3, -0.4, 0.14), P.metal(Color(0.8, 0.8, 0.82), 0.25))
			fork.rotation.z = 0.5
		"pompes":
			# une couronne mortuaire sur la porte
			var wreath := _torus(n, 0.25, 0.42, Vector3(x + w * 0.33, 1.6, fz + 0.12), P.mat(Color(0.12, 0.3, 0.15), 0.9))
			wreath.rotation.x = PI / 2.0
			P.box(n, Vector3(0.14, 0.4, 0.03), Vector3(x + w * 0.33, 1.3, fz + 0.15), P.mat(Color(0.05, 0.05, 0.05), 0.6))
		"blanchisserie":
			# une chemise blanche géante et un fer à repasser
			var s4 := _hanging_sign(n, Vector3(x + w * 0.42, 2.6, fz))
			var shirt := P.mat(Color(0.97, 0.97, 0.95), 0.7)
			P.box(s4, Vector3(0.45, 0.55, 0.04), Vector3(0, -0.45, 0), shirt)
			for sx in [-1.0, 1.0]:
				var sl2 := P.box(s4, Vector3(0.35, 0.14, 0.04), Vector3(0.3 * sx, -0.25, 0), shirt)
				sl2.rotation.z = -0.5 * sx
			P.box(s4, Vector3(0.12, 0.08, 0.05), Vector3(0, -0.2, 0.01), P.mat(Color(0.2, 0.3, 0.6), 0.6))
			var iron := P.box(n, Vector3(1.4, 0.6, 0.8), roof + Vector3(0, 0.3, 0), P.metal(Color(0.7, 0.72, 0.75), 0.3))
			iron.scale = Vector3(1.0, 1.0, 1.0)
			P.box(n, Vector3(0.9, 0.12, 0.15), roof + Vector3(0, 0.9, 0), P.mat(Color(0.12, 0.1, 0.1), 0.6))
			P.box(n, Vector3(0.1, 0.35, 0.1), roof + Vector3(-0.4, 0.75, 0), P.mat(Color(0.12, 0.1, 0.1), 0.6))
			P.box(n, Vector3(0.1, 0.35, 0.1), roof + Vector3(0.4, 0.75, 0), P.mat(Color(0.12, 0.1, 0.1), 0.6))


# ------------------------------------------------------------------ sauvegarde

func save_data() -> Dictionary:
	# les camions encore sur la route sont remis dans la file d'attente à la sauvegarde
	var pend := pending.duplicate(true)
	for t in main.trucks:
		if t.has("factory") and t["state"] != "out":
			pend.append({"id": t["factory"], "cargo": t["cargo"].duplicate()})
	return {"owned": owned, "inputs": inputs, "auto": auto, "frac": frac, "lvl": lvl, "workers": workers, "compta": compta, "week": week_income, "audits": audits, "pending": pend, "surplus": surplus, "sold_day": sold_day, "fl": fl_amount, "pm_day": pm_day}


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
	lvl = {}
	var dl: Dictionary = d.get("lvl", {})
	for k4 in dl:
		lvl[String(k4)] = int(dl[k4])
	workers = {}
	var dw: Dictionary = d.get("workers", {})
	for k5 in dw:
		workers[String(k5)] = int(dw[k5])
	compta = String(d.get("compta", "honnete"))
	fl_amount = {}
	var dfl = d.get("fl", {})
	if typeof(dfl) == TYPE_DICTIONARY:
		for kf in dfl:
			fl_amount[String(kf)] = float(dfl[kf])
	week_income = float(d.get("week", 0.0))
	audits = int(d.get("audits", 0))
	surplus = {}
	var dsu = d.get("surplus", {})
	if typeof(dsu) == TYPE_DICTIONARY:
		for sid in dsu:
			surplus[String(sid)] = dsu[sid]
	sold_day = int(d.get("sold_day", -1))
	pm_day = int(d.get("pm_day", -1))
	pending = []
	for pd in d.get("pending", []):
		if typeof(pd) == TYPE_DICTIONARY and pd.has("cargo"):
			pending.append({"id": String(pd.get("id", "")), "cargo": pd["cargo"]})
	rebuild()
