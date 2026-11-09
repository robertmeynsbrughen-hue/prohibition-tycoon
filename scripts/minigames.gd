extends Node
## Mini-jeux : poker à cinq cartes au tripot, paris sur la boxe clandestine, stand de tir pour entraîner les hommes.

const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)
const SUITS := ["♠", "♥", "♦", "♣"]
const RANKS := ["2", "3", "4", "5", "6", "7", "8", "9", "10", "V", "D", "R", "A"]
const HAND_NAMES := ["Hauteur", "Paire", "Double paire", "Brelan", "Suite", "Couleur", "Full", "Carré", "Quinte flush"]
const HAND_BONUS := [0, 0, 0, 1, 1, 1, 2, 4, 9]          # gains en plus de la mise quand tu gagnes avec cette main
const BOXERS := ["« Kid » Malone", "Tony « l'Enclume » Russo", "Big Swede Larsen", "Joe « Dynamite » Kowalski", "Irish Danny Burke", "Sam « le Mur » Petrakis", "Leroy « Éclair » Jackson", "Gus « Marteau » Weber"]

var main
var ui := {}
var game := ""
var saved_speed := 1.0
# poker
var deck: Array = []
var hand: Array = []
var dealer: Array = []
var held: Array = []
var bet := 0.0
var pstate := "bet"
var presult := ""
# boxe
var fighters: Array = []
var bstate := "bet"
var bet_on := -1
var fixed := false
var blog: Array = []
var bhp := [100.0, 100.0]
var bround := 0
var btimer := 0.0
# tir
var shooter_id := -1
var tstate := "idle"
var ttime := 0.0
var tspawn := 0.0
var hits := 0
var targets: Array = []


func setup(m) -> void:
	main = m
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	var p = main._panel(layer)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -440
	p.offset_right = 440
	p.offset_top = -300
	p.offset_bottom = 300
	p.visible = false
	ui["win"] = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var h := HBoxContainer.new()
	ui["title"] = main._lbl("", 24, GOLD)
	ui["title"].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(ui["title"])
	h.add_child(main._btn("✕ Quitter", close, 15))
	v.add_child(h)
	v.add_child(HSeparator.new())
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 10)
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(c)
	ui["content"] = c


func open(g: String) -> void:
	game = g
	ui["win"].visible = true
	main.close_office()
	if float(main.speed_mult) > 0.0:
		saved_speed = float(main.speed_mult)
	main.speed_mult = 0.0
	match g:
		"poker":
			pstate = "bet"
			presult = ""
		"boxe":
			_new_fight()
		"tir":
			tstate = "idle"
			shooter_id = -1
	refresh()


func close() -> void:
	ui["win"].visible = false
	tstate = "idle"
	main.speed_mult = saved_speed if saved_speed > 0.0 else 1.0
	game = ""


func is_open() -> bool:
	return ui.has("win") and ui["win"].visible


func _era() -> float:
	return float(main.era_price_mult())


func refresh() -> void:
	var c: VBoxContainer = ui["content"]
	for ch in c.get_children():
		ch.queue_free()
	match game:
		"poker":
			ui["title"].text = "Poker à cinq cartes — le tripot de Joe's"
			_poker_ui(c)
		"boxe":
			ui["title"].text = "Boxe clandestine — les paris sont ouverts"
			_boxe_ui(c)
		"tir":
			ui["title"].text = "Stand de tir — entraîner tes hommes"
			_tir_ui(c)


# ================================================================== POKER

func _card_txt(cd: int) -> String:
	return RANKS[cd % 13] + SUITS[int(cd / 13)]


func _card_btn(cd: int, idx: int, clickable: bool, hidden := false) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(90, 120)
	b.add_theme_font_size_override("font_size", 30)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.95, 0.93, 0.87) if not hidden else Color(0.35, 0.08, 0.1)
	sb.set_corner_radius_all(8)
	sb.set_border_width_all(4 if (idx >= 0 and held[idx]) else 1)
	sb.border_color = GOLD if (idx >= 0 and held[idx]) else Color(0.2, 0.2, 0.2)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_stylebox_override("disabled", sb)
	b.text = "?" if hidden else _card_txt(cd)
	var red := int(cd / 13) in [1, 2]
	var col := Color(0.75, 0.1, 0.1) if red else Color(0.08, 0.08, 0.08)
	if hidden:
		col = GOLD
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(st, col)
	if clickable:
		b.pressed.connect(func(): _toggle_hold(idx))
	else:
		b.disabled = true
	return b


