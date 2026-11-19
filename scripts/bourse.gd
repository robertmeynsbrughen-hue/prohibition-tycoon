extends Node
## La Bourse et l'immobilier : un gouffre à argent avec du risque. Les cours suivent l'actualité de l'époque
## (guerre, après-guerre, Corée, télévision, autoroutes…). On achète en argent propre, ou en argent sale via
## un prête-nom (10 % de commission) : revendre des actions donne de l'argent propre.

const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const STOCKS := {
	"acier":   {"nom": "Gary Steel Corporation", "prix": 40.0, "vol": 0.05},
	"rail":    {"nom": "Chicago & Great Lakes Railroad", "prix": 28.0, "vol": 0.04},
	"radio":   {"nom": "Columbia Radio & Television", "prix": 12.0, "vol": 0.08},
	"petrole": {"nom": "Texas Gulf Petroleum", "prix": 30.0, "vol": 0.06},
	"armes":   {"nom": "Hartford Arms Company", "prix": 18.0, "vol": 0.07},
	"auto":    {"nom": "Detroit Motor Works", "prix": 35.0, "vol": 0.06},
	"avion":   {"nom": "Pacific Aircraft", "prix": 15.0, "vol": 0.09, "annee": 1938},
}
const PROPS := {
	"halsted":  {"nom": "Immeuble de rapport sur Halsted Street", "prix": 9000.0, "loyer": 50.0, "info": "Vingt-quatre appartements d'ouvriers, des loyers qui tombent tous les mois."},
	"garages":  {"nom": "Garages et parkings du Loop", "prix": 16000.0, "loyer": 85.0, "annee": 1935, "info": "Tout Chicago roule en voiture, et il faut bien la garer."},
	"hotel":    {"nom": "Hôtel Lexington, Michigan Avenue", "prix": 42000.0, "loyer": 230.0, "info": "Un grand hôtel un peu fatigué. Les chambres du 5e étage restent à la disposition de la famille."},
	"skokie":   {"nom": "Terrains à bâtir de Skokie (banlieue nord)", "prix": 18000.0, "loyer": 0.0, "speculatif": true, "info": "Des champs de maïs aujourd'hui. Après la guerre, les GI voudront tous un pavillon et un jardin…"},
	"bureaux":  {"nom": "Tour de bureaux du Loop", "prix": 120000.0, "loyer": 620.0, "annee": 1950, "info": "Vingt-deux étages d'avocats, d'assureurs et de publicitaires."},
	"centre":   {"nom": "Centre commercial d'Oak Brook", "prix": 190000.0, "loyer": 1050.0, "annee": 1956, "info": "Le premier mall de la banlieue ouest : la classe moyenne y passe ses samedis."},
}

var main
var emp
var price := {}                 # action -> cours
var hist := {}                  # action -> 30 derniers cours
var held := {}                  # action -> {n, cout}
var props := {}                 # immeuble -> prix d'achat
var tips := {}                  # action -> {jusqu, drift}
var pump := {}                  # action -> {jusqu, krach}
var crashes: Array = []         # krachs déjà passés
var crisis_until := -1            # la ville souffre de la crise jusqu'à ce jour (sauf plan de sauvetage)
var crisis_name := ""
var rescued := 0.0                # dollars donnés à la ville pendant les crises
var suez := 0                     # 0 : pas encore ; 1 : canal fermé (crise) ; 2 : terminé
var suez_until := -1
var fuel_runs: Array = []         # {mise, jour} : jerricans d'essence en route vers l'Europe
const FUEL_DAYS := 12
const FUEL_RISK := 0.15
const FUEL_MULT := 2.3
# [année, titre, effet sur les cours, mois, texte]
const CRASHES := [
	[1937, "LE KRACH DE 1937", 0.75, 8, "Wall Street rechute : les usines licencient à nouveau, les files d'attente reviennent devant les soupes populaires."],
	[1946, "PANIQUE À WALL STREET", 0.85, 9, "Fin des commandes de guerre : les cours dévissent et les ouvriers démobilisés ne trouvent plus d'embauche."],
	[1953, "LA RÉCESSION D'APRÈS-CORÉE", 0.88, 9, "L'armistice en Corée coupe net les commandes militaires : les aciéries de South Chicago et les usines d'armement renvoient des milliers d'ouvriers."],
	[1957, "LA RÉCESSION D'EISENHOWER", 0.8, 10, "Wall Street perd un cinquième de sa valeur en trois mois. La sidérurgie et l'automobile mettent des milliers d'ouvriers de Chicago au chômage."],
	[1962, "LE LUNDI NOIR DE MAI 1962", 0.8, 5, "Le plus gros plongeon depuis 1929 : les petits porteurs vendent dans la panique, les commerces de quartier ferment."],
]
var alert_cd := {}              # action -> jour avant lequel on ne republie pas d'alerte
var gains := 0.0                # plus-values réalisées
# le prête-nom : ce qu'on achète en argent sale est à son nom (held[s]["pn"], pn_props) et n'entre pas dans la
# fortune visible ; en échange, il peut devenir gourmand, « oublier » des titres, ou être convoqué par le FBI.
var nominee := {}               # {nom, avidite (0-1), depuis, n (rang : 1er, 2e…)}
var pn_props := {}              # immeuble -> true : au nom du prête-nom
var pn_cd := 0                  # pas deux exigences à moins de quelques jours
const PN_NAMES := ["Irving Feldman", "Walter Kowalski", "Leo Brennan", "Sid Rosenthal", "Harold Pike", "Morris Lipsky", "Frank Delaney", "Herman Voss", "Arthur Kane", "Milton Graves", "Eddie Sorensen", "Lou Marchetti", "Benny Adler", "Clarence Hatch"]
const PN_JOBS := ["comptable à la retraite", "agent d'assurances", "petit avocat de LaSalle Street", "marchand de tissus", "beau-frère d'un de tes barmen", "employé de banque rangé", "cousin de Mamma Rosa", "ancien caissier de la Continental"]
var today := 0.0


