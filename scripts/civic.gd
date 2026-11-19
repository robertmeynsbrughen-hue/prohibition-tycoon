extends Node
## La mairie de Chicago et le calendrier des fêtes.
## - Élections municipales (avril 1931, 1935… 1959) : financer un candidat, bourrer les urnes.
## - Le maire en place : le corrompre, le faire chanter (après filature) ou le faire disparaître.
## - Les fêtes : Saint-Patrick, 4 juillet, Noël, réveillon.

const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const GREEN := Color(0.55, 0.9, 0.5)
const RED := Color(1.0, 0.45, 0.35)

const ELECTIONS := [[1931, 4, 7], [1935, 4, 2], [1939, 4, 4], [1943, 4, 6], [1947, 4, 1], [1951, 4, 3], [1955, 4, 5], [1959, 4, 7]]
const CAMPAIGN_DAYS := 120          # jours de calendrier de campagne avant le scrutin
const MACHINE := ["Ed « Big Ed » Harlan", "Frank Malloy", "Joseph Kerrigan", "Thomas Dolan", "Mike « le Plombier » Brennan", "Pat Hennessy", "Walter Grogan", "Leo Sullivan"]
const REFORM := ["Harold Whitcomb", "Charles Merriam-Hale", "Ruth Ellsworth", "George Lindgren", "Arthur Pell", "Dr. Samuel Price", "Margaret Hollis", "John Adair"]
const HOLIDAYS := [
	{"id": "stpat", "nom": "Saint-Patrick", "date": [3, 17], "jours": 2, "cols": [Color(0.2, 2.2, 0.4), Color(2.2, 2.2, 2.0)],
		"texte": "Les Irlandais de Chicago défilent en vert et la ville entière veut trinquer. Affluence record… et les patrouilles aussi."},
	{"id": "juillet", "nom": "Fête de l'Indépendance", "date": [7, 4], "jours": 2, "cols": [Color(2.4, 0.3, 0.3), Color(2.2, 2.2, 2.0), Color(0.4, 0.6, 2.4)],
		"texte": "Pétards, fanfares et drapeaux : tout le quartier est dans la rue, et tout le quartier a soif."},
	{"id": "noel", "nom": "Noël", "date": [12, 24], "jours": 2, "cols": [Color(2.4, 0.3, 0.3), Color(0.3, 2.2, 0.5), Color(2.4, 1.9, 0.6)],
		"texte": "Les familles se retrouvent, les patrons sont généreux et le lait de poule s'arrose. La police, elle, fait sa tournée de fin d'année."},
	{"id": "reveillon", "nom": "Réveillon du Nouvel An", "date": [12, 31], "jours": 1, "cols": [Color(2.4, 2.0, 0.6), Color(2.2, 2.2, 2.2)],
		"texte": "Cotillons, orchestre et champagne jusqu'à l'aube : la plus grosse nuit de l'année. Gare aux descentes de minuit."},
]
const HOLIDAY_FX := {"tolerance": 1.15, "heat": 1.5}   # l'affluence et les décorations sont gérées par main.gd (holiday())

var main
var emp
var mayor := ""
var mayor_type := "machine"     # « machine » (on peut s'arranger) ou « reforme »
var relation := "neutre"        # neutre, allie (élu grâce à toi), corrompu, tenu (chantage), ennemi
var envelope_due := 0           # journée de la prochaine enveloppe (maire corrompu)
var dossier := 0.0              # avancement de la filature (0-100)
var filature := false
var election_i := 0             # prochaine élection
var campaign := {}              # {"machine": nom, "reforme": nom, "don_m": $, "don_r": $, "urnes": camp}
var marches := 0.0              # marchés publics par jour
var war_until := 0
var last_cal := -1
var holiday := ""
var holiday_until := 0
var deco: Node3D
var log_txt := ""


