extends Node
## Le négoce européen et la pègre d'outre-Atlantique :
## clients réguliers en Europe, le cargo de la famille (Liberty Ship), les montres suisses en contrebande,
## les produits de luxe pour les bars, les ventes aux enchères de Genève, la société écran du plan Marshall,
## les élections italiennes de 1948 (les faveurs siciliennes) et les syndicats de dockers de Marseille et Naples.

const EUR := preload("res://scripts/europe.gd")
const APG := preload("res://scripts/apres_guerre.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const CLIENTS := {
	"naples":    ["Don Gennaro, grossiste de la Sanità", "La veuve Esposito, marché de Porta Nolana"],
	"marseille": ["Les frères Santucci, quai de Rive-Neuve", "Monsieur Paul, bar du Panier"],
	"breme":     ["Herr Becker, marché noir du port", "Frau Lindqvist, épicerie fine du Schnoor"],
	"berlin":    ["Le « Baron » du Tiergarten", "Kurt, marché noir de l'Alexanderplatz"],
}
const SHIP_PRICE := 90000.0
const SHIP_UPKEEP := 180.0
const SHIP_NAME := "SS Santa Rosalia"
const WATCH_CHF := 8000.0          # un lot de 100 montres, à Genève
const WATCH_USD := 4200.0          # revendu aux bijoutiers de la 47e rue (avant l'inflation)
const WATCH_ROUTES := {
	"valise":  {"nom": "Un passeur et sa valise", "max": 1, "jours": 4, "risque": 0.12, "frais": 150.0},
	"clipper": {"nom": "La soute du Clipper", "max": 4, "jours": 2, "risque": 0.07, "frais": 300.0},
	"cargo":   {"nom": "La cale du Santa Rosalia", "max": 25, "jours": 7, "risque": 0.05, "frais": 0.0},
}
const LUX := {
	"parfum":    {"nom": "Parfums de Paris (caisse)", "achat": 600.0, "vente": 950.0},
	"champagne": {"nom": "Champagne de Reims (50 bouteilles)", "achat": 500.0, "vente": 820.0},
	"scotch":    {"nom": "Scotch de Glasgow (50 bouteilles)", "achat": 420.0, "vente": 700.0},
}
const DOCKS := {
	"marseille": {"nom": "Les dockers de la Joliette (Marseille)", "prix": 14000.0, "jour": 120.0},
	"naples":    {"nom": "Les dockers du port de Naples", "prix": 11000.0, "jour": 100.0},
}
const DC_LEVELS := [[5000.0, "une enveloppe"], [15000.0, "une valise"], [35000.0, "une malle entière"]]
const FRONT_PRICE := 12000.0

var main
var emp
# clients réguliers
var rep := 50.0
var offers: Array = []          # {client, dest, good, lots, semaines, prix, expire}
var contracts: Array = []       # {client, dest, good, lots, left, next, prix, missed}
var offer_cd := 0
var auto_buy := true
var pay_chf := false
var contracts_earned := 0.0
# le cargo
var ship := false
# montres
var w_lots := 1
var w_route := "valise"
var watch_runs: Array = []      # {lots, jour, route}
var watch_earned := 0.0
# luxe
var lux := {}                   # bien -> lots en cave
var lux_sel := {}
var lux_runs: Array = []        # {goods, jour}
var lux_earned := 0.0
# enchères
var auctions: Array = []        # {id, jour, shill}
var sold_art: Array = []
var art_earned := 0.0
# Marshall
var front := false
var surfact := false
# Italie 1948
var dc_level := 0
var dc_done := false
var favors := 0
var escort_until := 0
# dockers
var docks: Array = []


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _y() -> float:
	var d: Array = main.cal_date()
	return float(d[0]) + (float(d[1]) - 1.0) / 12.0


func _eur():
	return main.eur


func _em() -> float:
	return float(main.era_price_mult())


func _pay(v: float) -> bool:
	if main.dirty_cash() < v:
		main.show_banner("Il faut %s d'argent sale." % main._usd(v))
		return false
	main.pay_dirty(v)
	main.book("europe", -v)
	return true


func _dirty_gain(v: float, cat := "europe") -> void:
	main.money += v
	main.book(cat, v)
	emp.dirty_income(v)


func escorted() -> bool:
	return _day() < escort_until


func sicily() -> bool:
	# la Sicile doit un service depuis les élections de 1948
	return dc_done and dc_level > 0


## risque de saisie en Europe, multiplié selon les dockers payés et l'escorte sicilienne
func risk_mult(dest: String) -> float:
	var m := 1.0
	if docks.has(dest):
		m *= 0.4
	if escorted():
		m *= 0.5
	return m


func no_cut(dest: String) -> bool:
	return docks.has(dest)


func prestige() -> int:
	var n := 0
	for g in lux:
		n += int(lux[g])
	return 5 if n > 0 else 0


func respect_bonus() -> float:
	return 3.0 * docks.size()


# ================================================================== LA JOURNÉE

