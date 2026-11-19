extends Node
## Les années 40 : machines à sous clandestines, recel au Garage Hudson, entente sur les chantiers,
## conscription, bons de guerre, pénicilline de contrebande, GI en permission et V-J Day.

const E := preload("res://scripts/empire_data.gd")
const D := preload("res://scripts/data.gd")
const P := preload("res://scripts/props.gd")
const PERSON := preload("res://scripts/person.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const SLOTS_START := [1938, 1, 1]
const JOHNSON_ACT := [1951, 1, 2]          # loi fédérale contre les machines à sous
const RECEL_START := [1940, 1, 1]
const BTP_START := [1940, 6, 1]
const DRAFT_START := [1940, 11, 18]        # premiers appelés du Selective Service
const DRAFT_END := [1945, 8, 15]
const VETS_BACK := [1945, 10, 1]
const BONDS_START := [1941, 12, 8]
const BONDS_END := [1946, 1, 1]
const PENI_START := [1943, 6, 1]
const PENI_END := [1946, 6, 1]
const GI_START := [1942, 3, 1]
const GI_END := [1946, 6, 1]
const VJ_DAY := [1945, 8, 14]
const MAX_SLOTS := 3

const PARTNER_NAMES := ["Tabac de Sol Bernstein", "Bowling Kowalczyk", "Drugstore Papadakis", "Billard O'Hara", "Barbier Marchetti", "Snack de la gare Lindqvist",
	"Hall de l'hôtel Fairmont", "Club des vétérans de la 12e", "Épicerie Wong", "Dancing Le Trianon"]
const CONTRACTORS := ["Callahan & Fils (terrassement)", "Bétons Moretti", "Charpentes Novak", "Entreprise Delaney", "Briqueteries Kaminski"]
const SITES := ["une caserne à Fort Sheridan", "une usine de bombardiers à Melrose Park", "des logements ouvriers à Cicero", "l'agrandissement de l'aéroport municipal",
	"un hôpital militaire à Hines", "une école à Englewood", "un pont sur la Calumet", "des entrepôts de l'intendance", "un dépôt de munitions à Joliet"]

var main
var emp
# machines à sous
var slots := {}                 # quartier du bar -> nombre de machines
var partners: Array = []        # {nom, fiab, machines}
var offers: Array = []          # commerçants prêts à accueillir des machines
var offers_day := -99
# recel automobile
var recel := 0                  # 0 : rien ; 1 : pièces détachées ; 2 : voitures entières
var tires_offered := false
var tires_until := 0            # jour jusqu'auquel tes camions roulent sur tes propres pneus
# entente sur les chantiers
var cartel := false
var sites: Array = []           # {nom, boite, valeur, reste, etat ("ok", "arret"), arret}
# conscription
var next_draft := 0
var drafted: Array = []         # hommes partis à la guerre
var deserters: Array = []       # identifiants des hommes cachés
var vets_done := false
# bons de guerre
var bonds := 0
var bonds_face := 0.0           # valeur de remboursement
var galas := 0
var next_gala := 0
# pénicilline
var peni_stock := 0
var peni_cut := false
var mp_pending := false          # la patrouille de MP passe dans le bar ce soir
var peni_heat := 0.0            # enquête de la police militaire (0-100)
# GI
var vj_done := false
var last_txt := ""


func setup(m, e) -> void:
	main = m
	emp = e


func _era() -> float:
	return float(main.era_price_mult())


func _d(a: Array) -> bool:
	return main._after(int(a[0]), int(a[1]), int(a[2]))


func _day() -> int:
	return int(main.day)


func _evidence(x: float) -> void:
	emp.evidence = clampf(float(emp.evidence) + x, 0.0, 100.0)


func _heat(x: float) -> void:
	main.heat = clampf(float(main.heat) + x, 0.0, 100.0)


func _set_mod(titre: String, days: int, fx: Dictionary) -> void:
	for md in main.mods.duplicate():
		if String(md.get("titre", "")) == titre:
			main.mods.erase(md)
	main.mods.append({"titre": titre, "until": _day() + days, "effets": fx})


func any_on() -> bool:
	return _d(SLOTS_START)


# ================================================================== LA JOURNÉE

func on_day() -> String:
	var parts := []
	var dirty_in := 0.0
	var clean_in := 0.0
	dirty_in += _slots_day(parts)
	dirty_in += _recel_day(parts)
	dirty_in += _cartel_day(parts)
	_draft_day(parts)
	clean_in += _bonds_day(parts)
	dirty_in += _peni_day(parts)
	_gi_day(parts)
	if dirty_in > 0.0:
		main.money += dirty_in
		emp.dirty_income(dirty_in)
	if clean_in > 0.0:
		main.money += clean_in
	last_txt = ", ".join(parts)
	return last_txt


# ================================================================== MACHINES À SOUS

func slots_on() -> bool:
	return _d(SLOTS_START)


func slot_cost() -> float:
	return snappedf(150.0 * _era(), 5.0)


func slot_gain() -> float:
	return 14.0 * _era()


func _risk_mult() -> float:
	return 2.5 if _d(JOHNSON_ACT) else 1.0


func add_slot(k: String) -> void:
	if not slots_on() or not emp.has_bar(k) or int(slots.get(k, 0)) >= MAX_SLOTS or main.dirty_cash() < slot_cost():
		return
	main.pay_dirty(slot_cost())
	main.book("machines", -slot_cost())
	slots[k] = int(slots.get(k, 0)) + 1
	main.show_banner("Une machine à sous de plus dans l'arrière-salle du bar de %s." % E.DISTRICTS[k]["nom"])
	emp.refresh()


func _new_offers() -> void:
	offers = []
	offers_day = _day()
	var names := PARTNER_NAMES.duplicate()
	names.shuffle()
	for n in names:
		var taken := false
		for p in partners:
			if String(p["nom"]) == n:
				taken = true
		if taken:
			continue
		offers.append({"nom": n, "fiab": snappedf(randf_range(0.5, 0.95), 0.01), "machines": randi_range(1, 3)})
		if offers.size() >= 3:
			break


func sign_partner(i: int) -> void:
	if i < 0 or i >= offers.size() or partners.size() >= 6:
		return
	var o: Dictionary = offers[i]
	var cost := slot_cost() * int(o["machines"])
	if main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	main.book("machines", -cost)
	partners.append(o)
	offers.remove_at(i)
	main.show_banner("%s accueille %d machine(s). Moitié-moitié sur la recette." % [o["nom"], int(o["machines"])])
	emp.refresh()


func drop_partner(i: int) -> void:
	if i < 0 or i >= partners.size():
		return
	main.show_banner("Tes hommes reprennent les machines chez %s." % partners[i]["nom"])
	partners.remove_at(i)
	emp.refresh()


func _slots_day(parts: Array) -> float:
	if not slots_on():
		return 0.0
	if offers.is_empty() or _day() - offers_day >= 15:
		_new_offers()
	var g := 0.0
	for k in slots.keys():
		if not emp.has_bar(k):
			slots.erase(k)
			continue
		var n := int(slots[k])
		g += n * slot_gain() * randf_range(0.7, 1.3)
		if randf() < 0.012 * n * (0.5 + float(main.heat) / 50.0) * _risk_mult():
			slots.erase(k)
			_heat(4.0)
			_set_mod("Machines à sous saisies", 1, {"clients": 0.85})
			var fine := 0.0
			if emp.is_legal_bar(k):
				fine = 200.0 * _era()
				main.money -= fine
				main.book("machines", -fine)
			parts.append("descente au bar de %s : machines saisies, service perturbé%s" % [E.DISTRICTS[k]["nom"], (" et amende de %s" % main._usd(fine)) if fine > 0.0 else ""])
	for p in partners.duplicate():
		var share := int(p["machines"]) * slot_gain() * 1.1 * 0.5 * randf_range(0.7, 1.3)
		var bad := (1.0 - float(p["fiab"])) * 0.08 * _risk_mult()
		if randf() < bad:
			var roll := randf()
			if roll < 0.55:
				p["fiab"] = maxf(0.3, float(p["fiab"]) - 0.05)
				parts.append("%s a « oublié » de te reverser ta part" % p["nom"])
				continue
			elif roll < 0.9:
				partners.erase(p)
				_evidence(3.0)
				parts.append("la police a saisi les machines chez %s" % p["nom"])
				continue
			else:
				partners.erase(p)
				_evidence(8.0)
				_heat(5.0)
				parts.append("%s a parlé à la police : preuves +8" % p["nom"])
				continue
		g += share
	if g > 0.0:
		main.book("machines", g)
		parts.append("machines à sous %s" % main._usd(g))
	return g


# ================================================================== RECEL AUTOMOBILE (Garage Hudson)

func recel_on() -> bool:
	return _d(RECEL_START) and main.com != null and main.com.has("garage")


func set_recel(lvl: int) -> void:
	if not recel_on():
		return
	recel = clampi(lvl, 0, 2)
	main.show_banner(["Le Garage Hudson ne touche plus aux voitures volées.", "Le Garage Hudson démonte des voitures volées et revend les pièces.", "Le Garage Hudson maquille et revend des voitures volées entières."][recel])
	emp.refresh()


func tires_ok() -> bool:
	return _day() < tires_until


func _recel_day(parts: Array) -> float:
	# pénurie de pneus pendant le rationnement : les livraisons de matières coûtent plus cher, sauf si tes camions ont leurs propres pneus
	if main.traf != null and main.traf.rationing() and not tires_ok():
		var fx := {}
		for k in D.RAW_KEYS:
			fx["prix_" + String(k)] = 1.08
		_set_mod("Pénurie de pneus (livraisons +8 %)", 1, fx)
	if recel_on() and not tires_offered and main.traf != null and main.traf.rationing() and not main.ui["dialog"].visible:
		tires_offered = true
		var v := 2500.0 * _era()
		main._event_dialog("Un lot de pneus « tombé du camion »", "Des gars du dépôt de l'intendance ont garé chez Hudson un camion de 400 pneus neufs. Avec le rationnement, c'est de l'or noir.\n\nTu peux les revendre au marché noir, ou les garder : tes camions de livraison rouleront sans souci pendant un an, quand tous les autres paient la pénurie (+8 % sur les matières premières).", [
			["Les revendre · +%s (argent sale)" % main._usd(v), _tires.bind(true)],
			["Les garder pour mes camions", _tires.bind(false)]])
	if recel <= 0 or not recel_on():
		return 0.0
	var g := (70.0 if recel == 1 else 160.0) * _era() * randf_range(0.7, 1.3)
	_evidence(0.3 * recel)
	_heat(0.5 * recel)
	if randf() < 0.015 * recel * (0.5 + float(main.heat) / 50.0):
		var fine := 300.0 * recel * _era()
		main.pay_dirty_first(fine)
		main.book("recel", -fine)
		_evidence(5.0)
		recel = 0
		parts.append("inspection au Garage Hudson : voitures volées saisies, amende de %s, le recel s'arrête" % main._usd(fine))
		return 0.0
	main.book("recel", g)
	parts.append("recel auto %s" % main._usd(g))
	return g


func _tires(sell: bool) -> void:
	if sell:
		var v := 2500.0 * _era()
		main.money += v
		emp.dirty_income(v)
		main.book("recel", v)
		_heat(5.0)
		main.show_banner("Les pneus partent en une nuit : +%s au marché noir." % main._usd(v))
	else:
		tires_until = _day() + 365
		main.show_banner("Les pneus sont montés sur tes camions : pas de pénurie pour toi pendant un an.")


# ================================================================== ENTENTE SUR LES CHANTIERS

func cartel_on() -> bool:
	return _d(BTP_START)


func cartel_ok() -> bool:
	return (main.traf != null and main.traf.unions.has("batiment")) or emp.owned().size() >= 6


func cartel_cost() -> float:
	return snappedf(2000.0 * _era(), 10.0)


func join_cartel() -> void:
	if cartel or not cartel_on() or not cartel_ok() or main.dirty_cash() < cartel_cost():
		return
	main.pay_dirty(cartel_cost())
	main.book("chantiers", -cartel_cost())
	cartel = true
	for i in 2:
		_new_site()
	main.headline("LES ENTREPRENEURS DE CHICAGO S'ENTENDENT À MERVEILLE", "Sur chaque appel d'offres de la ville et de l'armée, les mêmes noms se succèdent, avec des devis étonnamment proches. « Le hasard », assure-t-on.")
	emp.refresh()


func _new_site() -> void:
	var v := randf_range(8000.0, 20000.0) * _era()
	var n := randi_range(8, 15)
	sites.append({"nom": SITES[randi() % SITES.size()], "boite": CONTRACTORS[randi() % CONTRACTORS.size()], "valeur": v, "jours": n, "reste": n, "etat": "ok", "arret": 0})


func site_fund_cost(s: Dictionary) -> float:
	return snappedf(float(s["valeur"]) * 0.15, 10.0)


func fund_site(i: int) -> void:
	if i < 0 or i >= sites.size():
		return
	var s: Dictionary = sites[i]
	var cost := site_fund_cost(s)
	if String(s["etat"]) != "arret" or main.money < cost:
		main.show_banner("Pas assez d'argent propre pour reprendre le chantier.")
		return
	main.money -= cost
	main.book("chantiers", -cost)
	s["etat"] = "ok"
	s["arret"] = 0
	main.show_banner("Tu avances l'argent : les ouvriers reprennent %s." % s["nom"])
	emp.refresh()


func _cartel_day(parts: Array) -> float:
	if not cartel:
		return 0.0
	var g := 0.0
	var max_sites := 3 if (main.traf != null and main.traf.at_war()) else 2
	for s in sites.duplicate():
		if String(s["etat"]) == "arret":
			s["arret"] = int(s["arret"]) + 1
			_heat(1.0)
			if int(s["arret"]) >= 12:
				sites.erase(s)
				_evidence(6.0)
				main.headline("SCANDALE : LE CHANTIER FANTÔME", "Les travaux de %s sont à l'arrêt depuis des semaines. La mairie annule le marché et un conseiller municipal réclame une enquête sur « l'entente des entrepreneurs »." % s["nom"])
				parts.append("chantier abandonné (%s) : preuves +6" % s["nom"])
			continue
		s["reste"] = int(s["reste"]) - 1
		if int(s["reste"]) <= 0:
			var share := float(s["valeur"]) * 0.12
			g += share
			sites.erase(s)
			parts.append("chantier livré (%s) : ta part %s" % [s["nom"], main._usd(share)])
			continue
		if randf() < 0.025 and not main.ui["dialog"].visible:
			s["etat"] = "arret"
			s["arret"] = 0
			var idx: int = sites.find(s)
			main._event_dialog("Un entrepreneur fait défaut", "%s n'a plus un sou : les travaux de %s s'arrêtent.\n\nTu peux avancer %s d'argent propre pour sauver le contrat… ou laisser le chantier à l'arrêt. Un chantier qui dort attire l'attention de la mairie (pression chaque jour) et, au bout de 12 jours, le scandale éclate." % [s["boite"], s["nom"], main._usd(site_fund_cost(s))], [
				["Financer les travaux · %s" % main._usd(site_fund_cost(s)), fund_site.bind(idx)],
				["Laisser à l'arrêt", func(): pass]])
	while sites.size() < max_sites:
		_new_site()
	if g > 0.0:
		main.book("chantiers", g)
	return g


# ================================================================== CONSCRIPTION

func draft_on() -> bool:
	return _d(DRAFT_START) and not _d(DRAFT_END)


func fake_cost() -> float:
	return snappedf(150.0 * _era(), 5.0)


func _find(id: int) -> Dictionary:
	for m in emp.men:
		if int(m["id"]) == id:
			return m
	return {}


func _draft_day(parts: Array) -> void:
	# les vétérans rentrent après la victoire
	if _d(VETS_BACK) and not vets_done:
		vets_done = true
		deserters = []
		if not drafted.is_empty():
			_vets_return()
		return
	if not draft_on():
		return
	# la police militaire cherche les déserteurs
	for id in deserters.duplicate():
		var m := _find(int(id))
		if m.is_empty():
			deserters.erase(id)
			continue
		if randf() < 0.015:
			deserters.erase(id)
			_heat(5.0)
			_send(m, true)
			parts.append("la police militaire a retrouvé %s : il part au front" % m["nom"])
	if next_draft == 0:
		next_draft = _day() + 10
		return
	if _day() < next_draft or main.ui["dialog"].visible:
		return
	next_draft = _day() + 30
	var cand := []
	for m in emp.men:
		if not (m["poste"] in ["mission", "hopital", "prison"]) and not deserters.has(int(m["id"])):
			cand.append(m)
	if cand.size() < 2:
		return
	var mm: Dictionary = cand[randi() % cand.size()]
	var id2 := int(mm["id"])
	main._event_dialog("Avis d'incorporation", "%s a reçu sa feuille de route : l'Oncle Sam l'attend au centre de recrutement dans une semaine.\n\n• Un médecin véreux peut le déclarer inapte (« 4-F ») : %s en argent sale, un peu de preuves pour Kane, et 15 %% de risque que le médecin soit pris.\n• Tu peux le cacher : il reste, mais c'est un déserteur que la police militaire recherche.\n• Ou le laisser partir : s'il revient vivant en 1945, ce sera un vétéran aguerri et fidèle." % [mm["nom"], main._usd(fake_cost())], [
		["Faux certificat · %s" % main._usd(fake_cost()), _draft_fake.bind(id2)],
		["Le cacher", _draft_hide.bind(id2)],
		["Le laisser partir", _draft_go.bind(id2)]])


func _send(m: Dictionary, deserter: bool) -> void:
	emp.men.erase(m)
	var d := m.duplicate(true)
	d["deserteur"] = deserter
	drafted.append(d)
	emp.update_guards()
	emp._log("%s part à la guerre." % m["nom"])


func _draft_go(id: int) -> void:
	var m := _find(id)
	if m.is_empty():
		return
	_send(m, false)
	for o in emp.men:
		o["loyaute"] = minf(100.0, float(o["loyaute"]) + 2.0)
	main.show_banner("%s part pour le camp d'entraînement. La famille l'accompagne à la gare." % m["nom"])
	emp.refresh()


func _draft_fake(id: int) -> void:
	var m := _find(id)
	if m.is_empty():
		return
	if main.dirty_cash() < fake_cost():
		main.show_banner("Pas assez d'argent sale pour le médecin : %s doit partir." % m["nom"])
		_draft_go(id)
		return
	main.pay_dirty(fake_cost())
	main.book("corruption", -fake_cost())
	if randf() < 0.15:
		_evidence(10.0)
		main.headline("UN MÉDECIN DE CHICAGO VENDAIT DES EXEMPTIONS", "Le docteur arrêté hier signait des certificats d'inaptitude à des hommes en parfaite santé. Ses clients sont convoqués… et le fisc s'intéresse à ses carnets.")
		main.show_banner("Le médecin s'est fait prendre ! %s part quand même, et Kane récupère ses carnets (preuves +10)." % m["nom"])
		_send(m, false)
	else:
		_evidence(3.0)
		main.show_banner("« Souffle au cœur » : %s est déclaré inapte et reste dans la famille." % m["nom"])
	emp.refresh()


func _draft_hide(id: int) -> void:
	var m := _find(id)
	if m.is_empty():
		return
	deserters.append(id)
	_heat(3.0)
	main.show_banner("%s ne se présente pas au centre de recrutement. La police militaire le recherche." % m["nom"])
	emp.refresh()


func _vets_return() -> void:
	var back := []
	var dead := []
	for d in drafted:
		if randf() < (0.65 if bool(d.get("deserteur", false)) else 0.78):
			var m: Dictionary = d.duplicate(true)
			m.erase("deserteur")
			m["id"] = emp.next_man_id
			emp.next_man_id += 1
			m["combat"] = mini(10, int(m.get("combat", 5)) + 3)
			m["loyaute"] = 95.0
			m["poste"] = "libre"
			m["arme"] = ""
			m["protection"] = ""
			m["jusqu"] = 0
			emp.men.append(m)
			back.append(String(m["nom"]))
		else:
			dead.append(String(d["nom"]))
	drafted = []
	var txt: String = ""
	if not back.is_empty():
		txt += "De retour, plus durs et plus fidèles que jamais (combat +3, loyauté 95) : %s." % ", ".join(back)
	if not dead.is_empty():
		txt += ("\n\n" if txt != "" else "") + "Tombés au champ d'honneur : %s." % ", ".join(dead)
	main._event_dialog("Les gars rentrent de la guerre", txt, [["Bienvenue à la maison", func(): pass]])
	emp.refresh()


# ================================================================== BONS DE GUERRE

func bonds_buy_on() -> bool:
	return _d(BONDS_START) and not _d(BONDS_END)


func bond_price() -> float:
	return snappedf(375.0 * _era(), 5.0)


func buy_bond() -> void:
	if not bonds_buy_on() or main.money < bond_price():
		return
	main.money -= bond_price()
	main.book("bons", -bond_price())
	bonds += 1
	bonds_face += bond_price() * 4.0 / 3.0
	_heat(-2.0)
	main.show_banner("Bon de guerre n°%d acheté : remboursé %s après la guerre. Ta respectabilité monte." % [bonds, main._usd(bond_price() * 4.0 / 3.0)])
	emp.refresh()


func redeem() -> void:
	if bonds <= 0 or not _d(BONDS_END):
		return
	main.money += bonds_face
	main.book("bons", bonds_face)
	main.show_banner("Le Trésor rembourse tes bons de guerre : +%s d'argent propre." % main._usd(bonds_face))
	bonds = 0
	bonds_face = 0.0
	emp.refresh()


func gala_cost() -> float:
	return snappedf(400.0 * _era(), 10.0)


func gala() -> void:
	if not bonds_buy_on() or _day() < next_gala or main.money < gala_cost():
		return
	main.money -= gala_cost()
	main.book("bons", -gala_cost())
	next_gala = _day() + 45
	galas += 1
	_heat(-10.0)
	main.reputation = minf(1.5, float(main.reputation) + 0.05)
	_set_mod("Gala des bons de la Victoire", 1, {"clients": 1.6, "tolerance": 1.1})
	var star: String = ["une chanteuse de l'orchestre de Benny Goodman", "une starlette d'Hollywood en tournée", "un champion de boxe en uniforme", "un as de l'aviation décoré"][randi() % 4]
	main.headline("GALA PATRIOTIQUE CHEZ JOE'S", "Avec %s en vedette, la soirée a permis de vendre pour des milliers de dollars de bons de guerre. Le patron de l'établissement pose sur la photo, la main sur le cœur." % star)
	emp.refresh()


func respect_bonus() -> float:
	return minf(15.0, bonds * 1.5) + minf(10.0, galas * 2.0)


func _bonds_day(_parts: Array) -> float:
	return 0.0


# ================================================================== PÉNICILLINE

func peni_on() -> bool:
	return _d(PENI_START) and not _d(PENI_END)


func divert_cost() -> float:
	return snappedf(300.0 * _era(), 5.0)


func divert_peni() -> void:
	var idle: Array = emp.men_at("libre")
	if not peni_on() or idle.is_empty() or main.dirty_cash() < divert_cost():
		return
	main.pay_dirty(divert_cost())
	main.book("penicilline", -divert_cost())
	var m: Dictionary = idle[randi() % idle.size()]
	if randf() < 0.8:
		peni_stock += 40
		peni_heat = minf(100.0, peni_heat + 8.0)
		main.show_banner("%s ressort du dépôt de l'hôpital militaire avec 40 doses de pénicilline." % m["nom"])
	else:
		peni_heat = minf(100.0, peni_heat + 15.0)
		main.show_banner("Le coup a raté ! " + emp._arrest(m, "l'hôpital militaire de Hines"))
	emp.refresh()


func toggle_cut() -> void:
	peni_cut = not peni_cut
	main.show_banner("Les doses sont maintenant %s." % ("coupées au talc et au sucre : presque deux fois plus de ventes… et un vrai risque de mort" if peni_cut else "vendues pures"))
	emp.refresh()


func _peni_day(parts: Array) -> float:
	peni_heat = maxf(0.0, peni_heat - 1.0)
	if peni_stock <= 0:
		return 0.0
	var price := (25.0 if peni_on() else 6.0) * _era()
	var n := mini(peni_stock, 10)
	peni_stock -= n
	var g := n * price * (1.8 if peni_cut else 1.0)
	if peni_cut and randf() < 0.04:
		_evidence(10.0)
		_heat(10.0)
		peni_heat = minf(100.0, peni_heat + 10.0)
		main.reputation = maxf(0.3, float(main.reputation) - 0.1)
		main.headline("UN ENFANT MEURT D'UNE FAUSSE PÉNICILLINE", "Les médecins du Cook County Hospital accusent un réseau de revente de doses « coupées ». La ville entière réclame les coupables.")
		parts.append("scandale de la pénicilline coupée")
	if peni_heat >= 100.0:
		peni_stock = 0
		peni_heat = 40.0
		_evidence(15.0)
		main.headline("LA POLICE MILITAIRE DÉMANTÈLE UN TRAFIC DE PÉNICILLINE", "Des doses volées dans les hôpitaux de l'armée étaient revendues à prix d'or. Le stock a été saisi ; les enquêteurs remontent la filière.")
		parts.append("la police militaire saisit ta pénicilline (preuves +15)")
		return 0.0
	main.book("penicilline", g)
	parts.append("pénicilline %s" % main._usd(g))
	return g


# ================================================================== GI EN PERMISSION ET V-J DAY

func gi_on() -> bool:
	return _d(GI_START) and not _d(GI_END)


func _gi_day(parts: Array) -> void:
	if not vj_done and _d(VJ_DAY):
		vj_done = true
		if not _d([1945, 9, 15]):
			_vj_day()
		return
	if not gi_on():
		return
	_set_mod("Permissionnaires en ville", 1, {"clients": 1.12})
	if randf() < 0.15:
		var dmg := 60.0 * _era()
		main.pay_dirty_first(dmg)
		main.book("evenements", -dmg)
		parts.append("bagarre entre marins et soldats au bar : %s de casse" % main._usd(dmg))
	# la police militaire : un soir sur cinq, puis un soir sur trois à partir de 1944
	if randf() < (0.33 if _d([1944, 1, 1]) else 0.2):
		_set_mod("La police militaire patrouille", 1, {"heat": 0.5})
		mp_pending = true
		parts.append("ce soir, c'est la police militaire qui patrouille, pas les flics")


func _vj_day() -> void:
	_set_mod("V-J Day : la victoire !", 2, {"clients": 1.8, "tolerance": 1.2})
	main.headline("C'EST FINI ! LE JAPON CAPITULE", "Des centaines de milliers de Chicagoans envahissent les rues : klaxons, confettis, marins qui embrassent des inconnues. State Street est noire de monde jusqu'à l'aube.")
	parade()


func parade() -> void:
	# State Street fermée : jeeps, soldats et marins défilent sous une pluie de confettis
	if main.level0 == null:
		return
	var g := Node3D.new()
	main.level0.add_child(g)
	g.position = Vector3(-62, 0, 6.8)
	main._close_street(true)
	main.make_car("jeep", g, Vector3(6.0, 0, 0), 0.0)
	var flag := P.label(g, "★ VICTORY ★", Vector3(6.0, 2.6, 0), 70, Color(1.0, 0.9, 0.5))
	flag.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	flag.rotation.y = PI / 2.0
	for j in 12:
		var p = PERSON.new()
		g.add_child(p)
		var sailor := j % 3 == 0
		p.setup(main, "passant", Color(0.9, 0.9, 0.92) if sailor else Color(0.36, 0.38, 0.24), Color(0.95, 0.95, 0.95) if sailor else Color(0.3, 0.32, 0.2), "marin" if sailor else "calot")
		p.state = "idle"
		p.position = Vector3(1.5 - int(j / 3) * 1.4, 0, -1.0 + (j % 3) * 1.0)
		p.rotation.y = PI / 2.0
	main.make_car("dodge_wc", g, Vector3(-6.5, 0, 0), 0.0)
	# confettis sur toute la rue
	var conf := CPUParticles3D.new()
	conf.amount = 600
	conf.lifetime = 6.0
	conf.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	conf.emission_box_extents = Vector3(60, 0.5, 6)
	conf.direction = Vector3(0, -1, 0)
	conf.spread = 30.0
	conf.gravity = Vector3(0, -0.8, 0)
	conf.initial_velocity_min = 0.2
	conf.initial_velocity_max = 0.8
	var qm := QuadMesh.new()
	qm.size = Vector2(0.08, 0.05)
	var cm := StandardMaterial3D.new()
	cm.vertex_color_use_as_albedo = true
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	qm.material = cm
	conf.mesh = qm
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.2, 0.2))
	grad.set_color(1, Color(0.2, 0.4, 1.0))
	grad.add_point(0.5, Color(1.0, 1.0, 1.0))
	conf.color_initial_ramp = grad
	conf.position = Vector3(0, 9, 3.5)
	main.level0.add_child(conf)
	var tw := g.create_tween()
	tw.tween_property(g, "position:x", 78.0, 90.0)
	tw.tween_callback(_parade_end.bind(g, conf))
	main.show_banner("V-J Day ! State Street est fermée : soldats et marins défilent sous les confettis, le bar ne désemplit pas.")


