extends Node
## L'Europe d'après-guerre (1946-1969) : la filière de Tanger, le parrain exilé à Naples et la conférence de
## La Havane, les juke-box et machines à sous exportés, les contrats du plan Marshall, l'import d'huile d'olive
## comme façade, le dilemme de la filière marseillaise, les « zips » siciliens, le prêt suisse et l'art européen.

const E := preload("res://scripts/empire_data.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const EXILE := "Don Salvatore « le Patron » Lucci"
const BOAT_PRICE := 6000.0
const JUKE_LEVELS := [[8000.0, 140.0, "Naples et Rome"], [20000.0, 340.0, "toute l'Italie"], [45000.0, 750.0, "l'Italie, la France et l'Allemagne"]]
const MARSHALL := {
	"napoli":    {"nom": "Reconstruction du port de Naples", "pot": 4000.0, "gain": 26000.0, "jours": 12, "de": 1948},
	"autostrada": {"nom": "Tronçon d'autoroute Milan-Bergame", "pot": 7000.0, "gain": 45000.0, "jours": 18, "de": 1949},
	"marseille": {"nom": "Logements ouvriers à Marseille", "pot": 5000.0, "gain": 32000.0, "jours": 14, "de": 1949},
	"ruhr":      {"nom": "Aciéries de la Ruhr (équipement)", "pot": 9000.0, "gain": 60000.0, "jours": 20, "de": 1950},
	"piree":     {"nom": "Port du Pirée (Grèce)", "pot": 6000.0, "gain": 38000.0, "jours": 15, "de": 1948, "front": true},
	"kaprun":    {"nom": "Barrage de Kaprun (Autriche)", "pot": 10000.0, "gain": 70000.0, "jours": 22, "de": 1950, "front": true},
}
const ART := {
	"hollandais": {"nom": "Nature morte hollandaise du XVIIe siècle", "chf": 60000.0, "prestige": 8},
	"florentin":  {"nom": "Portrait de la Renaissance florentine", "chf": 140000.0, "prestige": 15},
	"impression": {"nom": "Paysage impressionniste des bords de Seine", "chf": 95000.0, "prestige": 12},
	"cubiste":    {"nom": "Toile cubiste de l'école de Paris", "chf": 70000.0, "prestige": 9},
	"venise":     {"nom": "Vue de Venise du XVIIIe siècle", "chf": 120000.0, "prestige": 14},
}

var main
var emp
var boats := 0
var guardia := false            # la Guardia di Finanza est payée
var tanger_chf := true          # recettes de Tanger versées en Suisse
var exile := ""                 # "" · "arrive" (on peut le rencontrer) · "ami" · "ignore"
var havana := ""                # "" · "invite" · "fait"
var juke_lvl := 0
var deals: Array = []           # contrats Marshall en cours : {id, jour}
var deals_done: Array = []
var olive := false
var heroin := ""                # "" · "propose" · "refus" · "oui" · "arret"
var zips_cd := 0
var art := {}                   # tableau -> "ok" | "douteux"
var loans := 0.0
var today := 0.0


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _y() -> float:
	var d: Array = main.cal_date()
	return float(d[0]) + (float(d[1]) - 1.0) / 12.0


func _eur():
	return main.eur


func respect_bonus() -> float:
	var s := 0.0
	if exile == "ami":
		s += 5.0
	if havana == "fait":
		s += 5.0
	if heroin == "refus":
		s += 5.0
	elif heroin == "oui":
		s -= 10.0
	return s


func prestige() -> int:
	var p := 0
	for a in art:
		p += int(ART[a]["prestige"])
	return p


func launder_bonus() -> float:
	return 500.0 if olive else 0.0


func _pay_dirty(v: float) -> bool:
	if main.dirty_cash() < v:
		main.show_banner("Il faut %s d'argent sale." % main._usd(v))
		return false
	main.pay_dirty(v)
	main.book("europe", -v)
	return true


func _dirty_gain(v: float) -> void:
	main.money += v
	main.book("europe", v)
	emp.dirty_income(v)


# ================================================================== LA JOURNÉE

func on_day() -> String:
	today = 0.0
	var out: Array = []
	var y := _y()
	# Tanger (1946-1956)
	if boats > 0 and y >= 1946.0 and y < 1956.8:
		var g := 0.0
		for i in boats:
			if randf() < (0.025 if guardia else 0.07):
				boats -= 1
				main.show_banner("La Guardia di Finanza a arraisonné une de tes vedettes au large de Naples : bateau et cargaison perdus.")
				continue
			g += 320.0 * randf_range(0.7, 1.3) * (1.15 if exile == "ami" else 1.0)
		if guardia:
			main.pay_dirty_first(120.0)
			main.book("corruption", -120.0)
		if g > 0.0:
			if tanger_chf and _eur() != null and _eur().account:
				_eur().chf += g * float(_eur().rate())
			else:
				_dirty_gain(g)
			today += g
			out.append("Tanger %s" % main._usd(g))
	elif boats > 0 and y >= 1956.8 and boats > 0:
		main.show_banner("Tanger rejoint le Maroc indépendant : la zone franche ferme. Tes vedettes sont revendues à des pêcheurs.")
		main.money += boats * BOAT_PRICE * 0.3
		boats = 0
	# le parrain exilé
	if exile == "" and y >= 1946.1:
		exile = "arrive"
		main.headline("UN PARRAIN DE NEW YORK EXPULSÉ VERS L'ITALIE", "%s a été libéré de prison et expulsé vers Naples. On dit qu'il garde la main sur ses affaires américaines." % EXILE)
	if havana == "" and exile == "ami" and y >= 1946.9:
		havana = "invite"
		_havana_invite()
	# juke-box en Europe
	if juke_lvl > 0:
		var jg := float(JUKE_LEVELS[juke_lvl - 1][1]) * randf_range(0.85, 1.15) * (1.0 if y < 1965.0 else 0.7)
		main.money += jg
		main.book("europe", jg)
		if main.com != null:
			main.com.declare(jg)
		today += jg
	# contrats Marshall
	for dl in deals.duplicate():
		if _day() >= int(dl["jour"]):
			deals.erase(dl)
			var md: Dictionary = MARSHALL[dl["id"]]
			var gonfle := bool(dl.get("gonfle", false))
			var gain := float(md["gain"]) * (1.5 if gonfle else 1.0)
			if randf() < (0.33 if gonfle else 0.12):
				emp.evidence = minf(100.0, float(emp.evidence) + (12.0 if gonfle else 8.0))
				main.headline("SCANDALE DU PLAN MARSHALL", "Une commission d'enquête du Congrès révèle des factures gonflées sur le chantier « %s ». Une société de Chicago est citée." % md["nom"])
				gain = 0.0 if gonfle else float(md["gain"]) * 0.4
			else:
				main.show_banner("Chantier « %s » livré : %s encaissés%s." % [md["nom"], main._usd(gain), ", factures gonflées comprises" if gonfle else ", en règle"])
			main.money += gain
			main.book("europe", gain)
			if main.com != null and gain > 0.0:
				main.com.declare(gain)
			deals_done.append(String(dl["id"]))
	# l'import d'huile d'olive : une façade qui blanchit
	if olive:
		var lv := minf(main.dirty_cash(), 500.0)
		if lv > 0.0:
			main.pay_dirty(lv)
			main.money += lv * 0.92
			main.book("europe", lv * 0.92)
	# la filière marseillaise
	if heroin == "" and y >= 1952.0 and not main.ui["dialog"].visible:
		heroin = "propose"
		_heroin_offer()
	if heroin == "oui":
		var hg := 1600.0 * randf_range(0.8, 1.2)
		_dirty_gain(hg)
		today += hg
		emp.evidence = minf(100.0, float(emp.evidence) + 0.6)
		main.heat = minf(100.0, float(main.heat) + 0.5)
		if y >= 1957.9 and not main.ui["dialog"].visible and randf() < 0.15:
			_commission_ban()
		if randf() < 0.03:
			emp.evidence = minf(100.0, float(emp.evidence) + 6.0)
			main.show_banner("Le Bureau fédéral des stupéfiants a arrêté un de tes passeurs sur les quais de Brooklyn. Il ne parle pas… pour l'instant.")
	# tableaux douteux : un jour, quelqu'un reconnaît une œuvre volée
	for a in art.keys():
		if String(art[a]) == "douteux" and randf() < 0.01:
			art.erase(a)
			emp.evidence = minf(100.0, float(emp.evidence) + 4.0)
			main.headline("UN TABLEAU VOLÉ PAR LES NAZIS RETROUVÉ À CHICAGO", "« %s », disparu pendant la guerre, a été identifié chez un collectionneur. Il est rendu à ses propriétaires légitimes." % ART[a]["nom"])
	return ", ".join(out)


# ================================================================== TANGER

func buy_boat() -> void:
	if boats >= 4 or not _pay_dirty(BOAT_PRICE):
		return
	boats += 1
	main.show_banner("Une vedette rapide (un ancien torpilleur de la Navy, moteurs Packard) rejoint ta flotte à Tanger.")
	emp.refresh()


func toggle(what: String) -> void:
	match what:
		"guardia":
			guardia = not guardia
		"tanger_chf":
			tanger_chf = not tanger_chf
	emp.refresh()


# ================================================================== LE PARRAIN EXILÉ

func meet_exile() -> void:
	if exile != "arrive" or not _pay_dirty(5000.0):
		return
	exile = "ami"
	if _eur() != null:
		_eur().camorra = true
	main._event_dialog("Le Patron à Naples", "%s te reçoit sur la terrasse d'un hôtel de Santa Lucia, face au Vésuve. « L'Amérique m'a jeté dehors, mais ici, je suis chez moi. Tes affaires en Italie sont mes affaires. »\n\nLa Camorra ne prélève plus rien sur tes colis, tes vedettes de Tanger vendent 15 %% plus cher, et il pourra te présenter de jeunes Siciliens. Respectabilité +5." % EXILE, [["Bacio le mani", func(): pass]])
	emp.refresh()


func _havana_invite() -> void:
	main._event_dialog("La conférence de La Havane", "%s te fait savoir qu'il réunit en décembre, à l'hôtel Nacional de La Havane, les chefs de toutes les grandes familles. Officiellement, on vient écouter un crooner.\n\nY aller coûte 6 000 $ (cadeaux, enveloppes, suites)." % EXILE, [
		["Y aller (6 000 $ sale)", func(): _havana(true)],
		["Décliner", func(): _havana(false)]])


func _havana(go: bool) -> void:
	if go and main.dirty_cash() >= 6000.0:
		main.pay_dirty(6000.0)
		main.book("europe", -6000.0)
		havana = "fait"
		for r in main.pol.rel:
			main.pol.rel[r]["opinion"] = float(main.pol.rel[r]["opinion"]) + 15.0
		main.headline("RÉUNION DE « COMMERÇANTS » À LA HAVANE", "Une trentaine d'hommes d'affaires américains ont loué tout un étage de l'hôtel Nacional. Le FBI prend des photos depuis le trottoir d'en face.")
	else:
		havana = "non"
		main.show_banner("Tu n'iras pas à La Havane. Les autres familles le remarquent.")
	emp.refresh()


# ================================================================== JUKE-BOX, PLAN MARSHALL, HUILE D'OLIVE

func buy_juke() -> void:
	if juke_lvl >= JUKE_LEVELS.size() or _y() < 1947.0:
		return
	var cost := float(JUKE_LEVELS[juke_lvl][0])
	if main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)                          # juke-box et machines à sous : le racket se paie en liquide
	main.book("europe", -cost)
	juke_lvl += 1
	main.show_banner("Tes juke-box et machines à sous arrivent dans les bars de %s. Elvis et Sinatra dans chaque trattoria !" % JUKE_LEVELS[juke_lvl - 1][2])
	emp.refresh()


