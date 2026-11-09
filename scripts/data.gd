extends RefCounted
## Toutes les données du jeu : catalogue, recettes, objets à placer, types de clients.
## On modifie ici l'équilibrage sans toucher au reste du code.

const SPIRITS := ["gin", "whisky"]
const SPIRIT_NAME := {"gin": "Gin", "whisky": "Whisky"}
const REF_PRICE := {"gin": 0.30, "whisky": 0.40}

# ------------------------------------------------------------------ lieux
# bar : rez-de-chaussée de Joe's · cave : sous-sol de Joe's · entrepot : entrepôt de la 12e rue
const LOC_NAME := {"bar": "Joe's (salle)", "cave": "Joe's (sous-sol)", "entrepot": "Entrepôt"}
const BASE_Y := -4.5
const LOC_Y := {"bar": 0.0, "cave": -4.5, "entrepot": 0.0}
# cases de la grille : x de x0 à x1-1, z de z0 à z1-1 (1 case = 1 mètre)
const LOC_GRID := {
	"bar": [-6, 6, -13, -1],
	"cave": [-6, 6, -13, -1],
	"entrepot": [9, 19, -13, -1],
}
# zones interdites à la construction : [x0, x1, z0, z1] en cases
const LOC_BLOCKED := {
	"bar": [[-6, 2, -13, -9], [2, 6, -13, -11], [4, 6, -7, -4], [-1, 1, -4, -1], [-6, -4, -3, -1]],
	"cave": [[-6, -1, -13, -7], [-6, -1, -4, -1], [4, 6, -5, -1], [0, 4, -4, -2], [5, 6, -11, -7], [-2, -1, -7, -6], [2, 3, -7, -6]],
	"entrepot": [[12, 16, -3, -1]],
}

# ------------------------------------------------------------------ catalogue (consommables)
const ITEMS := {
	"sucre":      {"nom": "Sac de sucre (25 kg)",           "prix": 3.0,  "info": "Base de tous les alcools"},
	"mais":       {"nom": "Sac de maïs (25 kg)",            "prix": 2.0,  "info": "Pour le whisky de maïs"},
	"levure":     {"nom": "Paquet de levure",               "prix": 0.5,  "info": "Fait fermenter le moût"},
	"genievre":   {"nom": "Sac de baies de genièvre",       "prix": 2.0,  "info": "Donne son goût au gin"},
	"charbon":    {"nom": "Sac de charbon",                 "prix": 1.0,  "info": "Chauffe les alambics"},
	"bouteilles": {"nom": "Caisse de 12 bouteilles vides",  "prix": 1.2,  "info": "Pour mettre en bouteille"},
	"whisky_ca":  {"nom": "Caisse de whisky canadien (12)", "prix": 30.0, "info": "Contrebande, prêt à servir (livré au bar)"},
}
const RAW_KEYS := ["sucre", "mais", "levure", "genievre", "charbon", "bouteilles"]
const BASE_CAPACITY := 30         # unités de matières premières stockables par lieu sans étagère
const SHELF_CAPACITY := 25

const TRUCK_PRICE := 80.0
const WAREHOUSE_PRICE := 400.0
const WAREHOUSE_RENT := 4.0
const SHUTTLE_LOAD := 48           # bouteilles par voyage de la navette
const SHUTTLE_THRESHOLD := 300     # la navette part quand le bar a moins de verres que ça

# ------------------------------------------------------------------ recettes (pour une fournée de 12 bouteilles)
const RECIPES := {
	"gin":    {"nom": "Gin de baignoire", "duree": 120.0, "besoin": {"sucre": 2, "levure": 1, "genievre": 1, "charbon": 1, "bouteilles": 1}},
	"whisky": {"nom": "Whisky de maïs",   "duree": 180.0, "besoin": {"mais": 3, "sucre": 1, "levure": 1, "charbon": 1, "bouteilles": 1}},
}

