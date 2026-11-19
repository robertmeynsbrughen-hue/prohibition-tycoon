extends Node
## Les pots-de-vin ponctuels : un problème tombe, une enveloppe le règle sur-le-champ.
## Chaque enveloppe a une petite chance de mal tourner (l'argent est perdu, le dossier de Kane +5) ;
## le bon contact du réseau de corruption baisse le prix (−25 %) et le risque (de 10 % à 5 %).
##
## Branchés ailleurs : douane (exports.gd, negoce.gd, recel_garage.gd), descente de police (main.gd),
## contrôle fiscal (commerces.gd), voiture maquillée repérée (recel_garage.gd), greffier et médecin (empire.gd),
## licence de jeu à Las Vegas (strip.gd). Ici : les événements de quartier (hygiène, journaliste,
## coroner, grève des livreurs, fourrière).

const RG := preload("res://scripts/recel_garage.gd")

var main
var emp
var ev_cd := 0
var strike_until := 0            # grève des Teamsters : plus de livraisons du grossiste
var paid := 0                    # enveloppes données
var failed := 0


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func era() -> float:
	return float(main.era_price_mult())


func price(base: float, contact := "") -> float:
	var p := base * era()
	if contact != "" and main.pol != null and main.pol.has_contact(contact):
		p *= 0.75
	return snappedf(maxf(p, 10.0), 5.0)


## propose un pot-de-vin dans une fenêtre d'événement
## ok : ce qui se passe si l'enveloppe est acceptée · no : le problème suit son cours (refus, ou enveloppe ratée)
func offer(title: String, text: String, cost: float, contact: String, ok: Callable, no: Callable, no_label: String, ok_label := "Graisser la patte") -> void:
	var opts: Array = [["%s · %s sale (%d %%)" % [ok_label, main._usd(cost), int((1.0 - risk(contact)) * 100)], func(): attempt(cost, contact, ok, no)]]
	# des montres suisses en stock : compléter une enveloppe trop maigre, ou en glisser une pour mettre toutes les chances de son côté
	var e = main.eur
	if e != null and int(e.watches) > 0:
		var wv: float = e.watch_gift_value()
		var dc: float = main.dirty_cash()
		if dc < cost:
			var n := int(ceil((cost - dc) / wv))
			if n <= int(e.watches):
				opts.append(["%s · %s sale + %d montre(s) suisse(s) (%d %%)" % [ok_label, main._usd(maxf(0.0, cost - n * wv)), n, int((1.0 - risk(contact)) * 100)],
					func(): attempt_w(maxf(0.0, cost - n * wv), n, contact, ok, no, 1.0)])
		else:
			opts.append(["%s · %s sale + une montre en or (%d %%)" % [ok_label, main._usd(cost), int((1.0 - risk(contact) * 0.5) * 100)],
				func(): attempt_w(cost, 1, contact, ok, no, 0.5)])
	opts.append([no_label, no])
	main._event_dialog(title, text, opts)


func risk(contact: String) -> float:
	return 0.05 if contact != "" and main.pol != null and main.pol.has_contact(contact) else 0.1


func attempt(cost: float, contact: String, ok: Callable, no: Callable) -> bool:
	if main.dirty_cash() < cost:
		main.show_banner("Pas assez d'argent sale pour l'enveloppe.")
		no.call()
		return false
	main.pay_dirty(cost)
	main.book("corruption", -cost)
	main.xp_gain("pot_de_vin")
	if randf() < risk(contact):
		failed += 1
		emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
		main.show_banner("L'enveloppe a été refusée… et signalée. Tentative de corruption : dossier fédéral +5.")
		no.call()
		return false
	paid += 1
	ok.call()
	emp.refresh()
	return true


