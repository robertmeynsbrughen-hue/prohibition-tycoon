extends Node
## La couche stratégie : la famille du boss.
## Carte de Chicago et quartiers, familles rivales, hommes de main, racket,
## attaques (fusillades en 3D), speakeasies, blanchiment, agent fédéral,
## expérience et arbre de compétences du boss.

const E := preload("res://scripts/empire_data.gd")
const BC := preload("res://scripts/boss_creator.gd")
const D := preload("res://scripts/data.gd")
const P := preload("res://scripts/props.gd")
const GUNS := preload("res://scripts/guns.gd")
const PERSON := preload("res://scripts/person.gd")
const CITYMAP := preload("res://scripts/citymap.gd")

const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

var main
var pol                         # politics.gd : corruption, contrebande, lieutenants, diplomatie…

# ------------------------------------------------------------------ le boss
var xp := 0
var level := 1
var points := 0
var heir_points := 0            # points de compétence mis de côté pour former l'héritier
var skills := {}

# ------------------------------------------------------------------ territoire et famille
var districts := {}             # id -> {owner, defense, speakeasy}
var rivals := {}                # id -> {men: float, alive: bool}
var men: Array = []             # hommes de main : {id, nom, combat, loyaute, poste}
var recruits: Array = []
var next_man_id := 1
var dirty := 0.0                # argent sale accumulé
var fronts: Array = []          # façades de blanchiment possédées
var evidence := 0.0             # preuves des fédéraux (0-100)
var fed_active := false
var resurgence_cd := 0
var log_lines: Array = []
var armory := {}                # équipement en stock : id -> nombre
var boss := {"arme": "", "protection": "", "blesse": 0}
var offer_boss := false
var owned_cars: Array = ["cadillac"]
var boss_car := "cadillac"
var car_mods := {}
var morning_car := ""            # voiture du Parrain le matin : "" = au hasard, "garage", ou rolls / hispano / bugatti               # voiture -> réglages du garage (blindage, moteur…)
var trial := {}                 # procès fédéral en préparation
var convictions := 0            # condamnations du boss (3 = fin de partie)
var speak_rev_today := 0.0
var parrain := 0.0              # compte personnel du Parrain (argent propre)
var parrain_share := 1.0        # part de l'argent blanchi versée au compte
var garage_view := ""           # voiture affichée dans l'aperçu du garage
var collection: Array = []      # objets de collection achetés
var first_bottle := {}          # la première bouteille de Joe's : {"sp", "annee", "expo"}
var first_brew := ""
var brothels: Array = []        # villes où la famille tient une maison close (sous la planque de l'hôtel)
const BROTHEL_GIRLS := 5
const BROTHEL_HEAT := 2.5       # pression ajoutée chaque jour par maison close
var casinos: Array = []         # villes où la famille tient un casino clandestin (dans l'hôtel, sous la planque)
const CASINO_HEAT := 2.0
const CASINO_START := [1940, 1, 1]            # spiritueux de la toute première fournée produite par le joueur
var press_cd := 0              # prochaine campagne de presse possible (jour)
var kane_discredit := 0        # Kane discrédité jusqu'à ce jour
var press_jury := 0.0          # bonus d'acquittement offert par la presse
var stv_year := 0              # année du dernier « 14 février »
var pending_funerals: Array = []   # morts à enterrer
var agent_gen := 0               # 0 : Walter Kane ; 1, 2… : ses successeurs après une mutation
var pending_driveby := ""       # vendetta : mitraillage de Joe's programmé
var city := "chicago"           # ville affichée sur la carte
var cities_open: Array = ["chicago"]
var last_income := 0.0          # racket + speakeasies de la dernière journée
var missions: Array = []        # missions en cours (racket) : {type, k, ids, start, end}
var offer := {}                 # camion rival repéré (notification à gauche)
var _offer_t := 0.0
var _miss_t := 0.0
var _map_t := 0.0

# ------------------------------------------------------------------ scènes 3D (fusillades)
var scene := {}
var fx: Array = []              # {node, ttl}
var holes_node: Node3D

# ------------------------------------------------------------------ interface
var ui := {}
var tab := "carte"
var sel := "maxwell"


func setup(m) -> void:
	main = m
	_new_defaults()
	holes_node = Node3D.new()
	main.level0.add_child(holes_node)
	_build_ui()


func _new_defaults() -> void:
	districts = {}
	for k in E.DISTRICTS:
		var dd: Dictionary = E.DISTRICTS[k]
		var own: String = dd["owner"]
		var def := 0
		if own != "neutre" and own != "joueur":
			def = 2 + int(dd["richesse"]) * 2
		districts[k] = {"owner": own, "defense": def, "speakeasy": false}
	rivals = {}
	for r in E.RIVALS:
		rivals[r] = {"men": float(E.RIVALS[r]["men"]), "alive": true}
	men = []
	var vito := _random_man(6)
	vito["nom"] = "Vito « la Gâchette » Russo"
	vito["poste"] = "bar"
	men.append(vito)
	var sal := _random_man(5)
	sal["nom"] = "Sal « le Muet » Greco"
	sal["poste"] = "bar"
	men.append(sal)
	_refresh_recruits()


# ================================================================== BOSS : EXPÉRIENCE ET COMPÉTENCES

func rank(id: String) -> int:
	return int(skills.get(id, 0))


func add_xp(kind: String, mult := 1.0) -> void:
	var gain := int(round(float(E.XP.get(kind, 0)) * mult * (0.5 if boss_in_prison() else 1.0)))
	if gain <= 0:
		return
	xp += gain
	while xp >= E.xp_needed(level):
		xp -= E.xp_needed(level)
		level += 1
		points += 1
		main.show_banner("Le boss passe au niveau %d ! +1 point de compétence (Famille → Boss, touche K)." % level)
		main.play_sfx("cash")
		_log("Le boss passe au niveau %d." % level)
		if _visible() and tab == "f_parrain":
			refresh()


func xp_need() -> int:
	return E.xp_needed(level)


func can_learn(id: String) -> bool:
	var sd: Dictionary = E.SKILLS[id]
	if rank(id) >= int(sd["max"]):
		return false
	var req: String = sd["req"]
	return req == "" or rank(req) > 0


func learn(id: String) -> void:
	if points <= 0 or not can_learn(id):
		return
	skills[id] = rank(id) + 1
	points -= 1
	main.play_sfx("cash")
	main.show_banner("Compétence apprise : %s (rang %d)." % [E.SKILLS[id]["nom"], rank(id)])
	refresh()


# ================================================================== HOMMES DE MAIN

func _random_man(combat := -1) -> Dictionary:
	if combat < 0:
		combat = clampi(int(randfn(5.0, 1.8)), 2, 9)
	var nm := "%s « %s » %s" % [E.FIRST_NAMES[randi() % E.FIRST_NAMES.size()], E.NICKNAMES[randi() % E.NICKNAMES.size()], E.LAST_NAMES[randi() % E.LAST_NAMES.size()]]
	var m := {"id": next_man_id, "nom": nm, "combat": combat, "loyaute": randf_range(55.0, 80.0), "poste": "libre", "xp": 0,
		"spec": E.SPECS.keys()[randi() % E.SPECS.size()] if randf() < 0.6 else ""}
	next_man_id += 1
	return m


func _refresh_recruits() -> void:
	recruits = []
	for i in randi_range(2, 3):
		recruits.append(_random_man())


func salary(m: Dictionary) -> float:
	return (2.0 + int(m["combat"]) * 0.6) * (1.0 - 0.15 * rank("recruteur")) * main.wage_mult() * (0.9 if perk("docker") else 1.0)


func signing(m: Dictionary) -> float:
	return snappedf(int(m["combat"]) * 15.0 * (1.0 - 0.15 * rank("recruteur")), 1.0)


func daily_costs() -> float:
	var c := 0.0
	for m in men:
		if main.org == null or not main.org.in_crew(int(m["id"])):
			c += salary(m)              # les hommes d'un caporegime sont payés sur son budget
		if m["poste"] == "hopital":
			c += 5.0 * float(main.era_price_mult())
	c += upkeep()
	return c


func upkeep() -> float:
	# le train de vie de l'empire : chaque quartier tenu exige ses enveloppes (flics, élus, indics),
	# et chaque ville ouverte un état-major. Plus l'empire est grand, plus il coûte.
	var n := owned(false).size()
	var e := float(main.era_price_mult())
	return (n * 9.0 + n * n * 0.35 + maxi(0, cities_open.size() - 1) * 120.0) * e


func fortune_heat() -> float:
	# une fortune trop visible attire le fisc et les fédéraux : preuves en plus chaque jour
	var tot := float(main.money) + float(dirty) + float(parrain)
	var t := 40000.0 * float(main.era_price_mult())
	if tot <= t:
		return 0.0
	return minf(2.0, (tot - t) / (t * 3.0))


func recruit(idx: int) -> void:
	if idx < 0 or idx >= recruits.size():
		return
	var m: Dictionary = recruits[idx]
	var cost := signing(m)
	if main.dirty_cash() < cost:
		main.show_banner("Pas assez d'argent pour la prime d'embauche.")
		return
	main.pay_dirty(cost)
	recruits.remove_at(idx)
	men.append(m)
	add_xp("recrue")
	_log("%s rejoint la famille." % m["nom"])
	refresh()


func fire(id: int) -> void:
	for m in men:
		if int(m["id"]) == id:
			if m["poste"] in ["mission", "hopital", "prison"]:
				main.show_banner("%s n'est pas là (%s) : attends son retour pour le renvoyer." % [m["nom"], post_name(m["poste"]).to_lower()])
				return
			men.erase(m)
			_log("%s est renvoyé." % m["nom"])
			break
	update_guards()
	refresh()


func cycle_post(id: int) -> void:
	var order := ["libre", "bar", "escorte"]
	for m in men:
		if int(m["id"]) == id:
			var p: String = m["poste"]
			if p in ["mission", "hopital", "prison"]:
				main.show_banner("%s n'est pas disponible (%s)." % [m["nom"], post_name(p).to_lower()])
				return
			var i := order.find(p)
			m["poste"] = order[(i + 1) % order.size()] if i >= 0 else "libre"
	update_guards()
	refresh()


func bonus_all() -> void:
	var cost := 5.0 * men.size()
	if men.is_empty() or main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	for m in men:
		m["loyaute"] = minf(100.0, float(m["loyaute"]) + 10.0)
	main.show_banner("Une enveloppe pour chacun : la loyauté remonte.")
	refresh()


func men_at(poste: String) -> Array:
	var out := []
	for m in men:
		if m["poste"] == poste:
			out.append(m)
	return out


func spec_count(spec: String, list: Array = []) -> int:
	var n := 0
	for m in (men if list.is_empty() else list):
		if String(m.get("spec", "")) == spec:
			n += 1
	return n


func man_rank(m: Dictionary) -> String:
	var r := "Recrue"
	for e in E.RANKS:
		if int(m.get("xp", 0)) >= int(e[0]):
			r = String(e[1])
	return r


func man_xp(list: Array, amount: int) -> void:
	# l'expérience du feu : un rang de plus = +1 en combat, et un surnom gagné en devenant Vétéran
	for m in list:
		if typeof(m) != TYPE_DICTIONARY or not men.has(m):
			continue
		var before := man_rank(m)
		m["xp"] = int(m.get("xp", 0)) + amount
		var after := man_rank(m)
		if after != before:
			m["combat"] = mini(12, int(m["combat"]) + 1)
			var msg := "%s devient %s (combat %d)." % [m["nom"], after.to_lower(), int(m["combat"])]
			if after == "Vétéran" and not bool(m.get("glorieux", false)):
				m["glorieux"] = true
				var parts: PackedStringArray = String(m["nom"]).split(" « ")
				var g: String = E.GLORY[randi() % E.GLORY.size()]
				if parts.size() > 1:
					var tail: PackedStringArray = parts[1].split(" » ")
					m["nom"] = "%s « %s » %s" % [parts[0], g, tail[tail.size() - 1]]
				msg += " Les gars l'appellent désormais « %s »." % g
			main.show_banner(msg)
			_log(msg)


func power(list: Array) -> float:
	var s := 0.0
	for m in list:
		s += float(int(m["combat"]) + equip_bonus(m) + (2 if String(m.get("spec", "")) == "tireur" else 0)) * (0.6 + float(m["loyaute"]) / 250.0)
	return s * (1.0 + 0.12 * rank("tireur")) * (1.3 if rank("thompson") > 0 else 1.0)


func post_name(p: String) -> String:
	if E.POSTES.has(p):
		return E.POSTES[p]
	if E.DISTRICTS.has(p):
		return "Garnison : " + E.DISTRICTS[p]["nom"]
	if p == "mission":
		return "En mission"
	if p == "hopital":
		return "À l'hôpital"
	if p == "prison":
		return "En prison"
	return p


func update_guards() -> void:
	var n := men_at("bar").size()
	for i in main.guards.size():
		main.guards[i].visible = i < n
	main.update_extra_guards(men_at("bar"))
	sync_guard_guns()
	main.refresh_boss_figure()


func sync_guard_guns() -> void:
	# chaque homme de garde au bar tient son arme en main
	if main == null or main.guards.is_empty():
		return
	var at_bar := men_at("bar")
	for i in main.guards.size():
		var gd = main.guards[i]
		if gd == null or not is_instance_valid(gd):
			continue
		var w := ""
		if i < at_bar.size():
			w = String(at_bar[i].get("arme", ""))
		gd.set_weapon(w if E.EQUIP.has(w) else "")


func boss_profile() -> Dictionary:
	var p = boss.get("profil", {})
	if typeof(p) != TYPE_DICTIONARY or p.is_empty():
		return BC.default_profile()
	return p


func boss_name() -> String:
	return BC.full_name(boss_profile())


func perk(id: String) -> bool:
	return String(boss_profile().get("parcours", "")) == id


func _kill_man(m: Dictionary, why: String) -> void:
	if fed_active:
		evidence = minf(100.0, evidence + 2.0)
	men.erase(m)
	main.stat_add("hommes_perdus")
	_log("%s %s." % [m["nom"], why])
	pending_funerals.append(String(m["nom"]))


# ================================================================== HÔPITAL ET PRISON

func _casualty(m: Dictionary, where: String) -> String:
	# un homme touché n'est plus forcément mort : souvent, il finit à l'hôpital
	var death := 0.4 * (1.0 - equip_prot(m) * 0.5) * (0.7 if spec_count("infirmier") > 0 else 1.0)
	if randf() < death:
		_kill_man(m, "est mort " + where)
		return "%s est mort %s." % [m["nom"], where]
	var days := randi_range(2, 5)
	m["poste"] = "hopital"
	m["jusqu"] = int(main.day) + days
	_log("%s blessé %s : %d jours d'hôpital." % [m["nom"], where, days])
	update_guards()
	return "%s est blessé %s : %d jours d'hôpital." % [m["nom"], where, days]


func _arrest(m: Dictionary, where: String) -> String:
	var days := randi_range(6, 12)
	if pol != null and pol.has_contact("procureur"):
		days = maxi(2, int(days / 2))
	m["poste"] = "prison"
	m["jusqu"] = int(main.day) + days
	main.stat_add("arrestations")
	_log("%s arrêté à %s (%d jours)." % [m["nom"], where, days])
	update_guards()
	return "%s a été arrêté : %d jours de prison, sauf caution (Famille → Hommes de main)." % [m["nom"], days]


func bail_cost(m: Dictionary) -> float:
	return snappedf((40.0 + int(m["combat"]) * 10.0) * float(main.era_price_mult()), 5.0)


func lawyer_cost() -> float:
	return snappedf(60.0 * float(main.era_price_mult()), 5.0)


func lawyer_chance() -> float:
	var c := 0.6
	if pol != null and pol.has_contact("juge"):
		c += 0.2
	if pol != null and pol.has_lt("consigliere"):
		c += 0.1
	return minf(c, 0.95)


func _talk_chance(m: Dictionary) -> float:
	# plus il est déloyal, plus il risque de se mettre à table
	return clampf(0.08 * (1.4 - float(m["loyaute"]) / 100.0), 0.01, 0.15)


func _find_man(id: int) -> Dictionary:
	for m in men:
		if int(m["id"]) == id:
			return m
	return {}


# ---- pots-de-vin : le greffier qui égare le dossier, le médecin qui ne signale rien
func clerk_cost(m: Dictionary) -> float:
	return main.bribes.price(bail_cost(m) / float(main.era_price_mult()) * 2.0, "procureur")


func bribe_clerk(id: int) -> void:
	var m := _find_man(id)
	if m.is_empty() or m["poste"] != "prison" or main.bribes == null:
		return
	main.bribes.attempt(clerk_cost(m), "procureur", _clerk_ok.bind(id), func(): refresh())


func _clerk_ok(id: int) -> void:
	var m := _find_man(id)
	if m.is_empty():
		return
	m["poste"] = "libre"
	m["loyaute"] = minf(100.0, float(m["loyaute"]) + 10.0)
	evidence = maxf(0.0, evidence - 2.0)
	main.show_banner("Le greffier a « égaré » le dossier de %s : il sort sans casier, et les fédéraux perdent une pièce (dossier −2)." % m["nom"])
	_show_missions()


func doctor_cost() -> float:
	return main.bribes.price(40.0)


func bribe_doctor(id: int) -> void:
	var m := _find_man(id)
	if m.is_empty() or m["poste"] != "hopital" or main.bribes == null:
		return
	main.bribes.attempt(doctor_cost(), "", _doctor_ok.bind(id), func(): refresh())


func _doctor_ok(id: int) -> void:
	var m := _find_man(id)
	if m.is_empty():
		return
	m["jusqu"] = mini(int(m.get("jusqu", 0)), int(main.day) + 1)
	main.show_banner("Un médecin discret soigne %s dans une clinique privée, sans rapport de police : il sort demain." % m["nom"])
	_show_missions()


func pay_bail(id: int) -> void:
	var m := _find_man(id)
	if m.is_empty() or m["poste"] != "prison":
		return
	var cost := bail_cost(m)
	if main.money < cost:
		return
	main.money -= cost
	m["poste"] = "libre"
	m["loyaute"] = minf(100.0, float(m["loyaute"]) + 10.0)
	main.show_banner("Caution payée : %s sort de prison et te remercie." % m["nom"])
	_show_missions()
	refresh()


func send_lawyer(id: int) -> void:
	var m := _find_man(id)
	if m.is_empty() or m["poste"] != "prison":
		return
	var cost := lawyer_cost()
	if main.money < cost:
		return
	main.money -= cost
	if randf() < lawyer_chance():
		m["poste"] = "libre"
		m["loyaute"] = minf(100.0, float(m["loyaute"]) + 6.0)
		main.show_banner("Me Fitzgerald a trouvé un vice de procédure : %s est libre." % m["nom"])
	else:
		m["jusqu"] = int(m.get("jusqu", 0)) + 3
		main.show_banner("Le juge n'a rien voulu entendre : %s prend 3 jours de plus." % m["nom"])
	_show_missions()
	refresh()


func _hospital_prison_day() -> void:
	for m in men.duplicate():
		var until := int(m.get("jusqu", 0))
		if m["poste"] == "hopital" and int(main.day) >= until:
			m["poste"] = "libre"
			main.show_banner("%s sort de l'hôpital, remis sur pied." % m["nom"])
		elif m["poste"] == "prison":
			if int(main.day) >= until:
				m["poste"] = "libre"
				m["loyaute"] = maxf(0.0, float(m["loyaute"]) - 10.0)
				main.show_banner("%s a purgé sa peine et revient… un peu amer de ne pas avoir été aidé." % m["nom"])
			elif randf() < _talk_chance(m):
				men.erase(m)
				if fed_active:
					evidence = minf(100.0, evidence + 15.0)
				main.heat = minf(100.0, float(main.heat) + 12.0)
				main.show_banner("%s a craqué en prison et parle aux fédéraux ! (preuves +15, pression +12)" % m["nom"])
				_log("%s a parlé aux fédéraux." % m["nom"])
	update_guards()
	_show_missions()


# ================================================================== QUARTIERS

# ------------------------------------------------------------------ les villes (Chicago, Detroit, New York)

func city_of(k: String) -> String:
	return String(E.DISTRICTS[k].get("ville", "chicago")) if E.DISTRICTS.has(k) else "chicago"


func rival_city(r: String) -> String:
	return String(E.RIVALS[r].get("ville", "chicago")) if E.RIVALS.has(r) else "chicago"


func city_open(c: String) -> bool:
	return cities_open.has(c)


func rival_known(r: String) -> bool:
	return city_open(rival_city(r))


func is_home(k: String) -> bool:
	for c in cities_open:
		if String(E.CITIES[c]["home"]) == k:
			return true
	return false


func _any_home(k: String) -> bool:
	for c in E.CITIES:
		if String(E.CITIES[c]["home"]) == k:
			return true
	return false


func city_lock_reason(c: String) -> String:
	var cd: Dictionary = E.CITIES[c]
	if cd.has("fin") and main._after(int(cd["fin"][0]), int(cd["fin"][1]), int(cd["fin"][2])):
		return "Perdue : la révolution a chassé la pègre de l'île."
	if int(main.campaign_act()) < int(cd["acte"]):
		return "Se débloque à l'acte %d de la campagne." % int(cd["acte"])
	if cd.has("annee") and not main._after(int(cd["annee"][0]), int(cd["annee"][1]), int(cd["annee"][2])):
		return "Pas avant %d." % int(cd["annee"][0])
	var cost := float(cd["prix"]) * float(main.era_price_mult())
	if main.dirty_cash() < cost:
		return "Il faut %s d'argent sale." % main._usd(cost)
	return ""


func lose_city(c: String) -> void:
	# la ville est perdue (révolution) : quartiers rendus, hommes rappelés, bars fermés
	cities_open.erase(c)
	if brothels.has(c) or casinos.has(c):
		brothels.erase(c)
		casinos.erase(c)
		if main.c3d != null:
			main.c3d.rebuild(c)
	for k in districts:
		if city_of(k) == c:
			districts[k]["owner"] = "neutre"
			districts[k]["speakeasy"] = false
			districts[k]["bar_legal"] = false
			for m in men_at(k):
				m["poste"] = "libre"
	if city == c:
		city = "chicago"
	refresh()


func open_city(c: String) -> void:
	if city_open(c) or city_lock_reason(c) != "":
		return
	var cd: Dictionary = E.CITIES[c]
	main.pay_dirty(float(cd["prix"]) * float(main.era_price_mult()))
	cities_open.append(c)
	var hk: String = cd["home"]
	districts[hk] = {"owner": "joueur", "defense": 0, "speakeasy": false}
	city = c
	sel = hk
	add_xp("quartier", 2.0)
	main.play_sfx("horn")
	main.headline("LA FAMILLE DÉBARQUE À %s" % String(cd["nom"]).to_upper(), "Un nouveau venu de Chicago a posé ses valises à %s : la pègre locale est sur les dents. %s" % [E.DISTRICTS[hk]["nom"], cd["info"]])
	_log("La famille s'installe à %s." % cd["nom"])
	main.c3d.refresh()
	refresh()


func _city_bonus_day() -> String:
	var parts := []
	var wh := 0
	var rh := 0
	for k in owned(false):
		match String(E.DISTRICTS[k].get("bonus", "")):
			"whisky":
				wh += E.CITY_BONUS_BOTTLES
			"rhum":
				rh += E.CITY_BONUS_BOTTLES
	if wh > 0:
		_city_bottles("whisky", wh, E.SMUGGLE_QUALITY)
		parts.append("%d bouteilles de canadien par la rivière" % wh)
	if rh > 0:
		_city_bottles("rhum", rh, 1.25)
		parts.append("%d bouteilles de rhum des docks" % rh)
	return ", ".join(parts)


func _city_bottles(sp: String, n: int, q: float) -> void:
	if main.warehouse_owned:
		main._merge_quality(sp, int(main.wh_bottles[sp]) + int(main.verres[sp] / 10), n, q)
		main.wh_bottles[sp] = int(main.wh_bottles[sp]) + n
	else:
		main._merge_quality(sp, int(main.verres[sp] / 10), n, q)
		main.verres[sp] = int(main.verres[sp]) + n * 10
	main.storage_dirty = true


func owned(exclude_home := true) -> Array:
	var out := []
	for k in districts:
		if districts[k]["owner"] == "joueur" and not (exclude_home and is_home(k)):
			out.append(k)
	return out


func rival_name(r: String) -> String:
	return String(E.RIVALS[r]["nom"]) if E.RIVALS.has(r) else "une famille rivale"


func owner_name(o: String) -> String:
	if o == "joueur":
		return "Ta famille"
	if o == "neutre":
		return "Personne (commerçants indépendants)"
	return E.RIVALS[o]["nom"]


func owner_col(o: String) -> Color:
	if o == "joueur":
		return E.PLAYER_COL
	if o == "neutre":
		return E.NEUTRAL_COL
	return E.RIVALS[o]["col"]


func racket_income(k: String) -> float:
	var dd: Dictionary = E.DISTRICTS[k]
	var g := mini(men_at(k).size(), 3)
	var org_m := 1.0
	var jail := 0.75
	if main.org != null:
		org_m = float(main.org.racket_mult(k))
		jail = float(main.org.prison_racket())
	return (jail if boss_in_prison() else 1.0) * org_m * E.RACKET_BASE * int(dd["richesse"]) * (1.0 + 0.25 * rank("intimidation")) * (1.0 + 0.1 * g) * main.era_price_mult() * main.mod("racket") * pol.mult("racket")


func _district_def(k: String) -> float:
	var dd: Dictionary = E.DISTRICTS[k]
	var o: String = districts[k]["owner"]
	if o == "neutre":
		return int(dd["richesse"]) * int(dd["police"]) * 4.0 * (0.75 if rank("intimidation") > 0 else 1.0) * (0.85 if rank("politicien") > 0 else 1.0)
	return int(districts[k]["defense"]) * 5.0 + int(dd["richesse"]) * int(dd["police"]) * 2.0


func win_chance(k: String, with_boss := false) -> float:
	var atk := power(men_at("libre")) + (boss_power() if with_boss else 0.0)
	if pol != null and pol.at_war(String(districts[k]["owner"])):
		atk *= 1.15
	if atk <= 0.0:
		return 0.0
	return clampf(atk / (atk + _district_def(k)) + (car_bonus("attaque") if with_boss else 0.0), 0.05, 0.95)


func is_auto(m: Dictionary) -> bool:
	var w := String(m.get("arme", ""))
	return w != "" and E.EQUIP.has(w) and bool(E.EQUIP[w].get("auto", false))


func gun_law_check(team: Array, k: String) -> void:
	# lois locales sur les armes : à Detroit (1927) les armes automatiques, à New York (loi Sullivan) toute arme de poing
	var c := city_of(k)
	if c == "chicago" or pol.law("armes"):
		return
	var caught := []
	for m in team:
		if typeof(m) != TYPE_DICTIONARY or not men.has(m) or m["poste"] != "libre":
			continue
		var armed := String(m.get("arme", "")) != ""
		var p := 0.0
		if c == "detroit" and is_auto(m):
			p = 0.15
		elif c == "newyork" and armed:
			p = 0.25 if is_auto(m) else 0.12
		if p > 0.0 and randf() < p * (0.5 if pol.has_contact("procureur") else 1.0):
			_arrest(m, "un contrôle de police (port d'arme illégal)")
			caught.append(String(m["nom"]))
	if not caught.is_empty():
		main.show_banner("Port d'arme illégal à %s : %s arrêté(s) (Famille → Hommes de main pour la caution)." % [E.CITIES[c]["nom"], ", ".join(caught)])


func _funeral_dialog() -> void:
	var names: Array = pending_funerals.duplicate()
	pending_funerals.clear()
	var cost := 120.0 * names.size() * float(main.era_price_mult())
	main._event_dialog("Funérailles", "La famille enterre %s.\n\nDe grandes funérailles (corbillard, couronnes de fleurs, cortège dans State Street) montrent que la famille n'oublie jamais les siens." % ", ".join(names), [
		["Grandes funérailles · %s (loyauté +8, réputation)" % main._usd(cost), func(): _funeral(names, true, cost)],
		["Enterrement discret (loyauté −4)", func(): _funeral(names, false, 0.0)]])


func _funeral(names: Array, grand: bool, cost: float) -> void:
	if grand and main.money >= cost:
		main.money -= cost
		main.book("divers", -cost)
		for m in men:
			m["loyaute"] = minf(100.0, float(m["loyaute"]) + 8.0)
		main.reputation = minf(1.5, float(main.reputation) + 0.02)
		main.funeral_cortege(names)
		main.headline("DES FUNÉRAILLES DIGNES D'UN PRINCE", "Trois cents couronnes de fleurs, un corbillard Cadillac et des centaines de personnes dans State Street : le quartier a dit adieu à %s." % ", ".join(names))
	else:
		for m in men:
			m["loyaute"] = maxf(0.0, float(m["loyaute"]) - 4.0)
		main.show_banner("Un enterrement discret au cimetière de Mount Carmel. Les hommes trouvent que la famille a été bien pingre.")


func boss_on_mission() -> bool:
	for ms in missions:
		if bool(ms.get("boss", false)):
			return true
	return false


func act_racket(k: String, with_boss := false) -> void:
	# les hommes libres partent en mission ; résultat à leur retour (3 h de jeu)
	var idle_men := men_at("libre")
	if with_boss and (boss_unavailable() or boss_on_mission()):
		if in_trial():
			main.show_banner("Le boss est en liberté sous caution : pas question de le voir sur un coup avant son procès.")
		return
	if idle_men.is_empty():
		main.show_banner("Il te faut des hommes libres (Famille → Hommes de main).")
		return
	if districts[k]["owner"] != "neutre" or mission_on(k):
		return
	var ids := []
	for m in idle_men:
		m["poste"] = "mission"
		ids.append(int(m["id"]))
	var nm: String = E.DISTRICTS[k]["nom"]
	var drv := maxf(0.55, 1.0 - 0.15 * spec_count("chauffeur", idle_men))
	missions.append({"type": "racket", "k": k, "ids": ids, "boss": with_boss, "start": float(main.game_min), "end": float(main.game_min) + 180.0 * float(pol.mult("mission_time")) * drv})
	if with_boss:
		main.show_banner("Le boss monte dans sa %s avec %d homme(s) pour « convaincre » les commerçants de %s. Retour dans 3 h." % [car_name(), ids.size(), nm])
		main.refresh_boss_figure()
		if main.cadillac != null:
			main.cadillac.visible = false
	else:
		main.show_banner("%d homme(s) partent « convaincre » les commerçants de %s. Retour dans 3 h." % [ids.size(), nm])
	_log("%d hommes partis racketter %s." % [ids.size(), nm])
	update_guards()
	_show_missions()
	refresh()


func mission_on(k: String) -> bool:
	for ms in missions:
		if ms["k"] == k:
			return true
	return false


