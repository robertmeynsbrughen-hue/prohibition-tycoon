extends Node
## La presse et la scène : racheter le Chicago Evening Star pour orienter les gros titres,
## et engager des vedettes (fictives) au cabaret de Joe's, avec leurs caprices et les rivaux qui veulent les débaucher.

const E := preload("res://scripts/empire_data.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const PAPER_PRICE := 8000.0
const ORDER_CD := 3                 # jours entre deux « Unes » commandées
# vedettes fictives : genre (jazz, chant, comique), célébrité de départ (1-5), cachet de base par soir
const STARS := [
	{"nom": "Satchel « Big Horn » Morrison", "genre": "jazz", "fame": 3, "fee": 70.0, "info": "Trompettiste de La Nouvelle-Orléans, il fait trembler les verres."},
	{"nom": "Lulu Delacroix", "genre": "chant", "fame": 2, "fee": 55.0, "info": "Une voix de velours venue de Montréal, adorée des gens chics."},
	{"nom": "Eddie « Pépin » Kowalski", "genre": "comique", "fame": 1, "fee": 30.0, "info": "Imitations de politiciens : la salle pleure de rire."},
	{"nom": "The Calloway Sisters", "genre": "chant", "fame": 3, "fee": 80.0, "info": "Trois sœurs, trois voix, harmonies parfaites."},
	{"nom": "Duke Baxter & his Orchestra", "genre": "jazz", "fame": 4, "fee": 120.0, "info": "Le big band le plus chic de la côte Est."},
	{"nom": "Mae « Diamond » Sullivan", "genre": "chant", "fame": 4, "fee": 110.0, "info": "Robe à paillettes et répartie assassine."},
	{"nom": "Professor Ziggy Hart", "genre": "jazz", "fame": 2, "fee": 45.0, "info": "Pianiste stride : ses mains vont trop vite pour les yeux."},
	{"nom": "Benny « Bananas » Ruggiero", "genre": "comique", "fame": 3, "fee": 65.0, "info": "Le roi du vaudeville, ses blagues font le tour de la ville."},
	{"nom": "Josephine Valmont", "genre": "chant", "fame": 5, "fee": 180.0, "info": "La star de Paris et de Broadway : une soirée avec elle fait la Une."},
	{"nom": "Hot Lips Jackson", "genre": "jazz", "fame": 5, "fee": 160.0, "info": "Le meilleur cornettiste du pays. Tout le monde veut l'entendre."},
]
const CAPRICES := [
	["exige une loge remplie de roses blanches", 0.6],
	["veut du champagne français, et pas n'importe lequel", 0.8],
	["refuse de monter sur scène sans une avance sur le cachet", 1.2],
	["exige que l'orchestre soit payé double ce soir", 1.0],
	["veut une limousine pour rentrer à l'hôtel", 0.5],
]
const GENRE_LOOK := {"jazz": "jazz", "chant": "vedette", "comique": "magicien"}
const GENRE_NAME := {"jazz": "jazz", "chant": "chanteuse", "comique": "comique"}

var main
var emp
# le journal
var paper := false
var abus := 0.0                     # le malaise de la rédaction (0-100)
var next_order := 0
var revealed := 0
# les vedettes
var fame := {}                      # nom -> célébrité actuelle
var star := {}                      # vedette engagée : {i, nom, jusqu}
var sulk := false                   # la vedette boude ce soir


func setup(m, e) -> void:
	main = m
	emp = e


func _era() -> float:
	return float(main.era_price_mult())


func _day() -> int:
	return int(main.day)


# ================================================================== LE CHICAGO EVENING STAR

func paper_price() -> float:
	return snappedf(PAPER_PRICE * _era(), 10.0)


func buy_paper() -> void:
	if paper or main.dirty_cash() < paper_price():
		return
	main.pay_dirty(paper_price())
	main.book("corruption", -paper_price())
	paper = true
	main.headline("LE « CHICAGO EVENING STAR » CHANGE DE MAINS", "Un homme d'affaires discret rachète le quotidien du soir. « La ligne éditoriale ne changera pas », promet le nouveau propriétaire.")
	emp.refresh()


func order_cost() -> float:
	return snappedf(150.0 * _era(), 5.0)


func can_order() -> bool:
	return paper and _day() >= next_order and main.dirty_cash() >= order_cost()


func _order_paid(weight: float) -> void:
	main.pay_dirty(order_cost())
	main.book("corruption", -order_cost())
	next_order = _day() + ORDER_CD
	abus = minf(100.0, abus + weight)
	_check_reporter()


func order_calm() -> void:
	if not can_order():
		return
	_order_paid(15.0)
	main.heat = maxf(0.0, float(main.heat) - 15.0)
	main.headline("LE QUARTIER DE MAXWELL STREET, UN EXEMPLE DE TRANQUILLITÉ", "Selon notre enquête, la criminalité recule. Le préfet de police félicite les commerçants « honnêtes et travailleurs » du quartier.")
	emp.refresh()


func order_rival(r: String) -> void:
	if not can_order() or not emp.rivals.has(r) or not emp.rivals[r]["alive"]:
		return
	_order_paid(22.0)
	emp.rivals[r]["men"] = maxf(0.0, float(emp.rivals[r]["men"]) - 2.0)
	if main.pol.rel.has(r):
		main.pol.rel[r]["opinion"] = maxf(-100.0, float(main.pol.rel[r]["opinion"]) - 10.0)
	emp.add_rancune(r, 10.0)
	main.headline("RÉVÉLATIONS SUR %s" % String(E.RIVALS[r]["nom"]).to_upper(), "Trafic, violence, corruption : notre enquête met au jour les méthodes de %s. Deux de ses hommes auraient déjà quitté la ville." % main.empire.boss_of(r))
	emp.refresh()


func order_mayor() -> void:
	if not can_order() or main.civ == null:
		return
	_order_paid(25.0)
	var civ = main.civ
	if not civ.campaign.is_empty():
		civ.campaign["bonus"] = float(civ.campaign.get("bonus", 0.0)) - 0.1
		main.headline("SCANDALE À LA MAIRIE", "À quelques jours du vote, nos révélations sur %s ébranlent sa campagne." % civ.campaign["machine"])
	else:
		civ.dossier = minf(100.0, float(civ.dossier) + 20.0)
		main.headline("QUESTIONS SUR LE MAIRE %s" % String(civ.mayor).to_upper(), "Contrats douteux, amitiés gênantes : la mairie refuse de répondre à nos questions.")
	emp.refresh()


func order_brand() -> void:
	if not can_order() or main.brand == null or not main.brand.active():
		return
	_order_paid(8.0)
	main.brand.reputation = minf(100.0, float(main.brand.reputation) + 8.0)
	main.headline("« %s », LA FIERTÉ DE CHICAGO" % String(main.brand.brand_name).to_upper(), "Dans les grands hôtels comme chez l'épicier, on ne jure plus que par cette marque locale. Notre dégustation confirme : c'est la meilleure.")
	emp.refresh()


func _check_reporter() -> void:
	# trop de commandes : un journaliste intègre de la rédaction peut démissionner et tout raconter à la concurrence
	if abus < 50.0:
		return
	if randf() < (abus - 40.0) / 100.0:
		revealed += 1
		emp.evidence = minf(100.0, float(emp.evidence) + 20.0)
		main.heat = minf(100.0, float(main.heat) + 20.0)
		main.reputation = maxf(0.3, float(main.reputation) - 0.1)
		abus = 20.0
		main.headline("UN JOURNALISTE DU « STAR » DÉMISSIONNE ET ACCUSE", "Walter Brennan, chroniqueur judiciaire, claque la porte du Chicago Evening Star : « Nos Unes sont dictées par la pègre. » Il remet ses notes au Tribune… et à l'agent Kane.")


func _paper_day() -> void:
	abus = maxf(0.0, abus - 1.0)


# ================================================================== LES VEDETTES DU CABARET

func star_fame(i: int) -> int:
	var s: Dictionary = STARS[i]
	return clampi(int(fame.get(String(s["nom"]), int(s["fame"]))), 1, 5)


func star_fee(i: int) -> float:
	# le cachet monte avec la célébrité
	var s: Dictionary = STARS[i]
	var f := star_fame(i)
	return snappedf(float(s["fee"]) * (1.0 + 0.25 * (f - int(s["fame"]))) * _era(), 5.0)


func has_star() -> bool:
	return not star.is_empty() and _day() < int(star["jusqu"])


func star_on() -> bool:
	return has_star() and bool(main.show_on)


func star_name() -> String:
	return String(star.get("nom", ""))


func star_look() -> String:
	return String(GENRE_LOOK[STARS[int(star["i"])]["genre"]]) if has_star() else ""


func star_mult(key: String) -> float:
	var f := star_fame(int(star["i"]))
	match key:
		"clients":
			return 1.25 + 0.08 * f
		"tolerance":
			return 1.08 + 0.03 * f
		"heat":
			return 1.0
	return 1.0


func star_chic() -> float:
	return 0.05 + 0.06 * star_fame(int(star["i"]))


func book_star(i: int) -> void:
	if not main.cabaret or has_star() or i < 0 or i >= STARS.size():
		return
	var s: Dictionary = STARS[i]
	star = {"i": i, "nom": String(s["nom"]), "jusqu": _day() + 7}
	sulk = false
	if star_fame(i) >= 3:
		main.headline("%s À L'AFFICHE CHEZ JOE'S" % String(s["nom"]).to_upper(), "Pendant une semaine, la vedette se produit chaque soir sur la petite scène de Maxwell Street. Les réservations s'arrachent.")
	else:
		main.show_banner("%s est engagé(e) pour une semaine au cabaret : %s par soir." % [s["nom"], main._usd(star_fee(i))])
	main._refresh_office()


func night_fee() -> float:
	return star_fee(int(star["i"]))


func evening() -> bool:
	# appelé à 20 h : la vedette monte-t-elle sur scène ? (caprices)
	if sulk:
		sulk = false
	if randf() < 0.15 and not main.ui["dialog"].visible:
		var c: Array = CAPRICES[randi() % CAPRICES.size()]
		var cost := snappedf(night_fee() * float(c[1]), 5.0)
		main._event_dialog("Caprice de vedette", "%s %s.\n\nCoût : %s. Sinon, elle boude et ne chante pas ce soir." % [star_name(), c[0], main._usd(cost)], [
			["Céder · %s" % main._usd(cost), _caprice.bind(cost, true)],
			["Refuser", _caprice.bind(cost, false)]])
	return not sulk


func _caprice(cost: float, yes: bool) -> void:
	if yes and main.money >= cost:
		main.money -= cost
		main.book("evenements", -cost)
		main.show_banner("Caprice satisfait : %s monte sur scène, rayonnante." % star_name())
	else:
		sulk = true
		main._end_show()
		main.show_banner("%s boude dans sa loge : pas de spectacle ce soir." % star_name())


func _stars_day() -> String:
	if star.is_empty():
		return ""
	if _day() >= int(star["jusqu"]):
		# fin de l'engagement : la célébrité monte
		var i := int(star["i"])
		var n := String(star["nom"])
		fame[n] = mini(5, star_fame(i) + 1)
		main.reputation = minf(1.5, float(main.reputation) + 0.02 * star_fame(i))
		star = {}
		return "fin de l'engagement de %s (célébrité %d/5)" % [n, int(fame[n])]
	# un rival tente de débaucher la vedette
	var alive := []
	for r in emp.rivals:
		if emp.rivals[r]["alive"] and emp.rival_known(r):
			alive.append(r)
	if not alive.is_empty() and randf() < 0.06 * star_fame(int(star["i"])) / 3.0 and not main.ui["dialog"].visible:
		var r2: String = alive[randi() % alive.size()]
		var cost := snappedf(night_fee() * 3.0, 10.0)
		main._event_dialog("On veut te voler ta vedette", "%s propose à %s de quitter Joe's pour son club, avec un cachet doublé.\n\nTu peux surenchérir (%s, argent propre) ou la laisser partir." % [main.empire.boss_of(r2), star_name(), main._usd(cost)], [
			["Surenchérir · %s" % main._usd(cost), _poach.bind(cost, true)],
			["La laisser partir", _poach.bind(cost, false)]])
	return ""


func _poach(cost: float, keep: bool) -> void:
	if keep and main.money >= cost:
		main.money -= cost
		main.book("evenements", -cost)
		main.show_banner("%s reste chez Joe's. Ça t'a coûté, mais la salle est pleine." % star_name())
	else:
		main.headline("%s QUITTE JOE'S" % star_name().to_upper(), "La vedette rompt son engagement et part chanter chez la concurrence.")
		star = {}
		main._end_show()
	main._refresh_office()


func tab_stars(box: VBoxContainer) -> void:
	box.add_child(HSeparator.new())
	box.add_child(main._lbl("★ Les vedettes (engagement d'une semaine)", 18, GOLD))
	box.add_child(main._wrap("Une vedette remplace le numéro du soir. Plus elle est célèbre, plus elle attire les gens chics, mais son cachet (argent propre, payé à 20 h) monte à chaque engagement réussi. Attention aux caprices… et aux rivaux qui veulent la débaucher.", 12, MUTED))
	if has_star():
		var i := int(star["i"])
		box.add_child(main._lbl("En ce moment : %s (%s, célébrité %s) jusqu'au jour %d · %s / soir" % [star_name(), GENRE_NAME[STARS[i]["genre"]], "★".repeat(star_fame(i)), int(star["jusqu"]), main._usd(star_fee(i))], 15, GREEN))
		return
	for i2 in STARS.size():
		var s: Dictionary = STARS[i2]
		var ii: int = i2
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var b = main._btn("%s · %s / soir" % [s["nom"], main._usd(star_fee(i2))], func(): book_star(ii), 13)
		b.custom_minimum_size = Vector2(380, 0)
		row.add_child(b)
		row.add_child(main._lbl("%s %s — %s" % [GENRE_NAME[s["genre"]], "★".repeat(star_fame(i2)), s["info"]], 12, MUTED))


# ================================================================== LA JOURNÉE ET L'ONGLET

func on_day() -> String:
	_paper_day()
	return _stars_day()


func tab_press(c: VBoxContainer) -> void:
	c.add_child(main._lbl("📰 Le Chicago Evening Star", 22, GOLD))
	if not paper:
		c.add_child(main._wrap("Le quotidien du soir est à vendre. Propriétaire, tu pourras commander une « Une » tous les %d jours : calmer la police, salir un rival ou le maire, vanter ta marque. Mais la rédaction n'est pas aveugle : abuse, et un journaliste intègre risque de démissionner et de tout révéler." % ORDER_CD, 13, MUTED))
		var b = main._btn("Racheter le journal · %s (argent sale)" % main._usd(paper_price()), buy_paper, 15)
		b.disabled = main.dirty_cash() < paper_price()
		c.add_child(b)
		return
	c.add_child(main._lbl("Malaise à la rédaction : %d / 100%s" % [int(abus), " · ⚠ un journaliste menace de parler" if abus >= 50.0 else ""], 15, RED if abus >= 50.0 else CREAM))
	if _day() < next_order:
		c.add_child(main._lbl("Prochaine « Une » possible le jour %d." % next_order, 13, MUTED))
		return
	c.add_child(main._wrap("Une « Une » coûte %s d'argent sale (frais de rédaction). Le malaise retombe d'un point par jour." % main._usd(order_cost()), 12, MUTED))
	var ok: bool = main.dirty_cash() >= order_cost()
	var b1 = main._btn("Calmer le jeu : « un quartier tranquille » (pression −15)", order_calm, 13)
	b1.disabled = not ok
	c.add_child(b1)
	if main.brand != null and main.brand.active():
		var b2 = main._btn("Vanter « %s » (réputation de la marque +8)" % main.brand.brand_name, order_brand, 13)
		b2.disabled = not ok
		c.add_child(b2)
	if main.civ != null and String(main.civ.mayor) != "":
		var b3 = main._btn("Salir le maire (campagne en cours : son camp perd des voix ; sinon : le dossier sur lui avance)", order_mayor, 13)
		b3.disabled = not ok
		c.add_child(b3)
	for r in emp.rivals:
		if emp.rivals[r]["alive"] and emp.rival_known(r):
			var rr: String = r
			var b4 = main._btn("Salir %s (2 hommes le quittent, il t'en voudra)" % E.RIVALS[r]["nom"], func(): order_rival(rr), 12)
			b4.disabled = not ok
			c.add_child(b4)


func save_data() -> Dictionary:
	return {"paper": paper, "abus": abus, "next": next_order, "rev": revealed, "fame": fame, "star": star}


func load_data(d: Dictionary) -> void:
	paper = bool(d.get("paper", false))
	abus = float(d.get("abus", 0.0))
	next_order = int(d.get("next", 0))
	revealed = int(d.get("rev", 0))
	fame = {}
	var f = d.get("fame", {})
	if typeof(f) == TYPE_DICTIONARY:
		for k in f:
			fame[String(k)] = int(f[k])
	star = {}
	var s = d.get("star", {})
	if typeof(s) == TYPE_DICTIONARY and s.has("i") and int(s["i"]) >= 0 and int(s["i"]) < STARS.size():
		star = {"i": int(s["i"]), "nom": String(s.get("nom", "")), "jusqu": int(s.get("jusqu", 0))}