func on_day() -> String:
	var out: Array = []
	var e = _eur()
	var y := _y()
	# le cargo et les dockers coûtent tous les jours
	var upkeep := 0.0
	if ship:
		upkeep += SHIP_UPKEEP * _em()
	for dk in docks:
		upkeep += float(DOCKS[dk]["jour"]) * _em()
	if upkeep > 0.0:
		main.pay_dirty_first(upkeep)
		main.book("europe", -upkeep)
	# offres de clients réguliers
	for o in offers.duplicate():
		if _day() >= int(o["expire"]):
			offers.erase(o)
	if e != null and bool(e.exp_wh) and y >= 1945.4 and offers.size() < 2 and _day() >= offer_cd:
		_new_offer()
		offer_cd = _day() + randi_range(6, 12) * (2 if rep < 30.0 else 1)
	# livraisons des contrats
	for ct in contracts.duplicate():
		if _day() >= int(ct["next"]):
			var t := _deliver(ct)
			if t != "":
				out.append(t)
	# montres
	for wr in watch_runs.duplicate():
		if _day() >= int(wr["jour"]):
			watch_runs.erase(wr)
			out.append(_watch_arrive(wr))
	# luxe : arrivées puis consommation dans les bars
	for lr in lux_runs.duplicate():
		if _day() >= int(lr["jour"]):
			lux_runs.erase(lr)
			if randf() < 0.05 * (0.4 if bool(lr.get("ship", ship)) else 1.0):
				if main.bribes != null:
					var val := 0.0
					for g0 in lr["goods"]:
						val += float(LUX[g0]["vente"]) * _em() * int(lr["goods"][g0])
					main.bribes.customs("du port de New York", val, _lux_in.bind(lr), _lux_seized)
				else:
					_lux_seized()
			else:
				_lux_in(lr)
	var lg := 0.0
	for g2 in lux:
		if int(lux[g2]) > 0:
			lux[g2] = int(lux[g2]) - 1
			lg += float(LUX[g2]["vente"]) * _em() * randf_range(0.9, 1.1)
	if lg > 0.0:
		_dirty_gain(lg, "bars")
		lux_earned += lg
		out.append("luxe européen %s" % main._usd(lg))
	# enchères à Genève
	for au in auctions.duplicate():
		if _day() >= int(au["jour"]):
			auctions.erase(au)
			_auction_result(au)
	# les élections italiennes du 18 avril 1948
	if not dc_done and y >= 1948.3:
		dc_done = true
		if dc_level > 0:
			favors = dc_level
			main.headline("LA DÉMOCRATIE CHRÉTIENNE REMPORTE LES ÉLECTIONS ITALIENNES", "Les communistes sont battus. En Sicile, les amis des amis ont fait voter les villages : on y garde le souvenir d'un généreux donateur de Chicago (%d service(s) à demander)." % favors)
		else:
			main.headline("LA DÉMOCRATIE CHRÉTIENNE REMPORTE LES ÉLECTIONS ITALIENNES", "Les communistes sont battus, avec l'aide discrète de Washington.")
	if not out.is_empty() or not watch_runs.is_empty():
		if emp.has_method("_show_missions"):
			emp._show_missions()
	return ", ".join(out)


# ================================================================== CLIENTS RÉGULIERS

func _new_offer() -> void:
	var e = _eur()
	var dests: Array = []
	for d in CLIENTS:
		if e.dest_open(d):
			dests.append(d)
	var goods: Array = []
	for g in EUR.GOODS:
		if e.good_open(g):
			goods.append(g)
	if dests.is_empty() or goods.is_empty():
		return
	var d: String = dests[randi() % dests.size()]
	var g: String = goods[randi() % goods.size()]
	var price := float(EUR.GOODS[g]["vente"]) * float(EUR.DESTS[d]["mult"]) * float(e.good_mult(g)) * (0.85 + rep / 250.0)
	offers.append({"client": CLIENTS[d][randi() % 2], "dest": d, "good": g, "lots": randi_range(2, 5), "semaines": randi_range(6, 10), "prix": snappedf(price, 5.0), "expire": _day() + 6})


func accept(i: int) -> void:
	if i < 0 or i >= offers.size():
		return
	var o: Dictionary = offers[i]
	offers.remove_at(i)
	contracts.append({"client": o["client"], "dest": o["dest"], "good": o["good"], "lots": o["lots"], "left": o["semaines"], "next": _day() + 7, "prix": o["prix"], "missed": 0})
	main.show_banner("Marché conclu avec %s : %d lots de %s chaque semaine." % [o["client"], int(o["lots"]), _gname(String(o["good"]))])
	emp.refresh()


func refuse(i: int) -> void:
	if i >= 0 and i < offers.size():
		offers.remove_at(i)
		emp.refresh()


func cancel(i: int) -> void:
	if i < 0 or i >= contracts.size():
		return
	contracts.remove_at(i)
	rep = maxf(0.0, rep - 15.0)
	main.show_banner("Tu romps le contrat. En Europe, on parle vite : réputation −15.")
	emp.refresh()


func _gname(g: String) -> String:
	return String(EUR.GOODS[g]["nom"]).split(" (")[0].to_lower()


