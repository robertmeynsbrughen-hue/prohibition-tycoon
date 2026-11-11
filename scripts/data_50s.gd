extends RefCounted
## Préparation de la suite : « Prohibition Tycoon II » dans les années 50 (1950-1959).
## Données prêtes à brancher (voitures, armes, activités, villes, événements). Rien n'est encore utilisé par le jeu actuel.

# ------------------------------------------------------------------ voitures (modèles 3D dans props_50s.gd quand « modele » est renseigné)
const VEHICLES := {
	"mercury49":  {"nom": "Mercury Eight 1949 (« lead sled »)", "prix": 1800.0, "attaque": 4, "protection": 3, "annee": [1949, 1, 1], "info": "Abaissée et rallongée par un carrossier de Los Angeles : la voiture des voyous de la nouvelle génération."},
	"hudson51":   {"nom": "Hudson Hornet 1951", "prix": 2200.0, "attaque": 6, "protection": 4, "annee": [1951, 1, 1], "info": "Châssis surbaissé et gros six-cylindres : elle gagne toutes les courses de stock-car, et toutes les poursuites."},
	"eldorado53": {"nom": "Cadillac Eldorado 1953", "prix": 5500.0, "attaque": 5, "protection": 7, "modele": "eldorado53", "annee": [1953, 1, 1], "info": "Pare-brise panoramique, ailerons et obus de pare-chocs : la voiture du président Eisenhower… et des parrains."},
	"belair55":   {"nom": "Chevrolet Bel Air 1955", "prix": 2400.0, "attaque": 5, "protection": 4, "modele": "belair55", "annee": [1954, 10, 1], "info": "Deux tons, V8 « small block » : la voiture de toute l'Amérique, donc invisible."},
	"tbird56":    {"nom": "Ford Thunderbird 1956", "prix": 3000.0, "attaque": 7, "protection": 2, "modele": "tbird55", "annee": [1955, 10, 1], "info": "Deux places, hublot sur le toit rigide : rapide pour les rendez-vous, inutile pour transporter des hommes."},
	"continental56": {"nom": "Lincoln Continental Mark II 1956", "prix": 10000.0, "attaque": 5, "protection": 8, "annee": [1955, 10, 1], "info": "La voiture la plus chère d'Amérique, fabriquée presque à la main. Un symbole de réussite… très voyant."},
	"impala58":   {"nom": "Chevrolet Impala 1958", "prix": 2800.0, "attaque": 6, "protection": 4, "annee": [1957, 10, 1], "info": "Six feux arrière et un V8 de 348 pouces cubes."},
}

# ------------------------------------------------------------------ armes
const EQUIP := {
	"model10":    {"nom": "Smith & Wesson Model 10", "slot": "arme", "prix": 60.0, "combat": 3, "info": "Le revolver de toutes les polices d'Amérique : facile à trouver, difficile à tracer."},
	"detective":  {"nom": "Colt Detective Special", "slot": "arme", "prix": 70.0, "combat": 3, "discret": true, "info": "Canon court de 2 pouces : il disparaît dans une poche de veston."},
	"ppk":        {"nom": "Walther PPK", "slot": "arme", "prix": 90.0, "combat": 3, "discret": true, "info": "Petit pistolet allemand rapporté d'Europe par les GI."},
	"silencieux": {"nom": "Pistolet .22 à silencieux", "slot": "arme", "prix": 220.0, "combat": 4, "discret": true, "info": "L'arme des contrats « propres » : pas de bruit, pas de témoin."},
	"lupara":     {"nom": "Fusil à canon scié (« lupara »)", "slot": "arme", "prix": 50.0, "combat": 5, "info": "La signature sicilienne des règlements de comptes."},
	"auto5":      {"nom": "Browning Auto-5", "slot": "arme", "prix": 150.0, "combat": 6, "info": "Fusil de chasse semi-automatique : cinq coups de chevrotine."},
	"carbine_sp": {"nom": "Carabine M1 (surplus)", "slot": "arme", "prix": 110.0, "combat": 7, "info": "Des milliers sortent des stocks de l'armée à prix cassé."},
	"m3_sp":      {"nom": "Grease Gun M3 (surplus)", "slot": "arme", "prix": 260.0, "combat": 8, "auto": true, "info": "Arme automatique : rare, chère et très surveillée par le FBI."},
	"gilet_mil":  {"nom": "Gilet pare-éclats M1952 (surplus de Corée)", "slot": "protection", "prix": 180.0, "protection": 0.6, "annee": [1952, 1, 1], "info": "Plaques de nylon et de fibre de verre, conçues pour les Marines en Corée."},
}

