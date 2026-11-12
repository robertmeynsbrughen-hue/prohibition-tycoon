extends RefCounted
## Données de la couche stratégie : quartiers de Chicago, familles rivales,
## hommes de main, arbre de compétences du boss et gains d'expérience.

# ------------------------------------------------------------------ quartiers (carte 800 x 510, le nord en haut, le lac à droite)
const DISTRICTS := {
	"humboldt":     {"nom": "Humboldt Park",     "rect": [0, 0, 190, 160],   "richesse": 1, "police": 1, "owner": "neutre"},
	"north_side":   {"nom": "North Side",        "rect": [200, 0, 190, 160], "richesse": 2, "police": 2, "owner": "doyle"},
	"lincoln":      {"nom": "Lincoln Park",      "rect": [400, 0, 190, 160], "richesse": 2, "police": 2, "owner": "doyle"},
	"gold_coast":   {"nom": "Gold Coast",        "rect": [600, 0, 190, 160], "richesse": 3, "police": 3, "owner": "neutre"},
	"west_side":    {"nom": "Near West Side",    "rect": [0, 175, 190, 160], "richesse": 1, "police": 1, "owner": "lombardi"},
	"little_italy": {"nom": "Little Italy",      "rect": [200, 175, 190, 160], "richesse": 2, "police": 2, "owner": "lombardi"},
	"maxwell":      {"nom": "Maxwell Street",    "rect": [400, 175, 190, 160], "richesse": 2, "police": 2, "owner": "joueur"},
	"loop":         {"nom": "Le Loop",           "rect": [600, 175, 190, 160], "richesse": 3, "police": 3, "owner": "neutre"},
	"back_yards":   {"nom": "Back of the Yards", "rect": [0, 350, 190, 160], "richesse": 1, "police": 1, "owner": "novak"},
	"pilsen":       {"nom": "Pilsen",            "rect": [200, 350, 190, 160], "richesse": 1, "police": 1, "owner": "neutre"},
	"bridgeport":   {"nom": "Bridgeport",        "rect": [400, 350, 190, 160], "richesse": 2, "police": 2, "owner": "novak"},
	"south_side":   {"nom": "South Side",        "rect": [600, 350, 190, 160], "richesse": 2, "police": 2, "owner": "neutre"},
	# Detroit (carte 800 x 515 : la rivière Detroit et le Canada en bas)
	"hamtramck":       {"nom": "Hamtramck",       "ville": "detroit", "rect": [0, 0, 258, 145],     "richesse": 1, "police": 1, "owner": "neutre"},
	"paradise_valley": {"nom": "Paradise Valley", "ville": "detroit", "rect": [268, 0, 258, 145],   "richesse": 2, "police": 1, "owner": "neutre"},
	"grosse_pointe":   {"nom": "Grosse Pointe",   "ville": "detroit", "rect": [536, 0, 258, 145],   "richesse": 3, "police": 3, "owner": "neutre"},
	"corktown":        {"nom": "Corktown",        "ville": "detroit", "rect": [0, 155, 258, 145],   "richesse": 1, "police": 1, "owner": "neutre"},
	"downtown_det":    {"nom": "Downtown",        "ville": "detroit", "rect": [268, 155, 258, 145], "richesse": 3, "police": 3, "owner": "neutre"},
	"greektown":       {"nom": "Greektown",       "ville": "detroit", "rect": [536, 155, 258, 145], "richesse": 2, "police": 2, "owner": "purple"},
	"delray":          {"nom": "Delray",          "ville": "detroit", "rect": [0, 310, 258, 145],   "richesse": 1, "police": 1, "owner": "lacasse", "bonus": "whisky"},
	"rivertown":       {"nom": "Rivertown (quais)", "ville": "detroit", "rect": [268, 310, 258, 145], "richesse": 2, "police": 2, "owner": "purple", "bonus": "whisky"},
	"black_bottom":    {"nom": "Black Bottom",    "ville": "detroit", "rect": [536, 310, 258, 145], "richesse": 1, "police": 1, "owner": "lacasse", "bonus": "whisky"},
	# New York (Manhattan et Brooklyn, l'East River en bas)
	"harlem":          {"nom": "Harlem",          "ville": "newyork", "rect": [0, 0, 258, 145],     "richesse": 2, "police": 1, "owner": "neutre"},
	"upper_east":      {"nom": "Upper East Side", "ville": "newyork", "rect": [268, 0, 258, 145],   "richesse": 3, "police": 3, "owner": "neutre"},
	"hells_kitchen":   {"nom": "Hell's Kitchen",  "ville": "newyork", "rect": [536, 0, 258, 145],   "richesse": 1, "police": 2, "owner": "orourke"},
	"chelsea":         {"nom": "Chelsea (docks)", "ville": "newyork", "rect": [0, 155, 258, 145],   "richesse": 2, "police": 2, "owner": "orourke", "bonus": "rhum"},
	"broadway":        {"nom": "Broadway",        "ville": "newyork", "rect": [268, 155, 258, 145], "richesse": 3, "police": 3, "owner": "neutre"},
	"bowery":          {"nom": "Bowery",          "ville": "newyork", "rect": [536, 155, 258, 145], "richesse": 1, "police": 1, "owner": "neutre"},
	"little_italy_ny": {"nom": "Little Italy (NY)", "ville": "newyork", "rect": [0, 310, 258, 145], "richesse": 2, "police": 2, "owner": "marchetti"},
	"wall_street":     {"nom": "Wall Street",     "ville": "newyork", "rect": [268, 310, 258, 145], "richesse": 3, "police": 3, "owner": "neutre", "bonus": "blanchiment"},
	"brooklyn_docks":  {"nom": "Docks de Brooklyn", "ville": "newyork", "rect": [536, 310, 258, 145], "richesse": 2, "police": 1, "owner": "marchetti", "bonus": "rhum"},
}