func _deliver(ct: Dictionary) -> String:
	var e = _eur()
	ct["next"] = _day() + 7
	var g: String = ct["good"]
	var need := int(ct["lots"])
	var have := int(e.exp_stock.get(g, 0))
	if have < need and auto_buy:
		var miss := need - have
		var cost: float = float(e.stock_price(g)) * 1.2 * miss
		if float(main.money) + float(main.dirty_cash()) >= cost:
			main.pay_dirty_first(cost)
			main.book("europe", -cost)
			e.exp_stock[g] = have + miss
			have = need
	if have < need:
		ct["missed"] = int(ct["missed"]) + 1
		rep = maxf(0.0, rep - 12.0)
		if int(ct["missed"]) >= 2:
			contracts.erase(ct)
			rep = maxf(0.0, rep - 10.0)
			main.show_banner("%s rompt le contrat après deux livraisons manquées. Réputation en chute." % ct["client"])
		else:
			main.show_banner("Livraison manquée pour %s : il manque des lots de %s au hangar EU Export. Réputation −12." % [ct["client"], _gname(g)])
		return ""
	e.exp_stock[g] = have - need
	e._fill_crates()
	var transport := 0.0 if ship else 40.0 * need * _em()
	var v := float(ct["prix"]) * need - transport
	ct["left"] = int(ct["left"]) - 1
	if randf() < 0.04 * risk_mult(String(ct["dest"])):
		rep = maxf(0.0, rep - 4.0)
		main.show_banner("La livraison pour %s a été saisie sur les quais. Le client patiente, mais il n'aime pas ça." % ct["client"])
	else:
		if pay_chf and bool(e.account):
			e.chf = float(e.chf) + v * float(e.rate())
		else:
			_dirty_gain(v)
		contracts_earned += v
		rep = minf(100.0, rep + (3.0 if docks.has(String(ct["dest"])) else 2.0))
	if int(ct["left"]) <= 0:
		contracts.erase(ct)
		rep = minf(100.0, rep + 5.0)
		main.show_banner("Contrat honoré jusqu'au bout avec %s : réputation +5." % ct["client"])
	return "livraison %s" % String(EUR.DESTS[ct["dest"]]["nom"]).split(" (")[0]


# ================================================================== LE CARGO

func buy_ship() -> void:
	if ship or _y() < 1946.0 or not _pay(SHIP_PRICE):
		return
	ship = true
	main.headline("UN LIBERTY SHIP DU SURPLUS CHANGE DE MAINS", "Le %s, ancien transport de troupes, est racheté par une société panaméenne pour faire « du commerce de fruits » entre New York et la Méditerranée." % SHIP_NAME)
	emp.refresh()


func _ship_seized() -> void:
	ship = false
	emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
	main.headline("UN CARGO PANAMÉEN SAISI À NEW YORK", "Les douaniers ont trouvé une double cale sur le %s. Le navire est confisqué ; son armateur reste introuvable." % SHIP_NAME)


# ================================================================== MONTRES SUISSES

func watch_routes() -> Array:
	var r: Array = ["valise"]
	if _eur() != null and bool(_eur().clipper):
		r.append("clipper")
	if ship:
		r.append("cargo")
	return r


func set_w(what: String, v) -> void:
	if what == "route":
		w_route = String(v)
	else:
		w_lots = clampi(w_lots + int(v), 1, int(WATCH_ROUTES[w_route]["max"]))
	w_lots = clampi(w_lots, 1, int(WATCH_ROUTES[w_route]["max"]))
	emp.refresh()


func watch_cost_chf() -> float:
	return WATCH_CHF * w_lots


func send_watches() -> void:
	var e = _eur()
	if e == null or not bool(e.account) or _y() < 1946.0 or not watch_routes().has(w_route):
		return
	var rt: Dictionary = WATCH_ROUTES[w_route]
	var chf_cost := watch_cost_chf()
	var fee := float(rt["frais"]) * _em()
	if float(e.chf) < chf_cost or main.dirty_cash() < fee:
		main.show_banner("Il faut %s CHF sur le compte et %s pour le transport." % [e._chf(chf_cost), main._usd(fee)])
		return
	e.chf = float(e.chf) - chf_cost
	if fee > 0.0:
		_pay(fee)
	watch_runs.append({"lots": w_lots, "jour": _day() + int(rt["jours"]), "route": w_route})
	main.show_banner("%d montres suisses quittent Genève : %s." % [w_lots * 100, String(rt["nom"]).to_lower()])
	if emp.has_method("_show_missions"):
		emp._show_missions()
	emp.refresh()


func _watches_on_way() -> int:
	var n := 0
	for wr in watch_runs:
		n += int(wr["lots"]) * 100
	return n


func _watch_arrive(wr: Dictionary) -> String:
	var rt: Dictionary = WATCH_ROUTES[wr["route"]]
	if String(wr["route"]) == "cargo" and randf() < 0.025:
		_ship_seized()
		return ""
	if randf() < float(rt["risque"]):
		emp.evidence = minf(100.0, float(emp.evidence) + 3.0)
		main.show_banner("Les douaniers d'Idlewild ont trouvé les montres : %d pièces saisies." % (int(wr["lots"]) * 100))
		return ""
	var e = _eur()
	if e != null and bool(e.exp_wh):
		# elles arrivent à l'entrepôt EU Export : à vendre par 1, 10 ou 100, ou à offrir
		e.watches = int(e.watches) + int(wr["lots"]) * 100
		main.show_banner("%d montres suisses arrivées à l'entrepôt EU Export (%d en stock)." % [int(wr["lots"]) * 100, int(e.watches)])
		return "%d montres à l'entrepôt" % (int(wr["lots"]) * 100)
	var v := WATCH_USD * int(wr["lots"]) * _em() * randf_range(0.9, 1.1)
	_dirty_gain(v)
	watch_earned += v
	main.show_banner("%d montres suisses écoulées chez les bijoutiers de la 47e rue : +%s." % [int(wr["lots"]) * 100, main._usd(v)])
	return "montres %s" % main._usd(v)