func _mission_team(ms: Dictionary) -> Array:
	var out := []
	for m in men:
		if ms["ids"].has(int(m["id"])):
			out.append(m)
	return out


func _resolve_mission(ms: Dictionary) -> void:
	missions.erase(ms)
	var team := _mission_team(ms)
	for m in team:
		m["poste"] = "libre"
	var k: String = ms["k"]
	var nm: String = E.DISTRICTS[k]["nom"]
	if team.is_empty():
		return
	if districts[k]["owner"] != "neutre":
		main.show_banner("Tes hommes reviennent de %s : une autre famille y est passée avant eux." % nm)
		return
	var with_boss := bool(ms.get("boss", false))
	gun_law_check(team, k)
	if with_boss and main.cadillac != null:
		main.cadillac.visible = true
	var atk := power(team) + (boss_power() if with_boss else 0.0)
	var chance := clampf(atk / (atk + _district_def(k)) + (car_bonus("attaque") if with_boss else 0.0) + 0.06 * spec_count("cogneur", team), 0.05, 0.95)
	var won := randf() < chance
	man_xp(team, 3 if won else 1)
	var btxt := _boss_after_fight(won) if with_boss else ""
	main.refresh_boss_figure()
	if won:
		districts[k]["owner"] = "joueur"
		districts[k]["defense"] = 0
		add_xp("racket")
		main.play_sfx("cash")
		main.show_banner("Mission réussie ! Les commerçants de %s paieront ta « protection » : +%s par jour.%s" % [nm, main._usd(racket_income(k)), btxt])
		_log("Racket réussi à %s." % nm)
	else:
		var msg := "Mission ratée : les commerçants de %s ont appelé la police et tes hommes ont dû filer." % nm
		var chased := false
		if main.flics != null and int(main.view_level) == 0 and randf() < 0.4:
			# la course-poursuite passe devant Joe's : au joueur de décider s'il cache son homme
			chased = true
			main.flics.my_man_chase(team[randi() % team.size()], nm)
		if not chased and randf() < 0.3:
			var victim: Dictionary = team[randi() % team.size()]
			msg += " " + _arrest(victim, nm)
		main.heat = minf(100.0, float(main.heat) + 8.0)
		main.show_banner(msg + btxt)
		_log("Racket raté à %s." % nm)
	update_guards()
	_show_missions()
	refresh()


func mission_lines_all() -> Array:
	var extra: Array = pol.run_lines() if pol != null else []
	for mod in [main.eur, main.exports, main.neg, main.chr, main.vg, main.rg, main.hq, main.det, main.spx, main.bourse]:
		if mod != null:
			extra.append_array(mod.mission_lines())
	return sort_by_end(extra)


func _end_key(line: String) -> float:
	# minutes avant la fin, lues dans le texte de la ligne (« dans 2 h 05 », « jour 1234 ») ; sans date : à la fin
	var rx := RegEx.new()
	rx.compile("dans (\\d+) h (\\d+)")
	var m := rx.search(line)
	if m != null:
		return float(m.get_string(1)) * 60.0 + float(m.get_string(2))
	rx.compile("(aujourd'hui|demain|le jour (\\d+)) à (\\d+)h(\\d*)")
	m = rx.search(line)
	if m != null:
		# la journée de jeu commence à 6 h : on compte en minutes depuis 6 h
		var dd := 0.0
		if m.get_string(1) == "demain":
			dd = 1.0
		elif m.get_string(2) != "":
			dd = float(m.get_string(2)) - float(main.day)
		var at := fposmod((float(m.get_string(3)) - 6.0) * 60.0 + (float(m.get_string(4)) if m.get_string(4) != "" else 0.0), 1440.0)
		return dd * 1440.0 + at - fposmod(float(main.game_min) - 360.0, 1440.0)
	rx.compile("jour (\\d+)")
	m = rx.search(line)
	if m != null:
		# jusqu'à la fin du jour indiqué : une échéance « jour J » compte comme « aujourd'hui » le jour J
		return (float(m.get_string(1)) - float(main.day)) * 1440.0 + (1439.0 - fmod(float(main.game_min), 1440.0))
	return 1.0e12


func sort_by_end(lines: Array) -> Array:
	var keyed := []
	for i in lines.size():
		keyed.append([_end_key(String(lines[i])), i, lines[i]])
	keyed.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out := []
	for k in keyed:
		out.append(k[2])
	return out


func _show_missions() -> void:
	var p: PanelContainer = ui["missions"]
	var extra: Array = pol.run_lines() if pol != null else []
	if main.eur != null:
		extra.append_array(main.eur.mission_lines())
	if main.exports != null:
		extra.append_array(main.exports.mission_lines())
	if main.neg != null:
		extra.append_array(main.neg.mission_lines())
	if main.chr != null:
		extra.append_array(main.chr.mission_lines())
	if main.vg != null:
		extra.append_array(main.vg.mission_lines())
	if main.rg != null:
		extra.append_array(main.rg.mission_lines())
	if main.hq != null:
		extra.append_array(main.hq.mission_lines())
	if main.det != null:
		extra.append_array(main.det.mission_lines())
	if main.spx != null:
		extra.append_array(main.spx.mission_lines())
	for mh in men:
		if mh["poste"] == "hopital":
			extra.append("Hôpital : %s · sortie le jour %d" % [mh["nom"], int(mh.get("jusqu", 0))])
		elif mh["poste"] == "prison":
			extra.append("Prison : %s · libéré le jour %d (caution : Famille → Hommes de main)" % [mh["nom"], int(mh.get("jusqu", 0))])
	# masqué quand la fenêtre de la Famille est ouverte : le tableau de bord liste déjà tout
	p.visible = (not missions.is_empty() or not extra.is_empty()) and not (ui.has("win") and ui["win"].visible)
	if not p.visible:
		return
	var lines := extra.duplicate()
	for ms in missions:
		var left := maxi(0, int(float(ms["end"]) - float(main.game_min)))
		var span := maxf(1.0, float(ms["end"]) - float(ms["start"]))
		var pct := int(clampf(1.0 - left / span, 0.0, 1.0) * 100.0)
		var mfmt := "Racket à %s · le boss et %d homme(s)" if bool(ms.get("boss", false)) else "Racket à %s · %d homme(s)"
		lines.append((mfmt + " · retour dans %d h %02d (%d %%)") % [E.DISTRICTS[ms["k"]]["nom"], _mission_team(ms).size(), int(left / 60), left % 60, pct])
	# rangées par date de fin, la plus proche en haut
	lines = sort_by_end(lines)
	# au plus 8 lignes, les plus proches d'abord : le reste est dans le tableau de bord
	var more := lines.size() - 8
	if more > 0:
		lines = lines.slice(0, 8)
		lines.append("… et %d autre(s) : voir ★ Bord" % more)
	ui["missions_text"].text = "\n".join(lines)
	_fill_mission_rows(lines)


func _fill_mission_rows(lines: Array) -> void:
	var rows: VBoxContainer = ui["missions_rows"]
	for c in rows.get_children():
		c.queue_free()
	var rx := RegEx.new()
	rx.compile("\\s*\\((\\d+) %\\)")
	for ln in lines:
		var t := String(ln)
		var key := _end_key(t)
		var today := key < 1440.0 - fmod(float(main.game_min), 1440.0) and key >= 0.0
		var pct := -1
		var m := rx.search(t)
		if m != null:
			pct = int(m.get_string(1))
			t = t.replace(m.get_string(), "")
		var col := Color(1.0, 0.55, 0.45, 0.95) if today else Color(0.93, 0.89, 0.8, 0.92)
		var l: Label = main._lbl("• " + t, 12, col)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size = Vector2(300, 0)
		rows.add_child(l)
		if pct >= 0:
			var pb := ProgressBar.new()
			pb.show_percentage = false
			pb.max_value = 100
			pb.value = pct
			pb.custom_minimum_size = Vector2(300, 4)
			var fill := StyleBoxFlat.new()
			fill.bg_color = Color(0.91, 0.78, 0.45, 0.85) if not today else Color(1.0, 0.55, 0.45, 0.9)
			var bg := StyleBoxFlat.new()
			bg.bg_color = Color(1, 1, 1, 0.08)
			pb.add_theme_stylebox_override("fill", fill)
			pb.add_theme_stylebox_override("background", bg)
			rows.add_child(pb)


func act_attack(k: String, with_boss := false) -> void:
	var idle_men := men_at("libre")
	if idle_men.is_empty():
		main.show_banner("Il te faut des hommes libres pour attaquer.")
		return
	if scene.size() > 0:
		main.show_banner("Une fusillade est déjà en cours…")
		return
	var o: String = districts[k]["owner"]
	if o == "neutre" or o == "joueur":
		return
	if pol.at_peace(o):
		main.show_banner("Tu es en paix avec %s : déclare-leur la guerre d'abord (Famille → Diplomatie)." % E.RIVALS[o]["nom"])
		return
	main.dyn.attack_check(o)
	close()
	_start_battle(k, idle_men, with_boss and not boss_unavailable() and main.cadillac != null)


func act_garrison(k: String, add: bool) -> void:
	if add:
		var best = null
		for m in men_at("libre"):
			if best == null or int(m["combat"]) > int(best["combat"]):
				best = m
		if best == null:
			main.show_banner("Aucun homme libre à poster.")
			return
		best["poste"] = k
	else:
		for m in men_at(k):
			m["poste"] = "libre"
	refresh()


# ------------------------------------------------------------------ bars : la propriété du bar est distincte du contrôle du quartier

func has_bar(k: String) -> bool:
	# un speakeasy clandestin n'existe que dans un quartier de la famille ; un bar légal t'appartient où qu'il soit
	if not districts.has(k) or not bool(districts[k]["speakeasy"]):
		return false
	return districts[k]["owner"] == "joueur" or is_legal_bar(k)


func is_legal_bar(k: String) -> bool:
	return bool(districts[k].get("bar_legal", false))


func bars() -> Array:
	var out := []
	for k in districts:
		if has_bar(k):
			out.append(k)
	return out


func bar_hostile(k: String) -> String:
	# famille rivale (non alliée) qui contrôle le quartier d'un de tes bars légaux, ou ""
	var o := String(districts[k]["owner"])
	if o == "joueur" or o == "neutre" or not rivals.has(o):
		return ""
	if pol != null and pol.at_peace(o):
		return ""
	return o


func bar_license_cost() -> float:
	return snappedf(300.0 * float(main.era_price_mult()), 10.0)


func legalize_bar(k: String) -> void:
	var cost := bar_license_cost()
	if not main.repealed() or not has_bar(k) or is_legal_bar(k) or main.money < cost:
		return
	main.money -= cost
	main.book("achats", -cost)
	districts[k]["bar_legal"] = true
	main.rebuild_speakeasy(k)
	main.play_sfx("cash", -6.0)
	main.show_banner("Le speakeasy de %s devient un bar légal : licence au mur, argent propre, plus de descentes. Il reste à toi même si le quartier change de mains." % E.DISTRICTS[k]["nom"])
	_log("Bar légalisé à %s." % E.DISTRICTS[k]["nom"])
	refresh()


func act_speakeasy(k: String) -> void:
	var cost: float = E.SPEAKEASY_PRICE
	if districts[k]["owner"] != "joueur" or districts[k]["speakeasy"] or main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	districts[k]["speakeasy"] = true
	add_xp("speakeasy")
	main.refresh_speakeasy_sites()
	main.show_banner("Un nouveau speakeasy ouvre à %s ! Il écoule chaque jour des bouteilles de l'entrepôt (ou du bar). Bouton « Aller voir » sur la carte pour le visiter." % E.DISTRICTS[k]["nom"])
	_log("Speakeasy ouvert à %s." % E.DISTRICTS[k]["nom"])
	refresh()


# ================================================================== ARGENT SALE, BLANCHIMENT, FÉDÉRAUX

func dirty_income(a: float) -> void:
	# l'argent sale a son propre compte : l'appelant l'a ajouté à la caisse, on l'en retire pour le mettre de côté
	a = maxf(0.0, a)
	dirty += a
	main.note_dirty(a)
	main.money -= a


func launder_capacity() -> float:
	var c := 0.0
	for f in fronts:
		c += float(E.FRONTS[f]["par_jour"])
	for k in owned(false):
		if String(E.DISTRICTS[k].get("bonus", "")) == "blanchiment":
			c += E.WALLSTREET_LAUNDER
	if main.apg != null:
		c += float(main.apg.launder_bonus())
	if main.fet != null:
		c += float(main.fet.launder_bonus())
	if main.rg != null:
		c += float(main.rg.launder_bonus())
	if main.zur != null:
		c += float(main.zur.bank_cap())
	if main.trans != null:
		c += float(main.trans.launder_bonus())
	return c * main.era_price_mult() * pol.mult("launder") * (1.15 if perk("comptable") else 1.0) * (1.0 + 0.05 * spec_count("comptable"))


func buy_front(id: String) -> void:
	var cost: float = E.FRONTS[id]["prix"]
	if fronts.has(id) or main.money < cost:
		return
	main.money -= cost
	fronts.append(id)
	main.book("achats", -cost)
	add_xp("investissement")
	main.show_banner("%s est à toi : l'argent sale y ressort tout propre. Sa devanture s'allume sur State Street." % E.FRONTS[id]["nom"])
	if main.com != null:
		main.com.rebuild()
	refresh()


func destroy_evidence() -> void:
	var idle_men := men_at("libre")
	var cost: float = 250.0 * main.era_price_mult()
	if idle_men.is_empty() or main.dirty_cash() < cost or not fed_active:
		return
	main.pay_dirty(cost)
	evidence = maxf(0.0, evidence - 25.0)
	add_xp("preuves")
	var m: Dictionary = idle_men[randi() % idle_men.size()]
	if randf() < 0.2:
		var atxt := _arrest(m, "les bureaux du Trésor")
		evidence = minf(100.0, evidence + 10.0)
		main.show_banner("Pincé en plein vol de dossiers fédéraux ! " + atxt)
	else:
		main.show_banner("%s a fait disparaître des dossiers compromettants (preuves −25)." % m["nom"])
	refresh()


func _fed_daily() -> void:
	if not fed_active:
		if main._after(E.FED_START[0], E.FED_START[1], E.FED_START[2]) or dirty > 2500.0:
			fed_active = true
			_log("Le Trésor fédéral met l'%s sur ton dos." % E.FED_AGENT)
			main.show_banner("Le Trésor fédéral confie ton dossier à l'%s. Blanchis ton argent sale !" % E.FED_AGENT)
		return
	var gain: float = 0.25 + main.heat * 0.01 + dirty / 1800.0 * (0.6 if pol.law("fiscale") else 1.0) + owned().size() * 0.12
	gain += fortune_heat()
	if main.annex_level >= 2:
		gain += 0.35
	if main.tripot:
		gain += 0.25
	gain *= (1.0 - 0.2 * rank("avocat")) * float(pol.mult("evidence"))
	if main.repealed():
		gain *= 0.7
	if dirty < 200.0:
		gain -= 0.4
	if kane_discredit > int(main.day) and gain > 0.0:
		gain *= 0.5
	if car_has("plaques") and gain > 0.0:
		gain *= 0.9
	if gain > 0.0:
		gain *= maxf(0.5, 1.0 - coll_bonus("preuves")) * float(main.traf.evidence_mult())
	evidence = clampf(evidence + gain, 0.0, 100.0)
	if main.eur != null and main.eur.on_vacation():
		evidence = minf(evidence, 99.0)        # le boss est en Suisse : impossible de l'inculper
	if evidence >= 100.0 and trial.is_empty() and not boss_in_prison():
		_indict()


# ================================================================== PROCÈS FÉDÉRAL (inculpation, préparation, verdict) ET PRISON DU BOSS

const LAWYERS := {
	"commis": {"nom": "Avocat commis d'office", "prix": 0.0, "bonus": 0.0},
	"rosenthal": {"nom": "Me Isaac Rosenthal, avocat d'affaires", "prix": 600.0, "bonus": 0.12},
	"fitzgerald": {"nom": "Me Fitzgerald, ténor du barreau", "prix": 1500.0, "bonus": 0.25},
}
const WITNESS_ROLES := [["comptable", "ton ancien comptable"], ["barman", "un barman renvoyé de Joe's"], ["flic", "un sergent de police intègre"], ["voisin", "le pharmacien d'en face"], ["chauffeur", "un chauffeur de camion arrêté"]]
const WITNESS_NAMES := ["Herbert Klein", "Walter Brody", "Patrick Dunne", "Morris Feld", "Ernest Hale", "Otto Lindgren", "Frank Dillard", "Leo Marsh"]


func _indict() -> void:
	var wit := []
	var roles := WITNESS_ROLES.duplicate()
	roles.shuffle()
	var names := WITNESS_NAMES.duplicate()
	names.shuffle()
	for i in 3:
		wit.append({"nom": names[i], "role": roles[i][1], "etat": "libre"})
	trial = {"jour": int(main.day) + 7, "h": [10, 13][randi() % 2], "avocat": "commis", "jures": 0, "temoins": wit, "fuite": 0.0}
	_log("Inculpation fédérale : procès le jour %d à %d h." % [int(trial["jour"]), int(trial["h"])])
	main.headline("LE PATRON DE JOE'S INCULPÉ PAR LE TRÉSOR", "L'%s a déposé son dossier : fraude fiscale, corruption, trafic d'alcool. Le procès s'ouvrira dans sept jours devant la cour fédérale. Trois témoins ont accepté de parler." % E.FED_AGENT)
	main._event_dialog("Inculpation fédérale", "Le procès s'ouvre dans 7 jours. D'ici là, tu peux engager un vrai avocat, acheter des jurés et t'occuper des témoins.\n\nCondamnations passées : %d / 3. À la troisième, c'est la perpétuité à Alcatraz et la fin de partie." % convictions, [
		["Préparer la défense", func(): open("finances")],
		["Plus tard", func(): pass],
	])


func in_trial() -> bool:
	return not trial.is_empty()


func trial_chance() -> float:
	if trial.is_empty():
		return 0.0
	var ch := 0.15 + float(LAWYERS[trial["avocat"]]["bonus"]) + int(trial["jures"]) * 0.05 + 0.3 * rank("juge") + float(pol.trial_bonus())
	for w in trial["temoins"]:
		match String(w["etat"]):
			"muet":
				ch += 0.1
			"disparu":
				ch += 0.15
			"protege":
				ch -= 0.05
	ch += press_jury + coll_bonus("acquit") + float(main.dyn.jury_bonus)
	ch += float(main.dyn.judge_mod())
	if main.zur != null:
		ch += float(main.zur.trial_bonus())
	ch -= float(trial["fuite"]) + 0.05 * convictions
	return clampf(ch, 0.05, 0.95)


func hire_lawyer(id: String) -> void:
	if trial.is_empty():
		return
	var cost := float(LAWYERS[id]["prix"]) * float(main.era_price_mult())
	if main.dirty_cash() < cost or float(LAWYERS[id]["bonus"]) <= float(LAWYERS[trial["avocat"]]["bonus"]):
		return
	main.pay_dirty(cost)                     # les avocats de la famille se paient en liquide
	main.book("corruption", -cost)
	trial["avocat"] = id
	main.show_banner("%s prend ton dossier en main." % LAWYERS[id]["nom"])
	refresh()


func juror_cost() -> float:
	return 150.0 * float(main.era_price_mult()) * (1.0 + int(trial.get("jures", 0)) * 0.25)


func bribe_juror() -> void:
	if trial.is_empty() or int(trial["jures"]) >= 6:
		return
	var cost := juror_cost()
	if main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	if randf() < 0.15:
		trial["fuite"] = float(trial["fuite"]) + 0.08
		main.heat = minf(100.0, float(main.heat) + 5.0)
		main.show_banner("Le juré a tout raconté au juge ! Le jury est remplacé en partie, et ça se sait (−8 %).")
	else:
		trial["jures"] = int(trial["jures"]) + 1
		main.show_banner("Une enveloppe a changé de main : %d juré(s) acheté(s)." % int(trial["jures"]))
	refresh()


func witness_action(i: int, how: String) -> void:
	if trial.is_empty():
		return
	var w: Dictionary = trial["temoins"][i]
	if String(w["etat"]) != "libre":
		return
	var idle_men := men_at("libre")
	var cost := (80.0 if how == "intimider" else 200.0) * float(main.era_price_mult())
	if idle_men.is_empty() or main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	var m: Dictionary = idle_men[randi() % idle_men.size()]
	if how == "intimider":
		if randf() < 0.65:
			w["etat"] = "muet"
			main.show_banner("%s a rendu une petite visite à %s : il a soudain perdu la mémoire." % [m["nom"], w["nom"]])
		else:
			w["etat"] = "protege"
			main.show_banner("%s a prévenu les fédéraux : il est désormais sous protection." % w["nom"])
	else:
		if randf() < 0.75:
			w["etat"] = "disparu"
			main.heat = minf(100.0, float(main.heat) + 10.0)
			main.show_banner("On ne reverra plus %s. La police repêche une voiture vide dans la rivière…" % w["nom"])
		else:
			w["etat"] = "protege"
			trial["fuite"] = float(trial["fuite"]) + 0.1
			var atxt := _arrest(m, "la maison de " + String(w["nom"]))
			main.show_banner("Le coup a raté ! " + atxt + " Le témoin est mis sous protection.")
	_log("Témoin %s : %s." % [w["nom"], w["etat"]])
	refresh()


## acquitté : le patron rentre chez Joe's et peut offrir une tournée générale
const ROUND_GLASSES := 40


func _round_offer() -> void:
	if main.in_title:
		return
	var have := 0
	for sp in main.verres:
		have += int(main.verres[sp])
	var missing := maxi(0, ROUND_GLASSES - have)
	var extra := snappedf(missing * 0.5 * float(main.era_price_mult()), 5.0)
	var txt := "Le patron de Joe's pousse la porte du bar, encore en costume d'audience. La salle se lève et applaudit. Quelqu'un crie : « C'est la fête ! »\n\nUne tournée générale : %d verres offerts%s. Le quartier en parlera pendant des jours : clients +35 %% pendant deux jours, réputation en hausse, et tes hommes boivent à ta santé (loyauté +5). La police, elle, n'aimera pas le bruit (pression +5)." % [ROUND_GLASSES, (" (dont %d achetés au comptoir d'en face, %s)" % [missing, main._usd(extra)]) if missing > 0 else " pris dans ton stock"]
	main._event_dialog("🥂 Tournée générale ?", txt, [
		["Offrir la tournée générale" + ((" · %s" % main._usd(extra)) if extra > 0.0 else ""), _round_given.bind(extra)],
		["Rentrer discrètement", func(): main.show_banner("Le patron serre quelques mains et monte à son bureau. Pas de vagues.")]])


func _round_given(extra: float) -> void:
	# les verres partent du stock du bar, en commençant par ceux qu'on a le plus
	var left := ROUND_GLASSES
	var order: Array = main.verres.keys()
	order.sort_custom(func(a, b): return int(main.verres[a]) > int(main.verres[b]))
	for sp in order:
		var t := mini(left, int(main.verres[sp]))
		main.verres[sp] = int(main.verres[sp]) - t
		left -= t
	if extra > 0.0:
		main.pay_dirty_first(extra)
		main.book("evenements", -extra)
	main.storage_dirty = true
	main.reputation = minf(1.5, float(main.reputation) + 0.05)
	main.heat = minf(100.0, float(main.heat) + 5.0)
	for m in men:
		m["loyaute"] = minf(100.0, float(m["loyaute"]) + 5.0)
	main.mods.append({"titre": "TOURNÉE GÉNÉRALE DU PATRON", "until": int(main.day) + 2, "effets": {"clients": 1.35, "tolerance": 1.1}})
	main.play_sfx("cash", -4.0)
	main.show_banner("🥂 Tournée générale chez Joe's ! On trinque à l'acquittement jusqu'au bout de la nuit.")
	if main.suivi != null:
		main.suivi.note("🥂", "Tournée générale chez Joe's pour fêter l'acquittement")
	refresh()


func _verdict(won_in := -1) -> void:
	# won_in : -1 = on tire au sort ici ; 0 / 1 = le verdict déjà tiré (l'audience a été jouée au tribunal)
	var ch := trial_chance()
	main.dyn.use_photos_at_trial()
	trial = {}
	press_jury = 0.0
	main.dyn.jury_bonus = 0.0
	var won: bool = (randf() < ch) if won_in < 0 else won_in == 1
	if won:
		evidence = 25.0
		add_xp("proces")
		main.stat_add("acquittements")
		main.headline("ACQUITTÉ !", "À la stupeur générale, le jury fédéral a déclaré le patron de Joe's non coupable. L'%s quitte le tribunal sans un mot. Dehors, une foule acclame le nouveau héros de Maxwell Street." % E.FED_AGENT)
		main.reputation = minf(1.5, float(main.reputation) + 0.1)
		_log("Acquitté au procès fédéral.")
		refresh()
		main.get_tree().create_timer(1.2, true).timeout.connect(_round_offer)
		return
	convictions += 1
	var fine := maxf(400.0, main.money * 0.25)
	main.money -= fine
	dirty = 0.0
	evidence = 0.0
	if convictions >= 3 and main.dyn.succession():
		return
	if convictions >= 3:
		main.headline("PERPÉTUITÉ À ALCATRAZ", "Troisième condamnation : le patron de Joe's part pour « le Rocher », au milieu de la baie de San Francisco. Sa famille se disperse, ses rivaux se partagent la ville.")
		_log("Condamné à perpétuité.")
		main.story.lose("Troisième condamnation fédérale : le boss finit ses jours à Alcatraz. Sans lui, la famille s'effondre et les rivaux se partagent la ville.")
		return
	var days := 10 * convictions
	boss["prison"] = int(main.day) + days
	main.headline("COUPABLE !", "Le patron de Joe's est condamné à %d mois de pénitencier (%d jours de jeu) et à %s d'amende. Ses lieutenants promettent que « les affaires continuent »." % [days * 3, days, main._usd(fine)])
	main._event_dialog("Le boss en prison", "Condamné : %d jours au pénitencier de Leavenworth et %s d'amende.\n\nPendant ce temps, tes lieutenants gèrent seuls : le racket rapporte 25 %% de moins, tes hommes perdent un peu de loyauté chaque jour, l'XP est réduite de moitié et les rivaux s'enhardissent. Le boss ne peut plus participer aux combats.\n\nCondamnations : %d / 3." % [days, main._usd(fine), convictions], [["Compris", func(): pass]])
	_log("Condamné : %d jours de prison, amende de %s." % [days, main._usd(fine)])
	refresh()


func boss_in_prison() -> bool:
	return int(boss.get("prison", 0)) > int(main.day)


func prison_days_left() -> int:
	return maxi(0, int(boss.get("prison", 0)) - int(main.day))


func release_cost() -> float:
	return 120.0 * prison_days_left() * float(main.era_price_mult())


func buy_release() -> void:
	var cost := release_cost()
	if not boss_in_prison() or main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	boss["prison"] = 0
	evidence = minf(100.0, evidence + 10.0)
	pol.on_boss_release()
	main.show_banner("Le directeur de la prison a signé une libération anticipée « pour bonne conduite ». Le boss est de retour !")
	_log("Le boss sort de prison plus tôt que prévu.")
	refresh()


func _prison_day() -> void:
	if boss_in_prison():
		main.stat_add("jours_prison")
	if not boss_in_prison():
		if int(boss.get("prison", 0)) == int(main.day):
			boss["prison"] = 0
			main.headline("LE PATRON DE JOE'S EST LIBRE", "Après sa peine, le boss a franchi les portes du pénitencier ce matin. Une voiture noire l'attendait.")
			pol.on_boss_release()
		return
	for m in men:
		if not pol.has_lt("consigliere"):
			m["loyaute"] = maxf(0.0, float(m["loyaute"]) - 1.0)


