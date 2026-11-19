extends Node
## L'organigramme de la famille (parrain, bras droit, consigliere, lieutenants, caporegimes, soldats, associés),
## la vie des lieutenants (caractère, magouilles, complots) et le débauchage des lieutenants des familles rivales.

const E := preload("res://scripts/empire_data.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const TRAITS := {
	"fidele":    {"nom": "fidèle", "info": "son ambition grandit deux fois moins vite"},
	"vorace":    {"nom": "vorace", "info": "il se sert dans la caisse dès qu'il le peut"},
	"ambitieux": {"nom": "ambitieux", "info": "son ambition grandit 50 % plus vite"},
	"prudent":   {"nom": "prudent", "info": "il ne complote jamais, mais claque la porte si les fédéraux s'approchent"},
	"sanguin":   {"nom": "sanguin", "info": "rapide à la gâchette : ses crises arrivent sans prévenir"},
}
const RIVAL_ROLES := ["consigliere", "operations", "comptable", "securite", "maitre", "capo", "capo"]
const SOTTO_PAY := 15.0
const BAR_UP := {"places": [[600.0, 1500.0], "salle agrandie"], "prestige": [[500.0, 1400.0], "montée en gamme"]}   # comme empire.SPEAK_UP
const CAPO_PAY := 8.0

var main
var emp
var sotto := -1                 # id de l'homme de main nommé bras droit (sottocapo)
var sotto_amb := 15.0
var capos := {}                 # ville -> id de l'homme nommé caporegime
var budgets := {}               # ville -> budget quotidien confié au capo (argent sale d'abord)
var wallets := {}               # ville -> caisse du capo
var crews := {}                 # ville -> ids des hommes recrutés et payés par le capo
var capo_log := {}              # ville -> dernier compte rendu
var capo_buys := {}             # ville -> bouteilles achetées aux contrebandiers aujourd'hui
var capo_bars := {}             # ville -> false si le joueur gère lui-même les bars de la ville
var primes := {}                # rôle (ou "sotto") -> [jour de la dernière prime, nombre de primes rapprochées]
const BUDGET_STEPS := [0.0, 25.0, 50.0, 100.0, 200.0, 400.0, 800.0]
var rlts := {}                  # rival -> [{nom, role, loyaute, prix}] : les lieutenants des autres familles
var rlts_day := {}              # rival -> jour du prochain renouvellement
var doubles := {}               # rôle (ou "m<id>") -> rival : transfuges qui sont en réalité des taupes
var scissions := 0
var transfuges := 0
var skim_seen := 0


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func man(id: int) -> Dictionary:
	if id < 0:
		return {}
	for m in emp.men:
		if int(m["id"]) == id:
			return m
	return {}


func city_of(poste: String) -> String:
	if E.DISTRICTS.has(poste):
		return String(E.DISTRICTS[poste].get("ville", "chicago"))
	return "chicago"


func my_cities() -> Array:
	var out: Array = []
	for k in emp.owned(false):
		var c := String(E.DISTRICTS[k].get("ville", "chicago"))
		if not out.has(c):
			out.append(c)
	return out


func has_sotto() -> bool:
	return not man(sotto).is_empty()


func capo_of(c: String) -> Dictionary:
	return man(int(capos.get(c, -1)))


func role_of(id: int) -> String:
	if id == sotto:
		return "sotto"
	for c in capos:
		if int(capos[c]) == id:
			return "capo_" + String(c)
	return ""


# ================================================================== EFFETS

func racket_mult(k: String) -> float:
	var v := 1.0
	if has_sotto():
		v *= 1.05
	if not capo_of(city_of(k)).is_empty():
		v *= 1.15
	return v


func prison_racket() -> float:
	# le bras droit tient la boutique quand le boss est au pénitencier
	return 0.92 if has_sotto() else 0.75


func def_mult(k: String) -> float:
	return 1.25 if not capo_of(city_of(k)).is_empty() else 1.0


func daily_costs() -> float:
	var c := 0.0
	if has_sotto():
		c += SOTTO_PAY
	for ct in capos:
		if not capo_of(ct).is_empty():
			c += CAPO_PAY
	return c * float(main.wage_mult())


# ================================================================== NOMINATIONS

func set_sotto(id: int) -> void:
	if id == sotto:
		return
	_clear_roles(id)
	sotto = id
	sotto_amb = 15.0
	var m := man(id)
	if not m.is_empty():
		m["loyaute"] = minf(100.0, float(m["loyaute"]) + 15.0)
		main.show_banner("%s devient ton bras droit (sottocapo). Tout le monde lui baise la main… et lui obéit." % m["nom"])
	emp.refresh()


func set_capo(c: String, id: int) -> void:
	_clear_roles(id)
	if id < 0:
		capos.erase(c)
	else:
		capos[c] = id
		var m := man(id)
		if not m.is_empty():
			m["loyaute"] = minf(100.0, float(m["loyaute"]) + 10.0)
			main.show_banner("%s est nommé caporegime de %s : les soldats de la ville sont sous ses ordres." % [m["nom"], E.CITIES[c]["nom"]])
	emp.refresh()


func _clear_roles(id: int) -> void:
	if id < 0:
		return
	if sotto == id:
		sotto = -1
	for c in capos.keys():
		if int(capos[c]) == id:
			capos.erase(c)


# ================================================================== LES PRIMES

func prime_cost(role: String) -> float:
	if role == "sotto":
		return snappedf(SOTTO_PAY * float(main.wage_mult()) * 20.0, 10.0)
	if not main.pol.has_lt(role):
		return 0.0
	return snappedf(float(main.pol.lts[role]["salaire"]) * float(main.wage_mult()) * 20.0, 10.0)


func prime_factor(role: String) -> float:
	# une prime fait plaisir… la troisième en deux semaines beaucoup moins
	var h: Array = primes.get(role, [-100, 0])
	if _day() - int(h[0]) >= 15:
		return 1.0
	return 1.0 / float(int(h[1]) + 1)


