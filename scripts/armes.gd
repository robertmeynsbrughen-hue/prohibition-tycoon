extends Node
## Le trafic d'armes : les surplus de l'armée (1945-1950), rachetés à bas prix pour équiper tes hommes ou les revendre,
## et les cargaisons pour Cuba (1953-1958), au choix pour les rebelles ou pour le gouvernement Batista.
## En janvier 1959, le camp que tu as soutenu décide de ce qui reste de tes affaires à La Havane.

const E := preload("res://scripts/empire_data.gd")
const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 0.9, 0.5)

const SURPLUS := ["thompson", "garand", "carbine", "colt1911", "pompe", "casque", "flak"]
const DEPOTS := ["dépôt de Fort Sheridan", "arsenal de Rock Island", "camp de démobilisation de Fort Dix", "entrepôt naval de Great Lakes", "dépôt de l'intendance de Brooklyn"]

var main
var emp
var lots: Array = []            # offres de surplus : {id, qte, prix, depot}
var lots_day := 0
var bought := 0
var rebels := 0                 # armes livrées aux rebelles de la Sierra Maestra
var batista := 0                # armes livrées au gouvernement
var cuba_done := false
var ship_cd := 0


func setup(m, e) -> void:
	main = m
	emp = e


func _day() -> int:
	return int(main.day)


func _y() -> float:
	var d: Array = main.cal_date()
	return float(d[0]) + (float(d[1]) - 1.0) / 12.0


func surplus_open() -> bool:
	return _y() >= 1945.6 and _y() < 1951.0


func cuba_open() -> bool:
	return _y() >= 1953.5 and _y() < 1959.0 and (emp.city_open("nola") or emp.city_open("havane"))


func _price(id: String) -> float:
	return float(E.EQUIP[id]["prix"]) * float(main.era_price_mult())


func guns_in_stock() -> int:
	var n := 0
	for id in emp.armory:
		if E.EQUIP.has(id) and String(E.EQUIP[id]["slot"]) == "arme":
			n += int(emp.armory[id])
	return n


# ================================================================== LA JOURNÉE

func on_day() -> String:
	if surplus_open() and (lots.is_empty() or _day() >= lots_day):
		_new_lots()
	elif not surplus_open():
		lots = []
	if not cuba_done and _y() >= 1959.0 and (rebels > 0 or batista > 0 or emp.city_open("havane")):
		_revolution()
	return ""


func _new_lots() -> void:
	lots = []
	lots_day = _day() + 8
	var ids: Array = SURPLUS.duplicate()
	ids.shuffle()
	for i in 3:
		var id: String = ids[i]
		if not E.EQUIP.has(id):
			continue
		var q := randi_range(5, 20)
		lots.append({"id": id, "qte": q, "prix": snappedf(_price(id) * randf_range(0.25, 0.45), 1.0), "depot": DEPOTS[randi() % DEPOTS.size()]})


# ================================================================== LES SURPLUS

func buy_lot(i: int) -> void:
	if i < 0 or i >= lots.size():
		return
	var l: Dictionary = lots[i]
	var cost := float(l["prix"]) * int(l["qte"])
	if main.dirty_cash() < cost:
		return
	main.pay_dirty(cost)
	main.book("armes", -cost)
	emp.armory[String(l["id"])] = int(emp.armory.get(String(l["id"]), 0)) + int(l["qte"])
	bought += int(l["qte"])
	lots.remove_at(i)
	emp.evidence = minf(100.0, float(emp.evidence) + 0.5)
	var txt := "%d × %s, sortis du %s par un sergent qui a « mal compté »." % [int(l["qte"]), E.EQUIP[l["id"]]["nom"], l["depot"]]
	if randf() < 0.08:
		emp.evidence = minf(100.0, float(emp.evidence) + 6.0)
		txt += " Mais la police militaire (CID) enquête sur les disparitions : preuves +6."
	main.show_banner(txt)
	emp.refresh()


func sell(id: String, n: int) -> void:
	n = mini(n, int(emp.armory.get(id, 0)))
	if n <= 0:
		return
	emp.armory[id] = int(emp.armory[id]) - n
	var g := _price(id) * 0.75 * n
	main.money += g
	main.book("armes", g)
	emp.dirty_income(g)
	main.show_banner("%d × %s revendus au marché noir : %s." % [n, E.EQUIP[id]["nom"], main._usd(g)])
	emp.refresh()


# ================================================================== CUBA