func bid(id: String) -> void:
	var md: Dictionary = MARSHALL[id]
	if bool(md.get("front", false)) and not _front():
		return
	if deals_done.has(id) or _has_deal(id) or not _pay_dirty(float(md["pot"])):
		return
	deals.append({"id": id, "jour": _day() + int(md["jours"]), "gonfle": main.neg != null and bool(main.neg.surfact) and _front()})
	main.show_banner("Enveloppe remise à un fonctionnaire de Rome : ton entreprise remporte « %s »." % md["nom"])
	emp.refresh()


func _front() -> bool:
	return main.neg != null and bool(main.neg.front)


func _zips_year() -> float:
	return 1948.3 if main.neg != null and main.neg.sicily() else 1955.0


func _zips_ok() -> bool:
	return (exile == "ami" or (main.neg != null and main.neg.sicily())) and _y() >= _zips_year()


func _has_deal(id: String) -> bool:
	for d in deals:
		if String(d["id"]) == id:
			return true
	return false


func buy_olive() -> void:
	if olive or main.money < 15000.0:
		return
	main.money -= 15000.0
	main.book("europe", -15000.0)
	olive = true
	main.show_banner("La société « Bella Sicilia, importations » ouvre ses entrepôts sur Taylor Street : huile d'olive, fromages… et cargaisons qu'on ne déclare pas.")
	emp.refresh()