# ------------------------------------------------------------------ la collection du Parrain (achetée sur son compte personnel)
# prestige : score du Parrain ; effets : preuves (−x % de preuves fédérales), acquit (+x au procès), rep (réputation, une fois),
# loyaute (+x / jour pour tous les hommes), heat_decay (la pression retombe plus vite), opinion (diplomatie)
const COLLECTION := {
	"rolls":      {"cat": "voiture", "nom": "Rolls-Royce Phantom II", "prix": 3000.0, "prestige": 15, "rep": 0.03, "effet": "réputation +3 %", "une": "une Rolls-Royce", "info": "Carrosserie anglaise faite à la main, chauffeur en livrée compris."},
	"hispano":    {"nom": "Hispano-Suiza J12", "cat": "voiture", "prix": 6000.0, "prestige": 25, "rep": 0.05, "effet": "réputation +5 %", "une": "une Hispano-Suiza", "info": "Douze cylindres, une cigogne en argent sur le bouchon de radiateur : la voiture des rois."},
	"bugatti":    {"nom": "Bugatti Type 57 Atlantic", "cat": "voiture", "prix": 12000.0, "prestige": 45, "rep": 0.08, "annee": [1936, 6, 1], "effet": "réputation +8 %", "une": "une Bugatti", "info": "Une carrosserie rivetée en forme de goutte d'eau. Il n'en existe que quatre au monde."},
	"impression": {"nom": "Paysage impressionniste (Giverny)", "cat": "art", "prix": 2500.0, "prestige": 12, "acquit": 0.03, "effet": "procès +3 %", "une": "une toile de maître", "info": "Des nymphéas sous la lumière du matin. Les juges et les sénateurs adorent dîner devant."},
	"renaissance": {"nom": "Portrait de la Renaissance italienne", "cat": "art", "prix": 7000.0, "prestige": 30, "acquit": 0.05, "effet": "procès +5 %", "une": "un tableau de la Renaissance", "info": "Acheté à un comte ruiné de Florence. « Un placement », dit le Parrain."},
	"stradivarius": {"nom": "Violon Stradivarius", "cat": "art", "prix": 9000.0, "prestige": 35, "opinion": 10.0, "effet": "diplomatie +10", "une": "un Stradivarius", "info": "Prêté pour un soir à l'orchestre symphonique : les autres parrains en parlent encore."},
	"ming":       {"nom": "Vase de la dynastie Ming", "cat": "art", "prix": 4000.0, "prestige": 18, "loyaute": 0.3, "effet": "loyauté +0,3 / jour", "une": "un vase Ming", "info": "Les hommes le regardent avec respect. Celui qui le casse finit dans le lac."},
	"cicero":     {"nom": "Appartement discret à Cicero", "cat": "planque", "prix": 1500.0, "prestige": 5, "preuves": 0.08, "effet": "preuves −8 %", "une": "une planque", "info": "Deux pièces au-dessus d'une blanchisserie. On y cache les livres de comptes."},
	"wisconsin":  {"nom": "Chalet au bord d'un lac du Wisconsin", "cat": "planque", "prix": 3500.0, "prestige": 10, "preuves": 0.1, "heat_decay": 0.15, "effet": "preuves −10 %, pression −15 % plus vite", "une": "un chalet", "info": "Une cabane de bois avec une tour de guet et une piste pour les hydravions."},
	"havane":     {"nom": "Villa à La Havane", "cat": "planque", "prix": 8000.0, "prestige": 25, "preuves": 0.12, "acquit": 0.05, "effet": "preuves −12 %, procès +5 %", "une": "une villa à Cuba", "info": "Rhum, casinos et pas d'extradition : la meilleure assurance contre l'agent Kane."},
	"oakpark":    {"nom": "Maison bourgeoise à Oak Park", "cat": "propriete", "prix": 4000.0, "prestige": 15, "rep": 0.04, "loyaute": 0.2, "effet": "réputation +4 %, loyauté +0,2 / jour", "une": "une maison à Oak Park", "info": "Une pelouse, une clôture blanche et des voisins qui ne posent pas de questions."},
	"lakeforest": {"nom": "Manoir de Lake Forest", "cat": "propriete", "prix": 15000.0, "prestige": 50, "rep": 0.08, "opinion": 15.0, "loyaute": 0.4, "effet": "réputation +8 %, diplomatie +15, loyauté +0,4 / jour", "une": "un manoir à Lake Forest", "info": "Vingt-deux pièces, une piscine, un court de tennis et des réceptions où se pressent le maire et les juges."},
	"palmbeach":  {"nom": "Domaine de Palm Beach (Floride)", "cat": "propriete", "prix": 30000.0, "prestige": 80, "rep": 0.1, "heat_decay": 0.25, "acquit": 0.05, "effet": "réputation +10 %, pression −25 % plus vite, procès +5 %", "une": "un domaine en Floride", "info": "Une villa méditerranéenne face à l'océan, avec un yacht amarré au ponton. Le rêve américain, version Parrain."},
}

# ------------------------------------------------------------------ spécialités des hommes de main
const SPECS := {
	"tireur":    {"nom": "Tireur d'élite", "info": "+2 en combat dans toutes les fusillades."},
	"chauffeur": {"nom": "Chauffeur", "info": "Les missions de racket durent 15 % de moins (cumulable jusqu'à −45 %)."},
	"perceur":   {"nom": "Perceur de coffres", "info": "+8 % de réussite sur les braquages de camions."},
	"cogneur":   {"nom": "Cogneur", "info": "+6 % de réussite pour convaincre les commerçants (racket)."},
	"comptable": {"nom": "Comptable", "info": "+5 % de capacité de blanchiment."},
	"infirmier": {"nom": "Ancien infirmier", "info": "Les blessés de la famille meurent 30 % moins souvent."},
}
const RANKS := [[0, "Recrue"], [8, "Soldat"], [20, "Vétéran"], [40, "Légende"]]
const GLORY := ["le Fantôme", "Main Froide", "le Rescapé", "Dix Balles", "l'Increvable", "le Sang-Froid", "Œil de Lynx", "la Tornade"]

