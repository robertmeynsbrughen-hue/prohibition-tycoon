extends Node3D
## Prohibition Tycoon — prototype n°5
## Chicago, 1930 : le bar clandestin « Joe's », son sous-sol (bureau + atelier),
## un entrepôt à acheter, un mode construction sur grille et la sauvegarde.
## Les données (prix, recettes, objets) sont dans data.gd, les modèles 3D dans props.gd.

const PERSON := preload("res://scripts/person.gd")
const D := preload("res://scripts/data.gd")
const P := preload("res://scripts/props.gd")
const STREET_ART := preload("res://scripts/state_street_art.gd")
const EMPIRE := preload("res://scripts/empire.gd")
const FILM_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float sepia = 0.14;
uniform float grain = 0.045;
uniform float vignette = 0.55;
void fragment() {
	vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(l * 1.08, l * 0.95, l * 0.78), sepia);
	float n = fract(sin(dot(SCREEN_UV * vec2(12.9898, 78.233) + vec2(TIME * 0.37, TIME * 0.71), vec2(1.0, 1.0))) * 43758.5453);
	c += (n - 0.5) * grain;
	vec2 d = SCREEN_UV - 0.5;
	c *= 1.0 - dot(d, d) * vignette * 1.4;
	COLOR = vec4(c, 1.0);
}
"""
const AUDIO := preload("res://scripts/audio.gd")
const ED := preload("res://scripts/empire_data.gd")
const POL := preload("res://scripts/politics.gd")
const MG := preload("res://scripts/minigames.gd")
const STORY := preload("res://scripts/story.gd")
const BC := preload("res://scripts/boss_creator.gd")
const C3D := preload("res://scripts/cities3d.gd")
const TRAF := preload("res://scripts/trafics.gd")
const FIF := preload("res://scripts/fifties.gd")
const F40 := preload("res://scripts/forties.gd")
const JRN := preload("res://scripts/journal.gd")
const S60 := preload("res://scripts/sixties.gd")
const ACTS := preload("res://scripts/activites.gd")
const QRT := preload("res://scripts/quartier.gd")
const ORG := preload("res://scripts/organisation.gd")
const STRIP := preload("res://scripts/strip.gd")
const BOURSE := preload("res://scripts/bourse.gd")
const MENACE := preload("res://scripts/menaces.gd")
const SUCC := preload("res://scripts/succes.gd")
const COMM := preload("res://scripts/commissariat.gd")
const PORT := preload("res://scripts/port.gd")
const VIE_RUE := preload("res://scripts/vie_rue.gd")
const MOBILIER := preload("res://scripts/mobilier_rue.gd")
const POLICE_RUE := preload("res://scripts/police_rue.gd")
const AMBIANCE := preload("res://scripts/ambiance.gd")
const DETECTIVE := preload("res://scripts/detective.gd")
const SPX := preload("res://scripts/affaires_speciales.gd")
const SUIVI := preload("res://scripts/suivi.gd")
const CHRONO := preload("res://scripts/chronologie.gd")
const KINZIE := preload("res://scripts/kinzie.gd")
const TRANSPORT := preload("res://scripts/transport.gd")
const CIRC := preload("res://scripts/circulation.gd")
const NOTIFS := preload("res://scripts/notifs.gd")
const POURSUITE := preload("res://scripts/poursuite.gd")
const ESCORTE := preload("res://scripts/escorte.gd")
const PARC_VIE := preload("res://scripts/parc_vie.gd")
const CIMETIERE := preload("res://scripts/cimetiere.gd")
const TRIBUNAL := preload("res://scripts/tribunal.gd")
const BRIBES := preload("res://scripts/bribes.gd")
const NAT := preload("res://scripts/nature.gd")
const EUR := preload("res://scripts/europe.gd")
const APG := preload("res://scripts/apres_guerre.gd")
const PRES := preload("res://scripts/presidence.gd")
const ZUR := preload("res://scripts/zurich.gd")
const ARMES := preload("res://scripts/armes.gd")
const HQ := preload("res://scripts/ancien_entrepot.gd")
const BERLIN := preload("res://scripts/berlin.gd")
const EXPORTS := preload("res://scripts/exports.gd")
const GAZ := preload("res://scripts/gazette.gd")
const NEGOCE := preload("res://scripts/negoce.gd")
const CHRON := preload("res://scripts/chroniques.gd")
const FETES := preload("res://scripts/fetes.gd")
const VGARAGE := preload("res://scripts/villa_garage.gd")
const RECEL := preload("res://scripts/recel_garage.gd")
const DELEG := preload("res://scripts/delegation.gd")
const MANOIR := preload("res://scripts/manoir.gd")
const COM := preload("res://scripts/commerces.gd")
const BRAND := preload("res://scripts/brand.gd")
const CIV := preload("res://scripts/civic.gd")
const RENO := preload("res://scripts/renovation.gd")
const GUNS := preload("res://scripts/guns.gd")
const DYN := preload("res://scripts/dynasty.gd")

# ------------------------------------------------------------------ temps
var min_per_sec := 2.0
var speed_mult := 1.0
var game_min := 17.0 * 60.0
var day := 1

# ------------------------------------------------------------------ niveaux et lieux
var view_level := 0                 # 0 = rue / bar / entrepôt, 1 = sous-sol
var level0: Node3D
var level1: Node3D

# ------------------------------------------------------------------ économie
var money := 500.0
var verres := {"gin": 60, "whisky": 60, "rhum": 0, "biere": 0, "bourbon": 0}   # au bar, 1 bouteille = 10 verres
var prices := {"gin": 0.30, "whisky": 0.40, "rhum": 0.45, "biere": 0.15, "bourbon": 0.70}
var quality := {"gin": 1.0, "whisky": 1.0, "rhum": 1.0, "biere": 1.0, "bourbon": 1.0}   # 0,6 à 1,6
var staff := {"barman": 1, "serveuse": 0, "pianiste": 0, "cave": 0, "entrepot": 0, "hotesse": 0}
var raw := {"cave": {}, "entrepot": {}}
var wh_bottles := {"gin": 0, "whisky": 0, "rhum": 0, "biere": 0, "bourbon": 0}          # bouteilles pleines à l'entrepôt
var warehouse_owned := false
var own_trucks := 0
var own_semis := 0                    # semi-remorques de la distillerie, après la Prohibition
var is_open := true
var closed_until := -1.0
var heat := 0.0
var satisfaction := 0.7
var reputation := 1.0
var prestige := 0
var today := {}
var cal_days := 0				   # jours depuis le 1er janvier 1930
var cal_step := 0				   # jours de calendrier par journée de jeu (0 : calé sur la campagne)
var cur_step := 7                  # pas effectif de la journée en cours
var events_seen: Array = []
var licensed := false
var weather := "clair"
var weather_fx := {}
var snow_cover: Node3D
var decor_node: Node3D
var deco_lights: Array = []
var deco_t := 0.0
var fw_acc := 0.0
var paused_speed := 1.0
var ads_active: Array = []
var taxis: Array = []                # taxis qui déposent un client devant Joe's : {node, wp, i, t, sign}
var route_cars: Array = []           # voitures qui tournent (Lakeside Ave ↔ State Street) : {node, wp, i}
var route_acc := 0.0
var garbage_day := -1                # le camion-poubelle passe une fois par jour, vers 6 h
var plow_day := -1                   # le chasse-neige passe une fois par jour quand il neige
var plow_hour := 7.0
var tow_next_ms := -1                # la dépanneuse : environ une fois par heure réelle
var flane_acc := 0.0
var taxi_acc := 0.0
var car_news_seen: Array = []        # voitures déjà présentées dans la rubrique automobile du journal
var car_news_init := false
var mp_run := {}                     # patrouille de MP en cours (jeep ou motos, deux hommes)
var econ_alerts: Array = []           # alertes de Bourse à publier dans l'encadré « Économie » du prochain journal
var sandwich_man = null
var annex_level := 0                # 0 = terrain à vendre, 1 = arrière-cour, 2 = maison close
var annex_node: Node3D
var salon_sign: Label3D
var salon_slots: Array = []         # visites en cours : {end, ctype}
var salon_pending := 0              # visiteurs en route
var side_acc := 0.0
var empire                         # la couche stratégie (empire.gd)
var audio                          # musique et bruitages (audio.gd)
var pol                            # corruption, contrebande, lieutenants, diplomatie, élections (politics.gd)
var tripot := false                 # tripot clandestin dans l'arrière-cour
var gamblers: Array = []
var road_mat: StandardMaterial3D
var walk_mat: StandardMaterial3D
var puddles: Node3D
var wholesale_rate := 1.0            # cours du jour chez le grossiste
var finance_hist: Array = []         # bilan de chaque journée
var money_start := -1.0
var bar_event_cd := 0.0
var bar_event_rival := ""
var staff_people := {}               # métier -> [{nom, trait}]
static var title_done := false          # l'écran titre a déjà été passé (survit au rechargement de la scène)
static var launch_slot := 1
static var launch_new := false
var save_path := "user://sauvegarde_1.json"
var in_title := false
var booting := true                  # écran de chargement affiché : rien ne tourne tant que tout n'est pas construit
var options := {}
var bar_ext := false                 # salle agrandie (ancienne mercerie)
var etage := false                   # le premier étage de Joe's (salle en plus, escalier extérieur)
var etage_view := false
var etage_node: Node3D
var etage_objs: Node3D               # meubles posés à l'étage (mode construction), cachés hors de la vue de l'étage
var etage_stairs: Node3D
var _etage_vis_t := 0.0
const ETAGE_Y := 4.2
const ETAGE_STAIR_X := 6.75
const ETAGE_TABLES := [Vector2(-4.0, -1.6), Vector2(-0.6, -1.6), Vector2(-4.0, 2.2), Vector2(-0.6, 2.2), Vector2(2.8, 2.2), Vector2(2.8, 4.6)]
var cave_ext := false                # cave voûtée sous la mercerie
var bar_left_wall: MeshInstance3D
var cave_left_wall: MeshInstance3D
var neighbor_node: Node3D
var bar_ext_node: Node3D
var cave_ext_node: Node3D
var decor := {"murs": "brique", "sol": "planches", "eclairage": "ampoules", "comptoir": "bois"}
var decor_owned: Array = []
var deco_nodes := {}
var bar_lights: Array = []
var decor_extra: Node3D
var cabaret := false
var casino := false                  # sous-sol transformé en casino clandestin
var casino_tables: Array = []
var casino_people: Array = []
var casino_node: Node3D
var atelier_node: Node3D
var bureau_node: Node3D
const CASINO_POS := {"roulette": Vector3(2.8, 0, -11.6), "blackjack": Vector3(0.5, 0, -8.6), "des": Vector3(4.0, 0, -8.4), "prive": Vector3(-9.0, 0, -7.0)}
var police_prot_until := 0           # protection policière achetée : jusqu'à ce jour
var police_guards: Array = []
var ledger := {}                     # comptes de la journée : catégorie -> montant (+ recette, − dépense)
var wh_targets := {}                 # réappro auto de l'entrepôt : matière -> quantité voulue
var wh_auto := true
var wh_max := {}                      # stock maximum de bouteilles à l'entrepôt (alcool -> bouteilles, 0 = sans limite)
var wh_ext := false                  # entrepôt agrandi
var parking := false                 # parking derrière le bar
var salon_up: Array = []             # améliorations du Salon Rouge
var backlots_node: Node3D
var lot_bay_car: Node3D                 # voiture du décor garée à côté de la place du Parrain (l'escorte y prend sa place)
var stand_tir := false               # stand de tir dans la cour (mini-jeu d'entraînement)
var mg                               # mini-jeux (minigames.gd)
var story                            # campagne en quatre actes (story.gd)
var bc                               # création / modification du boss (boss_creator.gd)
var c3d                              # Detroit et New York en 3D (cities3d.gd)
var traf                             # trafics des années 30-40 (trafics.gd)
var fif                              # affaires et événements des années 50 (fifties.gd)
var qrt                              # petits commerces du trottoir et œuvres de charité (quartier.gd)
var org                              # organigramme, vie des lieutenants, débauchage (organisation.gd)
var strip                            # le grand chantier de Las Vegas (strip.gd)
var bourse                           # Bourse et immobilier (bourse.gd)
var menace                           # fisc, FBI et coalitions selon la fortune (menaces.gd)
var succ                             # succès (succes.gd)
var bribes                           # pots-de-vin ponctuels (bribes.gd)
var port                             # le port sur le lac Michigan et le Santa Rosalia (port.gd)
var vie_rue                          # crieur, marchand de hot-dogs, pigeons, gamins, musicien… (vie_rue.gd)
var mobilier                         # bancs, bornes, boîtes aux lettres, voitures garées des autres rues (mobilier_rue.gd)
var flics                            # planque du FBI, patrouilles, enveloppes, courses-poursuites (police_rue.gd)
var ambiance                         # toits, silhouettes, feuilles mortes, neige, guirlandes, affiches (ambiance.gd)
var det                              # le détective privé qui espionne les familles rivales (detective.gd)
var suivi                            # courbes, chronique de la famille, statistiques, alertes (suivi.gd)
var kinzie                           # Kinzie Street, la rue industrielle derrière la ruelle (kinzie.gd)
var pursuit                          # les courses-poursuites mises en scène (poursuite.gd)
var notifs                           # les cartes de notification en bas à droite (notifs.gd)
var circ                             # le code de la route : feux, STOP, carrefours (circulation.gd)
var brake_mat: Material
var trans                            # la compagnie de transport et le grand hangar de Kinzie Street (transport.gd)
var chrono                           # frise des événements, préparations, objectifs d'attente, avance rapide (chronologie.gd)
var escort                           # les deux berlines de l'escorte du Parrain, à partir de 1947 (escorte.gd)
var parc_vie                         # promeneurs, pique-niques, canards, pigeons, patineurs… de Lakeside Park (parc_vie.gd)
var cemetery                         # le cimetière de Mount Carmel et le cortège des obsèques (cimetiere.gd)
var far_view := false                # caméra très dézoomée : les petits détails de la rue sont masqués
var spx                              # casino flottant, aéroport Midway, fausse monnaie (affaires_speciales.gd)
var court                            # le palais de justice et l'audience du procès fédéral (tribunal.gd)
var comm                             # le commissariat de Maxwell Street et ses deux voitures (commissariat.gd)
var eur                              # colis pour l'Europe, compte suisse, or et manoir (europe.gd)
var apg                              # l'Europe d'après-guerre (apres_guerre.gd)
var pres                             # la présidence de la Commission (presidence.gd)
var zur                              # la fortune suisse : avocats, corruption, banque, casinos, hôtels (zurich.gd)
var armes                            # surplus de l'armée et armes pour Cuba (armes.gd)
var hq                               # l'ancien entrepôt transformé en QG ou en armurerie (ancien_entrepot.gd)
var berlin                           # Berlin coupée en deux (berlin.gd)
var exports                          # exportations vers le Mexique, le Canada et Cuba (exports.gd)
var neg                              # négoce européen et pègre d'outre-Atlantique (negoce.gd)
var chr                              # fêtes de famille, prison, Kefauver, Apalachin (chroniques.gd)
var fet                              # San Gennaro, Saint-Patrick, Noël et trattoria (fetes.gd)
var vg                               # garage de la villa de Montreux et sportives européennes (villa_garage.gd)
var rg                               # garage de recel et concession Hudson (recel_garage.gd)
var dlg                              # délégation des routines (delegation.gd)
var mnr                              # la villa Bellavista, au bout de State Street (manoir.gd)
var coups                            # vols de voitures, courses, braquages, juke-box, cigarettes, boxe (activites.gd)
var s60                              # affaires et événements des années 60 (sixties.gd)
var jrn                              # le journal et les vedettes du cabaret (journal.gd)
var f40                              # machines à sous, recel, chantiers, conscription, bons, pénicilline, GI (forties.gd)
var com                              # commerces légaux de State Street (commerces.gd)
var brand                            # marque d'alcool légale après 1933 (brand.gd)
var civ                              # mairie, élections et fêtes (civic.gd)
var dyn                              # famille du boss, Commission, respectabilité (dynasty.gd)
var boss_figure: Node3D
var arrival := {}                     # arrivée du Parrain le matin : {car, wp, i, walker, day}
var arrival_day := -1
var parked_parrain: Node3D            # la voiture du Parrain garée pour la journée
var act := ""                       # numéro programmé au cabaret
var show_on := false
var performers: Array = []
var stage_node: Node3D
var stage_spot: SpotLight3D
var cab_t := 0.0
var cadillac: Node3D                  # la Cadillac du boss, garée devant Joe's
var speak_sites := {}                 # quartier -> {node, x, seats, sitters, acc, name}
var cam_bounds := Rect2(-122.0, -114.0, 212.0, 160.0)
var stats := {}                     # compteurs pour les objectifs
var objectives_done: Array = []
var obj_open := true
var _obj_t := 0.0
var mods: Array = []                # effets du journal du matin : {titre, until, effets}
var news_queue: Array = []
var news_recent: Array = []
var daily_news_on := true
var advisor_on := true
var deco_mats := {}
var shop_neons: Array = []
var smokes: Array = []
var roof_spots: Array = []            # toits des immeubles de la ville : {c, w, d, front} (antennes, linge, pigeons : ambiance.gd)
var window_people: Array = []         # silhouettes derrière les fenêtres : {pos, mat}
var smoke_count := 0
var dialog_queue: Array = []
var bar_target := {"gin": 40, "whisky": 40, "rhum": 20, "biere": 30, "bourbon": 15}   # stock souhaité au bar (bouteilles)
var salon_gift_day := 0                  # prochaine soirée gratuite possible au Salon Rouge
var patrol_cooldown := 0.0          # pas de nouvel arrêt avant cette minute de jeu
var patrol := {}                    # voiture de police en cours
var dlg_speed := 1.0

# ------------------------------------------------------------------ objets placés (mode construction)
var placed: Array = []              # [{id, type, loc, cell: Vector2i, rot, node, fire, label, still}]
var next_id := 1
var occupancy := {"bar": {}, "cave": {}, "entrepot": {}, "etage": {}}   # Vector2i -> id
var seats := {}                     # clé -> {pos: Vector3, taken}

# ------------------------------------------------------------------ monde vivant
var people: Array = []
var order_queue: Array = []
var serving: Array = []
var barman_nodes: Array = []
var waitress_nodes: Array = []
var hostess_nodes: Array = []
var guards: Array = []
var extra_guards: Array = []         # gardes postés au croisement (4 hommes au bar) et devant l'entrepôt (6 hommes)
var pianist_node = null
var worker_nodes := {"cave": [], "entrepot": []}
var trucks: Array = []
var cars: Array = []
# éléments de la rue et du bar que les travaux de chaque décennie remettent au goût du jour (renovation.gd)
var street_signs: Array = []
var street_awnings: Array = []
var street_posters: Array = []
var lamp_heads: Array = []
var street_lamp_glass := P.emissive(Color(1.0, 0.78, 0.46), 0.08)
var joe_board: MeshInstance3D
var joe_neon: Label3D
var reno
var street_closed := false                # State Street fermée (cortège funèbre)
var street_block: Node3D
var street_funeral := false            # fermeture pour des obsèques : plus aucune circulation
var spawn_acc := 0.0
var car_acc := 0.0
var note_acc := 0.0
var autosave_acc := 0.0
var storage_node: Node3D
var storage_dirty := true
var site_node: Node3D               # terrain à vendre ou entrepôt
var areas0: Array = []
var areas1: Array = []

const STREET_Z := 0.6
const STREET_END := 46.0
const WEST_END := -112.0                # State Street se prolonge vers l'ouest jusqu'au-delà de la villa Bellavista : les véhicules naissent et disparaissent là, hors de vue
const DOOR_X := 0.0
const CURB_Z := 2.2                   # voitures garées le long du trottoir de Joe's, deux roues sur le trottoir
const TRUCK_Z := 3.95                 # camions de livraison : la file de droite, contre le trottoir de Joe's
const LANE_W := 5.4                   # circulation vers l'ouest (vers l'est : z = 7,0)
const PATROL_STOP_X := 7.0            # la voiture de patrouille, devant la vitrine de droite
const TRUCK_LEN := 5.0                # longueur du camion (phares au bout du capot, x ≈ 2,45)
const TAXI_STOP_X := -2.0             # le taxi, devant la vitrine de gauche
const WH_X := 17.0                  # centre de l'entrepôt (décalé de 3 m en 1943 pour la place de parking du boss)
const WH_SHIFT := 3                  # décalage appliqué aux anciennes sauvegardes
const BOSS_PARK := Vector3(9.7, 0, -3.4)    # la place du boss, dans le passage entre Joe's et l'entrepôt
const BOSS_PARK_ROT := PI / 2.0
var door_front := Vector3(DOOR_X, 0, STREET_Z)
var door_in := Vector3(DOOR_X, 0, -2.2)

var window_lit_mat: StandardMaterial3D
var window_eve_mat: StandardMaterial3D        # fenêtres allumées en début de soirée (17 h 30 – 23 h)
var window_late_mat: StandardMaterial3D       # fenêtres des couche-tard (20 h 30 – 1 h 30)
var lamp_halo_mat: StandardMaterial3D         # flaque de lumière au pied des réverbères (sans vraie lumière)
var window_dark_mat: StandardMaterial3D
var glass_mat: StandardMaterial3D
var glass_panes: Array = []          # vitrines de Joe's : {node, broken, x, bits}
var glass_labels: Array = []
var veteran_sign: Node3D = null      # pancarte « VÉTÉRANS -20 % » dans la vitrine de Joe's (1945-1949)
var neon_signs: Array = []
var lamps: Array = []
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var fill_light: DirectionalLight3D     # lumière d'appoint froide, à l'opposé du soleil (relief des formes low poly)
var env: Environment

# ------------------------------------------------------------------ caméra
var cam_pivot: Node3D
var cam: Camera3D
var cam_target_rot := 0.0
var cam_target_y := 0.0
var dragging := false

# ------------------------------------------------------------------ mode construction
var build_on := false
var build_type := ""                # objet en cours de placement
var build_rot := 0
var move_id := -1                   # objet qu'on est en train de déplacer
var sel_id := -1                    # objet sélectionné
var ghost: MeshInstance3D
var ghost_mat: StandardMaterial3D
var hover_loc := ""
var hover_cell := Vector2i.ZERO
var hover_ok := false

# ------------------------------------------------------------------ interface
var ui := {}
var banner_t := 0.0
var banner_queue: Array = []          # bannières en attente : chacune reste au moins 3 s à l'écran
var banner_hist: Array = []           # les 20 derniers messages (cloche 🔔 en haut à gauche)
var office_folds := {}                # sections repliées du Bureau
var ui_font_bold: Font
var _dot_tex := {}
var office_tab := "catalogue"
var cart := {}
var cart_dest := "cave"
var _office_refresh_t := 0.0


# ================================================================== DÉMARRAGE

func _ready() -> void:
	_load_fonts()
	_show_loading()
	await get_tree().process_frame
	await get_tree().process_frame
	randomize()
	_migrate_old_save()
	in_title = not title_done
	save_path = slot_path(launch_slot)
	if title_done and launch_new:
		launch_new = false
		if FileAccess.file_exists(save_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		for extra in [backup_path(save_path), save_path + ".tmp"]:
			if FileAccess.file_exists(extra):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(extra))
	_load_options()
	get_viewport().physics_object_picking = true
	_reset_today()
	for loc in ["cave", "entrepot"]:
		for k in D.RAW_KEYS:
			raw[loc][k] = 0
	level0 = Node3D.new()
	level0.name = "RezDeChaussee"
	add_child(level0)
	level1 = Node3D.new()
	level1.name = "SousSol"
	add_child(level1)
	_build_environment()
	await _load_step(0.12, "Les rues de Chicago…")
	_build_street()
	await _load_step(0.35, "Joe's ouvre ses portes…")
	_build_bar()
	_build_basement()
	await _load_step(0.5, "On allume les alambics…")
	_build_camera()
	_build_weather()
	_build_ui()
	_build_newspaper()
	_build_dialog()
	_build_advisor()
	audio = AUDIO.new()
	add_child(audio)
	empire = EMPIRE.new()
	add_child(empire)
	empire.setup(self)
	pol = POL.new()
	add_child(pol)
	pol.setup(self, empire)
	empire.pol = pol
	mg = MG.new()
	add_child(mg)
	mg.setup(self)
	story = STORY.new()
	add_child(story)
	story.setup(self)
	bc = BC.new()
	add_child(bc)
	bc.setup(self)
	c3d = C3D.new()
	add_child(c3d)
	c3d.setup(self)
	traf = TRAF.new()
	add_child(traf)
	traf.setup(self, empire)
	fif = FIF.new()
	add_child(fif)
	fif.setup(self, empire)
	f40 = F40.new()
	add_child(f40)
	f40.setup(self, empire)
	jrn = JRN.new()
	add_child(jrn)
	jrn.setup(self, empire)
	s60 = S60.new()
	add_child(s60)
	s60.setup(self, empire)
	coups = ACTS.new()
	add_child(coups)
	coups.setup(self, empire)
	qrt = QRT.new()
	add_child(qrt)
	qrt.setup(self, empire)
	org = ORG.new()
	add_child(org)
	org.setup(self, empire)
	strip = STRIP.new()
	add_child(strip)
	strip.setup(self, empire)
	bourse = BOURSE.new()
	add_child(bourse)
	bourse.setup(self, empire)
	menace = MENACE.new()
	add_child(menace)
	menace.setup(self, empire)
	succ = SUCC.new()
	add_child(succ)
	succ.setup(self, empire)
	comm = COMM.new()
	add_child(comm)
	comm.setup(self)
	port = PORT.new()
	add_child(port)
	port.setup(self)
	vie_rue = VIE_RUE.new()
	add_child(vie_rue)
	vie_rue.setup(self)
	mobilier = MOBILIER.new()
	add_child(mobilier)
	mobilier.setup(self)
	flics = POLICE_RUE.new()
	add_child(flics)
	flics.setup(self, empire)
	ambiance = AMBIANCE.new()
	add_child(ambiance)
	ambiance.setup(self)
	det = DETECTIVE.new()
	add_child(det)
	det.setup(self, empire)
	spx = SPX.new()
	add_child(spx)
	spx.setup(self, empire)
	suivi = SUIVI.new()
	add_child(suivi)
	suivi.setup(self, empire)
	kinzie = KINZIE.new()
	add_child(kinzie)
	kinzie.setup(self)
	pursuit = POURSUITE.new()
	add_child(pursuit)
	pursuit.setup(self, empire)
	notifs = NOTIFS.new()
	add_child(notifs)
	notifs.setup(self)
	notifs.build(ui["bottom_right"])
	circ = CIRC.new()
	add_child(circ)
	circ.setup(self)
	trans = TRANSPORT.new()
	add_child(trans)
	trans.setup(self, empire)
	chrono = CHRONO.new()
	add_child(chrono)
	chrono.setup(self, empire)
	escort = ESCORTE.new()
	add_child(escort)
	escort.setup(self, empire)
	parc_vie = PARC_VIE.new()
	add_child(parc_vie)
	parc_vie.setup(self)
	cemetery = CIMETIERE.new()
	add_child(cemetery)
	cemetery.setup(self, empire)
	court = TRIBUNAL.new()
	add_child(court)
	court.setup(self, empire)
	bribes = BRIBES.new()
	add_child(bribes)
	bribes.setup(self, empire)
	eur = EUR.new()
	add_child(eur)
	eur.setup(self, empire)
	apg = APG.new()
	add_child(apg)
	apg.setup(self, empire)
	pres = PRES.new()
	add_child(pres)
	pres.setup(self, empire)
	zur = ZUR.new()
	add_child(zur)
	zur.setup(self, empire)
	armes = ARMES.new()
	add_child(armes)
	armes.setup(self, empire)
	hq = HQ.new()
	add_child(hq)
	hq.setup(self, empire)
	berlin = BERLIN.new()
	add_child(berlin)
	berlin.setup(self, empire)
	exports = EXPORTS.new()
	add_child(exports)
	exports.setup(self, empire)
	neg = NEGOCE.new()
	add_child(neg)
	neg.setup(self, empire)
	chr = CHRON.new()
	add_child(chr)
	chr.setup(self, empire)
	fet = FETES.new()
	add_child(fet)
	fet.setup(self, empire)
	vg = VGARAGE.new()
	add_child(vg)
	vg.setup(self, empire)
	rg = RECEL.new()
	add_child(rg)
	rg.setup(self, empire)
	dlg = DELEG.new()
	add_child(dlg)
	dlg.setup(self, empire)
	mnr = MANOIR.new()
	add_child(mnr)
	mnr.setup(self, empire)
	com = COM.new()
	add_child(com)
	com.setup(self, empire)
	com.rebuild()
	brand = BRAND.new()
	add_child(brand)
	brand.setup(self)
	civ = CIV.new()
	add_child(civ)
	civ.setup(self, empire)
	reno = RENO.new()
	add_child(reno)
	reno.setup(self)
	dyn = DYN.new()
	add_child(dyn)
	dyn.setup(self, empire)
	_build_ghost()
	await _load_step(0.65, "La famille se réunit…")
	cal_days = days_from_date(D.START_DATE[0], D.START_DATE[1], D.START_DATE[2])
	var loaded := load_game()
	_build_brewery()
	await _load_step(0.8, "On recompte la caisse…")
	if not loaded:
		_new_game_defaults()
	com.rebuild()
	_build_site()
	_build_backlots()
	_build_annex()
	_build_extensions()
	_build_etage()
	_build_casino()
	_build_stage()
	_apply_decor()
	_rebuild_seats()
	_update_staff()
	_update_prestige()
	set_level(0)
	if not loaded:
		_roll_weather()
	_apply_weather()
	_update_decorations()
	_update_ad_visuals()
	empire.update_guards()
	build_boss_car()
	refresh_police_guards()
	empire._show_missions()
	refresh_speakeasy_sites()
	_build_options()
	_apply_options()
	if in_title:
		_build_title()
	if money_start < 0.0:
		money_start = money
	_refresh_menu()
	await _load_step(1.0, "Bienvenue à Chicago.")
	booting = false
	NAT.set_season(season())
	_hide_loading()
	for i in 10:
		_spawn_passerby(true)
	if in_title:
		return
	story.after_load()
	_restore_cargo()
	cur_step = eff_cal_step()
	audio.set_year(int(cal_date()[0]))
	c3d.refresh()
	if loaded:
		show_banner("Partie chargée : jour %d (emplacement %d)" % [day, launch_slot])
	else:
		show_banner("Chicago, 1930 — Suis les objectifs en bas à gauche pour bien démarrer.")
		bc.open(true)
	_check_events()


func _reset_today() -> void:
	today = {"clients": 0, "verres": 0, "recette": 0.0, "partis": 0, "produit": 0, "pourboires": 0.0, "salon": 0.0, "visites": 0, "mat": 0.0}


func _new_game_defaults() -> void:
	raw["cave"] = {"sucre": 2, "mais": 0, "levure": 1, "genievre": 1, "charbon": 1, "bouteilles": 1}
	for c in [Vector2i(-5, -7), Vector2i(-1, -7), Vector2i(2, -9), Vector2i(1, -5), Vector2i(-5, -4)]:
		place_object("table2", "bar", c, 0, false)
	place_object("alambic", "cave", Vector2i(0, -12), 0, false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not booting:
		save_game()


# ================================================================== ENVIRONNEMENT ET RUE

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.6)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_bloom = 0.0                       # le « bloom » global voilait toute l'image d'une brume blanche
	env.glow_hdr_threshold = 1.05
	# ombres de contact (coins, pieds des murs) et un peu de brume
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.8
	env.ssao_power = 1.4
	# brume de profondeur douce : seulement au loin (haut de l'écran quand on dézoome), pour cacher les bords du décor
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 92.0                 # la caméra est à ~69 m du centre de l'écran
	env.fog_depth_end = 165.0
	env.fog_depth_curve = 1.6
	env.fog_density = 0.55
	env.fog_light_color = Color(0.55, 0.68, 0.85)
	env.fog_light_energy = 1.0
	env.fog_sky_affect = 0.0
	# étalonnage « vieille pellicule » : couleurs un peu désaturées et chaudes
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.88
	env.adjustment_contrast = 1.06
	env.adjustment_brightness = 1.0
	# virage des couleurs : ombres bleu nuit, hautes lumières crème (look « carte postale » des jeux low poly)
	var grad := Gradient.new()
	grad.set_color(0, Color(0.0, 0.01, 0.03))
	grad.set_color(1, Color(1.0, 0.97, 0.9))
	grad.add_point(0.45, Color(0.44, 0.43, 0.42))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	gt.width = 256
	env.adjustment_color_correction = gt
	# un halo plus large et plus doux autour des néons et des réverbères
	env.set_glow_level(1, 0.0)
	env.set_glow_level(2, 0.8)
	env.set_glow_level(3, 0.6)
	env.set_glow_level(4, 0.25)
	env.set_glow_level(5, 0.0)
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	# lumière indirecte : les couleurs des murs et des néons rebondissent un peu sur les sols
	env.ssil_enabled = true
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.7
	# reflets des pavés mouillés (activés seulement sous la pluie)
	env.ssr_enabled = false
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.2
	env.ssr_fade_out = 2.0
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.light_angular_distance = 0.6          # ombres un peu plus douces
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 220.0
	add_child(sun)
	fill_light = DirectionalLight3D.new()
	fill_light.shadow_enabled = false
	fill_light.light_color = Color(0.62, 0.72, 1.0)
	fill_light.light_energy = 0.2
	fill_light.light_specular = 0.0
	add_child(fill_light)
	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.light_energy = 0.0
	moon.rotation_degrees = Vector3(-50, -30, 0)
	add_child(moon)
	window_lit_mat = P.emissive(Color(1.0, 0.78, 0.4), 1.5)
	window_eve_mat = P.emissive(Color(1.0, 0.8, 0.45), 1.5)
	window_late_mat = P.emissive(Color(0.95, 0.85, 0.6), 1.5)
	window_dark_mat = P.mat(Color(0.12, 0.14, 0.2), 0.2)


func _build_street() -> void:
	# le quartier : State Street (rue du bar), Maxwell Street (perpendiculaire) et la ruelle derrière
	var g := level0
	var cx := D.CROSS_X
	var bz := D.BACK_Z
	road_mat = P.tmat(Color(0.135, 0.155, 0.18), "asphalte", 4.0)
	P.box(g, Vector3(140, 0.1, 100), Vector3(0, -0.06, -5), road_mat)
	# State Street continue vers l'ouest, devant la villa, jusqu'au bout de la ville
	P.box(g, Vector3(-70.0 - WEST_END, 0.1, 13.0), Vector3((WEST_END - 70.0) / 2.0, -0.06, 5.5), road_mat)
	walk_mat = P.tmat(Color(0.48, 0.45, 0.41), "dalle", 1.6)
	# la ruelle est pavée de briques
	P.box(g, Vector3(120, 0.02, 6.0), Vector3(0, 0.0, bz), P.tmat(Color(0.42, 0.26, 0.2), "pave", 1.2, 0.8))
	P.box(g, Vector3(6.0, 0.021, 100), Vector3(cx, 0.002, -5), road_mat)
	var walk := walk_mat
	var cross_road := [[cx - 3.0, cx + 3.0]]
	# trottoirs de State Street et de la ruelle (coupés au carrefour)
	for s in _free_spans(-60.0, 60.0, cross_road):
		var w: float = s[1] - s[0]
		var mx: float = (s[0] + s[1]) / 2.0
		if s[0] <= -60.0:
			s[0] = WEST_END                  # trottoirs de State Street prolongés devant la villa
		w = s[1] - s[0]
		mx = (s[0] + s[1]) / 2.0
		P.box(g, Vector3(w, 0.2, 3.0), Vector3(mx, 0.05, 0.4), walk)
		# trottoir d'en face : coupé là où Lakeside Avenue rejoint State Street
		for ss in _free_spans(float(s[0]), float(s[1]), [[LINK_X0, LINK_X1]]):
			P.box(g, Vector3(float(ss[1]) - float(ss[0]), 0.2, 3.0), Vector3((float(ss[0]) + float(ss[1])) / 2.0, 0.05, 10.6), walk)
		w = s[1] - maxf(s[0], -60.0)
		mx = (s[1] + maxf(s[0], -60.0)) / 2.0
		P.box(g, Vector3(w, 0.2, 2.0), Vector3(mx, 0.05, bz + 4.0), walk)
		for sn in _free_spans(s[1] - w, s[1], [[56.6, 62.6]]):      # coupé devant la rue du Dock (kinzie.gd)
			P.box(g, Vector3(float(sn[1]) - float(sn[0]), 0.2, 2.0), Vector3((float(sn[0]) + float(sn[1])) / 2.0, 0.05, bz - 4.0), walk)
	# trottoirs de Maxwell Street (coupés par State Street et la ruelle ; côté est, par l'impasse du hangar)
	for s in _free_spans(-55.0, 45.0, [[1.9, 9.1], [bz - 3.0, bz + 3.0]]):
		var l: float = s[1] - s[0]
		var mz: float = (s[0] + s[1]) / 2.0
		P.box(g, Vector3(2.0, 0.2, l), Vector3(cx - 4.0, 0.05, mz), walk)
	for s in _free_spans(-55.0, 45.0, [[1.9, 9.1], [bz - 3.0, bz + 3.0], [IMPASSE_Z - 2.3, IMPASSE_Z + 2.3]]):
		var l: float = s[1] - s[0]
		var mz: float = (s[0] + s[1]) / 2.0
		P.box(g, Vector3(2.0, 0.2, l), Vector3(cx + 4.0, 0.05, mz), walk)
	_build_impasse(walk)
	# marquages au sol
	var line := P.mat(Color(0.45, 0.42, 0.4), 0.3)
	for z in [4.3, 5.7]:
		P.box(g, Vector3(60.0 - WEST_END, 0.03, 0.12), Vector3((60.0 + WEST_END) / 2.0, 0.01, z), line)
	var yellow := P.mat(Color(0.75, 0.68, 0.45))
	for mx2 in range(int(WEST_END) + 4, 60, 6):
		P.box(g, Vector3(2.5, 0.02, 0.15), Vector3(mx2, 0.01, 7.4), yellow)
		if absf(mx2 - cx) > 4.0 and mx2 >= -56:
			P.box(g, Vector3(2.0, 0.02, 0.12), Vector3(mx2, 0.01, bz), yellow)
	for mz2 in range(-52, 44, 6):
		if (mz2 < 1 or mz2 > 10) and absf(mz2 - bz) > 4.0:
			P.box(g, Vector3(0.12, 0.02, 2.0), Vector3(cx, 0.01, mz2), yellow)
	var zebra := P.mat(Color(0.8, 0.78, 0.72), 0.4)
	for i in 7:
		P.box(g, Vector3(2.2, 0.02, 0.5), Vector3(cx + 4.6, 0.012, 2.3 + i * 0.95), zebra)
		P.box(g, Vector3(0.5, 0.02, 2.2), Vector3(cx - 2.7 + i * 0.9, 0.012, 0.4), zebra)
	# bâtiments de State Street (côté bar)
	var cols := [Color(0.42, 0.2, 0.15), Color(0.35, 0.28, 0.22), Color(0.3, 0.3, 0.32), Color(0.5, 0.42, 0.33), Color(0.25, 0.2, 0.18)]
	var main_excl := [[-12.4, 22.5], [36.3, 47.0], [cx - 5.0, cx + 5.0], [-46.0, -22.0], [22.5, 36.3]]   # + lots des commerces (commerces.gd)       # pas d'immeuble entre Joe's et l'entrepôt : on voit à travers
	_fill_buildings(_free_spans(-STREET_END, STREET_END, main_excl), -1.2, 6.0, 16.0, Vector2(0.0, 32.0), cols)
	# façades basses en face (coupées pour laisser voir la rue)
	for s in _free_spans(-STREET_END - 4.0, STREET_END + 4.0, [[cx - 5.0, cx + 5.0], [PARK_X1, -36.4], [-35.6, -21.8], [20.4, 35.6], [0.6, 20.4], [-12.0, 0.6]]):   # moulin et tonnellerie partis sur Kinzie Street : façades basses ;   # pension Lorraine + parking ; boulangerie, coiffeur et tonnellerie déplacés   # + lots sud des commerces ; rien entre le parc et la rue de liaison
		var x: float = s[0]
		while float(s[1]) - x > 1.0:
			var w2 := minf(randf_range(7.0, 11.0), float(s[1]) - x)
			P.box(g, Vector3(w2 - 0.4, 1.2, 6), Vector3(x + w2 / 2.0, 0.6, 15.5), P.mat(Color(0.28, 0.24, 0.2)))
			x += w2
	# immeubles de l'autre côté de la ruelle
	_fill_buildings(_free_spans(-STREET_END, STREET_END, [[cx - 5.0, cx + 5.0], [19.0, 41.0]]), bz - 5.2, 5.0, 13.0, Vector2(1.0, 0.0), cols)   # [19, 41] : le palais de justice (tribunal.gd)
	# arrière-cours des immeubles de State Street
	_back_yards(_free_spans(-STREET_END, STREET_END, [[cx - 5.0, cx + 5.0], [-12.4, 46.0], [-32.5, cx - 5.0]]))   # derrière la verrerie : la salle de boxe
	# réverbères
	for lx in range(int(WEST_END) + 4, 46, 6):
		if absf(lx - cx) > 5.0 and absf(lx + 85.0) > 3.0:      # pas de réverbère devant le portail de la villa
			_lamp(Vector3(lx, 0, 1.7))
		if absf(lx + 3 - cx) > 5.0:
			_lamp(Vector3(lx + 3, 0, 9.3))
	for lx2 in [-36.0, -8.0, 12.0, 34.0]:
		_lamp(Vector3(lx2, 0, bz + 3.4))
	for lz in [-12.0, 20.0, -42.0]:
		_lamp(Vector3(cx + 3.4, 0, lz))
	# devant la concession Hudson (côté ouest de Maxwell Street), qui était plongée dans le noir
	for lz3 in [23.0, 29.5]:
		_lamp(Vector3(cx - 3.4, 0, lz3))
	# plaques de rues
	_street_sign(Vector3(cx + 3.6, 0, -0.6), "STATE ST. ↔\n↕ MAXWELL ST.")
	_street_sign(Vector3(cx + 3.6, 0, bz + 3.6), "RUELLE O'LEARY ↔\n↕ MAXWELL ST.")
	_build_park()
	_build_outskirts(cols)
	# voitures garées
	P.sedan(g, Vector3(-30, 0, 9.0), Color(0.08, 0.08, 0.08), 0.0)
	P.sedan(g, Vector3(26, 0, 9.0), Color(0.3, 0.1, 0.08), 0.0)
	P.sedan(g, Vector3(cx - 1.7, 0, 18.0), Color(0.1, 0.12, 0.25), -PI / 2.0)
	P.truck(g, Vector3(-38.0, 0.15, bz - 3.8), PI, false)   # garé sur le trottoir nord de la ruelle, entre le réverbère et l'arbre
	_street_props()
	_build_garage()


func _free_spans(a: float, b: float, excl: Array) -> Array:
	# morceaux de [a, b] qui ne touchent aucun intervalle exclu
	var spans := [[a, b]]
	for e in excl:
		var out := []
		for s in spans:
			if float(e[1]) <= float(s[0]) or float(e[0]) >= float(s[1]):
				out.append(s)
			else:
				if float(e[0]) > float(s[0]):
					out.append([s[0], e[0]])
				if float(e[1]) < float(s[1]):
					out.append([e[1], s[1]])
		spans = out
	return spans


func _fill_buildings(spans: Array, front_z: float, hmin: float, hmax: float, low: Vector2, cols: Array) -> void:
	for s in spans:
		var x: float = s[0]
		var end: float = s[1]
		while end - x > 1.5:
			var w := minf(randf_range(6.0, 10.0), end - x)
			if end - x - w < 3.0:
				w = end - x
			var mid := x + w / 2.0
			var h := randf_range(hmin, hmax)
			if mid > low.x and mid < low.y:
				h = randf_range(3.2, 4.5)
			_building(mid, w - 0.3, h, cols[randi() % cols.size()], front_z)
			x += w


func _back_yards(spans: Array, parent: Node3D = null) -> void:
	# cours, palissades, cabanes, poubelles et cordes à linge derrière les immeubles
	var g: Node3D = parent if parent != null else level0
	var dirt := P.tmat(Color(0.3, 0.27, 0.21), "terre", 3.0)
	var wood := P.tmat(Color(0.45, 0.35, 0.22), "planche", 1.2)
	var z0 := D.BACK_Z + 5.0          # palissade le long de la ruelle
	var zc := (z0 - 13.4) / 2.0
	var depth := -13.4 - z0
	for s in spans:
		var x: float = s[0]
		var end: float = s[1]
		while end - x > 1.0:
			var w := minf(randf_range(7.0, 10.0), end - x)
			if end - x - w < 3.0:
				w = end - x
			var mid := x + w / 2.0
			P.box(g, Vector3(w - 0.1, 0.02, depth), Vector3(mid, 0.01, zc), dirt)
			P.box(g, Vector3(w - 1.6, 1.6, 0.08), Vector3(mid - 0.7, 0.8, z0), wood)
			P.box(g, Vector3(0.08, 1.4, depth), Vector3(x + 0.05, 0.7, zc), wood)
			if randf() < 0.5:
				P.box(g, Vector3(2.4, 2.0, 1.8), Vector3(mid + randf_range(-1.5, 1.5), 1.0, z0 + 1.6), P.mat(Color(0.3, 0.27, 0.22)))
			for i in randi_range(1, 3):
				P.cyl(g, 0.25, 0.7, Vector3(x + 0.6 + i * 0.6, 0.35, z0 + 0.5), P.metal(Color(0.35, 0.36, 0.36), 0.6))
			if randf() < 0.55:
				var lz := zc + randf_range(-1.5, 2.0)
				P.cyl(g, 0.04, 2.4, Vector3(x + 1.0, 1.2, lz), wood)
				P.cyl(g, 0.04, 2.4, Vector3(x + w - 1.0, 1.2, lz), wood)
				P.box(g, Vector3(w - 2.0, 0.015, 0.015), Vector3(mid, 2.3, lz), P.mat(Color(0.8, 0.8, 0.75)))
				for k in randi_range(2, 5):
					var lc: Color = [Color(0.9, 0.9, 0.85), Color(0.6, 0.65, 0.8), Color(0.8, 0.5, 0.4)][randi() % 3]
					P.box(g, Vector3(0.45, 0.6, 0.02), Vector3(x + 1.6 + k * (w - 3.2) / 5.0, 1.98, lz), P.mat(lc))
			x += w


func _street_sign(p: Vector3, txt: String) -> void:
	P.cyl(level0, 0.05, 3.0, p + Vector3(0, 1.5, 0), P.mat(Color(0.1, 0.25, 0.15), 0.5))
	var l := P.label(level0, txt, p + Vector3(0, 3.3, 0), 30, Color(0.95, 0.95, 0.85))
	l.outline_modulate = Color(0.05, 0.25, 0.12)


func _deco_mat(key: String) -> StandardMaterial3D:
	# matériaux partagés par les détails du décor
	if not deco_mats.has(key):
		match key:
			"fer":
				deco_mats[key] = P.metal(Color(0.12, 0.12, 0.13), 0.6)
			"pierre_claire":
				deco_mats[key] = P.tmat(Color(0.7, 0.67, 0.6), "pierre", 2.0)
			"bois_cuve":
				deco_mats[key] = P.tmat(Color(0.42, 0.3, 0.2), "planche", 1.0)
			"brique_sombre":
				deco_mats[key] = P.tmat(Color(0.35, 0.2, 0.16), "brique")
			"neige_toit":
				deco_mats[key] = P.mat(Color(0.85, 0.89, 0.94), 0.94)
			"rouge":
				deco_mats[key] = P.mat(Color(0.65, 0.08, 0.06), 0.5)
			_:
				deco_mats[key] = P.mat(Color(0.5, 0.5, 0.5))
	return deco_mats[key]


func _building(cx: float, w: float, h: float, col: Color, front_z := -1.2) -> void:
	var g := level0
	var depth := 10.0
	var stone_b := randf() < 0.25
	var facade := P.tmat(col.lightened(0.3) if stone_b else col.lightened(0.2), "pierre" if stone_b else "brique", 2.0 if stone_b else 1.0)
	P.box(g, Vector3(w, h, depth), Vector3(cx, h / 2.0, front_z - depth / 2.0), facade)
	P.box(g, Vector3(w + 0.3, 0.35, depth + 0.3), Vector3(cx, h + 0.15, front_z - depth / 2.0), P.mat(col.darkened(0.35)))
	# bandeau de pierre au-dessus du rez-de-chaussée
	P.box(g, Vector3(w + 0.08, 0.18, 0.12), Vector3(cx, 1.9, front_z + 0.06), _deco_mat("pierre_claire"))
	var floors := int((h - 1.5) / 2.6)
	var ncols := maxi(1, int(w / 1.8))
	for f in floors:
		for c in ncols:
			var wx := cx - w / 2.0 + (c + 0.5) * w / ncols
			var wy := 2.4 + f * 2.6
			var wm := _win_mat(0.45)
			P.box(g, Vector3(0.8, 1.2, 0.06), Vector3(wx, wy, front_z + 0.02), wm)
			# une silhouette derrière certaines fenêtres allumées (elle passe de temps en temps)
			if wm != window_dark_mat and randf() < 0.18:
				window_people.append({"pos": Vector3(wx, wy, front_z + 0.055), "mat": wm})
			P.box(g, Vector3(1.0, 0.08, 0.14), Vector3(wx, wy - 0.66, front_z + 0.07), _deco_mat("pierre_claire"))
	P.box(g, Vector3(w * 0.7, 1.4, 0.06), Vector3(cx, 0.95, front_z + 0.03), window_lit_mat if randf() < 0.6 else window_dark_mat)
	# boutique au rez-de-chaussée : auvent rayé et enseigne
	if w > 4.0 and randf() < 0.7:
		_awning(Vector3(cx, 1.78, front_z), w * 0.72)
		if randf() < 0.6:
			_shop_sign(Vector3(cx, 1.5, front_z + 0.97))
	elif randf() < 0.35:
		_poster(Vector3(cx + randf_range(-w * 0.3, w * 0.3), 1.0, front_z + 0.035))
	# escalier de secours en fer sur les immeubles hauts
	if floors >= 3 and randf() < 0.55:
		_fire_escape(cx + randf_range(-w * 0.2, w * 0.2), front_z, floors)
	# toit : cheminées, château d'eau
	var roof := h + 0.325
	_art_snow_roof(g, Vector3(cx, roof, front_z - depth / 2.0), w, depth)
	var exterior := Node3D.new()
	exterior.position = Vector3(cx, 0, front_z)
	g.add_child(exterior)
	STREET_ART.lot_frame(exterior, w, h, depth, false)
	for i in randi_range(1, 2):
		var chx := cx + randf_range(-w * 0.4, w * 0.4)
		var chz := front_z - randf_range(2.0, 8.0)
		P.box(g, Vector3(0.6, 1.2, 0.6), Vector3(chx, roof + 0.6, chz), _deco_mat("brique_sombre"))
		if smoke_count < 7 and randf() < 0.35:
			_smoke(Vector3(chx, roof + 1.3, chz))
	if h > 9.0 and randf() < 0.45:
		_water_tower(Vector3(cx + randf_range(-w * 0.25, w * 0.25), roof, front_z - randf_range(4.0, 7.0)))
	roof_spots.append({"c": Vector3(cx, roof, front_z - depth / 2.0), "w": w, "d": depth, "front": front_z})


func _awning(p: Vector3, w: float) -> void:
	var pivot := Node3D.new()
	pivot.position = p + Vector3(0, 0, 0.5)
	pivot.rotation.x = 0.38
	level0.add_child(pivot)
	var cols := [[Color(0.6, 0.1, 0.08), Color(0.9, 0.86, 0.75)], [Color(0.1, 0.32, 0.18), Color(0.9, 0.86, 0.75)], [Color(0.12, 0.2, 0.45), Color(0.9, 0.86, 0.75)]]
	var pair: Array = cols[randi() % cols.size()]
	var n := int(w / 0.5)
	var a := P.mat(pair[0], 0.95)
	var b := P.mat(pair[1], 0.95)
	for i in n:
		P.box(pivot, Vector3(w / n, 0.04, 1.0), Vector3(-w / 2.0 + (i + 0.5) * w / n, 0, 0), a if i % 2 == 0 else b)
	P.box(pivot, Vector3(w, 0.22, 0.03), Vector3(0, -0.1, 0.5), a)
	street_awnings.append({"node": pivot, "pos": p, "w": w})


func _shop_sign(p: Vector3) -> void:
	var names := [["BARBIER", Color(0.4, 1.6, 2.4)], ["HÔTEL", Color(2.4, 1.4, 0.4)], ["PRÊTEUR SUR GAGES", Color(2.2, 2.0, 0.5)], ["DINER", Color(2.4, 0.4, 0.5)],
		["TAILLEUR", Color(0.6, 2.2, 0.8)], ["PHARMACIE", Color(0.4, 2.4, 1.2)], ["CIGARES", Color(2.4, 1.0, 0.3)], ["BILLARD", Color(1.2, 0.6, 2.4)],
		["BOUCHERIE", Color(2.4, 0.5, 0.4)], ["CINÉMA", Color(2.4, 2.0, 0.6)], ["DANCING", Color(2.2, 0.5, 1.8)], ["CAFÉ", Color(2.4, 1.6, 0.6)]]
	var e: Array = names[randi() % names.size()]
	var l := Label3D.new()
	l.text = e[0]
	l.font_size = 56
	l.pixel_size = 0.005
	l.position = p
	l.outline_size = 0
	level0.add_child(l)
	var sn := {"label": l, "col": e[1], "flick": randf() < 0.2}
	shop_neons.append(sn)
	street_signs.append(sn)


func _poster(p: Vector3) -> void:
	var ads := [["SODA KOLA\n5 ¢", Color(0.75, 0.15, 0.1)], ["CIGARES\nEL REY", Color(0.25, 0.2, 0.12)], ["VOTEZ\nMcGRATH", Color(0.15, 0.2, 0.45)],
		["BOXE\nSAMEDI 20 H", Color(0.7, 0.6, 0.2)], ["LESSIVE\nBLANCHOR", Color(0.2, 0.45, 0.6)], ["ON RECRUTE\nAUX ABATTOIRS", Color(0.4, 0.35, 0.3)]]
	var e: Array = ads[randi() % ads.size()]
	var pb := P.box(level0, Vector3(0.9, 1.25, 0.02), p, P.mat(e[1], 0.95))
	var l := Label3D.new()
	l.text = e[0]
	l.font_size = 40
	l.pixel_size = 0.005
	l.modulate = Color(0.95, 0.92, 0.82)
	l.outline_size = 4
	l.position = p + Vector3(0, 0, 0.02)
	level0.add_child(l)
	street_posters.append({"board": pb, "label": l})


func _fire_escape(x: float, front_z: float, floors: int) -> void:
	var m := _deco_mat("fer")
	var z := front_z + 0.45
	for f in range(1, floors):
		var y := 2.4 + f * 2.6 - 0.75
		P.box(level0, Vector3(2.2, 0.05, 0.8), Vector3(x, y, z), m)
		P.box(level0, Vector3(2.2, 0.04, 0.04), Vector3(x, y + 0.85, z + 0.4), m)
		for k in 5:
			P.box(level0, Vector3(0.03, 0.85, 0.03), Vector3(x - 1.05 + k * 0.525, y + 0.42, z + 0.4), m)
		if f < floors - 1:
			var st := P.box(level0, Vector3(3.16, 0.05, 0.5), Vector3(x, y + 1.3, z), m)
			st.rotation.z = 0.965
	# échelle repliée sous la première plateforme
	P.box(level0, Vector3(0.45, 1.3, 0.04), Vector3(x - 0.8, 2.4 + 2.6 - 0.75 - 0.7, z + 0.35), m)


func _water_tower(p: Vector3) -> void:
	var m := _deco_mat("fer")
	for dx in [-0.6, 0.6]:
		for dz in [-0.6, 0.6]:
			P.cyl(level0, 0.05, 1.6, p + Vector3(dx, 0.8, dz), m)
	P.box(level0, Vector3(1.6, 0.08, 1.6), p + Vector3(0, 1.6, 0), m)
	P.cyl(level0, 0.95, 1.8, p + Vector3(0, 2.55, 0), _deco_mat("bois_cuve"))
	for i in 3:
		P.cyl(level0, 0.97, 0.05, p + Vector3(0, 1.85 + i * 0.7, 0), m)
	P.cyl(level0, 1.0, 0.7, p + Vector3(0, 3.8, 0), m, 0.05)


func _smoke(p: Vector3, parent: Node3D = null) -> void:
	if parent == null:
		smoke_count += 1
	var pt := GPUParticles3D.new()
	pt.amount = 24
	pt.lifetime = 5.0
	pt.position = p
	smokes.append(pt)                         # plus épaisse en hiver (ambiance.gd)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.3, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0.25, 0.08, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 2.2))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, Color(0.55, 0.55, 0.55, 0.45))
	grad.set_color(1, Color(0.6, 0.6, 0.6, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	pt.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 0.8)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	var gt2 := GradientTexture2D.new()
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 1))
	g2.set_color(1, Color(1, 1, 1, 0))
	gt2.gradient = g2
	gt2.fill = GradientTexture2D.FILL_RADIAL
	gt2.fill_from = Vector2(0.5, 0.5)
	gt2.fill_to = Vector2(0.5, 0.0)
	qm.albedo_texture = gt2
	q.material = qm
	pt.draw_pass_1 = q
	var emitter_parent := parent if parent != null else level0
	emitter_parent.add_child(pt)


func _street_props() -> void:
	var g := level0
	var cx := D.CROSS_X
	var bz := D.BACK_Z
	var red := _deco_mat("rouge")
	# bouches d'incendie
	for hx in [-40.0, -27.0, -9.0, 10.0, 24.0, 38.0]:
		for hz in [1.55, 9.45]:
			if randf() < 0.6:
				P.cyl(g, 0.14, 0.55, Vector3(hx, 0.42, hz), red)
				P.sphere(g, 0.15, Vector3(hx, 0.7, hz), red, true)
				var nz := P.cyl(g, 0.06, 0.4, Vector3(hx, 0.5, hz), red)
				nz.rotation.z = PI / 2.0
	# plaques d'égout fumantes
	for mp in [Vector3(-34, 0.012, 5.0), Vector3(14, 0.012, 5.6), Vector3(cx, 0.014, -14.0), Vector3(-6, 0.012, bz)]:
		P.cyl(g, 0.45, 0.02, mp, P.metal(Color(0.15, 0.15, 0.15), 0.5))
		_steam(mp)
	# kiosque à journaux au coin de Maxwell Street
	var kp := Vector3(cx + 7.0, 0, 11.0)
	P.box(g, Vector3(1.8, 2.0, 1.2), kp + Vector3(0, 1.0, 0), P.tmat(Color(0.2, 0.32, 0.22), "planche", 1.0))
	P.box(g, Vector3(2.2, 0.08, 1.6), kp + Vector3(0, 2.05, 0.1), _deco_mat("fer"))
	P.box(g, Vector3(1.6, 0.5, 0.1), kp + Vector3(0, 1.1, -0.62), P.mat(Color(0.9, 0.88, 0.8)))
	var kl := P.label(g, "JOURNAUX · TRIBUNE · HERALD", kp + Vector3(0, 2.4, 0), 26, Color(0.95, 0.9, 0.7))
	kl.pixel_size = 0.008
	# boîte aux lettres
	P.box(g, Vector3(0.5, 0.9, 0.45), Vector3(cx + 5.0, 0.6, -0.2), P.mat(Color(0.12, 0.2, 0.4), 0.5))
	P.cyl(g, 0.25, 0.45, Vector3(cx + 5.0, 1.05, -0.2), P.mat(Color(0.12, 0.2, 0.4), 0.5))
	# poteaux télégraphiques et fils dans la ruelle
	var pole := P.tmat(Color(0.35, 0.26, 0.18), "planche", 1.0)
	var prev := Vector3.ZERO
	var first := true
	for px in range(-44, 48, 11):
		if absf(px - cx) < 4.0:
			continue
		var pp := Vector3(px, 0, bz - 4.6)
		P.cyl(g, 0.12, 8.0, pp + Vector3(0, 4.0, 0), pole)
		P.box(g, Vector3(0.1, 0.12, 1.8), pp + Vector3(0, 7.4, 0), pole)
		if not first:
			for wz in [-0.75, 0.75]:
				var a := prev + Vector3(0, 7.5, wz)
				var b := pp + Vector3(0, 7.5, wz)
				P.box(g, Vector3(b.x - a.x, 0.015, 0.015), (a + b) / 2.0 - Vector3(0, 0.25, 0), _deco_mat("fer"))
		prev = pp
		first = false


func _steam(p: Vector3) -> void:
	var pt := GPUParticles3D.new()
	pt.amount = 18
	pt.lifetime = 3.0
	pt.position = p
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 20.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 0.8
	pm.gravity = Vector3(0.1, 0.1, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.3
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.5))
	curve.add_point(Vector2(1, 2.5))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, Color(0.9, 0.9, 0.92, 0.35))
	grad.set_color(1, Color(0.9, 0.9, 0.92, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	pt.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	var gt2 := GradientTexture2D.new()
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 1))
	g2.set_color(1, Color(1, 1, 1, 0))
	gt2.gradient = g2
	gt2.fill = GradientTexture2D.FILL_RADIAL
	gt2.fill_from = Vector2(0.5, 0.5)
	gt2.fill_to = Vector2(0.5, 0.0)
	qm.albedo_texture = gt2
	q.material = qm
	pt.draw_pass_1 = q
	level0.add_child(pt)


# ------------------------------------------------------------------ l'impasse Kowalski
# en face du garage Kowalski, elle longe EU Export et s'arrête devant la planque aux voitures maquillées
const IMPASSE_Z := 36.3
const IMPASSE_END := 9.6


func _build_impasse(walk: Material) -> void:
	var g := level0
	var x0 := D.CROSS_X + 5.0
	# trottoir nord (le long d'EU Export), coupé devant la planque, et trottoir sud jusqu'au fond
	P.box(g, Vector3(-1.9 - x0, 0.2, 1.0), Vector3((x0 - 1.9) / 2.0, 0.05, IMPASSE_Z - 2.8), walk)
	P.box(g, Vector3(IMPASSE_END - x0, 0.2, 1.6), Vector3((x0 + IMPASSE_END) / 2.0, 0.05, IMPASSE_Z + 3.1), walk)
	# parvis bétonné devant la porte de la planque
	P.box(g, Vector3(10.2, 0.04, 2.3), Vector3(3.2, 0.0, 33.15), P.mat(Color(0.45, 0.44, 0.41), 0.95))
	# le cul-de-sac : un mur de briques, une barrière rayée, des poubelles et le panneau
	var brick := P.tmat(Color(0.42, 0.25, 0.19), "brique", 1.5)
	P.box(g, Vector3(0.4, 2.4, 7.8), Vector3(IMPASSE_END + 0.2, 1.2, IMPASSE_Z), brick)
	var red := P.mat(Color(0.75, 0.12, 0.1), 0.6)
	var white := P.mat(Color(0.9, 0.88, 0.82), 0.6)
	for k in 6:
		P.box(g, Vector3(0.12, 0.25, 0.7), Vector3(IMPASSE_END - 0.4, 0.85, IMPASSE_Z - 1.75 + k * 0.7), red if k % 2 == 0 else white)
	for pz in [IMPASSE_Z - 2.1, IMPASSE_Z + 2.1]:
		P.box(g, Vector3(0.12, 1.0, 0.12), Vector3(IMPASSE_END - 0.4, 0.5, pz), white)
	var can := P.metal(Color(0.4, 0.42, 0.4), 0.5)
	for cz in [IMPASSE_Z + 3.4, IMPASSE_Z + 3.4 - 0.75]:
		P.cyl(g, 0.3, 0.8, Vector3(IMPASSE_END - 0.8, 0.55, cz), can)
	var sgn := P.label(g, "IMPASSE KOWALSKI\nVOIE SANS ISSUE", Vector3(D.CROSS_X + 3.6, 2.6, IMPASSE_Z + 2.6), 26, Color(0.95, 0.92, 0.85))
	sgn.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sgn.pixel_size = 0.006
	P.box(g, Vector3(0.08, 2.7, 0.08), Vector3(D.CROSS_X + 3.6, 1.35, IMPASSE_Z + 2.7), P.mat(Color(0.1, 0.1, 0.1), 0.5))
	P.box(g, Vector3(1.9, 0.5, 0.05), Vector3(D.CROSS_X + 3.6, 2.6, IMPASSE_Z + 2.57), P.mat(Color(0.12, 0.25, 0.18), 0.6))
	_lamp(Vector3(-5.0, 0, IMPASSE_Z + 3.4))
	_lamp(Vector3(5.5, 0, IMPASSE_Z + 3.4))


# ------------------------------------------------------------------ le parc en face de la villa Bellavista
const LINK_X0 := -50.4                  # la rue qui relie Lakeside Avenue (les pavillons) à State Street, le long du parc
const LINK_X1 := -44.8
const PARK_X0 := -108.0
const PARK_X1 := -50.6                 # s'arrête avant les façades basses et le kiosque à journaux
const PARK_Z0 := 12.2
const PARK_Z1 := 36.0


func _build_park() -> void:
	# Lakeside Park : pelouse, haies, allées de gravier, un petit lac alimenté par un ruisseau,
	# un kiosque, des aires de pique-nique, des bancs et des réverbères
	var g := Node3D.new()
	g.name = "LakesidePark"
	level0.add_child(g)
	var lawn := NAT.grass(Color(0.22, 0.4, 0.17))
	var lawn2 := NAT.grass(Color(0.26, 0.45, 0.2))
	var gravel := NAT.gravel(Color(0.66, 0.6, 0.5))
	var hedge := P.mat(Color(0.13, 0.31, 0.14), 0.95)
	var stone := P.mat(Color(0.7, 0.66, 0.58), 0.85)
	var sand := P.mat(Color(0.6, 0.55, 0.42), 0.95)
	var water := NAT.water()
	var wood := P.mat(Color(0.45, 0.3, 0.18), 0.8)
	var wood_d := P.mat(Color(0.3, 0.19, 0.11), 0.8)
	var iron := P.mat(Color(0.06, 0.06, 0.07), 0.5)
	var cx0 := (PARK_X0 + PARK_X1) / 2.0
	var cz0 := (PARK_Z0 + PARK_Z1) / 2.0
	P.box(g, Vector3(PARK_X1 - PARK_X0, 0.06, PARK_Z1 - PARK_Z0), Vector3(cx0, 0.0, cz0), lawn)
	# quelques nuances dans l'herbe
	for pz in [[-98.0, 15.5, 7.0, 4.0], [-58.0, 29.0, 8.0, 5.0], [-70.0, 34.0, 10.0, 3.0]]:
		P.box(g, Vector3(pz[2], 0.065, pz[3]), Vector3(pz[0], 0.002, pz[1]), lawn2)
	# haies le long du trottoir (ouvertes à l'entrée, en face du portail de la villa) et sur les côtés
	P.box(g, Vector3(-68.6 - PARK_X0, 0.9, 0.7), Vector3((PARK_X0 - 68.6) / 2.0, 0.45, PARK_Z0 + 0.5), hedge)
	P.box(g, Vector3(PARK_X1 + 63.4, 0.9, 0.7), Vector3((PARK_X1 - 63.4) / 2.0, 0.45, PARK_Z0 + 0.5), hedge)
	P.box(g, Vector3(0.7, 0.9, PARK_Z1 - PARK_Z0), Vector3(PARK_X0 + 0.35, 0.45, cz0), hedge)
	P.box(g, Vector3(0.7, 0.9, PARK_Z1 - PARK_Z0), Vector3(PARK_X1 - 0.35, 0.45, cz0), hedge)
	# l'entrée : deux piliers de pierre, une arche en fer forgé et le nom du parc
	for ex in [-68.2, -63.8]:
		P.box(g, Vector3(0.8, 2.6, 0.8), Vector3(ex, 1.3, PARK_Z0 + 0.5), stone)
		P.sphere(g, 0.3, Vector3(ex, 2.85, PARK_Z0 + 0.5), stone)
	P.box(g, Vector3(4.4, 0.12, 0.1), Vector3(-66.0, 3.3, PARK_Z0 + 0.5), iron)
	for k in 9:
		var ax := -68.0 + k * 0.5
		var hh := 0.35 * sin(PI * k / 8.0)
		P.box(g, Vector3(0.06, 0.6 + hh, 0.06), Vector3(ax, 2.95 + hh / 2.0, PARK_Z0 + 0.5), iron)
	var sign_l := P.label(g, "LAKESIDE PARK", Vector3(-66.0, 3.6, PARK_Z0 + 0.6), 40, Color(0.95, 0.85, 0.55))
	sign_l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sign_l.pixel_size = 0.008
	# allées de gravier
	P.box(g, Vector3(2.4, 0.07, 8.6), Vector3(-66.0, 0.006, PARK_Z0 + 4.3), gravel)               # entrée → allée principale
	P.box(g, Vector3(52.0, 0.07, 2.0), Vector3(-78.0, 0.006, 20.0), gravel)                       # grande allée est-ouest
	P.box(g, Vector3(2.0, 0.07, 14.6), Vector3(-61.0, 0.006, 27.3), gravel)                       # vers le ruisseau et la passerelle
	P.box(g, Vector3(2.0, 0.07, 14.0), Vector3(-101.0, 0.006, 27.0), gravel)                      # vers le kiosque
	# le lac : rives de sable, eau sombre, nénuphars, un ponton et une barque
	var lake := [[-84.0, 28.6, 6.6], [-77.5, 30.2, 5.0], [-90.5, 29.4, 4.6], [-84.5, 32.5, 4.4]]
	for l in lake:
		P.cyl(g, float(l[2]) + 0.7, 0.08, Vector3(float(l[0]), 0.012, float(l[1])), sand)
	for l in lake:
		P.cyl(g, float(l[2]), 0.1, Vector3(float(l[0]), 0.03, float(l[1])), water)
	var pad := P.mat(Color(0.2, 0.45, 0.2), 0.8)
	for lp in [Vector3(-88.0, 0.085, 31.0), Vector3(-87.2, 0.085, 31.8), Vector3(-80.0, 0.085, 32.4), Vector3(-91.5, 0.085, 28.0)]:
		P.cyl(g, 0.35, 0.01, lp, pad)
	P.sphere(g, 0.08, Vector3(-87.2, 0.12, 31.8), P.mat(Color(0.95, 0.85, 0.9), 0.7))
	# ponton de bois depuis la grande allée
	P.box(g, Vector3(1.6, 0.12, 4.0), Vector3(-84.0, 0.2, 22.6), wood)
	for pz2 in [21.0, 22.6, 24.2]:
		for px2 in [-84.7, -83.3]:
			P.cyl(g, 0.08, 0.5, Vector3(px2, 0.05, pz2), wood_d)
	var boat := Node3D.new()
	boat.position = Vector3(-80.5, 0.1, 27.0)
	boat.rotation.y = 0.5
	g.add_child(boat)
	P.box(boat, Vector3(2.4, 0.3, 0.9), Vector3(0, 0.12, 0), wood)
	P.box(boat, Vector3(2.0, 0.08, 0.7), Vector3(0, 0.26, 0), wood_d)
	var oar := P.box(boat, Vector3(0.08, 0.05, 1.6), Vector3(0.2, 0.32, 0), wood_d)
	oar.rotation.y = 0.3
	# canards
	var duck := P.mat(Color(0.95, 0.94, 0.9), 0.8)
	var duck2 := P.mat(Color(0.42, 0.32, 0.22), 0.8)
	var beak := P.mat(Color(0.95, 0.6, 0.15), 0.6)
	for dk in [[Vector3(-86.5, 0.12, 27.0), 0.4, duck], [Vector3(-85.6, 0.12, 26.2), 0.9, duck2], [Vector3(-79.0, 0.12, 31.5), -1.2, duck2], [Vector3(-90.0, 0.12, 30.5), 2.2, duck]]:
		var d := Node3D.new()
		d.position = dk[0]
		d.rotation.y = dk[1]
		g.add_child(d)
		var b := P.sphere(d, 0.16, Vector3.ZERO, dk[2])
		b.scale = Vector3(1.5, 0.8, 1.0)
		P.sphere(d, 0.09, Vector3(0.18, 0.14, 0), dk[2])
		P.box(d, Vector3(0.09, 0.03, 0.05), Vector3(0.28, 0.13, 0), beak)
	# le ruisseau qui descend vers le lac, et sa passerelle
	var brook := [Vector2(-51.6, 33.0), Vector2(-54.0, 31.4), Vector2(-59.0, 32.6), Vector2(-64.0, 31.0), Vector2(-69.0, 31.8), Vector2(-73.5, 30.4)]
	for i in brook.size() - 1:
		var a2: Vector2 = brook[i]
		var b2: Vector2 = brook[i + 1]
		var mid := (a2 + b2) / 2.0
		var L := a2.distance_to(b2) + 0.8
		var ang := -atan2(b2.y - a2.y, b2.x - a2.x)
		var bank := P.box(g, Vector3(L, 0.08, 2.0), Vector3(mid.x, 0.012, mid.y), sand)
		bank.rotation.y = ang
		var flow := P.box(g, Vector3(L, 0.1, 1.3), Vector3(mid.x, 0.03, mid.y), water)
		flow.rotation.y = ang
	for rk in [Vector3(-52.0, 0.1, 33.9), Vector3(-52.6, 0.12, 32.1), Vector3(-55.0, 0.08, 32.4), Vector3(-66.0, 0.08, 30.2)]:
		var rock := P.sphere(g, 0.35, rk, stone)
		rock.scale = Vector3(1.3, 0.6, 1.0)
	# passerelle en bois, en dos d'âne, avec garde-corps
	var br := Node3D.new()
	br.position = Vector3(-61.0, 0, 32.0)
	g.add_child(br)
	for k2 in 5:
		var bz2 := -1.6 + k2 * 0.8
		P.box(br, Vector3(1.8, 0.1, 0.82), Vector3(0, 0.2 + 0.25 * cos(bz2 / 1.6 * PI / 2.0), bz2), wood)
	for sx in [-0.85, 0.85]:
		P.box(br, Vector3(0.08, 0.08, 3.4), Vector3(sx, 1.15, 0), wood_d)
		for pz3 in [-1.6, 0.0, 1.6]:
			P.box(br, Vector3(0.08, 0.9, 0.08), Vector3(sx, 0.75, pz3), wood_d)
	# le kiosque à musique, à l'ouest du lac
	var ks := Node3D.new()
	ks.position = Vector3(-101.0, 0, 31.5)
	g.add_child(ks)
	P.cyl(ks, 3.0, 0.6, Vector3(0, 0.3, 0), stone)
	for k3 in 8:
		var th := k3 * TAU / 8.0
		P.cyl(ks, 0.1, 2.6, Vector3(cos(th) * 2.6, 1.9, sin(th) * 2.6), P.mat(Color(0.94, 0.93, 0.9), 0.6))
	P.cyl(ks, 3.3, 0.15, Vector3(0, 3.25, 0), P.mat(Color(0.94, 0.93, 0.9), 0.6))
	P.cyl(ks, 3.2, 1.3, Vector3(0, 3.95, 0), P.mat(Color(0.3, 0.5, 0.45), 0.6), 0.15)
	P.sphere(ks, 0.15, Vector3(0, 4.7, 0), P.metal(Color(0.85, 0.7, 0.3), 0.3))
	# aires de pique-nique : table, deux bancs, et parfois une nappe à carreaux et un panier
	var cloth := P.mat(Color(0.75, 0.15, 0.12), 0.9)
	var spots := [[Vector3(-100.0, 0, 16.0), 0.2, true], [Vector3(-93.0, 0, 16.5), -0.3, false], [Vector3(-73.0, 0, 15.8), 0.1, true], [Vector3(-57.5, 0, 15.6), -0.15, false], [Vector3(-55.0, 0, 27.5), 0.4, true], [Vector3(-94.0, 0, 23.5), 1.4, false]]
	for s in spots:
		var pt := Node3D.new()
		pt.position = s[0]
		pt.rotation.y = s[1]
		g.add_child(pt)
		P.box(pt, Vector3(2.0, 0.08, 0.9), Vector3(0, 0.78, 0), wood)
		for lx in [-0.8, 0.8]:
			P.box(pt, Vector3(0.08, 0.76, 0.8), Vector3(lx, 0.38, 0), wood_d)
		for bz3 in [-0.8, 0.8]:
			P.box(pt, Vector3(2.0, 0.06, 0.3), Vector3(0, 0.45, bz3), wood)
			for lx2 in [-0.8, 0.8]:
				P.box(pt, Vector3(0.06, 0.45, 0.06), Vector3(lx2, 0.22, bz3), wood_d)
		if bool(s[2]):
			P.box(pt, Vector3(1.4, 0.01, 0.75), Vector3(0, 0.83, 0), cloth)
			P.box(pt, Vector3(0.4, 0.25, 0.28), Vector3(0.4, 0.96, 0), P.mat(Color(0.7, 0.55, 0.3), 0.9))
	# bancs le long de la grande allée, face au lac
	for bx in [-96.0, -88.0, -79.0, -71.0]:
		var bn := Node3D.new()
		bn.position = Vector3(bx, 0, 21.4)
		bn.rotation.y = PI
		g.add_child(bn)
		P.box(bn, Vector3(1.8, 0.06, 0.45), Vector3(0, 0.45, 0), wood)
		P.box(bn, Vector3(1.8, 0.4, 0.06), Vector3(0, 0.75, -0.22), wood)
		for lx3 in [-0.8, 0.8]:
			P.box(bn, Vector3(0.06, 0.45, 0.45), Vector3(lx3, 0.22, 0), iron)
	# les arbres : chênes, ormes, saules pleureurs au bord de l'eau, quelques sapins
	var bark := P.mat(Color(0.3, 0.22, 0.15), 0.95)
	# feuillage low-poly à facettes, qui ondule au vent et roussit en automne (nature.gd)
	var leaves := [Color(0.16, 0.36, 0.14), Color(0.2, 0.42, 0.16), Color(0.25, 0.4, 0.13), Color(0.14, 0.32, 0.12)]
	var willow := Color(0.38, 0.52, 0.2)
	var fir := Color(0.1, 0.26, 0.15)
	var trees := [[-105.0, 14.5, 0], [-104.5, 22.0, 0], [-106.0, 34.0, 3], [-97.0, 34.5, 0], [-91.5, 14.6, 0], [-81.0, 16.0, 0], [-77.0, 14.5, 3],
		[-60.0, 14.3, 0], [-54.5, 16.6, 0], [-54.0, 23.0, 3], [-55.0, 21.8, 0], [-71.5, 26.5, 0], [-68.5, 35.0, 0], [-56.5, 35.0, 3], [-77.0, 35.2, 0],
		[-74.5, 25.5, 1], [-92.5, 24.8, 1], [-95.5, 33.0, 1], [-73.0, 33.8, 1], [-107.0, 27.0, 3], [-86.0, 15.0, 0], [-63.0, 20.0 + 15.0, 0]]
	for tr in trees:
		var tp := Vector3(float(tr[0]), 0, float(tr[1]))
		var kind: int = tr[2]
		var s2 := 0.85 + fmod(absf(tp.x * 7.3 + tp.z * 3.1), 0.4)
		if kind == 3:
			P.cyl(g, 0.18, 1.0, tp + Vector3(0, 0.5, 0), bark)
			for f in 4:
				NAT.cone(g, (1.7 - f * 0.38) * s2, 1.4 * s2, tp + Vector3(0, (1.2 + f * 0.85) * s2, 0), fir.lightened(f * 0.04))
		elif kind == 1:
			P.cyl(g, 0.22, 2.6 * s2, tp + Vector3(0, 1.3 * s2, 0), bark, 0.16)
			var crown := NAT.leaf(g, 2.0 * s2, tp + Vector3(0, 2.8 * s2, 0), willow)
			crown.scale = Vector3(1.0, 0.8, 1.0)
			var skirt := P.cyl(g, 2.1 * s2, 2.0 * s2, tp + Vector3(0, 1.6 * s2, 0), null, 1.4 * s2)
			(skirt.mesh as CylinderMesh).radial_segments = 9
			skirt.material_override = NAT.foliage(false)
			skirt.set_instance_shader_parameter("tint", willow.darkened(0.08))
		else:
			P.cyl(g, 0.25, 2.4 * s2, tp + Vector3(0, 1.2 * s2, 0), bark, 0.18)
			var lc: Color = leaves[int(absf(tp.x + tp.z)) % leaves.size()]
			NAT.leaf(g, 1.7 * s2, tp + Vector3(0, 3.3 * s2, 0), lc)
			NAT.leaf(g, 1.2 * s2, tp + Vector3(0.9 * s2, 2.8 * s2, 0.4 * s2), lc.lightened(0.06))
			NAT.leaf(g, 1.1 * s2, tp + Vector3(-0.7 * s2, 3.0 * s2, -0.6 * s2), lc.darkened(0.06))
			NAT.leaf(g, 0.9 * s2, tp + Vector3(0.1 * s2, 4.3 * s2, 0.2 * s2), lc.lightened(0.1))
	# parterres de fleurs autour de l'entrée
	var flowers := [P.mat(Color(0.85, 0.2, 0.25), 0.8), P.mat(Color(0.95, 0.8, 0.25), 0.8), P.mat(Color(0.9, 0.9, 0.95), 0.8)]
	for fb in [-70.0, -62.0]:
		P.box(g, Vector3(3.0, 0.15, 1.4), Vector3(fb, 0.07, PARK_Z0 + 2.2), P.mat(Color(0.3, 0.2, 0.14), 0.95))
		for fi in 10:
			P.sphere(g, 0.14, Vector3(fb - 1.3 + fi * 0.29, 0.2, PARK_Z0 + 1.9 + (fi % 2) * 0.6), flowers[fi % 3])
	_park_extras(g, gravel, stone, hedge, water, flowers)
	# des lucioles au-dessus du lac, les nuits d'été
	fireflies = CPUParticles3D.new()
	fireflies.position = Vector3(-84.0, 1.3, 29.0)
	fireflies.amount = 40
	fireflies.lifetime = 5.0
	fireflies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fireflies.emission_box_extents = Vector3(13.0, 0.8, 7.0)
	fireflies.gravity = Vector3.ZERO
	fireflies.direction = Vector3(0, 1, 0)
	fireflies.spread = 180.0
	fireflies.initial_velocity_min = 0.1
	fireflies.initial_velocity_max = 0.35
	var fm := SphereMesh.new()
	fm.radius = 0.06
	fm.height = 0.12
	fm.radial_segments = 6
	fm.rings = 3
	fireflies.mesh = fm
	fireflies.material_override = P.emissive(Color(0.85, 1.0, 0.4), 4.0)
	fireflies.emitting = false
	g.add_child(fireflies)
	# réverbères le long des allées
	for lp2 in [Vector3(-67.6, 0, 16.0), Vector3(-100.0, 0, 18.8), Vector3(-90.0, 0, 18.8), Vector3(-78.0, 0, 18.8), Vector3(-58.0, 0, 18.8),
			Vector3(-62.4, 0, 27.0), Vector3(-99.6, 0, 26.0)]:
		_lamp(lp2)


# ------------------------------------------------------------------ au-delà de la villa : la ville continue
var fireflies: CPUParticles3D


func _park_extras(g: Node3D, gravel: Material, stone: Material, hedge: Material, water: Material, flowers: Array) -> void:
	# le parc embelli : bandes de tonte, bordures d'allées, fontaine au carrefour, massifs fleuris,
	# roseaux et pierres au bord du lac, arbres en fleurs, poubelles et une statue
	var stripe := NAT.grass(Color(0.25, 0.44, 0.19))
	for k in 12:
		if k % 2 == 0:
			P.box(g, Vector3(PARK_X1 - PARK_X0 - 1.4, 0.062, 1.9), Vector3((PARK_X0 + PARK_X1) / 2.0, 0.0, PARK_Z0 + 1.2 + k * 1.98), stripe)
	# bordures de pierre le long de la grande allée et de l'allée d'entrée
	var edge := P.mat(Color(0.78, 0.75, 0.68), 0.9)
	for ez in [18.95, 21.05]:
		P.box(g, Vector3(52.0, 0.1, 0.12), Vector3(-78.0, 0.05, ez), edge)
	for ex in [-67.25, -64.75]:
		P.box(g, Vector3(0.12, 0.1, 6.6), Vector3(ex, 0.05, PARK_Z0 + 3.3), edge)
	# la fontaine au carrefour de l'entrée et de la grande allée
	var fc := Vector3(-66.0, 0, 20.0)
	P.cyl(g, 2.2, 0.5, fc + Vector3(0, 0.25, 0), stone)
	P.cyl(g, 1.9, 0.08, fc + Vector3(0, 0.48, 0), water)
	P.cyl(g, 0.3, 1.3, fc + Vector3(0, 0.9, 0), stone)
	P.cyl(g, 0.8, 0.18, fc + Vector3(0, 1.55, 0), stone, 0.5)
	var jet := P.mat(Color(0.75, 0.88, 0.95, 0.55), 0.1)
	jet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	P.cyl(g, 0.05, 1.0, fc + Vector3(0, 2.1, 0), jet, 0.02)
	P.sphere(g, 0.35, fc + Vector3(0, 2.6, 0), jet)
	# massifs fleuris ronds le long de la grande allée
	var soil := P.mat(Color(0.3, 0.2, 0.14), 0.95)
	for bcz in [Vector3(-96.5, 0, 17.6), Vector3(-62.0, 0, 16.8), Vector3(-70.0, 0, 22.8)]:
		var bc: Vector3 = bcz
		P.cyl(g, 1.3, 0.14, bc + Vector3(0, 0.07, 0), soil)
		P.cyl(g, 1.38, 0.12, bc + Vector3(0, 0.06, 0), edge, 1.38)
		for fi in 14:
			var a := fi * TAU / 14.0
			var rr := 0.45 + 0.5 * float(fi % 2)
			P.sphere(g, 0.16, bc + Vector3(cos(a) * rr, 0.24, sin(a) * rr), flowers[fi % flowers.size()])
		P.sphere(g, 0.35, bc + Vector3(0, 0.35, 0), hedge)
	# roseaux et pierres sur les rives du lac
	var reed := P.mat(Color(0.42, 0.5, 0.22), 0.9)
	var cat := P.mat(Color(0.35, 0.22, 0.12), 0.9)
	for rp in [Vector3(-91.0, 0, 33.0), Vector3(-94.3, 0, 30.0), Vector3(-88.0, 0, 35.2), Vector3(-80.5, 0, 34.6), Vector3(-73.4, 0, 28.6)]:
		for k2 in 7:
			var o := Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
			var hh := randf_range(0.7, 1.2)
			P.cyl(g, 0.025, hh, rp + o + Vector3(0, hh / 2.0, 0), reed)
			if k2 % 3 == 0:
				P.cyl(g, 0.05, 0.18, rp + o + Vector3(0, hh, 0), cat)
	for sp in [Vector3(-77.2, 0.08, 25.6), Vector3(-90.8, 0.08, 25.4), Vector3(-95.0, 0.08, 28.0), Vector3(-82.0, 0.08, 35.8)]:
		var st := P.sphere(g, 0.45, sp, stone)
		st.scale = Vector3(1.4, 0.55, 1.0)
	# deux cerisiers en fleurs et un bouleau
	var bark := P.mat(Color(0.32, 0.22, 0.16), 0.95)
	var pink := P.mat(Color(0.95, 0.72, 0.8), 0.9)
	for cp in [Vector3(-97.5, 0, 24.5), Vector3(-58.5, 0, 23.5)]:
		P.cyl(g, 0.2, 2.0, cp + Vector3(0, 1.0, 0), bark, 0.14)
		NAT.leaf(g, 1.5, cp + Vector3(0, 2.9, 0), Color(0.95, 0.72, 0.8))
		NAT.leaf(g, 1.0, cp + Vector3(0.9, 2.5, 0.3), Color(0.98, 0.8, 0.86))
		NAT.leaf(g, 0.9, cp + Vector3(-0.7, 2.6, -0.5), Color(0.92, 0.66, 0.76))
	var birch := Vector3(-57.0, 0, 29.5)
	P.cyl(g, 0.14, 4.0, birch + Vector3(0, 2.0, 0), P.mat(Color(0.92, 0.9, 0.86), 0.8), 0.09)
	NAT.leaf(g, 1.2, birch + Vector3(0, 4.2, 0), Color(0.5, 0.65, 0.25))
	NAT.leaf(g, 0.8, birch + Vector3(0.4, 3.4, 0.2), Color(0.55, 0.68, 0.28))
	# une statue sur son socle, face à l'entrée
	var sc := Vector3(-66.0, 0, 26.6)
	P.box(g, Vector3(1.4, 1.4, 1.4), sc + Vector3(0, 0.7, 0), stone)
	var bronze := P.metal(Color(0.32, 0.38, 0.3), 0.5)
	P.cyl(g, 0.28, 1.2, sc + Vector3(0, 2.0, 0), bronze, 0.22)
	P.sphere(g, 0.2, sc + Vector3(0, 2.8, 0), bronze)
	var arm := P.box(g, Vector3(0.12, 0.12, 0.8), sc + Vector3(0.25, 2.5, -0.25), bronze)
	arm.rotation.x = 0.8
	# poubelles à côté des bancs
	for bin in [Vector3(-92.0, 0, 21.6), Vector3(-75.0, 0, 21.6)]:
		P.cyl(g, 0.25, 0.75, bin + Vector3(0, 0.38, 0), P.metal(Color(0.15, 0.25, 0.18), 0.6))


func _build_outskirts(cols: Array) -> void:
	# plus de vide autour de la villa et du parc : un sol partout, State Street qui file vers l'ouest,
	# des immeubles des deux côtés, une avenue et des maisons au sud du parc, un bois derrière la villa
	var g := Node3D.new()
	g.name = "Outskirts"
	level0.add_child(g)
	var far := -230.0
	var ground := NAT.grass(Color(0.25, 0.33, 0.2), false)
	P.box(g, Vector3(460.0, 0.1, 320.0), Vector3(-80.0, -0.17, 0.0), ground)
	var road := road_mat
	var walk := walk_mat
	var yellow := P.mat(Color(0.75, 0.68, 0.45))
	# State Street prolongée hors champ
	P.box(g, Vector3(WEST_END - far, 0.1, 13.0), Vector3((far + WEST_END) / 2.0, -0.06, 5.5), road)
	for wz in [0.4, 10.6]:
		P.box(g, Vector3(WEST_END - far, 0.2, 3.0), Vector3((far + WEST_END) / 2.0, 0.05, wz), walk)
	for mx in range(int(far) + 2, int(WEST_END), 6):
		P.box(g, Vector3(2.5, 0.02, 0.15), Vector3(mx, 0.01, 7.4), yellow)
	# côté nord : des immeubles de rapport, de la villa jusqu'au bout de la rue
	_fill_buildings([[far, -117.5]], -1.2, 7.0, 14.0, Vector2(0.0, 0.0), cols)   # puis le cimetière de Mount Carmel (x −117 à −95,5, cimetiere.gd)
	# côté sud, à l'ouest du parc : des maisons de brique tournées vers la rue
	_pavilions(g, far, PARK_X0 - 0.6, 12.2, 1931)
	# Lakeside Avenue au sud du parc, et ses maisons de grès brun face aux arbres
	var az := PARK_Z1 + 4.4
	P.box(g, Vector3(PARK_X1 + 3.0 - far, 0.1, 6.0), Vector3((far + PARK_X1 + 3.0) / 2.0, -0.06, az), road)
	# trottoirs de l'avenue : côté parc jusqu'à la rue de liaison ; côté pavillons, jusqu'au carrefour
	P.box(g, Vector3(LINK_X0 - far, 0.2, 1.6), Vector3((far + LINK_X0) / 2.0, 0.05, az - 3.8), walk)
	P.box(g, Vector3(LINK_X0 - far, 0.2, 1.6), Vector3((far + LINK_X0) / 2.0, 0.05, az + 3.8), walk)
	_pavilions(g, far, PARK_X1 + 2.0, az + 4.6, 1946)
	_build_link_road(g, az)
	var hedge := P.mat(Color(0.13, 0.31, 0.14), 0.95)
	P.box(g, Vector3(PARK_X1 - PARK_X0, 0.9, 0.7), Vector3((PARK_X0 + PARK_X1) / 2.0, 0.45, PARK_Z1 - 0.35), hedge)
	# un bois derrière la villa et au bout de la ruelle
	var bark := P.mat(Color(0.3, 0.22, 0.15), 0.95)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1937
	for i in 110:
		# le bois entoure le domaine de la villa : au nord, au-delà du grand mur, et à l'ouest
		var tx := rng.randf_range(-128.0, -40.0)
		var tz := rng.randf_range(-100.0, -46.0)
		if tx > -120.0 and tz > -82.0:
			continue                         # pas dans le domaine
		if tx > -46.0 and tz > -84.0:
			continue
		var s := rng.randf_range(0.9, 1.4)
		var gc: Color = [Color(0.15, 0.34, 0.14), Color(0.19, 0.4, 0.15), Color(0.12, 0.3, 0.13)][i % 3]
		var tp := Vector3(tx, 0, tz)
		if i % 4 == 0:
			P.cyl(g, 0.2, 1.0, tp + Vector3(0, 0.5, 0), bark)
			for f in 3:
				NAT.cone(g, (1.7 - f * 0.48) * s, 1.7 * s, tp + Vector3(0, (1.4 + f * 1.05) * s, 0), Color(0.1, 0.26, 0.15).lightened(f * 0.04))
		else:
			P.cyl(g, 0.26, 2.6 * s, tp + Vector3(0, 1.3 * s, 0), bark, 0.18)
			NAT.leaf(g, 1.9 * s, tp + Vector3(0, 3.5 * s, 0), gc)
			NAT.leaf(g, 1.3 * s, tp + Vector3(1.0 * s, 3.0 * s, 0.5 * s), gc.lightened(0.06))
	# derrière le bois, au nord-ouest : d'autres immeubles, pour fermer l'horizon
	_bg_row(g, far, -120.0, -14.0, 1.0, cols, 8.0, 18.0, 30.0)


func _build_link_road(g: Node3D, az: float) -> void:
	# entre le parc et la tonnellerie : une rue qui descend de State Street jusqu'à Lakeside Avenue (carrefour en T)
	var walk := walk_mat
	var road := road_mat
	var yellow := P.mat(Color(0.75, 0.68, 0.45))
	var z0 := 12.1                    # bord du trottoir sud de State Street
	var z1 := az + 3.0                # bord sud de Lakeside Avenue
	var cxr := (LINK_X0 + LINK_X1) / 2.0
	P.box(g, Vector3(LINK_X1 - LINK_X0, 0.1, z1 - z0), Vector3(cxr, -0.055, (z0 + z1) / 2.0), road)
	# trottoir est, le long de la tonnellerie puis du jardinet, jusqu'au trottoir sud de l'avenue
	var ex := LINK_X1 + 0.65
	P.box(g, Vector3(1.3, 0.2, 45.0 - z0), Vector3(ex, 0.05, (z0 + 45.0) / 2.0), walk)
	# le trottoir sud de l'avenue passe devant le carrefour
	P.box(g, Vector3(LINK_X1 - LINK_X0, 0.2, 1.6), Vector3(cxr, 0.05, az + 3.8), walk)
	# entre la rue, la concession Hudson et le garage Kowalski : jardinet, ou parking des voitures importées (recel_garage.gd)
	# marquage au milieu de la rue, passage piéton au débouché sur State Street
	var zz := z0 + 3.0
	while zz < az - 4.0:
		P.box(g, Vector3(0.15, 0.02, 2.0), Vector3(cxr, 0.0, zz), yellow)
		zz += 5.0
	var zebra := P.mat(Color(0.8, 0.78, 0.72), 0.4)
	for i in 6:
		P.box(g, Vector3(0.5, 0.02, 2.2), Vector3(LINK_X0 + 0.4 + i * 0.95, 0.0, z0 + 1.4), zebra)
	# réverbères sur le trottoir est, et la plaque de rue au coin
	for lz in [z0 + 9.0, z0 + 17.0, az - 5.0]:
		_lamp(Vector3(ex, 0.15, lz))
	var pole := P.mat(Color(0.12, 0.12, 0.12), 0.5)
	P.cyl(g, 0.05, 2.6, Vector3(LINK_X0 - 0.3, 1.45, z0 - 0.6), pole)
	var sg := P.label(g, "LAKESIDE AVE", Vector3(LINK_X0 - 0.3, 2.65, z0 - 0.6), 26, Color(0.95, 0.95, 0.9))
	sg.pixel_size = 0.006


func _pavilions(g: Node3D, x0: float, x1: float, front_z: float, seed_v: int) -> void:
	# une rangée de pavillons de banlieue tournés vers le nord (la rue ou le parc) :
	# bardage clair, toit à deux pans, porche à colonnes, pelouse, barrière blanche, allée, parfois une voiture
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var sidings := [Color(0.93, 0.91, 0.85), Color(0.86, 0.9, 0.93), Color(0.88, 0.93, 0.85), Color(0.95, 0.9, 0.72), Color(0.92, 0.84, 0.8), Color(0.8, 0.84, 0.88)]
	var roofs := [Color(0.42, 0.18, 0.15), Color(0.3, 0.32, 0.35), Color(0.2, 0.3, 0.24), Color(0.36, 0.26, 0.2)]
	var white := P.mat(Color(0.95, 0.94, 0.9), 0.7)
	var lawn := NAT.grass(Color(0.3, 0.5, 0.22))
	var path_m := P.mat(Color(0.7, 0.67, 0.6), 0.9)
	var hedge := P.mat(Color(0.15, 0.34, 0.15), 0.95)
	var flowers := [P.mat(Color(0.9, 0.25, 0.3), 0.8), P.mat(Color(0.98, 0.85, 0.3), 0.8), P.mat(Color(0.7, 0.4, 0.85), 0.8), P.mat(Color(0.98, 0.98, 0.98), 0.8)]
	var x := x0
	while x1 - x > 7.0:
		var lot := minf(rng.randf_range(9.0, 11.5), x1 - x)
		var cx := x + lot / 2.0
		var n := Node3D.new()
		n.position = Vector3(cx, 0, front_z)
		n.rotation.y = PI                              # façade vers le nord (−z)
		g.add_child(n)
		# terrain : pelouse, barrière blanche, allée
		P.box(n, Vector3(lot - 0.2, 0.05, 14.0), Vector3(0, 0.0, -7.0), lawn)
		for k in int(lot / 0.5):
			if absf(-lot / 2.0 + 0.25 + k * 0.5 + 1.2) < 0.7:
				continue                               # le portillon
			P.box(n, Vector3(0.08, 0.7, 0.05), Vector3(-lot / 2.0 + 0.25 + k * 0.5, 0.35, -0.3), white)
		P.box(n, Vector3(lot - 0.2, 0.06, 0.05), Vector3(0, 0.55, -0.3), white)
		P.box(n, Vector3(1.0, 0.03, 4.2), Vector3(-1.2, 0.04, -2.4), path_m)
		# la maison
		var w := rng.randf_range(6.0, minf(7.5, lot - 2.5))
		var d := rng.randf_range(5.5, 6.5)
		var h := rng.randf_range(2.8, 3.4) * (1.6 if rng.randf() < 0.35 else 1.0)
		var hz := -4.5 - d / 2.0
		var siding: Color = sidings[rng.randi() % sidings.size()]
		var roof_c: Color = roofs[rng.randi() % roofs.size()]
		P.box(n, Vector3(w, 0.5, d), Vector3(0, 0.25, hz), P.mat(Color(0.5, 0.47, 0.43), 0.9))
		P.box(n, Vector3(w, h, d), Vector3(0, 0.5 + h / 2.0, hz), P.mat(siding, 0.85))
		# bardage : fines lignes horizontales sur la façade
		for k2 in int(h / 0.35):
			P.box(n, Vector3(w + 0.02, 0.03, 0.02), Vector3(0, 0.7 + k2 * 0.35, hz + d / 2.0 + 0.01), P.mat(siding.darkened(0.12), 0.85))
		# toit à deux pans (faîtage parallèle à la rue)
		var pitch := 0.62
		var half := d / 2.0 + 0.4
		var slope := half / cos(pitch)
		var rtop := 0.5 + h
		var rm := P.mat(roof_c, 0.8)
		for side in [-1.0, 1.0]:
			var r := P.box(n, Vector3(w + 0.7, 0.16, slope), Vector3(0, rtop + sin(pitch) * slope / 2.0, hz + side * half / 2.0), rm)
			r.rotation.x = side * pitch
			# la neige sur le toit, visible seulement quand il neige
			var sn := P.box(n, Vector3(w + 0.6, 0.05, slope - 0.1), Vector3(0, rtop + sin(pitch) * slope / 2.0 + 0.11, hz + side * half / 2.0), _deco_mat("neige_toit"))
			sn.rotation.x = side * pitch
			sn.add_to_group("state_street_roof_snow")
			sn.visible = weather == "neige"
		# pignons triangulaires (approchés par des marches)
		for gx in [-w / 2.0 + 0.01, w / 2.0 - 0.01]:
			for st in 4:
				var gw := d * (1.0 - (st + 0.5) / 4.0)
				P.box(n, Vector3(0.05, sin(pitch) * half / 4.0, gw), Vector3(gx, rtop + (st + 0.5) * sin(pitch) * half / 4.0, hz), P.mat(siding, 0.85))
		# cheminée de brique
		P.box(n, Vector3(0.6, 1.6, 0.6), Vector3(w / 2.0 - 1.0, rtop + 0.8, hz - 0.8), P.tmat(Color(0.5, 0.28, 0.2), "brique", 1.0))
		# porche : dalle, colonnes, petit toit, porte et fenêtres
		var fz := hz + d / 2.0
		P.box(n, Vector3(2.8, 0.45, 1.6), Vector3(-1.2, 0.22, fz + 0.8), white)
		for px in [-2.4, 0.0]:
			P.box(n, Vector3(0.14, 2.1, 0.14), Vector3(px, 1.5, fz + 1.45), white)
		P.box(n, Vector3(3.0, 0.14, 1.8), Vector3(-1.2, 2.6, fz + 0.85), rm)
		P.box(n, Vector3(0.9, 1.9, 0.05), Vector3(-1.2, 1.45, fz + 0.03), P.mat(Color(0.35, 0.18, 0.12) if rng.randf() < 0.5 else Color(0.15, 0.25, 0.4), 0.7))
		for wx in [-w / 2.0 + 0.9, w / 2.0 - 1.4, 0.9]:
			if wx > w / 2.0 - 0.8 or wx < -w / 2.0 + 0.6:
				continue
			P.box(n, Vector3(1.0, 1.2, 0.05), Vector3(wx, 1.9, fz + 0.03), window_lit_mat if rng.randf() < 0.45 else window_dark_mat)
			P.box(n, Vector3(0.3, 1.2, 0.04), Vector3(wx - 0.68, 1.9, fz + 0.04), P.mat(roof_c.darkened(0.1), 0.8))
			P.box(n, Vector3(0.3, 1.2, 0.04), Vector3(wx + 0.68, 1.9, fz + 0.04), P.mat(roof_c.darkened(0.1), 0.8))
		if h > 3.6:
			for wx2 in [-w / 4.0, w / 4.0]:
				P.box(n, Vector3(0.9, 1.0, 0.05), Vector3(wx2, 0.5 + h * 0.72, fz + 0.03), window_lit_mat if rng.randf() < 0.4 else window_dark_mat)
		# massifs et haie basse devant la maison, boîte aux lettres
		for fx in range(3):
			var bx := w / 2.0 - 0.6 - fx * 0.9
			if absf(bx + 1.2) < 1.5:
				continue
			P.sphere(n, 0.4, Vector3(bx, 0.35, fz + 0.45), hedge)
			P.sphere(n, 0.12, Vector3(bx + 0.15, 0.7, fz + 0.6), flowers[rng.randi() % flowers.size()])
		P.box(n, Vector3(0.06, 1.0, 0.06), Vector3(1.8 - lot / 2.0 + 0.4, 0.5, -0.1), white)
		P.box(n, Vector3(0.25, 0.22, 0.4), Vector3(1.8 - lot / 2.0 + 0.4, 1.1, -0.1), P.mat(Color(0.2, 0.25, 0.35), 0.6))
		# allée de garage et, parfois, la voiture de la famille
		if lot - w > 3.4:
			var dx := w / 2.0 + (lot / 2.0 - w / 2.0) / 2.0
			P.box(n, Vector3(2.4, 0.03, 9.0), Vector3(dx, 0.04, -4.6), path_m)
			if rng.randf() < 0.55:
				P.sedan(n, Vector3(dx, 0, -4.4), sidings[rng.randi() % sidings.size()].darkened(0.45), PI / 2.0)
		# un arbre au fond ou sur le côté
		if rng.randf() < 0.6:
			var tp := Vector3(rng.randf_range(-lot / 2.0 + 1.0, lot / 2.0 - 1.0), 0, -12.0)
			P.cyl(n, 0.22, 2.4, tp + Vector3(0, 1.2, 0), P.mat(Color(0.3, 0.22, 0.15), 0.95))
			NAT.leaf(n, 1.7, tp + Vector3(0, 3.4, 0), Color(0.18, 0.38, 0.15))
			NAT.leaf(n, 1.1, tp + Vector3(0.8, 2.9, 0.3), Color(0.2, 0.42, 0.16))
		x += lot


func _bg_row(g: Node3D, x0: float, x1: float, front_z: float, face: float, cols: Array, hmin: float, hmax: float, depth := 10.0) -> void:
	# une rangée d'immeubles simples (façade fenêtrée côté rue) ; face = +1 regarde vers +z, -1 vers -z
	var x := x0
	while x1 - x > 2.0:
		var w := minf(randf_range(6.0, 10.0), x1 - x)
		if x1 - x - w < 3.0:
			w = x1 - x
		var cx := x + w / 2.0
		var h := randf_range(hmin, hmax)
		var col: Color = cols[randi() % cols.size()]
		var bz := front_z - face * depth / 2.0
		P.box(g, Vector3(w - 0.3, h, depth), Vector3(cx, h / 2.0, bz), P.tmat(col.lightened(0.15), "brique", 1.0))
		P.box(g, Vector3(w, 0.35, depth + 0.3), Vector3(cx, h + 0.15, bz), P.mat(col.darkened(0.35)))
		var fz := front_z + face * 0.03
		var floors := int((h - 1.5) / 2.6)
		var ncols := maxi(1, int(w / 1.8))
		for f in floors:
			for c in ncols:
				P.box(g, Vector3(0.8, 1.2, 0.06), Vector3(cx - w / 2.0 + (c + 0.5) * w / ncols, 2.4 + f * 2.6, fz), window_lit_mat if randf() < 0.4 else window_dark_mat)
		# perron et porte d'entrée
		P.box(g, Vector3(1.2, 2.0, 0.06), Vector3(cx, 1.0, fz), P.mat(Color(0.18, 0.12, 0.08), 0.7))
		P.box(g, Vector3(1.8, 0.4, 1.0), Vector3(cx, 0.2, front_z + face * 0.5), P.mat(Color(0.55, 0.5, 0.44), 0.9))
		x += w


func _lamp(p: Vector3) -> void:
	var iron := _deco_mat("fer")
	P.cyl(level0, 0.17, 0.42, p + Vector3(0, 0.21, 0), iron, 0.12)
	P.cyl(level0, 0.082, 4.06, p + Vector3(0, 2.1, 0), iron, 0.054)
	var head := Node3D.new()
	head.position = p + Vector3(0, 4.30, 0)
	level0.add_child(head)
	P.cyl(head, 0.19, 0.10, Vector3(0, -0.20, 0), iron, 0.22)
	P.cyl(head, 0.22, 0.37, Vector3.ZERO, street_lamp_glass, 0.26)
	P.cyl(head, 0.31, 0.20, Vector3(0, 0.24, 0), iron, 0.064)
	for i in 4:
		var theta := i * TAU / 4.0
		P.cyl(head, 0.024, 0.42, Vector3(cos(theta) * 0.238, 0, sin(theta) * 0.238), iron)
	lamp_heads.append({"node": head, "pos": p})
	# la flaque de lumière jaune au pied du réverbère (un simple disque dégradé, sans calcul d'éclairage)
	var halo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6.0, 6.0)
	halo.mesh = pm
	halo.material_override = _lamp_halo()
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.position = p + Vector3(0, 0.19, 0)
	level0.add_child(halo)
	var l := P.light(level0, p + Vector3(0, 4.0, 0), 11.0, Color(1.0, 0.8, 0.5), 0.0)
	lamps.append(l)


func _lamp_halo() -> StandardMaterial3D:
	if lamp_halo_mat == null:
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.set_color(1, Color(1, 1, 1, 0))
		gr.add_point(0.45, Color(1, 1, 1, 0.45))
		var tex := GradientTexture2D.new()
		tex.gradient = gr
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 64
		tex.height = 64
		lamp_halo_mat = StandardMaterial3D.new()
		lamp_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lamp_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lamp_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		lamp_halo_mat.albedo_texture = tex
		lamp_halo_mat.albedo_color = Color(1.0, 0.78, 0.45, 0.0)
		lamp_halo_mat.disable_receive_shadows = true
	return lamp_halo_mat


func _win_mat(lit_chance: float) -> Material:
	# une fenêtre allumée sur trois reste allumée tard, une sur trois s'éteint vers 23 h, une sur trois ne s'allume qu'à 20 h 30
	if randf() >= lit_chance:
		return window_dark_mat if randf() < 0.75 else window_late_mat
	var r := randf()
	if r < 0.4:
		return window_lit_mat
	return window_eve_mat if r < 0.75 else window_late_mat


func _click_area(parent: Node, pos: Vector3, size: Vector3, cb: Callable, hover := true) -> void:
	var a := Area3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	a.add_child(cs)
	a.position = pos
	parent.add_child(a)
	if level1.is_ancestor_of(a):
		areas1.append(a)
	else:
		areas0.append(a)
	a.input_ray_pickable = view_level == (1 if level1.is_ancestor_of(a) else 0)
	a.input_event.connect(func(_c, ev, _p, _n, _i):
		if build_on:
			return
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			cb.call()
	)
	# liseré doré autour de ce qui est cliquable, au survol de la souris (pas sur les objets déplaçables)
	if not hover:
		return
	a.mouse_entered.connect(_hover_on.bind(a, size))
	a.mouse_exited.connect(_hover_off.bind(a))


var hover_mat: StandardMaterial3D


func _hover_on(a: Area3D, size: Vector3) -> void:
	if build_on or not is_instance_valid(a):
		return
	var o: Node3D = a.get_node_or_null("Contour")
	if o == null:
		if hover_mat == null:
			hover_mat = P.emissive(Color(1.0, 0.82, 0.4), 2.2)
			hover_mat.no_depth_test = true
			hover_mat.render_priority = 2
		o = Node3D.new()
		o.name = "Contour"
		a.add_child(o)
		var hx := size.x / 2.0
		var hy := size.y / 2.0
		var hz := size.z / 2.0
		var t := 0.05
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				P.box(o, Vector3(size.x, t, t), Vector3(0, sy * hy, sz * hz), hover_mat)
			for sx in [-1.0, 1.0]:
				P.box(o, Vector3(t, t, size.z), Vector3(sx * hx, sy * hy, 0), hover_mat)
		for sx2 in [-1.0, 1.0]:
			for sz2 in [-1.0, 1.0]:
				P.box(o, Vector3(t, size.y, t), Vector3(sx2 * hx, 0, sz2 * hz), hover_mat)
	o.visible = true


func _hover_off(a: Area3D) -> void:
	if not is_instance_valid(a):
		return
	var o: Node3D = a.get_node_or_null("Contour")
	if o != null:
		o.visible = false


# ================================================================== LE BAR (coque fixe)

func _build_bar() -> void:
	var g := level0
	var wall := P.tmat(Color(0.47, 0.21, 0.19), "brique")
	var low := P.tmat(Color(0.45, 0.24, 0.18), "brique")
	deco_nodes["sol"] = [P.box(g, Vector3(12, 0.1, 12), Vector3(0, 0.05, -7), P.tmat(Color(0.5, 0.32, 0.18), "planche", 1.6, 0.55))]
	deco_nodes["murs"] = [P.box(g, Vector3(12, 4, 0.3), Vector3(0, 2, -13), wall)]
	bar_left_wall = P.box(g, Vector3(0.3, 4, 12), Vector3(-6, 2, -7), wall)
	deco_nodes["murs"].append(bar_left_wall)
	P.box(g, Vector3(0.3, 0.6, 12), Vector3(6, 0.3, -7), low)
	P.box(g, Vector3(5.2, 0.6, 0.3), Vector3(-3.4, 0.3, -1), low)
	P.box(g, Vector3(5.2, 0.6, 0.3), Vector3(3.4, 0.3, -1), low)
	P.box(g, Vector3(0.15, 3.2, 0.15), Vector3(-0.8, 1.6, -1), low)
	P.box(g, Vector3(0.15, 3.2, 0.15), Vector3(0.8, 1.6, -1), low)
	deco_nodes["comptoir"] = [P.box(g, Vector3(7, 1.1, 0.9), Vector3(-2, 0.55, -10.6), P.mat(Color(0.3, 0.17, 0.08), 0.5)),
		P.box(g, Vector3(7.1, 0.08, 1.0), Vector3(-2, 1.12, -10.6), P.mat(Color(0.15, 0.1, 0.05), 0.3))]
	for s in 3:
		P.box(g, Vector3(7, 0.06, 0.4), Vector3(-2, 1.6 + s * 0.6, -12.7), P.mat(Color(0.25, 0.15, 0.08)))
		for b in 16:
			var c: Color = [Color(0.6, 0.35, 0.1), Color(0.2, 0.45, 0.2), Color(0.75, 0.75, 0.7)][randi() % 3]
			P.cyl(g, 0.06, 0.32, Vector3(-5.2 + b * 0.42, 1.8 + s * 0.6, -12.7), P.emissive(c, 0.35))
	for i in 5:
		var sx := -4.8 + i * 1.3
		P.cyl(g, 0.22, 0.08, Vector3(sx, 0.75, -9.7), P.mat(Color(0.5, 0.1, 0.08), 0.5))
		P.cyl(g, 0.05, 0.75, Vector3(sx, 0.37, -9.7), P.mat(Color(0.2, 0.2, 0.2), 0.3))
	# piano (le pianiste s'y installe)
	P.box(g, Vector3(1.6, 1.3, 0.7), Vector3(4.6, 0.65, -12.3), P.mat(Color(0.05, 0.05, 0.05), 0.2))
	P.box(g, Vector3(1.5, 0.05, 0.3), Vector3(4.6, 0.82, -11.85), P.mat(Color(0.95, 0.95, 0.9), 0.3))
	P.box(g, Vector3(0.9, 0.45, 0.35), Vector3(4.6, 0.22, -11.25), P.mat(Color(0.1, 0.06, 0.04)))
	P.box(g, Vector3(1.0, 1.6, 0.6), Vector3(-5.3, 0.8, -1.9), P.emissive(Color(0.9, 0.4, 0.15), 0.8))
	bar_lights = []
	for lp in [Vector3(-2, 3.2, -9), Vector3(2.5, 3.2, -5)]:
		bar_lights.append(P.light(g, lp, 7.0, Color(1.0, 0.7, 0.4), 1.4))
		bar_lights.append(P.cyl(g, 0.25, 0.15, lp + Vector3(0, 0.2, 0), P.emissive(Color(1, 0.75, 0.4), 2.0)))
	# trappe et escalier vers le sous-sol
	P.box(g, Vector3(1.4, 0.12, 2.6), Vector3(4.9, 0.06, -5.3), P.mat(Color(0.02, 0.02, 0.02)))
	for i in 5:
		P.box(g, Vector3(1.2, 0.08, 0.4), Vector3(4.9, -0.05 - i * 0.3, -4.3 - i * 0.45), P.mat(Color(0.3, 0.2, 0.1)))
	P.box(g, Vector3(0.06, 0.9, 2.6), Vector3(4.15, 0.45, -5.3), P.mat(Color(0.2, 0.12, 0.06)))
	P.label(g, "▼ Sous-sol", Vector3(4.9, 1.4, -5.3), 36, Color(0.9, 0.8, 0.5))
	_click_area(g, Vector3(4.9, 0.6, -5.3), Vector3(1.6, 1.4, 2.8), func(): set_level(1))
	STREET_ART.joes(g, window_lit_mat, window_dark_mat)
	# enseigne néon
	joe_board = P.box(g, Vector3(3.6, 1.0, 0.1), Vector3(0, 3.6, -1), P.mat(Color(0.05, 0.03, 0.03)))
	var neon := Label3D.new()
	neon.text = "JOE'S"
	neon.font_size = 140
	neon.pixel_size = 0.006
	neon.position = Vector3(0, 3.6, -0.9)
	neon.modulate = Color(2.4, 0.5, 0.4)
	g.add_child(neon)
	neon_signs.append(neon)
	joe_neon = neon
	_build_glass()
	# la Cadillac du patron, garée devant la porte, et deux gardes du corps en costume noir
	for gx in [-1.3, 1.3]:
		var gd = PERSON.new()
		g.add_child(gd)
		gd.setup(self, "garde", Color(0.035, 0.035, 0.045), Color(0.02, 0.02, 0.02), "fedora")
		gd.state = "idle"
		gd.position = Vector3(gx, 0, -0.45)
		gd.speed = 0.0
		guards.append(gd)
	# places au comptoir (fixes)
	for i in 5:
		seats["c%d" % i] = {"pos": Vector3(-4.8 + i * 1.3, 0, -9.3), "taken": null}


# ================================================================== LE SOUS-SOL (coque fixe)

func _build_basement() -> void:
	var g := level1
	var y := D.BASE_Y
	var stone := P.tmat(Color(0.45, 0.43, 0.4), "pierre", 2.0)
	var stone_low := P.tmat(Color(0.36, 0.34, 0.32), "pierre", 2.0)
	P.box(g, Vector3(12.4, 0.2, 12.4), Vector3(0, y - 0.1, -7), P.tmat(Color(0.3, 0.29, 0.28), "dalle", 2.0, 0.95))
	for i in 6:
		P.box(g, Vector3(12.2, 0.01, 0.03), Vector3(0, y + 0.005, -12 + i * 2.0), P.mat(Color(0.15, 0.15, 0.15)))
	P.box(g, Vector3(12.4, 3.6, 0.4), Vector3(0, y + 1.8, -13.2), stone)
	cave_left_wall = P.box(g, Vector3(0.4, 3.6, 12.4), Vector3(-6.2, y + 1.8, -7), stone)
	P.box(g, Vector3(0.4, 0.5, 12.4), Vector3(6.2, y + 0.25, -7), stone_low)
	P.box(g, Vector3(12.4, 0.5, 0.4), Vector3(0, y + 0.25, -0.8), stone_low)
	for px in [-1.5, 2.5]:
		P.box(g, Vector3(0.35, 3.6, 0.35), Vector3(px, y + 1.8, -6.5), P.mat(Color(0.4, 0.38, 0.35)))
	for bz in [-11.0, -7.0, -3.0]:
		P.box(g, Vector3(12.0, 0.25, 0.3), Vector3(0, y + 3.5, bz), P.mat(Color(0.3, 0.2, 0.12)))
	# bureau (déménage dans une pièce de luxe à l'étage quand Joe's en a un)
	bureau_node = Node3D.new()
	g.add_child(bureau_node)
	P.box(bureau_node, Vector3(0.12, 1.2, 5.4), Vector3(-1.6, y + 0.6, -10.4), P.mat(Color(0.35, 0.22, 0.12)))
	P.box(bureau_node, Vector3(0.06, 1.0, 5.4), Vector3(-1.6, y + 1.7, -10.4), P.mat(Color(0.7, 0.75, 0.75, 0.35), 0.05))
	P.box(bureau_node, Vector3(4.2, 0.02, 4.8), Vector3(-3.9, y + 0.01, -10.5), P.mat(Color(0.45, 0.08, 0.08)))
	P.box(bureau_node, Vector3(2.0, 0.08, 1.0), Vector3(-3.8, y + 0.85, -10.6), P.mat(Color(0.32, 0.18, 0.08), 0.4))
	for dx in [-0.85, 0.85]:
		P.box(bureau_node, Vector3(0.3, 0.8, 0.9), Vector3(-3.8 + dx, y + 0.4, -10.6), P.mat(Color(0.28, 0.16, 0.07)))
	P.box(bureau_node, Vector3(0.5, 0.06, 0.35), Vector3(-4.2, y + 0.9, -10.5), P.mat(Color(0.9, 0.85, 0.75)))
	P.cyl(bureau_node, 0.06, 0.3, Vector3(-3.2, y + 1.04, -10.8), P.metal(Color(0.7, 0.6, 0.3)))
	P.sphere(bureau_node, 0.16, Vector3(-3.2, y + 1.2, -10.8), P.emissive(Color(0.2, 0.8, 0.3), 0.8), true)
	P.box(bureau_node, Vector3(0.2, 0.1, 0.25), Vector3(-4.5, y + 0.94, -10.9), P.mat(Color(0.05, 0.05, 0.05), 0.3))
	P.box(bureau_node, Vector3(0.6, 0.06, 0.6), Vector3(-3.8, y + 0.55, -9.7), P.mat(Color(0.35, 0.08, 0.06)))
	P.box(bureau_node, Vector3(0.6, 0.7, 0.08), Vector3(-3.8, y + 0.9, -9.4), P.mat(Color(0.35, 0.08, 0.06)))
	P.box(bureau_node, Vector3(0.9, 1.1, 0.8), Vector3(-5.5, y + 0.55, -12.5), P.metal(Color(0.25, 0.27, 0.3)))
	var dial := P.cyl(bureau_node, 0.15, 0.05, Vector3(-5.5, y + 0.65, -12.08), P.metal(Color(0.8, 0.7, 0.3)))
	dial.rotation_degrees = Vector3(90, 0, 0)
	P.box(bureau_node, Vector3(0.7, 1.5, 0.6), Vector3(-2.3, y + 0.75, -12.6), P.mat(Color(0.3, 0.32, 0.3), 0.6))
	P.light(bureau_node, Vector3(-3.6, y + 2.6, -10.4), 7.0, Color(1.0, 0.8, 0.5), 2.2)
	# éclairage général de la cave : ampoules nues le long des poutres
	for lp in [Vector3(-3.6, y + 3.0, -4.0), Vector3(2.0, y + 3.0, -3.0), Vector3(0.5, y + 3.0, -7.0), Vector3(3.5, y + 3.0, -11.5)]:
		P.light(g, lp, 8.5, Color(1.0, 0.82, 0.58), 1.6)
		P.sphere(g, 0.1, lp + Vector3(0, 0.15, 0), P.emissive(Color(1.0, 0.9, 0.65), 3.0))
		P.cyl(g, 0.012, 0.3, lp + Vector3(0, 0.35, 0), P.mat(Color(0.1, 0.1, 0.1)))
	P.label(bureau_node, "BUREAU", Vector3(-3.8, y + 2.4, -10.6), 44, Color(1, 0.85, 0.5))
	_click_area(bureau_node, Vector3(-3.8, y + 0.8, -10.5), Vector3(3.0, 1.8, 2.4), func(): open_office("catalogue"))
	atelier_node = Node3D.new()
	g.add_child(atelier_node)
	# établi d'embouteillage et étagère des bouteilles pleines
	P.box(atelier_node, Vector3(2.4, 0.9, 0.8), Vector3(2.0, y + 0.45, -3.2), P.mat(Color(0.4, 0.28, 0.15)))
	for i in 8:
		P.cyl(atelier_node, 0.05, 0.3, Vector3(1.0 + i * 0.28, y + 1.05, -3.2), P.mat(Color(0.3, 0.5, 0.3, 0.8), 0.1))
	P.box(atelier_node, Vector3(0.5, 2.2, 3.0), Vector3(5.6, y + 1.1, -9.0), P.mat(Color(0.3, 0.2, 0.1)))
	P.label(atelier_node, "ATELIER", Vector3(2.2, y + 3.0, -9.3), 44, Color(1, 0.85, 0.5))
	P.light(atelier_node, Vector3(2.2, y + 3.0, -8.0), 10.0, Color(1.0, 0.78, 0.5), 2.3)
	P.label(g, "RÉSERVE", Vector3(-3.9, y + 2.4, -4.2), 40, Color(0.9, 0.8, 0.5))
	storage_node = Node3D.new()
	g.add_child(storage_node)
	for i in 8:
		P.box(g, Vector3(1.2, 0.2, 0.42), Vector3(4.9, y + 0.1 + i * 0.5, -1.6 - i * 0.42), P.mat(Color(0.3, 0.2, 0.1)))
	P.label(g, "▲ Bar", Vector3(4.9, y + 1.6, -2.6), 36, Color(0.9, 0.8, 0.5))
	_click_area(g, Vector3(4.9, y + 1.0, -2.8), Vector3(1.6, 2.0, 3.0), func(): set_level(0))


func _rebuild_storage() -> void:
	storage_dirty = false
	for c in storage_node.get_children():
		c.queue_free()
	var y := D.BASE_Y
	var looks := {
		"sucre": [Color(0.92, 0.9, 0.85), "sac"], "mais": [Color(0.85, 0.7, 0.3), "sac"], "genievre": [Color(0.3, 0.35, 0.55), "sac"],
		"charbon": [Color(0.1, 0.1, 0.1), "sac"], "levure": [Color(0.8, 0.75, 0.6), "boite"], "bouteilles": [Color(0.55, 0.42, 0.25), "caisse"]}
	var col := 0
	for k in looks:
		var n: int = mini(int(raw["cave"][k]), 9)
		for i in n:
			var x := -5.4 + col * 0.75
			var z := -1.8 - (i % 3) * 0.75
			var h := float(int(i / 3)) * 0.42
			var c: Color = looks[k][0]
			if looks[k][1] == "sac":
				# sacs de toile rayés, empilés sur une palette
				if i == 0:
					P.pallet(storage_node, Vector3(x, y, -2.55), 0.7, 2.3)
				var burl := Color(0.18, 0.17, 0.16) if k == "charbon" else Color(0.84, 0.76, 0.58)
				P.sack(storage_node, Vector3(x, y + 0.3 + h * 0.7, z), burl, c, PI / 2.0 + (0.08 if i % 2 == 0 else -0.06))
			elif looks[k][1] == "boite":
				P.box(storage_node, Vector3(0.35, 0.25, 0.35), Vector3(x, y + 0.13 + h * 0.6, z), P.mat(c))
			else:
				P.box(storage_node, Vector3(0.6, 0.38, 0.5), Vector3(x, y + 0.19 + h, z), P.mat(c))
		col += 1
	var full := 0
	for spf in D.SPIRITS:
		full += int(verres[spf] / 10)
	if casino:
		full = 0
	for i in mini(full, 60):
		var bc := Color(0.75, 0.75, 0.7) if i % 2 == 0 else Color(0.6, 0.35, 0.1)
		P.cyl(storage_node, 0.05, 0.3, Vector3(5.45, y + 0.4 + int(i / 15) * 0.5, -10.3 + (i % 15) * 0.18), P.emissive(bc, 0.2))
	# entrepôt : sacs et bouteilles visibles
	if warehouse_owned and site_node != null:
		var wn: Node3D = site_node.get_node_or_null("Stock")
		if wn != null:
			for c in wn.get_children():
				c.queue_free()
			var total := 0
			for k in D.RAW_KEYS:
				total += int(raw["entrepot"][k])
			# sacs de toile rayés sur palettes (bleu : sucre, ocre : maïs et orge, rouge : houblon)
			var stripes := [Color(0.22, 0.4, 0.7), Color(0.78, 0.55, 0.15), Color(0.62, 0.15, 0.12)]
			for pa in 3:
				if total > pa * 10:
					P.pallet(wn, Vector3(-4.2 + pa * 1.4, 0, 3.5), 1.25, 1.6)
			for i in mini(total, 30):
				var pi2 := int(i / 10)
				var j := i % 10
				var layer := int(j / 4)
				var spot := j % 4
				P.sack(wn, Vector3(-4.2 + pi2 * 1.4 + (spot % 2) * 0.62 - 0.31, 0.3 + layer * 0.26, 3.5 + int(spot / 2) * 0.62 - 0.31), Color(0.84, 0.76, 0.58), stripes[pi2 % 3], (0.06 if j % 2 == 0 else -0.05) + (PI / 2.0 if layer % 2 == 1 else 0.0))
			var wb := 0
			for spw in D.SPIRITS:
				wb += int(wh_bottles[spw])
			for i in mini(int(wb / 12), 20):
				P.box(wn, Vector3(0.6, 0.4, 0.5), Vector3(3.6 - (i % 4) * 0.7, 0.2 + int(i / 8) * 0.42, 4.4 - int(i / 4) % 2 * 0.6), P.mat(Color(0.5, 0.38, 0.22)))


# ================================================================== L'ENTREPÔT (terrain à acheter)

func _build_site() -> void:
	if site_node != null:
		site_node.queue_free()
	site_node = Node3D.new()
	site_node.position = Vector3(WH_X, 0, -7)
	level0.add_child(site_node)
	if warehouse_owned:
		var wsign := ""
		if brand != null and String(brand.brand_name) != "":
			wsign = "%s\nBRASSERIE · DISTILLERIE" % String(brand.brand_name).to_upper()
		var converted: bool = brewery and hq != null and String(hq.mode) != ""
		if converted:
			wsign = hq.front_sign()
		P.warehouse(site_node, wh_ext, wsign)
		STREET_ART.distillery(site_node, wh_ext, window_lit_mat, window_dark_mat)
		if converted:
			hq.dress(site_node, wh_ext)
		_art_snow_roof(site_node, Vector3(0, 6.1, -6.0), 10.35, 0.48)
		if wh_ext:
			_art_snow_roof(site_node, Vector3(0, 6.0, -14.0), 10.3, 0.35)
		if not converted:
			var st := Node3D.new()
			st.name = "Stock"
			site_node.add_child(st)
	else:
		P.lot_for_sale(site_node)
		_click_area(site_node, Vector3(0, 2.0, 4.6), Vector3(3.0, 3.0, 1.0), func(): open_office("batiments"))
	storage_dirty = true
	place_first_bottle()
	_build_brewery()


var bottle_case_node: Node3D


func place_first_bottle() -> void:
	# la vitrine trône dans le bar, contre le mur du fond derrière les barmans (entre les étagères et le piano)
	if bottle_case_node != null and is_instance_valid(bottle_case_node):
		bottle_case_node.queue_free()
	bottle_case_node = null
	if empire == null or level0 == null or not bool(empire.first_bottle.get("expo", false)):
		return
	bottle_case_node = Node3D.new()
	level0.add_child(bottle_case_node)
	_bottle_case(bottle_case_node, Vector3(2.55, 0, -12.45))


func _bottle_case(parent: Node3D, p: Vector3) -> void:
	# la vitrine de la première bouteille de Joe's
	var g := Node3D.new()
	g.position = p
	parent.add_child(g)
	P.box(g, Vector3(0.7, 0.9, 0.7), Vector3(0, 0.45, 0), P.mat(Color(0.25, 0.13, 0.07), 0.4))
	P.box(g, Vector3(0.78, 0.06, 0.78), Vector3(0, 0.93, 0), P.metal(Color(0.8, 0.65, 0.3), 0.3))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.8, 0.9, 1.0, 0.18)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.2
	glass.roughness = 0.05
	P.box(g, Vector3(0.6, 0.7, 0.6), Vector3(0, 1.31, 0), glass)
	var sp := String(empire.first_bottle.get("sp", "whisky"))
	var bc: Color = SPIRIT_COL.get(sp, Color(0.6, 0.35, 0.12))
	P.cyl(g, 0.08, 0.32, Vector3(0, 1.12, 0), P.mat(Color(bc.r, bc.g, bc.b), 0.15))
	P.cyl(g, 0.03, 0.12, Vector3(0, 1.34, 0), P.mat(Color(bc.r, bc.g, bc.b), 0.15))
	P.cyl(g, 0.04, 0.05, Vector3(0, 1.42, 0), P.mat(Color(0.6, 0.08, 0.08), 0.6))   # cachet de cire
	P.box(g, Vector3(0.1, 0.08, 0.005), Vector3(0, 1.12, 0.082), P.mat(Color(0.95, 0.9, 0.75)))
	P.light(g, Vector3(0, 1.8, 0.3), 2.5, Color(1.0, 0.85, 0.6), 1.2)
	var l := P.label(g, "JOE'S · %d\nla première bouteille" % int(empire.first_bottle.get("annee", 1930)), Vector3(0, 1.9, 0), 28, Color(0.95, 0.85, 0.55))
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED


func buy_warehouse() -> void:
	if warehouse_owned or money < D.WAREHOUSE_PRICE:
		return
	money -= D.WAREHOUSE_PRICE
	xp_gain("investissement")
	warehouse_owned = true
	_build_site()
	show_banner("L'entrepôt de la 12e rue est à toi ! Installe-y des alambics et des colonnes (mode construction).")
	move_cave_stock()
	_refresh_office()


const SEMI_PRICE := 450.0
const TRUCK_RESALE := 0.5


func semi_price() -> float:
	return SEMI_PRICE


## toute la flotte : camions de livraison et semi-remorques
func fleet() -> int:
	return own_trucks + own_semis


func semi_maker() -> String:
	if brand != null and String(brand.brand_name) != "":
		return String(brand.brand_name)
	return "State Street"


func sell_truck() -> void:
	# on revend un camion qui n'est pas sur la route
	var busy := 0
	for t in trucks:
		if String(t["kind"]) == "shuttle" and not bool(t.get("semi", false)):
			busy += 1
	if own_trucks <= busy:
		show_banner("Ce camion est sur la route : attends qu'il rentre pour le revendre.")
		return
	own_trucks -= 1
	var back := D.TRUCK_PRICE * TRUCK_RESALE
	money += back
	book("achats", back)
	show_banner("Camion de livraison revendu (+%s)." % _usd(back))
	_yard_refresh()
	_refresh_office()


func buy_semi() -> void:
	# les semi-remorques s'achètent par la compagnie de transport
	if not repealed() or money < SEMI_PRICE or trans == null or not bool(trans.owned):
		return
	money -= SEMI_PRICE
	book("achats", -SEMI_PRICE)
	xp_gain("investissement")
	own_semis += 1
	_yard_refresh()
	show_banner("Nouvelle semi-remorque « %s Distilling Co. » : c'est elle qui ira chercher les matières premières chez le grossiste." % semi_maker())
	_refresh_office()


func _semi_node(pos: Vector3) -> Node3D:
	var n := P.semi(level0, pos, PI, semi_maker())
	car_lights(n, TRUCK_LEN)
	return n


## une commande du grossiste : ta semi-remorque la rapporte (une seule pour les commandes qui se suivent)
func _send_delivery(cargo: Dictionary, dest: String, stop: float, auto := false) -> Dictionary:
	if own_pickup() == "semi":
		for t in trucks:
			if String(t["kind"]) == "delivery" and bool(t.get("semi", false)) and String(t["state"]) == "in" and String(t["dest"]) == dest \
					and (t["node"] as Node3D).position.x > stop + 6.0:
				for k in cargo:
					t["cargo"][k] = int(t["cargo"].get(k, 0)) + int(cargo[k])
				return t
		var sn := _semi_node(Vector3(58.0, 0, TRUCK_Z))
		var ts := {"node": sn, "state": "in", "t": 0.0, "kind": "delivery", "cargo": cargo, "dest": dest, "stop": stop, "end": WEST_END, "auto": auto, "semi": true}
		if truck_yard:
			_route_to_brewery(ts)              # avec l'aire de chargement, la semi a la place de descendre au quai
		trucks.append(ts)
		_yard_refresh()
		empire.maybe_ambush(ts, 24.0, 45.0)
		return ts
	var mine := own_pickup() == "camion"            # un camion de la compagnie y va (pas de frais de port)
	var truck := P.truck(level0, Vector3(58.0, 0, TRUCK_Z), PI, true, Color(0.35, 0.1, 0.08) if mine else Color(0.16, 0.22, 0.16))
	car_lights(truck, TRUCK_LEN)
	var td := {"node": truck, "state": "in", "t": 0.0, "kind": "delivery", "cargo": cargo, "dest": dest, "stop": stop, "end": WEST_END}
	if mine:
		td["own"] = true
	if auto:
		td["auto"] = true
	_route_to_brewery(td)
	trucks.append(td)
	empire.maybe_ambush(td, 24.0, 45.0)          # sur State Street, à l'est de l'entrepôt (le camion vient de l'est)
	return td


func buy_truck() -> void:
	if money < D.TRUCK_PRICE:
		return
	money -= D.TRUCK_PRICE
	xp_gain("investissement")
	own_trucks += 1
	_yard_refresh()
	show_banner("Nouveau camion : il fera la navette entre l'entrepôt et le bar.")
	_refresh_office()


# ================================================================== OBJETS PLACÉS

func _footprint(type: String, rot: int) -> Vector2i:
	var s: Vector2i = D.PLACEABLES[type]["size"]
	return Vector2i(s.y, s.x) if rot % 2 == 1 else s


func _cells(type: String, cell: Vector2i, rot: int) -> Array:
	var fp := _footprint(type, rot)
	var out := []
	for i in fp.x:
		for j in fp.y:
			out.append(cell + Vector2i(i, j))
	return out


func _center(type: String, loc: String, cell: Vector2i, rot: int) -> Vector3:
	var fp := _footprint(type, rot)
	return Vector3(cell.x + fp.x / 2.0, D.LOC_Y[loc], cell.y + fp.y / 2.0)


func _cell_blocked(loc: String, c: Vector2i) -> bool:
	if loc == "bar" and cabaret and bar_ext and c.x >= -12 and c.x < -7 and c.y >= -13 and c.y < -10:
		return true
	var g: Array = loc_grid(loc)
	if c.x < g[0] or c.x >= g[1] or c.y < g[2] or c.y >= g[3]:
		return true
	if loc == "etage":
		if not etage:
			return true
		for tp in etage_tables():
			var tz: float = -7.0 + tp.y
			if c.x >= floor(tp.x - 1.2) and c.x < ceil(tp.x + 1.2) and c.y >= floor(tz - 1.2) and c.y < ceil(tz + 1.2):
				return true
	for r in D.LOC_BLOCKED[loc]:
		if c.x >= r[0] and c.x < r[1] and c.y >= r[2] and c.y < r[3]:
			return true
	return false


func can_place(type: String, loc: String, cell: Vector2i, rot: int, ignore_id := -1) -> bool:
	if loc == "" or not (("bar" if loc == "etage" else loc) in D.PLACEABLES[type]["locs"]):
		return false
	if loc == "entrepot" and not warehouse_owned:
		return false
	if loc == "cave" and casino:
		return false
	for c in _cells(type, cell, rot):
		if _cell_blocked(loc, c):
			return false
		if occupancy[loc].has(c) and occupancy[loc][c] != ignore_id:
			return false
	return true


func place_object(type: String, loc: String, cell: Vector2i, rot: int, pay: bool) -> Dictionary:
	var data: Dictionary = D.PLACEABLES[type]
	if pay:
		money -= data["prix"]
	var node := Node3D.new()
	var parent: Node3D = level1 if loc == "cave" else (_etage_parent() if loc == "etage" else level0)
	parent.add_child(node)
	var o := {"id": next_id, "type": type, "loc": loc, "cell": cell, "rot": rot, "node": node, "fire": null, "label": null, "still": null}
	next_id += 1
	_build_model(o)
	_position_object(o)
	for c in _cells(type, cell, rot):
		occupancy[loc][c] = o["id"]
	if data.has("still"):
		o["still"] = {"recipe": "gin", "running": false, "t": 0.0, "auto": true}
		o["bottle"] = _still_bottle(node, 3.1 if type == "colonne" else 2.7)
		var oid: int = o["id"]
		_click_area(node, Vector3(0, 1.0, 0), Vector3(2.0, 2.2, 2.0), func(): _select_from_click(oid), false)
	placed.append(o)
	return o


func _select_from_click(_oid: int) -> void:
	open_office("production")


func _build_model(o: Dictionary) -> void:
	var n: Node3D = o["node"]
	match o["type"]:
		"table2": P.table2(n)
		"table4": P.table4(n)
		"banquette": P.banquette(n)
		"plante": P.plante(n)
		"palmier": P.palmier(n)
		"lampe": P.lampe(n)
		"paravent": P.paravent(n)
		"tapis": P.tapis(n)
		"jukebox":
			P.jukebox(n)
			_click_area(n, Vector3(0, 0.8, 0), Vector3(1.0, 1.6, 1.0), _jukebox_menu)
		"alambic": o["fire"] = P.alambic(n)
		"colonne": o["fire"] = P.colonne(n)
		"cuve": P.cuve(n)
		"etagere": P.etagere(n)
		"palette": P.palette(n)


func _position_object(o: Dictionary) -> void:
	var n: Node3D = o["node"]
	n.position = _center(o["type"], o["loc"], o["cell"], o["rot"])
	n.rotation.y = o["rot"] * PI / 2.0


func _find(id: int) -> Dictionary:
	for o in placed:
		if o["id"] == id:
			return o
	return {}


func _object_busy(o: Dictionary) -> bool:
	# une table occupée par des clients ne peut pas être déplacée
	if D.PLACEABLES[o["type"]].has("seats"):
		for i in D.PLACEABLES[o["type"]]["seats"].size():
			var key := "t%d_%d" % [o["id"], i]
			if seats.has(key) and seats[key]["taken"] != null:
				return true
	if o["still"] != null and o["still"]["running"]:
		return true
	return false


func sell_object(id: int) -> void:
	var o := _find(id)
	if o.is_empty():
		return
	if _object_busy(o):
		show_banner("Impossible : l'objet est utilisé (clients assis ou fournée en cours).")
		return
	money += D.PLACEABLES[o["type"]]["prix"] * 0.5
	book("ventes", D.PLACEABLES[o["type"]]["prix"] * 0.5)
	for c in _cells(o["type"], o["cell"], o["rot"]):
		occupancy[o["loc"]].erase(c)
	o["node"].queue_free()
	placed.erase(o)
	sel_id = -1
	_after_layout_change()


func _after_layout_change() -> void:
	_rebuild_seats()
	_update_prestige()
	storage_dirty = true
	_refresh_build_panel()


func _rebuild_seats() -> void:
	var keep := {}
	for k in seats:
		keep[k] = seats[k]["taken"]
	var new_seats := {}
	for i in 5:
		new_seats["c%d" % i] = {"pos": Vector3(-4.8 + i * 1.3, 0, -9.3), "taken": keep.get("c%d" % i, null)}
	for o in placed:
		var data: Dictionary = D.PLACEABLES[o["type"]]
		if not data.has("seats"):
			continue
		var center: Vector3 = o["node"].position
		for i in data["seats"].size():
			var off: Vector3 = data["seats"][i]
			var wp := center + off.rotated(Vector3.UP, o["rot"] * PI / 2.0)
			var up: bool = o["loc"] == "etage"
			var key := ("ut%d_%d" if up else "t%d_%d") % [o["id"], i]
			new_seats[key] = {"pos": Vector3(wp.x, ETAGE_Y if up else 0.0, wp.z), "taken": keep.get(key, null)}
	if etage:
		var tl := etage_tables()
		for ti in tl.size():
			var tp: Vector2 = tl[ti]
			var offs := [Vector2(-0.75, 0), Vector2(0.75, 0), Vector2(0, -0.75), Vector2(0, 0.75)]
			for oi in 4:
				var key2 := "u%d_%d" % [ti, oi]
				new_seats[key2] = {"pos": Vector3(tp.x + offs[oi].x, ETAGE_Y, -7.0 + tp.y + offs[oi].y), "taken": keep.get(key2, null)}
	seats = new_seats


func _update_prestige() -> void:
	prestige = (2 if bar_ext else 0) + (2 if etage else 0) + decor_prestige() - mini(3, glass_broken_count())
	for o in placed:
		prestige += int(D.PLACEABLES[o["type"]].get("prestige", 0))


func _has_jukebox() -> bool:
	for o in placed:
		if o["type"] == "jukebox":
			return true
	return false


func _capacity(loc: String) -> int:
	var c := D.BASE_CAPACITY
	if loc == "entrepot" and brewery:
		c = BREWERY_CAPACITY - (D.WH_EXT_CAPACITY if wh_ext else 0)
	if loc == "cave" and cave_ext:
		c += D.CAVE_EXT_CAPACITY
	if loc == "entrepot" and wh_ext:
		c += D.WH_EXT_CAPACITY
	for o in placed:
		if o["type"] == "etagere" and o["loc"] == loc:
			c += D.SHELF_CAPACITY
		elif o["type"] == "palette" and o["loc"] == loc:
			c += D.PALLET_CAPACITY
	return c


func _stored(loc: String) -> int:
	var t := 0
	for k in D.RAW_KEYS:
		t += int(raw[loc][k])
	return t


# ================================================================== PRODUCTION

func _stills() -> Array:
	var out := []
	for o in placed:
		if o["still"] != null:
			out.append(o)
	return out


func _batch_mult(o: Dictionary) -> int:
	return int(D.PLACEABLES[o["type"]]["still"]["lot"] / 12)


func _missing_for(o: Dictionary) -> Array:
	var miss := []
	var mult := _batch_mult(o)
	var need: Dictionary = D.RECIPES[o["still"]["recipe"]]["besoin"]
	for k in need:
		var n: int = int(need[k]) * mult
		if int(raw[o["loc"]][k]) < n:
			miss.append("%s (%d/%d)" % [D.ITEMS[k]["nom"], raw[o["loc"]][k], n])
	return miss


func start_still(o: Dictionary) -> bool:
	var st: Dictionary = o["still"]
	if st["running"] or not _missing_for(o).is_empty():
		return false
	var mult := _batch_mult(o)
	var need: Dictionary = D.RECIPES[st["recipe"]]["besoin"]
	for k in need:
		raw[o["loc"]][k] = int(raw[o["loc"]][k]) - int(need[k]) * mult
	st["running"] = true
	st["t"] = 0.0
	storage_dirty = true
	return true


func _still_duration(o: Dictionary) -> float:
	return D.RECIPES[o["still"]["recipe"]]["duree"] * D.PLACEABLES[o["type"]]["still"]["duree"]


func _still_speed(o: Dictionary) -> float:
	# les cuves de fermentation proches accélèrent l'alambic (2 au maximum)
	var n := 0
	for c in placed:
		if c["type"] == "cuve" and c["loc"] == o["loc"] and c["node"].position.distance_to(o["node"].position) < 3.2:
			n += 1
	return (1.0 + 0.25 * mini(n, 2)) * (1.0 + 0.15 * sk("distillateur")) * trait_avg(o["loc"], "vitesse")


func _production(gdt: float) -> void:
	var active := {"cave": 0, "entrepot": 0}
	for o in _stills():
		var st: Dictionary = o["still"]
		var loc: String = o["loc"]
		var cap: int = int(staff[loc]) * 2
		if not st["running"] and st["auto"] and active[loc] < cap:
			start_still(o)
		var heating := false
		if st["running"]:
			active[loc] += 1
			if active[loc] <= cap:
				heating = true
				st["t"] += gdt * _still_speed(o)
				heat = minf(100.0, heat + gdt * (0.01 if loc == "cave" else 0.004) * heat_mult())
				if st["t"] >= _still_duration(o):
					st["running"] = false
					var lot: int = int(D.PLACEABLES[o["type"]]["still"]["lot"])
					if randf() < trait_avg(loc, "ruine", 0.0):
						lot = int(lot / 2)
						show_banner("Un distillateur maladroit a gâché la moitié d'une fournée (%s)." % D.LOC_NAME[loc])
					var rec: Dictionary = D.RECIPES[st["recipe"]]
					lot *= int(rec.get("rendement", 1))
					var have_n := int(verres[st["recipe"]] / 10) + int(wh_bottles[st["recipe"]])
					_merge_quality(st["recipe"], have_n, lot, _batch_quality(o))
					if loc == "cave":
						verres[st["recipe"]] += lot * 10
					else:
						wh_bottles[st["recipe"]] += lot
					today["produit"] += lot
					xp_gain("production", lot / 12.0)
					stat_add("fournees")
					if empire != null:
						empire.note_batch(String(st["recipe"]))
					play_sfx("cash", -10.0)
					storage_dirty = true
					var msg := "+%d bouteilles de %s" % [lot, D.SPIRIT_NAME[st["recipe"]].to_lower()]
					if (loc == "cave" and view_level == 1) or (loc == "entrepot" and view_level == 0):
						_float_text(o["node"].global_position + Vector3(0, 3.4, 0), msg, Color(0.6, 1, 0.5))
					else:
						show_banner("Production terminée (%s) : %s" % [D.LOC_NAME[loc], msg])
		if o["fire"] != null:
			var fm: StandardMaterial3D = o["fire"].material_override
			fm.emission_energy_multiplier = (2.5 + randf() * 1.5) if heating else 0.0
		_update_still_label(o, heating)


const SPIRIT_COL := {"gin": Color(0.72, 0.86, 0.95), "whisky": Color(0.86, 0.5, 0.14), "rhum": Color(0.48, 0.2, 0.07), "biere": Color(0.92, 0.72, 0.2), "bourbon": Color(0.72, 0.3, 0.07)}


var _alert_t := 0.0


const SHORT_RAW := {"sucre": "sucre", "mais": "maïs", "levure": "levure", "genievre": "genièvre", "charbon": "charbon", "bouteilles": "bouteilles", "melasse": "mélasse", "orge": "orge", "houblon": "houblon", "fut": "fûts"}


func _update_prod_alerts(delta: float) -> void:
	# messages discrets en bas à droite, regroupés par lieu (une ligne par lieu)
	_alert_t -= delta
	if _alert_t > 0.0 or not ui.has("prod_alerts"):
		return
	_alert_t = 0.5
	var lines := []
	for loc in ["cave", "entrepot"]:
		var stopped := 0
		var paused := 0
		var miss := []
		for o in _stills():
			if o["loc"] != loc:
				continue
			var st: Dictionary = o["still"]
			if st["running"] and not bool(st.get("heating", true)):
				paused += 1
			elif not st["running"] and bool(st.get("auto", true)):
				var need: Dictionary = D.RECIPES[st["recipe"]]["besoin"]
				var any := false
				for k in need:
					if int(raw[loc][k]) < int(need[k]) * _batch_mult(o):
						any = true
						var sn: String = SHORT_RAW.get(k, k)
						if not miss.has(sn):
							miss.append(sn)
				if any:
					stopped += 1
		if stopped > 0:
			miss.sort()
			lines.append("%s : %d à l'arrêt, il manque %s" % [D.LOC_NAME[loc], stopped, ", ".join(miss)])
		if paused > 0:
			lines.append("%s : %d en pause, pas assez de distillateurs" % [D.LOC_NAME[loc], paused])
	ui["prod_alerts"].visible = not lines.is_empty() and not in_title
	ui["prod_alerts_txt"].text = "\n".join(lines)


func _still_bottle(parent: Node3D, y: float) -> Dictionary:
	# petite bouteille qui flotte au-dessus de l'alambic : sa couleur dit ce qui distille, son niveau la progression
	var root := Node3D.new()
	root.position = Vector3(0, y, 0)
	parent.add_child(root)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.62, 0.6, 0.35)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.3
	glass.roughness = 0.1
	var liquid := StandardMaterial3D.new()
	liquid.emission_enabled = true
	liquid.emission_energy_multiplier = 0.6
	var cork := P.mat(Color(0.55, 0.38, 0.2), 0.8)
	var fill := Node3D.new()                        # pivot du liquide, posé au fond de la bouteille
	fill.position = Vector3(0, -0.22, 0)
	root.add_child(fill)
	P.cyl(fill, 0.115, 0.42, Vector3(0, 0.21, 0), liquid)
	P.cyl(root, 0.14, 0.46, Vector3.ZERO, glass)
	P.cyl(root, 0.11, 0.08, Vector3(0, 0.26, 0), glass)
	P.cyl(root, 0.05, 0.16, Vector3(0, 0.36, 0), glass)
	P.cyl(root, 0.055, 0.06, Vector3(0, 0.46, 0), cork)
	P.box(root, Vector3(0.2, 0.14, 0.01), Vector3(0, -0.02, 0.142), P.mat(Color(0.92, 0.88, 0.75), 0.8))   # étiquette
	return {"root": root, "fill": fill, "liquid": liquid, "glass": glass}


func _update_still_label(o: Dictionary, heating: bool) -> void:
	var st: Dictionary = o["still"]
	st["heating"] = heating
	var b: Dictionary = o.get("bottle", {})
	if b.is_empty() or not is_instance_valid(b["root"]):
		return
	var col: Color = SPIRIT_COL.get(st["recipe"], Color(0.8, 0.6, 0.3))
	var lq: StandardMaterial3D = b["liquid"]
	var p := 0.0
	if st["running"]:
		p = clampf(float(st["t"]) / _still_duration(o), 0.0, 1.0)
		lq.albedo_color = col
		lq.emission = col * (1.0 if heating else 0.4)
	else:
		lq.albedo_color = col.darkened(0.6)
		lq.emission = Color(0, 0, 0)
	b["fill"].scale = Vector3(1, maxf(0.04, p), 1)
	b["root"].rotation.y += 0.02 if heating else 0.004
	b["root"].position.y += sin(Time.get_ticks_msec() * 0.003 + float(o["id"])) * 0.0008


# ================================================================== PERSONNEL

func _update_staff() -> void:
	_sync_staff_people()
	while barman_nodes.size() < int(staff["barman"]):
		var b = PERSON.new()
		level0.add_child(b)
		b.setup(self, "barman", Color(0.92, 0.9, 0.85), Color(0.1, 0.1, 0.1), "none")
		b.state = "idle"
		b.position = Vector3(-4.5 + barman_nodes.size() * 2.0, 0, -11.6)
		barman_nodes.append(b)
	while barman_nodes.size() > int(staff["barman"]):
		barman_nodes.pop_back().queue_free()
	while waitress_nodes.size() < int(staff["serveuse"]):
		var w = PERSON.new()
		level0.add_child(w)
		w.setup(self, "serveuse", Color(0.08, 0.08, 0.1), Color(0, 0, 0), "bun")
		w.state = "idle"
		w.home = Vector3(1.4 - waitress_nodes.size() * 0.6, 0, -9.5)
		w.position = w.home
		waitress_nodes.append(w)
	while waitress_nodes.size() > int(staff["serveuse"]):
		var wq = waitress_nodes.pop_back()
		if wq.target != null and is_instance_valid(wq.target):
			_complete_serve(wq.target)
		wq.queue_free()
	var want_h: int = mini(int(staff["hotesse"]), 2) if annex_level >= 2 else 0
	while hostess_nodes.size() < want_h:
		var hn = PERSON.new()
		level0.add_child(hn)
		var dress_col: Color = [Color(0.6, 0.05, 0.15), Color(0.35, 0.05, 0.35)][hostess_nodes.size() % 2]
		hn.setup(self, "hotesse", dress_col, Color(0, 0, 0), "bun")
		hn.state = "idle"
		hn.position = Vector3(-1.6 + hostess_nodes.size() * 3.2, 0, D.ANNEX_Z - 4.9)
		hn.rotation.y = PI
		hostess_nodes.append(hn)
	while hostess_nodes.size() > want_h:
		hostess_nodes.pop_back().queue_free()
	for wn in waitress_nodes:
		wn.speed = 1.35 * trait_avg("serveuse", "marche")
	if int(staff["pianiste"]) > 0 and pianist_node == null:
		pianist_node = PERSON.new()
		level0.add_child(pianist_node)
		pianist_node.setup(self, "pianiste", Color(0.1, 0.1, 0.12), Color(0.05, 0.05, 0.05), "fedora")
		pianist_node.state = "idle"
		pianist_node.position = Vector3(4.6, 0, -11.35)
		pianist_node.rotation.y = PI
		pianist_node.sit(true)
	elif int(staff["pianiste"]) == 0 and pianist_node != null:
		pianist_node.queue_free()
		pianist_node = null
	for loc in ["cave", "entrepot"]:
		var arr: Array = worker_nodes[loc]
		var want: int = int(staff[loc]) if (loc == "cave" or warehouse_owned) else 0
		while arr.size() < want:
			var wk = PERSON.new()
			var wparent: Node3D = level1 if loc == "cave" else level0
			wparent.add_child(wk)
			wk.setup(self, "ouvrier", Color(0.35, 0.3, 0.22), Color(0.25, 0.2, 0.15), "cap")
			wk.state = "work"
			wk.position = Vector3(2.0, D.BASE_Y, -5.0) if loc == "cave" else (BREWERY_C if brewery else Vector3(WH_X, 0, -4.0))
			arr.append({"node": wk, "t": 0.0})
		while arr.size() > want:
			arr.pop_back()["node"].queue_free()


func _workers(dt: float) -> void:
	for loc in ["cave", "entrepot"]:
		for wd in worker_nodes[loc]:
			var w = wd["node"]
			if w.path.is_empty():
				wd["t"] -= dt
				if wd["t"] <= 0.0:
					wd["t"] = randf_range(3.0, 7.0)
					var spots := []
					for o in _stills():
						if o["loc"] == loc:
							spots.append(o["node"].position + Vector3(0, 0, 1.4))
					if spots.is_empty():
						spots.append(w.position)
					var s: Vector3 = spots[randi() % spots.size()]
					w.go([s + Vector3(randf_range(-0.4, 0.4), 0, 0)])


func pianist_playing() -> bool:
	if pianist_node == null or not bar_open():
		return false
	var h := hour()
	return h >= 20.0 or h < 2.0


func hire(kind: String, d: int) -> void:
	if kind == "entrepot" and not warehouse_owned:
		show_banner("Achète d'abord l'entrepôt.")
		return
	if kind == "cave" and casino and d > 0:
		show_banner("Le sous-sol est devenu un casino : on ne distille plus qu'à l'entrepôt.")
		return
	if kind == "hotesse" and annex_level < 2:
		show_banner("Ouvre d'abord la maison close (Bureau → Catalogue → Immobilier).")
		return
	var before_n := int(staff[kind])
	staff[kind] = clampi(int(staff[kind]) + d, 0, staff_max(kind))
	_update_staff()
	if int(staff[kind]) > before_n:
		var arr: Array = staff_people[kind]
		var e: Dictionary = arr[arr.size() - 1]
		var tinfo: Dictionary = D.TRAITS.get(kind, {}).get(e["trait"], {})
		show_banner("%s est embauché(e) : %s (%s)." % [e["nom"], String(tinfo.get("nom", "")).to_lower(), tinfo.get("info", "")])
	_refresh_office()


# ================================================================== DEUX COMPTES : ARGENT PROPRE (money) ET ARGENT SALE (empire.dirty)

func dirty_cash() -> float:
	return float(empire.dirty) if empire != null else 0.0


func pay_dirty(a: float) -> void:
	# achat illégal : payé en argent sale (le bouton est désactivé s'il n'y en a pas assez)
	if empire != null:
		empire.dirty = maxf(0.0, float(empire.dirty) - maxf(0.0, a))


func pay_dirty_first(a: float) -> void:
	# perte ou dépense forcée (vol, rançon, salaires) : d'abord l'argent sale, le reste en propre
	var d := minf(maxf(0.0, a), dirty_cash())
	if empire != null:
		empire.dirty = float(empire.dirty) - d
	money -= a - d


func total_cash() -> float:
	return money + dirty_cash()


func _daily_dirty_costs() -> float:
	# salaires des hommes de main et des lieutenants, enveloppes : payés en liquide (argent sale)
	var c := 0.0
	if empire != null:
		c += empire.daily_costs()
	if pol != null:
		c += pol.daily_costs()
		c *= float(pol.mult("frais"))
	if sk("comptable") > 0:
		c *= 0.9
	return c


func _daily_costs() -> float:
	var c := D.RENT + (D.WAREHOUSE_RENT if warehouse_owned else 0.0)
	if annex_level >= 1:
		c += D.ANNEX_RENT
	if annex_level >= 2:
		c += D.SALON_RENT
	if casino:
		c += D.CASINO_RENT
	for k in staff:
		c += int(staff[k]) * float(D.STAFF[k]["salaire"]) * wage_mult()
	c += ad_cost()
	if empire != null:
		c += empire.daily_costs()
	if pol != null:
		c += pol.daily_costs()
		c *= float(pol.mult("frais"))
	if sk("comptable") > 0:
		c *= 0.9
	return c


# ================================================================== CAMÉRA ET NIVEAUX

func _build_camera() -> void:
	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0, 0, -4)
	add_child(cam_pivot)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 26.0
	cam.near = 0.5
	cam.far = 400.0
	cam_pivot.add_child(cam)
	cam.position = Vector3(40, 40, 40)
	cam.look_at(cam_pivot.global_position, Vector3.UP)


func set_level(l: int) -> void:
	if view_level != l and ui.has("fade"):
		# fondu au noir très court entre le rez-de-chaussée et le sous-sol
		var f: ColorRect = ui["fade"]
		f.visible = true
		f.color.a = 0.85
		var tw := create_tween()
		tw.tween_property(f, "color:a", 0.0, 0.35)
		tw.tween_callback(func(): f.visible = false)
	view_level = l
	etage_view = false
	if etage_node != null and is_instance_valid(etage_node):
		etage_node.visible = false
	if etage_objs != null:
		etage_objs.visible = false
	if l == 1 or absf(cam_pivot.position.x) > 60.0:
		cam_bounds = Rect2(-122.0, -114.0, 212.0, 160.0)
		if absf(cam_pivot.position.x) > 60.0:
			cam_pivot.position = Vector3(0, cam_pivot.position.y, -4)
	level0.visible = l == 0
	level1.visible = l == 1
	cam_target_y = D.BASE_Y if l == 1 else 0.0
	for a in areas0:
		if is_instance_valid(a):
			a.input_ray_pickable = l == 0
	for a in areas1:
		if is_instance_valid(a):
			a.input_ray_pickable = l == 1
	if l == 1:
		cam_pivot.position.x = 0.0
		cam_pivot.position.z = -6.5
		cam.size = minf(cam.size, 20.0)
	if ui.has("lvl0"):
		ui["lvl0"].button_pressed = l == 0
		ui["lvl1"].button_pressed = l == 1
		show_banner("Sous-sol de Joe's : bureau, atelier et réserve" if l == 1 else "Rez-de-chaussée")
	_refresh_build_panel()


func focus_warehouse() -> void:
	set_level(0)
	cam_pivot.position.x = BREWERY_C.x if brewery else WH_X
	cam_pivot.position.z = BREWERY_C.z if brewery else -6.0


func _input(event: InputEvent) -> void:
	if booting:
		return
	if in_title:
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k: Key = (event as InputEventKey).keycode
		if k == KEY_TAB:
			set_level(1 - view_level)
			get_viewport().set_input_as_handled()
		elif k == KEY_PAGEDOWN:
			set_level(1)
			get_viewport().set_input_as_handled()
		elif k == KEY_PAGEUP:
			if view_level == 1 or not etage or etage_view:
				set_level(0)
			else:
				show_etage()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if booting:
		return
	if in_title:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			cam.size = clampf(cam.size * 0.9, 8.0, 60.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			cam.size = clampf(cam.size * 1.1, 8.0, 60.0)
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and build_on:
			_build_click()
	elif event is InputEventMouseMotion and dragging:
		var mm := event as InputEventMouseMotion
		var k := cam.size / get_viewport().get_visible_rect().size.y
		_pan(Vector2(-mm.relative.x, -mm.relative.y) * k * 1.4)
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if not ke.pressed or ke.echo:
			return
		if ke.physical_keycode == KEY_Q:
			cam_target_rot += PI / 2.0
		elif ke.physical_keycode == KEY_E:
			cam_target_rot -= PI / 2.0
		elif ke.physical_keycode == KEY_SPACE:
			set_speed(0.0 if speed_mult > 0.0 else 1.0)
		elif ke.physical_keycode == KEY_R and build_on:
			build_rot = (build_rot + 1) % 4
		elif ke.keycode == KEY_B:
			toggle_build()
		elif ke.keycode == KEY_ESCAPE:
			if build_type != "" or move_id >= 0:
				_cancel_placement()
			elif build_on:
				toggle_build()
			else:
				# Échap ferme ce qui est ouvert ; si rien n'est ouvert, il ouvre (ou ferme) le menu
				var any_open: bool = bool(ui["office"].visible) or bool(empire._visible())
				close_office()
				empire.close()
				if any_open:
					ui["menu"].visible = false
				else:
					_toggle_menu()
		elif ke.keycode == KEY_M:
			empire.toggle("carte")
		elif ke.keycode == KEY_K:
			empire.toggle("boss")
		elif ke.keycode == KEY_F5 and ke.ctrl_pressed:
			_save_now()
		elif ke.keycode == KEY_F11:
			var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _pan(v: Vector2) -> void:
	var right := cam.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	cam_pivot.position += right * v.x - fwd * v.y
	if view_level == 1:
		cam_pivot.position.x = clampf(cam_pivot.position.x, -14.0 if cave_ext else -8.0, 8.0)
		cam_pivot.position.z = clampf(cam_pivot.position.z, -14.0, 1.0)
	else:
		cam_pivot.position.x = clampf(cam_pivot.position.x, cam_bounds.position.x, cam_bounds.end.x)
		cam_pivot.position.z = clampf(cam_pivot.position.z, cam_bounds.position.y, cam_bounds.end.y)


func _camera_process(delta: float) -> void:
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1
	if v != Vector2.ZERO:
		_pan(v.normalized() * delta * cam.size * 0.9)
	cam_pivot.rotation.y = lerp_angle(cam_pivot.rotation.y, cam_target_rot, minf(1.0, delta * 8.0))
	cam_pivot.position.y = lerpf(cam_pivot.position.y, cam_target_y, minf(1.0, delta * 6.0))


# ================================================================== MODE CONSTRUCTION

func _build_ghost() -> void:
	ghost = MeshInstance3D.new()
	ghost.mesh = BoxMesh.new()
	ghost_mat = StandardMaterial3D.new()
	ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost_mat.albedo_color = Color(0.3, 1.0, 0.3, 0.4)
	ghost.material_override = ghost_mat
	ghost.visible = false
	add_child(ghost)


func toggle_build() -> void:
	build_on = not build_on
	_cancel_placement()
	sel_id = -1
	ui["build_panel"].visible = build_on
	ui["build_btn"].button_pressed = build_on
	if build_on:
		close_office()
		show_banner("Mode construction : choisis un objet, R pour tourner, clic pour placer. Clic sur un objet posé pour le déplacer ou le vendre.")
	_refresh_build_panel()


func start_placing(type: String) -> void:
	if money < D.PLACEABLES[type]["prix"]:
		show_banner("Pas assez d'argent.")
		return
	build_type = type
	move_id = -1
	sel_id = -1
	_refresh_build_panel()


func _cancel_placement() -> void:
	build_type = ""
	if move_id >= 0:
		var o := _find(move_id)
		if not o.is_empty():
			o["node"].visible = true
	move_id = -1
	ghost.visible = false
	_refresh_build_panel()


func _mouse_loc_cell() -> void:
	# quel lieu et quelle case sont sous la souris ?
	hover_loc = ""
	var mp := get_viewport().get_mouse_position()
	var origin := cam.project_ray_origin(mp)
	var dir := cam.project_ray_normal(mp)
	var y := D.BASE_Y if view_level == 1 else (ETAGE_Y if etage_view else 0.0)
	var hit = Plane(Vector3.UP, y).intersects_ray(origin, dir)
	if hit == null:
		return
	var hp: Vector3 = hit
	var cell := Vector2i(int(floor(hp.x)), int(floor(hp.z)))
	var locs := ["cave"] if view_level == 1 else (["etage"] if etage_view else ["bar", "entrepot"])
	for loc in locs:
		var g: Array = loc_grid(loc)
		if cell.x >= g[0] - 2 and cell.x < g[1] + 1 and cell.y >= g[2] - 1 and cell.y < g[3] + 2:
			hover_loc = loc
			hover_cell = cell
			return


func _ghost_process() -> void:
	var type := build_type
	if move_id >= 0:
		type = _find(move_id)["type"]
	if not build_on or type == "":
		ghost.visible = false
		return
	_mouse_loc_cell()
	if hover_loc == "":
		ghost.visible = false
		return
	var fp := _footprint(type, build_rot)
	var cell := hover_cell - Vector2i(int(fp.x / 2), int(fp.y / 2))
	hover_cell = cell
	hover_ok = can_place(type, hover_loc, cell, build_rot, move_id)
	if build_type != "" and money < D.PLACEABLES[type]["prix"]:
		hover_ok = false
	(ghost.mesh as BoxMesh).size = Vector3(fp.x - 0.1, 0.25, fp.y - 0.1)
	ghost.position = _center(type, hover_loc, cell, build_rot) + Vector3(0, 0.15, 0)
	ghost_mat.albedo_color = Color(0.3, 1.0, 0.3, 0.45) if hover_ok else Color(1.0, 0.25, 0.2, 0.45)
	ghost.visible = true


func _build_click() -> void:
	if build_type != "":
		if hover_ok:
			place_object(build_type, hover_loc, hover_cell, build_rot, true)
			_after_layout_change()
			if money < D.PLACEABLES[build_type]["prix"]:
				build_type = ""
				ghost.visible = false
		return
	if move_id >= 0:
		if hover_ok:
			var o := _find(move_id)
			for c in _cells(o["type"], o["cell"], o["rot"]):
				occupancy[o["loc"]].erase(c)
			if o["loc"] != hover_loc:
				var np: Node3D = level1 if hover_loc == "cave" else (_etage_parent() if hover_loc == "etage" else level0)
				o["node"].reparent(np)
			o["loc"] = hover_loc
			o["cell"] = hover_cell
			o["rot"] = build_rot
			for c in _cells(o["type"], o["cell"], o["rot"]):
				occupancy[o["loc"]][c] = o["id"]
			_position_object(o)
			o["node"].visible = true
			move_id = -1
			ghost.visible = false
			_after_layout_change()
		return
	# sélection d'un objet déjà posé
	_mouse_loc_cell()
	sel_id = -1
	if hover_loc != "" and occupancy[hover_loc].has(hover_cell):
		sel_id = occupancy[hover_loc][hover_cell]
	_refresh_build_panel()


func start_move(id: int) -> void:
	var o := _find(id)
	if o.is_empty():
		return
	if _object_busy(o):
		show_banner("Impossible : l'objet est utilisé (clients assis ou fournée en cours).")
		return
	move_id = id
	build_rot = o["rot"]
	o["node"].visible = false
	sel_id = -1
	_refresh_build_panel()


func rotate_selected(id: int) -> void:
	var o := _find(id)
	if o.is_empty() or _object_busy(o):
		return
	var nr: int = (int(o["rot"]) + 1) % 4
	if not can_place(o["type"], o["loc"], o["cell"], nr, id):
		show_banner("Pas assez de place pour tourner cet objet ici.")
		return
	for c in _cells(o["type"], o["cell"], o["rot"]):
		occupancy[o["loc"]].erase(c)
	o["rot"] = nr
	for c in _cells(o["type"], o["cell"], o["rot"]):
		occupancy[o["loc"]][c] = o["id"]
	_position_object(o)
	_after_layout_change()


# ================================================================== BOUCLE DE JEU

func _process(delta: float) -> void:
	if booting:
		return
	_camera_process(delta)
	_lod_tick()
	if in_title:
		cam_target_rot += delta * 0.06
	_ghost_process()
	_weather_follow()
	_animate_decorations(delta * maxf(speed_mult, 0.5))
	_cabaret_anim(delta * speed_mult)
	_arrival_process(delta * speed_mult)
	_star_process(delta * speed_mult)
	_update_prod_alerts(delta)
	_etage_vis_t += delta
	if _etage_vis_t > 0.25:
		_etage_vis_t = 0.0
		_etage_visibility()
	var gdt := delta * min_per_sec * speed_mult
	if gdt > 0.0:
		_advance_time(gdt)
		_spawn(gdt)
		_serve(gdt)
		_production(gdt)
		_workers(delta * speed_mult)
		_move_vehicles(delta * speed_mult)
		_move_taxis(delta * speed_mult)
		_mp_process(delta * speed_mult)
		_patrol_process(delta * speed_mult)
		_salon_process()
		pol._runs_process()
		_speak_life(delta * speed_mult)
		_shuttle_dispatch()
		# le seuil se contrôle AVANT la baisse naturelle : une pression qui vient d'atteindre 100 déclenche bien la descente
		# (sauf si un agent de patrouille est déjà en train de régler l'affaire au comptoir : pas de double déclenchement)
		if heat >= 100.0 and not licensed and not _patrol_busy():
			_police_raid()
		heat = maxf(0.0, heat - gdt * 0.03 * (1.0 + 0.25 * sk("ami_flics")) * float(pol.mult("heat_decay")) * (1.0 + empire.coll_bonus("heat_decay")))
		if pianist_playing():
			note_acc += delta * speed_mult
			if note_acc > 1.2:
				note_acc = 0.0
				if view_level == 0:
					_float_text(Vector3(4.6 + randf_range(-0.6, 0.6), 2.0, -12.0), ["♪", "♫", "♬"][randi() % 3], Color(1, 0.9, 0.6))
	if storage_dirty:
		_rebuild_storage()
	autosave_acc += delta
	if autosave_acc > 120.0:
		autosave_acc = 0.0
		save_game()
	_day_night()
	_update_ui(delta)


func _advance_time(gdt: float) -> void:
	var before := game_min
	game_min += gdt
	if int(before / 60.0) != int(game_min / 60.0):
		_hourly()
		_news_later_tick()
		_tripot_hour()
		_casino_hour()
		_cabaret_hour()
		empire.on_hour()
		if rg != null:
			rg.on_hour()
		_bar_event_roll()
	if fmod(before, 1440.0) < 360.0 and fmod(game_min, 1440.0) >= 360.0:
		in_rollover = true
		if chrono != null and chrono.ff_on:
			chrono.credit_day()                   # avance rapide : la recette estimée de la journée sans clients
		var cost := _daily_costs()
		_book_daily_costs()
		var dcost := minf(_daily_dirty_costs(), cost)
		pay_dirty_first(dcost)
		money -= cost - dcost
		var salon_txt := ""
		if annex_level >= 2 or tripot:
			salon_txt = ", arrière-cour : %d visites (%s)" % [int(today["visites"]), _usd(today["salon"])]
		if casino:
			salon_txt += ", casino du sous-sol : %s" % _usd(float(today.get("casino", 0.0)))
		var emp_txt: String = empire.on_day()
		var pol_txt: String = pol.on_day()
		var traf_txt: String = traf.on_day()
		var fif_txt: String = fif.on_day()
		var f40_txt: String = f40.on_day()
		var j_txt: String = jrn.on_day()
		var s6_txt: String = s60.on_day()
		var cp_txt: String = coups.on_day()
		var q_txt: String = qrt.on_day()
		update_veteran_sign()
		for gm in [org, strip, bourse, menace, eur, apg, pres, zur, armes, hq, flics, det, spx, berlin, exports, neg, chr, fet, vg, rg, dlg, mnr, bribes, succ, suivi, trans, chrono]:
			var g_txt: String = gm.on_day()
			if g_txt != "":
				q_txt = (q_txt + ", " + g_txt) if q_txt != "" else g_txt
		empire._show_missions()
		NAT.set_season(season())                       # le feuillage suit les saisons
		if q_txt != "":
			cp_txt = (cp_txt + ", " + q_txt) if cp_txt != "" else q_txt
		if cp_txt != "":
			s6_txt = (s6_txt + ", " + cp_txt) if s6_txt != "" else cp_txt
		if s6_txt != "":
			j_txt = (j_txt + ", " + s6_txt) if j_txt != "" else s6_txt
		if j_txt != "":
			f40_txt = (f40_txt + ", " + j_txt) if f40_txt != "" else j_txt
		if f40_txt != "":
			fif_txt = (f40_txt + ", " + fif_txt) if fif_txt != "" else f40_txt
		var com_txt: String = com.on_day()
		var br_txt: String = brand.on_day()
		if br_txt != "":
			com_txt = (com_txt + ", " + br_txt) if com_txt != "" else br_txt
		reno.on_day()
		var civ_txt: String = civ.on_day()
		if civ_txt != "":
			com_txt = (com_txt + ", " + civ_txt) if com_txt != "" else civ_txt
		if com_txt != "":
			fif_txt = (fif_txt + ", " + com_txt) if fif_txt != "" else com_txt
		if fif_txt != "":
			traf_txt = (traf_txt + ", " + fif_txt) if traf_txt != "" else fif_txt
		var dyn_txt: String = dyn.on_day()
		if dyn_txt != "":
			traf_txt = (traf_txt + ", " + dyn_txt) if traf_txt != "" else dyn_txt
		if traf_txt != "":
			pol_txt = (pol_txt + ", " + traf_txt) if pol_txt != "" else traf_txt
		if pol_txt != "":
			emp_txt = (emp_txt + ", " + pol_txt) if emp_txt != "" else pol_txt
		refresh_speakeasy_sites()
		if emp_txt != "":
			salon_txt += ", " + emp_txt
		wholesale_rate = randf_range(0.8, 1.25)
		show_banner("%s : %d clients, %s de recette%s, %d bouteilles produites, %s de frais" % [date_text(), today["clients"], _usd(today["recette"]), salon_txt, today["produit"], _usd(cost)])
		if money_start < 0.0:
			money_start = money
		var bar_in := float(today["recette"])
		var back_in := float(today["salon"])
		var fam_in: float = empire.last_income
		var net := money - money_start
		var known := 0.0
		for lk in ledger:
			known += float(ledger[lk])
		if absf(net - known) >= 0.01:
			book("achats", net - known)
		finance_hist.append({"j": day, "date": date_text(), "bar": bar_in, "salon": back_in, "famille": fam_in, "frais": cost,
			"autres": net - (bar_in + back_in + fam_in - cost), "net": net, "detail": ledger.duplicate(), "sale": ledger_dirty.duplicate(),
			"clients": int(today["clients"]), "verres": int(today["verres"]), "mat_bar": float(today.get("mat", 0.0)), "ff": chrono != null and chrono.ff_on})
		ledger = {}
		ledger_dirty = {}
		while finance_hist.size() > 30:
			finance_hist.pop_front()
		money_start = money
		day += 1
		_reset_today()
		refresh_police_guards()
		_new_calendar_day()
		in_rollover = false
		_daily_news()
		_auto_restock_wh()
		_morning_advice()
		audio.set_year(int(cal_date()[0]))
		for a in ads_active:
			heat = minf(100.0, heat + float(D.ADS[a]["heat"]) * heat_mult())
		save_game()
	if closed_until > 0.0 and game_min >= closed_until:
		closed_until = -1.0
		show_banner("La police est partie. Joe's peut rouvrir.")


func hour() -> float:
	return fmod(game_min, 1440.0) / 60.0


func night_factor() -> float:
	var st := _sun_times()
	var h := hour()
	if h < st.x - 1.0 or h > st.y + 1.0:
		return 1.0
	if h > st.x + 1.0 and h < st.y - 1.0:
		return 0.0
	if h <= st.x + 1.0:
		return clampf(1.0 - (h - (st.x - 1.0)) / 2.0, 0.0, 1.0)
	return clampf((h - (st.y - 1.0)) / 2.0, 0.0, 1.0)


func _day_night() -> void:
	var n := night_factor()
	var h := hour()
	var stt := _sun_times()
	var elev := sin(clampf((h - stt.x) / (stt.y - stt.x), -0.3, 1.3) * PI)
	if weather != "clair":
		elev *= 0.45
	sun.rotation = Vector3(-maxf(0.08, elev) * 1.2, deg_to_rad(-30.0 + (h - 12.0) * 6.0), 0)
	sun.light_energy = clampf(elev * 1.3, 0.0, 1.2) if view_level == 0 else 0.0
	sun.light_color = Color(1.0, 0.95, 0.85).lerp(Color(1.0, 0.55, 0.3), clampf(1.0 - elev * 2.0, 0.0, 1.0))
	moon.light_energy = n * 0.45 if view_level == 0 else 0.0
	# contre-jour froid à l'opposé du soleil : les faces à l'ombre gardent du relief
	fill_light.rotation = Vector3(-0.5, sun.rotation.y + PI, 0)
	fill_light.light_energy = (lerpf(0.22, 0.28, n) if view_level == 0 else 0.0)
	# la pluie mouille les pavés : ils brillent et reflètent les néons
	var wet := weather == "pluie" and view_level == 0
	env.ssr_enabled = wet and String(options.get("qualite", "haute")) == "haute"
	if road_mat != null:
		road_mat.roughness = 0.22 if wet else 0.9
	if walk_mat != null:
		walk_mat.roughness = 0.45 if wet else 0.9
	# les néons rayonnent davantage la nuit
	env.glow_intensity = lerpf(0.25, 0.8, n)
	if view_level == 1:
		env.background_color = Color(0.02, 0.02, 0.025)
		env.ambient_light_color = Color(0.45, 0.42, 0.4)
		env.ambient_light_energy = 0.35
		env.adjustment_brightness = 1.0
		env.adjustment_saturation = 0.88
	else:
		env.background_color = Color(0.55, 0.68, 0.85).lerp(Color(0.03, 0.04, 0.09), n)
		# aube et crépuscule : le ciel rosit et s'orange quand le soleil est bas
		var tw_k := clampf(1.0 - absf(elev) * 3.2, 0.0, 1.0) * (0.0 if weather != "clair" else 1.0)
		env.background_color = env.background_color.lerp(Color(0.92, 0.5, 0.36), tw_k * 0.55)
		# nuit bleutée mais lisible : on distingue toujours les façades et les toits
		env.ambient_light_color = Color(0.75, 0.75, 0.8).lerp(Color(0.42, 0.5, 0.78), n)
		env.ambient_light_energy = lerpf(0.55, 0.52, n)
		# temps gris : image un peu plus sombre et terne, sans voile
		var grey := weather != "clair"
		if weather == "neige":
			env.ambient_light_energy = lerpf(0.70, 0.55, n)
		env.adjustment_brightness = lerpf(1.04, 0.94, n) if weather == "neige" else (0.94 if grey else 1.0)
		env.adjustment_saturation = 0.79 if grey else 0.91
		env.adjustment_contrast = 1.12 if grey else 1.06
	window_lit_mat.emission_energy_multiplier = lerpf(0.05, 1.6, n)
	# les fenêtres s'allument et s'éteignent au fil de la soirée
	var eve_on := h >= 17.5 and h < 23.0
	var late_on := h >= 20.5 or h < 1.5
	window_eve_mat.emission_energy_multiplier = lerpf(0.05, 1.6, n) if eve_on else 0.03
	window_late_mat.emission_energy_multiplier = lerpf(0.05, 1.5, n) if late_on else 0.03
	if lamp_halo_mat != null:
		lamp_halo_mat.albedo_color = Color(1.0, 0.78, 0.45, n * 0.55 if view_level == 0 else 0.0)
	env.fog_enabled = view_level == 0
	env.fog_light_color = env.background_color.lerp(Color(0.12, 0.15, 0.24), n * 0.5)
	street_lamp_glass.emission_energy_multiplier = lerpf(0.08, 2.8, n)
	# phares et feux arrière des voitures qui roulent
	if head_mat != null:
		head_mat.emission_energy_multiplier = lerpf(0.0, 3.0, n)
		tail_mat.emission_energy_multiplier = lerpf(0.2, 2.6, n)
		beam_mat.albedo_color = Color(1.0, 0.9, 0.65, n * 0.4 if view_level == 0 else 0.0)
	for l in lamps.duplicate():
		if not is_instance_valid(l):
			lamps.erase(l)
			continue
		l.light_energy = n * 2.8
	if fireflies != null and is_instance_valid(fireflies):
		fireflies.emitting = n > 0.55 and season() == "été" and weather == "clair"
	var flick := 1.0 if randf() > 0.01 else 0.3
	for e in shop_neons.duplicate():
		if not is_instance_valid(e["label"]):
			shop_neons.erase(e)
			continue
		var sc: Color = e["col"]
		# une enseigne sur cinq grésille : de petites coupures, plus marquées la nuit
		var fl: bool = bool(e["flick"]) or (e["label"] as Node).get_instance_id() % 5 == 0
		var k := (0.3 + n * 0.8) * (0.25 if fl and randf() < (0.06 if n > 0.5 else 0.02) else 1.0)
		e["label"].modulate = Color(sc.r * k, sc.g * k, sc.b * k, 1.0)
	for s in neon_signs.duplicate():
		if not is_instance_valid(s):
			neon_signs.erase(s)
			continue
		s.modulate = Color(0.6, 0.15, 0.12).lerp(Color(2.4, 0.5, 0.4), maxf(n, 0.2) * flick) if bar_open() else Color(0.2, 0.08, 0.08)


func bar_open() -> bool:
	return is_open and closed_until < 0.0


# ================================================================== CLIENTS

func _spawn(gdt: float) -> void:
	var h := hour()
	var rate := 0.22
	if h >= 18.0 or h < 2.0:
		rate = 0.32
	elif h >= 2.0 and h < 7.0:
		rate = 0.05
	if season() == "hiver":
		rate *= 0.8
	elif season() == "été":
		rate *= 1.1
	if weather != "clair":
		rate *= 0.75
	rate *= (1.0 + (ad_mult("ouvrier") - 1.0) * 0.4) * mod("passants")
	if qrt != null:
		rate *= float(qrt.passants_bonus())
	spawn_acc += gdt * rate
	while spawn_acc >= 1.0:
		spawn_acc -= 1.0
		_spawn_passerby(false)
	side_acc += gdt * (rate * 0.55 + (0.12 if salon_open() else 0.0))
	while side_acc >= 1.0:
		side_acc -= 1.0
		_spawn_side_walker()
	# la police militaire fait sa ronde dans Joe's les soirs où elle patrouille (années de guerre)
	if f40 != null and bool(f40.mp_pending) and h >= 19.0 and bar_open() and view_level == 0:
		f40.mp_pending = false
		_spawn_mp_patrol()
	car_acc += gdt * 0.13
	if car_acc >= 1.0:
		car_acc = 0.0
		_spawn_car()
	# des voitures qui viennent des pavillons par Lakeside Avenue, ou qui y rentrent
	route_acc += gdt * 0.035
	if route_acc >= 1.0:
		route_acc = 0.0
		_spawn_route_car()
	_special_traffic(gdt)
	# des promeneurs sur les autres trottoirs (ils n'entrent nulle part : ils animent la ville)
	flane_acc += gdt * rate * 0.8
	while flane_acc >= 1.0:
		flane_acc -= 1.0
		_spawn_flaneur()
	# de temps en temps, un taxi dépose un client devant Joe's (plus souvent avec les pourboires ou les panneaux de toit)
	if bar_open() and not street_closed:
		var tr := 0.012 * (1.6 if h >= 18.0 or h < 2.0 else 1.0)
		if "taxis" in ads_active:
			tr *= 1.6
		if "toit_taxi" in ads_active:
			tr *= 2.5
		taxi_acc += gdt * tr
		if taxi_acc >= 1.0:
			taxi_acc = 0.0
			if taxis.size() < 2:
				_spawn_taxi()


func _client_mix() -> Dictionary:
	var chic := clampf((prestige - 4) * 0.04, 0.0, 0.35)
	var gang := 0.18
	return {"chic": chic, "gangster": gang, "ouvrier": 1.0 - chic - gang}


func _pick_ctype() -> String:
	var mix := _client_mix()
	var r := randf()
	for k in mix:
		r -= mix[k]
		if r <= 0.0:
			return k
	return "ouvrier"


func _count_people(states: Array, inside: bool) -> int:
	# compte les personnages dont l'état est (inside = true) ou n'est pas (inside = false) dans la liste
	var n := 0
	for x in people:
		if is_instance_valid(x) and (String(x.state) in states) == inside:
			n += 1
	return n


const SIDE_STATES := ["side_walk", "deco_in", "flane"]


func _spawn_passerby(anywhere: bool) -> void:
	# la limite ne compte que les passants de State Street et les clients de Joe's
	# (les promeneurs de Maxwell Street et les clients des speakeasies ont leur propre limite)
	var cap := int(75.0 * passants_mult())
	if _count_people(SIDE_STATES, false) > cap:
		# des personnages supprimés ailleurs peuvent rester dans la liste et bloquer l'arrivée des passants
		people = people.filter(func(x): return is_instance_valid(x) and not x.is_queued_for_deletion())
	if _count_people(SIDE_STATES, false) > cap:
		return
	var ct := _pick_ctype()
	var cd: Dictionary = D.CLIENTS[ct]
	var p = PERSON.new()
	level0.add_child(p)
	var coats: Array = cd["coats"]
	if f40 != null and f40.gi_on() and ct != "chic" and randf() < 0.35:
		# soldats et marins en permission
		if randf() < 0.4:
			p.setup(self, "passant", Color(0.9, 0.9, 0.92), Color(0.95, 0.95, 0.95), "marin")
		else:
			p.setup(self, "passant", Color(0.36, 0.38, 0.24), Color(0.3, 0.32, 0.2), "calot")
	else:
		p.setup(self, "passant", coats[randi() % coats.size()], cd["hat_col"], cd["hat"] if randf() < 0.9 else "none")
	p.ctype = ct
	p.pref = _pick_pref(ct)
	var left := randf() < 0.5
	var z := STREET_Z + randf_range(-0.5, 0.6)
	var start := Vector3(-STREET_END if left else STREET_END, 0, z)
	var end := Vector3(STREET_END if left else -STREET_END, 0, z)
	if anywhere:
		start.x = randf_range(-STREET_END, STREET_END)
	p.position = start
	p.exit_point = end
	if (left and start.x < DOOR_X) or (not left and start.x > DOOR_X):
		p.go([Vector3(DOOR_X, 0, z)])
	else:
		p.checked_door = true
		p.go([end])
	people.append(p)


func _price_ok(ct: String, sp: String) -> float:
	var cd: Dictionary = D.CLIENTS[ct]
	var ratio: float = prices[sp] / (D.REF_PRICE[sp] * era_price_mult() * float(cd["budget"]) * (1.0 + prestige * 0.02) * tolerance() * float(quality[sp]))
	return clampf(1.5 - (ratio - 0.85) * float(cd["sens"]) * 2.0, 0.05, 1.5)


func entry_chance(ct: String, sp: String) -> float:
	if not bar_open():
		return 0.0
	var h := hour()
	var hf := 0.32
	if h >= 18.0 or h < 2.0:
		hf = 1.0
	elif h >= 2.0 and h < 6.0:
		hf = 0.4
	var bonus := (1.0 + prestige * 0.03) * (1.0 - 0.05 * glass_broken_count())
	if parking:
		bonus *= D.PARKING_BONUS
	if parking_ext:
		bonus *= 1.06
	if pianist_playing():
		bonus *= 1.35 * trait_avg("pianiste", "piano")
	if _has_jukebox():
		bonus *= 1.08
	bonus *= (1.0 + 0.08 * sk("charisme")) * mod("clients") * cab_mult("clients") * decor_mult(ct)
	if ct == "chic" and jrn != null and jrn.star_on():
		bonus *= 1.0 + float(jrn.star_chic())
	elif ct == "chic" and show_on and ED.ACTS.has(act):
		bonus *= 1.0 + float(ED.ACTS[act].get("chic", 0.0))
	if ct == "chic" and prestige < 6:
		bonus *= 0.15
	return clampf(0.32 * hf * _price_ok(ct, sp) * reputation * bonus * _era_entry_mult(ct) * ad_mult(ct), 0.0, 0.92)


func _free_seat() -> String:
	var opts := []
	for k in seats:
		var tk = seats[k]["taken"]
		if tk != null and (not is_instance_valid(tk) or tk.is_queued_for_deletion() or (not people.has(tk) and tk != patrol.get("cop", null))):
			# place réservée par un client qui n'existe plus : on la libère
			seats[k]["taken"] = null
			tk = null
		if tk == null:
			opts.append(k)
	if opts.is_empty():
		return ""
	return opts[randi() % opts.size()]


func on_person_arrived(p) -> void:
	if not arrival.is_empty() and p == arrival.get("walker"):
		_arrival_walked()
		return
	match p.state:
		"walk":
			if not p.checked_door:
				p.checked_door = true
				var s := _free_seat()
				if s != "" and ((p.has_meta("taxi_ad") and bar_open()) or randf() < entry_chance(p.ctype, p.pref)):
					seats[s]["taken"] = p
					p.seat = s
					p.state = "to_seat"
					p.climb = true
					if s.begins_with("u"):
						p.go(_etage_up_path() + [seats[s]["pos"]])
					else:
						p.go([door_front, door_in, seats[s]["pos"]])
					today["clients"] += 1
					return
				p.go([p.exit_point])
			else:
				_remove(p)
		"to_seat":
			p.state = "wait_order"
			p.waited = 0.0
			p.patience = randf_range(20.0, 40.0) * ((1.4 * trait_avg("serveuse", "patience")) if int(staff["serveuse"]) > 0 else 1.0)
			p.sit(true)
			order_queue.append(p)
		"leaving":
			_remove(p)
		"deliver":
			var c = p.target
			p.target = null
			if c != null and is_instance_valid(c):
				_complete_serve(c)
			p.state = "return"
			p.go([p.home])
		"return":
			p.state = "idle"
		"pub":
			p.go([Vector3(-p.position.x, 0, 1.6)])
		"mp_back":
			_mp_back(p)
		"side_walk":
			_side_walker_arrived(p)
		"flane":
			_remove(p)
		"to_salon":
			_salon_enter(p)
		"cop_talk":
			_patrol_cop_arrived(p)
		"cop_back":
			_patrol_cop_back(p)
		"cop_drink_go":
			_patrol_cop_seated(p)
		"deco_in":
			_speak_sit(p)


func _serve(gdt: float) -> void:
	for s in serving.duplicate():
		s["t"] -= gdt
		if s["t"] <= 0.0:
			serving.erase(s)
			var c = s["client"]
			if not (is_instance_valid(c) and c.state == "wait_order"):
				continue
			var at_table: bool = not String(c.seat).begins_with("c") and not String(c.seat).begins_with("u")
			var w = _idle_waitress() if at_table else null
			if w != null:
				w.state = "deliver"
				w.target = c
				var sp: Vector3 = seats[c.seat]["pos"] if seats.has(c.seat) else c.position
				w.go([sp + Vector3(0, 0, 0.55)])
				c.state = "served_soon"
			else:
				_complete_serve(c)
	while serving.size() < int(staff["barman"]) and not order_queue.is_empty():
		var c2 = order_queue.pop_front()
		if is_instance_valid(c2) and c2.state == "wait_order":
			var at_table2: bool = not String(c2.seat).begins_with("c")
			var t := 2.0 * trait_avg("barman", "service")
			if at_table2 and int(staff["serveuse"]) == 0:
				t *= 2.0
			serving.append({"client": c2, "t": t})
	reputation = lerpf(reputation, 0.5 + satisfaction, 0.002)


func _idle_waitress():
	for w in waitress_nodes:
		if w.state == "idle":
			return w
	return null


func _complete_serve(c) -> void:
	if not is_instance_valid(c) or c.state == "leaving":
		return
	var sp: String = c.pref
	if verres[sp] <= 0:
		sp = _best_stock()
	if verres[sp] <= 0:
		_float_text(c.global_position + Vector3(0, 2.0, 0), "Plus d'alcool !", Color(1, 0.4, 0.3))
		_client_leaves(c)
		return
	var cd: Dictionary = D.CLIENTS[c.ctype]
	verres[sp] -= 1
	var pr: float = prices[sp]
	var ratio: float = pr / (D.REF_PRICE[sp] * era_price_mult() * float(cd["budget"]) * (1.0 + prestige * 0.02) * tolerance() * float(quality[sp]))
	var happy: float = 1.15 - c.waited / c.patience * 0.6 - maxf(0.0, ratio - 1.0) * 0.8 * float(cd["sens"]) - (0.15 if sp != c.pref else 0.0)
	happy += prestige * 0.01 + (float(quality[sp]) - 1.0) * 0.3
	if c.ctype == "chic" and pianist_playing():
		happy += 0.15
	happy = clampf(happy, 0.0, 1.0)
	var tip := pr * float(cd["tip"]) * happy * trait_avg("barman", "pourboire") * (trait_avg("serveuse", "pourboire") if not String(c.seat).begins_with("c") else 1.0)
	pr *= 1.0 - trait_avg("barman", "vol", 0.0)
	var tax := (pr + tip) * D.LICENSE_TAX if licensed else 0.0
	money += pr + tip - tax
	book("bar", pr + tip - tax)
	today["verres"] += 1
	today["recette"] += pr + tip - tax
	today["pourboires"] += tip
	xp_gain("verre")
	stat_add("verres")
	if not licensed:
		empire.dirty_income(pr + tip)
	if view_level == 0 and randf() < 0.5:
		play_sfx("clink", -14.0)
	heat = minf(100.0, heat + (0.45 + float(cd["heat"])) * heat_mult())
	c.drinks += 1
	satisfaction = lerpf(satisfaction, happy, 0.08)
	c.state = "drinking"
	c.timer = randf_range(15.0, 35.0)
	if int(verres[sp]) % 10 == 0:
		storage_dirty = true
	_float_text(c.global_position + Vector3(0, 2.0, 0), "%s +%s" % [D.SPIRIT_NAME[sp], _usd(pr + tip)], Color(0.6, 1.0, 0.5))


func on_client_finished_drink(c) -> void:
	if c.drinks < 4 and randf() < 0.4 * satisfaction and bar_open():
		c.state = "wait_order"
		c.waited = 0.0
		order_queue.append(c)
	elif _salon_wants(c.ctype, 1.0 + c.drinks * 0.2):
		_send_bar_client_to_salon(c)
	else:
		_client_leaves(c)


func on_client_gave_up(c) -> void:
	satisfaction = lerpf(satisfaction, 0.0, 0.1)
	today["partis"] += 1
	_float_text(c.global_position + Vector3(0, 2.0, 0), "Trop long !", Color(1, 0.5, 0.3))
	_client_leaves(c)


func _client_leaves(c) -> void:
	order_queue.erase(c)
	if String(c.seat) != "" and seats.has(c.seat):
		seats[c.seat]["taken"] = null
	c.seat = ""
	c.sit(false)
	c.state = "leaving"
	if c.position.y > 2.0:
		c.go(_etage_down_path() + [c.exit_point])
	else:
		c.go([door_in, door_front, c.exit_point])


func _remove(p) -> void:
	people.erase(p)
	order_queue.erase(p)
	p.queue_free()


# ================================================================== VÉHICULES, LIVRAISONS, NAVETTE

func civilian_traffic_color() -> Color:
	var palette: Array[Color] = [
		Color(0.06, 0.06, 0.07), Color(0.26, 0.08, 0.06),
		Color(0.10, 0.20, 0.12), Color(0.10, 0.13, 0.24),
		Color(0.38, 0.30, 0.21), Color(0.26, 0.28, 0.27),
	]
	if _after(1950, 1, 1):
		palette.append_array([
			Color(0.58, 0.13, 0.10), Color(0.14, 0.42, 0.48),
			Color(0.87, 0.82, 0.68), Color(0.26, 0.34, 0.57),
			Color(0.47, 0.58, 0.40),
		])
	return palette.pick_random()


func _spawn_car() -> void:
	if street_funeral:
		return                                        # obsèques : tout le trajet du cortège est fermé
	if street_closed and randf() < 0.75:
		return                                        # rue fermée : presque plus personne ne passe
	var dir := 1.0 if randf() < 0.5 else -1.0
	# 60 % sur State Street, 25 % sur Maxwell Street, 15 % dans la ruelle
	var r := randf()
	var axis := "x"
	var pos := Vector3(WEST_END if dir > 0.0 else 55.0, 0, 7.0 if dir > 0.0 else LANE_W)
	var rot := 0.0 if dir > 0.0 else PI
	if street_closed:
		r = 0.9                                       # seulement la ruelle
	if r > 0.76:                                      # la ruelle O'Leary voit passer un peu plus de monde
		pos = Vector3(-55.0 * dir, 0, D.BACK_Z + (1.5 if dir > 0.0 else -1.5))
	elif r > 0.6:
		axis = "z"
		pos = Vector3(D.CROSS_X + (-1.5 if dir > 0.0 else 1.5), 0, -56.0 if dir > 0.0 else 46.0)
		rot = -PI / 2.0 if dir > 0.0 else PI / 2.0
	if _occupied(pos, 9.0):
		return                                        # un véhicule vient d'apparaître là : pas deux voitures l'une dans l'autre
	var c: Node3D
	var rc: Color = civilian_traffic_color()
	var clen := 4.6
	if randf() < 0.2:
		c = P.truck(level0, pos, rot, randf() < 0.5, rc)
		clen = TRUCK_LEN
	else:
		# les modèles suivent l'époque : les nouveautés arrivent, les vieilles voitures disparaissent peu à peu
		c = street_car(street_model(), level0, pos, rot, rc)
	car_lights(c, clen)
	# vitesses variées : les camions sont plus lents, certains conducteurs sont pressés
	var spd := randf_range(4.8, 6.3) if clen == TRUCK_LEN else randf_range(6.0, 9.5)
	cars.append({"node": c, "dir": dir, "axis": axis, "speed": spd, "v": spd * 0.8})
	if randf() < 0.05 and view_level == 0:
		play_sfx("horn", -12.0)
	elif randf() < 0.35 and view_level == 0:
		play_sfx("engine", -14.0)

func _spawn_mp_patrol(mode := "") -> void:
	# deux MP arrivent en jeep Willys ou chacun sur sa Harley-Davidson kaki, se garent devant Joe's,
	# font le tour de la salle à la recherche de permissionnaires en retard, puis remontent et repartent
	if not mp_run.is_empty():
		return
	var by_jeep := (randf() < 0.5) if mode == "" else mode == "jeep"
	var vehs: Array = []
	var stops: Array = []
	var mps: Array = []
	if by_jeep:
		vehs.append(P.jeep(level0, Vector3(56.0, 0, LANE_W), PI, Color(0.33, 0.35, 0.22)))
		stops.append(-8.6)
	else:
		for k in 2:
			vehs.append(P.harley(level0, Vector3(56.0 + k * 3.0, 0, LANE_W), PI))
			stops.append(-7.4 - k * 2.2)
	for i in 2:
		var p = PERSON.new()
		var v: Node3D = vehs[0] if by_jeep else vehs[i]
		v.add_child(p)
		p.setup(self, "mp", Color(0.36, 0.38, 0.24), Color(0.95, 0.95, 0.92), "casque_mp")
		p.speed = 1.05
		p.state = "mp_ride"
		p.position = Vector3(-0.15, 0.05, 0.32 - i * 0.64) if by_jeep else Vector3(-0.25, 0.12, 0.0)
		p.rotation.y = PI / 2.0
		p.sit(true)
		mps.append(p)
	mp_run = {"vehs": vehs, "stops": stops, "mps": mps, "state": "in", "back": 0, "jeep": by_jeep}
	if view_level == 0:
		play_sfx("engine", -10.0)


func _mp_process(dt: float) -> void:
	if mp_run.is_empty() or dt <= 0.0:
		return
	var vehs: Array = mp_run["vehs"]
	for v0 in vehs:
		if not is_instance_valid(v0):
			_mp_end()
			return
	match String(mp_run["state"]):
		"in":
			var done := true
			for k in vehs.size():
				var v: Node3D = vehs[k]
				var sx: float = mp_run["stops"][k]
				var before := v.position.x
				v.position.x = move_toward(v.position.x, sx, maxf(1.2, absf(v.position.x - sx) * 0.9) * dt + 0.2 * dt)
				if absf(v.position.x - sx) < 9.0:
					v.position.z = move_toward(v.position.z, CURB_Z, 1.4 * dt)
				P.spin_wheels(v, absf(v.position.x - before))
				if absf(v.position.x - sx) > 0.05 or absf(v.position.z - CURB_Z) > 0.05:
					done = false
			if done:
				_mp_dismount()
		"out":
			for v2 in vehs:
				var b2: float = v2.position.x
				v2.position.x -= 7.0 * dt
				v2.position.z = move_toward(v2.position.z, LANE_W, 1.6 * dt)
				P.spin_wheels(v2, absf(v2.position.x - b2))
			if vehs[0].position.x < WEST_END:
				_mp_end()


func _mp_dismount() -> void:
	mp_run["state"] = "inside"
	var by_jeep: bool = mp_run["jeep"]
	var vehs: Array = mp_run["vehs"]
	for i in mp_run["mps"].size():
		var p = mp_run["mps"][i]
		var v: Node3D = vehs[0] if by_jeep else vehs[i]
		var spot := Vector3(v.position.x + (0.4 - i * 0.8 if by_jeep else 0.0), 0, STREET_Z + 0.4)
		v.remove_child(p)
		level0.add_child(p)
		p.position = spot
		p.rotation = Vector3.ZERO
		p.sit(false)
		p.state = "mp_back"
		p.go([Vector3(DOOR_X - 0.6 + i * 0.4, 0, STREET_Z), door_front, door_in, Vector3(-1.6 + i * 0.8, 0, -6.0), Vector3(-0.8 + i * 1.6, 0, -11.0), Vector3(1.4 - i * 0.6, 0, -7.0), door_in, door_front, spot])
		p.set_meta("mp_spot", i)
		people.append(p)
	show_banner("Deux MP en casque blanc entrent dans Joe's : ils cherchent des permissionnaires en retard et des déserteurs.")


func _mp_back(p) -> void:
	# un MP a fini sa ronde : il remonte en selle
	people.erase(p)
	var by_jeep: bool = mp_run.get("jeep", true)
	var vehs: Array = mp_run.get("vehs", [])
	var i := int(p.get_meta("mp_spot", 0))
	if vehs.is_empty():
		p.queue_free()
		return
	var v: Node3D = vehs[0] if by_jeep else vehs[mini(i, vehs.size() - 1)]
	level0.remove_child(p)
	v.add_child(p)
	p.position = Vector3(-0.15, 0.05, 0.32 - i * 0.64) if by_jeep else Vector3(-0.25, 0.12, 0.0)
	p.rotation.y = PI / 2.0
	p.sit(true)
	p.state = "mp_ride"
	mp_run["back"] = int(mp_run["back"]) + 1
	if int(mp_run["back"]) >= mp_run["mps"].size():
		mp_run["state"] = "out"
		if view_level == 0:
			play_sfx("engine", -10.0)


func _mp_end() -> void:
	for v in mp_run.get("vehs", []):
		if is_instance_valid(v):
			v.queue_free()
	for p in mp_run.get("mps", []):
		people.erase(p)
	mp_run = {}


func _spawn_taxi() -> void:
	var pos := Vector3(56.0, 0, LANE_W)
	# jaune comme à New York, ou vert et crème comme les Checker de Chicago
	var yellow := randf() < 0.7
	var col := Color(0.96, 0.74, 0.1) if yellow else Color(0.1, 0.36, 0.2)
	var top := Color(0.96, 0.74, 0.1) if yellow else Color(0.92, 0.88, 0.74)
	var car: Node3D = P.taxi(level0, pos, PI, col, top, "toit_taxi" in ads_active)
	car_lights(car, 4.3)
	# s'il y a déjà un taxi à l'arrêt (ou qui y va), celui-ci se gare derrière lui, pas dedans
	var k := 0
	for tx0 in taxis:
		if int(tx0["i"]) <= 2:
			k += 1
	var stop := Vector3(TAXI_STOP_X + 5.5 * k, 0, CURB_Z)
	taxis.append({"node": car, "wp": [Vector3(stop.x + 11.0, 0, LANE_W), stop, Vector3(stop.x - 3.0, 0, LANE_W), Vector3(TAXI_STOP_X - 9.0, 0, LANE_W), Vector3(WEST_END, 0, LANE_W)], "i": 0, "t": 0.0, "dropped": false})
	if view_level == 0 and randf() < 0.5:
		play_sfx("horn", -14.0)


func _drop_taxi_client(car: Node3D) -> void:
	var ct := "chic" if randf() < 0.45 else _pick_ctype()
	var cd: Dictionary = D.CLIENTS[ct]
	var p = PERSON.new()
	level0.add_child(p)
	var coats: Array = cd["coats"]
	p.setup(self, "passant", coats[randi() % coats.size()], cd["hat_col"], cd["hat"])
	p.ctype = ct
	p.pref = _pick_pref(ct)
	if "toit_taxi" in ads_active:
		p.set_meta("taxi_ad", true)
	p.position = Vector3(car.position.x - 0.4, 0, 1.45)
	p.exit_point = Vector3(-STREET_END, 0, STREET_Z)
	p.go([Vector3(DOOR_X, 0, STREET_Z)])
	people.append(p)


## les véhicules qui roulent sur la carte (circulation, itinéraires, taxis, camions)
func _vehicle_nodes() -> Array:
	var out: Array = []
	for c in cars:
		out.append(c["node"])
	for rc in route_cars:
		out.append(rc["node"])
	for tx in taxis:
		out.append(tx["node"])
	for t in trucks:
		out.append(t["node"])
	# la police militaire garée devant Joe's
	if not mp_run.is_empty():
		for v in mp_run.get("vehs", []):
			out.append(v)
	# la course-poursuite en cours (la circulation s'arrête derrière)
	if pursuit != null and pursuit.active:
		out.append_array(pursuit.vehicles())
	return out


var _veh_cache: Array = []
var _veh_frame := -1


## un véhicule de même sens juste devant, dans la même file ? on attend (plus de voitures qui se traversent)
## les véhicules de la scène, recalculés une fois par image
func _veh_list() -> Array:
	var f := Engine.get_process_frames()
	if f != _veh_frame:
		_veh_frame = f
		_veh_cache = _vehicle_nodes()
	return _veh_cache


func _blocked(n: Node3D, gap := 6.0) -> bool:
	if n == null or not is_instance_valid(n):
		return false
	_veh_list()
	var fwd := n.global_transform.basis.x
	fwd.y = 0.0
	if fwd.length() < 0.01:
		return false
	fwd = fwd.normalized()
	if pursuit != null and pursuit.yield_near(n):
		return true                                    # sirène toute proche : on se range et on attend
	if circ != null and circ.stop_dist(n, fwd, _veh_ext(n).y) < 1.0:
		return true                                    # feu rouge, STOP ou carrefour occupé
	for m in _veh_cache:
		if m == n or not is_instance_valid(m):
			continue
		var rel: Vector3 = (m as Node3D).position - n.position
		rel.y = 0.0
		var ahead := rel.dot(fwd)
		if absf(ahead) <= 0.5 and rel.length() < 1.0 and m.get_instance_id() < n.get_instance_id():
			var mf0 := (m as Node3D).global_transform.basis.x
			if mf0.dot(fwd) > 0.3:
				return true                            # superposés : le plus récent laisse partir l'autre
		if ahead <= 0.5:
			continue
		if (rel - fwd * ahead).length() > 1.3:
			continue
		# distance de centre à centre selon la vraie longueur des deux véhicules (le camion F-6 fait 6,35 m)
		if ahead > maxf(gap, _veh_ext(n).y + _veh_ext(m as Node3D).x + 1.0):
			continue
		var mf := (m as Node3D).global_transform.basis.x
		mf.y = 0.0
		if mf.normalized().dot(fwd) > 0.3:
			return true
	return false


## la place libre devant un véhicule (jusqu'au pare-chocs de celui de devant, ou jusqu'à la ligne d'arrêt) ; INF si rien
func _free_dist(n: Node3D) -> float:
	var fwd := n.global_transform.basis.x
	fwd.y = 0.0
	if fwd.length() < 0.01:
		return INF
	fwd = fwd.normalized()
	if pursuit != null and pursuit.yield_near(n):
		return 0.0                                     # sirène toute proche : on se range et on attend
	var ext := _veh_ext(n)
	var best := INF
	for m in _veh_list():
		if m == n or not is_instance_valid(m):
			continue
		var rel: Vector3 = (m as Node3D).position - n.position
		rel.y = 0.0
		var ahead := rel.dot(fwd)
		if absf(ahead) <= 0.5 and rel.length() < 1.0 and m.get_instance_id() < n.get_instance_id():
			return 0.0                                 # superposés : le plus récent laisse partir l'autre
		if ahead <= 0.5 or ahead > 40.0 or (rel - fwd * ahead).length() > 1.3:
			continue
		var mf := (m as Node3D).global_transform.basis.x
		mf.y = 0.0
		if mf.normalized().dot(fwd) <= 0.3:
			continue
		best = minf(best, ahead - ext.y - _veh_ext(m as Node3D).x)
	if circ != null:
		best = minf(best, circ.stop_dist(n, fwd, ext.y))
	return best


## feux stop : les deux feux arrière s'allument franchement quand le véhicule freine ou attend
func _brake_lights(n: Node3D, on: bool) -> void:
	if bool(n.get_meta("braking", false)) == on:
		return
	n.set_meta("braking", on)
	if brake_mat == null:
		brake_mat = P.emissive(Color(1.0, 0.08, 0.04), 2.6)
	for tl in n.get_meta("tails", []):
		if is_instance_valid(tl):
			(tl as MeshInstance3D).material_override = brake_mat if on else null


## porte-à-faux du véhicule le long de son axe : x = arrière (depuis le centre), y = avant ; calculé une fois
## sur le modèle, sans les faisceaux des phares
func _veh_ext(m: Node3D) -> Vector2:
	if m.has_meta("veh_ext"):
		return m.get_meta("veh_ext")
	var out := Vector2(2.5, 2.5)
	var first := true
	var stack: Array = [m]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		stack.append_array(nd.get_children())
		if nd is MeshInstance3D and (nd as MeshInstance3D).mesh != null and (nd as MeshInstance3D).mesh != beam_mesh:
			var t := Transform3D.IDENTITY
			var cur: Node = nd
			while cur != m and cur != null:
				t = (cur as Node3D).transform * t
				cur = cur.get_parent()
			var bb: AABB = t * (nd as MeshInstance3D).get_aabb()
			if first:
				out = Vector2(-bb.position.x, bb.end.x)
				first = false
			else:
				out = Vector2(maxf(out.x, -bb.position.x), maxf(out.y, bb.end.x))
	out = Vector2(clampf(out.x, 1.0, 4.5), clampf(out.y, 1.0, 4.5))
	m.set_meta("veh_ext", out)
	return out


## la file vers l'ouest est-elle libre derrière (à l'est de) x ? pour un taxi qui quitte le trottoir
func _lane_clear(x: float, lane_z: float, me: Node3D = null) -> bool:
	for m in _vehicle_nodes():
		if not is_instance_valid(m) or m == me:
			continue
		var p: Vector3 = (m as Node3D).position
		if absf(p.z - lane_z) < 1.3 and p.x > x - 2.0 and p.x < x + 14.0:
			var mf := (m as Node3D).global_transform.basis.x
			if mf.x < -0.3:
				return false
	return true


func _move_taxis(dt: float) -> void:
	for tx in taxis.duplicate():
		var car: Node3D = tx["node"]
		if car == null or not is_instance_valid(car):
			taxis.erase(tx)
			continue
		if float(tx["t"]) > 0.0:
			tx["t"] = float(tx["t"]) - dt                  # arrêté le long du trottoir, le temps de payer la course
			continue
		# encore le long du trottoir : il met son clignotant et attend un trou dans la circulation (une fois parti, il ne s'arrête plus)
		if bool(tx.get("dropped", false)) and int(tx["i"]) == 2 and absf(car.position.z - CURB_Z) < 0.3 and not _lane_clear(car.position.x, LANE_W, car):
			continue
		if _blocked(car):
			continue
		var wp: Array = tx["wp"]
		var i := int(tx["i"])
		if i >= wp.size():
			car.queue_free()
			taxis.erase(tx)
			continue
		var tgt: Vector3 = wp[i]
		var to := tgt - car.position
		to.y = 0.0
		var dist := to.length()
		var step := 7.5 * dt * (0.5 if i == 1 else 1.0)
		if dist <= step:
			car.position = tgt
			tx["i"] = i + 1
			if i == 1 and not bool(tx["dropped"]):
				tx["dropped"] = true
				tx["t"] = 2.2
				_drop_taxi_client(car)
			continue
		var dir := to / dist
		car.position += dir * step
		car.rotation.y = lerp_angle(car.rotation.y, atan2(-dir.z, dir.x), minf(1.0, dt * 6.0))
		P.spin_wheels(car, step)


var head_mat: StandardMaterial3D
var tail_mat: StandardMaterial3D
var beam_mat: StandardMaterial3D
var beam_mesh: ArrayMesh            # un cône de lumière en V, étroit au phare, large et fondu au loin


func car_lights(c: Node3D, length := 4.6) -> void:
	# deux phares, deux feux rouges, et une flaque de lumière devant le capot (visibles la nuit)
	if head_mat == null:
		head_mat = P.emissive(Color(1.0, 0.95, 0.75), 0.0)
		tail_mat = P.emissive(Color(1.0, 0.1, 0.06), 0.2)
		beam_mat = StandardMaterial3D.new()
		beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam_mat.vertex_color_use_as_albedo = true
		beam_mat.albedo_color = Color(1.0, 0.9, 0.65, 0.0)
		beam_mesh = _beam_cone()
	# les feux se posent sur le vrai bout du modèle (pare-chocs avant et arrière), quelle que soit sa longueur
	var bb := _local_aabb(c)
	var hx := length / 2.0
	var bx := -hx
	if bb.size.x > 2.5:
		hx = bb.end.x
		bx = bb.position.x
	var tails: Array = []
	for sz in [-0.62, 0.62]:
		P.sphere(c, 0.11, Vector3(hx - 0.05, 0.78, sz), head_mat)
		tails.append(P.box(c, Vector3(0.05, 0.1, 0.16), Vector3(bx + 0.05, 0.85, sz), tail_mat))
	c.set_meta("tails", tails)
	# un faisceau par phare, qui part du pare-chocs et s'ouvre légèrement vers l'extérieur
	for bz in [-0.62, 0.62]:
		var beam := MeshInstance3D.new()
		beam.mesh = beam_mesh
		beam.material_override = beam_mat
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.position = Vector3(hx - 0.35, 0.04, bz)   # le faisceau part sous le phare, sans trou
		beam.rotation.y = -0.07 if bz > 0.0 else 0.07
		c.add_child(beam)


## cône plat sur la chaussée : bandes (bord, centre, bord), lumineux au centre et près du phare, nul sur les bords et au bout
func _beam_cone() -> ArrayMesh:
	var rows := [[0.0, 0.6, 0.95], [1.0, 1.0, 0.75], [3.0, 1.9, 0.35], [5.2, 2.8, 0.1], [6.8, 3.3, 0.0]]
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	for rw in rows:
		var x: float = rw[0]
		var hw: float = rw[1] * 0.5
		var a: float = rw[2]
		verts.append(Vector3(x, 0, -hw))
		cols.append(Color(1, 1, 1, 0.0))
		verts.append(Vector3(x, 0, 0))
		cols.append(Color(1, 1, 1, a))
		verts.append(Vector3(x, 0, hw))
		cols.append(Color(1, 1, 1, 0.0))
	var idx := PackedInt32Array()
	for i in rows.size() - 1:
		var o := i * 3
		for j in 2:
			var a0 := o + j
			var a1 := o + j + 1
			var b0 := o + 3 + j
			var b1 := o + 3 + j + 1
			idx.append_array([a0, b0, a1, a1, b0, b1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


func _fade_vehicle(c: Dictionary, a: float) -> void:
	a = snappedf(a, 0.05)
	if is_equal_approx(float(c.get("alpha", -1.0)), a):
		return
	c["alpha"] = a
	if not c.has("geo"):
		var geo := []
		var stack: Array = [c["node"]]
		while not stack.is_empty():
			var nd: Node = stack.pop_back()
			if nd is GeometryInstance3D:
				geo.append(nd)
			stack.append_array(nd.get_children())
		c["geo"] = geo
	for gi in c["geo"]:
		if is_instance_valid(gi):
			(gi as GeometryInstance3D).transparency = 1.0 - a


func _move_vehicles(dt: float) -> void:
	_move_route_cars(dt)
	for c in cars.duplicate():
		var n: Node3D = c["node"]
		# conduite souple : on accélère doucement, on freine selon la place libre devant (voiture ou ligne d'arrêt)
		var vmax: float = minf(float(c["speed"]), float(c.get("speed_cap", 99.0)))
		var free := _free_dist(n)
		var target := clampf((free - 1.2) * 1.6, 0.0, vmax)
		var v: float = float(c.get("v", vmax))
		var was := v
		if target < v:
			v = maxf(target, v - 10.0 * dt)
		else:
			v = minf(target, v + 3.0 * dt)
		c["v"] = v
		var d: float = v * dt
		if dt > 0.0:
			_brake_lights(n, v < was - 0.02 or (v < 0.3 and free < 4.0))
			# coincé trop longtemps : un coup de klaxon
			c["wait"] = (float(c.get("wait", 0.0)) + dt) if v < 0.1 else 0.0
			if float(c["wait"]) > 7.0 and randf() < 0.004 and view_level == 0:
				play_sfx("horn", -16.0)
				c["wait"] = 0.0
		# les virages : il suit sa courbe ; sinon il roule tout droit et regarde s'il doit tourner au prochain carrefour
		if c.has("turn"):
			circ.turn_step(c, d)
		else:
			if c["axis"] == "z":
				n.position.z += c["dir"] * d
			else:
				n.position.x += c["dir"] * d
			if circ != null and d > 0.0:
				var tr: Dictionary = circ.turn_for(c)
				if not tr.is_empty():
					c["turn"] = tr
		if c.has("turn"):
			c["speed_cap"] = 3.6
		else:
			c.erase("speed_cap")
		P.spin_wheels(n, d)
		var west: float = WEST_END - 1.0 if n.position.z > 1.0 and n.position.z < 10.0 else -58.0
		# fondu près des bords : la voiture apparaît et disparaît en douceur au lieu de « poper »
		var edge := minf(n.position.x - west, 58.0 - n.position.x) if c["axis"] == "x" else minf(n.position.z + 58.0, 48.0 - n.position.z)
		_fade_vehicle(c, clampf((edge - 3.0) / 6.0, 0.0, 1.0))
		if n.position.x > 58.0 or n.position.x < west or n.position.z > 48.0 or n.position.z < -58.0:
			n.queue_free()
			cars.erase(c)
	for t in trucks.duplicate():
		var n2: Node3D = t["node"]
		var before := n2.position.x
		if t.has("z_to") and String(t["state"]) in ["in", "out"]:
			n2.position.z = move_toward(n2.position.z, float(t["z_to"]), 2.0 * dt)       # il se range dans sa file
		elif bool(t.get("east_lane", false)) and String(t["state"]) in ["in", "out"]:
			# vers l'est, il roule dans la file sud et ne traverse vers le trottoir de Joe's qu'au dernier moment
			var near_stop: bool = String(t["state"]) == "in" and absf(n2.position.x - float(t["stop"])) < 8.0
			n2.position.z = move_toward(n2.position.z, TRUCK_Z if near_stop else 7.0, 2.5 * dt)
		if String(t["state"]) in ["in", "out"] and _blocked(n2):
			continue
		match t["state"]:
			"in":
				var west_bound := float(t["stop"]) < n2.position.x
				if t.has("ambush_x") and ((not west_bound and n2.position.x >= float(t["ambush_x"])) or (west_bound and n2.position.x <= float(t["ambush_x"]))):
					t["state"] = "ambush"
					empire.start_ambush(t)
				else:
					n2.position.x = move_toward(n2.position.x, t["stop"], 9.0 * dt)
					if is_equal_approx(n2.position.x, t["stop"]):
						t["state"] = "dock_in" if t.has("dock") else "unload"
						t["t"] = 2.5
			"dock_in":
				# il tourne dans la voie de service et descend jusqu'au quai de chargement de la brasserie
				n2.rotation.y = lerp_angle(n2.rotation.y, -PI / 2.0, minf(1.0, dt * 4.0))
				n2.position.z = move_toward(n2.position.z, BREWERY_DOCK_Z, 7.0 * dt)
				P.spin_wheels(n2, 7.0 * dt)
				if is_equal_approx(n2.position.z, BREWERY_DOCK_Z):
					t["state"] = "unload"
					t["t"] = 2.5
					t["after"] = "dock_out"
			"dock_out":
				# il remonte en marche arrière jusqu'à State Street, puis repart vers l'ouest
				n2.position.z = move_toward(n2.position.z, LANE_W, 5.0 * dt)
				P.spin_wheels(n2, 5.0 * dt)
				if is_equal_approx(n2.position.z, LANE_W):
					n2.rotation.y = PI
					t["end"] = WEST_END
					t["state"] = "out"
			"unload":
				t["t"] -= dt
				if t["t"] <= 0.0:
					_unload(t)
					t["state"] = String(t.get("after", "out"))
			"out":
				n2.position.x = move_toward(n2.position.x, t["end"], 9.0 * dt)
				if is_equal_approx(n2.position.x, t["end"]):
					n2.queue_free()
					trucks.erase(t)
					_yard_refresh()
		P.spin_wheels(n2, absf(n2.position.x - before))


func _unload(t: Dictionary) -> void:
	var n2: Node3D = t["node"]
	var cargo_node = n2.get_node_or_null("Cargo")
	if cargo_node != null:
		cargo_node.visible = false
	if t["kind"] == "speak":
		_speak_truck_arrived(t)
		return
	if t["kind"] == "shuttle":
		for sp in D.SPIRITS:
			verres[sp] += int(t["load"][sp]) * 10
		_float_text(n2.global_position + Vector3(0, 3, 0), "+%d bouteilles pour le bar" % _sum_dict(t["load"]), Color(1, 0.85, 0.4))
	else:
		var dest: String = t["dest"]
		var cargo: Dictionary = t["cargo"]
		for k in cargo:
			if k == "whisky_ca":
				verres["whisky"] += int(cargo[k]) * 120
			else:
				raw[dest][k] = int(raw[dest][k]) + int(cargo[k])
		if t.has("factory"):
			var parts := []
			for k2 in cargo:
				parts.append("+%d %s" % [int(cargo[k2]), D.ITEMS[k2]["nom"].split(" (")[0].to_lower()])
			_float_text(n2.global_position + Vector3(0, 3, 0), ", ".join(parts), Color(0.6, 1.0, 0.6))
		else:
			_float_text(n2.global_position + Vector3(0, 3, 0), "Livraison déchargée", Color(1, 0.85, 0.4))
			show_banner("Livraison arrivée : %s." % D.LOC_NAME[dest])
	storage_dirty = true


func cart_total() -> float:
	var tot := 0.0
	for k in cart:
		tot += item_price(k) * cart[k]
	return tot


func _cart_raw_units() -> int:
	var u := 0
	for k in cart:
		if k != "whisky_ca":
			u += int(cart[k])
	return u


## qui peut aller chercher une commande chez le grossiste avec la compagnie : une semi libre, sinon un camion libre
## (un camion reste toujours pour la navette du bar) ; "" = personne, c'est le grossiste qui livre
func own_pickup() -> String:
	# il faut la compagnie ET un répartiteur pour organiser les tournées chez le grossiste
	if trans == null or not bool(trans.owned) or not bool(trans.dispatcher):
		return ""
	if repealed() and own_semis - int(trans.reserved("semi")) > 0:
		return "semi"
	var busy := 0
	for t in trucks:
		if String(t["kind"]) == "shuttle" or (String(t["kind"]) == "delivery" and bool(t.get("own", false))):
			busy += 1
	if own_trucks - int(trans.reserved("camion")) - (1 if warehouse_owned else 0) - busy > 0:
		return "camion"
	return ""


## frais de port du grossiste : 1 $ (2 $ au-delà de 40 unités), sauf quand un véhicule de la compagnie va chercher la commande
func shipping_fee(units: int) -> float:
	if own_pickup() != "":
		return 0.0
	return 1.0 if units <= 40 else 2.0


func place_order() -> void:
	var tot := cart_total() + shipping_fee(_cart_raw_units())
	if cart.is_empty():
		return
	if bribes != null and bribes.strike_active():
		show_banner("Grève des Teamsters : le grossiste ne livre plus jusqu'au jour %d." % int(bribes.strike_until))
		return
	# le whisky canadien est de la contrebande : il se paie en argent sale, le reste en argent propre
	var contra := item_price("whisky_ca") * int(cart.get("whisky_ca", 0)) if cart.has("whisky_ca") else 0.0
	if money < tot - contra:
		show_banner("Pas assez d'argent propre pour cette commande.")
		return
	if dirty_cash() < contra:
		show_banner("Le whisky canadien se paie en liquide : pas assez d'argent sale (%s)." % _usd(dirty_cash()))
		return
	if _stored(cart_dest) + _cart_raw_units() > _capacity(cart_dest):
		show_banner("Pas assez de place dans la réserve (%s). Ajoute des étagères en mode construction." % D.LOC_NAME[cart_dest])
		return
	money -= tot - contra
	pay_dirty(contra)
	book("matieres", -tot)
	today["mat"] = float(today.get("mat", 0.0)) + tot
	var stop := 2.5 if cart_dest == "cave" else WH_X + 0.5
	# il arrive de l'est, dans la file de droite (le long du trottoir de Joe's), et repart vers l'ouest
	_send_delivery(cart.duplicate(), cart_dest, stop)
	xp_gain("commande")
	stat_add("commandes")
	cart.clear()
	show_banner("Commande passée (%s). Le camion est en route." % _usd(tot))
	_refresh_office()


func _set_wh_target(k: String, d: int) -> void:
	wh_targets[k] = clampi(int(wh_targets.get(k, 0)) + d, 0, 500)
	if int(wh_targets[k]) == 0:
		wh_targets.erase(k)
	_refresh_office()


func _toggle_wh_auto() -> void:
	wh_auto = not wh_auto
	_refresh_office()


func _auto_restock_wh(force := false) -> void:
	# une fois par jour, un camion du grossiste complète l'entrepôt jusqu'aux quantités voulues (si l'argent et la place suivent)
	if not warehouse_owned or wh_targets.is_empty() or (not wh_auto and not force):
		return
	if bribes != null and bribes.strike_active():
		if force:
			show_banner("Grève des Teamsters : pas de livraison jusqu'au jour %d." % int(bribes.strike_until))
		return
	for t in trucks:
		if t["kind"] == "delivery" and bool(t.get("auto", false)):
			if force:
				show_banner("Le camion de réapprovisionnement est déjà en route.")
			return
	var in_raw: Dictionary = raw["entrepot"]
	var free := _capacity("entrepot") - _stored("entrepot")
	var budget := money
	var order := {}
	var short := []
	for k in D.RAW_KEYS:
		var need: int = int(wh_targets.get(k, 0)) - int(in_raw[k]) - (int(com.in_transit(k)) if com != null else 0)   # la production des usines en route compte déjà
		if need <= 0:
			continue
		var unit := item_price(k)
		var n := mini(need, free)
		if unit > 0.0:
			n = mini(n, int(floor(budget / unit)))
		if n < need:
			short.append(D.ITEMS[k]["nom"])
		if n <= 0:
			continue
		order[k] = n
		free -= n
		budget -= n * unit
	if order.is_empty():
		if not short.is_empty():
			show_banner("Réappro de l'entrepôt impossible : pas assez d'argent ou de place.")
		elif force:
			show_banner("L'entrepôt est déjà au niveau voulu.")
		return
	var tot := 0.0
	for k2 in order:
		tot += item_price(k2) * int(order[k2])
	tot += shipping_fee(_units_of(order))
	money -= tot
	book("matieres", -tot)
	today["mat"] = float(today.get("mat", 0.0)) + tot
	_send_delivery(order, "entrepot", WH_X + 0.5, true)
	stat_add("commandes")
	show_banner("Réappro automatique de l'entrepôt : %d unités commandées (%s)%s." % [_units_of(order), _usd(tot), (" — incomplet : " + ", ".join(short)) if not short.is_empty() else ""])


func _auto_restock_wh_low() -> void:
	# deuxième passage du grossiste dans l'après-midi, seulement si une matière est tombée sous la moitié de la quantité voulue
	if not warehouse_owned or not wh_auto or wh_targets.is_empty():
		return
	for k in wh_targets:
		var have := int(raw["entrepot"].get(k, 0)) + (int(com.in_transit(k)) if com != null else 0)
		if have < int(int(wh_targets[k]) * 0.5):
			_auto_restock_wh()
			return


func _units_of(order: Dictionary) -> int:
	var u := 0
	for k in order:
		u += int(order[k])
	return u


func _set_target(sp: String, d: int) -> void:
	bar_target[sp] = clampi(int(bar_target[sp]) + d, 0, 300)
	_refresh_office()


func _shuttle_dispatch(force := false) -> void:
	# la navette des bouteilles (entrepôt → bar) reste le travail des camions de livraison ; les semis, elles, vont chez le grossiste
	var my_trucks: int = own_trucks - (int(trans.reserved("camion")) if trans != null else 0)     # les camions sous contrat sont sur la route
	if not warehouse_owned or my_trucks <= 0:
		if force:
			show_banner("Il faut l'entrepôt et au moins un camion (Catalogue → Immobilier et véhicules).")
		return
	var active := 0
	for t in trucks:
		if t["kind"] == "shuttle":
			active += 1
	if active >= my_trucks:
		if force:
			show_banner("Tous tes camions sont déjà sur la route.")
		return
	# réappro automatique : on complète le bar jusqu'au stock souhaité pour chaque alcool,
	# en tenant compte des bouteilles déjà en route
	var transit := {}
	for t2 in trucks:
		if t2["kind"] == "shuttle" and t2["state"] in ["in", "unload"]:
			for spt in t2["load"]:
				transit[spt] = int(transit.get(spt, 0)) + int(t2["load"][spt])
	var need := {}
	var total_need := 0
	var urgent := false
	for spc in D.SPIRITS:
		var have := int(verres[spc] / 10) + int(transit.get(spc, 0))
		var n0 := mini(maxi(int(bar_target[spc]) - have, 0), int(wh_bottles[spc]))
		need[spc] = n0
		total_need += n0
		if n0 > 0 and int(verres[spc]) < 30:
			urgent = true
	if not force and total_need < 6 and not urgent:
		return
	if _sum_dict(wh_bottles) < 1:
		if force:
			show_banner("Aucune bouteille à l'entrepôt.")
		return
	var cargo_load := {}
	for sp0 in D.SPIRITS:
		cargo_load[sp0] = 0
	var room := D.SHUTTLE_LOAD
	var order := D.SPIRITS.duplicate()
	order.sort_custom(func(a, b): return float(verres[a]) / maxf(1.0, bar_target[a] * 10.0) < float(verres[b]) / maxf(1.0, bar_target[b] * 10.0))
	if total_need == 0:
		# envoi manuel sans manque : on emporte ce qu'il y a, alcool le moins fourni d'abord
		for spf in order:
			need[spf] = int(wh_bottles[spf])
	for sp in order:
		var n: int = mini(int(need[sp]), room)
		cargo_load[sp] = n
		wh_bottles[sp] = int(wh_bottles[sp]) - n
		room -= n
	var truck := P.truck(level0, Vector3(WH_X, 0, TRUCK_Z), PI, true, Color(0.35, 0.1, 0.08))
	car_lights(truck, TRUCK_LEN)
	trucks.append({"node": truck, "state": "in", "t": 0.0, "kind": "shuttle", "load": cargo_load, "stop": 3.5, "end": WEST_END})
	_yard_refresh()
	storage_dirty = true
	if force:
		show_banner("Le camion part de l'entrepôt avec %d bouteilles." % _sum_dict(cargo_load))
	_refresh_office()


# ------------------------------------------------------------------ cargaisons en route : sauvegarde et reprise
# Comme pour les camions d'usine : une cargaison déjà payée (grossiste) ou déjà sortie du stock
# (navette vers Joe's, livraison d'un bar) et pas encore déchargée est enregistrée telle quelle,
# puis renvoyée au chargement, sans nouveau débit. Une fois déchargée (état « dock_out » ou « out »),
# elle n'est plus enregistrée : rien ne peut arriver deux fois.

const CARGO_LIVE := ["in", "ambush", "dock_in", "unload"]
var cargo_restore: Array = []


func transit_save() -> Array:
	var out := []
	for t in trucks:
		if t.has("factory") or not String(t["state"]) in CARGO_LIVE:
			continue
		match String(t["kind"]):
			"delivery":
				out.append({"kind": "delivery", "cargo": t["cargo"].duplicate(), "dest": String(t["dest"]), "auto": bool(t.get("auto", false)), "semi": bool(t.get("semi", false))})
			"shuttle":
				out.append({"kind": "shuttle", "load": t["load"].duplicate(), "semi": bool(t.get("semi", false))})
			"speak":
				if int(t.get("load_n", 0)) > 0:
					out.append({"kind": "speak", "k": String(t["k"]), "n": int(t["load_n"]), "load": t.get("load", {}).duplicate()})
	return out


func _restore_cargo() -> void:
	var n := 0
	for c in cargo_restore:
		match String(c.get("kind", "")):
			"delivery":
				var cargo := {}
				var cd = c.get("cargo", {})
				for k in cd:
					cargo[String(k)] = int(cd[k])
				var dest := String(c.get("dest", "entrepot"))
				if not raw.has(dest):
					dest = "entrepot"
				if bool(c.get("semi", false)) and own_semis > 0:
					var sn := _semi_node(Vector3(58.0, 0, TRUCK_Z))
					trucks.append({"node": sn, "state": "in", "t": 0.0, "kind": "delivery", "cargo": cargo, "dest": dest,
						"stop": 2.5 if dest == "cave" else WH_X + 0.5, "end": WEST_END, "auto": bool(c.get("auto", false)), "semi": true})
					n += 1
					continue
				var truck := P.truck(level0, Vector3(58.0, 0, TRUCK_Z), PI, true)
				car_lights(truck, TRUCK_LEN)
				var td := {"node": truck, "state": "in", "t": 0.0, "kind": "delivery", "cargo": cargo, "dest": dest,
					"stop": 2.5 if dest == "cave" else WH_X + 0.5, "end": WEST_END, "auto": bool(c.get("auto", false))}
				_route_to_brewery(td)
				trucks.append(td)
				n += 1
			"shuttle":
				var ld := {}
				for sp in D.SPIRITS:
					ld[sp] = int(c.get("load", {}).get(sp, 0))
				var is_semi := bool(c.get("semi", false)) and own_semis > 0
				var tr: Node3D
				if is_semi:
					tr = _semi_node(Vector3(WH_X, 0, TRUCK_Z))
				else:
					tr = P.truck(level0, Vector3(WH_X, 0, TRUCK_Z), PI, true, Color(0.35, 0.1, 0.08))
					car_lights(tr, TRUCK_LEN)
				trucks.append({"node": tr, "state": "in", "t": 0.0, "kind": "shuttle", "load": ld, "stop": 3.5, "end": WEST_END, "semi": is_semi})
				n += 1
			"speak":
				var k2 := String(c.get("k", ""))
				if empire.districts.has(k2):
					var ld2 := {}
					var cl = c.get("load", {})
					for sp2 in cl:
						ld2[String(sp2)] = int(cl[sp2])
					dispatch_speak_truck(k2, int(c.get("n", 0)), ld2, true)
					n += 1
	cargo_restore = []
	if n > 0:
		show_banner("%d cargaison(s) reprennent la route." % n)


# ------------------------------------------------------------------ livraisons vers les speakeasies

func dispatch_speak_truck(k: String, bottles: int, load := {}, restored := false) -> void:
	var x0 := WH_X + 1.0 if warehouse_owned else 3.0
	var truck := P.truck(level0, Vector3(x0, 0, TRUCK_Z), 0.0, true, Color(0.2, 0.25, 0.35))
	car_lights(truck, TRUCK_LEN)
	var td := {"node": truck, "state": "in", "t": 0.0, "kind": "speak", "k": k, "load_n": bottles, "load": load, "stop": 60.0, "end": 60.0, "z_to": 7.0}
	trucks.append(td)
	if restored:
		return                     # cargaison reprise après un chargement : pas de nouveau tirage d'embuscade
	empire.maybe_ambush(td, 22.0, 45.0)
	# un bar légal en territoire ennemi : la famille du quartier guette tes camions
	var host: String = empire.bar_hostile(k) if empire.districts.has(k) else ""
	if host != "" and not td.has("ambush_x") and randf() < 0.35 * (0.6 if not empire.men_at("escorte").is_empty() else 1.0):
		td["ambush_x"] = randf_range(22.0, 45.0)
		td["ambush_rival"] = host


func _speak_truck_arrived(t: Dictionary) -> void:
	var n := int(t.get("load_n", 0))
	if n <= 0:
		return
	var k: String = t["k"]
	var ld: Dictionary = t.get("load", {})
	empire.speak_delivered(k, n, ld)
	if speak_sites.has(k):
		var s: Dictionary = speak_sites[k]
		var sx: float = s["x"]
		var arr := P.truck(level0, Vector3(sx - 50.0, 0, TRUCK_Z), 0.0, true, Color(0.2, 0.25, 0.35))
		car_lights(arr, TRUCK_LEN)
		s["delivery"] = {"node": arr, "state": "in", "t": 0.0}


# ================================================================== POLICE

func police_prot() -> bool:
	return int(day) < police_prot_until


func buy_police_prot() -> void:
	if police_prot() or dirty_cash() < 200.0:
		return
	pay_dirty(200.0)
	book("corruption", -200.0)
	police_prot_until = int(day) + 7
	heat = 0.0
	refresh_police_guards()
	play_sfx("siren", -10.0)
	show_banner("Le commissariat du quartier « veille sur Joe's » : pendant 7 jours, la pression reste à 0 et deux agents en uniforme gardent la porte.")


func funeral_cortege(names: Array) -> void:
	if cemetery != null and not bool(cemetery.playing):
		cemetery.start(names)                       # du parking de Joe's au cimetière de Mount Carmel (cimetiere.gd)
		return
	# (ancien cortège, si le cimetière n'est pas là) State Street est fermée ; une voiture ouvreuse précède le corbillard couvert de fleurs,
	# les hommes de la famille suivent à pied, puis le Parrain dans sa voiture ferme le cortège
	var g := Node3D.new()
	level0.add_child(g)
	g.position = Vector3(-60, 0, 6.8)
	_close_street(true)
	# voiture ouvreuse
	var lead := P.sedan(g, Vector3(7.5, 0, 0), Color(0.03, 0.03, 0.035), 0.0)
	var flag := P.label(lead, "✝", Vector3(0.0, 2.25, 0), 50, Color(0.95, 0.95, 0.9))
	flag.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	P.cadillac(g, Vector3.ZERO, 0.0, Color(0.02, 0.02, 0.02))
	for i in 8:
		P.sphere(g, 0.18, Vector3(-1.5 + i * 0.4, 2.2, randf_range(-0.4, 0.4)), P.mat([Color(0.9, 0.1, 0.15), Color(1, 1, 1), Color(0.95, 0.85, 0.2)][i % 3]))
	for j in mini(8, 3 + names.size() * 2):
		var p = PERSON.new()
		g.add_child(p)
		p.setup(self, "gangster", Color(0.03, 0.03, 0.04), Color(0.02, 0.02, 0.02), "fedora")
		p.state = "idle"
		p.position = Vector3(-4.0 - int(j / 2) * 1.3, 0, -0.5 + (j % 2) * 1.0)
		p.rotation.y = PI / 2.0
	# le Parrain ferme la marche dans sa voiture (de collection s'il en a une)
	var rows := int((mini(8, 3 + names.size() * 2) + 1) / 2)
	var bx := -4.0 - rows * 1.3 - 3.2
	var mine := _parrain_cars()
	if mine.is_empty():
		make_car(String(empire.boss_car), g, Vector3(bx, 0, 0), 0.0)
	else:
		_coll_car(String(mine[randi() % mine.size()]), g, Vector3(bx, 0, 0), 0.0)
	if boss_figure != null and is_instance_valid(boss_figure):
		boss_figure.visible = false                   # il est dans sa voiture
	var tw := g.create_tween()
	tw.tween_property(g, "position:x", 75.0, 85.0)
	tw.tween_callback(_cortege_end.bind(g))
	show_banner("State Street est fermée : le cortège funèbre de la famille remonte la rue, le Parrain ferme la marche. Les commerçants baissent leur rideau.")


func _cortege_end(g: Node3D) -> void:
	if is_instance_valid(g):
		g.queue_free()
	_close_street(false)
	refresh_boss_figure()


func _close_street(on: bool, funeral := false) -> void:
	# barrières de police aux deux bouts de State Street et au carrefour de Maxwell Street ; plus de circulation
	# (obsèques : le trajet du cortège — ruelle, Maxwell Street, State Street vers le cimetière — est fermé, et plus rien ne roule)
	street_closed = on
	street_funeral = on and funeral
	if street_block != null and is_instance_valid(street_block):
		street_block.queue_free()
	street_block = null
	if not on:
		return
	# les voitures qui roulaient sur State Street disparaissent
	for c in cars.duplicate():
		if (c["axis"] == "x" and absf(c["node"].position.z - 5.8) < 2.5) or funeral:
			c["node"].queue_free()
			cars.erase(c)
	if funeral:
		for rc in route_cars.duplicate():
			if is_instance_valid(rc["node"]):
				rc["node"].queue_free()
		route_cars.clear()
	street_block = Node3D.new()
	level0.add_child(street_block)
	var wood := P.mat(Color(0.9, 0.88, 0.82), 0.6)
	var red := P.mat(Color(0.75, 0.1, 0.08), 0.6)
	var spots: Array = [[Vector3(-52.0, 0, 4.4), 0.0], [Vector3(52.0, 0, 6.8), 0.0], [Vector3(D.CROSS_X, 0, 1.2), PI / 2.0], [Vector3(D.CROSS_X, 0, 9.6), PI / 2.0]]
	if funeral:
		# State Street à l'est de Maxwell et au-delà du cimetière, Maxwell au sud et au nord, la ruelle aux deux bouts
		spots = [[Vector3(-12.0, 0, 6.2), 0.0], [Vector3(-114.0, 0, 6.2), 0.0], [Vector3(D.CROSS_X, 0, 9.6), PI / 2.0], [Vector3(D.CROSS_X, 0, D.BACK_Z - 4.5), PI / 2.0],
			[Vector3(38.5, 0, D.BACK_Z), 0.0], [Vector3(-23.5, 0, D.BACK_Z), 0.0]]
	for spot in spots:
		var b := Node3D.new()
		street_block.add_child(b)
		b.position = spot[0]
		b.rotation.y = spot[1]
		for i in 3:
			P.box(b, Vector3(0.1, 0.16, 2.2), Vector3(0, 0.55 + i * 0.22, 0), wood if i % 2 == 0 else red)
		for z in [-1.0, 1.0]:
			var leg := P.box(b, Vector3(0.6, 0.06, 0.06), Vector3(0, 0.45, z), wood)
			leg.rotation.z = 0.6
		var l := P.label(b, "RUE FERMÉE\nOBSÈQUES", Vector3(0, 1.6, 0), 30, Color(0.95, 0.9, 0.8))
		l.pixel_size = 0.007
		var cop = PERSON.new()
		street_block.add_child(cop)
		cop.setup(self, "flic", Color(0.12, 0.17, 0.3), Color(0.1, 0.12, 0.2), "fedora")
		cop.state = "idle"
		cop.position = spot[0] + Vector3(-1.2 if spot[1] == 0.0 else 1.4, 0, 1.6 if spot[1] == 0.0 else 0.0)


func refresh_police_guards() -> void:
	for p in police_guards:
		if is_instance_valid(p):
			p.queue_free()
	police_guards = []
	if not police_prot():
		return
	for pos in [Vector3(-2.5, 0, 0.9), Vector3(3.2, 0, 0.9)]:
		var cop = PERSON.new()
		level0.add_child(cop)
		cop.setup(self, "flic", Color(0.12, 0.17, 0.3), Color(0.1, 0.12, 0.2), "fedora")
		cop.state = "idle"
		cop.position = pos
		cop.rotation.y = 0.2
		cop.set_weapon("revolver")
		police_guards.append(cop)
	# la voiture pie vient du commissariat de Maxwell Street et se gare dans le passage (commissariat.gd)


var raid_tip_pending := false


func _police_raid() -> void:
	if police_prot() or raid_tip_pending:
		return
	if pol != null and pol.try_block_raid():
		return
	# un sergent du commissariat de Maxwell Street prévient : une enveloppe et la descente tombe ailleurs
	if bribes != null and not in_title:
		raid_tip_pending = true
		auto_pause("une descente se prépare")
		bribes.offer("Le tuyau du sergent de garde", "Un sergent du commissariat de Maxwell Street passe par la porte de service : la brigade des mœurs prépare une descente chez Joe's dans l'heure. Pour le prix d'une enveloppe, le mandat pourrait viser « le mauvais bar ».",
			bribes.price(maxf(150.0, float(money) * 0.06), "sergent"), "sergent", _raid_avoided, _raid_now, "Laisser venir la descente")
		return
	_raid_now()


func _raid_avoided() -> void:
	raid_tip_pending = false
	heat = 55.0
	show_banner("La descente a eu lieu… au Blue Moon, deux rues plus loin. Pression ramenée à 55.")


func _raid_now() -> void:
	raid_tip_pending = false
	auto_pause("descente de police chez Joe's")
	stat_add("descentes")
	if suivi != null:
		suivi.note_first("descente", "🚨", "Première descente de police chez Joe's", "Descente de police chez Joe's")
	play_sfx("siren", -4.0)
	if empire.fed_active:
		empire.evidence = minf(100.0, empire.evidence + 6.0)
	heat = 25.0
	var fine := maxf(20.0, money * 0.25)
	money -= fine
	var seized := 0
	for sp in D.SPIRITS:
		var s := int(verres[sp] * 0.7)
		verres[sp] -= s
		seized += s
	for o in _stills():
		if o["loc"] == "cave":
			o["still"]["running"] = false
	storage_dirty = true
	closed_until = game_min + 180.0
	for p in people.duplicate():
		if p.state in ["to_seat", "wait_order", "drinking", "served_soon"]:
			_client_leaves(p)
	order_queue.clear()
	serving.clear()
	for w in waitress_nodes:
		w.target = null
		w.state = "return"
		w.go([w.home])
	for i in 3:
		var cop = PERSON.new()
		level0.add_child(cop)
		cop.setup(self, "flic", Color(0.12, 0.17, 0.3), Color(0.1, 0.12, 0.2), "fedora")
		cop.position = Vector3(-6.0 + i * 3.0, 0, STREET_Z)
		cop.state = "leaving"
		cop.exit_point = Vector3(STREET_END, 0, STREET_Z)
		cop.go([door_front, door_in + Vector3(i - 1, 0, -2), door_front, cop.exit_point])
		people.append(cop)
	show_banner("DESCENTE DE POLICE ! Amende %s, %d verres saisis, alambics du sous-sol arrêtés, fermé 3 h." % [_usd(fine), seized])


## la descente du fisc : trop d'argent est sorti de Joe's trop vite vers le coffre de la villa (manoir.gd)
var fisc_pending := {}


func fisc_raid() -> void:
	if not fisc_pending.is_empty():
		return
	var clean := maxf(100.0, maxf(0.0, money) * 0.15)
	var dirty := dirty_cash() * 0.5
	fisc_pending = {"propre": clean, "sale": dirty}
	auto_pause("le fisc débarque chez Joe's")
	if bribes != null and not in_title:
		bribes.offer("Les inspecteurs du Trésor", "Trois inspecteurs du fisc en costume gris attendent sur le trottoir de Joe's, une serviette sous le bras : la banque a signalé des retraits en liquide, beaucoup trop gros et beaucoup trop rapprochés. Ils viennent compter la caisse et saisir les livres. Le chef de l'équipe accepterait peut-être de trouver « la comptabilité en ordre »… Sinon : %s saisis sur les comptes, %s d'argent sale confisqués, bar fermé 4 h." % [_usd(clean), _usd(dirty)],
			bribes.price((clean + dirty) * 0.3 / maxf(1.0, float(era_price_mult())), "fisc"), "fisc", _fisc_avoided, _fisc_raid_now, "Les laisser entrer", "Acheter l'inspecteur")
		return
	_fisc_raid_now()


func _fisc_avoided() -> void:
	fisc_pending = {}
	show_banner("Les inspecteurs repartent en serrant la main du barman : « tout est en ordre ».")


func _fisc_raid_now() -> void:
	var clean := float(fisc_pending.get("propre", 0.0))
	var dirty := minf(float(fisc_pending.get("sale", 0.0)), dirty_cash())
	fisc_pending = {}
	stat_add("descentes_fisc")
	money -= clean
	pay_dirty(dirty)
	book("impots", -(clean + dirty))
	if empire.fed_active:
		empire.evidence = minf(100.0, empire.evidence + 8.0)
	closed_until = game_min + 240.0
	for p in people.duplicate():
		if p.state in ["to_seat", "wait_order", "drinking", "served_soon"]:
			_client_leaves(p)
	order_queue.clear()
	serving.clear()
	for w in waitress_nodes:
		w.target = null
		w.state = "return"
		w.go([w.home])
	for i in 3:
		var agent = PERSON.new()
		level0.add_child(agent)
		agent.setup(self, "flic", Color(0.36, 0.36, 0.38), Color(0.2, 0.2, 0.22), "fedora")
		agent.position = Vector3(-6.0 + i * 3.0, 0, STREET_Z)
		agent.state = "leaving"
		agent.exit_point = Vector3(STREET_END, 0, STREET_Z)
		agent.go([door_front, door_in + Vector3(i - 1, 0, -2), door_front, agent.exit_point])
		people.append(agent)
	headline("LE FISC DESCEND CHEZ JOE'S", "Des inspecteurs du Trésor ont passé la soirée à compter la caisse de Joe's et sont repartis avec les livres de comptes. « Des retraits en liquide que rien n'explique », glisse l'un d'eux.")
	show_banner("DESCENTE DU FISC ! %s saisis sur les comptes, %s d'argent sale confisqués, bar fermé 4 h%s." % [_usd(clean), _usd(dirty), ", preuves +8" if empire.fed_active else ""])


func bribe() -> void:
	if dirty_cash() < 15.0:
		return
	pay_dirty(15.0)
	book("corruption", -15.0)
	heat = maxf(0.0, heat - 35.0)
	show_banner("L'inspecteur O'Malley regardera ailleurs… (-35 de pression)")


# ================================================================== CALENDRIER, SAISONS, MÉTÉO, ÉVÉNEMENTS

func _is_leap(y: int) -> bool:
	return (y % 4 == 0 and y % 100 != 0) or y % 400 == 0


func _month_len(y: int, m: int) -> int:
	var lens := [31, 29 if _is_leap(y) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	return lens[m - 1]


func days_from_date(y: int, m: int, d: int) -> int:
	# nombre de jours depuis le 1er janvier 1930
	var n := 0
	for yy in range(1930, y):
		n += 366 if _is_leap(yy) else 365
	for mm in range(1, m):
		n += _month_len(y, mm)
	return n + d - 1


func date_from_days(n: int) -> Array:
	var y := 1930
	while true:
		var yl := 366 if _is_leap(y) else 365
		if n < yl:
			break
		n -= yl
		y += 1
	var m := 1
	while n >= _month_len(y, m):
		n -= _month_len(y, m)
		m += 1
	return [y, m, n + 1]


func cal_date() -> Array:
	return date_from_days(cal_days)


func _after(y: int, m: int, d: int) -> bool:
	return cal_days >= days_from_date(y, m, d)


func date_text() -> String:
	var dt := cal_date()
	var mname: String = D.MONTHS[dt[1] - 1]
	if cur_step == 1:
		return "%s %d %s %d" % [D.WEEKDAYS[(2 + cal_days) % 7], dt[2], mname, dt[0]]
	if cur_step < 14:
		return "Semaine du %d %s %d" % [dt[2], mname, dt[0]]
	return "%s %d" % [mname.capitalize(), dt[0]]


func season() -> String:
	var mo: int = cal_date()[1]
	if mo == 12 or mo <= 2:
		return "hiver"
	if mo <= 5:
		return "printemps"
	if mo <= 8:
		return "été"
	return "automne"


func _day_of_year() -> int:
	var dt := cal_date()
	return cal_days - days_from_date(dt[0], 1, 1)


func _sun_times() -> Vector2:
	# lever et coucher du soleil selon la saison (Chicago : ~9 h de jour en hiver, ~15 h en été)
	var length := 12.0 + 3.0 * cos((_day_of_year() - 172) / 365.0 * TAU)
	return Vector2(12.5 - length / 2.0, 12.5 + length / 2.0)


func holiday() -> String:
	# une fête tombe-t-elle pendant la période affichée ?
	for i in cur_step:
		var dt := date_from_days(cal_days + i)
		for h in D.HOLIDAYS:
			if h[0] == dt[1] and h[1] == dt[2]:
				return h[2]
	return ""


func depression() -> float:
	var y: int = cal_date()[0]
	if y <= 1930:
		return 0.9
	if y <= 1932:
		return 0.75 if y == 1932 else 0.82
	if y == 1933:
		return 0.85
	if y <= 1936:
		return 0.92
	return 1.0


## menu simplifié désactivé (option « Tout afficher ») : on montre aussi ce qui est verrouillé ou terminé
func menu_all() -> bool:
	return bool(options.get("menu_tout", false))


func repealed() -> bool:
	return _after(1933, 12, 5)


func _era_entry_mult(ct: String) -> float:
	var m := 1.0
	if ct == "ouvrier":
		m *= depression()
	if _after(1933, 4, 7) and not repealed():
		m *= 0.9
	if licensed:
		m *= 1.15
	if _after(1945, 8, 15):
		m *= 1.2
	var s := season()
	if s == "hiver":
		m *= 1.1
	if weather != "clair":
		m *= 1.1                                  # on se réfugie au chaud
	var h := holiday()
	if h != "":
		m *= float(D.HOLIDAY_BONUS[h])
	if fet != null:
		m *= float(fet.entry_mult())          # la San Gennaro, jamais cumulée avec une autre fête
	return m


func ad_mult(ct: String) -> float:
	var m := 1.0
	for a in ads_active:
		m += float(D.ADS[a]["bonus"])
		if ct == "chic":
			m += float(D.ADS[a]["chic"])
	return 1.0 + (m - 1.0) * (1.0 + 0.2 * sk("reseau"))


func ad_cost() -> float:
	var c := 0.0
	for a in ads_active:
		c += float(D.ADS[a]["cout"])
	return c


func toggle_ad(id: String) -> void:
	if id in ads_active:
		ads_active.erase(id)
	else:
		if D.ADS[id]["legal"] and not repealed():
			show_banner("Impossible avant la fin de la Prohibition : ce serait signer ses aveux.")
			return
		ads_active.append(id)
	_update_ad_visuals()
	_refresh_office()


func _update_ad_visuals() -> void:
	# l'homme-sandwich arpente le trottoir quand la campagne « gamins » est active
	var want := "gamins" in ads_active
	if want and sandwich_man == null:
		sandwich_man = PERSON.new()
		level0.add_child(sandwich_man)
		sandwich_man.setup(self, "pub", Color(0.3, 0.25, 0.2), Color(0.2, 0.15, 0.1), "cap")
		sandwich_man.state = "pub"
		sandwich_man.speed = 0.8
		sandwich_man.position = Vector3(-8, 0, 1.6)
		for side in [-1.0, 1.0]:
			P.box(sandwich_man, Vector3(0.6, 0.8, 0.04), Vector3(0, 0.95, side * 0.26), P.mat(Color(0.92, 0.88, 0.75)))
			var t := Label3D.new()
			t.text = "CHEZ\nJOE'S\n★"
			t.font_size = 40
			t.pixel_size = 0.006
			t.modulate = Color(0.6, 0.1, 0.08)
			t.position = Vector3(0, 0.95, side * 0.29)
			t.rotation.y = 0.0 if side > 0 else PI
			sandwich_man.add_child(t)
		sandwich_man.go([Vector3(8, 0, 1.6)])
	elif not want and sandwich_man != null:
		sandwich_man.queue_free()
		sandwich_man = null


func era_price_mult() -> float:
	return 0.75 if repealed() else 1.0


func growth_heat() -> float:
	# au début, un petit bar n'intéresse guère la police : la pression monte moins vite tant que la famille est petite.
	# 45 % au niveau 1 du boss, puis +5,5 % par niveau, plein régime au niveau 11.
	if empire == null:
		return 0.45
	return clampf(0.45 + 0.055 * (int(empire.level) - 1), 0.45, 1.0)


func heat_mult() -> float:
	if licensed:
		return 0.0
	return growth_heat() * (0.3 if repealed() else 1.0) * mod("heat") * (pol.mult("heat") if pol != null else 1.0) * cab_mult("heat") * decor_val("heat") * (0.9 if empire != null and empire.perk("flic") else 1.0) * (civ.heat_factor() if civ != null else 1.0)


func item_price(k: String) -> float:
	var p: float = D.ITEMS[k]["prix"] * (1.0 - 0.08 * sk("negociant")) * mod("prix_" + k)
	if _after(1942, 5, 5):
		if k == "sucre":
			p *= 2.5
		elif k == "mais":
			p *= 1.5
	return p


func wage_mult() -> float:
	return (1.3 if _after(1941, 12, 7) else 1.0) * mod("salaires")


func eff_cal_step() -> int:
	if cal_step != 0:
		return cal_step
	return int(story.cal_pace()) if story != null else 7


func _new_calendar_day() -> void:
	cal_days += cur_step
	cur_step = eff_cal_step()
	_roll_weather()
	_check_events()
	if malone_lot:
		_turn_used_stock()
	var h := holiday()
	if h != "":
		show_banner("C'est %s ! Plus de monde au bar cette %s." % [D.HOLIDAY_NAME[h], "semaine" if cur_step <= 7 else "période"])
	_update_decorations()


func _check_events() -> void:
	for i in D.HIST_EVENTS.size():
		if i in events_seen:
			continue
		var e: Dictionary = D.HIST_EVENTS[i]
		var dd: Array = e["date"]
		if cal_days >= days_from_date(dd[0], dd[1], dd[2]):
			events_seen.append(i)
			if i == 1:
				heat = minf(100.0, heat + 25.0)
			# effets temporaires des grands événements (années 40 à 60)
			if e.has("effets") and int(e.get("duree", 0)) > 0 and cal_days - days_from_date(dd[0], dd[1], dd[2]) < 60:
				mods.append({"titre": String(e["titre"]).to_upper(), "until": day + int(e["duree"]), "effets": e["effets"]})
			_newspaper(e)
			break                                     # un seul journal à la fois


func _roll_weather() -> void:
	var s := season()
	var r := randf()
	weather = "clair"
	if s == "hiver":
		if r < 0.55:
			weather = "neige"
		elif r < 0.7:
			weather = "pluie"
	elif s == "printemps" or s == "automne":
		if r < 0.35:
			weather = "pluie"
	elif r < 0.12:
		weather = "pluie"
	_apply_weather()


# ------------------------------------------------------------------ effets visuels de la météo

func _build_weather() -> void:
	for kind in ["neige", "pluie"]:
		var p := GPUParticles3D.new()
		p.amount = 1700 if kind == "neige" else 2200
		p.lifetime = 7.0 if kind == "neige" else 1.4
		p.visibility_aabb = AABB(Vector3(-50, -30, -50), Vector3(100, 60, 100))
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(38, 0.5, 30)
		pm.direction = Vector3(0, -1, 0)
		pm.spread = 12.0 if kind == "neige" else 3.0
		pm.initial_velocity_min = 1.2 if kind == "neige" else 16.0
		pm.initial_velocity_max = 2.4 if kind == "neige" else 20.0
		pm.gravity = Vector3(0.3, -0.4, 0) if kind == "neige" else Vector3(0, -9.8, 0)
		p.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(0.09, 0.09) if kind == "neige" else Vector2(0.014, 0.43)
		var qm := StandardMaterial3D.new()
		qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED if kind == "neige" else BaseMaterial3D.BILLBOARD_FIXED_Y
		qm.albedo_color = Color(1, 1, 1, 0.9) if kind == "neige" else Color(0.7, 0.8, 0.95, 0.45)
		q.material = qm
		p.draw_pass_1 = q
		p.emitting = false
		level0.add_child(p)
		weather_fx[kind] = p
	# couche de neige sur les trottoirs et la chaussée
	snow_cover = Node3D.new()
	level0.add_child(snow_cover)
	var sm := P.mat(Color(0.95, 0.96, 1.0, 0.75), 0.9)
	# le parc d'en face de la villa sous la neige, le lac gelé
	P.box(snow_cover, Vector3(PARK_X1 - PARK_X0, 0.02, PARK_Z1 - PARK_Z0), Vector3((PARK_X0 + PARK_X1) / 2.0, 0.125, (PARK_Z0 + PARK_Z1) / 2.0), sm)
	# toute la campagne autour (sous les rues, qui restent déneigées), les jardins des pavillons, la villa et ses pelouses
	var smo := P.mat(Color(0.93, 0.94, 0.98), 0.9)
	P.box(snow_cover, Vector3(460.0, 0.02, 320.0), Vector3(-80.0, -0.1, 0.0), smo)
	P.box(snow_cover, Vector3(-108.6 + 230.0, 0.02, 14.0), Vector3((-230.0 - 108.6) / 2.0, 0.04, 12.2 + 7.0), smo)               # pavillons à l'ouest du parc
	P.box(snow_cover, Vector3(PARK_X1 + 2.0 + 230.0, 0.02, 14.0), Vector3((-230.0 + PARK_X1 + 2.0) / 2.0, 0.04, PARK_Z1 + 9.0 + 7.0), smo)   # pavillons de Lakeside Avenue
	P.box(snow_cover, Vector3(69.0, 0.02, 47.0), Vector3(-85.0 + 1.5, 0.09, -47.0 - 9.5), smo)      # le parc de la villa Bellavista
	P.box(snow_cover, Vector3(24.0, 0.02, 31.5), Vector3(-85.0 + 4.0, 0.09, -47.0 + 29.75), smo)    # l'allée d'honneur
	for span in _free_spans(WEST_END, 60.0, [[D.CROSS_X - 3.0, D.CROSS_X + 3.0]]):
		var width: float = span[1] - span[0]
		var center: float = (span[0] + span[1]) / 2.0
		for z in [0.4, 10.6]:
			P.box(snow_cover, Vector3(width, 0.02, 2.7), Vector3(center, 0.165, z), sm)
		for z in [2.01, 9.01]:
			P.box(snow_cover, Vector3(width, 0.025, 0.25), Vector3(center, 0.025, z), sm)
	snow_cover.visible = false
	# flaques sous la pluie
	puddles = Node3D.new()
	level0.add_child(puddles)
	var pm2 := P.mat(Color(0.05, 0.06, 0.08), 0.02)
	pm2.metallic = 0.6
	for i in 60:
		var pz: float = [randf_range(2.2, 8.8), randf_range(D.BACK_Z - 2.5, D.BACK_Z + 2.5), randf_range(-30.0, 30.0)][i % 3]
		var px: float = randf_range(-108.0, 56.0) if i % 3 != 2 else D.CROSS_X + randf_range(-2.5, 2.5)
		if i % 3 == 0 and i % 2 == 0:
			px = randf_range(-12.0, 12.0)                   # devant Joe's, sous les néons
		var pd := P.cyl(puddles, randf_range(0.5, 1.4), 0.02, Vector3(px, 0.005, pz), pm2)
		pd.scale = Vector3(1.0, 1.0, randf_range(0.5, 1.0))
	puddles.visible = false
	decor_node = Node3D.new()
	level0.add_child(decor_node)


func _apply_weather() -> void:
	if weather_fx.is_empty():
		return
	weather_fx["neige"].emitting = weather == "neige"
	weather_fx["pluie"].emitting = weather == "pluie"
	var wet := weather == "pluie"
	if road_mat != null:
		road_mat.roughness = 0.12 if wet else 0.9
		road_mat.metallic = 0.25 if wet else 0.0
		walk_mat.roughness = 0.35 if wet else 0.9
	env.ssr_enabled = wet and String(options.get("qualite", "haute")) == "haute"
	env.ssr_max_steps = 48
	if puddles != null:
		puddles.visible = wet
	snow_cover.visible = weather == "neige"
	for patch in get_tree().get_nodes_in_group("state_street_roof_snow"):
		patch.visible = weather == "neige"


func _art_snow_roof(parent: Node3D, center: Vector3, width: float, depth: float) -> void:
	var snow := P.box(parent, Vector3(width, 0.025, depth), center + Vector3(0, 0.016, 0),
		_deco_mat("neige_toit"))
	snow.add_to_group("state_street_roof_snow")
	snow.visible = weather == "neige"


func _weather_follow() -> void:
	for k in weather_fx:
		var p: GPUParticles3D = weather_fx[k]
		p.position = Vector3(cam_pivot.position.x, 18.0, cam_pivot.position.z + 6.0)


# ------------------------------------------------------------------ décorations de fête

func _update_decorations() -> void:
	if decor_node == null:
		return
	for c in decor_node.get_children():
		c.queue_free()
	deco_lights.clear()
	var dt := cal_date()
	var mo: int = dt[1]
	var h := holiday()
	if mo == 12:
		# guirlandes lumineuses sur la façade de Joe's et sur les réverbères
		var cols := [Color(1, 0.2, 0.15), Color(0.2, 1, 0.3), Color(1, 0.85, 0.2), Color(0.3, 0.5, 1)]
		for i in 25:
			var x := -6.0 + i * 0.5
			var y := 3.0 - sin(float(i % 5) / 4.0 * PI) * 0.25
			var b := P.sphere(decor_node, 0.07, Vector3(x, y, -0.85), P.emissive(cols[i % 4], 2.5))
			deco_lights.append(b)
		var tree := Node3D.new()
		tree.position = Vector3(3.6, 0, -2.4)
		decor_node.add_child(tree)
		for j in 4:
			P.cyl(tree, 0.6 - j * 0.13, 0.55, Vector3(0, 0.45 + j * 0.42, 0), P.mat(Color(0.1, 0.35, 0.15)), 0.1)
		P.sphere(tree, 0.1, Vector3(0, 2.2, 0), P.emissive(Color(1, 0.9, 0.3), 3.0))
		for k in 8:
			var bb := P.sphere(tree, 0.06, Vector3(cos(k) * 0.4, 0.7 + (k % 4) * 0.35, sin(k) * 0.4), P.emissive(cols[k % 4], 2.0))
			deco_lights.append(bb)
	elif h == "stpatrick":
		for i in 12:
			var flag := P.box(decor_node, Vector3(0.35, 0.4, 0.02), Vector3(-5.5 + i, 3.0, -0.85), P.mat(Color(0.1, 0.6, 0.2) if i % 2 == 0 else Color(0.95, 0.95, 0.9)))
			flag.rotation.z = PI / 4.0
	elif h == "juillet":
		var cols2 := [Color(0.8, 0.1, 0.1), Color(0.95, 0.95, 0.95), Color(0.1, 0.2, 0.7)]
		for i in 12:
			var flag2 := P.box(decor_node, Vector3(0.35, 0.4, 0.02), Vector3(-5.5 + i, 3.0, -0.85), P.mat(cols2[i % 3]))
			flag2.rotation.z = PI / 4.0
	elif mo == 10:
		# citrouilles sculptées de part et d'autre de la porte (à l'écart des gardes)
		var orange := P.mat(Color(0.88, 0.42, 0.06), 0.7)
		var glow := P.emissive(Color(1.0, 0.75, 0.2), 3.0)
		for pp in [Vector3(-2.7, 0, -0.55), Vector3(2.7, 0, -0.55), Vector3(-3.3, 0, -0.6)]:
			var pk := Node3D.new()
			pk.position = pp
			decor_node.add_child(pk)
			for k in 5:
				var a: float = k * TAU / 5.0
				var rib := P.sphere(pk, 0.2, Vector3(cos(a) * 0.1, 0.2, sin(a) * 0.1), orange)
				rib.scale = Vector3(0.8, 0.85, 0.8)
			P.cyl(pk, 0.03, 0.12, Vector3(0, 0.42, 0), P.mat(Color(0.25, 0.35, 0.12), 0.8))
			# visage lumineux tourné vers la rue
			for ex in [-0.08, 0.08]:
				var eye := P.box(pk, Vector3(0.07, 0.06, 0.02), Vector3(ex, 0.26, 0.28), glow)
				eye.rotation.z = 0.785
			P.box(pk, Vector3(0.2, 0.045, 0.02), Vector3(0, 0.15, 0.28), glow)
			P.light(pk, Vector3(0, 0.25, 0.4), 1.6, Color(1.0, 0.6, 0.2), 0.6)


func _animate_decorations(delta: float) -> void:
	deco_t += delta
	for i in deco_lights.size():
		var b = deco_lights[i]
		if is_instance_valid(b):
			var m: StandardMaterial3D = b.material_override
			m.emission_energy_multiplier = 2.8 if int(deco_t * 2.0 + i) % 2 == 0 else 0.6
	# feu d'artifice la nuit du 4 Juillet
	if holiday() == "juillet" and night_factor() > 0.8 and view_level == 0:
		fw_acc += delta
		if fw_acc > 1.3:
			fw_acc = 0.0
			_firework(Vector3(cam_pivot.position.x + randf_range(-14, 14), randf_range(14, 20), cam_pivot.position.z - randf_range(8, 18)))


func _firework(center: Vector3) -> void:
	var col: Color = [Color(1, 0.3, 0.2), Color(0.3, 0.6, 1), Color(1, 0.9, 0.4), Color(1, 1, 1)][randi() % 4]
	var mat := P.emissive(col, 4.0)
	for i in 18:
		var s := P.sphere(self, 0.12, center, mat)
		var dir := Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)).normalized()
		var tw := create_tween()
		tw.tween_property(s, "position", center + dir * randf_range(3.0, 5.0), 1.2).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "scale", Vector3(0.1, 0.1, 0.1), 1.2)
		tw.tween_callback(s.queue_free)


# ------------------------------------------------------------------ la une du journal

func _build_newspaper() -> void:
	# mise en page : le gros titre (l'événement qui touche le bar), un encadré « Économie » à droite, des brèves en bas
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var paper := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.93, 0.89, 0.78)
	sb.border_color = Color(0.1, 0.08, 0.06)
	sb.set_border_width_all(3)
	sb.set_content_margin_all(22)
	paper.add_theme_stylebox_override("panel", sb)
	paper.anchor_left = 0.5
	paper.anchor_right = 0.5
	paper.anchor_top = 0.5
	paper.anchor_bottom = 0.5
	paper.offset_left = -500
	paper.offset_right = 500
	paper.offset_top = -330
	paper.offset_bottom = 330
	paper.rotation_degrees = -1.0
	paper.visible = false
	layer.add_child(paper)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	paper.add_child(v)
	var ink := Color(0.1, 0.08, 0.06)
	ui["np_sb"] = sb
	# le bandeau du titre : transparent pour la Gazette, noir pour « Minuit Chicago »
	var band := PanelContainer.new()
	var bsb0 := StyleBoxFlat.new()
	bsb0.bg_color = Color(0, 0, 0, 0)
	bsb0.set_content_margin_all(4)
	band.add_theme_stylebox_override("panel", bsb0)
	ui["np_band_sb"] = bsb0
	v.add_child(band)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 0)
	band.add_child(bv)
	var mast := _lbl("LA GAZETTE DE STATE STREET", 42, ink)
	mast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(mast)
	ui["np_mast"] = mast
	ui["np_sub"] = _lbl("", 13, ink)
	ui["np_sub"].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(ui["np_sub"])
	var extra := _lbl("EXTRA !", 30, Color(0.75, 0.08, 0.06))
	extra.rotation_degrees = -12.0
	extra.position = Vector2(30, 6)
	extra.visible = false
	band.add_child(extra)
	ui["np_extra"] = extra
	ui["np_date"] = _lbl("", 14, ink)
	ui["np_date"].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ui["np_date"])
	v.add_child(_np_rule(ink, 3))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cols)
	# colonne principale
	var main_col := VBoxContainer.new()
	main_col.add_theme_constant_override("separation", 8)
	main_col.custom_minimum_size = Vector2(640, 0)
	cols.add_child(main_col)
	ui["np_title"] = _wrap("", 32, ink, 640)
	ui["np_main_col"] = main_col
	ui["np_title"].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_col.add_child(ui["np_title"])
	ui["np_text"] = _wrap("", 16, ink, 640)
	main_col.add_child(ui["np_text"])
	ui["np_car"] = VBoxContainer.new()
	ui["np_car"].add_theme_constant_override("separation", 4)
	main_col.add_child(ui["np_car"])
	ui["np_ads"] = HBoxContainer.new()
	ui["np_ads"].add_theme_constant_override("separation", 14)
	main_col.add_child(ui["np_ads"])
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_col.add_child(sp)
	main_col.add_child(_np_rule(ink, 1))
	ui["np_briefs"] = HBoxContainer.new()
	ui["np_briefs"].add_theme_constant_override("separation", 16)
	main_col.add_child(ui["np_briefs"])
	# encadré économie
	var box := PanelContainer.new()
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.89, 0.85, 0.73)
	bsb.border_color = ink
	bsb.set_border_width_all(2)
	bsb.set_content_margin_all(10)
	box.add_theme_stylebox_override("panel", bsb)
	box.custom_minimum_size = Vector2(290, 0)
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cols.add_child(box)
	ui["np_econ_box"] = box
	# la photo de « Minuit Chicago » (à la place de l'encadré économie)
	var pcol := VBoxContainer.new()
	pcol.add_theme_constant_override("separation", 4)
	pcol.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pcol.visible = false
	cols.add_child(pcol)
	var pframe := PanelContainer.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.08, 0.08, 0.08)
	psb.set_content_margin_all(3)
	pframe.add_theme_stylebox_override("panel", psb)
	pcol.add_child(pframe)
	var photo := TextureRect.new()
	photo.custom_minimum_size = Vector2(300, 197)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pframe.add_child(photo)
	ui["np_photo"] = photo
	ui["np_photo_col"] = pcol
	ui["np_caption"] = _wrap("", 11, ink, 300)
	pcol.add_child(ui["np_caption"])
	ui["np_econ"] = VBoxContainer.new()
	ui["np_econ"].add_theme_constant_override("separation", 3)
	box.add_child(ui["np_econ"])
	var ok := _btn("Continuer", _close_newspaper, 18)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ok)
	ui["paper"] = paper


## la Une parle-t-elle de la pègre, de la police ou des tribunaux ? -> la photo de « Minuit Chicago », sinon ""
const NP_CRIME := [
	["tribunal", ["COUPABLE", "ACQUITT", "PROCÈS", "JUGE", "TRIBUNAL", "JURY", "PERPÉTUITÉ", "ALCATRAZ", "INCULPÉ", "PARJURE", "CONDAMN", "SÉNAT CONVOQUE"]],
	["funerailles", ["FUNÉRAILLES", "OBSÈQUES", "ENTERRE", "EST MORT"]],
	["fusillade", ["ABATTU", "FUSILLADE", "COUPS DE FEU", "CRIBLÉ", "MASSACRE", "SANGLANTE", "ATTENTAT", "RÈGLEMENT DE COMPTES", "UN CORPS", "RETROUVÉ MORT", "ASSASSIN", "TUÉ"]],
	["fbi", ["FBI", "FÉDÉRA", "FISC", "TRÉSOR", "SECRET SERVICE", "KANE", "PERQUISITION", "INFORMATEUR"]],
	["arrestation", ["ARRÊT", "CAPTUR", "ÉCROU", "MENOTT", "INTERPELL", "EXPULSÉ", "CORROMPU", "INTROUVABLE", "EST LIBRE", "ÉVASION", "ÉVADÉ"]],
	["saisie", ["SAISI", "ARRAISONN", "CARGAISON", "DESCENTE", "RAFLE", "FAUX BILLETS", "TRAFIC", "CONTREBANDE", "CAMBRIOL", "BRAQUAGE", "CASSE DU"]],
	["famille", ["FAMILLE", "FAMILLES", "PARRAIN", "PÈGRE", "COMMISSION", "CAPO", "CLAN", "GANG", "EST TOMBÉE", "RENAÎT", "CHASSÉE", "LIEUTENANT", "SCISSION", "GUERRE INTERNE", "RÉUNION SECRÈTE", "AU SOMMET", "LES HOMMES DE", "CHANGE DE CAMP", "PASSE À L'ENNEMI", "MAFIA", "CHANTAGE"]],
]


func crime_photo(titre: String) -> String:
	var t := titre.to_upper()
	for row in NP_CRIME:
		for k in row[1]:
			if t.contains(String(k)):
				return String(row[0])
	return ""


const NP_CAPTIONS := {
	"tribunal": "Les marches du palais de justice, assiégées par nos reporters.",
	"funerailles": "Le cortège devant l'église : tout le milieu était là.",
	"fusillade": "La scène, quelques minutes après les coups de feu. La police a bouclé la rue.",
	"fbi": "Des agents fédéraux emportent des cartons de documents.",
	"arrestation": "L'interpellation, sous les yeux des passants.",
	"saisie": "La marchandise saisie, alignée sur le trottoir.",
	"famille": "Le convoi des berlines noires, photographié de l'autre trottoir.",
}


func _np_photo_tex(key: String) -> Texture2D:
	var path := "res://assets/ui/presse/%s.png" % key
	if ResourceLoader.exists(path):
		return load(path)
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	return ImageTexture.create_from_image(img) if img != null else null


func _np_font(l: Control, key: String, size: int, col: Color) -> void:
	var f: Font = np_fonts.get(key, null)
	var rich := l is RichTextLabel                  # les textes avec des chiffres sont des RichTextLabel (_wrap)
	var fk := "normal_font" if rich else "font"
	if f != null:
		l.add_theme_font_override(fk, f)
	else:
		l.remove_theme_font_override(fk)
	l.add_theme_font_size_override("normal_font_size" if rich else "font_size", size)
	l.add_theme_color_override("default_color" if rich else "font_color", col)


func _np_style(mode: String) -> void:
	# deux journaux, deux allures : papier crème et gothique pour la Gazette, papier gris, bandeau noir et linéale pour « Minuit Chicago »
	np_mode = mode
	var sb: StyleBoxFlat = ui["np_sb"]
	var band: StyleBoxFlat = ui["np_band_sb"]
	var crime := mode == "crime"
	var ink := Color(0.06, 0.06, 0.06) if crime else Color(0.1, 0.08, 0.06)
	sb.bg_color = Color(0.8, 0.8, 0.77) if crime else Color(0.93, 0.89, 0.78)
	sb.border_color = Color(0.02, 0.02, 0.02) if crime else Color(0.1, 0.08, 0.06)
	sb.set_border_width_all(5 if crime else 3)
	band.bg_color = Color(0.04, 0.04, 0.04) if crime else Color(0, 0, 0, 0)
	ui["paper"].rotation_degrees = 1.2 if crime else -1.0
	ui["np_mast"].text = "MINUIT CHICAGO" if crime else "La Gazette de State Street"
	_np_font(ui["np_mast"], "cond" if crime else "gothic", 50 if crime else 44, Color(0.95, 0.94, 0.9) if crime else ink)
	ui["np_sub"].text = "CRIMES · POLICE · TRIBUNAUX — LE JOURNAL QUI NE DORT JAMAIS" if crime else "Le journal du quartier · la rue, le bar et les voisins · fondé en 1911"
	_np_font(ui["np_sub"], "cond" if crime else "serif_i", 13, Color(0.75, 0.73, 0.68) if crime else ink)
	ui["np_extra"].visible = crime
	_np_font(ui["np_extra"], "cond", 30, Color(0.85, 0.1, 0.07))
	_np_font(ui["np_date"], "cond" if crime else "serif", 14, ink)
	_np_font(ui["np_title"], "cond" if crime else "serif_b", 42 if crime else 30, ink)
	_np_font(ui["np_text"], "type" if crime else "serif", 15 if crime else 16, ink)
	_np_font(ui["np_caption"], "serif_i", 11, ink)
	ui["np_econ_box"].visible = not crime
	ui["np_photo_col"].visible = crime
	ui["np_car"].visible = not crime
	ui["np_ads"].visible = not crime


func _np_fill_crime(e: Dictionary, photo: String) -> void:
	var ink := Color(0.06, 0.06, 0.06)
	ui["np_photo"].texture = _np_photo_tex(photo)
	ui["np_caption"].text = "Ci-dessus : " + String(NP_CAPTIONS.get(photo, "Photo de nos reporters."))
	# les brèves du milieu : ce que sait la rédaction (la pression, le dossier, les familles)
	var br: HBoxContainer = ui["np_briefs"]
	for ch in br.get_children():
		ch.queue_free()
	var items: Array = []
	items.append(["LA POLICE SUR LES DENTS", "Les patrouilles se succèdent sur State Street." if heat > 60.0 else ("Le commissariat du quartier reste prudent." if heat > 25.0 else "Calme plat au commissariat : on joue aux cartes.")])
	if empire != null and bool(empire.fed_active):
		items.append(["LE FBI ENQUÊTE", "Selon nos sources, le dossier des fédéraux sur un certain bar de State Street s'épaissit (%d pages)." % int(empire.evidence * 3.0 + 12.0)])
	else:
		items.append(["LES FÉDÉRAUX ABSENTS", "Washington a d'autres chats à fouetter : pas un G-man en vue."])
	items.append(["LA RUMEUR", ["On parle d'une réunion au sommet dans une arrière-boutique de Little Italy.", "Un camion de whisky aurait changé de propriétaire à minuit sur les quais.", "Un témoin a soudain perdu la mémoire, et gagné une voiture neuve.", "Les bookmakers de la ville ne prennent plus de paris sur un certain procès."][int(day) % 4]])
	for it in items:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.custom_minimum_size = Vector2(200, 0)
		br.add_child(col)
		var t := _wrap(String(it[0]), 13, ink, 200)
		_np_font(t, "cond", 14, ink)
		col.add_child(t)
		var x := _wrap(String(it[1]), 11, ink, 200)
		_np_font(x, "type", 11, ink)
		col.add_child(x)


## la réclame automobile de l'année (photo tramée tirée des modèles du jeu) et les petites annonces de la Gazette
const NP_CAR_ADS := [
	[1930, "ford_v8", "LA NOUVELLE FORD V8", "Huit cylindres pour le prix d'une quatre.", "à partir de $ 535"],
	[1935, "packard", "PACKARD ONE-TWENTY", "La voiture des gens qui comptent.", "à partir de $ 990"],
	[1940, "lincoln40", "LINCOLN ZEPHYR", "La ligne de demain, dès aujourd'hui.", "à partir de $ 1 360"],
	[1941, "ford41", "FORD SUPER DE LUXE", "Plus grande, plus solide, plus belle.", "à partir de $ 850"],
	[1942, "ford41", "PRENEZ SOIN DE VOTRE FORD", "Pas de voitures neuves pendant la guerre. Achetez des bons : la route vous attend après la victoire.", "révision complète $ 4"],
	[1946, "mercury49", "LA NOUVELLE MERCURY", "Faites le grand saut : la Mercury de l'après-guerre.", "à partir de $ 2 000"],
	[1955, "belair55", "CHEVROLET BEL AIR", "Un V8 qui fait tourner les têtes.", "à partir de $ 2 100"],
	[1958, "impala58", "CHEVROLET IMPALA", "Plus longue, plus basse, plus large.", "à partir de $ 2 600"],
	[1964, "mustang64", "FORD MUSTANG", "La voiture que vous avez imaginée.", "à partir de $ 2 368"],
]
const NP_SMALL_ADS := [
	[1930, 2000, "ON CHERCHE plongeur, nourri le soir. Se présenter chez Joe's, State Street, après 18 h."],
	[1930, 2000, "JEUNE HOMME sérieux, permis de conduire, cherche place de chauffeur-livreur. Écrire au journal, réf. 214."],
	[1930, 2000, "À LOUER chambre meublée, eau chaude à l'étage, 3 $ la semaine. Pension Lorraine, State Street."],
	[1930, 2000, "PERDU chien noir et blanc répondant au nom de Capitaine. Bonne récompense."],
	[1930, 2000, "LEÇONS de piano à domicile, prix modérés. Mlle Kowalska, Maxwell Street."],
	[1930, 2000, "DACTYLO expérimentée, 60 mots à la minute, cherche emploi de bureau. Références."],
	[1930, 2000, "À VENDRE glacière en chêne, presque neuve, 8 $. Demander M. Bauer, boulangerie."],
	[1930, 1941, "LA TONNELLERIE DUBOIS embauche deux ouvriers, Kinzie Street. Se présenter à 7 h."],
	[1930, 1935, "HOMME de 40 ans, ancien contremaître, accepte tout travail. Ne craint pas l'effort."],
	[1941, 1946, "LA FONDERIE CALUMET embauche, équipes de nuit, contrats de l'armée. Les dames sont bienvenues."],
	[1941, 1946, "ÉCHANGE tickets de sucre contre tickets d'essence. Discrétion. Écrire réf. 88."],
	[1946, 2000, "À VENDRE poste de radio Philco, parfait état, 15 $."],
	[1950, 2000, "À VENDRE poste de télévision, image parfaite, 90 $. Cause départ."],
	[1946, 2000, "LA COMPAGNIE DE TRANSPORT de Kinzie Street recherche chauffeurs, permis poids lourd exigé."],
	[1955, 2000, "GROUPE de jeunes cherche salle pour répéter le samedi. Musique moderne. Bruyants mais polis."],
]


func _np_ads(yr: int, ink: Color) -> void:
	var box: HBoxContainer = ui["np_ads"]
	for ch in box.get_children():
		ch.queue_free()
	# pas de réclame automobile si le journal annonce déjà des voitures nouvelles
	var car_news := false
	for cn in (ui["np_car"] as Control).get_children():
		if not cn.is_queued_for_deletion():
			car_news = true
	var ad: Array = NP_CAR_ADS[0]
	for a in NP_CAR_ADS:
		if yr >= int(a[0]):
			ad = a
	if not car_news:
		var frame := PanelContainer.new()
		var fsb := StyleBoxFlat.new()
		fsb.bg_color = Color(0.96, 0.93, 0.84)
		fsb.border_color = ink
		fsb.set_border_width_all(2)
		fsb.set_content_margin_all(6)
		frame.add_theme_stylebox_override("panel", fsb)
		frame.custom_minimum_size = Vector2(250, 0)
		box.add_child(frame)
		var av := VBoxContainer.new()
		av.add_theme_constant_override("separation", 1)
		frame.add_child(av)
		var tex := TextureRect.new()
		tex.texture = _np_photo_tex("pub_" + String(ad[1]))
		tex.custom_minimum_size = Vector2(236, 118)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		av.add_child(tex)
		var at := _lbl(String(ad[2]), 16, ink)
		at.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_np_font(at, "serif_b", 16, ink)
		av.add_child(at)
		var sl := _wrap(String(ad[3]), 12, ink, 236)
		_np_font(sl, "serif_i", 12, ink)
		av.add_child(sl)
		var pr := _wrap("%s · %s" % [ad[4], "chez Malone, Maxwell Street" if malone_lot else "chez votre concessionnaire"], 11, ink, 236)
		_np_font(pr, "serif", 11, ink)
		av.add_child(pr)
	# les petites annonces : quatre au hasard parmi celles de l'époque (les mêmes toute la journée)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.custom_minimum_size = Vector2(370 if not car_news else 640, 0)
	box.add_child(col)
	var h := _lbl("PETITES ANNONCES", 14, ink)
	_np_font(h, "serif_b", 14, ink)
	col.add_child(h)
	col.add_child(_np_rule(ink, 1))
	var pool: Array = []
	for sa in NP_SMALL_ADS:
		if yr >= int(sa[0]) and yr < int(sa[1]):
			pool.append(String(sa[2]))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(day) * 7919 + yr
	for i in mini(4, pool.size()):
		var k := rng.randi_range(0, pool.size() - 1)
		var it := _wrap("• " + String(pool[k]), 11, ink, float(col.custom_minimum_size.x))
		_np_font(it, "serif", 12, ink)
		col.add_child(it)
		pool.remove_at(k)


func _np_rule(ink: Color, h: int) -> ColorRect:
	var r := ColorRect.new()
	r.color = ink
	r.custom_minimum_size = Vector2(0, h)
	return r


func _np_fill(e: Dictionary) -> void:
	var ink := Color(0.1, 0.08, 0.06)
	var up := Color(0.12, 0.42, 0.15)
	var down := Color(0.62, 0.1, 0.08)
	# l'encadré « Économie » : les cours du jour à Wall Street
	var econ: VBoxContainer = ui["np_econ"]
	for ch in econ.get_children():
		ch.queue_free()
	var t1 := _lbl("ÉCONOMIE", 20, ink)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	econ.add_child(t1)
	var t2 := _lbl("Les cours de Wall Street", 12, ink)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	econ.add_child(t2)
	econ.add_child(_np_rule(ink, 1))
	var yr := int(e["date"][0])
	if bourse != null:
		var mine := 0.0
		for s in BOURSE.STOCKS:
			if yr < int(BOURSE.STOCKS[s].get("annee", 0)):
				continue
			var h: Array = bourse.hist.get(s, [])
			var p := float(bourse.price.get(s, 0.0))
			var ch := (p / float(h[h.size() - 2]) - 1.0) if h.size() >= 2 and float(h[h.size() - 2]) > 0.0 else 0.0
			var held: bool = bourse.held.has(s)
			if held:
				mine += float(bourse.held[s]["n"]) * p
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			econ.add_child(row)
			var nm := _lbl(("★ " if held else "") + String(BOURSE.STOCKS[s]["nom"]), 12, ink)
			nm.custom_minimum_size = Vector2(150, 0)
			nm.clip_text = true
			row.add_child(nm)
			var pl := _lbl(_usd(p), 12, ink)
			pl.custom_minimum_size = Vector2(62, 0)
			pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(pl)
			var cl := _lbl("%s %+.1f %%" % ["▲" if ch >= 0.0 else "▼", ch * 100.0], 12, up if ch >= 0.0 else down)
			cl.custom_minimum_size = Vector2(60, 0)
			cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(cl)
		econ.add_child(_np_rule(ink, 1))
		if not econ_alerts.is_empty():
			var at := _lbl("ALERTE SUR TES VALEURS", 14, down)
			at.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			econ.add_child(at)
			for al in econ_alerts:
				econ.add_child(_wrap(String(al), 12, up if String(al).begins_with("▲") else down, 270))
			econ_alerts.clear()
			econ.add_child(_np_rule(ink, 1))
		if mine > 0.0:
			econ.add_child(_wrap("★ tes valeurs · portefeuille : %s" % _usd(mine), 12, ink, 270))
		else:
			econ.add_child(_wrap("Tu ne possèdes aucune action pour l'instant.", 12, ink, 270))
		if repealed():
			econ.add_child(_wrap("Le dollar tient bon, les banques prêtent, et les affaires reprennent dans le Loop.", 11, ink, 270))
	_np_car_news(ink)
	_np_ads(yr, ink)
	# les brèves
	var br: HBoxContainer = ui["np_briefs"]
	for ch2 in br.get_children():
		ch2.queue_free()
	for b in GAZ.pick(yr, 3):
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.custom_minimum_size = Vector2(200, 0)
		br.add_child(col)
		var bt := _wrap(String(b["t"]).to_upper(), 13, ink, 200)
		_np_font(bt, "serif_b", 13, ink)
		col.add_child(bt)
		var bx := _wrap(String(b["x"]), 11, ink, 200)
		_np_font(bx, "serif", 12, ink)
		col.add_child(bx)


## les voitures en vente : collection de Chicago, garage de Montreux, sportives à acheter en Europe
func _car_releases() -> Array:
	var out: Array = []
	for id in ED.COLLECTION:
		var cd: Dictionary = ED.COLLECTION[id]
		if String(cd["cat"]) != "voiture" or not cd.has("annee") or not ED.era_ok(cd, cal_date()):
			continue
		var price := ""
		if bool(cd.get("europe", false)):
			var ex: Dictionary = VGARAGE.EXPORT.get(id, {})
			price = "%s CHF, à acheter en Europe (onglet Suisse, garage de la villa)" % eur._chf(float(ex.get("chf", 0.0)) + VGARAGE.SHIP_CHF)
		else:
			price = "%s, sur le compte du Parrain" % _usd(float(cd["prix"]) * era_price_mult())
		out.append({"id": id, "nom": coll_name(id), "info": String(cd["info"]), "prix": price, "spec": coll_car_spec(id)})
	if vg != null:
		for id2 in VGARAGE.CARS:
			var vd: Dictionary = VGARAGE.CARS[id2]
			if not ED.era_ok(vd, cal_date()):
				continue
			out.append({"id": "mtx_" + id2, "nom": String(vd["nom"]), "info": String(vd["info"]), "prix": "%s CHF, au garage de la villa de Montreux" % eur._chf(float(vd["chf"])), "spec": [vd["model"], vd["col"], vd["col2"]]})
	return out


func _np_car_news(ink: Color) -> void:
	var box: VBoxContainer = ui["np_car"]
	for ch in box.get_children():
		ch.queue_free()
	var rel := _car_releases()
	if not car_news_init:
		# première fois (ou ancienne sauvegarde) : ce qui est déjà en vente n'est pas une nouveauté
		car_news_init = true
		for r0 in rel:
			car_news_seen.append(String(r0["id"]))
		return
	var pick: Dictionary = {}
	for r in rel:
		if not car_news_seen.has(String(r["id"])):
			pick = r
			break
	if pick.is_empty():
		return
	car_news_seen.append(String(pick["id"]))
	box.add_child(_np_rule(ink, 1))
	var t1 := _lbl("SALON DE L'AUTOMOBILE", 15, ink)
	box.add_child(t1)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	# la « photo » : un rendu 3D figé du modèle, en noir et blanc légèrement sépia
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(230, 125)
	svc.stretch = true
	svc.modulate = Color(0.95, 0.9, 0.78)
	row.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(230, 125)
	vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.78, 0.75, 0.68)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.68, 0.62)
	e.ambient_light_energy = 0.8
	e.adjustment_enabled = true
	e.adjustment_saturation = 0.15
	env.environment = e
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-45, 30, 0)
	key.light_energy = 1.2
	vp.add_child(key)
	P.cyl(vp, 4.0, 0.04, Vector3(0, -0.03, 0), P.mat(Color(0.55, 0.53, 0.5), 0.95))
	var spec: Array = pick["spec"]
	var stage := Node3D.new()
	vp.add_child(stage)
	if not spec.is_empty():
		var c = P.glb_car(String(spec[0]), stage, Vector3.ZERO, -0.5, spec[1], spec[2])
		if c == null:
			P.cadillac(stage, Vector3.ZERO, -0.5, spec[1])
	var cam := Camera3D.new()
	cam.fov = 32.0
	cam.position = Vector3(5.6, 2.0, 5.0)
	vp.add_child(cam)
	cam.look_at(Vector3(0, 0.7, 0), Vector3.UP)
	var tv := VBoxContainer.new()
	row.add_child(tv)
	tv.add_child(_wrap("Aujourd'hui, présentation de la nouvelle %s." % String(pick["nom"]), 15, ink, 390))
	tv.add_child(_wrap(String(pick["info"]), 12, ink, 390))
	tv.add_child(_wrap("Prix : %s." % String(pick["prix"]), 13, Color(0.45, 0.08, 0.06), 390))


## l'agent fédéral qui suit le dossier : Walter Kane, puis ses successeurs s'il est muté (empire.agent_gen)
const AGENT_NAMES := ["Walter Kane", "Harold Pruitt", "Frank Mallory", "Raymond Coyle", "Thomas Whitcomb"]


func agent_name() -> String:
	return agent_name_at(0 if empire == null else int(empire.agent_gen))


func agent_name_at(g: int) -> String:
	return String(AGENT_NAMES[clampi(g, 0, AGENT_NAMES.size() - 1)])


## remplace « Kane » par le nom de l'agent en poste dans les textes du jeu
func agent_fix(s: String) -> String:
	if empire == null or int(empire.agent_gen) <= 0 or s.find("ane") < 0:
		return s
	var full := agent_name()
	var sur: String = full.split(" ")[1]
	return s.replace("Walter Kane", full).replace("KANE", sur.to_upper()).replace("Kane", sur)


func _newspaper(e: Dictionary) -> void:
	# (les Unes sont déjà adaptées à l'agent en poste au moment où elles sont écrites, dans headline)
	if not ui.has("paper"):
		return
	var dd: Array = e["date"]
	var photo := String(e.get("photo", ""))
	var mode := String(e.get("journal", ""))
	if mode == "":
		photo = crime_photo(String(e["titre"]))
		mode = "crime" if photo != "" else "local"
	elif mode == "crime" and photo == "":
		photo = crime_photo(String(e["titre"]))
		if photo == "":
			photo = "famille"
	_np_style(mode)
	last_paper_min = game_min
	if mode == "crime":
		ui["np_date"].text = "ÉDITION DE NUIT · %d %s %d · 3 CENTS" % [dd[2], D.MONTHS[dd[1] - 1].to_upper(), dd[0]]
	else:
		ui["np_date"].text = "%s · %d %s %d · 1 CENT" % [e.get("edition", "ÉDITION SPÉCIALE"), dd[2], D.MONTHS[dd[1] - 1].to_upper(), dd[0]]
	ui["np_title"].text = e["titre"]
	ui["np_text"].text = e["texte"]
	if mode == "crime":
		_np_fill_crime(e, photo)
	else:
		_np_fill(e)
	ui["paper"].visible = true
	if speed_mult > 0.0:
		paused_speed = speed_mult
	speed_mult = 0.0


func _close_newspaper() -> void:
	audio.radio_stop()
	ui["paper"].visible = false
	speed_mult = paused_speed if paused_speed > 0.0 else 1.0
	_check_events()                                    # un autre journal en attente ?
	if not ui["paper"].visible and not news_queue.is_empty():
		_newspaper(news_queue.pop_front())


func buy_license() -> void:
	if licensed or not repealed() or money < D.LICENSE_PRICE:
		return
	money -= D.LICENSE_PRICE
	xp_gain("investissement")
	licensed = true
	heat = 0.0
	show_banner("Joe's est désormais un bar légal ! Plus de descentes, mais 15 % de taxes sur chaque verre.")
	_refresh_office()


func set_cal_step(s: int) -> void:
	cal_step = s
	cur_step = eff_cal_step()
	show_banner("Rythme du calendrier : " + D.CAL_STEPS[s])
	_refresh_menu()


func _refresh_menu() -> void:
	if not ui.has("cal_btns"):
		return
	for s in ui["cal_btns"]:
		ui["cal_btns"][s].button_pressed = s == cal_step
	if ui.has("news_cb"):
		ui["news_cb"].set_pressed_no_signal(daily_news_on)


# ================================================================== ARRIÈRE-COUR ET MAISON CLOSE

func _build_annex() -> void:
	if annex_node != null:
		annex_node.queue_free()
	annex_node = Node3D.new()
	annex_node.position = Vector3(0, 0, D.ANNEX_Z)
	level0.add_child(annex_node)
	if salon_sign != null:
		neon_signs.erase(salon_sign)
		salon_sign = null
	if annex_level == 0:
		P.annex_lot(annex_node, D.ANNEX_PRICE)
		_click_area(annex_node, Vector3(0, 2.4, -3.8), Vector3(3.0, 2.0, 1.0), func(): open_office("batiments"))
		return
	P.courtyard(annex_node)
	if tripot:
		P.poker_corner(annex_node)
	if annex_level == 1:
		P.annex_shell(annex_node)
		_click_area(annex_node, Vector3(0, 1.8, -2), Vector3(11.6, 3.6, 5), func(): open_office("batiments"))
	else:
		salon_sign = P.salon(annex_node, salon_up.has("aile"), salon_up)
		_salon_people()
		var stop := 9.9 if salon_up.has("aile") else 6.6
		STREET_ART.salon(annex_node, stop, window_lit_mat)
		_art_snow_roof(annex_node, Vector3(0, stop + 0.94, -4.35), 3.3, 0.33)
		_click_area(annex_node, Vector3(0, stop / 2.0, -2), Vector3(11.6, stop, 5), func(): open_office("personnel"))
		var extras := []
		if salon_up.has("champagne"):
			extras.append("CHAMPAGNE")
		if salon_up.has("suites"):
			extras.append("SUITES")
		if salon_up.has("musique"):
			extras.append("♪ PIANO")
		if not extras.is_empty():
			var el := P.label(annex_node, " · ".join(extras), Vector3(0, (9.9 if salon_up.has("aile") else 6.6) + 2.0, -4.0), 36, Color(1.0, 0.55, 0.7))
			el.modulate = Color(2.2, 0.6, 1.0)


func _salon_people() -> void:
	# la tenancière à la réception et quelques filles visibles dans la coupe du Salon Rouge
	var n := int(staff["hotesse"])
	var spots := [[Vector3(-4.4, 0.08, -2.2), 0.0, Color(0.1, 0.1, 0.12)], [Vector3(0.9, 0.08, -1.0), 0.3, Color(0.65, 0.05, 0.15)], [Vector3(3.2, 0.08, -0.5), -0.3, Color(0.35, 0.05, 0.4)],
		[Vector3(2.0, 3.38, -0.3), 0.3, Color(0.85, 0.75, 0.6)], [Vector3(-2.6, 0.08, -0.6), -0.4, Color(0.2, 0.3, 0.55)], [Vector3(3.6, 6.68, -0.3), 0.0, Color(0.6, 0.1, 0.2)]]
	for i in mini(spots.size(), 1 + n):
		if spots[i][0].y > 6.0 and not salon_up.has("aile"):
			continue
		var h = PERSON.new()
		annex_node.add_child(h)
		h.setup(self, "hotesse", spots[i][2], Color(0, 0, 0), "bun")
		h.state = "idle"
		h.position = spots[i][0]
		h.rotation.y = spots[i][1]


func buy_annex() -> void:
	if annex_level > 0 or money < D.ANNEX_PRICE:
		return
	money -= D.ANNEX_PRICE
	xp_gain("investissement")
	annex_level = 1
	_build_annex()
	focus_annex()
	show_banner("L'arrière-cour est à toi : une porte de service relie maintenant le bar à la cour. Le local côté ruelle attend d'être aménagé.")
	_refresh_office()


func buy_salon() -> void:
	if annex_level != 1 or dirty_cash() < D.SALON_PRICE:
		return
	pay_dirty(D.SALON_PRICE)                 # une maison close ne se paie pas avec un chèque
	xp_gain("investissement")
	annex_level = 2
	_build_annex()
	if int(staff["hotesse"]) == 0:
		staff["hotesse"] = 2
	_update_staff()
	focus_annex()
	show_banner("Le Salon Rouge ouvre ses portes sur la ruelle ! Ouvert de 20 h à 4 h. Deux hôtesses sont déjà embauchées (Bureau → Personnel).")
	_refresh_office()


func _view_annex() -> void:
	close_office()
	focus_annex()


func focus_annex() -> void:
	set_level(0)
	cam_pivot.position.x = 0.0
	cam_pivot.position.z = D.ANNEX_Z - 2.0


func salon_open() -> bool:
	if annex_level < 2 or closed_until > 0.0 or int(staff["hotesse"]) <= 0:
		return false
	if flics != null and flics.lying_low():
		return false
	var h := hour()
	return h >= 20.0 or h < 4.0


func salon_free() -> int:
	return int(staff["hotesse"]) - salon_slots.size() - salon_pending


func _salon_wants(ct: String, mult := 1.0) -> bool:
	if not salon_open() or salon_free() <= 0:
		return false
	return randf() < float(D.SALON_CHANCE[ct]) * mult * salon_mult("visiteurs")


func _send_bar_client_to_salon(c) -> void:
	# le client passe par la porte de service, traverse la cour et entre par derrière
	order_queue.erase(c)
	if String(c.seat) != "" and seats.has(c.seat):
		seats[c.seat]["taken"] = null
	c.seat = ""
	c.sit(false)
	c.state = "to_salon"
	salon_pending += 1
	var z := D.ANNEX_Z
	c.go((_etage_down_path() if c.position.y > 2.0 else []) + [Vector3(2.8, 0, -12.3), Vector3(2.8, 0, -13.8), Vector3(2.0, 0, z + 1.4), Vector3(2.0, 0, z + 0.4)])


func _salon_enter(p) -> void:
	salon_pending = maxi(0, salon_pending - 1)
	if not salon_open():
		p.state = "leaving"
		p.go([Vector3(0, 0, D.BACK_Z + 4.0), Vector3(-STREET_END, 0, D.BACK_Z + 4.0)])
		return
	var price := float(D.SALON_VISIT[p.ctype]) * era_price_mult() * mod("salon") * trait_avg("hotesse", "salon") * salon_mult("prix")
	money += price
	book("salon", price)
	today["salon"] += price
	today["visites"] += 1
	empire.dirty_income(price)
	xp_gain("visite")
	heat = minf(100.0, heat + D.SALON_HEAT * heat_mult() * trait_avg("hotesse", "discretion") * salon_mult("heat") * (flics.heat_x() if flics != null else 1.0))
	salon_slots.append({"end": game_min + D.SALON_TIME * randf_range(0.8, 1.3), "ctype": p.ctype})
	_float_text(p.global_position + Vector3(0, 2.2, 0), "Salon Rouge +%s" % _usd(price), Color(1, 0.5, 0.65))
	_remove(p)


func _salon_process() -> void:
	for s in salon_slots.duplicate():
		if game_min >= float(s["end"]):
			salon_slots.erase(s)
			# le visiteur ressort côté ruelle, le chapeau bien enfoncé
			var p = _make_walker(String(s["ctype"]))
			var exit_x := STREET_END if randf() < 0.5 else -STREET_END
			p.position = Vector3(0, 0, D.ANNEX_Z - 4.4)
			p.state = "leaving"
			p.go([Vector3(0, 0, D.BACK_Z + 4.0), Vector3(exit_x, 0, D.BACK_Z + 4.0)])


func _make_walker(ct: String):
	var cd: Dictionary = D.CLIENTS[ct]
	var p = PERSON.new()
	level0.add_child(p)
	var coats: Array = cd["coats"]
	if f40 != null and f40.gi_on() and ct != "chic" and randf() < 0.35:
		# soldats et marins en permission
		if randf() < 0.4:
			p.setup(self, "passant", Color(0.9, 0.9, 0.92), Color(0.95, 0.95, 0.95), "marin")
		else:
			p.setup(self, "passant", Color(0.36, 0.38, 0.24), Color(0.3, 0.32, 0.2), "calot")
	else:
		p.setup(self, "passant", coats[randi() % coats.size()], cd["hat_col"], cd["hat"] if randf() < 0.9 else "none")
	p.ctype = ct
	p.pref = _pick_pref(ct)
	people.append(p)
	return p


const FLANE_ROUTES := [
	# trottoir d'en face de State Street, d'un bout à l'autre
	[Vector3(-58.0, 0, 10.4), Vector3(58.0, 0, 10.4)],
	[Vector3(58.0, 0, 11.0), Vector3(-58.0, 0, 11.0)],
	# devant la villa et le parc (State Street prolongée)
	[Vector3(-60.0, 0, 10.9), Vector3(-111.0, 0, 10.9)],
	[Vector3(-111.0, 0, 0.6), Vector3(-60.0, 0, 0.6)],
	# State Street → rue de liaison → Lakeside Avenue (devant les pavillons)
	[Vector3(-20.0, 0, 10.6), Vector3(-44.1, 0, 10.8), Vector3(-44.1, 0, 44.2), Vector3(-111.0, 0, 44.2)],
	[Vector3(-111.0, 0, 44.0), Vector3(-44.2, 0, 44.0), Vector3(-44.2, 0, 10.6), Vector3(40.0, 0, 10.6)],
	# le long du parc, côté pavillons
	[Vector3(-52.0, 0, 36.4), Vector3(-111.0, 0, 36.4)],
	# la ruelle O'Leary, sur ses deux trottoirs
	[Vector3(-58.0, 0, D.BACK_Z + 4.1), Vector3(58.0, 0, D.BACK_Z + 4.1)],
	[Vector3(58.0, 0, D.BACK_Z + 3.7), Vector3(-58.0, 0, D.BACK_Z + 3.7)],
	[Vector3(-58.0, 0, D.BACK_Z - 3.9), Vector3(58.0, 0, D.BACK_Z - 3.9)],
	[Vector3(58.0, 0, D.BACK_Z - 4.2), Vector3(-58.0, 0, D.BACK_Z - 4.2)],
	# le quai du port
	[Vector3(72.0, 0, -45.0), Vector3(72.0, 0, 40.0)],
	[Vector3(71.2, 0, 40.0), Vector3(71.2, 0, -45.0)],
]


func _spawn_flaneur() -> void:
	if view_level != 0 or _count_people(["flane"], true) > int(45.0 * passants_mult()):
		return
	var p = _make_walker(_pick_ctype())
	p.state = "flane"
	p.checked_door = true
	var rt: Array = FLANE_ROUTES[randi() % FLANE_ROUTES.size()]
	var jit := Vector3(0, 0, randf_range(-0.35, 0.35))
	var pts := []
	for q in rt:
		pts.append(Vector3(q) + jit)
	p.position = pts[0]
	pts.remove_at(0)
	p.exit_point = pts[pts.size() - 1]
	p.speed = randf_range(1.0, 1.5)
	p.go(pts)


func _route_siren(rc: Dictionary) -> void:
	# gyrophare qui clignote (rouge pour la police, bleu pour le FBI)
	if not rc.has("siren"):
		return
	var car: Node3D = rc["node"]
	var on := int(Time.get_ticks_msec() / 220) % 2 == 0
	if car.has_meta("siren"):
		var sm: MeshInstance3D = car.get_meta("siren")
		if sm.material_override is StandardMaterial3D:
			(sm.material_override as StandardMaterial3D).emission_energy_multiplier = 5.0 if on else 0.3
	if car.has_meta("siren_light"):
		var sl: OmniLight3D = car.get_meta("siren_light")
		sl.light_energy = 3.0 if on else 0.2


func _special_traffic(gdt: float) -> void:
	# des passages qui racontent la ville : éboueurs à l'aube, dépanneuse, patrouilles, FBI, course-poursuite
	if street_closed or view_level != 0 or in_title:
		return
	var h := hour()
	if h >= 6.0 and h < 6.5 and garbage_day != int(day):
		garbage_day = int(day)
		_spawn_garbage_truck()
		plow_hour = randf_range(5.0, 11.0)        # l'heure du chasse-neige de la journée
	if weather == "neige" and plow_day != int(day) and h >= plow_hour and h < 22.0:
		plow_day = int(day)
		_spawn_snowplow()
	var now := Time.get_ticks_msec()
	if tow_next_ms < 0:
		tow_next_ms = now + randi_range(10, 25) * 60000
	elif now >= tow_next_ms and speed_mult > 0.0:
		tow_next_ms = now + int(3600000.0 * randf_range(0.8, 1.2))
		_spawn_tow_truck()
	var hot := 1.0 + float(heat) / 50.0
	if randf() < gdt / 360.0 * hot:
		_spawn_patrol_pass(false)
	if cal_date()[0] >= 1935 and randf() < gdt / 840.0 * hot:
		_spawn_patrol_pass(true)
	if randf() < gdt / (1080.0 if (h >= 6.0 and h < 21.0) else 600.0):
		if flics != null:
			flics.random_chase()
		else:
			_spawn_chase()


func _westbound_route(turn_right: bool) -> Array:
	# devant Joe's vers l'ouest ; au carrefour de Maxwell Street, tout droit ou à droite (vers le nord)
	if turn_right:
		return [Vector3(56.0, 0, LANE_W), Vector3(D.CROSS_X + 1.5, 0, LANE_W), Vector3(D.CROSS_X + 1.5, 0, -56.0)]
	return [Vector3(56.0, 0, LANE_W), Vector3(WEST_END, 0, LANE_W)]


func _occupied(p: Vector3, r: float) -> bool:
	for m in _vehicle_nodes():
		if is_instance_valid(m):
			var q: Vector3 = (m as Node3D).position
			if Vector2(q.x - p.x, q.z - p.z).length() < r:
				return true
	return false


func _add_route_car(c: Node3D, wp: Array, extra: Dictionary) -> Dictionary:
	var d0: Vector3 = (Vector3(wp[1]) - Vector3(wp[0])).normalized()
	if not extra.has("delay") and _occupied(wp[0], 8.0):
		extra["delay"] = 2.5                          # il attend que la place se libère avant de démarrer
	c.position = wp[0]
	c.rotation.y = atan2(-d0.z, d0.x)
	car_lights(c, float(extra.get("len", 4.6)))
	var rc := {"node": c, "wp": wp, "i": 1}
	rc.merge(extra, true)
	route_cars.append(rc)
	return rc


func _spawn_garbage_truck() -> void:
	# le camion-benne de la ville, à l'aube, qui s'arrête tous les dix mètres
	var wp := [Vector3(WEST_END, 0, 7.0), Vector3(58.0, 0, 7.0)]
	var t: Node3D = P.truck(level0, wp[0], 0.0, false, Color(0.25, 0.35, 0.22))
	var body := Node3D.new()
	t.add_child(body)
	P.box(body, Vector3(3.2, 1.7, 2.0), Vector3(-1.4, 1.75, 0), P.metal(Color(0.3, 0.42, 0.26), 0.6))
	P.box(body, Vector3(0.3, 1.5, 1.9), Vector3(-3.1, 1.6, 0), P.metal(Color(0.2, 0.28, 0.18), 0.6))
	var l := P.label(body, "CITY OF CHICAGO\nSANITATION", Vector3(-1.4, 1.9, 1.02), 30, Color(0.95, 0.92, 0.7))
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.pixel_size = 0.006
	for sz in [-1.15, 1.15]:
		var bm = PERSON.new()
		body.add_child(bm)
		bm.setup(self, "passant", Color(0.35, 0.33, 0.25), Color(0.25, 0.22, 0.18), "cap")
		bm.state = "idle"
		bm.position = Vector3(-3.4, 0.35, sz * 0.7)
		bm.rotation.y = -PI / 2.0
	_add_route_car(t, wp, {"speed": 3.0, "stop_every": 10.0, "len": TRUCK_LEN})


func _spawn_snowplow() -> void:
	# le chasse-neige de la ville : lame orange en biais, gyrophare ambre, gerbe de neige sur le côté, sablage derrière
	var east := randf() < 0.5
	var wp := [Vector3(WEST_END, 0, 7.0), Vector3(58.0, 0, 7.0)] if east else [Vector3(56.0, 0, LANE_W), Vector3(WEST_END, 0, LANE_W)]
	var t: Node3D = P.truck(level0, wp[0], 0.0, false, Color(0.85, 0.42, 0.08))
	_add_route_car(t, wp, {"speed": 4.0, "siren": true, "len": TRUCK_LEN})   # d'abord, pour que les phares restent sur le camion et pas sur la lame
	var kit := Node3D.new()
	t.add_child(kit)
	var orange := P.metal(Color(0.95, 0.55, 0.1), 0.5)
	var black := P.mat(Color(0.06, 0.06, 0.06), 0.6)
	# la lame, inclinée pour rejeter la neige vers le trottoir (à droite du sens de marche)
	var blade := P.box(kit, Vector3(0.18, 0.85, 2.9), Vector3(3.05, 0.48, 0.15), orange)
	blade.rotation.y = -0.35
	for k in 5:
		var stripe := P.box(blade, Vector3(0.02, 0.84, 0.18), Vector3(0.1, 0, -1.2 + k * 0.6), black)
		stripe.rotation.x = 0.6
	P.box(kit, Vector3(0.6, 0.12, 0.6), Vector3(2.6, 0.55, 0), black)          # le bras de poussée
	# la sableuse à l'arrière, et sa trémie
	P.box(kit, Vector3(1.6, 1.0, 1.6), Vector3(-1.5, 1.45, 0), P.metal(Color(0.35, 0.36, 0.38), 0.6))
	P.box(kit, Vector3(1.8, 0.12, 1.8), Vector3(-1.5, 2.0, 0), P.mat(Color(0.55, 0.48, 0.38), 0.95))
	var l := P.label(kit, "CITY OF CHICAGO\nSTREETS DEPT.", Vector3(0.8, 1.55, 0.76), 24, Color(0.1, 0.08, 0.05))
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.pixel_size = 0.005
	# le gyrophare ambre sur la cabine
	var beacon := P.box(kit, Vector3(0.24, 0.18, 0.24), Vector3(0.75, 2.12, 0), P.emissive(Color(1.0, 0.6, 0.1), 0.3))
	t.set_meta("siren", beacon)
	t.set_meta("siren_light", P.light(kit, Vector3(0.75, 2.5, 0), 7.0, Color(1.0, 0.6, 0.15), 0.0))
	# la gerbe de neige qui jaillit au bout de la lame, et le sable qui tombe derrière
	var spray := CPUParticles3D.new()
	spray.position = Vector3(3.2, 0.5, 1.6)
	spray.amount = 60
	spray.lifetime = 0.9
	spray.direction = Vector3(0.3, 0.9, 1.0)
	spray.spread = 25.0
	spray.initial_velocity_min = 2.5
	spray.initial_velocity_max = 4.0
	spray.gravity = Vector3(0, -7.0, 0)
	spray.scale_amount_min = 0.6
	spray.scale_amount_max = 1.4
	var sm := SphereMesh.new()
	sm.radius = 0.07
	sm.height = 0.14
	sm.radial_segments = 6
	sm.rings = 3
	spray.mesh = sm
	spray.material_override = P.mat(Color(0.95, 0.96, 1.0), 0.8)
	kit.add_child(spray)
	var sand := CPUParticles3D.new()
	sand.position = Vector3(-2.4, 0.9, 0)
	sand.amount = 30
	sand.lifetime = 0.5
	sand.direction = Vector3(-0.3, -1.0, 0)
	sand.spread = 40.0
	sand.initial_velocity_min = 0.5
	sand.initial_velocity_max = 1.2
	var sm2 := SphereMesh.new()
	sm2.radius = 0.03
	sm2.height = 0.06
	sm2.radial_segments = 4
	sm2.rings = 2
	sand.mesh = sm2
	sand.material_override = P.mat(Color(0.5, 0.42, 0.32), 0.9)
	kit.add_child(sand)
	show_banner("❄ Le chasse-neige de la ville passe sur State Street.")


func _spawn_tow_truck() -> void:
	# une dépanneuse qui remorque une voiture en panne (ou une voiture « mal garée »)
	var east := randf() < 0.5
	var wp := [Vector3(WEST_END, 0, 7.0), Vector3(58.0, 0, 7.0)] if east else [Vector3(56.0, 0, LANE_W), Vector3(WEST_END, 0, LANE_W)]
	var t: Node3D = P.truck(level0, wp[0], 0.0, false, Color(0.75, 0.55, 0.1))
	var crane := Node3D.new()
	t.add_child(crane)
	var steel := P.metal(Color(0.15, 0.15, 0.16), 0.4)
	P.box(crane, Vector3(0.25, 2.2, 0.25), Vector3(-1.8, 1.9, 0), steel)
	var boom := P.box(crane, Vector3(2.0, 0.18, 0.18), Vector3(-2.6, 2.7, 0), steel)
	boom.rotation.z = -0.5
	P.box(crane, Vector3(0.04, 1.2, 0.04), Vector3(-3.4, 1.8, 0), steel)
	var l := P.label(crane, "GARAGE O'MALLEY · DÉPANNAGE", Vector3(0.8, 1.6, 1.0), 26, Color(0.1, 0.08, 0.05))
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.pixel_size = 0.005
	# la voiture remorquée, l'avant soulevé, accrochée derrière
	var towed: Node3D = street_car(street_model(), crane, Vector3(-5.9, 0.35, 0), 0.0, civilian_traffic_color())
	towed.rotation.z = 0.12
	_add_route_car(t, wp, {"speed": 5.0, "len": TRUCK_LEN})


func _spawn_patrol_pass(fbi: bool) -> void:
	# une voiture de police (ou une berline noire du FBI, gyrophare bleu) passe devant Joe's,
	# puis continue tout droit ou prend à droite dans Maxwell Street
	var wp := _westbound_route(randf() < 0.5)
	var c: Node3D
	var waved := false
	if fbi:
		c = make_fbi_car(wp[0], PI)
	else:
		c = make_police_car(level0, wp[0], PI)
		if flics != null:
			waved = flics.on_patrol_pass()
	# on peut cliquer sur la voiture qui passe (enveloppe à l'agent ; le FBI ne se corrompt pas)
	if flics != null:
		_click_area(c, Vector3(0, 1.0, 0), Vector3(4.6, 2.2, 2.2), flics.click_car.bind(fbi))
	var siren := fbi or (randf() < 0.3 and not waved)
	_add_route_car(c, wp, {"speed": 6.5, "siren": true} if siren else {"speed": 6.5})


# la voiture de patrouille change tous les 5 ans (comme les vraies flottes de la police de Chicago)
const POLICE_ERAS := [[0, ""], [1935, "ford_v8"], [1940, "lincoln40"], [1945, "ford41"], [1950, "mercury49"], [1955, "belair55"], [1960, "impala58"], [1965, "impala64"]]
# « POLICE » sur les portières : centre (x, y, distance au plan médian, 1 cm devant la tôle) et inclinaison du flanc (rad)
const POLICE_DOOR := {"lincoln40": [Vector3(-0.23, 0.78, 0.79), 0.14], "ford41": [Vector3(-0.3, 0.8, 0.79), 0.12],
	"mercury49": [Vector3(0.15, 0.66, 0.904), 0.17], "belair55": [Vector3(0.16, 0.64, 0.92), 0.14],
	"impala58": [Vector3(0.07, 0.64, 0.965), 0.12], "impala64": [Vector3(0.11, 0.64, 1.001), 0.1]}


func police_model() -> String:
	var y := int(cal_date()[0])
	var m := ""
	for e in POLICE_ERAS:
		if y >= int(e[0]):
			m = String(e[1])
	return m


## voiture de police de l'époque : berline noire (toit ou flancs blancs sur les modèles bicolores), « POLICE » sur les portières, gyrophare rouge
func make_police_car(parent: Node3D, pos: Vector3, rot: float) -> Node3D:
	var m: String = police_model()
	if m == "":
		return P.police_car(parent, pos, rot)
	var c: Node3D = street_car(m, parent, pos, rot, Color(0.04, 0.04, 0.05))
	var bb := _local_aabb(c)
	var top := bb.end.y if bb.size.y > 0.5 else 1.7
	var zw := maxf(absf(bb.position.z), absf(bb.end.z)) if bb.size.z > 0.5 else 0.8
	# inscription posée SUR la portière quand on connaît la tôle du modèle (sinon : au bord de la boîte englobante)
	var door: Array = POLICE_DOOR.get(m, [Vector3(-0.3, top * 0.5, zw + 0.03), 0.0])
	var at: Vector3 = door[0]
	for sgn in [-1.0, 1.0]:
		var t := Label3D.new()
		t.text = "POLICE"
		t.font_size = 44
		t.pixel_size = 0.006
		t.modulate = Color(0.95, 0.95, 0.9)
		t.outline_size = 6
		t.outline_modulate = Color(0.05, 0.05, 0.08)
		t.position = Vector3(at.x, at.y, at.z * sgn)
		t.rotation = Vector3(float(door[1]), 0.0 if sgn > 0.0 else PI, 0.0)   # penchée comme le flanc
		c.add_child(t)
	var siren := P.box(c, Vector3(0.22, 0.16, 0.22), Vector3(-0.3, top + 0.08, 0), P.emissive(Color(1, 0.1, 0.05), 0.0))
	c.set_meta("siren", siren)
	c.set_meta("siren_light", P.light(c, Vector3(-0.3, top + 0.5, 0), 6.0, Color(1, 0.15, 0.1), 0.0))
	return c


## boîte englobante d'un modèle, dans son propre repère (pour poser gyrophare et inscriptions à la bonne hauteur)
func _local_aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is GeometryInstance3D and not (n is Label3D):
			var t := Transform3D.IDENTITY
			var cur: Node = n
			while cur != root and cur != null:
				t = (cur as Node3D).transform * t
				cur = cur.get_parent()
			var bb: AABB = t * (n as GeometryInstance3D).get_aabb()
			if first:
				out = bb
				first = false
			else:
				out = out.merge(bb)
	return out


func make_fbi_car(pos: Vector3, rot: float) -> Node3D:
	# berline noire du Bureau, gyrophare bleu sur le toit ; la flotte change tous les 5 ans (un modèle à part, pas celui de la police)
	var c: Node3D = street_car(fbi_model(), level0, pos, rot, Color(0.03, 0.03, 0.035))
	var bb := _local_aabb(c)
	var top := bb.end.y if bb.size.y > 0.5 else 1.85
	var sm := P.box(c, Vector3(0.22, 0.16, 0.22), Vector3(-0.3, top + 0.08, 0), P.emissive(Color(0.15, 0.35, 1.0), 0.3))
	sm.material_override = P.emissive(Color(0.15, 0.35, 1.0), 0.3)
	c.set_meta("siren", sm)
	c.set_meta("siren_light", P.light(c, Vector3(-0.3, top + 0.5, 0), 6.0, Color(0.2, 0.4, 1.0), 0.0))
	return c


func fbi_model() -> String:
	var y := int(cal_date()[0])
	var m := "sedan"
	for e in FBI_ERAS:
		if y >= int(e[0]):
			m = String(e[1])
	return m


const FBI_ERAS := [[0, "sedan"], [1935, "packard"], [1940, "ford41"], [1945, "lincoln40"], [1950, "hudson51"], [1955, "continental56"], [1960, "continental61"]]


func _spawn_chase() -> void:
	# course-poursuite : un fuyard à toute allure, la police quelques secondes derrière, sirène hurlante
	var turn := randf() < 0.45
	var wp := _westbound_route(turn)
	var thief: Node3D = street_car(street_model(), level0, wp[0], PI, civilian_traffic_color())
	_add_route_car(thief, wp, {"speed": 14.0})
	var cop: Node3D = make_police_car(level0, wp[0], PI)
	_add_route_car(cop, wp.duplicate(), {"speed": 14.5, "siren": true, "delay": 1.6})
	if randf() < 0.5:
		var cop2: Node3D = make_police_car(level0, wp[0], PI)
		_add_route_car(cop2, wp.duplicate(), {"speed": 14.0, "siren": true, "delay": 3.0})
	play_sfx("siren", -10.0)


func _spawn_route_car() -> void:
	if street_closed or view_level != 0 or route_cars.size() >= 4:
		return
	var az := PARK_Z1 + 4.4
	var wp: Array
	if randf() < 0.5:
		# des pavillons vers le centre : Lakeside Avenue vers l'est, la rue de liaison vers le nord, State Street vers l'est
		wp = [Vector3(-112.0, 0, az + 1.5), Vector3(-46.2, 0, az + 1.5), Vector3(-46.2, 0, 7.0), Vector3(58.0, 0, 7.0)]
	else:
		# du centre vers les pavillons
		wp = [Vector3(56.0, 0, LANE_W), Vector3(-49.0, 0, LANE_W), Vector3(-49.0, 0, az - 1.5), Vector3(-112.0, 0, az - 1.5)]
	var d0: Vector3 = (wp[1] - wp[0]).normalized()
	var c: Node3D = street_car(street_model(), level0, wp[0], atan2(-d0.z, d0.x), civilian_traffic_color())
	car_lights(c)
	route_cars.append({"node": c, "wp": wp, "i": 1})


func _move_route_cars(dt: float) -> void:
	for rc in route_cars.duplicate():
		var car: Node3D = rc["node"]
		if not is_instance_valid(car):
			route_cars.erase(rc)
			continue
		var wp: Array = rc["wp"]
		var i := int(rc["i"])
		if i >= wp.size():
			car.queue_free()
			route_cars.erase(rc)
			continue
		_route_siren(rc)
		# départ différé (la police démarre quelques secondes après le fuyard)
		if float(rc.get("delay", 0.0)) > 0.0:
			rc["delay"] = float(rc["delay"]) - dt
			_fade_vehicle(rc, 0.0)
			continue
		# arrêts (le camion-poubelle vide les poubelles tous les quelques mètres)
		if float(rc.get("wait", 0.0)) > 0.0:
			rc["wait"] = float(rc["wait"]) - dt
			continue
		if not rc.has("siren") and _blocked(car):
			continue                                   # il attend que la voiture de devant avance
		var tgt: Vector3 = wp[i]
		var to := tgt - car.position
		to.y = 0.0
		var dist := to.length()
		var spd := float(rc.get("speed", 7.5))
		var step := spd * dt * (0.55 if dist < 4.0 and i < wp.size() - 1 else 1.0)     # il ralentit dans les virages
		if rc.has("stop_every"):
			rc["odo"] = float(rc.get("odo", 0.0)) + step
			if float(rc["odo"]) >= float(rc["stop_every"]):
				rc["odo"] = 0.0
				rc["wait"] = 2.5
		if dist <= step:
			car.position = tgt
			rc["i"] = i + 1
			if int(rc.get("hold_i", -1)) == i:
				rc["wait"] = float(rc.get("hold", 10.0))          # il s'arrête là un moment (la descente du FBI)
			continue
		var dir := to / dist
		car.position += dir * step
		car.rotation.y = lerp_angle(car.rotation.y, atan2(-dir.z, dir.x), minf(1.0, dt * 6.0))
		P.spin_wheels(car, step)
		# fondu au départ et à l'arrivée
		var from_start: float = car.position.distance_to(wp[0])
		var to_end: float = car.position.distance_to(wp[wp.size() - 1])
		_fade_vehicle(rc, clampf((minf(from_start, to_end) - 1.0) / 6.0, 0.0, 1.0))


func _spawn_side_walker() -> void:
	# passants de Maxwell Street et de la ruelle : ils animent le quartier, et la nuit certains filent au Salon Rouge
	if _count_people(["side_walk"], true) > 40:
		return
	var p = _make_walker(_pick_ctype())
	p.state = "side_walk"
	var fwd := randf() < 0.5
	if randf() < 0.5:
		var sx := D.CROSS_X + (4.0 if randf() < 0.5 else -4.0) + randf_range(-0.5, 0.5)
		var z0 := 44.0 if fwd else -54.0
		p.position = Vector3(sx, 0, z0)
		p.exit_point = Vector3(sx, 0, -54.0 if fwd else 44.0)
		p.checked_door = true
		p.go([p.exit_point])
	else:
		var sz := D.BACK_Z + (4.0 if randf() < 0.65 else -4.0) + randf_range(-0.4, 0.4)
		var x0 := -STREET_END if fwd else STREET_END
		p.position = Vector3(x0, 0, sz)
		p.exit_point = Vector3(-x0, 0, sz)
		if sz > D.BACK_Z and annex_level >= 2:
			p.go([Vector3(0, 0, sz)])
		else:
			p.checked_door = true
			p.go([p.exit_point])


func _side_walker_arrived(p) -> void:
	if p.checked_door:
		_remove(p)
		return
	p.checked_door = true
	if _salon_wants(p.ctype, 1.6):
		p.state = "to_salon"
		salon_pending += 1
		p.go([Vector3(0, 0, D.ANNEX_Z - 4.4)])
	else:
		p.go([p.exit_point])


# ================================================================== PATROUILLE DE POLICE

func _hourly() -> void:
	if in_title:
		return
	if int(hour()) == 15:
		_auto_restock_wh_low()
	if int(hour()) == 19 and cabaret and bar_ext and jrn != null and jrn.has_star() and bar_open():
		_star_arrives()
	if int(hour()) == 3:
		_star_limo_leaves()
	_wh_overflow()
	for gd in guards:
		gd.rotation.y = randf_range(-0.7, 0.7)
	# chaque heure de jeu : une voiture de police passe peut-être devant le bar
	# avant l'abrogation : l'agent réclame un pot-de-vin ; après : il vient boire un verre aux frais de la maison
	if patrol.size() > 0 or ui["paper"].visible or ui["dialog"].visible or police_prot():
		return
	var after := repealed()
	if licensed and not after:
		return
	var p_pass := (0.06 + heat / 100.0 * 0.06) if after else (0.08 + heat / 100.0 * 0.17)
	if randf() > p_pass:
		return
	var stop_chance := 0.12 + heat / 100.0 * 0.6
	if after:
		stop_chance = 0.3 if bar_open() else 0.0
	elif not bar_open():
		stop_chance *= 0.3
	if game_min < patrol_cooldown:      # il est passé récemment : il se contente de rouler
		stop_chance = 0.0
	var stops := randf() < stop_chance
	if stops:
		# répit après une visite : plus court quand la pression est forte
		patrol_cooldown = game_min + 60.0 * lerpf(30.0, 8.0, clampf(heat / 100.0, 0.0, 1.0))
	var car := make_police_car(level0, Vector3(58, 0, LANE_W), PI)
	patrol = {"node": car, "state": "stop" if stops else "pass", "cop": null, "t": 0.0, "mode": "drink" if after else "bribe", "seat": ""}


func _patrol_process(dt: float) -> void:
	if patrol.is_empty():
		return
	var car: Node3D = patrol["node"]
	var before := car.position.x
	# sécurité : si la discussion s'est perdue (fenêtre fermée par autre chose), l'agent repart
	if patrol["state"] in ["talk", "inside", "drink", "cop_out", "cop_back"]:
		patrol["age"] = float(patrol.get("age", 0.0)) + dt
		if float(patrol["age"]) > 90.0 and not ui["dialog"].visible:
			var cop = patrol.get("cop", null)
			if cop != null and is_instance_valid(cop):
				cop.queue_free()
			var s := String(patrol.get("seat", ""))
			if s != "" and seats.has(s):
				seats[s]["taken"] = null
			patrol["cop"] = null
			patrol["state"] = "leave"
			patrol["t"] = 0.0
	match patrol["state"]:
		"pass":
			car.position.x -= 6.0 * dt
			if car.position.x < WEST_END:
				_patrol_end()
				return
		"stop":
			# il se range contre le trottoir, devant la vitrine de droite, pour ne pas bloquer la circulation ni les taxis
			car.position.x = move_toward(car.position.x, PATROL_STOP_X, maxf(1.5, absf(car.position.x - PATROL_STOP_X)) * 0.9 * dt + 0.2 * dt)
			if absf(car.position.x - PATROL_STOP_X) < 10.0:
				car.position.z = move_toward(car.position.z, CURB_Z, 1.4 * dt)
			if absf(car.position.x - PATROL_STOP_X) < 0.05:
				car.position.x = PATROL_STOP_X
				car.position.z = CURB_Z
				patrol["state"] = "cop_out"
				var cop = PERSON.new()
				level0.add_child(cop)
				cop.setup(self, "flic", Color(0.12, 0.17, 0.3), Color(0.1, 0.12, 0.2), "fedora")
				cop.position = Vector3(PATROL_STOP_X - 0.6, 0, 1.6)
				cop.state = "cop_talk"
				cop.speed = 1.1
				cop.go([Vector3(1.2, 0, 1.5), door_front + Vector3(0.6, 0, 0)])
				patrol["cop"] = cop
				if view_level == 0:
					show_banner("Une voiture de police s'arrête devant Joe's…")
					if patrol["mode"] == "bribe":
						play_sfx("siren", -8.0)
		"drink":
			patrol["t"] -= dt
			if float(patrol["t"]) <= 0.0:
				_patrol_cop_done()
		"leave":
			car.position.x -= minf(8.0, 2.0 + patrol["t"] * 3.0) * dt
			car.position.z = move_toward(car.position.z, LANE_W, 1.6 * dt)     # il reprend sa voie
			patrol["t"] += dt
			if car.position.x < WEST_END:
				_patrol_end()
				return
	P.spin_wheels(car, absf(car.position.x - before))
	# gyrophare : il clignote quand la voiture est arrêtée
	var on: bool = patrol["mode"] == "bribe" and patrol["state"] in ["cop_out", "talk", "cop_back"] and int(Time.get_ticks_msec() / 350) % 2 == 0
	var sm: MeshInstance3D = car.get_meta("siren")
	(sm.material_override as StandardMaterial3D).emission_energy_multiplier = 4.0 if on else 0.2
	var sl: OmniLight3D = car.get_meta("siren_light")
	sl.light_energy = 2.5 if on else 0.0


func _patrol_busy() -> bool:
	# une patrouille est entrée en discussion : c'est elle qui décidera (pot-de-vin, refus → descente éventuelle)
	return not patrol.is_empty() and String(patrol.get("state", "")) in ["talk", "inside", "drink", "cop_out", "cop_back"]


func _patrol_end() -> void:
	if patrol.has("node") and is_instance_valid(patrol["node"]):
		patrol["node"].queue_free()
	patrol = {}


func bribe_demand() -> float:
	return snappedf((10.0 + heat * 0.3) * (1.0 - 0.2 * sk("ami_flics")) * (0.5 if pol.has_contact("commissaire") else 1.0), 1.0)


func _patrol_cop_arrived(cop) -> void:
	if patrol["mode"] == "drink":
		_patrol_cop_enter(cop)
		return
	patrol["state"] = "talk"
	var amount := bribe_demand()
	var names := ["O'Malley", "Murphy", "Kowalski", "Russo", "Callahan"]
	var nm: String = names[randi() % names.size()]
	var txt: String = "L'agent %s descend de sa voiture et s'approche de la porte. « Joli petit commerce, Joe… Ce serait dommage que mes collègues s'y intéressent. Disons %s, et je n'ai rien vu. »" % [nm, _usd(amount)]
	txt += "\n\nPression policière actuelle : %d %%." % int(heat)
	var risk := clampi(int((0.45 + heat / 200.0) * (0.7 if sk("politicien") > 0 else 1.0) * 100.0), 0, 95)
	var opts := [
		["Payer %s" % _usd(amount), func(): _patrol_answer("pay", amount)],
		["Négocier (moitié prix, 50 % de chances)", func(): _patrol_answer("haggle", amount)],
		["Refuser (risque de descente : %d %%)" % risk, func(): _patrol_answer("refuse", amount)],
	]
	if annex_level >= 2:
		if day >= salon_gift_day:
			opts.insert(0, ["Lui offrir une soirée au Salon Rouge (gratuit, pression à 0)", func(): _patrol_answer("salon", amount)])
		else:
			txt += "\n\n(Une soirée gratuite au Salon Rouge ne sera de nouveau possible qu'à partir du jour %d.)" % salon_gift_day
	_event_dialog("La police est à la porte", txt, opts)


func _patrol_answer(choice: String, amount: float) -> void:
	match choice:
		"salon":
			heat = 0.0
			salon_gift_day = day + 5
			xp_gain("pot_de_vin")
			show_banner("L'agent ajuste sa cravate et file par la ruelle vers le Salon Rouge… Il oubliera tout ce qu'il a vu. (pression à 0)")
		"pay":
			if dirty_cash() >= amount:
				pay_dirty(amount)
				heat = maxf(0.0, heat - 15.0)
				show_banner("L'agent empoche l'enveloppe et touche son chapeau. (-%s, pression -15)" % _usd(amount))
			else:
				show_banner("Tu n'as pas assez d'argent… L'agent n'apprécie pas.")
				choice = "refuse"
		"haggle":
			var half := snappedf(amount / 2.0, 1.0)
			if randf() < 0.5 and dirty_cash() >= half:
				pay_dirty(half)
				heat = maxf(0.0, heat - 8.0)
				show_banner("« Bon, ça ira pour cette fois. » L'agent accepte %s. (pression -8)" % _usd(half))
			else:
				heat = minf(100.0, heat + 10.0)
				show_banner("« Tu me prends pour un pigeon ? » L'agent repart furieux. (pression +10)")
	if choice == "pay" or choice == "haggle":
		xp_gain("pot_de_vin")
	if choice == "refuse":
		var risk := (0.45 + heat / 200.0) * (0.7 if sk("politicien") > 0 else 1.0)
		if randf() < risk:
			_police_raid()
		else:
			heat = minf(100.0, heat + 15.0)
			show_banner("L'agent note quelque chose dans son carnet et s'en va… Il reviendra. (pression +15)")
	var cop = patrol.get("cop", null)
	if cop != null and is_instance_valid(cop):
		cop.state = "cop_back"
		cop.go([Vector3(1.2, 0, 1.5), Vector3(2.4, 0, 3.4)])
	else:
		patrol["state"] = "leave"


func _patrol_cop_enter(cop) -> void:
	# après l'abrogation : l'agent entre, s'installe au comptoir et boit aux frais de la maison
	var s := ""
	for i in 5:
		var k := "c%d" % i
		if seats.has(k) and seats[k]["taken"] == null:
			s = k
			break
	if s == "":
		s = _free_seat()
	var spot := Vector3(-1.5, 0, -9.4)
	if s != "":
		seats[s]["taken"] = cop
		spot = seats[s]["pos"]
	patrol["seat"] = s
	patrol["state"] = "inside"
	cop.state = "cop_drink_go"
	cop.go([door_in, spot])
	if view_level == 0:
		show_banner("L'agent entre boire un verre chez Joe's… sur le compte de la maison.")


func _patrol_cop_seated(cop) -> void:
	if String(patrol.get("seat", "")) != "":
		cop.sit(true)
	var sp := "whisky" if int(verres["whisky"]) > 0 else "gin"
	if int(verres[sp]) > 0:
		verres[sp] -= 1
		_float_text(cop.global_position + Vector3(0, 2.0, 0), "%s offert à l'agent" % D.SPIRIT_NAME[sp], Color(0.6, 0.75, 1.0))
	patrol["state"] = "drink"
	patrol["t"] = randf_range(6.0, 10.0)


func _patrol_cop_done() -> void:
	var cop = patrol.get("cop", null)
	var s := String(patrol.get("seat", ""))
	if s != "" and seats.has(s):
		seats[s]["taken"] = null
	patrol["seat"] = ""
	var drop := randi_range(5, 8)
	heat = maxf(0.0, heat - drop)
	show_banner("L'agent repose son verre, salue Joe et repart. Bons rapports avec la police : pression -%d." % drop)
	patrol["state"] = "cop_back"
	if cop != null and is_instance_valid(cop):
		cop.sit(false)
		cop.state = "cop_back"
		cop.go([door_in, door_front, Vector3(1.2, 0, 1.5), Vector3(PATROL_STOP_X - 0.6, 0, 1.6)])
	else:
		patrol["state"] = "leave"


func _patrol_cop_back(cop) -> void:
	cop.queue_free()
	patrol["cop"] = null
	patrol["state"] = "leave"
	patrol["t"] = 0.0


# ------------------------------------------------------------------ fenêtre d'événement (choix)

func _build_dialog() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	var d := _panel(layer)
	d.anchor_left = 0.5
	d.anchor_right = 0.5
	d.anchor_top = 0.5
	d.anchor_bottom = 0.5
	d.grow_horizontal = Control.GROW_DIRECTION_BOTH
	d.grow_vertical = Control.GROW_DIRECTION_BOTH
	d.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	d.add_child(v)
	ui["dlg_title"] = _lbl("", 24, GOLD)
	v.add_child(ui["dlg_title"])
	ui["dlg_text"] = _wrap("", 16, CREAM, 620)
	v.add_child(ui["dlg_text"])
	var hb := VBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	v.add_child(hb)
	ui["dlg_buttons"] = hb
	ui["dialog"] = d


func _event_dialog(title: String, text: String, options: Array) -> void:
	title = agent_fix(title)
	text = agent_fix(text)
	for o in options:
		o[0] = agent_fix(String(o[0]))
	if ui["dialog"].visible:
		# une autre décision est déjà à l'écran : celle-ci attendra son tour
		dialog_queue.append([title, text, options])
		return
	ui["dlg_title"].text = title
	ui["dlg_text"].text = text
	var hb: VBoxContainer = ui["dlg_buttons"]
	for c in hb.get_children():
		c.queue_free()
	for o in options:
		var cb: Callable = o[1]
		hb.add_child(_btn(o[0], func(): _dialog_pick(cb), 16))
	ui["dialog"].visible = true
	if speed_mult > 0.0:
		dlg_speed = speed_mult
	speed_mult = 0.0


func _dialog_pick(cb: Callable) -> void:
	_close_dialog()
	cb.call()
	if not ui["dialog"].visible and not dialog_queue.is_empty():
		var nxt: Array = dialog_queue.pop_front()
		_event_dialog(nxt[0], nxt[1], nxt[2])


func _close_dialog() -> void:
	ui["dialog"].visible = false
	speed_mult = dlg_speed if dlg_speed > 0.0 else 1.0


# ================================================================== LE JOURNAL DU MATIN (événements aléatoires)

func mod(key: String) -> float:
	var v := 1.0
	for md in mods:
		if md["effets"].has(key):
			v *= float(md["effets"][key])
	return v


func _daily_news() -> void:
	if in_title:
		return
	mods = mods.filter(func(md): return int(md["until"]) > day)
	if not daily_news_on:
		return
	# plus de bonnes nouvelles que de mauvaises : 55 % bonnes, 25 % neutres, 20 % mauvaises
	var roll := randf()
	var bad_at := 0.9 if pol.has_contact("journaliste") else 0.8
	var want := "bon" if roll < 0.55 else ("neutre" if roll < bad_at else "mauvais")
	var pool := []
	var yr := int(cal_date()[0])
	for i in D.DAILY_NEWS.size():
		if D.DAILY_NEWS[i]["ton"] == want and not news_recent.has(i) and _news_in_era(D.DAILY_NEWS[i], yr):
			pool.append(i)
	if pool.is_empty():
		for i2 in D.DAILY_NEWS.size():
			if D.DAILY_NEWS[i2]["ton"] == want and _news_in_era(D.DAILY_NEWS[i2], yr):
				pool.append(i2)
	if pool.is_empty():
		return
	var idx: int = pool[randi() % pool.size()]
	news_recent.append(idx)
	while news_recent.size() > 10:
		news_recent.pop_front()
	var e: Dictionary = D.DAILY_NEWS[idx]
	var eff: Dictionary = e["effets"]
	var lines := []
	var era := era_price_mult()
	for k in eff:
		var v := float(eff[k])
		match k:
			"argent":
				var a := v * era
				money += a
				book("evenements", a)
				lines.append("%s%s en caisse" % ["+" if a >= 0.0 else "", _usd(a)])
			"pression":
				heat = clampf(heat + v, 0.0, 100.0)
				lines.append("pression policière %+d" % int(v))
			"preuves":
				if empire.fed_active:
					empire.evidence = clampf(empire.evidence + v, 0.0, 100.0)
					lines.append("preuves fédérales %+d %%" % int(v))
			"reputation":
				reputation = clampf(reputation + v, 0.3, 1.6)
				lines.append("réputation %+d %%" % int(v * 100))
			"rival_men":
				for r in empire.rivals:
					if empire.rivals[r]["alive"]:
						empire.rivals[r]["men"] = maxf(0.0, float(empire.rivals[r]["men"]) + v)
				lines.append("familles rivales %s%d homme(s) chacune" % ["+" if v >= 0.0 else "", int(v)])
			_:
				var pct := int(round((v - 1.0) * 100.0))
				lines.append("%s %s%d %%" % [D.NEWS_LABELS.get(k, k), "+" if pct >= 0 else "", pct])
	var dur := int(e["duree"])
	var has_mult := false
	for k2 in eff:
		if not (k2 in ["argent", "pression", "preuves", "reputation", "rival_men"]):
			has_mult = true
	if dur > 0 and has_mult:
		mods.append({"titre": e["titre"], "until": day + dur, "effets": eff})
	var ton: String = e["ton"]
	var head := {"bon": "▲ BONNE NOUVELLE POUR LES AFFAIRES", "neutre": "● FAITS DIVERS", "mauvais": "▼ MAUVAISE NOUVELLE POUR LES AFFAIRES"}
	var effet := ""
	if not lines.is_empty():
		effet = "\n\n%s\nEffets : %s%s." % [head[ton], ", ".join(lines), (" pendant %d jour(s)" % dur) if dur > 0 and has_mult else ""]
	else:
		effet = "\n\n%s\nAucun effet sur tes affaires… mais ça fait parler au comptoir." % head[ton]
	var paper := {"date": cal_date(), "titre": e["titre"], "texte": String(e["texte"]) + effet, "edition": "ÉDITION DU MATIN", "journal": "local"}
	if chrono != null and chrono.ff_on:
		chrono.note_news(String(e["titre"]))       # avance rapide : les effets s'appliquent, le journal ne s'ouvre pas
		return
	if ui["paper"].visible or ui["dialog"].visible:
		news_queue.append(paper)
	else:
		_newspaper(paper)
	audio.radio("Ici Radio Chicago, les nouvelles du matin. " + String(e["titre"]).capitalize() + ". " + String(e["texte"]))


func _news_in_era(e: Dictionary, yr: int) -> bool:
	# chaque nouvelle a sa période (« de » / « a ») : plus de ligues de tempérance en 1955
	return yr >= int(e.get("de", 1900)) and yr <= int(e.get("a", 2100))


func mods_text() -> String:
	var out := []
	for md in mods:
		out.append("%s (encore %d j)" % [String(md["titre"]).capitalize(), int(md["until"]) - day])
	return "\n".join(out)


# ================================================================== OBJECTIFS

func obj_stat(s: String) -> int:
	match s:
		"prestige":
			return prestige
		"serveuses":
			return int(staff["serveuse"])
		"pianiste":
			return int(staff["pianiste"])
		"entrepot":
			return 1 if warehouse_owned else 0
		"camions":
			return fleet()
		"hommes":
			return empire.men.size()
		"quartiers":
			return empire.owned(false).size()
		"annexe":
			return annex_level
		"facades":
			return empire.fronts.size()
		"speakeasies":
			var n := 0
			for k in empire.districts:
				if empire.has_bar(k):
					n += 1
			return n
		"niveau":
			return empire.level
	return int(stats.get(s, 0))


func stat_add(s: String, n := 1) -> void:
	stats[s] = int(stats.get(s, 0)) + n


func campaign_act() -> int:
	if story == null:
		return 1
	return 5 if story.sandbox else int(story.act)


func headline(titre: String, texte: String) -> void:
	titre = agent_fix(titre)
	texte = agent_fix(texte)
	# une « Une » du journal : affichée tout de suite, ou mise en file si un autre journal est ouvert
	var e := {"date": cal_date(), "titre": titre, "texte": texte, "edition": "ÉDITION SPÉCIALE"}
	if suivi != null:
		suivi.note("📰", titre, texte)
	# un journal vient d'être ouvert (ou l'est encore) : cette Une sort quelques heures plus tard, pas par-dessus
	if ui.has("paper") and (in_rollover or ui["paper"].visible or ui["dialog"].visible or game_min - last_paper_min < 90.0):
		news_later.append({"at": game_min + randf_range(120.0, 240.0), "e": e})
	else:
		_newspaper(e)


## les Unes reportées sortent à leur heure, une à la fois, quand rien d'autre n'est à l'écran
func _news_later_tick() -> void:
	if news_later.is_empty() or not ui.has("paper") or ui["paper"].visible or ui["dialog"].visible:
		return
	for i in news_later.size():
		if game_min >= float(news_later[i]["at"]):
			var e: Dictionary = news_later[i]["e"]
			news_later.remove_at(i)
			e["date"] = cal_date()
			_newspaper(e)
			return


func start_new_after_loss() -> void:
	_start_slot(launch_slot, true)


func _check_objectives() -> void:
	if story != null and not in_title and not bc.is_open():
		story.tick()
		if not news_queue.is_empty() and not ui["paper"].visible and not ui["dialog"].visible and speed_mult > 0.0:
			_newspaper(news_queue.pop_front())
	for o in D.OBJECTIVES:
		var id: String = o["id"]
		if objectives_done.has(id):
			continue
		if obj_stat(o["stat"]) >= int(o["but"]):
			objectives_done.append(id)
			money += float(o["argent"])
			book("primes", float(o["argent"]))
			if int(o["xp"]) > 0:
				empire.add_xp("objectif", float(o["xp"]))
			play_sfx("cash")
			show_banner("Objectif atteint : %s ! Récompense : %s%s." % [o["nom"], _usd(float(o["argent"])), (" et %d XP" % int(o["xp"])) if int(o["xp"]) > 0 else ""])
			if o.get("final", false) and false:
				_event_dialog("Le maître de Chicago", "Les douze quartiers de la ville paient leur tribut à ta famille. Les journaux t'appellent « le Roi de Chicago », les rivaux ont fui ou se sont rendus. Tu as gagné !\n\nTu peux continuer à faire prospérer ton empire aussi longtemps que tu veux.", [["Continuer à régner", func(): show_banner("Longue vie au Roi de Chicago !")]])
	_refresh_objectives()


func _refresh_objectives() -> void:
	if not ui.has("obj_list"):
		return
	var box: VBoxContainer = ui["obj_list"]
	for c in box.get_children():
		c.queue_free()
	ui["obj_title"].text = "Objectifs  (%d / %d)" % [objectives_done.size(), D.OBJECTIVES.size()]
	if not obj_open:
		return
	var shown := 0
	for o in D.OBJECTIVES:
		if objectives_done.has(o["id"]):
			continue
		var cur := mini(obj_stat(o["stat"]), int(o["but"]))
		var l := _lbl("• %s — %d / %d   (%s)" % [o["nom"], cur, int(o["but"]), _usd(float(o["argent"]))], 14, GOLD if shown == 0 else CREAM)
		box.add_child(l)
		if shown == 0:
			box.add_child(_wrap(o["aide"], 12, MUTED, 400))
		shown += 1
		if shown >= 3:
			break
	if shown == 0:
		box.add_child(_lbl("Tous les objectifs sont atteints. Chapeau, patron !", 14, GOLD))


func _collapsible(box: VBoxContainer, keep: int) -> void:
	# petit bouton flèche pour replier un panneau : on garde la ligne de titre, le reste passe dans un corps repliable
	var kids := box.get_children()
	if kids.size() <= keep:
		return
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", box.get_theme_constant("separation"))
	for i in range(keep, kids.size()):
		box.remove_child(kids[i])
		body.add_child(kids[i])
	box.add_child(body)
	var head: Node = kids[0]
	if not (head is HBoxContainer):
		var hb := HBoxContainer.new()
		box.remove_child(head)
		box.add_child(hb)
		box.move_child(hb, 0)
		hb.add_child(head)
		if head is Control:
			(head as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head = hb
	var b := _btn("▾", func(): pass, 13)
	b.tooltip_text = "Replier / déplier"
	b.pressed.connect(_toggle_body.bind(body, b))
	head.add_child(b)


func _toggle_body(body: Control, b: Button) -> void:
	body.visible = not body.visible
	b.text = "▾" if body.visible else "▸"


func _toggle_objectives() -> void:
	obj_open = not obj_open
	_refresh_objectives()


# ================================================================== ÉVÉNEMENTS DANS LE BAR

func _bar_event_roll() -> void:
	if in_title:
		return
	if not bar_open() or game_min < bar_event_cd or ui["paper"].visible or ui["dialog"].visible:
		return
	if empire.scene.size() > 0 or patrol.size() > 0:
		return
	var occ := 0
	for k in seats:
		if seats[k]["taken"] != null:
			occ += 1
	var h := hour()
	if occ < 2 or not (h >= 17.0 or h < 2.0):
		return
	if randf() > 0.09:
		return
	bar_event_cd = game_min + 1440.0 * randf_range(0.6, 1.4)
	var ids := ["bagarre", "ivrogne", "chanteuse", "charleston", "journaliste", "flic_civil", "banquier", "contrebandier", "taxe"]
	_bar_event(ids[randi() % ids.size()])


func _bar_event(id: String) -> void:
	var era := era_price_mult()
	var guards: int = empire.men_at("bar").size()
	var c1 := snappedf(3.0 * era, 1.0)
	match id:
		"bagarre":
			_event_dialog("Bagarre chez Joe's !", "Deux dockers en viennent aux mains pour une partie de cartes. Une chaise vole déjà au-dessus du comptoir…", [
				["Les gardes les jettent dehors" + ("" if guards > 0 else " (tu n'as aucun garde !)"), func(): _bev("bagarre", 0)],
				["Offrir une tournée pour calmer tout le monde · %s" % _usd(c1 * 4.0), func(): _bev("bagarre", 1)],
				["Laisser faire, ça leur passera", func(): _bev("bagarre", 2)]])
		"ivrogne":
			_event_dialog("Un client a trop bu", "Un représentant en aspirateurs chante « Ain't She Sweet » debout sur une table et réclame un autre verre.", [
				["Lui appeler un taxi · %s" % _usd(c1), func(): _bev("ivrogne", 0)],
				["Le mettre dehors", func(): _bev("ivrogne", 1)],
				["Lui servir encore un verre (ou trois)", func(): _bev("ivrogne", 2)]])
		"chanteuse":
			_event_dialog("Une chanteuse de jazz à la porte", "Billie Mae, chanteuse de passage à Chicago, propose de chanter ce soir avec le pianiste. Sa voix ferait pleurer un percepteur.", [
				["L'engager pour la soirée · %s" % _usd(30.0 * era), func(): _bev("chanteuse", 0)],
				["Négocier à moitié prix", func(): _bev("chanteuse", 1)],
				["Non merci", func(): _bev("chanteuse", 2)]])
		"charleston":
			_event_dialog("Concours de Charleston", "Les habitués veulent organiser un concours de Charleston ce soir. Il faudrait un prix pour le gagnant.", [
				["Organiser le concours (prix de %s)" % _usd(20.0 * era), func(): _bev("charleston", 0)],
				["Pas ce soir", func(): _bev("charleston", 1)]])
		"journaliste":
			_event_dialog("Un journaliste fouineur", "Un reporter du Tribune pose beaucoup trop de questions sur l'origine de ton whisky.", [
				["Lui glisser une enveloppe · %s" % _usd(25.0 * era), func(): _bev("journaliste", 0)],
				["Lui offrir à boire et lui raconter une belle histoire", func(): _bev("journaliste", 1)],
				["Le faire raccompagner dehors" + ("" if guards > 0 else " (aucun garde)"), func(): _bev("journaliste", 2)]])
		"flic_civil":
			_event_dialog("Un policier en civil au comptoir", "Tu reconnais l'inspecteur Delaney, hors service, qui commande un whisky comme si de rien n'était.", [
				["« C'est la maison qui offre, inspecteur »", func(): _bev("flic_civil", 0)],
				["Le servir normalement", func(): _bev("flic_civil", 1)],
				["Le mettre dehors", func(): _bev("flic_civil", 2)]])
		"banquier":
			_event_dialog("Un banquier veut une table pour lui seul", "Un banquier du Loop veut privatiser deux tables pour ses amis et paie d'avance. Les habitués risquent de râler.", [
				["Accepter · +%s" % _usd(45.0 * era), func(): _bev("banquier", 0)],
				["Refuser poliment", func(): _bev("banquier", 1)]])
		"contrebandier":
			_event_dialog("Un contrebandier à la porte de service", "Un type louche propose 24 bouteilles de whisky « canadien » à prix cassé. Il jure qu'il est authentique.", [
				["Acheter les 24 bouteilles · %s" % _usd(55.0 * era), func(): _bev("contrebandier", 0)],
				["Le renvoyer", func(): _bev("contrebandier", 1)]])
		_:
			var alive: Array = empire._alive_rivals()
			if alive.is_empty():
				return
			var r: String = alive[randi() % alive.size()]
			bar_event_rival = r
			_event_dialog("Un émissaire de " + empire.rival_name(r), "Un homme de %s s'accoude au comptoir : « Le quartier est dangereux, Joe. Pour %s, on veille sur ta boutique cette semaine. »" % [empire.rival_name(r), _usd(40.0 * era)], [
				["Payer la « taxe » · %s" % _usd(40.0 * era), func(): _bev("taxe", 0)],
				["Refuser" , func(): _bev("taxe", 1)],
				["Les gardes le raccompagnent" + ("" if guards > 0 else " (aucun garde)"), func(): _bev("taxe", 2)]])


func _bev(id: String, ch: int) -> void:
	var era := era_price_mult()
	var guards: int = empire.men_at("bar").size()
	var msg := ""
	match id:
		"bagarre":
			if ch == 0 and guards > 0:
				satisfaction = minf(1.0, satisfaction + 0.05)
				msg = "Tes gardes empoignent les deux bagarreurs et les jettent sur le trottoir. Les clients applaudissent."
			elif ch == 1:
				money -= snappedf(3.0 * era, 1.0) * 4.0
				satisfaction = minf(1.0, satisfaction + 0.08)
				msg = "Une tournée générale : les deux dockers trinquent en se tapant dans le dos."
			elif randf() < 0.5:
				money -= 25.0 * era
				satisfaction = maxf(0.0, satisfaction - 0.15)
				panic_clients()
				msg = "La bagarre dégénère : chaises cassées, miroir brisé, les clients s'enfuient. %s de dégâts." % _usd(25.0 * era)
			else:
				msg = "Les deux hommes s'essoufflent et finissent par se rasseoir. Plus de peur que de mal."
		"ivrogne":
			if ch == 0:
				money -= snappedf(3.0 * era, 1.0)
				reputation = minf(1.6, reputation + 0.03)
				msg = "Le taxi l'emmène. Les habitués apprécient qu'on prenne soin des clients."
			elif ch == 1:
				satisfaction = maxf(0.0, satisfaction - 0.03)
				msg = "L'ivrogne finit sur le trottoir en chantant de plus belle."
			else:
				money += prices["whisky"] * 3.0
				book("evenements", prices["whisky"] * 3.0)
				heat = minf(100.0, heat + 3.0 * heat_mult())
				if randf() < 0.3:
					satisfaction = maxf(0.0, satisfaction - 0.1)
					msg = "Trois verres plus tard, il s'effondre sur le piano. Pas très chic pour la maison."
				else:
					msg = "Il paie trois tournées et repart bras dessus bras dessous avec un inconnu."
		"chanteuse":
			if ch == 0:
				money -= 30.0 * era
				_night_mod("Billie Mae chante chez Joe's", {"clients": 1.35, "tolerance": 1.1})
				xp_gain("pot_de_vin")
				msg = "Billie Mae enflamme la salle : la nouvelle fait le tour du quartier, ça se bouscule à la porte ce soir."
			elif ch == 1:
				if randf() < 0.5:
					money -= 15.0 * era
					_night_mod("Billie Mae chante chez Joe's", {"clients": 1.2})
					msg = "Elle accepte en levant les yeux au ciel, et chante quand même divinement."
				else:
					msg = "« Je ne chante pas pour des cacahuètes. » Billie Mae claque la porte."
			else:
				msg = "La chanteuse s'en va tenter sa chance chez les Lombardi."
		"charleston":
			if ch == 0:
				money -= 20.0 * era
				satisfaction = minf(1.0, satisfaction + 0.1)
				_night_mod("Concours de Charleston", {"clients": 1.25, "heat": 1.3})
				msg = "Les jambes volent, la salle est comble… et on entend la musique jusqu'au coin de la rue."
			else:
				msg = "Les habitués sont déçus, mais la soirée reste calme."
		"journaliste":
			if ch == 0:
				money -= 25.0 * era
				msg = "Le reporter empoche l'enveloppe. Son article parlera d'un charmant petit café."
			elif ch == 1:
				if randf() < 0.55:
					reputation = minf(1.6, reputation + 0.06)
					msg = "Il repart conquis : son article vante « l'âme du vieux Chicago ». Publicité gratuite !"
				else:
					heat = minf(100.0, heat + 10.0)
					msg = "Il n'a rien gobé. Son article sur « les bars clandestins de Maxwell Street » fait jaser la police."
			elif guards > 0:
				heat = minf(100.0, heat + 4.0)
				msg = "Tes gardes le raccompagnent fermement. Il griffonne quelque chose dans son carnet."
			else:
				heat = minf(100.0, heat + 8.0)
				msg = "Sans garde pour le sortir, il reste jusqu'à la fermeture et note tout."
		"flic_civil":
			if ch == 0:
				var sp := "whisky" if int(verres["whisky"]) > 0 else "gin"
				verres[sp] = maxi(0, int(verres[sp]) - 1)
				heat = maxf(0.0, heat - 6.0)
				msg = "L'inspecteur lève son verre : « À la santé de la maison. » Il oubliera ce qu'il a vu. (pression −6)"
			elif ch == 1:
				if randf() < 0.3:
					heat = minf(100.0, heat + 5.0)
					msg = "Il paie, mais observe longuement les bouteilles derrière le comptoir…"
				else:
					msg = "Il paie, boit, et s'en va sans un mot."
			else:
				heat = minf(100.0, heat + 12.0)
				msg = "L'inspecteur sort furieux. Ça risque de te retomber dessus. (pression +12)"
		"banquier":
			if ch == 0:
				money += 45.0 * era
				book("evenements", 45.0 * era)
				satisfaction = maxf(0.0, satisfaction - 0.05)
				msg = "Le banquier et ses amis occupent le fond de la salle en fumant des cigares hors de prix."
			else:
				msg = "Le banquier hausse les épaules et va dépenser son argent ailleurs."
		"contrebandier":
			if ch == 0:
				money -= 55.0 * era
				verres["whisky"] += 240
				storage_dirty = true
				if randf() < 0.2:
					satisfaction = maxf(0.0, satisfaction - 0.12)
					msg = "Le whisky est frelaté ! Les clients grimacent… mais tu l'as payé, alors tu le sers quand même."
				else:
					msg = "Du vrai canadien : 24 bouteilles à bon prix dans la réserve."
			else:
				msg = "Le contrebandier disparaît dans la ruelle."
		"taxe":
			var r := bar_event_rival
			if ch == 0:
				money -= 40.0 * era
				msg = "Tu paies. L'émissaire sourit : « Sage décision. »"
			elif ch == 2 and guards > 0:
				xp_gain("defense", 0.5)
				if empire.rivals.has(r):
					empire.rivals[r]["men"] = maxf(0.0, float(empire.rivals[r]["men"]) - 1.0)
				msg = "Tes gardes raccompagnent l'émissaire… sans ménagement. Le message est passé."
			else:
				mods.append({"titre": "Menaces d'une famille rivale", "until": day + 3, "effets": {"rivaux": 1.6}})
				msg = "Tu refuses. L'émissaire part en promettant que « ça va mal finir ». Les rivaux seront plus agressifs ces jours-ci."
	if msg != "":
		show_banner(msg)


func _night_mod(titre: String, eff: Dictionary) -> void:
	mods.append({"titre": titre, "until": day + 1, "effets": eff})


# ================================================================== PERSONNEL : TRAITS

func _sync_staff_people() -> void:
	for kind in staff:
		if not staff_people.has(kind):
			staff_people[kind] = []
		var arr: Array = staff_people[kind]
		while arr.size() < int(staff[kind]):
			arr.append(_new_employee(kind))
		while arr.size() > int(staff[kind]):
			arr.pop_back()


func _new_employee(kind: String) -> Dictionary:
	var female := kind == "serveuse" or kind == "hotesse"
	var names: Array = D.STAFF_NAMES_F if female else D.STAFF_NAMES_M
	var tr: Dictionary = D.TRAITS.get(kind, {})
	var tid := ""
	if not tr.is_empty():
		var keys := tr.keys()
		tid = keys[randi() % keys.size()]
	return {"nom": names[randi() % names.size()], "trait": tid}


func trait_avg(kind: String, key: String, def := 1.0) -> float:
	var arr: Array = staff_people.get(kind, [])
	if arr.is_empty():
		return def
	var tr: Dictionary = D.TRAITS.get(kind, {})
	var s := 0.0
	for e in arr:
		var t: Dictionary = tr.get(e["trait"], {})
		var eff: Dictionary = t.get("effets", {})
		s += float(eff.get(key, def))
	return s / arr.size()


func fire_employee(kind: String, idx: int) -> void:
	var arr: Array = staff_people.get(kind, [])
	if idx < 0 or idx >= arr.size():
		return
	var e: Dictionary = arr[idx]
	arr.remove_at(idx)
	staff[kind] = arr.size()
	show_banner("%s est renvoyé(e)." % e["nom"])
	_update_staff()
	_refresh_office()


# ================================================================== ÉCRAN TITRE, EMPLACEMENTS DE SAUVEGARDE, OPTIONS

static func slot_path(n: int) -> String:
	return "user://sauvegarde_%d.json" % n


func _migrate_old_save() -> void:
	# l'ancienne sauvegarde unique devient l'emplacement 1
	var old := "user://sauvegarde.json"
	if FileAccess.file_exists(old) and not FileAccess.file_exists(slot_path(1)):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(old), ProjectSettings.globalize_path(slot_path(1)))


func slot_info(n: int) -> Dictionary:
	var p := slot_path(n)
	var d := read_save_dict(p)
	if d.is_empty():
		# sauvegarde absente ou illisible : la copie de secours peut-elle la remplacer ?
		var bk := read_save_dict(backup_path(p))
		if bk.is_empty():
			if FileAccess.file_exists(p):
				return {"txt": "fichier illisible, aucune copie de secours", "time": FileAccess.get_modified_time(p), "broken": true}
			return {}
		var bi := _slot_txt(bk)
		return {"txt": "fichier illisible — copie de secours disponible : " + bi, "time": FileAccess.get_modified_time(backup_path(p)), "recover": true}
	return {"txt": _slot_txt(d), "time": FileAccess.get_modified_time(p)}


func _slot_txt(d: Dictionary) -> String:
	var dd := date_from_days(int(d.get("cal_days", 0)))
	var lvl := 1
	var emp_d = d.get("empire", {})
	if typeof(emp_d) == TYPE_DICTIONARY:
		lvl = int(emp_d.get("level", 1))
	return "Jour %d · %d %s %d · %s · boss niv. %d" % [int(d.get("day", 1)), dd[2], D.MONTHS[dd[1] - 1], dd[0], _usd(float(d.get("money", 0))), lvl]


func _latest_slot() -> int:
	var best := 0
	var t := -1
	for n in range(1, 4):
		var inf := slot_info(n)
		if not inf.is_empty() and not inf.get("broken", false) and int(inf["time"]) > t:
			t = int(inf["time"])
			best = n
	return best


func _start_slot(n: int, fresh: bool) -> void:
	launch_slot = n
	launch_new = fresh
	title_done = true
	get_tree().reload_current_scene()


func _build_title() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	ui["title_layer"] = layer
	var backdrop := LoadingScreen.new()
	backdrop.show_progress = false
	layer.add_child(backdrop)
	var panel := _panel(layer)
	panel.anchor_left = 0.088
	panel.anchor_right = 0.088
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_bottom = -61.0
	panel.grow_horizontal = Control.GROW_DIRECTION_END
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.custom_minimum_size = Vector2(460, 0)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	panel.add_child(body)
	ui["title_body"] = body
	_title_main()


# ------------------------------------------------------------------ écran de chargement

const LoadingScreen := preload("res://scripts/loading_screen.gd")
var loading_layer: CanvasLayer
var loading_screen: LoadingScreen


func _show_loading() -> void:
	loading_layer = CanvasLayer.new()
	loading_layer.layer = 120
	add_child(loading_layer)
	loading_screen = LoadingScreen.new()
	loading_layer.add_child(loading_screen)


func _load_step(v: float, txt: String) -> void:
	if is_instance_valid(loading_screen):
		loading_screen.set_progress(v, txt)
	await get_tree().process_frame


func _hide_loading() -> void:
	if not is_instance_valid(loading_layer):
		return
	var layer := loading_layer
	var screen := loading_screen
	loading_layer = null
	loading_screen = null
	var fade := create_tween()
	fade.tween_property(screen, "modulate:a", 0.0, 0.5)
	fade.tween_callback(layer.queue_free)


func _title_clear() -> VBoxContainer:
	var body: VBoxContainer = ui["title_body"]
	for c in body.get_children():
		c.queue_free()
	return body


func _title_main() -> void:
	var body := _title_clear()
	var last := _latest_slot()
	if last > 0:
		var inf := slot_info(last)
		if inf.get("recover", false):
			body.add_child(_btn("Récupérer la dernière version valide — emplacement %d" % last, func(): _recover_and_start(last), 20))
		else:
			body.add_child(_btn("Continuer — emplacement %d" % last, func(): _start_slot(last, false), 20))
		var il := _lbl(String(inf["txt"]), 13, MUTED)
		il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(il)
	body.add_child(_btn("Nouvelle partie", func(): _title_slots(true), 20))
	var lb := _btn("Charger une partie", func(): _title_slots(false), 20)
	lb.disabled = last == 0
	body.add_child(lb)
	body.add_child(_btn("Options", _open_options, 20))
	body.add_child(_btn("Quitter", func(): get_tree().quit(), 20))


func _title_slots(fresh: bool) -> void:
	var body := _title_clear()
	body.add_child(_lbl("Nouvelle partie : choisis un emplacement" if fresh else "Charger une partie", 20, GOLD))
	for n in range(1, 4):
		var nn: int = n
		var inf := slot_info(n)
		var txt: String = "Emplacement %d — %s" % [n, String(inf["txt"]) if not inf.is_empty() else "vide"]
		if fresh and not inf.is_empty():
			txt += "  (sera écrasé)"
		if not fresh and inf.get("recover", false):
			body.add_child(_btn("Emplacement %d — récupérer la dernière version valide" % n, func(): _recover_and_start(nn), 16))
			var rl := _lbl(String(inf["txt"]), 12, MUTED)
			body.add_child(rl)
			continue
		var b := _btn(txt, func(): _start_slot(nn, fresh), 16)
		b.disabled = not fresh and (inf.is_empty() or inf.get("broken", false))
		body.add_child(b)
	body.add_child(_btn("← Retour", _title_main, 16))


func _recover_and_start(n: int) -> void:
	if recover_slot(n):
		_start_slot(n, false)
	else:
		_title_slots(false)


func back_to_title() -> void:
	save_game()
	title_done = false
	get_tree().reload_current_scene()


# ------------------------------------------------------------------ options (enregistrées dans user://options.json)

func _load_options() -> void:
	options = {"musique": 0.8, "sons": 0.9, "filtre": true, "qualite": "haute", "plein_ecran": false, "radio": true, "pause_auto": true}
	if FileAccess.file_exists("user://options.json"):
		var f := FileAccess.open("user://options.json", FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				for k in parsed:
					options[k] = parsed[k]


func _save_options() -> void:
	var f := FileAccess.open("user://options.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(options, "  "))
		f.close()


func _apply_options() -> void:
	audio.set_volumes(float(options["musique"]), float(options["sons"]))
	audio.radio_on = bool(options.get("radio", true))
	if ui.has("film"):
		ui["film"].visible = bool(options["filtre"])
	var q := String(options["qualite"])
	env.ssao_enabled = q == "haute"
	env.ssil_enabled = q == "haute"
	env.glow_enabled = q != "basse"
	sun.shadow_enabled = q != "basse"
	sun.directional_shadow_max_distance = 220.0 if q == "haute" else 110.0
	if q != "haute":
		env.ssr_enabled = false
	_lod_tick(true)
	get_viewport().msaa_3d = Viewport.MSAA_2X if q == "haute" else Viewport.MSAA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(4096 if q == "haute" else 2048, true)
	for k in weather_fx:
		var pt: GPUParticles3D = weather_fx[k]
		pt.amount_ratio = 1.0 if q == "haute" else (0.6 if q == "moyenne" else 0.35)
	var fs := bool(options["plein_ecran"])
	var cur_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if fs != cur_fs:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_MAXIMIZED)


func _set_option(k: String, v) -> void:
	options[k] = v
	_apply_options()
	_save_options()


func _build_options() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var p := _panel(layer)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.custom_minimum_size = Vector2(480, 0)
	p.visible = false
	ui["options"] = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(_lbl("Options", 24, GOLD))
	for pair in [["musique", "Volume de la musique"], ["sons", "Volume des bruitages"]]:
		var key: String = pair[0]
		v.add_child(_lbl(pair[1], 15))
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = float(options[key])
		s.focus_mode = Control.FOCUS_NONE
		s.custom_minimum_size = Vector2(440, 20)
		s.value_changed.connect(func(val): _set_option(key, val))
		v.add_child(s)
	v.add_child(_lbl("Qualité graphique", 15))
	var qh := HBoxContainer.new()
	v.add_child(qh)
	ui["q_btns"] = {}
	v.add_child(_lbl("Basse : sans ombres ni reflets, moitié moins de passants. Moyenne : ombres proches seulement, pas de reflets sur la chaussée mouillée, 3/4 des passants.", 12, MUTED))
	for q in [["basse", "Basse (PC modestes)"], ["moyenne", "Moyenne"], ["haute", "Haute"]]:
		var qid: String = q[0]
		var qb := _btn(q[1], func(): _pick_quality(qid), 14)
		qb.toggle_mode = true
		qb.button_pressed = String(options["qualite"]) == qid
		ui["q_btns"][qid] = qb
		qh.add_child(qb)
	var film := CheckBox.new()
	film.text = "Filtre pellicule d'époque (sépia, grain, vignettage)"
	film.button_pressed = bool(options["filtre"])
	film.focus_mode = Control.FOCUS_NONE
	film.toggled.connect(func(on): _set_option("filtre", on))
	v.add_child(film)
	var pau := CheckBox.new()
	pau.text = "Pause automatique sur les événements importants (descente, procès, attaque, planque du FBI)"
	pau.button_pressed = bool(options.get("pause_auto", true))
	pau.focus_mode = Control.FOCUS_NONE
	pau.toggled.connect(func(on): _set_option("pause_auto", on))
	v.add_child(pau)
	var rad := CheckBox.new()
	rad.text = "Radio : le journal du matin lu à l'antenne (voix de l'ordinateur)"
	rad.button_pressed = bool(options.get("radio", true))
	rad.focus_mode = Control.FOCUS_NONE
	rad.toggled.connect(func(on): _set_option("radio", on))
	v.add_child(rad)
	var fsb := CheckBox.new()
	fsb.text = "Plein écran (F11)"
	fsb.button_pressed = bool(options["plein_ecran"])
	fsb.focus_mode = Control.FOCUS_NONE
	fsb.toggled.connect(func(on): _set_option("plein_ecran", on))
	v.add_child(fsb)
	v.add_child(_btn("Fermer", func(): ui["options"].visible = false, 16))


func _pick_quality(q: String) -> void:
	for k in ui["q_btns"]:
		ui["q_btns"][k].button_pressed = k == q
	_set_option("qualite", q)


func _open_options() -> void:
	ui["options"].visible = true


# ================================================================== BOISSONS ET QUALITÉ

func _sum_dict(dct: Dictionary) -> int:
	var s := 0
	for k in dct:
		s += int(dct[k])
	return s


func _pick_pref(ct: String) -> String:
	var w: Dictionary = D.PREFS[ct]
	var total := 0.0
	for sp in D.SPIRITS:
		if int(verres[sp]) > 0:
			total += float(w[sp])
	if total <= 0.0:
		return "gin" if randf() < 0.5 else "whisky"
	var r := randf() * total
	for sp2 in D.SPIRITS:
		if int(verres[sp2]) > 0:
			r -= float(w[sp2])
			if r <= 0.0:
				return sp2
	return "gin"


func _best_stock() -> String:
	var best := "gin"
	for sp in D.SPIRITS:
		if int(verres[sp]) > int(verres[best]):
			best = sp
	return best


func _batch_quality(o: Dictionary) -> float:
	var q := 1.15 if o["type"] == "colonne" else 0.95
	var n := 0
	for c in placed:
		if c["type"] == "cuve" and c["loc"] == o["loc"] and c["node"].position.distance_to(o["node"].position) < 3.2:
			n += 1
	q += 0.06 * mini(n, 2)
	q += 0.05 * sk("distillateur")
	q += (trait_avg(o["loc"], "vitesse") - 1.0) * 0.5 - trait_avg(o["loc"], "ruine", 0.0)
	q += float(D.RECIPES[o["still"]["recipe"]].get("qualite", 0.0))
	if pol != null:
		q += float(pol.quality_bonus())
	return clampf(q, 0.6, 1.6)


func _merge_quality(sp: String, have: int, add: int, q: float) -> void:
	if add <= 0:
		return
	quality[sp] = clampf((float(quality[sp]) * have + q * add) / float(have + add), 0.6, 1.6)


func _stars(q: float) -> String:
	var n := clampi(int((q - 0.6) / 0.25) + 1, 1, 5)
	return "★".repeat(n) + "☆".repeat(5 - n)


# ================================================================== LES SPEAKEASIES EN 3D (une rue par quartier)

const SPEAK_NAMES := ["THE BLUE MOON", "CHEZ LOLA", "THE GREEN DOOR", "LE CHAT NOIR", "THE PELICAN", "LUCKY SEVEN", "THE COTTON CLUB", "RED HOT", "THE DIAMOND", "LE PHARE", "THE OWL", "STARDUST"]


func speak_x(k: String) -> float:
	return 400.0 + float(ED.DISTRICTS.keys().find(k)) * 140.0


func refresh_speakeasy_sites() -> void:
	var want := []
	for k in empire.districts:
		if empire.has_bar(k):
			want.append(k)
	for k2 in speak_sites.keys():
		if not want.has(k2):
			var s: Dictionary = speak_sites[k2]
			for c in s["sitters"]:
				if is_instance_valid(c["p"]):
					_remove(c["p"])
			s["node"].queue_free()
			speak_sites.erase(k2)
	for k3 in want:
		if not speak_sites.has(k3):
			_build_speakeasy(k3)
	if ui.has("speak_btn"):
		ui["speak_btn"].visible = not speak_sites.is_empty()


func _build_speakeasy(k: String) -> void:
	var sx := speak_x(k)
	var g := Node3D.new()
	level0.add_child(g)
	var idx: int = ED.DISTRICTS.keys().find(k)
	var nm: String = SPEAK_NAMES[idx % SPEAK_NAMES.size()]
	# sol, trottoirs, chaussée
	P.box(g, Vector3(100, 0.1, 50), Vector3(sx, -0.06, 4), road_mat)
	P.box(g, Vector3(100, 0.2, 3.0), Vector3(sx, 0.05, 0.4), walk_mat)
	P.box(g, Vector3(100, 0.2, 3.0), Vector3(sx, 0.05, 10.6), walk_mat)
	for mx in range(-48, 50, 6):
		P.box(g, Vector3(2.5, 0.02, 0.15), Vector3(sx + mx, 0.01, 5.5), P.mat(Color(0.75, 0.68, 0.45)))
	for i in 9:
		P.box(g, Vector3(randf_range(6, 10) - 0.4, 1.2, 6), Vector3(sx - 44 + i * 11, 0.6, 15.5), P.mat(Color(0.28, 0.24, 0.2)))
	# immeubles autour (bas à droite pour laisser voir le bar)
	var cols := [Color(0.42, 0.2, 0.15), Color(0.35, 0.28, 0.22), Color(0.3, 0.3, 0.32), Color(0.5, 0.42, 0.33)]
	_fill_buildings([[sx - 46.0, sx - 5.6], [sx + 5.6, sx + 46.0]], -1.2, 6.0, 14.0, Vector2(sx, sx + 26.0), cols)
	for lx in [-20.0, -6.5, 7.0, 20.0]:
		_lamp(Vector3(sx + lx, 0, 1.7))
	# la salle : murs, plancher, comptoir, étagères, tables
	var wall := P.tmat(Color(0.5, 0.3, 0.26), "brique")
	var low := P.tmat(Color(0.4, 0.24, 0.2), "brique")
	P.box(g, Vector3(10, 0.1, 9), Vector3(sx, 0.05, -5.5), P.tmat(Color(0.48, 0.3, 0.17), "planche", 1.6, 0.55))
	P.box(g, Vector3(10, 3.6, 0.3), Vector3(sx, 1.8, -10), wall)
	P.box(g, Vector3(0.3, 3.6, 9), Vector3(sx - 5, 1.8, -5.5), wall)
	P.box(g, Vector3(0.3, 0.6, 9), Vector3(sx + 5, 0.3, -5.5), low)
	P.box(g, Vector3(4.2, 0.6, 0.3), Vector3(sx - 2.9, 0.3, -1), low)
	P.box(g, Vector3(4.2, 0.6, 0.3), Vector3(sx + 2.9, 0.3, -1), low)
	P.box(g, Vector3(5.5, 1.1, 0.8), Vector3(sx - 1.5, 0.55, -8.4), P.mat(Color(0.3, 0.17, 0.08), 0.5))
	P.box(g, Vector3(5.6, 0.08, 0.9), Vector3(sx - 1.5, 1.12, -8.4), P.mat(Color(0.15, 0.1, 0.05), 0.3))
	for s in 2:
		P.box(g, Vector3(5.5, 0.06, 0.35), Vector3(sx - 1.5, 1.6 + s * 0.6, -9.75), P.mat(Color(0.25, 0.15, 0.08)))
		for b in 12:
			var bc: Color = [Color(0.6, 0.35, 0.1), Color(0.2, 0.45, 0.2), Color(0.75, 0.75, 0.7), Color(0.55, 0.15, 0.1)][randi() % 4]
			P.cyl(g, 0.06, 0.3, Vector3(sx - 4.0 + b * 0.42, 1.8 + s * 0.6, -9.75), P.emissive(bc, 0.35))
	var seats_l := []
	for tp in [Vector3(-3.0, 0, -4.0), Vector3(0.6, 0, -4.6), Vector3(3.2, 0, -3.4), Vector3(3.0, 0, -6.8), Vector3(-3.4, 0, -6.4)]:
		var tn := Node3D.new()
		tn.position = Vector3(sx, 0, 0) + tp
		g.add_child(tn)
		P.table2(tn)
		seats_l.append({"pos": tn.position + Vector3(-0.75, 0, 0), "taken": false})
		seats_l.append({"pos": tn.position + Vector3(0.75, 0, 0), "taken": false})
	for lp in [Vector3(-1.5, 3.0, -7.0), Vector3(2.0, 3.0, -4.0)]:
		P.light(g, Vector3(sx, 0, 0) + lp, 6.5, Color(1.0, 0.7, 0.4), 1.4)
	var pl := Node3D.new()
	pl.position = Vector3(sx + 4.3, 0, -9.3)
	g.add_child(pl)
	P.plante(pl)
	# enseigne néon
	P.box(g, Vector3(4.2, 0.9, 0.1), Vector3(sx, 3.3, -1), P.mat(Color(0.05, 0.03, 0.03)))
	var neon := Label3D.new()
	neon.text = nm
	neon.font_size = 96
	neon.pixel_size = 0.006
	neon.position = Vector3(sx, 3.3, -0.92)
	var ncols := [Color(0.4, 1.4, 2.4), Color(2.4, 0.5, 1.6), Color(0.5, 2.4, 0.8), Color(2.4, 1.6, 0.4)]
	var ncol: Color = ncols[idx % ncols.size()]
	neon.modulate = ncol
	g.add_child(neon)
	shop_neons.append({"label": neon, "col": ncol, "flick": false})
	P.label(g, "%s — %s" % [nm, ED.DISTRICTS[k]["nom"]], Vector3(sx, 5.2, -5.5), 40, Color(0.95, 0.85, 0.5))
	# le barman
	var bm = PERSON.new()
	g.add_child(bm)
	bm.setup(self, "barman", Color(0.92, 0.9, 0.85), Color(0.1, 0.1, 0.1), "none")
	bm.state = "idle"
	bm.position = Vector3(sx - 1.5, 0, -9.2)
	_speak_upgrades(g, k, sx, seats_l, neon)
	if empire.is_legal_bar(k):
		_legal_bar_props(g, sx)
	speak_sites[k] = {"node": g, "x": sx, "seats": seats_l, "sitters": [], "acc": 0.0, "name": nm}


func _legal_bar_props(g: Node3D, sx: float) -> void:
	# bar licencié : grand néon « BAR » vertical sur la façade, et l'ardoise de la carte des alcools sur le trottoir
	var pole := P.metal(Color(0.15, 0.15, 0.16), 0.4)
	P.box(g, Vector3(0.06, 0.06, 0.8), Vector3(sx + 4.6, 3.6, -0.6), pole)
	P.box(g, Vector3(0.7, 2.2, 0.16), Vector3(sx + 4.6, 3.0, -0.2), P.mat(Color(0.06, 0.04, 0.05), 0.4))
	var nb := Label3D.new()
	nb.text = "B\nA\nR"
	nb.font_size = 110
	nb.pixel_size = 0.006
	nb.line_spacing = -18.0
	nb.position = Vector3(sx + 4.6, 3.0, -0.1)
	nb.modulate = Color(2.4, 0.5, 0.6)
	g.add_child(nb)
	shop_neons.append({"label": nb, "col": Color(2.4, 0.5, 0.6), "flick": false})
	P.light(g, Vector3(sx + 4.6, 3.0, 0.6), 4.0, Color(1.0, 0.3, 0.35), 1.2)
	# ardoise en chevalet sur le trottoir : la carte des alcools avec les prix du verre
	var board := Node3D.new()
	board.position = Vector3(sx + 2.2, 0.15, 0.9)
	g.add_child(board)
	var wood := P.mat(Color(0.35, 0.2, 0.1), 0.6)
	for side in [-1.0, 1.0]:
		var leg := P.box(board, Vector3(0.75, 1.15, 0.04), Vector3(0, 0.55, side * 0.14), wood)
		leg.rotation.x = side * 0.22
	var slate := P.box(board, Vector3(0.62, 0.9, 0.02), Vector3(0, 0.6, 0.165), P.mat(Color(0.08, 0.1, 0.09), 0.9))
	slate.rotation.x = 0.22
	var lines := ["CARTE"]
	for sp in D.SPIRITS:
		lines.append("%s %s" % [D.SPIRIT_NAME[sp], _usd(float(prices[sp]))])
	var lbl := Label3D.new()
	lbl.text = "\n".join(lines)
	lbl.font_size = 22
	lbl.pixel_size = 0.0045
	lbl.modulate = Color(0.95, 0.95, 0.9)
	lbl.position = Vector3(0, 0.62, 0.19)
	lbl.rotation.x = 0.22
	lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	board.add_child(lbl)


func _speak_upgrades(g: Node3D, k: String, sx: float, seats_l: Array, neon: Label3D) -> void:
	var places: int = empire.speak_lvl(k, "places")
	var prest: int = empire.speak_lvl(k, "prestige")
	# plus de place : tables supplémentaires et une arrière-salle derrière un rideau
	var extra := []
	if places >= 1:
		extra += [Vector3(-0.9, 0, -2.4), Vector3(1.2, 0, -7.6)]
	if places >= 2:
		extra += [Vector3(-1.2, 0, -6.9), Vector3(3.4, 0, -1.9), Vector3(-3.6, 0, -2.2)]
		P.box(g, Vector3(0.1, 2.6, 2.2), Vector3(sx - 4.85, 1.3, -5.5), P.mat(Color(0.45, 0.05, 0.06), 0.9))
		P.label(g, "SALLE DU FOND", Vector3(sx - 4.7, 2.9, -5.5), 28, Color(1, 0.8, 0.5))
	for tp in extra:
		var tn := Node3D.new()
		tn.position = Vector3(sx, 0, 0) + tp
		g.add_child(tn)
		P.table2(tn)
		seats_l.append({"pos": tn.position + Vector3(-0.75, 0, 0), "taken": false})
		seats_l.append({"pos": tn.position + Vector3(0.75, 0, 0), "taken": false})
	# plus de prestige : moquette, lustres, piano, puis velours et cristal
	if prest >= 1:
		P.box(g, Vector3(8.6, 0.02, 7.0), Vector3(sx, 0.11, -5.4), P.tmat(Color(0.45, 0.07, 0.08), "damier", 3.0, 0.95))
		var lp := Vector3(sx + 0.3, 3.2, -5.4)
		P.sphere(g, 0.3, lp, P.emissive(Color(1.0, 0.85, 0.55), 2.2))
		P.light(g, lp + Vector3(0, -0.4, 0), 7.0, Color(1.0, 0.85, 0.6), 1.6)
		var pn := Node3D.new()
		pn.position = Vector3(sx + 3.8, 0, -8.6)
		g.add_child(pn)
		P.box(pn, Vector3(1.5, 1.0, 0.6), Vector3(0, 0.5, 0), P.mat(Color(0.05, 0.04, 0.04), 0.2))
		P.box(pn, Vector3(1.4, 0.05, 0.25), Vector3(0, 1.02, 0.2), P.mat(Color(0.95, 0.95, 0.9)))
	if prest >= 2:
		for wx in [-4.85]:
			P.box(g, Vector3(0.08, 1.6, 6.0), Vector3(sx + wx, 1.4, -5.6), P.mat(Color(0.35, 0.04, 0.08), 0.9))
		for cx in [-2.6, 2.8]:
			var cp := Vector3(sx + cx, 3.3, -6.2)
			P.sphere(g, 0.22, cp, P.emissive(Color(1.0, 0.95, 0.85), 3.0))
			for i in 6:
				var a := i * TAU / 6.0
				P.sphere(g, 0.06, cp + Vector3(cos(a) * 0.32, -0.15, sin(a) * 0.32), P.emissive(Color(1, 0.95, 0.85), 3.0))
		P.box(g, Vector3(5.62, 0.04, 0.12), Vector3(sx - 1.5, 1.17, -7.95), P.metal(Color(0.85, 0.7, 0.3)))
		var singer = PERSON.new()
		g.add_child(singer)
		singer.setup(self, "hotesse", Color(0.75, 0.1, 0.15), Color(0, 0, 0), "none")
		singer.state = "idle"
		singer.position = Vector3(sx + 2.6, 0, -8.8)
		neon.modulate = neon.modulate * 1.3
		P.label(g, "★ ★", Vector3(sx, 4.1, -0.95), 60, Color(1.0, 0.85, 0.4))


func rebuild_speakeasy(k: String) -> void:
	if not speak_sites.has(k):
		return
	var s: Dictionary = speak_sites[k]
	for c in s["sitters"]:
		if is_instance_valid(c["p"]):
			_remove(c["p"])
	s["node"].queue_free()
	speak_sites.erase(k)
	_build_speakeasy(k)


func _speak_life(dt: float) -> void:
	var night := hour() >= 18.0 or hour() < 2.0
	for k in speak_sites:
		var s: Dictionary = speak_sites[k]
		var sx: float = s["x"]
		if s.has("delivery"):
			var dv: Dictionary = s["delivery"]
			var tn: Node3D = dv["node"]
			var bx := tn.position.x
			match dv["state"]:
				"in":
					tn.position.x = move_toward(tn.position.x, sx + 2.5, 9.0 * dt)
					if absf(tn.position.x - sx - 2.5) < 0.05:
						dv["state"] = "unload"
						dv["t"] = 3.0
				"unload":
					dv["t"] = float(dv["t"]) - dt
					if float(dv["t"]) <= 0.0:
						var cg = tn.get_node_or_null("Cargo")
						if cg != null:
							cg.visible = false
						dv["state"] = "out"
				_:
					tn.position.x += 9.0 * dt
					if tn.position.x > sx + 50.0:
						tn.queue_free()
						s.erase("delivery")
			P.spin_wheels(tn, absf(tn.position.x - bx))
		for c in (s["sitters"] as Array).duplicate():
			c["t"] = float(c["t"]) - dt
			var p = c["p"]
			if not is_instance_valid(p):
				(s["sitters"] as Array).erase(c)
				continue
			if float(c["t"]) <= 0.0:
				(s["sitters"] as Array).erase(c)
				s["seats"][int(c["seat"])]["taken"] = false
				p.sit(false)
				p.state = "leaving"
				p.go([Vector3(sx, 0, -2.0), Vector3(sx, 0, 0.6), p.exit_point])
		s["acc"] = float(s["acc"]) + dt * (0.22 if night else 0.1)
		if float(s["acc"]) < 1.0:
			continue
		s["acc"] = 0.0
		if _count_people(["deco_in"], true) > 30:
			continue
		var p2 = _make_walker(_pick_ctype())
		var left := randf() < 0.5
		var z := 0.6 + randf_range(-0.4, 0.5)
		p2.position = Vector3(sx + (-46.0 if left else 46.0), 0, z)
		p2.exit_point = Vector3(sx + (46.0 if left else -46.0), 0, z)
		var free_i := -1
		for i in (s["seats"] as Array).size():
			if not s["seats"][i]["taken"]:
				free_i = i
				break
		if free_i >= 0 and randf() < 0.5:
			s["seats"][free_i]["taken"] = true
			p2.state = "deco_in"
			p2.set_meta("site", k)
			p2.set_meta("seat", free_i)
			p2.go([Vector3(sx, 0, z), Vector3(sx, 0, -2.0), s["seats"][free_i]["pos"]])
		else:
			p2.state = "side_walk"
			p2.checked_door = true
			p2.go([p2.exit_point])


func _speak_sit(p) -> void:
	var k: String = p.get_meta("site", "")
	if not speak_sites.has(k):
		_remove(p)
		return
	p.sit(true)
	(speak_sites[k]["sitters"] as Array).append({"p": p, "t": randf_range(14.0, 30.0), "seat": int(p.get_meta("seat", 0))})


func focus_speakeasy(k: String) -> void:
	if not speak_sites.has(k):
		return
	set_level(0)
	var sx: float = speak_sites[k]["x"]
	cam_bounds = Rect2(sx - 40.0, -14.0, 80.0, 30.0)
	cam_pivot.position = Vector3(sx, 0, -4)
	show_banner("%s, ton %s de %s." % [speak_sites[k]["name"], empire.bar_word(k), ED.DISTRICTS[k]["nom"]])


func cycle_speakeasy() -> void:
	if speak_sites.is_empty():
		return
	var keys := speak_sites.keys()
	var cur := -1
	for i in keys.size():
		if absf(cam_pivot.position.x - float(speak_sites[keys[i]]["x"])) < 45.0:
			cur = i
	focus_speakeasy(keys[(cur + 1) % keys.size()])


# ================================================================== LE CONSEILLER DU MATIN

func _build_advisor() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	var p := _panel(layer)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.offset_left = -330
	p.offset_right = 330
	p.offset_top = 70
	p.visible = false
	ui["advisor"] = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var h := HBoxContainer.new()
	var t := _lbl("Le conseiller du matin", 18, GOLD)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	h.add_child(_btn("Compris ✕", func(): ui["advisor"].visible = false, 13))
	v.add_child(h)
	ui["advisor_text"] = _lbl("", 13, CREAM)
	ui["advisor_text"].autowrap_mode = TextServer.AUTOWRAP_WORD
	ui["advisor_text"].custom_minimum_size = Vector2(640, 0)
	v.add_child(ui["advisor_text"])


func _morning_advice() -> void:
	if not advisor_on or in_title or finance_hist.is_empty() or (chrono != null and chrono.ff_on):
		return
	var lines := []
	# ce qui rapporte
	var det := _fin_detail(finance_hist[finance_hist.size() - 1])
	var ins := []
	for k in det:
		if float(det[k]) > 0.0 and k != "parrain":
			ins.append([k, float(det[k])])
	ins.sort_custom(func(a, b): return float(a[1]) > float(b[1]))
	if not ins.is_empty():
		var top := []
		for i in mini(3, ins.size()):
			top.append("%s %s" % [String(LEDGER_NAMES.get(ins[i][0], ins[i][0])).split(" (")[0], _usd(float(ins[i][1]))])
		lines.append("• Hier, ce qui a le plus rapporté : " + ", ".join(top) + ".")
	# les menaces
	var warn := []
	if heat >= 70.0 and not police_prot():
		warn.append("la police est à %d : pot-de-vin ou protection policière, sinon descente" % int(heat))
	if empire.fed_active and empire.evidence >= 70.0 and empire.trial.is_empty():
		warn.append("le dossier fédéral est à %d / 100 : blanchis, détruis des preuves ou lance une campagne de presse" % int(empire.evidence))
	if not empire.trial.is_empty():
		warn.append("procès fédéral le jour %d à %d h (chances %d %%) : prépare ta défense" % [int(empire.trial["jour"]), int(empire.trial.get("h", 10)), int(empire.trial_chance() * 100)])
	for r in empire._alive_rivals():
		if float(empire.rivals[r].get("rancune", 0.0)) >= 55.0 and empire.rival_known(r):
			warn.append("%s prépare une vendetta (rancune %d %%)" % [ED.RIVALS[r]["nom"], int(empire.rivals[r]["rancune"])])
	var low := []
	for sp in D.SPIRITS:
		if int(bar_target.get(sp, 0)) > 0 and int(verres[sp] / 10) < int(bar_target[sp]) / 3:
			low.append(String(D.SPIRIT_NAME[sp]))
	if not low.is_empty():
		warn.append("réserve du bar presque vide : " + ", ".join(low))
	if empire.dirty > empire.launder_capacity() * 4.0 and empire.dirty > 1000.0:
		warn.append("%s d'argent sale s'accumulent : achète une façade de plus" % _usd(empire.dirty))
	var jailed := 0
	for m in empire.men:
		if m["poste"] == "prison":
			jailed += 1
	if jailed > 0:
		warn.append("%d homme(s) en prison : ils risquent de parler" % jailed)
	if traf.rationing() and traf.opa >= 70.0:
		warn.append("l'OPA flaire ton marché noir (%d / 100)" % int(traf.opa))
	for l in traf.loans:
		if l["etat"] == "defaut":
			warn.append("%s ne rembourse pas son prêt" % l["nom"])
			break
	if not warn.is_empty():
		lines.append("• À surveiller : " + " · ".join(warn) + ".")
	# une idée
	var idea := ""
	if men_free_count() >= 3:
		idea = "tu as %d hommes libres : un quartier à racketter les attend sur la carte" % men_free_count()
	elif money > 3000.0 and not empire.trial.is_empty():
		idea = "engage un vrai avocat pour le procès"
	elif money > 2500.0 and not parking:
		idea = "le parking derrière le bar (+10 % de fréquentation) est à ta portée"
	elif empire.parrain > 3000.0:
		idea = "le compte du Parrain a %s : une planque ou une toile de maître ?" % _usd(empire.parrain)
	if idea != "":
		lines.append("• Une idée : " + idea + ".")
	if lines.is_empty():
		return
	ui["advisor_text"].text = "\n".join(lines)
	ui["advisor"].visible = true


func men_free_count() -> int:
	return empire.men_at("libre").size()


# ================================================================== CASINO DU SOUS-SOL (après l'entrepôt)

func casino_open() -> bool:
	if not casino or closed_until > 0.0:
		return false
	if flics != null and flics.lying_low():
		return false
	var h := hour()
	return h >= 20.0 or h < 4.0


func casino_hourly_gain() -> float:
	var g := 0.0
	for k in casino_tables:
		g += float(D.CASINO_TABLES[k]["gain"])
	var pres := clampf(1.0 + float(prestige) * 0.02, 1.0, 1.6)
	return g * pres * era_price_mult() * (1.0 + 0.08 * sk("charisme")) * float(decor_val("casino")) * (1.15 if pol.law("jeux") else 1.0)


func buy_casino() -> void:
	if casino or not warehouse_owned or dirty_cash() < D.CASINO_PRICE:
		return
	pay_dirty(D.CASINO_PRICE)
	# on démonte l'atelier : les appareils du sous-sol sont revendus à moitié prix
	var refund := 0.0
	for o in placed.duplicate():
		if o["loc"] != "cave":
			continue
		refund += float(D.PLACEABLES[o["type"]]["prix"]) * 0.5
		for c in _cells(o["type"], o["cell"], o["rot"]):
			occupancy["cave"].erase(c)
		if is_instance_valid(o["node"]):
			o["node"].queue_free()
		placed.erase(o)
	money += refund
	# les matières premières partent à l'entrepôt, les distillateurs du sous-sol aussi (dans la limite des places)
	for k in raw["cave"]:
		raw["entrepot"][k] = int(raw["entrepot"].get(k, 0)) + int(raw["cave"][k])
		raw["cave"][k] = 0
	var moved: int = mini(int(staff["cave"]), staff_max("entrepot") - int(staff["entrepot"]))
	staff["entrepot"] = int(staff["entrepot"]) + maxi(0, moved)
	staff["cave"] = 0
	_sync_staff_people()
	_update_staff()
	cart_dest = "entrepot"
	casino = true
	casino_tables = ["roulette"]
	sel_id = -1
	_after_layout_change()
	_build_casino()
	xp_gain("investissement")
	set_level(1)
	play_sfx("cash")
	show_banner("Le sous-sol devient un casino clandestin ! Ouvert de 20 h à 4 h. Les appareils de l'atelier ont été revendus (%s) et le stock envoyé à l'entrepôt." % _usd(refund))
	_refresh_office()


func buy_casino_table(k: String) -> void:
	if not casino or k in casino_tables:
		return
	var t: Dictionary = D.CASINO_TABLES[k]
	if bool(t.get("cave_ext", false)) and not cave_ext:
		return
	if dirty_cash() < float(t["prix"]):
		return
	pay_dirty(float(t["prix"]))
	casino_tables.append(k)
	xp_gain("investissement")
	_build_casino()
	play_sfx("cash")
	show_banner("Nouvelle table au casino : %s." % t["nom"])
	_refresh_office()


func _casino_hour() -> void:
	_casino_crowd()
	if not casino_open():
		return
	var gain := casino_hourly_gain() * randf_range(0.6, 1.4)
	money += gain
	book("casino", gain)
	today["salon"] += gain
	today["casino"] = float(today.get("casino", 0.0)) + gain
	empire.dirty_income(gain)
	if not pol.law("jeux"):
		heat = minf(100.0, heat + 0.18 * casino_tables.size() * heat_mult() * float(decor_val("heat")) * (flics.heat_x() if flics != null else 1.0))
	xp_gain("tripot")
	if view_level == 1:
		_float_text(Vector3(2.5, D.BASE_Y + 2.6, -8.5), "Casino +%s" % _usd(gain), Color(0.6, 1, 0.5))
		audio_casino_tick()
	else:
		_float_text(Vector3(0.0, 4.4, -2.0), "Casino +%s" % _usd(gain), Color(0.6, 1, 0.5))


func _casino_crowd() -> void:
	var want := 0
	if casino_open():
		want = mini(casino_tables.size() * 4, 16)
	while casino_people.size() > want:
		var p = casino_people.pop_back()
		if is_instance_valid(p):
			p.queue_free()
	var spots: Array = []
	for k in casino_tables:
		var c: Vector3 = CASINO_POS[k]
		for i in 4:
			var ang := PI * 0.12 + i * PI * 0.25
			spots.append([c + Vector3(cos(ang) * 1.5, 0, sin(ang) * 1.2), c])
	while casino_people.size() < want and casino_people.size() < spots.size():
		var sp: Array = spots[casino_people.size()]
		var g = _make_walker(_pick_ctype())
		people.erase(g)
		g.get_parent().remove_child(g)
		level1.add_child(g)
		g.state = "idle"
		var pos: Vector3 = sp[0]
		g.position = Vector3(pos.x, D.BASE_Y, pos.z)
		var ctr: Vector3 = sp[1]
		g.rotation.y = atan2(ctr.x - pos.x, ctr.z - pos.z)
		casino_people.append(g)


func audio_casino_tick() -> void:
	if randf() < 0.5:
		play_sfx("cash", -14.0)
	else:
		play_sfx("clink", -12.0)


func _build_casino() -> void:
	if casino_node != null and is_instance_valid(casino_node):
		casino_node.queue_free()
	casino_node = null
	if atelier_node != null:
		atelier_node.visible = not casino
	if not casino:
		return
	casino_node = Node3D.new()
	level1.add_child(casino_node)
	var g := casino_node
	var y := D.BASE_Y
	# moquette rouge à liseré doré, boiseries et miroirs
	P.box(g, Vector3(7.6, 0.03, 8.8), Vector3(2.4, y + 0.015, -8.6), P.mat(Color(0.75, 0.6, 0.25), 0.4))
	P.box(g, Vector3(7.2, 0.04, 8.4), Vector3(2.4, y + 0.02, -8.6), P.tmat(Color(0.5, 0.07, 0.08), "damier", 3.0, 0.95))
	P.box(g, Vector3(7.4, 1.0, 0.08), Vector3(2.4, y + 0.5, -12.95), P.tmat(Color(0.35, 0.18, 0.1), "planche", 1.0, 0.5))
	for mx in [0.6, 4.2]:
		P.box(g, Vector3(2.0, 1.1, 0.05), Vector3(mx, y + 1.9, -12.95), P.metal(Color(0.8, 0.8, 0.82), 0.05))
	for lp in [Vector3(1.0, y + 3.0, -10.4), Vector3(4.0, y + 3.0, -7.6)]:
		P.light(g, lp, 7.0, Color(1.0, 0.82, 0.55), 1.8)
		P.sphere(g, 0.32, lp + Vector3(0, 0.25, 0), P.emissive(Color(1.0, 0.85, 0.55), 2.5))
		for k2 in 6:
			var a := k2 * TAU / 6.0
			P.sphere(g, 0.07, lp + Vector3(cos(a) * 0.42, 0.05, sin(a) * 0.42), P.emissive(Color(1.0, 0.95, 0.8), 3.0))
	var lbl := P.label(g, "♦ CASINO ♠", Vector3(2.4, y + 3.1, -9.3), 50, Color(1.0, 0.8, 0.4))
	lbl.modulate = Color(2.2, 1.6, 0.6)
	# caisse aux jetons
	P.box(g, Vector3(1.2, 1.1, 0.9), Vector3(5.4, y + 0.55, -12.3), P.tmat(Color(0.35, 0.18, 0.1), "planche", 1.0, 0.5))
	for bx in 5:
		P.cyl(g, 0.015, 1.0, Vector3(4.9 + bx * 0.25, y + 1.6, -11.85), P.metal(Color(0.85, 0.7, 0.3)))
	P.label(g, "JETONS", Vector3(5.4, y + 2.3, -12.0), 28, Color(0.95, 0.85, 0.5))
	_casino_glam(g, y)
	for k in casino_tables:
		_casino_table(g, k, CASINO_POS[k])
	for cp in casino_people:
		if is_instance_valid(cp):
			cp.queue_free()
	casino_people.clear()
	_casino_crowd()


func _slot_machine(g: Node3D, p: Vector3, rot: float) -> void:
	# bandit manchot chromé, cadran lumineux et levier
	var m := Node3D.new()
	m.position = p
	m.rotation.y = rot
	g.add_child(m)
	P.box(m, Vector3(0.6, 1.0, 0.5), Vector3(0, 0.5, 0), P.mat(Color(0.55, 0.08, 0.08), 0.4))
	P.box(m, Vector3(0.62, 0.5, 0.52), Vector3(0, 1.25, 0), P.metal(Color(0.85, 0.85, 0.88), 0.15))
	P.box(m, Vector3(0.42, 0.22, 0.04), Vector3(0, 1.28, 0.27), P.emissive(Color(1.0, 0.95, 0.75), 1.8))
	for r in 3:
		P.box(m, Vector3(0.1, 0.16, 0.02), Vector3(-0.13 + r * 0.13, 1.28, 0.3), P.mat([Color(0.8, 0.1, 0.1), Color(0.9, 0.75, 0.1), Color(0.2, 0.5, 0.2)][r], 0.5))
	P.box(m, Vector3(0.6, 0.14, 0.5), Vector3(0, 1.57, 0), P.emissive(Color(1.0, 0.5, 0.2), 1.5))
	P.cyl(m, 0.025, 0.45, Vector3(0.34, 1.2, 0), P.metal(Color(0.85, 0.85, 0.88), 0.15))
	P.sphere(m, 0.06, Vector3(0.34, 1.45, 0), P.mat(Color(0.8, 0.05, 0.05), 0.3))


func _casino_glam(g: Node3D, y: float) -> void:
	# un vrai casino : bien plus de lumière, colonnes dorées, appliques, bandits manchots, cordons de velours
	var gold := P.metal(Color(0.92, 0.75, 0.32), 0.18)
	for lp in [Vector3(1.0, y + 3.0, -7.0), Vector3(4.2, y + 3.0, -11.0), Vector3(2.6, y + 3.0, -5.2), Vector3(-0.6, y + 3.0, -10.0)]:
		P.light(g, lp, 8.0, Color(1.0, 0.86, 0.62), 2.2)
	for k in 4:
		P.light(g, Vector3(0.4 + k * 1.8, y + 2.2, -12.4), 4.5, Color(1.0, 0.7, 0.45), 1.2)
		P.box(g, Vector3(0.2, 0.3, 0.1), Vector3(0.4 + k * 1.8, y + 2.2, -12.85), P.emissive(Color(1.0, 0.8, 0.5), 2.5))
	# colonne de la cave habillée d'or et de miroir
	P.box(g, Vector3(0.5, 3.4, 0.5), Vector3(2.5, y + 1.7, -6.5), gold)
	P.box(g, Vector3(0.52, 2.0, 0.52), Vector3(2.5, y + 1.7, -6.5), P.metal(Color(0.8, 0.82, 0.85), 0.05))
	# rangée de bandits manchots contre le mur de droite
	for i in 5:
		_slot_machine(g, Vector3(5.7, y, -10.6 + i * 0.8), -PI / 2.0)
	# cordons de velours rouge à l'entrée du casino
	for cx in [-0.9, 0.3]:
		P.cyl(g, 0.05, 0.9, Vector3(cx, y + 0.45, -4.6), gold)
		P.sphere(g, 0.08, Vector3(cx, y + 0.95, -4.6), gold)
	P.box(g, Vector3(1.2, 0.06, 0.06), Vector3(-0.3, y + 0.75, -4.6), P.mat(Color(0.7, 0.05, 0.08), 0.6))
	# enseigne au néon
	var ns := P.label(g, "★ CASINO ★", Vector3(2.4, y + 3.3, -12.9), 70, Color(1.0, 0.4, 0.6))
	ns.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	ns.modulate = Color(2.4, 0.8, 1.4)
	if etage:
		# l'ancien bureau est devenu une salle de jeu : baccara, bar du casino, d'autres machines
		P.box(g, Vector3(4.4, 0.03, 4.8), Vector3(-3.9, y + 0.02, -10.5), P.tmat(Color(0.5, 0.07, 0.08), "damier", 2.0, 0.95))
		var felt := P.mat(Color(0.06, 0.38, 0.18), 0.95)
		var wood := P.tmat(Color(0.32, 0.16, 0.08), "planche", 1.0, 0.45)
		P.box(g, Vector3(2.4, 0.85, 1.2), Vector3(-3.9, y + 0.42, -10.0), wood)
		P.box(g, Vector3(2.2, 0.04, 1.0), Vector3(-3.9, y + 0.87, -10.0), felt)
		P.label(g, "BACCARA", Vector3(-3.9, y + 2.4, -10.0), 36, Color(1.0, 0.85, 0.5))
		P.box(g, Vector3(3.2, 1.1, 0.7), Vector3(-3.9, y + 0.55, -12.4), wood)
		P.box(g, Vector3(3.3, 0.06, 0.8), Vector3(-3.9, y + 1.12, -12.4), gold)
		for b in 8:
			P.cyl(g, 0.05, 0.3, Vector3(-5.3 + b * 0.4, y + 1.95, -12.95), P.emissive([Color(0.9, 0.85, 0.6), Color(0.6, 0.3, 0.1), Color(0.2, 0.45, 0.2)][b % 3], 0.6))
		for i2 in 3:
			_slot_machine(g, Vector3(-5.6, y, -9.2 + i2 * 0.8), PI / 2.0)
		P.light(g, Vector3(-3.9, y + 2.8, -10.5), 7.0, Color(1.0, 0.85, 0.6), 2.0)
		P.sphere(g, 0.3, Vector3(-3.9, y + 3.1, -10.5), P.emissive(Color(1.0, 0.9, 0.65), 2.8))


func _casino_table(g: Node3D, k: String, c: Vector3) -> void:
	var y := D.BASE_Y
	var felt := P.mat(Color(0.06, 0.38, 0.18), 0.95)
	var wood := P.tmat(Color(0.32, 0.16, 0.08), "planche", 1.0, 0.45)
	var gold := P.metal(Color(0.85, 0.7, 0.3))
	var base := Vector3(c.x, y, c.z)
	match k:
		"roulette":
			P.box(g, Vector3(2.6, 0.85, 1.2), base + Vector3(0, 0.42, 0), wood)
			P.box(g, Vector3(2.4, 0.04, 1.0), base + Vector3(0, 0.87, 0), felt)
			P.cyl(g, 0.48, 0.12, base + Vector3(-0.8, 0.95, 0), wood)
			var wheel := P.cyl(g, 0.4, 0.05, base + Vector3(-0.8, 1.02, 0), P.mat(Color(0.55, 0.06, 0.06), 0.5))
			P.cyl(g, 0.06, 0.18, base + Vector3(-0.8, 1.1, 0), gold)
			var tw := wheel.create_tween().set_loops()
			tw.tween_property(wheel, "rotation:y", TAU, 2.5).from(0.0)
			for i in 12:
				P.box(g, Vector3(0.18, 0.005, 0.26), base + Vector3(-0.2 + (i % 6) * 0.22, 0.895, -0.15 + int(i / 6) * 0.3), P.mat(Color(0.6, 0.05, 0.05) if i % 2 == 0 else Color(0.05, 0.05, 0.05)))
			_click_area(g, base + Vector3(0, 0.8, 0), Vector3(2.8, 1.6, 1.6), func(): mg.open("roulette"))
		"blackjack":
			P.cyl(g, 0.95, 0.85, base + Vector3(0, 0.42, 0), wood)
			P.cyl(g, 0.88, 0.04, base + Vector3(0, 0.87, 0), felt)
			P.box(g, Vector3(1.9, 0.86, 0.5), base + Vector3(0, 0.43, -0.75), wood)
			for i in 5:
				var a := PI * 0.15 + i * PI * 0.175
				P.box(g, Vector3(0.12, 0.005, 0.17), base + Vector3(cos(a) * 0.6, 0.895, sin(a) * 0.5), P.mat(Color(0.95, 0.93, 0.87)))
			_click_area(g, base + Vector3(0, 0.8, 0), Vector3(2.0, 1.6, 2.0), func(): mg.open("blackjack"))
		"des":
			P.box(g, Vector3(2.4, 0.9, 1.3), base + Vector3(0, 0.45, 0), wood)
			P.box(g, Vector3(2.2, 0.04, 1.1), base + Vector3(0, 0.88, 0), felt)
			for i in 2:
				P.box(g, Vector3(0.1, 0.1, 0.1), base + Vector3(0.3 + i * 0.2, 0.95, 0.1), P.mat(Color(0.95, 0.95, 0.95)))
			_click_area(g, base + Vector3(0, 0.8, 0), Vector3(2.6, 1.6, 1.6), func(): mg.open("des"))
		"prive":
			P.box(g, Vector3(4.6, 0.03, 4.6), base + Vector3(0, 0.015, 0), P.mat(Color(0.3, 0.05, 0.06), 0.9))
			P.cyl(g, 1.05, 0.85, base + Vector3(0, 0.42, 0), wood)
			P.cyl(g, 0.98, 0.04, base + Vector3(0, 0.87, 0), felt)
			P.light(g, base + Vector3(0, 2.4, 0), 5.0, Color(1.0, 0.75, 0.45), 1.6)
			P.cyl(g, 0.35, 0.3, base + Vector3(0, 2.5, 0), P.mat(Color(0.1, 0.25, 0.12), 0.5))
			P.label(g, "SALON PRIVÉ", base + Vector3(0, 2.9, -1.0), 34, Color(1.0, 0.85, 0.5))
			_click_area(g, base + Vector3(0, 0.8, 0), Vector3(2.2, 1.6, 2.2), func(): mg.open("poker"))
	# le croupier, en gilet noir, derrière sa table
	var cr = PERSON.new()
	g.add_child(cr)
	cr.setup(self, "passant", Color(0.06, 0.06, 0.07), Color(0, 0, 0), "none")
	cr.state = "idle"
	cr.position = base + Vector3(0, 0, -0.95 if k != "prive" else -1.4)


# ================================================================== VITRINES DE JOE'S (les fusillades les brisent)

func _build_glass() -> void:
	glass_mat = StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.75, 0.88, 0.95, 0.13)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.05
	glass_mat.metallic = 0.3
	var frame := P.metal(Color(0.26, 0.18, 0.12), 0.48)
	glass_panes = []
	for side in [-1.0, 1.0]:
		for i in 3:
			var cx: float = side * (1.25 + i * 1.65)
			var pane := P.box(level0, Vector3(1.55, 2.15, 0.03), Vector3(cx, 1.68, -1.0), glass_mat)
			glass_panes.append({"node": pane, "broken": false, "x": cx, "bits": []})
			P.box(level0, Vector3(0.07, 2.2, 0.08), Vector3(cx + side * 0.81, 1.68, -1.0), frame)
		P.box(level0, Vector3(5.1, 0.09, 0.1), Vector3(side * 2.9, 2.8, -1.0), frame)
		P.box(level0, Vector3(5.1, 0.052, 0.1), Vector3(side * 2.9, 2.13, -1.0), frame)
		P.box(level0, Vector3(5.1, 0.06, 0.1), Vector3(side * 2.9, 0.62, -1.0), frame)
	# lettres peintes sur la vitrine
	for e in [[-2.9, "BAR · BILLARD"], [2.9, "SODAS · CAFÉ"]]:
		var l := Label3D.new()
		l.text = e[1]
		l.font_size = 64
		l.pixel_size = 0.005
		l.modulate = Color(0.95, 0.8, 0.4, 0.8)
		l.position = Vector3(e[0], 2.35, -0.97)
		level0.add_child(l)
		glass_labels.append(l)
	_build_veteran_sign()


# pancarte en carton posée contre la vitrine de gauche, au retour des GI (1945-1949)
func _build_veteran_sign() -> void:
	veteran_sign = Node3D.new()
	veteran_sign.position = Vector3(-4.55, 1.2, -0.95)
	level0.add_child(veteran_sign)
	P.box(veteran_sign, Vector3(1.05, 0.62, 0.02), Vector3.ZERO, P.mat(Color(0.93, 0.89, 0.78), 0.9))
	P.box(veteran_sign, Vector3(1.05, 0.1, 0.025), Vector3(0, 0.22, 0), P.mat(Color(0.72, 0.12, 0.12), 0.8))
	P.box(veteran_sign, Vector3(1.05, 0.1, 0.025), Vector3(0, -0.22, 0), P.mat(Color(0.14, 0.2, 0.5), 0.8))
	for zz in [-0.015, 0.015]:
		var l := Label3D.new()
		l.text = "★ VÉTÉRANS ★\n-20 %"
		l.font_size = 44
		l.pixel_size = 0.004
		l.outline_size = 0
		l.modulate = Color(0.12, 0.1, 0.1)
		l.position = Vector3(0, -0.01, zz)
		if zz < 0.0:
			l.rotation.y = PI          # lisible depuis la rue comme depuis le bar
		veteran_sign.add_child(l)
	update_veteran_sign()


func update_veteran_sign() -> void:
	if veteran_sign == null:
		return
	var d: Array = cal_date()
	var y: float = float(d[0]) + (float(d[1]) - 1.0) / 12.0
	veteran_sign.visible = y >= 1945.6 and y < 1950.0


func _broken_list() -> Array:
	var out := []
	for i in glass_panes.size():
		if glass_panes[i]["broken"]:
			out.append(i)
	return out


func glass_broken_count() -> int:
	var n := 0
	for g in glass_panes:
		if g["broken"]:
			n += 1
	return n


func break_random_glass() -> bool:
	var intact := []
	for g in glass_panes:
		if not g["broken"]:
			intact.append(g)
	if intact.is_empty():
		return false
	_break_glass(intact[randi() % intact.size()], true)
	return true


func _break_glass(g: Dictionary, fx: bool) -> void:
	g["broken"] = true
	var pane: MeshInstance3D = g["node"]
	pane.visible = false
	var x: float = g["x"]
	var shard_mat := P.mat(Color(0.8, 0.9, 0.95, 0.5), 0.05)
	shard_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# morceaux restés dans le cadre
	for e in [[-0.6, 2.55, 0.35, 0.4, 0.5], [0.55, 0.9, 0.45, 0.5, -0.7], [-0.5, 0.85, 0.5, 0.35, 0.3]]:
		var bit := P.box(level0, Vector3(e[2], e[3], 0.02), Vector3(x + float(e[0]), float(e[1]), -1.0), shard_mat)
		bit.rotation.z = float(e[4])
		g["bits"].append(bit)
	# éclats sur le trottoir et dans la salle
	for i in 10:
		var sh := P.box(level0, Vector3(randf_range(0.06, 0.18), 0.01, randf_range(0.05, 0.14)), Vector3(x + randf_range(-0.8, 0.8), 1.6, -1.0), shard_mat)
		sh.rotation.y = randf() * TAU
		g["bits"].append(sh)
		var dest := Vector3(x + randf_range(-1.0, 1.0), 0.12, randf_range(-1.6, 0.4))
		if fx:
			var tw := sh.create_tween()
			tw.tween_property(sh, "position", dest, randf_range(0.25, 0.5)).set_ease(Tween.EASE_IN)
		else:
			sh.position = dest
	for l in glass_labels:
		if absf(l.position.x - x) < 2.6 and fx:
			l.modulate.a = 0.35
	if fx:
		play_sfx("glass", -3.0)
	_update_prestige()


func glass_repair_cost() -> float:
	return glass_broken_count() * 35.0 * era_price_mult()


func repair_glass() -> void:
	var cost := glass_repair_cost()
	if cost <= 0.0 or money < cost:
		return
	money -= cost
	for g in glass_panes:
		if g["broken"]:
			g["broken"] = false
			g["node"].visible = true
			for b in g["bits"]:
				if is_instance_valid(b):
					b.queue_free()
			g["bits"] = []
	for l in glass_labels:
		l.modulate.a = 0.8
	_update_prestige()
	play_sfx("cash", -8.0)
	show_banner("Le vitrier a remplacé les vitres de Joe's.")


func after_shootout(broken: int, wounded: int) -> void:
	if wounded > 0:
		reputation = maxf(0.3, float(reputation) - 0.03 * wounded)
		if empire.fed_active:
			empire.evidence = minf(100.0, empire.evidence + 3.0 * wounded)
		headline("FUSILLADE SUR STATE STREET : %d BLESSÉ%s" % [wounded, "S" if wounded > 1 else ""], "Des rafales de mitraillette ont visé hier soir la façade d'un bar de Maxwell Street. %d passant%s touché%s ont été conduits à l'hôpital du comté. La police parle d'un « règlement de comptes entre bandes »." % [wounded, "s" if wounded > 1 else "", "s" if wounded > 1 else ""])
	if glass_broken_count() > 0:
		_event_dialog("Vitres brisées", "%d vitre(s) de Joe's ont volé en éclats. Tant qu'elles ne sont pas remplacées, le bar perd du prestige et attire moins de monde." % glass_broken_count(), [
			["Appeler le vitrier · %s" % _usd(glass_repair_cost()), func(): repair_glass()],
			["Plus tard", func(): pass],
		])


func _wounded_bystander(pos: Vector3) -> void:
	var p = _make_walker(_pick_ctype())
	people.erase(p)
	p.state = "idle"
	p.position = pos
	p.rotation.x = -1.45
	p.position.y = 0.12
	var tw := create_tween()
	tw.tween_interval(25.0)
	tw.tween_callback(p.queue_free)


# ================================================================== AMÉLIORATIONS : ENTREPÔT AGRANDI, PARKING, SALON ROUGE

func staff_max(kind: String) -> int:
	var m := int(D.STAFF[kind]["max"])
	if kind == "hotesse" and salon_up.has("aile"):
		m += 4
	if kind == "entrepot" and wh_ext:
		m += 4
	if kind == "entrepot" and brewery:
		m += 6
	return m


func salon_mult(key: String) -> float:
	var v := 1.0
	match key:
		"prix":
			if salon_up.has("champagne"):
				v *= 1.25
			if salon_up.has("suites"):
				v *= 1.3
		"visiteurs":
			if salon_up.has("musique"):
				v *= 1.3
		"heat":
			if salon_up.has("suites"):
				v *= 0.8
	return v


func buy_salon_up(id: String) -> void:
	if annex_level < 2 or salon_up.has(id):
		return
	var cost := float(D.SALON_UPGRADES[id]["prix"])
	if money < cost:
		return
	money -= cost
	salon_up.append(id)
	xp_gain("investissement")
	_build_annex()
	play_sfx("cash")
	show_banner("Le Salon Rouge s'offre : %s." % D.SALON_UPGRADES[id]["nom"])
	_refresh_office()


func buy_wh_ext() -> void:
	if wh_ext or not warehouse_owned or money < D.WH_EXT_PRICE:
		return
	money -= D.WH_EXT_PRICE
	wh_ext = true
	xp_gain("investissement")
	_build_site()
	_build_backlots()
	focus_warehouse()
	show_banner("L'entrepôt s'agrandit vers la ruelle : +%d places de stock, de la place pour d'autres colonnes et 4 distillateurs de plus." % D.WH_EXT_CAPACITY)
	_refresh_office()


func buy_parking() -> void:
	if parking or money < D.PARKING_PRICE:
		return
	money -= D.PARKING_PRICE
	parking = true
	reputation = minf(1.5, float(reputation) * D.PARKING_BONUS)
	xp_gain("investissement")
	_build_backlots()
	play_sfx("horn", -6.0)
	show_banner("Le parking de Joe's est ouvert : les clients en voiture viennent de plus loin (+10 % de fréquentation et de popularité).")
	_refresh_office()


func _build_backlots() -> void:
	if backlots_node != null and is_instance_valid(backlots_node):
		backlots_node.queue_free()
	backlots_node = Node3D.new()
	level0.add_child(backlots_node)
	var g := backlots_node
	var dirt := P.tmat(Color(0.3, 0.27, 0.21), "terre", 3.0)
	var wood := P.tmat(Color(0.45, 0.35, 0.22), "planche", 1.2)
	# derrière l'entrepôt : terrain (agrandissement possible)
	if not wh_ext:
		P.box(g, Vector3(10.4, 0.02, 9.4), Vector3(WH_X, 0.01, -18.2), dirt)
		P.box(g, Vector3(10.4, 1.4, 0.08), Vector3(WH_X, 0.7, -22.9), wood)
		if warehouse_owned:
			var l := P.label(g, "TERRAIN · AGRANDIR L'ENTREPÔT\n%s" % _usd(D.WH_EXT_PRICE), Vector3(WH_X, 2.2, -20.0), 30, Color(0.95, 0.9, 0.75))
			l.pixel_size = 0.008
			_click_area(g, Vector3(WH_X, 1.0, -18.2), Vector3(9.0, 2.0, 8.0), func(): open_office("batiments"))
	# le parking de Joe's
	var px := 28.5
	var pz := -18.2
	if parking:
		P.box(g, Vector3(11.0, 0.03, 9.4), Vector3(px, 0.015, pz), P.tmat(Color(0.2, 0.19, 0.19), "asphalte", 3.0))
		var white := P.mat(Color(0.85, 0.85, 0.8), 0.4)
		for i in 6:
			P.box(g, Vector3(0.1, 0.02, 4.0), Vector3(px - 5.0 + i * 2.0, 0.035, pz - 2.4), white)
		P.box(g, Vector3(6.2, 0.6, 0.25), Vector3(px - 2.4, 0.3, pz - 4.6), P.tmat(Color(0.5, 0.28, 0.21), "brique"))   # entrée côté ruelle à droite (deux places : le Parrain et sa voiture d'escorte)
		var cols := [Color(0.05, 0.05, 0.06), Color(0.25, 0.08, 0.06), Color(0.1, 0.18, 0.12), Color(0.15, 0.15, 0.25)]
		lot_bay_car = null
		for i2 in 4:
			if i2 == 3 and _after(1947, 1, 1):
				continue                              # à côté de la place du Parrain : réservée à la voiture d'escorte (escorte.gd)
			if randf() < 0.75:
				var c: Node3D
				var cc: Color = cols[randi() % cols.size()]
				if _after(1940, 10, 1) and randf() < 0.5:
					c = P.ford41(g, Vector3(px - 4.0 + i2 * 2.0, 0, pz - 2.4), -PI / 2.0, cc)
				else:
					c = P.sedan(g, Vector3(px - 4.0 + i2 * 2.0, 0, pz - 2.4), cc, -PI / 2.0)
				if i2 == 3:
					lot_bay_car = c
		for lx in [px - 5.2, px + 5.2]:
			P.cyl(g, 0.06, 3.6, Vector3(lx, 1.8, pz + 4.2), P.mat(Color(0.12, 0.12, 0.12), 0.4))
			P.sphere(g, 0.2, Vector3(lx, 3.7, pz + 4.2), P.emissive(Color(1, 0.88, 0.6), 2.0))
			P.light(g, Vector3(lx, 3.5, pz + 4.0), 8.0, Color(1, 0.85, 0.6), 1.2)
		if parking_ext:
			# la deuxième moitié, sur les anciennes arrière-cours
			var qx := 40.1
			P.box(g, Vector3(11.8, 0.03, 9.4), Vector3(qx, 0.015, pz), P.tmat(Color(0.2, 0.19, 0.19), "asphalte", 3.0))
			for j in 6:
				P.box(g, Vector3(0.1, 0.02, 4.0), Vector3(qx - 5.0 + j * 2.0, 0.035, pz - 2.4), white)
				P.box(g, Vector3(0.1, 0.02, 3.4), Vector3(qx - 5.0 + j * 2.0, 0.035, pz + 2.6), white)
			for j2 in 5:
				if randf() < 0.65:
					var cc2: Color = cols[randi() % cols.size()]
					P.sedan(g, Vector3(qx - 4.0 + j2 * 2.0, 0, pz - 2.4), cc2, -PI / 2.0)
				if randf() < 0.4:
					var cc3: Color = cols[randi() % cols.size()]
					P.sedan(g, Vector3(qx - 4.0 + j2 * 2.0, 0, pz + 2.6), cc3, PI / 2.0)
			P.box(g, Vector3(11.8, 0.6, 0.25), Vector3(qx, 0.3, pz - 4.6), P.tmat(Color(0.5, 0.28, 0.21), "brique"))
			P.cyl(g, 0.06, 3.6, Vector3(qx + 5.4, 1.8, pz + 4.2), P.mat(Color(0.12, 0.12, 0.12), 0.4))
			P.sphere(g, 0.2, Vector3(qx + 5.4, 3.7, pz + 4.2), P.emissive(Color(1, 0.88, 0.6), 2.0))
			P.light(g, Vector3(qx + 5.4, 3.5, pz + 4.0), 8.0, Color(1, 0.85, 0.6), 1.2)
		else:
			_back_yards([[34.2, 46.0]], g)
		var sg := P.label(g, "P · PARKING DE JOE'S", Vector3(px, 3.0, pz + 4.4), 40, Color(0.95, 0.85, 0.5))
		sg.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		sg.no_depth_test = false
	else:
		_back_yards([[34.2, 46.0]], g)
		P.box(g, Vector3(11.0, 0.02, 9.4), Vector3(px, 0.01, pz), dirt)
		P.box(g, Vector3(11.0, 1.4, 0.08), Vector3(px, 0.7, pz - 4.7), wood)
		var l2 := P.label(g, "TERRAIN À VENDRE\nPARKING · %s" % _usd(D.PARKING_PRICE), Vector3(px, 2.2, pz), 30, Color(0.95, 0.9, 0.75))
		l2.pixel_size = 0.008
		_click_area(g, Vector3(px, 1.0, pz), Vector3(10.0, 2.0, 8.0), func(): open_office("batiments"))


func _office_improvements(box: VBoxContainer, top: VBoxContainer = null) -> void:
	if not warehouse_owned:
		return
	if wh_ext:
		box.add_child(_lbl("Entrepôt agrandi : +%d places, 4 distillateurs de plus." % D.WH_EXT_CAPACITY, 15))
	else:
		var wb := _btn("Agrandir l'entrepôt vers la ruelle · %s" % _usd(D.WH_EXT_PRICE), buy_wh_ext, 16)
		wb.disabled = money < D.WH_EXT_PRICE
		box.add_child(wb)
		box.add_child(_wrap("Huit mètres de plus : +%d places de stock, de la place pour des colonnes et des palettes, et 4 distillateurs de plus." % D.WH_EXT_CAPACITY, 12, MUTED))
	var tb: VBoxContainer = top if top != null else box
	var sb := _fold(tb, "brasserie", "🏗 La brasserie industrielle")
	if brewery:
		sb.add_child(_lbl("✓ Brasserie Chicago Crown : la production tourne dans le grand hangar (%d places de stock, 6 distillateurs de plus)." % BREWERY_CAPACITY, 15, Color(0.55, 0.9, 0.5)))
	else:
		var bb := _btn("Construire la brasserie industrielle · %s" % _usd(brewery_price()), buy_brewery, 16)
		bb.disabled = money < brewery_price()
		sb.add_child(bb)
		sb.add_child(_wrap("Un grand hangar métallique derrière State Street, côté sud. Tous les alambics, colonnes, cuves et étagères du sous-sol et de l'entrepôt y déménagent, avec le stock et les distillateurs : %d places de stock de départ, une surface quatre fois plus grande et 6 distillateurs de plus." % BREWERY_CAPACITY, 12, MUTED))
	if brewery and hq != null:
		hq.office(tb)


# ------------------------------------------------------------------ la brasserie industrielle (grand hangar métallique)
const BREWERY_GRID := [16, 58, 25, 42]          # cases de construction (en mètres, comme les autres lieux)
const BREWERY_C := Vector3(37.0, 0, 33.5)
const BREWERY_CAPACITY := 500
var brewery := false
var brewery_node: Node3D
var truck_yard := false                 # l'aire de chargement de la brasserie, le long de la voie de service
var yard_parked: Node3D
var _yard_sig := ""
const YARD_A := [51.2, 60.2, 12.5, 22.8]      # partie avant (x0, x1, z0, z1) : trois places de camion
const YARD_B := [44.2, 51.2, 18.6, 22.8]      # bande derrière la tonnellerie : la place de la semi-remorque


func yard_price() -> float:
	return snappedf(2000.0 * era_price_mult(), 100.0)


func buy_truck_yard() -> void:
	if not brewery or truck_yard or money < yard_price():
		return
	money -= yard_price()
	book("achats", -yard_price())
	truck_yard = true
	xp_gain("investissement")
	_build_brewery()
	show_banner("L'aire de chargement est goudronnée et éclairée : la flotte y attend entre deux tournées, et les semi-remorques peuvent descendre au quai de la brasserie.")
	_refresh_office()


## la flotte au repos : jusqu'à trois camions dans leurs places et une semi-remorque le long du mur de la brasserie
func _yard_refresh(force := false) -> void:
	if trans != null:
		trans.refresh_parked(force)              # avec la compagnie, la flotte au repos se gare au hangar de Kinzie Street
	if not truck_yard or brewery_node == null or not is_instance_valid(brewery_node):
		return
	var busy_t := 0
	var busy_s := 0
	for t in trucks:
		if bool(t.get("semi", false)):
			busy_s += 1
		elif String(t["kind"]) == "shuttle":
			busy_t += 1
	var nt := clampi(own_trucks - busy_t, 0, 3)
	var ns := clampi(own_semis - busy_s, 0, 1)
	if trans != null and trans.owned:
		nt = 0
		ns = 0
	var sig := "%d/%d/%d" % [nt, ns, 1 if int(cal_date()[0]) >= 1948 else 0]
	if sig == _yard_sig and not force and yard_parked != null and is_instance_valid(yard_parked):
		return
	_yard_sig = sig
	if yard_parked != null and is_instance_valid(yard_parked):
		yard_parked.queue_free()
	yard_parked = Node3D.new()
	yard_parked.name = "FlotteAuRepos"
	brewery_node.add_child(yard_parked)
	for i in nt:
		# capot vers la rue, prêts à repartir
		P.truck(yard_parked, Vector3(52.8 + i * 2.9, 0, 15.6), PI / 2.0, false, Color(0.35, 0.1, 0.08))
	if ns > 0:
		P.semi(yard_parked, Vector3(56.0, 0, 20.7), 0.0, semi_maker())


func _build_truck_yard(g: Node3D) -> void:
	var asph := P.tmat(Color(0.2, 0.19, 0.19), "asphalte", 3.0)
	for r in [YARD_A, YARD_B]:
		P.box(g, Vector3(r[1] - r[0], 0.04, r[3] - r[2]), Vector3((r[0] + r[1]) / 2.0, 0.02, (r[2] + r[3]) / 2.0), asph)
	var white := P.mat(Color(0.85, 0.85, 0.8), 0.6)
	var yel := P.mat(Color(0.85, 0.68, 0.15), 0.6)
	var steel := P.metal(Color(0.22, 0.23, 0.25), 0.4)
	var brick := P.tmat(Color(0.48, 0.27, 0.2), "brique", 1.0)
	# trois places de camion (lignes blanches, butées jaunes) et la grande place de la semi
	for k in 4:
		P.box(g, Vector3(0.1, 0.02, 5.4), Vector3(51.35 + k * 2.9, 0.05, 15.9), white)
	for k2 in 3:
		P.box(g, Vector3(1.6, 0.14, 0.22), Vector3(52.8 + k2 * 2.9, 0.08, 18.6), yel)
	for zz in [19.35, 22.05]:
		P.box(g, Vector3(14.6, 0.02, 0.1), Vector3(52.4, 0.05, zz), white)
	var yl := P.label(g, "SEMI", Vector3(46.5, 0.06, 20.7), 64, Color(0.85, 0.85, 0.8))
	yl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	yl.rotation.x = -PI / 2.0
	yl.pixel_size = 0.012
	yl.no_depth_test = false
	# clôture sur la rue : muret de brique et grille, comme le portail de la voie de service
	P.box(g, Vector3(YARD_A[1] - YARD_A[0], 0.5, 0.3), Vector3((YARD_A[0] + YARD_A[1]) / 2.0, 0.25, 12.55), brick)
	for b in int((YARD_A[1] - YARD_A[0]) / 0.3):
		P.box(g, Vector3(0.04, 1.1, 0.04), Vector3(YARD_A[0] + 0.15 + b * 0.3, 1.05, 12.55), steel)
	P.box(g, Vector3(YARD_A[1] - YARD_A[0], 0.05, 0.05), Vector3((YARD_A[0] + YARD_A[1]) / 2.0, 1.6, 12.55), steel)
	# l'enseigne au nom de la distillerie et deux projecteurs sur mâts
	var sg := P.label(g, "AIRE DE CHARGEMENT · %s DISTILLING CO." % semi_maker().to_upper(), Vector3(55.7, 2.05, 12.6), 40, Color(0.95, 0.85, 0.5))
	sg.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sg.pixel_size = 0.0075
	for mp in [Vector3(51.5, 0, 12.9), Vector3(44.5, 0, 22.5)]:
		P.box(g, Vector3(0.14, 6.0, 0.14), mp + Vector3(0, 3.0, 0), steel)
		P.box(g, Vector3(0.5, 0.25, 0.35), mp + Vector3(0.3, 6.0, 0.2), steel)
		P.sphere(g, 0.14, mp + Vector3(0.45, 5.9, 0.3), P.emissive(Color(1.0, 0.9, 0.7), 2.0))
		P.light(g, mp + Vector3(1.5, 5.0, 2.0), 13.0, Color(1.0, 0.9, 0.72), 1.3)
	# la pompe à gasoil de la flotte
	P.box(g, Vector3(0.5, 1.5, 0.4), Vector3(59.6, 0.75, 22.2), P.mat(Color(0.7, 0.12, 0.08), 0.5))
	P.sphere(g, 0.2, Vector3(59.6, 1.7, 22.2), P.emissive(Color(1.0, 0.95, 0.85), 0.8))
	_yard_sig = ""
	yard_parked = null


func brewery_price() -> float:
	return snappedf(25000.0 * era_price_mult(), 500.0)


const BREWERY_DOCK_X := 62.8              # la voie de service, entre la brasserie et le quai du port
const BREWERY_DOCK_Z := 33.5


## la porte de l'entrepôt où les camions s'arrêtent pour décharger
## « arrivée demain à 6h » : ces livraisons-là arrivent au changement de jour, à 6 h du matin
func arrive_txt(j: int, verb := "arrivée") -> String:
	if j <= int(day):
		return "%s aujourd'hui à 6h" % verb
	if j == int(day) + 1:
		return "%s demain à 6h" % verb
	return "%s le jour %d à 6h" % [verb, j]


func wh_stop_x() -> float:
	return WH_X + 0.5


func _route_to_brewery(td: Dictionary) -> void:
	# une fois la brasserie construite, les livraisons de l'entrepôt vont au quai de chargement du hangar
	if brewery and String(td.get("dest", "")) == "entrepot":
		td["stop"] = BREWERY_DOCK_X
		td["dock"] = true


func buy_brewery() -> void:
	if brewery or not warehouse_owned or money < brewery_price():
		return
	money -= brewery_price()
	book("achats", -brewery_price())
	brewery = true
	# déménagement : tout l'équipement de production du sous-sol et de l'entrepôt part dans le hangar
	occupancy["entrepot"] = {}
	var movers: Array = []
	for o in placed:
		if (o["loc"] == "entrepot" or o["loc"] == "cave") and D.PLACEABLES[o["type"]]["locs"].has("entrepot"):
			movers.append(o)
	movers.sort_custom(func(a, b): return a["still"] != null and b["still"] == null)
	var lost := 0.0
	for o in movers:
		var cell := _brewery_free_cell(o)
		if o["loc"] == "cave":
			for c in _cells(o["type"], o["cell"], o["rot"]):
				occupancy["cave"].erase(c)
		if cell.x == -9999:
			# plus de place (improbable) : revendu à moitié prix
			lost += float(D.PLACEABLES[o["type"]]["prix"]) * 0.5
			if is_instance_valid(o["node"]):
				o["node"].queue_free()
			placed.erase(o)
			continue
		var nd: Node3D = o["node"]
		if nd.get_parent() != level0:
			nd.reparent(level0, false)
		o["loc"] = "entrepot"
		o["cell"] = cell
		o["rot"] = 0
		_position_object(o)
		for c2 in _cells(o["type"], cell, 0):
			occupancy["entrepot"][c2] = o["id"]
	money += lost
	# le stock et les distillateurs du sous-sol suivent
	for k in raw["cave"]:
		raw["entrepot"][k] = int(raw["entrepot"].get(k, 0)) + int(raw["cave"][k])
		raw["cave"][k] = 0
	var moved: int = mini(int(staff["cave"]), staff_max("entrepot") - int(staff["entrepot"]))
	staff["entrepot"] = int(staff["entrepot"]) + maxi(0, moved)
	staff["cave"] = int(staff["cave"]) - maxi(0, moved)
	for loc in ["cave", "entrepot"]:
		for w in worker_nodes[loc]:
			if is_instance_valid(w["node"]):
				w["node"].queue_free()
		worker_nodes[loc] = []
	_sync_staff_people()
	_update_staff()
	cart_dest = "entrepot"
	sel_id = -1
	_after_layout_change()
	_build_brewery()
	xp_gain("investissement")
	play_sfx("cash")
	focus_warehouse()
	show_banner("La brasserie Chicago Crown ouvre ses portes : les alambics, les colonnes et tout le stock ont déménagé dans le grand hangar (%d places de stock)." % BREWERY_CAPACITY)
	_refresh_office()


func _brewery_free_cell(o: Dictionary) -> Vector2i:
	# range les appareils en lignes aérées, avec des allées entre eux
	var g: Array = BREWERY_GRID
	var z := int(g[2]) + 1
	while z < int(g[3]) - 1:
		var x := int(g[0]) + 1
		while x < int(g[1]) - 1:
			var c := Vector2i(x, z)
			if can_place(o["type"], "entrepot", c, 0, int(o["id"])):
				return c
			x += 3
		z += 3
	return Vector2i(-9999, -9999)


func _build_brewery() -> void:
	if brewery_node != null and is_instance_valid(brewery_node):
		brewery_node.queue_free()
	brewery_node = null
	if level0 == null or not warehouse_owned:
		return
	var g := Node3D.new()
	g.name = "Brasserie"
	level0.add_child(g)
	brewery_node = g
	var x0 := 14.0
	var x1 := 60.0
	var z0 := 23.0
	var z1 := 44.0
	var cx := (x0 + x1) / 2.0
	var cz := (z0 + z1) / 2.0
	if not brewery:
		# le terrain vague, à vendre
		P.box(g, Vector3(x1 - x0, 0.02, z1 - z0), Vector3(cx, 0.01, cz), P.tmat(Color(0.3, 0.27, 0.21), "terre", 3.0))
		for k in 12:
			P.box(g, Vector3(0.12, 1.5, 0.12), Vector3(x0 + k * 4.0, 0.75, z0), P.mat(Color(0.35, 0.28, 0.2), 0.9))
		P.box(g, Vector3(x1 - x0, 0.06, 0.06), Vector3(cx, 1.2, z0), P.mat(Color(0.3, 0.3, 0.3), 0.6))
		var ls := P.label(g, "TERRAIN INDUSTRIEL À VENDRE\nBRASSERIE · %s" % _usd(brewery_price()), Vector3(cx, 2.4, z0 + 1.0), 34, Color(0.95, 0.9, 0.75))
		ls.pixel_size = 0.009
		_click_area(g, Vector3(cx, 1.0, cz), Vector3(x1 - x0, 2.0, z1 - z0), func(): open_office("batiments"))
		return
	var conc := P.tmat(Color(0.45, 0.52, 0.47), "beton", 3.0)      # béton peint vert d'atelier : on reconnaît la brasserie d'un coup d'œil
	var tin := P.metal(Color(0.55, 0.57, 0.56), 0.55)
	var tin_d := P.metal(Color(0.42, 0.44, 0.44), 0.55)
	var steel := P.metal(Color(0.22, 0.23, 0.25), 0.4)
	var rust := P.mat(Color(0.5, 0.27, 0.15), 0.85)
	var brick := P.tmat(Color(0.48, 0.27, 0.2), "brique", 1.0)
	# dalle de béton, marquages jaunes des allées
	P.box(g, Vector3(x1 - x0, 0.1, z1 - z0), Vector3(cx, 0.03, cz), conc)
	var yellow := P.mat(Color(0.85, 0.7, 0.2), 0.6)
	for lz in [z0 + 1.2, z1 - 1.2]:
		P.box(g, Vector3(x1 - x0 - 2.0, 0.02, 0.12), Vector3(cx, 0.09, lz), yellow)
	# bardage en tôle ondulée : murs hauts au nord et à l'ouest, murets côté caméra (sud et est)
	var nwall := int((x1 - x0) / 0.5)
	for i in nwall:
		P.box(g, Vector3(0.48, 7.0, 0.08), Vector3(x0 + 0.25 + i * 0.5, 3.5, z0), tin if i % 2 == 0 else tin_d)
	var nside := int((z1 - z0) / 0.5)
	for j in nside:
		P.box(g, Vector3(0.08, 7.0, 0.48), Vector3(x0, 3.5, z0 + 0.25 + j * 0.5), tin if j % 2 == 0 else tin_d)
	P.box(g, Vector3(x1 - x0, 1.0, 0.12), Vector3(cx, 0.5, z1), tin_d)
	# muret est, coupé devant la porte de chargement ouverte (face au quai des camions)
	var door_z := BREWERY_DOCK_Z
	var door_w := 4.4
	var za := door_z - door_w / 2.0
	var zb := door_z + door_w / 2.0
	P.box(g, Vector3(0.12, 1.0, za - z0), Vector3(x1, 0.5, (z0 + za) / 2.0), tin_d)
	P.box(g, Vector3(0.12, 1.0, z1 - zb), Vector3(x1, 0.5, (zb + z1) / 2.0), tin_d)
	# l'ossature en acier : poteaux et fermes en treillis (le toit est retiré pour la vue en coupe)
	for k in 8:
		var fx := x0 + 0.5 + k * (x1 - x0 - 1.0) / 7.0
		for pz in [z0 + 0.2, z1 - 0.2]:
			P.box(g, Vector3(0.3, 7.6, 0.3), Vector3(fx, 3.8, pz), steel)
		P.box(g, Vector3(0.25, 0.3, z1 - z0), Vector3(fx, 7.6, cz), steel)
		P.box(g, Vector3(0.2, 0.2, z1 - z0 - 2.0), Vector3(fx, 9.0, cz), steel)
		for d in 6:
			var dz := z0 + 1.5 + d * (z1 - z0 - 3.0) / 5.0
			var diag := P.box(g, Vector3(0.12, 1.6, 0.12), Vector3(fx, 8.3, dz), steel)
			diag.rotation.x = 0.6 if d % 2 == 0 else -0.6
	for pz2 in [z0 + 0.2, cz, z1 - 0.2]:
		P.box(g, Vector3(x1 - x0, 0.25, 0.25), Vector3(cx, 7.6, pz2), steel)
	# lanterneaux (bandes vitrées) au sommet des fermes, lampes industrielles suspendues
	var glass := P.mat(Color(0.7, 0.82, 0.9, 0.25), 0.1)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	P.box(g, Vector3(x1 - x0 - 1.0, 0.05, 3.0), Vector3(cx, 9.1, cz), glass)
	for k2 in 7:
		for lz2 in [z0 + 6.0, z1 - 6.0]:
			var lp := Vector3(x0 + 4.0 + k2 * 6.3, 0, lz2)
			P.box(g, Vector3(0.03, 1.8, 0.03), lp + Vector3(0, 6.6, 0), steel)
			P.cyl(g, 0.55, 0.35, lp + Vector3(0, 5.6, 0), P.metal(Color(0.25, 0.35, 0.3), 0.5), 0.15)
			P.sphere(g, 0.16, lp + Vector3(0, 5.45, 0), P.emissive(Color(1.0, 0.9, 0.7), 2.0))
	for k3 in 4:
		P.light(g, Vector3(x0 + 6.0 + k3 * 11.0, 6.0, cz), 14.0, Color(1.0, 0.9, 0.75), 1.6)
	# l'enseigne sur le mur nord (côté State Street) et le grand nom peint sur le toit-terrasse du bureau
	P.box(g, Vector3(22.0, 1.6, 0.15), Vector3(cx, 6.2, z0 + 0.12), P.mat(Color(0.1, 0.12, 0.18), 0.6))
	var sg := P.label(g, "CHICAGO CROWN · BRASSERIE", Vector3(cx, 6.2, z0 + 0.22), 72, Color(0.95, 0.82, 0.45))
	sg.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sg.pixel_size = 0.01
	shop_neons.append({"label": sg, "col": Color(2.4, 1.9, 0.9), "flick": false})
	# le bureau du contremaître (brique) dans l'angle nord-ouest, une cheminée d'usine, un château d'eau
	P.box(g, Vector3(5.0, 3.2, 4.0), Vector3(x0 + 2.8, 1.6, z0 + 2.3), brick)
	P.box(g, Vector3(3.0, 1.2, 0.06), Vector3(x0 + 2.8, 1.9, z0 + 4.32), window_lit_mat)
	P.box(g, Vector3(5.2, 0.2, 4.2), Vector3(x0 + 2.8, 3.3, z0 + 2.3), P.mat(Color(0.3, 0.2, 0.15), 0.8))
	P.cyl(g, 0.9, 16.0, Vector3(x0 - 2.0, 8.0, z0 + 2.0), brick, 0.7)
	P.cyl(g, 0.8, 0.5, Vector3(x0 - 2.0, 16.1, z0 + 2.0), P.mat(Color(0.2, 0.2, 0.2), 0.7), 0.8)
	_smoke(Vector3(x0 - 2.0, 16.6, z0 + 2.0), g)          # la cheminée de la brasserie fume
	var wt := Vector3(x0 - 3.0, 0, z0 + 6.5)
	for a in 4:
		P.box(g, Vector3(0.2, 9.0, 0.2), wt + Vector3(cos(a * PI / 2.0 + PI / 4.0) * 1.5, 4.5, sin(a * PI / 2.0 + PI / 4.0) * 1.5), steel)
	P.cyl(g, 2.0, 3.2, wt + Vector3(0, 10.6, 0), P.tmat(Color(0.45, 0.33, 0.22), "planche", 1.2))
	P.cyl(g, 2.2, 1.0, wt + Vector3(0, 12.7, 0), rust, 0.1)
	# silos à grain (orge, maïs) contre le mur ouest, quai de chargement et portes à rideau côté est
	for s in 3:
		var sp := Vector3(x0 - 2.2, 0, z0 + 11.5 + s * 3.5)
		P.cyl(g, 1.6, 9.0, sp + Vector3(0, 4.5, 0), tin)
		P.cyl(g, 1.65, 1.2, sp + Vector3(0, 9.6, 0), tin_d, 0.3)
	P.box(g, Vector3(1.2, 1.1, z1 - z0 - 6.0), Vector3(x1 + 0.6, 0.55, cz), P.mat(Color(0.5, 0.48, 0.44), 0.95))
	# la voie de service qui descend de State Street jusqu'au quai
	P.box(g, Vector3(3.2, 0.03, z1 - 10.0), Vector3(BREWERY_DOCK_X, 0.02, (z1 + 10.0) / 2.0), P.tmat(Color(0.2, 0.19, 0.19), "asphalte", 3.0))
	# une porte à rideau fermée plus au nord...
	P.box(g, Vector3(0.1, 3.8, 3.6), Vector3(x1 + 0.08, 2.9, door_z - 6.0), tin_d)
	# ...et la grande porte de chargement, rideau relevé : montants, linteau, tambour enroulé, lumière qui sort
	var yel := P.mat(Color(0.85, 0.68, 0.15), 0.6)
	for pz3 in [za - 0.15, zb + 0.15]:
		P.box(g, Vector3(0.35, 4.6, 0.3), Vector3(x1 + 0.1, 2.3, pz3), steel)
		for st in 5:
			P.box(g, Vector3(0.37, 0.3, 0.32), Vector3(x1 + 0.1, 0.35 + st * 0.6, pz3), yel if st % 2 == 0 else steel)
	P.box(g, Vector3(0.35, 0.4, door_w + 0.6), Vector3(x1 + 0.1, 4.75, door_z), steel)
	var drum := P.cyl(g, 0.38, door_w, Vector3(x1 + 0.35, 4.3, door_z), tin_d)
	drum.rotation.x = PI / 2.0
	for sl in 3:
		P.box(g, Vector3(0.06, 0.16, door_w - 0.1), Vector3(x1 + 0.12, 3.95 - sl * 0.18, door_z), tin if sl % 2 == 0 else tin_d)
	P.box(g, Vector3(0.6, 0.3, 0.5), Vector3(x1 + 0.3, 5.05, door_z), P.mat(Color(0.12, 0.12, 0.13), 0.6))
	P.sphere(g, 0.18, Vector3(x1 + 0.45, 4.95, door_z), P.emissive(Color(1.0, 0.85, 0.55), 2.2))
	P.light(g, Vector3(x1 + 1.6, 3.6, door_z), 8.0, Color(1.0, 0.85, 0.6), 1.2)
	var ql := P.label(g, "QUAI DE CHARGEMENT", Vector3(x1 + 0.3, 5.3, door_z), 26, Color(0.95, 0.85, 0.5))
	ql.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	ql.rotation.y = PI / 2.0
	ql.pixel_size = 0.007
	# l'entrée de la voie de service sur State Street : deux piliers et un portail grand ouvert
	var gate_z := 12.6
	for gx in [BREWERY_DOCK_X - 2.1, BREWERY_DOCK_X + 2.1]:
		P.box(g, Vector3(0.5, 2.4, 0.5), Vector3(gx, 1.2, gate_z), brick)
		P.box(g, Vector3(0.62, 0.18, 0.62), Vector3(gx, 2.48, gate_z), P.mat(Color(0.75, 0.72, 0.65), 0.8))
		var side := -1.0 if gx < BREWERY_DOCK_X else 1.0
		var leaf := Node3D.new()
		leaf.position = Vector3(gx + side * 0.25, 0, gate_z)
		leaf.rotation.y = side * PI * 0.45
		g.add_child(leaf)
		P.box(leaf, Vector3(1.9, 0.06, 0.06), Vector3(-side * 0.95, 1.8, 0), steel)
		P.box(leaf, Vector3(1.9, 0.06, 0.06), Vector3(-side * 0.95, 0.35, 0), steel)
		for b2 in 7:
			P.box(leaf, Vector3(0.04, 1.6, 0.04), Vector3(-side * (0.15 + b2 * 0.27), 1.08, 0), steel)
	# marquage jaune au sol : la voie des camions jusqu'à la porte
	for lx3 in [BREWERY_DOCK_X - 1.5, BREWERY_DOCK_X + 1.5]:
		P.box(g, Vector3(0.12, 0.02, z1 - 13.0), Vector3(lx3, 0.04, (z1 + 13.0) / 2.0), yellow)
	# caisses, fûts, sacs de grain le long des murs
	var wood := P.mat(Color(0.45, 0.33, 0.2), 0.85)
	for k4 in 6:
		P.box(g, Vector3(1.0, 1.0, 1.0), Vector3(x0 + 7.0 + k4 * 1.1, 0.55, z0 + 1.0), wood)
	for k5 in 5:
		P.cyl(g, 0.4, 1.0, Vector3(x1 - 1.0, 0.55, z0 + 2.0 + k5 * 0.9), P.mat(Color(0.35, 0.2, 0.1), 0.8))
	_click_area(g, Vector3(cx, 1.5, z0 + 1.5), Vector3(x1 - x0, 3.0, 2.0), func(): open_office("production"))
	if truck_yard:
		_build_truck_yard(g)
		_yard_refresh(true)


const PARKING_EXT_PRICE := 3500.0
var parking_ext := false              # le parking agrandi sur les arrière-cours voisines


func buy_parking_ext() -> void:
	if not parking or parking_ext or money < PARKING_EXT_PRICE:
		return
	money -= PARKING_EXT_PRICE
	book("achats", -PARKING_EXT_PRICE)
	parking_ext = true
	reputation = minf(1.5, float(reputation) * 1.04)
	xp_gain("investissement")
	_build_backlots()
	play_sfx("horn", -6.0)
	show_banner("Les arrière-cours voisines sont rachetées et goudronnées : le parking de Joe's double de taille (+6 % de fréquentation).")
	_refresh_office()


func _office_parking(box: VBoxContainer) -> void:
	if parking:
		box.add_child(_lbl("Parking de Joe's : ouvert (+10 % de fréquentation et de popularité).", 15))
		if parking_ext:
			box.add_child(_lbl("Parking agrandi sur les arrière-cours voisines (+6 %).", 14))
		else:
			var eb := _btn("Agrandir le parking sur les arrière-cours voisines · %s" % _usd(PARKING_EXT_PRICE), buy_parking_ext, 15)
			eb.disabled = money < PARKING_EXT_PRICE
			box.add_child(eb)
	else:
		var pb := _btn("Aménager un parking derrière le bar · %s" % _usd(D.PARKING_PRICE), buy_parking, 16)
		pb.disabled = money < D.PARKING_PRICE
		box.add_child(pb)
		box.add_child(_wrap("Les clients motorisés viennent de tout le quartier : +10 % de fréquentation et de popularité.", 12, MUTED))


func _office_salon_ups(box: VBoxContainer) -> void:
	if annex_level >= 2:
		box.add_child(_lbl("Le Salon Rouge — améliorations", 16, GOLD))
		for id in D.SALON_UPGRADES:
			var uid: String = id
			var ud: Dictionary = D.SALON_UPGRADES[id]
			if salon_up.has(id):
				box.add_child(_lbl("✓ %s — %s" % [ud["nom"], ud["info"]], 13, Color(0.55, 0.9, 0.5)))
			else:
				var ub := _btn("%s · %s" % [ud["nom"], _usd(float(ud["prix"]))], func(): buy_salon_up(uid), 14)
				ub.disabled = money < float(ud["prix"])
				box.add_child(ub)
				box.add_child(_wrap(ud["info"], 12, MUTED))


# ================================================================== AGRANDISSEMENTS (salle et sous-sol)

func loc_grid(loc: String) -> Array:
	var g: Array = D.LOC_GRID[loc].duplicate()
	if ((loc == "bar" or loc == "etage") and bar_ext) or (loc == "cave" and cave_ext):
		g[0] = -12
	if loc == "entrepot" and wh_ext:
		g[2] = -21
	if loc == "entrepot" and brewery:
		g = BREWERY_GRID.duplicate()                  # l'entrepôt de production a déménagé dans la brasserie
	return g


func _build_extensions() -> void:
	for n in [neighbor_node, bar_ext_node, cave_ext_node]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	neighbor_node = null
	bar_ext_node = null
	cave_ext_node = null
	bar_left_wall.visible = not bar_ext
	cave_left_wall.visible = not cave_ext
	if not bar_ext:
		# la mercerie voisine, que l'on peut racheter pour agrandir la salle
		neighbor_node = Node3D.new()
		level0.add_child(neighbor_node)
		var n := neighbor_node
		P.box(n, Vector3(5.6, 4.4, 10), Vector3(-9.4, 2.2, -6.2), P.tmat(Color(0.55, 0.45, 0.36), "brique"))
		P.box(n, Vector3(5.9, 0.3, 10.3), Vector3(-9.4, 4.5, -6.2), P.mat(Color(0.3, 0.24, 0.2)))
		P.box(n, Vector3(3.6, 1.5, 0.06), Vector3(-9.6, 1.0, -1.17), window_dark_mat)
		P.box(n, Vector3(0.9, 2.1, 0.06), Vector3(-7.2, 1.05, -1.17), P.mat(Color(0.25, 0.15, 0.08)))
		_awning(Vector3(-9.4, 1.95, -1.2), 5.0)
		var l := P.label(n, "MERCERIE KLEIN\nÀ VENDRE · %s" % _usd(D.BAR_EXT_PRICE), Vector3(-9.4, 3.4, -1.0), 34, Color(0.95, 0.9, 0.75))
		l.pixel_size = 0.008
		_click_area(n, Vector3(-9.4, 2.0, -1.5), Vector3(5.4, 3.5, 1.0), func(): open_office("batiments"))
	else:
		bar_ext_node = Node3D.new()
		level0.add_child(bar_ext_node)
		var b := bar_ext_node
		var wall := P.tmat(Color(0.62, 0.33, 0.25), "brique")
		var low := P.tmat(Color(0.45, 0.24, 0.18), "brique")
		var ext_floor := P.box(b, Vector3(6, 0.1, 12), Vector3(-9, 0.05, -7), P.tmat(Color(0.5, 0.32, 0.18), "planche", 1.6, 0.55))
		var ext_w1 := P.box(b, Vector3(6, 4, 0.3), Vector3(-9, 2, -13), wall)
		var ext_w2 := P.box(b, Vector3(0.3, 4, 12), Vector3(-12, 2, -7), wall)
		if deco_nodes.has("murs"):
			deco_nodes["murs"].append(ext_w1)
			deco_nodes["murs"].append(ext_w2)
			deco_nodes["sol"].append(ext_floor)
			_apply_decor()
		P.box(b, Vector3(6, 0.6, 0.3), Vector3(-9, 0.3, -1), low)
		for pz in [-12.6, -7.0, -1.4]:
			P.box(b, Vector3(0.4, 3.6, 0.4), Vector3(-6, 1.8, pz), low)
		P.box(b, Vector3(0.45, 0.4, 12), Vector3(-6, 3.6, -7), P.tmat(Color(0.35, 0.22, 0.12), "planche", 1.0))
		for lp in [Vector3(-9, 3.2, -4), Vector3(-9, 3.2, -10)]:
			P.light(b, lp, 6.5, Color(1.0, 0.7, 0.4), 1.2)
			P.cyl(b, 0.25, 0.15, lp + Vector3(0, 0.2, 0), P.emissive(Color(1, 0.75, 0.4), 2.0))
		# grands miroirs et banquette murale
		P.box(b, Vector3(0.05, 1.4, 3.0), Vector3(-11.83, 2.2, -7), P.metal(Color(0.75, 0.78, 0.8), 0.05))
		P.box(b, Vector3(0.05, 1.4, 3.0), Vector3(-11.83, 2.2, -3.2), P.metal(Color(0.75, 0.78, 0.8), 0.05))
	if cave_ext:
		cave_ext_node = Node3D.new()
		level1.add_child(cave_ext_node)
		var c := cave_ext_node
		var y := D.BASE_Y
		var stone := P.tmat(Color(0.45, 0.43, 0.4), "pierre", 2.0)
		var stone_low := P.tmat(Color(0.36, 0.34, 0.32), "pierre", 2.0)
		P.box(c, Vector3(6.2, 0.2, 12.4), Vector3(-9.1, y - 0.1, -7), P.tmat(Color(0.3, 0.29, 0.28), "dalle", 2.0, 0.95))
		P.box(c, Vector3(6.2, 3.6, 0.4), Vector3(-9.1, y + 1.8, -13.2), stone)
		P.box(c, Vector3(0.4, 3.6, 12.4), Vector3(-12.2, y + 1.8, -7), stone)
		P.box(c, Vector3(6.2, 0.5, 0.4), Vector3(-9.1, y + 0.25, -0.8), stone_low)
		for pz2 in [-11.0, -7.0, -3.0]:
			P.box(c, Vector3(0.5, 3.6, 0.5), Vector3(-6.2, y + 1.8, pz2), P.mat(Color(0.4, 0.38, 0.35)))
			P.box(c, Vector3(6.0, 0.25, 0.3), Vector3(-9.1, y + 3.5, pz2), P.mat(Color(0.3, 0.2, 0.12)))
		P.light(c, Vector3(-9, y + 2.8, -7), 8.0, Color(1.0, 0.75, 0.45), 1.5)
		P.label(c, "CAVE VOÛTÉE", Vector3(-9, y + 3.0, -10), 40, Color(1, 0.85, 0.5))
		for i in 4:
			P.cyl(c, 0.4, 0.9, Vector3(-11.4, y + 0.45, -12.2 + i * 0.95), P.tmat(Color(0.42, 0.3, 0.2), "planche", 1.0))


# ------------------------------------------------------------------ le premier étage

func etage_tables() -> Array:
	# avec la mercerie rachetée, l'étage s'étend aussi au-dessus d'elle : trois tables de plus
	var tl: Array = ETAGE_TABLES.duplicate()
	if bar_ext:
		tl.append_array([Vector2(-9.0, -2.6), Vector2(-9.0, 0.9), Vector2(-9.0, 4.2)])
	return tl


func etage_price() -> float:
	return snappedf(900.0 * era_price_mult(), 10.0)


func buy_etage() -> void:
	if etage or money < etage_price():
		return
	money -= etage_price()
	book("achats", -etage_price())
	etage = true
	xp_gain("investissement")
	_build_etage()
	_rebuild_seats()
	_update_prestige()
	if ui.has("lvl_up"):
		ui["lvl_up"].visible = true
	show_etage()
	show_banner("Joe's a maintenant un étage : 24 places de plus, et un comptoir rien que pour lui. On y monte par l'escalier extérieur.")
	_refresh_office()


func show_etage() -> void:
	if not etage:
		return
	set_level(0)
	etage_view = true
	if etage_node != null:
		etage_node.visible = true
	if etage_objs != null:
		etage_objs.visible = true
	_refresh_build_panel()
	cam_target_y = ETAGE_Y
	cam_pivot.position.x = 0.0
	cam_pivot.position.z = -6.0
	if ui.has("lvl0"):
		ui["lvl0"].button_pressed = false
	show_banner("Premier étage de Joe's")


func _etage_parent() -> Node3D:
	if etage_objs == null or not is_instance_valid(etage_objs):
		etage_objs = Node3D.new()
		level0.add_child(etage_objs)
		etage_objs.visible = etage_view
	return etage_objs


func _etage_up_path() -> Array:
	return [Vector3(ETAGE_STAIR_X, 0, 0.3), Vector3(ETAGE_STAIR_X, ETAGE_Y, -5.6), Vector3(5.2, ETAGE_Y, -5.6)]


func _etage_down_path() -> Array:
	return [Vector3(5.2, ETAGE_Y, -5.6), Vector3(ETAGE_STAIR_X, ETAGE_Y, -5.6), Vector3(ETAGE_STAIR_X, 0, 0.3)]


func _etage_visibility() -> void:
	# les clients de l'étage ne se voient que quand on regarde l'étage (sinon ils flotteraient au-dessus du bar)
	if not etage:
		return
	for p in people:
		if is_instance_valid(p):
			var up: bool = p.position.y > 2.6
			p.visible = etage_view if up else true
	if not etage_view and cam_target_y > 0.0 and view_level == 0:
		cam_target_y = 0.0


func _build_etage() -> void:
	for n in [etage_node, etage_stairs]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	etage_node = null
	etage_stairs = null
	if ui.has("lvl_up"):
		ui["lvl_up"].visible = etage
	if bureau_node != null:
		# le bureau du sous-sol déménage à l'étage : on le cache et on désactive son clic
		bureau_node.visible = not etage
		for ar in bureau_node.get_children():
			if ar is Area3D:
				ar.collision_layer = 0 if etage else 1
		if etage:
			_build_casino()
	if not etage:
		return
	var brick := P.tmat(Color(0.62, 0.33, 0.25), "brique")
	var low := P.tmat(Color(0.45, 0.24, 0.18), "brique")
	var wood := P.mat(Color(0.3, 0.17, 0.08), 0.5)
	var iron := P.metal(Color(0.12, 0.12, 0.13), 0.5)
	# l'escalier extérieur en fer, le long du mur de droite (toujours visible)
	etage_stairs = Node3D.new()
	level0.add_child(etage_stairs)
	var steps := 14
	for i in steps:
		var z := 0.0 - i * (5.6 / steps)
		var y := (i + 1) * (ETAGE_Y / steps)
		P.box(etage_stairs, Vector3(1.0, 0.06, 0.38), Vector3(ETAGE_STAIR_X, y - 0.03, z - 0.2), iron)
		P.box(etage_stairs, Vector3(0.04, 0.9, 0.04), Vector3(ETAGE_STAIR_X + 0.5, y + 0.45, z - 0.2), iron)
	var rail := P.box(etage_stairs, Vector3(0.05, 0.05, 7.1), Vector3(ETAGE_STAIR_X + 0.5, ETAGE_Y / 2.0 + 0.9, -2.8), iron)
	rail.rotation.x = atan2(ETAGE_Y, 5.6)
	for sz in [0.0, -2.8, -5.6]:
		P.box(etage_stairs, Vector3(0.1, ETAGE_Y * (1.0 - sz / -5.6) + 0.1 if sz > -5.5 else ETAGE_Y, 0.1), Vector3(ETAGE_STAIR_X - 0.45, (ETAGE_Y * (-sz / 5.6)) / 2.0, sz), iron)
	P.box(etage_stairs, Vector3(1.3, 0.08, 1.2), Vector3(ETAGE_STAIR_X, ETAGE_Y - 0.04, -6.1), iron)
	P.box(etage_stairs, Vector3(0.1, ETAGE_Y, 0.1), Vector3(ETAGE_STAIR_X + 0.6, ETAGE_Y / 2.0, -6.6), iron)
	# la salle du premier (visible seulement quand on y monte)
	var e := Node3D.new()
	e.position = Vector3(0, ETAGE_Y, -7.0)
	e.visible = etage_view
	level0.add_child(e)
	etage_node = e
	var xl := -12.0 if bar_ext else -6.0          # bord gauche : au-dessus de la mercerie si elle est rachetée
	var wd := 6.0 - xl
	var cx := (6.0 + xl) / 2.0
	P.box(e, Vector3(wd + 0.2, 0.25, 12.2), Vector3(cx, -0.12, 0), P.mat(Color(0.2, 0.12, 0.07)))
	P.box(e, Vector3(wd, 0.06, 12), Vector3(cx, 0.03, 0), P.tmat(Color(0.48, 0.3, 0.16), "planche", 1.6, 0.55))
	P.box(e, Vector3(wd, 3.4, 0.3), Vector3(cx, 1.7, -6.0), brick)
	P.box(e, Vector3(0.3, 3.4, 12), Vector3(xl, 1.7, 0), brick)
	if bar_ext:
		P.box(e, Vector3(6.0, 0.6, 0.3), Vector3(-9.0, 0.3, 6.0), low)
		for wx2 in [-10.5, -7.5]:
			P.box(e, Vector3(1.2, 1.5, 0.06), Vector3(wx2, 1.9, -5.83), P.emissive(Color(0.95, 0.8, 0.5), 0.6))
		P.light(e, Vector3(-9.0, 2.9, 0.5), 7.0, Color(1.0, 0.7, 0.4), 1.4)
		P.cyl(e, 0.25, 0.15, Vector3(-9.0, 3.1, 0.5), P.emissive(Color(1, 0.75, 0.4), 2.0))
		# une banquette contre le mur du fond, au-dessus de la mercerie
		P.box(e, Vector3(3.4, 0.45, 0.6), Vector3(-9.0, 0.3, -5.4), P.mat(Color(0.5, 0.1, 0.08), 0.7))
		P.box(e, Vector3(3.4, 0.6, 0.18), Vector3(-9.0, 0.7, -5.75), P.mat(Color(0.5, 0.1, 0.08), 0.7))
	# mur de droite bas, percé d'une vraie porte au palier de l'escalier extérieur
	P.box(e, Vector3(0.3, 0.6, 6.9), Vector3(6.0, 0.3, -2.55), low)
	P.box(e, Vector3(0.3, 0.6, 4.1), Vector3(6.0, 0.3, 3.95), low)
	for dz in [0.85, 1.95]:
		P.box(e, Vector3(0.4, 2.6, 0.25), Vector3(6.0, 1.3, dz), brick)
	P.box(e, Vector3(0.4, 0.4, 1.35), Vector3(6.0, 2.8, 1.4), brick)
	var leaf := P.box(e, Vector3(0.06, 2.2, 0.85), Vector3(6.35, 1.1, 1.8), P.mat(Color(0.35, 0.18, 0.08), 0.5))
	leaf.rotation.y = -1.2
	P.sphere(e, 0.04, Vector3(6.6, 1.1, 1.55), P.metal(Color(0.85, 0.7, 0.3), 0.2))
	P.box(e, Vector3(0.2, 0.14, 0.5), Vector3(6.1, 3.15, 1.4), P.emissive(Color(1.0, 0.8, 0.45), 2.0))
	P.light(e, Vector3(6.6, 2.9, 1.4), 4.0, Color(1.0, 0.8, 0.5), 1.2)
	var dl := P.label(e, "JOE'S · 1er", Vector3(6.25, 2.6, 1.4), 30, Color(1.0, 0.85, 0.5))
	dl.rotation.y = PI / 2.0
	dl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	P.box(e, Vector3(12, 0.6, 0.3), Vector3(0, 0.3, 6.0), low)
	for wx in [-4.0, -1.0, 2.0, 5.0]:
		P.box(e, Vector3(1.2, 1.5, 0.06), Vector3(wx, 1.9, -5.83), P.emissive(Color(0.95, 0.8, 0.5), 0.6))
	# comptoir du premier, étagères, un barman
	P.box(e, Vector3(4.0, 1.1, 0.8), Vector3(-3.4, 0.55, -4.4), wood)
	P.box(e, Vector3(4.1, 0.08, 0.9), Vector3(-3.4, 1.12, -4.4), P.mat(Color(0.15, 0.1, 0.05), 0.3))
	for s in 2:
		P.box(e, Vector3(4.0, 0.05, 0.35), Vector3(-3.4, 1.7 + s * 0.6, -5.75), wood)
		for b in 10:
			P.cyl(e, 0.06, 0.3, Vector3(-5.2 + b * 0.4, 1.88 + s * 0.6, -5.75), P.emissive([Color(0.6, 0.35, 0.1), Color(0.2, 0.45, 0.2), Color(0.75, 0.75, 0.7)][b % 3], 0.35))
	var bm = PERSON.new()
	e.add_child(bm)
	bm.setup(self, "barman", Color(0.92, 0.9, 0.85), Color(0.1, 0.1, 0.1), "none")
	bm.state = "idle"
	bm.position = Vector3(-3.4, 0.06, -5.1)
	# tables rondes et chaises
	for tp in etage_tables():
		P.cyl(e, 0.55, 0.06, Vector3(tp.x, 0.78, tp.y), wood)
		P.cyl(e, 0.07, 0.76, Vector3(tp.x, 0.38, tp.y), wood)
		P.box(e, Vector3(0.12, 0.14, 0.12), Vector3(tp.x, 0.88, tp.y), P.emissive(Color(1.0, 0.8, 0.45), 1.5))
		for off in [Vector2(-0.75, 0), Vector2(0.75, 0), Vector2(0, -0.75), Vector2(0, 0.75)]:
			P.box(e, Vector3(0.4, 0.06, 0.4), Vector3(tp.x + off.x, 0.45, tp.y + off.y), P.mat(Color(0.5, 0.1, 0.08), 0.6))
			P.cyl(e, 0.03, 0.45, Vector3(tp.x + off.x, 0.22, tp.y + off.y), wood)
	# lumières et plantes
	for lp in [Vector3(-2.5, 2.9, -1.0), Vector3(2.5, 2.9, 2.0)]:
		P.light(e, lp, 7.0, Color(1.0, 0.7, 0.4), 1.4)
		P.cyl(e, 0.25, 0.15, lp + Vector3(0, 0.2, 0), P.emissive(Color(1, 0.75, 0.4), 2.0))
	for pp in [Vector3(-5.4, 0, 5.3), Vector3(5.3, 0, 5.3)]:
		P.cyl(e, 0.2, 0.4, pp + Vector3(0, 0.2, 0), P.mat(Color(0.7, 0.65, 0.58)))
		P.sphere(e, 0.38, pp + Vector3(0, 0.7, 0), P.mat(Color(0.15, 0.35, 0.15), 0.9))
	var sg := P.label(e, "AU PREMIER", Vector3(-2.0, 3.0, -5.8), 60, Color(1.0, 0.8, 0.45))
	sg.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_boss_office(e)


func _boss_office(e: Node3D) -> void:
	# le bureau du patron : une pièce à part, à l'arrière droit de l'étage, très luxueuse
	var o := Node3D.new()
	o.position = Vector3(3.6, 0, -4.2)
	e.add_child(o)
	var panel := P.tmat(Color(0.3, 0.14, 0.07), "planche", 0.8, 0.3)
	var gold := P.metal(Color(0.9, 0.72, 0.3), 0.2)
	var leather := P.mat(Color(0.35, 0.12, 0.06), 0.45)
	var green := P.mat(Color(0.1, 0.3, 0.18), 0.6)
	# moquette verte à liseré doré, lambris d'acajou, cloison vitrée côté salle
	P.box(o, Vector3(4.6, 0.03, 3.6), Vector3(0, 0.08, 0), P.tmat(Color(0.35, 0.18, 0.08), "planche", 1.2, 0.35))
	# tapis persan : fond rouge profond, bordures crème et bleu nuit, médaillon central, franges
	var rug := Node3D.new()
	rug.position = Vector3(0.2, 0.1, -0.2)
	o.add_child(rug)
	P.box(rug, Vector3(3.4, 0.02, 2.4), Vector3(0, 0, 0), P.mat(Color(0.12, 0.13, 0.3), 0.95))
	P.box(rug, Vector3(3.2, 0.022, 2.2), Vector3(0, 0, 0), P.mat(Color(0.85, 0.75, 0.55), 0.95))
	P.box(rug, Vector3(3.0, 0.024, 2.0), Vector3(0, 0, 0), P.mat(Color(0.5, 0.06, 0.07), 0.95))
	P.box(rug, Vector3(2.7, 0.026, 1.7), Vector3(0, 0, 0), P.mat(Color(0.6, 0.1, 0.08), 0.95))
	var med := P.box(rug, Vector3(0.9, 0.03, 0.9), Vector3(0, 0, 0), P.mat(Color(0.12, 0.13, 0.3), 0.95))
	med.rotation.y = PI / 4.0
	var med2 := P.box(rug, Vector3(0.6, 0.032, 0.6), Vector3(0, 0, 0), P.mat(Color(0.85, 0.7, 0.35), 0.95))
	med2.rotation.y = PI / 4.0
	P.box(rug, Vector3(0.25, 0.034, 0.25), Vector3(0, 0, 0), P.mat(Color(0.5, 0.06, 0.07), 0.95))
	for cx in [-1.15, 1.15]:
		for cz in [-0.65, 0.65]:
			var cn := P.box(rug, Vector3(0.3, 0.03, 0.3), Vector3(cx, 0, cz), P.mat(Color(0.12, 0.13, 0.3), 0.95))
			cn.rotation.y = PI / 4.0
	for fx in [-1.72, 1.72]:
		for fi in 12:
			P.box(rug, Vector3(0.08, 0.01, 0.03), Vector3(fx, 0, -1.1 + fi * 0.2), P.mat(Color(0.92, 0.88, 0.78), 0.9))
	P.box(o, Vector3(0.15, 3.3, 3.6), Vector3(-2.3, 1.65, 0), panel)
	P.box(o, Vector3(4.6, 1.0, 0.12), Vector3(0, 0.5, 1.8), panel)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.85, 0.9, 1.0, 0.15)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	P.box(o, Vector3(4.6, 2.0, 0.04), Vector3(0, 2.0, 1.8), glass)
	P.box(o, Vector3(4.6, 0.08, 0.16), Vector3(0, 3.0, 1.8), gold)
	P.box(o, Vector3(4.6, 0.06, 0.14), Vector3(0, 1.02, 1.8), gold)
	var lt := P.label(o, "PRIVÉ — LE PATRON", Vector3(0, 2.75, 1.86), 30, Color(1.0, 0.85, 0.5))
	lt.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	# bureau massif, fauteuil de cuir, lampe banquier, téléphone, liasses
	P.box(o, Vector3(2.0, 0.08, 1.0), Vector3(0.2, 0.86, -0.6), P.mat(Color(0.22, 0.09, 0.04), 0.25))
	for dx in [-0.75, 0.75]:
		P.box(o, Vector3(0.45, 0.78, 0.9), Vector3(0.2 + dx, 0.45, -0.6), panel)
	P.box(o, Vector3(1.3, 0.02, 0.6), Vector3(0.2, 0.91, -0.6), green)
	P.cyl(o, 0.03, 0.3, Vector3(-0.5, 1.05, -0.75), gold)
	P.box(o, Vector3(0.35, 0.1, 0.16), Vector3(-0.5, 1.22, -0.75), P.emissive(Color(0.3, 0.9, 0.4), 1.4))
	P.box(o, Vector3(0.22, 0.12, 0.18), Vector3(0.9, 0.98, -0.8), P.mat(Color(0.05, 0.05, 0.05), 0.2))
	for i in 3:
		P.box(o, Vector3(0.28, 0.06, 0.14), Vector3(0.3 + i * 0.05, 0.95 + i * 0.06, -0.45), P.mat(Color(0.3, 0.5, 0.25), 0.8))
	P.box(o, Vector3(0.8, 0.5, 0.7), Vector3(0.2, 0.35, -1.45), leather)
	P.box(o, Vector3(0.8, 1.0, 0.18), Vector3(0.2, 0.9, -1.75), leather)
	# deux fauteuils clubs pour les visiteurs
	for vx in [-0.5, 0.9]:
		P.box(o, Vector3(0.7, 0.4, 0.7), Vector3(vx, 0.3, 0.5), leather)
		P.box(o, Vector3(0.7, 0.55, 0.15), Vector3(vx, 0.65, 0.82), leather)
	# bibliothèque, coffre-fort, globe-bar, portrait, plante
	P.box(o, Vector3(0.4, 2.6, 2.0), Vector3(-2.0, 1.4, -0.6), panel)
	for sh in 4:
		for bk in 7:
			P.box(o, Vector3(0.25, 0.4, 0.12), Vector3(-1.85, 0.5 + sh * 0.6, -1.4 + bk * 0.26), P.mat([Color(0.5, 0.1, 0.08), Color(0.15, 0.25, 0.4), Color(0.2, 0.35, 0.15), Color(0.6, 0.5, 0.3)][(bk + sh) % 4], 0.8))
	P.box(o, Vector3(0.9, 1.1, 0.8), Vector3(1.8, 0.6, -1.3), P.metal(Color(0.22, 0.24, 0.28), 0.35))
	var dial := P.cyl(o, 0.13, 0.04, Vector3(1.8, 0.7, -0.88), gold)
	dial.rotation_degrees = Vector3(90, 0, 0)
	P.sphere(o, 0.32, Vector3(1.6, 0.85, 0.9), P.mat(Color(0.65, 0.5, 0.3), 0.5))
	P.cyl(o, 0.05, 0.5, Vector3(1.6, 0.3, 0.9), gold)
	P.box(o, Vector3(1.2, 0.9, 0.05), Vector3(0.2, 2.1, -1.74), gold)
	P.box(o, Vector3(1.05, 0.75, 0.06), Vector3(0.2, 2.1, -1.72), P.mat(Color(0.3, 0.22, 0.15), 0.7))
	P.cyl(o, 0.2, 0.4, Vector3(-1.6, 0.2, 1.3), P.mat(Color(0.75, 0.7, 0.62)))
	P.sphere(o, 0.35, Vector3(-1.6, 0.7, 1.3), P.mat(Color(0.15, 0.35, 0.15), 0.9))
	# lustre de cristal
	P.cyl(o, 0.02, 0.5, Vector3(0.2, 2.9, -0.3), gold)
	P.sphere(o, 0.22, Vector3(0.2, 2.6, -0.3), P.emissive(Color(1.0, 0.9, 0.7), 3.0))
	for k in 8:
		var a := k * TAU / 8.0
		P.sphere(o, 0.05, Vector3(0.2 + cos(a) * 0.35, 2.55, -0.3 + sin(a) * 0.35), P.emissive(Color(1.0, 0.95, 0.85), 3.5))
	P.light(o, Vector3(0.2, 2.5, -0.3), 6.0, Color(1.0, 0.85, 0.6), 2.0)
	_click_area(o, Vector3(0.2, 0.9, -0.5), Vector3(4.0, 1.8, 3.0), func(): open_office("catalogue"))


func buy_bar_ext() -> void:
	if bar_ext or money < D.BAR_EXT_PRICE:
		return
	money -= D.BAR_EXT_PRICE
	bar_ext = true
	build_backstage()
	xp_gain("investissement")
	_build_extensions()
	_build_stage()
	if etage:
		_build_etage()
		_rebuild_seats()
	_update_prestige()
	set_level(0)
	cam_pivot.position = Vector3(-4, 0, -6)
	show_banner("La mercerie voisine est à toi : Joe's s'agrandit ! Installe de nouvelles tables en mode construction (B).")
	_refresh_office()


func buy_cave_ext() -> void:
	if cave_ext or not bar_ext or money < D.CAVE_EXT_PRICE:
		return
	money -= D.CAVE_EXT_PRICE
	cave_ext = true
	xp_gain("investissement")
	_build_extensions()
	storage_dirty = true
	set_level(1)
	cam_pivot.position.x = -4.0
	show_banner("Une cave voûtée est creusée sous l'ancienne mercerie : plus de place pour les alambics et +%d places de réserve." % D.CAVE_EXT_CAPACITY)
	_refresh_office()


# ================================================================== DÉCORATION DE JOE'S

func decor_val(key: String, def := 1.0) -> float:
	var v := def
	for cat in decor:
		var od: Dictionary = D.DECOR[cat]["options"].get(decor[cat], {})
		if od.has(key):
			v = v * float(od[key]) if def == 1.0 else v + float(od[key])
	return v


func decor_mult(ct: String) -> float:
	return decor_val(ct)


func decor_prestige() -> int:
	var p := 0
	for cat in decor:
		p += int(D.DECOR[cat]["options"].get(decor[cat], {}).get("prestige", 0))
	return p


func buy_decor(cat: String, id: String) -> void:
	var key := cat + ":" + id
	var price := float(D.DECOR[cat]["options"][id]["prix"])
	if price > 0.0 and not decor_owned.has(key):
		if money < price:
			show_banner("Pas assez d'argent pour cette décoration.")
			return
		money -= price
		decor_owned.append(key)
		xp_gain("investissement", 0.5)
	decor[cat] = id
	_apply_decor()
	_update_prestige()
	show_banner("Nouvelle décoration : %s." % D.DECOR[cat]["options"][id]["nom"])
	_refresh_office()


func _decor_mats() -> Dictionary:
	var mats := {}
	match String(decor["murs"]):
		"papier":
			mats["murs"] = P.tmat(Color(0.55, 0.48, 0.3), "papier", 1.2)
		"lambris":
			mats["murs"] = P.tmat(Color(0.42, 0.2, 0.12), "planche", 0.8, 0.45)
		"velours":
			mats["murs"] = P.tmat(Color(0.5, 0.06, 0.08), "terre", 2.0, 0.95)
		_:
			mats["murs"] = reno.base_mat("murs") if reno != null and reno.base_mat("murs") != null else P.tmat(Color(0.62, 0.33, 0.25), "brique")
	match String(decor["sol"]):
		"damier":
			mats["sol"] = P.tmat(Color(1, 1, 1), "damier", 1.2, 0.3)
		"tapis":
			mats["sol"] = P.tmat(Color(0.5, 0.08, 0.1), "terre", 1.0, 0.95)
		_:
			mats["sol"] = reno.base_mat("sol") if reno != null and reno.base_mat("sol") != null else P.tmat(Color(0.5, 0.32, 0.18), "planche", 1.6, 0.55)
	match String(decor["comptoir"]):
		"acajou":
			mats["comptoir"] = [P.tmat(Color(0.4, 0.14, 0.08), "planche", 0.8, 0.35), P.metal(Color(0.85, 0.68, 0.3), 0.2)]
		"zinc":
			mats["comptoir"] = [P.mat(Color(0.25, 0.18, 0.12), 0.6), P.metal(Color(0.7, 0.72, 0.74), 0.25)]
		_:
			mats["comptoir"] = reno.base_mat("comptoir") if reno != null and reno.base_mat("comptoir") != null else [P.mat(Color(0.3, 0.17, 0.08), 0.5), P.mat(Color(0.15, 0.1, 0.05), 0.3)]
	return mats


func _apply_decor() -> void:
	if deco_nodes.is_empty():
		return
	var mats := _decor_mats()
	for n in deco_nodes["murs"]:
		if is_instance_valid(n):
			n.material_override = mats["murs"]
	for n2 in deco_nodes["sol"]:
		if is_instance_valid(n2):
			n2.material_override = mats["sol"]
	var cm: Array = mats["comptoir"]
	deco_nodes["comptoir"][0].material_override = cm[0]
	deco_nodes["comptoir"][1].material_override = cm[1]
	# éclairage
	var lcol := Color(1.0, 0.7, 0.4)
	var energy := 1.4
	match String(decor["eclairage"]):
		"lustres":
			lcol = Color(1.0, 0.85, 0.65)
			energy = 1.8
		"neons":
			lcol = Color(0.45, 0.6, 1.0)
			energy = 1.5
		"lanternes":
			lcol = Color(1.0, 0.55, 0.3)
			energy = 0.9
	for l in bar_lights:
		if l is OmniLight3D:
			l.light_color = lcol
			l.light_energy = energy
		elif l is MeshInstance3D:
			l.visible = decor["eclairage"] == "ampoules"
	if decor_extra != null and is_instance_valid(decor_extra):
		decor_extra.queue_free()
	decor_extra = Node3D.new()
	level0.add_child(decor_extra)
	match String(decor["eclairage"]):
		"lustres":
			for lp in [Vector3(-2, 3.4, -8.5), Vector3(2.5, 3.4, -5)]:
				P.cyl(decor_extra, 0.02, 0.6, lp + Vector3(0, 0.3, 0), P.metal(Color(0.8, 0.65, 0.3)))
				for k in 8:
					var a := k * TAU / 8.0
					P.sphere(decor_extra, 0.06, lp + Vector3(cos(a) * 0.35, -0.1, sin(a) * 0.35), P.emissive(Color(1, 0.95, 0.85), 2.5))
					P.cyl(decor_extra, 0.012, 0.25, lp + Vector3(cos(a) * 0.35, -0.3, sin(a) * 0.35), P.mat(Color(0.85, 0.9, 1.0, 0.6), 0.05))
				P.cyl(decor_extra, 0.38, 0.05, lp, P.metal(Color(0.8, 0.65, 0.3)))
		"neons":
			for z in [-12.75]:
				P.box(decor_extra, Vector3(10, 0.06, 0.06), Vector3(0, 3.6, z), P.emissive(Color(0.3, 0.5, 1.0), 4.0))
			P.box(decor_extra, Vector3(0.06, 0.06, 11), Vector3(-5.75, 3.6, -7), P.emissive(Color(0.3, 0.5, 1.0), 4.0))
		"lanternes":
			for lp2 in [Vector3(-4, 2.6, -12.7), Vector3(0, 2.6, -12.7), Vector3(4, 2.6, -12.7), Vector3(-5.8, 2.6, -6), Vector3(-5.8, 2.6, -3)]:
				P.box(decor_extra, Vector3(0.18, 0.28, 0.18), lp2, P.emissive(Color(1, 0.55, 0.25), 1.8))
	if decor["murs"] == "lambris":
		P.box(decor_extra, Vector3(12, 0.12, 0.08), Vector3(0, 1.2, -12.82), P.metal(Color(0.75, 0.6, 0.3), 0.3))


func _office_decor(box: VBoxContainer) -> void:
	box.add_child(_wrap("Chaque style attire sa clientèle : les ouvriers aiment le simple, les gangsters le feutré, les gens chics le luxe. Une décoration achetée reste à toi : tu peux revenir dessus gratuitement.", 13, MUTED))
	for cat in D.DECOR:
		var cd: Dictionary = D.DECOR[cat]
		box.add_child(_lbl(cd["titre"], 18, GOLD))
		for id in cd["options"]:
			var od: Dictionary = cd["options"][id]
			var cc: String = cat
			var ii: String = id
			var owned := float(od["prix"]) <= 0.0 or decor_owned.has(cat + ":" + id)
			var eff := []
			for k in ["ouvrier", "gangster", "chic"]:
				if od.has(k):
					eff.append("%s %+d %%" % [{"ouvrier": "ouvriers", "gangster": "gangsters", "chic": "gens chics"}[k], int((float(od[k]) - 1.0) * 100)])
			if od.has("prestige"):
				eff.append("prestige +%d" % int(od["prestige"]))
			if od.has("heat"):
				eff.append("pression %+d %%" % int((float(od["heat"]) - 1.0) * 100))
			if od.has("tolerance"):
				eff.append("prix acceptés +%d %%" % int((float(od["tolerance"]) - 1.0) * 100))
			var b: Button
			if decor[cat] == id:
				b = _btn("✓ " + String(od["nom"]), func(): pass, 14)
				b.disabled = true
			elif owned:
				b = _btn("Choisir : " + String(od["nom"]), func(): buy_decor(cc, ii), 14)
			else:
				b = _btn("%s · %s" % [od["nom"], _usd(float(od["prix"]))], func(): buy_decor(cc, ii), 14)
				b.disabled = money < float(od["prix"])
			_row(box, [_fixed(b, 330), _lbl(String(od["info"]) + ("  (" + ", ".join(eff) + ")" if not eff.is_empty() else ""), 12, MUTED)])


# ================================================================== CABARET (scène dans la salle agrandie)

func cab_mult(key: String) -> float:
	if jrn != null and jrn.star_on():
		return float(jrn.star_mult(key))
	if not show_on or not ED.ACTS.has(act):
		return 1.0
	return float(ED.ACTS[act].get(key, 1.0))


func buy_cabaret() -> void:
	if cabaret or not bar_ext or money < ED.CABARET_PRICE:
		return
	money -= ED.CABARET_PRICE
	cabaret = true
	build_backstage()
	xp_gain("investissement")
	_build_stage()
	show_banner("Une scène de cabaret est montée dans la nouvelle salle ! Programme un numéro dans Bureau → Cabaret.")
	_refresh_office()


func set_act(a: String) -> void:
	act = a
	_refresh_office()


func _build_stage() -> void:
	if stage_node != null and is_instance_valid(stage_node):
		stage_node.queue_free()
	stage_node = null
	if not cabaret or not bar_ext:
		return
	stage_node = Node3D.new()
	level0.add_child(stage_node)
	var s := stage_node
	var wood := P.tmat(Color(0.45, 0.28, 0.15), "planche", 1.2, 0.5)
	P.box(s, Vector3(4.4, 0.4, 2.6), Vector3(-9.6, 0.2, -11.6), wood)
	P.box(s, Vector3(4.6, 0.08, 0.15), Vector3(-9.6, 0.38, -10.25), P.metal(Color(0.8, 0.65, 0.3)))
	var velvet := P.mat(Color(0.5, 0.04, 0.08), 0.95)
	P.box(s, Vector3(4.6, 3.4, 0.12), Vector3(-9.6, 2.0, -12.85), velvet)
	for cx2 in [-11.75, -7.45]:
		P.box(s, Vector3(0.5, 3.2, 0.3), Vector3(cx2, 1.9, -12.5), velvet)
	P.box(s, Vector3(4.8, 0.45, 0.35), Vector3(-9.6, 3.55, -12.5), P.mat(Color(0.6, 0.45, 0.15), 0.4))
	for i in 6:
		P.sphere(s, 0.07, Vector3(-11.4 + i * 0.72, 0.42, -10.35), P.emissive(Color(1, 0.85, 0.5), 2.0), true)
	var trim := P.metal(Color(0.70, 0.48, 0.22), 0.46)
	for edge in [-11.72, -7.48]:
		for rib in 3:
			P.box(s, Vector3(0.026, 2.72, 0.045), Vector3(edge + rib * 0.065 - 0.065, 1.94, -12.31), trim)
	var spot := SpotLight3D.new()
	spot.position = Vector3(-8.0, 3.8, -7.5)
	spot.spot_range = 9.0
	spot.spot_angle = 22.0
	spot.light_color = Color(1.0, 0.9, 0.7)
	spot.light_energy = 0.0
	s.add_child(spot)
	spot.look_at(Vector3(-9.6, 0.5, -11.6), Vector3.UP)
	stage_spot = spot
	var l := P.label(s, "♪ CABARET ♪", Vector3(-9.6, 3.95, -12.4), 34, Color(1, 0.8, 0.45))
	l.pixel_size = 0.008


func _cabaret_hour() -> void:
	if not cabaret or not bar_ext:
		return
	var h := int(hour())
	if h == 20 and not show_on and jrn.has_star() and bar_open():
		var sfee: float = jrn.night_fee()
		if money < sfee:
			show_banner("Pas d'argent pour le cachet de %s ce soir : pas de spectacle." % jrn.star_name())
			return
		money -= sfee
		book("evenements", -sfee)
		_spawn_performers()
		show_banner("Ce soir sur la scène de Joe's : %s !" % jrn.star_name())
		jrn.evening()
	elif h == 20 and not show_on and act != "" and bar_open():
		var cost := float(ED.ACTS[act]["prix"]) * era_price_mult()
		if money < cost:
			show_banner("Pas d'argent pour payer les artistes ce soir : pas de spectacle.")
			return
		money -= cost
		show_on = true
		satisfaction = minf(1.0, satisfaction + float(ED.ACTS[act].get("satisfaction", 0.0)))
		_spawn_performers()
		show_banner("Ce soir sur la scène de Joe's : %s !" % ED.ACTS[act]["nom"])
	elif show_on and (h == 2 or not bar_open()):
		_end_show()
	elif show_on and ED.ACTS.has(act) and not jrn.star_on() and ED.ACTS[act].get("paris", false):
		var bets := randf_range(5.0, 25.0) * era_price_mult()
		money += bets
		book("cabaret", bets)
		today["salon"] += bets
		empire.dirty_income(bets)
		_float_text(Vector3(-9.6, 2.6, -11.6), "Paris +%s" % _usd(bets), Color(0.6, 1, 0.5))


# ------------------------------------------------------------------ la vedette arrive en limousine par la ruelle

const STAR_PARK := Vector3(-9.3, 0, -18.4)       # la place réservée, dans l'ancienne arrière-cour à gauche de la cour du Salon Rouge
const STAR_LANE_Z := -26.3                         # la ruelle O'Leary
var star_arrival := {}                         # {car, walker, phase}
var backstage_node: Node3D                     # place de parking peinte et garde de la porte de service


func build_backstage() -> void:
	if backstage_node != null and is_instance_valid(backstage_node):
		backstage_node.queue_free()
	backstage_node = null
	if level0 == null or not (cabaret and bar_ext):
		return
	var g := Node3D.new()
	level0.add_child(g)
	backstage_node = g
	var paint := P.mat(Color(0.9, 0.85, 0.6), 0.5)
	# l'ancienne arrière-cour est goudronnée : une seule place, bordée de jaune, ouverte sur la ruelle
	P.box(g, Vector3(5.8, 0.03, 9.4), STAR_PARK + Vector3(0, 0.015, 0), P.tmat(Color(0.2, 0.19, 0.19), "asphalte", 3.0))
	P.box(g, Vector3(0.12, 0.02, 7.0), STAR_PARK + Vector3(-1.5, 0.035, -0.6), paint)
	P.box(g, Vector3(0.12, 0.02, 7.0), STAR_PARK + Vector3(1.5, 0.035, -0.6), paint)
	P.box(g, Vector3(3.1, 0.02, 0.12), STAR_PARK + Vector3(0, 0.035, -4.1), paint)
	P.box(g, Vector3(0.3, 1.2, 0.3), STAR_PARK + Vector3(-2.7, 0.6, 4.4), P.tmat(Color(0.5, 0.28, 0.21), "brique"))
	P.box(g, Vector3(0.3, 1.2, 0.3), STAR_PARK + Vector3(2.7, 0.6, 4.4), P.tmat(Color(0.5, 0.28, 0.21), "brique"))
	P.box(g, Vector3(0.6, 0.4, 0.06), STAR_PARK + Vector3(-2.7, 1.0, 4.58), P.mat(Color(0.12, 0.1, 0.08)))
	var l := P.label(g, "RÉSERVÉ · ARTISTES", STAR_PARK + Vector3(0, 0.05, 1.5), 40, Color(0.95, 0.85, 0.5))
	l.rotation_degrees = Vector3(-90, 90, 0)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.pixel_size = 0.006
	# le garde de la porte de service, en permanence
	var gd = PERSON.new()
	g.add_child(gd)
	gd.setup(self, "garde", Color(0.035, 0.035, 0.045), Color(0.02, 0.02, 0.02), "fedora")
	gd.state = "idle"
	gd.speed = 0.0
	gd.position = Vector3(1.6, 0, -14.3)
	gd.rotation.y = PI
	gd.set_weapon("thompson")


func _star_arrives() -> void:
	if not star_arrival.is_empty() or level0 == null:
		return
	var car: Node3D = P.cadillac(level0, Vector3(-62.0, 0, STAR_LANE_Z), 0.0, Color(0.95, 0.94, 0.9))
	star_arrival = {"car": car, "walker": null, "phase": "drive"}
	show_banner("Une limousine blanche remonte la ruelle : %s arrive pour le spectacle de ce soir." % jrn.star_name())


func _star_process(dt: float) -> void:
	if star_arrival.is_empty():
		return
	var car = star_arrival.get("car")
	if car == null or not is_instance_valid(car):
		star_arrival = {}
		return
	match String(star_arrival["phase"]):
		"drive":
			# elle remonte la ruelle, puis tourne pour entrer sur sa place
			car.position.x = move_toward(car.position.x, STAR_PARK.x, maxf(2.0, (STAR_PARK.x - car.position.x) * 0.8) * dt * 6.0)
			if absf(car.position.x - STAR_PARK.x) < 0.05:
				car.rotation.y = PI / 2.0
				star_arrival["phase"] = "park"
		"park":
			car.position.z = move_toward(car.position.z, STAR_PARK.z, 2.5 * dt * 6.0)
			if absf(car.position.z - STAR_PARK.z) < 0.05:
				play_sfx("brake", -8.0)
				var w = PERSON.new()
				level0.add_child(w)
				w.setup(self, "hotesse", Color(0.92, 0.82, 0.45), Color(0, 0, 0), "bun")
				w.state = "vedette"
				w.speed = 1.1
				w.position = STAR_PARK + Vector3(1.4, 0, 1.0)
				for v in [Vector3(-6.8, 0, -15.8), Vector3(-5.2, 0, -15.8), Vector3(2.8, 0, -14.2), Vector3(2.8, 0, -13.3)]:
					w.path.append(v)
				star_arrival["walker"] = w
				star_arrival["phase"] = "walk"
		"walk":
			var w2 = star_arrival.get("walker")
			if w2 == null or not is_instance_valid(w2) or w2.path.is_empty():
				if w2 != null and is_instance_valid(w2):
					w2.queue_free()
				star_arrival["walker"] = null
				star_arrival["phase"] = "parked"


func _star_limo_leaves() -> void:
	if star_arrival.is_empty():
		return
	var car = star_arrival.get("car")
	if car != null and is_instance_valid(car):
		car.queue_free()
	var w = star_arrival.get("walker")
	if w != null and is_instance_valid(w):
		w.queue_free()
	star_arrival = {}


func _end_show() -> void:
	show_on = false
	for p in performers:
		if is_instance_valid(p):
			p.queue_free()
	performers.clear()


func _spawn_performers() -> void:
	_end_show()
	show_on = true
	var looks := {
		"jazz": [["passant", Color(0.05, 0.05, 0.06), Color(0.05, 0.05, 0.05), "fedora"], ["passant", Color(0.05, 0.05, 0.06), Color(0, 0, 0), "none"], ["passant", Color(0.3, 0.2, 0.1), Color(0.1, 0.1, 0.1), "cap"]],
		"revue": [["hotesse", Color(0.95, 0.55, 0.7), Color(0, 0, 0), "bun"], ["hotesse", Color(0.95, 0.8, 0.3), Color(0, 0, 0), "bun"], ["hotesse", Color(0.95, 0.55, 0.7), Color(0, 0, 0), "bun"]],
		"magicien": [["passant", Color(0.05, 0.05, 0.08), Color(0.02, 0.02, 0.02), "fedora"]],
		"boxe": [["passant", Color(0.9, 0.88, 0.85), Color(0, 0, 0), "none"], ["passant", Color(0.6, 0.15, 0.12), Color(0, 0, 0), "none"]],
		"vedette": [["hotesse", Color(0.75, 0.05, 0.08), Color(0, 0, 0), "bun"]],
	}
	var arr: Array = looks.get(jrn.star_look() if jrn != null and jrn.has_star() else act, [])
	for i in arr.size():
		var lk: Array = arr[i]
		var pf = PERSON.new()
		level0.add_child(pf)
		pf.setup(self, lk[0], lk[1], lk[2], lk[3])
		pf.state = "idle"
		var x := -9.6 + (i - (arr.size() - 1) / 2.0) * 1.2
		pf.position = Vector3(x, 0.4, -11.6)
		pf.rotation.y = 0.0
		if act == "boxe":
			pf.rotation.y = PI / 2.0 if i == 0 else -PI / 2.0
		performers.append(pf)


func _cabaret_anim(delta: float) -> void:
	if stage_spot != null:
		stage_spot.light_energy = lerpf(stage_spot.light_energy, 6.0 if show_on else 0.0, minf(1.0, delta * 3.0))
	if not show_on:
		return
	cab_t += delta
	for i in performers.size():
		var pf = performers[i]
		if not is_instance_valid(pf):
			continue
		match act:
			"revue":
				pf.position.y = 0.4 + absf(sin(cab_t * 6.0 + i)) * 0.15
				pf.rotation.y = sin(cab_t * 2.0 + i) * 0.6
			"boxe":
				pf.position.x = -9.6 + (-0.5 if i == 0 else 0.5) + sin(cab_t * 5.0 + i * 1.7) * 0.15
			"magicien":
				pf.rotation.y = sin(cab_t * 1.5) * 0.8
			_:
				pf.position.y = 0.4 + absf(sin(cab_t * 4.0 + i * 0.8)) * 0.06


func _office_cabaret(box: VBoxContainer) -> void:
	if not bar_ext:
		box.add_child(_wrap("Il faut d'abord agrandir la salle (Catalogue → Immobilier) pour y monter une scène.", 15, Color(1, 0.55, 0.4)))
		return
	if not cabaret:
		var b := _btn("Monter une scène de cabaret dans la nouvelle salle · %s" % _usd(ED.CABARET_PRICE), buy_cabaret, 16)
		b.disabled = money < ED.CABARET_PRICE
		box.add_child(b)
		box.add_child(_wrap("Une estrade avec rideau de velours, rampe lumineuse et projecteur. Chaque soir de 20 h à 2 h, le numéro programmé attire du monde.", 13, MUTED))
		return
	box.add_child(_wrap("Choisis le numéro de la soirée. Le cachet est payé à 20 h ; le spectacle dure jusqu'à 2 h. %s" % ("Ce soir : " + String(ED.ACTS[act]["nom"]) + (" — en scène !" if show_on else "") if act != "" else "Aucun numéro programmé."), 14, CREAM))
	var none := _btn("Pas de spectacle", func(): set_act(""), 14)
	none.toggle_mode = true
	none.button_pressed = act == ""
	box.add_child(none)
	for a in ED.ACTS:
		var aa: String = a
		var ad: Dictionary = ED.ACTS[a]
		var eff := ["clients +%d %%" % int((float(ad["clients"]) - 1.0) * 100)]
		if ad.has("tolerance"):
			eff.append("prix acceptés +%d %%" % int((float(ad["tolerance"]) - 1.0) * 100))
		if ad.has("chic"):
			eff.append("gens chics +%d %%" % int(float(ad["chic"]) * 100))
		if ad.has("heat"):
			eff.append("pression +%d %%" % int((float(ad["heat"]) - 1.0) * 100))
		if ad.has("satisfaction"):
			eff.append("satisfaction +")
		if ad.get("paris", false):
			eff.append("paris chaque heure")
		var bt := _btn("%s · %s / soir" % [ad["nom"], _usd(float(ad["prix"]) * era_price_mult())], func(): set_act(aa), 14)
		bt.toggle_mode = true
		bt.button_pressed = act == a
		box.add_child(bt)
		box.add_child(_lbl("      %s — %s" % [ad["info"], ", ".join(eff)], 12, MUTED))
	jrn.tab_stars(box)


# ================================================================== GARAGE MALONE (au bout de State Street)

var malone_node: Node3D
var malone_lot := false


## appelé par recel_garage.gd : quand la concession Hudson ouvre, le garage Malone devient un parc d'occasions à ciel ouvert
func refresh_malone() -> void:
	var want: bool = rg != null and rg.concession()
	if want == malone_lot and malone_node != null and is_instance_valid(malone_node):
		return
	if malone_node != null and is_instance_valid(malone_node):
		malone_node.queue_free()
	_build_garage()
	if com != null:
		com.rebuild()


func _build_garage() -> void:
	var n := Node3D.new()
	level0.add_child(n)
	malone_node = n
	malone_lot = rg != null and rg.concession()
	var cx := 34.9                    # échangé avec le cinéma (commerces.gd), qui est passé à x = 43,8
	if malone_lot:
		_build_used_lot(n, cx)
		return
	P.box(n, Vector3(10.6, 5.0, 10), Vector3(cx, 2.5, -6.2), P.tmat(Color(0.5, 0.4, 0.32), "brique"))
	P.box(n, Vector3(10.9, 0.35, 10.3), Vector3(cx, 5.15, -6.2), P.mat(Color(0.3, 0.24, 0.2)))
	P.box(n, Vector3(4.2, 3.3, 0.08), Vector3(cx - 1.8, 1.65, -1.17), P.mat(Color(0.06, 0.06, 0.07)))
	for i in 8:
		P.box(n, Vector3(4.2, 0.05, 0.1), Vector3(cx - 1.8, 0.4 + i * 0.4, -1.12), P.metal(Color(0.35, 0.36, 0.38), 0.5))
	P.box(n, Vector3(2.4, 1.6, 0.06), Vector3(cx + 3.0, 1.6, -1.17), window_lit_mat)
	P.box(n, Vector3(10.0, 0.9, 0.12), Vector3(cx, 4.2, -1.1), P.mat(Color(0.08, 0.15, 0.25)))
	var sgn := Label3D.new()
	sgn.text = "GARAGE MALONE · AUTOMOBILES"
	sgn.font_size = 64
	sgn.pixel_size = 0.006
	sgn.position = Vector3(cx, 4.2, -1.02)
	sgn.modulate = Color(0.95, 0.85, 0.55)
	n.add_child(sgn)
	shop_neons.append({"label": sgn, "col": Color(2.2, 1.8, 0.8), "flick": false})
	# pompe à essence d'époque
	P.cyl(n, 0.22, 1.9, Vector3(cx + 4.6, 0.95, 0.3), P.mat(Color(0.75, 0.1, 0.08), 0.5))
	P.sphere(n, 0.24, Vector3(cx + 4.6, 2.1, 0.3), P.emissive(Color(1, 0.95, 0.85), 1.2))
	_click_area(n, Vector3(cx, 2.0, -1.5), Vector3(10.0, 4.0, 1.2), func(): empire.open("garage"))


## parc d'occasions de Malone : quatre places côte à côte face à la rue, de 2 à 4 voitures en vente en permanence.
## Uniquement des américaines déjà sorties (au moins un an), surtout de 2 à 12 ans ; on en vend et on en rentre
## un peu chaque jour (_new_calendar_day). Les étiquettes sont du décor : aucune vente ne passe par elles.
const USED_SLOTS := [-3.9, -1.3, 1.3, 3.9]
const USED_NEW_PRICE := {"sedan": 500.0, "ford_v8": 550.0, "packard": 3800.0, "ford41": 850.0, "lincoln40": 2850.0,
	"mercury49": 2000.0, "hudson51": 2550.0, "eldorado53": 7750.0, "belair55": 2100.0, "tbird55": 2950.0,
	"continental56": 10000.0, "impala58": 2600.0, "cadillac59": 5000.0, "continental61": 6000.0, "impala64": 2800.0,
	"mustang64": 2400.0}
var used_stock: Array = []           # {slot, model, col, prix}
var used_lot_x := 34.9
var used_cars_node: Node3D


func _used_model() -> String:
	var y := int(cal_date()[0])
	var pool := []
	var tot := 0.0
	for m in STREET_MODELS:
		var age := y - int(m[1])
		if age < 1:
			continue                                  # une occasion a au moins un an
		var w := 1.0 if age <= 12 else maxf(0.12, 1.0 - (age - 12) / 15.0)
		if String(m[0]) in ["packard", "continental56", "eldorado53", "cadillac59", "continental61"]:
			w *= 0.4
		pool.append([String(m[0]), w])
		tot += w
	if pool.is_empty():
		return "sedan"
	var r := randf() * tot
	for p in pool:
		r -= float(p[1])
		if r <= 0.0:
			return String(p[0])
	return String(pool[pool.size() - 1][0])


func _used_entry(slot: int) -> Dictionary:
	var model := _used_model()
	var year := 1926
	for m in STREET_MODELS:
		if String(m[0]) == model:
			year = int(m[1])
	var age := maxi(1, int(cal_date()[0]) - year)
	var prix := float(USED_NEW_PRICE.get(model, 1000.0)) * pow(0.78, age) * randf_range(0.85, 1.15)
	prix = maxf(45.0, snappedf(prix, 5.0))
	return {"slot": slot, "model": model, "col": civilian_traffic_color(), "prix": prix}


func _free_used_slots() -> Array:
	var free := [0, 1, 2, 3]
	for e in used_stock:
		free.erase(int(e["slot"]))
	free.shuffle()
	return free


func _roll_used_stock() -> void:
	used_stock.clear()
	var free := _free_used_slots()
	for i in randi_range(2, 4):
		used_stock.append(_used_entry(int(free[i])))


## un nouveau jour : quelques voitures partent, d'autres arrivent ; jamais moins de 2 ni plus de 4
func _turn_used_stock() -> void:
	for e in used_stock.duplicate():
		if randf() < 0.3:
			used_stock.erase(e)
	var free := _free_used_slots()
	while used_stock.size() < 2 or (used_stock.size() < 4 and randf() < 0.45):
		used_stock.append(_used_entry(int(free.pop_back())))
	if malone_lot and malone_node != null and is_instance_valid(malone_node):
		_show_used_stock()


func _show_used_stock() -> void:
	if used_cars_node != null and is_instance_valid(used_cars_node):
		used_cars_node.queue_free()
	used_cars_node = Node3D.new()
	malone_node.add_child(used_cars_node)
	for e in used_stock:
		var pos := Vector3(used_lot_x + float(USED_SLOTS[int(e["slot"])]), 0, -4.6)
		var car := street_car(String(e["model"]), used_cars_node, pos, -PI / 2.0, e["col"])
		if car != null:
			car.set_meta("vente", true)
		var tag := P.label(used_cars_node, "$%d" % int(e["prix"]), pos + Vector3(0, 2.1, 0.6), 40, Color(1.0, 0.95, 0.4))
		tag.pixel_size = 0.006


func _build_used_lot(n: Node3D, cx: float) -> void:
	# « MALONE · OCCASIONS » : un terrain en gravier, des fanions, une cabane-bureau et quelques voitures étiquetées
	var gravel := P.mat(Color(0.5, 0.47, 0.42), 0.95)
	P.box(n, Vector3(10.6, 0.05, 10.0), Vector3(cx, 0.025, -6.2), gravel)
	var pole := P.mat(Color(0.85, 0.83, 0.78), 0.6)
	for px in [cx - 5.0, cx + 5.0]:
		P.box(n, Vector3(0.15, 4.6, 0.15), Vector3(px, 2.3, -1.6), pole)
	P.box(n, Vector3(10.2, 1.0, 0.1), Vector3(cx, 4.2, -1.6), P.mat(Color(0.08, 0.15, 0.25)))
	var sgn := P.label(n, "MALONE · VOITURES D'OCCASION", Vector3(cx, 4.2, -1.53), 56, Color(0.95, 0.85, 0.55))
	sgn.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sgn.pixel_size = 0.006
	shop_neons.append({"label": sgn, "col": Color(2.2, 1.8, 0.8), "flick": false})
	# guirlande de fanions
	var fcols := [Color(0.8, 0.12, 0.1), Color(0.95, 0.9, 0.85), Color(0.12, 0.25, 0.6), Color(0.95, 0.75, 0.15)]
	for k in 20:
		var fx := cx - 4.8 + k * 0.5
		var fy := 3.4 - 0.5 * sin(PI * k / 19.0)
		var fl := P.box(n, Vector3(0.3, 0.32, 0.02), Vector3(fx, fy, -1.6), P.mat(fcols[k % 4], 0.8))
		fl.rotation.z = PI / 4.0
	# la cabane-bureau du vendeur, au fond
	P.box(n, Vector3(3.2, 2.5, 2.4), Vector3(cx + 3.2, 1.25, -9.6), P.mat(Color(0.86, 0.82, 0.7), 0.8))
	P.box(n, Vector3(3.5, 0.2, 2.7), Vector3(cx + 3.2, 2.6, -9.6), P.mat(Color(0.35, 0.18, 0.12), 0.8))
	P.box(n, Vector3(1.4, 0.9, 0.05), Vector3(cx + 2.8, 1.5, -8.38), window_lit_mat)
	# de 2 à 4 voitures américaines d'occasion, tirées au sort parmi les modèles déjà sortis (used_stock)
	used_lot_x = cx
	if used_stock.is_empty():
		_roll_used_stock()
	_show_used_stock()
	# la vieille pompe à essence reste
	P.cyl(n, 0.22, 1.9, Vector3(cx + 4.6, 0.95, 0.3), P.mat(Color(0.75, 0.1, 0.08), 0.5))
	P.sphere(n, 0.24, Vector3(cx + 4.6, 2.1, 0.3), P.emissive(Color(1, 0.95, 0.85), 1.2))
	_click_area(n, Vector3(cx, 2.0, -1.5), Vector3(10.0, 4.0, 1.2), func(): empire.open("garage"))


func update_extra_guards(at_bar: Array) -> void:
	if level0 == null:
		return
	if extra_guards.is_empty():
		var spots := [[Vector3(D.CROSS_X + 4.3, 0, 1.3), 0.6], [Vector3(WH_X - 2.6, 0, 0.5), 0.15], [Vector3(WH_X + 2.6, 0, 0.5), -0.15]]
		for s in spots:
			var gd = PERSON.new()
			level0.add_child(gd)
			gd.setup(self, "garde", Color(0.035, 0.035, 0.045), Color(0.02, 0.02, 0.02), "fedora")
			gd.state = "idle"
			gd.speed = 0.0
			gd.position = s[0]
			gd.rotation.y = float(s[1])
			extra_guards.append(gd)
	var n := at_bar.size()
	for i in extra_guards.size():
		var gd2 = extra_guards[i]
		if not is_instance_valid(gd2):
			continue
		var on := n >= 4 if i == 0 else (n >= 6 and warehouse_owned)
		gd2.visible = on
		var w := ""
		if on and i + 3 < n:
			w = String(at_bar[i + 3].get("arme", ""))
		gd2.set_weapon(w if ED.EQUIP.has(w) else "")


func _boss_on_vacation() -> bool:
	# le Parrain est en Suisse : ni arrivée en voiture le matin, ni silhouette devant Joe's
	return eur != null and eur.on_vacation()


func refresh_boss_figure() -> void:
	# le boss en personne, devant sa voiture, quand il n'est ni blessé, ni en prison, ni en mission
	if boss_figure != null and is_instance_valid(boss_figure):
		boss_figure.queue_free()
	boss_figure = null
	if empire == null or empire.boss_wounded() or empire.scene.get("boss", false) or empire.boss_on_mission() or _boss_on_vacation():
		return
	if not arrival.is_empty() and arrival.get("walker") != null:
		return                                         # il est en train d'arriver à pied
	boss_figure = BC.make_person(self, empire.boss_profile())
	if etage and etage_node != null and is_instance_valid(etage_node):
		# le patron reçoit dans son bureau de l'étage, debout derrière sa table de travail
		etage_node.add_child(boss_figure)
		boss_figure.position = Vector3(3.8, 0, -5.55)
		boss_figure.rotation.y = 0.0
	else:
		level0.add_child(boss_figure)
		boss_figure.position = Vector3(BOSS_PARK.x - 1.4, 0, 0.6)
		boss_figure.rotation.y = 0.35


# ================================================================== L'ARRIVÉE DU PARRAIN (chaque matin à 6 h 30)

const NO_COL2 := Color(0.25, 0.12, 0.08)
const COLL_CARS := {"rolls": ["rolls_phantom", Color(0.05, 0.05, 0.06), Color(0.35, 0.05, 0.08)],
	"hispano": ["hispano_j12", Color(0.85, 0.8, 0.68), Color(0.42, 0.06, 0.08)],
	"bugatti": ["bugatti_atlantic", Color(0.12, 0.2, 0.42), Color(0.086, 0.15, 0.31)],
	"delahaye": ["delahaye135", Color(0.08, 0.15, 0.35), Color(0.8, 0.77, 0.68)],
	"talbot": ["talbot150", Color(0.45, 0.47, 0.5), Color(0.1, 0.1, 0.1)],
	"continental41": ["continental41", Color(0.03, 0.05, 0.1), NO_COL2],
	"towncountry46": ["towncountry46", Color(0.22, 0.05, 0.05), NO_COL2],
	"tucker48": ["tucker48", Color(0.62, 0.08, 0.06), NO_COL2],
	"jaguar": ["jaguarxk120", Color(0.82, 0.8, 0.74), NO_COL2],
	"ferrari166": ["ferrari166", Color(0.62, 0.03, 0.03), NO_COL2],
	"silverwraith": ["silverwraith", Color(0.015, 0.015, 0.02), NO_COL2],
	"aston2l": ["aston2l", Color(0.14, 0.24, 0.36), NO_COL2],
	"porsche356": ["porsche356", Color(0.62, 0.64, 0.64), NO_COL2],
	"porsche356c": ["porsche356c", Color(0.8, 0.76, 0.64), NO_COL2],
	"aureliab20": ["aureliab20", Color(0.28, 0.31, 0.34), NO_COL2],
	"astondb2": ["astondb2", Color(0.12, 0.26, 0.17), NO_COL2],
	"bentleyrc": ["bentleyrc", Color(0.32, 0.34, 0.37), NO_COL2],
	"cunninghamc3": ["cunninghamc3", Color(0.85, 0.85, 0.83), Color(0.1, 0.16, 0.45)],
	"buickskylark": ["buickskylark", Color(0.65, 0.08, 0.08), NO_COL2],
	"cadillac_ldo": ["eldorado53", Color(0.6, 0.04, 0.05), Color(0.92, 0.89, 0.8)],
	"gullwing": ["mercedes300sl", Color(0.62, 0.64, 0.67), NO_COL2],
	"silvercloud": ["rollscloud", Color(0.06, 0.06, 0.07), Color(0.55, 0.52, 0.48)],
	"ferrari": ["ferrari250", Color(0.6, 0.03, 0.03), NO_COL2],
	"cadillac59": ["cadillac59", Color(0.95, 0.95, 0.93), Color(0.95, 0.95, 0.93)],
	"continental61": ["continental61", Color(0.02, 0.02, 0.025), NO_COL2]}


## le nom d'un objet de la collection à la date du jour (l'Aston Martin 2-Litre devient la DB1 en 1950)
func coll_name(id: String) -> String:
	var cd: Dictionary = ED.COLLECTION.get(id, {})
	if cd.is_empty():
		return id
	if cd.has("nom_1950") and int(cal_date()[0]) >= 1950:
		return String(cd["nom_1950"])
	return String(cd["nom"])


func coll_car_spec(id: String) -> Array:
	return COLL_CARS.get(id, [])


func coll_car_ids() -> Array:
	return COLL_CARS.keys()


func _coll_car(k: String, parent: Node3D, pos: Vector3, rot: float) -> Node3D:
	# construit une voiture de la collection du Parrain
	var cd: Array = COLL_CARS[k]
	match String(cd[0]):
		"rolls_phantom":
			return P.rolls_phantom(parent, pos, rot, cd[1], cd[2])
		"hispano_j12":
			return P.hispano_j12(parent, pos, rot, cd[1], cd[2])
		"bugatti_atlantic":
			return P.bugatti_atlantic(parent, pos, rot, cd[1], cd[2])
	var c = P.glb_car(String(cd[0]), parent, pos, rot, cd[1], cd[2])
	return c if c != null else P.cadillac(parent, pos, rot, cd[1])


# ------------------------------------------------------------------ voitures de la rue, selon l'époque
# année d'apparition : un modèle est courant pendant ~8 ans, puis se raréfie et disparaît vers 20 ans
const STREET_MODELS := [["sedan", 1926], ["ford_v8", 1932], ["packard", 1934], ["ford41", 1940], ["lincoln40", 1940], ["mercury49", 1949], ["hudson51", 1950],
	["eldorado53", 1953], ["belair55", 1954], ["tbird55", 1955], ["continental56", 1956], ["impala58", 1957], ["cadillac59", 1959], ["continental61", 1961],
	["impala64", 1963], ["mustang64", 1964]]


func street_model() -> String:
	var y := int(cal_date()[0])
	var pool := []
	var tot := 0.0
	for m in STREET_MODELS:
		var age := y - int(m[1])
		if age < 0:
			continue
		var w := 1.0 if age <= 8 else maxf(0.0, 1.0 - (age - 8) / 12.0)
		if String(m[0]) in ["packard", "continental56", "eldorado53", "cadillac59", "continental61"]:
			w *= 0.4                           # les voitures de luxe sont plus rares
		if w > 0.0:
			pool.append([String(m[0]), w])
			tot += w
	if pool.is_empty():
		return "sedan"
	var r := randf() * tot
	for p in pool:
		r -= float(p[1])
		if r <= 0.0:
			return String(p[0])
	return String(pool[pool.size() - 1][0])


func street_car(model: String, parent: Node3D, pos: Vector3, rot: float, col: Color) -> Node3D:
	var c2 := Color(0.92, 0.89, 0.8)
	match model:
		"sedan":
			return P.sedan(parent, pos, col, rot)
		"ford_v8":
			return P.ford_v8(parent, pos, rot, col)
		"packard":
			return P.packard(parent, pos, rot, col)
		"ford41":
			return P.ford41(parent, pos, rot, col)
		"lincoln40":
			return P.lincoln40(parent, pos, rot, col, c2)
		"mercury49", "hudson51", "eldorado53", "belair55", "tbird55", "continental56", "impala58":
			return car_50s(model, parent, pos, rot, col, c2)
	var g = P.glb_car(model, parent, pos, rot, col, c2 if model == "cadillac59" else NO_COL2)
	return g if g != null else car_50s("impala58", parent, pos, rot, col, c2)


func _arrival_process(dt: float) -> void:
	if in_title or level0 == null or empire == null:
		return
	var h := hour()
	# le soir, le Parrain repart : la voiture quitte le parking
	if arrival.is_empty() and h >= 23.0 and parked_parrain != null and is_instance_valid(parked_parrain):
		if escort != null:
			escort.on_boss_leaves()
		if mnr != null and bool(mnr.owned):
			mnr.drive_home(parked_parrain, parking)        # il rentre à la villa Bellavista
		else:
			parked_parrain.queue_free()
			parrain_away_key = ""
		parked_parrain = null
	elif h >= 23.0 and parrain_away_key != "" and arrival.is_empty() and (parked_parrain == null or not is_instance_valid(parked_parrain)) and (mnr == null or not mnr.is_driving_home()):
		# le Parrain n'est pas revenu en voiture (blessé, parti en Suisse…) : la voiture retrouve sa place
		parrain_away_key = ""
		if mnr != null and bool(mnr.owned):
			mnr.refresh_visuals()
	if arrival.is_empty() and arrival_day != day and h >= 6.5 and h < 9.0:
		arrival_day = day
		if not (empire.boss_wounded() or empire.boss_in_prison() or empire.scene.get("boss", false) or empire.boss_on_mission() or _boss_on_vacation() or empire.trial_today()):
			_start_arrival()
	if arrival.is_empty() or dt <= 0.0:
		return
	var car: Node3D = arrival["car"]
	if car == null or not is_instance_valid(car):
		_end_arrival()
		return
	var wp: Array = arrival["wp"]
	var i := int(arrival["i"])
	if i >= wp.size():
		return                                         # la voiture est garée, le Parrain marche
	var tgt: Vector3 = wp[i]
	var to := tgt - car.position
	to.y = 0.0
	var dist := to.length()
	var step := 8.0 * dt * (0.45 if i == wp.size() - 1 else 1.0)
	if dist <= step:
		car.position = tgt
		arrival["i"] = i + 1
		if i + 1 >= wp.size():
			_park_and_walk()
		return
	var dir := to / dist
	car.position += dir * step
	car.rotation.y = lerp_angle(car.rotation.y, atan2(-dir.z, dir.x), minf(1.0, dt * 6.0))


var parrain_away_key := ""           # la voiture que le Parrain a prise ce matin ("g:<id>" / "c:<id>") : absente de la cour de la villa


func _start_arrival() -> void:
	if parked_parrain != null and is_instance_valid(parked_parrain):
		parked_parrain.queue_free()
	parked_parrain = null
	# une voiture de la collection si le Parrain en possède, sinon sa voiture du garage
	var choices := _parrain_cars()
	var car: Node3D
	var start := Vector3(62.0, 0, 6.3)
	var rot := PI
	var home := mnr != null and bool(mnr.owned)
	if home:
		# il habite la villa Bellavista : sa voiture sort du portail, au bout de State Street
		start = mnr.morning_start()
		rot = -PI / 2.0
	# « Au hasard » avec des voitures exposées au garage de la villa : il ne choisit que parmi celles-là
	var expo: Array = []
	if home and String(empire.morning_car) == "":
		for k in mnr.shown:
			var ks := String(k)
			if ks.begins_with("g:") and ED.VEHICLES.has(ks.substr(2)):
				expo.append(ks)
			elif ks.begins_with("c:") and COLL_CARS.has(ks.substr(2)):
				expo.append(ks)
	var expo_name := ""
	if not expo.is_empty():
		var key: String = expo[randi() % expo.size()]
		var cid := key.substr(2)
		if key.begins_with("g:"):
			car = make_car(cid, level0, start, rot)
			expo_name = String(ED.VEHICLES[cid]["nom"])
		else:
			car = _coll_car(cid, level0, start, rot)
			expo_name = coll_name(cid).split(" (")[0]
		parrain_away_key = key
		choices = []
	elif choices.is_empty():
		car = make_car(String(empire.boss_car), level0, start, rot)
		parrain_away_key = "g:" + String(empire.boss_car)
	else:
		var pick := String(choices[randi() % choices.size()])
		car = _coll_car(pick, level0, start, rot)
		parrain_away_key = "c:" + pick
	if home:
		mnr.refresh_visuals()                          # sa place reste vide dans la cour jusqu'au soir
	var wp := []
	if home:
		wp = mnr.morning_wps()                        # du garage de la villa, par la cour et l'allée d'honneur
	var lane := 7.0 if home else 6.3
	if parking:
		# il passe devant Joe's, prend Maxwell Street, la ruelle, et entre au parking par derrière
		wp.append_array([Vector3(-18.2, 0, lane), Vector3(-18.2, 0, -26.6), Vector3(32.5, 0, -26.6), Vector3(32.5, 0, -20.6)])
	else:
		# pas de parking : il se gare le long du trottoir, devant le bar
		wp.append_array([Vector3(-9.5, 0, lane), Vector3(-9.5, 0, 3.0)] if home else [Vector3(-9.5, 0, 3.0)])
	arrival = {"car": car, "wp": wp, "i": 0, "walker": null}
	if escort != null:
		escort.on_departure(car, home)
	if boss_figure != null and is_instance_valid(boss_figure):
		boss_figure.queue_free()
	boss_figure = null
	if expo_name != "":
		show_banner("6 h 30 : le Parrain arrive en %s." % expo_name)
	else:
		show_banner("6 h 30 : le Parrain arrive%s." % (" en %s" % _coll_name(choices) if not choices.is_empty() else ""))


func _parrain_cars() -> Array:
	# voitures possibles pour le Parrain, selon son choix (onglet Compte du Parrain) ; vide = voiture du garage
	var mc: String = empire.morning_car
	if mc == "garage":
		return []
	if mc != "" and empire.collection.has(mc) and COLL_CARS.has(mc):
		return [mc]
	var out := []
	for k in COLL_CARS:
		if empire.collection.has(k):
			out.append(k)
	return out


func _coll_name(choices: Array) -> String:
	return "voiture de collection" if choices.size() > 1 else String(ED.COLLECTION[choices[0]]["nom"])


func _park_and_walk() -> void:
	var car: Node3D = arrival["car"]
	var w = BC.make_person(self, empire.boss_profile())
	level0.add_child(w)
	w.state = "parrain"
	w.speed = 1.6
	var path: Array[Vector3] = []
	if parking:
		w.position = car.position + Vector3(-1.3, 0, 0.0)
		# il sort par l'entrée du parking, longe la ruelle, entre au Salon Rouge et traverse le bar
		for v in [Vector3(31.2, 0, -24.3), Vector3(0.6, 0, -24.3), Vector3(0.0, 0, -23.4), Vector3(0.0, 0, -19.0), Vector3(0.0, 0, -13.0), Vector3(-0.8, 0, -7.0), Vector3(0.0, 0, -2.0), Vector3(DOOR_X, 0, STREET_Z), Vector3(1.6, 0, 1.35)]:
			path.append(v)
	else:
		w.position = car.position + Vector3(0, 0, -1.3)
		for v2 in [Vector3(DOOR_X, 0, STREET_Z), Vector3(0.0, 0, -6.0), Vector3(-1.0, 0, -12.0), Vector3(0.0, 0, -6.0), Vector3(DOOR_X, 0, STREET_Z), Vector3(1.6, 0, 1.35)]:
			path.append(v2)
	w.path = path
	arrival["walker"] = w


func _arrival_walked() -> void:
	var w = arrival.get("walker")
	parked_parrain = arrival.get("car")
	arrival = {}
	if w != null and is_instance_valid(w):
		w.queue_free()
	refresh_boss_figure()


func _end_arrival() -> void:
	var w = arrival.get("walker")
	if w != null and is_instance_valid(w):
		w.queue_free()
	arrival = {}
	refresh_boss_figure()


func car_50s(m: String, parent: Node3D, pos: Vector3, rot: float, col: Color, col2: Color) -> Node3D:
	match m:
		"mercury49":
			return P.mercury49(parent, pos, rot, col, col2)
		"hudson51":
			return P.hudson51(parent, pos, rot, col, col2)
		"eldorado53":
			return P.eldorado53(parent, pos, rot, col, col2)
		"belair55":
			return P.belair55(parent, pos, rot, col, col2)
		"tbird55":
			return P.tbird55(parent, pos, rot, col, col2)
		"continental56":
			return P.continental56(parent, pos, rot, col, col2)
		"impala58":
			return P.impala58(parent, pos, rot, col, col2)
	return P.ford41(parent, pos, rot, col)


func build_boss_car() -> void:
	if cadillac != null and is_instance_valid(cadillac):
		cadillac.queue_free()
	cadillac = make_car(String(empire.boss_car), level0, BOSS_PARK, BOSS_PARK_ROT)


func make_car(id: String, parent: Node3D, pos: Vector3, rot: float) -> Node3D:
	# construit le modèle 3D d'une voiture du garage (aussi utilisé pour l'aperçu)
	var vd: Dictionary = ED.VEHICLES.get(id, ED.VEHICLES["cadillac"])
	var col: Color = vd["col"]
	var col2: Color = vd.get("col2", Color(0.55, 0.48, 0.38))
	match String(vd["modele"]):
		"sedan":
			return P.sedan(parent, pos, col, rot)
		"jeep":
			return P.jeep(parent, pos, rot, col)
		"truck":
			return P.truck(parent, pos, rot, false, col)
		"ford_v8":
			return P.ford_v8(parent, pos, rot, col)
		"packard":
			return P.packard(parent, pos, rot, col)
		"duesenberg":
			return P.duesenberg(parent, pos, rot, col, vd.get("col2", Color(0.3, 0.15, 0.1)))
		"ford41":
			return P.ford41(parent, pos, rot, col)
		"mercedes40":
			return P.mercedes40(parent, pos, rot, col, col2)
		"lincoln40":
			return P.lincoln40(parent, pos, rot, col, vd.get("col2", Color(0.8, 0.78, 0.7)))
		"dodge_wc":
			return P.dodge_wc(parent, pos, rot, col, vd.get("col2", Color(0.55, 0.5, 0.36)))
		"mercury49", "hudson51", "eldorado53", "belair55", "tbird55", "continental56", "impala58":
			return car_50s(String(vd["modele"]), parent, pos, rot, col, vd.get("col2", Color(0.92, 0.89, 0.8)))
		"cadillac59", "continental61", "mustang64", "impala64":
			var g6 = P.glb_car(String(vd["modele"]), parent, pos, rot, col, vd.get("col2", NO_COL2))
			if g6 != null:
				return g6
	return P.cadillac(parent, pos, rot, col)


# ================================================================== LIENS AVEC LA FAMILLE (compétences, XP, sons)

func sk(id: String) -> int:
	return empire.rank(id) if empire != null else 0


func xp_gain(kind: String, mult := 1.0) -> void:
	if empire != null:
		empire.add_xp(kind, mult)


func play_sfx(id: String, vol := 0.0) -> void:
	if audio != null:
		audio.play(id, vol)


func tolerance() -> float:
	return (1.0 + 0.06 * sk("mixologue")) * mod("tolerance") * cab_mult("tolerance") * decor_val("tolerance") * (1.05 if empire != null and empire.perk("barman") else 1.0)


func panic_clients() -> void:
	# les clients du bar fuient (fusillade)
	for p in people.duplicate():
		if p.state in ["to_seat", "wait_order", "drinking", "served_soon"]:
			today["partis"] += 1
			_client_leaves(p)
	order_queue.clear()
	serving.clear()
	for w in waitress_nodes:
		w.target = null
		w.state = "return"
		w.go([w.home])


# ------------------------------------------------------------------ vente en gros des bouteilles

func wholesale_price(sp: String) -> float:
	var base: float = D.WHOLESALE_BASE[sp]
	return snappedf(base * era_price_mult() * wholesale_rate * tolerance() * mod("grossiste") / mod("tolerance") * float(quality[sp]), 0.05)


func _office_bars(box: VBoxContainer) -> void:
	# synthèse de tous les speakeasys et bars légaux : revenus de la veille, ventes, stock et commandes
	box.add_child(_lbl("Tous tes bars et speakeasys", 20, GOLD))
	var list: Array = empire.bars()
	if list.is_empty():
		box.add_child(_wrap("Tu n'as encore aucun speakeasy : prends un quartier sur la carte (Famille) et ouvres-y un bar.", 13, MUTED))
		return
	list.sort_custom(func(a, b): return String(empire.city_of(a)) + String(a) < String(empire.city_of(b)) + String(b))
	var tot_rev := 0.0
	var tot_sold := 0
	var tot_dem := 0
	var tot_stock := 0
	var ruptures := 0
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	for hc in [["Quartier", 230], ["Ville", 120], ["Type", 120], ["Revenu (veille)", 120], ["Ventes / demande", 130], ["Stock", 260], ["Gestion", 110]]:
		head.add_child(_fixed(_lbl(String(hc[0]), 13, GOLD), float(hc[1])))
	box.add_child(head)
	box.add_child(HSeparator.new())
	for k in list:
		var dk: Dictionary = empire.districts[k]
		var legal: bool = empire.is_legal_bar(k)
		var rev := float(dk.get("rev", 0.0))
		var sold := int(dk.get("vendu", 0))
		var dem := int(dk.get("demande", 0))
		var stock: Dictionary = empire.speak_stock(k)
		var cible: Dictionary = empire.speak_target(k)
		var parts := []
		var st_n := 0
		for sp in D.SPIRITS:
			var n := int(stock.get(sp, 0))
			st_n += n
			if n > 0 or int(cible.get(sp, 0)) > 0:
				parts.append("%s %d/%d" % [String(D.SPIRIT_NAME[sp]).substr(0, 3).to_lower(), n, int(cible.get(sp, 0))])
		tot_rev += rev
		tot_sold += sold
		tot_dem += dem
		tot_stock += st_n
		if dem > 0 and sold < dem:
			ruptures += 1
		var ups := "★".repeat(int(empire.speak_lvl(k, "prestige"))) + "+".repeat(int(empire.speak_lvl(k, "places")))
		var who := "toi"
		if org != null and org.manages(k):
			who = "capo"
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		var kk: String = k
		var nb := _btn("%s %s" % [String(ED.DISTRICTS[k]["nom"]), ups], func(): _goto_bar(kk), 12)
		nb.custom_minimum_size.x = 230
		nb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		r.add_child(nb)
		r.add_child(_fixed(_lbl(String(ED.CITIES[empire.city_of(k)]["nom"]), 12, CREAM), 120))
		r.add_child(_fixed(_lbl("bar légal" if legal else "speakeasy", 12, Color(0.55, 0.9, 0.5) if legal else Color(1.0, 0.7, 0.4)), 120))
		r.add_child(_fixed(_lbl(_usd(rev), 13, Color(0.55, 0.9, 0.5) if legal else Color(1.0, 0.7, 0.4)), 120))
		r.add_child(_fixed(_lbl("%d / %d" % [sold, dem], 13, Color(1, 0.5, 0.4) if dem > 0 and sold < dem else CREAM), 130))
		r.add_child(_fixed(_lbl(", ".join(parts) if not parts.is_empty() else "vide", 11, MUTED if st_n > 0 else Color(1, 0.5, 0.4)), 260))
		r.add_child(_fixed(_lbl(who, 12, GOLD if who == "capo" else MUTED), 110))
		box.add_child(r)
	box.add_child(HSeparator.new())
	box.add_child(_lbl("Total : %d bars · %s hier · %d / %d bouteilles vendues · %d bouteilles en stock · %d en rupture" % [list.size(), _usd(tot_rev), tot_sold, tot_dem, tot_stock, ruptures], 15, GOLD))
	box.add_child(_wrap("Stock : bouteilles en stock / quantité visée. Vert : bar légal (argent propre). Orange : speakeasy (argent sale). « capo » : le caporegime de la ville gère les commandes. Clique sur un nom pour l'ouvrir sur la carte.", 11, MUTED))


func _goto_bar(k: String) -> void:
	close_office()
	empire.city = empire.city_of(k)
	empire.sel = k
	empire.open("carte")


func _wh_overflow() -> void:
	# au-delà du stock maximum, le grossiste Kaminski emporte le surplus de production
	if not warehouse_owned or wh_max.is_empty():
		return
	var total := 0.0
	var parts := []
	for sp in wh_max:
		var mx := int(wh_max[sp])
		var n := int(wh_bottles.get(sp, 0)) - mx
		if mx <= 0 or n <= 0:
			continue
		wh_bottles[sp] = mx
		var gain := wholesale_price(sp) * n
		var tax := gain * D.LICENSE_TAX if licensed else 0.0
		money += gain - tax
		book("ventes", gain - tax)
		if not licensed:
			empire.dirty_income(gain)
		heat = minf(100.0, heat + n * 0.05 * heat_mult())
		total += gain - tax
		parts.append("%d %s" % [n, String(D.SPIRIT_NAME[sp]).to_lower()])
	if total <= 0.0:
		return
	storage_dirty = true
	_float_text(Vector3(WH_X, 4.5, -7.0), "Surplus vendu +%s" % _usd(total), Color(0.6, 1.0, 0.5))
	_refresh_office()


func set_wh_max(sp: String, d: int) -> void:
	wh_max[sp] = clampi(int(wh_max.get(sp, 0)) + d, 0, 2000)
	_wh_overflow()
	_refresh_office()


func sell_bottles(sp: String, loc: String, n: int) -> void:
	var have := int(verres[sp] / 10) if loc == "cave" else int(wh_bottles[sp])
	n = mini(n, have)
	if n <= 0:
		return
	if loc == "cave":
		verres[sp] -= n * 10
	else:
		wh_bottles[sp] = int(wh_bottles[sp]) - n
	var gain := wholesale_price(sp) * n
	var tax := gain * D.LICENSE_TAX if licensed else 0.0
	money += gain - tax
	book("ventes", gain - tax)
	if not licensed:
		empire.dirty_income(gain)
	heat = minf(100.0, heat + n * 0.05 * heat_mult())
	xp_gain("commande", maxf(0.5, n / 12.0))
	storage_dirty = true
	play_sfx("cash", -6.0)
	show_banner("Le grossiste Kaminski emporte %d bouteille(s) de %s : +%s." % [n, D.SPIRIT_NAME[sp].to_lower(), _usd(gain - tax)])
	_refresh_office()


# ------------------------------------------------------------------ tripot clandestin (arrière-cour)

func buy_tripot() -> void:
	if tripot or annex_level < 1 or dirty_cash() < D.TRIPOT_PRICE:
		return
	pay_dirty(D.TRIPOT_PRICE)
	tripot = true
	_build_annex()
	xp_gain("investissement")
	focus_annex()
	show_banner("Un tripot clandestin s'installe dans la cour : poker et dés de 21 h à 3 h.")
	_refresh_office()


func buy_stand_tir() -> void:
	if stand_tir or annex_level < 1 or money < D.STAND_TIR_PRICE:
		return
	money -= D.STAND_TIR_PRICE
	stand_tir = true
	play_sfx("cash")
	xp_gain("investissement")
	show_banner("Un stand de tir s'installe au fond de la cour : entraîne tes hommes depuis le Bureau (onglet de l'arrière-cour).")
	_refresh_office()


func tripot_open() -> bool:
	if not tripot or closed_until > 0.0:
		return false
	if flics != null and flics.lying_low():
		return false
	var h := hour()
	return h >= 21.0 or h < 3.0


func _tripot_hour() -> void:
	var open := tripot_open()
	while open and gamblers.size() < 4:
		var i := gamblers.size()
		var g = _make_walker(_pick_ctype())
		people.erase(g)
		g.state = "idle"
		var ang := i * PI / 2.0
		g.position = Vector3(-1.2 + sin(ang) * 1.1, 0, D.ANNEX_Z + 2.6 + cos(ang) * 1.1)
		g.rotation.y = ang + PI
		g.sit(true)
		gamblers.append(g)
	if not open:
		for g2 in gamblers:
			if is_instance_valid(g2):
				g2.queue_free()
		gamblers.clear()
		return
	var rake := 4.0 * D.TRIPOT_RAKE * era_price_mult() * (1.0 + 0.08 * sk("charisme")) * (1.15 if pol.law("jeux") else 1.0)
	money += rake
	book("tripot", rake)
	today["salon"] += rake
	empire.dirty_income(rake)
	if not pol.law("jeux"):
		heat = minf(100.0, heat + 0.3 * heat_mult() * (flics.heat_x() if flics != null else 1.0))
	xp_gain("tripot")
	if view_level == 0:
		_float_text(Vector3(-1.2, 2.2, D.ANNEX_Z + 2.6), "Tripot +%s" % _usd(rake), Color(0.6, 1, 0.5))


# ================================================================== SAUVEGARDE

func save_game() -> bool:
	if in_title:
		return false
	var objs := []
	for o in placed:
		objs.append({"type": o["type"], "loc": o["loc"], "cx": o["cell"].x, "cy": o["cell"].y, "rot": o["rot"], "still": o["still"]})
	var data := {
		"version": 4, "money": money, "game_min": game_min, "day": day, "verres": verres, "prices": prices,
		"staff": staff, "raw": raw, "wh_bottles": wh_bottles, "warehouse_owned": warehouse_owned, "own_trucks": own_trucks, "own_semis": own_semis,
		"heat": heat, "satisfaction": satisfaction, "reputation": reputation, "is_open": is_open, "objects": objs, "wh_shift": WH_SHIFT,
		"cal_days": cal_days, "cal_step": cal_step, "events_seen": events_seen, "licensed": licensed, "weather": weather, "ads": ads_active, "annex_level": annex_level, "tripot": tripot, "stand_tir": stand_tir, "casino": casino, "casino_tables": casino_tables, "wh_ext": wh_ext, "brasserie": brewery, "aire_camions": truck_yard, "wh_targets": wh_targets, "ledger": ledger, "wh_auto": wh_auto, "wh_max": wh_max, "parking": parking, "parking_ext": parking_ext, "salon_up": salon_up, "vitres": _broken_list(), "empire": empire.save_data(), "campagne": story.save_data(), "politique": pol.save_data(), "trafics": traf.save_data(), "annees50": fif.save_data(), "annees40": f40.save_data(), "journal": jrn.save_data(), "annees60": s60.save_data(), "coups": coups.save_data(), "quartier": qrt.save_data(), "organisation": org.save_data(), "vegas_chantier": strip.save_data(), "bourse": bourse.save_data(), "menaces": menace.save_data(), "europe": eur.save_data(), "apres_guerre": apg.save_data(), "presidence": pres.save_data(), "zurich": zur.save_data(), "armes": armes.save_data(), "ancien_entrepot": hq.save_data(), "police_rue": flics.save_data(), "detective": det.save_data(), "affaires_speciales": spx.save_data(), "suivi": suivi.save_data(), "chronologie": chrono.save_data(), "transport": trans.save_data(), "notifications": notifs.save_data(), "escorte": escort.save_data(), "berlin": berlin.save_data(), "exports": exports.save_data(), "negoce": neg.save_data(), "chroniques": chr.save_data(), "fetes": fet.save_data(), "villa_garage": vg.save_data(), "garage_recel": rg.save_data(), "delegation": dlg.save_data(), "manoir": mnr.save_data(), "pots_de_vin": bribes.save_data(), "comptes": 2, "renovation": reno.save_data(), "commerces": com.save_data(), "marque": brand.save_data(), "mairie": civ.save_data(), "dynastie": dyn.save_data(), "mods": mods, "news_on": daily_news_on, "unes_reportees": news_later, "car_news": car_news_seen, "advisor_on": advisor_on, "stats": stats, "objectifs": objectives_done, "finances": finance_hist, "money_start": money_start, "staff_people": staff_people, "quality": quality, "bar_ext": bar_ext, "etage": etage, "cave_ext": cave_ext, "bar_target": bar_target, "decor": decor, "decor_owned": decor_owned, "salon_gift_day": salon_gift_day, "police_prot_until": police_prot_until, "cabaret": cabaret, "act": act,
		"cargaisons": transit_save(),
	}
	return write_save_atomic(save_path, JSON.stringify(data, "  "))


# Écriture sûre : on écrit d'abord un fichier temporaire, on le relit pour vérifier qu'il est complet,
# on garde l'ancienne sauvegarde valide en « .bak », puis on remplace. Un plantage ou un disque plein
# en cours d'écriture ne peut plus abîmer la sauvegarde existante.
var last_save_error := ""


static func backup_path(p: String) -> String:
	return p + ".bak"


static func read_save_dict(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = parsed
	if not d.has("money") or not d.has("day"):
		return {}
	return d


func write_save_atomic(p: String, text: String) -> bool:
	last_save_error = ""
	var tmp := p + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		last_save_error = "impossible d'ouvrir le fichier (%s)" % error_string(FileAccess.get_open_error())
		return false
	f.store_string(text)
	var werr := f.get_error()
	f.close()
	if werr != OK or read_save_dict(tmp).is_empty():
		last_save_error = "écriture incomplète (%s)" % error_string(werr if werr != OK else ERR_FILE_CORRUPT)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return false
	var g_main := ProjectSettings.globalize_path(p)
	var g_tmp := ProjectSettings.globalize_path(tmp)
	if not read_save_dict(p).is_empty():
		# l'actuelle est valide : elle devient la copie de secours
		DirAccess.copy_absolute(g_main, ProjectSettings.globalize_path(backup_path(p)))
	elif FileAccess.file_exists(p):
		# l'actuelle est illisible : on la met de côté sans toucher à la copie de secours
		DirAccess.copy_absolute(g_main, g_main + ".illisible")
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(g_main)
	var rerr := DirAccess.rename_absolute(g_tmp, g_main)
	if rerr != OK:
		rerr = DirAccess.copy_absolute(g_tmp, g_main)
		DirAccess.remove_absolute(g_tmp)
	if rerr != OK or read_save_dict(p).is_empty():
		last_save_error = "remplacement impossible (%s)" % error_string(rerr if rerr != OK else ERR_FILE_CORRUPT)
		return false
	return true


# Récupère la dernière version valide d'un emplacement (copie de secours -> sauvegarde principale).
func recover_slot(n: int) -> bool:
	var p := slot_path(n)
	if read_save_dict(backup_path(p)).is_empty():
		return false
	if FileAccess.file_exists(p):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(p), ProjectSettings.globalize_path(p) + ".illisible")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	return DirAccess.copy_absolute(ProjectSettings.globalize_path(backup_path(p)), ProjectSettings.globalize_path(p)) == OK


func load_game() -> bool:
	if in_title or not FileAccess.file_exists(save_path):
		return false
	var d: Dictionary = read_save_dict(save_path)
	if d.is_empty():
		return false
	money = float(d.get("money", money))
	var old_accounts := not d.has("comptes")
	game_min = float(d.get("game_min", game_min))
	day = int(d.get("day", day))
	for sp in D.SPIRITS:
		verres[sp] = int(d.get("verres", {}).get(sp, verres[sp]))
		prices[sp] = float(d.get("prices", {}).get(sp, prices[sp]))
		wh_bottles[sp] = int(d.get("wh_bottles", {}).get(sp, 0))
		quality[sp] = clampf(float(d.get("quality", {}).get(sp, 1.0)), 0.6, 1.6)
	for k in staff:
		staff[k] = int(d.get("staff", {}).get(k, staff[k]))
	for loc in ["cave", "entrepot"]:
		for k in D.RAW_KEYS:
			raw[loc][k] = int(d.get("raw", {}).get(loc, {}).get(k, 0))
	warehouse_owned = bool(d.get("warehouse_owned", false))
	own_trucks = int(d.get("own_trucks", 0))
	own_semis = int(d.get("own_semis", 0))
	heat = float(d.get("heat", 0.0))
	satisfaction = float(d.get("satisfaction", 0.7))
	reputation = float(d.get("reputation", 1.0))
	is_open = bool(d.get("is_open", true))
	cal_days = int(d.get("cal_days", cal_days))
	cal_step = int(d.get("cal_step", 0))
	if not D.CAL_STEPS.has(cal_step):
		cal_step = 0
	events_seen = []
	for e in d.get("events_seen", []):
		events_seen.append(int(e))
	licensed = bool(d.get("licensed", false))
	annex_level = clampi(int(d.get("annex_level", 0)), 0, 2)
	tripot = bool(d.get("tripot", false)) and annex_level >= 1
	stand_tir = bool(d.get("stand_tir", false)) and annex_level >= 1
	casino = bool(d.get("casino", false))
	wh_ext = bool(d.get("wh_ext", false))
	brewery = bool(d.get("brasserie", false))
	truck_yard = bool(d.get("aire_camions", false))
	wh_auto = bool(d.get("wh_auto", true))
	wh_max = {}
	var wm = d.get("wh_max", {})
	if typeof(wm) == TYPE_DICTIONARY:
		for wk2 in wm:
			wh_max[String(wk2)] = int(wm[wk2])
	ledger = {}
	var lg = d.get("ledger", {})
	if typeof(lg) == TYPE_DICTIONARY:
		for lk in lg:
			ledger[String(lk)] = float(lg[lk])
	wh_targets = {}
	var wt = d.get("wh_targets", {})
	if typeof(wt) == TYPE_DICTIONARY:
		for wk in wt:
			if D.RAW_KEYS.has(String(wk)) and int(wt[wk]) > 0:
				wh_targets[String(wk)] = int(wt[wk])
	parking = bool(d.get("parking", false))
	parking_ext = bool(d.get("parking_ext", false))
	salon_up = []
	for su in d.get("salon_up", []):
		if D.SALON_UPGRADES.has(String(su)):
			salon_up.append(String(su))
	for vi in d.get("vitres", []):
		if int(vi) >= 0 and int(vi) < glass_panes.size():
			_break_glass(glass_panes[int(vi)], false)
	casino_tables = []
	for ck in d.get("casino_tables", []):
		if D.CASINO_TABLES.has(String(ck)):
			casino_tables.append(String(ck))
	if casino and casino_tables.is_empty():
		casino_tables = ["roulette"]
	daily_news_on = bool(d.get("news_on", true))
	news_later = []
	for nl in d.get("unes_reportees", []):
		if typeof(nl) == TYPE_DICTIONARY and nl.has("e"):
			news_later.append(nl)
	car_news_seen = []
	car_news_init = d.has("car_news")
	for cn in d.get("car_news", []):
		car_news_seen.append(String(cn))
	advisor_on = bool(d.get("advisor_on", true))
	bar_ext = bool(d.get("bar_ext", false))
	etage = bool(d.get("etage", false))
	cave_ext = bool(d.get("cave_ext", false)) and bar_ext
	var dec_d = d.get("decor", {})
	if typeof(dec_d) == TYPE_DICTIONARY:
		for dk in dec_d:
			if D.DECOR.has(dk) and D.DECOR[dk]["options"].has(dec_d[dk]):
				decor[dk] = String(dec_d[dk])
	salon_gift_day = int(d.get("salon_gift_day", 0))
	police_prot_until = int(d.get("police_prot_until", 0))
	decor_owned = []
	for dko in d.get("decor_owned", []):
		decor_owned.append(String(dko))
	var bt_d = d.get("bar_target", {})
	if typeof(bt_d) == TYPE_DICTIONARY:
		for btk in bt_d:
			if bar_target.has(btk):
				bar_target[btk] = clampi(int(bt_d[btk]), 0, 300)
	cabaret = bool(d.get("cabaret", false)) and bar_ext
	act = String(d.get("act", ""))
	if not ED.ACTS.has(act):
		act = ""
	stats = {}
	var stats_d: Dictionary = d.get("stats", {})
	for sk_name in stats_d:
		stats[sk_name] = int(stats_d[sk_name])
	staff_people = {}
	var sp_d = d.get("staff_people", {})
	if typeof(sp_d) == TYPE_DICTIONARY:
		for kind_k in sp_d:
			if staff.has(kind_k):
				var lst := []
				for e in sp_d[kind_k]:
					lst.append({"nom": String(e.get("nom", "?")), "trait": String(e.get("trait", ""))})
				staff_people[kind_k] = lst
	finance_hist = []
	for fr in d.get("finances", []):
		if typeof(fr) == TYPE_DICTIONARY and fr.has("net"):
			finance_hist.append(fr)
	money_start = float(d.get("money_start", -1.0))
	objectives_done = []
	for oid in d.get("objectifs", []):
		objectives_done.append(String(oid))
	mods = []
	for md in d.get("mods", []):
		if typeof(md) == TYPE_DICTIONARY and md.has("effets"):
			mods.append({"titre": String(md.get("titre", "")), "until": int(md.get("until", 0)), "effets": md["effets"]})
	var emp_d = d.get("empire", {})
	if typeof(emp_d) == TYPE_DICTIONARY:
		empire.load_data(emp_d)
	var pol_d = d.get("politique", {})
	if typeof(pol_d) == TYPE_DICTIONARY:
		pol.load_data(pol_d)
	var dy_d = d.get("dynastie", {})
	if typeof(dy_d) == TYPE_DICTIONARY:
		dyn.load_data(dy_d)
	var tr_d = d.get("trafics", {})
	if typeof(tr_d) == TYPE_DICTIONARY:
		traf.load_data(tr_d)
	for gk in [["organisation", org], ["vegas_chantier", strip], ["bourse", bourse], ["menaces", menace], ["europe", eur], ["apres_guerre", apg], ["presidence", pres], ["zurich", zur], ["armes", armes], ["ancien_entrepot", hq], ["police_rue", flics], ["detective", det], ["affaires_speciales", spx], ["suivi", suivi], ["chronologie", chrono], ["transport", trans], ["notifications", notifs], ["escorte", escort], ["berlin", berlin], ["exports", exports], ["negoce", neg], ["chroniques", chr], ["fetes", fet], ["villa_garage", vg], ["garage_recel", rg], ["delegation", dlg], ["manoir", mnr], ["pots_de_vin", bribes]]:
		var gd = d.get(gk[0], {})
		if typeof(gd) == TYPE_DICTIONARY:
			gk[1].load_data(gd)
	if c3d != null and empire.city_open("vegas"):
		c3d.rebuild("vegas")
	var q_d = d.get("quartier", {})
	if typeof(q_d) == TYPE_DICTIONARY:
		qrt.load_data(q_d)
	var cp_d = d.get("coups", {})
	if typeof(cp_d) == TYPE_DICTIONARY:
		coups.load_data(cp_d)
	var s6_d = d.get("annees60", {})
	if typeof(s6_d) == TYPE_DICTIONARY:
		s60.load_data(s6_d)
	var j_d = d.get("journal", {})
	if typeof(j_d) == TYPE_DICTIONARY:
		jrn.load_data(j_d)
	var f4_d = d.get("annees40", {})
	if typeof(f4_d) == TYPE_DICTIONARY:
		f40.load_data(f4_d)
	var f_d = d.get("annees50", {})
	if typeof(f_d) == TYPE_DICTIONARY:
		fif.load_data(f_d)
	var br_d = d.get("marque", {})
	if typeof(br_d) == TYPE_DICTIONARY:
		brand.load_data(br_d)
	var cv_d = d.get("mairie", {})
	if typeof(cv_d) == TYPE_DICTIONARY and not cv_d.is_empty():
		civ.load_data(cv_d)
	elif String(pol.mayor) != "neutre" and String(pol.mayor_name) != "":
		# très ancienne sauvegarde : on reprend le maire de l'ancien système d'élections
		civ.mayor = String(pol.mayor_name)
		civ.mayor_type = "reforme" if pol.mayor == "reforme" else "machine"
		civ.relation = "allie" if pol.mayor == "ami" else "neutre"
	if old_accounts and empire != null:
		empire.dirty = minf(float(empire.dirty), maxf(money, 0.0))
		money -= float(empire.dirty)
	var rn_d = d.get("renovation", {})
	if typeof(rn_d) == TYPE_DICTIONARY and not rn_d.is_empty():
		reno.load_data(rn_d)
	else:
		reno.apply(reno.decade())                     # ancienne sauvegarde : la rue est directement à la mode de son époque
	cargo_restore = []
	var cg = d.get("cargaisons", [])
	if typeof(cg) == TYPE_ARRAY:
		for c in cg:
			if typeof(c) == TYPE_DICTIONARY:
				cargo_restore.append(c)
	var co_d = d.get("commerces", {})
	if typeof(co_d) == TYPE_DICTIONARY:
		com.load_data(co_d)
	else:
		com.rebuild()
	var st_d = d.get("campagne", {})
	if typeof(st_d) == TYPE_DICTIONARY:
		story.load_data(st_d)
	weather = String(d.get("weather", "clair"))
	ads_active = []
	for a in d.get("ads", []):
		if D.ADS.has(a):
			ads_active.append(String(a))
	var shift_x: int = WH_SHIFT - int(d.get("wh_shift", 0))     # l'entrepôt a été déplacé : on décale les appareils des anciennes parties
	for od in d.get("objects", []):
		var type: String = od.get("type", "")
		if not D.PLACEABLES.has(type):
			continue
		var ocx := int(od.get("cx", 0)) + (shift_x if String(od.get("loc", "bar")) == "entrepot" else 0)
		var o := place_object(type, od.get("loc", "bar"), Vector2i(ocx, int(od.get("cy", 0))), int(od.get("rot", 0)), false)
		var st = od.get("still", null)
		if o["still"] != null and typeof(st) == TYPE_DICTIONARY:
			o["still"]["recipe"] = st.get("recipe", "gin")
			o["still"]["running"] = bool(st.get("running", false))
			o["still"]["t"] = float(st.get("t", 0.0))
			o["still"]["auto"] = bool(st.get("auto", true))
	build_backstage()
	move_cave_stock()
	update_veteran_sign()
	return true


# Au lancement (et à l'achat de l'entrepôt) : tout le stock du sous-sol part à l'entrepôt.
func move_cave_stock() -> void:
	if not warehouse_owned:
		return
	var moved: Array = []
	for k in raw["cave"].keys():
		var n := int(raw["cave"][k])
		if n <= 0:
			continue
		raw["entrepot"][k] = int(raw["entrepot"].get(k, 0)) + n
		raw["cave"][k] = 0
		moved.append("%d %s" % [n, String(k)])
	if moved.is_empty():
		return
	print("Stock du sous-sol déplacé à l'entrepôt : ", ", ".join(moved))
	show_banner("Stock du sous-sol déplacé à l'entrepôt : " + ", ".join(moved))


func reload_save() -> void:
	get_tree().reload_current_scene()


# ================================================================== INTERFACE

const GOLD := Color(0.91, 0.78, 0.45)
const CREAM := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.66, 0.6, 0.48)


func _style(bg: Color, border: Color) -> StyleBoxFlat:
	# panneau art déco : laque noire, filet doré, coins vifs ; le second filet est dessiné juste à l'extérieur (ombre dorée sans flou)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.055, 0.045, maxf(0.9, bg.a))
	sb.border_color = Color(0.79, 0.64, 0.29) if border.a > 0.0 else border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(0)
	sb.set_content_margin_all(12)
	sb.shadow_color = Color(0.79, 0.64, 0.29, 0.55)
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(4, 4)
	return sb


func _lbl(text: String, size := 16, col := CREAM) -> Label:
	var l := Label.new()
	l.text = agent_fix(text)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if size >= 18 and title_font != null:
		l.add_theme_font_override("font", title_font)       # les titres en Limelight
	elif ui_font != null:
		l.add_theme_font_override("font", ui_font)
	return l


func _btn(text: String, cb: Callable, size := 15) -> Button:
	var b := Button.new()
	b.text = agent_fix(text)
	if ui_font != null:
		b.add_theme_font_override("font", ui_font)
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	b.mouse_entered.connect(_btn_tip.bind(b))
	_btn_dress.call_deferred(b)
	return b


## un bouton payé en argent sale, ou « sale d'abord, puis propre » : la pastille suit le vrai mode de paiement
func pay_tag(b: Button, kind: String) -> Button:
	b.set_meta("pay", kind)
	return b


func _btn_s(text: String, cb: Callable, size := 15) -> Button:
	return pay_tag(_btn(text, cb, size), "sale")


func _btn_m(text: String, cb: Callable, size := 15) -> Button:
	return pay_tag(_btn(text, cb, size), "mixte")


func _btn_pay_kind(b: Button) -> String:
	var k := String(b.get_meta("pay", ""))
	if k != "":
		return k
	return "sale" if b.text.to_lower().find("sale") >= 0 else "propre"


var _price_re: RegEx


func _price_in(t: String) -> float:
	var i := t.find("$")
	if i >= 0 and i + 1 < t.length() and not (t[i + 1] >= "0" and t[i + 1] <= "9"):
		# « 1 500 $ » : le montant avant le symbole
		if _price_re == null:
			_price_re = RegEx.new()
			_price_re.compile("(\\d[\\d  ]*)\\s?\\$")
		var m := _price_re.search(t)
		if m != null:
			return float(m.get_string(1).replace(" ", "").replace(" ", ""))
		return -1.0
	if i < 0 or i + 1 >= t.length():
		return -1.0
	var num := ""
	var j := i + 1
	while j < t.length() and ((t[j] >= "0" and t[j] <= "9") or t[j] == ","):
		num += t[j]
		j += 1
	return float(num.replace(",", "."))


func _dot(col: Color) -> Texture2D:
	var key := col.to_html()
	if not _dot_tex.has(key):
		var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
		for y in 12:
			for x in 12:
				var d := Vector2(x - 5.5, y - 5.5).length()
				img.set_pixel(x, y, Color(col.r, col.g, col.b, clampf(5.2 - d, 0.0, 1.0)))
		_dot_tex[key] = ImageTexture.create_from_image(img)
	return _dot_tex[key]


const PAY_TIPS := {"sale": "Payé en argent sale", "propre": "Payé en argent propre", "mixte": "Payé en argent sale d'abord, puis en propre s'il n'y en a pas assez", "partage": "En partie en argent propre, en partie en argent sale"}


func _btn_dress(b: Button) -> void:
	# une pastille verte (argent propre) ou rouge (argent sale) devant chaque bouton qui coûte quelque chose
	if not is_instance_valid(b) or b.icon != null:
		return
	if _price_in(b.text) < 0.0 and not b.has_meta("pay"):
		return
	var kind := _btn_pay_kind(b)
	b.icon = _dot(Color(1.0, 0.38, 0.32) if kind == "sale" else (Color(1.0, 0.68, 0.25) if kind == "mixte" or kind == "partage" else Color(0.45, 0.88, 0.45)))
	if b.tooltip_text == "":
		b.tooltip_text = PAY_TIPS[kind]
		b.set_meta("auto_tip", true)


func _btn_tip(b: Button) -> void:
	# un bouton grisé dit pourquoi : il manque tant d'argent, ou une condition n'est pas remplie
	if not is_instance_valid(b):
		return
	if b.tooltip_text != "" and not b.has_meta("auto_tip"):
		return
	var price := _price_in(b.text)
	var kind := _btn_pay_kind(b)
	var base := ""
	if price >= 0.0 or b.has_meta("pay"):
		base = PAY_TIPS[kind]
	if not b.disabled:
		b.tooltip_text = base
	elif price >= 0.0:
		var have: float = dirty_cash() if kind == "sale" else (money if kind == "propre" else dirty_cash() + maxf(0.0, money))
		if price > have + 0.01:
			b.tooltip_text = "Il manque %s d'argent %s." % [_usd(price - have), {"sale": "sale", "propre": "propre", "mixte": "(sale et propre)", "partage": "(sale et propre)"}[kind]]
		else:
			b.tooltip_text = "Pas disponible pour l'instant : une condition n'est pas remplie (voir le texte juste en dessous)."
	else:
		b.tooltip_text = "Pas disponible pour l'instant : une condition n'est pas remplie (voir le texte juste en dessous)."
	b.set_meta("auto_tip", true)


func _panel(parent: Node) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(Color(0.08, 0.06, 0.04, 0.94), Color(0.79, 0.64, 0.29)))
	parent.add_child(p)
	return p


func _sbox(bg: Color, border: Color, bw := 1, radius := 5, mx := 10.0, my := 5.0) -> StyleBoxFlat:
	var x := StyleBoxFlat.new()
	x.bg_color = bg
	x.border_color = border
	x.set_border_width_all(bw)
	x.set_corner_radius_all(radius)
	x.content_margin_left = mx
	x.content_margin_right = mx
	x.content_margin_top = my
	x.content_margin_bottom = my
	return x


var ui_font: Font                     # police des menus (Poiret One, un peu épaissie)
var title_font: Font                  # police des titres (Limelight)
var np_fonts := {}                    # polices des journaux (gothic, serif, serif_b, serif_i, type, cond)
var np_mode := "local"
var last_paper_min := -99999.0          # quand le dernier journal s'est ouvert (minutes de jeu)
var in_rollover := false                # pendant le passage de 6 h : les Unes attendent que le journal du matin soit lu
var news_later: Array = []              # Unes reportées de quelques heures : {"at": minute de jeu, "e": journal}


func _font_file(path: String) -> Font:
	# d'abord la ressource importée par l'éditeur ; à défaut, lecture directe du fichier .ttf
	var f = load(path) if ResourceLoader.exists(path) else null
	if f is Font:
		return f
	var ff := FontFile.new()
	if ff.load_dynamic_font(path) == OK:
		return ff
	return null


func _load_fonts() -> void:
	if ui_font != null:
		return
	var body := _font_file("res://assets/fonts/PoiretOne-Regular.ttf")
	if body != null:
		var fv := FontVariation.new()
		fv.base_font = body
		fv.variation_embolden = 0.55          # la Poiret One est très fine : on l'épaissit pour la lisibilité
		ui_font = fv
		ThemeDB.fallback_font = fv            # pour tous les textes, même ceux qui n'héritent pas du thème
	title_font = _font_file("res://assets/fonts/Limelight-Regular.ttf")
	# les deux journaux : la Gazette du quartier (gothique et didone) et « Minuit Chicago » (linéale condensée, machine à écrire)
	np_fonts["gothic"] = _font_file("res://assets/fonts/UnifrakturMaguntia-Book.ttf")
	np_fonts["serif"] = _font_file("res://assets/fonts/OldStandard-Regular.ttf")
	np_fonts["serif_b"] = _font_file("res://assets/fonts/OldStandard-Bold.ttf")
	np_fonts["serif_i"] = _font_file("res://assets/fonts/OldStandard-Italic.ttf")
	np_fonts["type"] = _font_file("res://assets/fonts/SpecialElite-Regular.ttf")
	var osw := _font_file("res://assets/fonts/Oswald.ttf")
	if osw != null:
		var ob := FontVariation.new()
		ob.base_font = osw
		ob.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
		np_fonts["cond"] = ob


func _ui_theme() -> Theme:
	# thème art déco : laque noire, filets dorés, onglet actif plein d'or, polices Poiret One et Limelight
	_load_fonts()
	var t := Theme.new()
	if ui_font != null:
		t.default_font = ui_font
	t.default_font_size = 15
	var cream := Color(0.94, 0.89, 0.76)
	var ink := Color(0.06, 0.055, 0.045)
	var gold := Color(0.79, 0.64, 0.29)
	var gold_hi := Color(0.89, 0.74, 0.36)
	var bronze := Color(0.23, 0.18, 0.09)
	for ty in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", ty, _sbox(Color(ink.r, ink.g, ink.b, 0.95), gold, 1, 0))
		t.set_stylebox("hover", ty, _sbox(bronze, gold_hi, 1, 0))
		t.set_stylebox("pressed", ty, _sbox(gold, gold_hi, 1, 0))
		t.set_stylebox("hover_pressed", ty, _sbox(gold_hi, Color(1.0, 0.9, 0.6), 1, 0))
		t.set_stylebox("disabled", ty, _sbox(Color(0.07, 0.065, 0.055, 0.8), Color(0.29, 0.25, 0.16), 1, 0))
		t.set_stylebox("focus", ty, StyleBoxEmpty.new())
		t.set_color("font_color", ty, cream)
		t.set_color("font_hover_color", ty, Color(1.0, 0.95, 0.82))
		t.set_color("font_pressed_color", ty, ink)
		t.set_color("font_hover_pressed_color", ty, ink)
		t.set_color("font_disabled_color", ty, Color(0.43, 0.39, 0.31))
	# onglets principaux : rectangle doré plein pour l'onglet actif
	t.set_type_variation("MainTab", "Button")
	t.set_stylebox("normal", "MainTab", _sbox(Color(ink.r, ink.g, ink.b, 0.9), Color(0.43, 0.35, 0.17), 1, 0, 14.0, 6.0))
	t.set_stylebox("hover", "MainTab", _sbox(bronze, gold, 1, 0, 14.0, 6.0))
	t.set_stylebox("pressed", "MainTab", _sbox(gold, gold_hi, 1, 0, 14.0, 6.0))
	t.set_stylebox("hover_pressed", "MainTab", _sbox(gold_hi, gold_hi, 1, 0, 14.0, 6.0))
	t.set_color("font_color", "MainTab", cream)
	t.set_color("font_pressed_color", "MainTab", ink)
	t.set_color("font_hover_pressed_color", "MainTab", ink)
	if title_font != null:
		t.set_font("font", "MainTab", title_font)
	# sous-onglets : texte simple, l'actif souligné d'or
	t.set_type_variation("SubTab", "Button")
	t.set_stylebox("normal", "SubTab", _sbox(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 10.0, 3.0))
	t.set_stylebox("hover", "SubTab", _sbox(Color(bronze.r, bronze.g, bronze.b, 0.7), Color(0, 0, 0, 0), 0, 0, 10.0, 3.0))
	var sub_on: StyleBoxFlat = _sbox(Color(0, 0, 0, 0), gold_hi, 0, 0, 10.0, 3.0)
	sub_on.border_width_bottom = 2
	t.set_stylebox("pressed", "SubTab", sub_on)
	t.set_stylebox("hover_pressed", "SubTab", sub_on)
	t.set_color("font_color", "SubTab", Color(0.73, 0.65, 0.48))
	t.set_color("font_hover_color", "SubTab", cream)
	t.set_color("font_pressed_color", "SubTab", gold_hi)
	t.set_color("font_hover_pressed_color", "SubTab", gold_hi)
	# cases à cocher, menus déroulants, listes
	for cb in ["CheckBox", "CheckButton"]:
		t.set_color("font_color", cb, cream)
		t.set_color("font_hover_color", cb, Color(1.0, 0.95, 0.82))
		t.set_color("font_pressed_color", cb, gold_hi)
	t.set_stylebox("panel", "PopupMenu", _sbox(Color(ink.r, ink.g, ink.b, 0.98), gold, 1, 0, 8.0, 6.0))
	t.set_stylebox("hover", "PopupMenu", _sbox(bronze, Color(0, 0, 0, 0), 0, 0))
	t.set_color("font_color", "PopupMenu", cream)
	t.set_color("font_hover_color", "PopupMenu", Color(1.0, 0.92, 0.7))
	# séparateurs, barres de défilement, champs de saisie, infobulles
	var line := StyleBoxLine.new()
	line.color = Color(0.43, 0.35, 0.17, 0.9)
	line.thickness = 1
	t.set_stylebox("separator", "HSeparator", line)
	t.set_constant("separation", "HSeparator", 10)
	for sb in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", sb, _sbox(Color(0.08, 0.07, 0.05, 0.6), Color(0, 0, 0, 0), 0, 0, 3.0, 3.0))
		for st in ["grabber", "grabber_highlight", "grabber_pressed"]:
			t.set_stylebox(st, sb, _sbox(gold_hi if st != "grabber" else gold, Color(0, 0, 0, 0), 0, 0, 3.0, 3.0))
	for le in ["LineEdit", "SpinBox"]:
		t.set_stylebox("normal", le, _sbox(Color(ink.r, ink.g, ink.b, 0.95), Color(0.43, 0.35, 0.17), 1, 0))
		t.set_stylebox("focus", le, _sbox(Color(ink.r, ink.g, ink.b, 0.95), gold_hi, 1, 0))
		t.set_color("font_color", le, cream)
	t.set_stylebox("panel", "TooltipPanel", _sbox(Color(ink.r, ink.g, ink.b, 0.97), gold, 1, 0, 10.0, 6.0))
	t.set_color("font_color", "TooltipLabel", cream)
	t.set_color("font_color", "Label", cream)
	t.set_stylebox("panel", "PanelContainer", _style(Color(ink.r, ink.g, ink.b, 0.94), gold))
	return t


func _decorate(box: Container) -> void:
	# titres de section des menus : soulignés d'un filet doré
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0, 0, 0, 0)
	st.border_color = Color(0.85, 0.68, 0.32, 0.45)
	st.border_width_bottom = 1
	st.content_margin_bottom = 3
	st.content_margin_top = 6
	for ch in box.get_children():
		if ch is Label and ch.get_theme_font_size("font_size") >= 18:
			ch.add_theme_stylebox_override("normal", st)


func _tab_strip(parent: Control, items: Array, current: String, cb: Callable, variation := "SubTab", size := 14) -> void:
	# rangée d'onglets : items = [[id, libellé]] ; le bouton de l'onglet courant est enfoncé
	for it in items:
		var iid: String = it[0]
		var b := _btn(String(it[1]), func(): cb.call(iid), size)
		b.toggle_mode = true
		b.button_pressed = iid == current
		b.theme_type_variation = variation
		if variation == "MainTab" and title_font != null:
			b.add_theme_font_override("font", title_font)
		parent.add_child(b)


func _build_ui() -> void:
	get_tree().root.theme = _ui_theme()
	if ui_font != null:
		get_tree().root.add_theme_font_override("font", ui_font)
	var layer := CanvasLayer.new()
	add_child(layer)

	# ---------- en haut à gauche : argent, date, vitesse (compact)
	var top := _panel(layer)
	top.position = Vector2(12, 12)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 2)
	top.add_child(tv)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 14)
	tv.add_child(th)
	# deux comptes : argent propre en vert, argent sale en rouge
	var mbox := HBoxContainer.new()
	mbox.add_theme_constant_override("separation", 16)
	th.add_child(mbox)
	ui["money"] = _lbl("", 24, Color(0.45, 0.88, 0.45))
	ui["money"].tooltip_text = "Argent propre : achats légaux (commerces, immobilier, voitures, avocats…)"
	ui["money"].mouse_filter = Control.MOUSE_FILTER_PASS
	mbox.add_child(ui["money"])
	ui["money_dirty"] = _lbl("", 24, Color(1.0, 0.38, 0.32))
	ui["money_dirty"].tooltip_text = "Argent sale : achats illégaux (hommes, armes, pots-de-vin, contrebande…). Le blanchiment le transforme en argent propre."
	ui["money_dirty"].mouse_filter = Control.MOUSE_FILTER_PASS
	mbox.add_child(ui["money_dirty"])
	var speeds := HBoxContainer.new()
	speeds.add_theme_constant_override("separation", 2)
	ui["speed_btns"] = {}
	for s in [[0.0, "❚❚"], [1.0, "x1"], [2.0, "x2"], [4.0, "x4"], [8.0, "x8"]]:
		var sv: float = s[0]
		var sb2 := _btn(s[1], func(): set_speed(sv), 13)
		sb2.toggle_mode = true
		sb2.custom_minimum_size = Vector2(34, 0)
		ui["speed_btns"][sv] = sb2
		speeds.add_child(sb2)
	th.add_child(speeds)
	ui["clock"] = _lbl("", 14, CREAM)
	tv.add_child(ui["clock"])
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 8)
	tv.add_child(bh)
	ui["boss"] = _lbl("", 13, GOLD)
	bh.add_child(ui["boss"])
	ui["xp"] = ProgressBar.new()
	ui["xp"].show_percentage = false
	ui["xp"].custom_minimum_size = Vector2(110, 8)
	ui["xp"].size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bh.add_child(ui["xp"])
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.visible = false
	layer.add_child(fade)
	ui["fade"] = fade
	var bell := _btn("🔔", _toggle_banner_hist, 12)
	bell.tooltip_text = "Les 20 derniers messages"
	bh.add_child(bell)
	var alb := _btn("⚠", func(): suivi.show_alerts(), 12)
	alb.add_theme_color_override("font_color", Color(1.0, 0.35, 0.28))
	alb.add_theme_color_override("font_hover_color", Color(1.0, 0.5, 0.4))
	alb.visible = false
	bh.add_child(alb)
	ui["alert_btn"] = alb
	# l'historique des messages, sous le panneau du haut
	var hp := _panel(layer)
	hp.position = Vector2(12, 118)
	hp.visible = false
	ui["banner_hist_panel"] = hp
	var hv := VBoxContainer.new()
	hp.add_child(hv)
	var hh := HBoxContainer.new()
	hv.add_child(hh)
	var ht := _lbl("🔔 Derniers messages", 16, GOLD)
	ht.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(ht)
	hh.add_child(_btn("✕", _toggle_banner_hist, 13))
	var hs := ScrollContainer.new()
	hs.custom_minimum_size = Vector2(450, 380)
	hs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hv.add_child(hs)
	var hbx := VBoxContainer.new()
	hbx.add_theme_constant_override("separation", 2)
	hs.add_child(hbx)
	ui["banner_hist_box"] = hbx

	# ---------- barre d'outils en bas au centre : lieux et menus
	var tools := _panel(layer)
	tools.anchor_left = 0.5
	tools.anchor_right = 0.5
	tools.anchor_top = 1.0
	tools.anchor_bottom = 1.0
	tools.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tools.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tools.offset_bottom = -10
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	tools.add_child(hb)
	ui["lvl0"] = _btn("Bar", func(): set_level(0), 15)
	ui["lvl1"] = _btn("Sous-sol (Tab)", func(): set_level(1), 15)
	ui["lvl_up"] = _btn("Étage", show_etage, 15)
	ui["lvl_up"].visible = etage
	for k in ["lvl0", "lvl1"]:
		ui[k].toggle_mode = true
		hb.add_child(ui[k])
	hb.add_child(ui["lvl_up"])
	hb.add_child(_btn("Entrepôt", focus_warehouse, 15))
	ui["speak_btn"] = _btn("Speakeasies ▸", cycle_speakeasy, 15)
	ui["speak_btn"].visible = false
	ui["juke_btn"] = _btn("♪ Juke-box", func(): _jukebox_next(), 15)
	ui["juke_btn"].visible = false
	ui["city_btn"] = _btn("Villes ▸", func(): c3d.cycle(), 15)
	ui["city_btn"].visible = false
	hb.add_child(VSeparator.new())
	hb.add_child(_btn("★ Bord", func(): empire.toggle("bord"), 15))
	hb.add_child(_btn("Bureau", func(): open_office(office_tab), 15))
	ui["build_btn"] = _btn("Construction (B)", toggle_build, 15)
	ui["build_btn"].toggle_mode = true
	hb.add_child(ui["build_btn"])
	hb.add_child(VSeparator.new())
	hb.add_child(_btn("Famille (M)", func(): empire.toggle("carte"), 15))
	hb.add_child(_btn("Boss (K)", func(): empire.toggle("boss"), 15))

	# ---------- panneau de droite : le bar (tableau de bord compact)
	var panel := _panel(layer)
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -330
	panel.offset_right = -12
	panel.offset_top = 12
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.clip_contents = true
	ui["bar_panel"] = panel
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var ttl := _lbl("JOE'S", 22, GOLD)
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(ttl)
	ui["state_btn"] = _btn("Ouvert", func(): is_open = not is_open, 14)
	ui["state_btn"].tooltip_text = "Ouvrir ou fermer le bar"
	head.add_child(ui["state_btn"])
	vb.add_child(head)
	ui["state"] = _lbl("", 13, MUTED)
	vb.add_child(ui["state"])
	# jauges : satisfaction, réputation, police, dossier fédéral
	var gauges := GridContainer.new()
	gauges.columns = 2
	gauges.add_theme_constant_override("h_separation", 8)
	gauges.add_theme_constant_override("v_separation", 3)
	vb.add_child(gauges)
	for gk in [["sat", "Satisfaction", Color(0.55, 0.85, 0.45)], ["rep", "Réputation", Color(0.91, 0.78, 0.45)], ["heat", "Police", Color(0.95, 0.4, 0.3)], ["dossier", "Dossier fédéral", Color(0.6, 0.7, 1.0)]]:
		var gl := _lbl(gk[1], 13, CREAM)
		gl.custom_minimum_size = Vector2(112, 0)
		gauges.add_child(gl)
		ui["g_" + gk[0] + "_lbl"] = gl
		var pb := ProgressBar.new()
		pb.max_value = 100
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(180, 12)
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fill := StyleBoxFlat.new()
		fill.bg_color = gk[2]
		fill.set_corner_radius_all(3)
		pb.add_theme_stylebox_override("fill", fill)
		var bgs := StyleBoxFlat.new()
		bgs.bg_color = Color(0.1, 0.09, 0.08)
		bgs.set_corner_radius_all(3)
		pb.add_theme_stylebox_override("background", bgs)
		gauges.add_child(pb)
		ui["g_" + gk[0]] = pb
	ui["heat"] = ui["g_heat"]
	var bribe_row := HBoxContainer.new()
	bribe_row.add_theme_constant_override("separation", 4)
	bribe_row.add_child(_btn_s("Pot-de-vin (15 $)", bribe, 13))
	ui["prot_btn"] = _btn_s("Protection policière 7 j (200 $)", buy_police_prot, 13)
	ui["prot_btn"].tooltip_text = "Pendant 7 jours : la pression reste à 0 et deux agents défendent Joe's en cas d'attaque."
	bribe_row.add_child(ui["prot_btn"])
	vb.add_child(bribe_row)
	vb.add_child(HSeparator.new())
	# réserve en une grille
	vb.add_child(_lbl("Réserve du bar (bouteilles)", 14, GOLD))
	ui["stock"] = _lbl("", 14)
	ui["stock"].autowrap_mode = TextServer.AUTOWRAP_WORD
	ui["stock"].custom_minimum_size = Vector2(300, 0)
	vb.add_child(ui["stock"])
	vb.add_child(HSeparator.new())
	# la journée en chiffres
	vb.add_child(_lbl("Aujourd'hui", 14, GOLD))
	var tgrid := GridContainer.new()
	tgrid.columns = 3
	tgrid.add_theme_constant_override("h_separation", 10)
	tgrid.add_theme_constant_override("v_separation", 2)
	vb.add_child(tgrid)
	for tk in [["clients", "clients"], ["verres", "verres"], ["recette", "recette"], ["pourboires", "pourboires"], ["produit", "produites"], ["partis", "fâchés"]]:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -4)
		cell.custom_minimum_size = Vector2(94, 0)
		var val := _lbl("0", 16, CREAM)
		cell.add_child(val)
		cell.add_child(_lbl(tk[1], 11, MUTED))
		ui["t_" + tk[0]] = val
		tgrid.add_child(cell)
	# détails repliables
	ui["details_btn"] = _btn("Détails de la clientèle ▸", func(): _toggle_panel_details(), 13)
	vb.add_child(ui["details_btn"])
	var det := VBoxContainer.new()
	det.visible = false
	ui["details_box"] = det
	vb.add_child(det)
	ui["entry"] = _lbl("", 12, MUTED)
	ui["ambiance"] = _lbl("", 12, CREAM)
	for dl in [ui["entry"], ui["ambiance"]]:
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		dl.custom_minimum_size = Vector2(300, 0)
		det.add_child(dl)
	ui["sat"] = ui["g_sat_lbl"]
	ui["today"] = ui["t_clients"]
	_collapsible(vb, 1)

	# ---------- objectifs en bas à gauche
	var op := _panel(layer)
	op.anchor_top = 1.0
	op.anchor_bottom = 1.0
	op.grow_vertical = Control.GROW_DIRECTION_BEGIN
	op.offset_left = 12
	op.offset_bottom = -54
	op.custom_minimum_size = Vector2(420, 0)
	var ov2 := VBoxContainer.new()
	ov2.add_theme_constant_override("separation", 4)
	op.add_child(ov2)
	ui["camp_title"] = _lbl("", 16, Color(1.0, 0.62, 0.4))
	ov2.add_child(ui["camp_title"])
	ui["camp_goals"] = _lbl("", 13, CREAM)
	ov2.add_child(ui["camp_goals"])
	ui["camp_ff"] = _btn("⏩ Avance rapide", func(): chrono.ff_start(), 12)
	ui["camp_ff"].visible = false
	ov2.add_child(ui["camp_ff"])
	ov2.add_child(HSeparator.new())
	var oh2 := HBoxContainer.new()
	ui["obj_title"] = _lbl("Objectifs", 16, GOLD)
	ui["obj_title"].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oh2.add_child(ui["obj_title"])
	oh2.add_child(_btn("▾ / ▸", _toggle_objectives, 12))
	ov2.add_child(oh2)
	var ol := VBoxContainer.new()
	ol.add_theme_constant_override("separation", 2)
	ov2.add_child(ol)
	ui["obj_list"] = ol

	_collapsible(ov2, 1)
	# ---------- alertes de production en bas à droite
	# (les notifications s'empilent dans la même colonne, juste au-dessus)
	var br := VBoxContainer.new()
	br.add_theme_constant_override("separation", 6)
	br.alignment = BoxContainer.ALIGNMENT_END
	br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	br.anchor_left = 1.0
	br.anchor_right = 1.0
	br.anchor_top = 1.0
	br.anchor_bottom = 1.0
	br.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	br.grow_vertical = Control.GROW_DIRECTION_BEGIN
	br.offset_right = -12
	br.offset_bottom = -12
	layer.add_child(br)
	ui["bottom_right"] = br
	var pa := _panel(br)
	pa.size_flags_horizontal = Control.SIZE_SHRINK_END
	pa.visible = false
	ui["prod_alerts"] = pa
	var pav := VBoxContainer.new()
	pav.add_theme_constant_override("separation", 3)
	pa.add_child(pav)
	var pah := HBoxContainer.new()
	pah.add_child(_lbl("⚠ Production", 13, Color(1.0, 0.55, 0.4)))
	var pspace := Control.new()
	pspace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pah.add_child(pspace)
	pah.add_child(_btn("Voir", func(): open_office("production"), 11))
	pav.add_child(pah)
	ui["prod_alerts_txt"] = _lbl("", 12, CREAM)
	ui["prod_alerts_txt"].autowrap_mode = TextServer.AUTOWRAP_WORD
	ui["prod_alerts_txt"].custom_minimum_size = Vector2(300, 0)
	pav.add_child(ui["prod_alerts_txt"])
	_build_dev_menu()

	# ---------- panneau de construction (remplace celui du bar)
	var bp := _panel(layer)
	bp.anchor_left = 1.0
	bp.anchor_right = 1.0
	bp.anchor_bottom = 1.0
	bp.offset_left = -380
	bp.offset_right = -12
	bp.offset_top = 12
	bp.offset_bottom = -80
	bp.visible = false
	ui["build_panel"] = bp
	var bscroll := ScrollContainer.new()
	bscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bp.add_child(bscroll)
	var bv := VBoxContainer.new()
	bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bv.add_theme_constant_override("separation", 6)
	bscroll.add_child(bv)
	ui["build_list"] = bv

	# ---------- filtre « pellicule d'époque » (sépia léger, grain, vignettage)
	var fl := CanvasLayer.new()
	fl.layer = 0
	add_child(fl)
	var fr := ColorRect.new()
	fr.anchor_right = 1.0
	fr.anchor_bottom = 1.0
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = FILM_SHADER
	var smat := ShaderMaterial.new()
	smat.shader = sh
	fr.material = smat
	fl.add_child(fr)
	ui["film"] = fr

	# ---------- aide et bandeau
	ui["banner"] = _lbl("", 22, Color(1, 0.9, 0.6))
	ui["banner"].anchor_right = 1.0
	ui["banner"].offset_top = 90
	ui["banner"].offset_right = -390
	ui["banner"].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui["banner"].autowrap_mode = TextServer.AUTOWRAP_WORD
	ui["banner"].add_theme_color_override("font_outline_color", Color(0, 0, 0))
	ui["banner"].add_theme_constant_override("outline_size", 6)
	var banner_layer := CanvasLayer.new()
	banner_layer.layer = 7                # au-dessus des fenêtres
	add_child(banner_layer)
	banner_layer.add_child(ui["banner"])

	# ---------- menu (sauvegarde)
	var menu := _panel(layer)
	menu.anchor_left = 0.5
	menu.anchor_right = 0.5
	menu.anchor_top = 1.0
	menu.anchor_bottom = 1.0
	menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	menu.offset_bottom = -76
	menu.visible = false
	ui["menu"] = menu
	var mv := VBoxContainer.new()
	menu.add_child(mv)
	mv.add_child(_lbl("Menu", 20, GOLD))
	mv.add_child(_btn("Sauvegarder", _save_now))
	mv.add_child(_btn("Recharger la dernière sauvegarde", reload_save))
	mv.add_child(_btn("Options…", _open_options))
	mv.add_child(_btn("Sauvegarder et revenir à l'écran titre", back_to_title))
	mv.add_child(_btn("Sauvegarder et quitter", _save_and_quit))
	mv.add_child(_lbl("Sauvegarde auto : toutes les 2 min et chaque matin.", 12, MUTED))
	var news_cb := CheckBox.new()
	news_cb.text = "Journal du matin (événement chaque jour)"
	news_cb.button_pressed = daily_news_on
	news_cb.focus_mode = Control.FOCUS_NONE
	news_cb.toggled.connect(func(on): daily_news_on = on)
	mv.add_child(news_cb)
	ui["news_cb"] = news_cb
	var adv_cb := CheckBox.new()
	adv_cb.text = "Conseiller du matin (résumé et alertes)"
	adv_cb.button_pressed = advisor_on
	adv_cb.focus_mode = Control.FOCUS_NONE
	adv_cb.toggled.connect(func(on): advisor_on = on)
	mv.add_child(adv_cb)
	mv.add_child(HSeparator.new())
	mv.add_child(_lbl("Commandes", 16, GOLD))
	mv.add_child(_lbl("ZQSD ou clic droit : déplacer la vue\nMolette : zoom · A / E : tourner la vue\nTab : bar ⇄ sous-sol · B : construction (R : tourner)\nM : la Famille (carte) · K : le Boss (compétences)\nEspace : pause · Ctrl+F5 : sauvegarder · F11 : plein écran", 13, CREAM))
	mv.add_child(HSeparator.new())
	mv.add_child(_lbl("Rythme du calendrier", 16, GOLD))
	ui["cal_btns"] = {}
	for s in D.CAL_STEPS:
		var csv: int = s
		var cb := _btn(D.CAL_STEPS[s], func(): set_cal_step(csv))
		cb.toggle_mode = true
		ui["cal_btns"][s] = cb
		mv.add_child(cb)

	# ---------- la fenêtre du bureau
	var office := _panel(layer)
	office.anchor_left = 0.5
	office.anchor_right = 0.5
	office.anchor_top = 0.5
	office.anchor_bottom = 0.5
	office.offset_left = -500
	office.offset_right = 500
	office.offset_top = -320
	office.offset_bottom = 320
	office.visible = false
	ui["office"] = office
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 10)
	office.add_child(ov)
	var oh := HBoxContainer.new()
	oh.add_theme_constant_override("separation", 8)
	oh.add_child(_lbl("Le bureau de Joe", 24, GOLD))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oh.add_child(spacer)
	var omain := HBoxContainer.new()
	omain.add_theme_constant_override("separation", 2)
	oh.add_child(omain)
	ui["office_main"] = omain
	oh.add_child(_btn("✕", close_office, 16))
	ov.add_child(oh)
	var osub := HBoxContainer.new()
	osub.add_theme_constant_override("separation", 6)
	ov.add_child(osub)
	ui["office_sub"] = osub
	ov.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ov.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	scroll.add_child(content)
	ui["office_content"] = content


# ================================================================== MENU DÉVELOPPEUR (tests)

func _build_dev_menu() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	var db := _btn("🛠 Dev", _toggle_dev, 13)
	db.anchor_top = 1.0
	db.anchor_bottom = 1.0
	db.offset_left = 12
	db.offset_right = 84
	db.offset_top = -46
	db.offset_bottom = -12
	db.tooltip_text = "Menu développeur : année, argent, armes (pour les tests)"
	layer.add_child(db)
	var dp := _panel(layer)
	dp.anchor_top = 1.0
	dp.anchor_bottom = 1.0
	dp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dp.offset_left = 12
	dp.offset_bottom = -54
	dp.custom_minimum_size = Vector2(560, 0)
	dp.visible = false
	ui["dev"] = dp
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	dp.add_child(v)
	v.add_child(_lbl("Menu développeur (tests)", 18, GOLD))
	# --- année
	ui["dev_date"] = _lbl("", 14, CREAM)
	v.add_child(ui["dev_date"])
	var h1 := HBoxContainer.new()
	h1.add_theme_constant_override("separation", 4)
	for dy in [-5, -1, 1, 5]:
		var ddy: int = dy
		h1.add_child(_btn(("%+d an" % dy) + ("s" if absi(dy) > 1 else ""), func(): dev_shift_year(ddy), 13))
	v.add_child(h1)
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 4)
	for y in [1930, 1933, 1936, 1940, 1942, 1945, 1946, 1950, 1953, 1955, 1957, 1959, 1961, 1964, 1968]:
		var yy: int = y
		h2.add_child(_btn(str(y), func(): dev_set_year(yy), 12))
	v.add_child(h2)
	v.add_child(_btn("Mettre la rue et le bar à la mode de l'année (sans travaux)", func(): reno.force_now(), 12))
	v.add_child(_btn("Annuler l'exclusion de la Commission (redevenir membre)", _dev_unexclude, 12))
	v.add_child(_btn("Diagnostic : pourquoi personne ne vient ?", _dev_diag, 12))
	# --- faire venir tout de suite des visiteurs (pour tester les animations)
	var hv := HBoxContainer.new()
	hv.add_theme_constant_override("separation", 4)
	hv.add_child(_lbl("Faire venir :", 13, CREAM))
	hv.add_child(_btn("MP en jeep", func(): _dev_mp("jeep"), 12))
	hv.add_child(_btn("MP à moto", func(): _dev_mp("moto"), 12))
	hv.add_child(_btn("Taxi", func(): _dev_taxi(), 12))
	v.add_child(hv)
	v.add_child(HSeparator.new())
	# --- argent
	v.add_child(_lbl("Argent", 14, GOLD))
	var h3 := HBoxContainer.new()
	h3.add_theme_constant_override("separation", 4)
	h3.add_child(_btn("+1 000 $ propre", func(): _dev_cash(1000.0), 12))
	h3.add_child(_btn("+10 000 $ propre", func(): _dev_cash(10000.0), 12))
	h3.add_child(_btn("+10 000 $ sale", func(): empire.dirty += 10000.0, 12))
	h3.add_child(_btn("+10 000 $ Parrain", func(): _dev_parrain(10000.0), 12))
	h3.add_child(_btn("+100 000 $ Parrain", func(): _dev_parrain(100000.0), 12))
	v.add_child(h3)
	var h3b := HBoxContainer.new()
	h3b.add_theme_constant_override("separation", 4)
	h3b.add_child(_btn("Pression à 0", func(): heat = 0.0, 12))
	h3b.add_child(_btn("Preuves fédérales à 0", func(): empire.evidence = 0.0, 12))
	h3b.add_child(_btn("+1 niveau de boss", func(): empire.add_xp("quartier", 6.0), 12))
	v.add_child(h3b)
	v.add_child(HSeparator.new())
	# --- armes
	v.add_child(_lbl("Donner une arme (gratuit, sans passer par l'armurerie)", 14, GOLD))
	var h4 := HBoxContainer.new()
	h4.add_theme_constant_override("separation", 6)
	var wo := OptionButton.new()
	wo.focus_mode = Control.FOCUS_NONE
	wo.add_theme_font_size_override("font_size", 12)
	for id in ED.EQUIP:
		if ED.EQUIP[id]["slot"] == "arme":
			wo.add_item(String(ED.EQUIP[id]["nom"]))
			wo.set_item_metadata(wo.item_count - 1, id)
	ui["dev_weapon"] = wo
	var ib := HBoxContainer.new()
	ui["dev_icon"] = ib
	wo.item_selected.connect(func(_i): _dev_icon())
	h4.add_child(ib)
	h4.add_child(wo)
	var to := OptionButton.new()
	to.focus_mode = Control.FOCUS_NONE
	to.add_theme_font_size_override("font_size", 12)
	ui["dev_target"] = to
	h4.add_child(to)
	h4.add_child(_btn("Donner", _dev_give, 13))
	v.add_child(h4)
	v.add_child(_btn("+5 de chaque arme dans l'armurerie", _dev_armory, 12))
	v.add_child(_btn("⏩ +1 jour (24 h passent, heure par heure)", _dev_next_day, 12))


## avance de 24 h, une heure à la fois : chaque heure et le changement de jour de 6 h se déclenchent normalement
func _dev_next_day() -> void:
	if in_title:
		return
	for k in 24:
		_advance_time(60.0)
	show_banner("⏩ Dev : 24 heures plus tard, %s." % date_text())
	_refresh_office()


func _dev_mp(mode: String) -> void:
	if not mp_run.is_empty():
		show_banner("Une patrouille de MP est déjà en route.")
		return
	_spawn_mp_patrol(mode)
	show_banner("Dev : une patrouille de MP arrive %s." % ("en jeep" if mode == "jeep" else "à moto"))


func _dev_taxi() -> void:
	if taxis.size() >= 2:
		show_banner("Deux taxis sont déjà dans la rue.")
		return
	_spawn_taxi()
	show_banner("Dev : un taxi arrive devant Joe's.")


func _toggle_dev() -> void:
	ui["dev"].visible = not ui["dev"].visible
	if ui["dev"].visible:
		_dev_refresh()


func _dev_refresh() -> void:
	ui["dev_date"].text = "Date : %s" % date_text()
	var to: OptionButton = ui["dev_target"]
	to.clear()
	to.add_item("Tous les hommes")
	to.set_item_metadata(0, -2)
	to.add_item("Le boss")
	to.set_item_metadata(1, -1)
	for m in empire.men:
		to.add_item(String(m["nom"]))
		to.set_item_metadata(to.item_count - 1, int(m["id"]))
	_dev_icon()


func _dev_icon() -> void:
	var ib: HBoxContainer = ui["dev_icon"]
	for ch in ib.get_children():
		ch.queue_free()
	var wo: OptionButton = ui["dev_weapon"]
	if wo.selected >= 0:
		ib.add_child(GUNS.icon(String(wo.get_item_metadata(wo.selected)), 72.0, 26.0))


func dev_shift_year(dy: int) -> void:
	dev_set_year(int(cal_date()[0]) + dy)


func dev_set_year(y: int) -> void:
	y = clampi(y, 1930, 1970)
	var dt := cal_date()
	cal_days = days_from_date(y, int(dt[1]), mini(int(dt[2]), 28))
	# les journaux historiques déjà largement passés sont marqués comme lus (pas d'avalanche de unes)
	for i in D.HIST_EVENTS.size():
		var dd: Array = D.HIST_EVENTS[i]["date"]
		if not (i in events_seen) and cal_days - days_from_date(dd[0], dd[1], dd[2]) > 60:
			events_seen.append(i)
	cur_step = eff_cal_step()
	if audio != null:
		audio.set_year(y)
	empire.refresh()
	_dev_refresh()
	show_banner("Dev : nous sommes le %s." % date_text())


func _dev_diag() -> void:
	var states := {}
	for x in people:
		if is_instance_valid(x):
			states[x.state] = int(states.get(x.state, 0)) + 1
		else:
			states["(supprimé)"] = int(states.get("(supprimé)", 0)) + 1
	var free_seats := 0
	var ghost := 0
	for s in seats:
		var tk = seats[s]["taken"]
		if tk == null:
			free_seats += 1
		elif not is_instance_valid(tk) or (not people.has(tk) and tk != patrol.get("cop", null)):
			ghost += 1
	var txt: String = "Heure %.1f · bar ouvert : %s (is_open %s, fermé jusqu'à %.0f)\nPersonnages suivis : %d (limites : 75 rue+bar, 40 Maxwell St, 30 speakeasies) : %s\nPlaces libres : %d / %d (fantômes : %d) · file d'attente : %d\nPassants ×%.2f · clients ×%.2f · réputation %.2f · prestige %d · pression %d\nChance d'entrer (ouvrier, bière) : %d %%\nEffets en cours : %s" % [hour(), str(bar_open()), str(is_open), closed_until, people.size(), str(states), free_seats, seats.size(), ghost, order_queue.size(), mod("passants"), mod("clients"), reputation, prestige, int(heat), int(entry_chance("ouvrier", "biere") * 100), ", ".join(mods.map(func(md): return String(md.get("titre", "?"))))]
	_event_dialog("[DEV] Diagnostic de la rue", txt, [["OK", func(): pass]])


func _dev_unexclude() -> void:
	if dyn == null:
		return
	if String(dyn.commission) != "exclu":
		show_banner("[DEV] Tu n'es pas exclu de la Commission (statut : %s)." % (String(dyn.commission) if String(dyn.commission) != "" else "pas encore invité"))
		return
	dyn.commission = "membre"
	dyn.strikes = 0
	dyn.next_meeting = int(day) + 30
	for r in dyn.members():
		empire.rivals[r]["rancune"] = 20.0
		pol.rel[r]["opinion"] = 0.0
	show_banner("[DEV] Exclusion annulée : tu sièges de nouveau à la Commission, avertissements remis à zéro.")
	empire.refresh()


func _dev_cash(a: float) -> void:
	money += a
	book("divers", a)
	play_sfx("cash", -10.0)


func _dev_parrain(a: float) -> void:
	empire.parrain += a
	play_sfx("cash", -10.0)
	show_banner("Dev : +%s sur le compte du Parrain (%s)." % [_usd(a), _usd(empire.parrain)])
	empire.refresh()


func _dev_give() -> void:
	var wo: OptionButton = ui["dev_weapon"]
	var to: OptionButton = ui["dev_target"]
	if wo.selected < 0 or to.selected < 0:
		return
	var w := String(wo.get_item_metadata(wo.selected))
	var who := int(to.get_item_metadata(to.selected))
	if who == -1:
		empire.boss["arme"] = w
	for m in empire.men:
		if who == -2 or int(m["id"]) == who:
			m["arme"] = w
	empire.update_guards()
	empire.refresh()
	show_banner("Dev : %s donné(e) à %s." % [ED.EQUIP[w]["nom"], to.get_item_text(to.selected)])


func _dev_armory() -> void:
	for id in ED.EQUIP:
		empire.armory[id] = int(empire.armory.get(id, 0)) + 5
	empire.refresh()
	show_banner("Dev : l'armurerie est pleine.")


func _save_now() -> void:
	if save_game():
		show_banner("Partie sauvegardée.")
	else:
		show_banner("Échec de la sauvegarde : %s. L'ancienne sauvegarde est intacte." % last_save_error)


func _toggle_menu() -> void:
	ui["menu"].visible = not ui["menu"].visible


func _office_casino(box: VBoxContainer) -> void:
	if not casino:
		var cb := _btn_s("Transformer le sous-sol en casino clandestin · %s" % _usd(D.CASINO_PRICE), buy_casino, 16)
		cb.disabled = dirty_cash() < D.CASINO_PRICE
		box.add_child(cb)
		box.add_child(_wrap("Maintenant que tu distilles à l'entrepôt, l'atelier du sous-sol peut devenir une salle de jeu : roulette, moquette rouge et lustres. Les appareils du sous-sol sont revendus à moitié prix, le stock et les distillateurs partent à l'entrepôt. Ouvert de 20 h à 4 h, rapporte gros (environ 25 $ de l'heure avec la seule roulette) mais attire la police. Croupiers %s / jour." % _usd(D.CASINO_RENT), 12, MUTED))
		return
	box.add_child(_lbl("Casino du sous-sol : %s (20 h – 4 h) · %d table(s) · environ %s de l'heure · aujourd'hui %s" % ["ouvert" if casino_open() else "fermé", casino_tables.size(), _usd(casino_hourly_gain()), _usd(float(today.get("casino", 0.0)))], 15))
	for k in D.CASINO_TABLES:
		var key: String = k
		var t: Dictionary = D.CASINO_TABLES[k]
		if key in casino_tables:
			continue
		var tb := _btn_s("Ajouter : %s · %s" % [t["nom"], _usd(float(t["prix"]))], func(): buy_casino_table(key), 15)
		var need_ext := bool(t.get("cave_ext", false)) and not cave_ext
		tb.disabled = dirty_cash() < float(t["prix"]) or need_ext
		box.add_child(tb)
		box.add_child(_wrap(String(t["info"]) + (" (il faut d'abord creuser la cave voûtée)" if need_ext else ""), 12, MUTED))
	box.add_child(_wrap("Au sous-sol, clique sur une table pour y jouer toi-même.", 12, MUTED))


func _set_dest(loc: String) -> void:
	cart_dest = loc
	_refresh_office()


func _save_and_quit() -> void:
	save_game()
	get_tree().quit()


func _refresh_build_panel() -> void:
	if not ui.has("build_list"):
		return
	ui["bar_panel"].visible = not build_on
	var box: VBoxContainer = ui["build_list"]
	for c in box.get_children():
		c.queue_free()
	if not build_on:
		return
	box.add_child(_lbl("Construction", 22, GOLD))
	var where := "sous-sol de Joe's" if view_level == 1 else ("étage de Joe's" if etage_view else "salle de Joe's et entrepôt")
	box.add_child(_lbl("Ici : " + where, 14, MUTED))
	if build_type != "":
		box.add_child(_lbl("Placement : " + D.PLACEABLES[build_type]["nom"], 15))
		box.add_child(_lbl("Clic pour poser · R pour tourner · Échap pour arrêter", 13, MUTED))
		box.add_child(_btn("Arrêter de placer", _cancel_placement))
	elif move_id >= 0:
		box.add_child(_lbl("Déplacement en cours : clic pour poser, R pour tourner, Échap pour annuler.", 14))
		box.add_child(_btn("Annuler", _cancel_placement))
	elif sel_id >= 0:
		var o := _find(sel_id)
		if not o.is_empty():
			var oid: int = sel_id
			box.add_child(_lbl("Sélection : " + D.PLACEABLES[o["type"]]["nom"], 15, GOLD))
			var r := HBoxContainer.new()
			r.add_child(_btn("Déplacer", func(): start_move(oid)))
			r.add_child(_btn("Tourner", func(): rotate_selected(oid)))
			r.add_child(_btn("Vendre (+%s)" % _usd(D.PLACEABLES[o["type"]]["prix"] * 0.5), func(): sell_object(oid)))
			box.add_child(r)
	box.add_child(HSeparator.new())
	box.add_child(_lbl("Prestige du bar : %d" % prestige, 15, GOLD))
	box.add_child(_lbl("Le prestige attire plus de monde, fait accepter des prix plus hauts et fait venir les gens chics (à partir de 6).", 12, MUTED))
	for t in D.PLACEABLES:
		var data: Dictionary = D.PLACEABLES[t]
		var here := false
		for l in data["locs"]:
			if etage_view:
				if l == "bar":
					here = true
			elif (view_level == 1 and l == "cave") or (view_level == 0 and l != "cave"):
				here = true
		if not here:
			continue
		var tt: String = t
		var extra := ""
		if int(data.get("prestige", 0)) > 0:
			extra = " · prestige +%d" % int(data["prestige"])
		if data["locs"] == ["entrepot"]:
			extra += " · entrepôt"
		var b := _btn("%s — %s%s" % [data["nom"], _usd(data["prix"]), extra], func(): start_placing(tt), 14)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = money < data["prix"] or (data["locs"] == ["entrepot"] and not warehouse_owned)
		b.custom_minimum_size = Vector2(340, 0)
		box.add_child(b)


# le bureau : 5 catégories, chacune avec ses sous-onglets
const OFFICE_CATS := [
	["appro", "Approvisionnement", [["catalogue", "Catalogue"], ["stocks", "Stocks"]]],
	["production", "Production", [["production", "Alambics"]]],
	["equipe", "Équipe & scène", [["personnel", "Personnel"], ["cabaret", "Cabaret"]]],
	["salle", "La salle", [["decor", "Décoration"], ["pub", "Publicité"]]],
	["argent", "Argent & affaires", [["finances", "Finances"], ["bars", "Bars & speakeasys"], ["marque", "Marque"]]],
	["ameliorations", "Améliorations", [["batiments", "Bâtiments"], ["commerces", "Commerces & usines"], ["quartier", "Quartier & charité"]]],
]
var office_last := {}


func open_office(tab: String) -> void:
	# l'ancien Bureau fait maintenant partie du grand menu (domaines Joe's et L'empire légal)
	if build_on:
		toggle_build()
	office_tab = tab
	empire.open("o_" + tab)


func close_office() -> void:
	ui["office"].visible = false


func _row(parent: Node, cells: Array) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	for c in cells:
		r.add_child(c)
	parent.add_child(r)
	return r


func _has_digit(t: String) -> bool:
	for ch in t:
		if ch >= "0" and ch <= "9":
			return true
	return false


func _bold_font() -> Font:
	if ui_font_bold == null and ui_font != null:
		var fv := FontVariation.new()
		fv.base_font = ui_font
		fv.variation_embolden = 0.9
		ui_font_bold = fv
	return ui_font_bold


var _emph_rx: RegEx


func _emph(t: String) -> String:
	# met en gras les chiffres clés (sommes, pourcentages, variations) ; les sommes en vert (argent propre)
	# ou en rouge (argent sale) quand la phrase le précise juste après
	t = t.replace("[", "[lb]")
	if _emph_rx == null:
		_emph_rx = RegEx.new()
		_emph_rx.compile("\\$\\d[\\d,]*|[+−-]?\\d+(?:,\\d+)?\\s?%|[+−]\\d+(?:,\\d+)?")
	var out := ""
	var last := 0
	for m in _emph_rx.search_all(t):
		out += t.substr(last, m.get_start() - last)
		var s := m.get_string()
		if s.begins_with("$"):
			var after := t.substr(m.get_end(), 45).to_lower()
			var ps := after.find("propre")
			var ds := after.find("sale")
			if ds >= 0 and (ps < 0 or ds < ps):
				s = "[color=#ff7a5c]%s[/color]" % s
			elif ps >= 0:
				s = "[color=#7fd67a]%s[/color]" % s
		out += "[b]%s[/b]" % s
		last = m.get_end()
	return out + t.substr(last)


func _rich_wrap(text: String, size: int, col: Color, w: float) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size = Vector2(w, 0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_color_override("default_color", col)
	if ui_font != null:
		r.add_theme_font_override("normal_font", ui_font)
	var bf := _bold_font()
	if bf != null:
		r.add_theme_font_override("bold_font", bf)
	r.text = _emph(text)
	return r


func _fold(box: VBoxContainer, key: String, title: String) -> VBoxContainer:
	# une section du Bureau qu'on peut replier (l'état est gardé pendant la partie)
	box.add_child(HSeparator.new())
	var hb := HBoxContainer.new()
	box.add_child(hb)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", box.get_theme_constant("separation"))
	var folded := bool(office_folds.get(key, false))
	body.visible = not folded
	var b := _btn("▸" if folded else "▾", func(): pass, 15)
	b.tooltip_text = "Replier / déplier"
	b.custom_minimum_size = Vector2(32, 0)
	b.pressed.connect(_fold_toggle.bind(key, body, b))
	hb.add_child(b)
	var t := _lbl(title, 18, GOLD)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(t)
	box.add_child(body)
	return body


func _fold_toggle(key: String, body: Control, b: Button) -> void:
	body.visible = not body.visible
	office_folds[key] = not body.visible
	b.text = "▾" if body.visible else "▸"


func _fixed(l: Control, w: float) -> Control:
	l.custom_minimum_size = Vector2(w, 0)
	return l


func _wrap(text: String, size: int, col: Color, w := 930.0) -> Control:
	text = agent_fix(text)
	if size == 12:
		size = 13                                   # les descriptions grises étaient trop petites
	if text != "" and _has_digit(text):
		return _rich_wrap(text, size, col, w)
	var l := _lbl(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(w, 0)
	return l


func _refresh_office() -> void:
	if empire != null and empire._visible() and empire.uses_office():
		empire.refresh()


func render_office(tab: String, box: VBoxContainer) -> void:
	office_tab = tab
	match tab:
		"catalogue":
			_office_catalogue(box)
		"quartier":
			qrt.tab(box)
		"batiments":
			_office_buildings(box)
		"production":
			_office_production(box)
		"personnel":
			_office_staff(box)
		"stocks":
			_office_stocks(box)
		"finances":
			_office_finances(box)
		"cabaret":
			_office_cabaret(box)
		"decor":
			_office_decor(box)
		"pub":
			_office_ads(box)
		"commerces":
			com.tab(box)
		"marque":
			brand.tab(box)
		"bars":
			_office_bars(box)


func _office_catalogue(box: VBoxContainer) -> void:
	box.add_child(_wrap("Fournisseur : Moretti & Fils, import-export. Livraison par camion dans la rue.", 14, MUTED))
	var dr := HBoxContainer.new()
	dr.add_child(_lbl("Livrer à : ", 16, GOLD))
	for loc in ["cave", "entrepot"]:
		var l2: String = loc
		var b := _btn("%s (%d/%d places)" % [D.LOC_NAME[loc], _stored(loc), _capacity(loc)], func(): _set_dest(l2))
		b.toggle_mode = true
		b.button_pressed = cart_dest == loc
		b.disabled = (loc == "entrepot" and not warehouse_owned) or (loc == "cave" and casino)
		dr.add_child(b)
	box.add_child(dr)
	for k in D.ITEMS:
		var key: String = k
		var it: Dictionary = D.ITEMS[k]
		var q: int = cart.get(k, 0)
		var owned := ""
		if raw[cart_dest].has(k):
			owned = "en réserve : %d" % int(raw[cart_dest][k])
		_row(box, [_fixed(_lbl(it["nom"], 16), 340), _fixed(_lbl(_usd(item_price(key)), 16, GOLD), 80), _fixed(_lbl(owned, 13, MUTED), 130),
			_btn("−5", func(): _cart_add(key, -5)), _btn("−", func(): _cart_add(key, -1)), _fixed(_lbl(str(q), 18), 30), _btn("+", func(): _cart_add(key, 1)), _btn("+5", func(): _cart_add(key, 5))])
		box.add_child(_lbl("      " + it["info"], 12, MUTED))
	box.add_child(HSeparator.new())
	var fee := shipping_fee(_cart_raw_units()) if not cart.is_empty() else 0.0
	var tot := cart_total() + fee
	var order := _btn("Passer commande · " + _usd(tot), place_order, 18)
	var contra := item_price("whisky_ca") * int(cart.get("whisky_ca", 0)) if cart.has("whisky_ca") else 0.0
	if contra > 0.0:
		pay_tag(order, "partage")
		order.tooltip_text = "Argent propre, sauf le whisky canadien (%s) : en liquide sale." % _usd(contra)
	order.disabled = cart.is_empty() or money < tot - contra or dirty_cash() < contra
	_row(box, [_lbl("Total : " + _usd(tot) + " · %d places utilisées" % _cart_raw_units(), 18, GOLD), order, _btn("Vider", _cart_clear)])
	var pk := own_pickup()
	if pk != "":
		box.add_child(_lbl("Pas de frais de port : %s de %s va chercher la commande." % ["une semi-remorque" if pk == "semi" else "un camion", String(trans.company)], 13, MUTED))
	elif not cart.is_empty():
		var why := "gratuits avec ta propre compagnie de transport"
		if trans != null and bool(trans.owned):
			why = "embauche un répartiteur dans ta compagnie pour aller chercher les commandes toi-même" if not bool(trans.dispatcher) else "aucun véhicule libre de ta compagnie : un camion reste pour le bar, les autres sont sous contrat"
		box.add_child(_lbl("Dont %s de frais de port du grossiste (%s)." % [_usd(fee), why], 13, MUTED))
	box.add_child(HSeparator.new())
	if repealed():
		box.add_child(_lbl("Licence de débit de boissons", 18, GOLD))
		if licensed:
			box.add_child(_lbl("Joe's est un bar légal : plus de descentes, 15 % de taxes sur chaque verre.", 15))
		else:
			var lb := _btn("Acheter la licence · %s" % _usd(D.LICENSE_PRICE), buy_license, 16)
			lb.disabled = money < D.LICENSE_PRICE
			box.add_child(lb)
			box.add_child(_wrap("Depuis la fin de la Prohibition, un bar avec licence ne craint plus la police et attire 15 % de clients en plus, mais l'État prélève 15 % sur chaque verre.", 12, MUTED))
		box.add_child(HSeparator.new())
	box.add_child(_wrap("Les achats de bâtiments (entrepôt, étage, mercerie, cave, arrière-cour, Salon Rouge, casino…) sont dans l'onglet Améliorations.", 12, MUTED))


func _office_buildings(box: VBoxContainer) -> void:
	# tout ce qui s'achète en bâtiments : Joe's (étage, mercerie, sous-sol, casino), l'entrepôt, l'arrière-cour, le Salon Rouge
	box.add_child(_wrap("Tout ce qui agrandit ou transforme tes bâtiments. Les commerces et les usines de State Street sont dans l'onglet voisin.", 13, MUTED))
	var s_wh := _fold(box, "entrepot", "🏭 L'entrepôt")
	if warehouse_owned:
		s_wh.add_child(_lbl("Entrepôt de la 12e rue : acheté (loyer %s / jour)." % _usd(D.WAREHOUSE_RENT), 15))
	else:
		var wb := _btn("Acheter l'entrepôt de la 12e rue · %s" % _usd(D.WAREHOUSE_PRICE), buy_warehouse, 16)
		wb.disabled = money < D.WAREHOUSE_PRICE
		s_wh.add_child(wb)
		s_wh.add_child(_wrap("Un grand local à côté du bar : on y installe des alambics et des colonnes de distillation (36 bouteilles par fournée). Loyer %s / jour." % _usd(D.WAREHOUSE_RENT), 12, MUTED))
	_office_improvements(s_wh, box)
	var s_bar := _fold(box, "bar", "🍸 Joe's : salle, étage et sous-sol")
	if not bar_ext:
		var xb := _btn("Agrandir la salle de Joe's (racheter la mercerie voisine) · %s" % _usd(D.BAR_EXT_PRICE), buy_bar_ext, 16)
		xb.disabled = money < D.BAR_EXT_PRICE
		s_bar.add_child(xb)
		s_bar.add_child(_wrap("Six mètres de salle en plus côté gauche pour installer de nouvelles tables, et +2 de prestige.", 12, MUTED))
	else:
		s_bar.add_child(_lbl("Salle agrandie : l'ancienne mercerie fait partie de Joe's.", 15))
		if not cave_ext:
			var cxb := _btn("Creuser une cave voûtée sous la mercerie · %s" % _usd(D.CAVE_EXT_PRICE), buy_cave_ext, 16)
			cxb.disabled = money < D.CAVE_EXT_PRICE
			s_bar.add_child(cxb)
			s_bar.add_child(_wrap("Agrandit le sous-sol de six mètres : de la place pour d'autres alambics et cuves, et +%d places de réserve." % D.CAVE_EXT_CAPACITY, 12, MUTED))
		else:
			s_bar.add_child(_lbl("Cave voûtée : creusée (+%d places de réserve)." % D.CAVE_EXT_CAPACITY, 15))
	if not etage:
		var eb := _btn("Ajouter un étage à Joe's · %s" % _usd(etage_price()), buy_etage, 16)
		eb.disabled = money < etage_price()
		s_bar.add_child(eb)
		s_bar.add_child(_wrap("Une salle au premier, avec son propre comptoir : 6 tables et 24 places de plus (36 avec la mercerie), un escalier extérieur en fer forgé, +2 de prestige. Bouton « Étage » en bas pour y monter.", 12, MUTED))
	else:
		s_bar.add_child(_lbl("Premier étage : %d places en plus (bouton « Étage » ou Page↑ pour y monter)." % (etage_tables().size() * 4), 15))
	_office_parking(s_bar)
	if warehouse_owned:
		_office_casino(s_bar)
	else:
		s_bar.add_child(_wrap("Casino du sous-sol : il faut d'abord l'entrepôt, pour y déménager les alambics.", 12, MUTED))
	var s_cour := _fold(box, "cour", "💋 L'arrière-cour et le Salon Rouge")
	if annex_level == 0:
		var ab := _btn("Acheter l'arrière-cour derrière le bar · %s" % _usd(D.ANNEX_PRICE), buy_annex, 16)
		ab.disabled = money < D.ANNEX_PRICE
		s_cour.add_child(ab)
		s_cour.add_child(_wrap("Le terrain entre Joe's et la ruelle O'Leary : une cour, une porte de service et un local à aménager côté ruelle. Loyer %s / jour." % _usd(D.ANNEX_RENT), 12, MUTED))
	elif annex_level == 1:
		s_cour.add_child(_lbl("Arrière-cour : achetée (loyer %s / jour)." % _usd(D.ANNEX_RENT), 15))
		var sb := _btn_s("Aménager une maison close, « Le Salon Rouge » · %s" % _usd(D.SALON_PRICE), buy_salon, 16)
		sb.disabled = dirty_cash() < D.SALON_PRICE
		s_cour.add_child(sb)
		s_cour.add_child(_wrap("Ouverte de 20 h à 4 h. Les clients du bar (surtout les gangsters) y filent par la porte de service, les passants de la ruelle entrent par la façade. Chaque hôtesse reçoit un visiteur à la fois. Rapporte gros, mais chaque visite fait monter la pression. Charges %s / jour." % _usd(D.SALON_RENT), 12, MUTED))
	else:
		s_cour.add_child(_lbl("Le Salon Rouge : %s · %d hôtesse(s), %d occupée(s) · aujourd'hui %d visites, %s" % ["ouvert" if salon_open() else "fermé", int(staff["hotesse"]), salon_slots.size(), int(today["visites"]), _usd(today["salon"])], 15))
	if annex_level >= 1:
		if tripot:
			s_cour.add_child(_lbl("Tripot clandestin : %s (21 h – 3 h, environ %s de l'heure)." % ["ouvert" if tripot_open() else "fermé", _usd(4.0 * D.TRIPOT_RAKE * era_price_mult())], 15))
		else:
			var tpb := _btn_s("Installer un tripot clandestin dans la cour · %s" % _usd(D.TRIPOT_PRICE), buy_tripot, 16)
			tpb.disabled = dirty_cash() < D.TRIPOT_PRICE
			s_cour.add_child(tpb)
			s_cour.add_child(_wrap("Une table de poker sous un auvent : quatre joueurs chaque nuit de 21 h à 3 h, la maison prélève sa part à chaque heure. Un peu de pression en plus.", 12, MUTED))
		var games := HBoxContainer.new()
		games.add_theme_constant_override("separation", 8)
		if tripot:
			games.add_child(_btn("♠ Jouer au poker", func(): mg.open("poker"), 15))
			games.add_child(_btn("🥊 Paris sur la boxe", func(): mg.open("boxe"), 15))
		if stand_tir:
			games.add_child(_btn("🎯 Stand de tir", func(): mg.open("tir"), 15))
		if games.get_child_count() > 0:
			s_cour.add_child(games)
		if not stand_tir:
			var stb := _btn("Installer un stand de tir dans la cour · %s" % _usd(D.STAND_TIR_PRICE), buy_stand_tir, 16)
			stb.disabled = money < D.STAND_TIR_PRICE
			s_cour.add_child(stb)
			s_cour.add_child(_wrap("Des bouteilles vides sur des tonneaux : tes hommes s'y entraînent (mini-jeu) pour gagner des points de combat.", 12, MUTED))
	_office_salon_ups(s_cour)
	s_cour.add_child(_btn("Voir l'arrière-cour", _view_annex))
	var s_veh := _fold(box, "vehicules", "🚚 Véhicules")
	var tb := _btn("Acheter un camion de livraison · %s (tu en as %d)" % [_usd(D.TRUCK_PRICE), own_trucks], buy_truck, 16)
	tb.disabled = money < D.TRUCK_PRICE
	s_veh.add_child(tb)
	s_veh.add_child(_wrap("Les camions font la navette : ils complètent le bar jusqu'au stock souhaité de chaque alcool (réglable dans Bureau → Stocks), %d bouteilles par voyage au plus." % D.SHUTTLE_LOAD, 12, MUTED))
	if trans != null:
		s_veh.add_child(_btn("🚚 Compagnie de transport (chauffeurs, contrats) ▸", func(): empire.open("transport"), 14))
	if repealed() or own_semis > 0:
		var rs := HBoxContainer.new()
		rs.add_theme_constant_override("separation", 8)
		s_veh.add_child(rs)
		if trans != null and bool(trans.owned):
			var sb := _btn("Acheter une semi-remorque « %s Distilling Co. » · %s (tu en as %d)" % [semi_maker(), _usd(SEMI_PRICE), own_semis], buy_semi, 15)
			sb.disabled = money < SEMI_PRICE or not repealed()
			rs.add_child(sb)
		else:
			rs.add_child(_lbl("Les semi-remorques s'achètent avec une compagnie de transport (hangar de Kinzie Street).", 13, MUTED))
		if own_trucks > 0:
			rs.add_child(_btn("Revendre un camion de livraison · +%s" % _usd(D.TRUCK_PRICE * TRUCK_RESALE), sell_truck, 13))
		s_veh.add_child(_wrap("Depuis l'abrogation, la distillerie peut rouler à son nom. La semi-remorque va chercher les matières premières chez le grossiste à la place de ses camions : une commande entière tient dans la remorque, et les commandes qui se suivent (achats et réappro automatique) montent dans la même tant qu'elle n'est pas arrivée. Moins de camions empilés devant Joe's. Les camions de livraison gardent la navette des bouteilles entre l'entrepôt et le bar : n'en revends pas trop.", 12, MUTED))
	if brewery and not truck_yard:
		var yb := _btn("Aménager l'aire de chargement de la brasserie · %s" % _usd(yard_price()), buy_truck_yard, 15)
		yb.disabled = money < yard_price()
		s_veh.add_child(yb)
		s_veh.add_child(_wrap("Le terrain vide le long de la voie de service, goudronné, clôturé et éclairé : trois places de camion et une place de semi-remorque. La flotte y attend entre deux tournées, et la semi descend au quai de la brasserie décharger les matières premières (hors de State Street).", 12, MUTED))
	elif truck_yard:
		s_veh.add_child(_lbl("✓ Aire de chargement de la brasserie (3 places de camion, 1 de semi-remorque)", 13, Color(0.55, 0.9, 0.5)))
	if warehouse_owned and own_trucks > 0:
		s_veh.add_child(_btn("Envoyer un camion maintenant (entrepôt → bar)", func(): _shuttle_dispatch(true), 15))


func _office_production(box: VBoxContainer) -> void:
	box.add_child(_wrap("Recettes pour 12 bouteilles (une colonne fait 36 bouteilles et consomme trois fois plus). Un distillateur fait tourner deux appareils dans son lieu. Une cuve de fermentation proche accélère un alambic de 25 %. Le rhum, la bière et le bourbon ne se font qu'à l'entrepôt.", 13, MUTED))
	box.add_child(_wrap("Qualité : une colonne fait mieux qu'un alambic, les cuves proches, la compétence Maître distillateur et un distillateur expert l'améliorent ; le bourbon vieilli en fût est le meilleur. Une bonne qualité fait accepter des prix plus hauts et rend les clients plus heureux.", 13, MUTED))
	for r in D.RECIPES:
		var rec: Dictionary = D.RECIPES[r]
		var parts := []
		for k in rec["besoin"]:
			parts.append("%d × %s" % [rec["besoin"][k], D.ITEMS[k]["nom"]])
		var extra := ""
		if rec.get("entrepot", false):
			extra += " · entrepôt seulement"
		if int(rec.get("rendement", 1)) > 1:
			extra += " · donne %d fois plus de bouteilles" % int(rec["rendement"])
		if float(rec.get("qualite", 0.0)) > 0.0:
			extra += " · vieilli : meilleure qualité"
		box.add_child(_wrap("%s (%d h) : %s%s" % [rec["nom"], int(rec["duree"] / 60.0), ", ".join(parts), extra], 13, CREAM))
	box.add_child(HSeparator.new())
	var list := _stills()
	if list.is_empty():
		box.add_child(_lbl("Aucun alambic : installe-en un en mode construction (B).", 15, Color(1, 0.55, 0.4)))
	var num := 1
	for o in list:
		var oo: Dictionary = o
		var st: Dictionary = o["still"]
		var status := ""
		if st["running"]:
			status = "%s en cours : %d %% (vitesse ×%.2f)" % [D.RECIPES[st["recipe"]]["nom"], int(st["t"] / _still_duration(o) * 100.0), _still_speed(o)]
			if not bool(st.get("heating", true)):
				status += " · en pause : aucun distillateur disponible"
		else:
			var miss := _missing_for(o)
			status = "Prêt à lancer" if miss.is_empty() else "Il manque : " + ", ".join(miss)
		var rbox := HBoxContainer.new()
		for rid in D.RECIPES:
			if D.RECIPES[rid].get("entrepot", false) and o["loc"] != "entrepot":
				continue
			var rr: String = rid
			var rb := _btn(D.SPIRIT_NAME[rid], func(): _set_recipe(oo, rr))
			rb.toggle_mode = true
			rb.button_pressed = st["recipe"] == rid
			rb.disabled = st["running"] and st["recipe"] != rid      # pendant la distillation, seule la recette en cours reste allumée
			rbox.add_child(rb)
		var auto := CheckBox.new()
		auto.text = "Relancer tout seul"
		auto.focus_mode = Control.FOCUS_NONE
		auto.button_pressed = st["auto"]
		auto.toggled.connect(func(on): oo["still"]["auto"] = on)
		var launch: Control
		if st["running"]:
			# à droite : ce qui est en train de distiller, à la couleur de l'alcool
			var sc: Color = SPIRIT_COL.get(st["recipe"], GOLD)
			launch = _lbl("● En cours : %s" % D.SPIRIT_NAME[st["recipe"]], 16, sc.lightened(0.2))
		else:
			launch = _btn("Lancer", func(): _launch(oo))
		var nm := "%s n°%d — %s" % ["Colonne" if o["type"] == "colonne" else "Alambic", num, D.LOC_NAME[o["loc"]]]
		_row(box, [_fixed(_lbl(nm, 16, GOLD), 260), rbox, auto, launch])
		box.add_child(_lbl("      %s · qualité prévue %s" % [status, _stars(_batch_quality(o))], 13, MUTED))
		num += 1
	for loc in ["cave", "entrepot"]:
		if loc == "entrepot" and not warehouse_owned:
			continue
		var n := 0
		for o in list:
			if o["loc"] == loc:
				n += 1
		if n > 0 and int(staff[loc]) * 2 < n:
			box.add_child(_lbl("⚠ %s : %d appareils mais seulement %d distillateur(s). Embauches-en dans l'onglet Personnel." % [D.LOC_NAME[loc], n, int(staff[loc])], 14, Color(1, 0.55, 0.4)))


func _office_staff(box: VBoxContainer) -> void:
	for k in D.STAFF:
		var kk: String = k
		var sd: Dictionary = D.STAFF[k]
		var b1 := _btn("Embaucher", func(): hire(kk, 1))
		var b2 := _btn("Renvoyer", func(): hire(kk, -1))
		b1.disabled = int(staff[k]) >= staff_max(k) or (k == "entrepot" and not warehouse_owned) or (k == "hotesse" and annex_level < 2)
		_row(box, [_fixed(_lbl(sd["nom"], 17, GOLD), 300), _fixed(_lbl("%d / %d · %s par jour chacun" % [int(staff[k]), staff_max(k), _usd(sd["salaire"])], 15), 280), b1, b2])
		box.add_child(_lbl("      " + sd["info"], 12, MUTED))
		var people_arr: Array = staff_people.get(k, [])
		var tr_d: Dictionary = D.TRAITS.get(k, {})
		for i in people_arr.size():
			var pe: Dictionary = people_arr[i]
			var tinfo: Dictionary = tr_d.get(pe["trait"], {})
			var idx: int = i
			var good := String(tinfo.get("info", "")).find("−") < 0 and not (String(pe["trait"]) in ["lent", "maladroit", "maladroite", "fatigue", "filou"])
			_row(box, [_fixed(_lbl("      • %s" % pe["nom"], 14), 200), _fixed(_lbl(String(tinfo.get("nom", "")), 14, Color(0.55, 0.9, 0.5) if good else Color(1, 0.6, 0.4)), 130),
				_fixed(_lbl(String(tinfo.get("info", "")), 12, MUTED), 360), _btn("Renvoyer", func(): fire_employee(kk, idx), 12)])
	box.add_child(HSeparator.new())
	box.add_child(_lbl("Frais quotidiens (payés à 6 h, loyers compris) : %s" % _usd(_daily_costs()), 16, CREAM))


func _office_ads(box: VBoxContainer) -> void:
	box.add_child(_wrap("La publicité rend Joe's plus visible : plus de passants s'arrêtent et entrent. Les campagnes se cumulent. Le coût est payé chaque matin avec les salaires.", 14, MUTED))
	for a in D.ADS:
		var id: String = a
		var ad: Dictionary = D.ADS[a]
		var on := id in ads_active
		var b := _btn("Arrêter" if on else "Lancer", func(): toggle_ad(id), 15)
		b.toggle_mode = true
		b.button_pressed = on
		b.disabled = ad["legal"] and not repealed() and not on
		var fx := "+%d %% de visibilité" % int(float(ad["bonus"]) * 100)
		if float(ad["chic"]) > 0.0:
			fx += ", +%d %% pour les gens chics" % int(float(ad["chic"]) * 100)
		if float(ad["heat"]) > 0.0 and not repealed():
			fx += ", pression +%d par jour" % int(ad["heat"])
		_row(box, [_fixed(_lbl(ad["nom"], 16, GOLD if on else CREAM), 330), _fixed(_lbl("%s / jour" % _usd(ad["cout"]), 15, GOLD), 90), _fixed(_lbl(fx, 13, CREAM), 380), b])
		var info: String = ad["info"]
		if ad["legal"] and not repealed():
			info += " Disponible à partir du 5 décembre 1933."
		box.add_child(_wrap("      " + info, 12, MUTED))
	box.add_child(HSeparator.new())
	box.add_child(_lbl("Visibilité totale : +%d %% · coût : %s par jour" % [int((ad_mult("ouvrier") - 1.0) * 100), _usd(ad_cost())], 17, GOLD))


const LEDGER_NAMES := {
	"bar": "Bar (verres et pourboires)", "salon": "Salon Rouge", "tripot": "Tripot", "casino": "Casino du sous-sol", "cabaret": "Cabaret (paris)",
	"racket": "Racket des quartiers", "speakeasies": "Speakeasies et bars", "braquages": "Braquages", "affaires": "Affaires (casinos, courses, syndicat, mairie)",
	"loterie": "Loterie clandestine", "marche_noir": "Marché noir", "docks": "Docks de New York", "syndicats": "Racket syndical", "prets": "Prêts usuraires",
	"lac": "Casino flottant", "midway": "Aéroport Midway", "fausse": "Fausse monnaie",
	"armee": "Contrats de l'armée", "surplus": "Recel des surplus", "ventes": "Ventes (bouteilles, mobilier)", "jeux": "Mini-jeux et stand de tir",
	"evenements": "Événements du bar", "annees50": "Affaires des années 50", "annees60": "Affaires des années 60", "contrebande": "Contrebande de cigarettes", "quartier": "Petits commerces du quartier", "vegas": "Las Vegas (Mirage d'Or)", "bourse": "Bourse et immobilier", "capos": "Budgets des caporegimes", "armes": "Trafic d'armes", "berlin": "Berlin (marché noir, pont aérien, frontière)", "europe": "Europe et Suisse (colis, or)", "famille": "Famille (fêtes, prison)", "commission": "Commission (dîme, arbitrages, contrats)", "charite": "Œuvres de charité", "boxe": "Club de boxe (bourses)", "machines": "Machines à sous", "recel": "Recel automobile", "chantiers": "Entente sur les chantiers", "bons": "Bons de guerre", "penicilline": "Pénicilline", "commerces": "Commerces légaux (surplus d'usine)", "transport": "Compagnie de transport (contrats, chauffeurs)", "impots": "Impôts (commerces, marque)", "marque": "Marque d'alcool (contrats)", "mairie": "Mairie (marchés publics, enveloppes)", "primes": "Primes (objectifs, campagne)", "divers": "Divers",
	"personnel": "Personnel du bar", "hommes": "Hommes de main", "lieutenants": "Lieutenants", "loyers": "Loyers et charges", "publicite": "Publicité",
	"corruption": "Pots-de-vin et contacts", "blanchiment": "Frais de blanchiment", "matieres": "Matières premières", "parrain": "Compte du Parrain (virements)",
	"achats": "Achats et divers (mobilier, armes, immobilier…)",
}


var ledger_dirty := {}               # part de chaque recette du jour arrivée en argent sale
var _last_cat := ""
# recettes toujours illégales (argent sale), quel que soit le chemin du code
const DIRTY_CATS := ["racket", "contrebande", "braquages", "loterie", "marche_noir", "docks", "syndicats", "prets", "surplus", "salon", "tripot", "casino", "cabaret", "jeux", "machines", "recel", "chantiers", "penicilline"]


func note_dirty(a: float) -> void:
	# appelé par empire.dirty_income : la recette qu'on vient d'inscrire est de l'argent sale
	if a > 0.0 and _last_cat != "":
		ledger_dirty[_last_cat] = float(ledger_dirty.get(_last_cat, 0.0)) + a


func is_dirty_cat(cat: String, dirty: Dictionary, amount: float) -> bool:
	if DIRTY_CATS.has(cat):
		return true
	return float(dirty.get(cat, 0.0)) >= amount * 0.5 and amount > 0.0


func book(cat: String, amount: float) -> void:
	if amount == 0.0:
		return
	if amount > 0.0:
		_last_cat = cat
	ledger[cat] = float(ledger.get(cat, 0.0)) + amount


func _book_daily_costs() -> void:
	# détaille les frais quotidiens dans les comptes du jour (même total que _daily_costs)
	var parts := {"loyers": D.RENT + (D.WAREHOUSE_RENT if warehouse_owned else 0.0) + (D.ANNEX_RENT if annex_level >= 1 else 0.0) + (D.SALON_RENT if annex_level >= 2 else 0.0) + (D.CASINO_RENT if casino else 0.0),
		"personnel": 0.0, "publicite": ad_cost(), "hommes": 0.0, "lieutenants": 0.0}
	for k in staff:
		parts["personnel"] += int(staff[k]) * float(D.STAFF[k]["salaire"]) * wage_mult()
	if empire != null:
		parts["hommes"] = float(empire.daily_costs())
	if pol != null:
		parts["lieutenants"] = float(pol.daily_costs())
	var tot := 0.0
	for k2 in parts:
		tot += float(parts[k2])
	var real := _daily_costs()
	for k3 in parts:
		if tot > 0.0:
			book(k3, -float(parts[k3]) * real / tot)


func _fin_detail(r: Dictionary) -> Dictionary:
	var d = r.get("detail", {})
	if typeof(d) == TYPE_DICTIONARY and not d.is_empty():
		return d
	# anciennes journées, sans détail
	return {"bar": float(r.get("bar", 0.0)), "salon": float(r.get("salon", 0.0)), "racket": float(r.get("famille", 0.0)), "loyers": -float(r.get("frais", 0.0)), "achats": float(r.get("autres", 0.0))}


func _fin_lines(box: VBoxContainer, title: String, items: Array, col0: Color, total: float, sale = null) -> void:
	box.add_child(_lbl(title, 16, col0))
	for it in items:
		# recettes : vert si l'argent arrive propre, orange s'il arrive sale
		var col := col0
		if typeof(sale) == TYPE_DICTIONARY and is_dirty_cat(String(it[0]), sale, float(it[1])):
			col = Color(1.0, 0.6, 0.2)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(_fixed(_lbl(String(LEDGER_NAMES.get(it[0], it[0])), 13), 300))
		row.add_child(_fixed(_lbl(_usd(absf(float(it[1]))), 13, col), 90))
		var pb := ProgressBar.new()
		pb.max_value = 100
		pb.value = 100.0 * absf(float(it[1])) / maxf(1.0, total)
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(160, 10)
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fill := StyleBoxFlat.new()
		fill.bg_color = col
		pb.add_theme_stylebox_override("fill", fill)
		row.add_child(pb)
		row.add_child(_lbl("%d %%" % int(round(pb.value)), 12, MUTED))
		if it.size() > 2:
			row.add_child(_lbl("· moy. 7 j : %s" % _usd(absf(float(it[2]))), 12, MUTED))
		box.add_child(row)


func _set_price(sp: String, d: float) -> void:
	prices[sp] = clampf(snappedf(prices[sp] + d, 0.05), 0.1, 3.0)
	_refresh_office()


func _office_prices(box: VBoxContainer) -> void:
	# prix du verre au bar (déplacés depuis le panneau de droite)
	box.add_child(_lbl("Prix du verre au bar", 18, GOLD))
	box.add_child(_wrap("Trop cher, les clients boudent ; pas assez, tu travailles pour rien. Le prix conseillé suit l'époque et la qualité de ton alcool.", 12, MUTED))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 40)
	g.add_theme_constant_override("v_separation", 4)
	box.add_child(g)
	for sp in D.SPIRITS:
		if sp in D.NEW_SPIRITS and not warehouse_owned and int(verres[sp]) <= 0:
			continue
		var spn: String = sp
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var nl := _lbl(D.SPIRIT_NAME[sp], 15)
		nl.custom_minimum_size = Vector2(80, 0)
		row.add_child(nl)
		row.add_child(_btn("−", func(): _set_price(spn, -0.05), 13))
		var pl := _lbl(_usd(prices[sp]), 16, GOLD)
		pl.custom_minimum_size = Vector2(64, 0)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(pl)
		row.add_child(_btn("+", func(): _set_price(spn, 0.05), 13))
		var ref: float = D.REF_PRICE[sp] * era_price_mult() * float(quality[sp])
		row.add_child(_lbl("conseillé ≈ %s" % _usd(ref), 12, MUTED))
		g.add_child(row)
	box.add_child(HSeparator.new())


func _office_finances(box: VBoxContainer) -> void:
	_office_prices(box)
	box.add_child(_wrap("Les comptes de chaque journée (de 6 h à 6 h), poste par poste. Les recettes « sales » partent ensuite au blanchiment, puis au compte du Parrain.", 13, MUTED))
	# la journée en cours
	var cur_in := 0.0
	var cur_out := 0.0
	for k in ledger:
		if float(ledger[k]) > 0.0:
			cur_in += float(ledger[k])
		else:
			cur_out -= float(ledger[k])
	box.add_child(_lbl("Aujourd'hui, jusqu'ici : +%s de recettes, −%s de dépenses enregistrées" % [_usd(cur_in), _usd(cur_out)], 14, CREAM))
	if finance_hist.is_empty():
		box.add_child(_lbl("Pas encore de journée complète : reviens demain matin.", 16, CREAM))
		return
	var days := finance_hist.slice(maxi(0, finance_hist.size() - 14))
	# moyennes sur 7 jours
	var week := finance_hist.slice(maxi(0, finance_hist.size() - 7))
	var avg := {}
	for r in week:
		var d0 := _fin_detail(r)
		for k0 in d0:
			avg[k0] = float(avg.get(k0, 0.0)) + float(d0[k0]) / week.size()
	var last: Dictionary = finance_hist[finance_hist.size() - 1]
	var det := _fin_detail(last)
	var ins := []
	var outs := []
	var tin := 0.0
	var tout := 0.0
	for k1 in det:
		var v := float(det[k1])
		if absf(v) < 0.005:
			continue
		if v > 0.0:
			ins.append([k1, v, avg.get(k1, 0.0)])
			tin += v
		else:
			outs.append([k1, v, avg.get(k1, 0.0)])
			tout -= v
	ins.sort_custom(func(a, b): return float(a[1]) > float(b[1]))
	outs.sort_custom(func(a, b): return float(a[1]) < float(b[1]))
	var net := float(last["net"])
	box.add_child(_lbl("Hier (J%d · %s) : %s" % [int(last["j"]), last["date"], ("+" if net >= 0.0 else "") + _usd(net)], 20, Color(0.55, 0.9, 0.5) if net >= 0.0 else Color(1, 0.45, 0.35)))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 30)
	box.add_child(cols)
	var lin := VBoxContainer.new()
	var lout := VBoxContainer.new()
	cols.add_child(lin)
	cols.add_child(lout)
	var sale = last.get("sale", {})
	if typeof(sale) != TYPE_DICTIONARY:
		sale = {}
	var t_clean := 0.0
	var t_dirty := 0.0
	for it in ins:
		if is_dirty_cat(String(it[0]), sale, float(it[1])):
			t_dirty += float(it[1])
		else:
			t_clean += float(it[1])
	_fin_lines(lin, "Ce qui rapporte · %s" % _usd(tin), ins, Color(0.45, 0.8, 0.4), tin, sale)
	var lg := HBoxContainer.new()
	lg.add_theme_constant_override("separation", 14)
	lg.add_child(_lbl("■ argent propre %s" % _usd(t_clean), 13, Color(0.45, 0.8, 0.4)))
	lg.add_child(_lbl("■ argent sale %s" % _usd(t_dirty), 13, Color(1.0, 0.6, 0.2)))
	lin.add_child(lg)
	_fin_lines(lout, "Ce qui coûte · %s" % _usd(tout), outs, Color(0.9, 0.45, 0.35), tout)
	box.add_child(HSeparator.new())
	# graphique des 14 derniers jours
	var top := 1.0
	for r1 in days:
		top = maxf(top, maxf(_fin_in(r1), _fin_out(r1)))
	var chart := HBoxContainer.new()
	chart.add_theme_constant_override("separation", 10)
	box.add_child(chart)
	for r2 in days:
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(52, 0)
		col.add_theme_constant_override("separation", 2)
		chart.add_child(col)
		var n2 := float(r2["net"])
		var nl := _lbl(("+" if n2 >= 0.0 else "") + _usd(n2), 11, Color(0.55, 0.9, 0.5) if n2 >= 0.0 else Color(1, 0.45, 0.35))
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(nl)
		var bars := HBoxContainer.new()
		bars.custom_minimum_size = Vector2(52, 150)
		bars.add_theme_constant_override("separation", 3)
		bars.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_child(bars)
		for pair in [[_fin_in(r2), Color(0.45, 0.8, 0.4)], [_fin_out(r2), Color(0.85, 0.35, 0.28)]]:
			var holder := VBoxContainer.new()
			holder.custom_minimum_size = Vector2(20, 150)
			bars.add_child(holder)
			var sp := Control.new()
			sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
			holder.add_child(sp)
			var bar := ColorRect.new()
			bar.color = pair[1]
			bar.custom_minimum_size = Vector2(20, maxf(2.0, 145.0 * float(pair[0]) / top))
			holder.add_child(bar)
		var dl := _lbl("J%d" % int(r2["j"]), 12, MUTED)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(dl)
	_row(box, [_lbl("■ recettes", 13, Color(0.45, 0.8, 0.4)), _lbl("■ dépenses", 13, Color(0.85, 0.35, 0.28))])


func _fin_in(r: Dictionary) -> float:
	var t := 0.0
	var d := _fin_detail(r)
	for k in d:
		t += maxf(0.0, float(d[k]))
	return t


func _fin_out(r: Dictionary) -> float:
	var t := 0.0
	var d := _fin_detail(r)
	for k in d:
		t += maxf(0.0, -float(d[k]))
	return t


func _office_stocks(box: VBoxContainer) -> void:
	for loc in ["cave", "entrepot"]:
		if loc == "entrepot" and not warehouse_owned:
			continue
		box.add_child(_lbl("%s — réserve %d / %d places" % [D.LOC_NAME[loc], _stored(loc), _capacity(loc)], 18, GOLD))
		if loc == "entrepot":
			var ah := HBoxContainer.new()
			ah.add_theme_constant_override("separation", 8)
			var tg := _btn("Réappro auto : %s" % ("ACTIVÉ" if wh_auto else "désactivé"), _toggle_wh_auto, 14)
			tg.add_theme_color_override("font_color", Color(0.55, 0.9, 0.5) if wh_auto else MUTED)
			ah.add_child(tg)
			ah.add_child(_btn("Commander maintenant", func(): _auto_restock_wh(true), 14))
			box.add_child(ah)
			box.add_child(_wrap("Règle la quantité voulue de chaque matière : chaque matin, le grossiste livre ce qui manque à l'entrepôt, si tu as l'argent et la place (les quantités sont réduites sinon).", 12, MUTED))
		for k in D.RAW_KEYS:
			if loc != "entrepot":
				_row(box, [_fixed(_lbl(D.ITEMS[k]["nom"], 15), 340), _lbl(str(raw[loc][k]), 16, GOLD)])
				continue
			var kk: String = k
			var tgt := int(wh_targets.get(k, 0))
			var have := int(raw[loc][k])
			_row(box, [_fixed(_lbl(D.ITEMS[k]["nom"], 15), 340), _fixed(_lbl(str(have), 16, GOLD if tgt == 0 or have >= tgt else Color(1.0, 0.6, 0.35)), 50),
				_lbl("viser", 12, MUTED), _btn("−10", func(): _set_wh_target(kk, -10), 12), _btn("−", func(): _set_wh_target(kk, -1), 12),
				_fixed(_lbl(str(tgt) if tgt > 0 else "—", 15, CREAM), 40), _btn("+", func(): _set_wh_target(kk, 1), 12), _btn("+10", func(): _set_wh_target(kk, 10), 12),
				_lbl("(%s l'unité)" % _usd(item_price(k)), 12, MUTED)])
		box.add_child(HSeparator.new())
	box.add_child(_lbl("Alcool prêt à servir au bar", 18, GOLD))
	for sp in D.SPIRITS:
		_row(box, [_fixed(_lbl(D.SPIRIT_NAME[sp], 15), 200), _fixed(_lbl("%d bouteilles (%d verres)" % [int(verres[sp] / 10), int(verres[sp])], 16, GOLD), 260),
			_lbl("qualité " + _stars(float(quality[sp])), 15, CREAM)])
	box.add_child(HSeparator.new())
	box.add_child(_lbl("Réapprovisionnement automatique du bar", 18, GOLD))
	if not warehouse_owned or own_trucks <= 0:
		box.add_child(_wrap("Il faut l'entrepôt et au moins un camion : les camions complètent alors le bar jusqu'au stock souhaité ci-dessous.", 13, MUTED))
	else:
		box.add_child(_wrap("Dès qu'il manque des bouteilles au bar par rapport au stock souhaité, un camion part de l'entrepôt pour compléter (les bouteilles déjà en route sont comptées). Mets 0 pour ne jamais réapprovisionner un alcool.", 13, MUTED))
	for spt2 in D.SPIRITS:
		var st_sp: String = spt2
		var cur_b := int(verres[spt2] / 10)
		var tgt := int(bar_target[spt2])
		var col_b := Color(0.55, 0.9, 0.5) if cur_b >= tgt else Color(1, 0.6, 0.4)
		_row(box, [_fixed(_lbl(D.SPIRIT_NAME[spt2], 15), 140), _fixed(_lbl("au bar : %d" % cur_b, 14, col_b), 110), _fixed(_lbl("entrepôt : %d" % int(wh_bottles[spt2]), 14, MUTED), 120),
			_btn("−10", func(): _set_target(st_sp, -10)), _btn("−5", func(): _set_target(st_sp, -5)), _fixed(_lbl("souhaité : %d" % tgt, 15, GOLD), 120),
			_btn("+5", func(): _set_target(st_sp, 5)), _btn("+10", func(): _set_target(st_sp, 10))])
	if warehouse_owned and own_trucks > 0:
		box.add_child(_btn("Envoyer un camion maintenant (entrepôt → bar)", func(): _shuttle_dispatch(true), 15))
	if warehouse_owned:
		var whp := []
		for spw2 in D.SPIRITS:
			whp.append("%s %d" % [String(D.SPIRIT_NAME[spw2]).to_lower(), int(wh_bottles[spw2])])
		box.add_child(_lbl("Bouteilles en attente à l'entrepôt : " + ", ".join(whp), 15))
		box.add_child(_lbl("Stock maximum à l'entrepôt", 16, GOLD))
		box.add_child(_wrap("Au-delà, le grossiste Kaminski emporte chaque heure le surplus de production, au cours du jour (argent sale tant que le bar n'a pas de licence). 0 = sans limite.", 12, MUTED))
		for spm in D.SPIRITS:
			var sm: String = spm
			var mxv := int(wh_max.get(spm, 0))
			_row(box, [_fixed(_lbl(D.SPIRIT_NAME[spm], 15), 140), _fixed(_lbl("en stock : %d" % int(wh_bottles[spm]), 14, MUTED), 120),
				_btn("−50", func(): set_wh_max(sm, -50)), _btn("−10", func(): set_wh_max(sm, -10)), _fixed(_lbl(("max : %d" % mxv) if mxv > 0 else "max : sans limite", 15, GOLD), 150),
				_btn("+10", func(): set_wh_max(sm, 10)), _btn("+50", func(): set_wh_max(sm, 50))])
	box.add_child(HSeparator.new())
	box.add_child(_lbl("Vendre en gros au grossiste Kaminski", 18, GOLD))
	var wsp := []
	for spx in D.SPIRITS:
		wsp.append("%s %s (revient %s)" % [String(D.SPIRIT_NAME[spx]).to_lower(), _usd(wholesale_price(spx)), _usd(_batch_cost(spx) / (12.0 * int(D.RECIPES[spx].get("rendement", 1))))])
	box.add_child(_wrap("Le cours change chaque matin (aujourd'hui : %d %% du prix normal). Prix par bouteille, selon la qualité : %s." % [int(wholesale_rate * 100), ", ".join(wsp)], 13, MUTED))
	for loc2 in ["cave", "entrepot"]:
		if loc2 == "entrepot" and not warehouse_owned:
			continue
		for sp2 in D.SPIRITS:
			var l3: String = loc2
			var s3: String = sp2
			var have := int(verres[sp2] / 10) if loc2 == "cave" else int(wh_bottles[sp2])
			var lbl_txt := "%s — %s : %d bouteille(s)" % ["Bar" if loc2 == "cave" else "Entrepôt", D.SPIRIT_NAME[sp2], have]
			var b1 := _btn("Vendre 1", func(): sell_bottles(s3, l3, 1))
			var b12 := _btn("Vendre 12", func(): sell_bottles(s3, l3, 12))
			var ball := _btn("Tout vendre · %s" % _usd(wholesale_price(sp2) * have), func(): sell_bottles(s3, l3, 100000))
			for bb in [b1, b12, ball]:
				bb.disabled = have <= 0
			_row(box, [_fixed(_lbl(lbl_txt, 15), 340), b1, b12, ball])
	box.add_child(HSeparator.new())


func _batch_cost(recipe: String) -> float:
	var c := 0.0
	var need: Dictionary = D.RECIPES[recipe]["besoin"]
	for k in need:
		c += item_price(k) * need[k]
	return c


func _cart_clear() -> void:
	cart.clear()
	_refresh_office()


func _cart_add(k: String, d: int) -> void:
	var q: int = maxi(0, int(cart.get(k, 0)) + d)
	if q == 0:
		cart.erase(k)
	else:
		cart[k] = q
	_refresh_office()


func _set_recipe(o: Dictionary, r: String) -> void:
	if D.RECIPES[r].get("entrepot", false) and o["loc"] != "entrepot":
		show_banner("Le %s ne se fabrique qu'à l'entrepôt." % D.SPIRIT_NAME[r].to_lower())
		return
	if not o["still"]["running"]:
		o["still"]["recipe"] = r
	_refresh_office()


func _launch(o: Dictionary) -> void:
	if not start_still(o):
		show_banner("Impossible de lancer : il manque des ingrédients.")
	elif int(staff[o["loc"]]) == 0:
		show_banner("Fournée lancée… mais il faut un distillateur pour chauffer.")
	_refresh_office()


func set_speed(s: float) -> void:
	speed_mult = s


## met le jeu en pause tout seul sur un événement important (option « Pause automatique »)
func auto_pause(why: String) -> void:
	if chrono != null and chrono.ff_on:
		chrono.ff_stop("Arrêt : %s." % why)       # l'avance rapide s'arrête toujours sur un événement important
		return
	if in_title or booting or not bool(options.get("pause_auto", true)) or speed_mult <= 0.0:
		return
	set_speed(0.0)
	show_banner("⏸ Pause automatique : %s." % why)


func passants_mult() -> float:
	var q := String(options.get("qualite", "haute"))
	return 1.0 if q == "haute" else (0.75 if q == "moyenne" else 0.5)


## caméra très dézoomée : on masque les petits détails (bornes, bancs, scènes de rue, affiches)
func _lod_tick(force := false) -> void:
	if cam == null:
		return
	var q := String(options.get("qualite", "haute"))
	var lim := 44.0 if q == "haute" else (38.0 if q == "moyenne" else 32.0)
	var far := cam.size > lim and not in_title
	if far == far_view and not force:
		return
	far_view = far
	if vie_rue != null and vie_rue.node != null and is_instance_valid(vie_rue.node):
		vie_rue.node.visible = not far
	if mobilier != null:
		mobilier.set_far(far)


func _update_ui(delta: float) -> void:
	if police_prot():
		heat = 0.0
	if ui.has("juke_btn"):
		var has_juke := false
		for o in placed:
			if o["type"] == "jukebox":
				has_juke = true
				break
		ui["juke_btn"].visible = has_juke
		ui["juke_btn"].tooltip_text = "Sur la platine : " + audio.track_name() + "\nClique pour changer de disque."
	var h := int(hour())
	var m := int(fmod(game_min, 60.0))
	# vert : l'argent propre seul (la caisse totale moins l'argent sale), rouge : l'argent sale
	ui["money"].text = _usd_short(money - dirty_cash())
	ui["money_dirty"].text = _usd_short(dirty_cash())
	ui["money"].tooltip_text = "Argent propre : %s\nAchats légaux (commerces, immobilier, voitures, avocats…).\nCaisse totale (propre + sale) : %s" % [_usd(money - dirty_cash()), _usd(money)]
	ui["money_dirty"].tooltip_text = "Argent sale : %s\nAchats illégaux (hommes, armes, pots-de-vin, contrebande…). Le blanchiment le transforme en argent propre." % _usd(dirty_cash())
	var need: int = empire.xp_need()
	ui["boss"].text = "Boss niv. %d%s%s" % [empire.level, ("  · %d pt(s) !" % empire.points) if empire.points > 0 else "", (("  · en prison encore %s" if empire.boss_in_prison() else "  · au lit encore %s") % empire.boss_rest_text()) if empire.boss_wounded() else ""]
	ui["xp"].max_value = need
	ui["xp"].value = empire.xp
	audio.music_level(pianist_playing())
	var occ_n := 0
	for sk2 in seats:
		if seats[sk2]["taken"] != null:
			occ_n += 1
	var near_bar := view_level == 1 or Vector2(cam_pivot.position.x, cam_pivot.position.z).distance_to(Vector2(0, -6)) < 30.0
	var crowd_lv := (clampf(occ_n / maxf(1.0, seats.size() * 0.6), 0.0, 1.0) if near_bar and bar_open() else 0.0) * (0.35 if view_level == 1 else 1.0) * 0.4
	var street_lv := (0.7 - 0.35 * night_factor()) if view_level == 0 and not in_title else 0.12
	audio.set_ambience(crowd_lv, street_lv, delta)
	var wicon := {"clair": "", "pluie": " · pluie", "neige": " · neige"}
	ui["clock"].text = "%s  ·  jour %d  ·  %02d:%02d %s%s" % [date_text(), int(day), h, m, "☾" if night_factor() > 0.5 else "☀", wicon[weather]]
	var stock_parts := []
	for sps in D.SPIRITS:
		if int(verres[sps]) > 0 or sps in ["gin", "whisky"]:
			var nb := int(verres[sps] / 10)
			stock_parts.append("%s %s%d" % [D.SPIRIT_NAME[sps], "⚠" if nb < 3 else "", nb])
	var stock_txt := "   ".join(stock_parts)
	if coups != null and (int(coups.cig_stock) > 0 or warehouse_owned):
		var cv := float(coups.cig_value)
		var eu_lots: int = int(eur.exp_stock.get("cigarettes", 0)) if eur != null and bool(eur.exp_wh) else 0
		stock_txt += "\nCigarettes : %d cartouches · %s pièce%s%s" % [int(coups.cig_stock), _usd(cv), (" (Salon Rouge %s)" % _usd(cv * 1.5)) if annex_level >= 2 else "", (" · réserve EU Export : %d" % (eu_lots * 50)) if eu_lots > 0 else ""]
	ui["stock"].text = stock_txt
	ui["g_sat"].value = satisfaction * 100.0
	ui["g_rep"].value = clampf(reputation * 100.0 / 1.5, 0.0, 100.0)
	ui["g_sat_lbl"].text = "Satisfaction %d %%" % int(satisfaction * 100)
	ui["g_rep_lbl"].text = "Réputation %d %%" % int(reputation * 100)
	ui["g_heat"].value = heat
	if police_prot():
		ui["prot_btn"].text = "Protégé par la police : %d j" % (police_prot_until - int(day))
		ui["prot_btn"].disabled = true
	else:
		ui["prot_btn"].text = "Protection policière 7 j (200 $)"
		ui["prot_btn"].disabled = money < 200.0
	ui["g_heat_lbl"].text = "Police %d" % int(heat)
	ui["g_heat_lbl"].tooltip_text = "La pression monte à %d %% de son rythme normal (petite famille : la police s'intéresse moins à toi jusqu'au niveau 11 du boss)." % int(growth_heat() * 100)
	ui["g_heat_lbl"].add_theme_color_override("font_color", Color(1.0, 0.45, 0.35) if heat >= 60.0 else CREAM)
	var ev: float = empire.evidence
	ui["g_dossier"].value = ev
	ui["g_dossier_lbl"].text = ("Dossier %d" % int(ev)) if empire.fed_active else "Dossier —"
	ui["g_dossier_lbl"].tooltip_text = "Preuves réunies par les fédéraux. À 100, le boss est inculpé."
	for sv in ui["speed_btns"]:
		ui["speed_btns"][sv].button_pressed = is_equal_approx(sv, speed_mult)
	var occ := 0
	for k in seats:
		if seats[k]["taken"] != null:
			occ += 1
	if closed_until > 0.0:
		ui["state_btn"].text = "Descente !"
		ui["state"].text = "Fermé par la police"
	else:
		ui["state_btn"].text = "● Ouvert" if is_open else "○ Fermé"
		ui["state"].text = "%d/%d places · %d en attente · prestige %d" % [occ, seats.size(), order_queue.size(), prestige]
	ui["state_btn"].add_theme_color_override("font_color", Color(0.55, 0.9, 0.5) if is_open and closed_until <= 0.0 else Color(1.0, 0.45, 0.35))
	if ui["details_box"].visible:
		var mix := _client_mix()
		ui["entry"].text = "Chance d'entrer : ouvriers %d %% · gangsters %d %% · chics %d %%\nDans la rue : %d %% d'ouvriers, %d %% de gangsters, %d %% de gens chics" % [
			int(entry_chance("ouvrier", "gin") * 100), int(entry_chance("gangster", "whisky") * 100), int(entry_chance("chic", "whisky") * 100),
			int(mix["ouvrier"] * 100), int(mix["gangster"] * 100), int(mix["chic"] * 100)]
		var piano := "pas de pianiste"
		if pianist_node != null:
			piano = "le pianiste joue ♪" if pianist_playing() else "pianiste (20 h – 2 h)"
		ui["ambiance"].text = "%s · %d serveuse(s) · %d barman(s) · pub +%d %%" % [piano, int(staff["serveuse"]), int(staff["barman"]), int((ad_mult("ouvrier") - 1.0) * 100)]
		if not mods.is_empty():
			ui["ambiance"].text += "\nÀ la une : " + mods_text().replace("\n", " · ")
	ui["t_clients"].text = str(int(today["clients"]))
	ui["t_verres"].text = str(int(today["verres"]))
	ui["t_recette"].text = _usd(today["recette"])
	ui["t_pourboires"].text = _usd(today["pourboires"])
	ui["t_produit"].text = str(int(today["produit"]))
	ui["t_partis"].text = str(int(today["partis"]))
	ui["t_partis"].add_theme_color_override("font_color", Color(1.0, 0.45, 0.35) if int(today["partis"]) > 0 else CREAM)
	_obj_t -= delta
	if _obj_t <= 0.0:
		_obj_t = 1.0
		_check_objectives()
	if not banner_queue.is_empty() and banner_t < 3.0:
		_banner_now(String(banner_queue.pop_front()))
	if banner_t > 0.0:
		banner_t -= delta
		ui["banner"].modulate.a = clampf(banner_t, 0.0, 1.0)
	_office_refresh_t -= delta
	if _office_refresh_t <= 0.0 and empire != null and empire._visible() and empire.tab == "o_production":
		_office_refresh_t = 1.0
		_refresh_office()


func _jukebox_menu() -> void:
	# clic sur le juke-box : on choisit le disque parmi ceux de l'époque
	var opts := []
	for id in AUDIO.TRACKS:
		if audio._in_era(id):
			var tid: String = id
			opts.append([("▶ " if audio.current == id else "") + String(AUDIO.TRACKS[id]["nom"]), func(): _jukebox_play(tid)])
	opts.append(["Au hasard", func(): _jukebox_next()])
	opts.append(["Fermer", func(): pass])
	_event_dialog("♪ Le juke-box", "Sur la platine : %s\n\nQuel disque veux-tu passer ?" % audio.track_name(), opts)


func _jukebox_play(id: String) -> void:
	audio.play_track(id)
	satisfaction = minf(1.0, satisfaction + 0.01)
	show_banner("♪ Le juke-box joue " + audio.track_name())


func _jukebox_next() -> void:
	audio.next_track()
	satisfaction = minf(1.0, satisfaction + 0.01)
	show_banner("♪ Le juke-box joue " + audio.track_name())


func _toggle_panel_details() -> void:
	ui["details_box"].visible = not ui["details_box"].visible
	ui["details_btn"].text = "Détails de la clientèle ▾" if ui["details_box"].visible else "Détails de la clientèle ▸"


## une carte de notification en bas à droite (pour ce qui arrive sans qu'on vienne de cliquer) ;
## repli sur la bannière si le module n'est pas prêt
func notif(kind: String, icon: String, titre: String, texte := "", action_label := "", action := Callable(), group := "") -> void:
	if notifs != null and notifs.stack != null:
		notifs.notify(kind, icon, titre, texte, action_label, action, group)
	else:
		show_banner(titre + ((" : " + texte) if texte != "" else ""))


func show_banner(t: String) -> void:
	t = agent_fix(t)
	if empire != null:
		empire.show_msg(t)
	banner_hist.push_front([date_text(), int(hour()), int(fmod(game_min, 60.0)), t])
	if banner_hist.size() > 20:
		banner_hist.resize(20)
	if ui.has("banner_hist_box") and ui["banner_hist_panel"].visible:
		_fill_banner_hist()
	if not ui.has("banner"):
		return
	# déjà un message à l'écran : celui-ci attend son tour (sans doublon), il ne l'écrase plus
	if banner_t > 0.0:
		if String(ui["banner"].text) == t or banner_queue.has(t):
			return
		banner_queue.append(t)
		if banner_queue.size() > 6:
			banner_queue.pop_front()
		return
	_banner_now(t)


func _banner_now(t: String) -> void:
	# un bilan trop long ne recouvre plus tout l'écran : le début ici, le texte complet dans l'historique 🔔
	if t.length() > 190:
		var cut := t.substr(0, 180)
		var sp := cut.rfind(" ")
		t = (cut.substr(0, sp) if sp > 120 else cut) + "… (la suite : 🔔)"
	ui["banner"].text = t
	banner_t = 6.0
	ui["banner"].modulate.a = 1.0


func _toggle_banner_hist() -> void:
	var p: Control = ui["banner_hist_panel"]
	p.visible = not p.visible
	if p.visible:
		_fill_banner_hist()


func _fill_banner_hist() -> void:
	var v: VBoxContainer = ui["banner_hist_box"]
	for c in v.get_children():
		c.queue_free()
	if banner_hist.is_empty():
		v.add_child(_lbl("Aucun message pour l'instant.", 13, MUTED))
	for e in banner_hist:
		v.add_child(_lbl("%s · %02d:%02d" % [e[0], int(e[1]), int(e[2])], 12, GOLD))
		var l := _lbl(String(e[3]), 13, CREAM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size = Vector2(420, 0)
		v.add_child(l)


func _float_text(pos: Vector3, t: String, col: Color) -> void:
	var l := Label3D.new()
	l.text = t
	l.font_size = 48
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 20
	l.outline_render_priority = 19
	l.modulate = col
	l.outline_size = 8
	pos += Vector3(randf_range(-0.6, 0.6), randf_range(-0.3, 0.5), randf_range(-0.6, 0.6))   # évite que deux gains se superposent
	l.position = pos
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position", pos + Vector3(0, 1.5, 0), 1.4)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.4)
	tw.tween_callback(l.queue_free)


func _usd_short(v: float) -> String:
	# barre du haut : 12,5 k$ ou 1,25 M$ au-delà de 10 000 $ (le détail exact est au survol)
	var a := absf(v)
	var sg := "-" if v < 0.0 else ""
	if a >= 1000000.0:
		return sg + ("%.2f M$" % (a / 1000000.0)).replace(".", ",")
	if a >= 10000.0:
		return sg + ("%.1f k$" % (a / 1000.0)).replace(".", ",")
	return _usd(v)


func _usd(v: float) -> String:
	var is_neg := v < 0.0
	var s := "%.2f" % absf(v)
	return ("-" if is_neg else "") + "$" + s.replace(".", ",")
