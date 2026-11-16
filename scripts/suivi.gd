extends Node
## Le suivi de l'empire : courbes hebdomadaires (recette du bar, argent propre et sale, pression,
## dossier fédéral, hommes), chronique de la famille (les grands moments, datés), statistiques
## de la partie et alertes avant qu'il soit trop tard (stocks, frais du mois, trahisons).

const D := preload("res://scripts/data.gd")
const HQ := preload("res://scripts/ancien_entrepot.gd")
const DET := preload("res://scripts/detective.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(0.95, 0.32, 0.25)
const MAX_PTS := 260                 # au-delà, les vieilles semaines sont regroupées deux par deux
const MAX_CHRON := 500

# [titre, [[clé, légende, couleur]], en dollars ?, échelle fixe 0-100 ?]
const CHARTS := [
	["Recette du bar (par semaine)", [["bar", "Bar", Color(0.95, 0.78, 0.35)]], true, false],
	["Argent propre et argent sale", [["propre", "Propre", Color(0.45, 0.85, 0.5)], ["sale", "Sale", Color(1.0, 0.58, 0.28)]], true, false],
	["Pression policière et dossier fédéral", [["heat", "Pression", Color(0.45, 0.65, 1.0)], ["dossier", "Dossier fédéral", Color(0.95, 0.32, 0.25)]], false, true],
	["Hommes de main", [["hommes", "Hommes", Color(0.85, 0.85, 0.8)]], false, false],
]

var main
var emp
var weeks: Array = []                # {date, bar, propre, sale, heat, dossier, hommes}
var wk_bar := 0.0
var wk_n := 0
var chron: Array = []                # {date, y, icon, txt, sub}
var firsts := {}
var seen_sp := {}                    # alcools déjà eus en stock (on ne prévient pas pour ceux jamais vendus)
var alerts: Array = []
var _t := 0.0
var book_layer: CanvasLayer


func setup(m, e) -> void:
	main = m
	emp = e


func _process(delta: float) -> void:
	if main == null or bool(main.in_title) or bool(main.booting):
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	alerts = compute_alerts()
	if main.ui.has("alert_btn"):
		var b: Button = main.ui["alert_btn"]
		b.visible = not alerts.is_empty()
		b.text = "⚠ %d" % alerts.size()
		b.tooltip_text = "\n".join(PackedStringArray(alerts))


# ================================================================== LA JOURNÉE

func on_day() -> String:
	if main == null or bool(main.in_title):
		return ""
	var td: Dictionary = main.today
	main.stat_add("clients", int(td.get("clients", 0)))
	main.stat_add("recette_bar", int(float(td.get("recette", 0.0))))
	var fortune := int(float(main.money) + float(main.dirty_cash()))
	if fortune > int(main.stats.get("fortune_max", 0)):
		main.stats["fortune_max"] = fortune
	if chron.is_empty():
		if int(main.day) <= 2:
			note("🍸", "Joe's ouvre ses portes sur Maxwell Street")
		else:
			note("📖", "Début de la chronique de la famille")
	wk_bar += float(td.get("recette", 0.0))
	wk_n += 1
	if wk_n >= 7 or weeks.is_empty():
		_push_week()
	return ""


func _push_week() -> void:
	var dt: Array = main.cal_date()
	weeks.append({"date": "%02d/%d" % [int(dt[1]), int(dt[0])], "bar": wk_bar / maxf(1.0, float(wk_n)) * 7.0,
		"propre": float(main.money), "sale": float(main.dirty_cash()), "heat": float(main.heat),
		"dossier": float(emp.evidence), "hommes": float(emp.men.size())})
	wk_bar = 0.0
	wk_n = 0
	if weeks.size() > MAX_PTS:
		var half := int(weeks.size() / 2.0)
		var keep: Array = []
		for i in weeks.size():
			if i >= half or i % 2 == 0:
				keep.append(weeks[i])
		weeks = keep


# ================================================================== LA CHRONIQUE

func note(icon: String, txt: String, sub := "") -> void:
	if main == null or bool(main.in_title) or bool(main.booting):
		return
	var dt: Array = main.cal_date()
	var ds := "%02d/%02d/%d" % [int(dt[2]), int(dt[1]), int(dt[0])]
	if not chron.is_empty() and String(chron[-1]["txt"]) == txt:
		return
	chron.append({"date": ds, "y": int(dt[0]), "icon": icon, "txt": txt, "sub": sub})
	if chron.size() > MAX_CHRON:
		chron.pop_front()


## la première fois, un texte à part (« première descente… ») ; ensuite le texte ordinaire (ou rien)
func note_first(key: String, icon: String, first_txt: String, txt := "") -> void:
	if not firsts.has(key):
		firsts[key] = true
		note(icon, first_txt)
	elif txt != "":
		note(icon, txt)


# ================================================================== LES ALERTES

func compute_alerts() -> Array:
	var out: Array = []
	# stocks : bar + entrepôt
	for sp in D.SPIRITS:
		var bt := int(float(main.verres.get(sp, 0)) / 10.0) + int(main.wh_bottles.get(sp, 0))
		if bt > 0:
			seen_sp[sp] = true
		var lim := maxi(3, int(float(main.bar_target.get(sp, 20)) * 0.15))
		if seen_sp.has(sp) and bt < lim:
			out.append("🍾 %s presque épuisé : %d bouteille(s) au bar et à l'entrepôt." % [D.SPIRIT_NAME.get(sp, sp), bt])
	# frais du mois payés en argent sale, dans les 7 jours
	var fees := 0.0
	var who: Array = []
	var dd := int(main.day)
	if main.hq != null and String(main.hq.mode) == "qg" and int(main.hq.upkeep_day) - dd <= 7:
		fees += HQ.UPKEEP
		who.append("QG")
	if main.det != null and bool(main.det.hired) and int(main.det.fee_day) - dd <= 7:
		fees += DET.FEES
		who.append("détective")
	if fees > 0.0 and float(main.dirty_cash()) < fees:
		out.append("💵 Argent sale insuffisant pour les frais du mois (%s : %s) : il manque %s." % [", ".join(PackedStringArray(who)), main._usd(fees), main._usd(fees - float(main.dirty_cash()))])
	# hommes au bord de la trahison
	var traitors: Array = []
	for m in emp.men:
		if float(m["loyaute"]) < 30.0 and String(m.get("poste", "")) != "prison":
			traitors.append("%s (%d)" % [m["nom"], int(m["loyaute"])])
	if not traitors.is_empty():
		var shown := traitors.slice(0, 4)
		out.append("🗡 Prêt(s) à trahir, loyauté sous 30 : %s%s." % [", ".join(PackedStringArray(shown)), (" et %d autre(s)" % (traitors.size() - 4)) if traitors.size() > 4 else ""])
	# le dossier fédéral
	if bool(emp.fed_active) and float(emp.evidence) >= 75.0 and emp.trial.is_empty():
		out.append("📁 Dossier fédéral à %d/100 : le procureur n'attend plus grand-chose pour t'inculper." % int(emp.evidence))
	return out


func show_alerts() -> void:
	if alerts.is_empty():
		return
	main._event_dialog("⚠ Alertes", "\n\n".join(PackedStringArray(alerts)), [["Compris", func(): pass]])


# ================================================================== LES ONGLETS

func tab_curves(c: VBoxContainer) -> void:
	c.add_child(main._lbl("Une mesure par semaine de jeu, depuis le début de la chronique.", 13, MUTED))
	if weeks.size() < 2:
		c.add_child(main._lbl("Les courbes apparaîtront après deux semaines de jeu.", 14, CREAM))
		return
	for ch in CHARTS:
		c.add_child(main._lbl(String(ch[0]), 16, GOLD))
		var leg := HBoxContainer.new()
		leg.add_theme_constant_override("separation", 18)
		c.add_child(leg)
		for s in ch[1]:
			var v := float(weeks[-1][s[0]])
			var txt: String = main._usd_short(v) if bool(ch[2]) else str(int(v))
			leg.add_child(main._lbl("━ %s : %s" % [s[1], txt], 13, s[2]))
		var cv := Control.new()
		cv.custom_minimum_size = Vector2(640, 130)
		cv.draw.connect(_draw_chart.bind(cv, ch))
		c.add_child(cv)


func _draw_chart(cv: Control, ch: Array) -> void:
	var w := cv.size.x
	var h := cv.size.y
	var l := 64.0
	var r := 8.0
	var t := 6.0
	var b := 18.0
	var font := ThemeDB.fallback_font
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color(0, 0, 0, 0.28))
	var series: Array = ch[1]
	var lo := 0.0
	var hi := 1.0
	if bool(ch[3]):
		hi = 100.0
	else:
		for s in series:
			for p in weeks:
				hi = maxf(hi, float(p[s[0]]))
				lo = minf(lo, float(p[s[0]]))
		hi *= 1.08
	var span := maxf(0.001, hi - lo)
	for i in 3:
		var fv := lo + span * float(i) / 2.0
		var gy := t + (h - t - b) * (1.0 - float(i) / 2.0)
		cv.draw_line(Vector2(l, gy), Vector2(w - r, gy), Color(1, 1, 1, 0.08), 1.0)
		var lab: String = main._usd_short(fv) if bool(ch[2]) else str(int(fv))
		cv.draw_string(font, Vector2(2, gy + 4), lab, HORIZONTAL_ALIGNMENT_LEFT, l - 6, 11, MUTED)
	var n := weeks.size()
	for s in series:
		var pts := PackedVector2Array()
		for i in n:
			var x := l + (w - l - r) * float(i) / float(maxi(1, n - 1))
			var v := float(weeks[i][s[0]])
			pts.append(Vector2(x, t + (h - t - b) * (1.0 - (v - lo) / span)))
		cv.draw_polyline(pts, s[2], 2.0, true)
	cv.draw_string(font, Vector2(l, h - 4), String(weeks[0]["date"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
	cv.draw_string(font, Vector2(w - r - 80, h - 4), String(weeks[-1]["date"]), HORIZONTAL_ALIGNMENT_RIGHT, 80, 11, MUTED)


func tab_chronicle(c: VBoxContainer, with_btn := true) -> void:
	if with_btn:
		c.add_child(main._btn("📖 Ouvrir l'album en grand", open_book, 14))
	if chron.is_empty():
		c.add_child(main._lbl("Rien encore : la chronique commence demain matin.", 14, CREAM))
		return
	var y := -1
	for e in chron:
		if int(e["y"]) != y:
			y = int(e["y"])
			c.add_child(main._lbl("— %d —" % y, 18, GOLD))
		var row: Label = main._lbl("", 14, CREAM)
		row.text = "%s   %s  %s" % [e["date"], e["icon"], e["txt"]]       # tel qu'écrit à l'époque (le nom de l'agent d'alors)
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c.add_child(row)
		if String(e.get("sub", "")) != "":
			var sl: Label = main._lbl("", 12, MUTED)
			sl.text = "               " + String(e["sub"])
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			c.add_child(sl)


func tab_stats(c: VBoxContainer) -> void:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 30)
	c.add_child(g)
	var st: Dictionary = main.stats
	var verres := int(st.get("verres", 0))
	var rows := [
		["Jours de règne", str(int(main.day))],
		["Verres servis", "%d (≈ %d bouteilles)" % [verres, int(verres / 10.0)]],
		["Clients servis", str(int(st.get("clients", 0)))],
		["Recette du bar", main._usd(float(st.get("recette_bar", 0)))],
		["Fournées distillées", str(int(st.get("fournees", 0)))],
		["Commandes au fournisseur", str(int(st.get("commandes", 0)))],
		["Argent blanchi", main._usd(float(st.get("blanchi", 0)))],
		["Fortune la plus haute", main._usd(float(st.get("fortune_max", 0)))],
		["Descentes de police subies", str(int(st.get("descentes", 0)))],
		["Braquages", str(int(st.get("braquages", 0)))],
		["Hommes perdus", str(int(st.get("hommes_perdus", 0)))],
		["Hommes arrêtés", str(int(st.get("arrestations", 0)))],
		["Jours du boss en prison", str(int(st.get("jours_prison", 0)))],
		["Procès gagnés", str(int(st.get("acquittements", 0)))],
		["Familles décapitées", str(int(st.get("chefs", 0)))],
		["Succès débloqués", str(main.succ.got.size()) if main.succ != null else "0"],
	]
	for rw in rows:
		g.add_child(main._lbl(String(rw[0]), 14, MUTED))
		g.add_child(main._lbl(String(rw[1]), 14, CREAM))
	c.add_child(main._lbl("Les compteurs ajoutés avec cette version partent de zéro sur une ancienne sauvegarde.", 11, MUTED))


# ================================================================== L'ALBUM (aussi à la fin de la partie)

func open_book() -> void:
	_close_book()
	book_layer = CanvasLayer.new()
	book_layer.layer = 40
	add_child(book_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	book_layer.add_child(dim)
	var vs := get_viewport().get_visible_rect().size
	var p: PanelContainer = main._panel(book_layer)
	p.position = Vector2(maxf(10.0, vs.x * 0.5 - 400.0), 40.0)
	var v := VBoxContainer.new()
	p.add_child(v)
	var hh := HBoxContainer.new()
	v.add_child(hh)
	var tl: Label = main._lbl("📖 La chronique de la famille", 22, GOLD)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(tl)
	hh.add_child(main._btn("✕", _close_book, 14))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(780, maxf(300.0, vs.y - 170.0))
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var inner := VBoxContainer.new()
	inner.custom_minimum_size = Vector2(750, 0)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(inner)
	tab_chronicle(inner, false)
	inner.add_child(HSeparator.new())
	inner.add_child(main._lbl("Statistiques", 18, GOLD))
	tab_stats(inner)
	v.add_child(main._btn("Fermer", _close_book, 16))


func _close_book() -> void:
	if book_layer != null and is_instance_valid(book_layer):
		book_layer.queue_free()
	book_layer = null


# ================================================================== SAUVEGARDE

func save_data() -> Dictionary:
	return {"weeks": weeks, "wk_bar": wk_bar, "wk_n": wk_n, "chron": chron, "firsts": firsts, "seen": seen_sp}


func load_data(d: Dictionary) -> void:
	weeks = []
	for w in d.get("weeks", []):
		if typeof(w) == TYPE_DICTIONARY:
			weeks.append(w)
	wk_bar = float(d.get("wk_bar", 0.0))
	wk_n = int(d.get("wk_n", 0))
	chron = []
	for e in d.get("chron", []):
		if typeof(e) == TYPE_DICTIONARY:
			chron.append(e)
	firsts = d.get("firsts", {}).duplicate()
	seen_sp = d.get("seen", {}).duplicate()