# ------------------------------------------------------------------ les villes
const CITIES := {
	"chicago": {"nom": "Chicago", "home": "maxwell", "prix": 0.0, "acte": 1, "eau": "LAC MICHIGAN", "armes": "pas de loi locale stricte : tes hommes portent leurs armes librement.",
		"info": "Ta ville natale."},
	"detroit": {"nom": "Detroit", "home": "corktown", "prix": 4000.0, "acte": 3, "eau": "RIVIÈRE DETROIT · en face, le Canada (Windsor)", "armes": "loi du Michigan de 1927 : permis obligatoire pour les pistolets, mitraillettes interdites. Un homme armé d'une arme automatique risque l'arrestation (15 %) après chaque opération.",
		"info": "La porte du whisky canadien : chaque quartier des quais que tu tiens fait passer 10 bouteilles par jour à l'entrepôt. Le Purple Gang et les Canadiens de Lacasse tiennent la rivière."},
	"newyork": {"nom": "New York", "home": "bowery", "prix": 9000.0, "acte": 4, "eau": "EAST RIVER · le port de New York", "armes": "loi Sullivan (1911) : porter une arme de poing sans permis est un crime. Chaque homme armé risque l'arrestation (12 %, 25 % avec une arme automatique) après chaque opération.",
		"info": "La plus grande ville du pays. Les docks font entrer le rhum des Caraïbes (Rum Row), Wall Street blanchit 400 $ par jour. Les Marchetti et la bande d'O'Rourke ne te laisseront pas faire."},
}
const CITY_BONUS_BOTTLES := 10        # bouteilles par jour et par quartier « quais »
const WALLSTREET_LAUNDER := 400.0
const HOME := "maxwell"
const RACKET_BASE := 8.0              # $ par jour et par niveau de richesse
const SPEAKEASY_PRICE := 1200.0
const SPEAKEASY_BOTTLES := 10         # bouteilles vendues par jour (+5 par niveau de richesse)

# ------------------------------------------------------------------ familles rivales
const RIVALS := {
	"doyle":    {"nom": "Gang Doyle",       "boss": "Seamus Doyle",           "origine": "irlandais", "col": Color(0.3, 0.62, 0.35), "men": 10, "aggr": 0.5},
	"lombardi": {"nom": "Famille Lombardi", "boss": "Don Salvatore Lombardi", "origine": "siciliens", "col": Color(0.75, 0.25, 0.2), "men": 14, "aggr": 0.4},
	"novak":    {"nom": "Les Novak",        "boss": "Stan « le Boucher » Novak", "origine": "polonais", "col": Color(0.35, 0.45, 0.8), "men": 8, "aggr": 0.6},
	"purple":   {"nom": "Purple Gang",      "boss": "Abe « le Violet » Kessler", "origine": "Detroit", "col": Color(0.55, 0.3, 0.7), "men": 14, "aggr": 0.55, "ville": "detroit"},
	"lacasse":  {"nom": "Gang Lacasse",     "boss": "Jean-Baptiste « Frenchy » Lacasse", "origine": "canadiens français", "col": Color(0.25, 0.6, 0.65), "men": 10, "aggr": 0.45, "ville": "detroit"},
	"marchetti": {"nom": "Famille Marchetti", "boss": "Don Vittorio Marchetti", "origine": "siciliens de New York", "col": Color(0.8, 0.45, 0.15), "men": 20, "aggr": 0.45, "ville": "newyork"},
	"orourke":  {"nom": "Bande O'Rourke",   "boss": "Mickey « le Fou » O'Rourke", "origine": "irlandais de Hell's Kitchen", "col": Color(0.6, 0.65, 0.2), "men": 14, "aggr": 0.65, "ville": "newyork"},
}
const PLAYER_COL := Color(0.85, 0.7, 0.3)
const NEUTRAL_COL := Color(0.35, 0.33, 0.3)

# ------------------------------------------------------------------ hommes de main
const FIRST_NAMES := ["Vito", "Sal", "Tony", "Frankie", "Mickey", "Lou", "Benny", "Joey", "Nick", "Paulie", "Sonny", "Eddie", "Jimmy", "Carlo", "Rocco", "Gus", "Dutch", "Moe", "Leo", "Al"]
const LAST_NAMES := ["Russo", "Esposito", "Caruso", "Kelly", "Murphy", "Kowalski", "Brennan", "Greco", "Romano", "Sullivan", "Costa", "Bianchi", "Walsh", "Novotny", "Ricci"]
const NICKNAMES := ["la Gâchette", "le Muet", "Deux-Doigts", "le Taureau", "Petite Main", "la Fouine", "Gros Lou", "le Dentiste", "l'Ombre", "Belles-Manières", "le Chauve", "Trois-Balles"]
const POSTES := {"libre": "Libre", "bar": "Garde du bar", "escorte": "Escorte des camions"}

# ------------------------------------------------------------------ blanchiment et fédéraux
const FRONTS := {
	"blanchisserie": {"nom": "Blanchisserie Wong",      "prix": 800.0,  "par_jour": 150.0, "info": "Le linge sale… et l'argent sale."},
	"garage":        {"nom": "Garage Hudson & Fils",    "prix": 1600.0, "par_jour": 320.0, "info": "Réparations fictives, factures bien réelles."},
	"cinema":        {"nom": "Cinéma Le Paradis",       "prix": 3000.0, "par_jour": 650.0, "info": "Des salles pleines de spectateurs fantômes."},
}
const LAUNDER_FEE := 0.10

# ------------------------------------------------------------------ préparation des voitures au garage (chaque voiture a ses propres réglages)
const CAR_MODS := {
	"blindage":   {"nom": "Blindage et vitres pare-balles", "prix": 600.0, "protection": 10, "info": "Plaques d'acier dans les portières, vitres de 3 cm : +10 % de protection pour le boss."},
	"moteur":     {"nom": "Moteur gonflé", "prix": 450.0, "attaque": 6, "info": "Carburateurs doubles et compresseur : +6 % d'attaque, on arrive le premier et on repart le premier."},
	"double_fond": {"nom": "Double fond pour la contrebande", "prix": 300.0, "info": "Une cache sous la banquette : les camions sont 30 % moins souvent pris en embuscade."},
	"plaques":    {"nom": "Jeux de fausses plaques", "prix": 150.0, "info": "On change de plaques à chaque sortie : preuves fédérales −10 % et embuscades −15 %."},
}
const FED_START := [1931, 1, 1]
const FED_AGENT := "agent spécial Walter Kane"

