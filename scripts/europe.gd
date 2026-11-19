extends Node
## L'Europe et la Suisse (1943-1949) : colis de contrebande glissés dans les convois de l'US Army (cigarettes,
## nylon, café, sucre, pénicilline) vers Naples, Marseille et Brême ; billets glissés dans les colis pour la police
## militaire ; colis gratuits pour nos soldats (chewing-gum et Coca-Cola) ; compte numéroté en Suisse en francs
## suisses, lingots d'or achetés à Zurich et ramenés en bateau (la détention d'or est interdite aux États-Unis
## depuis 1933), revendus en dollars propres ou versés au compte du Parrain ; et un manoir au bord du Léman.

const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const DESTS := {
	"naples":    {"nom": "Naples (administration militaire alliée)", "de": 1943.75, "mp": 0.25, "cut": 0.2, "cut_by": "la Camorra", "mult": 1.0},
	"marseille": {"nom": "Marseille (port de débarquement)", "de": 1944.65, "mp": 0.22, "cut": 0.1, "cut_by": "le milieu marseillais", "mult": 0.9},
	"breme":     {"nom": "Brême (zone d'occupation américaine)", "de": 1945.4, "mp": 0.3, "cut": 0.0, "cut_by": "", "mult": 1.25},
	"berlin":    {"nom": "Berlin (secteur américain)", "de": 1945.5, "a": 1948.47, "mp": 0.28, "cut": 0.0, "cut_by": "", "mult": 1.6},
}
# prix d'achat d'un lot aux États-Unis, prix de vente du lot en Europe
const GOODS := {
	"cigarettes": {"nom": "Cigarettes (50 cartouches)", "achat": 90.0, "vente": 420.0, "risque": 0.0, "stock": 50},
	"nylon":      {"nom": "Bas nylon (100 paires)", "achat": 120.0, "vente": 480.0, "risque": 0.0},
	"cafe":       {"nom": "Café (5 sacs)", "achat": 80.0, "vente": 300.0, "risque": 0.0},
	"sucre":      {"nom": "Sucre (10 sacs)", "achat": 60.0, "vente": 210.0, "risque": 0.0},
	"penicilline": {"nom": "Pénicilline (100 doses)", "achat": 300.0, "vente": 1800.0, "risque": 0.12, "de": 1944.4},
	# le luxe américain (après-guerre) : ses prix tiennent mieux quand le rationnement prend fin
	"cigares":    {"nom": "Cigares de La Havane (10 boîtes)", "achat": 260.0, "vente": 1100.0, "risque": 0.0, "de": 1945.6, "luxe": true},
	"bourbon":    {"nom": "Bourbon du Kentucky (24 bouteilles)", "achat": 110.0, "vente": 520.0, "risque": 0.0, "de": 1945.6, "luxe": true},
	"disques":    {"nom": "Disques de jazz et de swing (200)", "achat": 70.0, "vente": 330.0, "risque": 0.0, "de": 1945.6, "luxe": true},
	"electro":    {"nom": "Frigidaires et postes de radio (lot)", "achat": 600.0, "vente": 2200.0, "risque": 0.0, "de": 1946.5, "luxe": true, "cargo": true},
	"tele":       {"nom": "Postes de télévision (lot)", "achat": 900.0, "vente": 3600.0, "risque": 0.0, "de": 1950.0, "luxe": true, "cargo": true},
}
const BRIBES := [[0.0, "rien"], [0.05, "quelques billets (5 %)"], [0.12, "une liasse (12 %)"]]
const BRIBE_CUT := [1.0, 0.5, 0.2]
const P := preload("res://scripts/props.gd")
const PERSON := preload("res://scripts/person.gd")
const EXP_PRICE := 25000.0
const EXP_CAP := 80                         # lots stockés au maximum
var EXP_CAP_VAL := EXP_CAP                  # accessible depuis les autres scripts (suit les agrandissements)
const EXP_CAPS := [80, 160, 300]            # capacité selon le niveau : d'origine, agrandi, racks verticaux
const EXP_UP := [15000.0, 40000.0]          # prix des deux agrandissements (× l'époque)
var exp_lvl := 0
const EXP_NAME := "EU EXPORT LIMITED INC."
const GOLD_USD_KG := 1125.0                 # 35 $ l'once : le prix officiel
const MANOR_CHF := 380000.0

var main
var emp
var contact := false            # le sergent de l'intendance, à la base de l'armée de Brooklyn
var camorra := false            # accord avec la Camorra (plus de part prélevée à Naples)
var parcels: Array = []         # {dest, goods, bribe, jour, valeur, mode}
var sel_dest := "naples"
var sel_goods := {}
var sel_bribe := 1
var sel_mode := "chf"
var chf := 0.0                  # compte numéroté à Zurich (francs suisses)
var gold_ch := 0                # kilos d'or au coffre, à Zurich
var gold_us := 0                # kilos d'or arrivés aux États-Unis
var ships: Array = []           # {kg, jour, bribe}
var manor := false
var account := false            # compte numéroté ouvert
var exp_wh := false             # l'entrepôt « EU Export Limited Inc. », sur Maxwell Street
var exp_stock := {}             # marchandise -> lots en stock
var watches := 0                # montres suisses en stock à l'entrepôt (arrivées de Genève, negoce.gd)
const NEG := preload("res://scripts/negoce.gd")
var exp_node: Node3D
var exp_patrol: Array = []      # gardes qui patrouillent dedans
var clipper := false           # le Boeing 314 Clipper de la famille (hydravion transatlantique)
var clipper_back := 0          # le Clipper est en vol (aller et retour) jusqu'à ce jour
var ship_back := 0             # le Santa Rosalia est en mer (aller et retour) jusqu'à ce jour
var sel_route := "armee"
const CLIPPER_CHF := 650000.0
const CLIPPER_UPKEEP := 250.0      # équipage, carburant et hangar à Montreux, en CHF par jour
var vac_until := 0              # le Parrain est à Montreux jusqu'à ce jour
var vac_ev := -1.0              # niveau du dossier à surveiller pendant ses vacances
var vac_drop := 0.0
var goodwill := 0.0             # gratitude des familles de soldats (respectabilité)
var gw_cd := 0
var sent := 0
var earned := 0.0


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _ydec() -> float:
	var d: Array = main.cal_date()
	return float(d[0]) + (float(d[1]) - 1.0) / 12.0


func open_years() -> bool:
	return _ydec() >= 1943.75 and _ydec() < 1950.0


func at_war() -> bool:
	return _ydec() >= 1941.95 and _ydec() < 1945.67


func rate() -> float:
	# francs suisses pour un dollar
	return 5.18 if _ydec() < 1936.75 else 4.3


func dest_open(d: String) -> bool:
	return _ydec() >= float(DESTS[d]["de"]) and _ydec() < float(DESTS[d].get("a", 9999.0))


func good_open(g: String) -> bool:
	return _ydec() >= float(GOODS[g].get("de", 0.0))


## prix d'achat d'un lot : le bourbon sort de ta propre distillerie si ta marque a son permis (40 % moins cher)
func good_achat(g: String) -> float:
	var a := float(GOODS[g]["achat"])
	if g == "bourbon" and main.brand != null and bool(main.brand.permit):
		a *= 0.6
	return a


## marge du marché européen pour une marchandise : le luxe résiste mieux à la fin du rationnement
func good_mult(g: String) -> float:
	var m := market_mult()
	if bool(GOODS[g].get("luxe", false)):
		return maxf(0.7, m)
	return m


func market_mult() -> float:
	# la fin du rationnement et le plan Marshall font fondre les marges
	var y := _ydec()
	if y < 1947.0:
		return 1.0
	return maxf(0.25, 1.0 - (y - 1947.0) * 0.3)


func respect_bonus() -> float:
	return minf(15.0, goodwill) + (10.0 if manor else 0.0)


func prestige() -> int:
	return 25 if manor else 0


func swiss_open() -> bool:
	return account


# ------------------------------------------------------------------ la journée

func mission_lines() -> Array:
	var out: Array = []
	for p in parcels:
		var n := 0
		for g in p["goods"]:
			n += int(p["goods"][g])
		out.append("Caisses pour %s · %d lot(s), ≈ %s · %s" % [String(DESTS[p["dest"]]["nom"]).split(" (")[0], n, main._usd(float(p["valeur"])), main.arrive_txt(int(p["jour"]))])
	if clipper and not clipper_free():
		out.append("Le Clipper rentre au lac Michigan le jour %d" % clipper_back)
	if not ship_free():
		out.append("Le Santa Rosalia revient à quai le jour %d" % ship_back)
	for s in ships:
		out.append("Or de Suisse vers New York · %d kg%s · %s" % [int(s["kg"]), " (douaniers payés)" if bool(s["bribe"]) else "", main.arrive_txt(int(s["jour"]))])
	if on_vacation():
		out.append("Le Parrain en vacances à Montreux · retour le jour %d" % vac_until)
	return out