# ================================================================== LA FILIÈRE MARSEILLAISE

func _heroin_offer() -> void:
	main._event_dialog("La filière marseillaise", "Des Corses de Marseille cherchent un partenaire à New York pour une marchandise qui rapporte plus que tout le reste réuni. Les vieux patrons détestent ça : « Ça attire les fédéraux et ça déshonore la famille. »\n\nAccepter : environ 1 600 $ sales par jour, mais le dossier et la pression montent sans cesse, ta respectabilité chute (−10) et la Commission pourrait un jour l'interdire.\nRefuser : respectabilité +5, et les vieux patrons t'en savent gré.", [
		["Refuser", func(): _heroin(false)],
		["Accepter", func(): _heroin(true)]])


func _heroin(yes: bool) -> void:
	heroin = "oui" if yes else "refus"
	if not yes:
		for r in main.pol.rel:
			main.pol.rel[r]["opinion"] = float(main.pol.rel[r]["opinion"]) + 5.0
		main.show_banner("Tu as refusé. À la Commission, on dit que tu es un homme d'honneur.")
	emp.refresh()


func stop_heroin() -> void:
	if heroin != "oui":
		return
	heroin = "arret"
	main.show_banner("Tu coupes la filière marseillaise. Les Corses sont furieux, les vieux patrons soulagés.")
	emp.refresh()