func _parade_end(g: Node3D, conf: Node3D) -> void:
	if is_instance_valid(g):
		g.queue_free()
	if is_instance_valid(conf):
		conf.queue_free()
	main._close_street(false)


# ================================================================== L'ONGLET

func tab(c: VBoxContainer) -> void:
	c.add_child(main._lbl("Les années 40", 22, GOLD))
	if not any_on():
		c.add_child(main._wrap("Rien ici avant 1938. Viendront les machines à sous, le recel de voitures, les chantiers de la guerre, la conscription, les bons de guerre, la pénicilline et les permissionnaires.", 13, MUTED))
		return
	_tab_slots(c)
	_tab_recel(c)
	_tab_cartel(c)
	_tab_draft(c)
	_tab_bonds(c)
	_tab_peni(c)
	if gi_on():
		c.add_child(HSeparator.new())
		c.add_child(main._lbl("Les permissionnaires", 18, GOLD))
		c.add_child(main._wrap("Soldats et marins en permission remplissent les bars (+12 % de clients). Il y a parfois de la casse, et certains soirs la police militaire patrouille à la place des flics (pression ÷ 2). Le jour de la victoire sur le Japon, la ville entière fera la fête.", 12, MUTED))


func _row(c: VBoxContainer) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	c.add_child(r)
	return r