func _refresh_missions() -> void:
	if emp.has_method("_show_missions"):
		emp._show_missions()


func on_vacation() -> bool:
	return vac_until > _day()


func vac_cost(days: int) -> float:
	# le voyage est gratuit avec le Clipper ; reste le train de vie à Montreux
	return (0.0 if clipper else 2000.0 * rate()) + 400.0 * rate() * days


func go_vacation(days: int) -> void:
	if not manor or on_vacation() or emp.boss_in_prison() or emp.in_trial() or chf < vac_cost(days):
		return
	chf -= vac_cost(days)
	vac_until = _day() + days
	vac_ev = float(emp.evidence)
	vac_drop = 0.0
	_refresh_missions()
	_boss_scene()
	main.headline("LE PATRON DE JOE'S A QUITTÉ LE PAYS", "Il aurait embarqué sur le Queen Mary pour l'Europe. L'agent Kane enrage : « Sans lui, mes témoins se taisent et mes dossiers prennent la poussière. »")
	main.show_banner("Le Parrain part %d jours à la villa Belvédère. Pendant ce temps, le dossier ne peut plus grossir et Kane perd ses témoins. Mais le boss ne participe plus à aucun coup." % days)
	emp.refresh()


# le Parrain part ou rentre : sa voiture garée et sa silhouette devant Joe's suivent
func _boss_scene() -> void:
	if on_vacation() and main.parked_parrain != null and is_instance_valid(main.parked_parrain):
		main.parked_parrain.queue_free()
		main.parked_parrain = null
	main.refresh_boss_figure()


## fuite précipitée à la villa (la commission Kefauver) : gratuite, mais sans retour possible avant la date
func flee(days: int) -> void:
	vac_until = _day() + days
	vac_ev = float(emp.evidence)
	vac_drop = 0.0
	_refresh_missions()
	_boss_scene()


func _vacation_day() -> void:
	if vac_ev < 0.0:
		return
	if not on_vacation():
		main._event_dialog("Retour de Suisse", "Le Parrain rentre bronzé de Montreux. Pendant son absence, le dossier de Kane a fondu de %d points : les témoins ont oublié, les pistes ont refroidi.\n\nKane, lui, a repris des forces : il ne lâchera pas." % int(vac_drop), [["Content d'être rentré", func(): pass]])
		vac_ev = -1.0
		_boss_scene()
		return
	# sans le boss sur place, Kane n'a rien de neuf : le dossier ne monte plus, il descend doucement
	var drop := 1.2
	var ev := minf(float(emp.evidence), vac_ev) - drop
	ev = maxf(0.0, ev)
	vac_drop += maxf(0.0, vac_ev - ev)
	emp.evidence = ev
	vac_ev = ev


func on_day() -> String:
	var out: Array = []
	_vacation_day()
	if clipper:
		var up := CLIPPER_UPKEEP
		if chf >= up:
			chf -= up
		else:
			main.pay_dirty_first(up / rate())
	if exp_wh:
		main.pay_dirty_first(exp_guard_cost())
		main.book("salaires", -exp_guard_cost())
	goodwill = maxf(0.0, goodwill - 0.05)
	for p in parcels.duplicate():
		if _day() >= int(p["jour"]):
			parcels.erase(p)
			out.append(_arrive(p))
	for s in ships.duplicate():
		if _day() >= int(s["jour"]):
			ships.erase(s)
			out.append(_ship_arrive(s))
	if not out.is_empty() or vac_ev >= 0.0:
		_refresh_missions()
	if chf > 0.0 and _day() % 30 == 0:
		chf *= 1.01                 # intérêts de la banque privée
	return ", ".join(out.filter(func(x): return String(x) != ""))


# ------------------------------------------------------------------ les colis

func recruit_contact() -> void:
	if contact or main.dirty_cash() < 2500.0:
		return
	main.pay_dirty(2500.0)
	main.book("corruption", -2500.0)
	contact = true
	main._event_dialog("Le sergent de l'intendance", "Le sergent-chef Dutch Kowalski gère les entrepôts de la base de l'armée de Brooklyn. Pour 2 500 $ et un pourcentage, tes caisses voyageront avec les rations, étiquetées « matériel médical » ou « courrier des troupes ».\n\nGlisse quelques billets dans chaque colis : la police militaire de l'autre côté ouvre moins les caisses qui paient.", [["Marché conclu", func(): pass]])
	emp.refresh()


func parcel_cost() -> float:
	var c := 0.0
	for g in sel_goods:
		if GOODS.has(g):
			var n := int(sel_goods[g])
			var in_exp: int = mini(int(exp_stock.get(g, 0)), n)
			n -= in_exp
			if g == "cigarettes":
				var from_stock: int = mini(int(main.coups.cig_stock) / 50, n)
				c += good_achat(g) * (n - from_stock)
			else:
				c += good_achat(g) * n
	return c * float(main.era_price_mult())


func parcel_value() -> float:
	var v := 0.0
	for g in sel_goods:
		if GOODS.has(g):
			v += float(GOODS[g]["vente"]) * int(sel_goods[g]) * good_mult(g)
	return v * float(DESTS[sel_dest]["mult"])


func bribe_cost() -> float:
	return snappedf(parcel_value() * float(BRIBES[sel_bribe][0]), 5.0)


func _ship() -> bool:
	return main.neg != null and bool(main.neg.ship)


func routes() -> Array:
	var r: Array = []
	if contact and open_years():
		r.append("armee")
	if clipper:
		r.append("clipper")
	if _ship():
		r.append("cargo")
	return r


## les zones d'occupation en Allemagne paient en Reichsmarks (jusqu'à la réforme de juin 1948)
func rm_dest(d: String) -> bool:
	return d in ["berlin", "breme"]


func clipper_free() -> bool:
	return _day() >= clipper_back


func ship_free() -> bool:
	return _day() >= ship_back


func _route() -> String:
	var r := routes()
	if r.has(sel_route):
		return sel_route
	return String(r[0]) if not r.is_empty() else "armee"


func route_fee(lots: int) -> float:
	match _route():
		"clipper":
			return 300.0
		"cargo":
			return 0.0
	return 50.0 * lots


func set_sel(what: String, v) -> void:
	match what:
		"route":
			sel_route = String(v)
		"dest":
			sel_dest = String(v)
		"bribe":
			sel_bribe = int(v)
		_:
			sel_mode = String(v)
	emp.refresh()


func adj(g: String, step: int) -> void:
	sel_goods[g] = clampi(int(sel_goods.get(g, 0)) + step, 0, 10)
	emp.refresh()


func send() -> void:
	var lots := 0
	for g in sel_goods:
		if GOODS.has(g):
			lots += int(sel_goods[g])
	var air := _route() == "clipper"
	var cargo := _route() == "cargo"
	if lots <= 0 or not dest_open(sel_dest) or (not air and not cargo and not contact):
		return
	# un seul Clipper, un seul cargo : il faut attendre qu'ils soient rentrés
	if air and not clipper_free():
		main.show_banner("Le Clipper est encore en vol : il rentre au lac Michigan le jour %d." % clipper_back)
		return
	if cargo and not ship_free():
		main.show_banner("Le Santa Rosalia est en mer : il revient à quai le jour %d." % ship_back)
		return
	for gc in sel_goods:
		if GOODS.has(gc) and int(sel_goods[gc]) > 0 and bool(GOODS[gc].get("cargo", false)) and not cargo:
			main.show_banner("%s ne rentrent que dans la cale d'un cargo : il faut le Santa Rosalia (onglet Négoce)." % String(GOODS[gc]["nom"]).split(" (")[0])
			return
	var cost := parcel_cost() + bribe_cost() + route_fee(lots)     # le carburant du Clipper, ou la part du sergent
	if main.dirty_cash() < cost:
		main.show_banner("Il faut %s d'argent sale pour ce colis." % main._usd(cost))
		return
	main.pay_dirty(cost)
	main.book("europe", -cost)
	var goods := {}
	for g2 in sel_goods:
		if GOODS.has(g2) and int(sel_goods[g2]) > 0:
			goods[g2] = int(sel_goods[g2])
	var left := {}
	for g4 in goods:
		var from_exp: int = mini(int(exp_stock.get(g4, 0)), int(goods[g4]))
		if from_exp > 0:
			exp_stock[g4] = int(exp_stock[g4]) - from_exp
		left[g4] = int(goods[g4]) - from_exp
	if int(left.get("cigarettes", 0)) > 0:
		var take: int = mini(int(main.coups.cig_stock), int(left["cigarettes"]) * 50)
		main.coups.cig_stock = int(main.coups.cig_stock) - take
	_fill_crates()
	parcels.append({"dest": sel_dest, "goods": goods, "bribe": sel_bribe, "jour": _day() + (2 if air else (randi_range(5, 7) if cargo else randi_range(3, 5))), "valeur": parcel_value(), "mode": sel_mode, "air": air, "cargo": cargo})
	var trip := int(parcels[-1]["jour"]) - _day()
	if air:
		clipper_back = _day() + trip * 2          # aller, déchargement, retour
	elif cargo:
		ship_back = _day() + trip * 2
	sel_goods = {}
	sent += 1
	_refresh_missions()
	if cargo:
		main.show_banner("Les caisses embarquent à Brooklyn à bord du Santa Rosalia pour %s." % String(DESTS[parcels[-1]["dest"]]["nom"]).split(" (")[0])
	elif air:
		main.show_banner("Le Clipper décolle du lac Michigan, la soute pleine, vers %s." % String(DESTS[parcels[-1]["dest"]]["nom"]).split(" (")[0])
	else:
		main.show_banner("Le colis embarque à Brooklyn dans un convoi pour %s." % String(DESTS[parcels[-1]["dest"]]["nom"]).split(" (")[0])
	emp.refresh()