func setup(m, e) -> void:
	main = m
	emp = e
	if mayor == "":
		mayor = MACHINE[0]
		mayor_type = "machine"
	_skip_past_elections()


func _skip_past_elections() -> void:
	# une partie commencée en 1930 : la première élection est celle de 1931
	while election_i < ELECTIONS.size() and int(main.cal_days) > _edays(election_i):
		election_i += 1


func _edays(i: int) -> int:
	var e: Array = ELECTIONS[i]
	return int(main.days_from_date(int(e[0]), int(e[1]), int(e[2])))


func friendly() -> bool:
	return relation in ["allie", "corrompu", "tenu"]


func hostile() -> bool:
	# un maire ennemi, ou un réformateur que tu n'as pas mis dans ta poche
	return relation == "ennemi" or (mayor_type == "reforme" and not friendly())


func heat_factor() -> float:
	var f := 1.0
	match relation:
		"allie", "tenu":
			f = 0.8
		"corrompu":
			f = 0.85
		"ennemi":
			f = 1.25
		_:
			if mayor_type == "reforme":
				f = 1.15                          # un réformateur fait du zèle même sans rancune
	if main.day < war_until:
		f *= 1.2
	return f


func ambush_mult() -> float:
	return 0.9 if relation in ["allie", "tenu"] else 1.0


func era() -> float:
	return float(main.era_price_mult())


# ------------------------------------------------------------------ la journée

func on_day() -> String:
	var out := []
	_holidays_day()
	if campaign.is_empty():
		_skip_past_elections()
	# campagne électorale
	if election_i < ELECTIONS.size():
		var ed := _edays(election_i)
		if campaign.is_empty() and int(main.cal_days) >= ed - CAMPAIGN_DAYS:
			_open_campaign()
		if not campaign.is_empty() and int(main.cal_days) >= ed:
			_vote()
	# marchés publics (maire allié ou tenu)
	if marches > 0.0 and relation in ["allie", "tenu"]:
		var g := marches * era()
		main.money += g
		main.book("mairie", g)
		if main.com != null:
			main.com.declare(g)
		out.append("marchés publics %s" % main._usd(g))
	# enveloppe du maire corrompu
	if relation == "corrompu" and int(main.day) >= envelope_due:
		var cost := 150.0 * era()
		if main.dirty_cash() >= cost:
			main.pay_dirty(cost)
			main.book("mairie", -cost)
			envelope_due = int(main.day) + 7
			out.append("enveloppe du maire %s" % main._usd(cost))
		else:
			relation = "neutre"
			main.headline("LE MAIRE PREND SES DISTANCES", "Pas d'enveloppe cette semaine : %s ne répond plus à tes coups de fil." % mayor)
	# chantage : le maire peut craquer
	if relation == "tenu" and randf() < 0.03:
		relation = "ennemi"
		emp.evidence = minf(100.0, float(emp.evidence) + 15.0)
		main.headline("LE MAIRE SE CONFIE AU FBI", "%s a préféré avouer ses écarts plutôt que de rester sous ta coupe. Il te déclare la guerre." % mayor)
	# filature
	if filature:
		var cost2 := 40.0 * era()
		if emp.men_at("libre").is_empty() or main.dirty_cash() < cost2:
			filature = false
			main.show_banner("La filature du maire s'arrête : il faut un homme libre et de l'argent.")
		else:
			main.pay_dirty(cost2)
			main.book("mairie", -cost2)
			dossier = minf(100.0, dossier + randf_range(12.0, 22.0))
			if randf() < 0.05:
				filature = false
				main.heat = minf(100.0, float(main.heat) + 10.0)
				main.show_banner("Le chauffeur du maire a repéré ton homme : la filature est grillée (pression +10).")
			elif dossier >= 100.0:
				filature = false
				main.headline("UN DOSSIER EXPLOSIF", "Photos, reçus, une maîtresse à Evanston : tu sais tout de %s. De quoi le faire chanter." % mayor)
	return ", ".join(out)


