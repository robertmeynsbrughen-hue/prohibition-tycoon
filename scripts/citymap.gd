extends Node
## La carte d'une ville dans la fenêtre Famille : fond géographique « années 30 » dessiné en vectoriel (rues, parcs,
## eau, voies ferrées, repères), bateaux et trains animés, et quartiers aux contours irréguliers (frontières partagées).

const E := preload("res://scripts/empire_data.gd")
const MW := 880.0
const MH := 515.0
const W := Color(0.122, 0.227, 0.322)
const W2 := Color(0.169, 0.29, 0.4)
const LAND := Color(0.169, 0.149, 0.118)
const PARK := Color(0.204, 0.278, 0.165)
const TREE := Color(0.29, 0.388, 0.212)
const AV := Color(0.29, 0.255, 0.2)
const RAIL := Color(0.42, 0.357, 0.25)
const LBL := Color(0.85, 0.776, 0.576)
const WL := Color(0.61, 0.75, 0.87)
const GRN := Color(0.74, 0.83, 0.6)
const HL := Color(0.88, 0.78, 0.6)
const GOLD := Color(1.0, 0.88, 0.54)

var emp
var main
var city := ""
var polys := {}                 # quartier -> PackedVector2Array
var centers := {}
var hover := ""
var base: Control
var anim: Control
var dist: Control
var font: Font
var geo: Array = []
var pcache := {}


static func _seed(t: String) -> int:
	var h := 7
	for ch in t:
		h = (h * 31 + ch.unicode_at(0)) % 100000
	return h


static func _rnd(st: Array) -> float:
	st[0] = (int(st[0]) * 1664525 + 1013904223) % 4294967296
	return float(st[0]) / 4294967296.0


func setup(parent: Control, e, m, c: String) -> void:
	emp = e
	main = m
	city = c
	font = main.ui_font if main.ui_font != null else ThemeDB.fallback_font
	geo = _geo(c)
	if c == "chicago" and main.eur != null and bool(main.eur.clipper):
		geo.append(["plane", "M880 120 L620 160 L300 120 L0 60", 16.0])
	_make_polys()
	base = Control.new()
	base.custom_minimum_size = Vector2(MW, MH)
	base.size = Vector2(MW, MH)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.clip_contents = true
	parent.add_child(base)
	base.draw.connect(_draw_base)
	anim = Control.new()
	anim.size = Vector2(MW, MH)
	anim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(anim)
	anim.draw.connect(_draw_anim)
	dist = Control.new()
	dist.size = Vector2(MW, MH)
	dist.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(dist)
	dist.draw.connect(_draw_dist)
	dist.gui_input.connect(_on_map_input)
	dist.mouse_exited.connect(_unhover)
	var tm := Timer.new()
	tm.wait_time = 0.05
	tm.autostart = true
	add_child(tm)
	tm.timeout.connect(anim.queue_redraw)


# ================================================================== QUARTIERS

func _make_polys() -> void:
	var rows := 4 if city == "chicago" else 3
	var xs := [0.0, 197.0, 399.0, 601.0, 798.0]
	var ys: Array = [0.0, 126.0, 257.0, 388.0, 514.0] if rows == 4 else [0.0, 150.0, 305.0, 455.0]
	var st := [_seed(city)]
	var vv := {}
	var ed := {}
	var cells := {}
	for k in E.DISTRICTS:
		if String(E.DISTRICTS[k].get("ville", "chicago")) != city:
			continue
		var rc: Array = E.DISTRICTS[k]["rect"]
		var i := clampi(int(round(float(rc[0]) / 202.0)), 0, 3)
		var j := clampi(int(round(float(rc[1]) / (131.0 if rows == 4 else 155.0))), 0, rows - 1)
		cells[j * 4 + i] = k
	var order: Array = cells.keys()
	order.sort()
	for idx in order:
		var k2: String = cells[idx]
		var i2: int = int(idx) % 4
		var j2: int = int(idx) / 4
		var cs := [Vector2i(i2, j2), Vector2i(i2 + 1, j2), Vector2i(i2 + 1, j2 + 1), Vector2i(i2, j2 + 1)]
		var pts := PackedVector2Array()
		for q in 4:
			pts.append(_vtx(vv, st, cs[q], xs, ys, rows))
			for p in _edge(ed, vv, st, cs[q], cs[(q + 1) % 4], xs, ys, rows):
				pts.append(p)
		polys[k2] = pts
		var cc := Vector2.ZERO
		for p2 in pts:
			cc += p2
		centers[k2] = cc / float(pts.size())


