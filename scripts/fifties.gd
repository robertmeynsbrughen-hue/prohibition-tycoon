extends Node
## Les années 50 (1946-1959) dans la même partie : les affaires d'après-guerre et les grands événements de la décennie.

const F := preload("res://scripts/data_50s.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)
const START := [1946, 1, 1]

var main
var emp
var owned := {}                # activité -> true
var seen: Array = []           # événements déjà passés
var kefauver_until := 0        # journée de jeu jusqu'à laquelle la commission Kefauver enquête
var apalachin := false         # après Apalachin, le FBI s'intéresse enfin à la Mafia
var rock := false
var cuba_lost := false
var today := 0.0
var last_txt := ""


func setup(m, e) -> void:
	main = m
	emp = e


func _d(a: Array) -> bool:
	return main._after(int(a[0]), int(a[1]), int(a[2]))


func on() -> bool:
	return _d(START)


func price(id: String) -> float:
	return float(F.ACTIVITIES[id]["jour"]) * 12.0


func available(id: String) -> bool:
	var d: Dictionary = F.ACTIVITIES[id]
	if not on():
		return false
	if d.has("annee") and not _d(d["annee"]):
		return false
	if d.has("fin") and _d(d["fin"]):
		return false
	if id == "havana" and cuba_lost:
		return false
	return true


func daily(id: String) -> float:
	var d: Dictionary = F.ACTIVITIES[id]
	var g := float(d["jour"])
	if id == "juke_vending" and rock:
		g *= 1.6
	if main.day < kefauver_until and not bool(d.get("legal", false)):
		g *= 0.8
	return g


func buy(id: String) -> void:
	var legal := bool(F.ACTIVITIES[id].get("legal", false))
	if owned.has(id) or not available(id) or (main.money if legal else main.dirty_cash()) < price(id):
		return
	if legal:
		main.money -= price(id)
	else:
		main.pay_dirty(price(id))
	owned[id] = true
	main.xp_gain("investissement")
	main.play_sfx("cash", -6.0)
	var d: Dictionary = F.ACTIVITIES[id]
	main.show_banner("Nouvelle affaire : %s (+%s par jour)." % [d["nom"], main._usd(daily(id))])
	if String(d.get("commission", "")) == "contre" and main.dyn != null and String(main.dyn.commission) == "membre" and not bool(main.dyn.chef):
		main.dyn.strikes = int(main.dyn.strikes) + 1
		main.headline("LA COMMISSION DÉSAPPROUVE", "Les autres familles n'aiment pas la drogue : elle attire les fédéraux sur tout le monde. Un avertissement est inscrit à ton nom.")
	emp.refresh()


func sell(id: String) -> void:
	if not owned.has(id):
		return
	owned.erase(id)
	var back := price(id) * 0.4
	main.money += back
	main.show_banner("Affaire revendue : +%s." % main._usd(back))
	emp.refresh()


# ------------------------------------------------------------------ la journée

func on_day() -> String:
	_events()
	today = 0.0
	if owned.is_empty():
		last_txt = ""
		return ""
	var dirty := 0.0
	var clean := 0.0
	for id in owned.keys():
		if not available(id):
			continue
		var d: Dictionary = F.ACTIVITIES[id]
		var g := daily(id) * randf_range(0.8, 1.2)
		if bool(d.get("legal", false)):
			clean += g
		else:
			dirty += g
		main.heat = minf(100.0, float(main.heat) + float(d["heat"]) * float(main.heat_mult()))
		var ev := float(d["fbi"]) * (1.6 if apalachin else 1.0) * (1.5 if main.day < kefauver_until else 1.0)
		if ev > 0.0:
			emp.evidence = minf(100.0, float(emp.evidence) + ev * float(main.traf.evidence_mult()))
	today = dirty + clean
	if today > 0.0:
		main.money += today
		main.book("annees50", today)
	if dirty > 0.0:
		emp.dirty_income(dirty)
	last_txt = "affaires des années 50 %s" % main._usd(today) if today > 0.0 else ""
	return last_txt


func _events() -> void:
	for ev in F.EVENTS:
		var id := String(ev["id"])
		if seen.has(id) or not _d(ev["date"]):
			continue
		seen.append(id)
		var dt: Array = ev["date"]
		# un événement passé depuis longtemps (saut d'année) s'applique sans gros titre
		var recent: bool = int(main.cal_days) - int(main.days_from_date(int(dt[0]), int(dt[1]), int(dt[2]))) < 120
		var extra := ""
		match id:
			"kefauver":
				kefauver_until = int(main.day) + 10
				main.heat = minf(100.0, float(main.heat) + 10.0)
				extra = "\n\nPendant un an : revenus illégaux des années 50 −20 %, preuves fédérales ×1,5."
			"kefauver_tv":
				main.heat = minf(100.0, float(main.heat) + 10.0)
				emp.evidence = minf(100.0, float(emp.evidence) + 5.0)
			"rock":
				rock = true
				extra = "\n\nJuke-box et distributeurs : revenus +60 %."
			"mcclellan":
				if owned.has("teamsters"):
					emp.evidence = minf(100.0, float(emp.evidence) + 15.0)
					extra = "\n\nTon emprise sur le fonds des camionneurs t'expose : +15 de preuves."
			"apalachin":
				apalachin = true
				emp.evidence = minf(100.0, float(emp.evidence) + (20.0 if main.dyn != null and String(main.dyn.commission) == "membre" else 8.0))
				extra = "\n\nDésormais, chaque affaire attire 60 % de preuves en plus."
			"cuba":
				cuba_lost = true
				if owned.has("havana"):
					owned.erase("havana")
					extra = "\n\nTon hôtel-casino de La Havane est perdu."
				if emp.city_open("havane"):
					emp.lose_city("havane")
					extra += "\n\nTous tes quartiers de La Havane sont perdus : les barbudos ont fermé les casinos."
		if recent:
			main.headline(String(ev["titre"]).to_upper(), String(ev["texte"]) + extra)


# ------------------------------------------------------------------ l'onglet (dans « Trafics »)

func tab(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Les affaires des années 50 (dès 1946)", 18, GOLD))
	if not on():
		c.add_child(main._wrap("Après la guerre, l'Amérique change : Las Vegas, La Havane, les juke-box, les syndicats, la télévision… Ces affaires ouvriront en 1946.", 12, MUTED))
		return
	var notes := []
	if main.day < kefauver_until:
		notes.append("la commission Kefauver enquête")
	if apalachin:
		notes.append("le FBI traque la Mafia depuis Apalachin")
	if rock:
		notes.append("le rock'n'roll fait tourner les juke-box")
	c.add_child(main._wrap("Hier : %s.%s" % [main._usd(today), ("  " + ", ".join(notes).capitalize() + ".") if not notes.is_empty() else ""], 12, MUTED))
	for id in F.ACTIVITIES:
		var aid: String = id
		var d: Dictionary = F.ACTIVITIES[id]
		if not owned.has(id) and not available(id) and not main.empire.show_all():
			continue                               # menu simplifié : pas encore ouverte, ou terminée
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		var col := CREAM
		if owned.has(id):
			col = GREEN
		r.add_child(_fixed(main._lbl(("✓ " if owned.has(id) else "") + String(d["nom"]), 14, col), 330))
		var tags := "+%s/j" % main._usd(daily(id))
		if bool(d.get("legal", false)):
			tags += " · légal"
		else:
			tags += " · pression %s · preuves %s" % [str(d["heat"]), str(d["fbi"])]
		r.add_child(_fixed(main._lbl(tags, 12, MUTED), 260))
		if owned.has(id):
			r.add_child(main._btn("Revendre · +%s" % main._usd(price(id) * 0.4), func(): sell(aid), 12))
		elif not available(id):
			var why := "fermé"
			if d.has("annee") and not _d(d["annee"]):
				why = "🔒 dès %d" % int(d["annee"][0])
			r.add_child(main._lbl(why, 12, MUTED))
		else:
			var lg := bool(d.get("legal", false))
			var b = main._btn("Investir · %s %s" % [main._usd(price(id)), "(propre)" if lg else "(sale)"], func(): buy(aid), 12)
			b.disabled = (main.money if lg else main.dirty_cash()) < price(id)
			r.add_child(b)
		c.add_child(r)
		c.add_child(main._wrap("      " + String(d["info"]), 11, MUTED))


func _fixed(n: Control, w: float) -> Control:
	n.custom_minimum_size.x = w
	return n


func save_data() -> Dictionary:
	return {"owned": owned.keys(), "seen": seen, "kef": kefauver_until, "apa": apalachin, "rock": rock, "cuba": cuba_lost}


func load_data(d: Dictionary) -> void:
	owned = {}
	for k in d.get("owned", []):
		if F.ACTIVITIES.has(String(k)):
			owned[String(k)] = true
	seen = []
	for e in d.get("seen", []):
		seen.append(String(e))
	kefauver_until = int(d.get("kef", 0))
	apalachin = bool(d.get("apa", false))
	rock = bool(d.get("rock", false))
	cuba_lost = bool(d.get("cuba", false))