func _trial_panel(c: VBoxContainer) -> void:
	if boss_in_prison():
		c.add_child(main._lbl("Le boss est en prison : encore %d jour(s). Condamnations : %d / 3." % [prison_days_left(), convictions], 16, RED))
		var rb = main._btn_s("Acheter le directeur de la prison (libération anticipée) · %s" % main._usd(release_cost()), buy_release, 14)
		rb.disabled = main.money < release_cost()
		c.add_child(rb)
	if trial.is_empty():
		return
	c.add_child(main._lbl("PROCÈS FÉDÉRAL — audience le jour %d à %d h (dans %d jour(s))" % [int(trial["jour"]), int(trial.get("h", 10)), maxi(0, int(trial["jour"]) - int(main.day))], 18, RED))
	c.add_child(main._lbl("Chances d'acquittement : %d %%  ·  condamnations passées : %d / 3" % [int(trial_chance() * 100), convictions], 16, GOLD))
	c.add_child(main._lbl("Avocat : %s" % LAWYERS[trial["avocat"]]["nom"], 14))
	var lh := HBoxContainer.new()
	lh.add_theme_constant_override("separation", 8)
	for id in LAWYERS:
		var lid: String = id
		var ld: Dictionary = LAWYERS[id]
		if float(ld["prix"]) <= 0.0:
			continue
		var cost := float(ld["prix"]) * float(main.era_price_mult())
		var b = main._btn_s("%s · %s (+%d %%)" % [ld["nom"], main._usd(cost), int(float(ld["bonus"]) * 100)], func(): hire_lawyer(lid), 13)
		b.disabled = main.dirty_cash() < cost or float(ld["bonus"]) <= float(LAWYERS[trial["avocat"]]["bonus"])
		lh.add_child(b)
	c.add_child(lh)
	var jb = main._btn_s("Acheter un juré (%d / 6) · %s (+5 %%, 15 %% de risque qu'il parle)" % [int(trial["jures"]), main._usd(juror_cost())], bribe_juror, 13)
	jb.disabled = int(trial["jures"]) >= 6 or main.dirty_cash() < juror_cost()
	c.add_child(jb)
	c.add_child(main._lbl("Témoins à charge", 15, GOLD))
	var etats := {"libre": "prêt à témoigner", "muet": "a perdu la mémoire (+10 %)", "disparu": "a disparu (+15 %)", "protege": "sous protection fédérale (−5 %)"}
	var no_men := men_at("libre").is_empty()
	for i in trial["temoins"].size():
		var idx: int = i
		var w: Dictionary = trial["temoins"][i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(_fixed(main._lbl("%s, %s — %s" % [w["nom"], w["role"], etats[w["etat"]]], 13, CREAM if w["etat"] == "libre" else MUTED), 560))
		if String(w["etat"]) == "libre":
			var ib = main._btn_s("Intimider · %s (65 %%)" % main._usd(80.0 * float(main.era_price_mult())), func(): witness_action(idx, "intimider"), 12)
			ib.disabled = no_men
			row.add_child(ib)
			var kb = main._btn_s("Faire disparaître · %s (75 %%, pression +10)" % main._usd(200.0 * float(main.era_price_mult())), func(): witness_action(idx, "disparaitre"), 12)
			kb.disabled = no_men
			row.add_child(kb)
		c.add_child(row)
	if no_men:
		c.add_child(main._wrap("Il faut un homme libre pour s'occuper des témoins.", 12, RED))


# ================================================================== CAMPAGNES DE PRESSE CONTRE L'AGENT KANE

const PRESS := {
	"scandale":   {"nom": "Le scandale des écoutes", "prix": 500.0, "info": "Le Chicago Courier révèle les méthodes de Kane : écoutes illégales, perquisitions sans mandat. Pendant 10 jours, les preuves montent deux fois moins vite. Risque de retour de bâton : 25 %."},
	"bienfaiteur": {"nom": "Le bienfaiteur de Maxwell Street", "prix": 400.0, "info": "Soupes populaires et photos avec les orphelins : réputation +10 %, pression −15, et +10 % d'acquittement au prochain procès (jury attendri)."},
	"kompromat":  {"nom": "Les photos compromettantes", "prix": 900.0, "info": "Kane photographié au Salon Rouge avec une hôtesse. 50 % : il est muté et le dossier retombe à 30. Sinon, il porte plainte : preuves +20. (Il faut le Salon Rouge.)"},
}


func press_ready() -> bool:
	return int(main.day) >= press_cd


func press_campaign(id: String) -> void:
	var pd: Dictionary = PRESS[id]
	var cost := float(pd["prix"]) * float(main.era_price_mult())
	if not press_ready() or main.dirty_cash() < cost or not fed_active:
		return
	if id == "kompromat" and main.annex_level < 2:
		return
	main.pay_dirty(cost)
	press_cd = int(main.day) + 7
	match id:
		"scandale":
			if randf() < 0.25:
				evidence = minf(100.0, evidence + 10.0)
				main.headline("LE COURIER ACCUSÉ DE ROULER POUR LA PÈGRE", "Le procureur produit les reçus : le journal aurait été payé pour salir l'%s. L'enquête redouble d'ardeur." % E.FED_AGENT)
			else:
				kane_discredit = int(main.day) + 10
				main.headline("L'AGENT KANE ESPIONNE LES HONNÊTES GENS", "Écoutes illégales, perquisitions sans mandat : le Chicago Courier révèle les méthodes de l'%s. Le sénateur de l'Illinois demande des comptes." % E.FED_AGENT)
		"bienfaiteur":
			main.reputation = minf(1.5, float(main.reputation) + 0.1)
			main.heat = maxf(0.0, float(main.heat) - 15.0)
			press_jury = 0.1
			main.headline("LA SOUPE POPULAIRE DE MAXWELL STREET", "Chaque matin, des centaines de chômeurs reçoivent un repas chaud offert par « un commerçant du quartier ». Les mères de famille le surnomment « le bienfaiteur ».")
		"kompromat":
			if randf() < 0.5:
				evidence = 30.0
				trial = {}
				kane_discredit = int(main.day) + 15
				# la Une parle encore de l'ancien agent (elle est écrite avant le changement), puis son successeur prend le dossier
				var old_agent: String = main.agent_name()
				var new_agent: String = main.agent_name_at(agent_gen + 1)
				main.headline("L'AGENT %s MUTÉ EN ALASKA" % old_agent.split(" ")[1].to_upper(), "Après la publication de photos embarrassantes prises dans un établissement de nuit, l'agent spécial %s a été réaffecté « à sa demande » au bureau de Juneau. Son successeur, l'agent spécial %s, reprend le dossier à zéro." % [old_agent, new_agent])
				agent_gen += 1
			else:
				evidence = minf(100.0, evidence + 20.0)
				main.headline("KANE PORTE PLAINTE POUR CHANTAGE", "L'%s affirme avoir été piégé et produit le photographe, arrêté hier soir. « Ils paieront », a-t-il déclaré." % E.FED_AGENT)
	add_xp("proces", 0.5)
	refresh()


func _press_panel(c: VBoxContainer) -> void:
	c.add_child(main._lbl("Campagnes de presse contre l'agent Kane", 18, GOLD))
	if not fed_active:
		c.add_child(main._wrap("Les fédéraux ne s'intéressent pas encore à toi.", 12, MUTED))
		return
	if kane_discredit > int(main.day):
		c.add_child(main._lbl("Kane est discrédité : les preuves montent deux fois moins vite (encore %d jour(s))." % (kane_discredit - int(main.day)), 13, GREEN))
	if press_jury > 0.0:
		c.add_child(main._lbl("Jury attendri au prochain procès : +%d %%." % int(press_jury * 100), 13, GREEN))
	if not press_ready():
		c.add_child(main._lbl("Prochaine campagne possible dans %d jour(s)." % (press_cd - int(main.day)), 13, MUTED))
	for id in PRESS:
		var pid: String = id
		var pd: Dictionary = PRESS[id]
		var cost := float(pd["prix"]) * float(main.era_price_mult())
		var b = main._btn_s("%s · %s" % [pd["nom"], main._usd(cost)], func(): press_campaign(pid), 14)
		b.disabled = not press_ready() or main.dirty_cash() < cost or (id == "kompromat" and main.annex_level < 2)
		c.add_child(b)
		c.add_child(main._wrap(pd["info"], 12, MUTED))


# ================================================================== LE MASSACRE DE LA SAINT-VALENTIN

func _valentine_check() -> void:
	var cd: Array = main.cal_date()
	if stv_year != 0 or int(cd[1]) != 2 or int(cd[2]) != 14:
		return
	if men.size() < 4 or main.ui["dialog"].visible:
		return
	var cands := []
	for r in _alive_rivals():
		if rival_city(r) == "chicago" and not pol.at_peace(r):
			cands.append(r)
	if cands.is_empty():
		return
	stv_year = int(cd[0])
	var r2: String = cands[randi() % cands.size()]
	var rn: String = E.RIVALS[r2]["nom"]
	main._event_dialog("14 février : un rendez-vous dans un garage", "Un intermédiaire propose à tes hommes un chargement de whisky canadien « tombé d'un camion », à moitié prix. Rendez-vous ce matin, 10 h 30, dans un garage de North Clark Street.\n\nQuelque chose cloche : l'intermédiaire a déjà travaillé pour %s." % rn, [
		["Envoyer 4 hommes chercher la marchandise", func(): _valentine_answer(r2, 0)],
		["Envoyer d'abord un guetteur (50 $)", func(): _valentine_answer(r2, 1)],
		["Retourner le piège : les attendre armés", func(): _valentine_answer(r2, 2)],
		["Ne pas y aller", func(): _valentine_answer(r2, 3)]])


func _valentine_answer(r: String, ch: int) -> void:
	var rn: String = E.RIVALS[r]["nom"]
	match ch:
		0:
			var team := men_at("libre")
			if team.size() < 2:
				team = men.duplicate()
			team.shuffle()
			var dead := []
			for i in mini(4, team.size()):
				var m: Dictionary = team[i]
				if randf() < 0.75:
					dead.append(String(m["nom"]))
					_kill_man(m, "dans le massacre du garage de North Clark Street")
			_valentine_outrage("Sept hommes en costume, alignés contre le mur d'un garage de North Clark Street… Des tueurs déguisés en policiers ont ouvert le feu à la mitraillette. Parmi les victimes : %s. Toute l'Amérique est sous le choc." % (", ".join(dead) if not dead.is_empty() else "des inconnus"))
			add_rancune(r, -30.0)
			rivals[r]["rancune"] = 0.0
			pol.offend(r, 0.0)
			main.show_banner("Le piège de %s s'est refermé sur tes hommes." % rn)
		1:
			main.money -= 50.0
			main._event_dialog("Le guetteur revient", "Ton guetteur a vu une fausse voiture de police garée devant le garage, et des hommes de %s en uniforme à l'intérieur. C'était un piège.\n\nTu peux les laisser là… ou les prendre à revers." % rn, [
				["Les prendre à revers", func(): _valentine_answer(r, 2)],
				["Rentrer sans bruit", func(): main.show_banner("Tes hommes rentrent sains et saufs. %s ne perd rien pour attendre." % rn)]])
		2:
			var atk := power(men_at("libre")) + (boss_power() if not boss_unavailable() else 0.0) * 0.5
			var def := float(rivals[r]["men"]) * 2.0 + 6.0
			if atk > 0.0 and randf() < atk / (atk + def):
				var killed := mini(int(rivals[r]["men"]), randi_range(4, 7))
				rivals[r]["men"] = maxf(0.0, float(rivals[r]["men"]) - killed)
				if float(rivals[r]["men"]) <= 0.0:
					rivals[r]["alive"] = false
					main.stat_add("chefs")
				add_xp("defense", 2.0)
				_valentine_outrage("Au petit matin, dans un garage de North Clark Street : %d hommes de %s fauchés à la mitraillette par des tueurs « qui les attendaient ». Le pays découvre l'horreur de la guerre des gangs." % [killed, rn])
				main.show_banner("Le piège s'est retourné contre %s : %d de leurs hommes sont morts." % [rn, killed])
			else:
				for m2 in men_at("libre"):
					if dies(m2, 0.4):
						_casualty(m2, "dans la fusillade du garage")
				_valentine_outrage("Fusillade dans un garage de North Clark Street : deux bandes rivales se sont affrontées pendant de longues minutes. Le bilan est lourd.")
				main.show_banner("Ils étaient plus nombreux que prévu : tes hommes ont dû battre en retraite.")
		3:
			main.show_banner("Tu flaires le piège et tu restes chez toi. Le garage restera vide ce matin.")
	update_guards()
	refresh()


func _valentine_outrage(text: String) -> void:
	main.headline("LE MASSACRE DE LA SAINT-VALENTIN", text)
	main.heat = minf(100.0, float(main.heat) + 35.0)
	fed_active = true
	evidence = minf(100.0, evidence + 25.0)
	for k in rivals:
		rivals[k]["rancune"] = maxf(0.0, float(rivals[k].get("rancune", 0.0)) - 20.0)


# ================================================================== LE COMPTE DU PARRAIN : FORTUNE PERSONNELLE ET COLLECTION

func parrain_score() -> int:
	var s := 0
	for id in collection:
		s += int(E.COLLECTION[id]["prestige"])
	if main.eur != null:
		s += int(main.eur.prestige())
	if main.apg != null:
		s += int(main.apg.prestige())
	if main.zur != null:
		s += int(main.zur.prestige())
	if main.neg != null:
		s += int(main.neg.prestige())
	if main.vg != null:
		s += int(main.vg.prestige())
	if main.mnr != null:
		s += int(main.mnr.prestige())
	if main.dyn != null:
		s += int(main.dyn.prestige())
	return s


func coll_bonus(key: String) -> float:
	var v := 0.0
	for id in collection:
		v += float(E.COLLECTION[id].get(key, 0.0))
	return v


func buy_collection(id: String) -> void:
	var cd: Dictionary = E.COLLECTION[id]
	var cost := float(cd["prix"]) * float(main.era_price_mult())
	if collection.has(id) or parrain < cost or not era_ok(cd) or bool(cd.get("europe", false)):
		return
	parrain -= cost
	collection.append(id)
	if cd.has("rep"):
		main.reputation = minf(1.5, float(main.reputation) + float(cd["rep"]))
	main.play_sfx("cash")
	main.show_banner("Le Parrain s'offre : %s." % cd["nom"])
	if int(cd["prestige"]) >= 30:
		main.headline("LE PATRON DE JOE'S S'OFFRE %s" % String(cd["une"]).to_upper(), String(cd["info"]))
	add_xp("investissement")
	refresh()


# ------------------------------------------------------------------ la première bouteille de Joe's

func note_batch(sp: String) -> void:
	if first_brew == "":
		first_brew = sp


func first_batch_spirit() -> String:
	# une bouteille de ta propre production (de préférence celle de la toute première fournée)
	if first_brew == "" and int(main.stats.get("fournees", 0)) <= 0:
		return ""
	if first_brew != "" and (int(main.verres.get(first_brew, 0)) >= 10 or int(main.wh_bottles.get(first_brew, 0)) > 0):
		return first_brew
	var best := ""
	var best_n := 0
	for sp in main.verres:
		var n := int(main.verres[sp]) / 10 + int(main.wh_bottles.get(sp, 0))
		if n > best_n:
			best = String(sp)
			best_n = n
	return best


func keep_first_bottle() -> void:
	var sp := first_batch_spirit()
	if not first_bottle.is_empty() or main.repealed() or sp == "":
		return
	if int(main.wh_bottles.get(sp, 0)) > 0:
		main.wh_bottles[sp] = int(main.wh_bottles[sp]) - 1
	else:
		main.verres[sp] = maxi(0, int(main.verres[sp]) - 10)
	first_bottle = {"sp": sp, "annee": int(main.cal_date()[0]), "expo": false}
	if not collection.has("premiere_bouteille"):
		collection.append("premiere_bouteille")
	main.show_banner("Une bouteille de %s de la première fournée est cachetée à la cire et rangée dans le coffre : « Joe's, %d »." % [String(D.SPIRIT_NAME[sp]).to_lower(), int(first_bottle["annee"])])
	refresh()


func can_show_bottle() -> bool:
	if first_bottle.is_empty() or bool(first_bottle.get("expo", false)) or not collection.has("premiere_bouteille"):
		return false
	return main.brand.active() and main._after(1946, 1, 1) and (main.dyn.generation > 0 or not main.dyn.heir().is_empty())


func show_first_bottle() -> void:
	if not can_show_bottle():
		return
	first_bottle["expo"] = true
	main.brand.heritage = true
	main.brand.reputation = minf(100.0, float(main.brand.reputation) + 15.0)
	var who: String = boss_name() if main.dyn.generation > 0 else String(main.dyn.heir().get("nom", "l'héritier"))
	main.headline("LA BOUTEILLE QUI A TOUT COMMENCÉ", "Derrière le comptoir de Joe's, berceau de la marque %s, une vitrine abrite désormais une vieille bouteille cachetée, « Joe's, %d », produite en pleine Prohibition. %s la présente comme « l'acte de naissance de la maison ». Les visiteurs se pressent." % [main.brand.brand_name, int(first_bottle["annee"]), who])
	main.place_first_bottle()
	refresh()


func _first_bottle_ui(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🍾 La première bouteille de Joe's", 18, GOLD))
	if first_bottle.is_empty():
		if main.repealed():
			c.add_child(main._wrap("Trop tard : aucune bouteille de l'époque de la Prohibition n'a été gardée.", 12, MUTED))
			return
		c.add_child(main._wrap("Garde une bouteille de ta première fournée, avant l'abrogation. Un jour, l'héritier pourra l'exposer dans la distillerie et en faire la pièce centrale de l'histoire de ta marque.", 12, MUTED))
		var b = main._btn("Garder une bouteille de la première fournée", keep_first_bottle, 13)
		b.disabled = first_batch_spirit() == ""
		c.add_child(b)
		if first_batch_spirit() == "":
			c.add_child(main._lbl("Il faut d'abord avoir distillé ta première fournée (et en avoir encore en stock).", 12, MUTED))
		return
	var sp := String(first_bottle.get("sp", "whisky"))
	if bool(first_bottle.get("expo", false)):
		c.add_child(main._wrap("Exposée au bar, derrière les barmans : « Joe's, %d » (%s). La marque a une histoire : contrats +10 %%." % [int(first_bottle.get("annee", 1930)), sp], 13, GREEN))
		return
	c.add_child(main._wrap("Dans le coffre du Parrain : « Joe's, %d » (%s), cachetée à la cire. Elle passera à l'héritier avec le reste de la collection." % [int(first_bottle.get("annee", 1930)), sp], 13, CREAM))
	var eb = main._btn("Exposer la bouteille au bar, derrière le comptoir (réputation de la marque +15, contrats +10 %)", show_first_bottle, 13)
	eb.disabled = not can_show_bottle()
	c.add_child(eb)
	if not can_show_bottle():
		c.add_child(main._lbl("Possible à partir de 1946, avec une marque légale et un héritier majeur (ou après une succession).", 12, MUTED))


func set_parrain_share(v: float) -> void:
	parrain_share = clampf(v, 0.0, 1.0)
	refresh()


func parrain_to_cash(amount: float) -> void:
	var a := minf(amount, parrain)
	if a <= 0.0:
		return
	parrain -= a
	main.money += a
	main.book("parrain", a)
	main.show_banner("%s reversés du compte du Parrain dans la caisse de Joe's (de l'argent propre)." % main._usd(a))
	refresh()


func set_morning_car(id: String) -> void:
	morning_car = id
	main.show_banner("Demain matin, le Parrain viendra %s." % ("avec une voiture au hasard" if id == "" else ("avec %s" % (car_name() if id == "garage" else String(E.COLLECTION[id]["nom"])))))
	refresh()


func _tab_parrain(c: VBoxContainer) -> void:
	c.add_child(main._lbl("Le compte du Parrain — %s" % main._usd(parrain), 22, GOLD))
	c.add_child(main._wrap("Un compte à la First National, au nom de %s. Chaque matin, l'argent blanchi par tes façades y est versé : c'est ta fortune personnelle, propre et à l'abri des fédéraux. Elle sert à acheter ce qui fait un vrai parrain : voitures de collection, œuvres d'art, planques et propriétés. Prestige du Parrain : %d." % [boss_name(), parrain_score()], 13, MUTED))
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 6)
	sh.add_child(main._lbl("Part de l'argent blanchi versée au compte :", 14))
	for v in [0.0, 0.25, 0.5, 0.75, 1.0]:
		var fv: float = v
		var b = main._btn("%d %%" % int(v * 100), func(): set_parrain_share(fv), 13)
		b.toggle_mode = true
		b.button_pressed = absf(parrain_share - v) < 0.01
		sh.add_child(b)
	c.add_child(sh)
	# voiture avec laquelle le Parrain arrive au bar chaque matin (et suit les cortèges) : boutons en lignes de 5
	c.add_child(main._lbl("Voiture du matin :", 14))
	if main.mnr != null and bool(main.mnr.owned) and not main.mnr.shown.is_empty():
		c.add_child(main._wrap("« Au hasard » : il prend une des voitures exposées au garage de la villa.", 12, MUTED))
	var mr := GridContainer.new()
	mr.columns = 5
	mr.add_theme_constant_override("h_separation", 6)
	mr.add_theme_constant_override("v_separation", 4)
	var opts := [["", "Au hasard"], ["garage", car_name()]]
	for ck in main.coll_car_ids():
		if collection.has(ck) and E.COLLECTION.has(ck):
			opts.append([ck, String(E.COLLECTION[ck]["nom"]).split(" (")[0]])
	for o in opts:
		var oid: String = o[0]
		var ob = main._btn(String(o[1]), func(): set_morning_car(oid), 13)
		ob.toggle_mode = true
		ob.button_pressed = morning_car == oid
		ob.custom_minimum_size = Vector2(200, 0)
		ob.clip_text = true
		ob.tooltip_text = String(o[1])
		mr.add_child(ob)
	c.add_child(mr)
	var tr := HBoxContainer.new()
	tr.add_theme_constant_override("separation", 6)
	tr.add_child(main._lbl("Reverser dans la caisse :", 14))
	for a in [500.0, 2000.0]:
		var fa: float = a * float(main.era_price_mult())
		var tb = main._btn(main._usd(fa), func(): parrain_to_cash(fa), 13)
		tb.disabled = parrain < fa
		tr.add_child(tb)
	var allb = main._btn("Tout", func(): parrain_to_cash(parrain), 13)
	allb.disabled = parrain <= 0.0
	tr.add_child(allb)
	c.add_child(tr)
	_first_bottle_ui(c)
	main.dyn.tab_dinner(c)
	var cats := {"voiture": "Voitures de collection", "art": "Œuvres d'art et objets précieux", "planque": "Planques", "propriete": "Propriétés"}
	for cat in cats:
		c.add_child(HSeparator.new())
		c.add_child(main._lbl(cats[cat], 18, GOLD))
		for id in E.COLLECTION:
			var cd: Dictionary = E.COLLECTION[id]
			if cd["cat"] != cat:
				continue
			var iid: String = id
			var r := HBoxContainer.new()
			r.add_theme_constant_override("separation", 10)
			r.add_child(_fixed(main._lbl(main.coll_name(id), 15, GOLD if collection.has(id) else CREAM), 300))
			r.add_child(_fixed(main._lbl(String(cd["effet"]), 12, GREEN), 230))
			if collection.has(id):
				r.add_child(_fixed(main._lbl("✓ dans ta collection", 13, GREEN), 170))
			elif not era_ok(cd):
				r.add_child(_fixed(main._lbl("🔒 en vente en %s" % era_text(cd), 13, MUTED), 170))
			elif bool(cd.get("europe", false)):
				r.add_child(_fixed(main._lbl("🇪🇺 s'achète en Europe" + (" (en route)" if main.vg != null and main.vg.shipping(id) else ""), 13, GOLD), 170))
			else:
				var cost := float(cd["prix"]) * float(main.era_price_mult())
				var b2 = main._btn("Acheter · %s" % main._usd(cost), func(): buy_collection(iid), 13)
				b2.disabled = parrain < cost
				r.add_child(_fixed(b2, 170))
			r.add_child(main._lbl(cd["info"], 12, MUTED))
			c.add_child(r)


# ================================================================== RANCUNE, VENDETTAS ET CONTRATS SUR LES CHEFS

func add_rancune(r: String, amount: float) -> void:
	if not rivals.has(r):
		return
	var pers: Dictionary = E.PERSONALITIES.get(r, {})
	rivals[r]["rancune"] = clampf(float(rivals[r].get("rancune", 0.0)) + amount * float(pers.get("rancune", 1.0)), 0.0, 100.0)


func _vendettas_day() -> void:
	for r in _alive_rivals():
		var rd: Dictionary = rivals[r]
		var rg := float(rd.get("rancune", 0.0))
		rd["rancune"] = maxf(0.0, rg - 2.0)
		if rg < 55.0 or pol.at_peace(r) or not rival_known(r):
			continue
		var mult := 1.5 if boss_in_prison() else 1.0
		if randf() > rg / 220.0 * mult:
			continue
		rd["rancune"] = maxf(0.0, rg - 40.0)
		_vendetta(r)


func _vendetta(r: String) -> void:
	if main.dyn.try_kidnap(r):
		return
	var rn: String = E.RIVALS[r]["nom"]
	var boss_name: String = boss_of(r)
	var rc := rival_city(r)
	var opts := []
	for k in bars():
		if city_of(k) == rc:
			opts.append(["speakeasy", k])
	for m in men:
		if E.DISTRICTS.has(String(m["poste"])) or m["poste"] == "escorte":
			opts.append(["homme", m])
	if rc == "chicago":
		opts.append(["driveby", ""])
		opts.append(["driveby", ""])
	if not boss_in_prison() and not boss_wounded():
		opts.append(["contrat", ""])
	if opts.is_empty():
		return
	var pick: Array = opts[randi() % opts.size()]
	match String(pick[0]):
		"speakeasy":
			var k: String = pick[1]
			var def: float = power(men_at(k)) * float(pol.mult("defense")) + 4.0
			var atk := float(rivals[r]["men"]) * 1.6 * randf_range(0.6, 1.3)
			if atk > def:
				districts[k]["speakeasy"] = false
				districts[k]["bar_legal"] = false
				for m2 in men_at(k):
					if dies(m2, 0.35):
						_casualty(m2, "dans l'incendie du speakeasy")
				main.headline("UN SPEAKEASY PART EN FUMÉE À %s" % String(E.DISTRICTS[k]["nom"]).to_upper(), "Vendetta : des hommes de %s ont arrosé d'essence le speakeasy de ta famille et y ont mis le feu. Il ne reste que des cendres et des bouteilles fondues." % rn)
				_log("Vendetta de %s : speakeasy de %s incendié." % [rn, E.DISTRICTS[k]["nom"]])
				main.refresh_speakeasy_sites()
			else:
				rivals[r]["men"] = maxf(0.0, float(rivals[r]["men"]) - 1.0)
				main.show_banner("Vendetta de %s : ils voulaient brûler ton speakeasy de %s, ta garnison les a repoussés !" % [rn, E.DISTRICTS[k]["nom"]])
				add_xp("defense")
		"homme":
			var m3: Dictionary = pick[1]
			var txt := _casualty(m3, "dans un guet-apens de " + rn)
			update_guards()
			main.show_banner("Vendetta de %s : %s" % [rn, txt])
			_log("Vendetta de %s contre %s." % [rn, m3["nom"]])
		"driveby":
			pending_driveby = r
			main.show_banner("Des rumeurs courent : %s prépare quelque chose contre Joe's…" % rn)
		"contrat":
			var prot := equip_prot(boss) + car_bonus("protection") * 2.0 + (0.3 if rank("gardes") > 0 else 0.0) + men_at("bar").size() * 0.08
			if randf() < clampf(0.5 - prot, 0.08, 0.5):
				var days := randi_range(3, 6)
				boss["blesse"] = int(main.day) + days
				main.headline("LE PATRON DE JOE'S CRIBLÉ DE BALLES", "%s avait mis un contrat sur sa tête. Touché à l'épaule devant son domicile, le boss s'en sort, mais restera alité %d jours." % [boss_name, days])
				_log("Contrat de %s : le boss blessé (%d jours)." % [boss_name, days])
			else:
				main.show_banner("Un tueur envoyé par %s attendait le boss devant chez lui… tes gardes l'ont repéré à temps." % boss_name)
				add_xp("defense", 0.5)


func contract_chance(r: String) -> float:
	var atk := power(men_at("libre")) + (boss_power() if not boss_unavailable() else 0.0) * 0.5
	var def := float(rivals[r]["men"]) * 3.0 + 18.0 + (10.0 if E.PERSONALITIES.get(r, {}).get("type", "") == "Calculateur" else 0.0)
	if atk <= 0.0:
		return 0.0
	return clampf(atk / (atk + def) + car_bonus("attaque"), 0.05, 0.85)


func contract_cost() -> float:
	return 400.0 * float(main.era_price_mult())


func act_contract(r: String) -> void:
	var team := men_at("libre")
	if team.size() < 3 or main.dirty_cash() < contract_cost() or not rivals[r]["alive"]:
		main.show_banner("Il faut au moins 3 hommes libres et %s pour monter un contrat." % main._usd(contract_cost()))
		return
	main.pay_dirty(contract_cost())
	main.dyn.attack_check(r)
	var ch := contract_chance(r)
	var rn: String = E.RIVALS[r]["nom"]
	var bn: String = boss_of(r)
	pol.offend(r, 40.0)
	evidence = minf(100.0, evidence + 12.0)
	main.heat = minf(100.0, float(main.heat) + 15.0)
	main.play_sfx("burst")
	if randf() < ch:
		rivals[r]["alive"] = false
		rivals[r]["men"] = 0.0
		var got := []
		for k in districts:
			if districts[k]["owner"] == r:
				districts[k]["owner"] = "joueur"
				districts[k]["defense"] = 0
				got.append(String(E.DISTRICTS[k]["nom"]))
		main.stat_add("chefs")
		add_xp("quartier", 2.0)
		main.headline("%s ABATTU" % bn.to_upper(), "Le chef de %s est tombé sous les balles à la sortie d'un restaurant. Sans lui, sa famille s'est dispersée dans la nuit. Ses quartiers passent sous le contrôle du Syndicat%s." % [rn, (" : " + ", ".join(got)) if not got.is_empty() else ""])
		_log("%s éliminé : %s récupère %d quartier(s)." % [bn, "la famille", got.size()])
		main.refresh_speakeasy_sites()
	else:
		var dead := ""
		for m in team:
			if dies(m, 0.35):
				dead += " " + _casualty(m, "pendant le contrat sur " + bn)
		rivals[r]["rancune"] = 100.0
		main.headline("ATTENTAT MANQUÉ CONTRE %s" % bn.to_upper(), "Fusillade dans le quartier de %s : le chef de %s a échappé de peu à un commando. Il a juré de se venger.%s" % [rn, rn, dead])
		_log("Contrat raté sur %s." % bn)
	update_guards()
	refresh()


# ================================================================== LA JOURNÉE ET L'HEURE

func on_day() -> String:
	add_xp("jour")
	var parts := []
	# loyauté et trahisons
	for m in men.duplicate():
		if main.money < 0.0:
			m["loyaute"] = float(m["loyaute"]) - 12.0
		else:
			m["loyaute"] = minf(100.0, float(m["loyaute"]) + 2.0)
		if float(m["loyaute"]) < 25.0 and randf() < 0.35:
			var alive := _alive_rivals()
			var to: String = alive[randi() % alive.size()] if not alive.is_empty() else ""
			if to != "":
				rivals[to]["men"] = float(rivals[to]["men"]) + 1.0
			_kill_man(m, "a trahi la famille" + (" et rejoint " + E.RIVALS[to]["nom"] if to != "" else ""))
			main.show_banner("%s a trahi la famille !" % m["nom"])
	_hospital_prison_day()
	_prison_day()
	_valentine_check()
	# racket
	var rk := 0.0
	for k in owned():
		rk += racket_income(k)
	if rk > 0.0:
		main.money += rk
		main.book("racket", rk)
		dirty_income(rk)
		parts.append("racket +%s" % main._usd(rk))
	var bt := _brothels_day()
	if bt != "":
		parts.append(bt)
	var ct := _casinos_day()
	if ct != "":
		parts.append(ct)
	var cb := _city_bonus_day()
	if cb != "":
		parts.append(cb)
	# speakeasies
	last_income = rk
	var sk := _speakeasies_day()
	if speak_rev_today > 0.0:
		parts.append("speakeasies +%s" % main._usd(speak_rev_today))
	if sk > 0.0:
		parts.append("%d camion(s) de réassort" % int(sk))
	# blanchiment
	var cap := launder_capacity()
	if cap > 0.0 and dirty > 0.0:
		var amt := minf(dirty, cap)
		var fee := amt * E.LAUNDER_FEE * (0.5 if rank("comptable") > 0 else 1.0) * (0.0 if main.zur != null and main.zur.fee_free() else 1.0)
		main.money += amt                             # l'argent sale blanchi passe sur le compte propre
		main.money -= fee
		main.book("blanchiment", -fee)
		dirty -= amt
		main.stat_add("blanchi", int(amt))
		add_xp("verre", amt / 50.0)
		var to_acc := minf((amt - fee) * parrain_share, maxf(0.0, main.money))
		main.money -= to_acc
		main.book("parrain", -to_acc)
		parrain += to_acc
		parts.append("%s blanchis%s" % [main._usd(amt), (" (%s versés au compte du Parrain)" % main._usd(to_acc)) if to_acc > 0.0 else ""])
		if main.com != null:
			main.com.declare(amt)
	var lb := coll_bonus("loyaute")
	if lb > 0.0:
		for m in men:
			m["loyaute"] = minf(100.0, float(m["loyaute"]) + lb)
	dirty = maxf(dirty, 0.0)
	_fed_daily()
	_rivals_day()
	_vendettas_day()
	_refresh_recruits()
	for c in holes_node.get_children():
		c.queue_free()
	update_guards()
	if _visible():
		refresh()
	return ", ".join(parts)


func speak_saturation() -> float:
	# au-delà d'une quinzaine de bars, ils se font concurrence entre eux : chaque bar rapporte moins
	var n := bars().size()
	return 1.0 / (1.0 + maxf(0.0, n - 15.0) / 40.0)


func _speakeasies_day() -> float:
	# chaque matin : les speakeasies vendent ce qu'ils ont en stock, puis un camion part les réapprovisionner jusqu'aux quantités voulues
	var trucks_out := 0
	var total_rev := 0.0
	for k in bars():
		var legal := is_legal_bar(k)
		var hostile := bar_hostile(k)
		var stock := speak_stock(k)
		var cible := speak_target(k)
		# 1) ventes de la journée
		var r := int(E.DISTRICTS[k]["richesse"])
		var demand := int(round(speak_need(k) * randf_range(0.8, 1.2) * clampf(main.reputation, 0.5, 1.5) * (0.75 if hostile != "" else 1.0)))
		var order := D.SPIRITS.duplicate()
		order.shuffle()
		var sold := 0
		var rev := 0.0
		var round_i := 0
		# tour par tour, une bouteille de chaque alcool en stock (même répartition qu'avant), jusqu'à ce que la demande
		# soit servie ou le stock épuisé : plus de plafond à 40 tours (un bar qui ne sert que du whisky vendait 40 bouteilles au plus)
		while sold < demand and round_i < 100000:
			round_i += 1
			var any := false
			for sp in order:
				if sold >= demand:
					break
				if int(stock.get(sp, 0)) > 0:
					stock[sp] = int(stock[sp]) - 1
					sold += 1
					any = true
					rev += 10.0 * float(main.prices[sp]) * (0.7 + 0.25 * r) * float(main.quality[sp]) * (1.0 + [0.0, 0.2, 0.45][speak_lvl(k, "prestige")])
			if not any:
				break
		rev *= clampf(main.reputation, 0.5, 1.5) * speak_saturation()
		if sold > 0 and legal:
			# bar légal : taxe sur l'alcool comme chez Joe's, argent propre déclaré, aucune pression
			var net := rev * (1.0 - D.LICENSE_TAX)
			main.money += net
			main.book("speakeasies", net)
			if main.com != null:
				main.com.declare(net)
			total_rev += net
			if speak_lvl(k, "prestige") >= 2:
				main.reputation = minf(1.5, float(main.reputation) + 0.004)
		elif sold > 0:
			main.money += rev
			main.book("speakeasies", rev)
			dirty_income(rev)
			total_rev += rev
			main.heat = minf(100.0, main.heat + 1.2 * main.heat_mult() * (1.0 + 0.2 * speak_lvl(k, "places")))
			if speak_lvl(k, "prestige") >= 2:
				main.reputation = minf(1.5, float(main.reputation) + 0.004)
		districts[k]["rev"] = rev * (1.0 - D.LICENSE_TAX) if legal else rev     # bilan du jour, pour le Bureau
		districts[k]["vendu"] = sold
		districts[k]["demande"] = demand
		if sold < demand:
			_log("Rupture au %s de %s : %d / %d bouteilles vendues." % [bar_word(k), E.DISTRICTS[k]["nom"], sold, demand])
		# 2) réapprovisionnement jusqu'aux quantités voulues (le capo de la ville peut s'en charger)
		var capo_run: bool = main.org != null and main.org.manages(k)
		if capo_run:
			cible = main.org.auto_target(k, sold, demand)
		var load := {}
		var taken := 0
		for sp2 in D.SPIRITS:
			var want := maxi(0, int(cible.get(sp2, 0)) - int(stock.get(sp2, 0)))
			if want <= 0:
				continue
			var n: int = mini(int(main.wh_bottles[sp2]), want)
			main.wh_bottles[sp2] = int(main.wh_bottles[sp2]) - n
			var n2: int = mini(int(main.verres[sp2] / 10), want - n)
			main.verres[sp2] = int(main.verres[sp2]) - n2 * 10
			if capo_run and n + n2 < want:
				# l'entrepôt est vide : le capo achète le reste à des contrebandiers, sur sa caisse
				var n3: int = main.org.buy_bottles(city_of(k), want - n - n2)
				n2 += n3
			if n + n2 > 0:
				load[sp2] = n + n2
				taken += n + n2
		if taken > 0 and city_of(k) != "chicago":
			# hors de Chicago, l'alcool voyage par le train de nuit, caché dans des wagons de meubles
			if hostile != "" and randf() < (0.05 if capo_run else 0.2):
				_log("Livraison détournée à %s par %s : %d bouteilles perdues." % [E.DISTRICTS[k]["nom"], E.RIVALS[hostile]["nom"], taken])
				main.show_banner("%s a détourné la livraison de ton bar de %s (%d bouteilles)." % [E.RIVALS[hostile]["nom"], E.DISTRICTS[k]["nom"], taken])
			else:
				speak_delivered(k, taken, load)
		elif taken > 0:
			main.dispatch_speak_truck(k, taken, load)
			trucks_out += 1
	main.storage_dirty = true
	last_income += total_rev
	speak_rev_today = total_rev
	return float(trucks_out)


func speak_need(k: String) -> int:
	return int(round((E.SPEAKEASY_BOTTLES + 5 * int(E.DISTRICTS[k]["richesse"])) * (1.0 + 0.5 * speak_lvl(k, "places"))))


func speak_lvl(k: String, kind: String) -> int:
	return int(districts[k].get(kind, 0)) if districts.has(k) else 0


const SPEAK_UP := {
	"places":   {"nom": "Agrandir la salle", "prix": [600.0, 1500.0], "info": ["Une arrière-salle de plus : ventes +50 %.", "La cave voisine rachetée et percée : ventes +100 % au total."]},
	"prestige": {"nom": "Monter en gamme", "prix": [500.0, 1400.0], "info": ["Moquette, lustre et pianiste : chaque bouteille rapporte 20 % de plus.", "Velours, cristal et chanteuse de jazz : +45 % au total, et ta réputation monte un peu chaque jour."]},
}


func speak_up(k: String, kind: String) -> void:
	var lv := speak_lvl(k, kind)
	if lv >= 2 or not has_bar(k):
		return
	var cost := float(SPEAK_UP[kind]["prix"][lv]) * float(main.era_price_mult())
	if main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	districts[k][kind] = lv + 1
	add_xp("investissement")
	main.play_sfx("cash")
	main.show_banner("Speakeasy de %s : %s" % [E.DISTRICTS[k]["nom"], SPEAK_UP[kind]["info"][lv]])
	main.rebuild_speakeasy(k)
	refresh()


func speak_stock(k: String) -> Dictionary:
	if not districts[k].has("stock") or typeof(districts[k]["stock"]) != TYPE_DICTIONARY:
		districts[k]["stock"] = {}
	return districts[k]["stock"]


func speak_target(k: String) -> Dictionary:
	if not districts[k].has("cible") or typeof(districts[k]["cible"]) != TYPE_DICTIONARY or districts[k]["cible"].is_empty():
		var need := speak_need(k)
		districts[k]["cible"] = {"gin": int(need / 2) + 2, "whisky": int(need / 2) + 2}
	return districts[k]["cible"]


func set_speak_target(k: String, sp: String, d: int) -> void:
	var c := speak_target(k)
	c[sp] = clampi(int(c.get(sp, 0)) + d, 0, 200)
	refresh()


func speak_delivered(k: String, bottles: int, load := {}) -> float:
	if not has_bar(k):
		return 0.0
	var stock := speak_stock(k)
	if load.is_empty():
		load = {"whisky": bottles}
	for sp in load:
		stock[sp] = int(stock.get(sp, 0)) + int(load[sp])
	if city_of(k) == "chicago":
		main.show_banner("Livraison arrivée au %s de %s : %d bouteilles en stock." % [bar_word(k), E.DISTRICTS[k]["nom"], bottles])
	return 0.0


func _speak_up_panel(side: VBoxContainer, k: String) -> void:
	for kind in SPEAK_UP:
		var kd: String = kind
		var kk: String = k
		var lv := speak_lvl(k, kind)
		var nm: String = SPEAK_UP[kind]["nom"]
		if lv >= 2:
			side.add_child(main._lbl("%s : niveau maximum ✓" % nm, 12, GREEN))
			continue
		var cost := float(SPEAK_UP[kind]["prix"][lv]) * float(main.era_price_mult())
		var b = main._btn_s("%s (%d/2) · %s" % [nm, lv, main._usd(cost)], func(): speak_up(kk, kd), 12)
		b.disabled = main.dirty_cash() < cost
		b.tooltip_text = SPEAK_UP[kind]["info"][lv]
		side.add_child(b)


func _speak_stock_panel(side: VBoxContainer, k: String) -> void:
	var stock := speak_stock(k)
	var cible := speak_target(k)
	var tot := 0
	for sp in stock:
		tot += int(stock[sp])
	side.add_child(main._lbl("Stock du " + bar_word(k) + " : %d bouteilles · ventes ~%d / jour" % [tot, speak_need(k)], 13, GOLD))
	for sp2 in D.SPIRITS:
		var s2: String = sp2
		var kk: String = k
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		row.add_child(_fixed(main._lbl("%s : %d" % [D.SPIRIT_NAME[sp2], int(stock.get(sp2, 0))], 12), 92))
		row.add_child(main._lbl("viser", 11, MUTED))
		row.add_child(main._btn("−", func(): set_speak_target(kk, s2, -2), 11))
		row.add_child(_fixed(main._lbl(str(int(cible.get(sp2, 0))), 12, GOLD), 26))
		row.add_child(main._btn("+", func(): set_speak_target(kk, s2, 2), 11))
		side.add_child(row)
	side.add_child(main._wrap("Chaque matin, le speakeasy vend son stock (au prix de tes verres, × la richesse du quartier), puis le camion le remplit jusqu'aux quantités visées, depuis l'entrepôt ou la réserve du bar.", 11, MUTED, 260))


func _alive_rivals() -> Array:
	var out := []
	for r in rivals:
		if rivals[r]["alive"]:
			out.append(r)
	return out


func _rival_districts(r: String) -> Array:
	var out := []
	for k in districts:
		if districts[k]["owner"] == r:
			out.append(k)
	return out


## le chef actuel d'une famille rivale (il change quand la famille renaît)
func boss_of(r) -> String:
	if rivals.has(r) and String(rivals[r].get("boss_name", "")) != "":
		return String(rivals[r]["boss_name"])
	return String(E.RIVALS[r]["boss"]) if E.RIVALS.has(r) else "?"


const BOSS_NAMES := {
	"irl": [["Liam", "Patrick", "Declan", "Brendan", "Cormac", "Owen", "Kieran", "Sean", "Danny", "Frankie"], ["Maureen", "Bridget", "Siobhan", "Kathleen"], ["Callahan", "Murphy", "Flanagan", "Keane", "Brennan", "Gallagher"]],
	"ita": [["Carmine", "Vito", "Luciano", "Sal", "Tommaso", "Gaetano", "Paolo", "Angelo", "Rocco", "Enzo"], ["Rosa", "Carmela", "Concetta", "Lucia"], ["Russo", "Esposito", "Ferraro", "Greco", "Caruso", "Barone"]],
	"pol": [["Tadeusz", "Jerzy", "Kazimierz", "Walter", "Stefan", "Joe", "Eddie"], ["Halina", "Irena", "Zofia"], ["Kowalski", "Nowicki", "Zielinski", "Wozniak", "Mazur"]],
	"jew": [["Sam", "Moe", "Izzy", "Louis", "Benny", "Harry", "Meyer", "Abe"], ["Esther", "Ruth", "Golda"], ["Weiss", "Rosen", "Shapiro", "Goldberg", "Feldman"]],
	"fra": [["Émile", "Gaston", "Lucien", "René", "Marcel", "Armand"], ["Odette", "Yvonne", "Germaine"], ["Tremblay", "Gagnon", "Bouchard", "Pelletier", "Lavoie"]],
	"chi": [["Henry", "Tom", "Wing", "Kwan", "Sam", "Eddie"], ["Mei", "Lin", "Rose"], ["Wong", "Chan", "Leung", "Chin", "Moy"]],
	"gen": [["Frank", "Eddie", "Jack", "Charlie", "Frankie", "Mike", "Lou"], ["Ruth", "Dolores", "Mae"], ["Miller", "Brooks", "Carter", "Hayes", "Doyle"]],
}
const NICKNAMES := ["« le Jeune »", "« le Balafré »", "« Deux-Doigts »", "« le Prêtre »", "« Gueule d'Ange »", "« le Taiseux »", "« la Fouine »", "« le Comptable »"]


func _origin_key(r) -> String:
	var o := String(E.RIVALS[r].get("origine", "")).to_lower()
	if o.contains("irland"):
		return "irl"
	if o.contains("sicil") or o.contains("ital"):
		return "ita"
	if o.contains("polon"):
		return "pol"
	if o.contains("detroit") or o.contains("bronx"):
		return "jew"
	if o.contains("canad") or o.contains("passeur"):
		return "fra"
	if o.contains("chinatown"):
		return "chi"
	return "gen"


func _new_boss_name(r, kind: String) -> String:
	var pools: Array = BOSS_NAMES[_origin_key(r)]
	var cur := boss_of(r)
	var surname: String = cur.split(" ")[cur.split(" ").size() - 1]
	for _i in 8:
		var first: String = pools[1][randi() % pools[1].size()] if kind == "veuve" else pools[0][randi() % pools[0].size()]
		var sur := surname
		if kind == "lieutenant":
			sur = pools[2][randi() % pools[2].size()]
		var nick := (" " + String(NICKNAMES[randi() % NICKNAMES.size()])) if randf() < 0.4 and kind != "veuve" else ""
		if kind == "veuve":
			first = "Mrs " + first if randf() < 0.5 else first
		var nm := "%s%s %s" % [first, nick, sur]
		if nm != cur and not cur.contains(first + " "):
			return nm
	return "%s %s Jr." % [pools[0][0], surname]


func _resurgence_day() -> void:
	# une famille tombée ne reste pas morte : un neveu, un ancien lieutenant ou une bande montante relève le nom,
	# recrute (plus fort à chaque époque) et soulève les quartiers que tu tiens mal
	if int(main.day) < int(resurgence_cd):
		return
	var cands := []
	for r in rivals:
		var rd: Dictionary = rivals[r]
		if rd["alive"] or not city_open(rival_city(r)):
			continue
		if int(main.day) - int(rd.get("dead_day", 0)) < 12:
			continue
		if rd.has("exil") and int(main.day) < int(rd.get("exil_back", 0)):
			continue                    # elle se refait une santé ailleurs
		cands.append(r)
	if cands.is_empty() or randf() > 0.12 + 0.02 * cands.size():
		return
	var r2: String = cands[randi() % cands.size()]
	var rd2: Dictionary = rivals[r2]
	var yr := int(main.cal_date()[0])
	var home_c := rival_city(r2)
	var capo: Dictionary = main.org.capo_of(home_c) if main.org != null else {}
	var from_exile := rd2.has("exil")
	if not capo.is_empty() and not from_exile and randf() < 0.65:
		# le capo de la ville étouffe le retour dans l'œuf : la famille part se refaire ailleurs, dans une ville que tu ne tiens pas
		resurgence_cd = int(main.day) + 6
		var free_c := []
		for c in E.CITIES:
			if not city_open(c) and c != home_c:
				free_c.append(c)
		var cn: String = E.CITIES[home_c]["nom"]
		if free_c.is_empty():
			rd2["dead_day"] = int(main.day)
			main.show_banner("Ton capo %s a étouffé dans l'œuf le retour de %s à %s." % [capo["nom"], E.RIVALS[r2]["nom"], cn])
			return
		var ex: String = free_c[randi() % free_c.size()]
		rd2["exil"] = ex
		rd2["exil_day"] = int(main.day)
		rd2["exil_back"] = int(main.day) + randi_range(15, 30)
		main.headline("%s CHASSÉE DE %s" % [String(E.RIVALS[r2]["nom"]).to_upper(), cn.to_upper()], "Les héritiers de %s ont tenté de relever la famille, mais les hommes de %s les attendaient. Ils seraient partis s'installer à %s pour s'y refaire." % [boss_of(r2), capo["nom"], E.CITIES[ex]["nom"]])
		main.show_banner("Ton capo %s a chassé %s de %s. Ils se replient à %s… et reviendront plus forts." % [capo["nom"], E.RIVALS[r2]["nom"], cn, E.CITIES[ex]["nom"]])
		return
	var gen := int(rd2.get("gen", 0)) + 1
	rd2["gen"] = gen
	rd2["alive"] = true
	rd2["rancune"] = 60.0
	rd2["men"] = float(E.RIVALS[r2]["men"]) * (1.0 + (yr - 1930) * 0.06 + gen * 0.25)
	var exile_txt := ""
	if from_exile:
		# elle s'est développée loin de toi : elle revient bien plus nombreuse
		var away := int(main.day) - int(rd2.get("exil_day", int(main.day)))
		rd2["men"] = float(rd2["men"]) * (1.5 + minf(1.0, away * 0.02))
		exile_txt = " Elle revient de %s, où elle s'est refait une santé pendant %d jours." % [E.CITIES[String(rd2["exil"])]["nom"], away]
		rd2.erase("exil")
		rd2.erase("exil_day")
		rd2.erase("exil_back")
	resurgence_cd = int(main.day) + 6
	# elle soulève les quartiers les moins bien tenus de sa ville (ou s'installe sur un quartier neutre)
	var city_k := []
	for k in districts:
		if city_of(k) == rival_city(r2) and not _any_home(k) and String(districts[k]["owner"]) in ["joueur", "neutre"] and k != String(E.CITIES[rival_city(r2)]["home"]):
			city_k.append(k)
	city_k.sort_custom(func(a, b): return int(districts[a]["defense"]) < int(districts[b]["defense"]))
	var taken := []
	var max_take := 2 + mini(gen, 2) - (1 if not capo.is_empty() else 0)
	for k2 in city_k:
		if taken.size() >= max_take:
			break
		if String(districts[k2]["owner"]) == "joueur" and int(districts[k2]["defense"]) >= 6:
			continue
		if String(districts[k2]["owner"]) == "joueur" and not capo.is_empty() and men_at(k2).size() >= 2:
			continue                    # les garnisons du capo tiennent bon
		districts[k2]["owner"] = r2
		districts[k2]["defense"] = 4 + gen
		taken.append(String(E.DISTRICTS[k2]["nom"]))
	if taken.is_empty():
		rd2["alive"] = false
		return
	var wk := randi() % 4
	var who: String = ["Le neveu de %s", "Un ancien lieutenant de %s", "Le fils de %s, sorti de prison,", "La veuve de %s"][wk] % boss_of(r2)
	# un nouveau chef, avec un nouveau nom : le neveu et le fils gardent le nom de famille, le lieutenant a le sien, la veuve prend la tête
	var nb := _new_boss_name(r2, ["neveu", "lieutenant", "fils", "veuve"][wk])
	rd2["boss_name"] = nb
	if main.dyn != null:
		main.dyn.buried.erase(r2)                 # le jour où il tombera, il aura droit à ses funérailles lui aussi
	main.headline("%s RENAÎT DE SES CENDRES" % String(E.RIVALS[r2]["nom"]).to_upper(), "%s relève la famille avec %d hommes, mieux armés que jamais. %s passent sous son contrôle en une nuit. Le nouveau patron s'appelle %s." % [who, int(rd2["men"]), ", ".join(taken), nb])
	_log("%s reprend %s." % [E.RIVALS[r2]["nom"], ", ".join(taken)])
	var cname: String = E.CITIES[rival_city(r2)]["nom"]
	main.show_banner("⚠ %s est de retour à %s !" % [E.RIVALS[r2]["nom"], cname])
	main.play_sfx("chime")
	var rc := rival_city(r2)
	main._event_dialog("⚠ Retour d'une famille rivale", "%s est de retour à %s.%s\n\n%s a repris le flambeau avec %d hommes et s'est emparé de : %s.\n\nRenforce tes quartiers ou reprends-les avant qu'elle ne grandisse." % [E.RIVALS[r2]["nom"], cname, exile_txt, who, int(rd2["men"]), ", ".join(taken)], [
		["Voir %s sur la carte" % cname, _show_city.bind(rc)],
		["Plus tard", func(): pass]])


func _show_city(c: String) -> void:
	city = c
	open("carte")


func _rivals_day() -> void:
	_resurgence_day()
	for r in _alive_rivals():
		var rd: Dictionary = rivals[r]
		var base := float(E.RIVALS[r]["men"])
		# une famille qui n'a plus un seul quartier dans sa ville est finie : ses hommes désertent ou passent chez toi
		if _rival_districts(r).is_empty() and city_open(rival_city(r)):
			rd["alive"] = false
			rd["men"] = 0.0
			rd["dead_day"] = int(main.day)
			_log("%s n'existe plus." % E.RIVALS[r]["nom"])
			main.headline("%s EST TOMBÉE" % String(E.RIVALS[r]["nom"]).to_upper(), "Sans un seul quartier à elle, la famille de %s s'est effondrée : ses derniers hommes ont quitté la ville ou demandé à travailler pour toi." % boss_of(r))
			continue
		rd["men"] = minf(base * 1.5, float(rd["men"]) + 0.35)
		var rcity := rival_city(r)
		var ally_t: String = pol.ally_target(r)
		if ally_t != "" and rivals.has(ally_t) and rivals[ally_t]["alive"] and rival_city(ally_t) == rcity and randf() < 0.5:
			_rival_vs_rival(r, ally_t)
		var war_f := 2.0 if pol.at_war(r) else 1.0
		if randf() > float(E.RIVALS[r]["aggr"]) * 0.3 * float(main.mod("rivaux")) * war_f * (1.5 if boss_in_prison() else 1.0):
			continue
		var mine := []
		for km in owned():
			if city_of(km) == rcity:
				mine.append(km)
		if pol.at_peace(r):
			mine = []
		var neutral := []
		for k in districts:
			if districts[k]["owner"] == "neutre" and city_of(k) == rcity and not _any_home(k):
				neutral.append(k)
		if not mine.is_empty() and randf() < 0.5:
			_rival_attacks_district(r, mine[randi() % mine.size()])
		elif not neutral.is_empty() and float(rd["men"]) > 3.0:
			var k2: String = neutral[randi() % neutral.size()]
			if randf() < 0.6:
				districts[k2]["owner"] = r
				districts[k2]["defense"] = 3
				rd["men"] = float(rd["men"]) - 1.0
				_log("%s s'empare de %s." % [E.RIVALS[r]["nom"], E.DISTRICTS[k2]["nom"]])
		# renforce ses garnisons
		for k3 in _rival_districts(r):
			if int(districts[k3]["defense"]) < 6 and float(rd["men"]) > 4.0 and randf() < 0.3:
				districts[k3]["defense"] = int(districts[k3]["defense"]) + 1
				rd["men"] = float(rd["men"]) - 1.0


func _rival_vs_rival(a: String, x: String) -> void:
	# une famille alliée s'en prend à une autre
	var targets := _rival_districts(x)
	if targets.is_empty():
		return
	var k: String = targets[randi() % targets.size()]
	var atk := float(rivals[a]["men"]) * 4.5 * 0.35 * randf_range(0.6, 1.2)
	var def := int(districts[k]["defense"]) * 5.0 + 4.0
	if atk > def:
		districts[k]["owner"] = a
		districts[k]["defense"] = 2
		rivals[x]["men"] = maxf(0.0, float(rivals[x]["men"]) - 2.0)
		main.show_banner("Tes alliés de %s ont pris %s à %s !" % [E.RIVALS[a]["nom"], E.DISTRICTS[k]["nom"], E.RIVALS[x]["nom"]])
		_log("%s prend %s à %s." % [E.RIVALS[a]["nom"], E.DISTRICTS[k]["nom"], E.RIVALS[x]["nom"]])
	else:
		rivals[a]["men"] = maxf(0.0, float(rivals[a]["men"]) - 1.0)
		rivals[x]["men"] = maxf(0.0, float(rivals[x]["men"]) - 1.0)


func _rival_attacks_district(r: String, k: String) -> void:
	if main.pres != null and main.pres.protects(k):
		return                                  # règle de la Commission : Las Vegas, ville ouverte
	var rd: Dictionary = rivals[r]
	var atk := float(rd["men"]) * 4.5 * 0.35 * randf_range(0.6, 1.2)
	var garrison := men_at(k)
	var def: float = power(garrison) * float(pol.mult("defense")) + 5.0
	if main.org != null:
		def *= float(main.org.def_mult(k))
	var nm: String = E.DISTRICTS[k]["nom"]
	main.auto_pause("%s attaque %s" % [String(E.RIVALS[r]["nom"]), nm])
	if atk > def:
		if main.suivi != null:
			main.suivi.note("💥", "%s nous prend %s" % [String(E.RIVALS[r]["nom"]), nm])
		districts[k]["owner"] = r
		districts[k]["defense"] = 3
		if not is_legal_bar(k):
			districts[k]["speakeasy"] = false
		for m in garrison:
			if dies(m, 0.5):
				_casualty(m, "en défendant " + nm)
			else:
				m["poste"] = "libre"
		add_xp("attaque_subie")
		main.show_banner("%s a pris %s ! Tes hommes ont été chassés." % [E.RIVALS[r]["nom"], nm])
		_log("%s nous a pris %s." % [E.RIVALS[r]["nom"], nm])
	else:
		rd["men"] = maxf(0.0, float(rd["men"]) - float(randi_range(1, 2)))
		add_xp("defense")
		main.show_banner("%s a attaqué %s, mais ta garnison l'a repoussé !" % [E.RIVALS[r]["nom"], nm])
		_log("Attaque de %s repoussée à %s." % [E.RIVALS[r]["nom"], nm])


## le procès s'ouvre à son heure d'audience (10 h ou 13 h) le jour fixé : cortège, audience, verdict
func _trial_check() -> void:
	if trial.is_empty() or bool(trial.get("audience", false)):
		return
	var j := int(trial["jour"])
	var hh: float = main.hour()
	if int(main.day) > j or (int(main.day) == j and hh >= float(trial.get("h", 10)) and hh >= 6.0):
		if main.court != null:
			# le cortège arrive au palais de justice, l'audience se joue, puis le verdict s'applique
			trial["audience"] = true
			var won := randf() < trial_chance()
			main.court.play_trial(won, _verdict.bind(1 if won else 0))
		else:
			_verdict()


## le jour du procès, le Parrain va au palais de justice, pas chez Joe's
func trial_today() -> bool:
	return not trial.is_empty() and int(main.day) == int(trial["jour"])


func on_hour() -> void:
	if main.in_title:
		return
	_trial_check()
	# le panneau « Missions en cours » se remet à jour chaque heure (voitures maquillées, exports arrivés, retours…)
	if ui.has("missions"):
		_show_missions()
	var hh: float = main.hour()
	if offer.is_empty() and scene.is_empty() and hh >= 7.0 and hh < 23.0 and randf() < 0.07 and not main.ui["dialog"].visible:
		_offer_truck()
		return
	if scene.size() > 0 or main.patrol.size() > 0 or main.view_level != 0:
		return
	if main.ui["dialog"].visible or main.ui["paper"].visible:
		return
	var h: float = main.hour()
	if not pending_funerals.is_empty() and h >= 9.0 and h < 18.0:
		_funeral_dialog()
		return
	if pending_driveby != "" and (h >= 10.0 or h < 4.0):
		var pr := pending_driveby
		pending_driveby = ""
		if rivals.has(pr) and rivals[pr]["alive"]:
			_start_driveby(pr)
			return
	if not (h >= 21.0 or h < 4.0):
		return
	var alive := _alive_rivals()
	if alive.is_empty():
		return
	var hostile := []
	for ra in alive:
		if not pol.at_peace(ra) and rival_city(ra) == "chicago":
			hostile.append(ra)
	alive = hostile
	if alive.is_empty():
		return
	var p := 0.0
	for r in alive:
		if float(rivals[r]["men"]) > 2.0:
			p += float(E.RIVALS[r]["aggr"]) * (2.0 if pol.at_war(r) else 1.0)
	p *= 0.012 * (1.0 + owned().size() * 0.15) * float(main.mod("rivaux"))
	if randf() < p:
		var r2: String = alive[randi() % alive.size()]
		if main.annex_level >= 2 and randf() < 0.25:
			_salon_smash(r2)
		else:
			_start_driveby(r2)


func _salon_smash(r: String) -> void:
	var loss: float = randf_range(60.0, 150.0) * main.era_price_mult() * (0.6 if rank("gardes") > 0 else 1.0)
	main.pay_dirty_first(loss)
	main.salon_slots.clear()
	main.heat = minf(100.0, main.heat + 5.0)
	add_xp("attaque_subie")
	main.play_sfx("glass")
	main.show_banner("Des hommes de %s ont saccagé le Salon Rouge ! Les clients ont fui, %s de dégâts." % [E.RIVALS[r]["nom"], main._usd(loss)])
	_log("Le Salon Rouge saccagé par %s." % E.RIVALS[r]["nom"])


# ------------------------------------------------------------------ embuscades sur les camions de livraison

func maybe_ambush(t: Dictionary, xmin := -32.0, xmax := -14.0) -> void:
	var alive := []
	for ra in _alive_rivals():
		if (pol == null or not pol.at_peace(ra)) and rival_city(ra) == "chicago":
			alive.append(ra)
	if alive.is_empty():
		return
	var chance := 0.1 * (1.0 + owned().size() * 0.1)
	if not men_at("escorte").is_empty():
		chance *= 0.6
	if car_has("double_fond"):
		chance *= 0.7
	if car_has("plaques"):
		chance *= 0.85
	if main.civ != null:
		chance *= float(main.civ.ambush_mult())
	if randf() < chance:
		t["ambush_x"] = randf_range(xmin, xmax)
		t["ambush_rival"] = alive[randi() % alive.size()]


func _log(t: String) -> void:
	log_lines.push_front("%s · %s" % [main.date_text(), t])
	while log_lines.size() > 14:
		log_lines.pop_back()


# ================================================================== SCÈNES 3D : FUSILLADES

func _gunman(pos: Vector3, rot_y: float, coat: Color, hat: Color):
	var g = PERSON.new()
	main.level0.add_child(g)
	g.setup(main, "gangster", coat, hat, "fedora")
	g.state = "idle"
	g.position = pos
	g.rotation.y = rot_y
	return g


func _fx_add(n: Node3D, ttl: float) -> void:
	fx.append({"node": n, "ttl": ttl})


func _shoot(from: Vector3, to: Vector3) -> void:
	var d := to - from
	if d.length() < 0.2:
		return
	var tr := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.025, 0.025, d.length())
	tr.mesh = bm
	tr.material_override = P.emissive(Color(1.0, 0.85, 0.4), 4.0)
	main.level0.add_child(tr)
	tr.position = from + d / 2.0
	if absf(d.normalized().y) < 0.95:
		tr.look_at(to, Vector3.UP)
	_fx_add(tr, 0.05)
	var fl := P.light(main.level0, from, 3.5, Color(1.0, 0.75, 0.35), 4.0)
	_fx_add(fl, 0.05)
	var sp := P.sphere(main.level0, 0.12, from, P.emissive(Color(1.0, 0.8, 0.3), 5.0))
	_fx_add(sp, 0.04)


