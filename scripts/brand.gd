extends Node
## Ta propre marque d'alcool après l'abrogation (décembre 1933) : licence fédérale de distillateur, nom, étiquettes,
## et contrats de livraison avec les épiceries, les hôtels et les clubs. Tout cet argent est propre (et déclaré).

const D := preload("res://scripts/data.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const GREEN := Color(0.55, 0.9, 0.5)
const RED := Color(1.0, 0.45, 0.35)

const PERMIT_PRICE := 2500.0
const NAMES := ["Old Maxwell", "Windy City Gold", "State Street Reserve", "Lake Michigan Club", "Joe's Finest", "Chicago Crown", "Prairie Rose", "Black Fedora"]
const LABELS := [
	{"nom": "Étiquette imprimée", "prix": 0.0, "mult": 1.0},
	{"nom": "Étiquette dorée en relief", "prix": 400.0, "mult": 1.15},
	{"nom": "Bouteille gravée et bouchon de liège", "prix": 1200.0, "mult": 1.3},
	{"nom": "Coffrets et réclames dans les magazines", "prix": 3000.0, "mult": 1.5},
]
const CLIENTS := [
	{"nom": "Épicerie Novak, Milwaukee Avenue", "type": "epicerie", "rep": 0},
	{"nom": "Épicerie fine Marshall's", "type": "epicerie", "rep": 10},
	{"nom": "Chaîne d'épiceries A&B (12 magasins)", "type": "epicerie", "rep": 30},
	{"nom": "Restaurant Le Berghoff", "type": "restaurant", "rep": 15},
	{"nom": "Hôtel Stevens", "type": "hotel", "rep": 25},
	{"nom": "Hôtel Drake", "type": "hotel", "rep": 45},
	{"nom": "Palmer House", "type": "hotel", "rep": 60},
	{"nom": "Club des officiers de Fort Sheridan", "type": "club", "rep": 35},
	{"nom": "Union League Club", "type": "club", "rep": 70},
]
const TYPE_INFO := {
	"epicerie": {"mult": 1.15, "alcools": ["gin", "whisky", "biere"], "qte": [3, 8]},
	"restaurant": {"mult": 1.3, "alcools": ["whisky", "rhum", "biere", "gin"], "qte": [2, 5]},
	"hotel": {"mult": 1.5, "alcools": ["bourbon", "whisky", "rhum", "gin"], "qte": [3, 7]},
	"club": {"mult": 1.7, "alcools": ["bourbon", "whisky"], "qte": [2, 4]},
}

var main
var permit := false
var brand_name := ""
var label_lvl := 0
var reputation := 0.0           # 0 à 100
var offers: Array = []          # {client, type, sp, qte, jours, prix}
var contracts: Array = []       # idem + "reste", "rates"
var offers_day := -99
var heritage := false           # la première bouteille de Joe's est exposée à la distillerie : la marque a une histoire
var today := 0.0
var bilan := {"complets": 0, "avec_rates": 0, "rompus": 0}    # contrats terminés, par issue
var sign_node: Node3D
var name_edit: LineEdit


func setup(m) -> void:
	main = m


func available() -> bool:
	return main.repealed()


func active() -> bool:
	return permit and brand_name != ""


func buy_permit() -> void:
	if permit or not available() or main.money < PERMIT_PRICE:
		return
	main.money -= PERMIT_PRICE
	main.book("achats", -PERMIT_PRICE)
	permit = true
	main.play_sfx("cash", -6.0)
	main.show_banner("Licence fédérale de distillateur obtenue : ta distillerie est désormais légale. Choisis un nom de marque !")
	main._refresh_office()


func set_brand_name(n: String) -> void:
	n = n.strip_edges()
	if n.length() < 3 or not permit:
		return
	var first := brand_name == ""
	brand_name = n.substr(0, 28)
	_sign()
	if first:
		main.headline("UNE NOUVELLE MARQUE À CHICAGO", "« %s » arrive chez les épiciers et dans les hôtels de la ville. Ses fondateurs jurent n'avoir jamais vu un alambic avant l'abrogation." % brand_name)
		_new_offers()
	main._refresh_office()


func buy_label() -> void:
	if label_lvl >= LABELS.size() - 1:
		return
	var nx: Dictionary = LABELS[label_lvl + 1]
	if main.money < float(nx["prix"]):
		return
	main.money -= float(nx["prix"])
	main.book("publicite", -float(nx["prix"]))
	label_lvl += 1
	reputation = minf(100.0, reputation + 5.0)
	main.show_banner("Nouvelle présentation pour %s : %s. Les contrats paieront mieux." % [brand_name, String(nx["nom"]).to_lower()])
	main._refresh_office()


func bottle_price(sp: String, typ: String) -> float:
	return float(main.wholesale_price(sp)) * float(TYPE_INFO[typ]["mult"]) * float(LABELS[label_lvl]["mult"]) * (1.0 + reputation / 200.0) * (1.1 if heritage else 1.0)


func add_hotel_offer(who: String) -> Dictionary:
	# le gros contrat proposé par un hôtelier rencontré au manoir : en tête des propositions, à saisir dans le Bureau
	var sps := ["bourbon", "whisky", "gin", "rhum"]
	var sp: String = sps[randi() % sps.size()]
	var o := {"client": who, "type": "hotel", "sp": sp, "qte": randi_range(12, 20), "jours": 20, "prix": snappedf(bottle_price(sp, "hotel") * 1.25, 0.05), "prestige": true, "jour": int(main.day)}
	offers.push_front(o)
	return o


func _new_offers() -> void:
	# le contrat de l'hôtelier du manoir reste proposé 10 jours
	offers = offers.filter(func(o): return bool(o.get("prestige", false)) and int(main.day) - int(o.get("jour", 0)) < 10)
	offers_day = int(main.day)
	var pool := []
	for c in CLIENTS:
		if float(c["rep"]) <= reputation + 5.0 and not _has_client(String(c["nom"])):
			pool.append(c)
	pool.shuffle()
	for i in mini(3, pool.size()):
		var c: Dictionary = pool[i]
		var ti: Dictionary = TYPE_INFO[c["type"]]
		var sps: Array = ti["alcools"]
		var sp: String = sps[randi() % sps.size()]
		var q := randi_range(int(ti["qte"][0]), int(ti["qte"][1]))
		offers.append({"client": c["nom"], "type": c["type"], "sp": sp, "qte": q, "jours": randi_range(5, 12), "prix": snappedf(bottle_price(sp, String(c["type"])), 0.05)})


func _has_client(n: String) -> bool:
	for c in contracts:
		if String(c["client"]) == n:
			return true
	return false


func accept(i: int) -> void:
	if i < 0 or i >= offers.size() or contracts.size() >= 2 + label_lvl:
		return
	var o: Dictionary = offers[i]
	o["reste"] = int(o["jours"])
	o["rates"] = 0
	contracts.append(o)
	offers.remove_at(i)
	main.show_banner("Contrat signé avec %s : %d bouteilles de %s par jour pendant %d jours." % [o["client"], int(o["qte"]), D.SPIRIT_NAME[o["sp"]].to_lower(), int(o["jours"])])
	main._refresh_office()


func _take(sp: String, n: int) -> int:
	# on livre depuis l'entrepôt, puis depuis la cave du bar
	var got := mini(n, int(main.wh_bottles[sp]))
	main.wh_bottles[sp] = int(main.wh_bottles[sp]) - got
	if got < n:
		var cave := mini(n - got, int(main.verres[sp]) / 10)
		main.verres[sp] = int(main.verres[sp]) - cave * 10
		got += cave
	return got


func on_day() -> String:
	today = 0.0
	if not active():
		return ""
	if int(main.day) - offers_day >= 5 or offers.is_empty():
		_new_offers()
	var miss := 0
	for c in contracts.duplicate():
		var spk := String(c["sp"])
		var had_wh := int(main.wh_bottles[spk])
		var had_cave := int(main.verres[spk]) / 10
		var got := _take(spk, int(c["qte"]))
		var gain := got * float(c["prix"])
		today += gain
		if got < int(c["qte"]):
			c["rates"] = int(c["rates"]) + 1
			miss += 1
			reputation = maxf(0.0, reputation - 3.0)
			var pen := (int(c["qte"]) - got) * float(c["prix"]) * 0.5
			main.money -= pen
			main.book("marque", -pen)
			c["dernier_rate"] = {"jour": int(main.day), "livre": got, "qte": int(c["qte"]), "wh": had_wh, "cave": had_cave, "pen": pen}
			main.show_banner("Livraison ratée pour %s : %s" % [c["client"], miss_reason(c)])
			if int(c["rates"]) >= 3:
				contracts.erase(c)
				bilan["rompus"] = int(bilan["rompus"]) + 1
				main.headline("%s ROMPT AVEC %s" % [String(c["client"]).to_upper(), brand_name.to_upper()], "Trop de livraisons manquées : le client se tourne vers la concurrence. La réputation de la marque en prend un coup.")
				reputation = maxf(0.0, reputation - 8.0)
				continue
		else:
			reputation = minf(100.0, reputation + 0.6)
		c["reste"] = int(c["reste"]) - 1
		if int(c["reste"]) <= 0:
			contracts.erase(c)
			if int(c["rates"]) == 0:
				# livraisons complètes du premier au dernier jour : seul cas qui donne le bonus de fin
				bilan["complets"] = int(bilan["complets"]) + 1
				reputation = minf(100.0, reputation + 3.0)
				main.show_banner("Contrat honoré sans un seul raté avec %s : bonus de réputation (+3). %s : %d." % [c["client"], brand_name, int(reputation)])
			else:
				bilan["avec_rates"] = int(bilan["avec_rates"]) + 1
				main.show_banner("Contrat terminé avec %s, mais avec %d livraison(s) ratée(s) : pas de bonus de fin." % [c["client"], int(c["rates"])])
	if today > 0.0:
		main.money += today
		main.book("marque", today)
		if main.com != null:
			main.com.declare(today)
		main.storage_dirty = true
	if today <= 0.0 and miss == 0:
		return ""
	return "marque %s %s%s" % [brand_name, main._usd(today), (" (%d livraison(s) manquée(s))" % miss) if miss > 0 else ""]


func miss_reason(c: Dictionary) -> String:
	var r = c.get("dernier_rate", {})
	if typeof(r) != TYPE_DICTIONARY or r.is_empty():
		return "pas assez de bouteilles en stock le jour de la livraison."
	var sp: String = String(D.SPIRIT_NAME[c["sp"]]).to_lower()
	var txt: String = "seulement %d bouteille(s) de %s livrée(s) sur %d. Il n'y avait que %d bouteille(s) à l'entrepôt et %d dans la cave du bar (10 verres = 1 bouteille)." % [int(r["livre"]), sp, int(r["qte"]), int(r["wh"]), int(r["cave"])]
	if int(r["wh"]) == 0 and int(r["cave"]) == 0:
		txt += " Ton stock de %s était à zéro : lance-le sur un alambic ou garde des bouteilles en réserve." % sp
	else:
		txt += " Produis plus de %s ou vends-en moins au comptoir." % sp
	return txt + " Pénalité : %s." % main._usd(float(r["pen"]))


# ------------------------------------------------------------------ l'onglet du Bureau

func tab(box: VBoxContainer) -> void:
	box.add_child(main._lbl("Ta marque d'alcool", 20, GOLD))
	if not available():
		box.add_child(main._wrap("Tant que la Prohibition dure, impossible de vendre une bouteille au grand jour. Après l'abrogation (décembre 1933), tu pourras légaliser ta distillerie, créer ta marque et signer des contrats avec les épiceries, les restaurants, les hôtels et les clubs.", 13, MUTED))
		return
	if not permit:
		box.add_child(main._wrap("L'abrogation est passée : avec une licence fédérale de distillateur, tes alambics deviennent une vraie entreprise. Tu choisis un nom, une présentation, et tu livres chaque jour les clients sous contrat (argent propre, déclaré aux impôts).", 13, MUTED))
		var b = main._btn("Obtenir la licence fédérale de distillateur · %s" % main._usd(PERMIT_PRICE), buy_permit, 15)
		b.disabled = main.money < PERMIT_PRICE
		box.add_child(b)
		return
	# nom de la marque
	var nr := HBoxContainer.new()
	nr.add_theme_constant_override("separation", 8)
	nr.add_child(main._lbl("Nom :", 15, CREAM))
	name_edit = LineEdit.new()
	name_edit.custom_minimum_size = Vector2(260, 0)
	name_edit.text = brand_name if brand_name != "" else NAMES[0]
	name_edit.max_length = 28
	nr.add_child(name_edit)
	nr.add_child(main._btn("Valider le nom", func(): set_brand_name(name_edit.text), 13))
	box.add_child(nr)
	var sug := HBoxContainer.new()
	sug.add_theme_constant_override("separation", 4)
	for nm in NAMES:
		var snm: String = nm
		sug.add_child(main._btn(nm, func(): name_edit.text = snm, 11))
	box.add_child(sug)
	if brand_name == "":
		box.add_child(main._lbl("Choisis un nom pour lancer la marque.", 13, MUTED))
		return
	box.add_child(main._lbl("« %s » · réputation %d/100 · %s · contrats %d/%d" % [brand_name, int(reputation), LABELS[label_lvl]["nom"], contracts.size(), 2 + label_lvl], 15, GREEN))
	if label_lvl < LABELS.size() - 1:
		var nx: Dictionary = LABELS[label_lvl + 1]
		var lb = main._btn("Améliorer la présentation : %s · %s (prix ×%s, +1 contrat)" % [nx["nom"], main._usd(float(nx["prix"])), str(nx["mult"])], buy_label, 13)
		lb.disabled = main.money < float(nx["prix"])
		box.add_child(lb)
	box.add_child(main._lbl("Hier : %s de ventes. Les bouteilles partent de l'entrepôt, puis de la cave du bar." % main._usd(today), 12, MUTED))
	box.add_child(HSeparator.new())
	box.add_child(main._lbl("Contrats en cours", 16, GOLD))
	box.add_child(main._lbl("Contrats terminés : %d honoré(s) sans raté (bonus de fin) · %d terminé(s) avec des ratés (sans bonus) · %d rompu(s) par le client" % [int(bilan["complets"]), int(bilan["avec_rates"]), int(bilan["rompus"])], 12, MUTED))
	if contracts.is_empty():
		box.add_child(main._lbl("Aucun.", 13, MUTED))
	for c in contracts:
		box.add_child(main._lbl("• %s : %d × %s/jour à %s · encore %d jours%s" % [c["client"], int(c["qte"]), D.SPIRIT_NAME[c["sp"]], main._usd(float(c["prix"])), int(c["reste"]), ("  ⚠ %d / 3 ratés" % int(c["rates"])) if int(c["rates"]) > 0 else ""], 13, CREAM))
		if int(c["rates"]) > 0:
			var r = c.get("dernier_rate", {})
			var when := (" (jour %d)" % int(r["jour"])) if typeof(r) == TYPE_DICTIONARY and r.has("jour") else ""
			box.add_child(main._wrap("    Dernier raté%s : %s À 3 ratés, le client rompt le contrat." % [when, miss_reason(c)], 12, Color(0.95, 0.55, 0.4)))
	box.add_child(HSeparator.new())
	box.add_child(main._lbl("Propositions (renouvelées tous les 5 jours ; les grands hôtels et les clubs veulent une marque réputée)", 16, GOLD))
	for i in offers.size():
		var o: Dictionary = offers[i]
		var oi: int = i
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		var stock := int(main.wh_bottles[o["sp"]]) + int(main.verres[o["sp"]]) / 10
		r.add_child(main._fixed(main._lbl("%s : %d × %s/jour, %d jours, %s la bouteille (en stock : %d)" % [o["client"], int(o["qte"]), D.SPIRIT_NAME[o["sp"]], int(o["jours"]), main._usd(float(o["prix"])), stock], 13, CREAM), 640))
		var ab = main._btn("Signer", func(): accept(oi), 13)
		ab.disabled = contracts.size() >= 2 + label_lvl
		r.add_child(ab)
		box.add_child(r)


# ------------------------------------------------------------------ l'enseigne sur l'entrepôt

func _sign() -> void:
	if sign_node != null and is_instance_valid(sign_node):
		sign_node.queue_free()
	sign_node = null
	if main.level0 != null and main.warehouse_owned and brand_name != "":
		main._build_site()             # la façade de l'entrepôt prend le nom de la marque
	if brand_name == "" or main.level0 == null:
		return
	sign_node = Node3D.new()
	main.level0.add_child(sign_node)
	var l := Label3D.new()
	l.text = "%s DISTILLING Co." % brand_name.to_upper()
	if main.brewery and main.hq != null and String(main.hq.mode) != "":
		l.visible = false             # l'ancien entrepôt a sa propre enseigne (ancien_entrepot.gd)
	l.font_size = 64
	l.pixel_size = 0.006
	l.position = Vector3(17.0, 5.35, -12.75)      # en haut du mur du fond de l'entrepôt (WH_X = 17)
	l.modulate = Color(1.0, 0.85, 0.5)
	l.outline_size = 8
	l.outline_modulate = Color(0.15, 0.08, 0.02)
	sign_node.add_child(l)


func save_data() -> Dictionary:
	return {"permit": permit, "nom": brand_name, "label": label_lvl, "rep": reputation, "offers": offers, "contracts": contracts, "offers_day": offers_day, "heritage": heritage, "bilan": bilan}


func load_data(d: Dictionary) -> void:
	permit = bool(d.get("permit", false))
	brand_name = String(d.get("nom", ""))
	label_lvl = clampi(int(d.get("label", 0)), 0, LABELS.size() - 1)
	reputation = float(d.get("rep", 0.0))
	heritage = bool(d.get("heritage", false))
	var bl = d.get("bilan", {})
	if typeof(bl) == TYPE_DICTIONARY:
		for bk in bilan:
			bilan[bk] = int(bl.get(bk, 0))
	offers = []
	for o in d.get("offers", []):
		if typeof(o) == TYPE_DICTIONARY and D.SPIRIT_NAME.has(String(o.get("sp", ""))):
			offers.append(o)
	contracts = []
	for c in d.get("contracts", []):
		if typeof(c) == TYPE_DICTIONARY and D.SPIRIT_NAME.has(String(c.get("sp", ""))):
			contracts.append(c)
	offers_day = int(d.get("offers_day", -99))
	_sign()
