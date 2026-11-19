extends Node
## Berlin et l'Allemagne coupée en deux : le marché noir (1945-1948) payé en Reichsmarks, le pari de la réforme
## monétaire de juin 1948, le pont aérien (1948-1949) avec le Clipper, la contrebande à travers le rideau de fer
## (1949-1961), le commerce des secrets (vrais ou faux, fabriqués en Suisse) et les tunnels sous le Mur (dès 1961).

const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const REFORM := 1948.47                 # 20 juin 1948 : le Deutsche Mark remplace le Reichsmark
const AIRLIFT := [1948.48, 1949.37]     # le blocus de Berlin-Ouest
const PROPS := {
	"kudamm":  {"nom": "Immeuble en ruine sur le Kurfürstendamm", "rm": 180000.0, "loyer": 140.0},
	"kreuz":   {"nom": "Usine de Kreuzberg bombardée", "rm": 260000.0, "loyer": 210.0},
	"wannsee": {"nom": "Villa au bord du Wannsee", "rm": 120000.0, "loyer": 80.0},
}
const BORDER_GOODS := {
	"leica":   {"nom": "Appareils photo Leica (à l'Est)", "cout": 900.0, "gain": 2600.0},
	"montres": {"nom": "Montres suisses (à l'Est)", "cout": 700.0, "gain": 2000.0},
	"cafe":    {"nom": "Café et bas nylon (à l'Est)", "cout": 400.0, "gain": 1200.0},
	"jazz":    {"nom": "Disques de jazz et de rock (à l'Est)", "cout": 250.0, "gain": 900.0},
}

var main
var emp
var rm := 0.0                   # Reichsmarks accumulés au marché noir
var rub := 0.0                  # roubles transférables gagnés à l'Est après le Mur (dépensés à Cuba, exports.gd)
var pay_rub := false            # se faire payer en roubles les passages vers l'Est
var dm := 0.0                   # Deutsche Marks après la réforme
var props: Array = []           # biens achetés à Berlin
var reform_done := false
var tip_known := false
var air_cd := 0
var grounded_until := 0
var border_cd := 0
var bribe_air := false
var bribe_vopo := false
var secrets_cd := 0
var traitor_until := 0
var fake_cd := 0
var tunnels: Array = []         # {fin}
var tunnel_cd := 0
var saved := 0                  # personnes passées à l'Ouest
var stats := {"pont": 0, "frontiere": 0, "cia": 0, "kgb": 0}


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _y() -> float:
	var d: Array = main.cal_date()
	return float(d[0]) + (float(d[1]) - 1.0) / 12.0 + (float(d[2]) - 1.0) / 365.0


func _eur():
	return main.eur


func _gain(v: float) -> void:
	main.money += v
	main.book("berlin", v)
	emp.dirty_income(v)


func _pay(v: float) -> bool:
	if float(main.money) + float(main.dirty_cash()) < v:
		main.show_banner("Il faut %s." % main._usd(v))
		return false
	main.pay_dirty_first(v)
	main.book("berlin", -v)
	return true


func respect_bonus() -> float:
	return minf(10.0, saved / 40.0)


## acheter des Reichsmarks avec des dollars au marché noir : le GI et sa cartouche de Lucky Strike font la loi,
## le dollar s'y échange bien au-dessus du cours officiel (10 RM). La police criminelle de l'armée (CID) rôde.
func rm_rate() -> float:
	return 25.0 if _y() < 1947.5 else 32.0          # plus la réforme approche, plus le Reichsmark s'effondre


func buy_rm(usd: float) -> void:
	if reform_done or _y() < 1945.5 or not _pay(usd):
		return
	if randf() < 0.08:
		emp.evidence = minf(100.0, float(emp.evidence) + 2.0)
		main.show_banner("La police criminelle de l'armée américaine (CID) a coffré ton changeur à la gare du Zoo : %s envolés, dossier +2." % main._usd(usd))
		emp.refresh()
		return
	var got := usd * rm_rate() * randf_range(0.9, 1.12)
	rm += got
	main.show_banner("Ton changeur de la porte de Brandebourg a échangé %s contre %d Reichsmarks." % [main._usd(usd), int(got)])
	emp.refresh()