func _vtx(vv: Dictionary, st: Array, v: Vector2i, xs: Array, ys: Array, rows: int) -> Vector2:
	if not vv.has(v):
		var ex := v.x == 0 or v.x == 4
		var ey := v.y == 0 or v.y == rows
		var dx := 0.0 if ex else (_rnd(st) - 0.5) * 50.0
		var dy := 0.0 if ey else (_rnd(st) - 0.5) * 40.0
		vv[v] = Vector2(float(xs[v.x]) + dx, float(ys[v.y]) + dy)
	return vv[v]


func _edge(ed: Dictionary, vv: Dictionary, st: Array, a: Vector2i, b: Vector2i, xs: Array, ys: Array, rows: int) -> Array:
	var key := "%d,%d|%d,%d" % [a.x, a.y, b.x, b.y]
	var key2 := "%d,%d|%d,%d" % [b.x, b.y, a.x, a.y]
	if ed.has(key):
		return ed[key]
	if ed.has(key2):
		var rev: Array = (ed[key2] as Array).duplicate()
		rev.reverse()
		return rev
	var pa := _vtx(vv, st, a, xs, ys, rows)
	var pb := _vtx(vv, st, b, xs, ys, rows)
	var border := (a.x == b.x and (a.x == 0 or a.x == 4)) or (a.y == b.y and (a.y == 0 or a.y == rows))
	var out: Array = []
	for t in [0.33, 0.66]:
		var d := pb - pa
		var n := Vector2(-d.y, d.x).normalized()
		var jit := 0.0 if border else (_rnd(st) - 0.5) * 26.0
		out.append(pa + d * float(t) + n * jit)
	ed[key] = out
	return out


func _owner_info(k: String) -> Array:
	var o: String = emp.districts[k]["owner"]
	var col: Color = emp.owner_col(o)
	var nm: String = emp.owner_name(o) if o != "neutre" else "Indépendant"
	return [nm, col]


func _extra(k: String) -> String:
	var dd: Dictionary = E.DISTRICTS[k]
	var o: String = emp.districts[k]["owner"]
	var bits: Array = ["$".repeat(int(dd["richesse"])) + " · " + "★".repeat(int(dd["police"]))]
	if emp.has_bar(k):
		bits.append("bar légal" if emp.is_legal_bar(k) else "speakeasy")
	if o != "joueur" and o != "neutre":
		bits.append("%d en garnison" % int(emp.districts[k]["defense"]))
	elif o == "joueur" and emp.men_at(k).size() > 0:
		bits.append("%d hommes" % emp.men_at(k).size())
	if k == E.HOME:
		bits.append("JOE'S")
	elif emp.is_home(k):
		bits.append("TA BASE")
	match String(dd.get("bonus", "")):
		"whisky":
			bits.append("⚓ whisky")
		"rhum":
			bits.append("⚓ rhum")
		"blanchiment":
			bits.append("$ blanchiment")
	return " · ".join(bits)


