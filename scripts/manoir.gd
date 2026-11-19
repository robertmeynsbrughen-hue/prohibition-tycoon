extends Node
## La villa Bellavista : un manoir au bout de State Street, après la blanchisserie, derrière une grille en fer forgé.
## Le Parrain l'achète sur son propre compte et y vit : gardes à la grille, chien, fontaine, et une grande cour pavée
## où l'on voit six de ses voitures, choisies par le joueur. Chaque matin, il part de chez lui pour Joe's.

const E := preload("res://scripts/empire_data.gd")
const P := preload("res://scripts/props.gd")
const PERSON := preload("res://scripts/person.gd")
const NAT := preload("res://scripts/nature.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const GREEN := Color(0.55, 0.9, 0.5)
const RED := Color(1.0, 0.45, 0.35)

const NAME := "Villa Bellavista"
const PRICE := 40000.0
const GUARDS := 4
# le domaine est derrière la ruelle O'Leary ; une allée d'honneur descend jusqu'au portail de State Street
const CENTER := Vector3(-85.0, 0, -47.0)      # le château (façade tournée vers le sud)
const IN_Z := 14.0                             # la grille de la cour d'honneur (local) → monde z −33
const OUT_Z := 45.5                            # le portail sur State Street (local) → monde z −1,5
const GATE := Vector3(-85.0, 0, -1.5)          # le portail sur State Street (monde)
const COURT_GATE := Vector3(-85.0, 0, -33.0)   # la grille de la cour d'honneur (monde)
const SLOTS := 10
# le garage du Parrain (local x 18 → 36, z −17 → 12) : deux rangées de cinq, l'allée au milieu
const GARAGE_X := 27.0
const SPOTS := [Vector3(22.4, 0, -13.0), Vector3(22.4, 0, -8.0), Vector3(22.4, 0, -3.0), Vector3(22.4, 0, 2.0), Vector3(22.4, 0, 7.0),
	Vector3(31.6, 0, -13.0), Vector3(31.6, 0, -8.0), Vector3(31.6, 0, -3.0), Vector3(31.6, 0, 2.0), Vector3(31.6, 0, 7.0)]

var main
var emp
var owned := false
var shown: Array = []               # voitures exposées au garage de la villa : "g:<id>" (garage) ou "c:<id>" (collection)
var node: Node3D
# le coffre-fort de la villa : du liquide que ni le FBI ni le fisc ne voient (hors des comptes de Joe's)
var safe := 0.0
var safe_flow := 0.0                # argent sorti de Joe's ces derniers jours (s'efface d'un tiers chaque jour)
var safe_warned := false
var safe_dest := "sale"             # où va l'argent qui sort du coffre : "sale" (liquide de Joe's) ou "parrain" (compte du Parrain)
var fisc_cd := 0                    # pas deux descentes du fisc à moins de 20 jours d'écart
var safe_event_cd := 0              # cambriolage ou perquisition : au plus un tous les 40 jours


func setup(m, e) -> void:
	main = m
	emp = e
	call_deferred("refresh_visuals")


func _era() -> float:
	return float(main.era_price_mult())


func price() -> float:
	return PRICE * _era()


func upkeep() -> float:
	return 12.0 * GUARDS * float(main.wage_mult())


func respect_bonus() -> float:
	return 8.0 if owned else 0.0


func prestige() -> int:
	return 30 if owned else 0


## les voitures disponibles : celles du garage de la famille et celles de la collection du Parrain
func choices() -> Array:
	var out: Array = []
	for id in emp.owned_cars:
		if E.VEHICLES.has(id):
			out.append(["g:" + String(id), String(E.VEHICLES[id]["nom"])])
	for c in emp.collection:
		if main.coll_car_spec(String(c)).size() > 0:
			out.append(["c:" + String(c), main.coll_name(String(c)).split(" (")[0]])
	return out


func buy() -> void:
	if owned or float(emp.parrain) < price():
		return
	emp.parrain = float(emp.parrain) - price()
	owned = true
	if shown.is_empty():
		for ch in choices():
			if shown.size() < SLOTS:
				shown.append(ch[0])
	main.headline("LE PATRON DE JOE'S S'INSTALLE À LA VILLA BELLAVISTA", "Une grille en fer forgé, des gardes en pardessus et une cour pleine de voitures de luxe : le bout de State Street a un nouveau voisin, et les voisins ne posent pas de questions.")
	refresh_visuals()
	emp.refresh()


func toggle_car(key: String) -> void:
	if shown.has(key):
		shown.erase(key)
	elif shown.size() < SLOTS:
		shown.append(key)
	else:
		main.show_banner("La cour ne tient que %d voitures : retires-en une d'abord." % SLOTS)
		return
	refresh_visuals()
	emp.refresh()


func on_day() -> String:
	if party_day >= 0 and int(main.day) > party_day:
		party_day = -1
		_party_end()
	if not owned:
		return ""
	# le fisc oublie peu à peu ; tant que les mouvements restent très élevés, une descente reste possible (rarement)
	var lvl := fisc_level()
	if lvl >= 0.8 and int(main.day) >= fisc_cd and randf() < (lvl - 0.75) * 0.5:
		_fisc_strikes()
	safe_flow *= 0.66
	if fisc_level() < 0.5:
		safe_warned = false
	_safe_threats()
	main.pay_dirty_first(upkeep())
	main.book("hommes", -upkeep())
	return ""


# ================================================================== LE COFFRE-FORT

## au-delà de ce montant sorti de Joe's en peu de jours, le fisc envoie ses inspecteurs ;
## plus la famille gagne, plus de grosses sorties paraissent normales (2,5 jours de recettes de la famille)
func fisc_limit() -> float:
	return maxf(6000.0 * _era(), 2.5 * float(emp.last_income))


func fisc_level() -> float:
	return safe_flow / fisc_limit()


## mettre à l'abri : src = "sale" (le liquide de Joe's) ou "propre" (les comptes déclarés)
func deposit(src: String, amount: float) -> void:
	if not owned:
		return
	var avail: float = main.dirty_cash() if src == "sale" else maxf(0.0, float(main.money))
	var a := minf(amount, avail)
	if a <= 0.0:
		return
	if src == "sale":
		main.pay_dirty(a)
	else:
		main.money -= a
	safe += a
	main.play_sfx("cash", -6.0)
	if src == "propre":
		# retirer de gros montants des comptes déclarés, la banque le voit : c'est le seul mouvement qui se remarque
		_suspicion(a * _gain_mult(), "Gros retraits sur les comptes de Joe's", "%s retirés des comptes et rangés dans le coffre." % main._usd(a))
	else:
		main.show_banner("%s en liquide rangés dans le coffre de la villa. Personne n'en sait rien." % main._usd(a))
	emp.refresh()


## les soupçons montent ; au-delà de 100 %, descente (mais jamais deux à moins de 20 jours d'écart)
func _suspicion(g: float, why: String, ok_msg: String) -> void:
	safe_flow += g
	var lvl := fisc_level()
	if lvl >= 1.0 and int(main.day) >= fisc_cd:
		_fisc_strikes()
	elif lvl >= 0.6 and not safe_warned:
		safe_warned = true
		main.show_banner("%s : le fisc commence à s'y intéresser (soupçons %d %%)." % [why, int(lvl * 100)])
	else:
		main.show_banner(ok_msg)


func _gain_mult() -> float:
	var m := 1.0
	if main.pol != null and main.pol.has_contact("fisc"):
		m *= 0.6                                    # un ami au Trésor regarde ailleurs
	if main.sk("comptable") > 0:
		m *= 0.8                                    # un ancien comptable étale les mouvements
	return m


## reprendre du liquide : il revient dans l'argent sale de Joe's ; du liquide sorti de nulle part se remarque aussi,
## mais moitié moins qu'une sortie de Joe's
func withdraw(amount: float) -> void:
	var a := minf(amount, safe)
	if a <= 0.0:
		return
	safe -= a
	main.play_sfx("cash", -6.0)
	if safe_dest == "parrain":
		emp.parrain = float(emp.parrain) + a
		main.show_banner("%s sortis du coffre et versés sur le compte du Parrain. Personne n'en sait rien." % main._usd(a))
	else:
		if main.empire != null:
			main.empire.dirty = float(main.empire.dirty) + a
		main.show_banner("%s sortis du coffre en liquide (argent sale). Personne n'en sait rien." % main._usd(a))
	emp.refresh()


## un coffre très plein n'est pas inviolable : un cambriolage, ou une perquisition fédérale quand le dossier est lourd.
## Rare : au plus un tous les 40 jours, et seulement au-delà de 25 000 $ (ère comprise).
func _safe_threats() -> void:
	if int(main.day) < safe_event_cd or safe < 25000.0 * _era():
		return
	var ev := float(emp.evidence)
	if bool(emp.fed_active) and ev >= 70.0 and randf() < (0.02 if ev < 85.0 else 0.04):
		safe_event_cd = int(main.day) + 40
		_fbi_search()
	elif randf() < 0.012:
		safe_event_cd = int(main.day) + 40
		_burglary()


func _burglary() -> void:
	main.auto_pause("cambriolage à la villa")
	if randf() < 0.55:                              # les gardes et le chien veillent
		main.headline("COUPS DE FEU À LA VILLA BELLAVISTA", "Des cambrioleurs ont tenté de forcer le bureau de la villa au bout de State Street. Les gardes les ont mis en fuite ; la police n'a trouvé « rien d'anormal ».")
		main.show_banner("Cambriolage raté à la villa : les gardes ont mis les voleurs en fuite, le coffre est intact.")
		return
	var lost := snappedf(safe * randf_range(0.2, 0.35), 10.0)
	safe -= lost
	main.headline("LA VILLA BELLAVISTA CAMBRIOLÉE", "Des perceurs de coffre ont profité de la nuit pour visiter le bureau de la villa. Le propriétaire n'a pas porté plainte et dit ne rien avoir perdu.")
	main.show_banner("CAMBRIOLAGE ! Des perceurs ont ouvert le coffre de la villa : %s envolés (impossible de porter plainte)." % main._usd(lost))
	emp.refresh()


func _fbi_search() -> void:
	main.auto_pause("perquisition à la villa")
	if main.pol != null and (main.pol.has_contact("juge") or main.pol.has_contact("fbi")):
		var keep := snappedf(safe * 0.15, 10.0)                # un ami prévient la veille : on déménage presque tout
		safe -= keep
		emp.evidence = minf(100.0, float(emp.evidence) + 2.0)
		main.show_banner("Perquisition du FBI à la villa, mais un ami t'a prévenu la veille : ils ne trouvent que %s dans le coffre (saisis), preuves +2." % main._usd(keep))
		emp.refresh()
		return
	var seized := snappedf(safe * 0.5, 10.0)
	safe -= seized
	emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
	main.headline("LE FBI PERQUISITIONNE LA VILLA BELLAVISTA", "Mandat en main, des agents fédéraux ont fouillé le château du bout de State Street et sont repartis avec des sacs de billets trouvés dans un coffre mural.")
	main.show_banner("PERQUISITION DU FBI ! La moitié du coffre est saisie (%s), preuves +5." % main._usd(seized))
	emp.refresh()


func _fisc_strikes() -> void:
	fisc_cd = int(main.day) + 20
	safe_flow = fisc_limit() * 0.3
	safe_warned = false
	main.fisc_raid()


func _safe_section(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🔐 Le coffre-fort — %s à l'abri" % main._usd(safe), 17, GOLD))
	c.add_child(main._wrap("Un coffre Mosler muré derrière les boiseries du bureau. L'argent qui y dort sort des comptes de Joe's : le FBI ne le compte plus dans ton dossier (ni dans ta fortune visible), le fisc ne peut pas le saisir et une condamnation ne le touche pas. Le liquide qu'on y range ou qu'on en ressort ne laisse aucune trace : ni le fisc ni la banque n'en savent rien, et ce qui ressort revient dans l'argent sale. Seuls les gros retraits sur les comptes déclarés se voient (plus de %s en quelques jours) : la banque prévient le fisc, qui finit par descendre au bar (au plus une fois tous les 20 jours). Un coffre très plein attire enfin les perceurs, et le FBI quand le dossier est lourd." % main._usd(fisc_limit()), 12, MUTED))
	var lvl := fisc_level()
	var col := GREEN if lvl < 0.4 else (GOLD if lvl < 0.7 else RED)
	c.add_child(main._lbl("Soupçons du fisc (retraits bancaires) : %d %%%s" % [int(lvl * 100), "  — une descente peut tomber à tout moment" if lvl >= 0.7 else ""], 14, col))
	var bar := ProgressBar.new()
	bar.max_value = 100.0
	bar.value = minf(100.0, lvl * 100.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	c.add_child(bar)
	var steps := [1000.0, 5000.0, 20000.0]
	for row in [["sale", "Ranger du liquide (%s d'argent sale en caisse, sans trace) :" % main._usd(main.dirty_cash()), main.dirty_cash()],
			["propre", "Retirer de l'argent propre des comptes pour le ranger (%s sur les comptes, la banque le voit) :" % main._usd(maxf(0.0, float(main.money))), maxf(0.0, float(main.money))]]:
		c.add_child(main._lbl(String(row[1]), 13, CREAM))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		c.add_child(h)
		var src: String = row[0]
		var avail: float = row[2]
		for st in steps:
			var amt := snappedf(float(st) * _era(), 100.0)
			var b = main.pay_tag(main._btn(main._usd(amt), func(): deposit(src, amt), 12), "sale" if src == "sale" else "propre")
			b.disabled = avail < amt
			h.add_child(b)
		var ball = main._btn("Tout", func(): deposit(src, avail), 12)
		ball.disabled = avail <= 0.0
		h.add_child(ball)
	c.add_child(main._lbl("Sortir de l'argent du coffre, vers :", 13, CREAM))
	var hd := HBoxContainer.new()
	hd.add_theme_constant_override("separation", 6)
	c.add_child(hd)
	for opt in [["sale", "l'argent sale de Joe's (%s)" % main._usd(main.dirty_cash())], ["parrain", "le compte du Parrain (%s)" % main._usd(float(emp.parrain))]]:
		var od: String = opt[0]
		var bd = main._btn(("● " if safe_dest == od else "○ ") + String(opt[1]), func(): safe_dest = od; emp.refresh(), 12)
		bd.toggle_mode = true
		bd.button_pressed = safe_dest == od
		hd.add_child(bd)
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 6)
	c.add_child(h2)
	for st in steps:
		var amt2 := snappedf(float(st) * _era(), 100.0)
		var b2 = main._btn(main._usd(amt2), func(): withdraw(amt2), 12)
		b2.disabled = safe < amt2
		h2.add_child(b2)
	var wall = main._btn("Tout", func(): withdraw(safe), 12)
	wall.disabled = safe <= 0.0
	h2.add_child(wall)


## le point de départ du Parrain le matin (vide s'il n'habite pas ici)
func morning_start() -> Vector3:
	return CENTER + Vector3(GARAGE_X, 0, 6.0) if owned else Vector3.ZERO


## le trajet du matin : il sort du garage, traverse la cour et descend l'allée d'honneur jusqu'à State Street
func morning_wps() -> Array:
	return [CENTER + Vector3(GARAGE_X, 0, 12.0), CENTER + Vector3(0, 0, 12.0), Vector3(GATE.x, 0, 7.0)]


# ================================================================== LE DÉCOR

const CREAM_STONE := Color(0.88, 0.84, 0.76)


func _win(p: Node3D, pos: Vector3, w: float, h: float, ry: float, lit: bool, stone_d: Material) -> void:
	# grande fenêtre cintrée : vitre éclairée, demi-lune, encadrement et clé de voûte, balconnet
	var f := Node3D.new()
	f.position = pos
	f.rotation.y = ry
	p.add_child(f)
	var glass: Material = win_a if lit else win_b
	P.box(f, Vector3(w, h, 0.06), Vector3(0, 0, 0.0), glass)
	var arch := P.cyl(f, w / 2.0, 0.06, Vector3(0, h / 2.0, 0), glass)
	arch.rotation.x = PI / 2.0
	P.box(f, Vector3(w + 0.24, 0.12, 0.16), Vector3(0, -h / 2.0 - 0.06, 0.06), stone_d)
	for s in [-1.0, 1.0]:
		P.box(f, Vector3(0.12, h, 0.12), Vector3(s * (w / 2.0 + 0.06), 0, 0.05), stone_d)
	P.box(f, Vector3(0.18, 0.26, 0.14), Vector3(0, h / 2.0 + w / 2.0 + 0.05, 0.05), stone_d)
	P.box(f, Vector3(0.05, h * 0.9, 0.07), Vector3(0, 0, 0.03), P.mat(Color(0.9, 0.88, 0.82), 0.6))


func _balustrade(p: Node3D, a: Vector3, b: Vector3, m: Material) -> void:
	var d := b - a
	var L := d.length()
	var r := P.box(p, Vector3(L, 0.1, 0.3), (a + b) / 2.0 + Vector3(0, 0.75, 0), m)
	r.rotation.y = -atan2(d.z, d.x)
	var base := P.box(p, Vector3(L, 0.12, 0.34), (a + b) / 2.0 + Vector3(0, 0.06, 0), m)
	base.rotation.y = -atan2(d.z, d.x)
	var n := int(L / 0.35)
	for i in n + 1:
		var q := a + d * (float(i) / maxf(1.0, n))
		P.cyl(p, 0.07, 0.6, q + Vector3(0, 0.42, 0), m, 0.05)


func _quoins(p: Node3D, pos: Vector3, h: float, m: Material) -> void:
	var k := int(h / 0.6)
	for i in k:
		var wq := 0.5 if i % 2 == 0 else 0.34
		P.box(p, Vector3(wq, 0.28, wq), pos + Vector3(0, 0.3 + i * 0.6, 0), m)


func refresh_visuals() -> void:
	if main.level0 == null:
		return
	if node != null and is_instance_valid(node):
		node.queue_free()
	node = Node3D.new()
	node.position = CENTER
	main.level0.add_child(node)
	var stone := P.mat(CREAM_STONE, 0.8)
	var stone_d := P.mat(Color(0.74, 0.69, 0.6), 0.8)
	var marble := P.mat(Color(0.94, 0.93, 0.9), 0.25)
	var iron := P.mat(Color(0.06, 0.06, 0.07), 0.5)
	var gold := P.metal(Color(0.88, 0.7, 0.3), 0.2)
	var copper := P.mat(Color(0.32, 0.52, 0.46), 0.6)
	var hedge := P.mat(Color(0.12, 0.3, 0.13), 0.95)
	var brick := P.tmat(Color(0.5, 0.28, 0.2), "brique", 1.0)
	# ---- le domaine, derrière la ruelle : pelouse, mur d'enceinte (grille sur muret), grand mur au nord
	# (coordonnées locales : x de −33 à 36, z de −33 au mur sud en 14 ; l'allée d'honneur descend jusqu'à State Street en z 45,5)
	var lawn := NAT.grass(Color(0.2, 0.38, 0.17))
	P.box(node, Vector3(69.0, 0.08, 47.0), Vector3(1.5, 0.04, -9.5), lawn)
	P.box(node, Vector3(24.0, 0.08, 31.5), Vector3(4.0, 0.04, 29.75), lawn)
	_fence(node, Vector3(-33.0, 0, IN_Z), Vector3(-2.5, 0, IN_Z), stone, iron, gold)
	_fence(node, Vector3(2.5, 0, IN_Z), Vector3(36.0, 0, IN_Z), stone, iron, gold)
	_fence(node, Vector3(36.0, 0, -33.0), Vector3(36.0, 0, IN_Z), stone, iron, gold)
	_fence(node, Vector3(-33.0, 0, -33.0), Vector3(-33.0, 0, IN_Z), stone, iron, gold)
	P.box(node, Vector3(69.4, 3.0, 0.45), Vector3(1.5, 1.5, -33.2), stone)
	# l'avant-cour de l'allée, sur State Street : grille de part et d'autre du portail, côtés fermés
	_fence(node, Vector3(-8.0, 0, OUT_Z), Vector3(-2.5, 0, OUT_Z), stone, iron, gold)
	_fence(node, Vector3(2.5, 0, OUT_Z), Vector3(16.0, 0, OUT_Z), stone, iron, gold)
	_fence(node, Vector3(-8.0, 0, IN_Z), Vector3(-8.0, 0, OUT_Z), stone, iron, gold)
	_fence(node, Vector3(16.0, 0, IN_Z), Vector3(16.0, 0, OUT_Z), stone, iron, gold)
	for pp in [Vector3(-33.0, 0, IN_Z), Vector3(36.0, 0, IN_Z), Vector3(-33.0, 0, -10.0), Vector3(36.0, 0, -10.0), Vector3(-8.0, 0, OUT_Z), Vector3(16.0, 0, OUT_Z), Vector3(-8.0, 0, 30.0), Vector3(16.0, 0, 30.0)]:
		P.box(node, Vector3(0.8, 2.8, 0.8), pp + Vector3(0, 1.4, 0), stone)
		P.cyl(node, 0.3, 0.45, pp + Vector3(0, 3.0, 0), stone_d, 0.18)
	_west_garden(stone, stone_d, marble, hedge, gold, iron)
	_french_garden(stone, stone_d, marble, hedge, gold)
	_tennis(iron)
	_garage(stone, stone_d, iron, copper, brick)
	# ---- l'allée d'honneur : gravier, ifs taillés et candélabres, du portail de State Street à la cour
	P.box(node, Vector3(6.0, 0.07, OUT_Z - IN_Z), Vector3(0, 0.05, (OUT_Z + IN_Z) / 2.0), NAT.gravel(Color(0.72, 0.67, 0.58)))
	for az in range(int(IN_Z) + 3, int(OUT_Z) - 1, 4):
		for sx in [-4.4, 4.4]:
			P.cyl(node, 0.32, 0.5, Vector3(sx, 0.25, az), stone_d)
			for f in 3:
				NAT.cone(node, 0.75 - f * 0.18, 1.3, Vector3(sx, 1.0 + f * 0.95, az), Color(0.1, 0.27, 0.14).lightened(f * 0.04))
	for lz0 in [IN_Z + 9.0, IN_Z + 21.0]:
		for lx0 in [-3.6, 3.6]:
			P.cyl(node, 0.07, 3.0, Vector3(lx0, 1.5, lz0), iron)
			P.sphere(node, 0.2, Vector3(lx0, 3.1, lz0), P.emissive(Color(1.0, 0.88, 0.6), 2.4))
			P.light(node, Vector3(lx0, 3.0, lz0), 7.0, Color(1.0, 0.85, 0.6), 1.0)
	# ---- le portail monumental sur State Street, et la grille de la cour d'honneur
	var fence_z := OUT_Z
	for gx in [-2.8, 2.8]:
		P.box(node, Vector3(1.1, 3.8, 1.1), Vector3(gx, 1.9, fence_z), stone)
		_quoins(node, Vector3(gx, 0, fence_z), 3.6, stone_d)
		P.box(node, Vector3(1.3, 0.25, 1.3), Vector3(gx, 3.9, fence_z), stone_d)
		P.cyl(node, 0.35, 0.6, Vector3(gx, 4.3, fence_z), stone_d, 0.22)
		P.sphere(node, 0.2, Vector3(gx, 4.75, fence_z), gold)
		P.box(node, Vector3(0.3, 0.5, 0.3), Vector3(gx, 3.2, fence_z + 0.7), iron)
		P.box(node, Vector3(0.22, 0.38, 0.22), Vector3(gx, 3.2, fence_z + 0.7), P.emissive(Color(1.0, 0.85, 0.55), 2.2))
		P.light(node, Vector3(gx, 3.2, fence_z + 1.2), 6.0, Color(1.0, 0.85, 0.55), 1.3)
	P.box(node, Vector3(5.6, 0.5, 0.2), Vector3(0, 4.15, fence_z), iron)
	var plate := P.label(node, NAME.to_upper(), Vector3(0, 4.15, fence_z + 0.12), 46, Color(1.0, 0.82, 0.4))
	plate.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	plate.pixel_size = 0.0055
	for s2 in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(s2 * 2.2, 0, fence_z)
		leaf.rotation.y = s2 * 1.25
		node.add_child(leaf)
		for k3 in 9:
			var bar_h: float = 2.6 + 0.35 * sin(float(k3) / 8.0 * PI)
			P.box(leaf, Vector3(0.04, bar_h, 0.04), Vector3(-s2 * (0.1 + k3 * 0.24), bar_h / 2.0, 0), iron)
			P.cyl(leaf, 0.04, 0.12, Vector3(-s2 * (0.1 + k3 * 0.24), bar_h + 0.06, 0), gold, 0.0)
		P.box(leaf, Vector3(2.1, 0.06, 0.06), Vector3(-s2 * 1.05, 0.25, 0), iron)
		P.box(leaf, Vector3(2.1, 0.06, 0.06), Vector3(-s2 * 1.05, 1.4, 0), iron)
		P.sphere(leaf, 0.2, Vector3(-s2 * 1.05, 1.9, 0), gold)
	for gx2 in [-2.8, 2.8]:
		P.box(node, Vector3(0.9, 3.2, 0.9), Vector3(gx2, 1.6, IN_Z), stone)
		P.sphere(node, 0.3, Vector3(gx2, 3.5, IN_Z), stone_d)
	if not owned:
		var fs := P.label(node, "À VENDRE · %s\n(compte du Parrain)" % main._usd(price()), Vector3(0, 1.5, fence_z + 0.5), 34, Color(0.95, 0.9, 0.75))
		fs.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		fs.pixel_size = 0.0045
	# ---- la cour d'honneur : pavés, fontaine à statue (eau animée), réverbères, buis taillés
	P.box(node, Vector3(14.0, 0.06, 14.0), Vector3(0, 0.1, 6.0), P.tmat(Color(0.62, 0.57, 0.5), "pave", 1.6))
	for side3 in [-1.0, 1.0]:
		P.box(node, Vector3(6.5, 0.06, 9.0), Vector3(side3 * 11.0, 0.1, 6.5), P.tmat(Color(0.55, 0.52, 0.48), "pave", 1.6))
	# l'aire pavée qui mène au garage
	P.box(node, Vector3(23.0, 0.06, 3.6), Vector3(16.5, 0.1, 12.0), P.tmat(Color(0.55, 0.52, 0.48), "pave", 1.6))
	P.cyl(node, 3.6, 0.07, Vector3(0, 0.12, 4.5), P.mat(Color(0.2, 0.35, 0.16), 0.95))
	P.cyl(node, 2.4, 0.55, Vector3(0, 0.38, 4.5), marble)
	P.cyl(node, 2.2, 0.06, Vector3(0, 0.66, 4.5), NAT.water(Color(0.12, 0.42, 0.55), Color(0.4, 0.72, 0.82), "fontaine_villa"))
	P.cyl(node, 0.35, 1.4, Vector3(0, 1.3, 4.5), marble)
	P.cyl(node, 1.0, 0.18, Vector3(0, 2.05, 4.5), marble, 0.7)
	P.cyl(node, 0.22, 0.9, Vector3(0, 2.55, 4.5), marble)
	P.sphere(node, 0.28, Vector3(0, 3.15, 4.5), gold)
	var jet := P.mat(Color(0.78, 0.9, 0.97, 0.5), 0.1)
	jet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for ja in 4:
		var jd := Vector3(cos(ja * PI / 2.0), 0, sin(ja * PI / 2.0))
		var arc := P.cyl(node, 0.04, 1.3, Vector3(0, 2.4, 4.5) + jd * 0.6, jet, 0.02)
		arc.rotation = Vector3(jd.z * 0.7, 0, -jd.x * 0.7)
	P.light(node, Vector3(0, 0.9, 4.5), 4.0, Color(0.6, 0.85, 1.0), 0.6)
	for lx in [-6.2, 6.2]:
		for lz in [0.0, 11.5]:
			P.cyl(node, 0.07, 3.0, Vector3(lx, 1.5, lz), iron)
			P.sphere(node, 0.2, Vector3(lx, 3.1, lz), P.emissive(Color(1.0, 0.88, 0.6), 2.4))
			P.light(node, Vector3(lx, 3.0, lz), 7.0, Color(1.0, 0.85, 0.6), 1.0)
	for tx in [-6.6, -4.4, 4.4, 6.6]:
		P.cyl(node, 0.3, 0.4, Vector3(tx, 0.3, 12.6), stone_d)
		NAT.cone(node, 0.45, 1.5, Vector3(tx, 1.2, 12.6), Color(0.12, 0.3, 0.13))
	# ---- le château : corps central à trois étages et toit à la Mansart en cuivre vert-de-gris,
	# deux ailes en avancée, portique à six colonnes, fronton, balcon, perron monumental
	var house := Node3D.new()
	node.add_child(house)
	# corps central
	P.box(house, Vector3(14.0, 10.2, 7.0), Vector3(0, 5.1, -6.5), stone)
	P.box(house, Vector3(14.4, 0.5, 7.4), Vector3(0, 10.45, -6.5), stone_d)
	P.box(house, Vector3(13.4, 2.4, 6.4), Vector3(0, 11.9, -6.5), copper)
	P.box(house, Vector3(12.2, 0.25, 5.2), Vector3(0, 13.2, -6.5), copper)
	for dx in [-4.8, -2.4, 0.0, 2.4, 4.8]:
		P.box(house, Vector3(1.1, 1.3, 0.8), Vector3(dx, 12.0, -3.1), stone)
		P.box(house, Vector3(0.7, 0.8, 0.05), Vector3(dx, 11.95, -2.68), win_a)
		var dr := P.box(house, Vector3(1.3, 0.12, 1.0), Vector3(dx, 12.75, -3.1), copper)
		dr.rotation.x = 0.0
	for chx in [-5.8, 5.8]:
		P.box(house, Vector3(0.9, 2.2, 0.9), Vector3(chx, 13.6, -6.5), brick)
		P.box(house, Vector3(1.1, 0.2, 1.1), Vector3(chx, 14.75, -6.5), stone_d)
	_balustrade(house, Vector3(-7.0, 10.7, -3.0), Vector3(7.0, 10.7, -3.0), stone_d)
	for qx in [-7.0, 7.0]:
		_quoins(house, Vector3(qx, 0, -3.0), 10.0, stone_d)
	# les cordons de pierre entre les étages
	for fy in [3.4, 6.8]:
		P.box(house, Vector3(14.3, 0.18, 0.2), Vector3(0, fy, -2.95), stone_d)
	for fl in 3:
		for wx in 6:
			var x := -6.0 + wx * 2.4
			if absf(x) < 3.0 and fl < 2:
				continue
			_win(house, Vector3(x, 1.5 + fl * 3.4, -2.97), 1.1, 1.9, 0.0, (wx + fl) % 4 != 0, stone_d)
	# portique : six colonnes, entablement, fronton triangulaire, balcon au-dessus, porte d'entrée
	for cx in [-2.75, -1.65, -0.55, 0.55, 1.65, 2.75]:
		P.cyl(house, 0.28, 0.3, Vector3(cx, 1.05, -1.4), stone_d)
		P.cyl(house, 0.24, 5.6, Vector3(cx, 4.0, -1.4), marble)
		P.box(house, Vector3(0.62, 0.22, 0.62), Vector3(cx, 6.9, -1.4), stone_d)
	P.box(house, Vector3(6.6, 0.6, 2.6), Vector3(0, 7.3, -1.9), stone_d)
	for s4 in [-1.0, 1.0]:
		var ped := P.box(house, Vector3(3.7, 0.3, 2.7), Vector3(s4 * 1.6, 8.15, -1.9), stone)
		ped.rotation.z = -s4 * 0.38
	P.box(house, Vector3(6.4, 0.25, 0.2), Vector3(0, 7.65, -0.62), stone_d)
	P.sphere(house, 0.35, Vector3(0, 8.65, -0.7), gold)
	P.box(house, Vector3(1.8, 3.0, 0.1), Vector3(0, 1.6 + 0.9, -2.95), P.mat(Color(0.25, 0.12, 0.06), 0.35))
	var fan := P.cyl(house, 0.9, 0.1, Vector3(0, 4.1, -2.95), win_a)
	fan.rotation.x = PI / 2.0
	P.box(house, Vector3(0.12, 0.12, 0.12), Vector3(0.5, 2.4, -2.88), gold)
	# perron monumental en marbre
	for st in 5:
		P.box(house, Vector3(7.6 - st * 0.4, 0.2, 3.2 - st * 0.35), Vector3(0, 0.1 + st * 0.2, -1.3 - st * 0.17), marble)
	for s5 in [-1.0, 1.0]:
		P.box(house, Vector3(0.5, 1.4, 3.2), Vector3(s5 * 3.95, 0.7, -1.3), stone_d)
		P.cyl(house, 0.35, 0.5, Vector3(s5 * 3.95, 1.65, -0.2), stone_d, 0.25)
		P.sphere(house, 0.25, Vector3(s5 * 3.95, 2.05, -0.2), P.mat(Color(0.2, 0.42, 0.18), 0.9))
	# les deux ailes, à deux étages, avec terrasse à balustres
	for s6 in [-1.0, 1.0]:
		var wx0: float = s6 * 10.0
		P.box(house, Vector3(6.0, 6.8, 10.0), Vector3(wx0, 3.4, -5.0), stone)
		P.box(house, Vector3(6.3, 0.4, 10.3), Vector3(wx0, 7.0, -5.0), stone_d)
		_balustrade(house, Vector3(wx0 - 3.0, 7.2, 0.0), Vector3(wx0 + 3.0, 7.2, 0.0), stone_d)
		_balustrade(house, Vector3(wx0 + s6 * 3.0, 7.2, 0.0), Vector3(wx0 + s6 * 3.0, 7.2, -10.0), stone_d)
		for qx2 in [wx0 - 3.0, wx0 + 3.0]:
			_quoins(house, Vector3(qx2, 0, 0.0), 6.6, stone_d)
		P.box(house, Vector3(6.2, 0.18, 0.2), Vector3(wx0, 3.4, 0.05), stone_d)
		for fl2 in 2:
			for k4 in 2:
				_win(house, Vector3(wx0 - 1.4 + k4 * 2.8, 1.5 + fl2 * 3.4, 0.03), 1.1, 1.9, 0.0, (k4 + fl2) % 3 != 0, stone_d)
			# fenêtres sur la cour d'honneur
			for k5 in 2:
				_win(house, Vector3(wx0 - s6 * 3.03, 1.5 + fl2 * 3.4, -2.0 - k5 * 2.6), 1.0, 1.9, -s6 * PI / 2.0, k5 % 2 == fl2 % 2, stone_d)
	P.light(house, Vector3(0, 3.0, 0.5), 9.0, Color(1.0, 0.85, 0.6), 1.6)
	# ---- le personnel et la garde
	if owned:
		P.box(node, Vector3(1.3, 2.4, 1.3), Vector3(4.6, 1.2, OUT_Z - 1.4), stone)
		P.box(node, Vector3(1.5, 0.2, 1.5), Vector3(4.6, 2.5, OUT_Z - 1.4), copper)
		P.box(node, Vector3(0.7, 0.8, 0.05), Vector3(4.6, 1.5, OUT_Z - 0.73), win_a)
		for gp in [[Vector3(-3.6, 0, OUT_Z + 0.8), 0.0, "thompson"], [Vector3(3.6, 0, OUT_Z + 0.8), 0.0, "pompe"], [Vector3(-3.6, 0, IN_Z + 1.0), 0.0, "revolver"], [Vector3(6.8, 0, 3.0), -1.6, "revolver"], [Vector3(-1.2, 1.0, -0.9), 0.0, "thompson"]]:
			var gd = PERSON.new()
			node.add_child(gd)
			gd.setup(main, "gangster", Color(0.13, 0.13, 0.15), Color(0.1, 0.1, 0.1), "fedora")
			gd.state = "idle"
			gd.position = gp[0]
			gd.rotation.y = gp[1]
			gd.set_weapon(String(gp[2]))
		# le chauffeur lustre une voiture devant le garage, le majordome attend sur le perron
		var drv = PERSON.new()
		node.add_child(drv)
		drv.setup(main, "passant", Color(0.08, 0.08, 0.1), Color(0.08, 0.08, 0.1), "cap")
		drv.state = "idle"
		drv.position = Vector3(24.0, 0, 11.6)
		drv.rotation.y = -0.6
		var bt = PERSON.new()
		node.add_child(bt)
		bt.setup(main, "passant", Color(0.06, 0.06, 0.07), Color(0.92, 0.9, 0.86), "")
		bt.state = "idle"
		bt.position = Vector3(1.4, 1.0, -0.6)
		var dog := Node3D.new()
		dog.position = Vector3(-1.8, 0, OUT_Z + 1.0)
		node.add_child(dog)
		var fur := P.mat(Color(0.1, 0.08, 0.06), 0.9)
		P.box(dog, Vector3(0.6, 0.25, 0.22), Vector3(0, 0.4, 0), fur)
		P.box(dog, Vector3(0.2, 0.2, 0.18), Vector3(0.36, 0.55, 0), fur)
		for lx2 in [-0.22, 0.22]:
			for lz2 in [-0.08, 0.08]:
				P.box(dog, Vector3(0.05, 0.28, 0.05), Vector3(lx2, 0.14, lz2), fur)
	main._click_area(node, Vector3(0, 2.0, OUT_Z), Vector3(8.0, 4.0, 1.5), func(): emp.open("manoir"))
	main._click_area(node, Vector3(0, 5.0, -6.0), Vector3(26.0, 10.0, 12.0), func(): emp.open("manoir"))


# ================================================================== LA VIE DE LA VILLA

var win_a := _glass_mat()           # fenêtres du soir (s'éteignent vers 1 h)
var win_b := _glass_mat()           # fenêtres de la nuit (le Parrain veille tard)
var party_day := -1                 # jour de la réception en cours
var party_cd := 0
var guests_had: Array = []          # invités d'honneur déjà reçus (juge, commissaire, maire, lieutenant)
var party_nodes: Array = []
var receptions := 0
var _lt := 0.0


static func _glass_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.12, 0.14, 0.2)
	m.roughness = 0.15
	m.emission_enabled = true
	m.emission = Color(1.0, 0.78, 0.4)
	m.emission_energy_multiplier = 0.0
	return m


func _process(delta: float) -> void:
	if main == null or main.in_title or main.booting:
		return
	_lt -= delta
	if _lt > 0.0:
		return
	_lt = 1.0
	# les fenêtres s'allument au crépuscule, la plupart s'éteignent vers 1 h, quelques-unes veillent jusqu'à l'aube
	var h: float = main.hour()
	var nf: float = main.night_factor()
	var party: bool = party_day == int(main.day) and (h >= 19.0 or h < 3.0)
	var evening := h >= 17.0 or h < 1.0 or party
	var late := h >= 17.0 or h < 6.0
	win_a.emission_energy_multiplier = 1.6 * nf if evening else 0.0
	win_b.emission_energy_multiplier = 1.4 * nf if late else 0.0
	win_a.albedo_color = Color(0.95, 0.8, 0.5) if evening and nf > 0.2 else Color(0.12, 0.14, 0.2)
	win_b.albedo_color = Color(0.95, 0.8, 0.5) if late and nf > 0.2 else Color(0.12, 0.14, 0.2)
	# protection policière achetée : une voiture banalisée et deux inspecteurs en civil en face du portail
	var want: bool = owned and main.police_prot()
	var has: bool = police_watch != null and is_instance_valid(police_watch)
	if want and not has:
		_build_police_watch()
	elif has and not want:
		police_watch.queue_free()
		police_watch = null
	# la réception commence à 20 h : les invités arrivent en limousine
	if party_day == int(main.day) and host_away() != "":
		main.show_banner("Réception annulée : %s" % host_away())
		party_day = -1
		_party_end()
	# les invités arrivent dès 20 h (et même après minuit si on a sauté la soirée en accéléré)
	if party_day == int(main.day) and (h >= 20.0 or h < 6.0) and _party_live() == 0:
		_party_end()
		_party_arrivals()


var police_watch: Node3D = null


func _build_police_watch() -> void:
	if main.level0 == null:
		return
	police_watch = Node3D.new()
	main.level0.add_child(police_watch)
	# la berline banalisée arrive du commissariat de Maxwell Street (commissariat.gd)
	# deux inspecteurs en civil : imperméable, chapeau mou, les yeux sur le portail
	var coats := [Color(0.42, 0.36, 0.27), Color(0.3, 0.3, 0.32)]
	for k in 2:
		var cop = PERSON.new()
		police_watch.add_child(cop)
		cop.setup(main, "garde", coats[k], Color(0.15, 0.13, 0.11), "fedora")
		cop.state = "idle"
		cop.position = Vector3(GATE.x + 3.2 + k * 0.9, 0.15, 10.0 + k * 0.6)
		cop.rotation.y = PI + (0.25 if k == 0 else -0.2)


# ---- le garage du Parrain, en vue en coupe : toit retiré, murs bas côté caméra (sud et est)
func _garage(stone: Material, stone_d: Material, iron: Material, copper: Material, brick: Material) -> void:
	var x0 := 18.0
	var x1 := 36.0
	var z0 := -17.0
	var z1 := 10.0
	var w := x1 - x0
	var d := z1 - z0
	var cx := (x0 + x1) / 2.0
	var cz := (z0 + z1) / 2.0
	# sol en damier de marbre noir et blanc, une bande de pierre autour
	P.box(node, Vector3(w, 0.1, d), Vector3(cx, 0.06, cz), P.tmat(Color(0.92, 0.91, 0.88), "damier", 7.0, 0.3))
	# murs hauts au fond (nord) et contre la cour (ouest), murets côté caméra (sud, est)
	P.box(node, Vector3(w + 0.5, 4.6, 0.45), Vector3(cx, 2.3, z0), stone)
	P.box(node, Vector3(0.45, 4.6, d), Vector3(x0, 2.3, cz), stone)
	P.box(node, Vector3(w + 0.6, 0.4, 0.6), Vector3(cx, 4.7, z0), stone_d)
	P.box(node, Vector3(0.6, 0.4, d + 0.6), Vector3(x0, 4.7, cz), stone_d)
	P.box(node, Vector3(0.45, 0.9, d), Vector3(x1, 0.45, cz), stone)
	for sx in [x0, cx + 3.0]:
		P.box(node, Vector3(cx - 3.0 - x0 if sx == x0 else x1 - cx - 3.0, 0.9, 0.45), Vector3((sx + (cx - 3.0 if sx == x0 else x1)) / 2.0, 0.45, z1), stone)
	# pilastres et arcades aveugles sur les murs du fond
	for k in 6:
		var pz := z0 + 2.0 + k * 4.6
		P.box(node, Vector3(0.6, 4.6, 0.7), Vector3(x0 + 0.3, 2.3, pz), stone_d)
	for k2 in 4:
		var px := x0 + 2.5 + k2 * 4.4
		P.box(node, Vector3(0.7, 4.6, 0.6), Vector3(px, 2.3, z0 + 0.3), stone_d)
	# l'entrée, côté cour : piliers et la porte coulissante repoussée
	for gx in [cx - 3.0, cx + 3.0]:
		P.box(node, Vector3(0.7, 3.6, 0.7), Vector3(gx, 1.8, z1), stone_d)
		P.sphere(node, 0.25, Vector3(gx, 3.8, z1), copper)
	var sign_l := P.label(node, "GARAGE DU PARRAIN", Vector3(cx, 1.3, z1 + 0.3), 30, Color(1.0, 0.82, 0.4))
	sign_l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sign_l.pixel_size = 0.006
	# allée centrale et bandes de stationnement peintes
	var paint := P.mat(Color(0.85, 0.7, 0.3), 0.5)
	for k3 in 6:
		var lz := z0 + 1.5 + k3 * 5.0
		for sx2 in [x0 + 0.5, x1 - 0.5]:
			var ln := P.box(node, Vector3(7.6, 0.02, 0.08), Vector3(sx2 + (3.8 if sx2 < cx else -3.8), 0.12, lz), paint)
			ln.rotation.y = 0.0
	# suspensions au-dessus de chaque place, et quelques projecteurs
	for s in SPOTS:
		var sp: Vector3 = s
		P.cyl(node, 0.02, 1.2, sp + Vector3(0, 4.4, 0), iron)
		P.cyl(node, 0.45, 0.3, sp + Vector3(0, 3.7, 0), copper, 0.15)
		P.sphere(node, 0.14, sp + Vector3(0, 3.55, 0), P.emissive(Color(1.0, 0.9, 0.7), 2.0))
	for lz2 in [-9.0, 3.0]:
		P.light(node, Vector3(cx, 3.6, lz2), 11.0, Color(1.0, 0.9, 0.75), 1.4)
	# l'établi, la pompe à essence privée, les bidons, le portique à pneus
	P.box(node, Vector3(0.9, 0.9, 3.0), Vector3(x0 + 0.9, 0.5, z0 + 3.0), P.mat(Color(0.4, 0.28, 0.18), 0.8))
	P.box(node, Vector3(0.1, 1.2, 3.0), Vector3(x0 + 0.5, 1.6, z0 + 3.0), P.mat(Color(0.45, 0.38, 0.3), 0.9))
	for k4 in 5:
		P.box(node, Vector3(0.06, 0.4, 0.05), Vector3(x0 + 0.58, 1.4 + (k4 % 2) * 0.3, z0 + 2.0 + k4 * 0.5), iron)
	P.cyl(node, 0.25, 1.9, Vector3(x1 - 1.0, 1.0, z0 + 1.2), P.mat(Color(0.75, 0.1, 0.08), 0.5))
	P.sphere(node, 0.26, Vector3(x1 - 1.0, 2.15, z0 + 1.2), P.emissive(Color(1.0, 0.95, 0.85), 1.4))
	for k5 in 3:
		P.cyl(node, 0.2, 0.55, Vector3(x1 - 2.0 - k5 * 0.5, 0.35, z0 + 0.8), P.mat(Color(0.25, 0.35, 0.2), 0.7))
	# les voitures du Parrain : capot vers l'allée centrale ; la place de celle qu'il a prise ce matin reste vide
	if owned:
		var i := 0
		for key in shown:
			if i >= SPOTS.size():
				break
			var pos: Vector3 = SPOTS[i]
			var rot := 0.0 if pos.x < GARAGE_X else PI
			var kk := String(key)
			i += 1
			if kk == String(main.parrain_away_key):
				continue
			if kk.begins_with("g:"):
				main.make_car(kk.substr(2), node, pos, rot)
			elif kk.begins_with("c:"):
				main._coll_car(kk.substr(2), node, pos, rot)


# ---- le court de tennis, au nord du garage
func _tennis(iron: Material) -> void:
	var c := Vector3(27.0, 0, -25.0)
	P.box(node, Vector3(17.0, 0.06, 13.0), c + Vector3(0, 0.06, 0), P.mat(Color(0.62, 0.3, 0.2), 0.95))
	P.box(node, Vector3(11.0, 0.065, 6.0), c + Vector3(0, 0.065, 0), P.mat(Color(0.55, 0.26, 0.17), 0.95))
	var white := P.mat(Color(0.95, 0.94, 0.9), 0.6)
	for lz in [-3.0, 3.0]:
		P.box(node, Vector3(11.0, 0.02, 0.07), c + Vector3(0, 0.1, lz), white)
	for lx in [-5.5, 5.5, -3.2, 3.2]:
		P.box(node, Vector3(0.07, 0.02, 6.0), c + Vector3(lx, 0.1, 0), white)
	P.box(node, Vector3(6.4, 0.02, 0.07), c + Vector3(0, 0.1, 0), white)
	# le filet
	P.box(node, Vector3(0.04, 0.9, 6.6), c + Vector3(0, 0.5, 0), P.mat(Color(0.12, 0.12, 0.12, 0.7), 0.8))
	P.box(node, Vector3(0.08, 0.06, 6.6), c + Vector3(0, 0.95, 0), white)
	for pz in [-3.4, 3.4]:
		P.cyl(node, 0.05, 1.05, c + Vector3(0, 0.55, pz), iron)
	# grillage au fond, bancs et chaise d'arbitre
	for gx in 9:
		P.cyl(node, 0.04, 3.0, c + Vector3(-8.0 + gx * 2.0, 1.5, -6.3), iron)
	var mesh := P.mat(Color(0.2, 0.22, 0.2, 0.35), 0.8)
	mesh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	P.box(node, Vector3(16.0, 2.9, 0.03), c + Vector3(0, 1.5, -6.3), mesh)
	P.box(node, Vector3(0.6, 1.8, 0.6), c + Vector3(0, 0.9, 3.9), P.mat(Color(0.2, 0.32, 0.22), 0.8))


# ---- le jardin à la française, derrière le château
func _french_garden(stone: Material, stone_d: Material, marble: Material, hedge: Material, gold: Material) -> void:
	var gc := Vector3(-6.0, 0, -22.5)
	var gw := 40.0
	var gd := 18.0
	var gravel := NAT.gravel(Color(0.78, 0.73, 0.63))
	# allées de gravier : un grand axe, une croisée, le tour
	P.box(node, Vector3(gw, 0.07, gd), gc + Vector3(0, 0.05, 0), gravel)
	var grass := NAT.grass(Color(0.22, 0.42, 0.18), false)
	# quatre parterres en broderie de buis, chacun avec sa pelouse
	for qx in [-1.0, 1.0]:
		for qz in [-1.0, 1.0]:
			var pc := gc + Vector3(qx * 10.5, 0, qz * 4.6)
			P.box(node, Vector3(15.0, 0.08, 6.6), pc + Vector3(0, 0.06, 0), grass)
			# bordure de buis
			P.box(node, Vector3(15.0, 0.45, 0.35), pc + Vector3(0, 0.25, 3.15), hedge)
			P.box(node, Vector3(15.0, 0.45, 0.35), pc + Vector3(0, 0.25, -3.15), hedge)
			P.box(node, Vector3(0.35, 0.45, 6.6), pc + Vector3(7.35, 0.25, 0), hedge)
			P.box(node, Vector3(0.35, 0.45, 6.6), pc + Vector3(-7.35, 0.25, 0), hedge)
			# arabesques : losange et volutes en buis
			for k in 4:
				var a := k * PI / 2.0 + PI / 4.0
				var arm := P.box(node, Vector3(4.6, 0.4, 0.3), pc + Vector3(cos(a) * 2.0, 0.22, sin(a) * 1.2), hedge)
				arm.rotation.y = -a
			P.cyl(node, 1.2, 0.4, pc + Vector3(0, 0.22, 0), hedge)
			P.cyl(node, 0.9, 0.42, pc + Vector3(0, 0.23, 0), P.mat(Color(0.8, 0.18, 0.2), 0.8))
			# topiaires aux coins : cônes et boules
			for tx in [-6.2, 6.2]:
				for tz in [-2.3, 2.3]:
					var tp := pc + Vector3(tx, 0, tz)
					if (int(tx) + int(tz)) % 2 == 0:
						NAT.cone(node, 0.55, 2.0, tp + Vector3(0, 1.0, 0), Color(0.1, 0.3, 0.13))
					else:
						NAT.leaf(node, 0.6, tp + Vector3(0, 0.65, 0), Color(0.12, 0.32, 0.14), true)
	# le bassin rond au centre, avec son jet d'eau
	P.cyl(node, 3.2, 0.5, gc + Vector3(0, 0.25, 0), stone)
	P.cyl(node, 2.9, 0.06, gc + Vector3(0, 0.5, 0), NAT.water(Color(0.12, 0.38, 0.5), Color(0.35, 0.65, 0.75), "bassin_villa"))
	var jet := P.mat(Color(0.8, 0.92, 0.98, 0.5), 0.1)
	jet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	P.cyl(node, 0.08, 2.4, gc + Vector3(0, 1.7, 0), jet, 0.02)
	P.sphere(node, 0.4, gc + Vector3(0, 2.9, 0), jet)
	# statues sur socles et vases aux quatre coins
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var sp := gc + Vector3(sx * 19.0, 0, sz * 8.0)
			P.box(node, Vector3(1.0, 1.1, 1.0), sp + Vector3(0, 0.55, 0), stone_d)
			P.cyl(node, 0.45, 0.6, sp + Vector3(0, 1.4, 0), marble, 0.25)
			P.sphere(node, 0.35, sp + Vector3(0, 1.85, 0), P.mat(Color(0.2, 0.45, 0.2), 0.9))
	for sx2 in [-1.0, 1.0]:
		var st := gc + Vector3(sx2 * 3.6, 0, gd / 2.0 - 0.6)
		P.box(node, Vector3(0.9, 1.4, 0.9), st + Vector3(0, 0.7, 0), stone_d)
		P.cyl(node, 0.22, 1.4, st + Vector3(0, 2.1, 0), marble, 0.18)
		P.sphere(node, 0.2, st + Vector3(0, 3.0, 0), marble)
	# une charmille taillée au fond, contre le grand mur
	P.box(node, Vector3(gw + 2.0, 2.2, 1.2), gc + Vector3(0, 1.1, -gd / 2.0 - 1.0), hedge)


func _fence(p: Node3D, a: Vector3, b: Vector3, stone: Material, iron: Material, gold: Material) -> void:
	# muret de pierre surmonté d'une grille en fer forgé aux pointes dorées
	var d := b - a
	var L := d.length()
	var ry := -atan2(d.z, d.x)
	var mw := P.box(p, Vector3(L, 0.8, 0.45), (a + b) / 2.0 + Vector3(0, 0.4, 0), stone)
	mw.rotation.y = ry
	var top := P.box(p, Vector3(L, 0.05, 0.06), (a + b) / 2.0 + Vector3(0, 2.25, 0), iron)
	top.rotation.y = ry
	var n := int(L / 0.5)
	for i in n + 1:
		var q := a + d * (float(i) / maxf(1.0, n))
		P.box(p, Vector3(0.04, 1.6, 0.04), q + Vector3(0, 1.6, 0), iron)
		P.cyl(p, 0.04, 0.12, q + Vector3(0, 2.45, 0), gold, 0.0)


func _west_garden(stone: Material, stone_d: Material, marble: Material, hedge: Material, gold: Material, iron: Material) -> void:
	# à l'ouest du château : la piscine et la roseraie, derrière une haie
	P.box(node, Vector3(0.9, 1.3, 20.0), Vector3(-15.6, 0.65, 0.0), hedge)
	# la piscine : margelle de marbre, eau turquoise, plongeoir, transats et parasols, cabine de bain
	var pool := Vector3(-21.0, 0, -4.0)
	P.box(node, Vector3(6.6, 0.25, 11.0), pool + Vector3(0, 0.12, 0), marble)
	var water := NAT.water(Color(0.12, 0.5, 0.62), Color(0.45, 0.82, 0.88), "pool")
	P.box(node, Vector3(5.6, 0.06, 10.0), pool + Vector3(0, 0.24, 0), water)
	P.box(node, Vector3(0.5, 0.1, 1.8), pool + Vector3(0, 0.75, -5.2), P.mat(Color(0.95, 0.95, 0.92), 0.5))
	P.box(node, Vector3(0.5, 0.75, 0.3), pool + Vector3(0, 0.37, -5.9), stone_d)
	for lz in [-2.0, 0.5, 3.0]:
		for sd in [-1.0, 1.0]:
			var ch := P.box(node, Vector3(0.6, 0.12, 1.7), pool + Vector3(sd * 4.2, 0.3, lz), P.mat(Color(0.95, 0.92, 0.85), 0.7))
			ch.rotation.x = -0.15
	for pz in [-0.8, 4.2]:
		P.cyl(node, 0.04, 2.4, pool + Vector3(-4.2, 1.2, pz), iron)
		P.cyl(node, 1.1, 0.35, pool + Vector3(-4.2, 2.45, pz), P.mat(Color(0.75, 0.12, 0.12) if pz < 0.0 else Color(0.95, 0.93, 0.88), 0.8), 0.05)
	P.box(node, Vector3(2.4, 2.4, 1.8), pool + Vector3(3.6, 1.2, -7.5), stone)
	P.box(node, Vector3(2.6, 0.2, 2.0), pool + Vector3(3.6, 2.5, -7.5), P.mat(Color(0.32, 0.52, 0.46), 0.6))
	# la roseraie : parterres en buis, rosiers rouges et roses, pergola, statue au centre
	var rose := Vector3(-21.0, 0, 7.0)
	var red := P.mat(Color(0.75, 0.08, 0.12), 0.7)
	var pink := P.mat(Color(0.92, 0.5, 0.6), 0.7)
	for bx in [-2.0, 2.0]:
		for bz in [-1.4, 1.4]:
			P.box(node, Vector3(2.8, 0.45, 1.8), rose + Vector3(bx, 0.22, bz), hedge)
			for k in 5:
				P.sphere(node, 0.18, rose + Vector3(bx - 1.0 + k * 0.5, 0.55, bz + (0.3 if k % 2 == 0 else -0.3)), red if (k + int(bx)) % 2 == 0 else pink)
	P.cyl(node, 0.5, 0.6, rose + Vector3(0, 0.3, 0), stone_d)
	P.cyl(node, 0.18, 1.2, rose + Vector3(0, 1.2, 0), marble)
	P.sphere(node, 0.22, rose + Vector3(0, 1.95, 0), marble)
	for gx in [-2.5, 2.5]:
		for gz in [3.0, 4.6]:
			P.box(node, Vector3(0.18, 2.6, 0.18), rose + Vector3(gx, 1.3, gz - 0.8), P.mat(Color(0.95, 0.94, 0.9), 0.6))
	for k2 in 6:
		P.box(node, Vector3(5.4, 0.1, 0.12), rose + Vector3(0, 2.65, 2.0 + k2 * 0.3), P.mat(Color(0.95, 0.94, 0.9), 0.6))
	for k3 in 8:
		P.sphere(node, 0.15, rose + Vector3(-2.5 + k3 * 0.7, 2.75, 2.2 + (k3 % 3) * 0.6), red)


# ---- le retour du soir : la voiture du Parrain remonte State Street jusqu'au portail
var _driving := false


func is_driving_home() -> bool:
	return _driving


func drive_home(car: Node3D, from_parking: bool) -> void:
	if car == null or not is_instance_valid(car):
		return
	_driving = true
	var wps: Array = []
	if from_parking:
		wps = [Vector3(32.5, 0, -26.6), Vector3(-18.2, 0, -26.6), Vector3(-18.2, 0, 5.4)]
	wps.append_array([Vector3(GATE.x, 0, 5.4), GATE + Vector3(0, 0, -1.0), CENTER + Vector3(0, 0, 12.0), CENTER + Vector3(GARAGE_X, 0, 12.0), CENTER + Vector3(GARAGE_X, 0, 5.0)])
	var tw := car.create_tween()
	var cur := car.position
	for w in wps:
		var to: Vector3 = w - cur
		to.y = 0.0
		if to.length() < 0.05:
			continue
		var ang := atan2(-to.z, to.x)
		tw.tween_property(car, "rotation:y", ang, 0.5)
		tw.tween_property(car, "position", w, to.length() / 9.0)
		cur = w
	tw.tween_callback(_car_back)
	tw.tween_callback(car.queue_free)


func _car_back() -> void:
	# la voiture est rentrée au garage : elle reprend sa place
	_driving = false
	main.parrain_away_key = ""
	refresh_visuals()


# ---- les réceptions
func party_price() -> float:
	return 4000.0 * _era()


## le Parrain doit être là pour recevoir : pas de réception s'il est en Suisse, en prison ou en attente de procès
func host_away() -> String:
	if main.eur != null and main.eur.on_vacation():
		return "Le Parrain est en Suisse : pas de réception sans le maître de maison."
	if emp.boss_in_prison():
		return "Le Parrain est en prison : pas de réception."
	if not emp.trial.is_empty():
		return "Le Parrain attend son procès : une réception ferait mauvais effet."
	return ""


## l'invité d'honneur de la réception : chacun rapporte quelque chose
const GUESTS := {
	"juge": ["⚖ Un juge fédéral", "Il repart avec une montre en or : le dossier de l'agent Kane perd 25 points de preuves."],
	"commissaire": ["🚓 Le commissaire du quartier", "Une semaine de protection policière offerte : pression à 0, deux agents à la porte de Joe's et une voiture banalisée devant la villa."],
	"maire": ["🏛 Le maire", "Photographié au bras du Parrain : le dossier de chantage avance de 50 % (et un maire hostile redevient neutre)."],
	"lieutenant": ["🎩 Ton lieutenant le plus ambitieux", "Un dîner en tête-à-tête et une conversation dans la bibliothèque : son ambition retombe à 0, sa loyauté monte au maximum."],
}


func ambitious_lt() -> String:
	var best := ""
	var amb := -1.0
	for role in main.pol.lts:
		var a := float(main.pol.lts[role].get("ambition", 0.0))
		if a > amb:
			amb = a
			best = String(role)
	return best


func guest_block(g: String) -> String:
	match g:
		"juge":
			if float(emp.evidence) <= 0.0:
				return "Le dossier de Kane est vide."
		"commissaire":
			pass
		"maire":
			if main.civ == null:
				return "Pas de maire."
			if String(main.civ.relation) == "tenu":
				return "Le maire est déjà tenu."
		"lieutenant":
			if ambitious_lt() == "":
				return "Aucun lieutenant."
	return ""


func throw_party(guest := "") -> void:
	if not owned or int(main.day) < party_cd or float(emp.parrain) < party_price() or host_away() != "" or (guest != "" and guest_block(guest) != ""):
		if host_away() != "":
			main.show_banner(host_away())
		return
	emp.parrain = float(emp.parrain) - party_price()
	var gmsg := _guest_effect(guest)
	if guest != "" and not guests_had.has(guest):
		guests_had.append(guest)
	party_cd = int(main.day) + 12
	party_day = int(main.day)
	receptions += 1
	for r in main.pol.rel:
		main.pol.rel[r]["opinion"] = clampf(float(main.pol.rel[r]["opinion"]) + 6.0, -100.0, 100.0)
	main.reputation = minf(1.5, float(main.reputation) + 0.03)
	main.headline("SOIRÉE DE GALA À LA VILLA BELLAVISTA", "Des limousines jusqu'au bout de State Street, un orchestre dans la cour d'honneur et du champagne jusqu'à l'aube. On a reconnu un juge, deux échevins et la moitié du milieu de Chicago.")
	main.show_banner("Réception ce soir à 20 h : les familles apprécient l'invitation (opinion +6)." + gmsg)
	if float(main.hour()) >= 20.0 or float(main.hour()) < 6.0:
		_party_end()
		_party_arrivals()
	emp.refresh()


func _party_arrivals() -> void:
	if not party_nodes.is_empty() or node == null or not is_instance_valid(node):
		return
	# guirlandes lumineuses dans la cour d'honneur, orchestre sur le perron
	var string_n := Node3D.new()
	node.add_child(string_n)
	party_nodes.append(string_n)
	var cols := [Color(1, 0.85, 0.4), Color(1, 0.4, 0.3), Color(0.5, 0.8, 1.0), Color(0.6, 1.0, 0.5)]
	for k in 26:
		var t := float(k) / 25.0
		P.sphere(string_n, 0.08, Vector3(-6.0 + t * 12.0, 3.6 - sin(t * PI) * 0.6, 9.8), P.emissive(cols[k % 4], 2.6))
		P.sphere(string_n, 0.08, Vector3(-6.0 + t * 12.0, 3.4 - sin(t * PI) * 0.6, 1.0), P.emissive(cols[(k + 2) % 4], 2.6))
	for mx in [-2.0, -0.7, 0.7, 2.0]:
		var mus = PERSON.new()
		string_n.add_child(mus)
		mus.setup(main, "passant", Color(0.05, 0.05, 0.06), Color(0.05, 0.05, 0.06), "none")
		mus.position = Vector3(mx, 1.0, -2.2)
		mus.state = "idle"
	# deux limousines noires se garent le long du trottoir de State Street, entre les réverbères ;
	# la limousine blanche de l'invité d'honneur entre dans la cour et s'arrête à côté de la fontaine
	var curb := [Vector3(-75.0, 0, 2.4), Vector3(-57.0, 0, 2.4)]
	for i in 2:
		var limo: Node3D = P.cadillac(main.level0, Vector3(70.0 + i * 14.0, 0, 5.4), PI, Color(0.02, 0.02, 0.025))
		party_nodes.append(limo)
		var stop: Vector3 = curb[i]
		var tw := limo.create_tween()
		tw.tween_property(limo, "position", Vector3(stop.x + 3.0, 0, 5.4), (70.0 + i * 14.0 - stop.x) / 14.0)
		tw.tween_property(limo, "position", stop, 1.5)
		tw.tween_callback(_drop_guests.bind(stop + Vector3(0, 0, -1.2)))
	var white: Node3D = P.cadillac(main.level0, Vector3(100.0, 0, 5.4), PI, Color(0.93, 0.91, 0.86))
	party_nodes.append(white)
	var tw2 := white.create_tween()
	tw2.tween_property(white, "position", Vector3(GATE.x, 0, 5.4), (100.0 - GATE.x) / 14.0)
	tw2.tween_property(white, "rotation:y", PI / 2.0, 0.5)
	tw2.tween_property(white, "position", COURT_GATE + Vector3(0, 0, -3.0), 4.0)
	tw2.tween_property(white, "position", CENTER + Vector3(0, 0, 9.0), 0.8)
	tw2.tween_property(white, "position", CENTER + Vector3(-5.0, 0, 8.0), 1.0)
	tw2.tween_property(white, "position", CENTER + Vector3(-5.0, 0, 4.5), 1.6)
	tw2.tween_callback(_drop_guests.bind(CENTER + Vector3(-3.6, 0, 3.0)))


func _drop_guests(at: Vector3) -> void:
	for k in 2:
		var g = PERSON.new()
		main.level0.add_child(g)
		party_nodes.append(g)
		var chic := k == 0
		g.setup(main, "passant", Color(0.7, 0.05, 0.12) if not chic else Color(0.04, 0.04, 0.05), Color(0.05, 0.05, 0.05), "fedora" if chic else "bun")
		g.position = at + Vector3(0.6 * k, 0, 0)
		g.state = "idle"
		g.speed = 1.0
		var path: Array = []
		if at.z > CENTER.z + 10.0:
			# depuis le trottoir : par le portail, puis l'allée
			path = [Vector3(GATE.x - 0.5 + k, 0, GATE.z + 1.0), Vector3(GATE.x - 0.5 + k, 0, COURT_GATE.z + 1.0), Vector3(GATE.x - 0.5 + k, 0, COURT_GATE.z - 2.0), CENTER + Vector3(-3.0 + k * 6.0, 0, 7.5)]
		path.append_array([CENTER + Vector3(-1.2 + k * 2.4, 0, 1.6), CENTER + Vector3(-0.3 + k * 0.6, 0, 0.6)])
		g.go(path)


func _guest_effect(guest: String) -> String:
	match guest:
		"juge":
			emp.evidence = maxf(0.0, float(emp.evidence) - 25.0)
			return " Le juge est l'invité d'honneur : le dossier de Kane perd 25 points (%d / 100)." % int(emp.evidence)
		"commissaire":
			main.police_prot_until = maxi(int(main.police_prot_until), int(main.day)) + 7
			main.heat = 0.0
			main.refresh_police_guards()
			return " Le commissaire est l'invité d'honneur : une semaine de protection policière offerte."
		"maire":
			main.civ.dossier = minf(100.0, float(main.civ.dossier) + 50.0)
			if gift_watch and main.eur != null and int(main.eur.use_watches(1)) == 1:
				# une montre suisse en or glissée au dessert : le maire est presque à nous
				main.civ.dossier = minf(100.0, float(main.civ.dossier) + 30.0)
				if String(main.civ.relation) in ["ennemi", "neutre", ""]:
					main.civ.relation = "neutre"
				gift_watch = false
				return " Le maire est l'invité d'honneur et repart avec une montre suisse en or au poignet : dossier %d %%." % int(main.civ.dossier)
			if String(main.civ.relation) == "ennemi":
				main.civ.relation = "neutre"
			return " Le maire est l'invité d'honneur : les photos de la soirée valent de l'or (dossier %d %%)." % int(main.civ.dossier)
		"lieutenant":
			var role := ambitious_lt()
			var l: Dictionary = main.pol.lts[role]
			l["ambition"] = 0.0
			l["loyaute"] = 100.0
			return " %s a dîné en tête-à-tête avec le Parrain : il a compris le message. Ambition 0, loyauté 100." % String(l.get("nom", role))
	return ""


var gift_watch := false             # offrir une montre suisse au maire lors du prochain dîner


func _party_live() -> int:
	# des nœuds de la réception encore là ? (une réception précédente peut avoir laissé des références mortes)
	var n := 0
	for pn in party_nodes:
		if is_instance_valid(pn):
			n += 1
	return n


func _party_end() -> void:
	for pn in party_nodes:
		if is_instance_valid(pn):
			pn.queue_free()
	party_nodes = []


# ================================================================== L'ONGLET

func tab(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🏛 %s" % NAME, 22, GOLD))
	c.add_child(main._wrap("Un château de pierre au bout de State Street, derrière la ruelle O'Leary : un portail monumental, une allée d'honneur bordée d'ifs, une cour d'honneur avec sa fontaine, un jardin à la française, une piscine, une roseraie, un court de tennis et un grand garage où dix voitures du Parrain sont exposées. Il y vit : chaque matin, sa voiture sort du garage et descend l'allée pour rejoindre Joe's. Quatre gardes et un chien veillent jour et nuit (%s/jour). Respectabilité +8, prestige du Parrain +30, et sa famille est à l'abri des enlèvements." % main._usd(upkeep()), 12, MUTED))
	if not owned:
		var b = main._btn("Acheter la villa · %s sur le compte du Parrain" % main._usd(price()), func(): buy(), 14)
		b.disabled = float(emp.parrain) < price()
		c.add_child(b)
		return
	c.add_child(main._lbl("✓ Le Parrain vit à la villa. Chaque matin il en part pour Joe's, et il y rentre vers 23 h.", 15, GREEN))
	c.add_child(HSeparator.new())
	_safe_section(c)
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🥂 Les réceptions", 17, GOLD))
	c.add_child(main._wrap("Une soirée de gala : à 20 h, deux limousines noires se garent sur State Street et la limousine blanche de l'invité d'honneur entre dans la cour, un orchestre joue sur le perron, des guirlandes illuminent la cour. Toutes les familles apprécient l'invitation (opinion +6) et ta réputation monte un peu. Payée sur le compte du Parrain, une fois tous les 12 jours. Réceptions données : %d." % receptions, 12, MUTED))
	var why := host_away()
	if why == "" and int(main.day) < party_cd:
		why = "Prochaine réception possible le jour %d." % party_cd
	elif why == "" and float(emp.parrain) < party_price():
		why = "Pas assez d'argent sur le compte du Parrain."
	if why != "":
		c.add_child(main._lbl(why, 12, RED))
	c.add_child(main._lbl("Choisis l'invité d'honneur (%s la soirée) :" % main._usd(party_price()), 13, CREAM))
	var bp = main._btn("Réception mondaine, sans invité particulier", func(): throw_party(), 12)
	bp.disabled = why != ""
	c.add_child(bp)
	for gk in GUESTS:
		var g: String = gk
		var block := guest_block(g)
		var label := String(GUESTS[g][0])
		if g == "lieutenant" and block == "":
			var lt: Dictionary = main.pol.lts[ambitious_lt()]
			label += " : %s (ambition %d)" % [String(lt.get("nom", "")), int(lt.get("ambition", 0))]
		var gb = main._btn(label, func(): throw_party(g), 12)
		gb.disabled = why != "" or block != ""
		gb.tooltip_text = block if block != "" else String(GUESTS[g][1])
		c.add_child(gb)
		c.add_child(main._wrap("   " + String(GUESTS[g][1]), 11, MUTED))
		if g == "maire" and main.eur != null and int(main.eur.watches) > 0:
			var wc := CheckBox.new()
			wc.text = "   ⌚ Lui offrir une montre suisse en or (dossier +30 de plus) · %d en stock" % int(main.eur.watches)
			wc.button_pressed = gift_watch
			wc.focus_mode = Control.FOCUS_NONE
			wc.toggled.connect(func(on): gift_watch = on)
			c.add_child(wc)
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Le garage du Parrain (%d / %d places)" % [shown.size(), SLOTS], 17, GOLD))
	var list := choices()
	if list.is_empty():
		c.add_child(main._lbl("Aucune voiture pour l'instant (garage de la famille ou collection du Parrain).", 12, MUTED))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	c.add_child(grid)
	for ch in list:
		var key: String = ch[0]
		var on: bool = shown.has(key)
		var b2 = main._btn(("✓ " if on else "") + String(ch[1]) + ("  · collection" if key.begins_with("c:") else ""), func(): toggle_car(key), 12)
		b2.custom_minimum_size = Vector2(360, 0)
		grid.add_child(b2)


func save_data() -> Dictionary:
	return {"owned": owned, "shown": shown, "party_cd": party_cd, "receptions": receptions, "invites": guests_had, "garage10": true,
		"coffre": safe, "coffre_flux": safe_flow, "coffre_dest": safe_dest, "fisc_cd": fisc_cd, "coffre_cd": safe_event_cd}


func load_data(d: Dictionary) -> void:
	owned = bool(d.get("owned", false))
	safe = float(d.get("coffre", 0.0))
	safe_flow = float(d.get("coffre_flux", 0.0))
	safe_dest = "parrain" if String(d.get("coffre_dest", "sale")) == "parrain" else "sale"
	fisc_cd = int(d.get("fisc_cd", 0))
	safe_event_cd = int(d.get("coffre_cd", 0))
	party_cd = int(d.get("party_cd", 0))
	receptions = int(d.get("receptions", 0))
	guests_had = []
	for gk in d.get("invites", []):
		guests_had.append(String(gk))
	shown = []
	for k in d.get("shown", []):
		shown.append(String(k))
	# le grand garage (10 places) : une seule fois, on le remplit avec les voitures qui n'étaient pas dans la cour
	if owned and not bool(d.get("garage10", false)):
		for ch in choices():
			if shown.size() < SLOTS and not shown.has(ch[0]):
				shown.append(ch[0])
	refresh_visuals()