# ------------------------------------------------------------------ arbre de compétences du boss
const BRANCHES := {"affaires": "Affaires", "muscle": "Muscle", "influence": "Influence"}
const SKILLS := {
	"negociant":    {"branche": "affaires", "nom": "Négociant",           "max": 2, "req": "",            "info": "Matières premières 8 % moins chères par rang."},
	"mixologue":    {"branche": "affaires", "nom": "Mixologue",           "max": 2, "req": "negociant",   "info": "Les clients acceptent des prix 6 % plus hauts par rang."},
	"distillateur": {"branche": "affaires", "nom": "Maître distillateur", "max": 2, "req": "negociant",   "info": "Distillation 15 % plus rapide par rang."},
	"charisme":     {"branche": "affaires", "nom": "Charisme",            "max": 2, "req": "mixologue",   "info": "+8 % de chances qu'un passant entre, par rang."},
	"comptable":    {"branche": "affaires", "nom": "Comptable véreux",    "max": 1, "req": "distillateur", "info": "Frais quotidiens −10 % et blanchiment deux fois moins cher."},
	"recruteur":    {"branche": "muscle",   "nom": "Recruteur",           "max": 2, "req": "",            "info": "Hommes de main 15 % moins chers (salaire et prime) par rang."},
	"tireur":       {"branche": "muscle",   "nom": "Tireur d'élite",      "max": 2, "req": "recruteur",   "info": "+12 % de force au combat par rang."},
	"intimidation": {"branche": "muscle",   "nom": "Intimidation",        "max": 2, "req": "recruteur",   "info": "Racket 25 % plus rentable par rang, quartiers neutres plus faciles."},
	"gardes":       {"branche": "muscle",   "nom": "Gardes du corps",     "max": 1, "req": "tireur",      "info": "Les attaques ennemies font 40 % de dégâts en moins."},
	"thompson":     { "auto": true,"branche": "muscle",   "nom": "Mitraillettes Thompson", "max": 1, "req": "tireur",   "info": "Tes hommes sont armés de Tommy guns : +30 % de force."},
	"ami_flics":    {"branche": "influence", "nom": "Ami des flics",      "max": 2, "req": "",            "info": "Pots-de-vin 20 % moins chers et pression qui retombe 25 % plus vite, par rang."},
	"reseau":       {"branche": "influence", "nom": "Réseau",             "max": 2, "req": "ami_flics",   "info": "La publicité est 20 % plus efficace par rang."},
	"avocat":       {"branche": "influence", "nom": "Avocat de la famille", "max": 2, "req": "ami_flics",  "info": "Les fédéraux accumulent 20 % de preuves en moins par rang."},
	"politicien":   {"branche": "influence", "nom": "Échevin dans la poche", "max": 1, "req": "reseau",   "info": "Risque de descente −30 % quand tu refuses un pot-de-vin, pression des quartiers réduite."},
	"juge":         {"branche": "influence", "nom": "Juge acheté",        "max": 1, "req": "avocat",      "info": "+35 % de chances d'acquittement au procès."},
}

# ------------------------------------------------------------------ expérience
const XP := {
	"verre": 1, "commande": 6, "production": 12, "visite": 3, "tripot": 2, "pot_de_vin": 5, "jour": 10,
	"investissement": 25, "racket": 40, "quartier": 120, "defense": 60, "embuscade": 40, "attaque_subie": 15,
	"speakeasy": 60, "proces": 150, "preuves": 15, "recrue": 8, "braquage": 50, "objectif": 1,
}


static func xp_needed(level: int) -> int:
	return int(100.0 * pow(float(level), 1.35))

