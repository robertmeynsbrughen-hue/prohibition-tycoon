extends Node
## Les années 60 (1960-1969), toujours dans la même partie : l'élection Kennedy, la croisade de Robert Kennedy,
## les audiences Valachi, le fonds de pension des camionneurs, les Bahamas, O'Hare… Acte VII de la campagne.

const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)
const START := [1960, 1, 1]

# niveau : 1 = facile et peu payant … 3 = gros risque, gros gain ; heat = pression / jour ; fbi = preuves / jour
const ACTIVITIES := {
	"pension":    {"nom": "Prêts du fonds de pension des camionneurs", "niveau": 3, "jour": 1400.0, "heat": 0.0, "fbi": 1.2, "info": "Des millions de dollars de retraites ouvrières prêtés à tes casinos et à tes hôtels, à des taux d'ami. Robert Kennedy en a fait une affaire personnelle."},
	"ordures":    {"nom": "Ramassage des ordures de la ville", "niveau": 2, "jour": 600.0, "heat": 0.2, "fbi": 0.4, "info": "Contrats municipaux, tournées « réparties » entre amis et camions qui ne passent jamais chez les mauvais payeurs."},
	"distrib":    {"nom": "Distributeurs automatiques (cigarettes, sodas)", "niveau": 1, "jour": 260.0, "heat": 0.0, "fbi": 0.0, "legal": true, "info": "Dans chaque bar, chaque usine, chaque gare : des pièces de monnaie par millions, parfaitement légales."},
	"paris_tel":  {"nom": "Paris sportifs par téléphone", "niveau": 2, "jour": 650.0, "heat": 0.5, "fbi": 1.0, "info": "Base-ball, football, boxe : les bookmakers prennent les paris par téléphone, d'un État à l'autre. Interdit par le Wire Act de 1961."},
	"ohare":      {"nom": "Vols de fret à l'aéroport O'Hare", "niveau": 2, "jour": 700.0, "heat": 0.6, "fbi": 0.8, "annee": [1963, 3, 23], "info": "Le nouvel aéroport de Chicago voit passer des fourrures, des montres et des cigarettes. Certaines caisses n'arrivent jamais."},
	"autoroutes": {"nom": "Marchés des autoroutes inter-États", "niveau": 3, "jour": 1000.0, "heat": 0.0, "fbi": 0.6, "legal": true, "info": "Le béton coule à flots : entreprises amies, devis gonflés et syndicats du bâtiment au garde-à-vous."},
	"bahamas":    {"nom": "Casinos des Bahamas (Freeport)", "niveau": 3, "jour": 1200.0, "heat": 0.0, "fbi": 0.4, "annee": [1963, 1, 1], "info": "Après Cuba, la pègre cherche une nouvelle île : les Bahamas ouvrent leurs premiers casinos."},
	"clubs":      {"nom": "Discothèques et clubs de nuit", "niveau": 1, "jour": 450.0, "heat": 0.1, "fbi": 0.0, "legal": true, "annee": [1964, 6, 1], "info": "Twist, puis la vague anglaise : la jeunesse danse jusqu'à l'aube, et le bar rapporte."},
	"junkets":    {"nom": "Voyages de joueurs vers Las Vegas (« junkets »)", "niveau": 2, "jour": 550.0, "heat": 0.1, "fbi": 0.5, "info": "Des avions entiers de gros joueurs, logés et nourris : ils perdent au casino ce qu'ils doivent ensuite… à tes prêteurs."},
}

const EVENTS := [
	{"id": "jfk", "date": [1960, 11, 8], "titre": "Kennedy élu président, de justesse", "texte": "L'Illinois a basculé de quelques milliers de voix. Dans certains bureaux de Chicago, les morts eux-mêmes auraient voté."},
	{"id": "rfk", "date": [1961, 1, 20], "titre": "Robert Kennedy nommé ministre de la Justice", "texte": "Le frère du président déclare la guerre au crime organisé : écoutes, procureurs spéciaux, liste noire de parrains."},
	{"id": "cochons", "date": [1961, 4, 17], "titre": "Débarquement manqué dans la baie des Cochons", "texte": "La CIA voulait reprendre Cuba. Certains disent qu'elle avait demandé l'aide de la pègre pour éliminer Castro."},
	{"id": "valachi", "date": [1963, 9, 27], "titre": "Joe Valachi parle devant le Sénat", "texte": "Un ancien soldat de la Mafia révèle tout à la télévision : la « Cosa Nostra », ses familles, sa Commission. Le secret est fini."},
	{"id": "dallas", "date": [1963, 11, 22], "titre": "Le président Kennedy assassiné à Dallas", "texte": "L'Amérique est en deuil. À Washington, Robert Kennedy perd son pouvoir… et sa croisade s'essouffle."},
	{"id": "beatles", "date": [1964, 2, 9], "titre": "Les Beatles à la télévision américaine", "texte": "Soixante-treize millions de téléspectateurs. Les juke-box et les clubs ne jouent plus que ça."},
	{"id": "dnc", "date": [1968, 8, 26], "titre": "Émeutes pendant la convention démocrate de Chicago", "texte": "Matraques, gaz lacrymogènes et caméras du monde entier : la ville est sous tension, la police sur les dents."},
	{"id": "lune", "date": [1969, 7, 20], "titre": "Un homme marche sur la Lune", "texte": "Tout le pays est devant la télévision. Les bars sont pleins."},
]