func _muzzle(g) -> Vector3:
	var fwd := Vector3(sin(g.rotation.y), 0, cos(g.rotation.y))
	return g.position + Vector3(0, 1.1, 0) + fwd * 0.35


func _hole(pos: Vector3) -> void:
	if holes_node.get_child_count() > 60:
		return
	P.box(holes_node, Vector3(0.07, 0.07, 0.03), pos, P.mat(Color(0.03, 0.03, 0.03)))


func _fall(g) -> void:
	if g == null or not is_instance_valid(g):
		return
	g.rotation.x = -1.45
	g.position.y = 0.12


func _free_node(n) -> void:
	if n != null and is_instance_valid(n):
		n.queue_free()


func _rival_car(pos: Vector3, rot_y: float) -> Node3D:
	var cols := [Color(0.05, 0.05, 0.05), Color(0.08, 0.06, 0.05), Color(0.1, 0.1, 0.12)]
	return P.sedan(main.level0, pos, cols[randi() % cols.size()], rot_y)


func _rival_coat(r: String) -> Color:
	var c: Color = E.RIVALS[r]["col"]
	return c.darkened(0.7)


# ------------------------------------------------------------------ mitraillage de la façade de Joe's

func _start_driveby(r: String) -> void:
	var atk := float(E.RIVALS[r]["men"]) * 0.6 + randf_range(4.0, 9.0)
	var def: float = power(men_at("bar")) * float(pol.mult("defense"))
	if main.police_prot():
		def += 14.0          # deux agents en uniforme ripostent
	var win := def > 0.0 and randf() < def / (def + atk) * 1.1
	if main.police_prot():
		main.show_banner("Les deux agents postés devant Joe's dégainent leurs revolvers !")
	var car := _rival_car(Vector3(-112.0, 0, 4.6), 0.0)
	scene = {"type": "driveby", "phase": "arrive", "t": 0.0, "rival": r, "win": win, "car": car, "stop": 6.0, "gunmen": [], "acc": 0.0, "acc2": 0.0}
	main.show_banner("Une Ford noire remonte State Street à toute allure…")


