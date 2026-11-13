extends RefCounted
## Toutes les données du jeu : catalogue, recettes, objets à placer, types de clients.
## On modifie ici l'équilibrage sans toucher au reste du code.

const SPIRITS := ["gin", "whisky", "rhum", "biere", "bourbon"]
const SPIRIT_NAME := {"gin": "Gin", "whisky": "Whisky", "rhum": "Rhum", "biere": "Bière", "bourbon": "Bourbon"}
const REF_PRICE := {"gin": 0.30, "whisky": 0.40, "rhum": 0.45, "biere": 0.15, "bourbon": 0.70}
const NEW_SPIRITS := ["rhum", "biere", "bourbon"]       # recettes réservées à l'entrepôt
const WHOLESALE_BASE := {"gin": 3.0, "whisky": 4.2, "rhum": 4.6, "biere": 1.6, "bourbon": 7.5}
# préférences des clients (poids) ; ils ne choisissent que parmi ce qui est en stock au bar
const PREFS := {
	"ouvrier":  {"gin": 0.35, "whisky": 0.25, "biere": 0.3, "rhum": 0.1, "bourbon": 0.0},
	"gangster": {"gin": 0.15, "whisky": 0.35, "biere": 0.05, "rhum": 0.2, "bourbon": 0.25},
	"chic":     {"gin": 0.25, "whisky": 0.2, "biere": 0.0, "rhum": 0.25, "bourbon": 0.3},
}

# ------------------------------------------------------------------ lieux
# bar : rez-de-chaussée de Joe's · cave : sous-sol de Joe's · entrepot : entrepôt de la 12e rue
const LOC_NAME := {"bar": "Joe's (salle)", "cave": "Joe's (sous-sol)", "entrepot": "Entrepôt", "etage": "Joe's (étage)"}
const BASE_Y := -4.5
const LOC_Y := {"bar": 0.0, "cave": -4.5, "entrepot": 0.0, "etage": 4.2}
# cases de la grille : x de x0 à x1-1, z de z0 à z1-1 (1 case = 1 mètre)
const LOC_GRID := {
	"bar": [-6, 6, -13, -1],
	"cave": [-6, 6, -13, -1],
	"entrepot": [12, 22, -13, -1],
	"etage": [-6, 6, -13, -1],
}
# zones interdites à la construction : [x0, x1, z0, z1] en cases
const LOC_BLOCKED := {
	"bar": [[-6, 2, -13, -9], [2, 6, -13, -11], [4, 6, -7, -4], [-1, 1, -4, -1], [-6, -4, -3, -1]],
	"cave": [[-6, -1, -13, -7], [-6, -1, -4, -1], [4, 6, -5, -1], [0, 4, -4, -2], [5, 6, -11, -7], [-2, -1, -7, -6], [2, 3, -7, -6]],
	"entrepot": [[15, 19, -3, -1]],
	"etage": [[-6, -1, -13, -10], [1, 6, -13, -9], [4, 6, -7, -5], [-11, -7, -13, -12]],
}

# ------------------------------------------------------------------ catalogue (consommables)
const ITEMS := {
	"sucre":      {"nom": "Sac de sucre (25 kg)",           "prix": 3.0,  "info": "Base de tous les alcools"},
	"mais":       {"nom": "Sac de maïs (25 kg)",            "prix": 2.0,  "info": "Pour le whisky de maïs"},
	"levure":     {"nom": "Paquet de levure",               "prix": 0.5,  "info": "Fait fermenter le moût"},
	"genievre":   {"nom": "Sac de baies de genièvre",       "prix": 2.0,  "info": "Donne son goût au gin"},
	"charbon":    {"nom": "Sac de charbon",                 "prix": 1.0,  "info": "Chauffe les alambics"},
	"bouteilles": {"nom": "Caisse de 12 bouteilles vides",  "prix": 1.2,  "info": "Pour mettre en bouteille"},
	"melasse":    {"nom": "Tonneau de mélasse",             "prix": 2.5,  "info": "Pour le rhum (entrepôt)"},
	"orge":       {"nom": "Sac d'orge maltée",              "prix": 1.5,  "info": "Pour la bière (entrepôt)"},
	"houblon":    {"nom": "Balle de houblon",               "prix": 1.2,  "info": "Pour la bière (entrepôt)"},
	"fut":        {"nom": "Fût de chêne neuf",              "prix": 4.0,  "info": "Pour vieillir le bourbon (entrepôt)"},
	"whisky_ca":  {"nom": "Caisse de whisky canadien (12)", "prix": 30.0, "info": "Contrebande, prêt à servir (livré au bar)"},
}
const RAW_KEYS := ["sucre", "mais", "levure", "genievre", "charbon", "bouteilles", "melasse", "orge", "houblon", "fut"]
const BASE_CAPACITY := 30         # unités de matières premières stockables par lieu sans étagère
const SHELF_CAPACITY := 25
const PALLET_CAPACITY := 50
const WH_EXT_PRICE := 1500.0        # agrandissement de l'entrepôt (vers la ruelle)
const WH_EXT_CAPACITY := 100
const PARKING_PRICE := 2000.0       # parking derrière le bar
const PARKING_BONUS := 1.10         # +10 % de fréquentation
const SALON_UPGRADES := {
	"champagne": {"nom": "Service champagne et cigares", "prix": 400.0, "info": "Chaque visite rapporte 25 % de plus."},
	"musique":   {"nom": "Salon d'attente avec pianiste", "prix": 350.0, "info": "30 % de visiteurs en plus."},
	"suites":    {"nom": "Suites privées capitonnées", "prix": 900.0, "info": "Visites +30 % et pression −20 % : les clients chics adorent la discrétion."},
	"aile":      {"nom": "Un étage de plus (nouvelle aile)", "prix": 1200.0, "info": "Quatre chambres de plus : jusqu'à 10 hôtesses."},
}

const TRUCK_PRICE := 80.0
const WAREHOUSE_PRICE := 400.0
const WAREHOUSE_RENT := 4.0
const SHUTTLE_LOAD := 48           # bouteilles par voyage de la navette
const SHUTTLE_THRESHOLD := 800     # la navette part quand le bar a moins de verres que ça (80 bouteilles)

