extends Node
## Réseau de corruption, routes de contrebande, lieutenants, diplomatie avec les familles rivales,
## élections municipales et affaires de l'après-Prohibition (casino, courses, syndicats, Las Vegas).

const E := preload("res://scripts/empire_data.gd")
const D := preload("res://scripts/data.gd")

const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

var main
var emp

var laws: Array = []            # lois votées par le Sénat
var law_vote := {}              # loi en cours de vote : {id, jour}
var law_cd := 0                 # prochaine loi possible (jour)
var contacts := {}              # id -> {next: jour du prochain paiement}
var last_raid_block := -100
var runs: Array = []            # expéditions de contrebande : {route, qty, start, end, ids}
var sel_route := "hors_bord"
var sel_qty := 12
var sel_escort := 0
var lts := {}                   # rôle -> {nom, loyaute, ambition, salaire}
var lt_cands := {}              # rôle -> candidat
var rel := {}                   # rival -> {opinion, etat, until, contre}
var elec_done: Array = []       # indices des élections passées
var elec := {}                  # campagne en cours : {idx, fonds, smear}
var mayor := "neutre"           # neutre, ami, reforme
var mayor_name := ""
var biz: Array = []
var vegas_done := false


func setup(m, e) -> void:
	main = m
	emp = e
	for r in E.RIVALS:
		rel[r] = {"opinion": 0.0, "etat": "neutre", "until": 0, "contre": ""}
	_refresh_cands()


func _era() -> float:
	return float(main.era_price_mult())


func _day() -> int:
	return int(main.day)


# ================================================================== EFFETS SUR LE RESTE DU JEU

func has_contact(id: String) -> bool:
	return contacts.has(id)


func has_lt(role: String) -> bool:
	return lts.has(role)


func mult(key: String) -> float:
	var v := 1.0
	match key:
		"heat":
			if mayor == "ami":
				v *= 0.75
			elif mayor == "reforme":
				v *= 1.3
		"heat_decay":
			if has_contact("sergent"):
				v *= 1.5
			if law("police"):
				v *= 1.3
		"evidence":
			if has_contact("juge"):
				v *= 0.6
			if has_contact("fbi"):
				v *= 0.7
			if has_contact("procureur"):
				v *= 0.9
			if has_lt("consigliere"):
				v *= 0.8
			if mayor == "reforme":
				v *= 1.25
		"douane":
			if has_contact("capitaine"):
				v *= 0.5
			if law("douane"):
				v *= 0.5
		"racket":
			if has_lt("operations"):
				v *= 1.2
		"mission_time":
			if has_lt("operations"):
				v *= 0.7
		"launder":
			if has_lt("comptable"):
				v *= 1.5
			if has_contact("fisc"):
				v *= 1.3
		"frais":
			if has_lt("comptable"):
				v *= 0.95
		"defense":
			if has_lt("securite"):
				v *= 1.4
	return v


func trial_bonus() -> float:
	return 0.2 if has_contact("juge") else 0.0


func quality_bonus() -> float:
	return 0.1 if has_lt("maitre") else 0.0


func daily_costs() -> float:
	var c := 0.0
	for r in lts:
		c += float(lts[r]["salaire"])
	return c * float(main.wage_mult())


func try_block_raid() -> bool:
	if has_contact("commissaire") and float(main.heat) < 90.0:
		main.heat = 55.0
		main.show_banner("Le commissaire Doherty a « égaré » l'ordre de descente. Joe's reste ouvert.")
		return true
	# l'échevin fait annuler une descente par semaine
	if has_contact("echevin") and _day() - last_raid_block >= 7:
		last_raid_block = _day()
		main.heat = 60.0
		main.show_banner("Un coup de fil de l'échevin, et la descente de police est annulée à la dernière minute.")
		return true
	return false


# ================================================================== RÉSEAU DE CORRUPTION

func hire_contact(id: String) -> void:
	var cost := float(E.CONTACTS[id]["semaine"]) * 2.0 * _era()
	if has_contact(id) or main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	contacts[id] = {"next": _day() + 7}
	main.xp_gain("pot_de_vin", 2.0)
	main.show_banner("%s est désormais sur ta liste de paie." % E.CONTACTS[id]["nom"])
	emp.refresh()


func drop_contact(id: String) -> void:
	contacts.erase(id)
	main.show_banner("Tu cesses de payer %s." % E.CONTACTS[id]["nom"])
	emp.refresh()


func _contacts_day() -> void:
	_law_day()
	if has_contact("fbi"):
		emp.evidence = maxf(0.0, emp.evidence - 3.0)
	if has_contact("sergent"):
		main.heat = maxf(0.0, float(main.heat) - 2.0)
	if has_contact("journaliste"):
		main.reputation = minf(1.6, float(main.reputation) + 0.01)
	for id in contacts.keys():
		if _day() < int(contacts[id]["next"]):
			continue
		var cost := float(E.CONTACTS[id]["semaine"]) * _era()
		if main.dirty_cash() >= cost:
			main.pay_dirty(cost)
			main.book("corruption", -cost)
			contacts[id]["next"] = _day() + 7
			if id == "fbi" and not emp.trial.is_empty():
				for w in emp.trial["temoins"]:
					if String(w["etat"]) == "libre":
						w["etat"] = "muet"
						main.show_banner("Au Bureau fédéral, la déposition de %s s'est « égarée »." % w["nom"])
						break
		else:
			contacts.erase(id)
			match id:
				"sergent":
					main.heat = minf(100.0, float(main.heat) + 15.0)
				"juge":
					emp.evidence = minf(100.0, emp.evidence + 10.0)
				"echevin":
					main.heat = minf(100.0, float(main.heat) + 10.0)
				"journaliste":
					main.reputation = maxf(0.3, float(main.reputation) - 0.08)
				"fbi", "procureur":
					emp.evidence = minf(100.0, emp.evidence + 15.0)
				"commissaire":
					main.heat = minf(100.0, float(main.heat) + 25.0)
				"senateur":
					law_vote = {}
			main.show_banner("Pas d'enveloppe cette semaine : %s te lâche… et se venge." % E.CONTACTS[id]["nom"])
			emp._log("%s ne travaille plus pour nous." % E.CONTACTS[id]["nom"])


# ================================================================== LE SÉNATEUR ET SES LOIS

func law(id: String) -> bool:
	return laws.has(id)


func law_cost(id: String) -> float:
	return float(E.LAWS[id]["prix"]) * _era()


func law_chance() -> float:
	var ch := 0.65
	if mayor == "ami":
		ch += 0.1
	elif mayor == "reforme":
		ch -= 0.15
	return clampf(ch + 0.02 * float(emp.parrain_score()) / 10.0, 0.3, 0.95)


func propose_law(id: String) -> void:
	if not has_contact("senateur") or law(id) or not law_vote.is_empty() or _day() < law_cd:
		return
	var cost := law_cost(id)
	if main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	law_vote = {"id": id, "jour": _day() + 7}
	main.show_banner("Le sénateur Caldwell dépose « %s ». Vote au Sénat dans 7 jours." % E.LAWS[id]["nom"])
	emp.refresh()


