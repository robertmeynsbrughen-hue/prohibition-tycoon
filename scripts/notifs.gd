extends Node
const E := preload("res://scripts/empire_data.gd")
## Les notifications : des cartes en bas à droite, au-dessus des alertes de production, pour ce qui arrive
## sans qu'on vienne de cliquer (livraisons attendues, chantier du Mirage d'Or, contrats, objectifs,
## familles rivales, fisc, Histoire). Trois cartes au plus à l'écran, les autres attendent leur tour.
## Les cartes d'information s'effacent seules ; les alertes restent jusqu'à ce qu'on les ferme ou qu'on agisse.
## Une cloche ouvre l'historique.

const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const KINDS := {"alerte": Color(0.85, 0.35, 0.24), "bon": Color(0.47, 0.75, 0.43), "progres": Color(0.91, 0.78, 0.45), "histoire": Color(0.43, 0.59, 0.86)}
const MAX_SHOWN := 3
const LIFE := 10.0                       # secondes à l'écran pour une carte d'information
const HIST_MAX := 80

var main
var stack: VBoxContainer
var bell: Button
var hist_panel: PanelContainer
var hist_box: VBoxContainer
var shown: Array = []                   # {node, t, sticky, group, n, data}
var pending: Array = []
var history: Array = []                 # {date, h, icon, titre, texte, kind}
var unread := 0
var last_hour := -1
var raised := {}                        # alertes de seuil déjà levées (clé -> true) : une seule carte tant que ça ne redescend pas


func setup(m) -> void:
	main = m


## à appeler depuis la construction de l'interface : la pile se place au-dessus des alertes de production
func build(parent: Control) -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.alignment = BoxContainer.ALIGNMENT_END
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(col)
	parent.move_child(col, 0)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_END
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	bell = main._btn("🔔", toggle_history, 12)
	bell.tooltip_text = "Historique des notifications"
	top.add_child(bell)
	hist_panel = main._panel(col)
	hist_panel.visible = false
	hist_panel.custom_minimum_size = Vector2(330, 0)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(320, 260)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hist_panel.add_child(sc)
	hist_box = VBoxContainer.new()
	hist_box.add_theme_constant_override("separation", 2)
	hist_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(hist_box)
	stack = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(stack)
	_bell_text()


## une notification : kind = "alerte" (reste), "bon", "progres", "histoire" ; group = clé pour regrouper les répétitions
func notify(kind: String, icon: String, titre: String, texte := "", action_label := "", action := Callable(), group := "") -> void:
	if main == null or bool(main.booting) or bool(main.in_title):
		return
	history.push_front({"date": main.date_text(), "h": int(fmod(float(main.game_min), 1440.0) / 60.0), "icon": icon, "titre": titre, "texte": texte, "kind": kind})
	while history.size() > HIST_MAX:
		history.pop_back()
	unread += 1
	_bell_text()
	if hist_panel != null and hist_panel.visible:
		_fill_history()
	# une carte du même groupe déjà à l'écran : on la met à jour au lieu d'en empiler une autre
	if group != "":
		for s in shown:
			if String(s["group"]) == group and is_instance_valid(s["node"]):
				s["n"] = int(s["n"]) + 1
				s["t"] = 0.0
				(s["title"] as Label).text = "%s  ×%d" % [titre, int(s["n"])]
				(s["text"] as Control).set("text", texte)
				return
	var data := {"kind": kind, "icon": icon, "titre": titre, "texte": texte, "label": action_label, "action": action, "group": group}
	if shown.size() >= MAX_SHOWN:
		pending.append(data)
		return
	_show(data)


func _show(data: Dictionary) -> void:
	if stack == null:
		return
	var kind := String(data["kind"])
	var accent: Color = KINDS.get(kind, GOLD)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", main._sbox(Color(0.08, 0.06, 0.05, 0.88), Color(0.79, 0.64, 0.29, 0.45), 1, 7, 10, 7))
	card.custom_minimum_size = Vector2(330, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	stack.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var bar := ColorRect.new()
	bar.color = accent
	bar.custom_minimum_size = Vector2(4, 0)
	row.add_child(bar)
	row.add_child(main._lbl(String(data["icon"]), 18, CREAM))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var tl: Label = main._lbl(String(data["titre"]), 15, GOLD)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD
	tl.custom_minimum_size = Vector2(230, 0)
	v.add_child(tl)
	var tx: Control = main._wrap(String(data["texte"]), 12, CREAM, 230)
	tx.visible = String(data["texte"]) != ""
	v.add_child(tx)
	var entry := {"node": card, "t": 0.0, "sticky": kind == "alerte", "group": String(data["group"]), "n": 1, "title": tl, "text": tx}
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 4)
	row.add_child(side)
	var close: Button = main._btn("×", func(): _dismiss(entry), 11)
	close.flat = true
	side.add_child(close)
	if String(data["label"]) != "" and (data["action"] as Callable).is_valid():
		var act: Callable = data["action"]
		side.add_child(main._btn(String(data["label"]), func(): _act(entry, act), 11))
	shown.append(entry)
	main.play_sfx("chime", -14.0)