func setup(m, e) -> void:
	main = m
	emp = e
	for s in STOCKS:
		price[s] = float(STOCKS[s]["prix"])
		hist[s] = [price[s]]


func _year() -> int:
	return int(main.cal_date()[0])


func _day() -> int:
	return int(main.day)


func listed(s: String) -> bool:
	return _year() >= int(STOCKS[s].get("annee", 1900))


func _drift(s: String, y: int) -> float:
	# la tendance de chaque secteur suit l'histoire
	var d := 0.002
	match s:
		"armes":
			if y >= 1940 and y <= 1945:
				d = 0.03
			elif y >= 1946 and y <= 1948:
				d = -0.03
			elif y >= 1950 and y <= 1953:
				d = 0.02
			elif y >= 1965:
				d = 0.012
		"acier":
			if y >= 1941 and y <= 1945:
				d = 0.015
			elif y >= 1957:
				d = -0.006
		"auto":
			if y >= 1942 and y <= 1945:
				d = -0.012
			elif y >= 1946 and y <= 1965:
				d = 0.012
		"radio":
			if y >= 1948 and y <= 1962:
				d = 0.022
		"petrole":
			if y >= 1946:
				d = 0.01
		"rail":
			if y >= 1950:
				d = -0.008
			elif y >= 1941 and y <= 1945:
				d = 0.012
		"avion":
			if y >= 1940 and y <= 1945:
				d = 0.03
			elif y >= 1955:
				d = 0.02
	if y < 1940:
		d -= 0.003
	return d


# ------------------------------------------------------------------ la crise en ville, et le plan de sauvetage du Parrain

# ------------------------------------------------------------------ la crise de Suez (novembre 1956 – avril 1957)

func _suez_day(y: int, mo: int) -> void:
	if suez == 0 and (y > 1956 or (y == 1956 and mo >= 11)) and y < 1958:
		suez = 1
		suez_until = int(main.day) + 150
		if price.has("petrole"):
			price["petrole"] = float(price["petrole"]) * 1.35
		main.headline("CRISE DE SUEZ : LE CANAL EST FERMÉ", "Navires coulés, oléoducs sabotés : le pétrole du Golfe ne passe plus. L'Europe rationne l'essence, les files s'allongent devant les pompes de Londres à Rome. À Wall Street, les pétrolières s'envolent.")
		main.get_tree().create_timer(1.5, true).timeout.connect(_suez_offer)
	elif suez == 1 and int(main.day) > suez_until:
		suez = 2
		main.headline("LE CANAL DE SUEZ ROUVRE", "Les Nations unies ont dégagé les épaves : les pétroliers repassent. En Europe, la fin du rationnement fait chuter les prix de l'essence au marché noir.")
	# les jerricans arrivent en Europe
	for fr in fuel_runs.duplicate():
		if int(main.day) >= int(fr["jour"]):
			fuel_runs.erase(fr)
			if randf() < FUEL_RISK:
				emp.evidence = minf(100.0, float(emp.evidence) + 2.0)
				main.show_banner("Les douaniers de Naples ont saisi les jerricans d'essence (%s perdus)." % main._usd(float(fr["mise"])))
			else:
				var v := float(fr["mise"]) * FUEL_MULT * randf_range(0.9, 1.1)
				main.money += v
				main.book("europe", v)
				emp.dirty_income(v)
				main.show_banner("⛽ L'essence a été vendue au marché noir en Europe : +%s d'argent sale." % main._usd(v))


func suez_open() -> bool:
	return suez == 1


func _suez_offer() -> void:
	if not suez_open() or main.in_title:
		return
	main._event_dialog("⛽ L'essence vaut de l'or en Europe", "Avec le canal de Suez fermé, l'Europe rationne l'essence. Des jerricans achetés au Texas, glissés dans les cales vers Naples et Marseille, se revendent plus du double au marché noir.\n\nMise en argent sale, retour dans %d jours (×%.1f environ), une cargaison sur sept saisie par la douane. Possible jusqu'à la réouverture du canal (Outre-mer → Commerce transatlantique)." % [FUEL_DAYS, FUEL_MULT], [
		["Envoyer 10 000 $ de jerricans", func(): send_fuel(10000.0)],
		["Envoyer 30 000 $ de jerricans", func(): send_fuel(30000.0)],
		["Pas pour moi", func(): pass]])


func send_fuel(mise: float) -> void:
	if not suez_open() or float(main.dirty_cash()) < mise:
		main.show_banner("Il faut %s d'argent sale pour les jerricans." % main._usd(mise))
		return
	main.pay_dirty(mise)
	main.book("europe", -mise)
	fuel_runs.append({"mise": mise, "jour": int(main.day) + FUEL_DAYS})
	main.show_banner("⛽ %s de jerricans d'essence partent pour Naples dans la cale d'un cargo grec." % main._usd(mise))
	emp.refresh()