func _commission_ban() -> void:
	main._event_dialog("La Commission interdit la drogue", "Au sommet d'Apalachin, les familles ont voté : plus personne ne touche à la drogue. « Celui qui continue mettra toutes les familles en danger. »\n\nTu continues ?", [
		["Arrêter la filière", func(): stop_heroin()],
		["Continuer en cachette", func(): _heroin_defy()]])


func _heroin_defy() -> void:
	for r in main.pol.rel:
		main.pol.rel[r]["opinion"] = float(main.pol.rel[r]["opinion"]) - 15.0
	if main.dyn != null and String(main.dyn.commission) == "membre" and randf() < 0.5:
		main.dyn.commission = "exclu"
		for o in main.dyn.members():
			emp.rivals[o]["rancune"] = 100.0
			main.pol.rel[o]["opinion"] = -60.0
		main.headline("LA COMMISSION CONDAMNE LE PATRON DE JOE'S", "Il aurait désobéi à l'interdit voté à Apalachin. Toutes les familles jurent sa perte.")
	else:
		main.show_banner("La Commission a des soupçons. Les autres familles te regardent de travers.")


# ================================================================== LES ZIPS, LE PRÊT SUISSE, L'ART

func zips() -> void:
	if not _zips_ok() or _day() < zips_cd or not _pay_dirty(1500.0):
		return
	zips_cd = _day() + 20
	var names := ["Turiddu", "Calogero", "Gaetano", "Saro", "Nino", "Vincenzo", "Totò", "Ignazio"]
	var who: Array = []
	for i in 3:
		var m: Dictionary = emp._random_man(randi_range(6, 8))
		m["nom"] = "%s « le Zip » %s" % [names[randi() % names.size()], ["Russo", "Lombardo", "Messina", "Caruso", "Ferrara", "Pisciotta"][randi() % 6]]
		m["loyaute"] = randf_range(85.0, 95.0)
		emp.men.append(m)
		who.append(String(m["nom"]))
	main.show_banner("Trois jeunes Siciliens débarquent à Idlewild avec une valise et une adresse : %s. Ils ne parlent pas anglais, et ils ne parleront à personne." % ", ".join(who))
	emp.refresh()


