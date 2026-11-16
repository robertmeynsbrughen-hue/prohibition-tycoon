extends Node
## Le détective privé : payé en argent sale, il se fait embaucher chez une famille rivale (chauffeur, comptable,
## garçon de salle…), l'espionne quelques jours et rapporte un dossier compromettant. Avec ce dossier, au choix :
##   - on fait chanter la famille pour qu'elle cède un de ses quartiers ;
##   - on la pousse à se mettre au vert : pendant quelques jours, ses quartiers sont sans défense
##     (les attaques y ont beaucoup plus de chances de réussir).
## Risque : le détective peut être démasqué (argent perdu, rancune de la famille, détective à l'hôpital un mois).

const E := preload("res://scripts/empire_data.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const MUTED := Color(0.66, 0.6, 0.48)
const GREEN := Color(0.55, 0.9, 0.5)
const RED := Color(1.0, 0.45, 0.35)
const CREAM := Color(0.93, 0.89, 0.78)

const DET_NAME := "Walter Brody"
const COVERS := ["chauffeur", "comptable", "garçon de salle", "livreur de glace", "barbier attitré", "croupier"]
const SPY_DAYS := [6, 10]
const BURN_RISK := 0.18
const DOSSIER_DAYS := 60                  # un dossier se périme : les preuves vieillissent
const FLEE_DAYS := 8
const HIRE := 25000.0                     # engagement, en argent sale
const FEES := 2000.0                      # frais du mois (planques, pots-de-vin, essence), en argent sale

var main
var emp
var hired := false
var mission := {}                         # {r, fin, cover}
var dossiers := {}                        # famille -> jour d'expiration
var fled := {}                            # famille -> {fin, defs: {quartier: défense}}
var hurt_until := 0
var done := 0
var fee_day := 0                          # prochain paiement des frais du mois


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _era() -> float:
	return float(main.era_price_mult())


func hire_price() -> float:
	return HIRE


func spy_price() -> float:
	return 0.0                            # les missions sont couvertes par les frais du mois


func _rname(r: String) -> String:
	return String(E.RIVALS[r]["nom"])


func _targets() -> Array:
	var out: Array = []
	for r in emp._alive_rivals():
		if emp.rival_known(r):
			out.append(r)
	return out


func _their_districts(r: String) -> Array:
	var out: Array = []
	for k in emp.districts:
		if String(emp.districts[k]["owner"]) == r:
			out.append(k)
	return out


# ------------------------------------------------------------------ actions

func hire() -> void:
	if hired or main.dirty_cash() < hire_price():
		return
	main.pay_dirty(hire_price())
	main.book("famille", -hire_price())
	hired = true
	fee_day = _day() + 30
	main.show_banner("%s, ancien de l'agence Pinkerton, travaille désormais pour toi. Discret, patient, et pas trop regardant." % DET_NAME)
	emp.refresh()


func send(r: String) -> void:
	if not hired or not mission.is_empty() or _day() < hurt_until:
		return
	var cover: String = COVERS[randi() % COVERS.size()]
	mission = {"r": r, "fin": _day() + randi_range(SPY_DAYS[0], SPY_DAYS[1]), "cover": cover}
	main.show_banner("%s se fait embaucher comme %s chez %s. Il donnera des nouvelles quand il aura de quoi les faire chanter." % [DET_NAME, cover, _rname(r)])
	emp.refresh()


func blackmail_district(r: String, k: String) -> void:
	# le chantage : la famille cède un quartier plutôt que de voir ses secrets dans la Gazette
	if not dossiers.has(r) or String(emp.districts[k]["owner"]) != r:
		return
	dossiers.erase(r)
	emp.districts[k]["owner"] = "joueur"
	emp.districts[k]["defense"] = 0
	emp.add_rancune(r, 30.0)
	done += 1
	var nm := String(E.DISTRICTS[k]["nom"])
	main.headline("%s SE RETIRE DE %s" % [_rname(r).to_upper(), nm.to_upper()], "Sans un coup de feu, les hommes de %s ont quitté %s cette semaine. Dans le quartier, on parle de photos et de lettres qu'il valait mieux ne pas voir publiées." % [_rname(r), nm])
	main.show_banner("Chantage réussi : %s te cède %s. Ils ne l'oublieront pas (rancune +30)." % [_rname(r), nm])
	main.refresh_speakeasy_sites()
	emp.refresh()


func blackmail_flee(r: String) -> void:
	# la menace de tout révéler pousse la famille à se mettre au vert : ses quartiers restent sans défense
	if not dossiers.has(r):
		return
	dossiers.erase(r)
	var defs := {}
	for k in _their_districts(r):
		defs[k] = int(emp.districts[k]["defense"])
		emp.districts[k]["defense"] = 0
	fled[r] = {"fin": _day() + FLEE_DAYS, "defs": defs}
	emp.rivals[r]["men"] = maxf(1.0, float(emp.rivals[r]["men"]) * 0.7)
	emp.add_rancune(r, 15.0)
	done += 1
	main.headline("LES HOMMES DE %s ONT DISPARU" % _rname(r).to_upper(), "Leurs bars sont fermés, leurs voitures ont quitté la ville : la famille se serait mise au vert « pour raisons de santé », le temps que certaines rumeurs s'éteignent.")
	main.show_banner("%s se met au vert pour %d jours : leurs quartiers sont sans défense. C'est le moment d'attaquer." % [_rname(r), FLEE_DAYS])
	emp.refresh()


# ------------------------------------------------------------------ chaque jour

func on_day() -> String:
	var out := ""
	if hired and _day() >= fee_day:
		fee_day = _day() + 30
		main.pay_dirty_first(FEES)
		main.book("famille", -FEES)
		main.show_banner("Frais du mois de %s réglés en liquide (−%s) : planques, informateurs, essence." % [DET_NAME, main._usd(FEES)])
	if not mission.is_empty() and _day() >= int(mission["fin"]):
		var r := String(mission["r"])
		var cover := String(mission["cover"])
		mission = {}
		if not emp.rivals.has(r) or not bool(emp.rivals[r].get("alive", true)):
			main.show_banner("%s rentre : la famille qu'il espionnait n'existe plus." % DET_NAME)
		elif randf() < BURN_RISK:
			hurt_until = _day() + 30
			emp.add_rancune(r, 20.0)
			main._event_dialog("🕵 %s démasqué" % DET_NAME, "Le « %s » de %s posait trop de questions. On l'a retrouvé dans un fossé près des abattoirs, vivant mais en piteux état.\n\nLe dossier est perdu, %s sait que tu l'espionnais (rancune +20), et ton détective est à l'hôpital pour un mois." % [cover, _rname(r), _rname(r)], [["Sale affaire", func(): pass]])
		else:
			dossiers[r] = _day() + DOSSIER_DAYS
			var secret: String = ["des photos du consigliere avec la femme du juge", "le double de la comptabilité, avec ce qu'ils cachent à leur propre Parrain", "des lettres qui prouvent qu'ils ont donné des hommes à la police", "les reçus d'un compte en Suisse que leurs associés ignorent", "le nom de l'indic qu'ils ont dans la famille d'en face"][randi() % 5]
			main._event_dialog("🕵 Le dossier de %s" % DET_NAME, "Après des jours comme %s chez %s, %s revient avec %s.\n\nCe dossier vaut de l'or pendant %d jours : tu peux t'en servir pour leur faire céder un quartier, ou pour les pousser à se mettre au vert, leurs quartiers sans défense. (Famille → Hommes & armurerie → Détective privé)" % [cover, _rname(r), DET_NAME, secret, DOSSIER_DAYS], [["Parfait", func(): pass]])
	for r2 in dossiers.keys():
		if _day() >= int(dossiers[r2]):
			dossiers.erase(r2)
			main.show_banner("Le dossier sur %s a vieilli : les preuves ne valent plus rien." % _rname(r2))
	for r3 in fled.keys():
		var f: Dictionary = fled[r3]
		if _day() >= int(f["fin"]):
			# ils reviennent : les quartiers qu'ils tiennent encore retrouvent leur défense
			for k in f["defs"]:
				if emp.districts.has(k) and String(emp.districts[k]["owner"]) == r3:
					emp.districts[k]["defense"] = int(f["defs"][k])
			fled.erase(r3)
			main.show_banner("%s est rentré en ville : leurs quartiers sont de nouveau gardés." % _rname(r3))
	return out


func mission_lines() -> Array:
	var out: Array = []
	if not mission.is_empty():
		out.append("Détective chez %s · retour le jour %d" % [_rname(String(mission["r"])), int(mission["fin"])])
	for r in fled:
		out.append("%s au vert · retour le jour %d" % [_rname(r), int(fled[r]["fin"])])
	return out


# ------------------------------------------------------------------ l'onglet

func tab(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🕵 Détective privé", 18, GOLD))
	c.add_child(main._wrap("Un ancien de l'agence Pinkerton qui se fait embaucher chez une famille rivale, l'espionne quelques jours et rapporte de quoi la faire chanter : céder un quartier, ou se mettre au vert et laisser ses quartiers sans défense. Engagement %s d'argent sale, puis %s de frais par mois (missions comprises)." % [main._usd(HIRE), main._usd(FEES)], 12, MUTED))
	if not hired:
		var hb: Button = main._btn("Engager %s · %s sale" % [DET_NAME, main._usd(hire_price())], hire, 15)
		hb.disabled = main.dirty_cash() < hire_price()
		c.add_child(hb)
		return
	if _day() < hurt_until:
		c.add_child(main._lbl("%s est à l'hôpital : de retour dans %d jours." % [DET_NAME, hurt_until - _day()], 14, RED))
	elif not mission.is_empty():
		c.add_child(main._lbl("%s est infiltré chez %s comme %s : retour dans %d jours." % [DET_NAME, _rname(String(mission["r"])), String(mission["cover"]), maxi(0, int(mission["fin"]) - _day())], 14, CREAM))
	else:
		var ts := _targets()
		if ts.is_empty():
			c.add_child(main._lbl("Aucune famille connue à espionner pour l'instant.", 13, MUTED))
		else:
			c.add_child(main._lbl("Envoyer %s espionner (%d à %d jours, risque %d %%) :" % [DET_NAME, SPY_DAYS[0], SPY_DAYS[1], int(BURN_RISK * 100.0)], 14))
			var g := GridContainer.new()
			g.columns = 3
			g.add_theme_constant_override("h_separation", 6)
			g.add_theme_constant_override("v_separation", 4)
			c.add_child(g)
			for r in ts:
				var rr: String = r
				var b: Button = main._btn("%s%s" % [_rname(rr), " (dossier en main)" if dossiers.has(rr) else ""], func(): send(rr), 13)
				b.disabled = dossiers.has(rr)
				b.custom_minimum_size = Vector2(300, 0)
				g.add_child(b)
	# les dossiers en main et ce qu'on peut en faire
	if not dossiers.is_empty():
		c.add_child(HSeparator.new())
		c.add_child(main._lbl("📁 Dossiers compromettants", 16, GOLD))
	for r2 in dossiers:
		var rn: String = r2
		c.add_child(main._lbl("%s · le dossier vaut encore %d jours" % [_rname(rn), maxi(0, int(dossiers[rn]) - _day())], 14, GREEN))
		var ks := _their_districts(rn)
		if ks.is_empty():
			c.add_child(main._lbl("   Ils ne tiennent plus aucun quartier.", 12, MUTED))
		else:
			var g2 := GridContainer.new()
			g2.columns = 3
			g2.add_theme_constant_override("h_separation", 6)
			g2.add_theme_constant_override("v_separation", 4)
			c.add_child(g2)
			for k in ks:
				var kk: String = k
				var kb: Button = main._btn("Leur faire céder %s" % String(E.DISTRICTS[kk]["nom"]), func(): blackmail_district(rn, kk), 13)
				kb.custom_minimum_size = Vector2(300, 0)
				kb.tooltip_text = "Le quartier passe sous ton contrôle sans combat (défense 0). Rancune +30."
				g2.add_child(kb)
		var fb: Button = main._btn("Les pousser à se mettre au vert (%d jours, quartiers sans défense)" % FLEE_DAYS, func(): blackmail_flee(rn), 13)
		fb.tooltip_text = "Leurs quartiers perdent toute défense pendant %d jours et la famille perd 30 %% de ses hommes. Rancune +15." % FLEE_DAYS
		c.add_child(fb)
	for r3 in fled:
		c.add_child(main._lbl("🏖 %s est au vert : retour dans %d jours. Leurs quartiers sont sans défense." % [_rname(r3), maxi(0, int(fled[r3]["fin"]) - _day())], 13, GREEN))
	c.add_child(main._wrap("Missions réussies : %d · prochains frais (%s) dans %d jours." % [done, main._usd(FEES), maxi(0, fee_day - _day())], 12, MUTED))


# ------------------------------------------------------------------ sauvegarde

func save_data() -> Dictionary:
	return {"hired": hired, "mission": mission, "dossiers": dossiers, "fled": fled, "hurt": hurt_until, "done": done, "fee_day": fee_day}


func load_data(d: Dictionary) -> void:
	hired = bool(d.get("hired", false))
	var m = d.get("mission", {})
	mission = m if typeof(m) == TYPE_DICTIONARY else {}
	var ds = d.get("dossiers", {})
	dossiers = ds if typeof(ds) == TYPE_DICTIONARY else {}
	var f = d.get("fled", {})
	fled = f if typeof(f) == TYPE_DICTIONARY else {}
	hurt_until = int(d.get("hurt", 0))
	done = int(d.get("done", 0))
	fee_day = int(d.get("fee_day", 0))