func _act(entry: Dictionary, act: Callable) -> void:
	_dismiss(entry)
	act.call()


func _dismiss(entry: Dictionary) -> void:
	if is_instance_valid(entry["node"]):
		(entry["node"] as Node).queue_free()
	shown.erase(entry)
	if not pending.is_empty():
		_show(pending.pop_front())


func _process(delta: float) -> void:
	for s in shown.duplicate():
		if not is_instance_valid(s["node"]):
			shown.erase(s)
			continue
		if bool(s["sticky"]):
			continue
		s["t"] = float(s["t"]) + delta
		if float(s["t"]) > LIFE:
			_dismiss(s)
	if not bool(main.booting) and not bool(main.in_title):
		var hr := int(float(main.game_min) / 60.0)
		if hr != last_hour:
			last_hour = hr
			_watch()
	if stack != null:
		stack.visible = not bool(main.in_title)
		if bell != null:
			bell.get_parent().visible = not bool(main.in_title) and not history.is_empty()


## les menaces surveillées toutes les heures de jeu : une carte rouge quand le seuil est franchi,
## qui s'efface d'elle-même quand le danger retombe nettement (hystérésis pour éviter le clignotement)
func _watch() -> void:
	var emp = main.empire
	if emp == null:
		return
	var heat: float = float(main.heat)
	var prot: bool = bool(main.police_prot())
	_threshold("police", heat >= 70.0 and not prot, heat < 60.0 or prot, "alerte", "🚓", "Pression policière trop élevée",
		"La police est à %d : un pot-de-vin ou une protection, sinon c'est la descente." % int(heat), "Réseau", func(): emp.open("reseau"))
	var ev: float = float(emp.evidence)
	var fed: bool = bool(emp.fed_active) and emp.trial.is_empty()
	_threshold("fbi", fed and ev >= 70.0, not fed or ev < 60.0, "alerte", "🕴", "Le FBI se rapproche",
		"Dossier fédéral à %d / 100 : blanchis, détruis des preuves ou lance une campagne de presse." % int(ev), "Fédéraux", func(): emp.open("menaces"))
	if main.mnr != null:
		var fl: float = float(main.mnr.fisc_level())
		_threshold("fisc", fl >= 0.7, fl < 0.5, "alerte", "🧾", "Le fisc s'intéresse à toi",
			"Soupçons du fisc à %d %% (retraits bancaires) : une descente peut tomber à tout moment." % int(fl * 100.0), "Coffre", func(): emp.open("manoir"))
	for r in emp._alive_rivals():
		var rc: float = float(emp.rivals[r].get("rancune", 0.0))
		var known: bool = bool(emp.rival_known(r))
		_threshold("vendetta_" + String(r), known and rc >= 55.0, rc < 45.0, "alerte", "🔫", "Risque d'attaque : %s" % String(E.RIVALS[r]["nom"]),
			"%s prépare une vendetta (rancune %d %%). Renforce tes quartiers ou négocie." % [String(emp.boss_of(r)), int(rc)], "Diplomatie", func(): emp.open("diplomatie"))


func _threshold(key: String, on: bool, off: bool, kind: String, icon: String, titre: String, texte: String, label: String, action: Callable) -> void:
	if on and not raised.has(key):
		raised[key] = true
		notify(kind, icon, titre, texte, label, action, "seuil_" + key)
	elif off and raised.has(key):
		raised.erase(key)
		clear_group("seuil_" + key)


## retire de l'écran (et de la file) les cartes d'un groupe : le danger est passé
func clear_group(group: String) -> void:
	for p in pending.duplicate():
		if String(p["group"]) == group:
			pending.erase(p)
	for s in shown.duplicate():
		if String(s["group"]) == group:
			_dismiss(s)


func _bell_text() -> void:
	if bell != null:
		bell.text = "🔔 %d" % unread if unread > 0 else "🔔"


func toggle_history() -> void:
	hist_panel.visible = not hist_panel.visible
	if hist_panel.visible:
		unread = 0
		_bell_text()
		_fill_history()


func _fill_history() -> void:
	for ch in hist_box.get_children():
		ch.queue_free()
	var last_date := ""
	for h in history:
		if String(h["date"]) != last_date:
			last_date = String(h["date"])
			hist_box.add_child(main._lbl(last_date.to_upper(), 11, MUTED))
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		hist_box.add_child(r)
		r.add_child(main._lbl(String(h["icon"]), 13, CREAM))
		var l: Control = main._wrap("%s%s" % [h["titre"], (" — " + String(h["texte"])) if String(h["texte"]) != "" else ""], 12, KINDS.get(String(h["kind"]), CREAM).lerp(CREAM, 0.55), 250)
		r.add_child(l)
		r.add_child(main._lbl("%d h" % int(h["h"]), 11, MUTED))


func save_data() -> Dictionary:
	return {"hist": history}


func load_data(d: Dictionary) -> void:
	history = []
	for h in d.get("hist", []):
		if typeof(h) == TYPE_DICTIONARY and h.has("titre"):
			history.append(h)
	unread = 0
	_bell_text()