func _law_day() -> void:
	if law_vote.is_empty() or _day() < int(law_vote["jour"]):
		return
	var id: String = law_vote["id"]
	law_vote = {}
	law_cd = _day() + 20
	if not has_contact("senateur"):
		main.show_banner("Sans le sénateur pour la défendre, ta loi n'a même pas été soumise au vote.")
		return
	if randf() < law_chance():
		laws.append(id)
		main.headline("LE SÉNAT ADOPTE %s" % String(E.LAWS[id]["une"]).to_upper(), String(E.LAWS[id]["texte"]))
		if id == "amnistie":
			for m in emp.men:
				if m["poste"] == "prison":
					m["poste"] = "libre"
			emp.convictions = maxi(0, int(emp.convictions) - 1)
			emp.update_guards()
		main.xp_gain("pot_de_vin", 5.0)
	else:
		main.headline("LE SÉNAT REJETTE %s" % String(E.LAWS[id]["une"]).to_upper(), "Par une poignée de voix, les sénateurs ont repoussé le texte défendu par le sénateur Everett Caldwell. Des « pressions inhabituelles » sont évoquées dans les couloirs.")
		emp.evidence = minf(100.0, emp.evidence + 5.0)
	emp.refresh()


func _laws_panel(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Les lois du sénateur Caldwell", 20, GOLD))
	if not has_contact("senateur"):
		c.add_child(main._wrap("Paie le sénateur Everett Caldwell (ci-dessus) : il fera voter les lois qui t'arrangent.", 13, MUTED))
		return
	if not law_vote.is_empty():
		c.add_child(main._lbl("Vote en cours : « %s » — résultat le jour %d (chances %d %%)." % [E.LAWS[law_vote["id"]]["nom"], int(law_vote["jour"]), int(law_chance() * 100)], 14, GOLD))
	elif _day() < law_cd:
		c.add_child(main._lbl("Le Sénat est en vacances parlementaires : prochaine loi possible le jour %d." % law_cd, 13, MUTED))
	for id in E.LAWS:
		var lid: String = id
		var ld: Dictionary = E.LAWS[id]
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		r.add_child(_fixed(main._lbl(ld["nom"], 14, GOLD if law(id) else CREAM), 300))
		r.add_child(_fixed(main._wrap(ld["info"], 12, MUTED, 420), 430))
		if law(id):
			r.add_child(main._lbl("✓ en vigueur", 13, GREEN))
		else:
			var b = main._btn("Faire voter · %s (%d %%)" % [main._usd(law_cost(id)), int(law_chance() * 100)], func(): propose_law(lid), 13)
			b.disabled = main.dirty_cash() < law_cost(id) or not law_vote.is_empty() or _day() < law_cd
			r.add_child(b)
		c.add_child(r)


# ================================================================== CONTREBANDE DEPUIS LE CANADA

func route_risks(id: String, escort: int) -> Vector2:
	var r: Dictionary = E.ROUTES[id]
	var douane := float(r["douane"]) * mult("douane")
	var team: Array = emp.men_at("libre").slice(0, escort)
	var pw: float = emp.power(team)
	var riv := float(r["rivaux"]) * (10.0 / (10.0 + pw))
	return Vector2(douane, riv)


func run_cost(id: String, qty: int) -> float:
	return (float(E.ROUTES[id]["frais"]) + qty * E.SMUGGLE_BOTTLE) * _era() * (0.75 if law("douane") else 1.0)


func launch_run() -> void:
	var r: Dictionary = E.ROUTES[sel_route]
	var qty := mini(sel_qty, int(r["capacite"]))
	var cost := run_cost(sel_route, qty)
	if main.dirty_cash() < cost:
		main.show_banner("Pas assez d'argent pour cette expédition.")
		return
	var idle: Array = emp.men_at("libre")
	var esc := mini(sel_escort, idle.size())
	var ids := []
	for i in esc:
		idle[i]["poste"] = "mission"
		ids.append(int(idle[i]["id"]))
	main.pay_dirty(cost)
	var dur := float(r["heures"]) * 60.0 * mult("mission_time")
	runs.append({"route": sel_route, "qty": qty, "start": float(main.game_min), "end": float(main.game_min) + dur, "ids": ids})
	main.show_banner("Expédition lancée : %d bouteilles de canadien par « %s ». Arrivée dans %d h." % [qty, r["nom"], int(dur / 60.0)])
	emp.update_guards()
	emp._show_missions()
	emp.refresh()


func _runs_process() -> void:
	for rn in runs.duplicate():
		if float(main.game_min) >= float(rn["end"]):
			runs.erase(rn)
			_resolve_run(rn)


func _resolve_run(rn: Dictionary) -> void:
	var team := []
	for m in emp.men:
		if rn["ids"].has(int(m["id"])):
			team.append(m)
			m["poste"] = "libre"
	var r: Dictionary = E.ROUTES[rn["route"]]
	var qty := int(rn["qty"])
	var douane := float(r["douane"]) * mult("douane")
	var pw: float = emp.power(team)
	var riv := float(r["rivaux"]) * (10.0 / (10.0 + pw))
	if randf() < douane:
		main.heat = minf(100.0, float(main.heat) + 6.0)
		main.show_banner("Les garde-côtes ont saisi la cargaison (%d bouteilles) sur la route « %s »." % [qty, r["nom"]])
		emp._log("Contrebande saisie par la douane.")
	elif randf() < riv:
		var dead := ""
		for m2 in team:
			if emp.dies(m2, 0.25):
				dead += " " + String(emp._casualty(m2, "en escortant la contrebande"))
		main.show_banner("Une famille rivale a intercepté ta contrebande et volé les %d bouteilles.%s" % [qty, dead])
		emp._log("Contrebande volée par des rivaux.")
	else:
		if main.warehouse_owned:
			var have := int(main.wh_bottles["whisky"]) + int(main.verres["whisky"] / 10)
			main._merge_quality("whisky", have, qty, E.SMUGGLE_QUALITY)
			main.wh_bottles["whisky"] = int(main.wh_bottles["whisky"]) + qty
		else:
			var have2 := int(main.verres["whisky"] / 10)
			main._merge_quality("whisky", have2, qty, E.SMUGGLE_QUALITY)
			main.verres["whisky"] = int(main.verres["whisky"]) + qty * 10
		main.storage_dirty = true
		main.xp_gain("commande", 1.0 + qty / 24.0)
		main.play_sfx("cash", -6.0)
		main.show_banner("La contrebande est arrivée : %d bouteilles de whisky canadien (%s) %s." % [qty, main._stars(E.SMUGGLE_QUALITY), "à l'entrepôt" if main.warehouse_owned else "au bar"])
		emp._log("Contrebande livrée : %d bouteilles." % qty)
	emp.update_guards()
	emp._show_missions()
	emp.refresh()


func run_lines() -> Array:
	var out := []
	for rn in runs:
		var left := maxi(0, int(float(rn["end"]) - float(main.game_min)))
		out.append("Contrebande (%s) · %d bouteilles · arrivée dans %d h %02d" % [E.ROUTES[rn["route"]]["nom"], int(rn["qty"]), int(left / 60), left % 60])
	return out


# ================================================================== LIEUTENANTS

func _refresh_cands() -> void:
	lt_cands = {}
	for role in E.LIEUTENANTS:
		lt_cands[role] = {"nom": E.LT_NAMES[randi() % E.LT_NAMES.size()], "loyaute": randf_range(50.0, 80.0), "ambition": randf_range(10.0, 40.0),
			"salaire": float(E.LIEUTENANTS[role]["salaire"]) * randf_range(0.9, 1.2)}


func lt_signing(role: String) -> float:
	return float(lt_cands[role]["salaire"]) * 6.0 * _era()


func hire_lt(role: String) -> void:
	if has_lt(role) or not lt_cands.has(role):
		return
	var cost := lt_signing(role)
	if main.dirty_cash() < cost:
		main.show_banner("Pas assez d'argent pour convaincre ce lieutenant.")
		return
	main.pay_dirty(cost)
	lts[role] = lt_cands[role].duplicate()
	main.xp_gain("investissement")
	main.show_banner("%s devient ton %s." % [lts[role]["nom"], String(E.LIEUTENANTS[role]["titre"]).to_lower()])
	emp._log("%s nommé %s." % [lts[role]["nom"], E.LIEUTENANTS[role]["titre"]])
	_refresh_cands()
	emp.refresh()


func lt_raise(role: String) -> void:
	if not has_lt(role):
		return
	var l: Dictionary = lts[role]
	l["salaire"] = float(l["salaire"]) * 1.25
	l["loyaute"] = minf(100.0, float(l["loyaute"]) + 15.0)
	l["ambition"] = maxf(0.0, float(l["ambition"]) - 15.0)
	main.show_banner("%s apprécie l'augmentation." % l["nom"])
	emp.refresh()


func lt_fire(role: String) -> void:
	if has_lt(role):
		main.show_banner("%s quitte la famille." % lts[role]["nom"])
		lts.erase(role)
		emp.refresh()


# ================================================================== LE BOSS EN PRISON : LES LIEUTENANTS CONVOITENT SA PLACE

func _prison_lts_day() -> void:
	# appelé chaque jour quand le boss est en prison : l'ambition grimpe, certains se servent dans la caisse, un seul ose le coup d'État
	if not emp.boss_in_prison() or lts.is_empty():
		return
	var worst := ""
	var worst_v := -999.0
	for role in lts.keys():
		var l: Dictionary = lts[role]
		l["ambition"] = minf(100.0, float(l["ambition"]) + 3.0)
		l["loyaute"] = maxf(0.0, float(l["loyaute"]) - (0.5 if role == "consigliere" else 1.5))
		var greed := float(l["ambition"]) - float(l["loyaute"])
		if greed > 10.0 and main.money > 0.0:
			var skim := maxf(0.0, main.money) * clampf(greed / 1000.0, 0.01, 0.06)
			main.pay_dirty_first(skim)
			l["magot"] = float(l.get("magot", 0.0)) + skim
		if greed > worst_v:
			worst_v = greed
			worst = role
	if worst != "" and worst_v > 30.0 and randf() < 0.35 and not main.ui["dialog"].visible:
		_coup_attempt(worst)


func _coup_attempt(role: String) -> void:
	var l: Dictionary = lts[role]
	var loyal := 0
	var shaky := 0
	for m in emp.men:
		if float(m["loyaute"]) >= 50.0:
			loyal += 1
		else:
			shaky += 1
	var txt := "Au parloir, ton avocat te glisse un mot : %s, ton %s, réunit les hommes dans l'arrière-salle de Joe's. Il dit que « le patron ne reviendra pas » et se fait appeler « le nouveau patron ».\n\nIl s'est déjà servi : %s pris dans la caisse depuis ton incarcération.\nHommes fidèles : %d · hommes qui hésitent : %d." % [l["nom"], String(E.LIEUTENANTS[role]["titre"]).to_lower(), main._usd(float(l.get("magot", 0.0))), loyal, shaky]
	main._event_dialog("Coup d'État dans la famille", txt, [
		["Ordonner à tes fidèles de l'éliminer (%d %%)" % int(_coup_kill_chance() * 100), func(): _coup_answer(role, 0)],
		["Lui promettre la moitié des affaires (25 %% de ta caisse)", func(): _coup_answer(role, 1)],
		["Laisser faire, et régler ça à ta sortie", func(): _coup_answer(role, 2)]])


func _coup_kill_chance() -> float:
	var loyal := 0
	for m in emp.men:
		if float(m["loyaute"]) >= 50.0:
			loyal += 1
	return clampf(0.25 + loyal * 0.1 + (0.15 if has_lt("securite") else 0.0), 0.1, 0.9)


func _coup_answer(role: String, ch: int) -> void:
	if not has_lt(role):
		return
	var l: Dictionary = lts[role]
	var nm: String = l["nom"]
	match ch:
		0:
			if randf() < _coup_kill_chance():
				main.money += float(l.get("magot", 0.0))
				lts.erase(role)
				for m in emp.men:
					m["loyaute"] = minf(100.0, float(m["loyaute"]) + 10.0)
				main.heat = minf(100.0, float(main.heat) + 8.0)
				main.headline("RÈGLEMENT DE COMPTES À MAXWELL STREET", "%s, figure montante de la pègre, a été retrouvé dans le coffre d'une voiture. La police y voit la main d'un patron « pourtant derrière les barreaux »." % nm)
				main.show_banner("Tes fidèles ont réglé le problème : le magot de %s revient dans ta caisse." % nm)
			else:
				_coup_success(role)
		1:
			var cut := maxf(0.0, main.money) * 0.25
			main.pay_dirty_first(cut)
			l["ambition"] = maxf(0.0, float(l["ambition"]) - 50.0)
			l["loyaute"] = minf(100.0, float(l["loyaute"]) + 30.0)
			main.show_banner("%s accepte ta proposition (%s). Il attendra ta sortie… en principe." % [nm, main._usd(cut)])
		2:
			l["traitre"] = true
			main.show_banner("%s tient la famille en ton absence. Il se servira dans la caisse jusqu'à ta sortie." % nm)
	emp.refresh()


func _coup_success(role: String) -> void:
	var l: Dictionary = lts[role]
	var nm: String = l["nom"]
	lts.erase(role)
	var gone := []
	for m in emp.men.duplicate():
		if float(m["loyaute"]) < 50.0 and m["poste"] != "prison" and m["poste"] != "hopital" and m["poste"] != "mission":
			gone.append(String(m["nom"]))
			emp.men.erase(m)
	var lost := []
	var mine: Array = emp.owned()
	mine.shuffle()
	for i in mini(2, mine.size()):
		var k: String = mine[i]
		emp.districts[k]["owner"] = "neutre"
		if not emp.is_legal_bar(k):
			emp.districts[k]["speakeasy"] = false
		lost.append(String(E.DISTRICTS[k]["nom"]))
	var stolen := maxf(0.0, main.money) * 0.3
	main.pay_dirty_first(stolen)
	emp.update_guards()
	main.refresh_speakeasy_sites()
	main.headline("SCISSION DANS LA FAMILLE DE JOE'S", "Profitant de l'incarcération du patron, %s a fait sécession en emportant %s, %d homme(s) et %s." % [nm, main._usd(stolen), gone.size(), ("les quartiers de " + ", ".join(lost)) if not lost.is_empty() else "ses contacts"])
	main._event_dialog("Trahison", "Ton commando a échoué. %s a fait sécession.\n\nPartis avec lui : %s.\nQuartiers perdus : %s.\nArgent volé : %s." % [nm, ", ".join(gone) if not gone.is_empty() else "personne", ", ".join(lost) if not lost.is_empty() else "aucun", main._usd(stolen)], [["Il me le paiera", func(): pass]])


func on_boss_release() -> void:
	# à la sortie de prison : on règle ses comptes avec ceux qui ont trahi
	for role in lts.keys():
		var l: Dictionary = lts[role]
		if not bool(l.get("traitre", false)):
			continue
		var r2: String = role
		main._event_dialog("Le retour du patron", "%s a tenu la famille pendant ton absence… et s'est servi : %s ont disparu de la caisse.\n\nQue fais-tu de lui ?" % [l["nom"], main._usd(float(l.get("magot", 0.0)))], [
			["Le liquider et récupérer le magot", func(): _release_answer(r2, 0)],
			["Lui pardonner (loyauté +40)", func(): _release_answer(r2, 1)]])


func _release_answer(role: String, ch: int) -> void:
	if not has_lt(role):
		return
	var l: Dictionary = lts[role]
	if ch == 0:
		main.money += float(l.get("magot", 0.0))
		main.show_banner("%s ne trahira plus personne. Le magot revient dans ta caisse." % l["nom"])
		lts.erase(role)
		main.heat = minf(100.0, float(main.heat) + 6.0)
		for m in emp.men:
			m["loyaute"] = minf(100.0, float(m["loyaute"]) + 5.0)
	else:
		l["traitre"] = false
		l["magot"] = 0.0
		l["loyaute"] = minf(100.0, float(l["loyaute"]) + 40.0)
		l["ambition"] = maxf(0.0, float(l["ambition"]) - 30.0)
		main.show_banner("%s baisse les yeux et te remercie. On verra combien de temps ça dure." % l["nom"])
	emp.refresh()


func _lts_day() -> void:
	if emp.boss_in_prison():
		_prison_lts_day()
		return
	var power_f: float = emp.owned().size() / 4.0
	for role in lts.keys():
		var l: Dictionary = lts[role]
		l["ambition"] = minf(100.0, float(l["ambition"]) + 0.6 + 0.4 * power_f)
		if float(l["ambition"]) > 60.0:
			l["loyaute"] = maxf(0.0, float(l["loyaute"]) - 0.5)
		elif main.money >= 0.0:
			l["loyaute"] = minf(90.0, float(l["loyaute"]) + 0.4)
		if float(l["ambition"]) - float(l["loyaute"]) > 35.0 and randf() < 0.3 and not main.ui["dialog"].visible:
			_lt_crisis(role)
			return


func _lt_crisis(role: String) -> void:
	var l: Dictionary = lts[role]
	var txt := "%s, ton %s, devient gourmand. « J'ai fait la fortune de cette famille, patron. Je veux ma part. »\n\nAmbition %d %%, loyauté %d %%." % [l["nom"], String(E.LIEUTENANTS[role]["titre"]).to_lower(), int(l["ambition"]), int(l["loyaute"])]
	main._event_dialog("Un lieutenant trop ambitieux", txt, [
		["Doubler sa part (salaire ×2)", func(): _lt_answer(role, 0)],
		["Lui céder un quartier", func(): _lt_answer(role, 1)],
		["Le faire disparaître", func(): _lt_answer(role, 2)],
		["Ne rien faire", func(): _lt_answer(role, 3)]])


func _lt_answer(role: String, ch: int) -> void:
	if not has_lt(role):
		return
	var l: Dictionary = lts[role]
	var nm: String = l["nom"]
	match ch:
		0:
			l["salaire"] = float(l["salaire"]) * 2.0
			l["ambition"] = maxf(0.0, float(l["ambition"]) - 35.0)
			l["loyaute"] = minf(100.0, float(l["loyaute"]) + 20.0)
			main.show_banner("%s empoche sa nouvelle part, satisfait… pour l'instant." % nm)
		1:
			var mine: Array = emp.owned()
			if mine.is_empty():
				main.show_banner("Tu n'as aucun quartier à céder : %s claque la porte et rejoint un rival." % nm)
				_lt_betray(role)
				return
			var k: String = mine[randi() % mine.size()]
			emp.districts[k]["owner"] = "neutre"
			if not emp.is_legal_bar(k):
				emp.districts[k]["speakeasy"] = false
			l["ambition"] = maxf(0.0, float(l["ambition"]) - 60.0)
			l["loyaute"] = minf(100.0, float(l["loyaute"]) + 25.0)
			main.refresh_speakeasy_sites()
			main.show_banner("%s prend %s pour lui : il reste fidèle, mais le quartier ne te rapporte plus rien." % [nm, E.DISTRICTS[k]["nom"]])
		2:
			lts.erase(role)
			main.heat = minf(100.0, float(main.heat) + 10.0)
			emp.evidence = minf(100.0, emp.evidence + 5.0)
			for r2 in lts:
				lts[r2]["loyaute"] = minf(100.0, float(lts[r2]["loyaute"]) + 10.0)
			main.show_banner("On a retrouvé la voiture de %s dans le lac Michigan. Les autres lieutenants ont compris le message." % nm)
			emp._log("%s a « disparu »." % nm)
		_:
			if randf() < 0.5:
				_lt_betray(role)
			else:
				l["ambition"] = maxf(0.0, float(l["ambition"]) - 10.0)
				main.show_banner("%s ravale sa colère. Pour cette fois." % nm)
	emp.refresh()


func _lt_betray(role: String) -> void:
	var l: Dictionary = lts[role]
	var stolen := maxf(0.0, float(main.money) * 0.2)
	main.pay_dirty_first(stolen)
	lts.erase(role)
	var alive: Array = emp._alive_rivals()
	var to := ""
	if not alive.is_empty():
		to = alive[randi() % alive.size()]
		emp.rivals[to]["men"] = float(emp.rivals[to]["men"]) + 3.0
	main.show_banner("TRAHISON ! %s file avec %s de la caisse%s." % [l["nom"], main._usd(stolen), (" et rejoint " + String(E.RIVALS[to]["nom"])) if to != "" else ""])
	emp._log("%s nous a trahis." % l["nom"])


# ================================================================== DIPLOMATIE

func eff_opinion(r: String) -> float:
	var o := float(rel[r]["opinion"])
	if r == "novak":
		o += emp.owned().size() * 3.0
	return o + emp.coll_bonus("opinion")


func etat(r: String) -> String:
	var st := String(rel[r]["etat"])
	if st in ["treve", "alliance", "guerre"] and _day() >= int(rel[r]["until"]):
		rel[r]["etat"] = "neutre"
		rel[r]["contre"] = ""
		return "neutre"
	return st


func at_peace(r: String) -> bool:
	return rel.has(r) and etat(r) in ["treve", "alliance", "famille"]


func at_war(r: String) -> bool:
	return rel.has(r) and etat(r) == "guerre"


func offend(r: String, amount: float) -> void:
	if not rel.has(r):
		return
	emp.add_rancune(r, amount)
	rel[r]["opinion"] = clampf(float(rel[r]["opinion"]) - amount * float(E.PERSONALITIES[r]["rancune"]), -100.0, 100.0)
	if at_peace(r):
		rel[r]["etat"] = "guerre"
		rel[r]["until"] = _day() + 5
		main.show_banner("Tu as rompu la paix avec %s : c'est la guerre !" % E.RIVALS[r]["nom"])


func _dip_price(r: String, base: float) -> float:
	return snappedf(base * float(E.PERSONALITIES[r]["prix"]) * _era(), 5.0)


func _pay(cost: float) -> bool:
	if main.dirty_cash() < cost:
		main.show_banner("Pas assez d'argent.")
		return false
	main.pay_dirty(cost)
	return true


func dip_gift(r: String) -> void:
	if not _pay(_dip_price(r, 60.0)):
		return
	var g := 12.0 * float(E.PERSONALITIES[r]["cadeau"]) + (5.0 if has_lt("consigliere") else 0.0)
	rel[r]["opinion"] = clampf(float(rel[r]["opinion"]) + g, -100.0, 100.0)
	main.show_banner("%s accepte ta caisse de champagne. (opinion +%d)" % [E.RIVALS[r]["boss"], int(g)])
	emp.refresh()


func dip_truce(r: String) -> void:
	if eff_opinion(r) < -20.0 or not _pay(_dip_price(r, 150.0)):
		return
	rel[r]["etat"] = "treve"
	rel[r]["until"] = _day() + 10
	rel[r]["opinion"] = minf(100.0, float(rel[r]["opinion"]) + 5.0)
	main.show_banner("Trêve signée avec %s pour 10 jours : ni attaques, ni braquages entre vous." % E.RIVALS[r]["nom"])
	emp.refresh()


func dip_alliance(r: String, target: String) -> void:
	if eff_opinion(r) < 20.0 or not _pay(_dip_price(r, 300.0)):
		return
	rel[r]["etat"] = "alliance"
	rel[r]["until"] = _day() + 10
	rel[r]["contre"] = target
	offend(target, 10.0)
	main.show_banner("Alliance avec %s contre %s pour 10 jours : ils vont s'en prendre à leurs quartiers." % [E.RIVALS[r]["nom"], E.RIVALS[target]["nom"]])
	emp.refresh()


func dip_buy(r: String, k: String) -> void:
	var price := _dip_price(r, float(E.DISTRICTS[k]["richesse"]) * 300.0)
	if eff_opinion(r) < 10.0 or not _pay(price):
		return
	emp.districts[k]["owner"] = "joueur"
	emp.districts[k]["defense"] = 0
	rel[r]["opinion"] = float(rel[r]["opinion"]) - 5.0
	main.show_banner("%s te cède %s contre %s. Une poignée de main, pas un coup de feu." % [E.RIVALS[r]["boss"], E.DISTRICTS[k]["nom"], main._usd(price)])
	emp._log("%s racheté à %s." % [E.DISTRICTS[k]["nom"], E.RIVALS[r]["nom"]])
	emp.refresh()


func dip_marriage(r: String) -> void:
	if eff_opinion(r) < 45.0 or not _pay(_dip_price(r, 600.0)):
		return
	rel[r]["etat"] = "famille"
	rel[r]["opinion"] = minf(100.0, float(rel[r]["opinion"]) + 30.0)
	main.show_banner("Grand mariage à la cathédrale du Saint-Nom : ta nièce épouse le fils de %s. Vos familles sont liées." % E.RIVALS[r]["boss"])
	emp._log("Mariage arrangé avec %s." % E.RIVALS[r]["nom"])
	emp.refresh()


func dip_war(r: String) -> void:
	rel[r]["etat"] = "guerre"
	rel[r]["until"] = _day() + 5
	rel[r]["opinion"] = clampf(float(rel[r]["opinion"]) - 40.0, -100.0, 100.0)
	main.show_banner("Tu déclares la guerre à %s ! Tes attaques contre eux sont plus fortes pendant 5 jours… les leurs aussi." % E.RIVALS[r]["nom"])
	emp.refresh()


func _dip_day() -> void:
	for r in rel:
		var o := float(rel[r]["opinion"])
		rel[r]["opinion"] = move_toward(o, 0.0, 1.0)
		etat(r)


func ally_target(r: String) -> String:
	if rel.has(r) and etat(r) == "alliance":
		return String(rel[r]["contre"])
	return ""


# ================================================================== ÉLECTIONS MUNICIPALES

func _cal_now() -> int:
	return int(main.cal_days)


func _elec_days(i: int) -> int:
	var dd: Array = E.ELECTIONS[i]["date"]
	return int(main.days_from_date(dd[0], dd[1], dd[2]))


func current_campaign() -> int:
	for i in E.ELECTIONS.size():
		if elec_done.has(i):
			continue
		var left := _elec_days(i) - _cal_now()
		if left <= E.CAMPAIGN_DAYS:
			return i
		return -1
	return -1


func elec_chance() -> float:
	if elec.is_empty():
		return 0.3
	var f := float(elec["fonds"])
	var c := 0.3 + f / (f + 1500.0 * _era()) * 0.45 + int(elec["smear"]) * 0.06 + (0.08 if has_contact("journaliste") else 0.0)
	return clampf(c, 0.05, 0.9)


func donate(amount: float) -> void:
	var i := current_campaign()
	if i < 0:
		return
	var cost := amount * _era()
	if not _pay(cost):
		return
	if elec.is_empty() or int(elec["idx"]) != i:
		elec = {"idx": i, "fonds": 0.0, "smear": 0}
	elec["fonds"] = float(elec["fonds"]) + cost
	main.show_banner("Ton enveloppe finance les affiches et les distributions de dindes de %s." % E.ELECTIONS[i]["ami"])
	emp.refresh()


func smear() -> void:
	var i := current_campaign()
	if i < 0:
		return
	if not _pay(150.0 * _era()):
		return
	if elec.is_empty() or int(elec["idx"]) != i:
		elec = {"idx": i, "fonds": 0.0, "smear": 0}
	elec["smear"] = int(elec["smear"]) + 1
	if randf() < 0.2:
		emp.evidence = minf(100.0, emp.evidence + 8.0)
		main.heat = minf(100.0, float(main.heat) + 5.0)
		main.show_banner("Ton homme s'est fait prendre en train de coller des tracts diffamatoires. Ça va jaser…")
	else:
		main.show_banner("Une « révélation » sur %s fait la une des journaux." % E.ELECTIONS[i]["reforme"])
	emp.refresh()


func _elections_day() -> void:
	for i in E.ELECTIONS.size():
		if elec_done.has(i):
			continue
		if _cal_now() >= _elec_days(i):
			elec_done.append(i)
			var involved := not elec.is_empty() and int(elec["idx"]) == i
			var ch := elec_chance() if involved else 0.4
			var ami: String = E.ELECTIONS[i]["ami"]
			var ref: String = E.ELECTIONS[i]["reforme"]
			var txt := ""
			if randf() < ch:
				mayor = "ami"
				mayor_name = ami
				txt = "%s est élu maire de Chicago ! Un homme « compréhensif » : la police lève le pied et les contrats publics pleuvent sur tes amis." % ami
			else:
				mayor = "reforme"
				mayor_name = ref
				txt = "Le réformateur %s remporte la mairie et promet de « nettoyer la ville ». La police va redoubler de zèle." % ref
				if involved and float(elec["fonds"]) > 0.0:
					main.heat = minf(100.0, float(main.heat) + 20.0)
					emp.evidence = minf(100.0, emp.evidence + 10.0)
					txt += "\n\nPire : le nouveau maire sait que tu as financé son adversaire. Il compte bien se venger."
			elec = {}
			if not main.ui["dialog"].visible:
				main._event_dialog("Élection municipale", txt, [["Voir la suite", func(): emp.refresh()]])
			else:
				main.show_banner(txt)
			emp._log("Élection : %s maire." % mayor_name)
			return


# ================================================================== AFFAIRES DE L'APRÈS-PROHIBITION

func biz_available(id: String) -> String:
	var b: Dictionary = E.BUSINESSES[id]
	if not main.repealed():
		return "Disponible après la fin de la Prohibition (décembre 1933)."
	if emp.owned(false).size() < int(b.get("quartiers", 0)):
		return "Il faut contrôler au moins %d quartiers." % int(b["quartiers"])
	var req := String(b.get("requis", ""))
	if req != "" and not biz.has(req):
		return "Il faut d'abord : %s." % E.BUSINESSES[req]["nom"]
	return ""


func buy_biz(id: String) -> void:
	if biz.has(id) or biz_available(id) != "":
		return
	var cost := float(E.BUSINESSES[id]["prix"]) * _era()
	if not _pay(cost):
		return
	biz.append(id)
	main.xp_gain("investissement", 4.0)
	emp._log("Nouvelle affaire : %s." % E.BUSINESSES[id]["nom"])
	if id == "vegas" and not vegas_done:
		vegas_done = true
		main._event_dialog("Las Vegas", "Ta Cadillac roule dans le désert du Nevada. Au bout de la route, une ville de néons pousse au milieu de nulle part, et ton hôtel-casino en est le joyau.\n\nDe Maxwell Street à Las Vegas : tu as bâti un véritable empire. Félicitations, patron !", [["Continuer", func(): main.show_banner("Viva Las Vegas !")]])
	else:
		main.show_banner("%s est à toi." % E.BUSINESSES[id]["nom"])
	emp.refresh()


func _biz_day() -> float:
	var total := 0.0
	for id in biz:
		var b: Dictionary = E.BUSINESSES[id]
		var g := float(b["jour"]) * _era()
		if b.get("variable", false):
			g *= randf_range(0.0, 2.0)
		total += g
		main.heat = minf(100.0, float(main.heat) + float(b["heat"]) * float(main.heat_mult()))
	if mayor == "ami":
		total += 50.0 * _era()
	main.money += total
	main.book("affaires", total)
	emp.dirty_income(total)
	return total


# ================================================================== JOURNÉE ET SAUVEGARDE

func on_day() -> String:
	_contacts_day()
	_lts_day()
	_dip_day()
	_elections_day()
	if _day() % 7 == 0:
		_refresh_cands()
	var b := _biz_day()
	return ("affaires +%s" % main._usd(b)) if b > 0.0 else ""


func save_data() -> Dictionary:
	return {"contacts": contacts, "last_raid_block": last_raid_block, "runs": runs, "lts": lts, "rel": rel, "elec_done": elec_done,
		"elec": elec, "mayor": mayor, "mayor_name": mayor_name, "biz": biz, "vegas": vegas_done, "laws": laws, "law_vote": law_vote, "law_cd": law_cd}


func load_data(d: Dictionary) -> void:
	if d.is_empty():
		return
	laws = []
	for lw in d.get("laws", []):
		if E.LAWS.has(String(lw)):
			laws.append(String(lw))
	law_vote = {}
	var lv = d.get("law_vote", {})
	if typeof(lv) == TYPE_DICTIONARY and lv.has("id") and E.LAWS.has(String(lv["id"])):
		law_vote = {"id": String(lv["id"]), "jour": int(lv.get("jour", 0))}
	law_cd = int(d.get("law_cd", 0))
	contacts = {}
	var cd: Dictionary = d.get("contacts", {})
	for k in cd:
		if E.CONTACTS.has(k):
			contacts[k] = {"next": int(cd[k].get("next", 0))}
	last_raid_block = int(d.get("last_raid_block", -100))
	runs = []
	for rn in d.get("runs", []):
		if E.ROUTES.has(String(rn.get("route", ""))):
			var ids := []
			for x in rn.get("ids", []):
				ids.append(int(x))
			runs.append({"route": String(rn["route"]), "qty": int(rn.get("qty", 0)), "start": float(rn.get("start", 0.0)), "end": float(rn.get("end", 0.0)), "ids": ids})
	lts = {}
	var ld: Dictionary = d.get("lts", {})
	for role in ld:
		if E.LIEUTENANTS.has(role):
			lts[role] = {"nom": String(ld[role].get("nom", "?")), "loyaute": float(ld[role].get("loyaute", 60)), "ambition": float(ld[role].get("ambition", 20)), "salaire": float(ld[role].get("salaire", 10)),
				"magot": float(ld[role].get("magot", 0.0)), "traitre": bool(ld[role].get("traitre", false))}
	var rd: Dictionary = d.get("rel", {})
	for r in rd:
		if rel.has(r):
			rel[r] = {"opinion": float(rd[r].get("opinion", 0)), "etat": String(rd[r].get("etat", "neutre")), "until": int(rd[r].get("until", 0)), "contre": String(rd[r].get("contre", ""))}
	elec_done = []
	for i in d.get("elec_done", []):
		elec_done.append(int(i))
	elec = {}
	var ed = d.get("elec", {})
	if typeof(ed) == TYPE_DICTIONARY and ed.has("idx"):
		elec = {"idx": int(ed["idx"]), "fonds": float(ed.get("fonds", 0.0)), "smear": int(ed.get("smear", 0))}
	mayor = String(d.get("mayor", "neutre"))
	mayor_name = String(d.get("mayor_name", ""))
	biz = []
	for b in d.get("biz", []):
		if E.BUSINESSES.has(b):
			biz.append(String(b))
	vegas_done = bool(d.get("vegas", false))


func skip_past_elections() -> void:
	# nouvelle partie ou ancienne sauvegarde : les élections déjà passées ne comptent pas
	for i in E.ELECTIONS.size():
		if _cal_now() >= _elec_days(i) and not elec_done.has(i):
			elec_done.append(i)


# ================================================================== ONGLETS DE LA FENÊTRE « LA FAMILLE »

func _fixed(n: Control, w: float) -> Control:
	n.custom_minimum_size.x = w
	return n


func tab_network(c: VBoxContainer) -> void:
	c.add_child(main._lbl("Le réseau de corruption", 20, GOLD))
	c.add_child(main._wrap("Chaque contact touche une enveloppe chaque semaine (payée automatiquement le matin). Une enveloppe manquée, et il te lâche… en se vengeant. L'embauche coûte deux semaines d'avance.", 13, MUTED))
	for id in E.CONTACTS:
		var cid: String = id
		var cd: Dictionary = E.CONTACTS[id]
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		r.add_child(_fixed(main._lbl("%s\n%s" % [cd["nom"], cd["role"]], 14, GOLD if has_contact(id) else CREAM), 260))
		r.add_child(_fixed(main._wrap(cd["info"], 12, MUTED, 420), 430))
		var week := float(cd["semaine"]) * _era()
		if has_contact(id):
			r.add_child(_fixed(main._lbl("%s / semaine\nprochain paiement : jour %d" % [main._usd(week), int(contacts[id]["next"])], 13, GREEN), 200))
			r.add_child(main._btn("Ne plus payer", func(): drop_contact(cid), 13))
		else:
			var b = main._btn("Acheter · %s puis %s / semaine" % [main._usd(week * 2.0), main._usd(week)], func(): hire_contact(cid), 13)
			b.disabled = main.dirty_cash() < week * 2.0
			r.add_child(b)
		c.add_child(r)
	_laws_panel(c)
	if main.civ != null:
		main.civ.tab(c)
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("La mairie", 20, GOLD))
	var mtxt := "Pas de maire « ami » pour l'instant."
	if mayor == "ami":
		mtxt = "Le maire %s est un ami : pression −25 %%, contrats publics +%s par jour." % [mayor_name, main._usd(50.0 * _era())]
	elif mayor == "reforme":
		mtxt = "Le maire réformateur %s te mène la vie dure : pression +30 %%, preuves fédérales +25 %%." % mayor_name
	c.add_child(main._lbl(mtxt, 15, GREEN if mayor == "ami" else (RED if mayor == "reforme" else CREAM)))
	var i := current_campaign()
	if i < 0:
		var next_i := -1
		for j in E.ELECTIONS.size():
			if not elec_done.has(j):
				next_i = j
				break
		if next_i >= 0:
			var dd: Array = E.ELECTIONS[next_i]["date"]
			c.add_child(main._lbl("Prochaine élection municipale : %d %s %d (la campagne s'ouvre %d jours avant)." % [dd[2], D.MONTHS[dd[1] - 1], dd[0], E.CAMPAIGN_DAYS], 14, MUTED))
		return
	var el: Dictionary = E.ELECTIONS[i]
	var left := _elec_days(i) - _cal_now()
	c.add_child(main._lbl("CAMPAGNE EN COURS — scrutin dans %d jours" % left, 16, RED))
	c.add_child(main._wrap("%s (« compréhensif ») affronte %s (réformateur). Finance ton candidat ou salis son adversaire. Chances actuelles de %s : %d %%." % [el["ami"], el["reforme"], el["ami"], int(elec_chance() * 100)], 14, CREAM))
	if not elec.is_empty():
		c.add_child(main._lbl("Déjà versé : %s · coups bas : %d" % [main._usd(float(elec["fonds"])), int(elec["smear"])], 13, MUTED))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for amt in [100.0, 300.0, 1000.0]:
		var a: float = amt
		var b2 = main._btn("Donner %s" % main._usd(a * _era()), func(): donate(a), 14)
		b2.disabled = main.money < a * _era()
		h.add_child(b2)
	var b3 = main._btn("Salir %s · %s (risqué)" % [el["reforme"], main._usd(150.0 * _era())], smear, 14)
	b3.disabled = main.money < 150.0 * _era()
	h.add_child(b3)
	c.add_child(h)