func _tab_slots(c: VBoxContainer) -> void:
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🎰 Machines à sous clandestines", 18, GOLD))
	c.add_child(main._wrap("Dans l'arrière-salle de tes bars, la recette est pour toi (%s par machine et par jour, argent sale), mais une descente saisit les machines et perturbe le service. Chez un commerçant partenaire, vous partagez moitié-moitié et tout dépend de sa fiabilité.%s" % [main._usd(slot_gain()), " Depuis la loi Johnson (1951), les saisies sont bien plus fréquentes." if _d(JOHNSON_ACT) else ""], 12, MUTED))
	var bl: Array = emp.bars()
	if bl.is_empty():
		c.add_child(main._lbl("Aucun bar à toi pour l'instant.", 13, MUTED))
	for k in bl:
		var kk: String = k
		var r := _row(c)
		r.add_child(main._lbl("Bar de %s : %d / %d machine(s)" % [E.DISTRICTS[k]["nom"], int(slots.get(k, 0)), MAX_SLOTS], 13, CREAM))
		var b = main._btn_s("+1 machine · %s" % main._usd(slot_cost()), func(): add_slot(kk), 12)
		b.disabled = int(slots.get(k, 0)) >= MAX_SLOTS or main.dirty_cash() < slot_cost()
		r.add_child(b)
	c.add_child(main._lbl("Commerçants partenaires (%d / 6)" % partners.size(), 15, GOLD))
	for i in partners.size():
		var p: Dictionary = partners[i]
		var pi: int = i
		var r2 := _row(c)
		r2.add_child(main._lbl("• %s : %d machine(s), fiabilité %d %%" % [p["nom"], int(p["machines"]), int(float(p["fiab"]) * 100)], 13, GREEN if float(p["fiab"]) >= 0.75 else (CREAM if float(p["fiab"]) >= 0.6 else RED)))
		r2.add_child(main._btn("Reprendre les machines", func(): drop_partner(pi), 12))
	for i2 in offers.size():
		var o: Dictionary = offers[i2]
		var oi: int = i2
		var r3 := _row(c)
		r3.add_child(main._lbl("%s propose %d place(s) · fiabilité %d %%" % [o["nom"], int(o["machines"]), int(float(o["fiab"]) * 100)], 13, MUTED))
		var sb = main._btn_s("Installer · %s" % main._usd(slot_cost() * int(o["machines"])), func(): sign_partner(oi), 12)
		sb.disabled = partners.size() >= 6 or main.dirty_cash() < slot_cost() * int(o["machines"])
		r3.add_child(sb)