# ================================================================== LUXE EUROPÉEN

func lux_adj(g: String, d: int) -> void:
	lux_sel[g] = clampi(int(lux_sel.get(g, 0)) + d, 0, 15)
	emp.refresh()


func lux_cost() -> float:
	var c := 0.0
	var n := 0
	for g in lux_sel:
		c += float(LUX[g]["achat"]) * int(lux_sel[g])
		n += int(lux_sel[g])
	return (c + (0.0 if _ship_avail() else 60.0 * n)) * _em()


## le cargo est à quai et disponible (il ne fait qu'un voyage à la fois)
func _ship_avail() -> bool:
	return ship and (main.eur == null or main.eur.ship_free())


func order_lux() -> void:
	var n := 0
	for g in lux_sel:
		n += int(lux_sel[g])
	if n <= 0 or _y() < 1945.6 or not _pay(lux_cost()):
		return
	var by_ship := _ship_avail()
	lux_runs.append({"goods": lux_sel.duplicate(), "jour": _day() + (7 if by_ship else 6), "ship": by_ship})
	if by_ship and main.eur != null:
		main.eur.ship_back = _day() + 14             # traversée aller-retour
	lux_sel = {}
	main.show_banner("Commande passée au Havre : la marchandise traverse l'Atlantique.")
	if emp.has_method("_show_missions"):
		emp._show_missions()
	emp.refresh()


# ================================================================== ENCHÈRES DE GENÈVE

func auction(id: String, shill: bool) -> void:
	var a = main.apg
	if a == null or not a.art.has(id) or _y() < 1947.0:
		return
	var e = _eur()
	var shill_usd := 0.0
	if shill:
		shill_usd = float(APG.ART[id]["chf"]) / float(e.rate()) * 0.5 * _em()
		if not _pay(shill_usd):
			return
	auctions.append({"id": id, "jour": _day() + 5, "shill": shill_usd, "douteux": String(a.art[id]) == "douteux"})
	a.art.erase(id)
	main.show_banner("« %s » part pour la salle des ventes Moser, à Genève. Vente dans 5 jours." % APG.ART[id]["nom"])
	emp.refresh()


func in_auction(id: String) -> bool:
	for au in auctions:
		if String(au["id"]) == id:
			return true
	return false


func _auction_result(au: Dictionary) -> void:
	var a = main.apg
	var e = _eur()
	var id: String = au["id"]
	sold_art.append(id)
	if bool(au["douteux"]) and randf() < 0.4:
		emp.evidence = minf(100.0, float(emp.evidence) + 6.0)
		main.headline("SCANDALE À LA SALLE DES VENTES DE GENÈVE", "Un expert a reconnu « %s », volé pendant la guerre. La toile est saisie avant le premier coup de marteau ; son vendeur, une société de Chicago, est cité." % APG.ART[id]["nom"])
		return
	var y := _y()
	var chf_price: float = float(APG.ART[id]["chf"]) * randf_range(1.15, 1.6) * (1.0 + maxf(0.0, y - 1946.0) * 0.04)
	var usd: float = chf_price / float(e.rate()) * _em() + float(au["shill"]) * 0.9
	main.money += usd
	main.book("europe", usd)
	if main.com != null:
		main.com.declare(usd)
	art_earned += usd
	main.show_banner("Adjugé ! « %s » vendu à Genève : %s, en argent propre et déclarable." % [APG.ART[id]["nom"], main._usd(usd)])


# ================================================================== MARSHALL, ITALIE 1948, DOCKERS

func buy_front() -> void:
	if front or _y() < 1948.0 or not _pay(FRONT_PRICE):
		return
	front = true
	main.show_banner("La Società Generale Ricostruzioni ouvre ses bureaux à Rome : deux chantiers de plus s'ouvrent à toi.")
	emp.refresh()


func toggle(what: String) -> void:
	match what:
		"surfact":
			surfact = not surfact
		"auto":
			auto_buy = not auto_buy
		"chf":
			pay_chf = not pay_chf
	emp.refresh()


func _cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


func dc_window() -> bool:
	var y := _y()
	return y >= 1947.9 and y < 1948.3


func fund_dc(level: int) -> void:
	if not dc_window() or level <= dc_level or level > DC_LEVELS.size():
		return
	var already := 0.0 if dc_level == 0 else float(DC_LEVELS[dc_level - 1][0])
	if not _pay(float(DC_LEVELS[level - 1][0]) - already):
		return
	dc_level = level
	main.show_banner("%s part pour Palerme, à l'attention des comités de la Démocratie chrétienne. La CIA fait la même chose, de son côté." % _cap(String(DC_LEVELS[level - 1][1])))
	emp.refresh()