func mission_lines() -> Array:
	var out: Array = []
	for fr in fuel_runs:
		out.append("Jerricans d'essence vers l'Europe · ≈ %s · %s" % [main._usd(float(fr["mise"]) * FUEL_MULT), main.arrive_txt(int(fr["jour"]))])
	return out


func tab_suez(c: VBoxContainer) -> void:
	if not suez_open() and fuel_runs.is_empty():
		return
	c.add_child(main._lbl("⛽ La crise de Suez : l'essence au marché noir", 18, Color(1.0, 0.6, 0.3)))
	c.add_child(main._wrap("L'Europe rationne l'essence tant que le canal est fermé (jusqu'au jour %d). Des jerricans en argent sale, revendus ×%.1f environ en %d jours ; une cargaison sur sept saisie." % [suez_until, FUEL_MULT, FUEL_DAYS], 12, Color(0.66, 0.6, 0.48)))
	if suez_open():
		var r := HFlowContainer.new()
		r.add_theme_constant_override("h_separation", 6)
		c.add_child(r)
		for m in [10000.0, 30000.0, 60000.0]:
			var mm: float = m
			var b = main._btn("Envoyer %s (sale)" % main._usd(mm), func(): send_fuel(mm), 13)
			b.disabled = float(main.dirty_cash()) < mm
			r.add_child(b)
	c.add_child(HSeparator.new())


func crisis_active() -> bool:
	return crisis_until >= int(main.day)


func _start_crisis(title: String) -> void:
	# deux mois de vaches maigres : moins de clients, qui comptent leurs sous
	crisis_until = int(main.day) + 60
	crisis_name = title
	main.mods.append({"titre": "CRISE : " + title, "until": crisis_until, "effets": {"clients": 0.8, "tolerance": 0.88, "passants": 0.85}})
	main.get_tree().create_timer(1.5, true).timeout.connect(rescue_dialog)


func rescue_amounts() -> Array:
	var out: Array = []
	for a in [25000.0, 100000.0, 250000.0]:
		if float(main.money) >= a:
			out.append(a)
	if float(main.money) > 260000.0:
		out.append(snappedf(float(main.money) - 5000.0, 1000.0))     # tout le compte du bar (en gardant de quoi tourner)
	return out


func rescue_dialog() -> void:
	if not crisis_active() or main.in_title:
		return
	var opts: Array = []
	for a in rescue_amounts():
		var aa: float = a
		opts.append(["Donner %s à la ville (argent propre)" % main._usd(aa), func(): rescue(aa)])
	opts.append(["Ne rien faire", func(): main.show_banner("Le Parrain regarde la crise de loin. Chacun pour soi.")])
	main._event_dialog("🏚 " + crisis_name, "Chicago encaisse le choc : soupes populaires, loyers impayés, commerces qui baissent le rideau. Le maire n'a plus un sou.\n\nTu peux financer un plan de sauvetage de la ville : soupes populaires, loyers des familles, salaires des employés municipaux, crédits aux petits commerçants. Plus le don est gros, plus le quartier s'en souviendra : la foule viendra boire chez le bienfaiteur, la police fermera les yeux et la presse t'adorera. La crise s'efface pour tout le monde.\n\n(Le plan reste possible pendant toute la crise : Famille → Quartier & fêtes.)", opts)


func rescue(amount: float) -> void:
	if not crisis_active() or float(main.money) < amount or amount <= 0.0:
		return
	main.money -= amount
	main.book("charite", -amount)
	rescued += amount
	# l'effet se mesure en « paquets » de 20 000 $ d'aujourd'hui
	var k := amount / (20000.0 * float(main.era_price_mult()))
	main.mods = main.mods.filter(func(md): return not String(md.get("titre", "")).begins_with("CRISE"))
	crisis_until = int(main.day) - 1
	var days := int(clampf(20.0 + 6.0 * k, 20.0, 150.0))
	main.mods.append({"titre": "LE BIENFAITEUR DE MAXWELL STREET", "until": int(main.day) + days, "effets": {"clients": 1.0 + minf(0.7, 0.05 * k), "tolerance": 1.15, "passants": 1.0 + minf(0.4, 0.03 * k)}})
	main.reputation = minf(1.5, float(main.reputation) + minf(0.35, 0.025 * k))
	main.heat = maxf(0.0, float(main.heat) - minf(50.0, 3.0 * k))
	emp.evidence = maxf(0.0, float(emp.evidence) - minf(25.0, 1.2 * k))
	if main.qrt != null:
		main.qrt.charity = minf(30.0, float(main.qrt.charity) + minf(30.0, 2.0 * k))
	if main.civ != null and String(main.civ.relation) == "ennemi":
		main.civ.relation = "neutre"
	main.headline("LE PARRAIN SAUVE LA VILLE ?", "%s versés en quelques jours : soupes populaires, loyers payés, employés municipaux réglés. « Un honnête commerçant qui n'oublie pas d'où il vient », dit le curé de Saint-Pierre. Le maire, gêné, remercie. Le quartier ne parle que de ça." % main._usd(amount))
	main.show_banner("Plan de sauvetage financé : %d jours d'affluence au bar, pression −%d, réputation au plus haut." % [days, int(minf(50.0, 3.0 * k))])
	if main.suivi != null:
		main.suivi.note("🏛", "Plan de sauvetage de la ville : %s donnés pendant la crise" % main._usd(amount))
	emp.refresh()