func _draw_dist() -> void:
	for k in polys:
		var pts: PackedVector2Array = polys[k]
		var info := _owner_info(k)
		var col: Color = info[1]
		var a := 0.42 if k == hover else (0.32 if k == emp.sel else 0.22)
		dist.draw_colored_polygon(pts, Color(col.r, col.g, col.b, a))
		var ring := pts.duplicate()
		ring.append(pts[0])
		if k == emp.sel:
			dist.draw_polyline(ring, Color(0, 0, 0, 0.6), 7.0, true)
			dist.draw_polyline(ring, GOLD, 4.0, true)
		else:
			dist.draw_polyline(ring, col.lightened(0.15), 2.2, true)
	for k2 in polys:
		var c: Vector2 = centers[k2]
		var info2 := _owner_info(k2)
		var nm: String = E.DISTRICTS[k2]["nom"]
		var ex := _extra(k2)
		var w := maxf(font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, font.get_string_size(ex, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x) + 16.0
		w = minf(w, 186.0)
		dist.draw_rect(Rect2(c.x - w / 2.0, c.y - 20.0, w, 46.0), Color(0.06, 0.055, 0.045, 0.78))
		dist.draw_string(font, Vector2(c.x - w / 2.0, c.y - 4.0), nm, HORIZONTAL_ALIGNMENT_CENTER, w, 14, Color(0.95, 0.9, 0.77))
		dist.draw_string(font, Vector2(c.x - w / 2.0, c.y + 10.0), String(info2[0]), HORIZONTAL_ALIGNMENT_CENTER, w, 11, (info2[1] as Color).lightened(0.25))
		dist.draw_string(font, Vector2(c.x - w / 2.0, c.y + 22.0), ex, HORIZONTAL_ALIGNMENT_CENTER, w, 10, LBL)


func _hit(p: Vector2) -> String:
	for k in polys:
		if Geometry2D.is_point_in_polygon(p, polys[k]):
			return k
	return ""


func _on_map_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		var h := _hit((ev as InputEventMouseMotion).position)
		if h != hover:
			hover = h
			dist.queue_redraw()
	elif ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var k := _hit(mb.position)
			if k != "":
				emp._select(k)


func _unhover() -> void:
	hover = ""
	if dist != null and is_instance_valid(dist):
		dist.queue_redraw()


# ================================================================== LE FOND DE CARTE

func _pp(d: String) -> PackedVector2Array:
	if not pcache.has(d):
		pcache[d] = _path(d)
	return pcache[d]


static func _path(d: String) -> PackedVector2Array:
	# chemins au format SVG simplifié : M, L, C (absolus) et Z
	var re := RegEx.new()
	re.compile("[MLCZ]|-?\\d+(\\.\\d+)?")
	var toks: Array = []
	for m in re.search_all(d):
		toks.append(m.get_string())
	var out := PackedVector2Array()
	var i := 0
	var cmd := "M"
	var cur := Vector2.ZERO
	while i < toks.size():
		var t: String = toks[i]
		if t in ["M", "L", "C", "Z"]:
			cmd = t
			i += 1
			if t == "Z" and out.size() > 0:
				out.append(out[0])
			continue
		if cmd == "C":
			if i + 5 >= toks.size():
				break
			var c1 := Vector2(float(toks[i]), float(toks[i + 1]))
			var c2 := Vector2(float(toks[i + 2]), float(toks[i + 3]))
			var p := Vector2(float(toks[i + 4]), float(toks[i + 5]))
			for s in range(1, 13):
				var u := s / 12.0
				out.append(cur.bezier_interpolate(c1, c2, p, u))
			cur = p
			i += 6
		else:
			if i + 1 >= toks.size():
				break
			cur = Vector2(float(toks[i]), float(toks[i + 1]))
			out.append(cur)
			i += 2
	return out


func _geo(c: String) -> Array:
	var stock := Color(0.29, 0.227, 0.165)
	var red := Color(0.54, 0.17, 0.13)
	var dark := Color(0.16, 0.16, 0.16)
	var cream := Color(0.85, 0.8, 0.7)
	match c:
		"chicago":
			return [["blocks", 0, 790, 0, 515, 22], ["stroke", "M0 60 L430 250", AV, 4], ["stroke", "M0 330 L585 250", AV, 4], ["stroke", "M400 0 L400 515", AV, 3], ["stroke", "M0 255 L790 255", AV, 3],
				["park", 690, 6, 92, 120, 40], ["park", 700, 262, 82, 70, 26], ["park", 90, 40, 60, 46, 16], ["park", 640, 430, 60, 50, 16],
				["poly", "M786 0 L792 515 L880 515 L880 0 Z", W], ["stroke", "M792 249 L870 247", Color(0.43, 0.38, 0.31), 7], ["rect", 796, 330, 34, 70, PARK],
				["stroke", "M792 252 C700 250 640 255 590 252 C520 250 470 210 430 150 C400 105 360 60 330 0", W, 10],
				["stroke", "M590 252 C540 290 470 320 400 330 C330 340 260 330 180 360 C120 380 60 400 0 405", W, 10],
				["rect", 40, 350, 120, 60, stock], ["label", 100, 384, "Union Stock Yards", HL, 11, 0],
				["rail", "M0 300 L640 300 L640 515"], ["rail", "M560 0 L640 300"],
				["waves", 800, 875, 0, 515, 30], ["boat", "M870 40 L820 200 L860 420 L870 40", 22.0, red], ["boat", "M590 252 C520 250 470 210 430 150 C400 105 360 60 330 0", 18.0, dark], ["train", "M0 300 L640 300 L640 515", 14.0],
				["label", 838, 170, "LAC MICHIGAN", WL, 14, 90], ["label", 838, 240, "Municipal Pier", HL, 10, 0], ["label", 813, 365, "Northerly Island", HL, 9, 90], ["label", 736, 70, "Lincoln Park", GRN, 11, 0], ["label", 741, 298, "Grant Park", GRN, 10, 0]]
		"newyork":
			return [["blocks", 0, 880, 0, 455, 18], ["stroke", "M120 0 L430 455", AV, 4], ["stroke", "M0 230 L600 230", AV, 3], ["park", 150, 30, 170, 80, 60],
				["poly", "M0 0 L60 0 C40 120 50 260 30 380 C25 420 60 455 110 470 L0 470 Z", W],
				["poly", "M600 0 C580 90 610 170 590 250 C575 320 560 380 520 470 L560 470 C610 380 630 300 640 230 C650 150 640 80 660 0 Z", W],
				["poly", "M790 0 L810 0 L815 455 L795 455 Z", W], ["poly", "M0 455 L880 455 L880 515 L0 515 Z", W],
				["stroke", "M520 300 L650 290", Color(0.54, 0.49, 0.4), 3], ["label", 585, 284, "Brooklyn Bridge", HL, 10, 0], ["rect", 40, 490, 6, 14, Color(0.37, 0.54, 0.45)], ["label", 80, 503, "Liberty", WL, 10, 0],
				["rail", "M320 0 L320 230 L240 455"], ["waves", 0, 880, 460, 512, 40], ["waves", 4, 50, 0, 440, 14],
				["boat", "M10 440 C20 300 50 150 30 0", 20.0, red], ["boat", "M0 480 L880 495", 26.0, dark], ["boat", "M620 0 C600 150 600 300 540 470", 24.0, cream], ["train", "M320 0 L320 230 L240 455", 12.0],
				["label", 235, 72, "Central Park", GRN, 12, 0], ["label", 22, 200, "HUDSON", WL, 13, 90], ["label", 615, 180, "EAST RIVER", WL, 12, 80], ["label", 400, 490, "UPPER BAY · le port de New York", WL, 14, 0]]
		"nola":
			return [["blocks", 0, 880, 40, 470, 20], ["stroke", "M0 330 C200 300 400 330 600 300 C700 285 800 300 880 280", AV, 4], ["park", 80, 70, 90, 70, 30], ["park", 420, 90, 80, 60, 30],
				["poly", "M0 0 L880 0 L880 40 C700 55 500 30 300 50 C180 60 80 40 0 55 Z", W],
				["poly", "M0 470 C120 400 260 380 380 420 C470 450 520 380 600 360 C700 335 780 380 880 350 L880 515 L0 515 Z", W],
				["rail", "M60 60 L60 330 L880 330"], ["waves", 0, 880, 2, 40, 30], ["waves", 0, 880, 440, 512, 30],
				["boat", "M0 495 C200 430 380 440 520 410 C650 370 760 390 880 370", 25.0, cream], ["boat", "M880 20 L0 25", 30.0, red], ["train", "M60 60 L60 330 L880 330", 15.0],
				["label", 125, 108, "City Park", GRN, 11, 0], ["label", 460, 125, "Audubon", GRN, 11, 0], ["label", 420, 26, "LAC PONTCHARTRAIN", WL, 14, 0], ["label", 600, 470, "LE MISSISSIPPI", WL, 14, 0]]
		"detroit":
			return [["blocks", 0, 880, 0, 440, 20], ["stroke", "M400 440 L400 0", AV, 4], ["stroke", "M400 440 L80 0", AV, 4], ["stroke", "M400 440 L760 0", AV, 4], ["stroke", "M400 440 L0 260", AV, 4],
				["rect", 700, 160, 140, 90, Color(0.24, 0.23, 0.2)], ["rect", 720, 140, 8, 24, Color(0.16, 0.15, 0.13)], ["rect", 740, 130, 8, 34, Color(0.16, 0.15, 0.13)], ["label", 770, 212, "Usine Ford · River Rouge", HL, 10, 0],
				["poly", "M0 440 C200 420 400 455 560 430 C680 410 780 440 880 400 L880 515 L0 515 Z", W],
				["poly", "M0 492 C200 480 400 500 600 485 C700 478 800 490 880 470 L880 515 L0 515 Z", Color(0.2, 0.25, 0.165)], ["park", 610, 428, 60, 16, 12],
				["rail", "M0 120 L880 120"], ["waves", 0, 880, 445, 480, 30], ["boat", "M0 468 C300 455 600 470 880 440", 16.0, Color(0.43, 0.43, 0.43)], ["boat", "M880 450 C600 462 300 448 0 462", 21.0, dark], ["train", "M0 120 L880 120", 13.0],
				["label", 70, 507, "WINDSOR (CANADA)", GRN, 11, 0], ["label", 330, 468, "RIVIÈRE DE DETROIT", WL, 13, 0], ["label", 640, 423, "Belle Isle", GRN, 10, 0]]
		"kansas":
			return [["blocks", 0, 880, 30, 515, 20], ["stroke", "M0 200 L880 200", AV, 4], ["stroke", "M450 30 L450 515", AV, 4], ["stroke", "M120 515 L700 40", AV, 3],
				["poly", "M0 0 L880 0 L880 25 C700 45 560 15 420 35 C300 50 150 20 0 40 Z", W],
				["stroke", "M10 515 C40 400 20 300 50 200 C70 130 40 80 70 30", W, 9],
				["rect", 20, 60, 130, 70, stock], ["label", 85, 98, "Stockyards", HL, 11, 0], ["rect", 230, 190, 90, 34, Color(0.32, 0.29, 0.24)], ["label", 275, 211, "Union Station", HL, 10, 0],
				["park", 690, 380, 120, 70, 30], ["park", 440, 330, 60, 50, 16], ["rail", "M0 232 L880 212"],
				["waves", 0, 880, 2, 30, 30], ["boat", "M0 18 L880 12", 26.0, cream], ["train", "M0 232 L880 212", 13.0],
				["label", 440, 20, "LE MISSOURI", WL, 14, 0], ["label", 40, 360, "KANSAS RIVER", WL, 11, -80], ["label", 750, 418, "Swope Park", GRN, 11, 0], ["label", 520, 262, "18th & Vine · jazz", HL, 10, 0]]
		"vegas":
			return [["fill", Color(0.29, 0.235, 0.157)], ["dots", 70, Color(0.37, 0.42, 0.23)], ["blocks", 460, 620, 20, 140, 16],
				["stroke", "M560 40 L300 515", Color(0.43, 0.35, 0.23), 8], ["stroke", "M560 40 L880 300", Color(0.35, 0.29, 0.2), 4], ["rail", "M0 140 L880 60"],
				["poly", "M700 420 C760 380 840 400 880 380 L880 515 L680 515 Z", W], ["poly", "M0 515 L60 450 L110 500 L170 430 L230 515 Z", Color(0.36, 0.29, 0.21)],
				["waves", 700, 880, 420, 512, 14], ["train", "M0 140 L880 60", 12.0], ["car", "M560 40 L300 515", 9.0, red],
				["label", 330, 505, "LAS VEGAS BOULEVARD", HL, 13, 0], ["label", 540, 30, "Fremont Street", HL, 11, 0], ["label", 790, 470, "LAKE MEAD", WL, 12, 0]]
		"havane":
			return [["blocks", 0, 880, 40, 455, 18], ["park", 240, 180, 90, 60, 30], ["stroke", "M0 120 C300 100 600 110 880 90", AV, 4],
				["poly", "M0 0 L880 0 L880 30 C740 50 600 20 420 40 C260 55 120 30 0 45 Z", W],
				["poly", "M880 140 C800 170 760 230 790 300 C820 360 760 420 700 455 L880 455 Z", W],
				["stroke", "M180 40 C200 150 160 260 190 455", W, 8], ["poly", "M0 455 L880 455 L880 515 L0 515 Z", W],
				["rect", 770, 128, 12, 18, Color(0.81, 0.76, 0.63)], ["blink", 776, 124], ["label", 800, 160, "El Morro", HL, 10, 0],
				["waves", 0, 880, 2, 40, 30], ["waves", 780, 880, 160, 440, 14], ["boat", "M0 20 L880 15", 28.0, cream], ["boat", "M870 445 C780 400 800 300 820 180", 20.0, red],
				["label", 285, 215, "Parque Central", GRN, 10, 0], ["label", 300, 25, "DÉTROIT DE FLORIDE", WL, 14, 0], ["label", 760, 490, "BAIE DE LA HAVANE", WL, 13, 0]]
	return [["blocks", 0, 880, 0, 515, 20]]


func _draw_base() -> void:
	var st := [_seed(city) + 99]
	base.draw_rect(Rect2(0, 0, MW, MH), LAND)
	for op in geo:
		match String(op[0]):
			"fill":
				base.draw_rect(Rect2(0, 0, MW, MH), op[1])
			"blocks":
				var step := float(op[5])
				var x := float(op[1])
				while x < float(op[2]):
					var y := float(op[3])
					while y < float(op[4]):
						if _rnd(st) < 0.85:
							var g := (34.0 + floorf(_rnd(st) * 14.0)) / 255.0
							base.draw_rect(Rect2(x + 2, y + 2, step - 4, step - 4), Color(g + 0.04, g + 0.016, g - 0.024))
						y += step
					x += step
			"park":
				var px := float(op[1])
				var py := float(op[2])
				var pw := float(op[3])
				var ph := float(op[4])
				base.draw_rect(Rect2(px, py, pw, ph), PARK)
				for i in int(op[5]):
					base.draw_circle(Vector2(px + 4 + _rnd(st) * (pw - 8), py + 4 + _rnd(st) * (ph - 8)), 2.0 + _rnd(st) * 2.5, TREE)
			"poly":
				var pts := _path(String(op[1]))
				if pts.size() > 2 and pts[0] == pts[pts.size() - 1]:
					pts.remove_at(pts.size() - 1)
				if pts.size() > 2:
					base.draw_colored_polygon(pts, op[2])
			"stroke":
				base.draw_polyline(_pp(String(op[1])), op[2], float(op[3]), true)
			"rail":
				var rp := _pp(String(op[1]))
				base.draw_polyline(rp, RAIL, 3.0, true)
				for s in range(rp.size() - 1):
					base.draw_dashed_line(rp[s], rp[s + 1], LAND, 1.0, 3.0)
			"rect":
				base.draw_rect(Rect2(float(op[1]), float(op[2]), float(op[3]), float(op[4])), op[5])
			"dots":
				for i2 in int(op[1]):
					base.draw_circle(Vector2(_rnd(st) * MW, _rnd(st) * MH), 1.0 + _rnd(st) * 2.0, op[2])
			"label":
				var pos := Vector2(float(op[1]), float(op[2]))
				var txt := String(op[3])
				var fs := int(op[5])
				var wdt := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				base.draw_set_transform(pos, deg_to_rad(float(op[6])), Vector2.ONE)
				base.draw_string(font, Vector2(-wdt / 2.0, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, op[4])
				base.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _along(pts: PackedVector2Array, t: float) -> Array:
	# position et direction à la fraction t d'un chemin
	var total := 0.0
	for i in range(pts.size() - 1):
		total += pts[i].distance_to(pts[i + 1])
	var target := t * total
	for i2 in range(pts.size() - 1):
		var seg := pts[i2].distance_to(pts[i2 + 1])
		if target <= seg and seg > 0.0:
			return [pts[i2].lerp(pts[i2 + 1], target / seg), (pts[i2 + 1] - pts[i2]).angle()]
		target -= seg
	return [pts[pts.size() - 1], 0.0]


func _draw_anim() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var st := [_seed(city) + 7]
	for op in geo:
		match String(op[0]):
			"waves":
				for i in int(op[5]):
					var x := float(op[1]) + _rnd(st) * (float(op[2]) - float(op[1]))
					var y := float(op[3]) + _rnd(st) * (float(op[4]) - float(op[3]))
					var ph := _rnd(st) * TAU
					var o := sin(now * 1.4 + ph) * 3.0
					var w := PackedVector2Array([Vector2(x + o, y), Vector2(x + 4 + o, y - 3), Vector2(x + 8 + o, y), Vector2(x + 12 + o, y + 3), Vector2(x + 16 + o, y)])
					anim.draw_polyline(w, W2, 1.5, true)
			"boat", "train", "car":
				var pts := _pp(String(op[1]))
				if pts.size() < 2:
					continue
				var a := _along(pts, fmod(now / float(op[2]), 1.0))
				anim.draw_set_transform(a[0], float(a[1]), Vector2.ONE)
				match String(op[0]):
					"boat":
						anim.draw_colored_polygon(PackedVector2Array([Vector2(-7, -3), Vector2(8, -3), Vector2(5, 3), Vector2(-5, 3)]), op[3])
						anim.draw_rect(Rect2(-2, -6, 4, 3), Color(0.85, 0.8, 0.7))
					"train":
						anim.draw_rect(Rect2(-17, -3, 10, 6), Color(0.1, 0.09, 0.07))
						anim.draw_rect(Rect2(-5, -3, 10, 6), Color(0.42, 0.18, 0.13))
						anim.draw_rect(Rect2(7, -3, 10, 6), Color(0.42, 0.18, 0.13))
					_:
						anim.draw_rect(Rect2(-6, -3, 12, 6), op[3])
				anim.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"plane":
				var pp := _pp(String(op[1]))
				var a2 := _along(pp, fmod(now / float(op[2]), 1.0))
				anim.draw_set_transform(a2[0], float(a2[1]), Vector2(1.6, 1.6))
				var sil := Color(0.92, 0.9, 0.84, 0.95)
				anim.draw_colored_polygon(PackedVector2Array([Vector2(-12, -2), Vector2(10, -2), Vector2(13, 0), Vector2(10, 2), Vector2(-12, 2)]), sil)
				anim.draw_colored_polygon(PackedVector2Array([Vector2(-2, -14), Vector2(3, -14), Vector2(2, 14), Vector2(-3, 14)]), sil)
				anim.draw_colored_polygon(PackedVector2Array([Vector2(-13, -5), Vector2(-10, -5), Vector2(-10, 5), Vector2(-13, 5)]), sil)
				anim.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"blink":
				var on := fmod(now, 2.0) < 1.0
				anim.draw_circle(Vector2(float(op[1]), float(op[2])), 4.0, Color(1.0, 0.82, 0.48, 1.0 if on else 0.25))