func tab_smuggle(c: VBoxContainer) -> void:
	c.add_child(main._lbl("Contrebande depuis le Canada", 20, GOLD))
	c.add_child(main._wrap("Le whisky canadien est le meilleur (%s). Choisis une route, une quantité et une escorte d'hommes libres : la douane peut saisir la cargaison, les familles rivales peuvent la voler (l'escorte réduit ce risque). Le capitaine du port, dans ton réseau, divise le risque de douane par deux." % main._stars(E.SMUGGLE_QUALITY), 13, MUTED))
	var map := Control.new()
	map.custom_minimum_size = Vector2(840, 360)
	c.add_child(map)
	var bg := ColorRect.new()
	bg.color = Color(0.2, 0.18, 0.14)
	bg.size = Vector2(840, 360)
	map.add_child(bg)
	var canada := ColorRect.new()
	canada.color = Color(0.26, 0.22, 0.2)
	canada.position = Vector2(520, 0)
	canada.size = Vector2(320, 90)
	map.add_child(canada)
	for lk in [[Vector2(250, 10), Vector2(150, 260), "LAC MICHIGAN"], [Vector2(560, 150), Vector2(200, 60), "LAC ÉRIÉ"], [Vector2(700, 85), Vector2(18, 60), ""]]:
		var lr := ColorRect.new()
		lr.color = Color(0.18, 0.3, 0.45)
		lr.position = lk[0]
		lr.size = lk[1]
		map.add_child(lr)
		if lk[2] != "":
			var ll = main._lbl(lk[2], 12, Color(0.6, 0.75, 0.9))
			ll.position = lk[0] + Vector2(8, 8)
			map.add_child(ll)
	var cl = main._lbl("CANADA", 16, Color(0.9, 0.85, 0.75))
	cl.position = Vector2(560, 8)
	map.add_child(cl)
	var cols := {"hors_bord": Color(0.4, 0.8, 1.0), "camions": Color(0.95, 0.75, 0.35), "cargo": Color(0.6, 0.9, 0.6), "avion": Color(0.95, 0.5, 0.8)}
	for rid in E.ROUTES:
		var line := Line2D.new()
		line.width = 5.0 if rid == sel_route else 2.0
		var lc: Color = cols[rid]
		line.default_color = lc if rid == sel_route else lc.darkened(0.45)
		for pnm in E.ROUTES[rid]["chemin"]:
			line.add_point(E.SMUGGLE_POINTS[pnm] + Vector2(0, 0))
		map.add_child(line)
	for pn in E.SMUGGLE_POINTS:
		var dot := ColorRect.new()
		dot.color = GOLD
		dot.position = E.SMUGGLE_POINTS[pn] - Vector2(5, 5)
		dot.size = Vector2(10, 10)
		map.add_child(dot)
		var nm := {"windsor": "Windsor", "detroit": "Détroit", "toledo": "Toledo", "gary": "Gary", "lac": "", "chicago": "CHICAGO", "aerodrome": "Aérodrome"}
		if String(nm[pn]) != "":
			var pl = main._lbl(nm[pn], 13, CREAM)
			pl.position = E.SMUGGLE_POINTS[pn] + Vector2(8, -8)
			map.add_child(pl)
	for rn in runs:
		var path: Array = E.ROUTES[rn["route"]]["chemin"]
		var frac := clampf((float(main.game_min) - float(rn["start"])) / maxf(1.0, float(rn["end"]) - float(rn["start"])), 0.0, 1.0)
		var pos := _along(path, frac)
		var truck := ColorRect.new()
		truck.color = Color(1, 0.3, 0.2)
		truck.position = pos - Vector2(7, 7)
		truck.size = Vector2(14, 14)
		map.add_child(truck)
	c.add_child(main._lbl("Route", 16, GOLD))
	for rid2 in E.ROUTES:
		var rr: String = rid2
		var rd: Dictionary = E.ROUTES[rid2]
		var risks := route_risks(rid2, sel_escort)
		var b = main._btn("%s — %d h · jusqu'à %d bouteilles · frais %s · douane %d %% · rivaux %d %%" % [rd["nom"], int(float(rd["heures"]) * mult("mission_time")), int(rd["capacite"]), main._usd(float(rd["frais"]) * _era()), int(risks.x * 100), int(risks.y * 100)], func(): _pick_route(rr), 13)
		b.toggle_mode = true
		b.button_pressed = rid2 == sel_route
		c.add_child(b)
	var cap := int(E.ROUTES[sel_route]["capacite"])
	var qh := HBoxContainer.new()
	qh.add_theme_constant_override("separation", 6)
	qh.add_child(main._lbl("Quantité : ", 15, GOLD))
	for q in [12, 24, 48, 72, 144]:
		if q > cap:
			continue
		var qq: int = q
		var qb = main._btn("%d" % q, func(): _pick_qty(qq), 14)
		qb.toggle_mode = true
		qb.button_pressed = sel_qty == q
		qh.add_child(qb)
	qh.add_child(main._lbl("   Escorte : ", 15, GOLD))
	var nfree: int = emp.men_at("libre").size()
	for e in 4:
		var ee: int = e
		var eb = main._btn("%d" % e, func(): _pick_escort(ee), 14)
		eb.toggle_mode = true
		eb.button_pressed = sel_escort == e
		eb.disabled = e > nfree
		qh.add_child(eb)
	c.add_child(qh)
	var qty := mini(sel_qty, cap)
	var cost := run_cost(sel_route, qty)
	var lb = main._btn("Lancer l'expédition : %d bouteilles · %s" % [qty, main._usd(cost)], launch_run, 16)
	lb.disabled = main.money < cost
	c.add_child(lb)


