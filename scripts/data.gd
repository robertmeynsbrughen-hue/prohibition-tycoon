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