func give_prime(role: String) -> void:
	var cost := prime_cost(role)
	if cost <= 0.0 or float(main.money) + float(main.dirty_cash()) < cost:
		return
	var f := prime_factor(role)
	main.pay_dirty_first(cost)
	main.book("salaires", -cost)
	var h: Array = primes.get(role, [-100, 0])
	primes[role] = [_day(), (int(h[1]) + 1) if _day() - int(h[0]) < 15 else 1]
	if role == "sotto":
		var m := man(sotto)
		if m.is_empty():
			return
		sotto_amb = maxf(0.0, sotto_amb - 25.0 * f)
		m["loyaute"] = minf(100.0, float(m["loyaute"]) + 12.0 * f)
		main.show_banner("%s empoche l'enveloppe : il se tiendra tranquille (ambition −%d)." % [m["nom"], int(25.0 * f)])
	else:
		var l: Dictionary = main.pol.lts[role]
		var tr := String(l.get("trait", ""))
		if tr == "vorace":
			f *= 0.7
		elif tr == "fidele":
			f *= 1.2
		l["ambition"] = maxf(0.0, float(l["ambition"]) - 25.0 * f)
		l["loyaute"] = minf(100.0, float(l["loyaute"]) + 12.0 * f)
		if f < 0.6:
			main.show_banner("%s prend la prime sans un mot. Il commence à trouver ça normal (effet ×%.1f)." % [l["nom"], f])
		else:
			main.show_banner("%s ouvre l'enveloppe et sourit : « Merci, patron. » (ambition −%d, loyauté +%d)" % [l["nom"], int(25.0 * f), int(12.0 * f)])
	emp.refresh()


func prime_all() -> void:
	var roles: Array = main.pol.lts.keys()
	if has_sotto():
		roles.append("sotto")
	for r in roles:
		if float(main.money) + float(main.dirty_cash()) >= prime_cost(r):
			give_prime(r)


func prime_all_cost() -> float:
	var c := 0.0
	for r in main.pol.lts:
		c += prime_cost(r)
	if has_sotto():
		c += prime_cost("sotto")
	return c


func prime_btn(role: String) -> Button:
	var cost := prime_cost(role)
	var f := prime_factor(role)
	var b: Button = main._btn_m("Prime · %s%s" % [main._usd(cost), "" if f >= 1.0 else " (×%.1f)" % f], func(): give_prime(role), 12)
	b.disabled = cost <= 0.0 or float(main.money) + float(main.dirty_cash()) < cost
	b.tooltip_text = "Une enveloppe de 20 jours de salaire (argent sale d'abord) : ambition −25, loyauté +12. Plusieurs primes en moins de 15 jours font de moins en moins d'effet. Un vorace en profite moins, un fidèle davantage."
	return b


# ================================================================== LE BUDGET DES CAPOS

func in_crew(id: int) -> bool:
	for c in crews:
		if (crews[c] as Array).has(id):
			return true
	return false


func crew_cap(c: String) -> int:
	var n := 0
	for k in emp.owned(false):
		if String(E.DISTRICTS[k].get("ville", "chicago")) == c:
			n += 1
	return mini(12, n * 2 + 1)


func city_districts(c: String) -> Array:
	var out: Array = []
	for k in emp.owned(false):
		if String(E.DISTRICTS[k].get("ville", "chicago")) == c and not emp.is_home(k):
			out.append(k)
	out.sort_custom(func(a, b): return int(E.DISTRICTS[a]["richesse"]) > int(E.DISTRICTS[b]["richesse"]))
	return out


func _toggle_bars(c: String) -> void:
	capo_bars[c] = not bool(capo_bars.get(c, true))
	emp.refresh()


func set_budget(c: String, step: int) -> void:
	var i := BUDGET_STEPS.find(float(budgets.get(c, 0.0)))
	i = clampi(i + step, 0, BUDGET_STEPS.size() - 1)
	budgets[c] = BUDGET_STEPS[i]
	emp.refresh()


# ------------------------------------------------------------------ les bars de la ville

func manages(k: String) -> bool:
	var c := city_of(k)
	return not capo_of(c).is_empty() and bool(capo_bars.get(c, true)) and float(budgets.get(c, 0.0)) > 0.0


func auto_target(k: String, sold: int, demand: int) -> Dictionary:
	# le capo commande ce qui se vend, avec une marge, réparti selon ce que l'entrepôt peut fournir
	var need: int = emp.speak_need(k)
	var total := int(ceil(maxf(float(need), float(demand)) * (1.35 if sold >= demand else 1.2)))
	var w := {}
	var sum := 0.0
	for sp in ["gin", "whisky", "rhum", "biere", "bourbon"]:
		if not main.wh_bottles.has(sp):
			continue
		var avail := float(main.wh_bottles[sp]) + float(main.verres[sp]) / 10.0 + (8.0 if sp in ["gin", "whisky"] else 1.0)
		w[sp] = avail * float(main.quality.get(sp, 1.0))
		sum += float(w[sp])
	var cible: Dictionary = emp.speak_target(k)
	for sp2 in w:
		cible[sp2] = int(round(total * float(w[sp2]) / maxf(1.0, sum)))
	return cible


func buy_bottles(c: String, n: int) -> int:
	var unit := 4.0 * float(main.era_price_mult())
	var w := float(wallets.get(c, 0.0))
	var can := mini(n, int(w / unit))
	if can <= 0:
		return 0
	wallets[c] = w - can * unit
	capo_buys[c] = int(capo_buys.get(c, 0)) + can
	return can


func _capo_bars(c: String, w: float, notes: Array) -> float:
	if not bool(capo_bars.get(c, true)):
		return w
	var bought := int(capo_buys.get(c, 0))
	if bought > 0:
		notes.append("%d bouteilles achetées aux contrebandiers" % bought)
		capo_buys[c] = 0
	# il investit le surplus de sa caisse dans les bars de sa ville (agrandir, monter en gamme)
	for k in emp.bars():
		if emp.city_of(k) != c:
			continue
		for kind in ["places", "prestige"]:
			var lv: int = emp.speak_lvl(k, kind)
			if lv >= 2:
				continue
			var cost := float(BAR_UP[kind][0][lv]) * float(main.era_price_mult())
			if w >= cost * 2.5:
				w -= cost
				emp.districts[k][kind] = lv + 1
				main.rebuild_speakeasy(k)
				notes.append("%s : %s" % [E.DISTRICTS[k]["nom"], String(BAR_UP[kind][1])])
				return w
	return w