# ------------------------------------------------------------------ activités de la décennie
# niveau : 1 = facile et peu payant … 3 = gros risque, gros gain ; heat = pression / jour ; fbi = preuves / jour
const ACTIVITIES := {
	"vegas_skim":   {"nom": "L'écrémage des casinos de Las Vegas", "niveau": 3, "jour": 900.0, "heat": 0.0, "fbi": 1.5, "info": "Une partie des recettes est prélevée en liquide dans la salle des comptes avant d'être déclarée. Le fisc et le FBI rôdent."},
	"havana":       {"nom": "Hôtels-casinos de La Havane", "niveau": 3, "jour": 1100.0, "heat": 0.0, "fbi": 0.5, "fin": [1959, 1, 1], "info": "Avec la bénédiction du régime, la pègre construit des palaces sur le Malecón. Tout s'arrête avec la révolution du 1er janvier 1959."},
	"juke_vending": {"nom": "Juke-box et distributeurs automatiques", "niveau": 1, "jour": 140.0, "heat": 0.3, "fbi": 0.2, "info": "Placer tes machines dans tous les bars et drugstores de la ville. Ceux qui refusent ont des vitrines fragiles."},
	"teamsters":    {"nom": "Le fonds de pension des camionneurs", "niveau": 3, "jour": 600.0, "heat": 0.5, "fbi": 1.2, "info": "Des prêts « à taux d'ami » pris dans la caisse de retraite du syndicat pour financer tes casinos."},
	"waterfront":   {"nom": "Le racket des quais (« Sur les quais »)", "niveau": 2, "jour": 350.0, "heat": 1.0, "fbi": 0.6, "info": "Tu choisis chaque matin qui travaille sur le port. Les dockers paient pour être choisis."},
	"drive_in":     {"nom": "Drive-in et salles de cinéma", "niveau": 1, "jour": 120.0, "heat": 0.0, "fbi": 0.0, "legal": true, "info": "Une façade parfaite pour blanchir : des milliers de billets payés en liquide."},
	"car_dealer":   {"nom": "Concession automobile", "niveau": 1, "jour": 180.0, "heat": 0.0, "fbi": 0.0, "legal": true, "info": "Les voitures « d'occasion » arrivent parfois sans papiers ; les comptes, eux, sont impeccables."},
	"rock_clubs":   {"nom": "Clubs de rock'n'roll et maisons de disques", "niveau": 2, "jour": 260.0, "heat": 0.6, "fbi": 0.2, "annee": [1955, 1, 1], "info": "Payer les disc-jockeys pour passer tes disques (la « payola ») et tenir les salles de concert."},
	"suburbs":      {"nom": "Lotissements de banlieue", "niveau": 2, "jour": 400.0, "heat": 0.0, "fbi": 0.3, "legal": true, "info": "Les GI rentrés veulent une maison : béton, permis de construire « facilités » et marchés publics."},
	"numbers50":    {"nom": "Loterie clandestine (« policy »)", "niveau": 1, "jour": 200.0, "heat": 0.5, "fbi": 0.2, "info": "Toujours là, toujours rentable, quartier par quartier."},
	"narcotics":    {"nom": "Stupéfiants (« French Connection »)", "niveau": 3, "jour": 1500.0, "heat": 3.0, "fbi": 3.0, "commission": "contre", "info": "Le plus rentable et le plus dangereux : la Commission est divisée, le Bureau des narcotiques ne lâche rien, et les autres familles peuvent te le faire payer. Un choix moral autant que stratégique."},
}

# ------------------------------------------------------------------ villes et lieux
const CITIES := {
	"newyork":  {"nom": "New York", "info": "Cinq familles, le port, Broadway et Wall Street : le centre du pouvoir."},
	"lasvegas": {"nom": "Las Vegas", "info": "Le Strip sort du désert : chaque casino a ses « investisseurs » discrets."},
	"havane":   {"nom": "La Havane", "info": "Palaces, casinos et cabarets sous les palmiers… jusqu'à la révolution de 1959."},
	"chicago":  {"nom": "Chicago (l'Outfit)", "info": "La vieille garde : syndicats, juke-box et le fonds de pension des camionneurs."},
}

# ------------------------------------------------------------------ événements historiques de la décennie
const EVENTS := [
	{"date": [1950, 5, 10], "titre": "La commission Kefauver ouvre ses audiences", "texte": "Un sénateur du Tennessee fait témoigner les parrains devant les caméras. Toute l'Amérique regarde : la pression monte partout pendant un an."},
	{"date": [1951, 3, 12], "titre": "Les audiences Kefauver en direct à la télévision", "texte": "Trente millions de téléspectateurs regardent les mains nerveuses d'un parrain qui « plaide le cinquième amendement »."},
	{"date": [1952, 11, 4], "titre": "Eisenhower élu président", "texte": "Le général promet de « nettoyer Washington »."},
	{"date": [1955, 1, 1], "titre": "Le rock'n'roll envahit les juke-box", "texte": "Les adolescents dépensent leur argent de poche dans tes machines."},
	{"date": [1957, 11, 14], "titre": "Descente à Apalachin", "texte": "La police de l'État de New York tombe sur une réunion secrète de plus de soixante parrains. Le FBI ne peut plus nier l'existence de la Mafia."},
	{"date": [1957, 2, 26], "titre": "La commission McClellan enquête sur les syndicats", "texte": "Un jeune avocat nommé Kennedy s'intéresse de près au fonds de pension des camionneurs."},
	{"date": [1959, 1, 1], "titre": "Révolution à Cuba", "texte": "Les barbudos entrent dans La Havane. Les casinos sont pillés, puis fermés : tout ce que tu y as investi est perdu."},
]

# ------------------------------------------------------------------ nouveaux ennemis
const ENEMIES := {
	"fbi":       {"nom": "Le FBI de J. Edgar Hoover", "info": "Longtemps occupé à traquer les communistes ; après Apalachin (1957), il se retourne contre la pègre."},
	"kefauver":  {"nom": "Les commissions du Sénat", "info": "Kefauver (1950-51), puis McClellan (1957) : convocations, témoignages publics, réputation en jeu."},
	"narcotics": {"nom": "Le Bureau fédéral des narcotiques", "info": "Impitoyable avec ceux qui touchent à la drogue."},
	"irs":       {"nom": "Le fisc (IRS)", "info": "Comme pour Capone : on tombe moins pour un meurtre que pour une déclaration d'impôts."},
}
