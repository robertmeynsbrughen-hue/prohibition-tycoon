extends Node
## Les succès (achievements). Ils sont gardés pour toutes les parties (user://succes.json), et transmis à Steam
## si le module GodotSteam est présent (même identifiants, en majuscules).

const E := preload("res://scripts/empire_data.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const GREEN := Color(0.55, 0.9, 0.5)
const FILE := "user://succes.json"

const LIST := [
	["premier_quartier", "Le quartier est à nous", "Prendre ton premier quartier."],
	["dix_quartiers", "Une famille qui compte", "Tenir 10 quartiers."],
	["trente_quartiers", "L'empire", "Tenir 30 quartiers."],
	["trois_villes", "Le syndicat national", "Être installé dans 3 villes."],
	["toutes_villes", "D'un océan à l'autre", "Être installé dans toutes les villes."],
	["riche", "Cent mille dollars", "Avoir une fortune visible de 100 000 $."],
	["millionnaire", "Millionnaire", "Avoir une fortune visible d'un million de dollars."],
	["sale", "Les poches pleines", "Avoir 50 000 $ d'argent sale en caisse."],
	["abrogation", "Survivre à la Prohibition", "Arriver en 1934 avec la famille debout."],
	["licence", "Tout est légal", "Obtenir la licence du bar de Joe's."],
	["entrepot", "La 12e rue", "Acheter l'entrepôt."],
	["etage", "Le bureau du patron", "Acheter l'étage de Joe's."],
	["casino_sous_sol", "Faites vos jeux", "Ouvrir le casino du sous-sol."],
	["salon", "Le Salon Rouge", "Ouvrir le Salon Rouge."],
	["famille_complete", "La table des lieutenants", "Avoir les cinq lieutenants."],
	["organigramme", "La pyramide", "Nommer un bras droit et trois caporegimes."],
	["scission", "Diviser pour régner", "Provoquer la scission d'une famille rivale."],
	["transfuge", "Changer de camp", "Débaucher un lieutenant rival."],
	["rival_mort", "Il n'en restera qu'un", "Anéantir une famille rivale."],
	["decimation", "La grande purge", "Anéantir 10 familles rivales."],
	["maison_close", "Les filles de la ville", "Ouvrir une maison close."],
	["casinos_villes", "La banque gagne toujours", "Tenir 3 casinos clandestins."],
	["quartier", "Le bienfaiteur de Maxwell Street", "Acheter les six petits commerces du quartier."],
	["bienfaiteur", "Un homme de cœur", "Atteindre +20 de respectabilité grâce à la charité."],
	["mirage", "Le Mirage d'Or", "Ouvrir l'hôtel-casino de Las Vegas."],
	["suisse", "Un chalet en Suisse", "Acheter la villa Belvédère, à Montreux."],
	["proprio", "Propriétaire", "Posséder quatre immeubles."],
	["wallstreet", "Le loup de LaSalle Street", "Réaliser 50 000 $ de plus-values."],
	["fisc", "Le contribuable modèle", "Survivre à trois contrôles fiscaux."],
	["taupe", "Il y a un rat", "Démasquer une taupe du FBI."],
	["coalition", "Seul contre tous", "Repousser une coalition de familles sans perdre un quartier."],
	["journal", "Le quatrième pouvoir", "Posséder un journal."],
	["respect", "Don", "Atteindre 80 de respectabilité."],
	["heritier", "La dynastie", "Passer la main à un héritier."],
	["annees50", "Les années 50", "Arriver en 1950."],
	["annees60", "Les années 60", "Arriver en 1960."],
	["intouchable", "L'intouchable", "Arriver en 1960 sans jamais avoir été condamné."],
	["fin", "Le dernier parrain", "Arriver en 1969."],
]

var main
var emp
var got := {}                   # id -> date (texte)


func setup(m, e) -> void:
	main = m
	emp = e
	_load()


func _load() -> void:
	if not FileAccess.file_exists(FILE):
		return
	var f := FileAccess.open(FILE, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(d) == TYPE_DICTIONARY:
		for k in d:
			got[String(k)] = String(d[k])


func _save() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(got))
		f.close()


func _info(id: String) -> Array:
	for a in LIST:
		if a[0] == id:
			return a
	return []


func unlock(id: String) -> void:
	if got.has(id):
		return
	var a := _info(id)
	if a.is_empty():
		return
	var dt: Array = main.cal_date()
	got[id] = "%02d/%02d/%d" % [int(dt[2]), int(dt[1]), int(dt[0])]
	_save()
	main.show_banner("🏆 Succès débloqué : %s — %s" % [a[1], a[2]])
	main.play_sfx("cash", -4.0)
	if Engine.has_singleton("Steam"):
		var st = Engine.get_singleton("Steam")
		st.call("setAchievement", id.to_upper())
		st.call("storeStats")


func _dead_rivals() -> int:
	var n := 0
	for r in emp.rivals:
		if not emp.rivals[r]["alive"]:
			n += 1
	return n


func check() -> void:
	if main == null or emp == null or bool(main.in_title):
		return
	var y := int(main.cal_date()[0])
	var w := float(main.money) + float(main.dirty_cash()) + float(emp.parrain)
	if main.bourse != null:
		w += float(main.bourse.value())
	var tests := {
		"premier_quartier": emp.owned().size() >= 1,
		"dix_quartiers": emp.owned(false).size() >= 10,
		"trente_quartiers": emp.owned(false).size() >= 30,
		"trois_villes": emp.cities_open.size() >= 3,
		"toutes_villes": emp.cities_open.size() >= E.CITIES.size(),
		"riche": w >= 100000.0,
		"millionnaire": w >= 1000000.0,
		"sale": main.dirty_cash() >= 50000.0,
		"abrogation": y >= 1934,
		"licence": bool(main.licensed),
		"entrepot": bool(main.warehouse_owned),
		"etage": bool(main.etage),
		"casino_sous_sol": bool(main.casino),
		"salon": int(main.annex_level) >= 2,
		"famille_complete": main.pol.lts.size() >= 5,
		"organigramme": main.org != null and main.org.has_sotto() and main.org.capos.size() >= 3,
		"scission": main.org != null and int(main.org.scissions) >= 1,
		"transfuge": main.org != null and int(main.org.transfuges) >= 1,
		"rival_mort": _dead_rivals() >= 1,
		"decimation": _dead_rivals() >= 10,
		"maison_close": emp.brothels.size() >= 1,
		"casinos_villes": emp.casinos.size() >= 3,
		"quartier": main.qrt != null and main.qrt.owned.size() >= 6,
		"bienfaiteur": main.qrt != null and float(main.qrt.charity) >= 20.0,
		"journal": main.jrn != null and bool(main.jrn.paper),
		"respect": int(main.dyn.respect()) >= 80,
		"heritier": int(main.dyn.generation) >= 1,
		"annees50": y >= 1950,
		"annees60": y >= 1960,
		"intouchable": y >= 1960 and int(emp.convictions) == 0,
		"fin": y >= 1969,
	}
	for id in tests:
		if bool(tests[id]):
			unlock(String(id))


func on_day() -> String:
	check()
	return ""


func tab(c: VBoxContainer) -> void:
	check()
	c.add_child(main._lbl("🏆 Succès : %d / %d" % [got.size(), LIST.size()], 20, GOLD))
	c.add_child(main._wrap("Ils restent acquis d'une partie à l'autre.", 12, MUTED))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 4)
	c.add_child(grid)
	for a in LIST:
		var on := got.has(a[0])
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.custom_minimum_size.x = 450
		v.add_child(main._lbl(("🏆 " if on else "🔒 ") + String(a[1]), 15, GREEN if on else CREAM))
		v.add_child(main._lbl("      " + String(a[2]) + (("  (le %s)" % got[a[0]]) if on else ""), 11, MUTED))
		grid.add_child(v)