## enveloppe complétée par des montres suisses de l'entrepôt EU Export
func attempt_w(cash: float, n: int, contact: String, ok: Callable, no: Callable, risk_mult: float) -> bool:
	var e = main.eur
	if e == null or int(e.watches) < n or main.dirty_cash() < cash:
		main.show_banner("Pas assez d'argent sale ni de montres pour l'enveloppe.")
		no.call()
		return false
	e.use_watches(n)
	if cash > 0.0:
		main.pay_dirty(cash)
		main.book("corruption", -cash)
	main.xp_gain("pot_de_vin")
	if randf() < risk(contact) * risk_mult:
		failed += 1
		emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
		main.show_banner("L'enveloppe et la montre ont été refusées… et signalées. Dossier fédéral +5.")
		no.call()
		return false
	paid += 1
	main.show_banner("%d montre(s) suisse(s) ont changé de poignet." % n)
	ok.call()
	emp.refresh()
	return true


## une cargaison est sur le point d'être saisie à la douane : le douanier peut regarder ailleurs
func customs(where: String, value: float, pass_cb: Callable, lose_cb: Callable) -> void:
	var cost := snappedf(maxf(50.0, value * 0.2), 5.0)
	offer("Le douanier compréhensif", "Les douaniers de %s ouvrent les caisses. Le chef de poste fait comprendre qu'il pourrait « ne rien avoir vu » : la cargaison vaut environ %s." % [where, main._usd(value)], cost, "",
		pass_cb, lose_cb, "Laisser saisir la cargaison", "Payer le douanier")


# ------------------------------------------------------------------ les événements de quartier

func on_day() -> String:
	if _day() < fbi_soft_until:
		emp.evidence = maxf(0.0, float(emp.evidence) - 0.5)
	if _day() < ev_cd or main.in_title or main.ui["dialog"].visible:
		return ""
	if randf() > 0.07:
		return ""
	ev_cd = _day() + 6
	var pool := ["hygiene", "journaliste", "coroner", "fourriere"]
	if main.warehouse_owned and not main.pol.biz.has("syndicat") and _day() >= strike_until:
		pool.append("greve")
	match String(pool[randi() % pool.size()]):
		"hygiene":
			_hygiene()
		"journaliste":
			_journalist()
		"coroner":
			_coroner()
		"greve":
			_strike()
		"fourriere":
			_tow()
	return ""


func _hygiene() -> void:
	offer("L'inspecteur de l'hygiène", "Un inspecteur du service sanitaire de la ville a trouvé des cafards derrière le comptoir de Joe's et « des bouteilles sans étiquette ». Il parle de fermer l'établissement pour la journée… à moins qu'on s'arrange.",
		price(150.0, "echevin"), "echevin", _hygiene_ok, _hygiene_no, "Laisser faire (fermeture 24 h et %s d'amende)" % main._usd(_small_fine(60.0)))


func _small_fine(base: float) -> float:
	return snappedf(base * era(), 5.0)


func _hygiene_ok() -> void:
	main.show_banner("L'inspecteur range son carnet : « Tout est en ordre, monsieur. »")


func _hygiene_no() -> void:
	var fine := _small_fine(60.0)
	main.money -= fine
	main.closed_until = float(main.game_min) + 24.0 * 60.0
	main.show_banner("Joe's est fermé 24 heures par le service sanitaire, et l'amende est de %s." % main._usd(fine))


func _journalist() -> void:
	offer("L'article qui ne paraîtra pas", "Un reporter du Chicago Courier a fait le tour des bars de Maxwell Street. Son papier sort demain : « Le vrai patron de Joe's », avec des noms et des photos. Le rédacteur en chef aime les belles montres.",
		price(600.0, "journaliste"), "journaliste", _journalist_ok, _journalist_no, "Le laisser publier (réputation −5 %, dossier +5)", "Acheter le rédacteur en chef")


func _journalist_ok() -> void:
	main.show_banner("L'article est remplacé à la dernière minute par un reportage sur le zoo de Lincoln Park.")