# ------------------------------------------------------------------ élections

func _open_campaign() -> void:
	var m: String = MACHINE[(election_i + 1) % MACHINE.size()]
	var r: String = REFORM[election_i % REFORM.size()]
	if mayor_type == "machine" and relation != "ennemi":
		m = mayor                       # le maire sortant se représente
	elif mayor_type == "reforme":
		r = mayor
	campaign = {"machine": m, "reforme": r, "don_m": 0.0, "don_r": 0.0, "urnes": ""}
	var e: Array = ELECTIONS[election_i]
	main.headline("ÉLECTIONS MUNICIPALES : LA CAMPAGNE EST OUVERTE", "Scrutin le %d/%d/%d. %s, l'homme de la machine du parti, affronte le réformateur %s, qui promet de « nettoyer Chicago ». Tes dollars peuvent faire la différence (onglet Politique de la Famille)." % [int(e[2]), int(e[1]), int(e[0]), m, r])


func chance_machine() -> float:
	if campaign.is_empty():
		return 0.5
	var c := 0.5 + (0.08 if mayor == String(campaign["machine"]) else 0.0) - (0.08 if mayor == String(campaign["reforme"]) else 0.0)
	c += (float(campaign["don_m"]) - float(campaign["don_r"])) / (4000.0 * era())
	c += float(campaign.get("bonus", 0.0))
	if String(campaign["urnes"]) == "machine":
		c += 0.12
	elif String(campaign["urnes"]) == "reforme":
		c -= 0.12
	return clampf(c, 0.05, 0.95)


func donate(side: String, amount: float) -> void:
	amount *= era()
	if campaign.is_empty() or main.money < amount:
		return
	main.money -= amount
	main.book("mairie", -amount)
	campaign["don_m" if side == "machine" else "don_r"] = float(campaign["don_m" if side == "machine" else "don_r"]) + amount
	main.show_banner("Don de %s à la campagne de %s. Chances de la machine : %d %%." % [main._usd(amount), campaign[side], int(chance_machine() * 100)])
	emp.refresh()


func stuff_ballots(side: String) -> void:
	var cost := 500.0 * era()
	if campaign.is_empty() or String(campaign["urnes"]) != "" or main.dirty_cash() < cost or emp.men_at("libre").size() < 2:
		return
	main.pay_dirty(cost)
	main.book("mairie", -cost)
	campaign["urnes"] = side
	emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
	if randf() < 0.2:
		main.heat = minf(100.0, float(main.heat) + 15.0)
		main.headline("FRAUDE DANS LE 1ER ARRONDISSEMENT ?", "Des urnes pleines avant l'ouverture du bureau de vote… La presse crie au scandale (pression +15).")
	else:
		main.show_banner("Tes hommes « s'occupent » des bureaux de vote du quartier. Chances de %s : +12 %%." % campaign[side])
	emp.refresh()


func smear(side: String) -> void:
	# faire publier des « révélations » sur un candidat (une fois par campagne) : risqué
	var cost := 150.0 * era()
	if campaign.is_empty() or bool(campaign.get("sali", false)) or main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	campaign["sali"] = true
	var target: String = campaign[side]
	if randf() < 0.25:
		main.heat = minf(100.0, float(main.heat) + 5.0)
		main.show_banner("Ton homme s'est fait prendre en train de coller des tracts diffamatoires sur %s. Ça va jaser…" % target)
	else:
		campaign["bonus"] = 0.1 if side == "reforme" else -0.1
		main.headline("SCANDALE DANS LA CAMPAGNE", "Une « révélation » sur %s fait la une des journaux. Sa campagne vacille." % target)
	emp.refresh()