func open_parcels() -> void:
	# raccourci vers les colis pour l'Europe, Berlin et paiement en Reichsmarks déjà choisis
	var e = _eur()
	if e == null:
		return
	e.sel_dest = "berlin"
	e.sel_mode = "rm"
	emp.open("m_transat")


func add_rm(usd: float) -> void:
	# les gains du marché noir de Berlin, payés en Reichsmarks (10 pour un dollar au cours officiel)
	rm += usd * 10.0


# ================================================================== LA JOURNÉE

func on_day() -> String:
	var out: Array = []
	var y := _y()
	if not reform_done and y >= REFORM:
		_reform()
	if reform_done and not props.is_empty():
		var rent := 0.0
		for p in props:
			rent += float(PROPS[p]["loyer"]) * minf(3.0, 1.0 + (y - 1948.5) * 0.15)     # le miracle économique
		dm += rent
	if traitor_until > _day():
		emp.evidence = minf(100.0, float(emp.evidence) + 0.3)
	if y >= 1950.0 and _day() >= secrets_cd and randf() < 0.04 and not main.ui["dialog"].visible:
		secrets_cd = _day() + 30
		_secret_found()
	for t in tunnels.duplicate():
		if _day() >= int(t["fin"]):
			tunnels.erase(t)
			out.append(_tunnel_done())
	return ", ".join(out.filter(func(x): return String(x) != ""))


# ================================================================== LA RÉFORME MONÉTAIRE

func buy_tip() -> void:
	if tip_known or _y() >= REFORM or not _pay(2000.0):
		return
	tip_known = true
	main._event_dialog("Un tuyau de l'OMGUS", "Un officier du gouvernement militaire américain, autour d'un verre au Harnack-Haus : « Des caisses de billets neufs sont arrivées de Washington sous escorte. Opération Bird Dog. Le Reichsmark sera mort le 20 juin 1948. Débarrassez-vous-en avant. »", [["Merci, major", func(): pass]])
	emp.refresh()


func rm_to_usd() -> void:
	if rm <= 0.0 or reform_done:
		return
	var g := rm / 10.0 * 0.55           # changé au marché noir : on y perd près de moitié
	rm = 0.0
	_gain(g)
	main.show_banner("Tes Reichsmarks changés au marché noir de Berlin : %s." % main._usd(g))
	emp.refresh()


func buy_prop(id: String) -> void:
	if props.has(id) or reform_done or rm < float(PROPS[id]["rm"]):
		return
	rm -= float(PROPS[id]["rm"])
	props.append(id)
	main.show_banner("%s est à toi, payé en Reichsmarks. Les briques, elles, ne perdront pas leur valeur." % PROPS[id]["nom"])
	emp.refresh()


func _reform() -> void:
	reform_done = true
	var lost := rm * (1.0 - 0.065)
	dm += rm * 0.065
	rm = 0.0
	main.headline("BERLIN : LE DEUTSCHE MARK REMPLACE LE REICHSMARK", "Du jour au lendemain, les vieux billets ne valent plus rien : 100 Reichsmarks deviennent 6,50 Deutsche Marks. Les spéculateurs du marché noir pleurent dans les cafés du Kurfürstendamm.")
	if lost > 0.0:
		main._event_dialog("La réforme monétaire", "Tu avais encore %d Reichsmarks : il ne t'en reste que %d Deutsche Marks. Tes immeubles berlinois, eux, n'ont rien perdu… et rapporteront désormais de vrais loyers." % [int(lost / 0.935), int(dm)], [["Verdammt", func(): pass]])


func dm_rate() -> float:
	return 4.2                          # Deutsche Marks pour un dollar


