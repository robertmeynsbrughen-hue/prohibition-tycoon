extends Node
## Les fêtes du quartier, au-delà des décorations et de l'affluence déjà gérées par main.gd (D.HOLIDAYS) :
## la fête de San Gennaro (nouvelle : arches lumineuses, stands des forains, racket et convoitise des Siciliens),
## le défilé de la Saint-Patrick (banderoles vertes en travers de la rue, diplomatie avec les Irlandais, sans bonus
## d'affluence en plus), la tournée des enveloppes de Noël (sans bonus d'affluence en plus),
## et la trattoria Mamma Rosa, quartier général à l'abri des micros.

const E := preload("res://scripts/empire_data.gd")
const D := preload("res://scripts/data.gd")
const P := preload("res://scripts/props.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const STALLS := ["ZEPPOLE", "SAUCISSES", "CANNOLI", "TORRONE", "CALZONE", "LOTERIE", "GELATI", "CHAPELETS"]
const TRATTORIA_PRICE := 18000.0
const NAME := "TRATTORIA MAMMA ROSA"

var main
var emp
var layer: Node3D
var shown := ""
# San Gennaro
var sg_year := 0                # dernière année où la fête a été financée
var sg_racket_year := 0         # année où un rival a déjà réclamé sa part
var sg_take := 0.0              # protection encaissée pendant la fête en cours
var sg_total := 0.0
var sg_funded := 0              # fêtes financées (respectabilité)
var sg_shared := false          # cette année, une part va au rival
# Saint-Patrick et Noël
var pat_year := 0
var xmas_env_year := 0
var xmas_turkey_year := 0
var turkeys := 0
# trattoria
var trat := false
var sweep := true
var bugged := false
var bug_found := 0
var sitdown_cd := 0
var trat_sign: Node3D


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _year() -> int:
	return int(main.cal_date()[0])


func _em() -> float:
	return float(main.era_price_mult())


func _in_window(m1: int, d1: int, m2: int, d2: int) -> bool:
	# la période de jeu en cours touche-t-elle cette fenêtre du calendrier ?
	for i in maxi(1, int(main.cur_step)):
		var dt: Array = main.date_from_days(int(main.cal_days) + i)
		var v: int = int(dt[1]) * 100 + int(dt[2])
		if v >= m1 * 100 + d1 and v <= m2 * 100 + d2:
			return true
	return false


func san_gennaro() -> bool:
	return _in_window(9, 12, 9, 22)


func st_patrick() -> bool:
	return _in_window(3, 14, 3, 18)


func christmas() -> bool:
	return _in_window(12, 10, 12, 31)


func _rival(origin: String, fallback: String) -> String:
	for r in emp.rivals:
		if emp.rivals[r]["alive"] and emp.rival_known(r) and String(E.RIVALS[r].get("origine", "")) == origin:
			return r
	if emp.rivals.has(fallback) and emp.rivals[fallback]["alive"]:
		return fallback
	return ""


## affluence au bar : seule la San Gennaro (qui n'existe pas dans D.HOLIDAYS) en ajoute, et jamais en même temps qu'une autre fête
func entry_mult() -> float:
	if san_gennaro() and String(main.holiday()) == "":
		return 1.12 if sg_year == _year() else 1.06
	return 1.0


func respect_bonus() -> float:
	return minf(8.0, sg_funded * 2.0) + minf(6.0, turkeys * 1.5) + (4.0 if trat else 0.0)


func launder_bonus() -> float:
	return 400.0 if trat else 0.0


# ================================================================== LA JOURNÉE

func on_day() -> String:
	var out: Array = []
	# la fête de San Gennaro : les forains paient la protection
	if san_gennaro():
		var g := 260.0 * _em() * randf_range(0.8, 1.2) * maxi(1, int(main.cur_step)) / 3.0
		if sg_shared:
			g *= 0.6
		main.money += g
		main.book("quartier", g)
		emp.dirty_income(g)
		sg_take += g
		sg_total += g
		out.append("San Gennaro %s" % main._usd(g))
		var r := _rival("siciliens", "lombardi")
		if r != "" and sg_racket_year != _year() and randf() < 0.5:
			sg_racket_year = _year()
			main._event_dialog("San Gennaro : on réclame sa part", "Des hommes de %s font le tour des stands en disant que « la fête de San Gennaro, c'est l'affaire des Siciliens ». Ils veulent 40 %% de ce que paient les forains.\n\nPayer : ils repartent contents (opinion +10).\nRefuser : tes hommes les raccompagnent au bout de la rue (opinion −20, risque de guerre)." % E.RIVALS[r]["nom"], [
				["Partager", _sg_answer.bind(r, true)],
				["Refuser", _sg_answer.bind(r, false)]])
	else:
		if sg_take > 0.0:
			main.show_banner("La fête de San Gennaro est finie : les forains ont payé %s de protection." % main._usd(sg_take))
		sg_take = 0.0
		sg_shared = false
	# trattoria : le micro du FBI
	if trat:
		if sweep:
			main.pay_dirty_first(50.0 * _em())
			main.book("quartier", -50.0 * _em())
		if bugged:
			emp.evidence = minf(100.0, float(emp.evidence) + 0.6)
			if sweep and randf() < 0.5:
				bugged = false
				bug_found += 1
				main.show_banner("Le détecteur a trouvé un micro du FBI sous la nappe de la table du fond, à la trattoria. Il finit dans la sauce tomate.")
		elif randf() < (0.004 if sweep else 0.02):
			bugged = true
		else:
			# les vraies réunions se tiennent ici, loin des micros de Joe's
			emp.evidence = maxf(0.0, float(emp.evidence) - 0.25)
		var tg := 120.0 * _em() * randf_range(0.8, 1.2)
		main.money += tg
		main.book("quartier", tg)
	refresh_visuals()
	return ", ".join(out)


func _sg_answer(r: String, share: bool) -> void:
	if share:
		sg_shared = true
		main.pol.rel[r]["opinion"] = clampf(float(main.pol.rel[r]["opinion"]) + 10.0, -100.0, 100.0)
		main.show_banner("%s touchera 40 %% de la fête cette année." % E.RIVALS[r]["nom"])
	else:
		main.pol.offend(r, 20.0)
		main.show_banner("Tes hommes ont raccompagné les Siciliens au bout de la rue, sous les yeux des forains. Ils s'en souviendront.")
	emp.refresh()


# ================================================================== LES ACTIONS

func fund_sg() -> void:
	var cost := 2500.0 * _em()
	if sg_year == _year() or float(main.money) < cost:
		return
	main.pay_dirty_first(cost)
	main.book("quartier", -cost)
	sg_year = _year()
	sg_funded += 1
	main.headline("LA STATUE DE SAN GENNARO COUVERTE DE BILLETS", "Orchestre, feux d'artifice et procession : la fête de cette année a été offerte par « un généreux paroissien de State Street ».")
	emp.refresh()


func fund_parade() -> void:
	var cost := 1500.0 * _em()
	if pat_year == _year() or float(main.money) < cost:
		return
	main.pay_dirty_first(cost)
	main.book("quartier", -cost)
	pat_year = _year()
	var r := _rival("irlandais", "doyle")
	var txt := "Cornemuses et chars fleuris : le défilé de la Saint-Patrick passe devant Joe's, payé de ta poche."
	if r != "":
		main.pol.rel[r]["opinion"] = clampf(float(main.pol.rel[r]["opinion"]) + 15.0, -100.0, 100.0)
		txt += " %s apprécie le geste (opinion +15)." % E.RIVALS[r]["nom"]
	main.heat = maxf(0.0, float(main.heat) - 5.0)          # la police irlandaise défile aussi
	main.show_banner(txt + " Les policiers irlandais qui défilaient te saluent (pression −5).")
	emp.refresh()


func xmas_envelopes() -> void:
	var cost := 3000.0 * _em()
	if xmas_env_year == _year() or main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	main.book("corruption", -cost)
	xmas_env_year = _year()
	main.heat = maxf(0.0, float(main.heat) - 15.0)
	main.show_banner("La tournée des enveloppes de Noël : le capitaine du commissariat, l'échevin du quartier, le juge de paix… Joyeux Noël. Pression −15.")
	emp.refresh()


func xmas_turkeys() -> void:
	var cost := 1200.0 * _em()
	if xmas_turkey_year == _year() or float(main.money) < cost:
		return
	main.pay_dirty_first(cost)
	main.book("quartier", -cost)
	xmas_turkey_year = _year()
	turkeys += 1
	main.show_banner("Tes hommes distribuent des dindes aux familles du quartier, devant Joe's. Les mères de famille te bénissent.")
	emp.refresh()


func buy_trattoria(dirty: bool) -> void:
	var cost := TRATTORIA_PRICE * _em()
	if trat:
		return
	if dirty:
		if main.dirty_cash() < cost:
			return
		main.pay_dirty(cost)
		emp.evidence = minf(100.0, float(emp.evidence) + 1.0)
	else:
		if float(main.money) < cost:
			return
		main.money -= cost
	main.book("achats", -cost)
	trat = true
	main.show_banner("La trattoria Mamma Rosa est à toi : nappes à carreaux, table du fond réservée, et la meilleure sauce de Chicago.")
	refresh_visuals()
	emp.refresh()


func toggle_sweep() -> void:
	sweep = not sweep
	emp.refresh()


func sitdown(r: String) -> void:
	if not trat or _day() < sitdown_cd:
		return
	sitdown_cd = _day() + 20
	if r == "":
		for role in main.pol.lts:
			main.pol.lts[role]["ambition"] = maxf(0.0, float(main.pol.lts[role]["ambition"]) - 10.0)
			main.pol.lts[role]["loyaute"] = minf(100.0, float(main.pol.lts[role]["loyaute"]) + 5.0)
		if main.org != null:
			main.org.sotto_amb = maxf(0.0, float(main.org.sotto_amb) - 10.0)
		main.show_banner("Grand dîner des lieutenants à la table du fond : on mange, on boit, on s'explique. Ambition −10, loyauté +5.")
	else:
		main.pol.rel[r]["opinion"] = clampf(float(main.pol.rel[r]["opinion"]) + 10.0, -100.0, 100.0)
		if not main.pol.at_war(r):
			main.pol.rel[r]["etat"] = "treve"
			main.pol.rel[r]["until"] = _day() + 15
		main.show_banner("Sit-down avec %s chez Mamma Rosa, sans armes et sans micros. Opinion +10%s." % [E.RIVALS[r]["nom"], "" if main.pol.at_war(r) else ", trêve de 15 jours"])
	if bugged:
		emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
		main.show_banner("Le FBI avait un micro sous la table : toute la conversation est enregistrée. Dossier +5.")
	emp.refresh()


# ================================================================== LE DÉCOR

func refresh_visuals() -> void:
	var want := ""
	if san_gennaro():
		want = "sg"
	elif st_patrick():
		want = "pat"
	if want == shown and (trat_sign != null) == trat:
		return
	shown = want
	if layer != null and is_instance_valid(layer):
		layer.queue_free()
	layer = Node3D.new()
	main.level0.add_child(layer)
	trat_sign = null
	if want == "sg":
		_build_sg()
	elif want == "pat":
		_build_pat()
	if trat:
		_build_trattoria()


func _xs(xs: Array) -> Array:
	var out: Array = []
	for x in xs:
		if absf(float(x) - D.CROSS_X) > 4.5:
			out.append(float(x))
	return out


func _arch(x: float, cols: Array, flags := false) -> void:
	var pole := P.metal(Color(0.3, 0.3, 0.32), 0.5)
	for z in [1.75, 9.25]:
		P.cyl(layer, 0.06, 5.0, Vector3(x, 2.5, z), pole)
	for i in 17:
		var t := float(i) / 16.0
		var pos := Vector3(x, 4.7 + sin(t * PI) * 0.9, lerpf(1.75, 9.25, t))
		if flags:
			var f := P.box(layer, Vector3(0.02, 0.38, 0.32), pos - Vector3(0, 0.25, 0), P.mat(cols[i % cols.size()], 0.9))
			f.rotation.x = PI / 4.0
		else:
			P.sphere(layer, 0.08, pos, P.emissive(cols[i % cols.size()], 2.6))


func _build_sg() -> void:
	var cols := [Color(1.0, 0.85, 0.3), Color(1.0, 0.3, 0.25), Color(0.4, 1.0, 0.45), Color(1.0, 0.95, 0.85)]
	for x in _xs([-20.0, -12.0, -4.0, 6.0, 14.0, 22.0]):
		_arch(x, cols)
	var i := 0
	for x2 in _xs([-15.0, -11.0, -7.0, -3.0, 2.0, 6.5, 11.0, 15.0]):
		_stall(x2, STALLS[i % STALLS.size()], i)
		i += 1
	_banner(6.0, "FESTA DI SAN GENNARO")


# une banderole de toile tendue en travers de la rue, sous la guirlande d'une arche, aux couleurs de l'Italie
func _banner(x: float, txt: String) -> void:
	var cloth := P.mat(Color(0.95, 0.92, 0.84), 0.9)
	P.box(layer, Vector3(0.04, 0.72, 4.8), Vector3(x, 4.25, 5.5), cloth)
	for s in 3:
		var c: Color = [Color(0.1, 0.5, 0.2), Color(0.95, 0.94, 0.9), Color(0.75, 0.12, 0.12)][s]
		P.box(layer, Vector3(0.05, 0.08, 1.6), Vector3(x, 4.65, 3.9 + s * 1.6), P.mat(c, 0.9))
		P.box(layer, Vector3(0.05, 0.08, 1.6), Vector3(x, 3.85, 3.9 + s * 1.6), P.mat(c, 0.9))
	# les cordes qui la relient aux poteaux de l'arche
	var rope := P.mat(Color(0.3, 0.25, 0.2), 0.9)
	for z in [1.95, 9.05]:
		var r := P.box(layer, Vector3(0.02, 0.02, 1.2), Vector3(x, 4.5, z + (0.6 if z < 5.0 else -0.6)), rope)
		r.rotation.x = 0.35 if z < 5.0 else -0.35
	for side in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = txt
		l.font_size = 52
		l.pixel_size = 0.006
		l.outline_size = 0
		l.modulate = Color(0.55, 0.08, 0.06)
		l.position = Vector3(x + 0.025 * side, 4.25, 5.5)
		l.rotation.y = PI / 2.0 if side > 0.0 else -PI / 2.0
		layer.add_child(l)


func _stall(x: float, nm: String, i: int) -> void:
	var z := 10.9
	var wood := P.mat(Color(0.45, 0.3, 0.18), 0.8)
	P.box(layer, Vector3(1.8, 0.85, 0.8), Vector3(x, 0.6, z), wood)
	P.box(layer, Vector3(1.9, 0.06, 0.9), Vector3(x, 1.05, z), P.mat(Color(0.95, 0.92, 0.85), 0.8))
	for px in [-0.85, 0.85]:
		P.box(layer, Vector3(0.05, 1.4, 0.05), Vector3(x + px, 1.7, z - 0.35), wood)
	var c1 := Color(0.75, 0.12, 0.1) if i % 2 == 0 else Color(0.12, 0.45, 0.2)
	for s in 6:
		P.box(layer, Vector3(0.33, 0.04, 1.0), Vector3(x - 0.83 + s * 0.333, 2.42, z - 0.1), P.mat(c1 if s % 2 == 0 else Color(0.95, 0.93, 0.88), 0.8))
	var l := Label3D.new()
	l.text = nm
	l.font_size = 40
	l.pixel_size = 0.006
	l.modulate = Color(1.0, 0.9, 0.6)
	l.position = Vector3(x, 2.2, z - 0.62)
	l.rotation.y = PI
	layer.add_child(l)
	P.light(layer, Vector3(x, 2.0, z - 0.6), 3.0, Color(1.0, 0.75, 0.4), 0.8)


func _build_pat() -> void:
	var cols := [Color(0.1, 0.6, 0.2), Color(0.95, 0.95, 0.9), Color(0.95, 0.55, 0.15)]
	for x in _xs([-20.0, -10.0, 0.5, 11.0, 21.0]):
		_arch(x, cols, true)


func _build_trattoria() -> void:
	# l'enseigne au néon, au-dessus d'un auvent du trottoir d'en face
	var best = null
	for aw in main.street_awnings:
		var p: Vector3 = aw["pos"]
		if p.z > 5.0 and absf(p.x - D.CROSS_X) > 6.0 and absf(p.x) > 8.0:
			if best == null or absf(p.x - 14.0) < absf(Vector3(best["pos"]).x - 14.0):
				best = aw
	trat_sign = Node3D.new()
	layer.add_child(trat_sign)
	var pos := Vector3(14.0, 0, 12.0)
	if best != null:
		pos = best["pos"]
	trat_sign.position = pos + Vector3(0, 3.4, -0.1)
	var l := Label3D.new()
	l.text = NAME
	l.font_size = 64
	l.pixel_size = 0.006
	l.modulate = Color(2.4, 0.5, 0.4)
	l.outline_size = 8
	l.rotation.y = 0.0               # face à la caméra (de dos, le texte était à l'envers)
	trat_sign.add_child(l)
	var l2 := Label3D.new()
	l2.text = "cucina casalinga"
	l2.font_size = 36
	l2.pixel_size = 0.006
	l2.modulate = Color(0.5, 2.2, 0.6)
	l2.position = Vector3(0, -0.45, 0)
	l2.rotation.y = l.rotation.y
	trat_sign.add_child(l2)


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


func tab_fetes(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🎊 Les fêtes du quartier", 20, GOLD))
	c.add_child(main._wrap("Les décorations et l'affluence de Noël, de la Saint-Patrick, du 4 Juillet et d'Halloween existent déjà ; ici, ce qui se joue en coulisses.", 12, MUTED))
	var y := _year()
	_sec(c, "🎡 La fête de San Gennaro (12-22 septembre)", "Des arches lumineuses en travers de State Street, des stands de zeppole et de cannoli : les forains paient ta protection chaque jour de fête, et le bar gagne un peu de monde (+6 %%, +12 %% si tu finances la fête). Un clan sicilien réclamera peut-être sa part. Fêtes financées : %d (respectabilité +%d). Protection encaissée en tout : %s." % [sg_funded, int(minf(8.0, sg_funded * 2.0)), main._usd(sg_total)])
	if san_gennaro():
		c.add_child(main._lbl("🎉 La fête bat son plein : %s encaissés cette année%s." % [main._usd(sg_take), " (40 % partagés)" if sg_shared else ""], 13, GREEN))
	var b1 = main._btn_m(("✓ Fête financée cette année" if sg_year == y else "Financer la fête (orchestre, procession, feux) · %s" % main._usd(2500.0 * _em())), func(): fund_sg(), 13)
	b1.disabled = sg_year == y or float(main.money) < 2500.0 * _em()
	c.add_child(b1)
	_sec(c, "☘ Le défilé de la Saint-Patrick (14-18 mars)", "Banderoles vertes en travers de la rue. Payer le défilé ne fait pas venir plus de clients (la Saint-Patrick le fait déjà), mais les Irlandais s'en souviennent : opinion des Irlandais +15, et les policiers irlandais qui défilent desserrent un peu l'étau (pression −5).")
	var b2 = main._btn_m(("✓ Défilé payé cette année" if pat_year == y else "Payer le défilé · %s" % main._usd(1500.0 * _em())), func(): fund_parade(), 13)
	b2.disabled = pat_year == y or not st_patrick() or float(main.money) < 1500.0 * _em()
	if not st_patrick() and pat_year != y:
		b2.tooltip_text = "Seulement pendant la semaine de la Saint-Patrick."
	c.add_child(b2)
	_sec(c, "🎄 Noël (10-31 décembre)", "Les guirlandes et l'affluence de Noël existent déjà. Reste la tradition : la tournée des enveloppes aux policiers et aux élus (pression −15), et les dindes distribuées aux familles du quartier (respectabilité +1,5 par année, jusqu'à +6).")
	var r3 := _row(c)
	var b3 = main._btn(("✓ Enveloppes données" if xmas_env_year == y else "Tournée des enveloppes · %s sale" % main._usd(3000.0 * _em())), func(): xmas_envelopes(), 12)
	b3.disabled = xmas_env_year == y or not christmas() or main.dirty_cash() < 3000.0 * _em()
	r3.add_child(b3)
	var b4 = main._btn_m(("✓ Dindes distribuées" if xmas_turkey_year == y else "Dindes pour le quartier · %s" % main._usd(1200.0 * _em())), func(): xmas_turkeys(), 12)
	b4.disabled = xmas_turkey_year == y or not christmas() or float(main.money) < 1200.0 * _em()
	r3.add_child(b4)


func tab_trattoria(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🍝 %s" % NAME, 20, GOLD))
	c.add_child(main._wrap("Un restaurant familial sur le trottoir d'en face : nappes à carreaux, Chianti, et une table du fond réservée au patron. Les vraies décisions s'y prennent, loin des micros de Joe's : le dossier fédéral baisse doucement chaque jour (−0,25). C'est aussi une façade (+400 $ de blanchiment par jour) qui rapporte un peu d'argent propre. Respectabilité +4.\n\nMais le FBI finira par vouloir y poser un micro : un détecteur de micros passé chaque soir (50 $/jour) le trouve vite. Un micro en place fait monter le dossier au lieu de le faire baisser, et un sit-down enregistré coûte cher.", 12, MUTED))
	if not trat:
		var r := _row(c)
		var b1 = main._btn("Racheter le restaurant · %s propres" % main._usd(TRATTORIA_PRICE * _em()), func(): buy_trattoria(false), 13)
		b1.disabled = float(main.money) < TRATTORIA_PRICE * _em()
		r.add_child(b1)
		var b2 = main._btn("Racheter · %s sales" % main._usd(TRATTORIA_PRICE * _em()), func(): buy_trattoria(true), 13)
		b2.disabled = main.dirty_cash() < TRATTORIA_PRICE * _em()
		r.add_child(b2)
		return
	c.add_child(main._lbl("✓ La trattoria tourne. Micros trouvés : %d." % bug_found, 13, GREEN))
	c.add_child(main._btn(("✓ " if sweep else "") + "Détecteur de micros chaque soir · %s/jour" % main._usd(50.0 * _em()), func(): toggle_sweep(), 12))
	_sec(c, "🍷 Les sit-downs de la table du fond (tous les 20 jours)", "Un grand dîner avec tes lieutenants (ambition −10, loyauté +5), ou une rencontre avec une autre famille, sans armes : opinion +10 et une trêve de 15 jours si vous n'êtes pas en guerre.")
	var ok := _day() >= sitdown_cd
	var bl = main._btn("Dîner des lieutenants", func(): sitdown(""), 12)
	bl.disabled = not ok
	c.add_child(bl)
	var rr := _row(c)
	for r2 in emp.rivals:
		if emp.rivals[r2]["alive"] and emp.rival_known(r2) and main.pol.rel.has(r2):
			var rk: String = r2
			var b = main._btn(String(E.RIVALS[r2]["nom"]), func(): sitdown(rk), 12)
			b.disabled = not ok
			rr.add_child(b)
	if not ok:
		c.add_child(main._lbl("Prochain sit-down possible le jour %d." % sitdown_cd, 12, MUTED))


func save_data() -> Dictionary:
	return {"sg_year": sg_year, "sg_racket_year": sg_racket_year, "sg_take": sg_take, "sg_total": sg_total, "sg_funded": sg_funded, "sg_shared": sg_shared,
		"pat_year": pat_year, "xmas_env_year": xmas_env_year, "xmas_turkey_year": xmas_turkey_year, "turkeys": turkeys,
		"trat": trat, "sweep": sweep, "bugged": bugged, "bug_found": bug_found, "sitdown_cd": sitdown_cd}


func load_data(d: Dictionary) -> void:
	sg_year = int(d.get("sg_year", 0))
	sg_racket_year = int(d.get("sg_racket_year", 0))
	sg_take = float(d.get("sg_take", 0.0))
	sg_total = float(d.get("sg_total", 0.0))
	sg_funded = int(d.get("sg_funded", 0))
	sg_shared = bool(d.get("sg_shared", false))
	pat_year = int(d.get("pat_year", 0))
	xmas_env_year = int(d.get("xmas_env_year", 0))
	xmas_turkey_year = int(d.get("xmas_turkey_year", 0))
	turkeys = int(d.get("turkeys", 0))
	trat = bool(d.get("trat", false))
	sweep = bool(d.get("sweep", true))
	bugged = bool(d.get("bugged", false))
	bug_found = int(d.get("bug_found", 0))
	sitdown_cd = int(d.get("sitdown_cd", 0))
	shown = "?"
	refresh_visuals()