func _vote() -> void:
	var win_m := randf() < chance_machine()
	var winner: String = campaign["machine"] if win_m else campaign["reforme"]
	var side := "machine" if win_m else "reforme"
	var my_m := float(campaign["don_m"])
	var my_r := float(campaign["don_r"])
	var backed := ""
	if my_m > my_r:
		backed = "machine"
	elif my_r > my_m:
		backed = "reforme"
	if String(campaign["urnes"]) != "" and backed == "":
		backed = String(campaign["urnes"])
	mayor = winner
	mayor_type = side
	dossier = 0.0
	filature = false
	marches = 0.0
	var txt: String = ""
	if backed == "":
		relation = "neutre"
		txt = "Tu n'as soutenu personne : le nouveau maire ne te doit rien… et ne t'en veut pas."
	elif backed == side:
		relation = "allie"
		marches = clampf((my_m + my_r) / era() / 60.0, 20.0, 150.0)
		txt = "C'est ton candidat ! Police plus douce (pression ×0,8) et marchés publics : %s par jour (voirie, ramassage des ordures, entretien des parcs)." % main._usd(marches * era())
	else:
		relation = "ennemi"
		war_until = int(main.day) + 12
		main.heat = minf(100.0, float(main.heat) + 25.0)
		emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
		txt = "Ton candidat a perdu. Le nouveau maire sait qui a financé son adversaire : il te déclare la guerre (pression +25, descentes plus fréquentes)."
	var e: Array = ELECTIONS[election_i]
	main.headline("%s ÉLU MAIRE DE CHICAGO" % winner.to_upper(), "Élection du %d/%d/%d. %s" % [int(e[2]), int(e[1]), int(e[0]), txt])
	campaign = {}
	election_i += 1


# ------------------------------------------------------------------ le maire en place

func bribe_cost() -> float:
	return 1500.0 * era()


func bribe() -> void:
	if relation in ["allie", "corrompu", "tenu"] or main.dirty_cash() < bribe_cost():
		return
	main.pay_dirty(bribe_cost())
	main.book("mairie", -bribe_cost())
	var ok := randf() < (0.85 if mayor_type == "machine" else 0.25) * (0.5 if relation == "ennemi" else 1.0)
	if ok:
		relation = "corrompu"
		envelope_due = int(main.day) + 7
		main.headline("UNE ENVELOPPE À L'HÔTEL DE VILLE", "%s a accepté ton « don à ses œuvres ». Contre une enveloppe chaque semaine, la police regardera ailleurs (pression ×0,85)." % mayor)
	else:
		relation = "ennemi"
		main.heat = minf(100.0, float(main.heat) + 15.0)
		emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
		main.headline("LE MAIRE REFUSE UN POT-DE-VIN", "%s a fait jeter ton émissaire dehors et a appelé les journalistes. L'argent est perdu et la pression monte." % mayor)
	emp.refresh()


func start_filature() -> void:
	if filature or dossier >= 100.0 or emp.men_at("libre").is_empty():
		return
	filature = true
	main.show_banner("Un de tes hommes suit %s jour et nuit (%s par jour)." % [mayor, main._usd(40.0 * era())])
	emp.refresh()


func blackmail() -> void:
	if dossier < 100.0 or relation in ["tenu"]:
		return
	dossier = 0.0
	if randf() < 0.8:
		relation = "tenu"
		marches = maxf(marches, 50.0)
		main.headline("LE MAIRE CHANGE D'AVIS", "Sans raison apparente, %s vient d'attribuer de juteux marchés publics à des entreprises de State Street et de muter trois capitaines de police trop zélés." % mayor)
	else:
		relation = "ennemi"
		emp.evidence = minf(100.0, float(emp.evidence) + 12.0)
		main.headline("LE MAIRE DÉNONCE UNE TENTATIVE DE CHANTAGE", "%s a tout avoué à sa femme et tout raconté à la presse. Il te déclare la guerre." % mayor)
	emp.refresh()


func hit_cost() -> float:
	return 2500.0 * era()