func _capo_day(c: String) -> String:
	var capo := capo_of(c)
	if capo.is_empty():
		return ""
	var budget := float(budgets.get(c, 0.0)) * float(main.wage_mult())
	var crew: Array = crews.get(c, [])
	# les morts et les partis sortent de l'équipe
	for id in crew.duplicate():
		if man(int(id)).is_empty():
			crew.erase(id)
	crews[c] = crew
	if budget <= 0.0 and crew.is_empty():
		return ""
	var w := float(wallets.get(c, 0.0))
	if budget > 0.0:
		main.pay_dirty_first(budget)
		main.book("capos", -budget)
		w += budget
	var notes: Array = []
	# 1. la paye de son équipe
	var pay := 0.0
	for id2 in crew:
		pay += float(emp.salary(man(int(id2))))
	if w >= pay:
		w -= pay
	else:
		w = 0.0
		for id3 in crew.duplicate():
			var m := man(int(id3))
			m["loyaute"] = maxf(0.0, float(m["loyaute"]) - 8.0)
			if float(m["loyaute"]) < 25.0:
				crew.erase(id3)
				emp.men.erase(m)
				notes.append("%s part, pas payé" % m["nom"])
	# 2. il embauche tant que la caisse le permet
	var hired := 0
	while crew.size() < crew_cap(c):
		var r: Dictionary = emp._random_man()
		var cost := float(emp.signing(r))
		if w < cost + pay * 0.5:
			break
		w -= cost
		r["loyaute"] = minf(100.0, float(r["loyaute"]) + 5.0)
		emp.men.append(r)
		crew.append(int(r["id"]))
		hired += 1
	if hired > 0:
		notes.append("%d recrue(s)" % hired)
	# 3. il répartit ses hommes dans les quartiers de la ville, les plus riches d'abord
	var ks := city_districts(c)
	if not ks.is_empty():
		var free: Array = []
		for id4 in crew:
			var m2 := man(int(id4))
			var p := String(m2["poste"])
			if p == "libre" or ks.has(p) or (E.DISTRICTS.has(p) and not emp.owned(false).has(p)):
				free.append(m2)
		for i in free.size():
			free[i]["poste"] = ks[i % ks.size()]
	w = _capo_bars(c, w, notes)
	wallets[c] = minf(w, maxf(budget, 1.0) * 10.0)
	capo_log[c] = "%s : %d hommes, caisse %s%s" % [capo["nom"], crew.size(), main._usd(float(wallets[c])), (" · " + ", ".join(notes)) if not notes.is_empty() else ""]
	emp.update_guards()
	if notes.is_empty():
		return ""
	return "capo de %s : %s" % [E.CITIES[c]["nom"], ", ".join(notes)]


func _sotto_pick(idx: int, ids: Array) -> void:
	if idx <= 0:
		sotto = -1
		emp.refresh()
	else:
		set_sotto(int(ids[idx - 1]))


func _capo_pick(idx: int, c: String, ids: Array) -> void:
	set_capo(c, -1 if idx <= 0 else int(ids[idx - 1]))


# ================================================================== LA JOURNÉE

func on_day() -> String:
	var out: Array = []
	# postes vacants : morts, renvoyés, partis
	if sotto >= 0 and not has_sotto():
		sotto = -1
	for c in capos.keys():
		if capo_of(c).is_empty() or not my_cities().has(c):
			capos.erase(c)
	var cost := daily_costs()
	if cost > 0.0:
		main.pay_dirty_first(cost)
		main.book("salaires", -cost)
	for ct in capos.keys():
		var rep := _capo_day(ct)
		if rep != "":
			out.append(rep)
	for ct2 in crews.keys():
		if not capos.has(ct2):
			crews.erase(ct2)            # plus de capo : ses hommes rejoignent la famille (payés normalement)
			wallets.erase(ct2)
	_lts_life()
	_sotto_day()
	_doubles_day()
	for r in emp._alive_rivals():
		if emp.rival_known(r) and (not rlts.has(r) or _day() >= int(rlts_day.get(r, 0))):
			_gen_rival_lts(r)
	for r2 in rlts.keys():
		if not emp.rivals.has(r2) or not emp.rivals[r2]["alive"]:
			rlts.erase(r2)
	return ", ".join(out)


func _lts_life() -> void:
	# les lieutenants vieillissent dans le métier : leur loyauté glisse vers ce que leur ambition leur permet
	var pol = main.pol
	if emp.boss_in_prison():
		return
	var crisis_done := false
	for role in pol.lts.keys():
		var l: Dictionary = pol.lts[role]
		if not l.has("trait"):
			l["trait"] = TRAITS.keys()[randi() % TRAITS.size()]
		var tr := String(l["trait"])
		var grow := 0.0
		match tr:
			"fidele":
				grow = -0.3
			"ambitieux":
				grow = 0.4
		l["ambition"] = clampf(float(l["ambition"]) + grow, 0.0, 100.0)
		var target := 95.0 - float(l["ambition"]) * 0.45
		if tr == "fidele":
			target += 15.0
		l["loyaute"] = move_toward(float(l["loyaute"]), target, 0.8)
		var greed := float(l["ambition"]) - float(l["loyaute"])
		# la caisse noire
		if (tr == "vorace" and greed > 0.0) or greed > 25.0:
			var skim := maxf(0.0, float(main.money) + float(main.dirty_cash())) * randf_range(0.002, 0.008)
			if skim > 1.0:
				main.pay_dirty_first(skim)
				l["magot"] = float(l.get("magot", 0.0)) + skim
		if float(l.get("magot", 0.0)) > 500.0 and role != "comptable" and pol.has_lt("comptable") and randf() < 0.12 and not main.ui["dialog"].visible:
			_skim_found(role)
			crisis_done = true
		if tr == "prudent" and float(emp.evidence) > 70.0 and randf() < 0.08:
			main.show_banner("%s, ton %s, trouve que les fédéraux sont trop près : il prend sa retraite en Floride." % [l["nom"], String(E.LIEUTENANTS[role]["titre"]).to_lower()])
			pol.lts.erase(role)
			continue
		if tr == "sanguin" and not crisis_done and greed > 20.0 and randf() < 0.08 and not main.ui["dialog"].visible:
			pol._lt_crisis(role)
			crisis_done = true
		if not crisis_done and tr != "prudent" and greed > 45.0 and randf() < 0.1 and not main.ui["dialog"].visible:
			_plot(role)
			crisis_done = true