func _toggle_hold(i: int) -> void:
	held[i] = not held[i]
	refresh()


func _new_deck() -> void:
	deck = []
	for i in 52:
		deck.append(i)
	deck.shuffle()


func _deal_poker(amount: float) -> void:
	if main.money < amount:
		main.show_banner("Pas assez d'argent pour cette mise.")
		return
	main.money -= amount
	bet = amount
	_new_deck()
	hand = [deck.pop_back(), deck.pop_back(), deck.pop_back(), deck.pop_back(), deck.pop_back()]
	dealer = [deck.pop_back(), deck.pop_back(), deck.pop_back(), deck.pop_back(), deck.pop_back()]
	held = [true, true, true, true, true]
	pstate = "draw"
	presult = ""
	refresh()


func _draw_poker() -> void:
	for i in 5:
		if not held[i]:
			hand[i] = deck.pop_back()
	# le croupier garde ses paires et ses hautes cartes, change le reste
	var counts := {}
	for cd in dealer:
		counts[cd % 13] = int(counts.get(cd % 13, 0)) + 1
	var best := _eval(dealer)
	if int(best[0]) < 4:
		for j in 5:
			var r := int(dealer[j]) % 13
			if int(counts[r]) < 2 and r < 10:
				dealer[j] = deck.pop_back()
	var pe := _eval(hand)
	var de := _eval(dealer)
	var cmp := _compare(pe, de)
	var pn: String = HAND_NAMES[int(pe[0])]
	var dn: String = HAND_NAMES[int(de[0])]
	if cmp > 0:
		var gain: float = bet * float(2 + int(HAND_BONUS[int(pe[0])]))
		main.money += gain
		main.empire.dirty_income(gain - bet)
		main.xp_gain("tripot", 2.0)
		main.play_sfx("cash")
		presult = "Gagné ! Ta main (%s) bat celle du croupier (%s) : +%s." % [pn, dn, main._usd(gain - bet)]
	elif cmp == 0:
		main.money += bet
		presult = "Égalité (%s contre %s) : tu récupères ta mise." % [pn, dn]
	else:
		presult = "Perdu : le croupier a %s, toi %s." % [dn, pn]
	pstate = "done"
	refresh()


func _eval(cards: Array) -> Array:
	var ranks := []
	var suits := {}
	var counts := {}
	for cd in cards:
		var r := int(cd) % 13
		ranks.append(r)
		suits[int(cd / 13)] = true
		counts[r] = int(counts.get(r, 0)) + 1
	ranks.sort()
	ranks.reverse()
	var flush := suits.size() == 1
	var uniq := counts.keys()
	uniq.sort()
	var straight := uniq.size() == 5 and (int(uniq[4]) - int(uniq[0]) == 4 or uniq == [0, 1, 2, 3, 12])
	var groups := []
	for r2 in counts:
		groups.append([int(counts[r2]), int(r2)])
	groups.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] > b[1]))
	var tb := []
	for gp in groups:
		tb.append(gp[1])
	var cat := 0
	if straight and flush:
		cat = 8
	elif groups[0][0] == 4:
		cat = 7
	elif groups[0][0] == 3 and groups[1][0] == 2:
		cat = 6
	elif flush:
		cat = 5
	elif straight:
		cat = 4
	elif groups[0][0] == 3:
		cat = 3
	elif groups[0][0] == 2 and groups[1][0] == 2:
		cat = 2
	elif groups[0][0] == 2:
		cat = 1
	return [cat, tb]


