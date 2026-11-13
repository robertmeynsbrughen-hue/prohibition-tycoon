extends RefCounted
## Données de la couche stratégie : quartiers de Chicago, familles rivales,
## hommes de main, arbre de compétences du boss et gains d'expérience.

# ------------------------------------------------------------------ quartiers (carte 800 x 510, le nord en haut, le lac à droite)
const DISTRICTS := {
	# chicago
	"humboldt": {"rect": [0, 0, 192, 121], "nom": "Humboldt Park",     "richesse": 1, "police": 1, "owner": "neutre"},
	"north_side": {"rect": [202, 0, 192, 121], "nom": "North Side",        "richesse": 2, "police": 2, "owner": "doyle"},
	"lincoln": {"rect": [404, 0, 192, 121], "nom": "Lincoln Park",      "richesse": 2, "police": 2, "owner": "doyle"},
	"gold_coast": {"rect": [606, 0, 192, 121], "nom": "Gold Coast",        "richesse": 3, "police": 3, "owner": "neutre"},
	"west_side": {"rect": [0, 131, 192, 121], "nom": "Near West Side",    "richesse": 1, "police": 1, "owner": "lombardi"},
	"little_italy": {"rect": [202, 131, 192, 121], "nom": "Little Italy",      "richesse": 2, "police": 2, "owner": "lombardi"},
	"maxwell": {"rect": [404, 131, 192, 121], "nom": "Maxwell Street",    "richesse": 2, "police": 2, "owner": "joueur"},
	"loop": {"rect": [606, 131, 192, 121], "nom": "Le Loop",           "richesse": 3, "police": 3, "owner": "neutre"},
	"back_yards": {"rect": [0, 262, 192, 121], "nom": "Back of the Yards", "richesse": 1, "police": 1, "owner": "novak"},
	"pilsen": {"rect": [202, 262, 192, 121], "nom": "Pilsen",            "richesse": 1, "police": 1, "owner": "neutre"},
	"bridgeport": {"rect": [404, 262, 192, 121], "nom": "Bridgeport",        "richesse": 2, "police": 2, "owner": "novak"},
	"south_side": {"rect": [606, 262, 192, 121], "nom": "South Side",        "richesse": 2, "police": 2, "owner": "neutre"},
	"cicero": {"rect": [0, 393, 192, 121], "nom": "Cicero", "richesse": 2, "police": 1, "owner": "rizzo"},
	"berwyn": {"rect": [202, 393, 192, 121], "nom": "Berwyn", "richesse": 1, "police": 1, "owner": "rizzo"},
	"englewood": {"rect": [404, 393, 192, 121], "nom": "Englewood", "richesse": 1, "police": 1, "owner": "neutre"},
	"chinatown": {"rect": [606, 393, 192, 121], "nom": "Chinatown", "richesse": 2, "police": 1, "owner": "tong"},
	# detroit
	"hamtramck": {"nom": "Hamtramck",       "ville": "detroit", "rect": [0, 0, 192, 145], "richesse": 1, "police": 1, "owner": "neutre"},
	"paradise_valley": {"nom": "Paradise Valley", "ville": "detroit", "rect": [202, 0, 192, 145], "richesse": 2, "police": 1, "owner": "neutre"},
	"grosse_pointe": {"nom": "Grosse Pointe",   "ville": "detroit", "rect": [404, 0, 192, 145], "richesse": 3, "police": 3, "owner": "neutre"},
	"highland_park": {"nom": "Highland Park", "ville": "detroit", "rect": [606, 0, 192, 145], "richesse": 2, "police": 2, "owner": "neutre"},
	"corktown": {"nom": "Corktown",        "ville": "detroit", "rect": [0, 155, 192, 145], "richesse": 1, "police": 1, "owner": "neutre"},
	"downtown_det": {"nom": "Downtown",        "ville": "detroit", "rect": [202, 155, 192, 145], "richesse": 3, "police": 3, "owner": "neutre"},
	"greektown": {"nom": "Greektown",       "ville": "detroit", "rect": [404, 155, 192, 145], "richesse": 2, "police": 2, "owner": "purple"},
	"dearborn": {"nom": "Dearborn", "ville": "detroit", "rect": [606, 155, 192, 145], "richesse": 2, "police": 2, "owner": "dearborn_boys"},
	"delray": {"nom": "Delray",          "ville": "detroit", "rect": [0, 310, 192, 145], "richesse": 1, "police": 1, "owner": "lacasse", "bonus": "whisky"},
	"rivertown": {"nom": "Rivertown (quais)", "ville": "detroit", "rect": [202, 310, 192, 145], "richesse": 2, "police": 2, "owner": "purple", "bonus": "whisky"},
	"black_bottom": {"nom": "Black Bottom",    "ville": "detroit", "rect": [404, 310, 192, 145], "richesse": 1, "police": 1, "owner": "lacasse", "bonus": "whisky"},
	"ecorse": {"nom": "Ecorse (rivière)", "ville": "detroit", "rect": [606, 310, 192, 145], "richesse": 1, "police": 1, "owner": "ecorse_gang", "bonus": "whisky"},
	# newyork
	"harlem": {"nom": "Harlem",          "ville": "newyork", "rect": [0, 0, 192, 145], "richesse": 2, "police": 1, "owner": "neutre"},
	"upper_east": {"nom": "Upper East Side", "ville": "newyork", "rect": [202, 0, 192, 145], "richesse": 3, "police": 3, "owner": "neutre"},
	"hells_kitchen": {"nom": "Hell's Kitchen",  "ville": "newyork", "rect": [404, 0, 192, 145], "richesse": 1, "police": 2, "owner": "orourke"},
	"bronx": {"nom": "Le Bronx", "ville": "newyork", "rect": [606, 0, 192, 145], "richesse": 1, "police": 1, "owner": "bronx_gang"},
	"chelsea": {"nom": "Chelsea (docks)", "ville": "newyork", "rect": [0, 155, 192, 145], "richesse": 2, "police": 2, "owner": "orourke", "bonus": "rhum"},
	"broadway": {"nom": "Broadway",        "ville": "newyork", "rect": [202, 155, 192, 145], "richesse": 3, "police": 3, "owner": "neutre"},
	"bowery": {"nom": "Bowery",          "ville": "newyork", "rect": [404, 155, 192, 145], "richesse": 1, "police": 1, "owner": "neutre"},
	"lower_east": {"nom": "Lower East Side", "ville": "newyork", "rect": [606, 155, 192, 145], "richesse": 1, "police": 2, "owner": "feldman"},
	"little_italy_ny": {"nom": "Little Italy (NY)", "ville": "newyork", "rect": [0, 310, 192, 145], "richesse": 2, "police": 2, "owner": "marchetti"},
	"wall_street": {"nom": "Wall Street",     "ville": "newyork", "rect": [202, 310, 192, 145], "richesse": 3, "police": 3, "owner": "neutre", "bonus": "blanchiment"},
	"brooklyn_docks": {"nom": "Docks de Brooklyn", "ville": "newyork", "rect": [404, 310, 192, 145], "richesse": 2, "police": 1, "owner": "marchetti", "bonus": "rhum"},
	"coney_island": {"nom": "Coney Island", "ville": "newyork", "rect": [606, 310, 192, 145], "richesse": 2, "police": 1, "owner": "feldman"},
	# kansas
	"west_bottoms": {"nom": "West Bottoms (abattoirs)", "ville": "kansas", "rect": [0, 0, 192, 145], "richesse": 1, "police": 1, "owner": "neutre", "bonus": "whisky"},
	"quality_hill": {"nom": "Quality Hill", "ville": "kansas", "rect": [202, 0, 192, 145], "richesse": 2, "police": 2, "owner": "neutre"},
	"columbus_park": {"nom": "Columbus Park (North End)", "ville": "kansas", "rect": [404, 0, 192, 145], "richesse": 2, "police": 1, "owner": "dilorenzo"},
	"river_market": {"nom": "River Market (quais)", "ville": "kansas", "rect": [606, 0, 192, 145], "richesse": 2, "police": 1, "owner": "dilorenzo", "bonus": "whisky"},
	"crossroads": {"nom": "Crossroads", "ville": "kansas", "rect": [0, 155, 192, 145], "richesse": 2, "police": 1, "owner": "neutre"},
	"union_station": {"nom": "Union Station (gare)", "ville": "kansas", "rect": [202, 155, 192, 145], "richesse": 2, "police": 2, "owner": "neutre", "bonus": "whisky"},
	"eighteenth_vine": {"nom": "18th & Vine (jazz)", "ville": "kansas", "rect": [404, 155, 192, 145], "richesse": 2, "police": 1, "owner": "gang_12e"},
	"troost": {"nom": "Troost Avenue", "ville": "kansas", "rect": [606, 155, 192, 145], "richesse": 1, "police": 1, "owner": "gang_12e"},
	"westport": {"nom": "Westport", "ville": "kansas", "rect": [0, 310, 192, 145], "richesse": 2, "police": 2, "owner": "neutre"},
	"midtown_kc": {"nom": "Midtown", "ville": "kansas", "rect": [202, 310, 192, 145], "richesse": 2, "police": 2, "owner": "dilorenzo"},
	"country_club": {"nom": "Country Club Plaza", "ville": "kansas", "rect": [404, 310, 192, 145], "richesse": 3, "police": 3, "owner": "neutre"},
	"brookside": {"nom": "Brookside", "ville": "kansas", "rect": [606, 310, 192, 145], "richesse": 3, "police": 3, "owner": "neutre"},
	# nola
	"lakeview": {"nom": "Lakeview", "ville": "nola", "rect": [0, 0, 192, 145], "richesse": 2, "police": 2, "owner": "neutre"},
	"metairie": {"nom": "Metairie (tripots)", "ville": "nola", "rect": [202, 0, 192, 145], "richesse": 2, "police": 1, "owner": "neutre", "bonus": "blanchiment"},
	"garden_district": {"nom": "Garden District", "ville": "nola", "rect": [404, 0, 192, 145], "richesse": 3, "police": 3, "owner": "neutre"},
	"irish_channel": {"nom": "Irish Channel", "ville": "nola", "rect": [606, 0, 192, 145], "richesse": 1, "police": 1, "owner": "neutre"},
	"treme": {"nom": "Tremé", "ville": "nola", "rect": [0, 155, 192, 145], "richesse": 1, "police": 1, "owner": "neutre"},
	"storyville": {"nom": "Storyville", "ville": "nola", "rect": [202, 155, 192, 145], "richesse": 2, "police": 1, "owner": "benedetto"},
	"french_quarter": {"nom": "French Quarter", "ville": "nola", "rect": [404, 155, 192, 145], "richesse": 2, "police": 1, "owner": "benedetto"},
	"marigny": {"nom": "Faubourg Marigny", "ville": "nola", "rect": [606, 155, 192, 145], "richesse": 2, "police": 1, "owner": "neutre"},
	"algiers": {"nom": "Algiers (rive ouest)", "ville": "nola", "rect": [0, 310, 192, 145], "richesse": 1, "police": 1, "owner": "thibodeaux", "bonus": "rhum"},
	"cbd_nola": {"nom": "Canal Street", "ville": "nola", "rect": [202, 310, 192, 145], "richesse": 3, "police": 3, "owner": "neutre", "bonus": "blanchiment"},
	"port_nola": {"nom": "Port de La Nouvelle-Orléans", "ville": "nola", "rect": [404, 310, 192, 145], "richesse": 2, "police": 2, "owner": "benedetto", "bonus": "rhum"},
	"bywater": {"nom": "Bywater", "ville": "nola", "rect": [606, 310, 192, 145], "richesse": 1, "police": 1, "owner": "thibodeaux"},
	# vegas
	"north_lv": {"nom": "North Las Vegas", "ville": "vegas", "rect": [0, 0, 192, 145], "richesse": 1, "police": 1, "owner": "neutre"},
	"westside_lv": {"nom": "Westside", "ville": "vegas", "rect": [202, 0, 192, 145], "richesse": 1, "police": 1, "owner": "neutre"},
	"fremont": {"nom": "Fremont Street", "ville": "vegas", "rect": [404, 0, 192, 145], "richesse": 2, "police": 1, "owner": "neutre"},
	"glitter_gulch": {"nom": "Glitter Gulch", "ville": "vegas", "rect": [606, 0, 192, 145], "richesse": 2, "police": 1, "owner": "castellano", "bonus": "blanchiment"},
	"desert_inn": {"nom": "Desert Inn Road", "ville": "vegas", "rect": [0, 155, 192, 145], "richesse": 2, "police": 1, "owner": "neutre"},
	"strip_north": {"nom": "Le Strip (nord)", "ville": "vegas", "rect": [202, 155, 192, 145], "richesse": 3, "police": 1, "owner": "castellano", "bonus": "blanchiment"},
	"paradise_lv": {"nom": "Paradise", "ville": "vegas", "rect": [404, 155, 192, 145], "richesse": 2, "police": 1, "owner": "castellano"},
	"boulder_hwy": {"nom": "Boulder Highway", "ville": "vegas", "rect": [606, 155, 192, 145], "richesse": 1, "police": 1, "owner": "calhoun"},
	"mccarran": {"nom": "McCarran (aérodrome)", "ville": "vegas", "rect": [0, 310, 192, 145], "richesse": 2, "police": 2, "owner": "neutre"},
	"strip_south": {"nom": "Le Strip (sud)", "ville": "vegas", "rect": [202, 310, 192, 145], "richesse": 3, "police": 1, "owner": "neutre", "bonus": "blanchiment"},
	"henderson": {"nom": "Henderson", "ville": "vegas", "rect": [404, 310, 192, 145], "richesse": 1, "police": 1, "owner": "calhoun"},
	"lake_mead": {"nom": "Lake Mead", "ville": "vegas", "rect": [606, 310, 192, 145], "richesse": 1, "police": 1, "owner": "neutre"},
	# havane
	"playa": {"nom": "Playa", "ville": "havane", "rect": [0, 0, 192, 145], "richesse": 2, "police": 1, "owner": "neutre"},
	"miramar": {"nom": "Miramar", "ville": "havane", "rect": [202, 0, 192, 145], "richesse": 3, "police": 1, "owner": "alvarado", "bonus": "blanchiment"},
	"vedado": {"nom": "Vedado", "ville": "havane", "rect": [404, 0, 192, 145], "richesse": 3, "police": 1, "owner": "neutre"},
	"malecon": {"nom": "Le Malecón", "ville": "havane", "rect": [606, 0, 192, 145], "richesse": 2, "police": 1, "owner": "alvarado", "bonus": "rhum"},
	"siboney": {"nom": "Siboney", "ville": "havane", "rect": [0, 155, 192, 145], "richesse": 3, "police": 2, "owner": "neutre"},
	"marianao": {"nom": "Marianao (cabarets)", "ville": "havane", "rect": [202, 155, 192, 145], "richesse": 3, "police": 1, "owner": "alvarado", "bonus": "blanchiment"},
	"centro_habana": {"nom": "Centro Habana", "ville": "havane", "rect": [404, 155, 192, 145], "richesse": 1, "police": 1, "owner": "neutre"},
	"habana_vieja": {"nom": "La Vieille Havane", "ville": "havane", "rect": [606, 155, 192, 145], "richesse": 2, "police": 1, "owner": "neutre"},
	"cerro": {"nom": "El Cerro", "ville": "havane", "rect": [0, 310, 192, 145], "richesse": 1, "police": 1, "owner": "rojas"},
	"casablanca_cu": {"nom": "Casablanca", "ville": "havane", "rect": [202, 310, 192, 145], "richesse": 1, "police": 1, "owner": "neutre"},
	"regla": {"nom": "Regla", "ville": "havane", "rect": [404, 310, 192, 145], "richesse": 1, "police": 1, "owner": "rojas", "bonus": "rhum"},
	"port_habana": {"nom": "Port de La Havane", "ville": "havane", "rect": [606, 310, 192, 145], "richesse": 2, "police": 1, "owner": "alvarado", "bonus": "rhum"},
}