func _arrive(p: Dictionary) -> String:
	var d: Dictionary = DESTS[p["dest"]]
	var town := String(d["nom"]).split(" (")[0]
	var goods: Dictionary = p["goods"]
	var by_air := bool(p.get("air", false))
	if not by_air and _ydec() < 1944.5 and randf() < 0.06:
		main.show_banner("Le convoi pour %s a été torpillé par un sous-marin allemand au large des Açores. Ton colis est par le fond." % town)
		return ""
	var by_ship := bool(p.get("cargo", false))
	var risk := 0.08 if by_air else float(d["mp"])         # en hydravion, seuls les douaniers du port d'arrivée regardent
	if by_ship:
		risk = float(d["mp"]) * 0.5                          # un cargo civil : les douaniers, pas la police militaire
	if main.neg != null:
		risk *= float(main.neg.risk_mult(String(p["dest"])))
	if goods.has("penicilline"):
		risk += float(GOODS["penicilline"]["risque"])
	risk *= float(BRIBE_CUT[int(p["bribe"])])
	if randf() < risk:
		emp.evidence = minf(100.0, float(emp.evidence) + 3.0)
		var txt := ("Les douaniers de %s ont fouillé la soute du Clipper : tout est saisi." % town) if by_air else ("La police militaire a ouvert ton colis sur les quais de %s : tout est saisi." % town)
		if not by_air and not by_ship and randf() < 0.2:
			contact = false
			txt += " Le sergent Kowalski est arrêté par la CID : il faudra trouver un autre contact."
		main.show_banner(txt)
		return ""
	var v := float(p["valeur"]) * randf_range(0.85, 1.15)
	var cut_txt := ""
	if float(d["cut"]) > 0.0 and not (p["dest"] == "naples" and camorra) and not (main.neg != null and main.neg.no_cut(String(p["dest"]))):
		v *= 1.0 - float(d["cut"])
		cut_txt = " (après la part de %s)" % d["cut_by"]
	earned += v
	if String(p["mode"]) == "rm" and rm_dest(String(p["dest"])) and main.berlin != null and not bool(main.berlin.reform_done):
		main.berlin.add_rm(v)
		main.show_banner("Colis vendu à %s : %d Reichsmarks de plus dans la valise. Attention à la réforme monétaire…" % [town, int(v * 10.0)])
	elif String(p["mode"]) == "chf":
		chf += v * rate()
		main.show_banner("Colis vendu à %s%s : %s CHF versés sur ton compte à Zurich." % [town, cut_txt, _chf(v * rate())])
	else:
		var g := v * 0.92
		main.money += g
		main.book("europe", g)
		emp.dirty_income(g)
		main.show_banner("Colis vendu à %s%s : %s rapportés en liquide." % [town, cut_txt, main._usd(g)])
	return "colis vendu à %s" % town


func camorra_deal() -> void:
	if camorra or main.dirty_cash() < 4000.0:
		return
	main.pay_dirty(4000.0)
	main.book("europe", -4000.0)
	camorra = true
	main.show_banner("Don Ciccio, à Naples, prend l'argent et ta parole : tes colis passeront sans péage.")
	emp.refresh()


# ------------------------------------------------------------------ l'entrepôt « EU Export Limited Inc. »

## une montre revendue aux bijoutiers de la 47e rue (argent sale)
func watch_unit() -> float:
	return NEG.WATCH_USD / 100.0 * float(main.era_price_mult())


## une montre offerte vaut plus que son prix de gros : c'est une belle pièce, en or, qu'on ne peut pas tracer
func watch_gift_value() -> float:
	return watch_unit() * 1.5


func sell_watches(n: int) -> void:
	n = mini(n, watches)
	if n <= 0:
		return
	var v := watch_unit() * n * randf_range(0.9, 1.1)
	watches -= n
	main.money += v
	main.book("europe", v)
	emp.dirty_income(v)
	if main.neg != null:
		main.neg.watch_earned = float(main.neg.watch_earned) + v
	main.show_banner("%d montre(s) suisse(s) écoulée(s) chez les bijoutiers de la 47e rue : +%s (argent sale)." % [n, main._usd(v)])
	emp.refresh()


func use_watches(n: int) -> int:
	var k := mini(n, watches)
	watches -= k
	return k


func _watch_panel(c: VBoxContainer) -> void:
	if watches <= 0:
		return
	var r := _row(c)
	r.add_child(main._fixed(main._lbl("⌚ Montres suisses : %d en stock (≈ %s pièce)" % [watches, main._usd(watch_unit())], 13, GOLD), 330))
	for n in [1, 10, 100]:
		var nn: int = n
		var b = main._btn("Vendre %d" % n, func(): sell_watches(nn), 12)
		b.disabled = watches < n
		r.add_child(b)
	c.add_child(main._wrap("Sinon, garde-les : une montre en or pour le maire à un dîner de la villa, ou quelques-unes glissées dans une enveloppe quand l'argent sale manque.", 11, MUTED))


func exp_cap() -> int:
	return EXP_CAPS[clampi(exp_lvl, 0, EXP_CAPS.size() - 1)]


func exp_up_price() -> float:
	return EXP_UP[clampi(exp_lvl, 0, EXP_UP.size() - 1)] * float(main.era_price_mult())


func upgrade_exp() -> void:
	if not exp_wh or exp_lvl >= EXP_UP.size():
		return
	var cost := exp_up_price()
	if float(main.money) + float(main.dirty_cash()) < cost:
		return
	main.pay_dirty_first(cost)
	main.book("europe", -cost)
	exp_lvl += 1
	EXP_CAP_VAL = exp_cap()
	build_exp(false)
	if exp_lvl == 1:
		main.show_banner("%s agrandi : les caisses montent sur trois niveaux et un chariot élévateur fait la navette. Capacité %d lots." % [EXP_NAME, exp_cap()])
	else:
		main.show_banner("%s : des racks d'acier montent jusqu'à la verrière, cinq niveaux de palettes. Capacité %d lots." % [EXP_NAME, exp_cap()])
	emp.refresh()


func exp_total() -> int:
	var n := 0
	for g in exp_stock:
		n += int(exp_stock[g])
	return n


func buy_exp(dirty: bool) -> void:
	if exp_wh:
		return
	if dirty:
		if main.dirty_cash() < EXP_PRICE:
			return
		main.pay_dirty(EXP_PRICE)
		emp.evidence = minf(100.0, float(emp.evidence) + 1.0)
	else:
		if main.money < EXP_PRICE:
			return
		main.money -= EXP_PRICE
	main.book("europe", -EXP_PRICE)
	exp_wh = true
	build_exp(true)
	main.show_banner("« %s » ouvre ses portes sur Maxwell Street : import-export transatlantique, six gardes armés, et des caisses qu'on n'ouvre pas." % EXP_NAME)
	emp.refresh()


func stock_price(g: String) -> float:
	return good_achat(g) * 0.85 * float(main.era_price_mult())     # en gros, 15 % moins cher


func stock_buy(g: String, n: int) -> void:
	n = mini(n, exp_cap() - exp_total())
	var cost := stock_price(g) * n
	if not exp_wh or n <= 0 or float(main.money) + float(main.dirty_cash()) < cost:
		return
	main.pay_dirty_first(cost)
	main.book("europe", -cost)
	exp_stock[g] = int(exp_stock.get(g, 0)) + n
	_fill_crates()
	emp.refresh()


