extends Node
## Les pots-de-vin ponctuels : un problème tombe, une enveloppe le règle sur-le-champ.
## Chaque enveloppe a une petite chance de mal tourner (l'argent est perdu, le dossier de Kane +5) ;
## le bon contact du réseau de corruption baisse le prix (−25 %) et le risque (de 10 % à 5 %).
##
## Branchés ailleurs : douane (exports.gd, negoce.gd, recel_garage.gd), descente de police (main.gd),
## contrôle fiscal (commerces.gd), voiture maquillée repérée (recel_garage.gd), greffier et médecin (empire.gd),
## licence de jeu à Las Vegas (strip.gd). Ici : les événements de quartier (hygiène, journaliste,
## coroner, grève des livreurs, fourrière).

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
	main._event_dialog(title, text, [
		["%s · %s sale (%d %%)" % [ok_label, main._usd(cost), int((1.0 - risk(contact)) * 100)], func(): attempt(cost, contact, ok, no)],
		[no_label, no]])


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


## une cargaison est sur le point d'être saisie à la douane : le douanier peut regarder ailleurs
func customs(where: String, value: float, pass_cb: Callable, lose_cb: Callable) -> void:
	var cost := snappedf(maxf(50.0, value * 0.2), 5.0)
	offer("Le douanier compréhensif", "Les douaniers de %s ouvrent les caisses. Le chef de poste fait comprendre qu'il pourrait « ne rien avoir vu » : la cargaison vaut environ %s." % [where, main._usd(value)], cost, "",
		pass_cb, lose_cb, "Laisser saisir la cargaison", "Payer le douanier")


# ------------------------------------------------------------------ les événements de quartier

func on_day() -> String:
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


func save_data() -> Dictionary:
	return {"ev_cd": ev_cd, "strike": strike_until, "paid": paid, "failed": failed}


func load_data(d: Dictionary) -> void:
	ev_cd = int(d.get("ev_cd", 0))
	strike_until = int(d.get("strike", 0))
	paid = int(d.get("paid", 0))
	failed = int(d.get("failed", 0))