func tab_rescue(c: VBoxContainer) -> void:
	if not crisis_active():
		return
	c.add_child(main._lbl("🏚 La crise : %s (jusqu'au jour %d)" % [crisis_name, crisis_until], 17, Color(1.0, 0.5, 0.4)))
	c.add_child(main._wrap("Finance un plan de sauvetage de la ville en argent propre : la crise s'efface, le bar se remplit (plus le don est gros, plus longtemps), la pression et le dossier fédéral baissent, la réputation monte.", 12, Color(0.66, 0.6, 0.48)))
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 6)
	c.add_child(r)
	for a in rescue_amounts():
		var aa: float = a
		r.add_child(main._btn("Donner %s" % main._usd(aa), func(): rescue(aa), 13))


func on_day() -> String:
	var y := _year()
	# krachs historiques
	var mo := int(main.cal_date()[1])
	_suez_day(y, mo)
	for cr in CRASHES:
		var cy: int = cr[0]
		if y == cy and mo >= int(cr[3]) and not crashes.has(cy):
			crashes.append(cy)
			for s in price:
				price[s] = float(price[s]) * float(cr[2]) * randf_range(0.95, 1.05)
			main.headline(String(cr[1]), String(cr[4]))
			_start_crisis(String(cr[1]))
	for s in STOCKS:
		var vol := float(STOCKS[s]["vol"])
		var d := _drift(s, y)
		if tips.has(s):
			if _day() < int(tips[s]["jusqu"]):
				d += float(tips[s]["drift"])
			else:
				tips.erase(s)
		if pump.has(s):
			if _day() < int(pump[s]["jusqu"]):
				d += 0.07
			else:
				price[s] = float(price[s]) * 0.55
				pump.erase(s)
		price[s] = maxf(0.5, float(price[s]) * (1.0 + d + randfn(0.0, vol)))
		var h: Array = hist[s]
		h.append(price[s])
		while h.size() > 30:
			h.pop_front()
	_stock_alerts()
	_nominee_day()
	today = 0.0
	# dividendes (tous les 10 jours) et loyers (chaque jour), en argent propre déclaré
	if _day() % 10 == 0:
		for s2 in held:
			today += float(held[s2]["n"]) * float(price[s2]) * 0.012
	for p in props:
		today += float(PROPS[p]["loyer"]) * main.era_price_mult() * randf_range(0.9, 1.1)
	if today > 0.0:
		main.money += today
		main.book("bourse", today)
		if main.com != null:
			main.com.declare(today)
	return ("loyers et dividendes %s" % main._usd(today)) if today > 0.0 else ""


# ------------------------------------------------------------------ alertes dans le journal

## une « Une » quand une société dont on détient des actions s'envole ou s'effondre
## (±10 % en un jour, ou ±25 % en cinq jours), au plus une fois tous les 8 jours par société
func _stock_alerts() -> void:
	var ups: Array = []
	var downs: Array = []
	for s in held:
		if _day() < int(alert_cd.get(s, 0)):
			continue
		var h: Array = hist[s]
		if h.size() < 2:
			continue
		var p := float(h[h.size() - 1])
		var d1 := p / float(h[h.size() - 2]) - 1.0
		var d5 := (p / float(h[h.size() - 6]) - 1.0) if h.size() >= 6 else 0.0
		var ch := d1 if absf(d1) >= 0.10 else (d5 if absf(d5) >= 0.25 else 0.0)
		if ch == 0.0:
			continue
		alert_cd[s] = _day() + 8
		var n := int(held[s]["n"])
		var line := "%s : %+d %% (%s l'action). Tes %d actions valent %s." % [STOCKS[s]["nom"], int(round(ch * 100.0)), main._usd(p), n, main._usd(p * n)]
		if ch > 0.0:
			ups.append(line)
		else:
			downs.append(line)
	if ups.is_empty() and downs.is_empty():
		return
	# pas de journal à part : les alertes vont dans l'encadré « Économie » du prochain journal, et un bandeau prévient tout de suite
	for l in ups:
		main.econ_alerts.append("▲ " + String(l))
	for l2 in downs:
		main.econ_alerts.append("▼ " + String(l2))
	if not downs.is_empty():
		main.show_banner("Wall Street : %s s'effondre%s." % [String(STOCKS[_first(downs)]["nom"]), " (et d'autres de tes valeurs)" if downs.size() > 1 else ""])
	else:
		main.show_banner("Wall Street : %s s'envole%s." % [String(STOCKS[_first(ups)]["nom"]), " (et d'autres de tes valeurs)" if ups.size() > 1 else ""])


func _first(lines: Array) -> String:
	# retrouve l'action citée en tête de la première ligne
	for s in STOCKS:
		if String(lines[0]).trim_prefix("▲ ").trim_prefix("▼ ").begins_with(String(STOCKS[s]["nom"])):
			return s
	return STOCKS.keys()[0]


# ------------------------------------------------------------------ actions

func value() -> float:
	var v := 0.0
	for s in held:
		v += float(held[s]["n"]) * float(price[s])
	for p in props:
		v += prop_value(p)
	return v


## ce qui est au nom du prête-nom (titres et immeubles)
func pn_value() -> float:
	var v := 0.0
	for s in held:
		v += float(held[s].get("pn", 0)) * float(price[s])
	for p in pn_props:
		if props.has(p):
			v += prop_value(p)
	return v


## la part du portefeuille à ton nom : la seule que voient le fisc, le FBI et les familles
func visible_value() -> float:
	return maxf(0.0, value() - pn_value())