func _tab_recel(c: VBoxContainer) -> void:
	if not _d(RECEL_START):
		return
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🚗 Recel automobile (Garage Hudson)", 18, GOLD))
	if not recel_on():
		c.add_child(main._wrap("Il faut posséder le Garage Hudson & Fils, sur State Street, pour écouler des voitures volées.", 13, MUTED))
		return
	c.add_child(main._wrap("Pièces détachées : %s par jour environ, peu voyant. Voitures entières maquillées : %s par jour, mais preuves et pression montent plus vite, et une inspection coûte cher." % [main._usd(70.0 * _era()), main._usd(160.0 * _era())], 12, MUTED))
	var r := _row(c)
	var names := ["Arrêter", "Pièces détachées", "Voitures entières"]
	for lv in 3:
		var l2: int = lv
		var b = main._btn(("● " if recel == lv else "") + names[lv], func(): set_recel(l2), 13)
		b.disabled = recel == lv
		r.add_child(b)
	if main.traf != null and main.traf.rationing():
		c.add_child(main._wrap(("✓ Tes camions roulent sur tes propres pneus jusqu'au jour %d : pas de pénurie pour toi." % tires_until) if tires_ok() else "Pénurie de pneus : les matières premières coûtent 8 % de plus à livrer.", 12, GREEN if tires_ok() else RED))