var main
var emp
var owned := {}
var seen: Array = []
var kennedy_help := false       # tes hommes ont « aidé » à l'élection de 1960
var rfk_until := 0              # croisade de Robert Kennedy (journée de jeu)
var cia_until := 0              # protection discrète de la CIA
var beatles := false
var today := 0.0


func setup(m, e) -> void:
	main = m
	emp = e


func _d(a: Array) -> bool:
	return main._after(int(a[0]), int(a[1]), int(a[2]))


func on() -> bool:
	return _d(START)


func _era() -> float:
	return float(main.era_price_mult())


func price(id: String) -> float:
	return float(ACTIVITIES[id]["jour"]) * 12.0


func available(id: String) -> bool:
	var d: Dictionary = ACTIVITIES[id]
	if not on():
		return false
	if d.has("annee") and not _d(d["annee"]):
		return false
	return true


func daily(id: String) -> float:
	var g := float(ACTIVITIES[id]["jour"])
	if (id == "clubs" or id == "distrib") and beatles:
		g *= 1.4
	if main.day < rfk_until and not bool(ACTIVITIES[id].get("legal", false)):
		g *= 0.8
	return g


func fbi_mult() -> float:
	var m := 1.0
	if main.day < rfk_until:
		m *= 1.5
	if main.day < cia_until:
		m *= 0.5
	return m


func buy(id: String) -> void:
	var legal := bool(ACTIVITIES[id].get("legal", false))
	if owned.has(id) or not available(id) or (main.money if legal else main.dirty_cash()) < price(id):
		return
	if legal:
		main.money -= price(id)
	else:
		main.pay_dirty(price(id))
	owned[id] = true
	main.xp_gain("investissement")
	main.play_sfx("cash", -6.0)
	main.show_banner("Nouvelle affaire : %s (+%s par jour)." % [ACTIVITIES[id]["nom"], main._usd(daily(id))])
	emp.refresh()


func sell(id: String) -> void:
	if not owned.has(id):
		return
	owned.erase(id)
	main.money += price(id) * 0.4
	emp.refresh()


func on_day() -> String:
	_events()
	today = 0.0
	if owned.is_empty():
		return ""
	var dirty := 0.0
	var clean := 0.0
	for id in owned.keys():
		if not available(id):
			continue
		var d: Dictionary = ACTIVITIES[id]
		var g := daily(id) * randf_range(0.8, 1.2)
		if bool(d.get("legal", false)):
			clean += g
		else:
			dirty += g
		main.heat = minf(100.0, float(main.heat) + float(d["heat"]) * float(main.heat_mult()))
		var ev := float(d["fbi"]) * fbi_mult()
		if ev > 0.0:
			emp.evidence = minf(100.0, float(emp.evidence) + ev * float(main.traf.evidence_mult()))
	today = dirty + clean
	if today > 0.0:
		main.money += today
		main.book("annees60", today)
	if dirty > 0.0:
		emp.dirty_income(dirty)
	return "affaires des années 60 %s" % main._usd(today) if today > 0.0 else ""


func _events() -> void:
	for ev in EVENTS:
		var id := String(ev["id"])
		if seen.has(id) or not _d(ev["date"]):
			continue
		seen.append(id)
		var dt: Array = ev["date"]
		var recent: bool = int(main.cal_days) - int(main.days_from_date(int(dt[0]), int(dt[1]), int(dt[2]))) < 120
		var extra := ""
		match id:
			"jfk":
				if recent and not main.ui["dialog"].visible:
					var cost := snappedf(5000.0 * _era(), 10.0)
					main._event_dialog("Le soir de l'élection", "Le vieux Joe Kennedy t'a fait passer un message : l'Illinois se joue à quelques milliers de voix, et Chicago peut faire la différence.\n\nTu peux « aider » (%s en argent sale : électeurs payés, urnes bourrées, morts qui votent) en espérant un président reconnaissant… ou rester en dehors." % main._usd(cost), [
						["Faire voter Chicago · %s" % main._usd(cost), _jfk.bind(true, cost)],
						["Rester en dehors", _jfk.bind(false, cost)]])
			"rfk":
				rfk_until = int(main.day) + 25
				emp.evidence = minf(100.0, float(emp.evidence) + 10.0)
				extra = "\n\nPendant sa croisade : preuves ×1,5 sur les affaires des années 60, revenus illégaux −20 %."
				if kennedy_help:
					main.heat = minf(100.0, float(main.heat) + 20.0)
					extra += "\n\nTu as aidé son frère à gagner… et il te remercie en te mettant en tête de sa liste. Trahison !"
			"cochons":
				if recent and not main.ui["dialog"].visible and emp.men_at("libre").size() >= 2:
					main._event_dialog("Un homme de la CIA au bar", "Un certain « Mr. Bissell » veut des hommes de confiance pour une opération à Cuba. Il ne promet rien… sauf que le FBI regardera ailleurs pendant un moment.", [
						["Prêter deux hommes à la CIA", _cia.bind(true)],
						["Refuser poliment", _cia.bind(false)]])
			"valachi":
				var hit := 15.0 if (main.dyn != null and String(main.dyn.commission) == "membre") else 6.0
				emp.evidence = minf(100.0, float(emp.evidence) + hit)
				extra = "\n\nLe nom de ta famille est cité : preuves +%d." % int(hit)
			"dallas":
				rfk_until = 0
				extra = "\n\nLa croisade de Robert Kennedy s'arrête : la pression fédérale retombe."
			"beatles":
				beatles = true
				extra = "\n\nDistributeurs et clubs : revenus +40 %."
			"dnc":
				main.heat = minf(100.0, float(main.heat) + 20.0)
				main.mods.append({"titre": "Émeutes à Chicago", "until": int(main.day) + 2, "effets": {"clients": 0.7, "heat": 1.3}})
				extra = "\n\nDeux jours difficiles : moins de clients, police nerveuse."
			"lune":
				main.mods.append({"titre": "Les premiers pas sur la Lune", "until": int(main.day) + 1, "effets": {"clients": 1.4}})
		if recent:
			main.headline(String(ev["titre"]).to_upper(), String(ev["texte"]) + extra)