func _ensure_nominee() -> void:
	if not nominee.is_empty():
		return
	var n := int(get_meta("pn_rank", 0)) + 1
	set_meta("pn_rank", n)
	nominee = {"nom": PN_NAMES[randi() % PN_NAMES.size()], "metier": PN_JOBS[randi() % PN_JOBS.size()], "avidite": randf_range(0.05, 0.25), "depuis": _day(), "n": n}
	main.notif("histoire", "🕴", "Nouveau prête-nom", "%s, %s, signera les titres achetés en argent sale." % [nominee["nom"], nominee["metier"]])


func buy(s: String, n: int, dirty: bool) -> void:
	var cost := float(price[s]) * n
	if dirty:
		cost *= 1.1
		if main.dirty_cash() < cost:
			return
		main.pay_dirty(cost)
		emp.evidence = minf(100.0, float(emp.evidence) + cost / 40000.0)
		_ensure_nominee()
	else:
		if main.money < cost:
			return
		main.money -= cost
	main.book("bourse", -cost)
	var h: Dictionary = held.get(s, {"n": 0, "cout": 0.0})
	h["n"] = int(h["n"]) + n
	h["cout"] = float(h["cout"]) + cost
	if dirty:
		h["pn"] = int(h.get("pn", 0)) + n
	held[s] = h
	emp.refresh()


func sell(s: String, n: int) -> void:
	if not held.has(s):
		return
	var h: Dictionary = held[s]
	n = mini(n, int(h["n"]))
	if n <= 0:
		return
	var g := float(price[s]) * n * 0.99
	var basis := float(h["cout"]) * n / float(h["n"])
	gains += g - basis
	h["cout"] = float(h["cout"]) - basis
	h["n"] = int(h["n"]) - n
	h["pn"] = mini(int(h.get("pn", 0)), int(h["n"]))          # on vend d'abord ce qui est à ton nom
	if int(h["n"]) <= 0:
		held.erase(s)
	main.money += g
	main.book("bourse", g)
	if pump.has(s):
		emp.evidence = minf(100.0, float(emp.evidence) + 4.0)
		main.show_banner("La Commission des opérations de Bourse (SEC) s'intéresse à tes ventes de %s." % STOCKS[s]["nom"])
	if main.succ != null and gains >= 50000.0:
		main.succ.unlock("wallstreet")
	emp.refresh()


func buy_tip(s: String) -> void:
	var cost := 1500.0
	if main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	main.book("corruption", -cost)
	var up := randf() < 0.75
	tips[s] = {"jusqu": _day() + 5, "drift": 0.05 if up else -0.05}
	main._event_dialog("Un tuyau", "Un banquier de LaSalle Street te glisse à l'oreille : « %s va %s dans les jours qui viennent. Vous ne tenez pas ça de moi. »" % [STOCKS[s]["nom"], "s'envoler" if up else "s'écrouler"], [["Merci", func(): pass]])


func do_pump(s: String) -> void:
	if pump.has(s) or main.dirty_cash() < 3000.0:
		return
	main.pay_dirty(3000.0)
	main.book("corruption", -3000.0)
	pump[s] = {"jusqu": _day() + 4}
	main.show_banner("Des chroniqueurs financiers bien payés vantent %s. Le cours va grimper… puis s'effondrer : vends à temps !" % STOCKS[s]["nom"])


# ------------------------------------------------------------------ immobilier

func prop_index(p: String) -> float:
	var y := float(_year()) + float(main.cal_date()[1]) / 12.0
	var idx := 1.0
	if y < 1940.0:
		idx = 0.85 + (y - 1930.0) * 0.015
	else:
		idx = 1.0 + (y - 1940.0) * 0.035
	if PROPS[p].get("speculatif", false):
		if y >= 1946.0:
			idx *= 1.0 + minf(4.0, (y - 1946.0) * 0.35)
		else:
			idx *= 0.9
	return idx


func prop_price(p: String) -> float:
	return snappedf(float(PROPS[p]["prix"]) * prop_index(p), 100.0)


func prop_value(p: String) -> float:
	return prop_price(p) * 0.95


func buy_prop(p: String, dirty: bool) -> void:
	if props.has(p) or _year() < int(PROPS[p].get("annee", 1900)):
		return
	var cost := prop_price(p) * (1.1 if dirty else 1.0)
	if dirty:
		if main.dirty_cash() < cost:
			return
		main.pay_dirty(cost)
		emp.evidence = minf(100.0, float(emp.evidence) + cost / 40000.0)
		_ensure_nominee()
		pn_props[p] = true
	else:
		if main.money < cost:
			return
		main.money -= cost
	main.book("bourse", -cost)
	props[p] = cost
	main.show_banner(("%s est à toi (au nom de %s)." % [PROPS[p]["nom"], nominee.get("nom", "ton prête-nom")]) if dirty else ("%s est à toi." % PROPS[p]["nom"]))
	if main.succ != null and props.size() >= 4:
		main.succ.unlock("proprio")
	emp.refresh()


func sell_prop(p: String) -> void:
	if not props.has(p):
		return
	var g := prop_value(p)
	gains += g - float(props[p])
	props.erase(p)
	pn_props.erase(p)
	main.money += g
	main.book("bourse", g)
	if main.succ != null and gains >= 50000.0:
		main.succ.unlock("wallstreet")
	emp.refresh()


# ------------------------------------------------------------------ le prête-nom