func _tab_cartel(c: VBoxContainer) -> void:
	if not cartel_on():
		return
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🏗 Entente sur les chantiers", 18, GOLD))
	if not cartel:
		c.add_child(main._wrap("Les entrepreneurs se répartissent les marchés de la ville et de l'armée, et gonflent les devis. Toi, tu touches 12 % de chaque chantier terminé (argent sale). Il faut tenir le syndicat du bâtiment (Trafics) ou 6 quartiers.", 12, MUTED))
		var b = main._btn_s("Entrer dans l'entente · %s" % main._usd(cartel_cost()), join_cartel, 14)
		b.disabled = not cartel_ok() or main.dirty_cash() < cartel_cost()
		c.add_child(b)
		return
	c.add_child(main._wrap("Si un entrepreneur fait défaut, tu peux financer la suite (15 % du marché, argent propre) ou laisser le chantier à l'arrêt : pression chaque jour, et scandale au bout de 12 jours.", 12, MUTED))
	for i in sites.size():
		var s: Dictionary = sites[i]
		var si: int = i
		var r := _row(c)
		if String(s["etat"]) == "arret":
			r.add_child(main._lbl("⚠ %s (%s) : À L'ARRÊT depuis %d j" % [s["nom"], s["boite"], int(s["arret"])], 13, RED))
			var fb = main._btn("Financer · %s" % main._usd(site_fund_cost(s)), func(): fund_site(si), 12)
			fb.disabled = main.money < site_fund_cost(s)
			r.add_child(fb)
		else:
			r.add_child(main._lbl("• %s (%s) : marché %s, livré dans %d j, ta part %s" % [s["nom"], s["boite"], main._usd(float(s["valeur"])), int(s["reste"]), main._usd(float(s["valeur"]) * 0.12)], 13, CREAM))