func use_favor(what: String) -> void:
	if favors <= 0:
		return
	match what:
		"escorte":
			escort_until = maxi(escort_until, _day()) + 45
			main.show_banner("Palerme donne sa parole : pendant 45 jours, tes envois en Europe sont sous protection (risque divisé par deux).")
		"zips":
			var names := ["Turiddu", "Calogero", "Gaetano", "Saro", "Nino", "Vincenzo"]
			for i in 3:
				var m: Dictionary = emp._random_man(randi_range(6, 8))
				m["nom"] = "%s « le Zip » %s" % [names[randi() % names.size()], ["Russo", "Lombardo", "Messina", "Caruso", "Ferrara"][randi() % 5]]
				m["loyaute"] = randf_range(85.0, 95.0)
				emp.men.append(m)
			main.show_banner("Trois jeunes Siciliens débarquent à New York, offerts par Palerme. Ils ne parlent ni anglais ni à la police.")
		"temoin":
			emp.evidence = maxf(0.0, float(emp.evidence) - 12.0)
			main.show_banner("Un témoin du dossier fédéral, d'origine sicilienne, rentre « voir sa mère » au village. Il ne se souvient plus de rien. Dossier −12.")
		_:
			return
	favors -= 1
	emp.refresh()


func buy_docks(d: String) -> void:
	if docks.has(d) or _y() < 1945.6 or not _pay(float(DOCKS[d]["prix"]) * _em()):
		return
	docks.append(d)
	main.show_banner("%s travaillent maintenant pour toi : les caisses passent sans être ouvertes." % DOCKS[d]["nom"])
	emp.refresh()


# ================================================================== MISSIONS EN COURS

func mission_lines() -> Array:
	var out: Array = []
	var e = _eur()
	for ct in contracts:
		out.append("Contrat %s · %d lots de %s · prochaine livraison jour %d (%d restantes)" % [String(ct["client"]).split(",")[0], int(ct["lots"]), _gname(String(ct["good"])), int(ct["next"]), int(ct["left"])])
	for wr in watch_runs:
		out.append("Montres suisses · %d pièces · %s" % [int(wr["lots"]) * 100, main.arrive_txt(int(wr["jour"]))])
	for lr in lux_runs:
		out.append("Luxe européen en mer · %s" % main.arrive_txt(int(lr["jour"])))
	for au in auctions:
		out.append("Vente aux enchères à Genève · jour %d" % int(au["jour"]))
	if e == null:
		return out
	return out


# ================================================================== ONGLETS

func _row(c: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	c.add_child(r)
	return r


func _sec(c: VBoxContainer, title: String, info: String) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl(title, 17, GOLD))
	c.add_child(main._wrap(info, 12, MUTED))