# ------------------------------------------------------------------ marché noir : équipement des hommes et du boss
# arme : bonus de combat ; protection : réduit le risque de mourir (ou d'être blessé pour le boss)
const EQUIP := {
	"poing":    {"nom": "Coup-de-poing américain", "slot": "arme", "prix": 8.0,   "combat": 1, "info": "Pour les arguments rapprochés."},
	"revolver": {"nom": "Revolver .38",            "slot": "arme", "prix": 25.0,  "combat": 2, "info": "Six coups, fiable, discret."},
	"pompe":    {"nom": "Fusil à pompe",           "slot": "arme", "prix": 60.0,  "combat": 4, "info": "Dévastateur à courte portée."},
	"thompson": {"nom": "Thompson M1921",          "slot": "arme", "prix": 150.0, "combat": 7, "info": "La « machine à écrire de Chicago »."},
	"bar":      { "auto": true,"nom": "Fusil-mitrailleur BAR",   "slot": "arme", "prix": 260.0, "combat": 9, "info": "Matériel de l'armée, tombé d'un camion."},
	"cuir":     {"nom": "Veste de cuir épais",     "slot": "protection", "prix": 20.0,  "protection": 0.2,  "info": "Mieux que rien."},
	"gilet":    {"nom": "Gilet pare-balles",       "slot": "protection", "prix": 90.0,  "protection": 0.45, "info": "Plaques de coton et de soie tressée."},
	"acier":    {"nom": "Plastron d'acier",        "slot": "protection", "prix": 200.0, "protection": 0.65, "info": "Lourd, mais il arrête presque tout."},
	# Seconde Guerre mondiale : le matériel militaire « tombe des camions » à partir de son année de sortie
	"colt1911": {"nom": "Colt M1911A1",            "slot": "arme", "prix": 45.0,  "combat": 3, "annee": [1940, 1, 1], "info": "Le .45 de l'armée : arrête net un homme."},
	"garand":   {"nom": "Fusil M1 Garand",         "slot": "arme", "prix": 180.0, "combat": 8, "annee": [1941, 6, 1], "info": "Huit coups semi-automatiques. Le « meilleur outil de combat jamais conçu »."},
	"carbine":  {"nom": "Carabine M1",             "slot": "arme", "prix": 140.0, "combat": 7, "annee": [1942, 3, 1], "info": "Légère, maniable, parfaite pour la voiture."},
	"thompson_m1": { "auto": true,"nom": "Thompson M1A1",        "slot": "arme", "prix": 170.0, "combat": 8, "annee": [1942, 6, 1], "info": "La Tommy gun simplifiée pour l'armée : chargeur droit de 30 coups."},
	"grease":   { "auto": true,"nom": "Pistolet-mitrailleur M3 « Grease Gun »", "slot": "arme", "prix": 160.0, "combat": 8, "annee": [1943, 3, 1], "info": "Moche, bon marché, et terriblement efficace."},
	"bar_a2":   { "auto": true,"nom": "BAR M1918A2",             "slot": "arme", "prix": 320.0, "combat": 11, "annee": [1941, 1, 1], "info": "Le fusil-mitrailleur de l'escouade, avec bipied."},
	"casque":   {"nom": "Casque M1 et gilet de toile", "slot": "protection", "prix": 120.0, "protection": 0.55, "annee": [1941, 9, 1], "info": "L'équipement du GI, revendu au marché noir."},
	"flak":     {"nom": "Gilet pare-éclats M1 (« flak »)", "slot": "protection", "prix": 260.0, "protection": 0.75, "annee": [1943, 6, 1], "info": "Plaques d'acier au manganèse cousues dans la toile : conçu pour les équipages de bombardiers."},
	# après-guerre et années 50
	"model10":    {"nom": "Smith & Wesson Model 10", "slot": "arme", "prix": 60.0, "combat": 3, "annee": [1946, 1, 1], "info": "Le revolver de toutes les polices d'Amérique : facile à trouver, difficile à tracer."},
	"detective":  {"nom": "Colt Detective Special", "slot": "arme", "prix": 70.0, "combat": 3, "annee": [1946, 6, 1], "info": "Canon court de 2 pouces : il disparaît dans une poche de veston."},
	"ppk":        {"nom": "Walther PPK", "slot": "arme", "prix": 90.0, "combat": 3, "annee": [1946, 1, 1], "info": "Petit pistolet allemand rapporté d'Europe par les GI."},
	"silencieux": {"nom": "Pistolet .22 à silencieux", "slot": "arme", "prix": 220.0, "combat": 4, "annee": [1950, 1, 1], "info": "L'arme des contrats « propres » : pas de bruit, pas de témoin."},
	"lupara":     {"nom": "Fusil à canon scié (« lupara »)", "slot": "arme", "prix": 50.0, "combat": 5, "annee": [1946, 1, 1], "info": "La signature sicilienne des règlements de comptes."},
	"auto5":      {"nom": "Browning Auto-5", "slot": "arme", "prix": 150.0, "combat": 6, "annee": [1947, 1, 1], "info": "Fusil de chasse semi-automatique : cinq coups de chevrotine."},
	"carbine_sp": {"nom": "Carabine M1 (surplus)", "slot": "arme", "prix": 110.0, "combat": 7, "annee": [1946, 1, 1], "info": "Des milliers sortent des stocks de l'armée à prix cassé."},
	"m3_sp":      {"nom": "Grease Gun M3 (surplus)", "slot": "arme", "prix": 260.0, "combat": 8, "auto": true, "annee": [1946, 6, 1], "info": "Arme automatique : rare, chère et très surveillée par le FBI."},
	"gilet_mil":  {"nom": "Gilet pare-éclats M1952 (surplus de Corée)", "slot": "protection", "prix": 180.0, "protection": 0.6, "annee": [1952, 1, 1], "info": "Plaques de nylon et de fibre de verre, conçues pour les Marines en Corée."},
}

static func era_ok(d: Dictionary, cal: Array) -> bool:
	# vrai si l'objet est déjà sorti à la date [année, mois, jour] du calendrier
	if not d.has("annee"):
		return true
	var a: Array = d["annee"]
	return cal[0] * 10000 + cal[1] * 100 + cal[2] >= int(a[0]) * 10000 + int(a[1]) * 100 + int(a[2])
const BOSS_BASE_COMBAT := 8

# ------------------------------------------------------------------ réseau de corruption (pot-de-vin chaque semaine)
const CONTACTS := {
	"sergent":    {"nom": "Sergent Pat Mulligan", "role": "Sergent du quartier", "semaine": 30.0, "info": "La pression retombe 50 % plus vite et baisse de 2 chaque matin."},
	"juge":       {"nom": "Juge Horace Bellamy", "role": "Juge de la cour fédérale", "semaine": 70.0, "info": "Les fédéraux trouvent 40 % de preuves en moins, +20 % de chances au procès."},
	"echevin":    {"nom": "Échevin Tommy Doyle-Ryan", "role": "Échevin du 1er district", "semaine": 90.0, "info": "Fait annuler une descente de police par semaine."},
	"journaliste": {"nom": "Ben Whitaker, du Herald", "role": "Journaliste", "semaine": 25.0, "info": "La réputation monte un peu chaque jour ; les mauvaises nouvelles du journal t'épargnent plus souvent."},
	"capitaine":  {"nom": "Capitaine Ole Lindqvist", "role": "Capitaine du port", "semaine": 45.0, "info": "La douane et les garde-côtes ferment les yeux : risque de saisie de la contrebande divisé par deux."},
	"fisc":       {"nom": "Wilbur Finch", "role": "Inspecteur des impôts", "semaine": 60.0, "info": "Tes façades déclarent ce qu'il veut bien : blanchiment +30 %."},
	"procureur":  {"nom": "Procureur Martin Shaw", "role": "Procureur du comté de Cook", "semaine": 80.0, "info": "Tes hommes arrêtés ressortent deux fois plus vite, et ses dossiers s'égarent : preuves fédérales −10 %."},
	"commissaire": {"nom": "Commissaire Frank Doherty", "role": "Chef de la police de Chicago", "semaine": 120.0, "info": "Plus aucune descente tant que la pression reste sous 90, et le flic de patrouille demande deux fois moins."},
	"fbi":        {"nom": "Harold Pryce", "role": "Directeur adjoint du Bureau fédéral", "semaine": 150.0, "info": "Des pièces disparaissent du dossier : preuves −30 %, le dossier baisse de 3 chaque matin, et un témoin à charge « perd » sa déposition chaque semaine."},
	"opa":        {"nom": "Inspecteur Leland Moss", "role": "Inspecteur de l'OPA (bureau fédéral des prix, 1942-1946)", "semaine": 50.0, "info": "Pendant le rationnement, les soupçons de l'OPA sur ton marché noir montent deux fois moins vite."},
	"general":    {"nom": "Général Harlan Whitcomb", "role": "Général de brigade, intendance de l'armée", "semaine": 180.0, "info": "Il signe de faux bordereaux : les lots de surplus « douteux » ressortent 4 fois moins dans le dossier de Kane, et les détournements de chargements de l'armée ne risquent presque plus rien."},
	"senateur":   {"nom": "Sénateur Everett Caldwell", "role": "Sénateur de l'Illinois", "semaine": 200.0, "info": "Il fait voter les lois qui t'arrangent (une à la fois, voir plus bas)."},
}