func dm_out(to_chf: bool) -> void:
	if dm <= 0.0:
		return
	var usd := dm / dm_rate()
	dm = 0.0
	var e = _eur()
	if to_chf and e != null and bool(e.account):
		e.chf = float(e.chf) + usd * float(e.rate())
		main.show_banner("Tes Deutsche Marks partent à Zurich : %s CHF." % e._chf(usd * float(e.rate())))
	else:
		main.money += usd
		main.book("berlin", usd)
		if main.com != null:
			main.com.declare(usd)
		main.show_banner("Tes Deutsche Marks changés en dollars propres : %s." % main._usd(usd))
	emp.refresh()


# ================================================================== LE PONT AÉRIEN

func airlift_on() -> bool:
	return _y() >= float(AIRLIFT[0]) and _y() < float(AIRLIFT[1])


func fly_airlift() -> void:
	var e = _eur()
	if e == null or not bool(e.clipper) or not airlift_on() or _day() < air_cd or _day() < grounded_until:
		return
	var cost := 1500.0 + (500.0 if bribe_air else 0.0)
	if not _pay(cost):
		return
	air_cd = _day() + 2
	if randf() < (0.05 if bribe_air else 0.15):
		grounded_until = _day() + 10
		emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
		main.headline("UN HYDRAVION PRIVÉ INTERCEPTÉ À TEMPELHOF", "L'US Air Force a saisi la cargaison d'un Clipper qui s'était glissé dans le pont aérien : café, cigarettes et pénicilline destinés au marché noir.")
		main.show_banner("Ton Clipper est consigné 10 jours à Rhein-Main et la cargaison est saisie.")
		emp.refresh()
		return
	var g := randf_range(6000.0, 9000.0)
	_gain(g)
	stats["pont"] = int(stats["pont"]) + 1
	main.show_banner("Le Clipper amerrit sur le lac de Havel entre deux C-54 : café, charbon, cigarettes et pénicilline vendus en une nuit, %s." % main._usd(g))
	emp.refresh()


# ================================================================== LE RIDEAU DE FER

func rub_on() -> bool:
	return _y() >= 1961.62                  # le Mur : les Ostmarks se changent en roubles transférables à Karlshorst


func border_on() -> bool:
	return _y() >= 1949.4


func border_run(id: String) -> void:
	if not border_on() or _day() < border_cd:
		return
	var gd: Dictionary = BORDER_GOODS[id]
	var cost := float(gd["cout"]) + (300.0 if bribe_vopo else 0.0)
	if not _pay(cost):
		return
	border_cd = _day() + 3
	var risk := (0.05 if bribe_vopo else 0.12) * (1.6 if _y() >= 1961.6 else 1.0)
	if randf() < risk:
		var m := _random_man()
		var txt := "La Vopo a fouillé la Volkswagen à la Friedrichstraße : marchandise saisie."
		if not m.is_empty() and randf() < 0.5:
			emp.men.erase(m)
			txt += " %s est jeté dans une prison de la Stasi." % m["nom"]
		main.show_banner(txt)
		emp.refresh()
		return
	var g := float(gd["gain"]) * randf_range(0.85, 1.2)
	stats["frontiere"] = int(stats["frontiere"]) + 1
	if pay_rub and rub_on():
		# payé en Ostmarks, qu'un officier soviétique de Karlshorst change en roubles transférables (+20 %, 0,90 pour 1 $)
		var r := g * 1.2 * 0.9
		rub += r
		main.show_banner("%s passés à l'Est, payés en Ostmarks : un officier soviétique de Karlshorst les change en %d roubles transférables. Inutiles en Amérique… mais à La Havane, si." % [gd["nom"].split(" (")[0], int(r)])
		emp.refresh()
		return
	_gain(g)
	main.show_banner("%s passés à l'Est : %s." % [gd["nom"].split(" (")[0], main._usd(g)])
	emp.refresh()


func _random_man() -> Dictionary:
	var free: Array = []
	for m in emp.men:
		if String(m["poste"]) == "libre":
			free.append(m)
	return free[randi() % free.size()] if not free.is_empty() else {}