# ------------------------------------------------------------------ objets à placer en mode construction
# size = cases occupées (largeur x, profondeur z) avant rotation
const PLACEABLES := {
	"table2":    {"nom": "Table ronde (2 places)",     "prix": 12.0,  "locs": ["bar"], "size": Vector2i(2, 1), "prestige": 0,
				  "seats": [Vector3(-0.85, 0, 0), Vector3(0.85, 0, 0)]},
	"table4":    {"nom": "Table carrée (4 places)",    "prix": 22.0,  "locs": ["bar"], "size": Vector2i(2, 2), "prestige": 0,
				  "seats": [Vector3(-0.85, 0, 0), Vector3(0.85, 0, 0), Vector3(0, 0, -0.85), Vector3(0, 0, 0.85)]},
	"banquette": {"nom": "Banquette en cuir (3 places)", "prix": 35.0, "locs": ["bar"], "size": Vector2i(3, 1), "prestige": 1,
				  "seats": [Vector3(-0.9, 0, -0.1), Vector3(0, 0, -0.1), Vector3(0.9, 0, -0.1)]},
	"plante":    {"nom": "Plante en pot",              "prix": 6.0,   "locs": ["bar"], "size": Vector2i(1, 1), "prestige": 1},
	"palmier":   {"nom": "Palmier en bac",             "prix": 20.0,  "locs": ["bar"], "size": Vector2i(1, 1), "prestige": 2},
	"lampe":     {"nom": "Lampadaire Art déco",        "prix": 18.0,  "locs": ["bar"], "size": Vector2i(1, 1), "prestige": 2},
	"paravent":  {"nom": "Paravent chinois",           "prix": 14.0,  "locs": ["bar"], "size": Vector2i(2, 1), "prestige": 1},
	"tapis":     {"nom": "Tapis persan",               "prix": 25.0,  "locs": ["bar"], "size": Vector2i(2, 2), "prestige": 2},
	"jukebox":   {"nom": "Juke-box",                   "prix": 45.0,  "locs": ["bar"], "size": Vector2i(1, 1), "prestige": 2},
	"alambic":   {"nom": "Alambic en cuivre (12 bouteilles)", "prix": 60.0, "locs": ["cave", "entrepot"], "size": Vector2i(2, 2), "prestige": 0,
				  "still": {"lot": 12, "duree": 1.0}},
	"colonne":   {"nom": "Colonne de distillation (36 bouteilles)", "prix": 260.0, "locs": ["entrepot"], "size": Vector2i(2, 2), "prestige": 0,
				  "still": {"lot": 36, "duree": 1.25}},
	"cuve":      {"nom": "Cuve de fermentation (alambics voisins +25 % de vitesse)", "prix": 35.0, "locs": ["cave", "entrepot"], "size": Vector2i(1, 1), "prestige": 0},
	"etagere":   {"nom": "Étagère de stockage (+25 places)", "prix": 15.0, "locs": ["cave", "entrepot"], "size": Vector2i(2, 1), "prestige": 0},
}

# ------------------------------------------------------------------ personnel
const STAFF := {
	"barman":    {"nom": "Barmans",       "salaire": 4.0, "max": 4, "info": "Préparent les verres au comptoir."},
	"serveuse":  {"nom": "Serveuses",     "salaire": 3.0, "max": 4, "info": "Apportent les verres aux tables : service plus rapide, clients plus patients."},
	"pianiste":  {"nom": "Pianiste",      "salaire": 6.0, "max": 1, "info": "Joue de 20 h à 2 h : attire du monde et plaît aux gens chics."},
	"cave":      {"nom": "Distillateurs du sous-sol", "salaire": 5.0, "max": 4, "info": "Un distillateur fait tourner deux alambics du sous-sol."},
	"entrepot":  {"nom": "Distillateurs de l'entrepôt", "salaire": 5.0, "max": 6, "info": "Un distillateur fait tourner deux appareils de l'entrepôt."},
	"hotesse":   {"nom": "Hôtesses du Salon Rouge", "salaire": 5.0, "max": 6, "info": "Chaque hôtesse reçoit un visiteur à la fois, de 20 h à 4 h (maison close requise)."},
}
const RENT := 6.0