func tab_negoce(c: VBoxContainer) -> void:
	var e = _eur()
	var y := _y()
	c.add_child(main._lbl("🚢 Le négoce transatlantique", 20, GOLD))
	if e == null:
		return
	# clients réguliers
	_sec(c, "🤝 Les clients réguliers (dès mi-1945)", "Des grossistes de Naples, Marseille, Brême ou Berlin veulent être livrés chaque semaine depuis le hangar EU Export. Un revenu stable, mais une livraison manquée coûte de la réputation, et deux de suite font perdre le client. Ta réputation (%d/100) fixe les prix proposés. Contrats déjà payés : %s." % [int(rep), main._usd(contracts_earned)])
	if not bool(e.exp_wh):
		c.add_child(main._lbl("Il faut le hangar « EU Export Limited Inc. » (onglet Colis & EU Export).", 12, MUTED))
	else:
		var ro := _row(c)
		ro.add_child(main._btn(("✓ " if auto_buy else "") + "Acheter ce qui manque en gros (+20 %)", func(): toggle("auto"), 12))
		if bool(e.account):
			ro.add_child(main._btn(("✓ " if pay_chf else "") + "Paiement sur le compte suisse", func(): toggle("chf"), 12))
		if offers.is_empty():
			c.add_child(main._lbl("Aucune offre pour l'instant." if y >= 1945.4 else "Les ports européens rouvrent à mi-1945.", 12, MUTED))
		for i in offers.size():
			var o: Dictionary = offers[i]
			var ii: int = i
			var r := _row(c)
			r.add_child(main._fixed(main._wrap("%s (%s) : %d lots de %s par semaine pendant %d semaines, %s le lot" % [o["client"], String(EUR.DESTS[o["dest"]]["nom"]).split(" (")[0], int(o["lots"]), _gname(String(o["good"])), int(o["semaines"]), main._usd(float(o["prix"]))], 12, CREAM), 520))
			r.add_child(main._btn("Accepter", func(): accept(ii), 12))
			r.add_child(main._btn("Refuser", func(): refuse(ii), 12))
		for j in contracts.size():
			var ct: Dictionary = contracts[j]
			var jj: int = j
			var r2 := _row(c)
			r2.add_child(main._fixed(main._lbl("✓ %s · %d lots de %s · %s le lot · %d semaines restantes · en stock : %d" % [String(ct["client"]).split(",")[0], int(ct["lots"]), _gname(String(ct["good"])), main._usd(float(ct["prix"])), int(ct["left"]), int(e.exp_stock.get(ct["good"], 0))], 12, GREEN), 560))
			r2.add_child(main._btn("Rompre (réputation −15)", func(): cancel(jj), 11))
	# le cargo
	_sec(c, "⚓ Le cargo de la famille : le %s (dès 1946)" % SHIP_NAME, "Un Liberty Ship du surplus, racheté par une société panaméenne. Il remplace les convois de l'armée pour les colis (sans la part du sergent, et deux fois moins de fouilles), livre les clients réguliers sans frais de transport, rapporte le luxe européen gratuitement et peut cacher 2 500 montres dans une double cale. Entretien : %s par jour. Mais si les douaniers trouvent la double cale, le navire est confisqué." % main._usd(SHIP_UPKEEP * _em()))
	if ship:
		c.add_child(main._lbl("✓ Le %s fait la navette New York – Méditerranée." % SHIP_NAME, 13, GREEN))
	else:
		var bs = main._btn("Racheter le navire · %s sale" % main._usd(SHIP_PRICE), func(): buy_ship(), 13)
		bs.disabled = y < 1946.0 or main.dirty_cash() < SHIP_PRICE
		c.add_child(bs)
	# montres
	_sec(c, "⌚ Les montres suisses (dès 1946)", "Achetées en francs suisses à Genève, sans les droits de douane américains, puis revendues aux bijoutiers de la 47e rue à New York : environ %s le lot de 100 contre %s CHF à l'achat. Déjà écoulé : %s. Avec l'entrepôt EU Export, elles y arrivent : à vendre par 1, 10 ou 100, à offrir au maire lors d'un dîner à la villa, ou à glisser dans une enveloppe." % [main._usd(WATCH_USD * _em()), e._chf(WATCH_CHF), main._usd(watch_earned)])
	# le stock de l'entrepôt EU Export : vendre, ou garder pour offrir
	if bool(e.exp_wh):
		if int(e.watches) > 0:
			e._watch_panel(c)
		else:
			c.add_child(main._lbl("⌚ Aucune montre en stock à l'entrepôt EU Export%s." % ((" · %d en route" % (_watches_on_way())) if _watches_on_way() > 0 else ""), 12, MUTED))
	if not bool(e.account):
		c.add_child(main._lbl("Il faut un compte en Suisse.", 12, MUTED))
	elif y < 1946.0:
		c.add_child(main._lbl("🔒 dès 1946", 12, MUTED))
	else:
		if not watch_routes().has(w_route):
			w_route = "valise"
		var rr := _row(c)
		for rt in watch_routes():
			var rk: String = rt
			var wd: Dictionary = WATCH_ROUTES[rt]
			rr.add_child(main._btn(("✓ " if w_route == rt else "") + "%s (%d j, %d %%, max %d)" % [wd["nom"], int(wd["jours"]), int(float(wd["risque"]) * 100), int(wd["max"])], func(): set_w("route", rk), 12))
		var rw := _row(c)
		rw.add_child(main._lbl("Lots de 100 montres :", 13, CREAM))
		rw.add_child(main._btn("−", func(): set_w("lots", -1), 12))
		rw.add_child(main._fixed(main._lbl(str(w_lots), 14, GOLD), 26))
		rw.add_child(main._btn("+", func(): set_w("lots", 1), 12))
		var fee := float(WATCH_ROUTES[w_route]["frais"]) * _em()
		var bw = main._btn_s("Acheter et expédier · %s CHF + %s" % [e._chf(watch_cost_chf()), main._usd(fee)], func(): send_watches(), 13)
		bw.disabled = float(e.chf) < watch_cost_chf() or main.dirty_cash() < fee
		rw.add_child(bw)
	# luxe
	var stock_txt: Array = []
	for g in LUX:
		stock_txt.append("%s %d" % [String(LUX[g]["nom"]).split(" ")[0].to_lower(), int(lux.get(g, 0))])
	_sec(c, "🥂 Le luxe européen pour tes bars (dès mi-1945)", "Parfums, champagne et scotch achetés en Europe sans passer par les importateurs officiels, servis à Joe's et au Salon Rouge. Chaque jour, un lot de chaque produit en cave est vendu (prestige +5 tant qu'il en reste). Fret : 60 $ le lot, gratuit avec le cargo. Déjà vendu : %s. En cave : %s." % [main._usd(lux_earned), ", ".join(stock_txt)])
	if y >= 1945.6:
		for g2 in LUX:
			var gg: String = g2
			var rl := _row(c)
			rl.add_child(main._fixed(main._lbl(String(LUX[g2]["nom"]), 13, CREAM), 260))
			rl.add_child(main._fixed(main._lbl("achat %s · vente ≈ %s" % [main._usd(float(LUX[g2]["achat"]) * _em()), main._usd(float(LUX[g2]["vente"]) * _em())], 12, MUTED), 220))
			rl.add_child(main._btn("−", func(): lux_adj(gg, -1), 12))
			rl.add_child(main._fixed(main._lbl(str(int(lux_sel.get(g2, 0))), 14, GOLD), 26))
			rl.add_child(main._btn("+", func(): lux_adj(gg, 1), 12))
		var bl = main._btn("Commander · %s sale" % main._usd(lux_cost()), func(): order_lux(), 13)
		bl.disabled = lux_cost() <= 0.0 or main.dirty_cash() < lux_cost()
		c.add_child(bl)
	# enchères
	_sec(c, "🔨 La salle des ventes Moser, à Genève (dès 1947)", "Revends un tableau de la collection du Parrain aux enchères : la plus-value revient en argent propre et déclarable. En plaçant un enchérisseur complice payé en argent sale, tu fais monter le prix et l'argent sale revient blanchi à 90 %%. Une toile de provenance douteuse a 40 %% de risques d'être reconnue par un expert. Déjà encaissé : %s." % main._usd(art_earned))
	var a = main.apg
	var any := false
	if a != null and y >= 1947.0:
		for id in a.art:
			any = true
			var ai: String = id
			var ra := _row(c)
			ra.add_child(main._fixed(main._lbl(String(APG.ART[id]["nom"]), 13, CREAM), 360))
			ra.add_child(main._btn("Mettre aux enchères", func(): auction(ai, false), 12))
			var shill := float(APG.ART[id]["chf"]) / float(e.rate()) * 0.5 * _em()
			var bsh = main._btn("Avec un complice · %s sale" % main._usd(shill), func(): auction(ai, true), 12)
			bsh.disabled = main.dirty_cash() < shill
			ra.add_child(bsh)
	if not any:
		c.add_child(main._lbl("Aucun tableau à vendre (achète-en dans l'onglet Italie & Méditerranée)." if y >= 1947.0 else "🔒 dès 1947", 12, MUTED))