func exp_guard_cost() -> float:
	return 6.0 * 3.0 * float(main.wage_mult())


func build_exp(rise := false) -> void:
	if exp_node != null and is_instance_valid(exp_node):
		exp_node.queue_free()
	exp_node = null
	exp_patrol = []
	if not exp_wh or main.level0 == null:
		return
	var cx := -17.0                   # D.CROSS_X : Maxwell Street
	var g := Node3D.new()
	g.position = Vector3(cx + 10.0, 0, 27.0)       # sur Maxwell Street, côté est, au sud de State Street
	main.level0.add_child(g)
	exp_node = g
	var brick := P.mat(Color(0.38, 0.24, 0.18), 0.85)
	var dark := P.mat(Color(0.12, 0.1, 0.09), 0.8)
	# murs (le mur ouest, côté rue, a une grande porte roulante ouverte)
	P.box(g, Vector3(9.0, 6.0, 0.4), Vector3(0, 3.0, -6.0), brick)
	# les murs sud et est (côté caméra) sont transparents : on voit l'intérieur du hangar
	var brick_t := P.mat(Color(0.38, 0.24, 0.18, 0.18), 0.85)
	brick_t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	P.box(g, Vector3(9.0, 6.0, 0.4), Vector3(0, 3.0, 6.0), brick_t)
	P.box(g, Vector3(0.4, 6.0, 12.4), Vector3(4.5, 3.0, 0), brick_t)
	P.box(g, Vector3(0.4, 6.0, 4.0), Vector3(-4.5, 3.0, -4.2), brick)
	P.box(g, Vector3(0.4, 6.0, 4.0), Vector3(-4.5, 3.0, 4.2), brick)
	P.box(g, Vector3(0.4, 2.2, 4.4), Vector3(-4.5, 4.9, 0), brick)
	P.box(g, Vector3(0.2, 0.6, 4.2), Vector3(-4.55, 3.6, 0), P.metal(Color(0.4, 0.42, 0.44), 0.4))   # rideau roulant relevé
	P.box(g, Vector3(9.0, 0.1, 12.0), Vector3(0, 0.05, 0), P.mat(Color(0.4, 0.38, 0.35), 0.9))
	# verrière : on voit les caisses et les gardes d'en haut
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.8, 0.9, 0.15)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	P.box(g, Vector3(9.4, 0.1, 12.4), Vector3(0, 6.05, 0), glass)
	for i in 4:
		P.box(g, Vector3(9.4, 0.15, 0.15), Vector3(0, 6.1, -4.5 + i * 3.0), dark)
	# enseigne
	P.box(g, Vector3(0.15, 1.1, 8.0), Vector3(-4.75, 5.2, 0), P.mat(Color(0.08, 0.16, 0.3), 0.6))
	var l := P.label(g, EXP_NAME, Vector3(-4.85, 5.25, 0), 44, Color(0.95, 0.85, 0.5))
	l.rotation.y = -PI / 2.0
	var l2 := P.label(g, "IMPORT · EXPORT · TRANSATLANTIQUE", Vector3(-4.85, 4.75, 0), 22, Color(0.8, 0.8, 0.75))
	l2.rotation.y = -PI / 2.0
	P.light(g, Vector3(-5.5, 5.5, 0), 6.0, Color(1.0, 0.85, 0.6), 1.0)
	# éclairage du hangar : deux rangées de suspensions industrielles, et des appliques sur la façade
	var shade := P.mat(Color(0.18, 0.28, 0.22), 0.5)
	var cord := P.mat(Color(0.1, 0.1, 0.1), 0.6)
	for lx in [-2.0, 2.0]:
		for lz in [-4.0, 0.0, 4.0]:
			P.cyl(g, 0.015, 0.7, Vector3(lx, 5.65, lz), cord)
			P.cyl(g, 0.4, 0.22, Vector3(lx, 5.2, lz), shade, 0.08)
			P.sphere(g, 0.11, Vector3(lx, 5.08, lz), P.emissive(Color(1.0, 0.88, 0.6), 2.6))
			P.light(g, Vector3(lx, 4.8, lz), 7.5, Color(1.0, 0.88, 0.65), 1.4)
	for wz in [-5.0, 5.0]:
		P.box(g, Vector3(0.2, 0.15, 0.3), Vector3(-4.75, 3.9, wz), cord)
		P.sphere(g, 0.12, Vector3(-4.95, 3.8, wz), P.emissive(Color(1.0, 0.85, 0.55), 2.5))
		P.light(g, Vector3(-5.6, 3.6, wz), 6.0, Color(1.0, 0.85, 0.6), 1.0)
	if exp_lvl >= 1:
		_forklift(g, Vector3(-2.4, 0, 4.0), 0.4)
	rack_slots = []
	if exp_lvl >= 2:
		# racks d'acier : un long le long du mur nord, un le long du mur est, cinq niveaux jusqu'à la verrière
		rack_slots.append_array(_rack(g, Vector3(-3.6, 0, -5.35), 7, true))
		rack_slots.append_array(_rack(g, Vector3(3.85, 0, -3.9), 8, false))
	var crates := Node3D.new()
	crates.name = "Caisses"
	g.add_child(crates)
	_fill_crates()
	# quatre gardes devant, deux qui patrouillent dedans
	for z in [-4.5, -1.8, 1.8, 4.5]:
		var gd = PERSON.new()
		g.add_child(gd)
		gd.setup(main, "gangster", Color(0.15, 0.15, 0.17), Color(0.1, 0.1, 0.1), "fedora")
		gd.state = "idle"
		gd.position = Vector3(-5.6, 0, z)
		gd.rotation.y = -PI / 2.0
		gd.set_weapon("thompson" if z in [-1.8, 1.8] else "pompe")
	for pz in [[-3.5, 3.5], [3.5, -3.5]]:
		var gi = PERSON.new()
		g.add_child(gi)
		gi.setup(main, "gangster", Color(0.2, 0.18, 0.15), Color(0.12, 0.1, 0.08), "fedora")
		gi.state = "patrol"
		gi.speed = 0.8
		gi.position = Vector3(1.5 if pz[0] < 0.0 else -1.5, 0, float(pz[0]))
		gi.set_weapon("revolver")
		exp_patrol.append({"p": gi, "a": Vector3(gi.position.x, 0, float(pz[0])), "b": Vector3(gi.position.x, 0, float(pz[1]))})
	main._click_area(g, Vector3(-4.6, 2.0, 0), Vector3(1.0, 4.0, 8.0), func(): emp.open("europe"))
	if rise:
		g.position.y = -7.0
		var tw := g.create_tween()
		tw.tween_property(g, "position:y", 0.0, 2.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _fill_crates() -> void:
	if exp_node == null or not is_instance_valid(exp_node):
		return
	var cr: Node3D = exp_node.get_node_or_null("Caisses")
	if cr == null:
		return
	for ch in cr.get_children():
		ch.queue_free()
	var cols := {"cigarettes": Color(0.6, 0.45, 0.25), "nylon": Color(0.75, 0.6, 0.6), "cafe": Color(0.35, 0.22, 0.12), "sucre": Color(0.85, 0.82, 0.75), "penicilline": Color(0.85, 0.85, 0.9)}
	# au sol : 2 niveaux de caisses (3 une fois agrandi) ; le reste du stock remplit les racks, en proportion
	var floor_max := 40 if exp_lvl == 0 else 60
	var z0 := -4.8 if exp_lvl < 2 else -3.7
	var x0 := 2.6 if exp_lvl < 2 else 2.2
	var total := exp_total()
	var share := float(total) / float(maxi(1, exp_cap()))
	var on_floor := mini(floor_max, int(round(share * floor_max * 0.6))) if exp_lvl >= 2 else mini(floor_max, total)
	var order: Array = []
	for g in exp_stock:
		for k in int(exp_stock[g]):
			order.append(g)
	var i := 0
	for g2 in order:
		if i >= on_floor:
			break
		var x := x0 - float(i % 4) * 1.1
		var z := z0 + float(int(i / 4.0) % 5) * 1.0
		var y := 0.45 + float(int(i / 20.0)) * 0.9
		P.box(cr, Vector3(0.9, 0.8, 0.9), Vector3(x, y, z), P.mat(cols.get(g2, Color(0.5, 0.4, 0.3)), 0.8))
		i += 1
	if exp_lvl >= 2 and not rack_slots.is_empty():
		var n_rack := mini(rack_slots.size(), int(round(share * rack_slots.size())))
		for k2 in n_rack:
			var g3: String = order[(k2 * 7) % maxi(1, order.size())] if not order.is_empty() else ""
			var sp: Array = rack_slots[(k2 * 13) % rack_slots.size()]
			P.box(cr, Vector3(0.8, 0.7, 0.8), sp[0] + Vector3(0, 0.4, 0), P.mat(cols.get(g3, Color(0.5, 0.4, 0.3)), 0.8))
			P.box(cr, Vector3(0.9, 0.1, 0.9), sp[0] + Vector3(0, 0.0, 0), P.mat(Color(0.55, 0.42, 0.26), 0.9))   # la palette


var rack_slots: Array = []         # [position] des emplacements de palettes dans les racks


## un rack de stockage : montants bleus, lisses orange, cinq niveaux ; renvoie les emplacements de palettes
func _rack(g: Node3D, o: Vector3, bays: int, along_x: bool) -> Array:
	var blue := P.metal(Color(0.12, 0.24, 0.5), 0.5)
	var orange := P.metal(Color(0.9, 0.42, 0.08), 0.5)
	var deck := P.metal(Color(0.55, 0.56, 0.58), 0.6)
	var bay := 1.0
	var depth := 0.95
	var levels := [0.12, 1.2, 2.3, 3.4, 4.5]
	var out: Array = []
	var ax := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	var dp := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	for b in bays + 1:
		for side in [-0.5, 0.5]:
			var pos: Vector3 = o + ax * (b * bay) + dp * (side * depth) + Vector3(0, 2.75, 0)
			P.box(g, Vector3(0.08, 5.5, 0.08), pos, blue)
	for lv in levels:
		var y: float = lv
		for side2 in [-0.5, 0.5]:
			var bm := P.box(g, Vector3(bays * bay, 0.1, 0.06) if along_x else Vector3(0.06, 0.1, bays * bay), o + ax * (bays * bay / 2.0) + dp * (side2 * depth) + Vector3(0, y, 0), orange)
			bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if y > 0.5:
			P.box(g, Vector3(bays * bay, 0.03, depth) if along_x else Vector3(depth, 0.03, bays * bay), o + ax * (bays * bay / 2.0) + Vector3(0, y + 0.05, 0), deck)
		for b2 in bays:
			out.append([o + ax * (b2 * bay + bay / 2.0) + Vector3(0, y + 0.1, 0)])
	return out


## le chariot élévateur jaune, fourches levées avec une palette
func _forklift(g: Node3D, p: Vector3, rot: float) -> void:
	var f := Node3D.new()
	f.position = p
	f.rotation.y = rot
	g.add_child(f)
	var yellow := P.metal(Color(0.9, 0.7, 0.1), 0.5)
	var black := P.mat(Color(0.05, 0.05, 0.05), 0.6)
	P.box(f, Vector3(1.4, 0.7, 0.9), Vector3(0, 0.55, 0), yellow)
	P.box(f, Vector3(0.5, 0.5, 0.8), Vector3(-0.45, 1.15, 0), yellow)
	for wx in [-0.45, 0.45]:
		for wz in [-0.45, 0.45]:
			var w := P.cyl(f, 0.2, 0.15, Vector3(wx, 0.2, wz), black)
			w.rotation.x = PI / 2.0
	for sx in [-0.2, 0.2]:
		P.box(f, Vector3(0.06, 2.4, 0.06), Vector3(0.75, 1.2, sx), black)
	for fz in [-0.2, 0.2]:
		P.box(f, Vector3(0.9, 0.05, 0.1), Vector3(1.2, 0.9, fz), P.metal(Color(0.3, 0.3, 0.3), 0.5))
	P.box(f, Vector3(0.9, 0.1, 0.9), Vector3(1.2, 0.98, 0), P.mat(Color(0.55, 0.42, 0.26), 0.9))
	P.box(f, Vector3(0.8, 0.7, 0.8), Vector3(1.2, 1.38, 0), P.mat(Color(0.6, 0.45, 0.25), 0.8))
	var roof := P.box(f, Vector3(0.8, 0.05, 0.85), Vector3(-0.2, 2.1, 0), black)
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for rx in [-0.55, 0.15]:
		P.box(f, Vector3(0.05, 1.0, 0.05), Vector3(rx, 1.6, 0.38), black)
		P.box(f, Vector3(0.05, 1.0, 0.05), Vector3(rx, 1.6, -0.38), black)


func _process(_delta: float) -> void:
	for pt in exp_patrol:
		var p = pt["p"]
		if not is_instance_valid(p):
			continue
		if p.path.is_empty():
			var a: Vector3 = pt["a"]
			var b: Vector3 = pt["b"]
			var go := b if p.position.distance_to(a) < p.position.distance_to(b) else a
			p.path.append(go)


# ------------------------------------------------------------------ colis gratuits pour nos garçons

func goodwill_cost() -> float:
	return 600.0 * float(main.era_price_mult())


func send_goodwill() -> void:
	if not at_war() or _day() < gw_cd or main.money + main.dirty_cash() < goodwill_cost():
		return
	main.pay_dirty_first(goodwill_cost())
	main.book("charite", -goodwill_cost())
	gw_cd = _day() + 6
	goodwill = minf(30.0, goodwill + 4.0)
	main.reputation = minf(1.5, float(main.reputation) + 0.05)
	main.heat = maxf(0.0, float(main.heat) - 5.0)
	if main.pol != null:
		for r in main.pol.rel:
			main.pol.rel[r]["opinion"] = float(main.pol.rel[r]["opinion"]) + 1.0
	var lines := ["« Merci à nos amis de Maxwell Street ! » Une photo de GI mâchant du chewing-gum fait la une du Tribune.",
		"Des caisses de Coca-Cola et de chewing-gum arrivent sur le front d'Italie. Les mères du quartier te saluent à la messe.",
		"Un aumônier écrit pour remercier « le généreux commerçant de Chicago ». La lettre est affichée au comptoir de Joe's."]
	main.show_banner(lines[randi() % lines.size()])
	emp.refresh()


# ------------------------------------------------------------------ la Suisse

func _chf(v: float) -> String:
	var s := str(int(round(v)))
	var out := ""
	while s.length() > 3:
		out = "'" + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func open_account() -> void:
	if account or main.dirty_cash() < 2000.0:
		return
	main.pay_dirty(2000.0)
	main.book("europe", -2000.0)
	account = true
	main.show_banner("Un avocat de Zurich ouvre un compte numéroté à la Banque Lombard & Cie. Ton nom n'apparaîtra nulle part.")
	emp.refresh()


func deposit(usd: float) -> void:
	if not swiss_open() or main.dirty_cash() < usd:
		return
	main.pay_dirty(usd)
	main.book("europe", -usd)
	chf += usd * _fee(0.94) * rate()
	main.show_banner("Une valise part pour Zurich par un « diplomate » : %s CHF crédités." % _chf(usd * _fee(0.94) * rate()))
	emp.refresh()


func _fee(f: float) -> float:
	# avec la banque Lombard & Cie, plus aucune commission ; avec le Clipper, plus de passeur pour les valises
	if main.zur != null and main.zur.fee_free():
		return 1.0
	if clipper and f < 0.95:
		return 1.0
	return f


func from_parrain(usd: float) -> void:
	# virement bancaire depuis le compte du Parrain (argent propre) : pas besoin de valise
	usd = minf(usd, float(emp.parrain))
	if not account or usd <= 0.0:
		return
	emp.parrain = float(emp.parrain) - usd
	chf += usd * _fee(0.97) * rate()
	main.show_banner("Virement de la First National vers la Banque Lombard & Cie : %s CHF crédités." % _chf(usd * _fee(0.97) * rate()))
	emp.refresh()


func withdraw(usd: float) -> void:
	var need := usd * rate() / _fee(0.94)
	if chf < need:
		return
	chf -= need
	main.money += usd
	main.book("europe", usd)
	emp.dirty_income(usd)
	main.show_banner("Une valise revient de Zurich : %s en liquide." % main._usd(usd))
	emp.refresh()


func gold_chf() -> float:
	return GOLD_USD_KG * rate() * 1.02


func buy_gold(kg: int) -> void:
	if chf < gold_chf() * kg:
		return
	chf -= gold_chf() * kg
	gold_ch += kg
	main.show_banner("%d lingot(s) d'un kilo sortent de la fonderie de Neuchâtel. Ils dorment au coffre de la banque." % kg)
	emp.refresh()


func ship_gold(kg: int, bribe: bool, air := false) -> void:
	kg = mini(kg, gold_ch)
	if kg <= 0 or (air and not clipper):
		return
	var b := 150.0 * kg if bribe else 0.0
	var freight := 0.0 if air else 200.0
	if main.dirty_cash() < b + freight:
		return
	main.pay_dirty(b + freight)
	main.book("europe", -(b + freight))
	gold_ch -= kg
	ships.append({"kg": kg, "jour": _day() + (2 if air else randi_range(4, 6)), "bribe": bribe, "air": air})
	_refresh_missions()
	if air:
		main.show_banner("%d kg d'or chargés à bord du Clipper sur le lac Léman. Amerrissage prévu sur le lac Michigan." % kg)
	else:
		main.show_banner("%d kg d'or quittent Gênes dans la double coque d'un cargo de bananes. Destination : les docks de New York." % kg)
	emp.refresh()


func _ship_arrive(s: Dictionary) -> String:
	var risk := 0.06 if bool(s.get("air", false)) else 0.18
	if bool(s["bribe"]):
		risk *= 0.35
	if main.traf != null and String(main.traf.underworld) == "oui":
		risk *= 0.5
	if randf() < risk:
		emp.evidence = minf(100.0, float(emp.evidence) + 6.0)
		main.headline("SAISIE RECORD D'OR SUR LES DOCKS", "Les douaniers ont découvert %d kg d'or dans un cargo venu de Gênes. Depuis 1933, la détention d'or est interdite aux particuliers." % int(s["kg"]))
		return ""
	gold_us += int(s["kg"])
	main.show_banner("%d kg d'or arrivés à bon port, cachés dans l'entrepôt d'un bijoutier de la 47e rue." % int(s["kg"]))
	return "%d kg d'or arrivés" % int(s["kg"])


func gold_usd_price() -> float:
	# la détention d'or étant interdite, le marché noir paie une prime
	return GOLD_USD_KG * 1.3


func sell_gold(kg: int, to_parrain: bool) -> void:
	kg = mini(kg, gold_us)
	if kg <= 0:
		return
	gold_us -= kg
	var v := gold_usd_price() * kg * randf_range(0.95, 1.05)
	if to_parrain:
		emp.parrain = float(emp.parrain) + v
		main.show_banner("Le bijoutier fond l'or en bijoux « hérités » : %s versés sur le compte du Parrain." % main._usd(v))
	else:
		main.money += v
		main.book("europe", v)
		if main.com != null:
			main.com.declare(v)
		main.show_banner("Vendu à des bijoutiers et des dentistes : %s, en argent propre, déclarés comme « négoce de métaux »." % main._usd(v))
	emp.refresh()


func buy_clipper() -> void:
	if clipper or _ydec() < 1946.0 or chf < CLIPPER_CHF:
		return
	chf -= CLIPPER_CHF
	clipper = true
	main.headline("UN CLIPPER DE LA PAN AM VENDU À UN PARTICULIER", "Le géant des mers, quatre moteurs et une suite nuptiale à bord, a été racheté par un homme d'affaires de Chicago. Il a été rebaptisé « Stella di Chicago ».")
	emp.refresh()


func buy_manor() -> void:
	if manor or chf < MANOR_CHF:
		return
	chf -= MANOR_CHF
	manor = true
	main.headline("UN MYSTÉRIEUX AMÉRICAIN ACHÈTE LA VILLA BELVÉDÈRE", "La plus belle demeure de Montreux, au bord du lac Léman, a été vendue à « un homme d'affaires de Chicago » qui a payé comptant.")
	if main.succ != null:
		main.succ.unlock("suisse")
	emp.refresh()


# ------------------------------------------------------------------ l'onglet

func _row(c: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	c.add_child(r)
	return r


func _exp_panel(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🏭 %s" % EXP_NAME, 18, GOLD))
	if not exp_wh:
		c.add_child(main._wrap("Un deuxième entrepôt, sur Maxwell Street, sous une façade d'import-export transatlantique : on y stocke la marchandise pour l'Europe (cigarettes, bas nylon, café, sucre, pénicilline), achetée en gros 15 %% moins cher quand l'argent est là. Les colis puisent d'abord dedans. Quatre gardes devant la porte, deux qui patrouillent à l'intérieur (%s par jour). Capacité : %d lots." % [main._usd(exp_guard_cost()), exp_cap()], 12, MUTED))
		var r := _row(c)
		var b1 = main._btn("Acheter · %s propres" % main._usd(EXP_PRICE), func(): buy_exp(false), 13)
		b1.disabled = main.money < EXP_PRICE
		r.add_child(b1)
		var b2 = main._btn("Acheter · %s sales" % main._usd(EXP_PRICE), func(): buy_exp(true), 13)
		b2.disabled = main.dirty_cash() < EXP_PRICE
		r.add_child(b2)
		return
	c.add_child(main._lbl("Stock : %d / %d lots · gardes %s/jour" % [exp_total(), exp_cap(), main._usd(exp_guard_cost())], 14, CREAM))
	_watch_panel(c)
	if exp_lvl < EXP_UP.size():
		var up_txt: String = ["Agrandir l'entrepôt : caisses sur trois niveaux, un chariot élévateur (%d lots)", "Installer des racks de stockage verticaux jusqu'à la verrière (%d lots)"][exp_lvl] % EXP_CAPS[exp_lvl + 1]
		var ub = main._btn_m("%s · %s" % [up_txt, main._usd(exp_up_price())], upgrade_exp, 13)
		ub.disabled = float(main.money) + float(main.dirty_cash()) < exp_up_price()
		ub.tooltip_text = "Payé d'abord en argent sale, puis en argent propre."
		c.add_child(ub)
	else:
		c.add_child(main._lbl("Entrepôt au maximum : racks verticaux installés.", 12, MUTED))
	for g in GOODS:
		var gg: String = g
		var r2 := _row(c)
		r2.add_child(main._fixed(main._lbl(String(GOODS[g]["nom"]), 13, CREAM if good_open(g) else MUTED), 260))
		r2.add_child(main._fixed(main._lbl("en stock : %d" % int(exp_stock.get(g, 0)), 13, GOLD if int(exp_stock.get(g, 0)) > 0 else MUTED), 110))
		r2.add_child(main._fixed(main._lbl("en gros %s le lot" % main._usd(stock_price(g)), 12, MUTED), 150))
		if good_open(g):
			for n in [1, 5]:
				var nn: int = n
				var bb = main._btn("+%d" % n, func(): stock_buy(gg, nn), 12)
				bb.disabled = exp_total() >= exp_cap() or float(main.money) + float(main.dirty_cash()) < stock_price(g) * n
				r2.add_child(bb)


func tab_europe(c: VBoxContainer) -> void:
	if main.bourse != null:
		main.bourse.tab_suez(c)
	_exp_panel(c)
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("✈ Colis pour l'Europe, par l'US Army", 20, GOLD))
	if not open_years() and not (clipper and _ydec() < 1965.0):
		c.add_child(main._wrap("L'Europe libérée meurt de faim et paie tout au marché noir… mais pas encore, ou plus : ce trafic existe de fin 1943 à 1949.", 13, MUTED))
	else:
		c.add_child(main._wrap("Tes caisses voyagent dans les convois militaires, étiquetées « matériel médical ». À l'arrivée, cigarettes, bas nylon, café, sucre et pénicilline valent une fortune. La police militaire ouvre les caisses : glisse des billets dedans. À Naples, la Camorra prélève sa part. Après 1947, les marges fondent (aujourd'hui : ×%.2f)." % market_mult(), 12, MUTED))
		if clipper or _ship():
			var rr := _row(c)
			rr.add_child(main._lbl("Transport :", 14, CREAM))
			var ba = main._btn(("✓ " if _route() == "armee" else "") + "Convois de l'armée", func(): set_sel("route", "armee"), 12)
			ba.disabled = not contact or not open_years()
			rr.add_child(ba)
			if clipper:
				var cl_txt := "Le Clipper (2 jours, 300 $, 8 % de fouille)" if clipper_free() else "Le Clipper — en vol, retour le jour %d" % clipper_back
				rr.add_child(main._btn(("✓ " if _route() == "clipper" else "") + cl_txt, func(): set_sel("route", "clipper"), 12))
			if _ship():
				var sh_txt := "Le Santa Rosalia (5 à 7 jours, gratuit, fouilles ÷2)" if ship_free() else "Le Santa Rosalia — en mer, retour le jour %d" % ship_back
				rr.add_child(main._btn(("✓ " if _route() == "cargo" else "") + sh_txt, func(): set_sel("route", "cargo"), 12))
		if not contact and not clipper and not _ship():
			var b = main._btn("Acheter le sergent de l'intendance de Brooklyn · 2 500 $ sale", func(): recruit_contact(), 14)
			b.disabled = main.dirty_cash() < 2500.0
			c.add_child(b)
		else:
			var rd := _row(c)
			rd.add_child(main._lbl("Destination :", 14, CREAM))
			for d in DESTS:
				var dd: String = d
				var db = main._btn(("✓ " if sel_dest == d else "") + String(DESTS[d]["nom"]).split(" (")[0], func(): set_sel("dest", dd), 13)
				db.disabled = not dest_open(d)
				if not dest_open(d):
					db.tooltip_text = "Pas encore libérée."
				rd.add_child(db)
			for g in GOODS:
				var gg: String = g
				if not good_open(g) and not main.menu_all():
					continue
				var r := _row(c)
				r.add_child(main._fixed(main._lbl(String(GOODS[g]["nom"]), 13, CREAM if good_open(g) else MUTED), 260))
				r.add_child(main._fixed(main._lbl("achat %s · vente ≈ %s le lot%s" % [main._usd(good_achat(g) * float(main.era_price_mult())), main._usd(float(GOODS[g]["vente"]) * float(DESTS[sel_dest]["mult"]) * good_mult(g)), " · cale du cargo" if bool(GOODS[g].get("cargo", false)) else ""], 12, MUTED), 290))
				if good_open(g):
					r.add_child(main._btn("−", func(): adj(gg, -1), 12))
					r.add_child(main._fixed(main._lbl(str(int(sel_goods.get(g, 0))), 14, GOLD), 26))
					r.add_child(main._btn("+", func(): adj(gg, 1), 12))
					if g == "cigarettes":
						r.add_child(main._lbl("(%d cartouches en stock à l'entrepôt, prises en priorité)" % int(main.coups.cig_stock), 11, MUTED))
				else:
					var de := float(GOODS[g].get("de", 0.0))
					r.add_child(main._lbl("🔒 dès %s%d" % ["mi-" if de - floorf(de) > 0.3 else "", int(de)], 12, MUTED))
			var rb := _row(c)
			rb.add_child(main._lbl("Billets glissés pour la police militaire :", 13, CREAM))
			for i in BRIBES.size():
				var ii: int = i
				rb.add_child(main._btn(("✓ " if sel_bribe == i else "") + String(BRIBES[i][1]), func(): set_sel("bribe", ii), 12))
			var risk := float(DESTS[sel_dest]["mp"]) * float(BRIBE_CUT[sel_bribe]) + (0.12 * float(BRIBE_CUT[sel_bribe]) if int(sel_goods.get("penicilline", 0)) > 0 else 0.0)
			rb.add_child(main._lbl("risque de fouille ≈ %d %%" % int(risk * 100), 12, RED if risk > 0.15 else GREEN))
			var rm := _row(c)
			rm.add_child(main._lbl("Paiement :", 13, CREAM))
			rm.add_child(main._btn(("✓ " if sel_mode == "chf" else "") + "sur le compte suisse (CHF)", func(): set_sel("mode", "chf"), 12))
			rm.add_child(main._btn(("✓ " if sel_mode == "usd" else "") + "en dollars liquides (sale, −8 %)", func(): set_sel("mode", "usd"), 12))
			if rm_dest(sel_dest) and main.berlin != null and not bool(main.berlin.reform_done):
				rm.add_child(main._btn(("✓ " if sel_mode == "rm" else "") + "en Reichsmarks (zone américaine, voir l'onglet Berlin)", func(): set_sel("mode", "rm"), 12))
			var lots := 0
			for g3 in sel_goods:
				if GOODS.has(g3):
					lots += int(sel_goods[g3])
			var cost := parcel_cost() + bribe_cost() + route_fee(lots)
			# la valeur s'affiche dans la monnaie du paiement choisi
			var val_txt: String = main._usd(parcel_value())
			if sel_mode == "rm" and rm_dest(sel_dest):
				val_txt = "%d RM" % int(parcel_value() * 10.0)
			elif sel_mode == "chf":
				val_txt = _chf(parcel_value() * rate())
			var sb = main._btn_s("Expédier · coût %s · valeur ≈ %s" % [main._usd(cost), val_txt], func(): send(), 14)
			sb.disabled = lots <= 0 or main.dirty_cash() < cost or not dest_open(sel_dest) or (sel_mode == "chf" and not swiss_open()) or (_route() == "clipper" and not clipper_free()) or (_route() == "cargo" and not ship_free())
			if sel_mode == "chf" and not swiss_open():
				sb.tooltip_text = "Ouvre d'abord un compte en Suisse (onglet Suisse)."
			c.add_child(sb)
			if not camorra and dest_open("naples"):
				var cb = main._btn("Accord avec la Camorra (plus de part prélevée à Naples) · 4 000 $ sale", func(): camorra_deal(), 12)
				cb.disabled = main.dirty_cash() < 4000.0
				c.add_child(cb)
			for p in parcels:
				c.add_child(main._lbl("   📦 colis pour %s · %s · valeur ≈ %s" % [String(DESTS[p["dest"]]["nom"]).split(" (")[0], main.arrive_txt(int(p["jour"])), main._usd(float(p["valeur"]))], 12, CREAM))
			c.add_child(main._lbl("Colis envoyés : %d · vendus pour %s au total" % [sent, main._usd(earned)], 12, MUTED))
	if at_war() or main.menu_all():
		c.add_child(HSeparator.new())
		c.add_child(main._lbl("🎖 Colis gratuits pour nos garçons", 18, GOLD))
		c.add_child(main._wrap("Des caisses de chewing-gum et de Coca-Cola achetées en gros, envoyées gratuitement aux soldats alliés en Europe : les familles du quartier n'oublient pas. Réputation +5 %%, respectabilité +4 (jusqu'à +15, s'efface lentement), pression −5, et même les autres familles apprécient. Pendant la guerre uniquement. Gratitude actuelle : +%d." % int(minf(15.0, goodwill)), 12, MUTED))
		if at_war():
			var gb = main._btn_m("Envoyer 50 caisses de chewing-gum et de Coca-Cola · %s" % main._usd(goodwill_cost()), func(): send_goodwill(), 14)
			gb.disabled = _day() < gw_cd or main.money + main.dirty_cash() < goodwill_cost()
			if _day() < gw_cd:
				gb.text = "Prochain envoi possible le jour %d" % gw_cd
			c.add_child(gb)
		else:
			c.add_child(main._lbl("Possible de décembre 1941 à août 1945.", 12, MUTED))


func tab_suisse(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🇨🇭 La Suisse : compte numéroté, or et manoir", 20, GOLD))
	c.add_child(main._wrap("Un compte numéroté à Zurich, en francs suisses (1 $ = %.2f CHF). Personne ne le voit : ni le fisc, ni le FBI, ni les familles rivales (il ne compte pas dans ta fortune visible). L'or se paie en francs ; la détention d'or est interdite aux États-Unis depuis 1933, alors on le fait entrer en contrebande et un bijoutier le rachète avec une prime." % rate(), 12, MUTED))
	if not swiss_open():
		var b = main._btn("Ouvrir un compte numéroté chez Lombard & Cie · 2 000 $ sale", func(): open_account(), 14)
		b.disabled = main.dirty_cash() < 2000.0
		c.add_child(b)
		return
	c.add_child(main._lbl("Solde : %s CHF (≈ %s) · intérêts 1 %% par mois" % [_chf(chf), main._usd(chf / rate())], 17, GREEN))
	var r := _row(c)
	r.add_child(main._lbl("Envoyer une valise (argent sale, −6 %) :", 13, CREAM))
	for v in [1000.0, 5000.0, 20000.0]:
		var vv: float = v
		var bd = main._btn_s(main._usd(v), func(): deposit(vv), 12)
		bd.disabled = main.dirty_cash() < v
		r.add_child(bd)
	var rp := _row(c)
	rp.add_child(main._lbl("Virer depuis le compte du Parrain (%s, −3 %%) :" % main._usd(float(emp.parrain)), 13, CREAM))
	for vp in [1000.0, 5000.0, 20000.0]:
		var vvp: float = vp
		var bpp = main._btn(main._usd(vp), func(): from_parrain(vvp), 12)
		bpp.disabled = float(emp.parrain) < vp
		rp.add_child(bpp)
	var bpa = main._btn("Tout", func(): from_parrain(float(emp.parrain)), 12)
	bpa.disabled = float(emp.parrain) <= 0.0
	rp.add_child(bpa)
	var r2 := _row(c)
	r2.add_child(main._lbl("Rapatrier en liquide (sale, −6 %) :", 13, CREAM))
	for v2 in [1000.0, 5000.0, 20000.0]:
		var vv2: float = v2
		var bw = main._btn(main._usd(v2), func(): withdraw(vv2), 12)
		bw.disabled = chf < v2 * rate() / _fee(0.94)
		r2.add_child(bw)
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🥇 L'or", 17, GOLD))
	c.add_child(main._lbl("Au coffre à Zurich : %d kg · en route : %d kg · aux États-Unis : %d kg" % [gold_ch, _shipping(), gold_us], 14, CREAM))
	var r3 := _row(c)
	r3.add_child(main._lbl("Acheter (%s CHF le kilo) :" % _chf(gold_chf()), 13, CREAM))
	for kg in [1, 5, 20]:
		var kk: int = kg
		var bg = main._btn("%d kg" % kg, func(): buy_gold(kk), 12)
		bg.disabled = chf < gold_chf() * kg
		r3.add_child(bg)
	var r4 := _row(c)
	r4.add_child(main._lbl("Ramener en bateau (200 $ de fret) :", 13, CREAM))
	var bs1 = main._btn("Tout (%d kg)" % gold_ch, func(): ship_gold(gold_ch, false), 12)
	bs1.disabled = gold_ch <= 0
	r4.add_child(bs1)
	var bs2 = main._btn_s("Tout, en payant les douaniers (%s)" % main._usd(150.0 * gold_ch), func(): ship_gold(gold_ch, true), 12)
	bs2.disabled = gold_ch <= 0 or main.dirty_cash() < 150.0 * gold_ch + 200.0
	r4.add_child(bs2)
	var risk := 0.18 * (0.5 if main.traf != null and String(main.traf.underworld) == "oui" else 1.0)
	r4.add_child(main._lbl("saisie ≈ %d %% (%d %% en payant)" % [int(risk * 100), int(risk * 35)], 12, MUTED))
	if clipper:
		var bcl = main._btn("Tout par le Clipper (2 jours, gratuit, 6 %% de saisie)", func(): ship_gold(gold_ch, false, true), 12)
		bcl.disabled = gold_ch <= 0
		r4.add_child(bcl)
	var r5 := _row(c)
	r5.add_child(main._lbl("Revendre aux États-Unis (≈ %s le kilo) :" % main._usd(gold_usd_price()), 13, CREAM))
	var b5 = main._btn("en dollars propres", func(): sell_gold(gold_us, false), 12)
	b5.disabled = gold_us <= 0
	r5.add_child(b5)
	var b6 = main._btn("sur le compte du Parrain", func(): sell_gold(gold_us, true), 12)
	b6.disabled = gold_us <= 0
	r5.add_child(b6)
	if clipper or _ydec() >= 1946.0 or main.menu_all():
		c.add_child(HSeparator.new())
		c.add_child(main._lbl("✈ Le Boeing 314 Clipper de la famille", 17, GOLD))
		c.add_child(main._wrap("Un hydravion transatlantique de luxe, revendu par Pan Am après la guerre (à partir de 1946). Il amerrit sur le lac Michigan et sur le Léman : les allers-retours Chicago-Suisse ne coûtent plus rien (vacances du Parrain, valises sans passeur), l'or revient en 2 jours sans fret, et la contrebande part pour l'Europe dans sa soute, même après la fin des convois de l'armée. Entretien : %s CHF par jour." % _chf(CLIPPER_UPKEEP), 12, MUTED))
		if clipper:
			c.add_child(main._lbl("✓ Le Clipper « Stella di Chicago » est prêt à décoller.", 15, GREEN))
		elif _ydec() < 1946.0:
			c.add_child(main._lbl("🔒 Pan Am ne vend pas ses Clipper avant 1946.", 13, MUTED))
		else:
			var bcp = main._btn("Acheter le Clipper · %s CHF" % _chf(CLIPPER_CHF), func(): buy_clipper(), 14)
			bcp.disabled = chf < CLIPPER_CHF
			c.add_child(bcp)
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🏰 La villa Belvédère, à Montreux", 17, GOLD))
	c.add_child(main._wrap("Une demeure 1900 au bord du lac Léman, avec ponton, roseraie et vue sur les Dents du Midi. Le Parrain y passe l'été loin des fédéraux. Respectabilité +10, prestige du Parrain +25.", 12, MUTED))
	if manor:
		c.add_child(main._lbl("✓ La villa est à toi.", 15, GREEN))
		c.add_child(main._lbl("✈ Envoyer le Parrain en vacances", 16, GOLD))
		c.add_child(main._wrap("Loin des États-Unis, le boss est hors de portée : le dossier de Kane ne peut plus grossir (même si tes affaires continuent) et descend d'environ 1,2 point par jour. Aucun procès ne peut être lancé pendant son absence. Mais il ne participe à aucun coup, aucune attaque ni aucun racket avec ses hommes. Impossible de partir s'il attend un procès. Le voyage et le séjour se paient en francs suisses.", 12, MUTED))
		if on_vacation():
			c.add_child(main._lbl("Le Parrain est à Montreux jusqu'au jour %d. Dossier déjà allégé de %d points." % [vac_until, int(vac_drop)], 14, GREEN))
		else:
			var rv := _row(c)
			for dd in [10, 20, 40]:
				var dn: int = dd
				var bv = main._btn("%d jours · %s CHF" % [dd, _chf(vac_cost(dd))], func(): go_vacation(dn), 13)
				bv.disabled = chf < vac_cost(dd) or emp.in_trial() or emp.boss_in_prison()
				rv.add_child(bv)
			if emp.in_trial():
				rv.add_child(main._lbl("Impossible : il attend son procès (le juge a confisqué son passeport).", 12, RED))
	else:
		var bm = main._btn("Acheter la villa · %s CHF" % _chf(MANOR_CHF), func(): buy_manor(), 14)
		bm.disabled = chf < MANOR_CHF
		c.add_child(bm)
	if main.vg != null:
		main.vg.tab(c)


func _shipping() -> int:
	var n := 0
	for s in ships:
		n += int(s["kg"])
	return n


func save_data() -> Dictionary:
	return {"contact": contact, "camorra": camorra, "parcels": parcels, "chf": chf, "gold_ch": gold_ch, "gold_us": gold_us, "ships": ships,
		"manor": manor, "vac_until": vac_until, "vac_ev": vac_ev, "vac_drop": vac_drop, "goodwill": goodwill, "gw_cd": gw_cd, "sent": sent, "earned": earned, "compte": account, "exp_wh": exp_wh, "exp_lvl": exp_lvl, "montres": watches, "exp_stock": exp_stock, "clipper": clipper, "route": sel_route, "clipper_back": clipper_back, "ship_back": ship_back}


func load_data(d: Dictionary) -> void:
	contact = bool(d.get("contact", false))
	camorra = bool(d.get("camorra", false))
	clipper_back = int(d.get("clipper_back", 0))
	ship_back = int(d.get("ship_back", 0))
	parcels = []
	for p in d.get("parcels", []):
		if typeof(p) == TYPE_DICTIONARY and DESTS.has(String(p.get("dest", ""))):
			var gd := {}
			var g0 = p.get("goods", {})
			if typeof(g0) == TYPE_DICTIONARY:
				for g in g0:
					gd[String(g)] = int(g0[g])
			parcels.append({"dest": String(p["dest"]), "goods": gd, "bribe": int(p.get("bribe", 0)), "jour": int(p.get("jour", 0)), "valeur": float(p.get("valeur", 0.0)), "mode": String(p.get("mode", "usd")), "air": bool(p.get("air", false)), "cargo": bool(p.get("cargo", false))})
	chf = float(d.get("chf", 0.0))
	gold_ch = int(d.get("gold_ch", 0))
	gold_us = int(d.get("gold_us", 0))
	ships = []
	for s in d.get("ships", []):
		if typeof(s) == TYPE_DICTIONARY:
			ships.append({"kg": int(s.get("kg", 0)), "jour": int(s.get("jour", 0)), "bribe": bool(s.get("bribe", false)), "air": bool(s.get("air", false))})
	manor = bool(d.get("manor", false))
	vac_until = int(d.get("vac_until", 0))
	vac_ev = float(d.get("vac_ev", -1.0))
	vac_drop = float(d.get("vac_drop", 0.0))
	goodwill = float(d.get("goodwill", 0.0))
	gw_cd = int(d.get("gw_cd", 0))
	sent = int(d.get("sent", 0))
	earned = float(d.get("earned", 0.0))
	sel_goods = {}
	account = bool(d.get("compte", false)) or chf > 0.0 or manor
	exp_wh = bool(d.get("exp_wh", false))
	exp_lvl = clampi(int(d.get("exp_lvl", 0)), 0, EXP_CAPS.size() - 1)
	EXP_CAP_VAL = exp_cap()
	clipper = bool(d.get("clipper", false))
	sel_route = String(d.get("route", "armee"))
	exp_stock = {}
	watches = int(d.get("montres", 0))
	var es = d.get("exp_stock", {})
	if typeof(es) == TYPE_DICTIONARY:
		for g in es:
			if GOODS.has(String(g)):
				exp_stock[String(g)] = int(es[g])
	build_exp()