# ------------------------------------------------------------------ types de clients
# budget : jusqu'où ils acceptent de payer (× prix de référence) · sens : sensibilité au prix
const CLIENTS := {
	"ouvrier":  {"nom": "Ouvrier",   "budget": 0.9, "sens": 1.4, "gin": 0.65, "heat": 0.0, "tip": 0.0,
				 "coats": [Color(0.32, 0.26, 0.18), Color(0.25, 0.25, 0.27), Color(0.35, 0.3, 0.24)], "hat": "cap", "hat_col": Color(0.25, 0.2, 0.15)},
	"gangster": {"nom": "Gangster",  "budget": 1.3, "sens": 0.6, "gin": 0.2, "heat": 0.35, "tip": 0.15,
				 "coats": [Color(0.06, 0.06, 0.07), Color(0.1, 0.08, 0.08)], "hat": "fedora", "hat_col": Color(0.05, 0.05, 0.05)},
	"chic":     {"nom": "Gens chics", "budget": 1.9, "sens": 0.3, "gin": 0.5, "heat": 0.0, "tip": 0.25,
				 "coats": [Color(0.85, 0.82, 0.74), Color(0.55, 0.15, 0.22), Color(0.2, 0.25, 0.45)], "hat": "fedora", "hat_col": Color(0.75, 0.72, 0.65)},
}

# ------------------------------------------------------------------ calendrier historique
const MONTHS := ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"]
const WEEKDAYS := ["lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi", "dimanche"]
const START_DATE := [1930, 3, 3]          # lundi 3 mars 1930
# rythme : combien de jours du calendrier passent à chaque journée de jeu
const CAL_STEPS := {1: "1 jour par journée (réaliste)", 7: "1 semaine par journée (conseillé)", 30: "1 mois par journée (rapide)"}
const LICENSE_PRICE := 500.0
const LICENSE_TAX := 0.15

# grands événements, affichés en une du journal à leur date
const HIST_EVENTS := [
	{"date": [1930, 3, 3], "titre": "La Grande Dépression s'installe",
	 "texte": "Depuis le krach d'octobre 1929, les usines ferment une à une. Les ouvriers comptent chaque cent : ils regarderont tes prix de près.\n\nEffet : les ouvriers ont moins d'argent (jusqu'en 1936 environ)."},
	{"date": [1931, 10, 17], "titre": "Le roi de la pègre condamné pour fraude fiscale",
	 "texte": "Le plus célèbre gangster de Chicago, Al Capone, tombe… pour ses impôts impayés. Les agents du Trésor épluchent désormais les comptes de tous les bars de la ville.\n\nEffet : la pression policière monte d'un coup."},
	{"date": [1932, 7, 8], "titre": "Wall Street touche le fond",
	 "texte": "La Bourse a perdu près de 90 % de sa valeur depuis 1929. Un Américain sur quatre est sans emploi.\n\nEffet : c'est l'année la plus dure pour les ouvriers."},
	{"date": [1932, 11, 8], "titre": "Roosevelt élu président",
	 "texte": "Franklin D. Roosevelt remporte l'élection. Il a promis d'abroger la Prohibition. Les jours des bars clandestins sont peut-être comptés…"},
	{"date": [1933, 4, 7], "titre": "La bière légère redevient légale",
	 "texte": "Une nouvelle loi autorise la bière à 3,2 % d'alcool. Les brasseries rouvrent au grand jour.\n\nEffet : un peu moins de clients jusqu'à la fin de la Prohibition."},
	{"date": [1933, 12, 5], "titre": "LA PROHIBITION EST ABOLIE !",
	 "texte": "Le 21e amendement est ratifié : l'alcool redevient légal dans tout le pays. Les bars légaux font baisser les prix.\n\nEffets : les clients attendent des prix plus bas, la police s'intéresse beaucoup moins à toi. Tu peux acheter une licence de débit de boissons (500 $) dans le catalogue : plus aucune descente, plus de clients, mais 15 % de taxes sur chaque verre."},
	{"date": [1939, 9, 1], "titre": "La guerre éclate en Europe",
	 "texte": "L'Allemagne envahit la Pologne. L'Amérique reste neutre… pour l'instant."},
	{"date": [1941, 12, 7], "titre": "Pearl Harbor : l'Amérique entre en guerre",
	 "texte": "Les hommes partent au front. Il devient difficile de trouver du personnel.\n\nEffet : les salaires augmentent de 30 %."},
	{"date": [1942, 5, 5], "titre": "Le sucre est rationné",
	 "texte": "Chaque famille reçoit des tickets de rationnement. Le sucre devient rare et cher, le maïs aussi.\n\nEffet : sucre ×2,5 et maïs ×1,5 dans le catalogue."},
	{"date": [1945, 8, 15], "titre": "LA GUERRE EST FINIE !",
	 "texte": "Le Japon capitule. Toute l'Amérique fait la fête, les soldats rentrent.\n\nEffet : 20 % de clients en plus."},
]