# ------------------------------------------------------------------ recettes (pour une fournée de 12 bouteilles)
const RECIPES := {
	"gin":     {"nom": "Gin de baignoire", "duree": 120.0, "besoin": {"sucre": 2, "levure": 1, "genievre": 1, "charbon": 1, "bouteilles": 1}},
	"whisky":  {"nom": "Whisky de maïs",   "duree": 180.0, "besoin": {"mais": 3, "sucre": 1, "levure": 1, "charbon": 1, "bouteilles": 1}},
	"rhum":    {"nom": "Rhum de mélasse",  "duree": 200.0, "besoin": {"melasse": 3, "levure": 1, "charbon": 1, "bouteilles": 1}, "entrepot": true},
	"biere":   {"nom": "Bière de contrebande", "duree": 90.0, "besoin": {"orge": 2, "houblon": 1, "levure": 1, "bouteilles": 2}, "entrepot": true, "rendement": 2},
	"bourbon": {"nom": "Bourbon vieilli en fût", "duree": 360.0, "besoin": {"mais": 3, "fut": 1, "levure": 1, "charbon": 1, "bouteilles": 1}, "entrepot": true, "qualite": 0.3},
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
	"palette":   {"nom": "Palettes et rayonnage lourd (+50 places)", "prix": 40.0, "locs": ["entrepot"], "size": Vector2i(2, 2), "prestige": 0},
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
const CAL_STEPS := {0: "Calé sur la campagne (conseillé)", 1: "1 jour par journée (réaliste)", 7: "1 semaine par journée", 30: "1 mois par journée (rapide)"}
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
	{"date": [1946, 3, 5], "titre": "Un « rideau de fer » s'abat sur l'Europe",
	 "texte": "Dans un discours resté célèbre, Churchill annonce le début d'une nouvelle guerre, froide celle-là. En Amérique, on se méfie désormais des « rouges »… et le FBI a d'autres chats à fouetter que la pègre."},
	{"date": [1948, 11, 3], "titre": "« DEWEY BAT TRUMAN » : LE GRAND RATÉ DU CHICAGO TRIBUNE",
	 "texte": "Le journal a imprimé la victoire du mauvais candidat. Truman brandit la Une en riant. Dans les bars, on se moque des journalistes toute la semaine.", "effets": {"clients": 1.1}, "duree": 2},
	{"date": [1950, 6, 25], "titre": "La guerre éclate en Corée",
	 "texte": "Les troupes américaines repartent au combat, sous le drapeau des Nations unies. Les réservistes sont rappelés.", "effets": {"salaires": 1.1}, "duree": 15},
	{"date": [1955, 4, 15], "titre": "Un nouveau restaurant de hamburgers ouvre à Des Plaines",
	 "texte": "Un vendeur de mixeurs nommé Ray Kroc ouvre un « McDonald's » dans la banlieue de Chicago. Quinze cents le hamburger : l'Amérique pressée a trouvé sa cantine."},
	{"date": [1955, 4, 20], "titre": "Richard J. Daley élu maire de Chicago",
	 "texte": "Le patron de la machine démocrate prend la mairie. Il la gardera vingt et un ans. Ceux qui savent rendre service ont un ami à l'hôtel de ville.", "effets": {"racket": 1.1}, "duree": 20},
	{"date": [1956, 9, 9], "titre": "Elvis Presley chez Ed Sullivan",
	 "texte": "Soixante millions de téléspectateurs. Les parents s'indignent, les adolescents hurlent, les juke-box chauffent.", "effets": {"clients": 1.15}, "duree": 3},
	{"date": [1957, 10, 4], "titre": "Les Soviétiques lancent Spoutnik",
	 "texte": "Un petit satellite fait « bip-bip » au-dessus de l'Amérique. Le pays a peur d'avoir pris du retard. Dans les bars, on regarde le ciel."},
	{"date": [1958, 12, 1], "titre": "Incendie de l'école Our Lady of the Angels",
	 "texte": "Un terrible incendie dans une école du West Side. Toute la ville est en deuil ; les bars du quartier ferment leurs portes par respect pendant une soirée.", "effets": {"clients": 0.7}, "duree": 1},
	{"date": [1962, 10, 22], "titre": "Crise des missiles de Cuba",
	 "texte": "Kennedy annonce le blocus de Cuba. Pendant treize jours, le monde retient son souffle. Les gens restent chez eux, l'oreille collée à la radio.", "effets": {"passants": 0.7, "clients": 0.8}, "duree": 3},
	{"date": [1966, 7, 1], "titre": "Martin Luther King s'installe à Chicago",
	 "texte": "Le pasteur loue un appartement dans le West Side pour dénoncer les taudis et la ségrégation du logement. La ville est sous tension, la police nerveuse.", "effets": {"heat": 1.2}, "duree": 3},
	{"date": [1968, 4, 5], "titre": "Émeutes dans le West Side après l'assassinat de Martin Luther King",
	 "texte": "La colère explose après l'assassinat du pasteur à Memphis. Des pâtés de maisons brûlent sur West Madison Street ; la Garde nationale patrouille.", "effets": {"passants": 0.6, "clients": 0.7, "heat": 1.3}, "duree": 3},
	{"date": [1969, 8, 15], "titre": "Woodstock : un demi-million de jeunes dans un champ",
	 "texte": "Trois jours de musique et de pluie. La jeunesse ne boit plus le même alcool que ses parents… et ne fréquente plus les mêmes bars."},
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
	"toit_taxi": {"nom": "Panneaux « BAR CHEZ JOE » sur les taxis", "cout": 6.0, "bonus": 0.0, "chic": 0.0, "heat": 0.0, "legal": true,
				"info": "Un panneau lumineux sur le toit des taxis de la ville : ils passent plus souvent devant Joe's, et chaque client qu'ils déposent entre à coup sûr (après la fin de la Prohibition)."},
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
const CASINO_PRICE := 1500.0        # transformation du sous-sol en casino (entrepôt requis)
const CASINO_RENT := 8.0            # croupiers et videurs, par jour
const CASINO_TABLES := {
	"roulette":  {"nom": "Roulette", "prix": 0.0, "gain": 24.0, "info": "La reine du casino."},
	"blackjack": {"nom": "Table de black-jack", "prix": 350.0, "gain": 18.0, "info": "Les joueurs affrontent le croupier : un revenu régulier."},
	"des":       {"nom": "Table de dés (craps)", "prix": 250.0, "gain": 15.0, "info": "Bruyante et populaire, les ouvriers adorent."},
	"prive":     {"nom": "Salon privé de poker", "prix": 600.0, "gain": 36.0, "cave_ext": true, "info": "Une table à gros enjeux dans la cave voûtée, pour les gens de Gold Coast."},
}
const STAND_TIR_PRICE := 400.0      # stand de tir dans la cour
const TRIPOT_PRICE := 700.0         # tripot clandestin dans la cour
const TRIPOT_RAKE := 1.3            # part de la maison par joueur et par heure (1930)

# ------------------------------------------------------------------ le journal du matin : événements aléatoires
# effets : multiplicateurs pendant « duree » jours (prix_<ingrédient>, clients, passants, heat, salaires,
# tolerance, salon, racket, grossiste, rivaux) ; effets immédiats : argent, pression, preuves, reputation, satisfaction, rival_men
const DAILY_NEWS := [
	{"ton": "bon", "titre": "RÉCOLTE RECORD DE MAÏS DANS L'IOWA", "texte": "Les silos débordent, les fermiers bradent leurs stocks. Les grossistes de Chicago baissent leurs prix.", "duree": 4, "effets": {"prix_mais": 0.6}},
	{"ton": "bon", "titre": "UNE RAFFINERIE INONDE LE MARCHÉ DE SUCRE", "texte": "La raffinerie Sweetwater a produit trois fois trop : le sucre se vend à prix cassé.", "duree": 3, "effets": {"prix_sucre": 0.65}},
	{"ton": "bon", "titre": "CANICULE SUR CHICAGO : TOUT LE MONDE A SOIF", "texte": "Le thermomètre affiche 38 °C. Les citadins cherchent désespérément un endroit frais… et un verre.", "duree": 2, "effets": {"clients": 1.25, "passants": 1.2}},
	{"ton": "bon", "titre": "LE CHEF DE LA POLICE PART PÊCHER EN FLORIDE", "texte": "Le commissaire principal s'offre deux semaines de vacances à Miami. Ses adjoints semblent soudain beaucoup moins zélés.", "duree": 3, "effets": {"heat": 0.5}},
	{"ton": "bon", "titre": "UN CRITIQUE MONDAIN ENCENSE LES BARS DU QUARTIER", "texte": "« L'ambiance la plus vivante de la ville », écrit le chroniqueur du Herald, sans citer de nom. Tout le monde a compris.", "duree": 3, "effets": {"clients": 1.15, "reputation": 0.08}},
	{"ton": "bon", "titre": "FIN DE LA GRÈVE DES DOCKERS : LES PAIES TOMBENT", "texte": "Après six semaines, les dockers reprennent le travail avec une augmentation. Ils ont de l'argent à dépenser.", "duree": 3, "effets": {"tolerance": 1.15, "clients": 1.1}},
	{"ton": "bon", "titre": "UN MILLIONNAIRE EXCENTRIQUE JETTE DES BILLETS DEPUIS SON AUTOMOBILE", "texte": "Le vieux Cornelius Bratt a traversé la ville en lançant des billets par la fenêtre. Tes gars en ont ramassé une bonne poignée.", "duree": 0, "effets": {"argent": 120.0}},
	{"ton": "bon", "titre": "AMNISTIE FISCALE : LE TRÉSOR PERD DES DOSSIERS", "texte": "Un incendie « accidentel » a ravagé les archives fédérales de Chicago. Des milliers de dossiers sont partis en fumée.", "duree": 0, "effets": {"preuves": -15.0}},
	{"ton": "bon", "titre": "GUERRE OUVERTE ENTRE LES DOYLE ET LES LOMBARDI", "texte": "Les deux familles se déchirent pour un champ de courses. Elles ont d'autres chats à fouetter que toi.", "duree": 4, "effets": {"rivaux": 0.4, "rival_men": -2.0}},
	{"ton": "bon", "titre": "CONGRÈS NATIONAL DES VENDEURS D'ASPIRATEURS EN VILLE", "texte": "Trois mille représentants de commerce envahissent les hôtels. Leur slogan : « Le jour on vend, la nuit on boit. »", "duree": 2, "effets": {"clients": 1.3, "passants": 1.15}},
	{"ton": "bon", "a": 1933, "titre": "PÉNURIE DE GIN À NEW YORK", "texte": "Les bars de Manhattan sont à sec. Les grossistes du Midwest rachètent tout ce qu'ils trouvent, à prix d'or.", "duree": 3, "effets": {"grossiste": 1.4}},
	{"ton": "bon", "a": 1933, "titre": "LES DAMES DE LA HAUTE SOCIÉTÉ DÉCOUVRENT LES SPEAKEASIES", "texte": "C'est la nouvelle lubie de Gold Coast : s'encanailler dans un bar clandestin. Les tenues de soirée envahissent les bas quartiers.", "duree": 3, "effets": {"tolerance": 1.2, "salon": 1.2}},
	{"ton": "bon", "titre": "LE FISC RECRUTE… ET SE TROMPE D'ADRESSE", "texte": "Un inspecteur des impôts débutant a saisi par erreur les comptes d'une chorale baptiste. Le Trésor présente ses excuses et lève le pied.", "duree": 0, "effets": {"preuves": -10.0}},
	{"ton": "bon", "titre": "FÊTE DE QUARTIER SUR MAXWELL STREET", "texte": "Fanfare, stands de saucisses et bals improvisés : tout le quartier est dehors jusqu'au bout de la nuit.", "duree": 2, "effets": {"clients": 1.3, "passants": 1.25}},
	{"ton": "bon", "titre": "UN CARGO DE SUCRE ÉCHOUÉ DANS LE PORT", "texte": "Le Mary-Ellen s'est échoué sur un banc de sable. Sa cargaison est revendue à la sauvette, à des prix ridicules.", "duree": 3, "effets": {"prix_sucre": 0.5, "prix_mais": 0.8}},
	{"ton": "bon", "titre": "LA POLICE OCCUPÉE PAR UN CAMBRIOLAGE DE BANQUE", "texte": "Un casse spectaculaire à la First National mobilise tous les policiers de la ville. Les patrouilles de quartier sont suspendues.", "duree": 2, "effets": {"heat": 0.4, "pression": -10.0}},
	{"ton": "bon", "titre": "LES VERRERIES SOLDENT LEURS STOCKS", "texte": "Surproduction dans l'Ohio : les bouteilles vides se vendent pour une bouchée de pain.", "duree": 4, "effets": {"prix_bouteilles": 0.5}},
	{"ton": "bon", "titre": "UNE STAR DE CINÉMA EN VISITE INCOGNITO", "texte": "On l'aurait vue boire un verre dans un bar clandestin du quartier. Tout Chicago veut faire pareil.", "duree": 3, "effets": {"clients": 1.2, "tolerance": 1.1, "reputation": 0.05}},
	{"ton": "bon", "titre": "JOUR DE PAIE À L'USINE MCCORMICK", "texte": "Dix mille ouvriers touchent leur prime de fin de saison. Les bars vont faire le plein ce soir.", "duree": 1, "effets": {"clients": 1.4, "tolerance": 1.1}},
	{"ton": "bon", "titre": "UN ONCLE D'AMÉRIQUE LÈGUE UN PETIT HÉRITAGE", "texte": "Un lointain cousin de Joe, mort dans le Nebraska, lui laisse ses économies. On n'a jamais su ce qu'il faisait dans la vie.", "duree": 0, "effets": {"argent": 200.0}},
	{"ton": "bon", "a": 1933, "titre": "LES LIGUES DE TEMPÉRANCE EN CONGRÈS… À MILWAUKEE", "texte": "Toutes les militantes ont pris le train pour le Wisconsin. Chicago respire.", "duree": 3, "effets": {"clients": 1.15, "heat": 0.8}},
	{"ton": "bon", "titre": "LE GENIÈVRE ARRIVE PAR TRAINS ENTIERS", "texte": "Une récolte exceptionnelle dans les collines du Tennessee fait chuter le prix des baies de genièvre.", "duree": 4, "effets": {"prix_genievre": 0.55}},
	{"ton": "bon", "titre": "UN SAINT PATRON POUR LES BARMANS ?", "texte": "Un prêtre irlandais bénit publiquement « tous ceux qui servent à boire aux âmes fatiguées ». Les gens se sentent moins coupables.", "duree": 2, "effets": {"clients": 1.15, "salon": 1.15}},
	{"ton": "bon", "titre": "LES RIVAUX SE FONT RAFLER PAR LES FÉDÉRAUX", "texte": "Une descente spectaculaire a vidé les entrepôts d'une famille rivale. Ses hommes se terrent.", "duree": 3, "effets": {"rivaux": 0.5, "rival_men": -3.0}},
	{"ton": "bon", "titre": "LES SYNDICATS SIGNENT UNE TRÊVE", "texte": "Accord historique : pas de hausse de salaire cette année, et même une petite baisse des charges.", "duree": 4, "effets": {"salaires": 0.8}},
	{"ton": "bon", "titre": "FIÈVRE DU RACKET : LES COMMERÇANTS PAIENT SANS DISCUTER", "texte": "Après une série d'incendies mystérieux, les boutiquiers paient leur « protection » rubis sur l'ongle.", "duree": 3, "effets": {"racket": 1.5}},
	{"ton": "neutre", "titre": "UNE BALEINE AURAIT ÉTÉ APERÇUE DANS LE LAC MICHIGAN", "texte": "Trois pêcheurs jurent l'avoir vue. Les scientifiques de l'université haussent les épaules ; les badauds se pressent sur les quais.", "duree": 1, "effets": {"passants": 1.05}},
	{"ton": "neutre", "a": 1938, "titre": "MARATHON DE DANSE : 41E JOUR, ILS TIENNENT TOUJOURS", "texte": "Les deux derniers couples du marathon de l'Aragon Ballroom dorment debout mais refusent d'abandonner. Le prix : 500 dollars et une Ford.", "duree": 0, "effets": {}},
	{"ton": "neutre", "titre": "ÉLECTION DU CHAT LE PLUS LAID DE CHICAGO", "texte": "Le jury a sacré « Monsieur Patate », un matou borgne de Bridgeport. Son propriétaire a fondu en larmes.", "duree": 0, "effets": {}},
	{"ton": "neutre", "titre": "UN INVENTEUR PRÉSENTE SA VOITURE VOLANTE", "texte": "L'engin a décollé de vingt centimètres avant de s'écraser dans un étal de choux. Personne n'est blessé, sauf les choux.", "duree": 1, "effets": {"passants": 1.05}},
	{"ton": "neutre", "titre": "ÉPAIS BROUILLARD SUR LA VILLE", "texte": "On n'y voit pas à trois mètres. Les passants rasent les murs… et les policiers ne voient pas grand-chose non plus.", "duree": 1, "effets": {"passants": 0.85, "heat": 0.8}},
	{"ton": "neutre", "a": 1937, "titre": "LA MODE EST AUX GUÊTRES À CARREAUX", "texte": "Les élégants ne jurent plus que par elles. Les tailleurs du Loop sont débordés de commandes.", "duree": 0, "effets": {}},
	{"ton": "neutre", "titre": "LE MAIRE FAIT INSTALLER DES RÉVERBÈRES PARTOUT", "texte": "Des rues plus sûres, plus de promeneurs le soir… mais aussi moins d'ombres pour les affaires discrètes.", "duree": 4, "effets": {"passants": 1.1, "heat": 1.15}},
	{"ton": "mauvais", "titre": "LE PRIX DU SUCRE S'ENVOLE", "texte": "Une maladie ravage les plantations de Cuba. Les cours du sucre doublent à la bourse de Chicago.", "duree": 4, "effets": {"prix_sucre": 1.7}},
	{"ton": "mauvais", "titre": "LEVURE CONTAMINÉE : RAPPEL GÉNÉRAL", "texte": "Un lot de levure avariée a été retiré de la vente. Les rares paquets sains se vendent à prix d'or.", "duree": 3, "effets": {"prix_levure": 2.2}},
	{"ton": "mauvais", "a": 1933, "titre": "NOUVELLE LOI : AMENDES DOUBLÉES POUR LES DÉBITS CLANDESTINS", "texte": "Le conseil municipal vote la « loi Hargrove ». Les patrouilles sont renforcées dans tous les quartiers.", "duree": 5, "effets": {"heat": 1.5}},
	{"ton": "mauvais", "a": 1933, "titre": "CROISADE DES LIGUES DE TEMPÉRANCE", "texte": "Cinq cents militantes défilent en chantant des cantiques devant les bars suspects. Les clients hésitent à pousser la porte.", "duree": 3, "effets": {"clients": 0.8}},
	{"ton": "mauvais", "titre": "VAGUE DE FROID SIBÉRIENNE", "texte": "Moins vingt-cinq degrés au petit matin : tout le monde reste calfeutré chez soi.", "duree": 2, "effets": {"passants": 0.7}},
	{"ton": "mauvais", "titre": "LES SYNDICATS EXIGENT DES HAUSSES DE SALAIRE", "texte": "Barmans, serveuses et ouvriers menacent de débrayer. Il faudra payer plus cher pour garder tout le monde.", "duree": 4, "effets": {"salaires": 1.25}},
	{"ton": "mauvais", "titre": "UN JUGE INCORRUPTIBLE NOMMÉ À LA COUR FÉDÉRALE", "texte": "Le juge Ambrose Whitlock refuse les enveloppes et lit tous les dossiers. Les avocats de la pègre en perdent le sommeil.", "duree": 3, "effets": {"preuves": 10.0, "heat": 1.2}},
	{"ton": "mauvais", "a": 1933, "titre": "SCANDALE : DE L'ALCOOL FRELATÉ REND AVEUGLE", "texte": "Une gnôle de baignoire a envoyé vingt personnes à l'hôpital. Les buveurs se méfient de tout ce qu'on leur sert.", "duree": 3, "effets": {"tolerance": 0.85, "clients": 0.9}},
	{"ton": "mauvais", "titre": "LES NOVAK RECRUTENT EN MASSE DANS LES ABATTOIRS", "texte": "Les Novak embauchent tous les gros bras de Back of the Yards. Ça sent la poudre.", "duree": 3, "effets": {"rivaux": 1.7, "rival_men": 2.0}},
	{"ton": "mauvais", "titre": "INSPECTION SANITAIRE SURPRISE DANS TOUT LE QUARTIER", "texte": "Des inspecteurs municipaux fouinent dans toutes les arrière-boutiques de Maxwell Street.", "duree": 0, "effets": {"pression": 12.0}},
	{"ton": "mauvais", "titre": "CHARBON RATIONNÉ APRÈS UNE GRÈVE DES MINEURS", "texte": "Les mines de l'Illinois sont à l'arrêt. Le charbon devient rare et cher.", "duree": 3, "effets": {"prix_charbon": 1.9}},
	{"ton": "mauvais", "titre": "LE GROSSISTE KAMINSKI DERRIÈRE LES BARREAUX", "texte": "Arrêté pour une sombre histoire de chevaux volés, Kaminski a laissé les affaires à son neveu, qui paie beaucoup moins bien.", "duree": 3, "effets": {"grossiste": 0.6}},
	{"ton": "mauvais", "titre": "NOUVELLE TAXE SUR LES BOUTEILLES EN VERRE", "texte": "La ville taxe le verre pour financer ses égouts. Les verreries répercutent la hausse.", "duree": 4, "effets": {"prix_bouteilles": 1.5}},
	{"ton": "mauvais", "titre": "INCENDIE SUR MAXWELL STREET : LA QUÊTE DES POMPIERS", "texte": "Un entrepôt de chapeaux a brûlé toute la nuit. Les commerçants du quartier sont priés de « donner généreusement » aux pompiers.", "duree": 0, "effets": {"argent": -40.0}},
	{"ton": "mauvais", "titre": "LES BOOKMAKERS FONT LA LOI : LE RACKET RAPPORTE MOINS", "texte": "Les commerçants préfèrent payer les bookmakers. Tes collecteurs reviennent les poches moins pleines.", "duree": 3, "effets": {"racket": 0.6}},
	# ---- années 40
	{"de": 1940, "a": 1945, "ton": "bon", "titre": "UN CONVOI DE PERMISSIONNAIRES DÉBARQUE À UNION STATION", "texte": "Trois mille marins en bordée envahissent le Loop : ils ont trois jours et une solde à dépenser.", "duree": 2, "effets": {"clients": 1.3, "passants": 1.2}},
	{"de": 1942, "a": 1945, "ton": "mauvais", "titre": "COLLECTE DE FERRAILLE : LES ENFANTS DÉMONTENT TOUT", "texte": "Pour l'effort de guerre, les écoliers récupèrent casseroles, grilles et… les enseignes des bars.", "duree": 2, "effets": {"passants": 0.85}},
	{"de": 1942, "a": 1945, "ton": "mauvais", "titre": "COUVRE-FEU D'ESSAI : LA VILLE PLONGÉE DANS LE NOIR", "texte": "Exercice de défense passive : sirènes, rideaux tirés, rues désertes jusqu'à minuit.", "duree": 1, "effets": {"clients": 0.7, "heat": 0.7}},
	{"de": 1942, "a": 1946, "ton": "bon", "titre": "L'USINE DE BOMBARDIERS EMBAUCHE DE NUIT", "texte": "Trois équipes se relaient : à la sortie de minuit, les ouvriers ont soif.", "duree": 3, "effets": {"clients": 1.2}},
	{"de": 1942, "a": 1946, "ton": "neutre", "titre": "LES FEMMES REMPLACENT LES HOMMES DANS LES USINES", "texte": "Rosie la riveteuse a pris le chemin de l'atelier. Le soir, elle aussi aime prendre un verre.", "duree": 2, "effets": {"clients": 1.1}},
	{"de": 1943, "a": 1945, "ton": "mauvais", "titre": "L'OPA TRAQUE LES PRIX ILLÉGAUX", "texte": "Les inspecteurs de l'Office des prix passent les bars au peigne fin : les tarifs sont affichés, contrôlés, comparés.", "duree": 3, "effets": {"tolerance": 0.85}},
	{"de": 1944, "a": 1945, "ton": "bon", "titre": "LIBÉRATION DE PARIS : LA VILLE FAIT LA FÊTE", "texte": "Des inconnus s'embrassent dans la rue : Paris est libre, et Chicago trinque à sa santé.", "duree": 1, "effets": {"clients": 1.35}},
	{"de": 1945, "a": 1949, "ton": "bon", "titre": "LE G.I. BILL REMPLIT LES POCHES DES VÉTÉRANS", "texte": "Prêts, bourses, indemnités : les anciens soldats ont de l'argent et du temps.", "duree": 3, "effets": {"clients": 1.2, "tolerance": 1.05}},
	{"de": 1946, "a": 1949, "ton": "mauvais", "titre": "VAGUE DE GRÈVES DANS TOUT LE PAYS", "texte": "Aciéries, chemins de fer, mines : l'Amérique de l'après-guerre réclame des hausses de salaire.", "duree": 3, "effets": {"salaires": 1.2, "prix_charbon": 1.4}},
	{"de": 1947, "a": 1952, "ton": "neutre", "titre": "LA TÉLÉVISION ARRIVE DANS LES BARS", "texte": "Un poste au-dessus du comptoir et tout le quartier vient regarder la boxe du vendredi.", "duree": 2, "effets": {"clients": 1.15}},
	# ---- années 50
	{"de": 1950, "a": 1953, "ton": "mauvais", "titre": "LA CORÉE RAPPELLE LES RÉSERVISTES", "texte": "Les jeunes hommes repartent sous les drapeaux. Il faut payer plus cher ceux qui restent.", "duree": 4, "effets": {"salaires": 1.15}},
	{"de": 1950, "a": 1959, "ton": "bon", "titre": "LES WHITE SOX FONT LE PLEIN AU COMISKEY PARK", "texte": "Quarante mille supporters à la sortie du stade : les bars du South Side affichent complet.", "duree": 2, "effets": {"clients": 1.25, "passants": 1.15}},
	{"de": 1951, "a": 1959, "ton": "neutre", "titre": "LES BANLIEUES ATTIRENT LES FAMILLES", "texte": "Pavillons, pelouses et voitures neuves : les classes moyennes quittent la ville pour les lotissements.", "duree": 3, "effets": {"passants": 0.9}},
	{"de": 1952, "a": 1959, "ton": "bon", "titre": "LA CONVENTION NATIONALE À L'INTERNATIONAL AMPHITHEATRE", "texte": "Délégués, journalistes et lobbyistes : la ville déborde de gens qui ont des notes de frais.", "duree": 2, "effets": {"clients": 1.3, "tolerance": 1.1}},
	{"de": 1953, "a": 1959, "ton": "mauvais", "titre": "LA COMMISSION DU CRIME DE CHICAGO PUBLIE SA LISTE", "texte": "Les noms, les adresses, les affaires : la presse reprend tout. Les flics doivent se montrer zélés.", "duree": 3, "effets": {"heat": 1.4}},
	{"de": 1954, "a": 1959, "ton": "bon", "titre": "LE ROCK'N'ROLL RAMÈNE LA JEUNESSE DANS LES BARS", "texte": "Juke-box à fond, chaussettes blanches et cheveux gominés : les jeunes dépensent sans compter.", "duree": 2, "effets": {"clients": 1.2}},
	{"de": 1955, "a": 1960, "ton": "neutre", "titre": "LE NOUVEAU MAIRE DALEY PROMET UNE VILLE QUI TRAVAILLE", "texte": "La « machine » démocrate tient la mairie d'une main de fer. Les amis sont récompensés, les autres patientent.", "duree": 3, "effets": {"racket": 1.1}},
	{"de": 1956, "a": 1962, "ton": "bon", "titre": "LES DRIVE-IN ET LES DINERS FONT FUREUR", "texte": "On sort en voiture, on mange dehors, on finit la soirée en ville.", "duree": 2, "effets": {"passants": 1.15}},
	{"de": 1957, "a": 1960, "ton": "mauvais", "titre": "RÉCESSION : LES USINES RALENTISSENT", "texte": "Chômage partiel à la sidérurgie et chez les fabricants d'automobiles : on compte ses sous.", "duree": 4, "effets": {"clients": 0.85, "tolerance": 0.9}},
	{"de": 1958, "a": 1962, "ton": "mauvais", "titre": "LE FBI LANCE SON PROGRAMME « TOP HOODLUM »", "texte": "Chaque bureau doit suivre les dix plus gros gangsters de sa ville. Les filatures se multiplient.", "duree": 3, "effets": {"heat": 1.3}},
	# ---- années 60
	{"de": 1960, "a": 1969, "ton": "bon", "titre": "LE TWIST FAIT DANSER TOUT LE MONDE", "texte": "Même les grands-mères s'y mettent : les bars avec un juke-box ne désemplissent pas.", "duree": 2, "effets": {"clients": 1.2}},
	{"de": 1961, "a": 1969, "ton": "mauvais", "titre": "ÉCOUTES TÉLÉPHONIQUES : LE FBI A DES OREILLES PARTOUT", "texte": "Des micros auraient été découverts dans plusieurs clubs de la ville. On parle bas, on paie en liquide.", "duree": 3, "effets": {"heat": 1.3, "racket": 0.85}},
	{"de": 1962, "a": 1969, "ton": "bon", "titre": "LES CUBS ET LES BEARS : DIMANCHE DE SPORT", "texte": "Base-ball l'après-midi, football le soir : la ville entière est dans les bars.", "duree": 1, "effets": {"clients": 1.3, "passants": 1.2}},
	{"de": 1963, "a": 1969, "ton": "neutre", "titre": "O'HARE DEVIENT LE PREMIER AÉROPORT DU MONDE", "texte": "Des voyageurs de partout transitent par Chicago… et certains prolongent l'escale.", "duree": 2, "effets": {"passants": 1.1, "tolerance": 1.05}},
	{"de": 1964, "a": 1969, "ton": "bon", "titre": "BEATLEMANIA : LES ADOLESCENTS DESCENDENT EN VILLE", "texte": "Ils ont des dollars d'argent de poche et l'envie de faire comme les grands.", "duree": 2, "effets": {"passants": 1.2}},
	{"de": 1965, "a": 1969, "ton": "mauvais", "titre": "LA CONSCRIPTION POUR LE VIETNAM S'INTENSIFIE", "texte": "Les jeunes hommes reçoivent leur feuille de route : il manque du personnel partout.", "duree": 4, "effets": {"salaires": 1.15}},
	{"de": 1966, "a": 1969, "ton": "mauvais", "titre": "MANIFESTATIONS DANS LE LOOP", "texte": "Pancartes, sit-in et cordons de police : le centre-ville est bloqué une bonne partie de la journée.", "duree": 1, "effets": {"passants": 0.75, "heat": 1.2}},
	{"de": 1966, "a": 1969, "ton": "bon", "titre": "LES CLUBS DE PLAYBOY OUVRENT LEURS PORTES", "texte": "Le premier club a ouvert ici même, à Chicago : la nuit est à la mode, et les gens chics sortent.", "duree": 3, "effets": {"tolerance": 1.1, "salon": 1.2}},
	{"de": 1967, "a": 1969, "ton": "mauvais", "titre": "TEMPÊTE DE NEIGE HISTORIQUE SUR CHICAGO", "texte": "Soixante centimètres de neige en une nuit : les voitures sont ensevelies, la ville est paralysée.", "duree": 2, "effets": {"passants": 0.5, "clients": 0.7}},
	{"de": 1968, "a": 1969, "ton": "neutre", "titre": "LA TÉLÉVISION EN COULEUR DANS TOUS LES BARS", "texte": "Les matchs en couleur font revenir les habitués, mais beaucoup restent aussi chez eux devant leur poste.", "duree": 2, "effets": {"clients": 1.05}},
]
const NEWS_LABELS := {
	"prix_mais": "prix du maïs", "prix_sucre": "prix du sucre", "prix_levure": "prix de la levure", "prix_charbon": "prix du charbon",
	"prix_bouteilles": "prix des bouteilles vides", "prix_genievre": "prix du genièvre", "clients": "clients qui entrent", "passants": "passants dans la rue",
	"heat": "pression policière", "salaires": "salaires", "tolerance": "prix acceptés par les clients", "salon": "recettes du Salon Rouge",
	"racket": "revenus du racket", "grossiste": "prix du grossiste", "rivaux": "agressivité des familles rivales",
}

# ------------------------------------------------------------------ objectifs (tutoriel puis conquête de Chicago)
# stat : compteur à atteindre ; aide : ce qu'il faut faire ; argent / xp : récompense
const OBJECTIVES := [
	{"id": "fournee", "nom": "Premières bouteilles", "stat": "fournees", "but": 1, "argent": 40, "xp": 20, "aide": "Descends au sous-sol (Tab), clique sur l'alambic et lance une fournée de gin. Il faut un distillateur (Bureau → Personnel) ou lancer à la main."},
	{"id": "verres20", "nom": "Ouvrir le bal", "stat": "verres", "but": 20, "argent": 40, "xp": 20, "aide": "Garde le bar ouvert le soir avec des prix raisonnables : les passants entrent et commandent."},
	{"id": "commande", "nom": "Faire ses courses", "stat": "commandes", "but": 1, "argent": 30, "xp": 15, "aide": "Bureau → Catalogue : achète du sucre, de la levure, du genièvre et des bouteilles, puis passe commande."},
	{"id": "deco", "nom": "Embellir Joe's", "stat": "prestige", "but": 3, "argent": 50, "xp": 20, "aide": "Mode construction (B) : ajoute des plantes, des lampes ou un tapis. Le prestige attire du monde."},
	{"id": "serveuse", "nom": "Une serveuse en salle", "stat": "serveuses", "but": 1, "argent": 30, "xp": 15, "aide": "Bureau → Personnel : embauche une serveuse, les clients aux tables patienteront plus."},
	{"id": "verres100", "nom": "Cent verres", "stat": "verres", "but": 100, "argent": 80, "xp": 40, "aide": "Continue à servir ! Ajoute des tables en mode construction pour accueillir plus de monde."},
	{"id": "pianiste", "nom": "Un pianiste le soir", "stat": "pianiste", "but": 1, "argent": 60, "xp": 30, "aide": "Bureau → Personnel : un pianiste joue de 20 h à 2 h et attire les gens chics."},
	{"id": "entrepot", "nom": "L'entrepôt de la 12e rue", "stat": "entrepot", "but": 1, "argent": 100, "xp": 50, "aide": "Bureau → Catalogue → Immobilier : achète l'entrepôt, puis installe-y des alambics et des colonnes."},
	{"id": "fournees15", "nom": "Production industrielle", "stat": "fournees", "but": 15, "argent": 120, "xp": 60, "aide": "Plus d'alambics, plus de distillateurs : vise quinze fournées."},
	{"id": "camion", "nom": "Un camion à soi", "stat": "camions", "but": 1, "argent": 60, "xp": 30, "aide": "Bureau → Catalogue : un camion fait la navette entre l'entrepôt et le bar."},
	{"id": "hommes", "nom": "Recruter des hommes de main", "stat": "hommes", "but": 4, "argent": 80, "xp": 40, "aide": "Famille (M) → Hommes de main : recrute deux candidats."},
	{"id": "racket", "nom": "Premier racket", "stat": "quartiers", "but": 2, "argent": 150, "xp": 60, "aide": "Famille (M) → Carte : choisis un quartier indépendant et envoie tes hommes libres racketter."},
	{"id": "annexe", "nom": "L'arrière-cour", "stat": "annexe", "but": 1, "argent": 100, "xp": 40, "aide": "Bureau → Catalogue → Immobilier : achète le terrain derrière le bar."},
	{"id": "salon", "nom": "Le Salon Rouge", "stat": "annexe", "but": 2, "argent": 200, "xp": 80, "aide": "Bureau → Catalogue : aménage la maison close dans l'arrière-cour."},
	{"id": "braquage", "nom": "Braqueur", "stat": "braquages", "but": 1, "argent": 150, "xp": 60, "aide": "Quand un camion rival est signalé à gauche de l'écran, envoie 2 à 4 hommes libres."},
	{"id": "facade", "nom": "Blanchir son argent", "stat": "facades", "but": 1, "argent": 200, "xp": 80, "aide": "Famille → Argent sale & fédéraux : achète une façade avant que l'agent Kane ne s'intéresse à toi."},
	{"id": "quartiers4", "nom": "Un empire en marche", "stat": "quartiers", "but": 4, "argent": 300, "xp": 120, "aide": "Rackette les quartiers indépendants ou attaque les rivaux avec assez d'hommes libres."},
	{"id": "speakeasy", "nom": "Un deuxième bar", "stat": "speakeasies", "but": 1, "argent": 250, "xp": 100, "aide": "Sur la carte, ouvre un speakeasy dans un quartier que tu contrôles."},
	{"id": "niveau8", "nom": "Boss confirmé", "stat": "niveau", "but": 8, "argent": 300, "xp": 0, "aide": "Tout rapporte de l'expérience : dépense tes points dans l'arbre du Boss (K)."},
	{"id": "quartiers6", "nom": "La moitié de Chicago", "stat": "quartiers", "but": 6, "argent": 500, "xp": 200, "aide": "Affaiblis les familles rivales : braquages, attaques, garnisons solides."},
	{"id": "chicago", "nom": "Le maître de Chicago", "stat": "quartiers", "but": 12, "argent": 2000, "xp": 500, "aide": "Tiens douze quartiers, toutes villes confondues. Plus personne ne te résistera."},
]

# ------------------------------------------------------------------ traits du personnel (un par employé, tiré à l'embauche)
# effets moyennés sur le personnel du même métier : service (temps), pourboire, vol, patience, marche,
# piano, vitesse (distillation), ruine (chance de rater une fournée), salon (prix), discretion (pression du salon)
const TRAITS := {
	"barman": {
		"rapide":   {"nom": "Rapide", "info": "sert 30 % plus vite", "effets": {"service": 0.7}},
		"lent":     {"nom": "Lent", "info": "sert 25 % moins vite", "effets": {"service": 1.25}},
		"charmeur": {"nom": "Charmeur", "info": "pourboires +30 %", "effets": {"pourboire": 1.3}},
		"filou":    {"nom": "Filou", "info": "pique 6 % de la recette, mais sert vite", "effets": {"vol": 0.06, "service": 0.85}},
		"honnete":  {"nom": "Honnête", "info": "rien à signaler", "effets": {}},
	},
	"serveuse": {
		"rapide":    {"nom": "Vive", "info": "marche 30 % plus vite", "effets": {"marche": 1.3}},
		"bavarde":   {"nom": "Bavarde", "info": "les clients patientent 25 % plus, mais elle traîne", "effets": {"patience": 1.25, "marche": 0.85}},
		"efficace":  {"nom": "Efficace", "info": "clients plus patients et service rapide", "effets": {"patience": 1.1, "marche": 1.15}},
		"maladroite": {"nom": "Maladroite", "info": "renverse parfois un verre (pourboires −15 %)", "effets": {"pourboire": 0.85}},
		"souriante": {"nom": "Souriante", "info": "pourboires +15 %", "effets": {"pourboire": 1.15}},
	},
	"pianiste": {
		"virtuose": {"nom": "Virtuose", "info": "attire bien plus de monde", "effets": {"piano": 1.25}},
		"fatigue":  {"nom": "Fatigué", "info": "joue mollement", "effets": {"piano": 0.8}},
		"classique": {"nom": "Classique", "info": "joue proprement", "effets": {}},
	},
	"cave": {
		"expert":        {"nom": "Expert", "info": "distille 15 % plus vite", "effets": {"vitesse": 1.15}},
		"maladroit":     {"nom": "Maladroit", "info": "rate parfois une fournée (8 %)", "effets": {"ruine": 0.08}},
		"consciencieux": {"nom": "Consciencieux", "info": "+5 % de vitesse, jamais d'erreur", "effets": {"vitesse": 1.05}},
		"lent":          {"nom": "Lent", "info": "distille 10 % moins vite", "effets": {"vitesse": 0.9}},
	},
	"entrepot": {
		"expert":        {"nom": "Expert", "info": "distille 15 % plus vite", "effets": {"vitesse": 1.15}},
		"maladroit":     {"nom": "Maladroit", "info": "rate parfois une fournée (8 %)", "effets": {"ruine": 0.08}},
		"consciencieux": {"nom": "Consciencieux", "info": "+5 % de vitesse, jamais d'erreur", "effets": {"vitesse": 1.05}},
		"lent":          {"nom": "Lent", "info": "distille 10 % moins vite", "effets": {"vitesse": 0.9}},
	},
	"hotesse": {
		"charmante": {"nom": "Charmante", "info": "visites 15 % plus chères", "effets": {"salon": 1.15}},
		"discrete":  {"nom": "Discrète", "info": "le Salon attire 40 % moins la police", "effets": {"discretion": 0.6}},
		"ordinaire": {"nom": "Ordinaire", "info": "rien à signaler", "effets": {}},
	},
}
const STAFF_NAMES_M := ["Eddie", "Walt", "Gus", "Harold", "Frank", "Lenny", "Otis", "Clarence", "Mort", "Ray", "Stan", "Archie"]
const STAFF_NAMES_F := ["Dolores", "Ruby", "Mabel", "Lillian", "Opal", "Hazel", "Peggy", "Vera", "Ida", "Rosie", "Gloria", "June"]

# ------------------------------------------------------------------ agrandissements
const BAR_EXT_PRICE := 120.0        # racheter la mercerie voisine : salle agrandie
const CAVE_EXT_PRICE := 350.0       # creuser une cave voûtée dessous
const CAVE_EXT_CAPACITY := 30

# ------------------------------------------------------------------ décoration de Joe's (chaque style attire sa clientèle)
# ouvrier / gangster / chic : multiplicateur des chances d'entrer ; prestige ; heat : pression gagnée
const DECOR := {
	"murs": {"titre": "Murs", "options": {
		"brique":  {"nom": "Brique nue", "prix": 0.0, "info": "Simple et chaleureux : les ouvriers s'y sentent chez eux.", "ouvrier": 1.05},
		"papier":  {"nom": "Papier peint Art déco", "prix": 80.0, "info": "Rayures dorées et motifs géométriques : le goût moderne.", "chic": 1.2, "prestige": 1},
		"lambris": {"nom": "Lambris d'acajou", "prix": 150.0, "info": "Boiseries sombres et cossues : gangsters et gens chics adorent.", "gangster": 1.12, "chic": 1.12, "prestige": 2},
		"velours": {"nom": "Tentures de velours rouge", "prix": 120.0, "info": "Ambiance feutrée de cabaret : les gangsters s'y attardent.", "gangster": 1.25, "prestige": 1, "casino": 1.1},
	}},
	"sol": {"titre": "Sol", "options": {
		"planches": {"nom": "Plancher de bois", "prix": 0.0, "info": "Le parquet d'origine, qui craque un peu.", "ouvrier": 1.03},
		"damier":   {"nom": "Carrelage en damier", "prix": 90.0, "info": "Noir et blanc, impeccable : très chic.", "chic": 1.12, "prestige": 1},
		"tapis":    {"nom": "Moquette rouge et or", "prix": 110.0, "info": "On y marche comme sur un nuage.", "chic": 1.08, "gangster": 1.08, "prestige": 1},
	}},
	"eclairage": {"titre": "Éclairage", "options": {
		"ampoules": {"nom": "Ampoules chaudes", "prix": 0.0, "info": "Une lumière jaune et franche."},
		"lustres":  {"nom": "Lustres en cristal", "prix": 200.0, "info": "Le grand chic : les gens de Gold Coast se pressent.", "chic": 1.3, "prestige": 2, "casino": 1.15},
		"neons":    {"nom": "Néons bleus", "prix": 80.0, "info": "Moderne et électrique : la jeunesse et les gangsters aiment.", "gangster": 1.15, "ouvrier": 1.05},
		"lanternes": {"nom": "Lanternes tamisées", "prix": 70.0, "info": "Pénombre discrète : on remarque moins ce qui se passe ici (pression −15 %).", "heat": 0.85},
	}},
	"comptoir": {"titre": "Comptoir", "options": {
		"bois":    {"nom": "Bois verni", "prix": 0.0, "info": "Le comptoir d'origine."},
		"acajou":  {"nom": "Acajou et laiton", "prix": 160.0, "info": "Rutilant : les clients acceptent des prix un peu plus hauts (+5 %).", "chic": 1.1, "prestige": 1, "tolerance": 1.05},
		"zinc":    {"nom": "Zinc à la parisienne", "prix": 100.0, "info": "Le comptoir des bistrots : les ouvriers s'y accoudent volontiers.", "ouvrier": 1.15},
	}},
}