func tab_pegre(c: VBoxContainer) -> void:
	var y := _y()
	c.add_child(main._lbl("🇮🇹 La pègre européenne", 20, GOLD))
	# élections de 1948
	_sec(c, "🗳 Les élections italiennes du 18 avril 1948", "Les communistes peuvent gagner. Washington finance la Démocratie chrétienne ; en Sicile, ce sont les « amis des amis » qui font voter les villages. Finance-les entre janvier et mi-avril 1948 : la Sicile te devra autant de services que le niveau choisi (escorte des envois, zips offerts, témoin qui oublie). Les zips deviennent disponibles dès 1948.")
	if dc_done:
		if dc_level > 0:
			c.add_child(main._lbl("✓ Services siciliens restants : %d%s" % [favors, (" · escorte jusqu'au jour %d" % escort_until) if escorted() else ""], 13, GREEN))
			if favors > 0:
				var rf := _row(c)
				rf.add_child(main._btn("Escorte des envois (45 jours)", func(): use_favor("escorte"), 12))
				rf.add_child(main._btn("Trois zips, offerts", func(): use_favor("zips"), 12))
				rf.add_child(main._btn("Un témoin oublie (dossier −12)", func(): use_favor("temoin"), 12))
		else:
			c.add_child(main._lbl("Les élections sont passées sans toi.", 12, MUTED))
	elif dc_window():
		var rd := _row(c)
		for i in DC_LEVELS.size():
			var lv: int = i + 1
			var already := 0.0 if dc_level == 0 else float(DC_LEVELS[dc_level - 1][0])
			var price := float(DC_LEVELS[i][0]) - already
			var b = main._btn_s(("✓ " if dc_level >= lv else "") + "%s · %s" % [_cap(String(DC_LEVELS[i][1])), main._usd(maxf(0.0, price))], func(): fund_dc(lv), 12)
			b.disabled = dc_level >= lv or main.dirty_cash() < price
			rd.add_child(b)
	else:
		c.add_child(main._lbl("🔒 de janvier à mi-avril 1948", 12, MUTED))
	# dockers
	_sec(c, "⚓ Les syndicats de dockers (dès mi-1945)", "Achète les dockers d'un port : tes caisses y sont fouillées 2,5 fois moins, le milieu local ne prélève plus sa part sur tes colis, et les clients de ce port t'apprécient davantage. Respectabilité +3 par port.")
	for d in DOCKS:
		var dd: String = d
		var r := _row(c)
		r.add_child(main._fixed(main._lbl(String(DOCKS[d]["nom"]), 13, GREEN if docks.has(d) else CREAM), 320))
		if docks.has(d):
			r.add_child(main._lbl("✓ à toi · %s/jour" % main._usd(float(DOCKS[d]["jour"]) * _em()), 12, GREEN))
		else:
			var bd = main._btn("Acheter le syndicat · %s sale + %s/jour" % [main._usd(float(DOCKS[d]["prix"]) * _em()), main._usd(float(DOCKS[d]["jour"]) * _em())], func(): buy_docks(dd), 12)
			bd.disabled = y < 1945.6 or main.dirty_cash() < float(DOCKS[d]["prix"]) * _em()
			r.add_child(bd)
	# Marshall
	_sec(c, "🏗 La société écran du plan Marshall (1948-1952)", "La Società Generale Ricostruzioni, à Rome, ouvre deux chantiers de plus (le port du Pirée en Grèce, le barrage de Kaprun en Autriche) et permet de gonfler les factures : +50 % sur chaque chantier, mais le risque de scandale passe de 1 sur 8 à 1 sur 3, et un scandale ne paie plus rien. Les chantiers se gèrent dans l'onglet Italie & Méditerranée.")
	if front:
		c.add_child(main._lbl("✓ La société tourne.", 13, GREEN))
		c.add_child(main._btn(("✓ " if surfact else "") + "Gonfler les factures (+50 %, risque ×2,7)", func(): toggle("surfact"), 12))
	else:
		var bf = main._btn("Fonder la société · %s sale" % main._usd(FRONT_PRICE), func(): buy_front(), 13)
		bf.disabled = y < 1948.0 or y >= 1953.0 or main.dirty_cash() < FRONT_PRICE
		c.add_child(bf)