func _take_guns(n: int) -> float:
	# prend n armes dans l'armurerie, les moins chères d'abord ; renvoie leur valeur
	var ids: Array = []
	for id in emp.armory:
		if E.EQUIP.has(id) and String(E.EQUIP[id]["slot"]) == "arme" and int(emp.armory[id]) > 0:
			ids.append(String(id))
	ids.sort_custom(func(a, b): return float(E.EQUIP[a]["prix"]) < float(E.EQUIP[b]["prix"]))
	var v := 0.0
	for id2 in ids:
		while n > 0 and int(emp.armory[id2]) > 0:
			emp.armory[id2] = int(emp.armory[id2]) - 1
			v += _price(id2)
			n -= 1
	return v


func ship(side: String, n: int) -> void:
	if not cuba_open() or _day() < ship_cd or guns_in_stock() < n:
		return
	ship_cd = _day() + 4
	var value := _take_guns(n)
	var risk := 0.15 if side == "rebelles" else 0.05
	var port := "La Nouvelle-Orléans" if emp.city_open("nola") else "La Havane"
	if randf() < risk:
		emp.evidence = minf(100.0, float(emp.evidence) + 4.0)
		main.headline("CARGAISON D'ARMES SAISIE DANS LE GOLFE DU MEXIQUE", "Les garde-côtes ont arraisonné un chalutier parti de %s : %d fusils et mitraillettes dissimulés sous la glace et le poisson." % [port, n])
		emp.refresh()
		return
	var g := value * (1.7 if side == "rebelles" else 1.25)
	main.money += g
	main.book("armes", g)
	emp.dirty_income(g)
	if side == "rebelles":
		rebels += n
		main.show_banner("%d armes débarquées de nuit sur une plage de l'Oriente pour les Barbudos de la Sierra Maestra : %s." % [n, main._usd(g)])
	else:
		batista += n
		main.show_banner("%d armes livrées aux casernes de Batista, par un colonel qui paie bien : %s." % [n, main._usd(g)])
	emp.refresh()


func _revolution() -> void:
	cuba_done = true
	var havana_ks: Array = []
	for k in emp.districts:
		if emp.city_of(k) == "havane" and String(emp.districts[k]["owner"]) == "joueur" and not emp.is_home(k):
			havana_ks.append(k)
	if rebels > batista and rebels > 0:
		# les Barbudos se souviennent de leurs amis : on garde la ville, mais les casinos seront nationalisés
		var comp := 250000.0
		if main.eur != null and bool(main.eur.account):
			main.eur.chf = float(main.eur.chf) + comp
		main.headline("CASTRO ENTRE À LA HAVANE", "Batista a fui à Saint-Domingue. Les révolutionnaires saluent « les amis américains qui ont aidé la Sierra Maestra ». Les casinos de la famille de Chicago rouvriront… pour un temps.")
		main._event_dialog("La révolution cubaine", "Tu as livré %d armes aux Barbudos (contre %d au gouvernement). Le nouveau régime te remercie : tes quartiers de La Havane restent à toi, et un émissaire te remet discrètement 250 000 CHF en Suisse pour « les services rendus ».\n\nMais personne ne sait combien de temps les casinos resteront ouverts." % [rebels, batista], [["Viva la revolución", func(): pass]])
		return
	# mauvais camp (ou aucun) : tout est confisqué
	var lost_men: Array = []
	for m in emp.men.duplicate():
		if emp.city_of(String(m["poste"])) == "havane" and E.DISTRICTS.has(String(m["poste"])):
			lost_men.append(String(m["nom"]))
			emp.men.erase(m)
	for k2 in havana_ks:
		emp.districts[k2]["owner"] = "neutre"
		emp.districts[k2]["speakeasy"] = false
	emp.casinos.erase("havane")
	emp.brothels.erase("havane")
	if main.c3d != null:
		main.c3d.rebuild("havane")
	main.refresh_speakeasy_sites()
	var why := "Tu avais armé Batista (%d armes) : le nouveau régime te le fait payer." % batista if batista > 0 else "Tu n'avais aidé personne : les révolutionnaires confisquent tout ce qui appartient aux « gangsters yankees »."
	main.headline("CASTRO ENTRE À LA HAVANE", "Les casinos sont saccagés, les machines à sous jetées dans la rue. Les Américains de la pègre fuient par le dernier ferry pour Key West.")
	main._event_dialog("La révolution cubaine", "%s\n\nQuartiers perdus : %d. Casino et maison close de La Havane fermés.%s" % [why, havana_ks.size(), ("\nHommes emprisonnés à La Cabaña : " + ", ".join(lost_men)) if not lost_men.is_empty() else ""], [["Maudit Fidel", func(): pass]])
	emp.update_guards()


# ================================================================== L'ONGLET