func toggle(what: String) -> void:
	match what:
		"air":
			bribe_air = not bribe_air
		"rub":
			pay_rub = not pay_rub
		_:
			bribe_vopo = not bribe_vopo
	emp.refresh()


# ================================================================== LES SECRETS

func _secret_found() -> void:
	var what: String = ["les plans d'une base de l'OTAN en Bavière", "la liste des agents de la CIA à Berlin-Est", "les codes radio de la 7e armée américaine", "un rapport sur la bombe atomique soviétique"][randi() % 4]
	main._event_dialog("Des documents qui brûlent les doigts", "Un de tes passeurs berlinois a récupéré %s dans une valise oubliée au Kempinski. Deux acheteurs se présentent." % what, [
		["Les vendre à la CIA (preuves −15, Kane freiné 30 jours)", func(): _sell_secret("cia")],
		["Les vendre au KGB (60 000 $, mais le FBI te traquera)", func(): _sell_secret("kgb")],
		["Les brûler", func(): pass]])


func _sell_secret(to: String) -> void:
	if to == "cia":
		emp.evidence = maxf(0.0, float(emp.evidence) - 15.0)
		emp.kane_discredit = maxi(int(emp.kane_discredit), _day()) + 30
		stats["cia"] = int(stats["cia"]) + 1
		main.show_banner("Un homme de la CIA prend la valise et laisse un numéro de téléphone. À Washington, quelqu'un demande à Kane de « lever le pied ».")
	else:
		_gain(60000.0)
		traitor_until = _day() + 60
		emp.evidence = minf(100.0, float(emp.evidence) + 10.0)
		stats["kgb"] = int(stats["kgb"]) + 1
		main.show_banner("Le KGB paie en dollars neufs. Mais le FBI te soupçonne de trahison : pendant 60 jours, le dossier grossit chaque jour.")
	emp.refresh()


func fake_cost() -> float:
	return 30000.0


func sell_fake(to: String) -> void:
	# de faux documents fabriqués à Zurich par un ancien de l'Abwehr, pour égarer un camp ou l'autre
	var e = _eur()
	if e == null or not bool(e.account) or _y() < 1950.0 or _day() < fake_cd or float(e.chf) < fake_cost():
		return
	e.chf = float(e.chf) - fake_cost()
	fake_cd = _day() + 20
	var caught := randf() < 0.25
	if to == "cia":
		if caught:
			emp.evidence = minf(100.0, float(emp.evidence) + 15.0)
			main.show_banner("La CIA a découvert que les « plans soviétiques » étaient faux. Washington n'aime pas qu'on se moque de lui : preuves +15.")
		else:
			_gain(45000.0)
			main.show_banner("La CIA achète tes faux plans de chars soviétiques et lance une enquête inutile : 45 000 $. Le KGB rit sans savoir pourquoi.")
	else:
		if caught:
			var lost: Array = []
			for i in 2:
				var m := _random_man()
				if not m.is_empty():
					emp.men.erase(m)
					lost.append(String(m["nom"]))
			main.show_banner("Le KGB a compris que les documents étaient faux. On retrouve %s dans la Spree." % (", ".join(lost) if not lost.is_empty() else "un de tes contacts"))
		else:
			_gain(70000.0)
			emp.evidence = maxf(0.0, float(emp.evidence) - 5.0)
			main.show_banner("Le KGB paie 70 000 $ pour de faux plans de missiles américains. À Moscou, des ingénieurs vont perdre des mois. La CIA, informée, te remercie discrètement : preuves −5.")
	emp.refresh()


# ================================================================== LES TUNNELS

func tunnel_on() -> bool:
	return _y() >= 1961.62


func dig() -> void:
	if not tunnel_on() or _day() < tunnel_cd or not _pay(25000.0):
		return
	tunnel_cd = _day() + 15
	tunnels.append({"fin": _day() + 10})
	main.show_banner("Des étudiants creusent depuis la cave d'une boulangerie de la Bernauer Straße. La famille paie les pelles, les étais… et le silence.")
	emp.refresh()