func _compare(a: Array, b: Array) -> int:
	if int(a[0]) != int(b[0]):
		return 1 if int(a[0]) > int(b[0]) else -1
	var ta: Array = a[1]
	var tb: Array = b[1]
	for i in mini(ta.size(), tb.size()):
		if int(ta[i]) != int(tb[i]):
			return 1 if int(ta[i]) > int(tb[i]) else -1
	return 0


func _poker_ui(c: VBoxContainer) -> void:
	c.add_child(main._wrap("Tu joues contre le croupier. Mise, regarde tes cartes, clique sur celles que tu veux CHANGER (bordure fine), puis tire. La meilleure main gagne : un brelan ou mieux rapporte un bonus.", 13, MUTED))
	if pstate == "bet":
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		for a in [5.0, 20.0, 50.0]:
			var amt: float = a * _era()
			var b = main._btn("Miser %s" % main._usd(amt), func(): _deal_poker(amt), 16)
			b.disabled = main.money < amt
			h.add_child(b)
		c.add_child(h)
		return
	c.add_child(main._lbl("Le croupier", 15, MUTED))
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 8)
	for i in 5:
		dh.add_child(_card_btn(dealer[i], -1, false, pstate != "done"))
	c.add_child(dh)
	c.add_child(main._lbl("Ta main%s" % (" — %s" % HAND_NAMES[int(_eval(hand)[0])]), 15, GOLD))
	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 8)
	for j in 5:
		hh.add_child(_card_btn(hand[j], j, pstate == "draw"))
	c.add_child(hh)
	if pstate == "draw":
		var n := 0
		for k in 5:
			if not held[k]:
				n += 1
		c.add_child(main._btn("Changer %d carte(s) et abattre" % n, _draw_poker, 16))
	else:
		c.add_child(main._lbl(presult, 16, GREEN if presult.begins_with("Gagné") else (CREAM if presult.begins_with("Égalité") else RED)))
		c.add_child(main._btn("Nouvelle donne", func(): _poker_again(), 16))


func _poker_again() -> void:
	pstate = "bet"
	refresh()


# ================================================================== BOXE

func _new_fight() -> void:
	var names := BOXERS.duplicate()
	names.shuffle()
	fighters = []
	for i in 2:
		fighters.append({"nom": names[i], "force": randf_range(6.0, 10.0), "endurance": randf_range(6.0, 10.0)})
	var ra := float(fighters[0]["force"]) + float(fighters[0]["endurance"])
	var rb := float(fighters[1]["force"]) + float(fighters[1]["endurance"])
	fighters[0]["cote"] = snappedf(clampf(rb / ra * 1.9, 1.2, 4.0), 0.1)
	fighters[1]["cote"] = snappedf(clampf(ra / rb * 1.9, 1.2, 4.0), 0.1)
	bstate = "bet"
	bet_on = -1
	fixed = false
	blog = []
	bhp = [100.0, 100.0]
	bround = 0


func _bet_box(who: int, amount: float, fix: bool) -> void:
	var total := amount + (30.0 * _era() if fix else 0.0)
	if main.money < total:
		main.show_banner("Pas assez d'argent.")
		return
	main.money -= total
	bet = amount
	bet_on = who
	fixed = fix
	bstate = "fight"
	btimer = 0.0
	blog = ["Le gong retentit : %s contre %s !" % [fighters[0]["nom"], fighters[1]["nom"]]]
	refresh()