func hit() -> void:
	var free: Array = emp.men_at("libre")
	if free.size() < 2 or main.dirty_cash() < hit_cost():
		return
	main.pay_dirty(hit_cost())
	main.book("mairie", -hit_cost())
	var chance := clampf(0.45 + float(emp.power(free)) / 400.0, 0.3, 0.8)
	if randf() < chance:
		var old := mayor
		main.heat = minf(100.0, float(main.heat) + 40.0)
		emp.evidence = minf(100.0, float(emp.evidence) + 20.0)
		main.headline("LE MAIRE %s A DISPARU" % old.to_upper(), "Sa voiture a été retrouvée vide au bord du lac. La ville est sous le choc, le FBI débarque et une élection anticipée est convoquée. Personne n'a rien vu.")
		# élection anticipée : le conseil municipal nomme un intérimaire, puis on revote
		mayor = MACHINE[randi() % MACHINE.size()]
		mayor_type = "machine"
		relation = "neutre"
		marches = 0.0
		dossier = 0.0
		if campaign.is_empty() and election_i < ELECTIONS.size():
			campaign = {"machine": MACHINE[(election_i + 3) % MACHINE.size()], "reforme": REFORM[(election_i + 2) % REFORM.size()], "don_m": 0.0, "don_r": 0.0, "urnes": ""}
		main.show_banner("Intérim à la mairie : %s. Une campagne s'ouvre déjà." % mayor)
	else:
		relation = "ennemi"
		war_until = int(main.day) + 15
		main.heat = minf(100.0, float(main.heat) + 30.0)
		emp.evidence = minf(100.0, float(emp.evidence) + 25.0)
		var m: Dictionary = free[0]
		var atxt: String = emp._arrest(m, "la garde du maire")
		main.headline("ATTENTAT MANQUÉ CONTRE LE MAIRE", "%s s'en sort indemne et jure d'écraser la pègre de State Street. %s" % [mayor, atxt])
	emp.refresh()


# ------------------------------------------------------------------ fêtes

func _holidays_day() -> void:
	var now := int(main.cal_days)
	if last_cal < 0:
		last_cal = now
		return
	if main.day >= holiday_until and holiday != "":
		holiday = ""
		_deco_off()
	# un saut dans le temps (menu dev, chargement d'une vieille partie) ne déclenche aucune fête
	if now < last_cal or now - last_cal > 31:
		last_cal = now
		return
	# une seule fête à la fois : la plus récente tombée depuis hier (Noël et le réveillon peuvent tomber dans la même semaine)
	var y0 := int(main.cal_date()[0])
	var best := {}
	var best_d := -1
	for h in HOLIDAYS:
		for y in [y0 - 1, y0]:
			var hd := int(main.days_from_date(int(y), int(h["date"][0]), int(h["date"][1])))
			if hd > last_cal and hd <= now and hd > best_d:
				best = h
				best_d = hd
	if not best.is_empty() and String(best["id"]) != holiday:
		_start_holiday(best)
	last_cal = now


func _start_holiday(h: Dictionary) -> void:
	# retire l'effet de la fête précédente s'il court encore
	for m in main.mods.duplicate():
		if typeof(m) == TYPE_DICTIONARY and String(m.get("titre", "")).begins_with("Fête : "):
			main.mods.erase(m)
	holiday = String(h["id"])
	holiday_until = int(main.day) + int(h["jours"])
	main.mods.append({"titre": "Fête : %s" % h["nom"], "until": holiday_until, "effets": HOLIDAY_FX.duplicate()})
	main.headline(String(h["nom"]).to_upper() + " À CHICAGO", String(h["texte"]) + "\n\nAffluence au bar, les clients acceptent des prix plus hauts (+15 %), mais la pression monte 50 % plus vite.")