func _driveby_process(dt: float) -> void:
	var car: Node3D = scene["car"]
	var before := car.position.x
	match scene["phase"]:
		"arrive":
			var stop: float = scene["stop"]
			car.position.x = move_toward(car.position.x, stop, maxf(4.0, (stop - car.position.x) * 1.3) * dt)
			if stop - car.position.x < 0.8:
				scene["phase"] = "slide"
				scene["t"] = 0.0
				main.play_sfx("brake")
		"slide":
			scene["t"] += dt
			var k := minf(1.0, float(scene["t"]) / 0.35)
			car.rotation.y = lerpf(0.0, 0.45, k)
			car.position.x += (1.0 - k) * 4.0 * dt
			if float(scene["t"]) >= 0.45:
				var r: String = scene["rival"]
				var gm: Array = scene["gunmen"]
				gm.append(_gunman(Vector3(car.position.x - 0.8, 0, 3.4), PI, _rival_coat(r), Color(0.05, 0.05, 0.05)))
				gm.append(_gunman(Vector3(car.position.x + 0.9, 0, 3.5), PI, _rival_coat(r), Color(0.05, 0.05, 0.05)))
				if float(rivals[r]["men"]) > 9.0:
					gm.append(_gunman(Vector3(car.position.x + 2.3, 0, 3.6), PI + 0.2, _rival_coat(r), Color(0.05, 0.05, 0.05)))
				main.panic_clients()
				main.play_sfx("burst")
				scene["phase"] = "fight"
				scene["t"] = 0.0
		"fight":
			scene["t"] += dt
			scene["acc"] += dt
			scene["acc2"] += dt
			var gm2: Array = scene["gunmen"]
			while float(scene["acc"]) >= 0.08:
				scene["acc"] -= 0.08
				var g = gm2[randi() % gm2.size()]
				var target := Vector3(randf_range(-5.5, 5.5), randf_range(0.15, 0.55), -0.83)
				if randf() < 0.35:
					target = Vector3(randf_range(-1.6, 1.6), randf_range(3.15, 4.05), -0.93)
				_shoot(_muzzle(g), target)
				if randf() < 0.5:
					_hole(target)
			if men_at("bar").size() > 0:
				while float(scene["acc2"]) >= 0.16:
					scene["acc2"] -= 0.16
					var guard = null
					for gd in main.guards:
						if gd.visible and (guard == null or randf() < 0.5):
							guard = gd
					if guard != null:
						_shoot(guard.position + Vector3(0, 1.1, 0.3), car.position + Vector3(randf_range(-1.5, 1.5), randf_range(0.8, 1.6), 0))
			if fmod(float(scene["t"]), 0.9) < dt:
				main.play_sfx("burst")
			scene["glass_t"] = float(scene.get("glass_t", 0.0)) + dt
			if float(scene["glass_t"]) >= 0.45:
				scene["glass_t"] = 0.0
				if randf() < (0.3 if scene["win"] else 0.65) and main.break_random_glass():
					scene["broken"] = int(scene.get("broken", 0)) + 1
			if float(scene["t"]) > 3.2:
				_driveby_result()
				scene["phase"] = "leave"
				scene["t"] = 0.0
		"leave":
			scene["t"] += dt
			car.rotation.y = lerpf(car.rotation.y, 0.0, minf(1.0, dt * 4.0))
			car.position.x += minf(16.0, 3.0 + float(scene["t"]) * 8.0) * dt
			if float(scene["t"]) > 3.0:
				for g2 in scene["gunmen"]:
					_free_node(g2)
				scene["gunmen"] = []
			if car.position.x > 60.0:
				for g3 in scene["gunmen"]:
					_free_node(g3)
				car.queue_free()
				scene = {}
				return
	P.spin_wheels(car, absf(car.position.x - before))


func _driveby_result() -> void:
	var r: String = scene["rival"]
	var gm: Array = scene["gunmen"]
	var rn: String = E.RIVALS[r]["nom"]
	if scene["win"]:
		_fall(gm[0])
		_free_node(gm[1])
		rivals[r]["men"] = maxf(0.0, float(rivals[r]["men"]) - 1.0)
		add_xp("defense")
		main.show_banner("Tes gardes ont riposté ! Un tueur de %s reste sur le trottoir, les autres détalent." % rn)
		_log("Mitraillage de %s repoussé devant Joe's." % rn)
	else:
		for g in gm:
			_free_node(g)
		scene["gunmen"] = []
		var era: float = main.era_price_mult()
		var dmg := randf_range(60.0, 180.0) * era * (0.6 if rank("gardes") > 0 else 1.0)
		main.money -= dmg
		main.satisfaction = maxf(0.0, float(main.satisfaction) - 0.15)
		main.reputation = maxf(0.3, float(main.reputation) - 0.06)
		var extra := ""
		var guards := men_at("bar")
		var gvictim: Dictionary = guards[randi() % guards.size()] if not guards.is_empty() else {}
		if not guards.is_empty() and dies(gvictim, 0.3):
			var victim: Dictionary = gvictim
			extra = " " + _casualty(victim, "devant Joe's")
			update_guards()
		add_xp("attaque_subie")
		main.play_sfx("glass")
		main.show_banner("%s a mitraillé Joe's : vitres brisées, clients en fuite, %s de réparations.%s" % [rn, main._usd(dmg), extra])
		_log("Joe's mitraillé par %s (%s de dégâts)." % [rn, main._usd(dmg)])
	main.heat = minf(100.0, float(main.heat) + 6.0)
	var wounded := 0
	if scene["win"]:
		wounded = 1 if randf() < 0.2 else 0
	else:
		wounded = randi_range(0, 2)
	for i in wounded:
		main._wounded_bystander(Vector3(randf_range(-5.0, 5.0), 0, randf_range(0.2, 1.4)))
	main.after_shootout(int(scene.get("broken", 0)), wounded)


# ------------------------------------------------------------------ embuscade sur un camion de livraison

func start_ambush(t: Dictionary) -> void:
	if scene.size() > 0:
		t.erase("ambush_x")
		t["state"] = "in"
		return
	var r: String = t.get("ambush_rival", "doyle")
	var truck: Node3D = t["node"]
	# sg : +1 si le camion roule vers l'est, −1 vers l'ouest ; la voiture rivale arrive toujours de face et lui barre la route
	var sg := 1.0 if float(t.get("stop", 0.0)) > truck.position.x else -1.0
	var stop := truck.position.x + 6.5 * sg
	var car := _rival_car(Vector3(stop + 40.0 * sg, 0, 4.6), PI if sg > 0.0 else 0.0)
	var atk := float(E.RIVALS[r]["men"]) * 0.5 + randf_range(4.0, 8.0)
	var escorts := men_at("escorte")
	var def := power(escorts) + 3.0
	scene = {"type": "ambush", "phase": "arrive", "t": 0.0, "rival": r, "truck": t, "car": car, "stop": stop, "sg": sg,
		"win": randf() < def / (def + atk), "gunmen": [], "escorts": [], "acc": 0.0, "acc2": 0.0}
	main.show_banner("Embuscade ! Une voiture de %s barre la route au camion de livraison." % E.RIVALS[r]["nom"])


func _ambush_process(dt: float) -> void:
	var car: Node3D = scene["car"]
	var t: Dictionary = scene["truck"]
	# le camion peut avoir déjà quitté la rue (et été supprimé) pendant que la voiture rivale s'enfuit
	var tn = t.get("node", null)
	var truck: Node3D = null
	if tn != null and is_instance_valid(tn):
		truck = tn
	if truck == null and scene["phase"] != "leave":
		car.queue_free()
		for g0 in scene["gunmen"] + scene["escorts"]:
			_free_node(g0)
		t.erase("ambush_x")
		scene = {}
		return
	var before := car.position.x
	match scene["phase"]:
		"arrive":
			var stop: float = scene["stop"]
			var sg: float = float(scene.get("sg", 1.0))
			var gap := (car.position.x - stop) * sg
			car.position.x = move_toward(car.position.x, stop, maxf(4.0, gap * 1.3) * dt)
			if gap < 0.8:
				main.play_sfx("brake")
				car.rotation.y = (PI - 0.4) if sg > 0.0 else 0.4                 # elle se met en travers, de face
				var r: String = scene["rival"]
				var gm: Array = scene["gunmen"]
				# les tireurs descendent côté camion et le visent ; les gardes de l'escorte sautent de la cabine en face d'eux
				gm.append(_gunman(Vector3(stop - 0.6 * sg, 0, 3.2), -PI / 2.0 * sg, _rival_coat(r), Color(0.05, 0.05, 0.05)))
				gm.append(_gunman(Vector3(stop - 0.4 * sg, 0, 6.0), -PI / 2.0 * sg, _rival_coat(r), Color(0.05, 0.05, 0.05)))
				var es: Array = scene["escorts"]
				var n := mini(2, men_at("escorte").size())
				for i in n:
					es.append(_gunman(Vector3(truck.position.x + 2.6 * sg, 0, 3.4 + i * 2.4), PI / 2.0 * sg, Color(0.05, 0.05, 0.06), Color(0.02, 0.02, 0.02)))
				main.play_sfx("burst")
				scene["phase"] = "fight"
				scene["t"] = 0.0
		"fight":
			scene["t"] += dt
			scene["acc"] += dt
			scene["acc2"] += dt
			var gm2: Array = scene["gunmen"]
			while float(scene["acc"]) >= 0.1:
				scene["acc"] -= 0.1
				var g = gm2[randi() % gm2.size()]
				_shoot(_muzzle(g), truck.position + Vector3(randf_range(-1.5, 2.0) * float(scene.get("sg", 1.0)), randf_range(0.8, 1.9), randf_range(-0.6, 0.6)))
			var es2: Array = scene["escorts"]
			if not es2.is_empty():
				while float(scene["acc2"]) >= 0.14:
					scene["acc2"] -= 0.14
					var e = es2[randi() % es2.size()]
					_shoot(_muzzle(e), car.position + Vector3(randf_range(-1.5, 1.5), randf_range(0.8, 1.6), 0))
			if fmod(float(scene["t"]), 0.9) < dt:
				main.play_sfx("burst")
			if float(scene["t"]) > 2.6:
				_ambush_result()
				scene["phase"] = "leave"
				scene["t"] = 0.0
		"leave":
			scene["t"] += dt
			# demi-tour et fuite par où elle est venue
			var sg2: float = float(scene.get("sg", 1.0))
			car.rotation.y = lerp_angle(car.rotation.y, 0.0 if sg2 > 0.0 else PI, minf(1.0, dt * 3.0))
			car.position.x += minf(16.0, 2.0 + float(scene["t"]) * 8.0) * dt * sg2
			if float(scene["t"]) > 2.5:
				for g2 in scene["gunmen"] + scene["escorts"]:
					_free_node(g2)
				scene["gunmen"] = []
				scene["escorts"] = []
			if car.position.x > 60.0 or car.position.x < -116.0:
				car.queue_free()
				scene = {}
				return
	P.spin_wheels(car, absf(car.position.x - before))


func _ambush_result() -> void:
	var r: String = scene["rival"]
	var rn: String = E.RIVALS[r]["nom"]
	var t: Dictionary = scene["truck"]
	var gm: Array = scene["gunmen"]
	t.erase("ambush_x")
	if scene["win"]:
		_fall(gm[0])
		_free_node(gm[1])
		rivals[r]["men"] = maxf(0.0, float(rivals[r]["men"]) - 1.0)
		t["state"] = "in"
		add_xp("embuscade")
		main.show_banner("L'escorte a repoussé l'embuscade de %s ! La livraison continue." % rn)
		_log("Embuscade de %s repoussée." % rn)
	else:
		for g in gm:
			_free_node(g)
		scene["gunmen"] = []
		t["cargo"] = {}
		t["load_n"] = 0
		var truck: Node3D = t["node"]
		var cargo_node = truck.get_node_or_null("Cargo")
		if cargo_node != null:
			cargo_node.visible = false
		truck.rotation.y = PI
		t["end"] = -112.0
		t["state"] = "out"
		var extra := ""
		var es := men_at("escorte")
		var evictim: Dictionary = es[randi() % es.size()] if not es.is_empty() else {}
		if not es.is_empty() and dies(evictim, 0.3):
			var victim: Dictionary = evictim
			extra = " " + _casualty(victim, "en escortant un camion")
		add_xp("attaque_subie")
		main.show_banner("%s a volé toute la cargaison du camion !%s Affecte des hommes à l'escorte (Famille → Hommes de main)." % [rn, extra])
		_log("Camion dévalisé par %s." % rn)


# ------------------------------------------------------------------ règlement de comptes dans la ruelle (prise d'un quartier)

func _start_battle(k: String, attackers: Array, with_boss := false) -> void:
	var r: String = districts[k]["owner"]
	var atk := (power(attackers) + (boss_power() if with_boss else 0.0)) * (1.15 if pol.at_war(r) else 1.0)
	pol.offend(r, 25.0)
	var def := _district_def(k) * randf_range(0.8, 1.2)
	var win := randf() < clampf(atk / (atk + def) + (car_bonus("attaque") if with_boss else 0.0), 0.05, 0.95)
	var our_dead := []
	var shield := (1.0 - car_bonus("protection")) if with_boss else 1.0
	for m in attackers:
		if dies(m, (0.12 if win else 0.35) * shield):
			our_dead.append(m)
	var their_dead := int(districts[k]["defense"]) if win else randi_range(0, int(int(districts[k]["defense"]) / 2))
	var bz := D.BACK_Z
	var ours: Node3D = main.cadillac if with_boss else _rival_car(Vector3(-62, 0, bz + 1.5), 0.0)
	var theirs := _rival_car(Vector3(58, 0, bz - 1.5), PI)
	# plus de 5 hommes (boss compris) : une deuxième voiture de la famille suit en renfort
	var second: Node3D = null
	if attackers.size() + (1 if with_boss else 0) > 5:
		second = P.sedan(main.level0, Vector3(-72, 0, bz + 1.5), Color(0.03, 0.03, 0.035), 0.0)
	scene = {"type": "battle", "phase": "arrive", "t": 0.0, "k": k, "rival": r, "win": win, "team": attackers, "car_a": ours, "car_b": theirs, "car_a2": second,
		"attackers": attackers, "our_dead": our_dead, "their_dead": their_dead, "a": [], "b": [], "acc": 0.0, "falls": [],
		"boss": with_boss, "boss_g": null,
		"path": [Vector3(9.7, 0, 4.4), Vector3(-15.5, 0, 4.4), Vector3(-15.5, 0, bz + 1.5), Vector3(-37.0, 0, bz + 1.5)],
		"home": [Vector3(-18.5, 0, bz + 1.5), Vector3(-18.5, 0, 4.6), Vector3(9.7, 0, 4.6), Vector3(9.7, 0, -3.4)]}
	main.set_level(0)
	main.cam_pivot.position = Vector3(-30, 0, bz)
	main.show_banner("Tes hommes partent régler son compte à %s dans la ruelle O'Leary…" % E.RIVALS[r]["nom"])


func _battle_process(dt: float) -> void:
	var ca: Node3D = scene["car_a"]
	var cb: Node3D = scene["car_b"]
	var bz := D.BACK_Z
	var ba := ca.position.x
	var bb := cb.position.x
	var c2: Node3D = scene.get("car_a2")
	if c2 != null and not is_instance_valid(c2):
		c2 = null
	var b2x := c2.position.x if c2 != null else 0.0
	match scene["phase"]:
		"arrive":
			var a_ok := false
			if scene["boss"]:
				a_ok = _drive(ca, scene["path"], 13.0, dt)
			else:
				ca.position.x = move_toward(ca.position.x, -37.0, maxf(4.0, (-37.0 - ca.position.x) * 1.2) * dt)
				a_ok = absf(ca.position.x + 37.0) < 0.1
			if (cb.position.x + 25.0) > 0.1 or not a_ok:
				cb.position.x = move_toward(cb.position.x, -25.0, maxf(4.0, (cb.position.x + 25.0) * 1.2) * dt)
			var c2_ok := true
			if c2 != null:
				c2.position.x = move_toward(c2.position.x, -42.5, maxf(4.0, (-42.5 - c2.position.x) * 1.2) * dt)
				c2_ok = absf(c2.position.x + 42.5) < 0.1
			if a_ok and c2_ok and absf(cb.position.x + 25.0) < 0.1:
				main.play_sfx("brake")
				if c2 != null:
					c2.rotation.y = 0.35
				if not scene["boss"]:
					ca.rotation.y = 0.35
				cb.rotation.y = PI + 0.35
				var na := mini(8 if c2 != null else 4, (scene["attackers"] as Array).size())
				var nb := clampi(int(districts[scene["k"]]["defense"]), 2, 4)
				var a: Array = scene["a"]
				var b: Array = scene["b"]
				for i in na:
					# les 4 premiers descendent de la première voiture, les suivants de la voiture de renfort
					var gx := -35.2 if i < 4 else -40.6
					a.append(_gunman(Vector3(gx + randf_range(-0.4, 0.4), 0, bz - 2.4 + (i % 4) * 1.6), PI / 2.0, Color(0.05, 0.05, 0.06), Color(0.02, 0.02, 0.02)))
				if scene["boss"]:
					var bg = _gunman(Vector3(-36.0, 0, bz - 0.8), PI / 2.0, Color(0.12, 0.09, 0.07), Color(0.9, 0.87, 0.8))
					a.append(bg)
					scene["boss_g"] = bg
				var coat := _rival_coat(scene["rival"])
				for j in nb:
					b.append(_gunman(Vector3(-26.8 + randf_range(-0.4, 0.4), 0, bz - 2.4 + j * 1.6), -PI / 2.0, coat, Color(0.06, 0.05, 0.05)))
				scene["all"] = a + b
				# moments où les hommes tombent
				var falls: Array = scene["falls"]
				var nd_a := mini((scene["our_dead"] as Array).size(), a.size())
				var nd_b := mini(int(scene["their_dead"]), b.size())
				if scene["win"]:
					nd_b = b.size()
				else:
					nd_a = maxi(nd_a, mini(1, a.size()))
				for i2 in nd_a:
					falls.append({"t": randf_range(0.8, 3.6), "g": a[i2]})
				for j2 in nd_b:
					falls.append({"t": randf_range(0.8, 3.8), "g": b[j2]})
				main.play_sfx("burst")
				scene["phase"] = "fight"
				scene["t"] = 0.0
		"fight":
			scene["t"] += dt
			scene["acc"] += dt
			var a2: Array = scene["a"]
			var b2: Array = scene["b"]
			for f in (scene["falls"] as Array).duplicate():
				if float(scene["t"]) >= float(f["t"]):
					_fall(f["g"])
					a2.erase(f["g"])
					b2.erase(f["g"])
					(scene["falls"] as Array).erase(f)
			while float(scene["acc"]) >= 0.07:
				scene["acc"] -= 0.07
				if a2.is_empty() or b2.is_empty():
					break
				var shooter = a2[randi() % a2.size()] if randf() < 0.5 else b2[randi() % b2.size()]
				var foes: Array = b2 if a2.has(shooter) else a2
				var tgt = foes[randi() % foes.size()]
				_shoot(_muzzle(shooter), tgt.position + Vector3(randf_range(-0.3, 0.3), randf_range(0.6, 1.4), randf_range(-0.3, 0.3)))
			if fmod(float(scene["t"]), 0.8) < dt:
				main.play_sfx("burst")
			if float(scene["t"]) > 4.2 or a2.is_empty() or b2.is_empty():
				for f2 in scene["falls"]:
					_fall(f2["g"])
				scene["falls"] = []
				_battle_result()
				scene["phase"] = "leave"
				scene["t"] = 0.0
		"leave":
			scene["t"] += dt
			var sp := minf(14.0, 2.0 + float(scene["t"]) * 6.0) * dt
			cb.rotation.y = lerpf(cb.rotation.y, 0.0 if not scene["win"] else PI, minf(1.0, dt * 3.0))
			if scene["win"]:
				cb.position.x += sp
			var home_done := true
			if scene["boss"]:
				home_done = float(scene["t"]) > 2.0 and _drive(ca, scene["home"], 11.0, dt)
			else:
				ca.rotation.y = lerpf(ca.rotation.y, PI if not scene["win"] else 0.0, minf(1.0, dt * 3.0))
				if not scene["win"]:
					ca.position.x -= sp
			if c2 != null:
				c2.rotation.y = lerpf(c2.rotation.y, PI if not scene["win"] else 0.0, minf(1.0, dt * 3.0))
				if not scene["win"] or float(scene["t"]) > 4.0:
					c2.position.x -= sp
			if float(scene["t"]) > 4.0 and scene.get("all", []).size() > 0:
				for g in scene.get("all", []):
					_free_node(g)
				scene["all"] = []
			if float(scene["t"]) > 4.0 and home_done:
				if scene["boss"]:
					_park_cadillac()
				else:
					ca.queue_free()
				cb.queue_free()
				if c2 != null:
					c2.queue_free()
				scene = {}
				return
	P.spin_wheels(ca, absf(ca.position.x - ba))
	P.spin_wheels(cb, absf(cb.position.x - bb))
	if c2 != null:
		P.spin_wheels(c2, absf(c2.position.x - b2x))


func _battle_result() -> void:
	var k: String = scene["k"]
	var r: String = scene["rival"]
	var nm: String = E.DISTRICTS[k]["nom"]
	var rn: String = E.RIVALS[r]["nom"]
	var dead_txt := ""
	for m in scene["our_dead"]:
		dead_txt += " " + _casualty(m, "dans la ruelle O'Leary")
	rivals[r]["men"] = maxf(0.0, float(rivals[r]["men"]) - float(scene["their_dead"]))
	if scene["boss"]:
		var wtxt := _boss_after_fight(scene["win"])
		dead_txt += wtxt
		if wtxt != "":
			_fall(scene["boss_g"])
	if scene["win"]:
		districts[k]["owner"] = "joueur"
		districts[k]["defense"] = 0
		add_xp("quartier")
		main.play_sfx("cash")
		main.show_banner("VICTOIRE ! %s est à toi, arraché à %s.%s" % [nm, rn, dead_txt])
		_log("%s conquis sur %s." % [nm, rn])
	else:
		districts[k]["defense"] = maxi(0, int(districts[k]["defense"]) - int(scene["their_dead"]))
		add_xp("attaque_subie")
		main.show_banner("Défaite à %s : tes hommes battent en retraite.%s" % [nm, dead_txt])
		_log("Attaque ratée à %s." % nm)
	main.heat = minf(100.0, float(main.heat) + 10.0)
	for m2 in men:
		if m2["poste"] == "libre":
			m2["loyaute"] = clampf(float(m2["loyaute"]) + (8.0 if scene["win"] else -6.0), 0.0, 100.0)
	gun_law_check(scene.get("team", []), k)
	man_xp(scene.get("team", []), 6 if scene["win"] else 2)
	update_guards()


func _process(delta: float) -> void:
	if main == null or main.booting:
		return
	var dt: float = delta * float(main.speed_mult)
	if dt <= 0.0:
		return
	for f in fx.duplicate():
		f["ttl"] = float(f["ttl"]) - delta
		if float(f["ttl"]) <= 0.0:
			_free_node(f["node"])
			fx.erase(f)
	for ms in missions.duplicate():
		if float(main.game_min) >= float(ms["end"]):
			_resolve_mission(ms)
	if not missions.is_empty() or not pol.runs.is_empty():
		_miss_t -= delta
		if _miss_t <= 0.0:
			_miss_t = 0.5
			_show_missions()
	if _visible() and tab == "a_contre" and not pol.runs.is_empty():
		_map_t -= delta
		if _map_t <= 0.0:
			_map_t = 1.0
			refresh()
	if not offer.is_empty():
		_offer_t -= delta
		if float(main.game_min) > float(offer["until"]):
			offer = {}
			_show_offer()
			main.show_banner("Le camion rival est passé sans encombre.")
		elif _offer_t <= 0.0:
			_offer_t = 1.0
			_show_offer()
	if scene.is_empty():
		return
	match scene["type"]:
		"heist":
			_heist_process(dt)
		"driveby":
			_driveby_process(dt)
		"ambush":
			_ambush_process(dt)
		"battle":
			_battle_process(dt)


# ================================================================== BRAQUAGE DES CAMIONS RIVAUX

func _offer_truck() -> void:
	var alive := []
	for ra in _alive_rivals():
		if not pol.at_peace(ra):
			alive.append(ra)
	if alive.is_empty():
		return
	var r: String = alive[randi() % alive.size()]
	var era: float = main.era_price_mult()
	var kinds := ["whisky", "sucre", "argent", "cigarettes"]
	var kind: String = kinds[randi() % kinds.size()]
	var amount := 0
	var txt: String = ""
	match kind:
		"whisky":
			amount = randi_range(12, 36)
			txt = "%d bouteilles de whisky canadien" % amount
		"sucre":
			amount = randi_range(6, 14)
			txt = "%d sacs de sucre et de maïs" % amount
		"cigarettes":
			amount = randi_range(40, 120)
			txt = "%d cartouches de cigarettes de contrebande" % amount
		_:
			amount = int(randf_range(150.0, 400.0) * era)
			txt = "la recette de la semaine (%s)" % main._usd(amount)
	var guards := clampi(int(float(rivals[r]["men"]) / 4.0), 1, 4)
	offer = {"rival": r, "kind": kind, "amount": amount, "txt": txt, "guards": guards, "until": float(main.game_min) + 150.0}
	_show_offer()
	main.play_sfx("horn", -6.0)


func _stolen_cigs(n: int) -> String:
	# cartouches volées : à l'entrepôt (vendues au détail chez Joe's et au Salon Rouge), sinon revendues tout de suite à un receleur
	var cg = main.coups
	var unit := maxf(float(cg.cig_value), 1.6 * float(main.era_price_mult()))
	if main.warehouse_owned:
		cg.cig_value = (float(cg.cig_value) * int(cg.cig_stock) + unit * n) / float(int(cg.cig_stock) + n)
		cg.cig_stock = int(cg.cig_stock) + n
		return "%d cartouches de cigarettes (à l'entrepôt)" % n
	var g := unit * n * 0.6
	main.money += g
	main.book("contrebande", g)
	dirty_income(g)
	return "%d cartouches revendues à un receleur (%s)" % [n, main._usd(g)]


func _heist_chance(n: int) -> float:
	var team := _heist_team(n)
	var atk := power(team) + (boss_power() if offer_boss else 0.0)
	# un camion est escorté par peu d'hommes, surpris en pleine rue : l'avantage est aux braqueurs
	var def := int(offer.get("guards", 2)) * 3.0 + 2.0
	return clampf(atk / (atk + def) + 0.12 + (car_bonus("attaque") if offer_boss and not boss_unavailable() else 0.0) + 0.08 * spec_count("perceur", men_at("libre")), 0.15, 0.97)


func _heist_team(n: int) -> Array:
	var pool := men_at("libre")
	pool.sort_custom(func(a, b): return int(a["combat"]) > int(b["combat"]))
	return pool.slice(0, mini(n, pool.size()))


func _show_offer() -> void:
	var p: PanelContainer = ui["offer"]
	if offer.is_empty():
		p.visible = false
		return
	p.visible = true
	var r: String = offer["rival"]
	ui["offer_title"].text = "Camion de %s repéré !" % E.RIVALS[r]["nom"]
	var mins := int(float(offer["until"]) - float(main.game_min))
	ui["offer_text"].text = "Un camion chargé de %s remonte State Street, escorté par %d homme(s). Il passe dans %d h %02d.\nEnvoie 2 à 4 hommes libres pour le braquer (%d libre(s))." % [offer["txt"], int(offer["guards"]), int(mins / 60), mins % 60, men_at("libre").size()]
	var box: HBoxContainer = ui["offer_btns"]
	for c in box.get_children():
		c.queue_free()
	var nfree := men_at("libre").size()
	for n in [2, 3, 4]:
		var nn: int = n
		var b = main._btn("%d hommes · %d %%" % [n, int(_heist_chance(n) * 100)], func(): send_heist(nn), 14)
		b.disabled = nfree < n or scene.size() > 0
		box.add_child(b)
	box.add_child(main._btn("Laisser passer", ignore_offer, 14))
	var bcb := CheckBox.new()
	bcb.text = ("Le boss vient (%s)" % car_name()) if not boss_unavailable() else boss_absent_reason()
	bcb.button_pressed = offer_boss and not boss_unavailable()
	bcb.disabled = boss_unavailable() or main.cadillac == null
	bcb.focus_mode = Control.FOCUS_NONE
	bcb.toggled.connect(func(on): _set_offer_boss(on))
	box.add_child(bcb)