func loan_back(usd: float) -> void:
	var e = _eur()
	if e == null or _y() < 1955.0:
		return
	var need: float = usd * float(e.rate()) * (1.0 if main.zur != null and main.zur.fee_free() else 1.03)
	if float(e.chf) < need:
		return
	e.chf = float(e.chf) - need
	loans += usd
	main.money += usd
	main.book("europe", usd)
	main.show_banner("La Banque Lombard & Cie « prête » %s à tes sociétés de Chicago. Ton propre argent rentre au pays, propre comme un sou neuf." % main._usd(usd))
	if loans > 100000.0 and main.menace != null and randf() < 0.3:
		main.menace.audit_cd = _day()
	emp.refresh()


func buy_art(id: String) -> void:
	var e = _eur()
	if e == null or art.has(id) or _y() < 1946.0 or float(e.chf) < float(ART[id]["chf"]) or (main.neg != null and (main.neg.sold_art.has(id) or main.neg.in_auction(id))):
		return
	e.chf = float(e.chf) - float(ART[id]["chf"])
	art[id] = "douteux" if randf() < 0.25 else "ok"
	main.show_banner("« %s » rejoint la collection du Parrain. Le marchand de Lucerne jure que la provenance est irréprochable." % ART[id]["nom"])
	emp.refresh()


# ================================================================== L'ONGLET

func _row(c: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	c.add_child(r)
	return r


func _sec(c: VBoxContainer, title: String, info: String) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl(title, 17, GOLD))
	c.add_child(main._wrap(info, 12, MUTED))