func _nominee_day() -> void:
	if nominee.is_empty() or pn_value() <= 0.0 or _day() < pn_cd or bool(main.in_title):
		return
	var ev := float(emp.evidence)
	# le FBI remonte jusqu'à lui quand le dossier est lourd
	if bool(emp.fed_active) and ev >= 70.0 and randf() < 0.02:
		pn_cd = _day() + 12
		_fbi_summons()
		return
	# il devient gourmand : plus il l'est, plus il réclame souvent (et plus cher)
	var g := float(nominee["avidite"])
	if randf() < 0.015 + g * 0.05:
		pn_cd = _day() + 8
		_demand()


func _demand() -> void:
	var g := float(nominee["avidite"])
	var amt := snappedf(pn_value() * (0.03 + g * 0.08), 50.0)
	var nm := String(nominee["nom"])
	var txt := "%s, ton prête-nom, passe à Joe's : « Mon nom est sur %s de titres et de murs, patron. Si le fisc tombe, c'est moi qui prends. Je veux %s de plus. »" % [nm, main._usd(pn_value()), main._usd(amt)]
	if g >= 0.6:
		txt += "\n\nC'est la %s fois. Il commence à se croire indispensable." % ("troisième" if g < 0.8 else "énième")
	main.auto_pause("prête-nom")
	main._event_dialog("🕴 Le prête-nom réclame", txt, [
		["Payer · %s sale" % main._usd(amt), func(): _pay_demand(amt)],
		["Refuser", func(): _refuse()],
		["Lui coller une balle", func(): shoot_nominee("gourmand")],
	])


func _pay_demand(amt: float) -> void:
	if main.dirty_cash() < amt:
		main.show_banner("Pas assez d'argent sale : il repart les mains vides… et de mauvaise humeur.")
		_refuse()
		return
	main.pay_dirty(amt)
	main.book("corruption", -amt)
	nominee["avidite"] = minf(1.0, float(nominee["avidite"]) + 0.15)
	main.show_banner("%s empoche %s. Il reviendra." % [nominee["nom"], main._usd(amt)])


## refusé, il « oublie » une partie de ce qui est à son nom
func _refuse() -> void:
	var lost := 0.0
	var keys: Array = pn_props.keys()
	if not keys.is_empty() and randf() < 0.4:
		var p: String = keys[randi() % keys.size()]
		lost = prop_value(p)
		props.erase(p)
		pn_props.erase(p)
		main.notif("alerte", "🕴", "%s a revendu %s" % [nominee["nom"], PROPS[p]["nom"]], "C'était à son nom : impossible de porter plainte (%s perdus)." % main._usd(lost))
	else:
		var frac := randf_range(0.2, 0.35)
		for s in held.keys():
			var h: Dictionary = held[s]
			var k := int(float(h.get("pn", 0)) * frac)
			if k <= 0:
				continue
			lost += float(k) * float(price[s])
			h["cout"] = float(h["cout"]) * float(int(h["n"]) - k) / float(int(h["n"]))
			h["n"] = int(h["n"]) - k
			h["pn"] = int(h["pn"]) - k
			if int(h["n"]) <= 0:
				held.erase(s)
		main.notif("alerte", "🕴", "%s a « oublié » des titres" % nominee["nom"], "Il a vendu pour son compte %s d'actions à son nom." % main._usd(lost))
	nominee["avidite"] = maxf(0.0, float(nominee["avidite"]) - 0.1)
	emp.refresh()


func _fbi_summons() -> void:
	var nm := String(nominee["nom"])
	var cost := snappedf(2500.0 * float(main.era_price_mult()), 50.0)
	main.auto_pause("prête-nom convoqué")
	main._event_dialog("🕴 Le FBI convoque ton prête-nom", "Les fédéraux ont remonté une piste : %s, %s, signe beaucoup de titres pour un homme de sa condition. Il est convoqué demain au Bureau.\n\nS'il parle, tout ce qui est à son nom (%s) devient ta fortune visible, et le dossier s'alourdit." % [nm, nominee["metier"], main._usd(pn_value())], [
		["Le payer pour qu'il se taise · %s sale" % main._usd(cost), func(): _hush(cost)],
		["Le laisser y aller", func(): _talks()],
		["Lui coller une balle avant", func(): shoot_nominee("fbi")],
	])


func _hush(cost: float) -> void:
	if main.dirty_cash() < cost:
		_talks()
		return
	main.pay_dirty(cost)
	main.book("corruption", -cost)
	nominee["avidite"] = minf(1.0, float(nominee["avidite"]) + 0.1)
	if randf() < 0.65:
		main.notif("bon", "🕴", "%s n'a rien dit" % nominee["nom"], "« Je signe ce qu'on me donne à signer, monsieur l'agent. »")
	else:
		_talks()


func _talks() -> void:
	# tout repasse à ton nom
	for s in held:
		held[s]["pn"] = 0
	pn_props.clear()
	emp.evidence = minf(100.0, float(emp.evidence) + 4.0)
	main.notif("alerte", "🕴", "%s a parlé" % nominee["nom"], "Les fédéraux savent à qui sont ses titres : ils comptent maintenant dans ta fortune visible. Preuves +4.")
	nominee = {}
	emp.refresh()