func _tunnel_done() -> String:
	if randf() < 0.2:
		main.headline("LA STASI DÉCOUVRE UN TUNNEL SOUS LE MUR", "Les gardes-frontière est-allemands ont fait sauter un tunnel de 140 mètres sous la Bernauer Straße. Les passeurs ont été arrêtés.")
		return ""
	var n := randi_range(25, 60)
	saved += n
	var g := n * 300.0
	main.money += g
	main.book("berlin", g)
	if main.qrt != null:
		main.qrt.charity = minf(30.0, float(main.qrt.charity) + 3.0)
	main.headline("%d BERLINOIS DE L'EST PASSENT SOUS LE MUR" % n, "Par un tunnel creusé sous la Bernauer Straße, des familles entières ont rejoint l'Ouest. On murmure qu'un « bienfaiteur américain » a tout financé.")
	return "%d personnes passées à l'Ouest" % n


# ================================================================== L'ONGLET

func _row(c: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	c.add_child(r)
	return r


func _sec(c: VBoxContainer, t: String, info: String) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl(t, 18, GOLD))
	c.add_child(main._wrap(info, 12, MUTED))


func tab(c: VBoxContainer) -> void:
	var y := _y()
	var e = _eur()
	c.add_child(main._lbl("🇩🇪 Berlin, la ville coupée en deux", 20, GOLD))
	if y < 1945.5:
		c.add_child(main._wrap("Berlin n'est pas encore tombée. Rendez-vous à l'été 1945.", 13, MUTED))
		return
	# marché noir et réforme
	_sec(c, "Le marché noir de Berlin et les Reichsmarks", "Berlin est une destination pour tes colis (onglet Colis pour l'Europe) jusqu'en juin 1948 : tout s'y paie en cigarettes, et tu peux te faire payer en Reichsmarks. Le 20 juin 1948, la réforme monétaire réduira les Reichsmarks à 6,5 %% de leur valeur. Les immeubles achetés avant, eux, garderont leur valeur et rapporteront des loyers en Deutsche Marks, de plus en plus élevés avec le miracle économique.")
	if not reform_done:
		c.add_child(main._lbl("Reichsmarks : %d RM (≈ %s au cours officiel)" % [int(rm), main._usd(rm / 10.0)], 15, CREAM))
		var r := _row(c)
		var b0 = main._btn("Changer au marché noir (≈ %s, −45 %%)" % main._usd(rm / 10.0 * 0.55), func(): rm_to_usd(), 12)
		b0.disabled = rm <= 0.0
		r.add_child(b0)
		# comment se procurer des Reichsmarks
		c.add_child(main._wrap("Deux façons d'en avoir : changer des dollars au marché noir (≈ %d RM pour 1 $, 8 %% de risque de tomber sur la police de l'armée), ou envoyer des colis à Berlin ou à Brême payés en Reichsmarks." % int(rm_rate()), 12, MUTED))
		var rb := _row(c)
		for amt in [2000.0, 10000.0, 50000.0]:
			var a: float = amt
			var bx = main._btn_m("Changer %s → ≈ %d RM" % [main._usd(a), int(a * rm_rate())], func(): buy_rm(a), 12)
			bx.disabled = float(main.money) + float(main.dirty_cash()) < a
			rb.add_child(bx)
		var bpc = main._btn("📦 Envoyer un colis à Berlin, payé en Reichsmarks", func(): open_parcels(), 12)
		bpc.disabled = e == null or not bool(e.dest_open("berlin"))
		rb.add_child(bpc)
		if not tip_known:
			var bt = main._btn_m("Acheter un tuyau à un officier de l'OMGUS · 2 000 $", func(): buy_tip(), 12)
			r.add_child(bt)
		else:
			r.add_child(main._lbl("Tuyau : la réforme tombera le 20 juin 1948.", 12, RED))
	else:
		c.add_child(main._lbl("Deutsche Marks : %d DM (≈ %s)" % [int(dm), main._usd(dm / dm_rate())], 15, CREAM))
		var r2 := _row(c)
		var b1 = main._btn("Changer en dollars propres", func(): dm_out(false), 12)
		b1.disabled = dm <= 0.0
		r2.add_child(b1)
		var b2 = main._btn("Envoyer à Zurich", func(): dm_out(true), 12)
		b2.disabled = dm <= 0.0 or e == null or not bool(e.account)
		r2.add_child(b2)
	for p in PROPS:
		var pp: String = p
		var r3 := _row(c)
		r3.add_child(main._fixed(main._lbl(("✓ " if props.has(p) else "") + String(PROPS[p]["nom"]), 13, GREEN if props.has(p) else CREAM), 380))
		if props.has(p):
			r3.add_child(main._lbl("loyer ≈ %d DM/jour" % int(float(PROPS[p]["loyer"]) * minf(3.0, 1.0 + maxf(0.0, y - 1948.5) * 0.15)), 12, GREEN))
		elif not reform_done:
			var bp = main._btn("%d RM" % int(PROPS[p]["rm"]), func(): buy_prop(pp), 12)
			bp.disabled = rm < float(PROPS[p]["rm"])
			r3.add_child(bp)
		else:
			r3.add_child(main._lbl("plus en vente", 12, MUTED))
	# pont aérien
	_sec(c, "✈ Le pont aérien (juin 1948 - mai 1949)", "Les Soviétiques bloquent Berlin-Ouest : tout arrive par avion. Ton Clipper se glisse entre les C-54 et vend sa cargaison au prix fort (6 000 à 9 000 $ par vol, un vol tous les 2 jours). L'US Air Force surveille les avions privés : 15 %% de risque, 5 %% si tu glisses quelques billets aux contrôleurs (500 $ par vol).")
	if not airlift_on():
		c.add_child(main._lbl("Le blocus n'a pas lieu en ce moment.", 12, MUTED))
	elif e == null or not bool(e.clipper):
		c.add_child(main._lbl("Il faut le Clipper (onglet Suisse).", 12, RED))
	else:
		var r4 := _row(c)
		var bf = main._btn_m("Faire un vol pour Berlin · 1 500 $", func(): fly_airlift(), 13)
		bf.disabled = _day() < air_cd or _day() < grounded_until
		r4.add_child(bf)
		r4.add_child(main._btn(("✓ " if bribe_air else "") + "Payer les contrôleurs", func(): toggle("air"), 12))
		if _day() < grounded_until:
			r4.add_child(main._lbl("Clipper consigné jusqu'au jour %d" % grounded_until, 12, RED))
	# frontière
	if border_on() or main.menu_all():
		_sec(c, "🚧 Le rideau de fer (dès 1949)", "Une Volkswagen à double fond passe de l'Ouest à l'Est : ce qui manque là-bas se vend une fortune. Un passage tous les 3 jours. La police est-allemande (la Vopo) fouille une voiture sur huit, une sur vingt si tu paies un garde (300 $). Après le Mur, en 1961, c'est 60 %% plus risqué.")
		if not border_on():
			c.add_child(main._lbl("Les deux Allemagne n'existent pas encore.", 12, MUTED))
		else:
			for g in BORDER_GOODS:
				var gg: String = g
				var gd: Dictionary = BORDER_GOODS[g]
				var r5 := _row(c)
				r5.add_child(main._fixed(main._lbl(String(gd["nom"]), 13, CREAM), 320))
				var bb = main._btn_m("Coût %s → ≈ %s" % [main._usd(float(gd["cout"])), main._usd(float(gd["gain"]))], func(): border_run(gg), 12)
				bb.disabled = _day() < border_cd
				r5.add_child(bb)
			c.add_child(main._btn(("✓ " if bribe_vopo else "") + "Payer un garde-frontière (300 $ par passage)", func(): toggle("vopo"), 12))
			if rub_on():
				var rr := _row(c)
				rr.add_child(main._btn(("✓ " if pay_rub else "") + "Payé en Ostmarks, changés en roubles transférables par un officier soviétique (+20 %, utilisables à Cuba)", func(): toggle("rub"), 12))
				rr.add_child(main._lbl("Roubles transférables : %d ₽" % int(rub), 14, GOLD))
	# secrets
	_sec(c, "🕵 Le commerce des secrets (dès 1950)", "De temps en temps, ton réseau tombe sur de vrais documents : à toi de choisir l'acheteur. Et depuis Zurich, un ancien faussaire de l'Abwehr fabrique de faux dossiers (30 000 CHF) pour égarer la CIA ou le KGB. Un faux sur quatre est démasqué. Ventes : CIA %d · KGB %d." % [int(stats["cia"]), int(stats["kgb"])])
	if traitor_until > _day():
		c.add_child(main._lbl("⚠ Le FBI te soupçonne de trahison jusqu'au jour %d." % traitor_until, 13, RED))
	if y >= 1950.0:
		var r6 := _row(c)
		var bc = main._btn("Faux dossier soviétique pour la CIA (≈ 45 000 $)", func(): sell_fake("cia"), 12)
		bc.disabled = e == null or not bool(e.account) or _day() < fake_cd or float(e.chf) < fake_cost()
		r6.add_child(bc)
		var bk = main._btn("Faux dossier américain pour le KGB (≈ 70 000 $)", func(): sell_fake("kgb"), 12)
		bk.disabled = bc.disabled
		r6.add_child(bk)
	# tunnels
	_sec(c, "⛏ Les tunnels sous le Mur (dès août 1961)", "La famille finance des tunnels creusés depuis des caves de Berlin-Ouest (25 000 $, 10 jours). Chaque tunnel réussi fait passer des dizaines de personnes, rapporte un peu (300 $ par personne) et beaucoup de respectabilité. La Stasi en découvre un sur cinq. Personnes passées à l'Ouest : %d." % saved)
	if tunnel_on():
		var bd = main._btn_m("Financer un tunnel · 25 000 $", func(): dig(), 13)
		bd.disabled = _day() < tunnel_cd
		c.add_child(bd)
		for t in tunnels:
			c.add_child(main._lbl("   tunnel en cours, fin le jour %d" % int(t["fin"]), 12, CREAM))