func _skim_found(role: String) -> void:
	var pol = main.pol
	var l: Dictionary = pol.lts[role]
	var mg := float(l.get("magot", 0.0))
	var txt: String = "Ton comptable, %s, pose un registre sur ton bureau. « Patron, il manque %s. Les chiffres ne mentent pas : c'est %s. »\n\nCaractère : %s." % [pol.lts["comptable"]["nom"], main._usd(mg), l["nom"], TRAITS[l["trait"]]["nom"]]
	main._event_dialog("Un trou dans la caisse", txt, [
		["Le faire disparaître et récupérer l'argent", func(): _skim_answer(role, 0)],
		["Exiger qu'il rembourse (loyauté −10)", func(): _skim_answer(role, 1)],
		["Fermer les yeux (il continuera)", func(): _skim_answer(role, 2)]])


func _skim_answer(role: String, ch: int) -> void:
	var pol = main.pol
	if not pol.has_lt(role):
		return
	var l: Dictionary = pol.lts[role]
	var mg := float(l.get("magot", 0.0))
	skim_seen += 1
	match ch:
		0:
			main.money += mg
			pol.lts.erase(role)
			main.heat = minf(100.0, float(main.heat) + 8.0)
			emp.evidence = minf(100.0, float(emp.evidence) + 3.0)
			for r in pol.lts:
				pol.lts[r]["loyaute"] = minf(100.0, float(pol.lts[r]["loyaute"]) + 8.0)
			main.show_banner("%s ne volera plus personne. %s reviennent dans ta caisse." % [l["nom"], main._usd(mg)])
		1:
			main.money += mg * 0.7
			l["magot"] = 0.0
			l["loyaute"] = maxf(0.0, float(l["loyaute"]) - 10.0)
			l["ambition"] = maxf(0.0, float(l["ambition"]) - 20.0)
			main.show_banner("%s rend %s en serrant les dents." % [l["nom"], main._usd(mg * 0.7)])
		_:
			l["ambition"] = minf(100.0, float(l["ambition"]) + 10.0)
	emp.refresh()


func _plot(role: String) -> void:
	# un complot se prépare : le bras droit ou le consigliere peut te prévenir
	var pol = main.pol
	var l: Dictionary = pol.lts[role]
	var who := ""
	if has_sotto() and float(man(sotto)["loyaute"]) >= 60.0:
		who = String(man(sotto)["nom"]) + ", ton bras droit,"
	elif pol.has_lt("consigliere") and role != "consigliere" and float(pol.lts["consigliere"]["loyaute"]) >= 55.0:
		who = String(pol.lts["consigliere"]["nom"]) + ", ton consigliere,"
	if who == "":
		# personne pour te prévenir : la sécession arrive sans crier gare
		_secession(role)
		return
	var txt: String = "%s te glisse un mot à l'oreille : %s réunit des hommes dans un entrepôt de la 22e rue. Il veut sa propre famille, et quelques-uns de tes quartiers avec.\n\nAmbition %d %%, loyauté %d %%, magot %s." % [who, l["nom"], int(l["ambition"]), int(l["loyaute"]), main._usd(float(l.get("magot", 0.0)))]
	main._event_dialog("Un complot dans la famille", txt, [
		["Frapper le premier (%d %%)" % int(_strike_chance() * 100), func(): _plot_answer(role, 0)],
		["L'acheter : salaire ×2 et un quartier", func(): _plot_answer(role, 1)],
		["Le laisser partir… avec ce qu'il emporte", func(): _plot_answer(role, 2)]])


func _strike_chance() -> float:
	var loyal := 0
	for m in emp.men:
		if float(m["loyaute"]) >= 55.0:
			loyal += 1
	var c := 0.3 + loyal * 0.04
	if has_sotto():
		c += 0.15
	if main.pol.has_lt("securite"):
		c += 0.1
	return clampf(c, 0.2, 0.92)


func _plot_answer(role: String, ch: int) -> void:
	var pol = main.pol
	if not pol.has_lt(role):
		return
	var l: Dictionary = pol.lts[role]
	match ch:
		0:
			if randf() < _strike_chance():
				main.money += float(l.get("magot", 0.0))
				pol.lts.erase(role)
				main.heat = minf(100.0, float(main.heat) + 10.0)
				main.headline("UN CORPS DANS LA RIVIÈRE CHICAGO", "%s, présenté comme un « homme d'affaires », a été repêché ce matin. La police parle d'un règlement de comptes interne." % l["nom"])
				for m in emp.men:
					m["loyaute"] = minf(100.0, float(m["loyaute"]) + 6.0)
			else:
				_secession(role)
		1:
			l["salaire"] = float(l["salaire"]) * 2.0
			l["ambition"] = maxf(0.0, float(l["ambition"]) - 45.0)
			l["loyaute"] = minf(100.0, float(l["loyaute"]) + 25.0)
			var mine: Array = emp.owned()
			if not mine.is_empty():
				var k: String = mine[randi() % mine.size()]
				emp.districts[k]["owner"] = "neutre"
				if not emp.is_legal_bar(k):
					emp.districts[k]["speakeasy"] = false
				main.refresh_speakeasy_sites()
				main.show_banner("%s prend %s et double sa paye. Le complot est enterré… pour l'instant." % [l["nom"], E.DISTRICTS[k]["nom"]])
		_:
			_secession(role)
	emp.refresh()


func _secession(role: String) -> void:
	var pol = main.pol
	var l: Dictionary = pol.lts[role]
	var nm: String = l["nom"]
	pol.lts.erase(role)
	var gone: Array = []
	for m in emp.men.duplicate():
		if float(m["loyaute"]) < 45.0 and not (String(m["poste"]) in ["prison", "hopital", "mission"]) and gone.size() < 4:
			gone.append(String(m["nom"]))
			_clear_roles(int(m["id"]))
			emp.men.erase(m)
	var lost: Array = []
	var mine: Array = emp.owned()
	mine.shuffle()
	for i in mini(2, mine.size()):
		var k: String = mine[i]
		emp.districts[k]["owner"] = "neutre"
		if not emp.is_legal_bar(k):
			emp.districts[k]["speakeasy"] = false
		lost.append(String(E.DISTRICTS[k]["nom"]))
	var stolen := maxf(0.0, float(main.money)) * 0.12 + float(l.get("magot", 0.0))
	main.pay_dirty_first(maxf(0.0, float(main.money)) * 0.12)
	emp.update_guards()
	main.refresh_speakeasy_sites()
	main.headline("SCISSION CHEZ JOE'S", "%s claque la porte de la famille et fonde sa propre bande, avec %s et %s." % [nm, ("les quartiers de " + ", ".join(lost)) if not lost.is_empty() else "ses contacts", main._usd(stolen)])
	main._event_dialog("Sécession", "%s a fait sécession.\n\nPartis avec lui : %s.\nQuartiers perdus : %s.\nArgent emporté : %s." % [nm, ", ".join(gone) if not gone.is_empty() else "personne", ", ".join(lost) if not lost.is_empty() else "aucun", main._usd(stolen)], [["Il me le paiera", func(): pass]])