## « trop gourmand » ou trop bavard : une balle, et un nouveau prête-nom signe un faux testament
func shoot_nominee(why: String) -> void:
	if nominee.is_empty():
		return
	var nm := String(nominee["nom"])
	main.heat = minf(100.0, float(main.heat) + 6.0)
	if bool(emp.fed_active):
		emp.evidence = minf(100.0, float(emp.evidence) + (3.0 if why == "fbi" else 2.0))
	var found := randf() < 0.25
	if found:
		main.headline("UN HOMME D'AFFAIRES REPÊCHÉ DANS LA CHICAGO RIVER", "Le corps de %s, %s, a été retrouvé hier près du pont de Wells Street, une balle dans la nuque. La police parle d'un « règlement de comptes ». Ses affaires étaient, dit-on, florissantes." % [nm, nominee["metier"]])
	nominee = {}
	_ensure_nominee()
	main.notif("alerte", "🔫", "%s ne réclamera plus rien" % nm, "Un faux testament passe ses titres et ses immeubles à %s. Pression +6%s." % [nominee["nom"], ", le corps a été retrouvé" if found else ""])
	emp.refresh()


# ------------------------------------------------------------------ l'onglet

func _spark(s: String) -> Control:
	var ctl := Control.new()
	ctl.custom_minimum_size = Vector2(120, 28)
	ctl.draw.connect(_draw_spark.bind(ctl, s))
	return ctl


func _draw_spark(ctl: Control, s: String) -> void:
	var h: Array = hist.get(s, [])
	if h.size() < 2:
		return
	var lo := 1e9
	var hi := -1e9
	for v in h:
		lo = minf(lo, float(v))
		hi = maxf(hi, float(v))
	var span := maxf(0.01, hi - lo)
	var pts := PackedVector2Array()
	for i in h.size():
		pts.append(Vector2(i * 120.0 / (h.size() - 1), 26.0 - (float(h[i]) - lo) / span * 24.0))
	var col := GREEN if float(h[h.size() - 1]) >= float(h[0]) else RED
	ctl.draw_polyline(pts, col, 1.5)


func tab(c: VBoxContainer) -> void:
	c.add_child(main._lbl("📈 La Bourse de Chicago", 20, GOLD))
	c.add_child(main._wrap("Les cours bougent chaque jour et suivent l'histoire : la guerre fait monter l'armement, la télévision fait exploser la radio, les autoroutes tuent le chemin de fer… Dividendes tous les 10 jours (1,2 %%). Payer via un prête-nom avec de l'argent sale coûte 10 %% de plus, mais la revente rapporte de l'argent propre. Portefeuille et immeubles : %s · plus-values réalisées : %s." % [main._usd(value()), main._usd(gains)], 12, MUTED))
	if not nominee.is_empty():
		var nr := HBoxContainer.new()
		nr.add_theme_constant_override("separation", 10)
		var g := float(nominee["avidite"])
		nr.add_child(main._wrap("🕴 Prête-nom : %s, %s · à son nom : %s (invisible pour le fisc, le FBI et les familles) · avidité %d %%" % [nominee["nom"], nominee["metier"], main._usd(pn_value()), int(g * 100)], 13, RED if g >= 0.6 else GOLD, 700))
		nr.add_child(main._btn("🔫 Lui coller une balle", func(): shoot_nominee("gourmand"), 12))
		c.add_child(nr)
		c.add_child(main._wrap("À ton nom (fortune visible) : %s. On vend d'abord ce qui est à ton nom. S'il devient trop gourmand, il réclame ; refusé, il « oublie » des titres ; et quand le dossier fédéral est lourd, le FBI peut le convoquer." % main._usd(visible_value()), 11, MUTED))
	for s in STOCKS:
		if not listed(s):
			continue
		var ss: String = s
		var p := float(price[s])
		var h: Array = hist[s]
		var ch := (p / float(h[0]) - 1.0) * 100.0 if h.size() > 0 else 0.0
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		r.add_child(main._fixed(main._lbl(String(STOCKS[s]["nom"]), 13, CREAM), 250))
		r.add_child(main._fixed(main._lbl("%s  %+.0f %%" % [main._usd(p), ch], 13, GREEN if ch >= 0.0 else RED), 120))
		r.add_child(_spark(s))
		var nh := int(held.get(s, {"n": 0})["n"])
		var npn := int(held.get(s, {}).get("pn", 0))
		var al = main._lbl("%d act." % nh + (" (%d p.-n.)" % npn if npn > 0 else ""), 12, GOLD if nh > 0 else MUTED)
		if npn > 0:
			al.tooltip_text = "%d au nom du prête-nom" % npn
			al.mouse_filter = Control.MOUSE_FILTER_STOP
		r.add_child(main._fixed(al, 120))
		c.add_child(r)
		r = HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		r.add_child(main._fixed(Control.new(), 30))
		for n in [10, 100, 1000]:
			var nn: int = n
			var b = main._btn("+%d" % n, func(): buy(ss, nn, false), 11)
			b.disabled = main.money < p * n
			b.tooltip_text = "Acheter %d actions (argent propre) : %s" % [n, main._usd(p * n)]
			r.add_child(b)
		var bd = main._btn("+100 prête-nom (sale)", func(): buy(ss, 100, true), 11)
		bd.disabled = main.dirty_cash() < p * 110.0
		r.add_child(bd)
		var bs = main._btn("Tout vendre", func(): sell(ss, 1000000), 11)
		bs.disabled = nh <= 0
		r.add_child(bs)
		var bt = main._btn_s("Tuyau 1 500 $", func(): buy_tip(ss), 11)
		bt.disabled = main.dirty_cash() < 1500.0 or tips.has(s)
		r.add_child(bt)
		if main.jrn != null and main.jrn.paper:
			var bp = main._btn_s("Faire monter (3 000 $)", func(): do_pump(ss), 11)
			bp.disabled = main.dirty_cash() < 3000.0 or pump.has(s)
			bp.tooltip_text = "Ton journal et quelques chroniqueurs vantent l'action 4 jours, puis elle s'effondre. Vendre pendant la hausse attire la SEC."
			r.add_child(bp)
		c.add_child(r)
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🏢 Immobilier", 18, GOLD))
	c.add_child(main._wrap("Des loyers propres chaque jour, et des murs qui prennent de la valeur avec le boom d'après-guerre. Revente à 95 % de la valeur du moment.", 12, MUTED))
	for p2 in PROPS:
		var pp: String = p2
		var d: Dictionary = PROPS[p2]
		if not props.has(p2) and _year() < int(d.get("annee", 1900)) and not main.menu_all():
			continue
		var r2 := HBoxContainer.new()
		r2.add_theme_constant_override("separation", 8)
		r2.add_child(main._fixed(main._lbl(("✓ " if props.has(p2) else "") + String(d["nom"]) + ("  🕴" if pn_props.has(p2) else ""), 13, GREEN if props.has(p2) else CREAM), 380))
		r2.add_child(main._fixed(main._lbl(("loyer %s/j" % main._usd(float(d["loyer"]) * main.era_price_mult())) if float(d["loyer"]) > 0.0 else "spéculatif", 12, MUTED), 120))
		if props.has(p2):
			r2.add_child(main._lbl("valeur %s (payé %s)" % [main._usd(prop_value(p2)), main._usd(float(props[p2]))], 12, GREEN if prop_value(p2) >= float(props[p2]) else RED))
			r2.add_child(main._btn("Vendre", func(): sell_prop(pp), 12))
		elif _year() < int(d.get("annee", 1900)):
			r2.add_child(main._lbl("🔒 dès %d" % int(d["annee"]), 12, MUTED))
		else:
			var pr := prop_price(p2)
			var b1 = main._btn("Acheter %s" % main._usd(pr), func(): buy_prop(pp, false), 12)
			b1.disabled = main.money < pr
			r2.add_child(b1)
			var b2 = main._btn("Prête-nom (sale) %s" % main._usd(pr * 1.1), func(): buy_prop(pp, true), 12)
			b2.disabled = main.dirty_cash() < pr * 1.1
			r2.add_child(b2)
		c.add_child(r2)
		c.add_child(main._wrap("      " + String(d["info"]), 11, MUTED))