func _journalist_no() -> void:
	main.reputation = maxf(0.0, float(main.reputation) - 0.05)
	emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
	main.headline("LE VRAI PATRON DE JOE'S", "Notre enquête révèle qui se cache derrière le bar le plus fréquenté de Maxwell Street : contrebande, paris clandestins et amis haut placés. Le FBI aurait demandé une copie de nos notes.")
	main.show_banner("L'article est paru : réputation −5 %, dossier fédéral +5.")


func _coroner() -> void:
	offer("Le coroner", "Une bagarre a mal tourné cette nuit dans la ruelle derrière Joe's : un docker ne s'est pas relevé. La police va ouvrir une enquête… sauf si le coroner conclut à une chute malheureuse.",
		price(400.0, "juge"), "juge", _coroner_ok, _coroner_no, "Laisser la police enquêter (pression +30, dossier +4)", "Payer le coroner")


func _coroner_ok() -> void:
	main.show_banner("Le coroner conclut à « une chute accidentelle après consommation d'alcool ». Affaire classée.")


func _coroner_no() -> void:
	main.heat = minf(100.0, float(main.heat) + 30.0)
	emp.evidence = minf(100.0, float(emp.evidence) + 4.0)
	main.show_banner("La criminelle interroge tout le quartier : pression +30, dossier +4.")


func _strike() -> void:
	offer("Grève des livreurs", "Les Teamsters bloquent les dépôts du grossiste : plus un camion ne livre Joe's ni l'entrepôt pendant quatre jours. Le délégué syndical du dépôt connaît un moyen de faire repartir « certains » camions.",
		price(250.0), "", _strike_ok, _strike_no, "Attendre la fin de la grève (4 jours sans livraison)", "Payer le délégué syndical")


func _strike_ok() -> void:
	main.show_banner("Le délégué a passé un coup de fil : les camions de Joe's roulent, grève ou pas.")


func _strike_no() -> void:
	strike_until = _day() + 4
	main.show_banner("Grève des Teamsters : aucune livraison du grossiste pendant 4 jours.")


func strike_active() -> bool:
	return _day() < strike_until


func _tow() -> void:
	offer("La fourrière", "Un agent zélé, nouveau dans le quartier, a fait enlever la voiture du Parrain garée devant une bouche d'incendie. Le sergent de garde peut « retrouver les papiers » avant midi.",
		price(80.0, "sergent"), "sergent", _tow_ok, _tow_no, "Payer l'amende (%s) et faire la queue" % main._usd(_small_fine(25.0)), "Payer le sergent de garde")


func _tow_ok() -> void:
	main.show_banner("La voiture du Parrain est revenue avant midi, lavée et le plein fait.")


func _tow_no() -> void:
	var fine := _small_fine(25.0)
	main.money -= fine
	main.reputation = maxf(0.0, float(main.reputation) - 0.02)
	main.show_banner("Le Parrain va chercher sa voiture à la fourrière comme tout le monde : %s d'amende, et tout le quartier en rit." % main._usd(fine))


# ------------------------------------------------------------------ les cadeaux : faire pression sans enveloppe

const GIFTS := {
	"maire": {"titre": "Une voiture de la concession pour la fille du maire", "cible": "le maire", "prix": 0.0, "risque": 0.12, "cd": 90,
		"info": "La plus belle voiture en stock à la concession Hudson, ruban rouge sur le capot, livrée le jour de ses vingt ans (elle ne sera pas vendue). Le maire ne peut plus rien te refuser : il passe « tenu » (marchés publics, pression ×0,8). Un réformateur a 40 % de chances de la renvoyer… avec les journalistes."},
	"fbi": {"titre": "Une croisière à La Havane pour le directeur adjoint du FBI", "cible": "Harold Pryce", "prix": 6000.0, "risque": 0.15, "cd": 120,
		"info": "Deux semaines au Nacional avec madame, tout compris. Au retour, des pièces s'égarent : dossier fédéral −15 tout de suite, puis −0,5 par jour pendant 60 jours."},
	"commissaire": {"titre": "Un manteau de vison pour la femme du commissaire", "cible": "le commissaire Doherty", "prix": 2500.0, "risque": 0.08, "cd": 60,
		"info": "Un vison de chez Marshall Field's, pour Noël ou pour rien. Pression policière −20, et deux semaines de protection du commissariat offertes."},
	"juge": {"titre": "Une bourse à Harvard pour le fils du juge", "cible": "le juge Bellamy", "prix": 3500.0, "risque": 0.08, "cd": 120,
		"info": "Le garçon sera avocat, et son père s'en souviendra : +20 % de chances au prochain procès."},
	"redacteur": {"titre": "Un voyage à Paris pour le rédacteur en chef du Tribune", "cible": "le Tribune", "prix": 3000.0, "risque": 0.1, "cd": 90,
		"info": "Le Ritz, le Lido, et un portrait flatteur de « l'homme d'affaires de State Street » en une à son retour : réputation +6 %."},
}

