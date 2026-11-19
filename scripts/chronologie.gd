extends Node
## Le fil de l'Histoire :
## - la frise des prochains événements historiques et déblocages, affichée dans le tableau de bord ;
## - des préparations facultatives avant un événement (le joueur les choisit, vérifiées le jour J) ;
## - de petits objectifs d'époque pendant qu'un acte attend sa date de fin ;
## - l'avance rapide jusqu'au prochain événement : les journées tournent pour de vrai (frais, salaires,
##   affaires, Commission, fédéraux, journaux, événements…), sans clients à l'écran. La recette du bar et de
##   l'arrière-salle est estimée sur les vraies journées récentes (85 %), matières premières déduites.

const D := preload("res://scripts/data.gd")
const F := preload("res://scripts/data_50s.gd")
const S6 := preload("res://scripts/sixties.gd")
const F4 := preload("res://scripts/forties.gd")
const TR := preload("res://scripts/trafics.gd")
const ST := preload("res://scripts/strip.gd")
const STO := preload("res://scripts/story.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const PRIMES := [300.0, 800.0, 2500.0, 10000.0, 20000.0, 50000.0, 100000.0]   # primes des actes (story.gd)
const PREP_PART := 0.05          # une préparation réussie : 5 % de la prime de l'acte
const WAIT_PART := 0.06          # un objectif d'attente : 6 % de la prime de l'acte
const MAX_PREPS := 3
const FF_MAX_DAYS := 40          # l'avance rapide s'arrête au plus tard au bout de 40 journées
const FF_TAKE := 0.85            # sans le patron derrière le comptoir, le bar fait un peu moins bien
const FF_MAT := 0.25             # part de la recette dépensée en matières premières, faute de relevé
const ICONS := {"histoire": "📰", "deblocage": "🔓", "fin": "⛔", "menace": "⚠", "acte": "🎬"}

var main
var emp
var preps: Array = []            # {key, titre, d, kind, ref, target, txt, go}
var wait_goals: Array = []       # {id, txt, kind, ref, base, target, go, ok}
var wait_act := 0
var wait_used: Array = []
var base := {}                   # une journée « réelle » moyenne : bar, salon, clients, verres, mat
var _t := 0.0

var ff_on := false
var ff_target := 0
var ff_titre := ""
var ff_days := 0
var ff_from := {}
var ff_news: Array = []
var ff_closed := 0
var ff_speed := 1.0
var ff_est := 0.0
var ff_layer: CanvasLayer
var ff_lbl: Label


func setup(m, e) -> void:
	main = m
	emp = e


func _era() -> float:
	return float(main.era_price_mult())


func _usd(x: float) -> String:
	return main._usd(x)


func _act() -> int:
	return clampi(int(main.story.act), 1, STO.LAST) if main.story != null else 1


func _prime(part: float) -> float:
	return maxf(10.0, snappedf(float(PRIMES[_act() - 1]) * part * _era(), 10.0))


func _cd(a: Array) -> int:
	return int(main.days_from_date(int(a[0]), int(a[1]), int(a[2])))


func date_txt(a: Array) -> String:
	return "%d %s %d" % [int(a[2]), String(D.MONTHS[int(a[1]) - 1]).to_lower(), int(a[0])]


# ================================================================== LA FRISE

func _prep(kind: String, target: float, txt: String, go := "", ref := "") -> Dictionary:
	return {"kind": kind, "target": target, "txt": txt, "go": go, "ref": ref}


func _add(out: Array, date: Array, titre: String, kind: String, prep := {}) -> void:
	var d := _cd(date)
	if d <= int(main.cal_days):
		return
	out.append({"key": "%d:%s" % [d, titre], "d": d, "date": date, "titre": titre, "kind": kind, "prep": prep})


func _evidence_prep() -> Dictionary:
	if bool(emp.fed_active):
		return _prep("evidence_le", 40.0, "Dossier fédéral à 40 ou moins le jour venu", "finances")
	return _prep("heat_le", 40.0, "Pression policière à 40 ou moins le jour venu")


func _price_prep(id: String, d: Dictionary, price: float, kind: String) -> Dictionary:
	# une affaire à acheter : le liquide qu'il faudra (propre pour les affaires légales, sale sinon)
	var legal := bool(d.get("legal", false))
	return _prep("cash_ge" if legal else "dirty_ge", price,
		"Avoir %s %s pour « %s »" % [_usd(price), "en caisse" if legal else "d'argent sale", String(d["nom"])], "trafics", kind + ":" + id)


func timeline() -> Array:
	var out: Array = []
	var era := 0.75                                   # tous les déblocages ci-dessous sont après l'abrogation
	# les grands événements de l'Histoire
	for i in D.HIST_EVENTS.size():
		if i in main.events_seen:
			continue
		var e: Dictionary = D.HIST_EVENTS[i]
		var dt: Array = e["date"]
		var pr := {}
		match "%d-%d-%d" % [int(dt[0]), int(dt[1]), int(dt[2])]:
			"1931-10-17":
				pr = _prep("heat_le", 50.0, "Pression policière à 50 ou moins (le procès la fera monter de 25)")
			"1933-12-5":
				pr = _prep("cash_ge", float(D.LICENSE_PRICE), "Avoir %s en caisse pour la licence de débit de boissons" % _usd(float(D.LICENSE_PRICE)))
		_add(out, dt, String(e["titre"]), "histoire", pr)
	if main.fif != null:
		for ev in F.EVENTS:
			var id := String(ev["id"])
			if main.fif.seen.has(id):
				continue
			var pr2 := {}
			match id:
				"kefauver", "kefauver_tv", "mcclellan", "apalachin":
					pr2 = _evidence_prep()
				"rock":
					pr2 = _prep("own50", 1.0, "Posséder les juke-box et distributeurs (le rock les fera rapporter ×1,6)", "trafics", "juke_vending")
			_add(out, ev["date"], String(ev["titre"]), "histoire", pr2)
	if main.s60 != null:
		for ev in S6.EVENTS:
			var id6 := String(ev["id"])
			if main.s60.seen.has(id6):
				continue
			var pr3 := {}
			match id6:
				"rfk", "valachi":
					pr3 = _evidence_prep()
				"jfk":
					var c := snappedf(5000.0 * era, 10.0)
					pr3 = _prep("dirty_ge", c, "Avoir %s d'argent sale le soir de l'élection (pour « aider » le candidat)" % _usd(c))
			_add(out, ev["date"], String(ev["titre"]), "histoire", pr3)
	# la fin de l'acte en cours
	var st = main.story
	if st != null and int(st.act) <= STO.LAST and not bool(st.sandbox) and STO.ACT_MIN_END.has(int(st.act)):
		var ad: Dictionary = st.act_data()
		var ok: bool = st._all_goals_done()
		_add(out, STO.ACT_MIN_END[int(st.act)], "%s : fin de l'acte%s" % [String(ad["titre"]).split(" — ")[0], "" if ok else " (si ses objectifs sont remplis)"], "acte")
	# les années de guerre
	var slot_c := snappedf(150.0 * era, 5.0) * 3.0
	_add(out, F4.SLOTS_START, "Machines à sous chez les commerçants (Marché noir de guerre)", "deblocage",
		_prep("dirty_ge", slot_c, "Avoir %s d'argent sale pour trois machines" % _usd(slot_c), "annees40"))
	_add(out, F4.RECEL_START, "Recel de pièces automobiles (il faut un garage)", "deblocage",
		_prep("garage", 1.0, "Posséder un garage (Commerces & usines)", "o_commerces"))
	var cart_c := snappedf(2000.0 * era, 10.0)
	_add(out, F4.BTP_START, "Entente sur les chantiers de l'armée et de la ville", "deblocage",
		_prep("dirty_ge", cart_c, "Avoir %s d'argent sale pour entrer dans l'entente" % _usd(cart_c), "annees40"))
	_add(out, F4.DRAFT_START, "Conscription : tes hommes peuvent être appelés sous les drapeaux", "menace",
		_prep("men_ge", float(emp.men.size() + 2), "Avoir %d hommes de main (la conscription en prendra)" % (emp.men.size() + 2), "f_hommes"))
	_add(out, TR.MILITARY_DATE, "Contrats de l'armée et bons de guerre", "deblocage",
		_prep("army_ready", 1.0, "Avoir l'entrepôt, un camion et %s d'argent sale pour les contrats de l'armée" % _usd(1000.0 * era), "trafics"))
	var rat_c := (900.0 + 1200.0) * era
	_add(out, TR.RATION_START, "Rationnement : faux tickets et réseau de revente", "deblocage",
		_prep("dirty_ge", rat_c, "Avoir %s d'argent sale (réseau de revente et première presse)" % _usd(rat_c), "trafics"))
	_add(out, TR.UNDERWORLD_DATE, "Opération « Underworld » : la Marine a besoin des quais", "deblocage")
	_add(out, F4.PENI_START, "Pénicilline au marché noir", "deblocage")
	_add(out, TR.SURPLUS_START, "Surplus de l'armée à revendre", "deblocage")
	_add(out, F4.BONDS_END, "Fin de la vente des bons de guerre", "fin")
	_add(out, F4.PENI_END, "Fin du marché noir de la pénicilline", "fin")
	_add(out, TR.RATION_END, "Fin du rationnement", "fin")
	_add(out, F4.JOHNSON_ACT, "Loi Johnson : les machines à sous interdites", "fin")
	# l'après-guerre et les années 50
	var cheap := 1e12
	for id in F.ACTIVITIES:
		var fd: Dictionary = F.ACTIVITIES[id]
		if not fd.has("annee"):
			cheap = minf(cheap, float(fd["jour"]) * 12.0)
		else:
			_add(out, fd["annee"], "Nouvelle affaire : %s" % fd["nom"], "deblocage", _price_prep(id, fd, float(fd["jour"]) * 12.0, "own50"))
		if fd.has("fin"):
			_add(out, fd["fin"], "Fin de l'affaire : %s" % fd["nom"], "fin")
	_add(out, [1946, 1, 1], "Les affaires d'après-guerre (juke-box, quais, drive-in…)", "deblocage",
		_prep("cash_ge", cheap, "Avoir %s en caisse pour une première affaire d'après-guerre" % _usd(cheap), "trafics"))
	_add(out, [1946, 1, 1], "Las Vegas : le chantier du Mirage d'Or", "deblocage",
		_prep("cash_ge", float(ST.STAGES[0]["prix"]), "Avoir %s pour le terrain du Strip (et Las Vegas ouverte sur la carte)" % _usd(float(ST.STAGES[0]["prix"])), "strip"))
	if main.strip != null and int(main.strip.stage) >= 1:
		for u in ST.UPGRADES:
			var ud: Dictionary = ST.UPGRADES[u]
			if not main.strip.ups.has(u):
				_add(out, [int(ud["annee"]), 1, 1], "Mirage d'Or : %s" % ud["nom"], "deblocage",
					_prep("cash_ge", float(ud["prix"]), "Avoir %s pour « %s »" % [_usd(float(ud["prix"])), ud["nom"]], "strip"))
	# les années 60
	var cheap6 := 1e12
	for id6 in S6.ACTIVITIES:
		var sd: Dictionary = S6.ACTIVITIES[id6]
		if sd.has("annee"):
			_add(out, sd["annee"], "Nouvelle affaire : %s" % sd["nom"], "deblocage", _price_prep(id6, sd, float(sd["jour"]) * 12.0, "own60"))
		else:
			cheap6 = minf(cheap6, float(sd["jour"]) * 12.0)
	_add(out, S6.START, "Les affaires des années 60 (fonds de pension, autoroutes, paris…)", "deblocage",
		_prep("cash_ge", cheap6, "Avoir %s en caisse pour une première affaire des années 60" % _usd(cheap6), "trafics"))
	out.sort_custom(func(a, b): return int(a["d"]) < int(b["d"]))
	return out


# ================================================================== LES OBJECTIFS (préparations et attente)

func value(kind: String, ref: String) -> float:
	match kind:
		"dirty_ge":
			return float(main.dirty_cash())
		"cash_ge":
			return float(main.money)
		"evidence_le":
			return float(emp.evidence)
		"heat_le":
			return float(main.heat)
		"men_ge":
			return float(emp.men.size())
		"quartiers":
			return float(emp.owned().size())
		"stat":
			return float(main.obj_stat(ref))
		"parrain":
			return float(emp.parrain)
		"garage":
			return 1.0 if main.com != null and main.com.has("garage") else 0.0
		"army_ready":
			return 1.0 if main.traf != null and (bool(main.traf.army) or (bool(main.warehouse_owned) and int(main.fleet()) > 0 and float(main.dirty_cash()) >= 1000.0 * _era())) else 0.0
		"army":
			return 1.0 if main.traf != null and bool(main.traf.army) else 0.0
		"resale":
			return 1.0 if main.traf != null and bool(main.traf.resale) else 0.0
		"press":
			return float(main.traf.press) if main.traf != null else 0.0
		"cartel":
			return 1.0 if main.f40 != null and bool(main.f40.cartel) else 0.0
		"recel":
			return float(main.f40.recel) if main.f40 != null else 0.0
		"bonds":
			return float(main.f40.bonds) if main.f40 != null else 0.0
		"slots":
			var n := 0
			if main.f40 != null:
				for k in main.f40.slots:
					n += int(main.f40.slots[k])
			return float(n)
		"own50":
			return 1.0 if main.fif != null and main.fif.owned.has(ref) else 0.0
		"own60":
			return 1.0 if main.s60 != null and main.s60.owned.has(ref) else 0.0
		"strip":
			return float(int(main.strip.stage) + (1 if bool(main.strip.building) else 0)) if main.strip != null else 0.0
		"strip_up":
			return 1.0 if main.strip != null and main.strip.ups.has(ref) else 0.0
	return 0.0


func met(g: Dictionary) -> bool:
	var kind := String(g["kind"])
	var ref := String(g.get("ref", ""))
	if ref.contains(":"):
		ref = ref.split(":")[1]
	var v := value(kind, ref)
	if kind.ends_with("_le"):
		return v <= float(g["target"])
	return v >= float(g["target"])


func has_prep(key: String) -> bool:
	for p in preps:
		if String(p["key"]) == key:
			return true
	return false


func take_prep(e: Dictionary) -> void:
	if has_prep(String(e["key"])) or preps.size() >= MAX_PREPS or (e["prep"] as Dictionary).is_empty():
		return
	var pr: Dictionary = e["prep"]
	var p := {"key": e["key"], "titre": e["titre"], "d": int(e["d"]), "kind": pr["kind"], "ref": String(pr.get("ref", "")),
		"target": float(pr["target"]), "txt": pr["txt"], "go": String(pr.get("go", ""))}
	if met(p):
		main.show_banner("Tu es déjà prêt pour « %s »." % e["titre"])
		return
	preps.append(p)
	main.show_banner("Préparation : %s (avant le %s)." % [pr["txt"], date_txt(e["date"])])
	emp.refresh()


func drop_prep(key: String) -> void:
	for p in preps.duplicate():
		if String(p["key"]) == key:
			preps.erase(p)
	emp.refresh()


func _reward(part: float, why: String) -> void:
	var r := _prime(part)
	main.money += r
	main.book("primes", r)
	emp.add_xp("investissement", 1.0)
	main.play_sfx("chime")
	main.notif("bon", "🎯", why, "Prime : +%s." % _usd(r))


func _waiting() -> bool:
	var st = main.story
	if st == null or int(st.act) > STO.LAST or bool(st.sandbox) or String(st.game_over) != "":
		return false
	return bool(st.waiting) or (st._all_goals_done() and st._too_early())


func _g(id: String, txt: String, kind: String, ref: String, add: float, go: String) -> Dictionary:
	var b := value(kind, ref)
	return {"id": id, "txt": txt, "kind": kind, "ref": ref, "base": b, "target": b + add, "go": go, "ok": false}


func _cands() -> Array:
	# [objectifs liés à l'époque, objectifs de toujours]
	var era := _era()
	var a := _act()
	var y := int(main.cal_date()[0])
	var spec: Array = []
	var gen: Array = []
	gen.append(_g("quartier", "Prendre un quartier de plus", "quartiers", "", 1.0, "carte"))
	gen.append(_g("hommes", "Recruter 2 hommes de main", "men_ge", "", 2.0, "f_hommes"))
	if a <= 3:
		gen.append(_g("verres", "Servir 150 verres de plus", "stat", "verres", 150.0, ""))
		gen.append(_g("speak", "Ouvrir un speakeasy de plus", "stat", "speakeasies", 1.0, "o_bars"))
		if a >= 2:
			gen.append(_g("facade", "Acheter une façade de blanchiment de plus", "stat", "facades", 1.0, "l_blanchi"))
	else:
		var pv := snappedf(float(PRIMES[a - 1]) * 0.3 * era, 100.0)
		gen.append(_g("parrain", "Verser %s de plus sur le compte du Parrain" % _usd(pv), "parrain", "", pv, "f_parrain"))
	# la guerre : contrats, marché noir, bons
	var tr = main.traf
	var f4 = main.f40
	if tr != null and tr.at_war() and not bool(tr.army):
		spec.append(_g("army", "Signer les contrats de l'armée (%s sale, entrepôt et camion)" % _usd(1000.0 * era), "army", "", 1.0, "trafics"))
	if tr != null and tr.rationing():
		if not bool(tr.resale):
			spec.append(_g("resale", "Monter le réseau de revente du marché noir (%s sale)" % _usd(900.0 * era), "resale", "", 1.0, "trafics"))
		if int(tr.press) < 3:
			spec.append(_g("press", "Faire tourner une presse de faux tickets de plus (%s sale)" % _usd(float(tr.press_cost())), "press", "", 1.0, "trafics"))
	if f4 != null:
		if f4.bonds_buy_on():
			spec.append(_g("bonds", "Acheter 2 bons de guerre (%s pièce)" % _usd(float(f4.bond_price())), "bonds", "", 2.0, "annees40"))
		if f4.slots_on() and not main._after(int(F4.JOHNSON_ACT[0]), int(F4.JOHNSON_ACT[1]), int(F4.JOHNSON_ACT[2])):
			spec.append(_g("slots", "Installer 2 machines à sous de plus", "slots", "", 2.0, "annees40"))
		if f4.cartel_on() and not bool(f4.cartel) and f4.cartel_ok():
			spec.append(_g("cartel", "Entrer dans l'entente sur les chantiers (%s sale)" % _usd(float(f4.cartel_cost())), "cartel", "", 1.0, "annees40"))
		if f4.recel_on() and int(f4.recel) < 2:
			spec.append(_g("recel", "Développer le recel automobile", "recel", "", 1.0, "annees40"))
	# l'après-guerre, les années 50 et 60 : les affaires encore libres, les moins chères d'abord
	var biz: Array = []
	if main.fif != null and main.fif.on():
		for id in F.ACTIVITIES:
			if main.fif.available(id) and not main.fif.owned.has(id):
				biz.append(["own50", id, F.ACTIVITIES[id]])
	if main.s60 != null and main.s60.on():
		for id6 in S6.ACTIVITIES:
			if main.s60.available(id6) and not main.s60.owned.has(id6):
				biz.append(["own60", id6, S6.ACTIVITIES[id6]])
	biz.sort_custom(func(p, q): return float(p[2]["jour"]) < float(q[2]["jour"]))
	for i in mini(3, biz.size()):
		var bd: Dictionary = biz[i][2]
		spec.append(_g(String(biz[i][0]) + ":" + String(biz[i][1]), "Ouvrir : %s (%s %s)" % [bd["nom"], _usd(float(bd["jour"]) * 12.0), "propres" if bool(bd.get("legal", false)) else "sales"],
			String(biz[i][0]), String(biz[i][1]), 1.0, "trafics"))
	var sp = main.strip
	if sp != null and sp.available() == "":
		if not sp.is_open() and not bool(sp.building) and float(sp.overrun) <= 0.0:
			spec.append(_g("strip", "Lancer la prochaine étape du Mirage d'Or (%s)" % _usd(float(sp.stage_price())), "strip", "", 1.0, "strip"))
		elif sp.is_open():
			for u in ST.UPGRADES:
				var ud: Dictionary = ST.UPGRADES[u]
				if y >= int(ud["annee"]) and not sp.ups.has(u):
					spec.append(_g("strip_up:" + u, "Ajouter au Mirage d'Or : %s (%s)" % [ud["nom"], _usd(float(ud["prix"]))], "strip_up", u, 1.0, "strip"))
					break
	return [spec, gen]


func _make_wait_goals() -> void:
	var c := _cands()
	var spec: Array = (c[0] as Array).filter(func(g): return not wait_used.has(String(g["id"])))
	var gen: Array = (c[1] as Array).filter(func(g): return not wait_used.has(String(g["id"])))
	spec.shuffle()
	gen.shuffle()
	wait_goals = []
	for g in spec:
		if wait_goals.size() >= 2:
			break
		wait_goals.append(g)
	for g2 in gen:
		if wait_goals.size() >= 3:
			break
		wait_goals.append(g2)
	for g3 in wait_goals:
		wait_used.append(String(g3["id"]))


func _goal_progress(g: Dictionary) -> String:
	var span := float(g["target"]) - float(g["base"])
	if span <= 1.0 or bool(g["ok"]):
		return ""
	var cur := clampf(value(String(g["kind"]), String(g["ref"])) - float(g["base"]), 0.0, span)
	return "  (%d / %d)" % [int(cur), int(span)]


func wait_lines() -> Array:
	if not _waiting() or wait_goals.is_empty():
		return []
	var l := ["En attendant, objectifs facultatifs (+%s chacun) :" % _usd(_prime(WAIT_PART))]
	for g in wait_goals:
		l.append(("  ✓ " if bool(g["ok"]) else "  ◦ ") + String(g["txt"]) + _goal_progress(g))
	return l


func _check() -> void:
	# les préparations se jugent le jour de l'événement
	for p in preps.duplicate():
		if int(main.cal_days) >= int(p["d"]):
			preps.erase(p)
			if met(p):
				_reward(PREP_PART, "Préparé pour « %s »" % p["titre"])
			else:
				main.notif("alerte", "⏳", "Pas prêt pour « %s »" % p["titre"], "Il manquait : %s." % String(p["txt"]).to_lower())
	if _waiting():
		if wait_act != _act():
			wait_act = _act()
			wait_used = []
			_make_wait_goals()
		for g in wait_goals:
			if not bool(g["ok"]) and met(g):
				g["ok"] = true
				_reward(WAIT_PART, "Objectif facultatif « %s »" % g["txt"])
	elif wait_act != 0 and wait_act != _act():
		wait_act = 0
		wait_goals = []
		wait_used = []


func on_day() -> String:
	# tous les objectifs d'attente remplis : une nouvelle série le lendemain
	if _waiting() and not wait_goals.is_empty():
		var all := true
		for g in wait_goals:
			all = all and bool(g["ok"])
		if all:
			_make_wait_goals()
	return ""


func _process(delta: float) -> void:
	if main == null or bool(main.in_title) or bool(main.booting):
		return
	if ff_on:
		_ff_process()
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	_check()
	_camp_button()


func _camp_button() -> void:
	if not main.ui.has("camp_ff"):
		return
	var b: Button = main.ui["camp_ff"]
	var e := next_event()
	b.visible = not ff_on and not e.is_empty()
	if b.visible:
		b.text = "⏩ Avance rapide → %s (dans %d j)" % [_short(String(e["titre"])), int(e["d"]) - int(main.cal_days)]


func _short(s: String) -> String:
	return s if s.length() <= 38 else s.left(36) + "…"


# ================================================================== LE TABLEAU DE BORD

func dash(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Prochains événements et déblocages", 18, GOLD))
	var tl := timeline()
	var cal := int(main.cal_days)
	var step := maxi(1, int(main.eff_cal_step()))
	if tl.is_empty():
		c.add_child(main._lbl("Plus rien de prévu au calendrier.", 13, MUTED))
	else:
		var r0 := HBoxContainer.new()
		r0.add_theme_constant_override("separation", 8)
		c.add_child(r0)
		var e0: Dictionary = tl[0]
		var gd := int(ceil(float(int(e0["d"]) - cal) / float(step)))
		var b0: Button = main._btn("⏩ Avance rapide jusqu'à « %s » (≈ %d journée(s)%s)" % [_short(String(e0["titre"])), gd, ", 40 au plus" if gd > FF_MAX_DAYS else ""], func(): ff_start(e0), 13)
		b0.disabled = ff_can() != ""
		b0.tooltip_text = ff_can() if ff_can() != "" else "Les journées passent sans toi : frais, salaires, affaires, menaces et journaux tournent normalement.\nRecette du bar et de l'arrière-salle estimée à %s par jour (85 %% de tes dernières vraies journées), matières premières déduites.\nArrêt dès qu'un journal ou une décision t'attend." % _usd(_est_day())
		r0.add_child(b0)
	c.add_child(main._lbl("Les préparations sont facultatives : vérifiées le jour venu, +%s chacune si tu es prêt (%d au plus à la fois)." % [_usd(_prime(PREP_PART)), MAX_PREPS], 12, MUTED))
	for i in mini(7, tl.size()):
		var e: Dictionary = tl[i]
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		c.add_child(r)
		var lb: Label = main._lbl("%s %s · dans %d j · %s" % [ICONS.get(String(e["kind"]), "•"), date_txt(e["date"]), int(e["d"]) - cal, e["titre"]], 13, RED if String(e["kind"]) in ["menace", "fin"] else CREAM)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(lb)
		var pr: Dictionary = e["prep"]
		if not pr.is_empty():
			if has_prep(String(e["key"])):
				r.add_child(main._lbl("🎯 en préparation", 12, GOLD))
			elif met(pr):
				r.add_child(main._lbl("✓ prêt", 12, GREEN))
			else:
				var bp: Button = main._btn("Se préparer", func(): take_prep(e), 12)
				bp.tooltip_text = String(pr["txt"])
				bp.disabled = preps.size() >= MAX_PREPS
				r.add_child(bp)
		if i > 0:
			var bf: Button = main._btn("⏩", func(): ff_start(e), 12)
			bf.tooltip_text = "Avance rapide jusqu'ici"
			bf.disabled = ff_can() != ""
			r.add_child(bf)
	if not preps.is_empty():
		c.add_child(main._lbl("Préparations en cours", 15, GOLD))
		for p in preps:
			var rp := HBoxContainer.new()
			rp.add_theme_constant_override("separation", 8)
			c.add_child(rp)
			var ok := met(p)
			var lp: Label = main._lbl("%s %s — avant « %s » (dans %d j)" % ["✓" if ok else "◦", p["txt"], p["titre"], int(p["d"]) - cal], 13, GREEN if ok else CREAM)
			lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rp.add_child(lp)
			var go := String(p["go"])
			if go != "":
				rp.add_child(main._btn("Y aller", func(): emp.open(go), 12))
			var k := String(p["key"])
			rp.add_child(main._btn("Abandonner", func(): drop_prep(k), 12))
	if _waiting() and not wait_goals.is_empty():
		c.add_child(main._lbl("En attendant la fin de l'acte (facultatif, +%s chacun)" % _usd(_prime(WAIT_PART)), 15, GOLD))
		for g in wait_goals:
			var rg := HBoxContainer.new()
			rg.add_theme_constant_override("separation", 8)
			c.add_child(rg)
			var lg: Label = main._lbl(("✓ " if bool(g["ok"]) else "◦ ") + String(g["txt"]) + _goal_progress(g), 13, GREEN if bool(g["ok"]) else CREAM)
			lg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rg.add_child(lg)
			var go2 := String(g["go"])
			if go2 != "" and not bool(g["ok"]):
				rg.add_child(main._btn("Y aller", func(): emp.open(go2), 12))


# ================================================================== L'AVANCE RAPIDE

func next_event() -> Dictionary:
	var tl := timeline()
	return tl[0] if not tl.is_empty() else {}


func ff_can() -> String:
	if ff_on:
		return "L'avance rapide est déjà en cours."
	if bool(main.in_title) or bool(main.booting):
		return "Pas pendant l'écran titre."
	if main.story != null and String(main.story.game_over) != "":
		return "La partie est terminée."
	if bool(main.ui["paper"].visible) or bool(main.ui["dialog"].visible):
		return "Un journal ou une décision t'attend."
	if float(main.money) < 0.0:
		return "La caisse est dans le rouge."
	return ""


func _update_base() -> void:
	var n := 0
	var s := {"bar": 0.0, "salon": 0.0, "clients": 0.0, "verres": 0.0, "mat": 0.0}
	var mat_n := 0
	var h: Array = main.finance_hist
	for i in range(h.size() - 1, -1, -1):
		var x: Dictionary = h[i]
		if bool(x.get("ff", false)):
			continue
		s["bar"] += float(x.get("bar", 0.0))
		s["salon"] += float(x.get("salon", 0.0))
		s["clients"] += float(x.get("clients", 0.0))
		s["verres"] += float(x.get("verres", 0.0))
		if x.has("mat_bar"):
			s["mat"] += float(x["mat_bar"])
			mat_n += 1
		n += 1
		if n >= 7:
			break
	if n == 0:
		return                                        # que des journées passées en avance rapide : on garde l'ancienne moyenne
	base = {"bar": s["bar"] / n, "salon": s["salon"] / n, "clients": s["clients"] / n, "verres": s["verres"] / n}
	base["mat"] = (s["mat"] / mat_n) if mat_n > 0 else float(base["bar"]) * FF_MAT


func _est_day() -> float:
	if not ff_on:
		_update_base()
	return (float(base.get("bar", 0.0)) + float(base.get("salon", 0.0))) * FF_TAKE - float(base.get("mat", 0.0)) * FF_TAKE


func ff_start(e := {}) -> void:
	if e.is_empty():
		e = next_event()
	if e.is_empty():
		main.show_banner("Plus rien de prévu au calendrier.")
		return
	var why := ff_can()
	if why != "":
		main.show_banner(why)
		return
	_update_base()
	ff_on = true
	ff_target = int(e["d"])
	ff_titre = String(e["titre"])
	ff_days = 0
	ff_news = []
	ff_closed = 0
	ff_est = 0.0
	ff_from = {"money": float(main.money), "dirty": float(main.dirty_cash()), "date": main.date_text(), "ev": float(emp.evidence), "heat": float(main.heat)}
	var sp: float = float(main.speed_mult) if float(main.speed_mult) > 0.0 else float(main.paused_speed)
	ff_speed = sp if sp > 0.0 else 1.0
	main.paused_speed = ff_speed
	main.dlg_speed = ff_speed
	main.speed_mult = 0.0
	emp.close()
	_ff_overlay()
	main.show_banner("⏩ Avance rapide jusqu'à « %s »…" % ff_titre)


func _ff_overlay() -> void:
	ff_layer = CanvasLayer.new()
	ff_layer.layer = 40
	main.add_child(ff_layer)
	var pc: PanelContainer = main._panel(ff_layer)
	pc.anchor_left = 0.5
	pc.anchor_right = 0.5
	pc.offset_top = 70
	pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	pc.add_child(h)
	ff_lbl = main._lbl("", 15, GOLD)
	h.add_child(ff_lbl)
	h.add_child(main._btn("⏹ Arrêter", func(): ff_stop("Avance rapide interrompue."), 13))


func _ff_check() -> String:
	if bool(main.ui["paper"].visible) or bool(main.ui["dialog"].visible):
		return "Un journal ou une décision demande ton attention."
	if float(main.speed_mult) > 0.0:
		return "Avance rapide interrompue."
	if main.story != null and String(main.story.game_over) != "":
		return "La partie est terminée."
	if float(main.money) < 0.0:
		return "La caisse est passée dans le rouge."
	return ""


func _ff_process() -> void:
	var t0 := Time.get_ticks_usec()
	while ff_on:
		var stop := _ff_check()
		if stop != "":
			ff_stop(stop)
			return
		var d0 := int(main.day)
		main._advance_time(60.0)
		if float(main.closed_until) > float(main.game_min):
			ff_closed += 1
		# la pression garde sa dérive naturelle (à moitié : les clients qu'on ne voit pas en ramènent un peu)
		main.heat = maxf(0.0, float(main.heat) - 60.0 * 0.03 * 0.5)
		if float(main.heat) >= 100.0 and not bool(main.licensed) and not main._patrol_busy():
			main._police_raid()
		if int(main.day) != d0:
			ff_days += 1
			if int(main.cal_days) >= ff_target:
				ff_stop("Nous y sommes : « %s »." % ff_titre)
				return
			if ff_days >= FF_MAX_DAYS:
				ff_stop("Arrêt au bout de %d journées : « %s » est encore à %d jour(s) de calendrier. Relance l'avance rapide pour continuer." % [FF_MAX_DAYS, ff_titre, ff_target - int(main.cal_days)])
				return
		if Time.get_ticks_usec() - t0 > 14000:
			break
	if ff_on and ff_lbl != null:
		ff_lbl.text = "⏩ %s · %d journée(s) · vers « %s » (dans %d j)" % [main.date_text(), ff_days, _short(ff_titre), maxi(0, ff_target - int(main.cal_days))]


## appelé par main au passage de 6 h, avant les frais : la recette estimée de la journée qui se termine
func credit_day() -> void:
	var open := clampf(1.0 - float(ff_closed) / 16.0, 0.0, 1.0)
	ff_closed = 0
	var bar := float(base.get("bar", 0.0)) * FF_TAKE * open
	var salon := float(base.get("salon", 0.0)) * FF_TAKE * open
	var mat := float(base.get("mat", 0.0)) * FF_TAKE * open
	var td: Dictionary = main.today
	if bar > 0.0:
		main.money += bar
		main.book("bar", bar)
		td["recette"] = float(td.get("recette", 0.0)) + bar
		if not bool(main.licensed):
			emp.dirty_income(bar)
	if salon > 0.0:
		main.money += salon
		main.book("salon", salon)
		td["salon"] = float(td.get("salon", 0.0)) + salon
		emp.dirty_income(salon)
	if mat > 0.0:
		main.money -= mat
		main.book("matieres", -mat)
	var nc := int(float(base.get("clients", 0.0)) * FF_TAKE * open)
	var nv := int(float(base.get("verres", 0.0)) * FF_TAKE * open)
	td["clients"] = int(td.get("clients", 0)) + nc
	td["verres"] = int(td.get("verres", 0)) + nv
	if nv > 0:
		main.stat_add("verres", nv)
	ff_est += bar + salon - mat


## le journal du matin pendant l'avance rapide : ses effets s'appliquent, on note juste le titre
func note_news(titre: String) -> void:
	ff_news.append(titre)


func ff_stop(reason: String) -> void:
	if not ff_on:
		return
	ff_on = false
	if ff_layer != null and is_instance_valid(ff_layer):
		ff_layer.queue_free()
	ff_layer = null
	ff_lbl = null
	var modal: bool = bool(main.ui["paper"].visible) or bool(main.ui["dialog"].visible)
	var by_player: bool = float(main.speed_mult) > 0.0
	if not modal and not by_player:
		main.speed_mult = 0.0
	var dm := float(main.money) - float(ff_from["money"])
	var dd := float(main.dirty_cash()) - float(ff_from["dirty"])
	var sg := func(x: float) -> String: return ("+" if x >= 0.0 else "−") + _usd(absf(x))
	var txt := "%d journée(s) : de « %s » à « %s ».\n\nCaisse : %s (dont argent sale %s).\nRecette estimée du bar et de l'arrière-salle, matières déduites : %s.\nPression policière %d → %d · dossier fédéral %d → %d." % [
		ff_days, ff_from["date"], main.date_text(), sg.call(dm), sg.call(dd), sg.call(ff_est),
		int(ff_from["heat"]), int(main.heat), int(ff_from["ev"]), int(emp.evidence)]
	if not ff_news.is_empty():
		txt += "\n\nAu journal du matin : " + " · ".join(PackedStringArray(ff_news.slice(maxi(0, ff_news.size() - 6))))
	txt += "\n\n" + reason
	if modal or by_player:
		main.show_banner("⏩ %s %d journée(s), caisse %s." % [reason, ff_days, sg.call(dm)])
	else:
		main._event_dialog("Avance rapide terminée", txt, [["Reprendre", func(): pass]])


# ================================================================== SAUVEGARDE

func save_data() -> Dictionary:
	return {"preps": preps, "wait": wait_goals, "wait_act": wait_act, "wait_used": wait_used, "base": base}


func load_data(d: Dictionary) -> void:
	preps = []
	for p in d.get("preps", []):
		if typeof(p) == TYPE_DICTIONARY and p.has("kind") and p.has("d"):
			preps.append(p)
	wait_goals = []
	for g in d.get("wait", []):
		if typeof(g) == TYPE_DICTIONARY and g.has("kind") and g.has("target"):
			wait_goals.append(g)
	wait_act = int(d.get("wait_act", 0))
	wait_used = []
	for u in d.get("wait_used", []):
		wait_used.append(String(u))
	var b = d.get("base", {})
	base = b.duplicate() if typeof(b) == TYPE_DICTIONARY else {}