func _tab_draft(c: VBoxContainer) -> void:
	if not _d(DRAFT_START) or (vets_done and drafted.is_empty()):
		return
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🪖 La conscription", 18, GOLD))
	c.add_child(main._wrap("Environ une fois par mois, un de tes hommes reçoit sa feuille de route. Ceux qui partent rentreront en octobre 1945, s'ils survivent.", 12, MUTED))
	if not drafted.is_empty():
		var nn := []
		for d in drafted:
			nn.append(String(d["nom"]))
		c.add_child(main._wrap("Sous les drapeaux : %s." % ", ".join(nn), 13, CREAM))
	if not deserters.is_empty():
		var dn := []
		for id in deserters:
			var m := _find(int(id))
			if not m.is_empty():
				dn.append(String(m["nom"]))
		c.add_child(main._wrap("Déserteurs cachés (recherchés par la police militaire) : %s." % ", ".join(dn), 13, RED))


func _tab_bonds(c: VBoxContainer) -> void:
	if not _d(BONDS_START) or (bonds == 0 and _d(BONDS_END)):
		return
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("🇺🇸 Bons de guerre", 18, GOLD))
	c.add_child(main._wrap("Achetés en argent propre, remboursés avec un tiers en plus après la guerre. Chaque bon fait monter ta respectabilité (+%d pour l'instant) et calme un peu la pression." % int(respect_bonus()), 12, MUTED))
	c.add_child(main._lbl("Bons détenus : %d · remboursement %s" % [bonds, main._usd(bonds_face)], 14, CREAM))
	var r := _row(c)
	if bonds_buy_on():
		var b = main._btn("Acheter un bon · %s" % main._usd(bond_price()), buy_bond, 13)
		b.disabled = main.money < bond_price()
		r.add_child(b)
		var gb = main._btn(("Organiser un gala au bar · %s" % main._usd(gala_cost())) if _day() >= next_gala else "Prochain gala possible le jour %d" % next_gala, gala, 13)
		gb.disabled = _day() < next_gala or main.money < gala_cost()
		r.add_child(gb)
	elif bonds > 0:
		r.add_child(main._btn("Se faire rembourser · %s" % main._usd(bonds_face), redeem, 13))