var gift_cd := {}                    # cadeau -> jour où il redevient possible
var fbi_soft_until := 0              # le directeur adjoint fait disparaître des pièces du dossier


func gift_price(id: String) -> float:
	return snappedf(float(GIFTS[id]["prix"]) * era(), 50.0)


func gift_ok(id: String) -> String:
	# renvoie la raison pour laquelle le cadeau n'est pas possible ("" = possible)
	if _day() < int(gift_cd.get(id, 0)):
		return "Trop tôt : encore %d jours avant un nouveau cadeau." % (int(gift_cd[id]) - _day())
	if id == "maire" and (main.civ == null or String(main.civ.mayor) == ""):
		return "Pas de maire en place."
	if id == "maire" and String(main.civ.relation) in ["tenu"]:
		return "Le maire te doit déjà tout."
	if id == "maire" and _stock_car() == "":
		return "Aucune voiture en stock à la concession Hudson (il faut la concession et des voitures importées en attente)."
	if main.dirty_cash() < gift_price(id):
		return "Il manque %s d'argent sale." % main._usd(gift_price(id) - main.dirty_cash())
	return ""


func _stock_car() -> String:
	# la voiture la plus chère qui attend d'être vendue à la concession
	var rg = main.rg
	if rg == null or not rg.concession() or rg.showroom.is_empty():
		return ""
	var best := ""
	var bv := -1.0
	for sid in rg.showroom:
		var v := float(RG.IMPORTS.get(String(sid), {}).get("vente", 0.0))
		if v > bv:
			bv = v
			best = String(sid)
	return best