func _jfk(help: bool, cost: float) -> void:
	if help and main.dirty_cash() >= cost:
		main.pay_dirty(cost)
		kennedy_help = true
		emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
		main.show_banner("Les bureaux de vote du West Side ont voté comme un seul homme. Le nouveau président te doit une faveur… en principe.")
	else:
		main.show_banner("Tu laisses les politiciens se débrouiller entre eux.")


func _cia(yes: bool) -> void:
	if yes:
		cia_until = int(main.day) + 30
		emp.evidence = maxf(0.0, float(emp.evidence) - 10.0)
		main.show_banner("Deux de tes hommes partent « en vacances » en Floride. Le FBI, curieusement, se calme (preuves −10, puis ×0,5 pendant un mois).")
	else:
		main.show_banner("Tu ne te mêles pas des affaires de Washington.")


func tab(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Les affaires des années 60 (dès 1960)", 18, GOLD))
	if not on():
		c.add_child(main._wrap("Les années 60 arrivent : le fonds de pension des camionneurs, les paris par téléphone, l'aéroport O'Hare, les Bahamas… et les frères Kennedy.", 12, MUTED))
		return
	var notes := []
	if main.day < rfk_until:
		notes.append("Robert Kennedy mène sa croisade")
	if main.day < cia_until:
		notes.append("la CIA te couvre")
	if beatles:
		notes.append("les Beatles font tourner les juke-box")
	c.add_child(main._wrap("Hier : %s.%s" % [main._usd(today), ("  " + ", ".join(notes).capitalize() + ".") if not notes.is_empty() else ""], 12, MUTED))
	for id in ACTIVITIES:
		var aid: String = id
		var d: Dictionary = ACTIVITIES[id]
		if not owned.has(id) and not available(id) and not main.empire.show_all():
			continue                               # menu simplifié : pas encore ouverte, ou terminée
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		var lb = main._lbl(("✓ " if owned.has(id) else "") + String(d["nom"]), 14, GREEN if owned.has(id) else CREAM)
		lb.custom_minimum_size.x = 330
		r.add_child(lb)
		var tags := "+%s/j" % main._usd(daily(id))
		tags += " · légal" if bool(d.get("legal", false)) else " · pression %s · preuves %s" % [str(d["heat"]), str(d["fbi"])]
		var tl = main._lbl(tags, 12, MUTED)
		tl.custom_minimum_size.x = 260
		r.add_child(tl)
		if owned.has(id):
			r.add_child(main._btn("Revendre · +%s" % main._usd(price(id) * 0.4), func(): sell(aid), 12))
		elif not available(id):
			r.add_child(main._lbl("🔒 dès %d" % int(d["annee"][0]) if d.has("annee") else "fermé", 12, MUTED))
		else:
			var lg := bool(d.get("legal", false))
			var b = main._btn("Investir · %s %s" % [main._usd(price(id)), "(propre)" if lg else "(sale)"], func(): buy(aid), 12)
			b.disabled = (main.money if lg else main.dirty_cash()) < price(id)
			r.add_child(b)
		c.add_child(r)
		c.add_child(main._wrap("      " + String(d["info"]), 11, MUTED))


func save_data() -> Dictionary:
	return {"owned": owned.keys(), "seen": seen, "help": kennedy_help, "rfk": rfk_until, "cia": cia_until, "beatles": beatles}


func load_data(d: Dictionary) -> void:
	owned = {}
	for k in d.get("owned", []):
		if ACTIVITIES.has(String(k)):
			owned[String(k)] = true
	seen = []
	for e in d.get("seen", []):
		seen.append(String(e))
	kennedy_help = bool(d.get("help", false))
	rfk_until = int(d.get("rfk", 0))
	cia_until = int(d.get("cia", 0))
	beatles = bool(d.get("beatles", false))