func _along(path: Array, frac: float) -> Vector2:
	var pts := []
	for p in path:
		pts.append(E.SMUGGLE_POINTS[p])
	var total := 0.0
	for i in pts.size() - 1:
		var pa: Vector2 = pts[i]
		var pb: Vector2 = pts[i + 1]
		total += pa.distance_to(pb)
	var dist := total * frac
	for i2 in pts.size() - 1:
		var qa: Vector2 = pts[i2]
		var qb: Vector2 = pts[i2 + 1]
		var seg := qa.distance_to(qb)
		if dist <= seg:
			return qa.lerp(qb, dist / maxf(seg, 0.001))
		dist -= seg
	return pts[pts.size() - 1]


func _pick_route(r: String) -> void:
	sel_route = r
	emp.refresh()


func _pick_qty(q: int) -> void:
	sel_qty = q
	emp.refresh()


func _pick_escort(n: int) -> void:
	sel_escort = n
	emp.refresh()


func tab_lieutenants(c: VBoxContainer) -> void:
	c.add_child(main._lbl("Les lieutenants", 20, GOLD))
	c.add_child(main._wrap("Des hommes de confiance aux postes clés, avec un bonus permanent. Leur ambition grandit avec ton empire : si elle dépasse trop leur loyauté, ils réclameront leur part… ou te trahiront.", 13, MUTED))
	for role in E.LIEUTENANTS:
		var ro: String = role
		var ld: Dictionary = E.LIEUTENANTS[role]
		c.add_child(main._lbl("%s — %s" % [ld["titre"], ld["info"]], 14, GOLD))
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		if has_lt(role):
			var l: Dictionary = lts[role]
			r.add_child(_fixed(main._lbl("   " + String(l["nom"]), 15, CREAM), 300))
			r.add_child(_fixed(main._lbl("loyauté %d %%" % int(l["loyaute"]), 13, GREEN if float(l["loyaute"]) >= 50.0 else RED), 110))
			r.add_child(_fixed(main._lbl("ambition %d %%" % int(l["ambition"]), 13, RED if float(l["ambition"]) > 60.0 else CREAM), 120))
			r.add_child(_fixed(main._lbl("%s / jour" % main._usd(float(l["salaire"]) * float(main.wage_mult())), 13), 90))
			r.add_child(main._btn("Augmenter (+25 %)", func(): lt_raise(ro), 12))
			r.add_child(main._btn("Renvoyer", func(): lt_fire(ro), 12))
		elif lt_cands.has(role):
			var cd: Dictionary = lt_cands[role]
			r.add_child(_fixed(main._lbl("   Candidat : " + String(cd["nom"]), 14, MUTED), 360))
			r.add_child(_fixed(main._lbl("loyauté %d %% · ambition %d %% · %s / jour" % [int(cd["loyaute"]), int(cd["ambition"]), main._usd(float(cd["salaire"]))], 13, MUTED), 330))
			var hb = main._btn("Engager · %s" % main._usd(lt_signing(role)), func(): hire_lt(ro), 13)
			hb.disabled = main.dirty_cash() < lt_signing(role)
			r.add_child(hb)
		c.add_child(r)