func _sotto_day() -> void:
	if not has_sotto():
		return
	var m := man(sotto)
	var power_f: float = emp.owned().size() / 6.0
	sotto_amb = minf(100.0, sotto_amb + 0.3 + 0.2 * power_f + (0.8 if emp.boss_in_prison() else 0.0))
	if float(m["loyaute"]) > 70.0:
		sotto_amb = maxf(0.0, sotto_amb - 0.2)
	if sotto_amb - float(m["loyaute"]) > 40.0 and randf() < 0.07 and not main.ui["dialog"].visible:
		var txt: String = "%s, ton bras droit, tient les caporegimes. Il ne se contente plus d'obéir : il veut la place du patron.\n\nAmbition %d %%, loyauté %d %%." % [m["nom"], int(sotto_amb), int(m["loyaute"])]
		main._event_dialog("Le bras droit veut la couronne", txt, [
			["L'éliminer (%d %%)" % int(_strike_chance() * 100), func(): _sotto_answer(0)],
			["Lui donner plus de pouvoir (ambition −40, 10 %% de la caisse)", func(): _sotto_answer(1)],
			["Le rétrograder simple soldat (loyauté −30)", func(): _sotto_answer(2)]])


func _sotto_answer(ch: int) -> void:
	var m := man(sotto)
	if m.is_empty():
		return
	match ch:
		0:
			if randf() < _strike_chance():
				emp.men.erase(m)
				sotto = -1
				main.heat = minf(100.0, float(main.heat) + 10.0)
				main.show_banner("%s a été abattu dans un salon de coiffure. Les caporegimes ont compris." % m["nom"])
			else:
				var stolen := maxf(0.0, float(main.money)) * 0.2
				main.pay_dirty_first(stolen)
				emp.men.erase(m)
				sotto = -1
				for c in capos.keys():
					if randf() < 0.5:
						var cm := capo_of(c)
						emp.men.erase(cm)
						capos.erase(c)
				main.headline("GUERRE INTERNE CHEZ JOE'S", "L'ancien bras droit du patron a survécu à un attentat et disparu avec %s et plusieurs capos." % main._usd(stolen))
		1:
			var cut := maxf(0.0, float(main.money)) * 0.1
			main.pay_dirty_first(cut)
			sotto_amb = maxf(0.0, sotto_amb - 40.0)
			m["loyaute"] = minf(100.0, float(m["loyaute"]) + 15.0)
		_:
			sotto = -1
			m["loyaute"] = maxf(0.0, float(m["loyaute"]) - 30.0)
	emp.refresh()


# ================================================================== LES LIEUTENANTS DES AUTRES FAMILLES

func _gen_rival_lts(r: String) -> void:
	var used := {}
	for role in main.pol.lts:
		used[String(main.pol.lts[role]["nom"])] = true
	var out: Array = []
	for i in 2:
		var nm := ""
		for t in 10:
			nm = "%s « %s » %s" % [E.FIRST_NAMES[randi() % E.FIRST_NAMES.size()], E.NICKNAMES[randi() % E.NICKNAMES.size()], E.LAST_NAMES[randi() % E.LAST_NAMES.size()]]
			if not used.has(nm):
				break
		used[nm] = true
		out.append({"nom": nm, "role": RIVAL_ROLES[randi() % RIVAL_ROLES.size()], "loyaute": randf_range(35.0, 90.0)})
	rlts[r] = out
	rlts_day[r] = _day() + 25


func poach_price(r: String, l: Dictionary, join: bool) -> float:
	var base := (2500.0 + float(emp.rivals[r]["men"]) * 180.0) * (0.6 + float(l["loyaute"]) / 100.0)
	return snappedf(base * (1.6 if join else 1.0), 50.0)


func poach_chance(r: String, l: Dictionary) -> float:
	var c := 1.05 - float(l["loyaute"]) / 100.0
	if main.pol.has_lt("consigliere"):
		c += 0.1
	if has_sotto():
		c += 0.05
	c += float(main.pol.eff_opinion(r)) / -400.0       # on trahit plus volontiers un patron qui te déteste… et réciproquement
	return clampf(c, 0.12, 0.88)


func _role_name(role: String) -> String:
	if role == "capo":
		return "caporegime"
	return String(E.LIEUTENANTS[role]["titre"]).to_lower() if E.LIEUTENANTS.has(role) else role