func _box_round() -> void:
	bround += 1
	for i in 2:
		var att: Dictionary = fighters[i]
		var dmg := randf_range(4.0, 14.0) * float(att["force"]) / 8.0
		if fixed and i == bet_on:
			dmg *= 1.45
		bhp[1 - i] = maxf(0.0, bhp[1 - i] - dmg / (float(fighters[1 - i]["endurance"]) / 8.0))
	var line := "Round %d : %s %d — %d %s" % [bround, fighters[0]["nom"], int(bhp[0]), int(bhp[1]), fighters[1]["nom"]]
	if randf() < 0.3:
		var who: Dictionary = fighters[randi() % 2]
		var flav: Array = ["un crochet foudroyant de %s !", "%s envoie son adversaire dans les cordes !", "%s esquive et contre-attaque !"]
		line += " · " + (String(flav[randi() % 3]) % who["nom"])
	blog.append(line)
	var winner := -1
	if bhp[0] <= 0.0 or bhp[1] <= 0.0:
		winner = 0 if bhp[1] <= 0.0 else 1
		blog.append("K.-O. ! %s reste au tapis." % fighters[1 - winner]["nom"])
	elif bround >= 6:
		winner = 0 if bhp[0] >= bhp[1] else 1
		blog.append("Fin du combat : victoire aux points de %s." % fighters[winner]["nom"])
	if winner >= 0:
		bstate = "done"
		if winner == bet_on:
			var gain := bet * float(fighters[winner]["cote"])
			main.money += gain
			main.empire.dirty_income(gain - bet)
			main.play_sfx("cash")
			blog.append("Ton pari est gagnant : +%s !" % main._usd(gain - bet))
		else:
			blog.append("Ton pari est perdu.")
		if fixed and randf() < 0.2:
			main.heat = minf(100.0, float(main.heat) + 10.0)
			blog.append("Des rumeurs de combat truqué circulent… (pression +10)")
	refresh()


func _boxe_ui(c: VBoxContainer) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	c.add_child(h)
	for i in 2:
		var f: Dictionary = fighters[i]
		var v := VBoxContainer.new()
		v.custom_minimum_size = Vector2(380, 0)
		v.add_child(main._lbl(f["nom"], 18, GOLD if bet_on == i else CREAM))
		v.add_child(main._lbl("Force %d · Endurance %d · cote %.1f" % [int(f["force"]), int(f["endurance"]), float(f["cote"])], 13, MUTED))
		var bar := ProgressBar.new()
		bar.max_value = 100
		bar.value = bhp[i]
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(360, 16)
		v.add_child(bar)
		h.add_child(v)
	if bstate == "bet":
		c.add_child(main._wrap("Parie sur un boxeur : s'il gagne, tu touches ta mise multipliée par sa cote. Tu peux aussi « arranger » le combat (30 $ glissés à l'entraîneur adverse) : ton boxeur frappe plus fort, mais une rumeur peut faire monter la pression.", 13, MUTED))
		for i2 in 2:
			var who: int = i2
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			row.add_child(main._lbl("Sur %s :" % fighters[i2]["nom"], 14))
			for a in [10.0, 30.0, 100.0]:
				var amt: float = a * _era()
				var b = main._btn(main._usd(amt), func(): _bet_box(who, amt, false), 14)
				b.disabled = main.money < amt
				row.add_child(b)
			var bf = main._btn("Arranger + miser %s" % main._usd(30.0 * _era()), func(): _bet_box(who, 30.0 * _era(), true), 14)
			bf.disabled = main.money < 60.0 * _era()
			row.add_child(bf)
			c.add_child(row)
	for l in blog:
		c.add_child(main._lbl(l, 14, CREAM))
	if bstate == "done":
		c.add_child(main._btn("Combat suivant", func(): _next_fight(), 16))


func _next_fight() -> void:
	_new_fight()
	refresh()


# ================================================================== STAND DE TIR

func _tir_ui(c: VBoxContainer) -> void:
	if tstate == "idle":
		c.add_child(main._wrap("Choisis un homme libre et paie les munitions. Pendant 20 secondes, des cibles apparaissent : clique dessus le plus vite possible. 12 cibles touchées ou plus : il gagne +1 en combat (maximum 10). Un entraînement par homme et par jour.", 13, MUTED))
		var cost := 5.0 * _era()
		for m in main.empire.men:
			if m["poste"] != "libre" and m["poste"] != "bar" and m["poste"] != "escorte":
				continue
			var mid: int = int(m["id"])
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			row.add_child(main._lbl("%s — combat %d" % [m["nom"], int(m["combat"])], 14))
			var trained := int(m.get("tir", -1)) == int(main.day)
			var b = main._btn("Entraîner · %s" % main._usd(cost), func(): _start_tir(mid), 13)
			b.disabled = trained or main.money < cost or int(m["combat"]) >= 10
			if trained:
				b.text = "Déjà entraîné aujourd'hui"
			row.add_child(b)
			c.add_child(row)
		return
	ui["tir_info"] = main._lbl("", 18, GOLD)
	c.add_child(ui["tir_info"])
	var area := Panel.new()
	area.custom_minimum_size = Vector2(840, 380)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.17, 0.12)
	area.add_theme_stylebox_override("panel", sb)
	c.add_child(area)
	ui["tir_area"] = area
	if tstate == "done":
		c.add_child(main._btn("Retour au stand", func(): _tir_back(), 16))


