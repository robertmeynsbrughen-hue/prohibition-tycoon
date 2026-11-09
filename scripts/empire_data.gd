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
}
const HOME := "maxwell"
const RACKET_BASE := 8.0              # $ par jour et par niveau de richesse
const SPEAKEASY_PRICE := 1200.0
const SPEAKEASY_BOTTLES := 10         # bouteilles vendues par jour (+5 par niveau de richesse)

# ------------------------------------------------------------------ familles rivales
const RIVALS := {
	"doyle":    {"nom": "Gang Doyle",       "boss": "Seamus Doyle",           "origine": "irlandais", "col": Color(0.3, 0.62, 0.35), "men": 10, "aggr": 0.5},
	"lombardi": {"nom": "Famille Lombardi", "boss": "Don Salvatore Lombardi", "origine": "siciliens", "col": Color(0.75, 0.25, 0.2), "men": 14, "aggr": 0.4},
	"novak":    {"nom": "Les Novak",        "boss": "Stan « le Boucher » Novak", "origine": "polonais", "col": Color(0.35, 0.45, 0.8), "men": 8, "aggr": 0.6},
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
	"thompson":     {"branche": "muscle",   "nom": "Mitraillettes Thompson", "max": 1, "req": "tireur",   "info": "Tes hommes sont armés de Tommy guns : +30 % de force."},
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
	"bar":      {"nom": "Fusil-mitrailleur BAR",   "slot": "arme", "prix": 260.0, "combat": 9, "info": "Matériel de l'armée, tombé d'un camion."},
	"cuir":     {"nom": "Veste de cuir épais",     "slot": "protection", "prix": 20.0,  "protection": 0.2,  "info": "Mieux que rien."},
	"gilet":    {"nom": "Gilet pare-balles",       "slot": "protection", "prix": 90.0,  "protection": 0.45, "info": "Plaques de coton et de soie tressée."},
	"acier":    {"nom": "Plastron d'acier",        "slot": "protection", "prix": 200.0, "protection": 0.65, "info": "Lourd, mais il arrête presque tout."},
}
const BOSS_BASE_COMBAT := 8