func save_data() -> Dictionary:
	return {"rm": rm, "dm": dm, "props": props, "reform": reform_done, "tip": tip_known, "air_cd": air_cd, "grounded": grounded_until, "border_cd": border_cd,
		"bribe_air": bribe_air, "bribe_vopo": bribe_vopo, "secrets_cd": secrets_cd, "traitor": traitor_until, "fake_cd": fake_cd, "tunnels": tunnels, "tunnel_cd": tunnel_cd, "saved": saved, "stats": stats, "rub": rub, "pay_rub": pay_rub}


func load_data(d: Dictionary) -> void:
	rm = float(d.get("rm", 0.0))
	dm = float(d.get("dm", 0.0))
	props = []
	for p in d.get("props", []):
		if PROPS.has(String(p)):
			props.append(String(p))
	reform_done = bool(d.get("reform", false))
	tip_known = bool(d.get("tip", false))
	air_cd = int(d.get("air_cd", 0))
	grounded_until = int(d.get("grounded", 0))
	border_cd = int(d.get("border_cd", 0))
	rub = float(d.get("rub", 0.0))
	pay_rub = bool(d.get("pay_rub", false))
	bribe_air = bool(d.get("bribe_air", false))
	bribe_vopo = bool(d.get("bribe_vopo", false))
	secrets_cd = int(d.get("secrets_cd", 0))
	traitor_until = int(d.get("traitor", 0))
	fake_cd = int(d.get("fake_cd", 0))
	tunnels = []
	for t in d.get("tunnels", []):
		if typeof(t) == TYPE_DICTIONARY:
			tunnels.append({"fin": int(t.get("fin", 0))})
	tunnel_cd = int(d.get("tunnel_cd", 0))
	saved = int(d.get("saved", 0))
	var st = d.get("stats", {})
	if typeof(st) == TYPE_DICTIONARY:
		for k in stats:
			if st.has(k):
				stats[k] = int(st[k])