func _tir_back() -> void:
	tstate = "idle"
	refresh()


func _start_tir(id: int) -> void:
	var cost := 5.0 * _era()
	if main.money < cost:
		return
	main.money -= cost
	shooter_id = id
	tstate = "run"
	ttime = 20.0
	tspawn = 0.0
	hits = 0
	targets = []
	refresh()


func _spawn_target() -> void:
	if not ui.has("tir_area") or not is_instance_valid(ui["tir_area"]):
		return
	var area: Panel = ui["tir_area"]
	var t := Button.new()
	t.focus_mode = Control.FOCUS_NONE
	t.custom_minimum_size = Vector2(54, 54)
	t.size = Vector2(54, 54)
	t.position = Vector2(randf_range(10, 770), randf_range(10, 310))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.85, 0.15, 0.12)
	sb.set_corner_radius_all(27)
	sb.set_border_width_all(8)
	sb.border_color = Color(0.95, 0.93, 0.87)
	t.add_theme_stylebox_override("normal", sb)
	t.add_theme_stylebox_override("hover", sb)
	t.add_theme_stylebox_override("pressed", sb)
	area.add_child(t)
	var entry := {"node": t, "ttl": randf_range(0.9, 1.4)}
	targets.append(entry)
	t.pressed.connect(func(): _hit(entry))


func _hit(entry: Dictionary) -> void:
	if tstate != "run":
		return
	hits += 1
	main.play_sfx("clink", -10.0)
	if is_instance_valid(entry["node"]):
		entry["node"].queue_free()
	targets.erase(entry)


func _end_tir() -> void:
	tstate = "done"
	for e in targets:
		if is_instance_valid(e["node"]):
			e["node"].queue_free()
	targets.clear()
	var msg := "%d cibles touchées. " % hits
	for m in main.empire.men:
		if int(m["id"]) == shooter_id:
			m["tir"] = int(main.day)
			if hits >= 12 and int(m["combat"]) < 10:
				m["combat"] = int(m["combat"]) + 1
				msg += "%s progresse : combat %d !" % [m["nom"], int(m["combat"])]
			elif hits >= 8:
				m["loyaute"] = minf(100.0, float(m["loyaute"]) + 5.0)
				msg += "Pas assez pour progresser, mais %s apprécie l'entraînement (loyauté +5)." % m["nom"]
			else:
				msg += "%s a raté presque tout. Il faudra revenir demain." % m["nom"]
	refresh()
	if ui.has("tir_info") and is_instance_valid(ui["tir_info"]):
		ui["tir_info"].text = msg


func _process(delta: float) -> void:
	if not is_open():
		return
	if game == "boxe" and bstate == "fight":
		btimer += delta
		if btimer >= 1.1:
			btimer = 0.0
			_box_round()
	if game == "tir" and tstate == "run":
		ttime -= delta
		tspawn -= delta
		if tspawn <= 0.0:
			tspawn = randf_range(0.5, 0.9)
			_spawn_target()
		for e in targets.duplicate():
			e["ttl"] = float(e["ttl"]) - delta
			if float(e["ttl"]) <= 0.0:
				if is_instance_valid(e["node"]):
					e["node"].queue_free()
				targets.erase(e)
		if ui.has("tir_info") and is_instance_valid(ui["tir_info"]):
			ui["tir_info"].text = "Temps : %d s · cibles touchées : %d" % [int(ceil(ttime)), hits]
		if ttime <= 0.0:
			_end_tir()