func _deco_on(h: Dictionary) -> void:
	_deco_off()
	if main.level0 == null:
		return
	deco = Node3D.new()
	main.level0.add_child(deco)
	var cols: Array = h["cols"]
	var x0: float = float(main.door_front.x) - 6.0
	# guirlande d'ampoules sur la façade de Joe's
	for i in 25:
		var m := StandardMaterial3D.new()
		var c: Color = cols[i % cols.size()]
		m.albedo_color = Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0))
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 2.5
		var b := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.07
		sm.height = 0.14
		b.mesh = sm
		b.material_override = m
		var t := i / 24.0
		b.position = Vector3(x0 + t * 12.0, 3.3 - sin(t * PI * 4.0) * 0.18, -0.95)
		deco.add_child(b)
	if String(h["id"]) == "noel":
		# un petit sapin devant la porte
		var green := StandardMaterial3D.new()
		green.albedo_color = Color(0.08, 0.3, 0.12)
		for k in 3:
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.02
			cm.bottom_radius = 0.6 - k * 0.15
			cm.height = 0.8
			cone.mesh = cm
			cone.material_override = green
			cone.position = Vector3(float(main.door_front.x) + 2.2, 0.6 + k * 0.45, 0.4)
			deco.add_child(cone)
	if String(h["id"]) == "juillet":
		var fl := Label3D.new()
		fl.text = "★ 4 JUILLET ★"
		fl.font_size = 60
		fl.pixel_size = 0.006
		fl.position = Vector3(float(main.door_front.x), 3.75, -0.9)
		fl.modulate = Color(2.2, 2.2, 2.4)
		deco.add_child(fl)


func _deco_off() -> void:
	if deco != null and is_instance_valid(deco):
		deco.queue_free()
	deco = null


# ------------------------------------------------------------------ l'onglet (dans « Politique »)