func _tab_peni(c: VBoxContainer) -> void:
	if not peni_on() and peni_stock <= 0:
		return
	c.add_child(HSeparator.new())
	c.add_child(main._lbl("💉 Pénicilline de contrebande", 18, GOLD))
	c.add_child(main._wrap("Réservée à l'armée, elle vaut une fortune auprès des hôpitaux et des médecins de ville. Un homme libre détourne un lot de 40 doses ; tu en vends 10 par jour (%s la dose, argent sale). Coupée, elle rapporte presque le double… mais elle peut tuer." % main._usd(25.0 * _era()), 12, MUTED))
	c.add_child(main._lbl("Stock : %d doses · enquête de la police militaire : %d / 100" % [peni_stock, int(peni_heat)], 14, RED if peni_heat > 60.0 else CREAM))
	var r := _row(c)
	if peni_on():
		var b = main._btn_s("Détourner un lot · %s (80 %%)" % main._usd(divert_cost()), divert_peni, 13)
		b.disabled = emp.men_at("libre").is_empty() or main.dirty_cash() < divert_cost()
		r.add_child(b)
	r.add_child(main._btn("Vendre pure" if peni_cut else "Couper les doses", toggle_cut, 13))


# ================================================================== SAUVEGARDE

func save_data() -> Dictionary:
	return {"slots": slots, "partners": partners, "offers": offers, "offers_day": offers_day, "recel": recel, "tires_off": tires_offered, "tires_until": tires_until,
		"cartel": cartel, "sites": sites, "next_draft": next_draft, "drafted": drafted, "deserters": deserters, "vets": vets_done,
		"bonds": bonds, "bonds_face": bonds_face, "galas": galas, "next_gala": next_gala, "peni": peni_stock, "peni_cut": peni_cut, "peni_heat": peni_heat, "vj": vj_done}


