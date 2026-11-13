extends RefCounted
## Les brèves du Crieur de Chicago : de fausses nouvelles pour meubler la page autour du gros titre.
## Chaque brève a sa période (de, a) pour rester dans l'époque.

const BRIEFS := [
	{"t": "Les Cubs battus à domicile", "x": "Wrigley Field a sifflé son équipe après une neuvième manche désastreuse. Le manager promet « des changements ».", "de": 1930, "a": 1969},
	{"t": "Les White Sox en tête du classement", "x": "Comiskey Park affiche complet pour la troisième fois de la semaine. Les bookmakers de South Side se frottent les mains.", "de": 1930, "a": 1969},
	{"t": "Tempête de neige sur le Loop", "x": "Trente centimètres tombés en une nuit : les tramways sont à l'arrêt et les chasse-neige de la ville introuvables.", "de": 1930, "a": 1969},
	{"t": "Canicule sur le lac Michigan", "x": "Les plages d'Oak Street sont prises d'assaut. Un marchand de glaces avoue avoir doublé ses prix « par patriotisme ».", "de": 1930, "a": 1969},
	{"t": "Un éléphant s'échappe du cirque", "x": "L'animal a été retrouvé paisiblement attablé devant les étals du marché de Maxwell Street.", "de": 1930, "a": 1969},
	{"t": "Concours de danse : 61 heures sans s'arrêter", "x": "Le couple gagnant repart avec 50 dollars et la promesse de ne plus jamais danser.", "de": 1930, "a": 1940},
	{"t": "Soupes populaires débordées", "x": "La file d'attente de Clark Street fait le tour du pâté de maisons. Un bienfaiteur anonyme a payé mille repas.", "de": 1930, "a": 1938},
	{"t": "La ligue de tempérance défile", "x": "Deux cents dames en chapeau ont réclamé « une ville sèche ». Les bars de la rue ont fermé leurs volets… le temps du défilé.", "de": 1930, "a": 1933},
	{"t": "Record de vitesse pour un aviateur de Chicago", "x": "Parti du terrain de Municipal Airport, il a rallié New York en moins de cinq heures.", "de": 1930, "a": 1945},
	{"t": "Un gratte-ciel de plus sur Michigan Avenue", "x": "Les ouvriers posent les poutres à 200 mètres du sol, sans filet, en mangeant leur sandwich.", "de": 1930, "a": 1969},
	{"t": "Le maire inaugure un nouveau pont", "x": "Discours, fanfare et ruban coupé : le pont s'est ouvert, puis refermé, puis bloqué en position levée.", "de": 1930, "a": 1969},
	{"t": "Une vedette de Hollywood au Palmer House", "x": "Les chasseurs de l'hôtel jurent qu'elle a commandé quarante bouteilles de champagne pour son chien.", "de": 1930, "a": 1969},
	{"t": "Combat de boxe au Chicago Stadium", "x": "Le champion poids lourd a mis son adversaire au tapis au deuxième round. Les parieurs crient au scandale.", "de": 1930, "a": 1969},
	{"t": "La radio diffuse un feuilleton policier", "x": "Toute la ville se presse autour du poste à 20 heures. Les cinémas se plaignent de salles vides.", "de": 1932, "a": 1952},
	{"t": "Achetez des bons de guerre !", "x": "Le comité du comté a dépassé son objectif : un bombardier portera le nom de « Spirit of Chicago ».", "de": 1942, "a": 1945},
	{"t": "Collecte de ferraille dans les écoles", "x": "Les écoliers de Pilsen ont rapporté trois tonnes de casseroles et un piano entier.", "de": 1942, "a": 1945},
	{"t": "Rationnement : l'essence encore réduite", "x": "Trois gallons par semaine pour les particuliers. Le vélo revient à la mode sur Lake Shore Drive.", "de": 1942, "a": 1945},
	{"t": "Les GI rentrent au pays", "x": "Union Station déborde de marins et de soldats. On s'embrasse sur les quais, on se marie dans la semaine.", "de": 1945, "a": 1947},
	{"t": "Pénurie de logements", "x": "Des familles de vétérans vivent dans des baraquements en tôle. Les terrains de banlieue s'arrachent.", "de": 1945, "a": 1950},
	{"t": "La télévision arrive dans les foyers", "x": "Un poste trône désormais dans un salon sur dix. Les familles invitent les voisins le mardi soir.", "de": 1948, "a": 1958},
	{"t": "Ouverture d'un drive-in sur la route 66", "x": "Six cents voitures pour le premier film. Le shérif a dû régler la circulation jusqu'à minuit.", "de": 1948, "a": 1965},
	{"t": "Le rock'n'roll inquiète les parents", "x": "Un pasteur de Cicero dénonce « une musique qui fait bouger les hanches ». Les disquaires sont en rupture.", "de": 1955, "a": 1965},
	{"t": "Inauguration de l'aéroport O'Hare", "x": "Le plus grand aéroport du monde, promet le maire. Les fermiers voisins comptent déjà les avions.", "de": 1955, "a": 1965},
	{"t": "Une voiture sur deux a des ailerons", "x": "Les concessionnaires de Western Avenue ne savent plus où garer les nouveaux modèles chromés.", "de": 1955, "a": 1962},
	{"t": "Les Beatles en concert à l'Amphitheatre", "x": "Des milliers d'adolescentes ont hurlé pendant trente minutes. Personne n'a entendu la musique.", "de": 1964, "a": 1966},
	{"t": "Petite annonce", "x": "Cherche garçon de comptoir sérieux, discret, sachant oublier les visages. Se présenter chez Joe's, State Street.", "de": 1930, "a": 1969},
	{"t": "Réclame", "x": "Chapeaux Borsalino, arrivage direct d'Italie. Pour l'homme qui a des affaires à régler. Maison Fiorello, Taylor Street.", "de": 1930, "a": 1969},
	{"t": "Réclame", "x": "Soda Kola : la boisson qui désaltère la famille entière. 5 cents la bouteille, glacée chez votre épicier.", "de": 1930, "a": 1969},
	{"t": "Météo", "x": "Ciel couvert sur la ville, vent du lac. Les anciens du quartier prédisent un hiver long et des clients assoiffés.", "de": 1930, "a": 1969},
]


static func pick(year: int, n: int) -> Array:
	var pool: Array = []
	for b in BRIEFS:
		if year >= int(b["de"]) and year <= int(b["a"]):
			pool.append(b)
	pool.shuffle()
	return pool.slice(0, n)
