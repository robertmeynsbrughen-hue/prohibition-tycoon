extends Node
## Les coups et activités : vol de voitures sur commande, courses clandestines, braquages préparés en plusieurs étapes,
## monopole des juke-box et des flippers, contrebande de cigarettes, club de boxe.

const E := preload("res://scripts/empire_data.gd")
const P := preload("res://scripts/props.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

# ---- vol sur commande : modèle -> [nom, rareté 1-3, année d'apparition]
const CAR_TARGETS := [
	["sedan", "Ford Model A", 1, 1928], ["ford_v8", "Ford V8 « Deluxe »", 1, 1932], ["packard", "Packard Twelve", 3, 1934],
	["cadillac", "Cadillac V-16", 3, 1930], ["ford41", "Ford Super Deluxe", 1, 1940], ["lincoln40", "Lincoln Continental", 2, 1940],
	["mercury49", "Mercury Eight", 2, 1949], ["hudson51", "Hudson Hornet", 2, 1950], ["eldorado53", "Cadillac Eldorado", 3, 1953],
	["belair55", "Chevrolet Bel Air", 1, 1954], ["tbird55", "Ford Thunderbird", 2, 1955], ["impala58", "Chevrolet Impala", 1, 1957],
	["cadillac59", "Cadillac à ailerons", 3, 1959], ["continental61", "Lincoln Continental 61", 3, 1961], ["mustang64", "Ford Mustang", 2, 1964]]
const CLIENTS := ["un concessionnaire de Gary", "un armateur de Milwaukee", "un juge de Springfield", "un producteur de Hollywood", "un éleveur du Texas",
	"un sénateur qui ne veut pas attendre", "un dentiste de Toledo", "un prince d'Europe en exil", "un parrain de Saint-Louis"]
# ---- braquages
const HEISTS := {
	"bijouterie": {"nom": "La bijouterie du Palmer House", "butin": 9000.0, "base": 0.35, "hommes": 2, "info": "Des colliers de diamants dans un hall d'hôtel plein de monde."},
	"fourgon":    {"nom": "Le fourgon blindé de la Brinks", "butin": 16000.0, "base": 0.3, "hommes": 3, "info": "La paie de trois usines, sur la même route, à la même heure, chaque vendredi."},
	"banque":     {"nom": "La First National Bank de Cicero", "butin": 26000.0, "base": 0.22, "hommes": 4, "info": "Un coffre de 1910, une alarme reliée au commissariat et un directeur qui a peur de son ombre."},
	"hippodrome": {"nom": "Le coffre de l'hippodrome d'Arlington", "butin": 34000.0, "base": 0.2, "hommes": 4, "annee": [1940, 1, 1], "info": "Le jour du Derby, toute la recette dort dans un seul coffre."},
}
const PREP := [["reperage", "Repérage (un homme surveille les lieux 1 jour)", 0.15], ["perceur", "Engager un perceur de coffre", 0.15],
	["plans", "Acheter les plans à un employé", 0.12], ["fuite", "Préparer la voiture de fuite (une voiture du garage)", 0.1]]
# ---- cigarettes : route -> [nom, prix de la cargaison, marge, risque]
const ROUTES := {
	"chicago": ["Caroline du Nord → Chicago", 1500.0, 0.6, 0.1],
	"newyork": ["Caroline du Nord → New York", 2200.0, 0.9, 0.16],
	"detroit": ["Kentucky → Detroit (puis le Canada)", 1800.0, 0.75, 0.13],
}
const BOXER_NAMES := ["Kid Kowalski", "Tony « Marteau » Russo", "Jimmy Doyle Jr.", "Sammy « la Comète » Bell", "Rocky Paluzzi", "Joe Louis… pas celui-là, l'autre",
	"Irish Mickey Flynn", "Benny « Sucre » Levine", "Chuck « l'Ours » Malone", "Little Pete Sanchez"]

var main
var emp
var busy := {}                  # identifiant d'homme -> jour de retour
# vol sur commande
var orders: Array = []          # {model, nom, rare, client, prime, jusqu}
var hunts: Array = []           # {i: commande, man, jour}
var stolen: Array = []          # voitures volées en attente d'une décision : {model, nom, rare, prime, client}
var next_orders := 0
# courses
var next_race := 0
# braquage
var heist := {}                 # {id, prep: [], pret_le}
var heist_cd := 0
# juke-box et flippers
var juke_bars := 0
var juke_rival := 0
const JUKE_TOTAL := 60          # bars indépendants de Chicago
# cigarettes
var route_cd := {}
var runs: Array = []            # {route, cargaison, jour, escorte, stock}
var cig_stock := 0              # cartouches à l'entrepôt, vendues au bar de Joe's et au Salon Rouge
var cig_value := 0.0            # prix de vente moyen d'une cartouche
var cig_escort := false
# boxe
var gym := false
var boxers: Array = []          # {nom, force, rang, jusqu}


func setup(m, e) -> void:
	main = m
	emp = e


func _era() -> float:
	return float(main.era_price_mult())


func _day() -> int:
	return int(main.day)


func _year() -> int:
	return int(main.cal_date()[0])


func _free_men() -> Array:
	return emp.men_at("libre")


func _occupy(m: Dictionary, days: int) -> void:
	m["poste"] = "mission"
	busy[int(m["id"])] = _day() + days
	emp.update_guards()


func _best_free() -> Dictionary:
	var best := {}
	for m in _free_men():
		if best.is_empty() or int(m["combat"]) > int(best["combat"]):
			best = m
	return best


func _find(id: int) -> Dictionary:
	for m in emp.men:
		if int(m["id"]) == id:
			return m
	return {}


func _dirty_gain(a: float, cat: String) -> void:
	main.money += a
	main.book(cat, a)
	emp.dirty_income(a)


# ================================================================== LA JOURNÉE

func on_day() -> String:
	var parts := []
	# retour des hommes partis en coup
	for id in busy.keys():
		if _day() >= int(busy[id]):
			var m := _find(int(id))
			if not m.is_empty() and m["poste"] == "mission":
				m["poste"] = "libre"
			busy.erase(id)
	_orders_day(parts)
	_juke_day(parts)
	_runs_day(parts)
	_boxing_day(parts)
	emp.update_guards()
	return ", ".join(parts)


# ================================================================== 1. VOL DE VOITURES SUR COMMANDE

func _car_pool() -> Array:
	var out := []
	for c in CAR_TARGETS:
		var age: int = _year() - int(c[3])
		if age >= 0 and age <= 22:
			out.append(c)
	return out


func _orders_day(parts: Array) -> void:
	orders = orders.filter(func(o): return int(o["jusqu"]) >= _day())
	if _day() >= next_orders and orders.size() < 3:
		next_orders = _day() + 2
		var pool := _car_pool()
		if not pool.is_empty():
			var c: Array = pool[randi() % pool.size()]
			var rare := int(c[2])
			orders.append({"model": c[0], "nom": c[1], "rare": rare, "client": CLIENTS[randi() % CLIENTS.size()],
				"prime": snappedf([400.0, 900.0, 1800.0][rare - 1] * _era() * randf_range(0.85, 1.25), 10.0), "jusqu": _day() + 5 + rare})
	# les chasses en cours aboutissent
	for h in hunts.duplicate():
		if _day() < int(h["jour"]):
			continue
		hunts.erase(h)
		var o: Dictionary = h["o"]
		var m := _find(int(h["man"]))
		var chance := 0.85 - 0.15 * int(o["rare"]) + (0.03 * int(m.get("combat", 5)) if not m.is_empty() else 0.0)
		if randf() < chance:
			parts.append("%s volée pour %s" % [o["nom"], o["client"]])
			if main.dlg != null and main.dlg.auto_take() and main.rg.can_take():
				# le chef d'atelier la récupère directement
				main.rg.take(o)
			else:
				stolen.append(o)
				main.show_banner("Ton homme ramène la %s ! Décide quoi en faire (Les affaires → Coups)." % o["nom"])
		else:
			var txt: String = "le vol de la %s a échoué" % o["nom"]
			if not m.is_empty() and randf() < 0.4:
				main.show_banner(emp._arrest(m, "dans un parking du Loop"))
				txt += " (ton homme est arrêté)"
			parts.append(txt)


func hunt(i: int) -> void:
	if i < 0 or i >= orders.size():
		return
	var m := _best_free()
	if m.is_empty():
		main.show_banner("Il faut un homme libre pour voler une voiture.")
		return
	var o: Dictionary = orders[i]
	orders.remove_at(i)
	_occupy(m, 1)
	hunts.append({"o": o, "man": int(m["id"]), "jour": _day() + 1})
	main.show_banner("%s part repérer une %s. Réponse demain." % [m["nom"], o["nom"]])
	emp.refresh()


func sell_stolen(i: int, how: String) -> void:
	if i < 0 or i >= stolen.size():
		return
	var o: Dictionary = stolen[i]
	if how == "atelier":
		if main.rg != null and main.rg.can_take():
			stolen.remove_at(i)
			main.rg.take(o)
		return
	stolen.remove_at(i)
	var garage: bool = main.com != null and main.com.has("garage")
	match how:
		"livrer":
			# livrée maquillée au client : la prime, un peu de preuves si on n'a pas le garage pour la maquiller
			_dirty_gain(float(o["prime"]), "recel")
			if not garage:
				emp.evidence = minf(100.0, float(emp.evidence) + 3.0)
			main.show_banner("La %s part chez %s avec de nouvelles plaques : +%s." % [o["nom"], o["client"], main._usd(float(o["prime"]))])
		"pieces":
			var v := float(o["prime"]) * (0.6 if garage else 0.35)
			_dirty_gain(v, "recel")
			main.show_banner("La %s est démontée%s : +%s, sans aucune trace." % [o["nom"], " au Garage Hudson" if garage else " dans une grange", main._usd(v)])
		"garder":
			var vid := ""
			for vk in E.VEHICLES:
				if String(E.VEHICLES[vk].get("modele", "")) == String(o["model"]) and not emp.owned_cars.has(vk):
					vid = vk
					break
			if vid == "":
				_dirty_gain(float(o["prime"]) * 0.5, "recel")
				main.show_banner("La famille a déjà ce modèle : la %s est revendue à moitié prix." % o["nom"])
			else:
				emp.owned_cars.append(vid)
				emp.evidence = minf(100.0, float(emp.evidence) + 2.0)
				main.show_banner("La %s rejoint le garage de la famille, repeinte et immatriculée en Indiana." % o["nom"])
	emp.refresh()


# ================================================================== 2. COURSES CLANDESTINES

func race_cars() -> Array:
	return emp.owned_cars


func _car_speed(vk: String) -> float:
	var v: Dictionary = E.VEHICLES[vk]
	var s := 4.0 + float(v.get("attaque", 4)) * 0.8 - float(v.get("protection", 0)) * 0.15
	for md in emp.car_mods.get(vk, []):
		s += float(E.CAR_MODS[md].get("attaque", 0)) * 0.25
	var y0: Array = v.get("annee", [1928, 1, 1])
	s += (int(y0[0]) - 1930) * 0.06              # les voitures récentes vont plus vite
	return s


func race(vk: String, bet_i: int, rig: bool) -> void:
	if _day() < next_race or not emp.owned_cars.has(vk):
		return
	var m := _best_free()
	if m.is_empty():
		main.show_banner("Il faut un homme libre pour piloter.")
		return
	var bet: float = float([200.0, 600.0, 1500.0][clampi(bet_i, 0, 2)]) * _era()
	var rig_cost := 300.0 * _era() if rig else 0.0
	if main.dirty_cash() < bet + rig_cost:
		main.show_banner("Pas assez d'argent sale pour cette mise.")
		return
	main.pay_dirty(bet + rig_cost)
	next_race = _day() + 2
	var mine := _car_speed(vk) + float(m["combat"]) * 0.3 + randf_range(-2.5, 2.5)
	var best_opp := 0.0
	for i in 3:
		best_opp = maxf(best_opp, 6.0 + (_year() - 1930) * 0.07 + randf_range(-2.0, 3.0) - (2.0 if rig else 0.0))
	var vn: String = E.VEHICLES[vk]["nom"]
	if rig and randf() < 0.15:
		main.reputation = maxf(0.3, float(main.reputation) - 0.05)
		main.headline("COURSE TRUQUÉE SUR LAKE SHORE DRIVE", "Un mécanicien aurait été payé pour saboter les concurrents. Les parieurs sont furieux et réclament des comptes.")
	if randf() < 0.06:
		main.show_banner("Accident à 140 km/h ! " + emp._casualty(m, "dans un virage de Lake Shore Drive"))
		emp.refresh()
		return
	if mine >= best_opp:
		var win := bet * (2.4 if not rig else 2.0)
		_dirty_gain(win, "jeux")
		main.show_banner("🏁 %s gagne la course au volant de ta %s : +%s !" % [m["nom"], vn, main._usd(win)])
		main.reputation = minf(1.5, float(main.reputation) + 0.01)
	else:
		main.show_banner("🏁 %s finit derrière. La mise est perdue." % m["nom"])
	main.heat = minf(100.0, float(main.heat) + 3.0)
	emp.refresh()


# ================================================================== 3. BRAQUAGES EN PLUSIEURS ÉTAPES

func heist_chance() -> float:
	if heist.is_empty():
		return 0.0
	var h: Dictionary = HEISTS[heist["id"]]
	var c := float(h["base"])
	for p in PREP:
		if Array(heist["prep"]).has(p[0]):
			c += float(p[2])
	return clampf(c, 0.05, 0.92)


func start_heist(id: String) -> void:
	if not heist.is_empty() or _day() < heist_cd:
		return
	heist = {"id": id, "prep": [], "pret_le": _day()}
	main.show_banner("Nouveau projet : %s. Prépare le coup étape par étape (une par jour)." % HEISTS[id]["nom"])
	emp.refresh()


func prep_step(step: String) -> void:
	if heist.is_empty() or Array(heist["prep"]).has(step) or _day() < int(heist["pret_le"]):
		return
	var cost := 0.0
	match step:
		"reperage":
			var m := _best_free()
			if m.is_empty():
				main.show_banner("Il faut un homme libre pour le repérage.")
				return
			_occupy(m, 1)
		"perceur":
			cost = 600.0 * _era()
		"plans":
			cost = 900.0 * _era()
		"fuite":
			if emp.owned_cars.size() < 2:
				main.show_banner("Il faut une deuxième voiture au garage pour la fuite.")
				return
	if main.dirty_cash() < cost:
		main.show_banner("Pas assez d'argent sale.")
		return
	if cost > 0.0:
		main.pay_dirty(cost)
	heist["prep"].append(step)
	heist["pret_le"] = _day() + 1
	main.show_banner("Étape terminée. Chances de réussite : %d %%." % int(heist_chance() * 100))
	emp.refresh()


func launch_heist() -> void:
	if heist.is_empty():
		return
	var h: Dictionary = HEISTS[heist["id"]]
	var team: Array = _free_men()
	team.sort_custom(func(a, b): return int(a["combat"]) > int(b["combat"]))
	if team.size() < int(h["hommes"]):
		main.show_banner("Il faut %d hommes libres pour ce coup." % int(h["hommes"]))
		return
	team = team.slice(0, int(h["hommes"]))
	var ch := heist_chance()
	for m in team:
		ch += int(m["combat"]) * 0.005
	main.heat = minf(100.0, float(main.heat) + 15.0)
	emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
	if randf() < ch:
		var loot := float(h["butin"]) * _era() * randf_range(0.8, 1.2)
		_dirty_gain(loot, "braquages")
		main.headline("CASSE DU SIÈCLE : %s" % String(h["nom"]).to_upper(), "Un travail de professionnels : pas un coup de feu, et les voleurs se sont volatilisés. La police n'a aucune piste… officiellement.")
		main.show_banner("Le coup a réussi : +%s d'argent sale !" % main._usd(loot))
		for m2 in team:
			_occupy(m2, 1)
	else:
		var out := []
		for m3 in team:
			if randf() < 0.5:
				out.append(emp._arrest(m3, "pendant le braquage"))
			elif randf() < 0.4:
				out.append(emp._casualty(m3, "dans la fusillade"))
		main.headline("BRAQUAGE MANQUÉ", "L'alarme a sonné trop tôt. Fusillade, poursuite… et des arrestations.")
		main.show_banner("Le coup a échoué. " + " ".join(out))
	heist = {}
	heist_cd = _day() + 4
	emp.refresh()


# ================================================================== 4. JUKE-BOX ET FLIPPERS

func juke_on() -> bool:
	return _year() >= 1934


func juke_gain() -> float:
	return (9.0 + (6.0 if _year() >= 1947 else 0.0)) * _era()


func place_juke(force: bool) -> void:
	if not juke_on() or juke_bars + juke_rival >= JUKE_TOTAL:
		if juke_rival > 0 and force:
			_take_rival_bars()
		return
	var cost := (120.0 if not force else 40.0) * _era()
	if main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	var n := randi_range(2, 4)
	if force:
		main.heat = minf(100.0, float(main.heat) + 4.0)
		n += 2
	n = mini(n, JUKE_TOTAL - juke_bars - juke_rival)
	juke_bars += n
	main.show_banner("%d bars de plus acceptent tes machines%s." % [n, " (après une petite « discussion »)" if force else ""])
	emp.refresh()


func _take_rival_bars() -> void:
	var n := mini(juke_rival, randi_range(2, 5))
	juke_rival -= n
	juke_bars += n
	main.heat = minf(100.0, float(main.heat) + 6.0)
	main.show_banner("Tes hommes cassent les machines du concurrent et installent les tiennes : %d bars repris." % n)
	emp.refresh()


func _juke_day(parts: Array) -> void:
	if juke_bars <= 0:
		return
	var g := juke_bars * juke_gain() * randf_range(0.8, 1.2)
	_dirty_gain(g, "machines")
	parts.append("juke-box et flippers %s" % main._usd(g))
	# un concurrent place ses machines et te prend des bars
	if randf() < 0.25:
		var n := mini(juke_bars, randi_range(1, 3))
		juke_bars -= n
		juke_rival += n
		parts.append("un concurrent t'a pris %d bars" % n)


# ================================================================== 5. CONTREBANDE DE CIGARETTES

func cig_on() -> bool:
	return _year() >= 1935


func run_route(r: String, escort: bool, stock := false) -> void:
	if stock and not main.warehouse_owned:
		main.show_banner("Il faut l'entrepôt pour stocker les cigarettes.")
		return
	if not cig_on() or _day() < int(route_cd.get(r, 0)):
		return
	var rd: Array = ROUTES[r]
	var cost := float(rd[1]) * _era()
	if main.dirty_cash() < cost:
		main.show_banner("Pas assez d'argent sale pour la cargaison.")
		return
	var man := -1
	if escort:
		var m := _best_free()
		if m.is_empty():
			main.show_banner("Il faut un homme libre pour l'escorte.")
			return
		_occupy(m, 1)
		man = int(m["id"])
	main.pay_dirty(cost)
	route_cd[r] = _day() + 2
	runs.append({"route": r, "cargaison": cost, "jour": _day() + 1, "escorte": man, "stock": stock})
	main.show_banner("Un camion de cigarettes part sur la route %s. Arrivée demain." % rd[0])
	emp.refresh()


func _runs_day(parts: Array) -> void:
	for run in runs.duplicate():
		if _day() < int(run["jour"]):
			continue
		runs.erase(run)
		var rd: Array = ROUTES[run["route"]]
		var risk := float(rd[3]) * (0.5 if int(run["escorte"]) >= 0 else 1.0)
		if randf() < risk:
			parts.append("la police d'État a saisi un camion de cigarettes")
			emp.evidence = minf(100.0, float(emp.evidence) + 2.0)
		elif bool(run.get("stock", false)) and main.warehouse_owned:
			# 100 cartouches rangées à l'entrepôt : vendues au détail, plus cher mais plus lentement
			var unit := float(run["cargaison"]) * (1.0 + float(rd[2])) * 1.4 / 100.0
			cig_value = (cig_value * cig_stock + unit * 100.0) / float(cig_stock + 100)
			cig_stock += 100
			parts.append("100 cartouches de cigarettes rangées à l'entrepôt")
		else:
			var g := float(run["cargaison"]) * (1.0 + float(rd[2])) * randf_range(0.9, 1.1)
			_dirty_gain(g, "contrebande")
			parts.append("cigarettes livrées (%s) %s" % [rd[0], main._usd(g)])
	# réassort depuis le hangar EU Export (les convois de l'armée détournés y finissent) : un lot = 50 cartouches
	var eu = main.eur
	if eu != null and bool(eu.exp_wh):
		var need := 14 if main.annex_level >= 2 else 8
		while cig_stock < need and int(eu.exp_stock.get("cigarettes", 0)) > 0:
			eu.exp_stock["cigarettes"] = int(eu.exp_stock["cigarettes"]) - 1
			if cig_value <= 0.0:
				cig_value = 30.0 * _era()
			cig_stock += 50
			eu._fill_crates()
	# vente au détail : le bar de Joe's et les hôtesses du Salon Rouge
	if cig_stock > 0:
		var n_bar := mini(cig_stock, 8)
		var n_salon: int = mini(cig_stock - n_bar, 6) if main.annex_level >= 2 else 0
		cig_stock -= n_bar + n_salon
		var g2 := cig_value * (n_bar + n_salon * 1.5)
		if g2 > 0.0:
			_dirty_gain(g2, "contrebande")
			parts.append("cigarettes au détail (bar %d%s) %s" % [n_bar, (", Salon Rouge %d" % n_salon) if n_salon > 0 else "", main._usd(g2)])
			if main.level0 != null:
				main._float_text(Vector3(-2.0, 2.8, -10.6), "+%s · %d cartouches" % [main._usd(g2), n_bar + n_salon], Color(1.0, 0.85, 0.4))


# ================================================================== 6. LE CLUB DE BOXE

func gym_price() -> float:
	return snappedf(2500.0 * _era(), 10.0)


func buy_gym() -> void:
	if gym or main.money < gym_price():
		return
	main.money -= gym_price()
	main.book("achats", -gym_price())
	gym = true
	for i in 3:
		_new_boxer()
	main.show_banner("Le Maxwell Street Boxing Club est à toi : trois jeunes poings à faire monter.")
	build_gym()
	emp.refresh()


var gym_node: Node3D


func build_gym() -> void:
	# la salle de boxe, sur Maxwell Street (côté ouest), juste derrière la verrerie, et son affiche de combat sur le trottoir
	if gym_node != null and is_instance_valid(gym_node):
		gym_node.queue_free()
	gym_node = null
	if not gym or main.level0 == null:
		return
	var g := Node3D.new()
	g.position = Vector3(-27.5, 0, -17.6)
	main.level0.add_child(g)
	gym_node = g
	var brick := P.tmat(Color(0.45, 0.25, 0.2), "brique")
	P.box(g, Vector3(9.0, 5.0, 11.0), Vector3(0, 2.5, 0), brick)
	P.box(g, Vector3(9.3, 0.3, 11.3), Vector3(0, 5.15, 0), P.mat(Color(0.2, 0.15, 0.12)))
	# façade côté Maxwell Street (x = +4.5) : porte, vitres éclairées, enseigne
	P.box(g, Vector3(0.08, 2.2, 1.2), Vector3(4.52, 1.1, 0), P.mat(Color(0.2, 0.1, 0.06), 0.5))
	for wz in [-3.2, 3.2]:
		P.box(g, Vector3(0.06, 1.4, 2.0), Vector3(4.52, 1.6, wz), main.window_lit_mat)
	P.box(g, Vector3(0.12, 0.9, 8.0), Vector3(4.6, 4.1, 0), P.mat(Color(0.08, 0.06, 0.05), 0.6))
	var sg := P.label(g, "MAXWELL STREET BOXING CLUB", Vector3(4.68, 4.1, 0), 46, Color(1.0, 0.85, 0.45))
	sg.rotation.y = PI / 2.0
	sg.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sg.pixel_size = 0.006
	main.shop_neons.append({"label": sg, "col": Color(2.4, 1.6, 0.6), "flick": true})
	# l'affiche de combat, sur un chevalet devant la porte
	var bd := Node3D.new()
	bd.position = Vector3(5.6, 0, -1.6)
	bd.rotation.y = PI / 2.0
	g.add_child(bd)
	var wood := P.mat(Color(0.35, 0.22, 0.12), 0.8)
	P.box(bd, Vector3(0.08, 1.8, 0.08), Vector3(-0.6, 0.9, -0.1), wood)
	P.box(bd, Vector3(0.08, 1.8, 0.08), Vector3(0.6, 0.9, -0.1), wood)
	P.box(bd, Vector3(1.4, 1.9, 0.05), Vector3(0, 1.3, 0), P.mat(Color(0.92, 0.85, 0.65), 0.9))
	P.box(bd, Vector3(1.3, 0.3, 0.06), Vector3(0, 2.05, 0.01), P.mat(Color(0.7, 0.1, 0.08), 0.8))
	# le boxeur dessiné : tête, torse, short, gants rouges en garde
	var ink := P.mat(Color(0.15, 0.1, 0.08), 0.9)
	var red := P.mat(Color(0.8, 0.1, 0.08), 0.6)
	P.sphere(bd, 0.11, Vector3(0, 1.62, 0.04), ink)
	P.box(bd, Vector3(0.3, 0.38, 0.02), Vector3(0, 1.32, 0.04), ink)
	P.box(bd, Vector3(0.32, 0.14, 0.02), Vector3(0, 1.08, 0.04), P.mat(Color(0.2, 0.25, 0.6), 0.8))
	P.box(bd, Vector3(0.08, 0.3, 0.02), Vector3(-0.08, 0.86, 0.04), ink)
	P.box(bd, Vector3(0.08, 0.3, 0.02), Vector3(0.08, 0.86, 0.04), ink)
	P.sphere(bd, 0.09, Vector3(-0.2, 1.45, 0.06), red)
	P.sphere(bd, 0.09, Vector3(0.22, 1.55, 0.06), red)
	var top_name := "KID SALERNO"
	if not boxers.is_empty():
		top_name = String(boxers[0]["nom"]).to_upper()
	var l1 := P.label(bd, "COMBAT · SAMEDI SOIR", Vector3(0, 2.05, 0.05), 22, Color(1, 0.95, 0.85))
	l1.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l1.pixel_size = 0.004
	var l2 := P.label(bd, top_name, Vector3(0, 0.62, 0.05), 24, Color(0.6, 0.08, 0.06))
	l2.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l2.pixel_size = 0.004
	l2.outline_size = 0
	# une paire de gants qui pend au-dessus de la porte
	P.sphere(g, 0.2, Vector3(4.75, 2.6, -0.25), red).scale = Vector3(1.0, 1.2, 0.9)
	P.sphere(g, 0.2, Vector3(4.75, 2.55, 0.25), red).scale = Vector3(1.0, 1.2, 0.9)
	main._click_area(g, Vector3(4.6, 1.5, 0), Vector3(1.2, 3.0, 8.0), func(): emp.open("coups"))


func _new_boxer() -> void:
	var used := []
	for b in boxers:
		used.append(String(b["nom"]))
	var names := BOXER_NAMES.filter(func(n): return not used.has(n))
	if names.is_empty():
		return
	boxers.append({"nom": names[randi() % names.size()], "force": randi_range(2, 6), "rang": 1, "jusqu": 0})


func fight(i: int) -> void:
	if i < 0 or i >= boxers.size():
		return
	var b: Dictionary = boxers[i]
	if _day() < int(b["jusqu"]):
		return
	if int(b["rang"]) >= 5:
		_big_fight(i)
		return
	b["jusqu"] = _day() + 2
	var opp := 2.0 + int(b["rang"]) * 1.4 + randf_range(-1.5, 1.5)
	if float(b["force"]) + randf_range(-2.0, 2.0) >= opp:
		b["rang"] = int(b["rang"]) + 1
		b["force"] = int(b["force"]) + (1 if randf() < 0.5 else 0)
		var purse := 80.0 * int(b["rang"]) * _era()
		main.money += purse
		main.book("boxe", purse)
		main.show_banner("🥊 %s gagne par KO ! Il monte au rang %d (+%s de bourse)." % [b["nom"], int(b["rang"]), main._usd(purse)])
	else:
		if randf() < 0.3:
			boxers.remove_at(i)
			main.show_banner("🥊 %s est mis KO et raccroche les gants. Un nouveau gamin poussera la porte du club." % b["nom"])
			_new_boxer()
		else:
			main.show_banner("🥊 %s perd aux points. Il reviendra." % b["nom"])
	emp.refresh()


func _big_fight(i: int) -> void:
	var b: Dictionary = boxers[i]
	var purse := 3000.0 * _era()
	var bet := 8000.0 * _era()
	main._event_dialog("Le grand match de %s" % b["nom"], "Le Chicago Stadium est plein : %s affronte le champion pour le titre.\n\nLe laisser gagner : la gloire du quartier, une bourse de %s (argent propre) et de la réputation.\nLe faire perdre : tu paries contre lui, %s d'argent sale… mais il le saura, et un boxeur humilié peut parler." % [b["nom"], main._usd(purse), main._usd(bet)], [
		["Qu'il gagne", _big_choice.bind(i, true)],
		["Qu'il se couche au 6e round", _big_choice.bind(i, false)]])


func _big_choice(i: int, honest: bool) -> void:
	if i < 0 or i >= boxers.size():
		return
	var b: Dictionary = boxers[i]
	if honest:
		var purse := 3000.0 * _era()
		var won := randf() < 0.55 + float(b["force"]) * 0.03
		if won:
			main.money += purse
			main.book("boxe", purse)
			main.reputation = minf(1.5, float(main.reputation) + 0.08)
			main.headline("%s CHAMPION !" % String(b["nom"]).to_upper(), "Le gamin de Maxwell Street a battu le tenant du titre. Tout le quartier fête son héros dans les bars.")
		else:
			main.show_banner("%s perd le titre, mais avec les honneurs." % b["nom"])
	else:
		var bet := 8000.0 * _era()
		_dirty_gain(bet, "jeux")
		main.headline("COUP DE THÉÂTRE AU CHICAGO STADIUM", "%s, grand favori, s'écroule au 6e round sur un coup que personne n'a vu. Les bookmakers ont des sueurs froides." % b["nom"])
		if randf() < 0.3:
			emp.evidence = minf(100.0, float(emp.evidence) + 10.0)
			main.show_banner("%s, humilié, raconte tout à un journaliste (preuves +10)." % b["nom"])
	boxers.remove_at(i)
	_new_boxer()
	emp.refresh()


func _boxing_day(_parts: Array) -> void:
	pass


# ================================================================== L'ONGLET

func tab(c: VBoxContainer) -> void:
	c.add_child(main._lbl("Coups & activités", 22, GOLD))
	c.add_child(main._wrap("De quoi occuper tes hommes entre deux guerres : chaque coup prend un homme libre pour un jour ou deux.", 12, MUTED))
	_tab_cars(c)
	_tab_race(c)
	_tab_heist(c)
	_tab_juke(c)
	_tab_cig(c)
	_tab_gym(c)


func _row(c: VBoxContainer) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	c.add_child(r)
	return r


func _tab_cars(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🚗 Voitures volées sur commande", 18, GOLD))
	c.add_child(main._wrap("Des clients commandent un modèle précis. Ton meilleur homme libre la vole en une journée (plus elle est rare, plus c'est dur). Avec le Garage Hudson, tu maquilles et démontes sans laisser de traces.", 12, MUTED))
	for i in orders.size():
		var o: Dictionary = orders[i]
		var oi: int = i
		var r := _row(c)
		r.add_child(main._lbl("%s %s pour %s : %s (avant le jour %d)" % ["★".repeat(int(o["rare"])), o["nom"], o["client"], main._usd(float(o["prime"])), int(o["jusqu"])], 13, CREAM))
		var b = main._btn("Voler", func(): hunt(oi), 12)
		b.disabled = _free_men().is_empty()
		r.add_child(b)
	for h in hunts:
		c.add_child(main._lbl("   ⏳ Vol en cours : %s (réponse le jour %d)" % [h["o"]["nom"], int(h["jour"])], 12, MUTED))
	for i2 in stolen.size():
		var s: Dictionary = stolen[i2]
		var si: int = i2
		var r2 := _row(c)
		r2.add_child(main._lbl("✓ %s volée :" % s["nom"], 13, GREEN))
		r2.add_child(main._btn("Livrer · %s" % main._usd(float(s["prime"])), func(): sell_stolen(si, "livrer"), 12))
		r2.add_child(main._btn("Pièces détachées", func(): sell_stolen(si, "pieces"), 12))
		r2.add_child(main._btn("La garder", func(): sell_stolen(si, "garder"), 12))
		if main.rg != null:
			var lvl := int(main.rg.level)
			var dest_txt := "concession Hudson" if main.rg.concession() else "garage Kowalski"
			var bg = main._btn("→ %s : maquiller et vendre (≈ %s%s)" % [dest_txt, main._usd(float(s["prime"]) * 1.3), " ou ×2,4 en Europe" if main.rg.concession() else ""], func(): sell_stolen(si, "atelier"), 12)
			bg.disabled = lvl == 0 or not main.rg.can_take()
			if lvl == 0:
				bg.tooltip_text = "Achète d'abord le garage Kowalski (Les affaires → Voitures)."
			elif not main.rg.can_take():
				bg.tooltip_text = "L'atelier est plein (%d places) : attends qu'une voiture soit prête." % main.rg.places()
			r2.add_child(bg)


func _tab_race(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🏁 Courses clandestines sur Lake Shore Drive", 18, GOLD))
	c.add_child(main._wrap("Ton meilleur homme libre pilote une voiture du garage (récente et gonflée, elle va plus vite). Mise en argent sale, gain ×2,4. Truquer la course coûte un peu plus, aide beaucoup… et peut se savoir.", 12, MUTED))
	if _day() < next_race:
		c.add_child(main._lbl("Prochaine course le jour %d." % next_race, 13, MUTED))
		return
	for vk in race_cars():
		var v: String = vk
		var r := _row(c)
		r.add_child(main._lbl("%s (vitesse %.1f)" % [E.VEHICLES[vk]["nom"], _car_speed(vk)], 13, CREAM))
		for bi in 3:
			var b_i: int = bi
			r.add_child(main._btn_s("Miser %s" % main._usd([200.0, 600.0, 1500.0][bi] * _era()), func(): race(v, b_i, false), 12))
		r.add_child(main._btn_s("Truquer + miser %s" % main._usd(900.0 * _era()), func(): race(v, 1, true), 12))


func _tab_heist(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("💰 Braquages préparés", 18, GOLD))
	if heist.is_empty():
		if _day() < heist_cd:
			c.add_child(main._lbl("Ça chauffe encore : prochain projet possible le jour %d." % heist_cd, 13, MUTED))
			return
		c.add_child(main._wrap("Choisis une cible, prépare le coup étape par étape (une étape par jour), puis frappe.", 12, MUTED))
		for id in HEISTS:
			var hid: String = id
			var h: Dictionary = HEISTS[id]
			if h.has("annee") and not main._after(int(h["annee"][0]), int(h["annee"][1]), int(h["annee"][2])):
				continue
			var r := _row(c)
			r.add_child(main._btn("Préparer : %s (butin ~%s, %d hommes)" % [h["nom"], main._usd(float(h["butin"]) * _era()), int(h["hommes"])], func(): start_heist(hid), 13))
			r.add_child(main._lbl(String(h["info"]), 11, MUTED))
		return
	var hh: Dictionary = HEISTS[heist["id"]]
	c.add_child(main._lbl("Projet : %s — réussite estimée %d %%" % [hh["nom"], int(heist_chance() * 100)], 15, CREAM))
	for p in PREP:
		var pid: String = p[0]
		var done: bool = Array(heist["prep"]).has(pid)
		var r2 := _row(c)
		r2.add_child(main._lbl(("✓ " if done else "• ") + String(p[1]), 13, GREEN if done else CREAM))
		if not done:
			var cost: float = float({"perceur": 600.0, "plans": 900.0}.get(pid, 0.0)) * _era()
			var b = main._btn_s(("Faire · %s" % main._usd(cost)) if cost > 0.0 else "Faire", func(): prep_step(pid), 12)
			b.disabled = _day() < int(heist["pret_le"])
			r2.add_child(b)
	if _day() < int(heist["pret_le"]):
		c.add_child(main._lbl("Prochaine étape possible demain.", 12, MUTED))
	var lb = main._btn("🔫 Lancer le braquage (%d hommes libres)" % int(hh["hommes"]), launch_heist, 15)
	lb.disabled = _free_men().size() < int(hh["hommes"])
	c.add_child(lb)


func _tab_juke(c: VBoxContainer) -> void:
	if not juke_on():
		return
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🎵 Juke-box%s dans les bars de la ville" % (" et flippers" if _year() >= 1947 else ""), 18, GOLD))
	c.add_child(main._wrap("Les %d bars indépendants de Chicago : chaque bar équipé de tes machines te rapporte %s par jour. Un concurrent place les siennes et te prend des bars." % [JUKE_TOTAL, main._usd(juke_gain())], 12, MUTED))
	c.add_child(main._lbl("Tes machines : %d bars · concurrent : %d · libres : %d" % [juke_bars, juke_rival, JUKE_TOTAL - juke_bars - juke_rival], 14, CREAM))
	var r := _row(c)
	var full := juke_bars + juke_rival >= JUKE_TOTAL
	var b1 = main._btn_s("Placer gentiment · %s" % main._usd(120.0 * _era()), func(): place_juke(false), 12)
	b1.disabled = full
	r.add_child(b1)
	r.add_child(main._btn_s("Placer « avec insistance » · %s" % main._usd(40.0 * _era()) if not full else "Reprendre les bars du concurrent", func(): place_juke(true), 12))


func _tab_cig(c: VBoxContainer) -> void:
	if not cig_on():
		return
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🚬 Contrebande de cigarettes", 18, GOLD))
	c.add_child(main._wrap("Les taxes sur le tabac changent d'un État à l'autre : un camion acheté dans le Sud se revend bien plus cher au Nord. Une escorte divise par deux le risque de saisie. Revends la cargaison en gros dès l'arrivée, ou range-la à l'entrepôt : le bar de Joe's (8 cartouches/jour) et le Salon Rouge (6, 50 % plus cher) l'écoulent au détail, plus cher.", 12, MUTED))
	var er := _row(c)
	var cb := CheckBox.new()
	cb.text = "Avec escorte (un homme libre)"
	cb.button_pressed = cig_escort
	cb.toggled.connect(func(v): cig_escort = v)
	er.add_child(cb)
	er.add_child(main._lbl("Stock à l'entrepôt : %d cartouches (~%s pièce)" % [cig_stock, main._usd(cig_value)], 13, CREAM))
	for rk in ROUTES:
		var rr: String = rk
		var rd: Array = ROUTES[rk]
		var r := _row(c)
		r.add_child(main._lbl("%s : %s → ~%s · risque %d %%" % [rd[0], main._usd(float(rd[1]) * _era()), main._usd(float(rd[1]) * _era() * (1.0 + float(rd[2]))), int(float(rd[3]) * 100)], 13, CREAM))
		if _day() < int(route_cd.get(rk, 0)):
			r.add_child(main._lbl("de retour le jour %d" % int(route_cd[rk]), 12, MUTED))
			continue
		r.add_child(main._btn("Revendre en gros", func(): run_route(rr, cig_escort, false), 12))
		var sb = main._btn("Stocker à l'entrepôt", func(): run_route(rr, cig_escort, true), 12)
		sb.disabled = not main.warehouse_owned
		r.add_child(sb)


func _tab_gym(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🥊 Le club de boxe", 18, GOLD))
	if not gym:
		c.add_child(main._wrap("Une salle de boxe de Maxwell Street est à vendre. Fais monter de jeunes boxeurs de combat en combat ; au rang 5, le grand match : gloire ou combine.", 12, MUTED))
		var b = main._btn("Racheter le club · %s (argent propre)" % main._usd(gym_price()), buy_gym, 14)
		b.disabled = main.money < gym_price()
		c.add_child(b)
		return
	for i in boxers.size():
		var bx: Dictionary = boxers[i]
		var bi: int = i
		var r := _row(c)
		r.add_child(main._lbl("%s · force %d · rang %d / 5" % [bx["nom"], int(bx["force"]), int(bx["rang"])], 13, CREAM))
		if _day() < int(bx["jusqu"]):
			r.add_child(main._lbl("récupère jusqu'au jour %d" % int(bx["jusqu"]), 12, MUTED))
		else:
			r.add_child(main._btn("LE GRAND MATCH" if int(bx["rang"]) >= 5 else "Combat", func(): fight(bi), 12))


# ================================================================== SAUVEGARDE

func save_data() -> Dictionary:
	return {"busy": busy, "orders": orders, "hunts": hunts, "stolen": stolen, "next_orders": next_orders, "next_race": next_race, "heist": heist, "heist_cd": heist_cd,
		"juke": juke_bars, "juke_rival": juke_rival, "route_cd": route_cd, "runs": runs, "cig": cig_stock, "cig_v": cig_value, "gym": gym, "boxers": boxers}


func load_data(d: Dictionary) -> void:
	busy = {}
	var bd = d.get("busy", {})
	if typeof(bd) == TYPE_DICTIONARY:
		for k in bd:
			busy[int(k)] = int(bd[k])
	orders = _arr(d.get("orders", []))
	hunts = _arr(d.get("hunts", []))
	stolen = _arr(d.get("stolen", []))
	next_orders = int(d.get("next_orders", 0))
	next_race = int(d.get("next_race", 0))
	var hd = d.get("heist", {})
	heist = hd if typeof(hd) == TYPE_DICTIONARY and (hd.is_empty() or HEISTS.has(String(hd.get("id", "")))) else {}
	heist_cd = int(d.get("heist_cd", 0))
	juke_bars = int(d.get("juke", 0))
	juke_rival = int(d.get("juke_rival", 0))
	route_cd = {}
	var rc = d.get("route_cd", {})
	if typeof(rc) == TYPE_DICTIONARY:
		for k2 in rc:
			route_cd[String(k2)] = int(rc[k2])
	runs = _arr(d.get("runs", []))
	cig_stock = int(d.get("cig", 0))
	cig_value = float(d.get("cig_v", 0.0))
	gym = bool(d.get("gym", false))
	boxers = _arr(d.get("boxers", []))
	build_gym()

func _arr(v) -> Array:
	var out := []
	if typeof(v) == TYPE_ARRAY:
		for x in v:
			if typeof(x) == TYPE_DICTIONARY:
				out.append(x)
	return out