func poach(r: String, idx: int, join: bool) -> void:
	if not rlts.has(r) or idx >= rlts[r].size():
		return
	var l: Dictionary = rlts[r][idx]
	var cost := poach_price(r, l, join)
	if main.dirty_cash() < cost:
		main.show_banner("Il faut %s d'argent sale pour une telle offre." % main._usd(cost))
		return
	main.pay_dirty(cost)
	main.book("corruption", -cost)
	rlts[r].remove_at(idx)
	var rn: String = E.RIVALS[r]["nom"]
	if randf() >= poach_chance(r, l):
		main.pol.rel[r]["opinion"] = float(main.pol.rel[r]["opinion"]) - 20.0
		main.headline("UN LIEUTENANT DE %s RETROUVÉ MORT" % rn.to_upper(), "%s aurait « parlé à la mauvaise personne ». Sa famille sait d'où venait l'argent." % l["nom"])
		var mine: Array = emp.owned()
		if not mine.is_empty() and randf() < 0.6:
			emp._rival_attacks_district(r, mine[randi() % mine.size()])
		return
	if not join:
		# il fait sécession : la famille rivale perd des hommes et des quartiers
		var lost := maxf(1.0, float(emp.rivals[r]["men"]) * randf_range(0.3, 0.45))
		emp.rivals[r]["men"] = maxf(0.0, float(emp.rivals[r]["men"]) - lost)
		var freed: Array = []
		var theirs: Array = emp._rival_districts(r)
		theirs.shuffle()
		for i in mini(2, theirs.size()):
			emp.districts[theirs[i]]["owner"] = "neutre"
			freed.append(String(E.DISTRICTS[theirs[i]]["nom"]))
		scissions += 1
		main.pol.rel[r]["opinion"] = float(main.pol.rel[r]["opinion"]) - 10.0
		main.headline("SCISSION CHEZ %s" % rn.to_upper(), "%s quitte la famille avec %d hommes%s. Dans la rue, on se demande qui a payé." % [l["nom"], int(lost), (" et abandonne " + ", ".join(freed)) if not freed.is_empty() else ""])
		if float(emp.rivals[r]["men"]) < 1.0 and emp._rival_districts(r).is_empty():
			emp.rivals[r]["alive"] = false
			emp.rivals[r]["dead_day"] = _day()
			main.show_banner("%s n'existe plus : ses derniers hommes ont suivi %s." % [rn, l["nom"]])
	else:
		transfuges += 1
		var bring := randi_range(2, 3)
		emp.rivals[r]["men"] = maxf(0.0, float(emp.rivals[r]["men"]) - float(bring) - 1.0)
		for i2 in bring:
			var nm2: Dictionary = emp._random_man()
			nm2["loyaute"] = randf_range(45.0, 65.0)
			emp.men.append(nm2)
		var role := String(l["role"])
		var where := ""
		if E.LIEUTENANTS.has(role) and not main.pol.has_lt(role):
			main.pol.lts[role] = {"nom": l["nom"], "loyaute": randf_range(45.0, 65.0), "ambition": 40.0, "salaire": float(E.LIEUTENANTS[role]["salaire"]) * 1.3,
				"trait": TRAITS.keys()[randi() % TRAITS.size()], "transfuge": rn}
			where = "Il devient ton " + _role_name(role)
			if randf() < 0.2:
				doubles[role] = r
		else:
			var m: Dictionary = emp._random_man(8)
			m["nom"] = l["nom"]
			m["loyaute"] = 55.0
			emp.men.append(m)
			where = "Il rejoint tes hommes (combat 8) : nomme-le caporegime dans l'organigramme"
			if randf() < 0.2:
				doubles["m%d" % int(m["id"])] = r
		main.pol.rel[r]["opinion"] = float(main.pol.rel[r]["opinion"]) - 25.0
		main.headline("%s CHANGE DE CAMP" % String(l["nom"]).to_upper(), "Le %s de %s passe chez Joe's avec %d hommes. On parle d'une valise pleine de billets." % [_role_name(role), rn, bring])
		main.show_banner("%s. %d de ses hommes le suivent." % [where, bring])
	emp.refresh()


func _doubles_day() -> void:
	# un transfuge peut être une taupe : il renseigne son ancienne famille
	for key in doubles.keys():
		var r := String(doubles[key])
		var nm := ""
		if key.begins_with("m"):
			var m := man(int(key.substr(1)))
			if m.is_empty():
				doubles.erase(key)
				continue
			nm = m["nom"]
		else:
			if not main.pol.has_lt(key):
				doubles.erase(key)
				continue
			nm = main.pol.lts[key]["nom"]
		if not emp.rivals.has(r) or not emp.rivals[r]["alive"]:
			doubles.erase(key)
			continue
		emp.evidence = minf(100.0, float(emp.evidence) + 0.2)
		if randf() < 0.06 and not main.ui["dialog"].visible:
			var mine: Array = emp.owned()
			var stolen := maxf(0.0, float(main.money)) * 0.06
			main.pay_dirty_first(stolen)
			if key.begins_with("m"):
				emp.men.erase(man(int(key.substr(1))))
			else:
				main.pol.lts.erase(key)
			doubles.erase(key)
			main._event_dialog("C'était une taupe", "%s n'a jamais quitté %s : il disparaît avec %s et la liste de tes planques." % [nm, E.RIVALS[r]["nom"], main._usd(stolen)], [["Le salaud", func(): pass]])
			if not mine.is_empty():
				emp._rival_attacks_district(r, mine[randi() % mine.size()])


# ================================================================== L'ORGANIGRAMME