func tab(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("La mairie de Chicago", 18, GOLD))
	var rel_txt := {"neutre": "neutre", "allie": "ton allié (élu grâce à toi)", "corrompu": "corrompu (enveloppe chaque semaine)", "tenu": "tenu par le chantage", "ennemi": "ton ennemi juré"}
	c.add_child(main._lbl("Maire : %s (%s) · %s" % [mayor, "machine du parti" if mayor_type == "machine" else "réformateur", rel_txt.get(relation, relation)], 14, GREEN if friendly() else (RED if hostile() else CREAM)))
	var fx := "Effets : "
	if friendly():
		fx += "pression ×%s, lois plus faciles à faire voter." % str(heat_factor())
	elif hostile():
		fx += "pression ×%s, preuves fédérales +25 %%, lois plus difficiles à faire voter. Corromps-le, fais-le chanter ou fais élire quelqu'un d'autre." % str(heat_factor())
	else:
		fx += "aucun. Un maire « machine » accepte souvent une enveloppe ; un réformateur, rarement."
	c.add_child(main._wrap(fx, 12, MUTED, 1100))
	if marches > 0.0 and relation in ["allie", "tenu"]:
		c.add_child(main._lbl("Marchés publics : %s par jour (argent propre)." % main._usd(marches * era()), 13, GREEN))
	if election_i < ELECTIONS.size():
		var e: Array = ELECTIONS[election_i]
		c.add_child(main._lbl("Prochaine élection : %d/%d/%d" % [int(e[2]), int(e[1]), int(e[0])], 13, MUTED))
	# campagne
	if not campaign.is_empty():
		c.add_child(main._lbl("Campagne en cours : %s (machine) contre %s (réforme) · chances de la machine %d %%" % [campaign["machine"], campaign["reforme"], int(chance_machine() * 100)], 14, GOLD))
		c.add_child(main._lbl("Tes dons : %s à la machine, %s à la réforme." % [main._usd(float(campaign["don_m"])), main._usd(float(campaign["don_r"]))], 12, MUTED))
		for side in ["machine", "reforme"]:
			var sd: String = side
			var r := HBoxContainer.new()
			r.add_theme_constant_override("separation", 6)
			r.add_child(main._fixed(main._lbl(String(campaign[side]), 13, CREAM), 220))
			for amt in [500.0, 2000.0]:
				var a: float = amt
				var b = main._btn("Don %s (propre)" % main._usd(a * era()), func(): donate(sd, a), 12)
				b.disabled = main.money < a * era()
				r.add_child(b)
			var sb = main._btn_s("Le salir · %s" % main._usd(150.0 * era()), func(): smear(sd), 12)
			sb.disabled = bool(campaign.get("sali", false)) or main.dirty_cash() < 150.0 * era()
			r.add_child(sb)
			var ub = main._btn_s("Bourrer les urnes · %s (2 hommes)" % main._usd(500.0 * era()), func(): stuff_ballots(sd), 12)
			ub.disabled = String(campaign["urnes"]) != "" or main.dirty_cash() < 500.0 * era() or emp.men_at("libre").size() < 2
			r.add_child(ub)
			c.add_child(r)
	# le maire en place
	c.add_child(main._lbl("S'occuper du maire en place", 15, GOLD))
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 6)
	var bb = main._btn_s("Corrompre · %s (%s)" % [main._usd(bribe_cost()), "il acceptera sûrement" if mayor_type == "machine" else "un réformateur refusera sans doute"], bribe, 12)
	bb.disabled = relation in ["allie", "corrompu", "tenu"] or main.dirty_cash() < bribe_cost()
	r2.add_child(bb)
	c.add_child(r2)
	var r3 := HBoxContainer.new()
	r3.add_theme_constant_override("separation", 6)
	if dossier < 100.0:
		var fb = main._btn(("Filature en cours… dossier %d %%" % int(dossier)) if filature else ("Faire suivre le maire (dossier %d %%) · %s/jour" % [int(dossier), main._usd(40.0 * era())]), start_filature, 12)
		fb.disabled = filature or emp.men_at("libre").is_empty() or relation == "tenu"
		r3.add_child(fb)
	else:
		var cb = main._btn("Le faire chanter (dossier complet) : 80 % de réussite", blackmail, 12)
		cb.disabled = relation == "tenu"
		r3.add_child(cb)
	c.add_child(r3)
	var r4 := HBoxContainer.new()
	var hb = main._btn_s("Le faire disparaître · %s (2 hommes libres) : énorme pression, FBI, élection anticipée" % main._usd(hit_cost()), hit, 12)
	hb.disabled = emp.men_at("libre").size() < 2 or main.dirty_cash() < hit_cost()
	r4.add_child(hb)
	c.add_child(r4)
	if holiday != "":
		c.add_child(main._lbl("🎉 C'est la fête en ville : affluence au bar, mais la police patrouille.", 13, GOLD))


func save_data() -> Dictionary:
	return {"mayor": mayor, "type": mayor_type, "rel": relation, "env": envelope_due, "dossier": dossier, "fil": filature, "ei": election_i,
		"camp": campaign, "marches": marches, "war": war_until, "last_cal": last_cal, "hol": holiday, "hol_until": holiday_until}


func load_data(d: Dictionary) -> void:
	mayor = String(d.get("mayor", MACHINE[0]))
	mayor_type = String(d.get("type", "machine"))
	relation = String(d.get("rel", "neutre"))
	envelope_due = int(d.get("env", 0))
	dossier = float(d.get("dossier", 0.0))
	filature = bool(d.get("fil", false))
	election_i = int(d.get("ei", 0))
	var cp = d.get("camp", {})
	campaign = cp if typeof(cp) == TYPE_DICTIONARY else {}
	marches = float(d.get("marches", 0.0))
	war_until = int(d.get("war", 0))
	last_cal = int(d.get("last_cal", -1))
	holiday = String(d.get("hol", ""))
	holiday_until = int(d.get("hol_until", 0))
	if not d.has("ei"):
		_skip_past_elections()
	_deco_off()