func give(id: String) -> void:
	if gift_ok(id) != "":
		return
	var cost := gift_price(id)
	if cost > 0.0:
		main.pay_dirty(cost)
		main.book("corruption", -cost)
	var car_name := ""
	if id == "maire":
		# la voiture sort du stock de la concession : elle ne sera pas vendue
		var cid := _stock_car()
		main.rg.showroom.erase(cid)
		car_name = String(RG.IMPORTS[cid]["nom"])
		main.rg.refresh_visuals()
	gift_cd[id] = _day() + int(GIFTS[id]["cd"])
	var risk := float(GIFTS[id]["risque"])
	if id == "maire" and String(main.civ.mayor_type) == "reforme":
		risk = 0.4
	if randf() < risk:
		failed += 1
		main.heat = minf(100.0, float(main.heat) + 10.0)
		emp.evidence = minf(100.0, float(emp.evidence) + 8.0)
		main.headline("UN CADEAU EMBARRASSANT", "%s a renvoyé un cadeau somptueux à son expéditeur… et prévenu la presse. Les fédéraux voudraient bien savoir qui paie." % String(GIFTS[id]["cible"]).capitalize())
		main.show_banner("Le cadeau a été refusé et dénoncé : pression +10, dossier fédéral +8.")
		emp.refresh()
		return
	paid += 1
	match id:
		"maire":
			main.civ.relation = "tenu"
			main.civ.marches = maxf(float(main.civ.marches), 40.0)
			main.show_banner("La fille de %s fait le tour du Loop dans sa %s neuve. Son père a compris : il te doit tout." % [String(main.civ.mayor), car_name])
			main.headline("LA FILLE DU MAIRE ROULE EN %s" % car_name.split(" (")[0].to_upper(), "On l'a vue descendre Michigan Avenue au volant d'une voiture d'importation flambant neuve. « Un cadeau d'un ami de la famille », dit-on à l'hôtel de ville.")
		"fbi":
			emp.evidence = maxf(0.0, float(emp.evidence) - 15.0)
			fbi_soft_until = _day() + 60
			main.show_banner("Harold Pryce rentre de La Havane bronzé et reconnaissant : des pièces de ton dossier s'égarent déjà (−15).")
		"commissaire":
			main.heat = maxf(0.0, float(main.heat) - 20.0)
			main.police_prot_until = maxi(int(main.police_prot_until), _day() + 14)
			main.show_banner("Madame Doherty porte son vison à la messe. La pression retombe (−20) et le commissariat veille sur Joe's deux semaines.")
		"juge":
			if main.dyn != null:
				main.dyn.jury_bonus = minf(0.5, float(main.dyn.jury_bonus) + 0.2)
			main.show_banner("Le fils du juge Bellamy entre à Harvard. Le juge te serre la main un peu plus longtemps : +20 % au prochain procès.")
		"redacteur":
			main.reputation = minf(1.5, float(main.reputation) + 0.06)
			main.headline("UN HOMME D'AFFAIRES QUI FAIT VIVRE STATE STREET", "Portrait d'un patron discret qui emploie le quartier, paie les funérailles des voisins et ouvre une soupe populaire chaque hiver.")
	emp.refresh()


func tab_gifts(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🎁 Les cadeaux", 20, Color(0.91, 0.78, 0.45)))
	c.add_child(main._wrap("Pas d'enveloppe, pas de reçu : un cadeau somptueux à un proche fait plus de pression qu'un pot-de-vin. Payé en argent sale ; un cadeau refusé finit dans la presse (pression +10, dossier fédéral +8).", 12, Color(0.66, 0.6, 0.48)))
	for id in GIFTS:
		var gid: String = id
		var why := gift_ok(gid)
		var price_txt := ("%s sale" % main._usd(gift_price(gid))) if gift_price(gid) > 0.0 else (("la %s du stock" % String(RG.IMPORTS[_stock_car()]["nom"]).split(" (")[0]) if _stock_car() != "" else "une voiture du stock")
		var b: Button = main._btn_s("%s · %s (%d %%)" % [GIFTS[gid]["titre"], price_txt, int((1.0 - (0.4 if gid == "maire" and main.civ != null and String(main.civ.mayor_type) == "reforme" else float(GIFTS[gid]["risque"]))) * 100.0)], func(): give(gid), 14)
		b.disabled = why != ""
		if why != "":
			b.tooltip_text = why
		c.add_child(b)
		c.add_child(main._wrap("   " + String(GIFTS[gid]["info"]), 11, Color(0.66, 0.6, 0.48)))
	if _day() < fbi_soft_until:
		c.add_child(main._lbl("Harold Pryce fait disparaître des pièces encore %d jours." % (fbi_soft_until - _day()), 13, Color(0.55, 0.9, 0.5)))


func save_data() -> Dictionary:
	return {"ev_cd": ev_cd, "strike": strike_until, "paid": paid, "failed": failed, "gift_cd": gift_cd, "fbi_soft": fbi_soft_until}


func load_data(d: Dictionary) -> void:
	ev_cd = int(d.get("ev_cd", 0))
	strike_until = int(d.get("strike", 0))
	paid = int(d.get("paid", 0))
	failed = int(d.get("failed", 0))
	var gc = d.get("gift_cd", {})
	gift_cd = gc if typeof(gc) == TYPE_DICTIONARY else {}
	fbi_soft_until = int(d.get("fbi_soft", 0))