func ignore_offer() -> void:
	offer = {}
	_show_offer()


func send_heist(n: int) -> void:
	if offer.is_empty() or scene.size() > 0:
		return
	var team := _heist_team(n)
	if team.size() < 2:
		main.show_banner("Il faut au moins 2 hommes libres.")
		return
	pol.offend(String(offer["rival"]), 15.0)
	var win := randf() < _heist_chance(n)
	var our_dead := []
	var shield := (1.0 - car_bonus("protection")) if offer_boss and not boss_unavailable() else 1.0
	for m in team:
		if dies(m, (0.04 if win else 0.2) * shield):
			our_dead.append(m)
	var r: String = offer["rival"]
	var rc: Color = E.RIVALS[r]["col"]
	var truck := P.truck(main.level0, Vector3(-112.0, 0, 7.0), 0.0, true, rc.darkened(0.5))
	main.car_lights(truck, 5.0)
	var with_boss := offer_boss and not boss_unavailable() and main.cadillac != null
	var car: Node3D = main.cadillac if with_boss else _rival_car(Vector3(-78, 0, 4.6), 0.0)
	scene = {"type": "heist", "phase": "arrive", "t": 0.0, "acc": 0.0, "offer": offer.duplicate(), "win": win, "team": team, "our_dead": our_dead,
		"truck": truck, "car": car, "a": [], "b": [], "all": [], "falls": [], "boss": with_boss, "boss_g": null,
		"path": [Vector3(9.7, 0, 4.6), Vector3(19.5, 0, 4.6)], "home": [Vector3(16.0, 0, 4.6), Vector3(9.7, 0, 4.6), Vector3(9.7, 0, -3.4)]}
	offer = {}
	_show_offer()
	main.set_level(0)
	main.cam_pivot.position = Vector3(17, 0, 3)
	main.show_banner(("Le boss démarre sa %s : " % car_name() if with_boss else "") + "tes %d hommes foncent intercepter le camion de %s…" % [team.size(), E.RIVALS[r]["nom"]])


func _heist_process(dt: float) -> void:
	var truck: Node3D = scene["truck"]
	var car: Node3D = scene["car"]
	var bt := truck.position.x
	var bc := car.position.x
	match scene["phase"]:
		"arrive":
			truck.position.x = move_toward(truck.position.x, 14.0, maxf(3.0, (14.0 - truck.position.x) * 0.9) * dt)
			var car_ok := false
			if scene["boss"]:
				car_ok = _drive(car, scene["path"], 12.0, dt)
			else:
				car.position.x = move_toward(car.position.x, 19.5, maxf(4.0, (19.5 - car.position.x) * 1.2) * dt)
				car_ok = absf(car.position.x - 19.5) < 0.1
			if absf(truck.position.x - 14.0) < 0.1 and car_ok:
				main.play_sfx("brake")
				car.rotation.y = 0.6
				var a: Array = scene["a"]
				var b: Array = scene["b"]
				var team: Array = scene["team"]
				for i in mini(4, team.size()):
					a.append(_gunman(Vector3(18.2 + randf_range(-0.3, 0.3), 0, 4.0 + i * 1.0), -PI / 2.0 - 0.3, Color(0.05, 0.05, 0.06), Color(0.02, 0.02, 0.02)))
				if scene["boss"]:
					var bg = _gunman(Vector3(17.2, 0, 3.3), -PI / 2.0 - 0.3, Color(0.12, 0.09, 0.07), Color(0.9, 0.87, 0.8))
					a.append(bg)
					scene["boss_g"] = bg
				var r: String = scene["offer"]["rival"]
				var ng := clampi(int(scene["offer"]["guards"]), 1, 3)
				for j in ng:
					b.append(_gunman(Vector3(12.8 + j * 1.3, 0, 8.6), PI / 2.0 + 0.5, _rival_coat(r), Color(0.06, 0.05, 0.05)))
				scene["all"] = a + b
				var falls: Array = scene["falls"]
				var nd_a := mini((scene["our_dead"] as Array).size(), a.size())
				var nd_b := b.size() if scene["win"] else randi_range(0, 1)
				for i2 in nd_a:
					falls.append({"t": randf_range(0.6, 2.6), "g": a[i2]})
				for j2 in mini(nd_b, b.size()):
					falls.append({"t": randf_range(0.6, 2.8), "g": b[j2]})
				main.play_sfx("burst")
				scene["phase"] = "fight"
				scene["t"] = 0.0
		"fight":
			scene["t"] += dt
			scene["acc"] += dt
			var a2: Array = scene["a"]
			var b2: Array = scene["b"]
			for f in (scene["falls"] as Array).duplicate():
				if float(scene["t"]) >= float(f["t"]):
					_fall(f["g"])
					a2.erase(f["g"])
					b2.erase(f["g"])
					(scene["falls"] as Array).erase(f)
			while float(scene["acc"]) >= 0.08:
				scene["acc"] -= 0.08
				if a2.is_empty() or b2.is_empty():
					break
				var shooter = a2[randi() % a2.size()] if randf() < 0.6 else b2[randi() % b2.size()]
				var foes: Array = b2 if a2.has(shooter) else a2
				var tgt = foes[randi() % foes.size()]
				_shoot(_muzzle(shooter), tgt.position + Vector3(randf_range(-0.3, 0.3), randf_range(0.6, 1.4), randf_range(-0.3, 0.3)))
			if fmod(float(scene["t"]), 0.8) < dt:
				main.play_sfx("burst")
			if float(scene["t"]) > 3.2 or a2.is_empty() or b2.is_empty():
				for f2 in scene["falls"]:
					_fall(f2["g"])
				scene["falls"] = []
				_heist_result()
				scene["phase"] = "leave"
				scene["t"] = 0.0
		"leave":
			scene["t"] += dt
			var sp := minf(14.0, 2.0 + float(scene["t"]) * 6.0) * dt
			var car_done := false
			if scene["boss"]:
				if float(scene["t"]) > 2.0:
					car_done = _drive(car, scene["home"], 10.0, dt)
			else:
				if float(scene["t"]) > 1.0:
					car.rotation.y = lerpf(car.rotation.y, 0.0, minf(1.0, dt * 3.0))
					car.position.x += sp
				car_done = car.position.x > 60.0
			if float(scene["t"]) > (2.5 if scene["win"] else 0.3):
				truck.position.x += sp * 0.9
			if float(scene["t"]) > 3.5:
				for g in scene["all"]:
					_free_node(g)
				scene["all"] = []
			if car_done and truck.position.x > 60.0:
				if scene["boss"]:
					_park_cadillac()
				else:
					car.queue_free()
				truck.queue_free()
				scene = {}
				return
	P.spin_wheels(truck, absf(truck.position.x - bt))
	P.spin_wheels(car, absf(car.position.x - bc))


func _heist_result() -> void:
	var o: Dictionary = scene["offer"]
	var r: String = o["rival"]
	var rn: String = E.RIVALS[r]["nom"]
	var dead_txt := ""
	for m in scene["our_dead"]:
		dead_txt += " " + _casualty(m, "pendant le braquage")
	var truck: Node3D = scene["truck"]
	if scene["boss"]:
		var wtxt := _boss_after_fight(scene["win"])
		dead_txt += wtxt
		if wtxt != "":
			_fall(scene["boss_g"])
	if scene["win"]:
		var amount := int(o["amount"])
		var got := ""
		match String(o["kind"]):
			"whisky":
				if main.warehouse_owned:
					main.wh_bottles["whisky"] = int(main.wh_bottles["whisky"]) + amount
				else:
					main.verres["whisky"] = int(main.verres["whisky"]) + amount * 10
				got = "%d bouteilles de whisky" % amount
			"sucre":
				var loc := "entrepot" if main.warehouse_owned else "cave"
				main.raw[loc]["sucre"] = int(main.raw[loc].get("sucre", 0)) + amount
				main.raw[loc]["mais"] = int(main.raw[loc].get("mais", 0)) + int(amount / 2)
				got = "%d sacs de sucre et %d de maïs (%s)" % [amount, int(amount / 2), "à l'entrepôt" if main.warehouse_owned else "au sous-sol"]
			"cigarettes":
				got = _stolen_cigs(amount)
			_:
				main.money += amount
				main.book("braquages", float(amount))
				dirty_income(float(amount))
				got = main._usd(amount)
		main.storage_dirty = true
		var cargo_node = truck.get_node_or_null("Cargo")
		if cargo_node != null:
			cargo_node.visible = false
		rivals[r]["men"] = maxf(0.0, float(rivals[r]["men"]) - float(int(o["guards"])) * 0.5)
		add_xp("braquage")
		main.stat_add("braquages")
		main.play_sfx("cash")
		main._float_text(truck.position + Vector3(0, 3.0, 0), "+ " + got, Color(0.6, 1, 0.5))
		main.show_banner("Braquage réussi ! Tu ramènes %s, volés à %s.%s" % [got, rn, dead_txt])
		_log("Camion de %s braqué : %s." % [rn, got])
	else:
		add_xp("attaque_subie")
		if randf() < 0.5 and String(o["kind"]) != "argent":
			var part := int(int(o["amount"]) / 3)
			if String(o["kind"]) == "cigarettes":
				_stolen_cigs(part)
			elif String(o["kind"]) == "whisky":
				if main.warehouse_owned:
					main.wh_bottles["whisky"] = int(main.wh_bottles["whisky"]) + part
				else:
					main.verres["whisky"] = int(main.verres["whisky"]) + part * 10
			else:
				var loc2 := "entrepot" if main.warehouse_owned else "cave"
				main.raw[loc2]["sucre"] = int(main.raw[loc2].get("sucre", 0)) + part
			main.storage_dirty = true
			main.show_banner("Le braquage tourne mal, mais tes gars ont eu le temps d'arracher quelques caisses avant que le camion s'échappe (un tiers de la cargaison).%s" % dead_txt)
		else:
			main.show_banner("Le braquage tourne mal : l'escorte de %s riposte et le camion s'échappe.%s" % [rn, dead_txt])
		_log("Braquage raté contre %s." % rn)
		if main.flics != null and randf() < 0.4:
			var free_men: Array = []
			for fm in men:
				if not String(fm["poste"]) in ["prison", "hopital", "mort"]:
					free_men.append(fm)
			if not free_men.is_empty():
				main.flics.my_man_chase(free_men[randi() % free_men.size()], "la route de %s" % rn)
	main.heat = minf(100.0, float(main.heat) + 8.0)
	update_guards()


# ================================================================== MARCHÉ NOIR, ÉQUIPEMENT ET BOSS

func equip_bonus(m: Dictionary) -> int:
	var w := String(m.get("arme", ""))
	return int(E.EQUIP[w]["combat"]) if E.EQUIP.has(w) else 0


func equip_prot(m: Dictionary) -> float:
	var p := String(m.get("protection", ""))
	return float(E.EQUIP[p]["protection"]) if E.EQUIP.has(p) else 0.0


func dies(m: Dictionary, base: float) -> bool:
	return randf() < base * (1.0 - equip_prot(m))


func boss_wounded() -> bool:
	return int(boss.get("blesse", 0)) > int(main.day) or boss_in_prison()


func boss_unavailable() -> bool:
	# blessé, en prison, ou inculpé : en liberté sous caution, il ne peut pas se montrer sur un coup avant son procès
	return boss_wounded() or in_trial() or (main.eur != null and main.eur.on_vacation())


func boss_absent_reason() -> String:
	if boss_in_prison():
		return "Le boss est en prison"
	if boss_wounded():
		return "Le boss est blessé"
	if in_trial():
		return "Le boss attend son procès (jour %d)" % int(trial["jour"])
	if main.eur != null and main.eur.on_vacation():
		return "Le boss est en vacances en Suisse (retour le jour %d)" % int(main.eur.vac_until)
	return ""


func boss_rest_text() -> String:
	if boss_in_prison():
		return "%d j" % prison_days_left()
	# temps de repos restant : jusqu'au matin (6 h) du jour où il est guéri
	var days_left := int(boss.get("blesse", 0)) - int(main.day)
	var h: float = main.hour()
	var hours_to_morning := (30.0 - h) if h >= 6.0 else (6.0 - h)
	var total_h := int(round((days_left - 1) * 24.0 + hours_to_morning))
	if total_h >= 24:
		return "%d j %d h" % [int(total_h / 24), total_h % 24]
	return "%d h" % maxi(total_h, 1)


func boss_power() -> float:
	if boss_wounded():
		return 0.0
	var c := float(E.BOSS_BASE_COMBAT) + level * 0.5 + equip_bonus(boss)
	return c * (1.0 + 0.12 * rank("tireur")) * (1.3 if rank("thompson") > 0 else 1.0) * (1.15 if perk("boxeur") else 1.0)


func _boss_after_fight(win: bool) -> String:
	# le boss ne meurt jamais, mais il peut être blessé et rester alité quelques jours
	var chance := (0.1 if win else 0.35) * (1.0 - equip_prot(boss)) * (1.0 - car_bonus("protection") * 2.0)
	if randf() < chance:
		var days := randi_range(2, 4)
		boss["blesse"] = int(main.day) + days
		_log("Le boss est blessé (%d jours de repos)." % days)
		return " Le boss est blessé et doit garder le lit %d jours." % days
	add_xp("defense", 0.5)
	return ""


func era_ok(d: Dictionary) -> bool:
	return E.era_ok(d, main.cal_date())


func nfa_mult(d: Dictionary) -> float:
	# National Firearms Act (26 juin 1934) : 200 $ de taxe par arme automatique
	return 1.5 if bool(d.get("auto", false)) and main._after(1934, 6, 26) else 1.0


func era_text(d: Dictionary) -> String:
	var a: Array = d.get("annee", [1930, 1, 1])
	return "%s %d" % [D.MONTHS[int(a[1]) - 1], int(a[0])]


func buy_equip(id: String) -> void:
	if not era_ok(E.EQUIP[id]):
		return
	var cost := float(E.EQUIP[id]["prix"]) * float(main.era_price_mult()) * nfa_mult(E.EQUIP[id])
	if main.dirty_cash() < cost:
		main.show_banner("Pas assez d'argent pour ça.")
		return
	main.pay_dirty(cost)
	armory[id] = int(armory.get(id, 0)) + 1
	main.play_sfx("cash", -8.0)
	main.show_banner("Sal le Borgne glisse un paquet sous le comptoir : %s." % E.EQUIP[id]["nom"])
	refresh()


func auto_equip() -> void:
	# chacun reçoit la meilleure arme et la meilleure protection disponibles, les plus forts d'abord
	var order := men.duplicate()
	order.sort_custom(func(a, b): return int(a["combat"]) > int(b["combat"]))
	for slot in ["arme", "protection"]:
		var key := "combat" if slot == "arme" else "protection"
		for m in order:
			var best := String(m.get(slot, ""))
			var best_v := float(E.EQUIP[best][key]) if E.EQUIP.has(best) else 0.0
			for id in E.EQUIP:
				if E.EQUIP[id]["slot"] == slot and int(armory.get(id, 0)) > 0 and float(E.EQUIP[id][key]) > best_v:
					best = id
					best_v = float(E.EQUIP[id][key])
			var cur := String(m.get(slot, ""))
			if best != cur:
				if cur != "":
					armory[cur] = int(armory.get(cur, 0)) + 1
				armory[best] = int(armory.get(best, 0)) - 1
				m[slot] = best
	main.show_banner("Tes hommes se servent dans l'armurerie.")
	refresh()


func _equip_menu(man_id: int, slot: String, current: String) -> OptionButton:
	# menu déroulant : « aucune » + ce qui est en stock dans l'armurerie (avec la quantité) + l'objet porté
	var ob := OptionButton.new()
	ob.focus_mode = Control.FOCUS_NONE
	ob.custom_minimum_size = Vector2(250, 0)
	ob.add_theme_font_size_override("font_size", 13)
	ob.add_item("Aucune" if slot == "arme" else "Aucune protection")
	ob.set_item_metadata(0, "")
	var sel_i := 0
	for id in E.EQUIP:
		var ed: Dictionary = E.EQUIP[id]
		if ed["slot"] != slot:
			continue
		var n := int(armory.get(id, 0))
		if n <= 0 and id != current:
			continue
		var eff := ("+%d" % int(ed["combat"])) if slot == "arme" else ("−%d %%" % int(float(ed["protection"]) * 100))
		var txt: String = "%s (%s)" % [ed["nom"], eff]
		if id == current:
			txt += " — porté" + (", %d en stock" % n if n > 0 else "")
		else:
			txt += " — %d en stock" % n
		ob.add_item(txt)
		var idx := ob.item_count - 1
		ob.set_item_metadata(idx, id)
		if id == current:
			sel_i = idx
	ob.select(sel_i)
	ob.disabled = ob.item_count <= 1
	ob.item_selected.connect(func(i): _equip_pick(man_id, slot, String(ob.get_item_metadata(i))))
	return ob


func _equip_pick(man_id: int, slot: String, id: String) -> void:
	var target: Dictionary = boss
	if man_id >= 0:
		target = {}
		for m in men:
			if int(m["id"]) == man_id:
				target = m
		if target.is_empty():
			return
	var cur := String(target.get(slot, ""))
	if cur == id:
		return
	if id != "" and int(armory.get(id, 0)) <= 0:
		return
	if cur != "":
		armory[cur] = int(armory.get(cur, 0)) + 1
	if id != "":
		armory[id] = int(armory.get(id, 0)) - 1
	target[slot] = id
	refresh()


func _tab_market(c: VBoxContainer) -> void:
	c.add_child(main._wrap("Au fond d'un garage de Bridgeport, Sal le Borgne vend tout ce qui ne s'achète pas en magasin. Les armes augmentent la force au combat, les protections réduisent le risque de mourir (ou, pour le boss, d'être blessé). Ce que tu achètes va dans l'armurerie ; équipe ensuite tes hommes dans l'onglet Hommes de main ou avec le bouton ci-dessous.", 13, MUTED))
	for id in E.EQUIP:
		var iid: String = id
		var ed: Dictionary = E.EQUIP[id]
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		r.add_child(GUNS.icon(id) if ed["slot"] == "arme" else _fixed(main._lbl("🦺" if id != "cuir" else "🧥", 20), 92))
		r.add_child(_fixed(main._lbl(ed["nom"], 15, GOLD), 260))
		var eff := ("+%d combat" % int(ed["combat"])) if ed["slot"] == "arme" else ("−%d %% de risque" % int(float(ed["protection"]) * 100))
		r.add_child(_fixed(main._lbl(eff, 14, GREEN), 140))
		r.add_child(_fixed(main._lbl("en stock : %d" % int(armory.get(id, 0)), 14), 110))
		var price := float(ed["prix"]) * float(main.era_price_mult()) * nfa_mult(ed)
		if not era_ok(ed):
			r.add_child(main._lbl("🔒 arrive en %s" % era_text(ed), 13, MUTED))
		else:
			var b = main._btn_s("Acheter · %s" % main._usd(price), func(): buy_equip(iid), 14)
			b.disabled = main.dirty_cash() < price
			r.add_child(b)
		r.add_child(main._lbl(ed["info"], 12, MUTED))
		c.add_child(r)
	c.add_child(main._btn("Équiper automatiquement tous mes hommes", auto_equip, 15))
	c.add_child(HSeparator.new())
	_boss_panel(c)


func _boss_panel(c: VBoxContainer) -> void:
	c.add_child(main._lbl("Le Boss", 20, GOLD))
	var st := "en pleine forme" if not boss_wounded() else "BLESSÉ, au lit jusqu'au jour %d" % int(boss["blesse"])
	c.add_child(main._lbl("Force au combat %d · %s" % [int(boss_power()) if not boss_wounded() else 0, st], 15, RED if boss_wounded() else CREAM))
	c.add_child(main._wrap("Le boss peut accompagner ses hommes pour attaquer un quartier ou braquer un camion : il part avec sa voiture (à choisir au garage, au bout de State Street). Il ne meurt jamais, mais il peut être blessé et rester alité quelques jours.", 12, MUTED))
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	r.add_child(main._lbl("Arme :", 14, MUTED))
	var bw := String(boss.get("arme", ""))
	if E.EQUIP.has(bw):
		r.add_child(GUNS.icon(bw, 64.0, 24.0))
	r.add_child(_equip_menu(-1, "arme", bw))
	r.add_child(main._lbl("Protection :", 14, MUTED))
	r.add_child(_equip_menu(-1, "protection", String(boss.get("protection", ""))))
	c.add_child(r)


func _fixed(n: Control, w: float) -> Control:
	n.custom_minimum_size.x = w
	return n


func _set_offer_boss(on: bool) -> void:
	offer_boss = on
	_show_offer()


func _drive(car: Node3D, pts: Array, spd: float, dt: float) -> bool:
	# la voiture suit une liste de points ; renvoie vrai une fois arrivée au dernier
	if pts.is_empty():
		return true
	var tgt: Vector3 = pts[0]
	var d := tgt - car.position
	d.y = 0.0
	var dist := d.length()
	var step := spd * dt
	if dist <= step:
		car.position = Vector3(tgt.x, car.position.y, tgt.z)
		pts.remove_at(0)
		P.spin_wheels(car, dist)
		return pts.is_empty()
	var dir := d / dist
	car.position += dir * step
	car.rotation.y = lerp_angle(car.rotation.y, atan2(-dir.z, dir.x), minf(1.0, dt * 6.0))
	P.spin_wheels(car, step)
	return false


func _park_cadillac() -> void:
	if main.cadillac != null:
		main.cadillac.position = Vector3(9.7, 0, -3.4)      # main.BOSS_PARK
		main.cadillac.rotation.y = PI / 2.0


# ================================================================== GARAGE : LES VOITURES DU BOSS

func car_bonus(key: String) -> float:
	var b := float(E.VEHICLES[boss_car].get(key, 0))
	for md in car_mods.get(boss_car, []):
		b += float(E.CAR_MODS[md].get(key, 0))
	return b / 100.0


func car_has(md: String) -> bool:
	return Array(car_mods.get(boss_car, [])).has(md)


func buy_car_mod(car: String, md: String) -> void:
	var cost := float(E.CAR_MODS[md]["prix"]) * float(main.era_price_mult())
	var lst: Array = car_mods.get(car, [])
	var shady := md == "plaques" or md == "double_fond"      # fausses plaques et double fond : chez un carrossier qui ne pose pas de questions
	if not owned_cars.has(car) or lst.has(md) or (main.dirty_cash() if shady else main.money) < cost:
		return
	if shady:
		main.pay_dirty(cost)
	else:
		main.money -= cost
	main.book("achats", -cost)
	lst.append(md)
	car_mods[car] = lst
	main.play_sfx("cash", -6.0)
	main.show_banner("Malone a fini : %s sur %s." % [String(E.CAR_MODS[md]["nom"]).to_lower(), E.VEHICLES[car]["nom"]])
	if car == boss_car:
		main.build_boss_car()
	refresh()


func car_name() -> String:
	return String(E.VEHICLES[boss_car]["nom"])


func buy_car(id: String) -> void:
	if not era_ok(E.VEHICLES[id]):
		return
	var cost := float(E.VEHICLES[id]["prix"]) * float(main.era_price_mult())
	if owned_cars.has(id) or main.money < cost:
		return
	main.money -= cost
	owned_cars.append(id)
	main.xp_gain("investissement")
	main.play_sfx("horn", -4.0)
	main.show_banner("Malone te tend les clés : %s est à toi." % E.VEHICLES[id]["nom"])
	use_car(id)


func use_car(id: String) -> void:
	if not owned_cars.has(id):
		return
	if scene.get("boss", false):
		main.show_banner("Le boss est en mission avec sa voiture : attends son retour.")
		return
	boss_car = id
	main.build_boss_car()
	refresh()


func _tab_garage(c: VBoxContainer) -> void:
	c.add_child(main._lbl("Garage Malone — automobiles neuves et d'occasion", 20, GOLD))
	c.add_child(main._wrap("Au bout de State Street, le vieux Malone vend des voitures « sans poser de questions ». La voiture choisie est garée devant Joe's et part avec le boss quand il accompagne ses hommes : l'attaque augmente les chances de réussite, la protection réduit les blessures du boss et les pertes.", 13, MUTED))
	c.add_child(main._lbl("En service : %s (+%d %% d'attaque, +%d %% de protection)" % [car_name(), int(car_bonus("attaque") * 100), int(car_bonus("protection") * 100)], 15, GREEN))
	if garage_view == "" or not E.VEHICLES.has(garage_view):
		garage_view = boss_car
	_car_preview(c, garage_view)
	for id in E.VEHICLES:
		var vid: String = id
		var vd: Dictionary = E.VEHICLES[id]
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		var vb = main._btn("👁", func(): _view_car(vid), 13)
		vb.tooltip_text = "Voir la voiture"
		vb.toggle_mode = true
		vb.button_pressed = id == garage_view
		r.add_child(vb)
		r.add_child(_fixed(main._lbl(vd["nom"], 15, GOLD if id == boss_car else CREAM), 260))
		r.add_child(_fixed(main._lbl("attaque +%d %% · protection +%d %%" % [int(vd["attaque"]), int(vd["protection"])], 13, GREEN), 240))
		if id == boss_car:
			r.add_child(main._lbl("✓ garée devant Joe's", 13, GREEN))
		elif owned_cars.has(id):
			r.add_child(main._btn("Prendre cette voiture", func(): use_car(vid), 13))
		elif not era_ok(vd):
			r.add_child(_fixed(main._lbl("🔒 sortie en %s" % era_text(vd), 13, MUTED), 150))
		else:
			var cost := float(vd["prix"]) * float(main.era_price_mult())
			var b = main._btn("Acheter · %s" % main._usd(cost), func(): buy_car(vid), 13)
			b.disabled = main.money < cost
			r.add_child(b)
		r.add_child(main._lbl(vd["info"], 12, MUTED))
		c.add_child(r)


func _view_car(id: String) -> void:
	garage_view = id
	refresh()


func _car_preview(c: VBoxContainer, id: String) -> void:
	# aperçu 3D tournant de la voiture choisie
	var vd: Dictionary = E.VEHICLES[id]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	c.add_child(row)
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(520, 220)
	svc.stretch = true
	row.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(520, 220)
	vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.13, 0.1, 0.08)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.5, 0.45)
	e.ambient_light_energy = 0.7
	env.environment = e
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, 35, 0)
	key.light_energy = 1.3
	key.light_color = Color(1.0, 0.92, 0.8)
	vp.add_child(key)
	var floor_root := Node3D.new()
	vp.add_child(floor_root)
	P.cyl(floor_root, 4.2, 0.05, Vector3(0, -0.03, 0), P.mat(Color(0.32, 0.29, 0.26), 0.95))
	var pivot := Node3D.new()
	vp.add_child(pivot)
	main.make_car(id, pivot, Vector3.ZERO, 0.0)
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(6.2, 2.6, 6.2)
	vp.add_child(cam)
	cam.look_at(Vector3(0, 0.75, 0), Vector3.UP)
	var tw := pivot.create_tween().set_loops()
	tw.tween_property(pivot, "rotation:y", TAU, 9.0).from(0.0)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 6)
	row.add_child(info)
	info.add_child(main._lbl(String(vd["nom"]), 19, GOLD))
	info.add_child(main._lbl("Attaque +%d %% · protection +%d %%" % [int(vd["attaque"]), int(vd["protection"])], 14, GREEN))
	if vd.has("annee"):
		info.add_child(main._lbl("Sortie : %s" % era_text(vd), 13, MUTED))
	info.add_child(main._wrap(String(vd["info"]), 13, CREAM, 520))
	if owned_cars.has(id):
		info.add_child(main._lbl("Préparation chez Malone", 15, GOLD))
		var have: Array = car_mods.get(id, [])
		for md in E.CAR_MODS:
			var mid: String = md
			var cd: Dictionary = E.CAR_MODS[md]
			var mr := HBoxContainer.new()
			mr.add_theme_constant_override("separation", 8)
			if have.has(md):
				mr.add_child(main._lbl("✓ " + String(cd["nom"]), 13, GREEN))
			else:
				var cost := float(cd["prix"]) * float(main.era_price_mult())
				var shady_m := mid == "plaques" or mid == "double_fond"
				var b = main.pay_tag(main._btn("%s · %s" % [cd["nom"], main._usd(cost)], func(): buy_car_mod(id, mid), 12), "sale" if shady_m else "propre")
				b.disabled = (main.dirty_cash() if shady_m else main.money) < cost
				b.tooltip_text = String(cd["info"])
				mr.add_child(b)
			info.add_child(mr)


# ================================================================== FENÊTRE « LA FAMILLE »

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	var w = main._panel(layer)
	w.anchor_left = 0.5
	w.anchor_right = 0.5
	w.anchor_top = 0.5
	w.anchor_bottom = 0.5
	w.offset_left = -600
	w.offset_right = 600
	w.offset_top = -360
	w.offset_bottom = 340
	w.visible = false
	ui["win"] = w
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	w.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(main._lbl("La Famille", 24, GOLD))
	ui["sub"] = main._lbl("", 14, MUTED)
	h.add_child(ui["sub"])
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	h.add_child(main._btn("✕", close, 15))
	v.add_child(h)
	# 5 catégories (onglets principaux) et leurs sous-onglets
	var h1 := HBoxContainer.new()
	h1.add_theme_constant_override("separation", 2)
	v.add_child(h1)
	ui["fam_main"] = h1
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 6)
	v.add_child(h2)
	ui["fam_sub"] = h2
	v.add_child(HSeparator.new())
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO     # un onglet trop large défile au lieu d'élargir la fenêtre
	v.add_child(sc)
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override("separation", 8)
	sc.add_child(c)
	ui["content"] = c
	ui["msg"] = main._wrap("", 14, GOLD, 1160)
	v.add_child(ui["msg"])
	# notification à gauche de l'écran : camion rival à braquer
	var left := VBoxContainer.new()
	left.position = Vector2(12, 118)
	left.add_theme_constant_override("separation", 8)
	layer.add_child(left)
	# « Missions en cours » : panneau discret et étroit (il ne doit pas gêner la fenêtre de la Famille en 1920 × 1080)
	var mp = main._panel(left)
	mp.add_theme_stylebox_override("panel", main._sbox(Color(0.05, 0.04, 0.03, 0.5), Color(0.79, 0.64, 0.29, 0.35), 1, 6, 10, 6))
	mp.custom_minimum_size = Vector2(320, 0)
	mp.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN     # garde sa largeur, même quand l'alerte du camion (plus large) est affichée
	mp.visible = false
	mp.mouse_filter = Control.MOUSE_FILTER_PASS
	ui["missions"] = mp
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 2)
	mp.add_child(mv)
	mv.add_child(main._lbl("Missions en cours", 14, Color(0.91, 0.78, 0.45, 0.9)))
	ui["missions_text"] = main._wrap("", 12, Color(0.93, 0.89, 0.8, 0.92), 300)
	ui["missions_text"].add_theme_constant_override("line_spacing", -1)
	ui["missions_text"].visible = false
	mv.add_child(ui["missions_text"])
	# une ligne par mission : texte, mini barre de progression, en rouge ce qui se termine aujourd'hui
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 3)
	mv.add_child(rows)
	ui["missions_rows"] = rows
	main._collapsible(mv, 1)
	var op = main._panel(left)
	op.custom_minimum_size = Vector2(400, 0)
	op.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	op.visible = false
	ui["offer"] = op
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 6)
	op.add_child(ov)
	ui["offer_title"] = main._lbl("", 17, RED)
	ov.add_child(ui["offer_title"])
	ui["offer_text"] = main._wrap("", 13, CREAM, 380)
	ov.add_child(ui["offer_text"])
	var ob := HBoxContainer.new()
	ob.add_theme_constant_override("separation", 4)
	ov.add_child(ob)
	ui["offer_btns"] = ob