func tab(c: VBoxContainer) -> void:
	var y := _y()
	c.add_child(main._lbl("🌍 L'Europe d'après-guerre", 20, GOLD))
	if y < 1946.0:
		c.add_child(main._wrap("La guerre n'est pas finie. Rendez-vous en 1946 : Tanger, Naples, le plan Marshall…", 13, MUTED))
		return
	var e = _eur()
	var swiss: bool = e != null and bool(e.account)
	# Tanger
	if y < 1956.8 or main.menu_all():
		_sec(c, "⚓ La filière de Tanger (1946-1956)", "Tanger est une zone internationale sans taxes : les cigarettes américaines y arrivent légalement, puis repartent la nuit en vedettes rapides vers l'Italie et la France. Chaque vedette rapporte environ 320 $ par jour. La Guardia di Finanza en arraisonne une de temps en temps (7 % par jour et par bateau, 2,5 % si on la paie 120 $ par jour).")
		if y >= 1956.8:
			c.add_child(main._lbl("Tanger a rejoint le Maroc indépendant : la zone franche est fermée.", 13, MUTED))
		else:
			var r := _row(c)
			r.add_child(main._lbl("Vedettes : %d / 4" % boats, 14, CREAM))
			var b = main._btn("Acheter une vedette · %s sale" % main._usd(BOAT_PRICE), func(): buy_boat(), 13)
			b.disabled = boats >= 4 or main.dirty_cash() < BOAT_PRICE
			r.add_child(b)
			r.add_child(main._btn(("✓ " if guardia else "") + "Payer la Guardia di Finanza", func(): toggle("guardia"), 12))
			if swiss:
				r.add_child(main._btn(("✓ " if tanger_chf else "") + "Recettes versées en Suisse", func(): toggle("tanger_chf"), 12))
	# le parrain exilé
	_sec(c, "🇮🇹 %s, exilé à Naples" % EXILE, "Expulsé des États-Unis en 1946, il tient encore ses affaires depuis Naples. En faire un ami : plus de part pour la Camorra, Tanger plus rentable, l'invitation à la conférence de La Havane, et plus tard des recrues siciliennes.")
	match exile:
		"arrive":
			var bm = main._btn("Aller lui baiser la main à Naples · 5 000 $ sale", func(): meet_exile(), 13)
			bm.disabled = main.dirty_cash() < 5000.0
			c.add_child(bm)
		"ami":
			c.add_child(main._lbl("✓ Il est ton ami. La Havane : %s." % {"": "pas encore", "invite": "invitation reçue", "fait": "tu y étais (opinion de toutes les familles +15)", "non": "tu as décliné"}.get(havana, ""), 13, GREEN))
		_:
			c.add_child(main._lbl("Il n'est pas encore arrivé.", 12, MUTED))
	# juke-box
	_sec(c, "🎵 Juke-box et machines à sous pour l'Europe (dès 1947)", "Les bars italiens, français et allemands veulent l'Amérique. Une société d'import-export place tes machines et encaisse une part de chaque pièce, en argent propre.")
	if juke_lvl < JUKE_LEVELS.size():
		var jl: Array = JUKE_LEVELS[juke_lvl]
		var bj = main._btn_s("Étendre le réseau à %s · %s (+%s/jour)" % [jl[2], main._usd(float(jl[0])), main._usd(float(jl[1]))], func(): buy_juke(), 13)
		bj.disabled = y < 1947.0 or main.dirty_cash() < float(jl[0])
		c.add_child(bj)
	if juke_lvl > 0:
		c.add_child(main._lbl("✓ Réseau : %s (≈ %s/jour)" % [JUKE_LEVELS[juke_lvl - 1][2], main._usd(float(JUKE_LEVELS[juke_lvl - 1][1]))], 13, GREEN))
	# Marshall
	_sec(c, "🏗 Les contrats du plan Marshall (1948-1952)", "Une enveloppe à Rome ou à Paris, et ton entreprise de construction décroche un chantier de reconstruction. Le paiement arrive à la livraison, en argent propre. Une fois sur huit, une commission du Congrès flaire les factures gonflées.")
	for id in MARSHALL:
		var md: Dictionary = MARSHALL[id]
		var ii: String = id
		var r2 := _row(c)
		r2.add_child(main._fixed(main._lbl(String(md["nom"]), 13, CREAM), 320))
		r2.add_child(main._fixed(main._lbl("+%s en %d jours" % [main._usd(float(md["gain"])), int(md["jours"])], 12, GREEN), 170))
		if deals_done.has(id):
			r2.add_child(main._lbl("✓ livré", 12, GREEN))
		elif _has_deal(id):
			r2.add_child(main._lbl("en chantier", 12, GOLD))
		elif y < float(md["de"]) or y >= 1953.0:
			r2.add_child(main._lbl("de %d à 1952" % int(md["de"]), 12, MUTED))
		elif bool(md.get("front", false)) and not _front():
			r2.add_child(main._lbl("il faut la société écran (onglet Sicile, dockers & Marshall)", 11, MUTED))
		else:
			var bb = main._btn("Enveloppe · %s sale" % main._usd(float(md["pot"])), func(): bid(ii), 12)
			bb.disabled = main.dirty_cash() < float(md["pot"])
			r2.add_child(bb)
	# huile d'olive
	_sec(c, "🫒 Bella Sicilia, importations", "Une société d'import d'huile d'olive et de fromages sur Taylor Street. Chaque jour, elle blanchit jusqu'à 500 $ d'argent sale (8 % de frais) et ajoute 500 $ de capacité aux façades.")
	if olive:
		c.add_child(main._lbl("✓ Les camions de Bella Sicilia roulent.", 13, GREEN))
	else:
		var bo = main._btn("Fonder la société · 15 000 $ propres", func(): buy_olive(), 13)
		bo.disabled = main.money < 15000.0
		c.add_child(bo)
	# filière marseillaise
	if heroin != "":
		_sec(c, "⚠ La filière marseillaise", "Une marchandise venue de Marseille, que les vieux patrons refusent de toucher.")
		match heroin:
			"propose":
				c.add_child(main._lbl("Les Corses attendent ta réponse.", 13, CREAM))
			"refus":
				c.add_child(main._lbl("Tu as refusé : respectabilité +5.", 13, GREEN))
			"oui":
				c.add_child(main._lbl("La filière tourne : ≈ 1 600 $/jour, dossier +0,6/jour, respectabilité −10.", 13, RED))
				c.add_child(main._btn("Couper la filière", func(): stop_heroin(), 13))
			_:
				c.add_child(main._lbl("Tu as coupé la filière.", 13, MUTED))
	# zips
	_sec(c, "🇮🇹 Les « zips » siciliens (dès 1955, dès 1948 si la Sicile te doit un service)", "Par ton ami de Naples, ou par Palerme si tu as financé les élections de 1948, de jeunes Siciliens arrivent par trois : bons combattants (6 à 8), d'une loyauté absolue (85 à 95), et muets comme des tombes.")
	var bz = main._btn("Faire venir trois zips · 1 500 $ sale", func(): zips(), 13)
	bz.disabled = not _zips_ok() or _day() < zips_cd or main.dirty_cash() < 1500.0
	if not _zips_ok():
		bz.tooltip_text = "Il faut être ami avec le parrain exilé à Naples (dès 1955), ou avoir financé les élections italiennes de 1948."
	c.add_child(bz)
	# prêt suisse
	_sec(c, "🏦 Le prêt suisse (dès 1955)", "Ta banque de Zurich « prête » ton propre argent à tes sociétés américaines : il rentre en dollars propres et déclarables, pour 3 %% de frais. Au-delà de 100 000 $, le fisc peut s'intéresser à ces prêts jamais remboursés. Déjà prêté : %s." % main._usd(loans))
	if swiss:
		var r3 := _row(c)
		for v in [5000.0, 20000.0, 50000.0]:
			var vv: float = v
			var need: float = v * float(e.rate()) * (1.0 if main.zur != null and main.zur.fee_free() else 1.03)
			var bl = main._btn("Rapatrier %s · %s CHF" % [main._usd(v), e._chf(need)], func(): loan_back(vv), 12)
			bl.disabled = y < 1955.0 or float(e.chf) < need
			if y < 1955.0:
				bl.tooltip_text = "Possible à partir de 1955."
			elif float(e.chf) < need:
				bl.tooltip_text = "Il manque %s CHF sur le compte suisse (tu as %s CHF)." % [e._chf(need - float(e.chf)), e._chf(float(e.chf))]
			else:
				bl.tooltip_text = "Prélevé sur le compte suisse ; rentre en argent propre."
			r3.add_child(bl)
	else:
		c.add_child(main._lbl("Il faut un compte en Suisse.", 12, MUTED))
	# art
	_sec(c, "🖼 L'art européen d'après-guerre", "Des tableaux à bon prix, payés en francs suisses, pour la collection du Parrain (prestige). Mais certains ont une provenance douteuse : un jour, quelqu'un pourrait les reconnaître.")
	for a in ART:
		var aa: String = a
		var r4 := _row(c)
		r4.add_child(main._fixed(main._lbl(("✓ " if art.has(a) else "") + String(ART[a]["nom"]), 13, GREEN if art.has(a) else CREAM), 380))
		r4.add_child(main._fixed(main._lbl("prestige +%d" % int(ART[a]["prestige"]), 12, MUTED), 100))
		if main.neg != null and (main.neg.sold_art.has(a) or main.neg.in_auction(a)):
			r4.add_child(main._lbl("vendu à Genève", 12, MUTED))
		elif not art.has(a):
			var ba = main._btn("%s CHF" % (e._chf(float(ART[a]["chf"])) if e != null else str(int(ART[a]["chf"]))), func(): buy_art(aa), 12)
			ba.disabled = not swiss or float(e.chf) < float(ART[a]["chf"])
			r4.add_child(ba)


