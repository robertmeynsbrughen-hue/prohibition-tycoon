extends Node
## La dynastie : la famille du boss (mariage, enfants, héritier, menaces), la Commission des parrains, et la voie de la respectabilité.

const E := preload("res://scripts/empire_data.gd")
const D := preload("res://scripts/data.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const BRIDES := ["Rosa Delvecchio", "Maggie O'Connell", "Helen Kowalski", "Clara Weiss", "Lucille Moreau", "Dorothy Hayes", "Anna Lindqvist", "Teresa Russo"]
const KIDS_M := ["Vincent", "Tommy", "Sal", "Michael", "Frankie", "Joey", "Eddie", "Nick"]
const KIDS_F := ["Connie", "Mary", "Rosie", "Grace", "Betty", "Lucia", "Ruth", "Kay"]
const PROPOSALS := [
	{"titre": "Une cotisation pour les avocats de la Commission", "oui": "Chaque famille verse 500 $ : les procès de tous les membres sont mieux défendus (+10 %).", "non": "Les familles gardent leur argent."},
	{"titre": "Interdire les mitraillages en pleine rue", "oui": "Plus de mitraillages entre membres : la presse se calme (pression −10 pour tous).", "non": "Chacun règle ses comptes comme il l'entend."},
	{"titre": "Partager les machines à sous de l'Indiana", "oui": "Chaque membre reçoit une part : +80 $ par jour pendant un mois.", "non": "Le marché reste à qui le prend."},
	{"titre": "Mettre un contrat sur un indic qui parle aux fédéraux", "oui": "L'indic disparaît : le dossier fédéral de chaque membre baisse de 15.", "non": "Trop risqué : on le laisse filer."},
]

var main
var emp
# la famille
var wife := ""
var wife_from := ""             # rival dont elle est la fille (mariage arrangé), sinon ""
var kids: Array = []            # {nom, ne (année), garcon}
var family_guard := false
var kidnapped := false
var next_birth := 0
# la Commission
var commission := ""            # "" : pas invité ; "invite" ; "membre" ; "refus" ; "exclu"
var strikes := 0
var green_light := {}           # rival -> jour limite du feu vert
var next_meeting := 0
var commission_bonus_until := 0
var chef := false               # le boss préside la Commission : plus d'exclusion possible, mais Kane et la police s'acharnent
const CHEF_PRIX := 15000.0
var excl_day := 0               # jour de l'exclusion (0 : ancienne sauvegarde, réintégration possible tout de suite)
var readmits := 0               # réintégrations déjà obtenues : le tribut double à chaque fois
const READMIT_WAIT := 14        # jours de pénitence avant de pouvoir demander la réintégration
var jury_bonus := 0.0
# la respectabilité
var retired := false
var generation := 0             # nombre de successions (0 : le fondateur)
var boss_born := 1895           # le fondateur a 35 ans en 1930
var testament := {}             # {heir, consig, jour}
var judge_photos := false
var judge_enemy := false
var judge_done := false
const JUDGE := "Harold T. Whitfield"
var next_dinner := 0
const HOTELIERS := [["Conrad Whitmore", "les hôtels Whitmore"], ["Ernest Byfield", "le Sherman House et l'Ambassador"], ["Arnold Kirkeby", "une chaîne d'hôtels de luxe"], ["Victor Palmieri", "les grands hôtels du lac"]]


func setup(m, e) -> void:
	main = m
	emp = e


func _era() -> float:
	return float(main.era_price_mult())


func _year() -> int:
	return int(main.cal_date()[0])


# ================================================================== LA FAMILLE

func married() -> bool:
	return wife != ""


func heir() -> Dictionary:
	for k in kids:
		if bool(k["garcon"]) and _year() - int(k["ne"]) >= 18:
			return k
	for k2 in kids:
		if _year() - int(k2["ne"]) >= 18:
			return k2
	return {}


func marry_local() -> void:
	var cost := 500.0 * _era()
	if married() or main.money < cost:
		return
	main.money -= cost
	main.book("divers", -cost)
	wife = BRIDES[randi() % BRIDES.size()]
	wife_from = ""
	next_birth = int(main.day) + randi_range(15, 30)
	for m in emp.men:
		m["loyaute"] = minf(100.0, float(m["loyaute"]) + 6.0)
	main.reputation = minf(1.5, float(main.reputation) + 0.03)
	main.headline("MARIAGE À L'ÉGLISE SAINT-PIERRE", "%s a épousé %s devant tout le quartier. Trois orchestres, deux cents invités et une pièce montée de six étages." % [emp.boss_name(), wife])
	emp.refresh()


func marry_alliance(r: String) -> void:
	var cost := 1500.0 * _era()
	if married() or main.dirty_cash() < cost or not emp.rivals.has(r) or not emp.rivals[r]["alive"] or main.pol.at_war(r):
		return
	main.pay_dirty(cost)
	main.book("divers", -cost)
	var surname: String = String(main.empire.boss_of(r)).split(" ")[String(main.empire.boss_of(r)).split(" ").size() - 1]
	wife = "%s %s" % [["Gina", "Bridget", "Maria", "Sophie", "Irena"][randi() % 5], surname]
	wife_from = r
	next_birth = int(main.day) + randi_range(15, 30)
	main.pol.rel[r]["etat"] = "famille"
	main.pol.rel[r]["opinion"] = 80.0
	emp.rivals[r]["rancune"] = 0.0
	main.headline("LES DEUX FAMILLES S'UNISSENT", "Le mariage de %s avec %s, fille de %s, scelle une alliance que toute la pègre de %s commente à voix basse." % [emp.boss_name(), wife, main.empire.boss_of(r), E.CITIES[emp.rival_city(r)]["nom"]])
	emp.refresh()


func betrayal_check(r: String) -> void:
	# attaquer la famille de son épouse : le scandale
	if wife_from != "" and r == wife_from:
		main.show_banner("Tu as attaqué la famille de ta propre femme ! %s fait ses valises, et tes hommes n'en reviennent pas." % wife)
		wife = ""
		wife_from = ""
		main.pol.rel[r]["etat"] = "guerre"
		main.pol.rel[r]["until"] = int(main.day) + 30
		for m in emp.men:
			m["loyaute"] = maxf(0.0, float(m["loyaute"]) - 15.0)


func buy_family_guard() -> void:
	var cost := 400.0 * _era()
	if family_guard or main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	family_guard = true
	main.show_banner("Deux gardes du corps veillent désormais sur ta famille, jour et nuit (20 $ par jour).")
	emp.refresh()


func try_kidnap(r: String) -> bool:
	# appelé lors d'une vendetta : la famille du boss peut être visée
	if not married() or family_guard or kidnapped or randf() > 0.35 or (main.mnr != null and bool(main.mnr.owned)):
		return false
	kidnapped = true
	var ransom := 2000.0 * _era()
	var rn: String = E.RIVALS[r]["nom"]
	main._event_dialog("Enlèvement", "%s a été enlevée à la sortie de la messe par des hommes de %s. Un mot attend sur le comptoir : %s en billets usagés, ou tu ne la reverras pas." % [wife, rn, main._usd(ransom)], [
		["Payer la rançon · %s" % main._usd(ransom), func(): _kidnap_answer(r, 0, ransom)],
		["Envoyer tes hommes la libérer (%d %%)" % int(_rescue_chance() * 100), func(): _kidnap_answer(r, 1, ransom)]])
	return true


func _rescue_chance() -> float:
	return clampf(0.3 + float(emp.power(emp.men_at("libre"))) / 80.0, 0.2, 0.9)


func _kidnap_answer(r: String, ch: int, ransom: float) -> void:
	kidnapped = false
	if ch == 0:
		main.pay_dirty_first(ransom)
		main.book("divers", -ransom)
		main.show_banner("%s est rentrée saine et sauve. La rançon a disparu dans les poches de %s." % [wife, E.RIVALS[r]["nom"]])
		return
	if randf() < _rescue_chance():
		emp.rivals[r]["men"] = maxf(0.0, float(emp.rivals[r]["men"]) - 3.0)
		emp.man_xp(emp.men_at("libre"), 5)
		main.headline("UNE ÉPOUSE ENLEVÉE LIBÉRÉE EN PLEINE NUIT", "Fusillade dans un entrepôt de %s : des hommes « non identifiés » ont libéré %s. Trois ravisseurs n'ont pas survécu." % [E.CITIES[emp.rival_city(r)]["nom"], wife])
	else:
		main.pay_dirty_first(ransom)
		main.book("divers", -ransom)
		main.show_banner("L'assaut a échoué : il a fallu payer quand même. %s est rentrée, mais elle ne te le pardonnera pas de sitôt." % wife)
		for m in emp.men_at("libre"):
			if randf() < 0.3:
				emp._casualty(m, "pendant la libération ratée")
	emp.update_guards()


func _family_day() -> String:
	if not married():
		return ""
	var out := ""
	if family_guard:
		main.money -= 20.0 * _era()
		main.book("hommes", -20.0 * _era())
	for m in emp.men:
		m["loyaute"] = minf(100.0, float(m["loyaute"]) + 0.15)
	if int(main.day) >= next_birth and kids.size() < 5:
		next_birth = int(main.day) + randi_range(30, 60)
		if randf() < 0.6:
			var boy := randf() < 0.5
			var nm: String = (KIDS_M if boy else KIDS_F)[randi() % 8]
			kids.append({"nom": nm, "ne": _year(), "ne_j": int(main.cal_days), "garcon": boy})
			out = "naissance de %s" % nm
			main.headline("UN HEUREUX ÉVÉNEMENT CHEZ LE PATRON DE JOE'S", "%s et %s annoncent la naissance de %s. Le quartier a reçu des cigares… et des enveloppes." % [emp.boss_name(), wife, nm])
	return out


func succession(reason := "prison") -> bool:
	# à la perpétuité du boss (ou à sa mort) : un héritier majeur reprend la famille au lieu de la fin de partie
	var h := heir()
	if not testament.is_empty():
		var hk := _kid(String(testament["heir"]))
		if not hk.is_empty() and _year() - int(hk["ne"]) >= 18:
			h = hk
	if h.is_empty():
		return false
	var prof: Dictionary = emp.boss_profile().duplicate()
	prof["prenom"] = h["nom"]
	prof["surnom"] = ["le Fils", "Junior", "l'Héritier"][randi() % 3] if bool(h["garcon"]) else "la Fille"
	emp.boss["profil"] = prof
	emp.boss["prison"] = 0
	emp.convictions = 0
	var old_lvl := int(emp.level)
	emp.level = mini(old_lvl, maxi(1, int(old_lvl / 2)) + int(emp.heir_points))
	if int(emp.heir_points) > 0:
		for m in emp.men:
			m["loyaute"] = minf(100.0, float(m["loyaute"]) + 3.0 * int(emp.heir_points))
		main.show_banner("%d point(s) de formation : l'héritier garde %d niveau(x) de plus, et les hommes le respectent déjà." % [int(emp.heir_points), int(emp.level) - maxi(1, int(old_lvl / 2))])
		emp.heir_points = 0
	kids.erase(h)
	generation += 1
	boss_born = int(h["ne"])
	# le lieutenant désigné devient consigliere
	var cr := String(testament.get("consig", ""))
	if cr != "" and cr != "consigliere" and main.pol.lts.has(cr):
		main.pol.lts["consigliere"] = main.pol.lts[cr]
		main.pol.lts.erase(cr)
	testament = {}
	for k in kids:
		k["rancoeur"] = float(k.get("rancoeur", 0.0)) * 0.5
	main.refresh_boss_figure()
	if reason == "mort":
		main.headline("LE PARRAIN EST MORT", "Des milliers de personnes ont suivi le cortège. %s reprend les affaires de la famille. « Rien ne change », assure-t-on à Maxwell Street." % emp.boss_name())
		main._event_dialog("Succession", "Le vieux patron s'est éteint dans son lit, entouré des siens. %s prend la tête des affaires (niveau du boss divisé par deux)." % emp.boss_name(), [["Longue vie au nouveau patron", func(): pass]])
	else:
		main.headline("LE FILS PREND LA RELÈVE", "Pendant que son père part pour Alcatraz, %s reprend les affaires de la famille. « Rien ne change », assure-t-on à Maxwell Street." % emp.boss_name())
		main._event_dialog("Succession", "Le boss finit ses jours à Alcatraz, mais la famille survit : %s prend la tête des affaires (niveau du boss divisé par deux, casier vierge)." % emp.boss_name(), [["Longue vie au nouveau patron", func(): pass]])
	return true


# ================================================================== LES SOIRÉES AU MANOIR

func manor() -> String:
	for id in ["lakeforest", "palmbeach"]:
		if emp.collection.has(id):
			return String(E.COLLECTION[id]["nom"])
	return ""


func dinner_cost() -> float:
	return snappedf(500.0 * _era(), 10.0)


func can_dinner() -> bool:
	return manor() != "" and int(main.day) >= next_dinner and main.money >= dinner_cost()


func _dinner_pay() -> void:
	main.money -= dinner_cost()
	main.book("evenements", -dinner_cost())
	next_dinner = int(main.day) + 30


func dinner_hotel() -> void:
	if not can_dinner() or not main.brand.active():
		return
	_dinner_pay()
	var h: Array = HOTELIERS[randi() % HOTELIERS.size()]
	var o: Dictionary = main.brand.add_hotel_offer("%s (%s)" % [h[0], h[1]])
	var sp := String(o["sp"])
	var stock := int(main.wh_bottles.get(sp, 0)) + int(main.verres.get(sp, 0)) / 10
	main.headline("DÎNER AUX CHANDELLES À %s" % manor().to_upper(), "Le propriétaire de %s était l'invité d'honneur du patron de Joe's. On dit que %s pourrait bientôt couler dans tous leurs bars." % [h[1], main.brand.brand_name])
	main._event_dialog("L'hôtelier est conquis", "Entre la poire et le fromage, %s te propose un gros contrat pour %s : %d bouteilles de %s par jour pendant 20 jours, à %s la bouteille (25 %% au-dessus du prix normal).\n\nL'offre t'attend 10 jours dans le Bureau (onglet de la marque). Attention : il faut que ta distillerie suive. Tu as %d bouteilles de %s en stock aujourd'hui, et chaque livraison ratée coûte une pénalité (3 ratés : il rompt)." % [h[0], main.brand.brand_name, int(o["qte"]), String(D.SPIRIT_NAME[sp]).to_lower(), main._usd(float(o["prix"])), stock, String(D.SPIRIT_NAME[sp]).to_lower()], [["Voir l'offre", func(): main.open_office("marque")], ["Plus tard", func(): pass]])
	emp.refresh()


func dinner_rival(r: String) -> void:
	if not can_dinner() or not main.pol.rel.has(r):
		return
	_dinner_pay()
	var op: float = main.pol.eff_opinion(r)
	var chance := clampf(0.45 + op / 150.0 + (0.1 if chef else 0.0), 0.1, 0.95)
	var rn: String = E.RIVALS[r]["nom"]
	var boss_r: String = main.empire.boss_of(r)
	if randf() < chance:
		main.pol.rel[r]["etat"] = "treve"
		main.pol.rel[r]["until"] = int(main.day) + 40
		main.pol.rel[r]["contre"] = ""
		main.pol.rel[r]["opinion"] = minf(100.0, float(main.pol.rel[r]["opinion"]) + 15.0)
		emp.rivals[r]["rancune"] = maxf(0.0, float(emp.rivals[r].get("rancune", 0.0)) - 30.0)
		main.headline("DEUX PARRAINS À LA MÊME TABLE", "%s a été aperçu au manoir du patron de Joe's. Les deux hommes auraient trinqué « à la paix des affaires »." % boss_r)
		main._event_dialog("La paix des affaires", "%s accepte une trêve de 40 jours. Ni attaques ni braquages entre vous, et tes camions peuvent livrer tes bars dans ses quartiers sans craindre d'embuscade." % boss_r, [["À la paix", func(): pass]])
	else:
		main.pol.rel[r]["opinion"] = minf(100.0, float(main.pol.rel[r]["opinion"]) + 5.0)
		main.show_banner("%s a apprécié le dîner (opinion +5)… mais refuse de signer quoi que ce soit avec toi." % boss_r)
	emp.refresh()


func _dinner_rivals() -> Array:
	var out := []
	for r in emp.rivals:
		if emp.rivals[r]["alive"] and emp.rival_known(r) and main.pol.rel.has(r) and not main.pol.at_peace(r):
			out.append(r)
	return out


func tab_dinner(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🕯 Soirée au manoir", 18, GOLD))
	if manor() == "":
		c.add_child(main._wrap("Avec le manoir de Lake Forest (ou le domaine de Palm Beach), tu pourras recevoir à dîner une fois par mois et choisir qui mettre à ta table : un hôtelier qui veut ta marque, ou un parrain rival avec qui négocier une trêve.", 12, MUTED))
		return
	if int(main.day) < next_dinner:
		c.add_child(main._lbl("Prochain dîner possible le jour %d." % next_dinner, 13, MUTED))
		return
	c.add_child(main._wrap("Un dîner coûte %s (argent propre). Choisis ton invité d'honneur selon l'état de tes affaires, pas selon son prestige." % main._usd(dinner_cost()), 12, MUTED))
	# l'hôtelier : un débouché que la distillerie devra servir
	var hb = main._btn("Inviter un grand hôtelier : gros contrat pour %s" % (main.brand.brand_name if main.brand.active() else "ta marque"), dinner_hotel, 13)
	hb.disabled = not main.brand.active() or main.money < dinner_cost()
	c.add_child(hb)
	if not main.brand.active():
		c.add_child(main._lbl("Il faut une marque légale (après l'abrogation, Bureau → Marque).", 12, MUTED))
	else:
		var prod := []
		for sp in ["bourbon", "whisky", "gin", "rhum"]:
			prod.append("%s %d" % [String(D.SPIRIT_NAME[sp]).to_lower(), int(main.wh_bottles.get(sp, 0)) + int(main.verres.get(sp, 0)) / 10])
		c.add_child(main._wrap("Il voudra 12 à 20 bouteilles par jour pendant 20 jours. Ton stock : %s. Contrats en cours : %d." % [", ".join(prod), main.brand.contracts.size()], 12, CREAM))
	# le parrain rival : une trêve pour sécuriser les livraisons
	for r in _dinner_rivals():
		var rr: String = r
		var nb := 0
		for k in emp.bars():
			if String(emp.districts[k]["owner"]) == r:
				nb += 1
		var ch := int(clampf(0.45 + float(main.pol.eff_opinion(r)) / 150.0 + (0.1 if chef else 0.0), 0.1, 0.95) * 100)
		var info := "%s%s" % [("en guerre avec toi" if main.pol.at_war(r) else "opinion %d" % int(main.pol.eff_opinion(r))), (", %d de tes bars dans ses quartiers" % nb) if nb > 0 else ""]
		var rb = main._btn("Inviter %s (%s) : trêve de 40 jours (%d %%) · %s" % [main.empire.boss_of(r), E.RIVALS[r]["nom"], ch, info], func(): dinner_rival(rr), 12)
		rb.disabled = main.money < dinner_cost()
		c.add_child(rb)


# ================================================================== LA COMMISSION

func members() -> Array:
	var out := []
	for r in emp.rivals:
		if emp.rivals[r]["alive"] and emp.rival_known(r):
			out.append(r)
	return out


func _commission_day() -> void:
	if commission == "" and _year() >= 1931 and emp.owned().size() >= 5 and not main.ui["dialog"].visible:
		commission = "invite"
		main._event_dialog("Une invitation à Atlantic City", "Les plus grands parrains du pays fondent une Commission pour se partager l'Amérique sans se faire la guerre. On te propose un siège autour de la table.\n\nDroit d'entrée : %s. Ensuite : une cotisation de %s par mois, une réunion tous les 30 jours… et l'interdiction d'attaquer un membre sans le feu vert des autres." % [main._usd(2000.0 * _era()), main._usd(300.0 * _era())], [
			["Prendre le siège", func(): join_commission()],
			["Rester indépendant", func(): commission = "refus"]])
		return
	if commission != "membre":
		return
	if int(main.day) >= next_meeting and not main.ui["dialog"].visible:
		next_meeting = int(main.day) + 30
		main.pay_dirty(300.0 * _era())
		main.book("corruption", -300.0 * _era())
		_meeting()
	if int(main.day) < commission_bonus_until:
		main.money += 80.0 * _era()
		main.book("affaires", 80.0 * _era())
	for r in members():
		emp.rivals[r]["rancune"] = maxf(0.0, float(emp.rivals[r].get("rancune", 0.0)) - 3.0)
	if chef:
		# le patron de la pègre est l'homme le plus surveillé du pays
		emp.evidence = minf(100.0, float(emp.evidence) + 0.3)
		main.heat = minf(100.0, float(main.heat) + 1.5)


func take_chair() -> void:
	if commission != "membre" or chef:
		return
	if main.dirty_cash() < CHEF_PRIX:
		main.show_banner("Il faut %s en argent sale pour acheter les voix du conseil." % main._usd(CHEF_PRIX))
		return
	main.pay_dirty(CHEF_PRIX)
	main.book("corruption", -CHEF_PRIX)
	chef = true
	strikes = 0
	emp.evidence = minf(100.0, float(emp.evidence) + 20.0)
	main.heat = minf(100.0, float(main.heat) + 25.0)
	main.headline("UN NOUVEAU « CAPO DI TUTTI CAPI » ?", "D'après nos sources, le patron de Joe's aurait pris la présidence du conseil secret de la pègre. L'agent Kane aurait aussitôt réclamé des effectifs supplémentaires.")
	main._event_dialog("Le chef de la Commission", "Les voix sont achetées : tu présides désormais la table. Plus personne ne peut t'exclure, et tes avertissements sont effacés.\n\nMais tous les regards sont sur toi : le dossier de Kane grimpe (+20, puis un peu chaque jour) et la police te met la pression (+25, puis chaque jour).", [["Je suis la Commission", func(): pass]])
	emp.refresh()


func readmit_price() -> float:
	return 6000.0 * _era() * float(1 + readmits)


func readmit_day() -> int:
	return excl_day + READMIT_WAIT if excl_day > 0 else 0


func request_readmission() -> void:
	# chemin de retour après une exclusion : tribut en argent sale, puis mise à l'épreuve
	if commission != "exclu":
		return
	if int(main.day) < readmit_day():
		main.show_banner("La Commission ne recevra pas ton émissaire avant le jour %d." % readmit_day())
		return
	var cost := readmit_price()
	if main.dirty_cash() < cost:
		main.show_banner("Il faut %s en argent sale pour apaiser la Commission." % main._usd(cost))
		return
	main.pay_dirty(cost)
	main.book("corruption", -cost)
	commission = "membre"
	readmits += 1
	strikes = 1                                  # en sursis : la prochaine infraction te fait exclure de nouveau
	green_light = {}
	next_meeting = int(main.day) + 30
	commission_bonus_until = 0
	for r in members():
		emp.rivals[r]["rancune"] = minf(float(emp.rivals[r]["rancune"]), 40.0)
		main.pol.rel[r]["opinion"] = clampf(float(main.pol.rel[r]["opinion"]), -20.0, -10.0)
	main.headline("RÉCONCILIATION AU SOMMET DE LA PÈGRE ?", "Un émissaire de Maxwell Street aurait été reçu par les grandes familles, une valise à la main.")
	main._event_dialog("Réintégré à la Commission", "Le tribut est payé : la Commission te rend ton siège. Mais tu es en sursis (1 avertissement sur 2), les familles restent froides avec toi et le prochain retour coûtera deux fois plus cher.", [["Compris", func(): pass]])
	emp.refresh()


func join_commission() -> void:
	var cost := 2000.0 * _era()
	if main.dirty_cash() < cost:
		commission = "refus"
		main.show_banner("Pas assez d'argent pour le droit d'entrée : la Commission se fera sans toi.")
		return
	main.pay_dirty(cost)
	main.book("corruption", -cost)
	commission = "membre"
	next_meeting = int(main.day) + 30
	for r in members():
		main.pol.rel[r]["opinion"] = minf(100.0, float(main.pol.rel[r]["opinion"]) + 20.0)
	main.headline("RÉUNION SECRÈTE À ATLANTIC CITY", "Les plus grands noms de la pègre se sont retrouvés dans un hôtel du front de mer. Parmi eux, un nouveau venu de Chicago.")
	emp.refresh()


func _meeting() -> void:
	var p: Dictionary = PROPOSALS[randi() % PROPOSALS.size()]
	var pid: int = PROPOSALS.find(p)
	main._event_dialog("Réunion de la Commission", "Ordre du jour : %s.\n\nSi c'est adopté : %s\nSinon : %s\n\nTon vote compte, mais les autres familles votent aussi." % [p["titre"], p["oui"], p["non"]], [
		["Voter pour", func(): _vote(pid, true)],
		["Voter contre", func(): _vote(pid, false)]])


func _vote(pid: int, yes: bool) -> void:
	var votes := 1 if yes else 0
	var n := 1
	for r in members():
		n += 1
		if randf() < 0.5 + (0.15 if float(main.pol.rel[r]["opinion"]) > 30.0 and yes else 0.0):
			votes += 1
	var passed := votes * 2 > n
	main.show_banner("La Commission %s la proposition (%d voix sur %d)." % ["adopte" if passed else "rejette", votes, n])
	for r2 in members():
		main.pol.rel[r2]["opinion"] = clampf(float(main.pol.rel[r2]["opinion"]) + (4.0 if yes == passed else -4.0), -100.0, 100.0)
	if not passed:
		return
	match pid:
		0:
			main.pay_dirty(500.0 * _era())
			main.book("corruption", -500.0 * _era())
			jury_bonus = 0.1
		1:
			main.heat = maxf(0.0, float(main.heat) - 10.0)
		2:
			commission_bonus_until = int(main.day) + 30
		3:
			emp.evidence = maxf(0.0, emp.evidence - 15.0)


func request_green_light(r: String) -> void:
	if commission != "membre" or green_light.has(r):
		return
	var ok := 0
	var n := 0
	for o in members():
		if o == r:
			continue
		n += 1
		if randf() < 0.35 + float(main.pol.rel[o]["opinion"]) / 200.0:
			ok += 1
	if n == 0 or ok * 2 >= n:
		green_light[r] = int(main.day) + 10
		main.show_banner("La Commission te donne le feu vert contre %s pour 10 jours." % E.RIVALS[r]["nom"])
	else:
		main.show_banner("La Commission refuse (%d voix sur %d). Attaquer %s maintenant serait une infraction." % [ok, n, E.RIVALS[r]["nom"]])
	emp.refresh()


func attack_check(r: String) -> void:
	# appelé à chaque attaque ou contrat contre une famille : sans feu vert, c'est une infraction
	betrayal_check(r)
	if commission != "membre" or not members().has(r):
		return
	if int(green_light.get(r, -1)) >= int(main.day):
		return
	if chef:
		main.show_banner("Tu présides la Commission : personne n'ose te reprocher l'attaque contre %s." % E.RIVALS[r]["nom"])
		return
	strikes += 1
	if strikes >= 2:
		commission = "exclu"
		excl_day = int(main.day)
		for o in members():
			emp.rivals[o]["rancune"] = 100.0
			main.pol.rel[o]["opinion"] = -60.0
		main.headline("LA COMMISSION CONDAMNE LE PATRON DE JOE'S", "Selon nos informations, les grandes familles auraient décidé d'« écarter » un membre jugé incontrôlable. Les paris sont ouverts.")
		main._event_dialog("Exclu de la Commission", "Tu as attaqué un membre sans autorisation, pour la deuxième fois. La Commission te condamne : toutes les familles membres jurent ta perte.\n\nDans %d jours, tu pourras demander ta réintégration contre un lourd tribut en argent sale (La famille → Famille & Commission)." % READMIT_WAIT, [["Qu'ils viennent", func(): pass]])
	else:
		main._event_dialog("Avertissement de la Commission", "Tu as attaqué %s sans le feu vert du conseil. C'est un premier avertissement. La prochaine fois, la Commission te condamnera." % E.RIVALS[r]["nom"], [["Compris", func(): pass]])


# ================================================================== LA RESPECTABILITÉ ET LA RETRAITE

func respect() -> int:
	var s := 0.0
	if main.licensed:
		s += 15.0
	s += 8.0 * emp.fronts.size()
	s += minf(25.0, float(emp.parrain_score()) / 5.0)
	if main.pol.biz.has("vegas"):
		s += 15.0
	if main.pol.law("jeux"):
		s += 10.0
	if main.traf.army:
		s += 8.0
	if main.f40 != null:
		s += float(main.f40.respect_bonus())
	if main.jrn != null and main.jrn.paper:
		s += 5.0
	if main.qrt != null:
		s += float(main.qrt.respect_bonus())
	if main.eur != null:
		s += float(main.eur.respect_bonus())
	if main.apg != null:
		s += float(main.apg.respect_bonus())
	if main.pres != null:
		s += float(main.pres.respect_bonus())
	if main.zur != null:
		s += float(main.zur.respect_bonus())
	if main.neg != null:
		s += float(main.neg.respect_bonus())
	if main.chr != null:
		s += float(main.chr.respect_bonus())
	if main.fet != null:
		s += float(main.fet.respect_bonus())
	if main.mnr != null:
		s += float(main.mnr.respect_bonus())
	if main.berlin != null:
		s += float(main.berlin.respect_bonus())
	if married():
		s += 5.0
	if not heir().is_empty():
		s += 5.0
	s -= emp.evidence / 4.0
	s -= 15.0 * emp.convictions
	s -= 5.0 * main.traf.press
	if not emp.trial.is_empty():
		s -= 20.0
	return clampi(int(s), 0, 100)


func can_retire() -> bool:
	return not retired and respect() >= 75 and emp.parrain >= 20000.0 * _era() and emp.trial.is_empty() and not emp.boss_in_prison()


func retire() -> void:
	if not can_retire():
		return
	retired = true
	main.story.retire_ending()


# ================================================================== L'ONGLET

func tab(c: VBoxContainer) -> void:
	c.add_child(main._lbl("La famille de %s" % emp.boss_name(), 22, GOLD))
	if not married():
		c.add_child(main._wrap("Un parrain sans famille n'inspire pas confiance. Une épouse rassure les hommes ; un mariage arrangé avec la fille d'un autre parrain scelle une alliance indestructible… tant que tu ne trahis pas ta belle-famille.", 13, MUTED))
		var b1 = main._btn("Épouser une fille du quartier · %s (loyauté +6, réputation)" % main._usd(500.0 * _era()), marry_local, 14)
		b1.disabled = main.money < 500.0 * _era()
		c.add_child(b1)
		for r in emp.rivals:
			if not emp.rivals[r]["alive"] or not emp.rival_known(r) or main.pol.at_war(r):
				continue
			var rr: String = r
			var b2 = main._btn_s("Mariage arrangé avec la fille de %s (%s) · %s — alliance définitive" % [main.empire.boss_of(r), E.RIVALS[r]["nom"], main._usd(1500.0 * _era())], func(): marry_alliance(rr), 13)
			b2.disabled = main.dirty_cash() < 1500.0 * _era()
			c.add_child(b2)
	else:
		c.add_child(main._lbl("Épouse : %s%s" % [wife, (" (fille de %s : alliance avec %s)" % [main.empire.boss_of(wife_from), E.RIVALS[wife_from]["nom"]]) if wife_from != "" else ""], 15, CREAM))
		if kids.is_empty():
			c.add_child(main._lbl("Pas encore d'enfant.", 13, MUTED))
		for k in kids:
			var rs: String = main.zur.rosey_status(String(k["nom"])) if main.zur != null else ""
			c.add_child(main._lbl("%s %s, %d an(s)%s" % ["Fils :" if k["garcon"] else "Fille :", k["nom"], maxi(0, _year() - int(k["ne"])), (" · " + rs) if rs != "" else ""], 13, CREAM))
		var h := heir()
		c.add_child(main._wrap(("Héritier : %s. Si le boss finit à Alcatraz, la famille continue avec lui." % h["nom"]) if not h.is_empty() else "Aucun héritier majeur : une perpétuité serait la fin de la famille.", 13, GREEN if not h.is_empty() else MUTED))
		if family_guard:
			c.add_child(main._lbl("✓ Gardes du corps pour la famille (20 $ / jour) : aucun enlèvement possible.", 13, GREEN))
		else:
			var gb = main._btn_s("Engager des gardes du corps pour la famille · %s puis 20 $ / jour" % main._usd(400.0 * _era()), buy_family_guard, 13)
			gb.disabled = main.money < 400.0 * _era()
			c.add_child(gb)
			c.add_child(main._wrap("Sans protection, une famille rivale rancunière peut enlever ton épouse.", 12, RED))
	_tab_testament(c)
	_tab_judge(c)
	# la Commission
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("La Commission", 20, GOLD))
	match commission:
		"":
			c.add_child(main._wrap("Les grands parrains songent à créer un conseil national. Tiens au moins 5 quartiers (à partir de 1931) et ils t'inviteront.", 13, MUTED))
		"refus":
			c.add_child(main._wrap("Tu as refusé de siéger. Tu restes libre… et seul.", 13, MUTED))
			var rb = main._btn_s("Demander à rejoindre la Commission · %s" % main._usd(2000.0 * _era()), join_commission, 13)
			rb.disabled = main.money < 2000.0 * _era()
			c.add_child(rb)
		"exclu":
			c.add_child(main._wrap("Exclu et condamné par la Commission : toutes les familles membres veulent ta peau.", 13, RED))
			var xb = main._btn("Demander la réintégration · %s (argent sale)" % main._usd(readmit_price()), request_readmission, 13)
			var wait_left := readmit_day() - int(main.day)
			xb.disabled = wait_left > 0 or main.dirty_cash() < readmit_price()
			c.add_child(xb)
			c.add_child(main._wrap(("Pénitence : encore %d jour(s) avant de pouvoir envoyer un émissaire. " % wait_left if wait_left > 0 else "") + "Réintégré, tu restes en sursis (1 avertissement), les familles restent froides et chaque nouveau retour coûte deux fois plus cher.", 12, MUTED))
		"membre", "invite":
			if chef:
				c.add_child(main._wrap("👑 Tu présides la Commission. Personne ne peut t'exclure ni te donner d'avertissement. En échange, le dossier de Kane et la pression policière montent chaque jour. Prochaine réunion : jour %d (cotisation %s)." % [next_meeting, main._usd(300.0 * _era())], 13, GOLD))
			else:
				c.add_child(main._wrap("Tu sièges au conseil. Prochaine réunion : jour %d (cotisation %s). Avertissements : %d / 2. Pour attaquer un membre, demande d'abord le feu vert." % [next_meeting, main._usd(300.0 * _era()), strikes], 13, CREAM))
				if commission == "membre":
					var cb = main._btn("Prendre la tête de la Commission · %s (argent sale)" % main._usd(CHEF_PRIX), take_chair, 13)
					cb.disabled = main.dirty_cash() < CHEF_PRIX
					c.add_child(cb)
					c.add_child(main._wrap("Plus d'exclusion possible, avertissements effacés. Mais le dossier de Kane (+20) et la pression policière (+25) montent tout de suite, puis un peu chaque jour.", 12, RED))
			for r2 in members():
				var r3: String = r2
				if int(green_light.get(r2, -1)) >= int(main.day):
					c.add_child(main._lbl("✓ Feu vert contre %s jusqu'au jour %d" % [E.RIVALS[r2]["nom"], int(green_light[r2])], 13, GREEN))
				else:
					c.add_child(main._btn("Demander le feu vert contre %s" % E.RIVALS[r2]["nom"], func(): request_green_light(r3), 13))
	# la respectabilité
	c.add_child(HSeparator.new())
	var rs := respect()
	c.add_child(main._lbl("Respectabilité : %d / 100" % rs, 20, GREEN if rs >= 75 else GOLD))
	c.add_child(main._wrap("Licence de bar, façades, collection du Parrain, Las Vegas, loi sur les jeux, contrats de l'armée, famille et héritier font de toi un homme d'affaires respectable. Le dossier fédéral, les condamnations, le marché noir et un procès en cours font l'inverse. À 75, avec 20 000 $ sur le compte du Parrain et sans procès, tu peux te retirer des affaires : c'est l'autre fin du jeu.", 12, MUTED))
	var ret = main._btn("Se retirer des affaires et devenir respectable (fin de partie)", retire, 15)
	ret.disabled = not can_retire()
	c.add_child(ret)


# ================================================================== L'ÂGE DU PATRON ET LE TESTAMENT

func boss_age() -> int:
	return _year() - boss_born


func testament_open() -> bool:
	return boss_age() >= 60


func _adult_kids() -> Array:
	var out := []
	for k in kids:
		if _year() - int(k["ne"]) >= 18:
			out.append(k)
	return out


func write_testament(heir_name: String, consig_role: String) -> void:
	# le patron désigne son héritier et le futur consigliere ; les écartés le prennent mal
	if not testament_open():
		return
	var first := testament.is_empty()
	testament = {"heir": heir_name, "consig": consig_role, "jour": int(main.day)}
	for k in _adult_kids():
		if String(k["nom"]) != heir_name:
			k["rancoeur"] = minf(100.0, float(k.get("rancoeur", 0.0)) + 40.0)
	for role in main.pol.lts:
		if role != consig_role and role != "consigliere":
			var l: Dictionary = main.pol.lts[role]
			l["ambition"] = minf(100.0, float(l["ambition"]) + 20.0)
		elif role == "consigliere" and consig_role != "consigliere" and consig_role != "":
			var l2: Dictionary = main.pol.lts[role]
			l2["ambition"] = minf(100.0, float(l2["ambition"]) + 35.0)
			l2["loyaute"] = maxf(0.0, float(l2["loyaute"]) - 15.0)
	if first:
		main.headline("LE PATRON DE JOE'S A RÉDIGÉ SON TESTAMENT", "Selon un notaire de LaSalle Street, %s a désigné son successeur. Dans la famille, certains sourient… d'autres pas du tout." % emp.boss_name())
	else:
		main.show_banner("Le testament est modifié. Les rancœurs se réveillent.")
	emp.refresh()


func _testament_day() -> String:
	# vieillissement : passé 70 ans, le patron peut mourir de sa belle mort
	if boss_age() >= 70 and randf() < 0.0015 * (boss_age() - 69) and not emp.boss_in_prison():
		if succession("mort"):
			return "le patron s'est éteint"
	if testament.is_empty() or main.ui["dialog"].visible:
		return ""
	# un enfant écarté réclame sa part
	for k in _adult_kids():
		if float(k.get("rancoeur", 0.0)) > 30.0 and randf() < 0.02:
			var kn := String(k["nom"])
			var cost := snappedf(3000.0 * _era(), 10.0)
			main._event_dialog("%s réclame sa part" % kn, "« Tu as tout donné à %s. Moi aussi je suis de ton sang. » %s exige sa part de l'héritage, maintenant.\n\nTu peux lui verser %s depuis le compte du Parrain, ou refuser : il/elle risque de partir chez un rival… avec ce qu'il/elle sait." % [testament["heir"], kn, main._usd(cost)], [
				["Lui verser sa part · %s" % main._usd(cost), _kid_share.bind(kn, cost, true)],
				["Refuser", _kid_share.bind(kn, cost, false)]])
			return ""
	# un lieutenant déçu complote
	for role in main.pol.lts:
		var l: Dictionary = main.pol.lts[role]
		if role != String(testament.get("consig", "")) and float(l["ambition"]) - float(l["loyaute"]) > 20.0 and randf() < 0.015:
			var rr: String = role
			main._event_dialog("Un lieutenant déçu", "%s n'a pas digéré le testament. On le voit dîner avec des hommes d'une autre famille.\n\nTu peux lui promettre une belle part (%s, argent sale) ou le chasser avant qu'il ne te trahisse." % [l["nom"], main._usd(1500.0 * _era())], [
				["Acheter sa loyauté · %s" % main._usd(1500.0 * _era()), _lt_soothe.bind(rr, true)],
				["Le chasser", _lt_soothe.bind(rr, false)]])
			return ""
	return ""


func _kid_share(kn: String, cost: float, pay: bool) -> void:
	var k := _kid(kn)
	if k.is_empty():
		return
	if pay and emp.parrain >= cost:
		emp.parrain -= cost
		k["rancoeur"] = 0.0
		main.show_banner("%s encaisse sa part et se tient tranquille." % kn)
	else:
		if randf() < 0.5:
			kids.erase(k)
			var alive := []
			for r in emp.rivals:
				if emp.rivals[r]["alive"] and emp.rival_known(r):
					alive.append(r)
			if not alive.is_empty():
				var r2: String = alive[randi() % alive.size()]
				emp.rivals[r2]["men"] = float(emp.rivals[r2]["men"]) + 2.0
				main.headline("LE FILS DU PATRON PASSE À L'ENNEMI", "%s a quitté la famille de son père pour rejoindre %s. Les secrets de Joe's changent de camp." % [kn, E.RIVALS[r2]["nom"]])
			emp.evidence = minf(100.0, float(emp.evidence) + 8.0)
		else:
			k["rancoeur"] = minf(100.0, float(k.get("rancoeur", 0.0)) + 20.0)
			main.show_banner("%s claque la porte en jurant que tu le regretteras." % kn)
	emp.refresh()


func _lt_soothe(role: String, pay: bool) -> void:
	if not main.pol.lts.has(role):
		return
	var l: Dictionary = main.pol.lts[role]
	var cost := 1500.0 * _era()
	if pay and main.dirty_cash() >= cost:
		main.pay_dirty(cost)
		l["ambition"] = maxf(0.0, float(l["ambition"]) - 30.0)
		l["loyaute"] = minf(100.0, float(l["loyaute"]) + 15.0)
		main.show_banner("%s accepte l'enveloppe et jure fidélité à l'héritier." % l["nom"])
	else:
		main.show_banner("%s est chassé de la famille. Il part avec ses contacts…" % l["nom"])
		main.pol.lts.erase(role)
		emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
	emp.refresh()


func _kid(kn: String) -> Dictionary:
	for k in kids:
		if String(k["nom"]) == kn:
			return k
	return {}


func _tab_testament(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("📜 Le testament — %s a %d ans" % [emp.boss_name(), boss_age()], 18, GOLD))
	if not testament_open():
		c.add_child(main._wrap("À 60 ans, le patron rédigera son testament : quel enfant hérite de la famille, quel lieutenant deviendra consigliere. Passé 70 ans, il peut s'éteindre de sa belle mort.", 12, MUTED))
		return
	if not testament.is_empty():
		c.add_child(main._wrap("Héritier désigné : %s · futur consigliere : %s." % [testament["heir"], String(E.LIEUTENANTS[testament["consig"]]["titre"]) + " " + String(main.pol.lts[testament["consig"]]["nom"]) if main.pol.lts.has(String(testament["consig"])) else "personne"], 13, CREAM))
	var ak := _adult_kids()
	if ak.is_empty():
		c.add_child(main._wrap("Aucun enfant majeur à désigner pour l'instant.", 12, MUTED))
		return
	c.add_child(main._wrap("Choisis l'héritier, puis le lieutenant qui le conseillera. Les enfants écartés et les lieutenants déçus le prendront mal.", 12, MUTED))
	for k in ak:
		var kn: String = k["nom"]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		c.add_child(row)
		row.add_child(main._lbl("%s (%d ans)%s :" % [kn, _year() - int(k["ne"]), (" · rancœur %d" % int(k.get("rancoeur", 0.0))) if float(k.get("rancoeur", 0.0)) > 0.0 else ""], 13, CREAM))
		if main.pol.lts.is_empty():
			row.add_child(main._btn("Héritier", func(): write_testament(kn, ""), 12))
		for role in main.pol.lts:
			var rr: String = role
			row.add_child(main._btn("Héritier, conseillé par %s" % main.pol.lts[role]["nom"], func(): write_testament(kn, rr), 12))


# ================================================================== LE JUGE FÉDÉRAL (photos du Salon Rouge)

func judge_mod() -> float:
	return (0.25 if judge_photos else 0.0) - (0.15 if judge_enemy else 0.0)


func use_photos_at_trial() -> void:
	# appelé au verdict : les photos ont pesé sur le juge… qui peut découvrir qui le tient
	if not judge_photos:
		return
	judge_photos = false
	if randf() < 0.4:
		_judge_finds_out()


func _judge_finds_out() -> void:
	judge_photos = false
	judge_enemy = true
	emp.evidence = minf(100.0, float(emp.evidence) + 10.0)
	main.headline("LE JUGE %s CONTRE-ATTAQUE" % JUDGE.to_upper(), "Le magistrat fédéral aurait découvert l'origine de photos le compromettant. Il jure d'avoir la peau de « ce tenancier de Maxwell Street ».")


func _judge_day() -> void:
	if judge_photos and randf() < 0.01:
		_judge_finds_out()
		return
	if judge_photos or judge_done or main.annex_level < 2 or main.ui["dialog"].visible:
		return
	if randf() < 0.012:
		judge_done = true
		var jailed := []
		for m in emp.men:
			if m["poste"] == "prison":
				jailed.append(m)
		var opts := [["Garder les photos pour mon prochain procès", _judge_choice.bind("garder", -1)],
			["Les vendre à une famille rivale · %s" % main._usd(3000.0 * _era()), _judge_choice.bind("vendre", -1)]]
		if not jailed.is_empty():
			var m0: Dictionary = jailed[0]
			opts.append(["Les échanger contre la libération de %s" % m0["nom"], _judge_choice.bind("liberer", int(m0["id"]))])
		main._event_dialog("Des photos très compromettantes", "Une hôtesse du Salon Rouge a reconnu un client : le juge fédéral %s. Un photographe caché derrière le paravent a tout immortalisé.\n\nCe qu'on en fait ?" % JUDGE, opts)


func _judge_choice(what: String, man_id: int) -> void:
	match what:
		"garder":
			judge_photos = true
			main.show_banner("Les photos dorment dans le coffre : au prochain procès, le juge %s sera… compréhensif (+25 %% d'acquittement)." % JUDGE)
		"vendre":
			var v := 3000.0 * _era()
			main.money += v
			emp.dirty_income(v)
			main.book("divers", v)
			if randf() < 0.3:
				_judge_finds_out()
			else:
				main.show_banner("Une famille rivale rachète les photos : +%s d'argent sale." % main._usd(v))
		"liberer":
			for m in emp.men:
				if int(m["id"]) == man_id and m["poste"] == "prison":
					m["poste"] = "libre"
					main.show_banner("Le juge %s signe un non-lieu : %s sort de prison ce soir." % [JUDGE, m["nom"]])
			if randf() < 0.35:
				_judge_finds_out()
	emp.refresh()


func _tab_judge(c: VBoxContainer) -> void:
	if not judge_photos and not judge_enemy:
		return
	c.add_child(HSeparator.new())
	if judge_photos:
		c.add_child(main._wrap("📷 Les photos du juge %s sont dans le coffre : +25 %% d'acquittement au prochain procès fédéral (elles servent une fois). Chaque jour, le juge peut découvrir qui le tient." % JUDGE, 13, GREEN))
	if judge_enemy:
		c.add_child(main._wrap("⚖ Le juge %s est ton pire ennemi : −15 %% d'acquittement à chaque procès." % JUDGE, 13, RED))


func save_data() -> Dictionary:
	return {"wife": wife, "wife_from": wife_from, "kids": kids, "guard": family_guard, "next_birth": next_birth, "commission": commission, "strikes": strikes,
		"green": green_light, "next_meeting": next_meeting, "bonus_until": commission_bonus_until, "jury": jury_bonus, "retired": retired, "chef": chef, "gen": generation, "dinner": next_dinner,
		"born": boss_born, "testament": testament, "j_photos": judge_photos, "j_enemy": judge_enemy, "j_done": judge_done,
		"buried": buried, "funerals": funerals_held, "excl_day": excl_day, "readmits": readmits}


func load_data(d: Dictionary) -> void:
	wife = String(d.get("wife", ""))
	wife_from = String(d.get("wife_from", ""))
	kids = []
	for k in d.get("kids", []):
		if typeof(k) == TYPE_DICTIONARY and k.has("nom"):
			kids.append({"nom": String(k["nom"]), "ne": int(k.get("ne", 1930)), "garcon": bool(k.get("garcon", true)), "rancoeur": float(k.get("rancoeur", 0.0)), "baptise": bool(k.get("baptise", false)), "marie": bool(k.get("marie", false)), "bapt_note": bool(k.get("bapt_note", false))})
			if k.has("ne_j"):
				kids[-1]["ne_j"] = int(k["ne_j"])
	family_guard = bool(d.get("guard", false))
	next_birth = int(d.get("next_birth", 0))
	commission = String(d.get("commission", ""))
	excl_day = int(d.get("excl_day", 0))
	readmits = int(d.get("readmits", 0))
	strikes = int(d.get("strikes", 0))
	green_light = {}
	var g = d.get("green", {})
	if typeof(g) == TYPE_DICTIONARY:
		for r in g:
			green_light[String(r)] = int(g[r])
	next_meeting = int(d.get("next_meeting", 0))
	commission_bonus_until = int(d.get("bonus_until", 0))
	jury_bonus = float(d.get("jury", 0.0))
	retired = bool(d.get("retired", false))
	chef = bool(d.get("chef", false))
	generation = int(d.get("gen", 0))
	next_dinner = int(d.get("dinner", 0))
	boss_born = int(d.get("born", 1895))
	var td = d.get("testament", {})
	testament = td if typeof(td) == TYPE_DICTIONARY else {}
	judge_photos = bool(d.get("j_photos", false))
	judge_enemy = bool(d.get("j_enemy", false))
	judge_done = bool(d.get("j_done", false))
	buried = []
	if d.has("buried"):
		for b in d["buried"]:
			buried.append(String(b))
	else:
		# ancienne sauvegarde : les chefs déjà tombés ne réclament pas de funérailles après coup
		for r in emp.rivals:
			if not bool(emp.rivals[r].get("alive", true)):
				buried.append(String(r))
	funerals_held = int(d.get("funerals", 0))


var buried: Array = []               # familles dont le chef est tombé et a été « enterré » (funérailles proposées ou non)
var funerals_held := 0                # grandes funérailles présidées par le chef de la Commission


func prestige() -> int:
	return funerals_held * 12


func _rival_funerals() -> void:
	# un chef rival est tombé : ses funérailles. Chef de la Commission, tu les présides ; sinon tu peux les payer
	# (geste de respect envers les autres familles), envoyer une couronne, ou ne rien faire.
	for r in emp.rivals:
		if bool(emp.rivals[r].get("alive", true)) or buried.has(String(r)):
			continue
		buried.append(String(r))
		var rn := String(E.RIVALS[r]["nom"])
		var bn: String = main.empire.boss_of(r)
		var rr := String(r)
		var era := float(main.era_price_mult())
		if chef:
			var cost := snappedf(6000.0 * era, 100.0)
			main._event_dialog("⚰ Les funérailles de %s" % bn, "%s, le chef de %s, est tombé. Comme chef de la Commission, c'est à toi de présider ses funérailles : la tradition veut que toutes les familles s'inclinent ensemble devant le cercueil, même ceux qui l'ont fait tomber.\n\nDe grandes funérailles (cortège dans State Street, corbillard sous les fleurs, réception des familles à Joe's) font monter ton prestige, l'opinion du quartier et apaisent les autres familles." % [bn, rn],
				[["Présider de grandes funérailles · %s" % main._usd(cost), func(): _hold_funeral(rr, bn, cost)],
				["Envoyer une couronne et rester discret", func(): main.show_banner("Une couronne de roses blanches au nom de la Commission. Les familles notent ta discrétion… et ton absence.")]])
		else:
			var cost2 := snappedf(3000.0 * era, 100.0)
			var wreath := snappedf(150.0 * era, 10.0)
			main._event_dialog("⚰ Les funérailles de %s" % bn, "%s, le chef de %s, est tombé. Sa famille n'a plus les moyens de l'enterrer dignement.\n\nPayer ses funérailles (cortège dans State Street, corbillard sous les fleurs) est un geste que la pègre respecte, même venant de celui qui l'a fait tomber : les autres familles en garderont moins de rancune, et le quartier en parlera." % [bn, rn],
				[["Payer les funérailles · %s" % main._usd(cost2), func(): _pay_funeral(rr, bn, cost2)],
				["Envoyer une couronne · %s" % main._usd(wreath), func(): _send_wreath(rr, bn, wreath)],
				["Ne rien faire", func(): main.show_banner("%s est enterré à la sauvette, au fond du cimetière." % bn)]])


func _pay_funeral(r: String, bn: String, cost: float) -> void:
	if main.money < cost:
		main.show_banner("Il faut %s pour payer les funérailles." % main._usd(cost))
		return
	main.money -= cost
	main.book("famille", -cost)
	main.funeral_cortege([bn])
	main.reputation = minf(1.5, float(main.reputation) + 0.02)
	if main.qrt != null:
		main.qrt.charity = minf(30.0, float(main.qrt.charity) + 3.0)
	for o in emp._alive_rivals():
		if main.pol != null and main.pol.rel.has(o):
			main.pol.rel[o]["opinion"] = minf(100.0, float(main.pol.rel[o].get("opinion", 0.0)) + 4.0)
		emp.rivals[o]["rancune"] = maxf(0.0, float(emp.rivals[o].get("rancune", 0.0)) - 8.0)
	main.headline("DES FUNÉRAILLES DIGNES POUR %s" % bn.to_upper(), "Un corbillard sous les couronnes a descendu State Street. Le quartier murmure que c'est le patron de Joe's qui a tout payé, et toute la pègre a pris note du geste.")
	emp.refresh()


func _send_wreath(r: String, bn: String, cost: float) -> void:
	if main.money < cost:
		main.show_banner("Pas assez d'argent pour la couronne.")
		return
	main.money -= cost
	main.book("famille", -cost)
	for o in emp._alive_rivals():
		emp.rivals[o]["rancune"] = maxf(0.0, float(emp.rivals[o].get("rancune", 0.0)) - 2.0)
	main.show_banner("Une couronne de lys blancs pour %s, « avec le respect de Joe's ». Les familles l'ont remarquée." % bn)


func _hold_funeral(r: String, bn: String, cost: float) -> void:
	if main.money < cost:
		main.show_banner("Il faut %s pour des funérailles dignes de ce nom." % main._usd(cost))
		return
	main.money -= cost
	main.book("famille", -cost)
	funerals_held += 1
	main.funeral_cortege([bn])
	main.reputation = minf(1.5, float(main.reputation) + 0.04)
	if main.qrt != null:
		main.qrt.charity = minf(30.0, float(main.qrt.charity) + 6.0)
	var n := 0
	for o in emp._alive_rivals():
		if main.pol != null and main.pol.rel.has(o):
			main.pol.rel[o]["opinion"] = minf(100.0, float(main.pol.rel[o].get("opinion", 0.0)) + 8.0)
		emp.rivals[o]["rancune"] = maxf(0.0, float(emp.rivals[o].get("rancune", 0.0)) - 15.0)
		n += 1
	main.headline("LA PÈGRE ENTERRE %s" % bn.to_upper(), "Un corbillard sous trois cents couronnes, des limousines à perte de vue sur State Street : toutes les familles de Chicago ont suivi le cortège, derrière le patron de Joe's. Après la messe, les chefs ont été reçus au bar, portes closes.")
	main._event_dialog("⚰ Les funérailles", "Le cortège a descendu State Street sous les yeux de tout le quartier. Après la messe, %d familles ont été reçues à Joe's, portes closes.\n\nPrestige du Parrain +12, réputation +4 %%, respectabilité du quartier en hausse ; opinion de chaque famille +8 et rancune −15." % n, [["Requiescat", func(): pass]])
	emp.refresh()


func on_day() -> String:
	_rival_funerals()
	_commission_day()
	_judge_day()
	var tt := _testament_day()
	var ft := _family_day()
	if tt != "":
		return (ft + ", " + tt) if ft != "" else tt
	return ft