func _visible() -> bool:
	return ui.has("win") and ui["win"].visible


# un seul grand menu, rangé par domaines (ce que le joueur veut faire) ; les onglets « o_… » viennent de l'ancien Bureau
const FAM_CATS := [
	["bord", "★ Bord", [["bord", "Tableau de bord"]]],
	["joes", "Joe's", [["j_stock", "Achats & stocks"], ["o_production", "Production"], ["j_equipe", "Personnel & cabaret"], ["j_salle", "Salle & publicité"], ["o_batiments", "Bâtiments"], ["o_bars", "Bars & speakeasys"]]],
	["famille", "La famille", [["carte", "Carte (M)"], ["f_hommes", "Hommes & armurerie"], ["f_orga", "Organigramme & lieutenants"], ["f_parrain", "Le Parrain (K)"], ["f_comm", "Famille & Commission"], ["manoir", "Villa Bellavista"], ["delegation", "Délégation"], ["succes", "Succès"]]],
	["affaires_cat", "Les affaires", [["coups", "Coups"], ["a_contre", "Contrebande & trafics"], ["annees40", "Marché noir de guerre"], ["armes", "Armes"], ["a_voit", "Voitures"]]],
	["legal", "L'empire légal", [["o_commerces", "Commerces & usines"], ["transport", "Transports"], ["l_quartier", "Quartier & fêtes"], ["bourse", "Bourse & immobilier"], ["strip", "Las Vegas"], ["o_marque", "Marque"], ["l_blanchi", "Blanchiment & façades"], ["o_finances", "Comptes"]]],
	["outremer", "Outre-mer", [["m_transat", "Commerce transatlantique"], ["m_suisse", "Suisse"], ["allemagne", "Allemagne"], ["m_italie", "Italie & Sicile"]]],
	["loi", "La loi", [["menaces", "Fédéraux & fisc"], ["reseau", "Corruption & élections"], ["diplomatie", "Diplomatie"], ["presse", "Le journal"]]],
	["suivi", "Suivi", [["s_courbes", "Courbes"], ["s_chronique", "Chronique de la famille"], ["s_stats", "Statistiques"]]],
]
# onglets regroupés : chaque partie garde son contenu d'origine, sous un intertitre
const PARTS := {
	"j_stock": [["o_catalogue", "Catalogue du fournisseur"], ["o_stocks", "Stocks"]],
	"j_equipe": [["o_personnel", "Personnel"], ["o_cabaret", "Cabaret"]],
	"j_salle": [["o_decor", "Décoration"], ["o_pub", "Publicité"]],
	"f_hommes": [["hommes", "Hommes de main"], ["marche", "Armurerie (marché noir)"], ["detective", "Détective privé"]],
	"f_orga": [["organigramme", "Organigramme"], ["lieutenants", "Lieutenants"]],
	"f_parrain": [["boss", "Profil & compétences"], ["parrain", "Compte du Parrain & collection"], ["chroniques", "Fêtes, prison & audiences"]],
	"f_comm": [["dynastie", "Famille & Commission"], ["presidence", "Présidence (en test)"]],
	"a_contre": [["contrebande", "Contrebande"], ["trafics", "Trafics"], ["lac", "Casino flottant"], ["midway", "Aéroport Midway"], ["fausse", "Fausse monnaie"]],
	"a_voit": [["garage", "Garage de la famille"], ["recel_garage", "Garage de recel & concession"]],
	"l_quartier": [["o_quartier", "Quartier & charité"], ["fetes", "Fêtes du quartier"]],
	"l_blanchi": [["finances", "Argent sale & fédéraux"], ["affaires", "Affaires (après 1933)"], ["trattoria", "Trattoria Mamma Rosa (QG)"]],
	"m_transat": [["europe", "Colis & EU Export"], ["negoce", "Négoce : clients, cargo, montres & luxe"]],
	"m_suisse": [["suisse", "Compte, or, Clipper & villa"], ["zurich", "Fortune & placements"]],
	"m_italie": [["italie", "Italie & Méditerranée"], ["pegre_eu", "Sicile, dockers & Marshall"]],
}
const ALIAS_EXTRA := {"berlin": "allemagne", "apres": "m_italie"}


## l'ancien nom d'un onglet (ou d'un onglet du Bureau, préfixé « o_ ») -> l'onglet du nouveau menu qui le contient
func resolve(t: String) -> String:
	if ALIAS_EXTRA.has(t):
		return ALIAS_EXTRA[t]
	for c in FAM_CATS:
		for st in c[2]:
			if st[0] == t:
				return t
	for k in PARTS:
		for pt in PARTS[k]:
			if pt[0] == t:
				return k
	return t


## pastilles : nombre de choses qui attendent le joueur, par onglet
func badges() -> Dictionary:
	var b := {}
	if main.coups != null and not main.coups.stolen.is_empty():
		b["coups"] = main.coups.stolen.size()
	if main.rg != null and not main.rg.ready_cars.is_empty():
		b["a_voit"] = main.rg.ready_cars.size()
	if main.neg != null and not main.neg.offers.is_empty():
		b["m_transat"] = main.neg.offers.size()
	if points > 0:
		b["f_parrain"] = points
	if main.chr != null and main.dyn != null and main.dyn.married() and not main.chr.feast_targets().is_empty():
		b["f_comm"] = main.chr.feast_targets().size()
	return b


var fam_last := {}


# ------------------------------------------------------------------ menu simplifié
# Par défaut, le menu cache ce que la chronologie n'a pas encore ouvert et ce qui n'est plus faisable
# (et que le joueur ne possède pas). L'option « Tout afficher » remet tout. La frise du tableau de bord
# annonce ce qui arrive.

func show_all() -> bool:
	return bool(main.options.get("menu_tout", false))


func toggle_show_all() -> void:
	main.options["menu_tout"] = not show_all()
	main._save_options()
	refresh()


func _ydec() -> float:
	var d: Array = main.cal_date()
	return float(d[0]) + (float(d[1]) - 1.0) / 12.0


## faux : l'onglet (ou la partie d'onglet) est caché du menu simplifié
func menu_on(id: String) -> bool:
	if show_all() or id == tab:
		return true
	var y := _ydec()
	match id:
		"annees40":
			return main.f40 == null or main.f40.any_on()
		"strip":
			return y >= 1946.0 or (main.strip != null and (int(main.strip.stage) > 0 or bool(main.strip.building)))
		"armes":
			return y >= 1945.6 and y < 1959.0
		"midway":
			return main.spx == null or main.spx.air_open() or bool(main.spx.hangar)
		"presidence":
			return main.pres != null and main.pres.active()
		"affaires":
			return main.repealed() or not pol.biz.is_empty()
		"m_transat", "europe":
			return y >= 1943.75 or (main.eur != null and bool(main.eur.exp_wh))
		"negoce":
			return y >= 1945.5
		"zurich":
			return main.eur != null and bool(main.eur.account)
		"allemagne":
			return y >= 1945.5
		"m_italie":
			return y >= 1946.0
	return true


## les parties visibles d'un onglet regroupé
func _parts(t: String) -> Array:
	var out: Array = []
	for pt in PARTS.get(t, []):
		if menu_on(String(pt[0])):
			out.append(pt)
	return out


## un onglet est visible s'il l'est lui-même et s'il lui reste au moins une partie visible
func _sub_on(t: String) -> bool:
	if not menu_on(t):
		return false
	return not PARTS.has(t) or not _parts(t).is_empty() or t == tab


func _hidden_count() -> int:
	if show_all():
		return 0
	var n := 0
	for c in FAM_CATS:
		for st in c[2]:
			if not _sub_on(String(st[0])):
				n += 1
	return n


func _fam_cat(t: String) -> Array:
	for c in FAM_CATS:
		for st in c[2]:
			if st[0] == t:
				return c
	return FAM_CATS[0]


func _fam_main(cid: String) -> void:
	for c in FAM_CATS:
		if c[0] == cid:
			var t := String(fam_last.get(cid, ""))
			if t == "" or not _sub_on(t):
				t = String(c[2][0][0])
				for st in c[2]:
					if _sub_on(String(st[0])):
						t = String(st[0])
						break
			open(t)


func _fam_tabs() -> void:
	var cat := _fam_cat(tab)
	fam_last[cat[0]] = tab
	var mrow: HBoxContainer = ui["fam_main"]
	for ch in mrow.get_children():
		ch.queue_free()
	var bd := badges()
	var mains := []
	for c in FAM_CATS:
		var n := 0
		var vis := 0
		for st in c[2]:
			n += int(bd.get(st[0], 0))
			if _sub_on(String(st[0])):
				vis += 1
		if vis == 0 and c[0] != cat[0]:
			continue                                   # catégorie entièrement verrouillée ou terminée
		mains.append([c[0], String(c[1]) + (" ●%d" % n if n > 0 else "")])
	main._tab_strip(mrow, mains, String(cat[0]), _fam_main, "MainTab", 17)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow.add_child(spacer)
	var hid := _hidden_count()
	var tb: Button = main._btn("👁 Tout afficher" if not show_all() else "👁 Menu simplifié", toggle_show_all, 12)
	tb.tooltip_text = ("%d onglet(s) masqué(s) : pas encore ouverts par la chronologie, ou terminés. La frise du tableau de bord annonce ce qui arrive." % hid) if not show_all() else "Revenir au menu simplifié : seulement ce qui est ouvert à cette époque."
	mrow.add_child(tb)
	var srow: HBoxContainer = ui["fam_sub"]
	for ch2 in srow.get_children():
		ch2.queue_free()
	var subs := []
	for st2 in cat[2]:
		if not _sub_on(String(st2[0])):
			continue
		var n2 := int(bd.get(st2[0], 0))
		subs.append([st2[0], String(st2[1]) + (" ●%d" % n2 if n2 > 0 else "")])
	srow.visible = subs.size() > 1
	main._tab_strip(srow, subs, tab, open, "SubTab", 14)


func open(t: String) -> void:
	tab = resolve(t)
	ui["win"].visible = true
	main.close_office()
	refresh()
	_show_missions()


func close() -> void:
	if ui.has("win"):
		ui["win"].visible = false
		_show_missions()


func toggle(t: String) -> void:
	if _visible() and tab == resolve(t):
		close()
	else:
		open(t)


func refresh() -> void:
	sync_guard_guns()
	if not _visible():
		return
	_fam_tabs()
	# la fenêtre reprend sa taille normale (un onglet large ne doit pas la laisser déborder de l'écran)
	var w: Control = ui["win"]
	w.offset_left = -600
	w.offset_right = 600
	w.offset_top = -360
	w.offset_bottom = 340
	w.grow_horizontal = Control.GROW_DIRECTION_BOTH
	w.grow_vertical = Control.GROW_DIRECTION_BOTH
	ui["sub"].text = "  ·  Boss niveau %d  ·  %d point(s) à dépenser  ·  %d hommes  ·  %d quartiers" % [level, points, men.size(), owned(false).size()]
	var c: VBoxContainer = ui["content"]
	for ch in c.get_children():
		ch.queue_free()
	if PARTS.has(tab):
		var first := true
		var pts := _parts(tab)
		if pts.is_empty():
			pts = PARTS[tab]
		for pt in pts:
			if not first:
				c.add_child(HSeparator.new())
			first = false
			var hd: Label = main._lbl("◆ " + String(pt[1]), 22, GOLD)
			c.add_child(hd)
			_render_one(String(pt[0]), c)
	else:
		_render_one(tab, c)
	main._decorate(c)


## le contenu d'un onglet d'origine (famille, ou bureau si le nom commence par « o_ »)
func uses_office() -> bool:
	if tab.begins_with("o_"):
		return true
	for pt in PARTS.get(tab, []):
		if String(pt[0]).begins_with("o_"):
			return true
	return false


func _render_one(t: String, c: VBoxContainer) -> void:
	if t.begins_with("o_"):
		main.render_office(t.substr(2), c)
		return
	match t:
		"bord":
			_tab_dashboard(c)
		"delegation":
			main.dlg.tab(c)
		"manoir":
			main.mnr.tab(c)
		"carte":
			_tab_map(c)
		"hommes":
			_tab_men(c)
		"boss":
			_tab_boss(c)
		"marche":
			_tab_market(c)
		"s_courbes":
			main.suivi.tab_curves(c)
		"s_chronique":
			main.suivi.tab_chronicle(c)
		"s_stats":
			main.suivi.tab_stats(c)
		"reseau":
			pol.tab_network(c)
			if main.bribes != null:
				main.bribes.tab_gifts(c)
		"contrebande":
			pol.tab_smuggle(c)
		"lieutenants":
			pol.tab_lieutenants(c)
			main.org.tab_poach(c)
		"organigramme":
			main.org.tab(c)
		"succes":
			main.succ.tab(c)
		"presidence":
			main.pres.tab(c)
		"strip":
			main.strip.tab(c)
		"bourse":
			main.bourse.tab(c)
		"menaces":
			main.menace.tab(c)
		"europe":
			main.eur.tab_europe(c)
		"suisse":
			main.eur.tab_suisse(c)
		"apres", "italie":
			main.apg.tab(c)
		"zurich":
			main.zur.tab(c)
		"chroniques":
			main.chr.tab(c)
		"fetes":
			main.fet.tab_fetes(c)
		"trattoria":
			main.fet.tab_trattoria(c)
		"recel_garage":
			main.rg.tab(c)
		"negoce":
			main.neg.tab_negoce(c)
		"pegre_eu":
			main.neg.tab_pegre(c)
		"armes":
			main.armes.tab(c)
		"berlin", "allemagne":
			main.berlin.tab(c)
		"diplomatie":
			pol.tab_diplomacy(c)
		"presse":
			main.jrn.tab_press(c)
		"affaires":
			pol.tab_business(c)
		"parrain":
			_tab_parrain(c)
		"detective":
			main.det.tab(c)
		"trafics":
			main.traf.tab(c)
		"lac":
			main.spx.tab_boat(c)
		"midway":
			main.spx.tab_air(c)
		"fausse":
			main.spx.tab_fake(c)
		"annees40":
			main.f40.tab(c)
		"transport":
			main.trans.tab(c)
		"coups":
			main.coups.tab(c)
		"dynastie":
			main.dyn.tab(c)
		"garage":
			_tab_garage(c)
		"finances":
			_tab_finances(c)


func _select(k: String) -> void:
	sel = k
	refresh()


# ------------------------------------------------------------------ onglet carte

func _set_city(c: String) -> void:
	city = c
	sel = String(E.CITIES[c]["home"])
	refresh()


func _tab_map(c: VBoxContainer) -> void:
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	c.add_child(tabs)
	for cid in E.CITIES:
		var ci: String = cid
		var lbl: String = E.CITIES[cid]["nom"]
		if not city_open(cid):
			lbl = "🔒 " + lbl
		var tb = main._btn(lbl, func(): _set_city(ci), 15)
		tb.toggle_mode = true
		tb.button_pressed = city == cid
		tabs.add_child(tb)
	if not main.speak_sites.is_empty():
		var vb = main._btn("🍸 Voir mes bars ▸", func(): _cycle_bars(), 15)
		tabs.add_child(vb)
	if not E.DISTRICTS.has(sel) or city_of(sel) != city:
		sel = String(E.CITIES[city]["home"])
	if main.org != null and city_open(city):
		var cr := HBoxContainer.new()
		cr.add_theme_constant_override("separation", 10)
		var cm: Dictionary = main.org.capo_of(city)
		if cm.is_empty():
			cr.add_child(main._lbl("Caporegime de %s : personne" % E.CITIES[city]["nom"], 14, MUTED))
		else:
			var crew_n: int = (main.org.crews.get(city, []) as Array).size()
			cr.add_child(main._lbl("Caporegime de %s : %s" % [E.CITIES[city]["nom"], cm["nom"]], 15, Color(0.95, 0.6, 0.35)))
			cr.add_child(main._lbl("loyauté %d · son équipe %d / %d · budget %s/j · caisse %s" % [int(cm["loyaute"]), crew_n, int(main.org.crew_cap(city)), main._usd(float(main.org.budgets.get(city, 0.0)) * float(main.wage_mult())), main._usd(float(main.org.wallets.get(city, 0.0)))], 13, MUTED))
		cr.add_child(main._btn("Organigramme ▸", func(): open("organigramme"), 13))
		c.add_child(cr)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	c.add_child(row)
	var unlocked := city_open(city)
	var map := Control.new()
	map.custom_minimum_size = Vector2(880, 515)
	map.clip_contents = true
	row.add_child(map)
	var cm = CITYMAP.new()
	map.add_child(cm)
	cm.setup(map, self, main, city)
	if not unlocked:
		map.modulate = Color(1, 1, 1, 0.6)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(270, 0)
	side.add_theme_constant_override("separation", 6)
	row.add_child(side)
	if unlocked:
		_district_panel(side)
		_brothel_ui(side)
		_city_casino_ui(side)
	else:
		_city_panel(side)
	c.add_child(HSeparator.new())
	var rv := HBoxContainer.new()
	rv.add_theme_constant_override("separation", 26)
	c.add_child(rv)
	for r in rivals:
		if rival_city(r) != city:
			continue
		var rd: Dictionary = E.RIVALS[r]
		var t2 := "%s — %s (%s)\n" % [rd["nom"], boss_of(r), rd["origine"]]
		if rivals[r]["alive"]:
			t2 += "%d hommes · %d quartier(s)" % [int(rivals[r]["men"]), _rival_districts(r).size()]
			var rg := int(rivals[r].get("rancune", 0))
			if rg > 0:
				t2 += " · rancune %d %%" % rg
		else:
			t2 += "anéanti"
		var rcol: Color = rd["col"]
		rv.add_child(main._lbl(t2, 13, rcol.lightened(0.25)))


# ------------------------------------------------------------------ maisons closes (une par ville entièrement tenue, sous la planque)

func city_full(c: String) -> bool:
	if not city_open(c):
		return false
	for k in E.DISTRICTS:
		if city_of(k) == c and String(districts[k]["owner"]) != "joueur":
			return false
	return true


func brothel_cost() -> float:
	return snappedf(4000.0 * float(main.era_price_mult()), 10.0)


func brothel_gain() -> float:
	return 35.0 * float(main.era_price_mult())


func build_brothel(c: String) -> void:
	if c == "chicago" or brothels.has(c) or not city_full(c) or main.dirty_cash() < brothel_cost():
		return
	main.pay_dirty(brothel_cost())
	main.book("salon", -brothel_cost())
	brothels.append(c)
	if main.c3d != null:
		main.c3d.rebuild(c)
	main.headline("DES DAMES À L'ÉTAGE DU %s ?" % String(E.CITIES[c]["nom"]).to_upper(), "Les voisins de l'hôtel de la famille se plaignent d'un va-et-vient nocturne inhabituel. La brigade des mœurs « surveille la situation ».")
	main.show_banner("Maison close ouverte à %s, à l'étage sous la planque : %d filles, environ %s par jour. La pression policière montera chaque jour." % [E.CITIES[c]["nom"], BROTHEL_GIRLS, main._usd(brothel_gain() * BROTHEL_GIRLS)])
	refresh()


func close_brothel(c: String) -> void:
	if not brothels.has(c):
		return
	brothels.erase(c)
	if main.c3d != null:
		main.c3d.rebuild(c)
	main.show_banner("La maison close de %s ferme ses portes. Les filles prennent le train du soir." % E.CITIES[c]["nom"])
	refresh()


func casino_city_on() -> bool:
	return main._after(int(CASINO_START[0]), int(CASINO_START[1]), int(CASINO_START[2]))


func city_casino_cost() -> float:
	return snappedf(6000.0 * float(main.era_price_mult()), 10.0)


func city_casino_gain() -> float:
	return 260.0 * float(main.era_price_mult())


func build_city_casino(c: String) -> void:
	if c == "chicago" or casinos.has(c) or not casino_city_on() or not city_full(c) or main.dirty_cash() < city_casino_cost():
		return
	main.pay_dirty(city_casino_cost())
	main.book("casino", -city_casino_cost())
	casinos.append(c)
	if main.c3d != null:
		main.c3d.rebuild(c)
	main.headline("ON JOUE GROS À %s" % String(E.CITIES[c]["nom"]).to_upper(), "Roulette, baccara et machines à sous : un étage entier de l'hôtel de la famille s'est transformé en salle de jeu. La police dit n'avoir « rien remarqué ».")
	main.show_banner("Casino clandestin ouvert à %s, dans l'hôtel : environ %s par jour. La pression policière montera chaque jour." % [E.CITIES[c]["nom"], main._usd(city_casino_gain())])
	refresh()


func close_city_casino(c: String) -> void:
	if not casinos.has(c):
		return
	casinos.erase(c)
	if main.c3d != null:
		main.c3d.rebuild(c)
	main.show_banner("Le casino de %s ferme : les tables partent au garde-meuble." % E.CITIES[c]["nom"])
	refresh()


func _casinos_day() -> String:
	if casinos.is_empty():
		return ""
	var g := 0.0
	for c in casinos:
		g += city_casino_gain() * randf_range(0.5, 1.5)
	main.heat = minf(100.0, float(main.heat) + CASINO_HEAT * casinos.size() * main.heat_mult())
	main.money += g
	main.book("casino", g)
	dirty_income(g)
	return "casinos clandestins +%s" % main._usd(g)


func _brothels_day() -> String:
	if brothels.is_empty():
		return ""
	var g := 0.0
	for c in brothels:
		g += BROTHEL_GIRLS * brothel_gain() * randf_range(0.75, 1.25) * main.mod("salon")
	main.heat = minf(100.0, float(main.heat) + BROTHEL_HEAT * brothels.size() * main.heat_mult())
	main.money += g
	main.book("salon", g)
	dirty_income(g)
	return "maisons closes +%s" % main._usd(g)


func _brothel_ui(c: VBoxContainer) -> void:
	if city == "chicago" or not city_open(city):
		return
	c.add_child(HSeparator.new())
	var nm: String = E.CITIES[city]["nom"]
	if brothels.has(city):
		c.add_child(main._wrap("💋 Maison close de %s : %d filles, à l'étage sous la planque" % [nm, BROTHEL_GIRLS], 15, Color(1.0, 0.55, 0.7), 260))
		c.add_child(main._wrap("Environ %s par jour (argent sale). Chaque maison close fait monter la pression policière de %s par jour." % [main._usd(brothel_gain() * BROTHEL_GIRLS), str(BROTHEL_HEAT)], 12, MUTED, 260))
		c.add_child(main._btn("Fermer la maison close", func(): close_brothel(city), 12))
		return
	var full := city_full(city)
	var b = main._btn_s("💋 Ouvrir une maison close\n(%d filles) · %s" % [BROTHEL_GIRLS, main._usd(brothel_cost())], func(): build_brothel(city), 13)
	b.disabled = not full or main.dirty_cash() < brothel_cost()
	c.add_child(b)
	c.add_child(main._wrap(("Une seule par ville. Environ %s par jour, mais +%s de pression policière chaque jour." % [main._usd(brothel_gain() * BROTHEL_GIRLS), str(BROTHEL_HEAT)]) if full else "Il faut tenir tous les quartiers de %s." % nm, 12, MUTED if full else RED, 260))


func _city_casino_ui(c: VBoxContainer) -> void:
	if city == "chicago" or not city_open(city):
		return
	c.add_child(HSeparator.new())
	var nm: String = E.CITIES[city]["nom"]
	if casinos.has(city):
		c.add_child(main._wrap("🎰 Casino clandestin de %s, dans l'hôtel" % nm, 15, GOLD, 260))
		c.add_child(main._wrap("Environ %s par jour (argent sale). +%s de pression policière par jour." % [main._usd(city_casino_gain()), str(CASINO_HEAT)], 12, MUTED, 260))
		c.add_child(main._btn("Fermer le casino", func(): close_city_casino(city), 12))
		return
	if not casino_city_on():
		c.add_child(main._wrap("🎰 Casinos clandestins : à partir de 1940.", 12, MUTED, 260))
		return
	var full := city_full(city)
	var b = main._btn_s("🎰 Ouvrir un casino clandestin\n· %s" % main._usd(city_casino_cost()), func(): build_city_casino(city), 13)
	b.disabled = not full or main.dirty_cash() < city_casino_cost()
	c.add_child(b)
	c.add_child(main._wrap(("Un étage de l'hôtel : roulette, baccara, bandits manchots. Environ %s par jour, mais +%s de pression policière chaque jour." % [main._usd(city_casino_gain()), str(CASINO_HEAT)]) if full else "Il faut tenir tous les quartiers de %s." % nm, 12, MUTED if full else RED, 260))


func _visit_city(c: String) -> void:
	close()
	main.c3d.focus(c)


func _city_panel(side: VBoxContainer) -> void:
	var cd: Dictionary = E.CITIES[city]
	side.add_child(main._lbl(cd["nom"], 22, GOLD))
	side.add_child(main._wrap(cd["info"], 13, MUTED, 260))
	side.add_child(main._wrap("Ta base serait %s : impossible à prendre, et le point de départ de tes conquêtes. Tes hommes de main voyagent entre les villes ; l'alcool des speakeasies part par le train de nuit." % E.DISTRICTS[cd["home"]]["nom"], 13, CREAM, 260))
	side.add_child(main._wrap("Armes : " + String(cd["armes"]), 12, Color(1.0, 0.7, 0.4), 260))
	var reason := city_lock_reason(city)
	var cc: String = city
	var b = main._btn_s("S'installer à %s · %s" % [cd["nom"], main._usd(float(cd["prix"]) * float(main.era_price_mult()))], func(): open_city(cc), 15)
	b.disabled = reason != ""
	side.add_child(b)
	if reason != "":
		side.add_child(main._wrap(reason, 13, RED, 260))


func _district_panel(side: VBoxContainer) -> void:
	var k := sel
	var dd: Dictionary = E.DISTRICTS[k]
	var o: String = districts[k]["owner"]
	side.add_child(main._lbl(dd["nom"], 20, GOLD))
	side.add_child(main._wrap("Tenu par : %s" % owner_name(o), 14, owner_col(o).lightened(0.3), 260))
	if o == "joueur" and main.org != null:
		var cpm: Dictionary = main.org.capo_of(String(dd.get("ville", "chicago")))
		if not cpm.is_empty():
			side.add_child(main._wrap("Sous les ordres du capo %s" % cpm["nom"], 13, Color(0.95, 0.6, 0.35), 260))
	side.add_child(main._lbl("Richesse %s · police %s" % ["$".repeat(int(dd["richesse"])), "★".repeat(int(dd["police"]))], 14))
	var idle_men := men_at("libre")
	if k == E.HOME:
		side.add_child(main._wrap("Ton fief : Joe's, son sous-sol, l'entrepôt et l'arrière-cour. On ne peut pas te le prendre, mais on peut venir le mitrailler.", 13, MUTED, 260))
		side.add_child(main._lbl("Gardes du bar : %d" % men_at("bar").size(), 14))
		return
	if is_home(k):
		side.add_child(main._wrap("Ta base à %s : un hôtel discret où tes hommes logent entre deux affaires. Personne ne peut te la prendre." % E.CITIES[city_of(k)]["nom"], 13, MUTED, 260))
		var vc: String = city_of(k)
		side.add_child(main._btn("Aller voir (3D)", func(): _visit_city(vc), 14))
		return
	match o:
		"neutre":
			side.add_child(main._wrap("Des commerçants sans protection. Envoie tes hommes libres les convaincre de payer : %s par jour." % main._usd(racket_income(k)), 13, MUTED, 260))
			if mission_on(k):
				side.add_child(main._wrap("Tes hommes sont sur place… (voir « Missions en cours » à gauche de l'écran).", 13, GOLD, 260))
			else:
				var b1 = main._btn("Envoyer racketter (%d hommes libres · %d %%)" % [idle_men.size(), int(win_chance(k) * 100)], func(): act_racket(k), 14)
				b1.disabled = idle_men.is_empty()
				side.add_child(b1)
				var b1b = main._btn("Racketter avec le boss et sa %s (%d %%)" % [car_name(), int(win_chance(k, true) * 100)], func(): act_racket(k, true), 14)
				b1b.disabled = idle_men.is_empty() or boss_unavailable() or boss_on_mission()
				if in_trial():
					b1b.text = "Le boss attend son procès : pas de racket pour lui"
				side.add_child(b1b)
				side.add_child(main._wrap("Tous tes hommes libres partent ; ils reviennent avec le résultat au bout de 3 h de jeu.", 12, MUTED, 260))
		"joueur":
			side.add_child(main._lbl("Racket : %s par jour" % main._usd(racket_income(k)), 14, GREEN))
			side.add_child(main._lbl("Garnison : %d homme(s)" % men_at(k).size(), 14))
			var b2 = main._btn("Poster l'homme libre le plus fort", func(): act_garrison(k, true), 14)
			b2.disabled = idle_men.is_empty()
			side.add_child(b2)
			var b3 = main._btn("Rappeler la garnison", func(): act_garrison(k, false), 14)
			b3.disabled = men_at(k).is_empty()
			side.add_child(b3)
			if districts[k]["speakeasy"]:
				_bar_status(side, k)
				_speak_up_panel(side, k)
				_speak_stock_panel(side, k)
			else:
				var b4 = main._btn_s("Ouvrir un speakeasy · %s" % main._usd(E.SPEAKEASY_PRICE), func(): act_speakeasy(k), 14)
				b4.disabled = main.dirty_cash() < E.SPEAKEASY_PRICE
				side.add_child(b4)
			side.add_child(main._wrap("Une garnison protège le quartier quand une famille rivale attaque, et chaque homme posté augmente le racket de 10 % (3 au maximum).", 12, MUTED, 260))
		_:
			if has_bar(k):
				side.add_child(main._lbl("Ton bar légal tient bon ici", 15, GREEN))
				side.add_child(main._btn("Aller voir le bar (3D)", func(): _visit(k), 14))
				_bar_status(side, k)
				_speak_up_panel(side, k)
				_speak_stock_panel(side, k)
				side.add_child(HSeparator.new())
			side.add_child(main._lbl("Garnison ennemie : %d hommes" % int(districts[k]["defense"]), 14, RED))
			side.add_child(main._wrap("Si tu le prends : %s de racket par jour. L'attaque se joue dans la ruelle O'Leary." % main._usd(racket_income(k)), 13, MUTED, 260))
			var b5 = main._btn("Attaquer (%d hommes libres · %d %%)" % [idle_men.size(), int(win_chance(k) * 100)], func(): act_attack(k), 14)
			b5.disabled = idle_men.is_empty()
			side.add_child(b5)
			var b6 = main._btn("Attaquer avec le boss et sa %s (%d %%)" % [car_name(), int(win_chance(k, true) * 100)], func(): act_attack(k, true), 14)
			b6.disabled = idle_men.is_empty() or boss_unavailable()
			if in_trial():
				b6.text = "Le boss attend son procès : pas d'attaque pour lui"
			side.add_child(b6)
			if rivals.has(o) and rivals[o]["alive"]:
				var ro: String = o
				side.add_child(HSeparator.new())
				var cb7 = main._btn_s("Contrat sur %s · %s (%d %%)" % [boss_of(o), main._usd(contract_cost()), int(contract_chance(o) * 100)], func(): act_contract(ro), 14)
				cb7.disabled = idle_men.size() < 3 or main.dirty_cash() < contract_cost()
				side.add_child(cb7)
				side.add_child(main._wrap("Éliminer le chef : sa famille se disperse et TOUS ses quartiers passent sous ton contrôle. Il faut 3 hommes libres ; en cas d'échec, il jure de se venger. Rancune actuelle : %d %%." % int(rivals[o].get("rancune", 0.0)), 12, MUTED, 260))
	if idle_men.is_empty():
		side.add_child(main._wrap("Aucun homme libre : recrute-en ou libère-en dans l'onglet Hommes de main.", 12, RED, 260))