# ------------------------------------------------------------------ la collection du Parrain (achetée sur son compte personnel)
# prestige : score du Parrain ; effets : preuves (−x % de preuves fédérales), acquit (+x au procès), rep (réputation, une fois),
# loyaute (+x / jour pour tous les hommes), heat_decay (la pression retombe plus vite), opinion (diplomatie)
const COLLECTION := {
	"rolls":      {"cat": "voiture", "nom": "Rolls-Royce Phantom II", "prix": 3000.0, "prestige": 15, "rep": 0.03, "effet": "réputation +3 %", "une": "une Rolls-Royce", "info": "Carrosserie anglaise faite à la main, chauffeur en livrée compris."},
	"hispano":    {"nom": "Hispano-Suiza J12", "cat": "voiture", "prix": 6000.0, "prestige": 25, "rep": 0.05, "effet": "réputation +5 %", "une": "une Hispano-Suiza", "info": "Douze cylindres, une cigogne en argent sur le bouchon de radiateur : la voiture des rois."},
	"bugatti":    {"nom": "Bugatti Type 57 Atlantic", "cat": "voiture", "prix": 12000.0, "prestige": 45, "rep": 0.08, "annee": [1936, 6, 1], "effet": "réputation +8 %", "une": "une Bugatti", "info": "Une carrosserie rivetée en forme de goutte d'eau. Il n'en existe que quatre au monde."},
	"delahaye":   {"nom": "Delahaye 135 M (1937)", "cat": "voiture", "prix": 7000.0, "prestige": 28, "rep": 0.05, "annee": [1936, 10, 1], "effet": "réputation +5 %", "une": "une Delahaye", "info": "Carrosserie française, victoire au rallye de Monte-Carlo : la voiture des aristocrates."},
	"talbot":     {"nom": "Talbot-Lago T150-C « Goutte d'eau » (1938)", "cat": "voiture", "prix": 10000.0, "prestige": 38, "rep": 0.07, "annee": [1937, 10, 1], "effet": "réputation +7 %", "une": "une Talbot-Lago", "info": "Une carrosserie de Figoni et Falaschi, comme une goutte d'eau chromée."},
	"continental41": {"nom": "Lincoln Continental (1941)", "cat": "voiture", "prix": 7000.0, "prestige": 27, "rep": 0.05, "annee": [1940, 10, 1], "effet": "réputation +5 %", "une": "une Lincoln Continental", "info": "Le coupé d'Edsel Ford : capot interminable, roue de secours sur la malle. Frank Lloyd Wright la trouvait « la plus belle voiture du monde »."},
	"towncountry46": {"nom": "Chrysler Town & Country « Woodie » (1946)", "cat": "voiture", "prix": 6500.0, "prestige": 24, "rep": 0.05, "annee": [1946, 1, 1], "effet": "réputation +5 %", "une": "une Town & Country", "info": "Des flancs en frêne verni et en acajou : la voiture de la paix retrouvée, celle des stars de Hollywood à Palm Springs."},
	"tucker48":   {"nom": "Tucker 48 « Torpedo » (1948)", "cat": "voiture", "prix": 15000.0, "prestige": 42, "rep": 0.08, "annee": [1948, 6, 1], "effet": "réputation +8 %", "une": "une Tucker", "info": "Cinquante et un exemplaires avant la faillite de l'usine de Chicago. Moteur à l'arrière, et un troisième phare qui tourne avec le volant."},
	"jaguar":     {"nom": "Jaguar XK120 (1949)", "cat": "voiture", "prix": 6000.0, "prestige": 25, "rep": 0.05, "annee": [1948, 11, 1], "effet": "réputation +5 %", "une": "une Jaguar", "info": "La voiture de série la plus rapide du monde : 200 km/h, et Clark Gable en a une."},
	"silverwraith": {"nom": "Rolls-Royce Silver Wraith (1946)", "cat": "voiture", "prix": 0.0, "europe": true, "prestige": 40, "rep": 0.07, "annee": [1946, 4, 1], "effet": "réputation +7 %", "une": "une Rolls-Royce Silver Wraith", "info": "La voiture du Parrain avec chauffeur : une limousine noire carrossée sur mesure chez Hooper, vitre de séparation, Spirit of Ecstasy. Commandée en Suisse, livrée après la fabrication."},
	"aston2l":    {"nom": "Aston Martin 2-Litre Sports (1948)", "nom_1950": "Aston Martin DB1 (1948)", "cat": "voiture", "prix": 0.0, "europe": true, "prestige": 24, "rep": 0.05, "annee": [1948, 9, 1], "effet": "réputation +5 %", "une": "une Aston Martin", "info": "Un cabriolet britannique de David Brown. À partir de 1950, on l'appelle la DB1."},
	"porsche356": {"nom": "Porsche 356/2 Gmünd coupé (1949)", "cat": "voiture", "prix": 0.0, "europe": true, "prestige": 22, "rep": 0.05, "annee": [1949, 3, 1], "effet": "réputation +5 %", "une": "une Porsche", "info": "Un petit coupé en aluminium martelé à la main dans une scierie de Carinthie, pare-brise en deux parties."},
	"porsche356c": {"nom": "Porsche 356/2 cabriolet Beutler (1949)", "cat": "voiture", "prix": 0.0, "europe": true, "prestige": 24, "rep": 0.05, "annee": [1949, 6, 1], "effet": "réputation +5 %", "une": "une Porsche cabriolet", "info": "La 356 décapotable carrossée par les frères Beutler, à Thoune : une poignée d'exemplaires."},
	"aureliab20": {"nom": "Lancia Aurelia B20 GT (1951)", "cat": "voiture", "prix": 0.0, "europe": true, "prestige": 28, "rep": 0.06, "annee": [1951, 4, 1], "effet": "réputation +6 %", "une": "une Lancia Aurelia", "info": "Le coupé 2+2 à moteur V6 présenté au Salon de Turin : la première vraie « Gran Turismo »."},
	"ferrari166": {"nom": "Ferrari 166 MM Barchetta (1949)", "cat": "voiture", "prix": 0.0, "europe": true, "prestige": 34, "rep": 0.06, "annee": [1949, 6, 1], "effet": "réputation +6 %", "une": "une Ferrari", "info": "La barquette rouge qui a gagné les 24 Heures du Mans en 1949. Ne s'achète qu'en Europe (onglet Suisse, garage de la villa)."},
	"astondb2":   {"nom": "Aston Martin DB2 (1950)", "cat": "voiture", "prix": 0.0, "europe": true, "prestige": 26, "rep": 0.05, "annee": [1950, 5, 1], "effet": "réputation +5 %", "une": "une Aston Martin", "info": "Le coupé fastback de David Brown, élégant et discret. Ne s'achète qu'en Europe (onglet Suisse, garage de la villa)."},
	"bentleyrc":  {"nom": "Bentley R-Type Continental (1952)", "cat": "voiture", "prix": 0.0, "europe": true, "prestige": 36, "rep": 0.07, "annee": [1952, 6, 1], "effet": "réputation +7 %", "une": "une Bentley Continental", "info": "La quatre places la plus rapide du monde, carrossée par Mulliner. Ne s'achète qu'en Europe (onglet Suisse, garage de la villa)."},
	"cunninghamc3": {"nom": "Cunningham C-3 (1952)", "cat": "voiture", "prix": 9000.0, "prestige": 30, "rep": 0.06, "annee": [1952, 3, 1], "effet": "réputation +6 %", "une": "une Cunningham", "info": "La sportive américaine de Briggs Cunningham, construite pour battre les Européens au Mans, carrosserie dessinée en Italie. Une centaine d'exemplaires."},
	"buickskylark": {"nom": "Buick Skylark (1953)", "cat": "voiture", "prix": 7000.0, "prestige": 24, "rep": 0.05, "annee": [1953, 1, 1], "effet": "réputation +5 %", "une": "une Buick Skylark", "info": "La décapotable du cinquantenaire de Buick : chromes, hublots sur les ailes, 1 690 exemplaires seulement."},
	"cadillac_ldo": {"nom": "Cadillac Eldorado décapotable (1953)", "cat": "voiture", "prix": 8000.0, "prestige": 30, "rep": 0.06, "annee": [1953, 1, 1], "effet": "réputation +6 %", "une": "une Eldorado", "info": "Celle du défilé présidentiel d'Eisenhower : 532 exemplaires seulement."},
	"gullwing":   {"nom": "Mercedes-Benz 300 SL « Papillon » (1954)", "cat": "voiture", "prix": 14000.0, "prestige": 50, "rep": 0.08, "annee": [1954, 3, 1], "effet": "réputation +8 %", "une": "une 300 SL", "info": "Portes papillon, injection directe : la voiture de rêve des années 50."},
	"silvercloud": {"nom": "Rolls-Royce Silver Cloud (1955)", "cat": "voiture", "prix": 12000.0, "prestige": 45, "rep": 0.07, "annee": [1955, 4, 1], "effet": "réputation +7 %", "une": "une Silver Cloud", "info": "Le silence absolu : on n'entend que l'horloge du tableau de bord."},
	"ferrari":    {"nom": "Ferrari 250 GT (1958)", "cat": "voiture", "prix": 18000.0, "prestige": 60, "rep": 0.09, "annee": [1957, 10, 1], "effet": "réputation +9 %", "une": "une Ferrari", "info": "Un V12 de Maranello : il n'y en a qu'une poignée en Amérique."},
	"cadillac59": {"nom": "Cadillac Eldorado Biarritz (1959)", "cat": "voiture", "prix": 11000.0, "prestige": 42, "rep": 0.07, "annee": [1958, 10, 1], "effet": "réputation +7 %", "une": "une Cadillac 1959", "info": "Les plus grands ailerons de l'histoire de l'automobile, et deux feux en forme de fusée."},
	"continental61": {"nom": "Lincoln Continental décapotable (1961)", "cat": "voiture", "prix": 13000.0, "prestige": 48, "rep": 0.08, "annee": [1960, 10, 1], "effet": "réputation +8 %", "une": "une Continental 1961", "info": "Portes « suicide » et lignes tendues : la voiture de la Maison-Blanche."},
	"impression": {"nom": "Paysage impressionniste (Giverny)", "cat": "art", "prix": 2500.0, "prestige": 12, "acquit": 0.03, "effet": "procès +3 %", "une": "une toile de maître", "info": "Des nymphéas sous la lumière du matin. Les juges et les sénateurs adorent dîner devant."},
	"renaissance": {"nom": "Portrait de la Renaissance italienne", "cat": "art", "prix": 7000.0, "prestige": 30, "acquit": 0.05, "effet": "procès +5 %", "une": "un tableau de la Renaissance", "info": "Acheté à un comte ruiné de Florence. « Un placement », dit le Parrain."},
	"stradivarius": {"nom": "Violon Stradivarius", "cat": "art", "prix": 9000.0, "prestige": 35, "opinion": 10.0, "effet": "diplomatie +10", "une": "un Stradivarius", "info": "Prêté pour un soir à l'orchestre symphonique : les autres parrains en parlent encore."},
	"ming":       {"nom": "Vase de la dynastie Ming", "cat": "art", "prix": 4000.0, "prestige": 18, "loyaute": 0.3, "effet": "loyauté +0,3 / jour", "une": "un vase Ming", "info": "Les hommes le regardent avec respect. Celui qui le casse finit dans le lac."},
	"cicero":     {"nom": "Appartement discret à Cicero", "cat": "planque", "prix": 1500.0, "prestige": 5, "preuves": 0.08, "effet": "preuves −8 %", "une": "une planque", "info": "Deux pièces au-dessus d'une blanchisserie. On y cache les livres de comptes."},
	"wisconsin":  {"nom": "Chalet au bord d'un lac du Wisconsin", "cat": "planque", "prix": 3500.0, "prestige": 10, "preuves": 0.1, "heat_decay": 0.15, "effet": "preuves −10 %, pression −15 % plus vite", "une": "un chalet", "info": "Une cabane de bois avec une tour de guet et une piste pour les hydravions."},
	"havane":     {"nom": "Villa à La Havane", "cat": "planque", "prix": 8000.0, "prestige": 25, "preuves": 0.12, "acquit": 0.05, "effet": "preuves −12 %, procès +5 %", "une": "une villa à Cuba", "info": "Rhum, casinos et pas d'extradition : la meilleure assurance contre l'agent Kane."},
	"oakpark":    {"nom": "Maison bourgeoise à Oak Park", "cat": "propriete", "prix": 4000.0, "prestige": 15, "rep": 0.04, "loyaute": 0.2, "effet": "réputation +4 %, loyauté +0,2 / jour", "une": "une maison à Oak Park", "info": "Une pelouse, une clôture blanche et des voisins qui ne posent pas de questions."},
	"lakeforest": {"nom": "Manoir de Lake Forest", "cat": "propriete", "prix": 15000.0, "prestige": 50, "rep": 0.08, "opinion": 15.0, "loyaute": 0.4, "effet": "réputation +8 %, diplomatie +15, loyauté +0,4 / jour", "une": "un manoir à Lake Forest", "info": "Vingt-deux pièces, une piscine, un court de tennis et des réceptions où se pressent le maire et les juges."},
	"premiere_bouteille": {"nom": "La première bouteille de Joe's", "cat": "souvenir", "prix": 0.0, "prestige": 10, "effet": "souvenir de famille", "une": "la première bouteille de Joe's", "info": "Mise de côté sur la toute première fournée de la distillerie clandestine, cachetée à la cire."},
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
	"kansas": {"nom": "Kansas City", "home": "crossroads", "prix": 6000.0, "acte": 3, "eau": "MISSOURI · les gares de triage", "armes": "pas de loi locale stricte : la police appartient au patron politique de la ville.",
		"info": "Une ville « ouverte » : jazz toute la nuit, police achetée par la machine politique, et le grand carrefour ferroviaire du whisky. Les quais et la gare apportent 10 bouteilles par jour et par quartier."},
	"newyork": {"nom": "New York", "home": "bowery", "prix": 9000.0, "acte": 4, "eau": "EAST RIVER · le port de New York", "armes": "loi Sullivan (1911) : porter une arme de poing sans permis est un crime. Chaque homme armé risque l'arrestation (12 %, 25 % avec une arme automatique) après chaque opération.",
		"info": "La plus grande ville du pays. Les docks font entrer le rhum des Caraïbes (Rum Row), Wall Street blanchit 400 $ par jour. Les Marchetti et la bande d'O'Rourke ne te laisseront pas faire."},
	"nola": {"nom": "La Nouvelle-Orléans", "home": "marigny", "prix": 8000.0, "acte": 4, "eau": "MISSISSIPPI · le port et les bayous", "armes": "pas de loi locale stricte : tout le monde a un fusil dans les bayous.",
		"info": "La ville qui n'a jamais vraiment appliqué la Prohibition : le port fait entrer le rhum des Caraïbes, les tripots de Metairie et Canal Street blanchissent l'argent. Les Benedetto règnent depuis cinquante ans."},
	"vegas": {"nom": "Las Vegas", "home": "fremont", "prix": 15000.0, "acte": 5, "annee": [1946, 1, 1], "eau": "DÉSERT DU NEVADA · le barrage Hoover", "bande": Color(0.62, 0.5, 0.34), "armes": "pas de loi locale stricte : on est au Far West.",
		"info": "Une ville de cow-boys dans le désert, où le jeu est légal : chaque quartier de casinos blanchit 400 $ par jour. Le syndicat de Los Angeles des Castellano est déjà sur le Strip."},
	"havane": {"nom": "La Havane", "home": "vedado", "prix": 20000.0, "acte": 6, "annee": [1953, 1, 1], "fin": [1959, 1, 1], "eau": "DÉTROIT DE FLORIDE · la mer des Caraïbes", "armes": "pas de loi : le régime ferme les yeux contre une enveloppe.",
		"info": "Casinos, cabarets et rhum : la capitale du jeu des Caraïbes, sous la protection d'un dictateur. Tout sera perdu à la révolution de janvier 1959."},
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
	# clans mineurs (1 ou 2 quartiers, peu d'hommes) : ils ne comptent pas dans les objectifs « faire tomber les familles »
	"rizzo":        {"nom": "Famille Rizzo", "boss": "Nunzio Rizzo", "origine": "siciliens de Cicero", "col": Color(0.85, 0.55, 0.55), "men": 6, "aggr": 0.35, "mineur": true},
	"tong":         {"nom": "Tong du Dragon d'Or", "boss": "Lee « Main de Jade » Fong", "origine": "Chinatown", "col": Color(0.9, 0.75, 0.2), "men": 5, "aggr": 0.25, "mineur": true},
	"dearborn_boys": {"nom": "Les Dearborn Boys", "boss": "Harry « la Clé à molette » Bennett", "origine": "gros bras des usines", "col": Color(0.45, 0.55, 0.6), "men": 6, "aggr": 0.4, "ville": "detroit", "mineur": true},
	"ecorse_gang":  {"nom": "Contrebandiers d'Ecorse", "boss": "Ray « le Batelier » Dufresne", "origine": "passeurs de la rivière", "col": Color(0.3, 0.5, 0.75), "men": 5, "aggr": 0.3, "ville": "detroit", "mineur": true},
	"bronx_gang":   {"nom": "Bande du Bronx", "boss": "Tommy « Deux-Pistolets » Kaplan", "origine": "Bronx", "col": Color(0.65, 0.4, 0.3), "men": 6, "aggr": 0.45, "ville": "newyork", "mineur": true},
	"feldman":      {"nom": "Les frères Feldman", "boss": "Abe et Moe Feldman", "origine": "Lower East Side", "col": Color(0.55, 0.6, 0.85), "men": 7, "aggr": 0.35, "ville": "newyork", "mineur": true},
	# Kansas City
	"dilorenzo":    {"nom": "Famille Di Lorenzo", "boss": "Don Gaspare Di Lorenzo", "origine": "siciliens du North End", "col": Color(0.7, 0.3, 0.45), "men": 14, "aggr": 0.45, "ville": "kansas"},
	"gang_12e":     {"nom": "Gang de la 12e Rue", "boss": "Johnny « Fats » Malone", "origine": "Kansas City", "col": Color(0.4, 0.7, 0.55), "men": 6, "aggr": 0.4, "ville": "kansas", "mineur": true},
	# La Nouvelle-Orléans
	"benedetto":    {"nom": "Famille Benedetto", "boss": "Don Carlo Benedetto", "origine": "siciliens du port", "col": Color(0.8, 0.35, 0.6), "men": 16, "aggr": 0.45, "ville": "nola"},
	"thibodeaux":   {"nom": "Clan Thibodeaux", "boss": "Lucien « l'Alligator » Thibodeaux", "origine": "contrebandiers cajuns des bayous", "col": Color(0.45, 0.6, 0.3), "men": 7, "aggr": 0.4, "ville": "nola", "mineur": true},
	# Las Vegas
	"castellano":   {"nom": "Famille Castellano", "boss": "Frank « l'Élégant » Castellano", "origine": "le syndicat de Los Angeles", "col": Color(0.95, 0.5, 0.75), "men": 18, "aggr": 0.5, "ville": "vegas"},
	"calhoun":      {"nom": "Les cow-boys Calhoun", "boss": "Wade Calhoun", "origine": "Nevada", "col": Color(0.75, 0.6, 0.4), "men": 6, "aggr": 0.45, "ville": "vegas", "mineur": true},
	# La Havane
	"alvarado":     {"nom": "Famille Alvarado", "boss": "Don Ernesto Alvarado", "origine": "La Havane", "col": Color(0.95, 0.65, 0.3), "men": 18, "aggr": 0.45, "ville": "havane"},
	"rojas":        {"nom": "Les hommes du capitaine Rojas", "boss": "Capitaine Rafael Rojas", "origine": "police corrompue", "col": Color(0.5, 0.65, 0.8), "men": 7, "aggr": 0.35, "ville": "havane", "mineur": true},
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
	"coiffeur":      {"nom": "Salon de coiffure Marchetti", "prix": 900.0, "par_jour": 170.0, "info": "Rasage, coupe et cinquante clients par jour… sur le papier."},
	"boulangerie":   {"nom": "Boulangerie Bauer",       "prix": 1200.0, "par_jour": 230.0, "info": "Le pain se vend comptant : personne ne compte les miches."},
	"restaurant":    {"nom": "Restaurant Da Mario",     "prix": 2200.0, "par_jour": 460.0, "info": "Des banquets de mariage tous les soirs, même quand la salle est vide."},
	"pompes":        {"nom": "Pompes funèbres Delaney", "prix": 2800.0, "par_jour": 580.0, "info": "Cercueils en chêne massif, factures en or massif. Et personne ne vient vérifier."},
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
	# années 60
	"python":     {"nom": "Colt Python .357", "slot": "arme", "prix": 110.0, "combat": 4, "annee": [1958, 1, 1], "info": "Le « Rolls-Royce des revolvers » : canon ventilé, précision d'horloger."},
	"model29":    {"nom": "Smith & Wesson Model 29 (.44 Magnum)", "slot": "arme", "prix": 140.0, "combat": 5, "annee": [1960, 1, 1], "info": "Le revolver le plus puissant du monde, dit-on. Il fait taire tout le monde."},
	"hs22":       {"nom": "High Standard .22 à silencieux intégré", "slot": "arme", "prix": 260.0, "combat": 5, "annee": [1962, 1, 1], "info": "L'arme des agents de la CIA… qui en ont égaré quelques-unes."},
	"ithaca":     {"nom": "Fusil à pompe Ithaca 37", "slot": "arme", "prix": 130.0, "combat": 6, "annee": [1960, 6, 1], "info": "Celui des polices et des gardes de banque : éjection par le dessous, fiable par tous les temps."},
	"m14":        {"nom": "Fusil M14", "slot": "arme", "prix": 300.0, "combat": 9, "annee": [1961, 1, 1], "info": "Le nouveau fusil de l'armée : 20 coups de 7,62 mm. Quelques caisses ont disparu d'un dépôt de la Garde nationale."},
	"m16":        {"nom": "Fusil d'assaut AR-15 / M16", "slot": "arme", "prix": 520.0, "combat": 12, "auto": true, "annee": [1964, 6, 1], "info": "Noir, léger, en plastique et en aluminium : l'arme du Vietnam. Le FBI la traque comme une bombe."},
	"gilet60":    {"nom": "Gilet pare-balles de police (nylon balistique)", "slot": "protection", "prix": 320.0, "protection": 0.7, "annee": [1965, 1, 1], "info": "Des couches de nylon tissé : arrête une balle de revolver. Volé dans un commissariat."},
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
	"rizzo":        {"type": "Calculateur", "info": "Un petit clan qui préfère payer que se battre.", "rancune": 0.9, "cadeau": 1.3, "prix": 0.7},
	"tong":         {"type": "Calculateur", "info": "Discrets et patients : ils tiennent leurs paroles et leurs fumeries.", "rancune": 1.0, "cadeau": 1.2, "prix": 0.8},
	"dearborn_boys": {"type": "Brutal", "info": "Des briseurs de grève : ils ne respectent que les poings.", "rancune": 1.3, "cadeau": 0.8, "prix": 1.0},
	"ecorse_gang":  {"type": "Calculateur", "info": "Des passeurs qui vendent au plus offrant.", "rancune": 0.8, "cadeau": 1.4, "prix": 0.7},
	"bronx_gang":   {"type": "Sanguin", "info": "Jeunes et nerveux : la moindre insulte finit en fusillade.", "rancune": 1.8, "cadeau": 0.7, "prix": 1.0},
	"feldman":      {"type": "Calculateur", "info": "Deux frères comptables du crime : tout est négociable.", "rancune": 0.9, "cadeau": 1.3, "prix": 0.8},
	"dilorenzo":    {"type": "Calculateur", "info": "Il tient la ville avec le patron politique : patient, très bien protégé.", "rancune": 1.2, "cadeau": 1.1, "prix": 1.2},
	"gang_12e":     {"type": "Sanguin", "info": "Les rois des clubs de jazz : fiers et susceptibles.", "rancune": 1.5, "cadeau": 0.9, "prix": 0.9},
	"benedetto":    {"type": "Calculateur", "info": "La plus vieille famille d'Amérique : il a tout son temps.", "rancune": 1.3, "cadeau": 1.2, "prix": 1.3},
	"thibodeaux":   {"type": "Brutal", "info": "Les bayous sont à eux, et ils le font savoir au fusil de chasse.", "rancune": 1.4, "cadeau": 0.8, "prix": 1.0},
	"castellano":   {"type": "Calculateur", "info": "Un homme d'affaires de la côte ouest : il veut le désert entier.", "rancune": 1.1, "cadeau": 1.2, "prix": 1.3},
	"calhoun":      {"type": "Brutal", "info": "Des cow-boys qui règlent leurs comptes à l'ancienne.", "rancune": 1.4, "cadeau": 0.8, "prix": 1.0},
	"alvarado":     {"type": "Calculateur", "info": "Il a le dictateur dans sa poche et les casinos dans la main.", "rancune": 1.2, "cadeau": 1.2, "prix": 1.4},
	"rojas":        {"type": "Calculateur", "info": "Un policier qui vend sa protection au plus offrant.", "rancune": 1.0, "cadeau": 1.5, "prix": 0.9},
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
	"cadillac59v": {"nom": "Cadillac Series 62 (1959)", "prix": 3600.0, "attaque": 6, "protection": 7, "modele": "cadillac59", "annee": [1958, 10, 1], "col": Color(0.06, 0.06, 0.07), "col2": Color(0.92, 0.89, 0.8), "info": "Des ailerons de requin et une banquette pour six : le boss passe difficilement inaperçu."},
	"continental61v": {"nom": "Lincoln Continental (1961)", "prix": 5000.0, "attaque": 6, "protection": 9, "modele": "continental61", "annee": [1960, 10, 1], "col": Color(0.02, 0.02, 0.025), "info": "Longue, noire, sobre : la limousine des hommes de pouvoir des années 60."},
	"mustang64":  {"nom": "Ford Mustang (1964)", "prix": 2600.0, "attaque": 8, "protection": 3, "modele": "mustang64", "annee": [1964, 4, 17], "col": Color(0.55, 0.03, 0.03), "info": "La « pony car » : nerveuse, légère, parfaite pour semer une voiture de police."},
	"impala58":   {"nom": "Chevrolet Impala 1958", "prix": 2800.0, "attaque": 6, "protection": 4, "modele": "impala58", "annee": [1957, 10, 1], "col": Color(0.55, 0.12, 0.1), "col2": Color(0.92, 0.89, 0.8), "info": "Six feux arrière et un V8 de 348 pouces cubes."},
}