func save_data() -> Dictionary:
	return {"boats": boats, "guardia": guardia, "tanger_chf": tanger_chf, "exile": exile, "havana": havana, "juke": juke_lvl, "deals": deals, "deals_done": deals_done,
		"olive": olive, "heroin": heroin, "zips_cd": zips_cd, "art": art, "loans": loans}


func load_data(d: Dictionary) -> void:
	boats = int(d.get("boats", 0))
	guardia = bool(d.get("guardia", false))
	tanger_chf = bool(d.get("tanger_chf", true))
	exile = String(d.get("exile", ""))
	havana = String(d.get("havana", ""))
	juke_lvl = int(d.get("juke", 0))
	deals = []
	for dl in d.get("deals", []):
		if typeof(dl) == TYPE_DICTIONARY and MARSHALL.has(String(dl.get("id", ""))):
			deals.append({"id": String(dl["id"]), "jour": int(dl.get("jour", 0)), "gonfle": bool(dl.get("gonfle", false))})
	deals_done = []
	for id in d.get("deals_done", []):
		deals_done.append(String(id))
	olive = bool(d.get("olive", false))
	heroin = String(d.get("heroin", ""))
	zips_cd = int(d.get("zips_cd", 0))
	art = {}
	var a0 = d.get("art", {})
	if typeof(a0) == TYPE_DICTIONARY:
		for a in a0:
			if ART.has(String(a)):
				art[String(a)] = String(a0[a])
	loans = float(d.get("loans", 0.0))