# ------------------------------------------------------------------ les lois que le sénateur peut faire voter (une fois chacune)
const LAWS := {
	"jeux":     {"nom": "Loi sur les jeux de hasard", "prix": 3000.0, "une": "la loi sur les jeux", "info": "Casino et tripot deviennent légaux : ils n'attirent plus la police et rapportent 15 % de plus.", "texte": "Les salles de jeu sont désormais autorisées dans l'Illinois, « pour remplir les caisses de l'État ». Les tripots clandestins sortent de l'ombre."},
	"fiscale":  {"nom": "Réforme fiscale du Trésor", "prix": 2500.0, "une": "la réforme fiscale", "info": "Les enquêteurs du Trésor perdent leurs pouvoirs : l'argent sale fait monter le dossier fédéral 40 % moins vite.", "texte": "Le Trésor devra désormais obtenir un mandat pour éplucher les comptes des commerces. Les agents fédéraux protestent."},
	"police":   {"nom": "Coupes dans le budget de la police", "prix": 2000.0, "une": "les coupes budgétaires", "info": "Moins de patrouilles : la pression retombe 30 % plus vite.", "texte": "Crise oblige, le budget de la police de Chicago est réduit d'un quart. Les patrouilles de nuit sont supprimées dans plusieurs quartiers."},
	"douane":   {"nom": "Accord douanier avec le Canada", "prix": 1500.0, "une": "l'accord douanier", "info": "Contrebande 25 % moins chère, et saisies par la douane divisées par deux.", "texte": "Un accord de « bon voisinage » allège les contrôles à la frontière canadienne. Les garde-côtes du lac Érié réduisent leurs rondes."},
	"armes":    {"nom": "Loi sur les permis de port d'armes « spéciaux »", "prix": 3500.0, "une": "la loi sur les permis spéciaux", "info": "Tes hommes reçoivent des permis fédéraux de « gardes privés » : plus aucune arrestation pour port d'arme à New York ni à Detroit, mitraillettes comprises.", "texte": "Une discrète loi accorde des permis de port d'arme fédéraux aux « agents de sécurité des entreprises de transport ». Les commissariats de New York et de Detroit s'étranglent."},
	"amnistie": {"nom": "Loi d'amnistie générale", "prix": 5000.0, "une": "l'amnistie générale", "info": "Tous tes hommes en prison sont libérés, et une condamnation du boss est effacée.", "texte": "Pour « désengorger les prisons », le Sénat vote une large amnistie. Des dizaines de détenus de droit commun sortent dès ce soir."},
}

# ------------------------------------------------------------------ routes de contrebande depuis le Canada
# points sur la carte (840 x 360) : Windsor (Canada) en haut à droite, Chicago en bas à gauche
const SMUGGLE_POINTS := {"windsor": Vector2(760, 60), "detroit": Vector2(700, 110), "toledo": Vector2(640, 220), "gary": Vector2(260, 300),
	"lac": Vector2(330, 120), "chicago": Vector2(120, 300), "aerodrome": Vector2(560, 40)}
const ROUTES := {
	"hors_bord": {"nom": "Hors-bord sur la rivière Détroit, puis train", "chemin": ["windsor", "detroit", "toledo", "gary", "chicago"], "heures": 10.0, "capacite": 36, "frais": 40.0, "douane": 0.15, "rivaux": 0.12},
	"camions":   {"nom": "Convoi de camions par l'Indiana", "chemin": ["windsor", "detroit", "toledo", "gary", "chicago"], "heures": 14.0, "capacite": 72, "frais": 70.0, "douane": 0.10, "rivaux": 0.25},
	"cargo":     {"nom": "Cargo de nuit sur le lac Michigan", "chemin": ["windsor", "detroit", "lac", "chicago"], "heures": 20.0, "capacite": 144, "frais": 150.0, "douane": 0.22, "rivaux": 0.06},
	"avion":     {"nom": "Avion-taxi depuis Windsor", "chemin": ["aerodrome", "lac", "chicago"], "heures": 4.0, "capacite": 12, "frais": 60.0, "douane": 0.05, "rivaux": 0.0},
}
const SMUGGLE_BOTTLE := 1.6           # prix d'achat d'une bouteille de canadien (1930)
const SMUGGLE_QUALITY := 1.35