# ================================================================== SAUVEGARDE

func _lux_seized() -> void:
	emp.evidence = minf(100.0, float(emp.evidence) + 2.0)
	main.show_banner("Les douaniers du port de New York ont saisi ta cargaison de luxe européen.")


func _lux_in(lr: Dictionary) -> void:
	for g in lr["goods"]:
		lux[g] = int(lux.get(g, 0)) + int(lr["goods"][g])
	main.show_banner("Parfums, champagne et scotch arrivent d'Europe : la cave de Joe's et le Salon Rouge sont servis.")


func save_data() -> Dictionary:
	return {"rep": rep, "offers": offers, "contracts": contracts, "offer_cd": offer_cd, "auto_buy": auto_buy, "pay_chf": pay_chf,
		"contracts_earned": contracts_earned, "ship": ship, "w_lots": w_lots, "w_route": w_route, "watch_runs": watch_runs,
		"watch_earned": watch_earned, "lux": lux, "lux_runs": lux_runs, "lux_earned": lux_earned, "auctions": auctions,
		"sold_art": sold_art, "art_earned": art_earned, "front": front, "surfact": surfact, "dc_level": dc_level,
		"dc_done": dc_done, "favors": favors, "escort_until": escort_until, "docks": docks}


func load_data(d: Dictionary) -> void:
	rep = float(d.get("rep", 50.0))
	offer_cd = int(d.get("offer_cd", 0))
	auto_buy = bool(d.get("auto_buy", true))
	pay_chf = bool(d.get("pay_chf", false))
	contracts_earned = float(d.get("contracts_earned", 0.0))
	ship = bool(d.get("ship", false))
	w_lots = int(d.get("w_lots", 1))
	w_route = String(d.get("w_route", "valise"))
	if not WATCH_ROUTES.has(w_route):
		w_route = "valise"
	watch_earned = float(d.get("watch_earned", 0.0))
	lux_earned = float(d.get("lux_earned", 0.0))
	art_earned = float(d.get("art_earned", 0.0))
	front = bool(d.get("front", false))
	surfact = bool(d.get("surfact", false))
	dc_level = int(d.get("dc_level", 0))
	dc_done = bool(d.get("dc_done", false))
	favors = int(d.get("favors", 0))
	escort_until = int(d.get("escort_until", 0))
	offers = []
	for o in d.get("offers", []):
		if typeof(o) == TYPE_DICTIONARY and CLIENTS.has(String(o.get("dest", ""))):
			offers.append({"client": String(o.get("client", "")), "dest": String(o["dest"]), "good": String(o.get("good", "cigarettes")), "lots": int(o.get("lots", 2)), "semaines": int(o.get("semaines", 6)), "prix": float(o.get("prix", 0.0)), "expire": int(o.get("expire", 0))})
	contracts = []
	for ct in d.get("contracts", []):
		if typeof(ct) == TYPE_DICTIONARY and CLIENTS.has(String(ct.get("dest", ""))):
			contracts.append({"client": String(ct.get("client", "")), "dest": String(ct["dest"]), "good": String(ct.get("good", "cigarettes")), "lots": int(ct.get("lots", 2)), "left": int(ct.get("left", 1)), "next": int(ct.get("next", 0)), "prix": float(ct.get("prix", 0.0)), "missed": int(ct.get("missed", 0))})
	watch_runs = []
	for wr in d.get("watch_runs", []):
		if typeof(wr) == TYPE_DICTIONARY and WATCH_ROUTES.has(String(wr.get("route", ""))):
			watch_runs.append({"lots": int(wr.get("lots", 1)), "jour": int(wr.get("jour", 0)), "route": String(wr["route"])})
	lux = {}
	var l0 = d.get("lux", {})
	if typeof(l0) == TYPE_DICTIONARY:
		for g in l0:
			if LUX.has(String(g)):
				lux[String(g)] = int(l0[g])
	lux_runs = []
	for lr in d.get("lux_runs", []):
		if typeof(lr) == TYPE_DICTIONARY and typeof(lr.get("goods", null)) == TYPE_DICTIONARY:
			var gd := {}
			for g2 in lr["goods"]:
				if LUX.has(String(g2)):
					gd[String(g2)] = int(lr["goods"][g2])
			lux_runs.append({"goods": gd, "jour": int(lr.get("jour", 0)), "ship": bool(lr.get("ship", false))})
	auctions = []
	for au in d.get("auctions", []):
		if typeof(au) == TYPE_DICTIONARY:
			auctions.append({"id": String(au.get("id", "")), "jour": int(au.get("jour", 0)), "shill": float(au.get("shill", 0.0)), "douteux": bool(au.get("douteux", false))})
	sold_art = []
	for s in d.get("sold_art", []):
		sold_art.append(String(s))
	docks = []
	for dk in d.get("docks", []):
		if DOCKS.has(String(dk)):
			docks.append(String(dk))