func load_data(d: Dictionary) -> void:
	slots = {}
	var s = d.get("slots", {})
	if typeof(s) == TYPE_DICTIONARY:
		for k in s:
			if E.DISTRICTS.has(String(k)):
				slots[String(k)] = int(s[k])
	partners = []
	for p in d.get("partners", []):
		if typeof(p) == TYPE_DICTIONARY:
			partners.append({"nom": String(p.get("nom", "?")), "fiab": float(p.get("fiab", 0.7)), "machines": int(p.get("machines", 1))})
	offers = []
	for o in d.get("offers", []):
		if typeof(o) == TYPE_DICTIONARY:
			offers.append({"nom": String(o.get("nom", "?")), "fiab": float(o.get("fiab", 0.7)), "machines": int(o.get("machines", 1))})
	offers_day = int(d.get("offers_day", -99))
	recel = int(d.get("recel", 0))
	tires_offered = bool(d.get("tires_off", false))
	tires_until = int(d.get("tires_until", 0))
	cartel = bool(d.get("cartel", false))
	sites = []
	for st in d.get("sites", []):
		if typeof(st) == TYPE_DICTIONARY:
			sites.append({"nom": String(st.get("nom", "?")), "boite": String(st.get("boite", "?")), "valeur": float(st.get("valeur", 0.0)), "jours": int(st.get("jours", 10)),
				"reste": int(st.get("reste", 1)), "etat": String(st.get("etat", "ok")), "arret": int(st.get("arret", 0))})
	next_draft = int(d.get("next_draft", 0))
	drafted = []
	for m in d.get("drafted", []):
		if typeof(m) == TYPE_DICTIONARY:
			drafted.append(m)
	deserters = []
	for id in d.get("deserters", []):
		deserters.append(int(id))
	vets_done = bool(d.get("vets", false))
	bonds = int(d.get("bonds", 0))
	bonds_face = float(d.get("bonds_face", 0.0))
	galas = int(d.get("galas", 0))
	next_gala = int(d.get("next_gala", 0))
	peni_stock = int(d.get("peni", 0))
	peni_cut = bool(d.get("peni_cut", false))
	peni_heat = float(d.get("peni_heat", 0.0))
	vj_done = bool(d.get("vj", false))