# ------------------------------------------------------------------ lieutenants
const LIEUTENANTS := {
	"consigliere": {"titre": "Consigliere", "salaire": 12.0, "info": "Conseiller avisé : −20 % de preuves fédérales, +15 d'opinion pour chaque geste diplomatique."},
	"operations":  {"titre": "Chef des opérations", "salaire": 10.0, "info": "Racket +20 %, missions et contrebande 30 % plus rapides."},
	"comptable":   {"titre": "Comptable de la famille", "salaire": 9.0, "info": "Blanchiment +50 %, frais quotidiens −5 %."},
	"securite":    {"titre": "Chef de la sécurité", "salaire": 10.0, "info": "Les gardes du bar et les garnisons sont 40 % plus efficaces."},
	"maitre":      {"titre": "Maître distillateur", "salaire": 8.0, "info": "Qualité de toutes les productions +0,1 (une demi-étoile)."},
}
const LT_NAMES := ["Carmine « le Prof » Valenti", "Frankie « Calculette » Russo", "Jacob « l'Ardoise » Gold", "Murray « le Chameau » Hale", "Louis « le Lent » Fratto",
	"Joe « Doigts d'or » Fusco", "Paolo « le Muet » Delucia", "Tony « le Thon » Carbone", "Sam « Momo » Moretti", "Eddie « le Sourd » Vogel"]

# ------------------------------------------------------------------ diplomatie : personnalité des boss rivaux
const PERSONALITIES := {
	"doyle":    {"type": "Sanguin", "info": "Rancunier et colérique : les offenses comptent double, les cadeaux moins.", "rancune": 2.0, "cadeau": 0.6, "prix": 1.0},
	"lombardi": {"type": "Calculateur", "info": "Tout s'achète : il accepte les accords contre de l'argent, et les respecte.", "rancune": 1.0, "cadeau": 1.4, "prix": 0.8},
	"novak":    {"type": "Brutal", "info": "Ne respecte que la force : plus tu as de quartiers, plus il t'écoute.", "rancune": 1.3, "cadeau": 0.8, "prix": 1.2},
	"purple":   {"type": "Brutal", "info": "Imprévisible et violent : il frappe d'abord et discute ensuite.", "rancune": 1.6, "cadeau": 0.7, "prix": 1.2},
	"lacasse":  {"type": "Calculateur", "info": "Un contrebandier avant tout : les affaires passent avant l'honneur.", "rancune": 0.8, "cadeau": 1.3, "prix": 0.8},
	"marchetti": {"type": "Calculateur", "info": "Un parrain à l'ancienne : patient, prudent et très bien protégé.", "rancune": 1.2, "cadeau": 1.2, "prix": 1.3},
	"orourke":  {"type": "Sanguin", "info": "Complètement fou : la moindre offense déclenche une vendetta.", "rancune": 2.2, "cadeau": 0.6, "prix": 1.0},
}

# ------------------------------------------------------------------ élections municipales
const ELECTIONS := [
	{"date": [1931, 4, 7], "ami": "« Big Bill » Harlan", "reforme": "Anton Kerrigan"},
	{"date": [1935, 4, 2], "ami": "Ed « le Gros » McSweeney", "reforme": "Margaret Holloway"},
	{"date": [1939, 4, 4], "ami": "Patrick « Paddy » Nash", "reforme": "Dwight Corbett"},
	{"date": [1943, 4, 6], "ami": "Harold « Harry » Kelso", "reforme": "Lena Brandt"},
]
const CAMPAIGN_DAYS := 120          # la campagne s'ouvre 120 jours avant le scrutin

# ------------------------------------------------------------------ affaires de l'après-Prohibition
const BUSINESSES := {
	"casino":   {"nom": "Casino clandestin du Loop", "prix": 2000.0, "jour": 140.0, "info": "Roulette et black-jack derrière une façade de club privé. Attire la police (+3 par jour).", "heat": 3.0},
	"courses":  {"nom": "Bookmaker de l'hippodrome de Hawthorne", "prix": 1200.0, "jour": 100.0, "info": "Les paris sur les courses : recettes très variables d'un jour à l'autre.", "heat": 1.0, "variable": true},
	"syndicat": {"nom": "Racket du syndicat des camionneurs", "prix": 900.0, "jour": 90.0, "info": "Les camionneurs cotisent… à ta famille. Il faut contrôler au moins 4 quartiers.", "heat": 1.5, "quartiers": 4},
	"vegas":    {"nom": "Hôtel-casino à Las Vegas", "prix": 12000.0, "jour": 650.0, "info": "Le désert du Nevada, le jeu légal : le rêve de tout boss. Il faut le casino et 8 quartiers.", "heat": 0.0, "quartiers": 8, "requis": "casino"},
}

# ------------------------------------------------------------------ cabaret : numéros programmables
const CABARET_PRICE := 250.0
const ACTS := {
	"jazz":      {"nom": "Orchestre de jazz « The Hot Five »", "prix": 40.0, "clients": 1.25, "tolerance": 1.05, "chic": 0.1, "info": "Le classique : ça danse et ça boit."},
	"revue":     {"nom": "Revue de danseuses « Les Plumes »", "prix": 60.0, "clients": 1.35, "tolerance": 1.1, "heat": 1.2, "info": "Plumes, paillettes et jambes : la salle est comble, la police tend l'oreille."},
	"magicien":  {"nom": "Le Grand Zoltan, magicien", "prix": 25.0, "clients": 1.15, "satisfaction": 0.04, "info": "Il fait disparaître des colombes et réapparaître la bonne humeur."},
	"boxe":      {"nom": "Boxe clandestine", "prix": 30.0, "clients": 1.2, "heat": 1.3, "paris": true, "info": "Combats à mains nues et paris : les gangsters adorent, la maison prend sa part."},
	"vedette":   {"nom": "Vedette : Miss Ruby Lane", "prix": 90.0, "clients": 1.45, "tolerance": 1.2, "chic": 0.25, "info": "La plus belle voix de Chicago : les gens chics se battent pour une table."},
}