func tab_diplomacy(c: VBoxContainer) -> void:
	c.add_child(main._lbl("Diplomatie", 20, GOLD))
	c.add_child(main._wrap("L'opinion de chaque boss rival va de −100 à +100 et revient lentement vers 0. Attaquer un quartier ou braquer un camion d'une famille la fait chuter, et rompt une trêve. Une trêve, une alliance ou un mariage empêchent toute attaque entre vous.", 13, MUTED))
	var names := {"neutre": "neutralité", "treve": "trêve", "alliance": "alliance", "famille": "liés par un mariage", "guerre": "GUERRE"}
	for r in E.RIVALS:
		if not emp.rival_known(r):
			continue
		var rr: String = r
		var rd: Dictionary = E.RIVALS[r]
		var pers: Dictionary = E.PERSONALITIES[r]
		c.add_child(HSeparator.new())
		if not emp.rivals[r]["alive"]:
			c.add_child(main._lbl("%s — anéantis." % rd["nom"], 15, MUTED))
			continue
		var st := etat(r)
		var until_txt := (" jusqu'au jour %d" % int(rel[r]["until"])) if st in ["treve", "alliance", "guerre"] else ""
		if st == "alliance":
			until_txt += " contre " + String(E.RIVALS[rel[r]["contre"]]["nom"]) if E.RIVALS.has(rel[r]["contre"]) else ""
		var rcol: Color = rd["col"]
		c.add_child(main._lbl("%s — %s, %s · %s" % [rd["nom"], rd["boss"], pers["type"].to_lower(), E.CITIES[emp.rival_city(r)]["nom"]], 17, rcol.lightened(0.3)))
		c.add_child(main._wrap(pers["info"], 12, MUTED))
		var eo := eff_opinion(r)
		c.add_child(main._lbl("Opinion : %+d · relation : %s%s" % [int(eo), names.get(st, st), until_txt], 14, GREEN if eo > 20.0 else (RED if eo < -20.0 else CREAM)))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		var gb = main._btn("Cadeau · %s" % main._usd(_dip_price(r, 60.0)), func(): dip_gift(rr), 13)
		h.add_child(gb)
		var tb = main._btn("Trêve 10 j · %s" % main._usd(_dip_price(r, 150.0)), func(): dip_truce(rr), 13)
		tb.disabled = eo < -20.0 or at_peace(r)
		h.add_child(tb)
		var mb = main._btn("Mariage arrangé · %s" % main._usd(_dip_price(r, 600.0)), func(): dip_marriage(rr), 13)
		mb.disabled = eo < 45.0 or st == "famille"
		h.add_child(mb)
		var wb = main._btn("Déclarer la guerre", func(): dip_war(rr), 13)
		wb.disabled = st == "guerre"
		h.add_child(wb)
		c.add_child(h)
		var h2 := HBoxContainer.new()
		h2.add_theme_constant_override("separation", 6)
		for t in E.RIVALS:
			if t == r or not emp.rivals[t]["alive"] or emp.rival_city(t) != emp.rival_city(r):
				continue
			var tt: String = t
			var ab = main._btn("Alliance contre %s · %s" % [E.RIVALS[t]["nom"], main._usd(_dip_price(r, 300.0))], func(): dip_alliance(rr, tt), 13)
			ab.disabled = eo < 20.0 or st == "alliance"
			h2.add_child(ab)
		for k in emp.districts:
			if emp.districts[k]["owner"] != r:
				continue
			var kk: String = k
			var price := _dip_price(r, float(E.DISTRICTS[k]["richesse"]) * 300.0)
			var bb = main._btn("Racheter %s · %s" % [E.DISTRICTS[k]["nom"], main._usd(price)], func(): dip_buy(rr, kk), 13)
			bb.disabled = eo < 10.0 or main.money < price
			h2.add_child(bb)
		c.add_child(h2)
		c.add_child(main._lbl("Seuils : trêve à −20, rachat de quartier à +10, alliance à +20, mariage à +45.", 11, MUTED))