# fêtes : [mois, jour, clé]
const HOLIDAYS := [[3, 17, "stpatrick"], [7, 4, "juillet"], [10, 31, "halloween"], [12, 24, "noel"], [12, 25, "noel"], [12, 31, "nouvelan"]]
const HOLIDAY_NAME := {"stpatrick": "la Saint-Patrick", "juillet": "le 4 Juillet", "halloween": "Halloween", "noel": "Noël", "nouvelan": "le Nouvel An"}
const HOLIDAY_BONUS := {"stpatrick": 1.25, "juillet": 1.3, "halloween": 1.15, "noel": 1.4, "nouvelan": 1.5}

# ------------------------------------------------------------------ publicité (coût payé chaque matin)
# bonus = visibilité en plus (0.15 = +15 %) · chic = bonus en plus pour les gens chics · heat = pression ajoutée chaque jour
const ADS := {
	"cartes":  {"nom": "Cartes de visite discrètes",       "cout": 1.0,  "bonus": 0.15, "chic": 0.0,  "heat": 0.0, "legal": false,
				"info": "Des petites cartes glissées aux bons clients, avec le mot de passe au dos."},
	"gamins":  {"nom": "Gamins des rues et homme-sandwich", "cout": 3.0,  "bonus": 0.30, "chic": 0.0,  "heat": 3.0, "legal": false,
				"info": "Des gamins soufflent l'adresse aux passants, un homme-sandwich arpente le trottoir. Efficace, mais voyant."},
	"taxis":   {"nom": "Pourboires aux chauffeurs de taxi", "cout": 5.0,  "bonus": 0.25, "chic": 0.40, "heat": 1.0, "legal": false,
				"info": "Les taxis déposent leurs clients chez Joe's. Idéal pour attirer les gens chics."},
	"journal": {"nom": "Annonce dans le Crieur de Chicago", "cout": 8.0,  "bonus": 0.50, "chic": 0.10, "heat": 0.0, "legal": true,
				"info": "Une belle annonce dans le journal (après la fin de la Prohibition)."},
	"radio":   {"nom": "Réclame à la radio",                "cout": 15.0, "bonus": 0.80, "chic": 0.20, "heat": 0.0, "legal": true,
				"info": "« Chez Joe's, le meilleur swing de Chicago ! » Toute la ville l'entend (après la fin de la Prohibition)."},
}


# ------------------------------------------------------------------ arrière-cour et maison close
const ANNEX_PRICE := 600.0          # terrain derrière le bar
const ANNEX_RENT := 3.0
const SALON_PRICE := 1500.0         # aménagement de la maison close
const SALON_RENT := 4.0
const SALON_TIME := 60.0            # minutes de jeu par visite
const SALON_VISIT := {"ouvrier": 3.0, "gangster": 6.0, "chic": 10.0}      # prix d'une visite (1930)
const SALON_CHANCE := {"ouvrier": 0.05, "gangster": 0.22, "chic": 0.15}   # client du bar qui file au salon
const SALON_HEAT := 0.8             # pression ajoutée par visite

# ------------------------------------------------------------------ le quartier
const CROSS_X := -17.0              # Maxwell Street (perpendiculaire)
const BACK_Z := -28.0               # la ruelle derrière le bar
const ANNEX_Z := -18.5              # centre de l'arrière-cour
const TRIPOT_PRICE := 700.0         # tripot clandestin dans la cour
const TRIPOT_RAKE := 1.3            # part de la maison par joueur et par heure (1930)