func tab(c: VBoxContainer) -> void:
	c.add_child(main._lbl("🔫 Le trafic d'armes", 20, GOLD))
	if surplus_open() or main.menu_all():
		c.add_child(main._lbl("Les surplus de l'armée (1945-1950)", 17, GOLD))
		if not surplus_open():
			c.add_child(main._wrap("Après la guerre, des caisses entières « disparaissent » des dépôts militaires. Ce sera possible de mi-1945 à 1950.", 12, MUTED))
		else:
			c.add_child(main._wrap("Des lots achetés 25 à 45 %% du prix normal, livrés dans ton armurerie : équipe tes hommes pour pas cher, ou revends au marché noir (75 %% du prix). Nouveaux lots le jour %d. Chaque achat laisse une petite trace, et la police militaire enquête parfois." % lots_day, 12, MUTED))
			for i in lots.size():
				var l: Dictionary = lots[i]
				var ii: int = i
				var r := HBoxContainer.new()
				r.add_theme_constant_override("separation", 8)
				r.add_child(main._fixed(main._lbl("%d × %s" % [int(l["qte"]), E.EQUIP[l["id"]]["nom"]], 14, CREAM), 330))
				r.add_child(main._fixed(main._lbl(String(l["depot"]), 12, MUTED), 250))
				var cost := float(l["prix"]) * int(l["qte"])
				var b = main._btn_s("%s (%s pièce)" % [main._usd(cost), main._usd(float(l["prix"]))], func(): buy_lot(ii), 12)
				b.disabled = main.dirty_cash() < cost
				r.add_child(b)
				c.add_child(r)
		c.add_child(HSeparator.new())
	c.add_child(main._lbl("L'armurerie (%d armes)" % guns_in_stock(), 16, GOLD))
	for id in emp.armory:
		if not E.EQUIP.has(id) or int(emp.armory[id]) <= 0:
			continue
		var idd: String = id
		var r2 := HBoxContainer.new()
		r2.add_theme_constant_override("separation", 8)
		r2.add_child(main._fixed(main._lbl("%s × %d" % [E.EQUIP[id]["nom"], int(emp.armory[id])], 13, CREAM), 360))
		r2.add_child(main._btn("Revendre 1 · %s" % main._usd(_price(id) * 0.75), func(): sell(idd, 1), 12))
		r2.add_child(main._btn("Revendre 5", func(): sell(idd, 5), 12))
		c.add_child(r2)
	if cuba_open() or main.menu_all():
		c.add_child(HSeparator.new())
		c.add_child(main._lbl("🇨🇺 Des armes pour Cuba (1953-1958)", 17, GOLD))
		c.add_child(main._wrap("Depuis La Nouvelle-Orléans ou La Havane, des chalutiers emportent des fusils sous la glace. Les rebelles de la Sierra Maestra paient 170 %% de la valeur, mais les garde-côtes saisissent une cargaison sur six ; le gouvernement Batista paie 125 %%, sans grand risque. En janvier 1959, le camp que tu as le plus armé décidera du sort de tes affaires à La Havane. Armes livrées : rebelles %d · Batista %d." % [rebels, batista], 12, MUTED))
		if cuba_done:
			c.add_child(main._lbl("La révolution a eu lieu : la page cubaine est tournée.", 13, MUTED))
		elif not cuba_open():
			c.add_child(main._lbl("Possible de mi-1953 à 1958, depuis La Nouvelle-Orléans ou La Havane.", 12, MUTED))
		else:
			for side in [["rebelles", "Pour les rebelles (Sierra Maestra)"], ["batista", "Pour Batista (La Havane)"]]:
				var sd: String = side[0]
				var r3 := HBoxContainer.new()
				r3.add_theme_constant_override("separation", 8)
				r3.add_child(main._fixed(main._lbl(String(side[1]), 14, CREAM), 300))
				for n in [10, 25, 50]:
					var nn: int = n
					var bs = main._btn("%d armes" % n, func(): ship(sd, nn), 12)
					bs.disabled = guns_in_stock() < n or _day() < ship_cd
					r3.add_child(bs)
				c.add_child(r3)
			if _day() < ship_cd:
				c.add_child(main._lbl("Prochain départ possible le jour %d." % ship_cd, 12, MUTED))


func save_data() -> Dictionary:
	return {"lots": lots, "lots_day": lots_day, "bought": bought, "rebels": rebels, "batista": batista, "cuba_done": cuba_done, "ship_cd": ship_cd}


func load_data(d: Dictionary) -> void:
	lots = []
	for l in d.get("lots", []):
		if typeof(l) == TYPE_DICTIONARY and E.EQUIP.has(String(l.get("id", ""))):
			lots.append({"id": String(l["id"]), "qte": int(l.get("qte", 1)), "prix": float(l.get("prix", 10.0)), "depot": String(l.get("depot", ""))})
	lots_day = int(d.get("lots_day", 0))
	bought = int(d.get("bought", 0))
	rebels = int(d.get("rebels", 0))
	batista = int(d.get("batista", 0))
	cuba_done = bool(d.get("cuba_done", false))
	ship_cd = int(d.get("ship_cd", 0))