func bar_word(k: String) -> String:
	# un speakeasy devient un « bar » dès qu'on a payé sa licence
	return "bar" if is_legal_bar(k) else "speakeasy"


func _bar_status(side: VBoxContainer, k: String) -> void:
	# statut juridique du bar : speakeasy clandestin ou bar légal (licence municipale après l'abrogation)
	if main.speak_sites.has(k):
		side.add_child(main._btn("🍸 Aller voir le %s (3D)" % bar_word(k), func(): _visit(k), 14))
	if is_legal_bar(k):
		var host := bar_hostile(k)
		if host != "":
			side.add_child(main._wrap("Bar légal en territoire de %s : il continue à vendre (argent propre, taxe de 15 %%), mais les clients du quartier ont peur (−25 %%) et tes livraisons risquent l'embuscade." % E.RIVALS[host]["nom"], 12, GOLD, 260))
		else:
			side.add_child(main._wrap("Bar légal : argent propre (taxe de 15 %), aucune descente. Il reste à toi même si le quartier change de mains.", 12, GREEN, 260))
	elif main.repealed():
		var cost := bar_license_cost()
		var lb = main._btn("Légaliser ce bar (licence) · %s" % main._usd(cost), func(): legalize_bar(k), 14)
		lb.disabled = main.money < cost
		side.add_child(lb)
		side.add_child(main._wrap("Un speakeasy clandestin rapporte de l'argent sale et disparaît si le quartier tombe. Légal, il vend au grand jour et reste à toi quoi qu'il arrive au quartier.", 12, MUTED, 260))


# ------------------------------------------------------------------ onglet hommes de main

func _tab_men(c: VBoxContainer) -> void:
	c.add_child(main._wrap("Tes hommes touchent leur salaire chaque matin avec les autres frais. Clique sur le poste pour le changer : Libre (disponible pour le racket et les attaques), Garde du bar (riposte aux mitraillages, visibles devant la porte) ou Escorte des camions (contre les embuscades). Les garnisons se gèrent depuis la carte. Un homme peu loyal peut trahir.", 13, MUTED))
	if men.is_empty():
		c.add_child(main._lbl("Personne… Recrute des hommes ci-dessous.", 15, RED))
	for m in men:
		var mid: int = int(m["id"])
		var loy := float(m["loyaute"])
		var lcol := GREEN if loy >= 60.0 else (CREAM if loy >= 35.0 else RED)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		var sp := String(m.get("spec", ""))
		var nm_l: Label = main._lbl("%s\n%s · %s" % [m["nom"], man_rank(m), E.SPECS[sp]["nom"] if E.SPECS.has(sp) else "sans spécialité"], 14, GOLD)
		if E.SPECS.has(sp):
			nm_l.tooltip_text = E.SPECS[sp]["info"]
		r.add_child(_fixed(nm_l, 330))
		r.add_child(_fixed(main._lbl("Combat %d%s" % [int(m["combat"]), (" +%d" % equip_bonus(m)) if equip_bonus(m) > 0 else ""], 14), 90))
		r.add_child(_fixed(main._lbl("Loyauté %d %%" % int(loy), 14, lcol), 120))
		r.add_child(_fixed(main._lbl("%s / jour" % main._usd(salary(m)), 14), 90))
		r.add_child(_fixed(main._btn(post_name(m["poste"]) + " ▸", func(): cycle_post(mid), 14), 280))
		var fb = main._btn("Renvoyer", func(): fire(mid), 13)
		fb.disabled = m["poste"] in ["mission", "hopital", "prison"]
		r.add_child(fb)
		c.add_child(r)
		if m["poste"] == "hopital":
			var hr := HBoxContainer.new()
			hr.add_theme_constant_override("separation", 8)
			hr.add_child(main._lbl("        À l'hôpital du comté jusqu'au jour %d (soins : %s par jour)." % [int(m.get("jusqu", 0)), main._usd(5.0 * float(main.era_price_mult()))], 13, Color(0.6, 0.8, 1.0)))
			if main.bribes != null and int(m.get("jusqu", 0)) > int(main.day) + 1:
				var db = main._btn("Médecin discret · %s sale (sortie demain)" % main._usd(doctor_cost()), func(): bribe_doctor(mid), 12)
				db.disabled = main.dirty_cash() < doctor_cost()
				hr.add_child(db)
			c.add_child(hr)
		elif m["poste"] == "prison":
			var pr := HBoxContainer.new()
			pr.add_theme_constant_override("separation", 8)
			pr.add_child(main._lbl("        En prison jusqu'au jour %d — risque qu'il parle aux fédéraux : %d %% par jour" % [int(m.get("jusqu", 0)), int(_talk_chance(m) * 100)], 13, RED))
			var bail := bail_cost(m)
			var bb2 = main._btn("Payer la caution · %s" % main._usd(bail), func(): pay_bail(mid), 12)
			bb2.disabled = main.money < bail
			pr.add_child(bb2)
			var lw := lawyer_cost()
			var lb2 = main._btn("Envoyer l'avocat · %s (%d %%)" % [main._usd(lw), int(lawyer_chance() * 100)], func(): send_lawyer(mid), 12)
			lb2.disabled = main.money < lw
			pr.add_child(lb2)
			if main.bribes != null:
				var ck := clerk_cost(m)
				var gb = main._btn("Greffier · %s sale (sans casier, dossier −2)" % main._usd(ck), func(): bribe_clerk(mid), 12)
				gb.disabled = main.dirty_cash() < ck
				pr.add_child(gb)
			c.add_child(pr)
		var r3 := HBoxContainer.new()
		r3.add_theme_constant_override("separation", 10)
		r3.add_child(_fixed(main._lbl("", 12), 40))
		r3.add_child(main._lbl("Arme :", 12, MUTED))
		var mw := String(m.get("arme", ""))
		if E.EQUIP.has(mw):
			r3.add_child(GUNS.icon(mw, 64.0, 24.0))
		r3.add_child(_equip_menu(mid, "arme", mw))
		r3.add_child(main._lbl("Protection :", 12, MUTED))
		r3.add_child(_equip_menu(mid, "protection", String(m.get("protection", ""))))
		c.add_child(r3)
	var bb = main._btn_s("Une enveloppe pour chacun (+10 loyauté) · %s" % main._usd(5.0 * men.size()), bonus_all, 14)
	bb.disabled = men.is_empty() or main.money < 5.0 * men.size()
	c.add_child(bb)
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Candidats du jour (renouvelés chaque matin)", 18, GOLD))
	for i in recruits.size():
		var idx: int = i
		var m2: Dictionary = recruits[i]
		var r2 := HBoxContainer.new()
		r2.add_theme_constant_override("separation", 10)
		var sp2 := String(m2.get("spec", ""))
		r2.add_child(_fixed(main._lbl("%s\n%s" % [m2["nom"], E.SPECS[sp2]["nom"] + " — " + E.SPECS[sp2]["info"] if E.SPECS.has(sp2) else "sans spécialité"], 13), 330))
		r2.add_child(_fixed(main._lbl("Combat %d" % int(m2["combat"]), 14), 90))
		r2.add_child(_fixed(main._lbl("%s / jour" % main._usd(salary(m2)), 14), 110))
		var rb = main._btn_s("Recruter · prime %s" % main._usd(signing(m2)), func(): recruit(idx), 14)
		rb.disabled = main.dirty_cash() < signing(m2)
		r2.add_child(rb)
		c.add_child(r2)


# ------------------------------------------------------------------ onglet boss (arbre de compétences)

func _tab_boss(c: VBoxContainer) -> void:
	var need := E.xp_needed(level)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 12)
	th.add_child(main._lbl("%s — niveau %d%s" % [boss_name(), level, ("  (" + boss_rest_text() + ")") if boss_wounded() else ""], 22, RED if boss_wounded() else GOLD))
	th.add_child(main._btn("Chez le tailleur (modifier le boss)", func(): main.bc.open(false), 13))
	c.add_child(th)
	c.add_child(main._lbl("Parcours : %s — %s" % [BC.PARCOURS[boss_profile().get("parcours", "barman")]["nom"], BC.PARCOURS[boss_profile().get("parcours", "barman")]["info"]], 13, MUTED))
	var bar := ProgressBar.new()
	bar.max_value = need
	bar.value = xp
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(500, 14)
	c.add_child(bar)
	c.add_child(main._lbl("%d / %d XP · %d point(s) de compétence à dépenser" % [xp, need, points], 15, GREEN if points > 0 else CREAM))
	c.add_child(main._wrap("Tout ce que tu fais rapporte de l'expérience : un verre servi +1, une commande +6, une production terminée +12, une visite au Salon +3, un pot-de-vin +5, chaque journée +10, un investissement +25, un racket +40, une attaque repoussée +60, un quartier conquis +120, un procès gagné +150. Chaque niveau donne un point. Une compétence demande d'avoir appris celle du dessus.", 13, MUTED))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	c.add_child(cols)
	for br in E.BRANCHES:
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(370, 0)
		col.add_theme_constant_override("separation", 6)
		cols.add_child(col)
		col.add_child(main._lbl(E.BRANCHES[br], 20, GOLD))
		for id in E.SKILLS:
			var sd: Dictionary = E.SKILLS[id]
			if sd["branche"] != br:
				continue
			var sid: String = id
			var rk := rank(id)
			var mx := int(sd["max"])
			var pr := "" if String(sd["req"]) == "" else "   ↳ après « %s »" % E.SKILLS[sd["req"]]["nom"]
			var b = main._btn("%s  %s" % [sd["nom"], "●".repeat(rk) + "○".repeat(mx - rk)], func(): learn(sid), 15)
			b.disabled = points <= 0 or not can_learn(id)
			if rk >= mx:
				b.add_theme_color_override("font_disabled_color", GREEN)
			col.add_child(b)
			col.add_child(main._wrap(String(sd["info"]) + pr, 12, MUTED, 360))
	_spare_points_panel(c)


func _spare_points_panel(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Dépenser un point autrement", 18, GOLD))
	c.add_child(main._wrap("Quand les compétences ne suffisent plus, un point peut acheter un service… ou être mis de côté pour former ton héritier. Points mis de côté pour l'héritier : %d (à la succession, chacun lui évite de perdre un niveau et donne +3 de loyauté à tous tes hommes)." % heir_points, 12, MUTED))
	var hostile := _most_hostile()
	var opts := [
		["dossier", "Faire disparaître 10 points du dossier de Kane", evidence > 0.0],
		["reputation", "Réputation du bar +5 %", float(main.reputation) < 1.5],
		["loyaute", "+15 de loyauté pour tous tes hommes", not men.is_empty()],
		["faveur", ("Faveur de la Commission : %s redevient neutre" % E.RIVALS[hostile]["nom"]) if hostile != "" else "Faveur de la Commission (aucune famille hostile)", hostile != ""],
		["heritier", "Mettre le point de côté pour former l'héritier", true],
	]
	for o in opts:
		var oid: String = o[0]
		var b = main._btn(String(o[1]), func(): spend_spare(oid), 13)
		b.disabled = points <= 0 or not bool(o[2])
		c.add_child(b)


func _most_hostile() -> String:
	var best := ""
	var lo := 1000.0
	for r in _alive_rivals():
		if not rival_known(r):
			continue
		var op: float = float(pol.eff_opinion(r)) - (100.0 if pol.etat(r) == "guerre" else 0.0)
		if op < lo and (op < 0.0 or pol.etat(r) == "guerre"):
			lo = op
			best = r
	return best


func spend_spare(id: String) -> void:
	if points <= 0:
		return
	match id:
		"dossier":
			evidence = maxf(0.0, evidence - 10.0)
			main.show_banner("Des pièces du dossier se perdent entre deux bureaux du Bureau fédéral. Preuves −10.")
		"reputation":
			main.reputation = minf(1.5, float(main.reputation) + 0.05)
			main.show_banner("Le bouche-à-oreille fait son œuvre : réputation du bar +5 %.")
		"loyaute":
			for m in men:
				m["loyaute"] = minf(100.0, float(m["loyaute"]) + 15.0)
			main.show_banner("Le patron passe serrer la main de chacun de ses hommes : loyauté +15.")
		"faveur":
			var r := _most_hostile()
			if r == "":
				return
			pol.rel[r]["etat"] = "neutre"
			pol.rel[r]["until"] = 0
			pol.rel[r]["contre"] = ""
			pol.rel[r]["opinion"] = maxf(10.0, float(pol.rel[r]["opinion"]))
			rivals[r]["rancune"] = 0.0
			main.show_banner("La Commission a parlé : %s range ses armes et oublie ses griefs." % E.RIVALS[r]["nom"])
		"heritier":
			heir_points += 1
			main.show_banner("Le patron emmène son héritier partout : réunions, collectes, enterrements. Il apprend le métier (%d point(s) mis de côté)." % heir_points)
		_:
			return
	points -= 1
	refresh()


# ------------------------------------------------------------------ onglet argent sale et fédéraux

func _tab_finances(c: VBoxContainer) -> void:
	c.add_child(main._lbl("Argent sale : %s (sur %s en caisse)" % [main._usd(dirty), main._usd(main.money)], 20, RED if dirty > 1500.0 else GOLD))
	c.add_child(main._wrap("Tout ce qui vient du bar clandestin, du Salon, du tripot, du racket et des speakeasies est de l'argent sale. Plus il y en a, plus les fédéraux trouvent de preuves contre toi. Les façades blanchissent chaque matin une partie de l'argent sale (frais %d %%%s)." % [int(E.LAUNDER_FEE * 100), ", moitié moins avec Comptable véreux" if rank("comptable") == 0 else ", déjà réduits de moitié"], 13, MUTED))
	c.add_child(main._lbl("Capacité de blanchiment : %s par jour" % main._usd(launder_capacity()), 15, GREEN if launder_capacity() > 0.0 else CREAM))
	for f in E.FRONTS:
		var fid: String = f
		var fd: Dictionary = E.FRONTS[f]
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		r.add_child(_fixed(main._lbl(fd["nom"], 16, GOLD), 260))
		r.add_child(_fixed(main._lbl("%s blanchis / jour" % main._usd(float(fd["par_jour"]) * main.era_price_mult()), 14), 180))
		if fronts.has(f):
			r.add_child(main._lbl("✓ à toi", 14, GREEN))
		else:
			var b = main._btn("Acheter · %s" % main._usd(fd["prix"]), func(): buy_front(fid), 14)
			b.disabled = main.money < float(fd["prix"])
			r.add_child(b)
		r.add_child(main._lbl(fd["info"], 12, MUTED))
		c.add_child(r)
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Le dossier fédéral", 20, GOLD))
	_trial_panel(c)
	_press_panel(c)
	if main.menace != null:
		main.menace.insider_panel(c)
	if not fed_active:
		c.add_child(main._wrap("Pour l'instant, Washington ne s'intéresse pas à toi. Ça changera en 1931… ou plus tôt si l'argent sale s'accumule.", 13, MUTED))
	else:
		c.add_child(main._wrap("L'%s épluche tes comptes. À 100 %% de preuves, c'est le procès." % E.FED_AGENT, 13, CREAM))
		var eb := ProgressBar.new()
		eb.max_value = 100
		eb.value = evidence
		eb.custom_minimum_size = Vector2(500, 16)
		c.add_child(eb)
		var cost := 250.0 * float(main.era_price_mult())
		var db = main._btn_s("Faire disparaître des preuves (un homme libre, %s, −25 %%, risque d'arrestation)" % main._usd(cost), destroy_evidence, 14)
		db.disabled = men_at("libre").is_empty() or main.money < cost
		c.add_child(db)
		c.add_child(main._wrap("Ce qui fait monter les preuves : l'argent sale, la pression policière, le nombre de quartiers, le Salon et le tripot. Les compétences Avocat et Juge acheté aident beaucoup.", 12, MUTED))
		if fortune_heat() > 0.0:
			c.add_child(main._wrap("💰 Ta fortune est trop visible (%s au total) : le fisc s'en mêle, +%.1f de preuves par jour. Dépense, investis, ou range-la au coffre de la villa Bellavista : le compte du Parrain, lui, compte aussi." % [main._usd(float(main.money) + float(dirty) + float(parrain)), fortune_heat()], 12, RED))
		c.add_child(main._wrap("🏛 Train de vie de l'empire (enveloppes des quartiers, états-majors des villes) : %s par jour, payés en argent sale avec les salaires." % main._usd(upkeep()), 12, MUTED))
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Journal de la famille", 18, GOLD))
	for l in log_lines:
		c.add_child(main._lbl(l, 13, CREAM))


# ================================================================== SAUVEGARDE

func save_data() -> Dictionary:
	return {"xp": xp, "level": level, "points": points, "heir_points": heir_points, "skills": skills, "districts": districts, "rivals": rivals,
		"men": men, "next_man_id": next_man_id, "dirty": dirty, "fronts": fronts, "evidence": evidence,
		"fed_active": fed_active, "log": log_lines, "missions": missions, "armory": armory, "boss": boss, "cars": owned_cars, "boss_car": boss_car, "car_mods": car_mods, "morning_car": morning_car, "city": city, "cities": cities_open, "trial": trial, "convictions": convictions, "pending_driveby": pending_driveby, "funerals": pending_funerals, "agent_gen": agent_gen, "press_cd": press_cd, "parrain": parrain, "parrain_share": parrain_share, "collection": collection, "first_bottle": first_bottle, "first_brew": first_brew, "brothels": brothels, "casinos": casinos, "kane_discredit": kane_discredit, "press_jury": press_jury, "stv_year": stv_year}


func load_data(d: Dictionary) -> void:
	if d.is_empty():
		return
	xp = int(d.get("xp", 0))
	level = maxi(1, int(d.get("level", 1)))
	points = int(d.get("points", 0))
	heir_points = int(d.get("heir_points", 0))
	skills = {}
	var sk: Dictionary = d.get("skills", {})
	for k in sk:
		if E.SKILLS.has(k):
			skills[k] = clampi(int(sk[k]), 0, int(E.SKILLS[k]["max"]))
	var ds: Dictionary = d.get("districts", {})
	for k2 in ds:
		if districts.has(k2):
			var o := String(ds[k2].get("owner", districts[k2]["owner"]))
			if o != "joueur" and o != "neutre" and not E.RIVALS.has(o):
				o = "neutre"
			districts[k2] = {"owner": o, "defense": int(ds[k2].get("defense", 0)), "speakeasy": bool(ds[k2].get("speakeasy", false)), "bar_legal": bool(ds[k2].get("bar_legal", false))}
			for lvk in ["places", "prestige"]:
				districts[k2][lvk] = clampi(int(ds[k2].get(lvk, 0)), 0, 2)
			for extra in ["stock", "cible"]:
				var ev = ds[k2].get(extra, {})
				if typeof(ev) == TYPE_DICTIONARY:
					var clean := {}
					for spk in ev:
						if D.SPIRITS.has(String(spk)):
							clean[String(spk)] = int(ev[spk])
					districts[k2][extra] = clean
	districts[E.HOME]["owner"] = "joueur"
	cities_open = ["chicago"]
	convictions = int(d.get("convictions", 0))
	press_cd = int(d.get("press_cd", 0))
	parrain = float(d.get("parrain", 0.0))
	parrain_share = float(d.get("parrain_share", 1.0))
	collection = []
	var fb_d = d.get("first_bottle", {})
	first_bottle = fb_d if typeof(fb_d) == TYPE_DICTIONARY else {}
	first_brew = String(d.get("first_brew", ""))
	casinos = []
	for cc in d.get("casinos", []):
		if E.CITIES.has(String(cc)) and String(cc) != "chicago":
			casinos.append(String(cc))
	brothels = []
	for bc in d.get("brothels", []):
		if E.CITIES.has(String(bc)) and String(bc) != "chicago":
			brothels.append(String(bc))
	for ci in d.get("collection", []):
		if E.COLLECTION.has(String(ci)):
			collection.append(String(ci))
	kane_discredit = int(d.get("kane_discredit", 0))
	press_jury = float(d.get("press_jury", 0.0))
	stv_year = int(d.get("stv_year", 0))
	pending_driveby = String(d.get("pending_driveby", ""))
	pending_funerals = []
	agent_gen = int(d.get("agent_gen", 0))
	if not d.has("agent_gen") and int(d.get("kane_discredit", 0)) > 0:
		agent_gen = 1                     # ancienne sauvegarde : Kane avait déjà été muté en Alaska
	for fn in d.get("funerals", []):
		pending_funerals.append(String(fn))
	trial = {}
	var tr = d.get("trial", {})
	if typeof(tr) == TYPE_DICTIONARY and tr.has("jour") and tr.has("temoins"):
		trial = tr
		trial["jures"] = int(trial.get("jures", 0))
		trial["h"] = int(trial.get("h", 10))
		trial.erase("audience")             # une audience interrompue par une sauvegarde reprendra
		if not LAWYERS.has(String(trial.get("avocat", ""))):
			trial["avocat"] = "commis"
	for cc in d.get("cities", []):
		if E.CITIES.has(String(cc)) and not cities_open.has(String(cc)):
			cities_open.append(String(cc))
	for cc2 in cities_open:
		districts[String(E.CITIES[cc2]["home"])]["owner"] = "joueur"
	city = String(d.get("city", "chicago"))
	if not city_open(city):
		city = "chicago"
	var rs: Dictionary = d.get("rivals", {})
	for r in rs:
		if rivals.has(r):
			rivals[r] = {"men": float(rs[r].get("men", 0)), "alive": bool(rs[r].get("alive", true)), "rancune": float(rs[r].get("rancune", 0.0)), "dead_day": int(rs[r].get("dead_day", 0)), "gen": int(rs[r].get("gen", 0))}
			if rs[r].has("exil"):
				rivals[r]["exil"] = String(rs[r]["exil"])
				rivals[r]["exil_day"] = int(rs[r].get("exil_day", 0))
				rivals[r]["exil_back"] = int(rs[r].get("exil_back", 0))
	men = []
	for m in d.get("men", []):
		var p := String(m.get("poste", "libre"))
		if not E.POSTES.has(p) and not E.DISTRICTS.has(p) and not (p in ["mission", "hopital", "prison"]):
			p = "libre"
		var wpn := String(m.get("arme", ""))
		var prt := String(m.get("protection", ""))
		men.append({"id": int(m.get("id", 0)), "nom": String(m.get("nom", "?")), "combat": int(m.get("combat", 5)), "loyaute": float(m.get("loyaute", 60)), "poste": p,
			"arme": wpn if E.EQUIP.has(wpn) else "", "protection": prt if E.EQUIP.has(prt) else "", "jusqu": int(m.get("jusqu", 0))})
	next_man_id = int(d.get("next_man_id", men.size() + 1))
	dirty = float(d.get("dirty", 0.0))
	fronts = []
	for f in d.get("fronts", []):
		if E.FRONTS.has(f):
			fronts.append(String(f))
	evidence = float(d.get("evidence", 0.0))
	fed_active = bool(d.get("fed_active", false))
	armory = {}
	var arm_d = d.get("armory", {})
	if typeof(arm_d) == TYPE_DICTIONARY:
		for ak in arm_d:
			if E.EQUIP.has(ak):
				armory[ak] = int(arm_d[ak])
	var boss_d = d.get("boss", {})
	if typeof(boss_d) == TYPE_DICTIONARY:
		boss = {"arme": String(boss_d.get("arme", "")), "protection": String(boss_d.get("protection", "")), "blesse": int(boss_d.get("blesse", 0)), "prison": int(boss_d.get("prison", 0))}
		var prof = boss_d.get("profil", {})
		if typeof(prof) == TYPE_DICTIONARY and not prof.is_empty():
			boss["profil"] = prof
	owned_cars = ["cadillac"]
	for cid in d.get("cars", []):
		if E.VEHICLES.has(cid) and not owned_cars.has(cid):
			owned_cars.append(String(cid))
	boss_car = String(d.get("boss_car", "cadillac"))
	morning_car = String(d.get("morning_car", ""))
	car_mods = {}
	var cmd = d.get("car_mods", {})
	if typeof(cmd) == TYPE_DICTIONARY:
		for ck in cmd:
			var cl := []
			for cm in cmd[ck]:
				if E.CAR_MODS.has(String(cm)):
					cl.append(String(cm))
			car_mods[String(ck)] = cl
	if not owned_cars.has(boss_car):
		boss_car = "cadillac"
	missions = []
	for ms in d.get("missions", []):
		var ids := []
		for x in ms.get("ids", []):
			ids.append(int(x))
		if E.DISTRICTS.has(String(ms.get("k", ""))):
			missions.append({"type": "racket", "k": String(ms["k"]), "ids": ids, "start": float(ms.get("start", 0.0)), "end": float(ms.get("end", 0.0))})
	log_lines = []
	for l in d.get("log", []):
		log_lines.append(String(l))
	_show_missions()


func show_msg(t: String) -> void:
	# le dernier message s'affiche aussi en bas de la fenêtre de la Famille
	if ui.has("msg"):
		ui["msg"].text = t


func _cycle_bars() -> void:
	close()
	main.cycle_speakeasy()


func _visit(k: String) -> void:
	close()
	main.focus_speakeasy(k)


# ================================================================== LE TABLEAU DE BORD

func _card(parent: Control, title: String, value: String, sub: String, col: Color) -> void:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.17, 0.13, 0.09)
	sb.border_color = Color(0.32, 0.25, 0.16)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	pc.add_theme_stylebox_override("panel", sb)
	pc.custom_minimum_size = Vector2(270, 0)
	parent.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	pc.add_child(v)
	v.add_child(main._lbl(title, 15, GOLD))
	v.add_child(main._lbl(value, 24, col))
	v.add_child(main._lbl(sub, 12, MUTED))


func _tab_dashboard(c: VBoxContainer) -> void:
	c.add_child(main._lbl("Tableau de bord", 22, GOLD))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	c.add_child(grid)
	var dirty_v: float = float(main.dirty_cash())
	var clean_v: float = float(main.money)
	var net := 0.0
	if not main.finance_hist.is_empty():
		net = float(main.finance_hist[-1].get("net", 0.0))
	_card(grid, "Argent propre", main._usd(clean_v), "dernière journée : %s%s" % ["+" if net >= 0.0 else "", main._usd(net)], GREEN)
	_card(grid, "Argent sale", main._usd(dirty_v), "blanchiment : %s/jour" % main._usd(launder_capacity()), Color(1.0, 0.7, 0.36))
	if main.eur != null and bool(main.eur.account):
		_card(grid, "Compte suisse", "%s CHF" % main.eur._chf(float(main.eur.chf)), "≈ %s" % main._usd(float(main.eur.chf) / float(main.eur.rate())), Color(0.91, 0.64, 0.82))
	_card(grid, "Compte du Parrain", main._usd(parrain), "collection : %d objet(s)" % collection.size(), CREAM)
	_card(grid, "Dossier fédéral", "%d / 100" % int(evidence), "Kane actif" if fed_active else "pas d'enquête fédérale", RED if evidence > 60.0 else (Color(1.0, 0.7, 0.36) if evidence > 25.0 else GREEN))
	_card(grid, "Pression policière", "%d / 100" % int(main.heat), "réputation %d %%" % int(float(main.reputation) * 100.0), RED if main.heat > 60.0 else GREEN)
	_card(grid, "La famille", "%d hommes" % men.size(), "%d quartiers · %d ville(s)" % [owned(false).size(), cities_open.size()], CREAM)
	if main.dyn != null:
		_card(grid, "Respectabilité", "%d / 100" % int(main.dyn.respect()), "boss niveau %d" % level, CREAM)
	# à faire
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("À faire", 18, GOLD))
	var todo: Array = []
	var bd := badges()
	var names := {}
	for cat in FAM_CATS:
		for st in cat[2]:
			names[st[0]] = [cat[1], st[1]]
	for k in bd:
		todo.append([k, "%d chose(s) t'attendent dans %s → %s" % [int(bd[k]), names[k][0], names[k][1]]])
	if int(heir_points) > 0:
		todo.append(["f_parrain", "%d point(s) de formation d'héritier non utilisés" % int(heir_points)])
	if main.eur != null and bool(main.eur.exp_wh) and int(main.eur.exp_total()) >= 40 and main.eur.parcels.is_empty():
		todo.append(["m_transat", "Le hangar EU Export contient %d lots : un colis pour l'Europe ?" % int(main.eur.exp_total())])
	if parrain > 50000.0 and main.vg != null:
		todo.append(["f_parrain", "%s dorment sur le compte du Parrain" % main._usd(parrain)])
	if todo.is_empty():
		c.add_child(main._lbl("Rien d'urgent.", 13, MUTED))
	for td in todo:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		c.add_child(r)
		r.add_child(main._lbl("• " + String(td[1]), 14, CREAM))
		var go: String = td[0]
		r.add_child(main._btn("Y aller", func(): open(go), 12))
	# la frise de l'Histoire, les préparations et l'avance rapide
	if main.chrono != null:
		main.chrono.dash(c)
	# missions
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Missions en cours", 18, GOLD))
	var ml := mission_lines_all()
	if ml.is_empty():
		c.add_child(main._lbl("Aucune.", 13, MUTED))
	for l in ml:
		c.add_child(main._lbl("· " + String(l), 13, CREAM))