func save_data() -> Dictionary:
	return {"price": price, "hist": hist, "held": held, "props": props, "tips": tips, "pump": pump, "crashes": crashes, "suez": suez, "suez_until": suez_until, "fuel_runs": fuel_runs, "crisis_until": crisis_until, "crisis_name": crisis_name, "rescued": rescued, "gains": gains, "alert_cd": alert_cd, "prete_nom": nominee, "pn_props": pn_props.keys(), "pn_cd": pn_cd, "pn_rank": int(get_meta("pn_rank", 0))}


func load_data(d: Dictionary) -> void:
	var pr = d.get("price", {})
	if typeof(pr) == TYPE_DICTIONARY:
		for s in pr:
			if STOCKS.has(String(s)):
				price[String(s)] = float(pr[s])
	var hs = d.get("hist", {})
	if typeof(hs) == TYPE_DICTIONARY:
		for s2 in hs:
			if STOCKS.has(String(s2)) and typeof(hs[s2]) == TYPE_ARRAY:
				hist[String(s2)] = hs[s2]
	held = {}
	var hd = d.get("held", {})
	if typeof(hd) == TYPE_DICTIONARY:
		for s3 in hd:
			if STOCKS.has(String(s3)):
				held[String(s3)] = {"n": int(hd[s3].get("n", 0)), "cout": float(hd[s3].get("cout", 0.0)), "pn": int(hd[s3].get("pn", 0))}
	props = {}
	var pp = d.get("props", {})
	if typeof(pp) == TYPE_DICTIONARY:
		for p in pp:
			if PROPS.has(String(p)):
				props[String(p)] = float(pp[p])
	tips = d.get("tips", {}) if typeof(d.get("tips", {})) == TYPE_DICTIONARY else {}
	pump = d.get("pump", {}) if typeof(d.get("pump", {})) == TYPE_DICTIONARY else {}
	alert_cd = {}
	var ac = d.get("alert_cd", {})
	if typeof(ac) == TYPE_DICTIONARY:
		for k in ac:
			alert_cd[String(k)] = int(ac[k])
	crashes = []
	crisis_until = int(d.get("crisis_until", -1))
	suez = int(d.get("suez", 0))
	suez_until = int(d.get("suez_until", -1))
	fuel_runs = []
	for fr in d.get("fuel_runs", []):
		if typeof(fr) == TYPE_DICTIONARY:
			fuel_runs.append({"mise": float(fr.get("mise", 0.0)), "jour": int(fr.get("jour", 0))})
	crisis_name = String(d.get("crisis_name", ""))
	rescued = float(d.get("rescued", 0.0))
	for cy in d.get("crashes", []):
		crashes.append(int(cy))
	gains = float(d.get("gains", 0.0))
	var nmn = d.get("prete_nom", {})
	nominee = nmn if typeof(nmn) == TYPE_DICTIONARY and nmn.has("nom") else {}
	pn_props = {}
	for p4 in d.get("pn_props", []):
		if props.has(String(p4)):
			pn_props[String(p4)] = true
	pn_cd = int(d.get("pn_cd", 0))
	set_meta("pn_rank", int(d.get("pn_rank", 0)))