func _box(parent: Control, pos: Vector2, w: float, title: String, nm: String, sub: String, col: Color) -> Vector2:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.07, 0.05, 0.96)
	sb.border_color = col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	p.position = pos
	p.custom_minimum_size = Vector2(w, 64)
	p.size = Vector2(w, 64)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	for t in [[title, 11, col], [nm, 13, CREAM], [sub, 10, MUTED]]:
		var l: Label = main._lbl(String(t[0]), int(t[1]), t[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		l.custom_minimum_size.x = w - 14
		v.add_child(l)
	parent.add_child(p)
	return pos + Vector2(w / 2.0, 32)


func _draw_links(ctl: Control, links: Array) -> void:
	for ln in links:
		var a: Vector2 = ln[0]
		var b: Vector2 = ln[1]
		var mid := (a.y + b.y) / 2.0
		var c: Color = Color(0.79, 0.64, 0.29, 0.75)
		ctl.draw_line(a, Vector2(a.x, mid), c, 2.0)
		ctl.draw_line(Vector2(a.x, mid), Vector2(b.x, mid), c, 2.0)
		ctl.draw_line(Vector2(b.x, mid), b, c, 2.0)


func _lt_sub(role: String) -> Array:
	var pol = main.pol
	if not pol.has_lt(role):
		return ["— poste vacant —", "Famille → Lieutenants"]
	var l: Dictionary = pol.lts[role]
	return [String(l["nom"]), "loy. %d · amb. %d · %s" % [int(l["loyaute"]), int(l["ambition"]), TRAITS.get(String(l.get("trait", "")), {"nom": "?"})["nom"]]]


func tab(c: VBoxContainer) -> void:
	var pol = main.pol
	c.add_child(main._lbl("Organigramme de la famille", 20, GOLD))
	c.add_child(main._wrap("Le Parrain règne, le consigliere conseille, le bras droit (sottocapo) commande les caporegimes, et chaque caporegime tient une ville avec ses soldats. Un capo donne +15 % de racket et +25 % de défense dans sa ville ; le bras droit +5 % partout et garde 92 % du racket quand le boss est au pénitencier (au lieu de 75 %). Mais un bras droit trop ambitieux peut vouloir la couronne.", 12, MUTED))
	var tw := 1000.0
	var cities := my_cities()
	var ctl := Control.new()
	var h := 520.0
	ctl.custom_minimum_size = Vector2(tw, h)
	c.add_child(ctl)
	var links: Array = []
	var boss_name: String = emp.boss_name()
	var top: Vector2 = _box(ctl, Vector2(tw / 2.0 - 110, 0), 220, "LE PARRAIN", boss_name, "boss niveau %d · respect %d" % [int(emp.level), int(main.dyn.respect())], Color(1.0, 0.82, 0.4))
	var cs := _lt_sub("consigliere")
	var cons: Vector2 = _box(ctl, Vector2(40, 100), 220, "CONSIGLIERE", cs[0], cs[1], Color(0.7, 0.75, 1.0))
	links.append([top, cons - Vector2(0, 32)])
	var sm := man(sotto)
	var sotto_c: Vector2 = _box(ctl, Vector2(tw / 2.0 - 110, 100), 220, "BRAS DROIT (SOTTOCAPO)", String(sm.get("nom", "— poste vacant —")), ("loy. %d · amb. %d" % [int(sm["loyaute"]), int(sotto_amb)]) if not sm.is_empty() else "choisis-le ci-dessous", RED.lightened(0.2))
	links.append([top, sotto_c - Vector2(0, 32)])
	var assoc: int = pol.contacts.size()
	var ass: Vector2 = _box(ctl, Vector2(tw - 260, 100), 220, "ASSOCIÉS", "%d contacts · %d façades" % [assoc, emp.fronts.size()], "politiciens, flics, juges, commerçants", Color(0.6, 0.85, 0.6))
	links.append([top, ass - Vector2(0, 32)])
	# lieutenants spécialisés
	var roles := ["operations", "comptable", "securite", "maitre"]
	var lw := 200.0
	var lx0 := (tw - roles.size() * (lw + 20.0) + 20.0) / 2.0
	for i in roles.size():
		var s := _lt_sub(roles[i])
		var p: Vector2 = _box(ctl, Vector2(lx0 + i * (lw + 20.0), 210), lw, String(E.LIEUTENANTS[roles[i]]["titre"]).to_upper(), s[0], s[1], GOLD)
		links.append([sotto_c, p - Vector2(0, 32)])
	# caporegimes
	var n := maxi(1, cities.size())
	var cw := minf(180.0, (tw - 10.0 * n) / n)
	var cx0 := (tw - n * (cw + 10.0) + 10.0) / 2.0
	var soldiers := {}
	for m in emp.men:
		var ct := city_of(String(m["poste"]))
		soldiers[ct] = int(soldiers.get(ct, 0)) + 1
	for i2 in cities.size():
		var ct2: String = cities[i2]
		var cm := capo_of(ct2)
		var pc: Vector2 = _box(ctl, Vector2(cx0 + i2 * (cw + 10.0), 330), cw, "CAPO · " + String(E.CITIES[ct2]["nom"]).to_upper(), String(cm.get("nom", "— vacant —")), "%d soldats" % int(soldiers.get(ct2, 0)), Color(0.95, 0.6, 0.35))
		links.append([sotto_c, pc - Vector2(0, 32)])
		var sold: Vector2 = _box(ctl, Vector2(cx0 + i2 * (cw + 10.0), 440), cw, "SOLDATI", "%d hommes" % int(soldiers.get(ct2, 0)), "quartiers de la ville", MUTED)
		links.append([pc, sold - Vector2(0, 32)])
	ctl.draw.connect(_draw_links.bind(ctl, links))
	ctl.queue_redraw()
	# nominations
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Nominations", 17, GOLD))
	var ids: Array = []
	var names: Array = ["— personne —"]
	for m2 in emp.men:
		if String(m2["poste"]) in ["prison", "hopital"]:
			continue
		ids.append(int(m2["id"]))
		var rl := role_of(int(m2["id"]))
		names.append("%s (combat %d, loy. %d)%s" % [m2["nom"], int(m2["combat"]), int(m2["loyaute"]), "  ★ " + ("bras droit" if rl == "sotto" else "capo") if rl != "" else ""])
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 10)
	r1.add_child(main._fixed(main._lbl("Bras droit (%s / jour)" % main._usd(SOTTO_PAY * float(main.wage_mult())), 14, CREAM), 260))
	var ob := _option(names, ids.find(sotto) + 1)
	ob.item_selected.connect(_sotto_pick.bind(ids))
	r1.add_child(ob)
	if has_sotto():
		r1.add_child(prime_btn("sotto"))
	c.add_child(r1)
	for ct3 in cities:
		var r2 := HBoxContainer.new()
		r2.add_theme_constant_override("separation", 10)
		r2.add_child(main._fixed(main._lbl("Capo de %s (%s / jour)" % [E.CITIES[ct3]["nom"], main._usd(CAPO_PAY * float(main.wage_mult()))], 14, CREAM), 260))
		var ob2 := _option(names, ids.find(int(capos.get(ct3, -1))) + 1)
		ob2.item_selected.connect(_capo_pick.bind(ct3, ids))
		r2.add_child(ob2)
		c.add_child(r2)
		if not capo_of(ct3).is_empty():
			var cc: String = ct3
			var r3 := HBoxContainer.new()
			r3.add_theme_constant_override("separation", 8)
			r3.add_child(main._fixed(main._lbl("      budget quotidien", 13, MUTED), 260))
			r3.add_child(main._btn("−", func(): set_budget(cc, -1), 13))
			r3.add_child(main._fixed(main._lbl(main._usd(float(budgets.get(ct3, 0.0)) * float(main.wage_mult())), 14, GOLD), 70))
			r3.add_child(main._btn("+", func(): set_budget(cc, 1), 13))
			var crew_n: int = (crews.get(ct3, []) as Array).size()
			r3.add_child(main._lbl("équipe %d / %d · caisse %s" % [crew_n, crew_cap(ct3), main._usd(float(wallets.get(ct3, 0.0)))], 12, CREAM))
			var tb = main._btn(("✓ " if bool(capo_bars.get(ct3, true)) else "") + "Il gère les bars de la ville", func(): _toggle_bars(cc), 12)
			tb.tooltip_text = "Avec un budget, le capo règle lui-même les commandes de chaque bar selon les ventes et ce que l'entrepôt peut fournir, achète aux contrebandiers ce qui manque, escorte les livraisons hors de Chicago (4 fois moins de détournements) et investit le surplus de sa caisse dans les bars."
			r3.add_child(tb)
			c.add_child(r3)
			if capo_log.has(ct3):
				c.add_child(main._lbl("      " + String(capo_log[ct3]), 11, MUTED))
	c.add_child(main._wrap("Avec un budget, le capo gère seul sa ville : chaque jour il reçoit la somme (argent sale d'abord), paie ses hommes, en embauche de nouveaux (jusqu'à 2 par quartier tenu dans la ville, +1) et les répartit en garnison dans ses quartiers, les plus riches d'abord. Ses hommes sont payés sur sa caisse, pas sur la tienne. Sans argent, ils perdent leur loyauté et finissent par partir.", 11, MUTED))
	c.add_child(main._wrap("Coût de l'état-major : %s / jour (en plus des lieutenants)." % main._usd(daily_costs()), 12, MUTED))


func _option(names: Array, sel: int) -> OptionButton:
	var ob := OptionButton.new()
	ob.focus_mode = Control.FOCUS_NONE
	ob.add_theme_font_size_override("font_size", 13)
	for nm in names:
		ob.add_item(String(nm))
	ob.select(maxi(0, sel))
	ob.custom_minimum_size.x = 420
	return ob


func tab_poach(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("Débaucher les lieutenants des autres familles", 18, GOLD))
	c.add_child(main._wrap("Une valise de billets (argent sale) peut convaincre un lieutenant rival : soit de faire sécession (sa famille perd 30 à 45 % de ses hommes et jusqu'à deux quartiers), soit de passer chez toi avec quelques hommes (il prend son poste s'il est libre). S'il refuse, il parle : sa famille te le fera payer. Et un transfuge sur cinq reste fidèle à son ancien patron…", 12, MUTED))
	for r in rlts:
		if not emp.rivals.has(r) or not emp.rivals[r]["alive"]:
			continue
		var rd: Dictionary = E.RIVALS[r]
		var rcol: Color = rd["col"]
		c.add_child(main._lbl("%s — %s (%d hommes)" % [rd["nom"], main.empire.boss_of(r), int(emp.rivals[r]["men"])], 15, rcol.lightened(0.3)))
		if rlts[r].is_empty():
			c.add_child(main._lbl("   personne à acheter pour l'instant", 12, MUTED))
		for i in rlts[r].size():
			var l: Dictionary = rlts[r][i]
			var rr: String = r
			var ii: int = i
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			row.add_child(main._fixed(main._lbl("   %s, %s" % [l["nom"], _role_name(String(l["role"]))], 13, CREAM), 380))
			row.add_child(main._fixed(main._lbl("fidélité %d %% · réussite %d %%" % [int(l["loyaute"]), int(poach_chance(r, l) * 100)], 12, MUTED), 200))
			var p1 := poach_price(r, l, false)
			var b1 = main._btn_s("Scission · %s" % main._usd(p1), func(): poach(rr, ii, false), 12)
			b1.disabled = main.dirty_cash() < p1
			row.add_child(b1)
			var p2 := poach_price(r, l, true)
			var b2 = main._btn_s("Le recruter · %s" % main._usd(p2), func(): poach(rr, ii, true), 12)
			b2.disabled = main.dirty_cash() < p2
			row.add_child(b2)
			c.add_child(row)


func save_data() -> Dictionary:
	return {"sotto": sotto, "sotto_amb": sotto_amb, "capos": capos, "budgets": budgets, "wallets": wallets, "crews": crews, "primes": primes, "capo_bars": capo_bars, "rlts": rlts, "rlts_day": rlts_day, "doubles": doubles, "scissions": scissions, "transfuges": transfuges, "skim_seen": skim_seen}


func load_data(d: Dictionary) -> void:
	sotto = int(d.get("sotto", -1))
	sotto_amb = float(d.get("sotto_amb", 15.0))
	capos = {}
	var cp = d.get("capos", {})
	if typeof(cp) == TYPE_DICTIONARY:
		for k in cp:
			capos[String(k)] = int(cp[k])
	capo_bars = {}
	var cb = d.get("capo_bars", {})
	if typeof(cb) == TYPE_DICTIONARY:
		for k6 in cb:
			capo_bars[String(k6)] = bool(cb[k6])
	primes = {}
	var pm = d.get("primes", {})
	if typeof(pm) == TYPE_DICTIONARY:
		for k5 in pm:
			if typeof(pm[k5]) == TYPE_ARRAY and pm[k5].size() >= 2:
				primes[String(k5)] = [int(pm[k5][0]), int(pm[k5][1])]
	budgets = {}
	wallets = {}
	crews = {}
	for pair in [["budgets", budgets], ["wallets", wallets]]:
		var bd = d.get(pair[0], {})
		if typeof(bd) == TYPE_DICTIONARY:
			for k3 in bd:
				pair[1][String(k3)] = float(bd[k3])
	var cr = d.get("crews", {})
	if typeof(cr) == TYPE_DICTIONARY:
		for k4 in cr:
			var ids: Array = []
			for id in cr[k4]:
				ids.append(int(id))
			crews[String(k4)] = ids
	rlts = {}
	var rl = d.get("rlts", {})
	if typeof(rl) == TYPE_DICTIONARY:
		for r in rl:
			if E.RIVALS.has(String(r)) and typeof(rl[r]) == TYPE_ARRAY:
				rlts[String(r)] = rl[r]
	rlts_day = {}
	var rd = d.get("rlts_day", {})
	if typeof(rd) == TYPE_DICTIONARY:
		for r2 in rd:
			rlts_day[String(r2)] = int(rd[r2])
	doubles = {}
	var db = d.get("doubles", {})
	if typeof(db) == TYPE_DICTIONARY:
		for k2 in db:
			doubles[String(k2)] = String(db[k2])
	scissions = int(d.get("scissions", 0))
	transfuges = int(d.get("transfuges", 0))
	skim_seen = int(d.get("skim_seen", 0))