# ------------------------------------------------------------------ garage : voitures du boss (bonus quand il part en mission)
# attaque : points de pourcentage ajoutés aux chances de réussite ; protection : réduit les blessures du boss et les pertes
const VEHICLES := {
	"cadillac": {"nom": "Cadillac V-16 noire", "prix": 0.0, "attaque": 0, "protection": 0, "modele": "cadillac", "col": Color(0.02, 0.02, 0.025), "info": "La voiture de prestige du boss, offerte par la maison."},
	"model_a":  {"nom": "Ford Model A", "prix": 120.0, "attaque": 1, "protection": 0, "modele": "sedan", "col": Color(0.12, 0.2, 0.14), "info": "Increvable et passe-partout."},
	"ford_v8":  {"nom": "Ford V8 « Flathead »", "prix": 260.0, "attaque": 2, "protection": 0, "modele": "ford_v8", "col": Color(0.05, 0.05, 0.06), "info": "Le moteur préféré des braqueurs : rien ne la rattrape."},
	"jeep":     {"nom": "Jeep de reconnaissance", "prix": 350.0, "attaque": 1, "protection": 3, "modele": "jeep", "col": Color(0.3, 0.33, 0.2), "info": "Tout-terrain, robuste : on s'y abrite bien."},
	"gmc":      {"nom": "Fourgon blindé GMC", "prix": 700.0, "attaque": 2, "protection": 10, "modele": "truck", "col": Color(0.22, 0.24, 0.26), "info": "Un coffre-fort sur roues, volé à une banque."},
	"packard":  {"nom": "Packard Twelve blindée", "prix": 900.0, "attaque": 4, "protection": 8, "modele": "packard", "col": Color(0.06, 0.14, 0.1), "info": "Vitres pare-balles et plaques d'acier dans les portières."},
	"duesenberg": {"nom": "Duesenberg Model J", "prix": 1500.0, "attaque": 6, "protection": 4, "modele": "duesenberg", "col": Color(0.82, 0.78, 0.66), "col2": Color(0.32, 0.16, 0.1), "info": "La plus belle voiture d'Amérique. Les rivaux pâlissent d'envie."},
	# les années 40 : débloquées par le calendrier
	"lincoln40": {"nom": "Lincoln Continental 1940", "prix": 1300.0, "attaque": 4, "protection": 3, "modele": "lincoln40", "annee": [1939, 10, 1], "col": Color(0.1, 0.12, 0.2), "col2": Color(0.85, 0.82, 0.72), "info": "Long capot, roue de secours sur le coffre : l'élégance moderne."},
	"ford41":   {"nom": "Ford Super De Luxe 1941", "prix": 650.0, "attaque": 4, "protection": 2, "modele": "ford41", "annee": [1940, 10, 1], "col": Color(0.28, 0.06, 0.06), "info": "Le V8 nouvelle génération : rapide et discrète."},
	"mercedes40": {"nom": "Mercedes-Benz 540K (1940)", "prix": 2000.0, "attaque": 6, "protection": 6, "modele": "mercedes40", "annee": [1940, 1, 1], "col": Color(0.1, 0.1, 0.11), "col2": Color(0.55, 0.48, 0.38), "info": "Le cabriolet allemand le plus cher du monde : calandre chromée, échappements apparents, roue de secours dans l'aile. Rien n'impressionne plus un juge."},
	"dodge_wc": {"nom": "Dodge WC « Command Car » (surplus de l'armée)", "prix": 1100.0, "attaque": 5, "protection": 9, "modele": "dodge_wc", "annee": [1942, 6, 1], "col": Color(0.24, 0.27, 0.16), "col2": Color(0.55, 0.5, 0.36), "info": "Un véhicule de commandement « égaré » d'une base de l'armée. Increvable."},
	# les années 50 : la partie continue après la guerre, ces voitures arrivent avec le calendrier
	"mercury49":  {"nom": "Mercury Eight 1949 (« lead sled »)", "prix": 1800.0, "attaque": 4, "protection": 3, "modele": "mercury49", "annee": [1948, 10, 1], "col": Color(0.08, 0.1, 0.16), "info": "Abaissée et rallongée par un carrossier de Los Angeles : la voiture des voyous de la nouvelle génération."},
	"hudson51":   {"nom": "Hudson Hornet 1951", "prix": 2200.0, "attaque": 6, "protection": 4, "modele": "hudson51", "annee": [1950, 10, 1], "col": Color(0.2, 0.3, 0.22), "info": "Châssis surbaissé et gros six-cylindres : elle gagne toutes les courses de stock-car, et toutes les poursuites."},
	"eldorado53": {"nom": "Cadillac Eldorado 1953", "prix": 5500.0, "attaque": 5, "protection": 7, "modele": "eldorado53", "annee": [1953, 1, 1], "col": Color(0.5, 0.08, 0.08), "col2": Color(0.92, 0.89, 0.8), "info": "Pare-brise panoramique, ailerons et obus de pare-chocs : la voiture du président Eisenhower… et des parrains."},
	"belair55":   {"nom": "Chevrolet Bel Air 1955", "prix": 2400.0, "attaque": 5, "protection": 4, "modele": "belair55", "annee": [1954, 10, 1], "col": Color(0.18, 0.55, 0.52), "col2": Color(0.92, 0.89, 0.8), "info": "Deux tons, V8 « small block » : la voiture de toute l'Amérique, donc invisible."},
	"tbird56":    {"nom": "Ford Thunderbird 1956", "prix": 3000.0, "attaque": 7, "protection": 2, "modele": "tbird55", "annee": [1955, 10, 1], "col": Color(0.42, 0.65, 0.85), "col2": Color(0.92, 0.89, 0.8), "info": "Deux places, hublot sur le toit rigide : rapide pour les rendez-vous, inutile pour transporter des hommes."},
	"continental56": {"nom": "Lincoln Continental Mark II 1956", "prix": 10000.0, "attaque": 5, "protection": 8, "modele": "continental56", "annee": [1955, 10, 1], "col": Color(0.05, 0.05, 0.06), "col2": Color(0.7, 0.68, 0.62), "info": "La voiture la plus chère d'Amérique, fabriquée presque à la main. Un symbole de réussite… très voyant."},
	"impala58":   {"nom": "Chevrolet Impala 1958", "prix": 2800.0, "attaque": 6, "protection": 4, "modele": "impala58", "annee": [1957, 10, 1], "col": Color(0.55, 0.12, 0.1), "col2": Color(0.92, 0.89, 0.8), "info": "Six feux arrière et un V8 de 348 pouces cubes."},
}