func tab_business(c: VBoxContainer) -> void:
	c.add_child(main._lbl("Les affaires de l'après-Prohibition", 20, GOLD))
	c.add_child(main._wrap("Quand l'alcool redeviendra légal, il faudra trouver d'autres sources de revenus : le jeu, les paris, les syndicats… et un jour, peut-être, le désert du Nevada.", 13, MUTED))
	for id in E.BUSINESSES:
		var bid: String = id
		var bd: Dictionary = E.BUSINESSES[id]
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		r.add_child(_fixed(main._lbl(bd["nom"], 15, GOLD if biz.has(id) else CREAM), 330))
		r.add_child(_fixed(main._lbl("≈ %s / jour" % main._usd(float(bd["jour"]) * _era()), 13, GREEN), 120))
		if biz.has(id):
			r.add_child(main._lbl("✓ à toi", 14, GREEN))
		else:
			var why := biz_available(id)
			var cost := float(bd["prix"]) * _era()
			var b = main._btn("Acheter · %s" % main._usd(cost), func(): buy_biz(bid), 13)
			b.disabled = why != "" or main.money < cost
			r.add_child(b)
			if why != "":
				r.add_child(main._lbl(why, 12, RED))
		c.add_child(r)
		c.add_child(main._wrap("      " + String(bd["info"]), 12, MUTED))
