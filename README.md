# Prohibition Tycoon — prototype n°4

Chicago, 1930. Jeu de gestion en 3D isométrique (Godot 4) : un bar clandestin, **Joe's**, son sous-sol où l'on distille, un entrepôt à acheter, un mode construction et la sauvegarde.

## Lancer le jeu

1. Récupère le projet (dépôt GitHub ou zip), puis ouvre-le dans Godot 4 (version standard) via **Importer** → `project.godot`.
2. Appuie sur **F5**.

## Commandes

| Action | Touche |
|---|---|
| Déplacer la vue | Z Q S D (ou les flèches), ou clic droit + glisser |
| Zoomer | Molette |
| Tourner la vue | A / E |
| Bar ⇄ sous-sol | **Tab** (ou Page suiv. / Page préc.), boutons en haut, clic sur l'escalier |
| Aller à l'entrepôt | Bouton « Entrepôt » |
| Mode construction | **B** (R : tourner l'objet, Échap : annuler) |
| Bureau | Bouton « Bureau », ou clic sur le bureau au sous-sol |
| Pause | Espace |
| Sauvegarder | Ctrl + F5, ou Menu → Sauvegarder |
| Plein écran | F11 |

## Ce qu'il y a dans le jeu

### Le bar
- **Personnel** : barmans (préparent les verres), serveuses (apportent les verres aux tables, les clients patientent plus longtemps), pianiste (joue de 20 h à 2 h, attire du monde et plaît aux gens chics).
- **Trois types de clients** :
  - les **ouvriers** regardent les prix de près et préfèrent le gin ;
  - les **gangsters** paient plus, laissent des pourboires et préfèrent le whisky, mais ils attirent la police ;
  - les **gens chics** paient cher et laissent de gros pourboires, mais ils ne viennent que si le bar a du **prestige**.
- **Prestige** : il vient de la décoration (plantes, palmiers, lampadaires Art déco, paravents, tapis, juke-box, banquettes). Il attire du monde et fait accepter des prix plus hauts.

### Le mode construction (B)
- Tables, banquettes et décoration au bar. Alambics, cuves de fermentation et étagères au sous-sol et à l'entrepôt. Colonnes de distillation à l'entrepôt seulement.
- Un fantôme vert ou rouge montre si l'objet peut être posé. **R** le tourne.
- Clic sur un objet déjà posé pour le **déplacer**, le **tourner** ou le **vendre** (moitié du prix).
- Une **cuve de fermentation** à côté d'un alambic l'accélère de 25 % (2 cuves au maximum).
- Une **étagère** ajoute 25 places de stockage.

### Le bureau
- **Catalogue** : matières premières livrées au sous-sol ou à l'entrepôt (dans la limite de la place disponible), whisky canadien de contrebande, achat de l'**entrepôt** (400 $) et des **camions**.
- **Production** : tous les alambics et colonnes, recette gin ou whisky, lancement et relance automatique.
- **Personnel** : barmans, serveuses, pianiste, distillateurs du sous-sol et de l'entrepôt.
- **Stocks** : réserves de chaque lieu, bouteilles prêtes et coût de revient.

### L'entrepôt
- Un terrain à vendre à côté du bar. Une fois acheté, on y installe des appareils, dont la **colonne de distillation** (36 bouteilles par fournée).
- Les bouteilles produites restent à l'entrepôt. Avec un **camion**, une navette les apporte au bar dès que celui-ci a moins de 300 verres.

### La publicité (Bureau → Publicité)
- Des campagnes qui se cumulent, payées chaque matin :
  - cartes de visite discrètes (1 $/jour, +15 % de visibilité) ;
  - gamins des rues et homme-sandwich (3 $/jour, +30 %, mais la police le remarque) ;
  - pourboires aux taxis (5 $/jour, +25 %, et +40 % pour les gens chics) ;
  - après la fin de la Prohibition : annonce dans le journal (8 $/jour, +50 %) et réclame à la radio (15 $/jour, +80 %).
- Plus de visibilité, c'est plus de passants dans la rue et plus de chances qu'ils entrent.

### Le quartier
Devant Joe's, la Cadillac noire du patron est garée le long du trottoir, et deux gardes du corps en costume noir et feutre surveillent la porte.

Joe's se trouve sur **State Street**. La rue croise **Maxwell Street** à gauche, et la **ruelle O'Leary** passe derrière le bar. On y trouve des arrière-cours avec palissades, cabanes et cordes à linge, des immeubles de l'autre côté de la ruelle, des passants et des voitures dans les trois rues, ainsi que des passages piétons et des plaques de rue.

### L'arrière-cour et le Salon Rouge (Bureau → Catalogue → Immobilier)
- **Arrière-cour (600 $, loyer 3 $ par jour)** : une cour pavée, une porte de service percée au fond du bar et un local vide côté ruelle.
- **Le Salon Rouge (1 500 $, charges 4 $ par jour)** : une maison close de deux étages, avec lanternes rouges et néon. Elle est ouverte de 20 h à 4 h.
  - Les clients qui quittent le bar peuvent y filer par la porte de service, surtout les gangsters. Les passants de la ruelle entrent par la façade.
  - Une visite coûte 3, 6 ou 10 $ selon le client (ouvrier, gangster ou chic). Chaque hôtesse reçoit un visiteur à la fois.
  - On embauche les hôtesses dans Bureau → Personnel. Chaque visite fait monter la pression.

### Les patrouilles de police
De temps en temps, une voiture de police passe devant le bar.
- **Pendant la Prohibition** : parfois elle s'arrête, gyrophare allumé, et l'agent réclame un pot-de-vin (10 $ + 0,3 × la pression). Tu peux :
  - **payer** : la pression baisse de 15 ;
  - **négocier** : une chance sur deux de payer moitié prix (pression -8), sinon la pression monte de 10 ;
  - **refuser** : risque de descente (45 % + pression/2), sinon la pression monte de 15.
- **Après l'abrogation** : l'agent entre, s'assoit au comptoir et boit un verre offert par la maison. Ça coûte un verre, puis il repart et la pression baisse de 5 à 8.

Le jeu tourne aussi un peu mieux en journée : il y a un peu plus de passants et ils entrent un peu plus souvent.

### La Famille (touche M) — la couche stratégie
- **Carte de Chicago** : 12 quartiers, avec le lac Michigan à droite et la rivière Chicago. Chaque quartier a sa richesse ($) et son niveau de police (★). Tu tiens Maxwell Street, le quartier de Joe's.
- **Trois familles rivales** :
  - le Gang Doyle (irlandais, North Side) ;
  - la Famille Lombardi (siciliens, Little Italy) ;
  - les Novak (polonais, Back of the Yards).

  Chaque jour, elles grignotent les quartiers indépendants, renforcent leurs garnisons et attaquent les tiens.
- **Racket** : tes hommes libres partent en mission dans un quartier indépendant. La mission dure 3 h de jeu et son compte à rebours s'affiche à gauche de l'écran. À leur retour, le quartier paie ta « protection » chaque jour… ou la police s'en mêle.
- **Braquer les camions rivaux** : de temps en temps, une notification à gauche de l'écran signale un camion d'une famille rivale qui va passer sur State Street (whisky, sucre ou recette de la semaine). Tu envoies 2, 3 ou 4 hommes libres. La scène se joue en 3D : ta voiture coupe la route au camion et ça tire des deux côtés. Si le braquage réussit, la marchandise est à toi. Sinon, le camion s'enfuit.
- **Attaquer un quartier rival** : un règlement de comptes se joue en 3D dans la ruelle O'Leary. Les deux voitures freinent, tes hommes sortent et les deux camps échangent des rafales. Il y a des morts des deux côtés.
- **Attaques contre toi** :
  - une Ford noire peut mitrailler la façade de Joe's la nuit (impacts sur le mur, clients en fuite, réparations) ;
  - des voitures rivales tendent des embuscades à tes camions de livraison ;
  - le Salon Rouge peut être saccagé.
- **Hommes de main** : chacun a un nom, une force au combat, une loyauté et un salaire. Chaque matin, de nouveaux candidats se présentent. Tu les postes :
  - **Libre** : disponible pour le racket et les attaques ;
  - **Garde du bar** : les deux gardes visibles devant la porte, ils ripostent aux mitraillages ;
  - **Escorte des camions** : protège les livraisons des embuscades ;
  - **Garnison d'un quartier** : défend un quartier conquis.

  Un homme peu loyal (salaires impayés, défaites) peut trahir et passer chez un rival.
- **Speakeasies** (1 200 $) : dans un quartier conquis, un second bar écoule chaque jour des bouteilles de l'entrepôt, ou à défaut de la réserve de Joe's.
- **Argent sale et blanchiment** : tout l'argent illégal est « sale ». Trois façades le blanchissent chaque matin, moyennant 10 % de frais : la Blanchisserie Wong, le Garage Hudson et le Cinéma Le Paradis.
- **L'agent fédéral Walter Kane** arrive en 1931. Il accumule des preuves, nourries par l'argent sale, la pression policière, les quartiers, le Salon et le tripot. Tu peux envoyer un homme « faire disparaître des dossiers ». À 100 %, c'est le procès : tu choisis entre un grand avocat, acheter le jury ou te défendre seul. Si tu perds, l'amende est lourde et tu perds un quartier.

### Le Boss : expérience et compétences (touche K)
Tout rapporte de l'XP :

| Action | XP |
|---|---|
| Un verre servi | 1 |
| Une commande, ou 12 bouteilles vendues en gros | 6 |
| Une production terminée | 12 |
| Une visite au Salon | 3 |
| Un pot-de-vin | 5 |
| Chaque journée | 10 |
| Un achat immobilier | 25 |
| Un racket | 40 |
| Une attaque repoussée | 60 |
| Un quartier conquis | 120 |
| Un procès gagné | 150 |

Chaque niveau donne un point à dépenser dans trois branches de cinq compétences :
- **Affaires** : Négociant, Mixologue, Maître distillateur, Charisme, Comptable véreux.
- **Muscle** : Recruteur, Tireur d'élite, Intimidation, Gardes du corps, Mitraillettes Thompson.
- **Influence** : Ami des flics, Réseau, Avocat de la famille, Échevin dans la poche, Juge acheté.

### Le reste
- **Tripot clandestin** (700 $, dans l'arrière-cour) : une table de poker sous un auvent. Quatre joueurs s'y installent de 21 h à 3 h, et la maison prélève sa part chaque heure.
- **Vente en gros** (Bureau → Stocks) : le grossiste Kaminski rachète les bouteilles du bar ou de l'entrepôt. Son cours change chaque matin, entre 80 et 125 % du prix normal.
- **Musique et bruitages**, entièrement générés par le code, sans aucun fichier audio :
  - un jazz swing façon gramophone, plus fort quand le pianiste joue ;
  - verres, caisse, sirène, crissements de pneus, rafales de Thompson, vitres brisées, klaxon « a-ouu-ga ».

  On les coupe dans le Menu.
- **Pluie** : la chaussée devient brillante, il y a des flaques et les néons se reflètent (réflexions SSR).

### Graphismes
- **Textures générées par le code** (aucun fichier image), avec relief (normal maps) : briques des façades, pierre de taille, planches du bar, pavés de la ruelle et de la cour, dalles des trottoirs, asphalte et terre battue.
- **Immeubles plus riches** : appuis de fenêtres, bandeau de pierre, boutiques avec auvents rayés et enseignes au néon (barbier, hôtel, diner, billard, dancing…), affiches d'époque, escaliers de secours en fer, cheminées qui fument et châteaux d'eau sur les toits.
- **La rue** : bouches d'incendie, plaques d'égout fumantes, kiosque à journaux, boîte aux lettres, poteaux télégraphiques et fils dans la ruelle.
- **L'ambiance** : tonemapping ACES, ombres de contact (SSAO), ombres adoucies et un étalonnage « vieille pellicule » (plus terne et plus sombre par temps de pluie). Un filtre sépia avec grain et vignettage se coupe dans le Menu.
- **Personnages** : deux bras qui balancent en marchant, des mains, des chaussures, une chemise et une cravate.

### Le journal du matin
Chaque matin à 6 h, *Le Crieur de Chicago* paraît avec un événement tiré au hasard parmi 48. Le tirage favorise les bonnes nouvelles : 55 % bonnes, 25 % neutres, 20 % mauvaises. Certains sont bons pour les affaires : récolte record de maïs, canicule, chef de la police en vacances, millionnaire qui jette des billets, guerre entre deux familles rivales… D'autres sont neutres : la baleine du lac Michigan, le marathon de danse… D'autres encore sont mauvais : flambée du sucre, nouvelle loi qui double les amendes, ligues de tempérance, juge incorruptible, alcool frelaté…

Le journal indique les effets et leur durée (1 à 5 jours). Les effets en cours sont rappelés dans le panneau du bar (« À la une »). On peut couper le journal dans le Menu.

### Coup de pouce
Le petit bouton **+20 $**, en bas à droite de l'écran, ajoute 20 $ à chaque clic.

### Écran titre, sauvegardes et options
- Au lancement, l'écran titre propose : **Continuer** (la dernière partie jouée), **Nouvelle partie**, **Charger**, **Options** et **Quitter**.
- Il y a **3 emplacements de sauvegarde**. L'ancienne sauvegarde devient automatiquement l'emplacement 1.
- **Options** :
  - volume de la musique et des bruitages ;
  - qualité graphique : basse (pour les PC modestes), moyenne ou haute ;
  - filtre pellicule ;
  - plein écran.

  Elles sont accessibles depuis l'écran titre et depuis le Menu.

### Objectifs (en bas à gauche)
21 objectifs guident la partie, de « Premières bouteilles » à « Le maître de Chicago » (contrôler les 12 quartiers, ce qui donne la victoire). Le premier objectif affiché explique quoi faire. Chacun rapporte de l'argent et de l'XP.

### Finances (Bureau → Finances)
Un graphique sur 14 jours montre les recettes et les dépenses, avec un tableau détaillé : bar, arrière-cour, famille, frais, achats et bilan du jour.

### Événements dans le bar
Certains soirs, une situation demande un choix : bagarre, ivrogne, chanteuse de jazz, concours de Charleston, journaliste fouineur, flic en civil, banquier, contrebandier ou émissaire d'une famille rivale.

### Personnel avec traits
Chaque employé a un nom et un trait : barman rapide, charmeur ou filou ; serveuse bavarde ou maladroite ; pianiste virtuose ; distillateur expert ou maladroit ; hôtesse charmante ou discrète…

### Nouvelles boissons et qualité
- Le **rhum**, la **bière** et le **bourbon vieilli en fût** ne se fabriquent qu'à l'entrepôt. Ils demandent de nouveaux ingrédients : mélasse, orge, houblon et fûts de chêne.
- Chaque alcool a une **qualité** de 1 à 5 étoiles. Elle dépend de l'appareil (une colonne fait mieux qu'un alambic), des cuves voisines, des compétences et des distillateurs. Elle joue sur les prix acceptés par les clients, leur satisfaction et le prix du grossiste.
- Les clients choisissent parmi ce que tu as en stock : les ouvriers aiment la bière, les gens chics le bourbon.

### Les speakeasies en 3D
Chaque speakeasy ouvert dans un quartier conquis a sa propre rue en 3D : une salle, un néon (The Blue Moon, Chez Lola…), un barman et des clients. Le bouton **Speakeasies ▸** de la barre du bas passe de l'un à l'autre.

### Marché noir, équipement et boss (Famille → Marché noir)
- **Le marché noir** de Sal le Borgne vend :
  - des armes : coup-de-poing, revolver, fusil à pompe, Thompson, BAR ;
  - des protections : cuir, gilet pare-balles, plastron d'acier.
- **L'équipement** : chaque homme de main a un emplacement d'arme et un de protection. Les armes augmentent la force au combat, les protections réduisent le risque de mourir. Le bouton « Équiper automatiquement » distribue l'armurerie aux hommes.
- **Le boss part en mission** : il peut accompagner une attaque de quartier ou un braquage de camion. Sa Cadillac quitte alors sa place devant Joe's et y revient après la fusillade. Le boss ne meurt jamais, mais il peut être **blessé** et rester alité 2 à 4 jours. Il a lui aussi une arme et une protection.

### Agrandissements (Bureau → Catalogue → Immobilier)
- **Agrandir la salle (120 $)** : Joe's rachète la mercerie Klein, sa voisine de gauche. La salle gagne six mètres, avec des piliers, des miroirs, deux lampes et +2 de prestige. On y installe de nouvelles tables en mode construction.
- **Cave voûtée (350 $, après l'agrandissement de la salle)** : le sous-sol s'étend sous l'ancienne mercerie. Il y a de la place pour d'autres alambics et cuves, et la réserve gagne +30 places.

### Le réseau, la contrebande et la politique (Famille, deuxième rangée d'onglets)
- **Corruption & élections** :
  - **Cinq contacts à mettre sur ta liste de paie**, chacun avec une enveloppe hebdomadaire. S'il n'est pas payé, il te lâche et se venge.
    - le sergent : la pression retombe plus vite ;
    - le juge : moins de preuves, plus de chances au procès ;
    - l'échevin : fait annuler une descente par semaine ;
    - le journaliste : réputation, moins de mauvaises nouvelles ;
    - le capitaine du port : douane plus clémente.
  - **Les élections municipales** (1931, 1935, 1939, 1943) : 120 jours avant le scrutin, tu peux financer le candidat « compréhensif » ou salir le réformateur.
    - Si ton candidat gagne : moins de pression et des contrats publics.
    - Si le réformateur gagne : la police redouble de zèle, et il se venge si tu as financé son adversaire.
- **Contrebande** : sur une carte du Michigan à l'Illinois, quatre routes partent de Windsor.
  - Les routes : hors-bord puis train, convoi de camions, cargo de nuit, avion-taxi. Chacune a sa durée, sa capacité, ses frais et ses risques de douane et de vol par les rivaux.
  - Tu choisis la quantité et une escorte de 0 à 3 hommes, puis tu suis l'expédition sur la carte.
  - Le whisky canadien est de très bonne qualité (★★★★).
- **Lieutenants** : consigliere, chef des opérations, comptable, chef de la sécurité, maître distillateur. Chacun donne un bonus permanent. Leur ambition grandit avec ton empire. S'ils deviennent trop gourmands, il faut choisir : doubler leur part, leur céder un quartier, les faire disparaître… ou risquer la trahison.
- **Diplomatie** : chaque boss rival a une personnalité (Doyle sanguin, Lombardi calculateur, Novak brutal) et une opinion de toi. Tu peux faire un cadeau, signer une trêve, conclure une alliance contre une autre famille, racheter un quartier, arranger un mariage ou déclarer la guerre. Attaquer ou braquer une famille la fâche et rompt la paix.
- **Affaires (après 1933)** : casino clandestin, bookmaker des courses, racket du syndicat des camionneurs… et l'hôtel-casino de **Las Vegas**, qui sert d'épilogue.

### Cabaret (Bureau → Cabaret, après l'agrandissement de la salle)
Une scène avec rideau de velours, rampe lumineuse et projecteur. Chaque soir de 20 h à 2 h, le numéro programmé se joue :
- orchestre de jazz ;
- revue de danseuses ;
- magicien ;
- boxe clandestine, avec des paris ;
- vedette.

Chaque numéro a son cachet et ses effets sur les clients, les prix acceptés, les gens chics et la pression. Les artistes s'animent sur scène.

### Garage Malone (au bout de State Street, ou Famille → Garage)
Le garage vend les voitures du boss. La voiture choisie est garée devant Joe's et part avec lui en mission :

| Voiture | Attaque | Protection |
|---|---|---|
| Cadillac V-16 (offerte) | +0 % | +0 % |
| Ford Model A | +1 % | +0 % |
| Ford V8 | +2 % | +0 % |
| Jeep | +1 % | +3 % |
| Fourgon blindé GMC | +2 % | +10 % |
| Packard Twelve blindée | +4 % | +8 % |
| Duesenberg Model J | +6 % | +4 % |

L'attaque s'ajoute aux chances de réussite. La protection réduit les blessures du boss et les pertes de ses hommes.

### Hôpital et prison
Un homme tombé au combat n'est plus forcément mort : il peut finir à l'hôpital (2 à 5 jours, 5 $ par jour) ou être arrêté (6 à 12 jours de prison). Depuis Famille → Missions, tu peux payer la caution ou envoyer un avocat. Attention, un homme qui reste trop longtemps derrière les barreaux finit parfois par parler. Tant qu'il est à l'hôpital ou en prison, on ne peut ni le licencier ni lui donner un autre poste.

### Ambiance sonore et radio
Le brouhaha du bar suit l'affluence, la rue a sa propre ambiance et les voitures ont un bruit de moteur. Chaque matin, la radio lit les titres du journal avec la voix de synthèse de l'ordinateur (il faut une voix française installée dans le système). Tout se coupe dans les Options.

### Livraisons aux speakeasies
Chaque jour, un camion part de l'entrepôt vers chaque speakeasy. Il peut se faire attaquer en route. S'il arrive, la recette est encaissée et on le voit se garer devant le speakeasy.

### Décoration de Joe's (Bureau → Décoration)
Tu choisis les murs, le sol, l'éclairage et le comptoir. Chaque style attire sa propre clientèle. Les lustres et l'acajou attirent les clients chics de Gold Coast et donnent du prestige. Le velours et les néons plaisent aux gangsters. Les lanternes tamisées font moins monter la pression.

### Le flic et le Salon Rouge
Quand le flic de patrouille vient réclamer son enveloppe, tu peux lui offrir une soirée gratuite au Salon Rouge à la place. La pression retombe alors à 0. Cette offre n'est possible qu'une fois tous les 5 jours, et seulement quand le Salon est aménagé.

### Mini-jeux (Bureau → Catalogue → Immobilier, section arrière-cour)
- **Poker** (une fois le tripot installé) : tu joues au poker à cinq cartes contre le croupier. Tu mises, tu choisis les cartes à changer, puis tu abats. À partir du brelan, la main gagnante rapporte un bonus.
- **Paris sur la boxe** (une fois le tripot installé) : tu paries sur l'un des deux boxeurs, selon sa cote. Tu peux aussi « arranger » le combat pour 30 $, mais une rumeur risque alors de faire monter la pression.
- **Stand de tir** (400 $) : un homme libre s'entraîne pendant 20 secondes, et il faut cliquer sur les cibles. S'il en touche 12 ou plus, il gagne +1 en combat (jusqu'à 10 maximum). Chaque homme ne peut s'entraîner qu'une fois par jour.

Le jeu se met en pause pendant les mini-jeux.

### Le casino du sous-sol (Bureau → Catalogue → Immobilier, une fois l'entrepôt acheté)
Pour 1 500 $, l'atelier du sous-sol devient un casino clandestin, avec de la moquette rouge, des lustres, une caisse à jetons et des croupiers.
- **Ce qui part de l'atelier :** les appareils du sous-sol sont revendus à moitié prix. Les matières premières et les distillateurs partent à l'entrepôt, car on ne distille plus à la cave.
- **Revenus :** le casino est ouvert de 20 h à 4 h. Les joueurs s'installent autour des tables et chaque heure rapporte de l'argent sale. Le prestige, la décoration (lustres, velours) et le charisme du boss augmentent les gains.
- **Inconvénient :** chaque table fait monter la pression, et les croupiers coûtent 8 $ par jour.
- **Les tables :** la roulette est incluse. On peut ajouter :
  - le black-jack (350 $) ;
  - la table de dés (250 $) ;
  - le salon privé de poker (600 $), qui demande la cave voûtée.
- **Jouer toi-même :** au sous-sol, clique sur une table.
  - roulette : rouge, noir, pair, impair, manque ou passe, ou un numéro plein qui paie 36 fois la mise ;
  - black-jack : tirer, rester ou doubler ;
  - dés : les règles du craps ;
  - salon privé : poker.

### La grande mise à jour « L'Étau se resserre »

**Ton personnage.** En début de partie, tu crées ton boss : prénom, surnom et nom, un parcours qui donne un petit bonus, et une apparence (costume, chapeau, cravate, teint, cheveux, moustache, cigare, cicatrice, lunettes, œillet, pardessus), avec un aperçu 3D. Les bonus de parcours :
- ancien boxeur : +15 % de force au combat ;
- comptable : blanchiment +15 % ;
- flic ripou : la pression monte 10 % moins vite ;
- docker : hommes de main 10 % moins chers ;
- barman : prix acceptés +5 %.

Le boss se tient devant Joe's, à côté de sa voiture. Pour changer d'allure plus tard, va chez le tailleur (onglet Le Boss, 50 $).

**La campagne en 4 actes** (en bas à gauche, au-dessus des objectifs). Chaque acte s'ouvre sur une Une du journal et rapporte une prime quand il est terminé :
1. Le petit bar ;
2. Le caïd du quartier ;
3. Le patron du Syndicat, qui débloque Detroit ;
4. Le roi de Chicago, qui débloque New York.

À la fin, un écran de victoire affiche ton bilan. Tu peux ensuite continuer en partie sans fin.

**L'enquête fédérale.** La jauge « Dossier fédéral » est visible à droite. Elle monte avec l'argent sale, la pression policière, les descentes et les morts. À 100, le boss est inculpé et le procès s'ouvre 7 jours plus tard. Dans Famille → Argent sale & fédéraux, tu prépares ta défense :
- engager un avocat (Rosenthal +12 %, Fitzgerald +25 %) ;
- acheter jusqu'à 6 jurés (+5 % chacun, mais 15 % de risque qu'un juré parle) ;
- t'occuper des 3 témoins : les intimider (65 %) ou les faire disparaître (75 %, pression +10). En cas d'échec, le témoin passe sous protection fédérale.

Les issues du procès :
- acquittement ;
- prison : 10 jours, puis 20 à la deuxième condamnation. Pendant ce temps, le racket baisse de 25 %, la loyauté des hommes baisse, l'XP est réduite de moitié, les rivaux s'enhardissent et le boss ne peut plus combattre. Le directeur de la prison s'achète ;
- à la 3e condamnation, c'est la perpétuité à Alcatraz : **fin de partie**.

**Des rivaux qui ripostent.** Chaque famille garde une rancune, visible sur la carte. Tes attaques, tes braquages et les guerres que tu déclares la font monter. Une famille très rancunière lance une vendetta : elle incendie un speakeasy, tend un guet-apens à l'un de tes hommes, mitraille Joe's ou met un contrat sur le boss.

Tu peux aussi monter un **contrat sur un chef rival** (carte → quartier rival, 3 hommes libres). S'il réussit, sa famille se disperse et tous ses quartiers deviennent à toi. S'il échoue, sa rancune monte au maximum.

**Fusillades devant Joe's.** Les vitrines de Joe's volent en éclats sous les rafales. Des passants peuvent être blessés, ce qui fait la Une, coûte de la réputation et grossit le dossier fédéral. Il y a parfois un troisième tireur. Tant que les vitres sont brisées, le prestige et la fréquentation baissent : appelle le vitrier.

**Trois villes.** La carte a maintenant des onglets Chicago, Detroit et New York.
- **Detroit** (4 000 $, acte 3) : chaque quartier des quais fait passer 10 bouteilles de whisky canadien par jour. Rivaux : le Purple Gang et le Gang Lacasse.
- **New York** (9 000 $, acte 4) : les docks font entrer le rhum, et Wall Street blanchit 400 $ par jour. Rivaux : la Famille Marchetti et la Bande O'Rourke.

Tes hommes voyagent d'une ville à l'autre, et l'alcool des speakeasies de Detroit et New York part par le train.

**Les années 40.** Selon le calendrier, de nouvelles voitures apparaissent (Lincoln Continental 1940, Ford 1941, Mercedes-Benz 540K, Dodge « Command Car »), ainsi que des armes de la Seconde Guerre mondiale (Colt 1911, M1 Garand, carabine M1, Thompson M1A1, Grease Gun, BAR, casque M1, gilet pare-éclats). Le trafic de la rue change aussi avec les années.

**Améliorations.**
- Entrepôt agrandi vers la ruelle (1 500 $) : +100 places et 4 distillateurs de plus.
- Rayonnage à palettes (+50 places), à installer en mode construction.
- Parking derrière le bar (2 000 $) : +10 % de fréquentation et de popularité.
- Salon Rouge :
  - champagne : visites +25 % ;
  - salon d'attente avec pianiste : +30 % de visiteurs ;
  - suites privées : visites +30 % et pression −20 % ;
  - un étage de plus : jusqu'à 10 hôtesses.
- Chaque speakeasy a son propre stock. Il vend chaque matin, et tu règles les quantités visées par alcool.
- La cave est plus lumineuse, le brouhaha du bar moins fort, et le panneau de droite a été repensé avec des jauges et des tuiles.

### Saint-Valentin, presse, trahisons et villes en 3D

- **Le massacre de la Saint-Valentin.** Un 14 février, une seule fois dans la partie, une famille rivale de Chicago tend un piège : un faux chargement de whisky dans un garage de North Clark Street. Tu peux :
  - envoyer tes hommes, au risque d'un massacre ;
  - envoyer d'abord un guetteur ;
  - retourner le piège contre eux ;
  - ne pas y aller.

  S'il y a un massacre, il fait la Une de tout le pays : pression +35 et dossier fédéral +25.
- **Les campagnes de presse contre l'agent Kane** (Famille → Argent sale & fédéraux, une tous les 7 jours) :
  - « le scandale des écoutes » : les preuves montent deux fois moins vite pendant 10 jours ;
  - « le bienfaiteur de Maxwell Street » : réputation, pression en baisse et +10 % au prochain procès ;
  - « les photos compromettantes » prises au Salon Rouge : une chance sur deux que Kane soit muté en Alaska, sinon il porte plainte.
- **Les lieutenants et la prison.** Quand le boss est en prison, l'ambition de ses lieutenants grimpe et certains se servent dans la caisse. Le plus gourmand tente un coup d'État. Tu peux alors :
  - le faire éliminer par tes fidèles (les chances dépendent de leur nombre) ;
  - lui céder la moitié des affaires ;
  - laisser faire et régler ça à ta sortie : le liquider ou lui pardonner.

  Si le commando échoue, le lieutenant fait sécession avec l'argent, les hommes peu loyaux et deux quartiers.
- **Detroit et New York en 3D.** Une fois une ville ouverte, le bouton « Villes ▸ » en bas de l'écran (ou « Aller voir » sur la carte) t'y emmène.
  - Detroit : le Corktown Hotel, les usines automobiles qui fument, la rivière avec ses vedettes de contrebandiers, le pont suspendu et le Canada en face.
  - New York : le Bowery Social Club, le métro aérien qui passe au-dessus de la rue, les escaliers de secours et les gratte-ciel Art déco à l'horizon.
- **La Mercedes-Benz 540K (1940)** remplace la Cadillac 62 parmi les voitures des années 40.

### Le compte du Parrain (Famille → Compte du Parrain)
Chaque matin, l'argent blanchi par tes façades part sur le compte personnel du boss. C'est de l'argent propre, à l'abri des fédéraux.
- **Réglages :** tu choisis la part versée au compte (0 à 100 %). Tu peux aussi reverser de l'argent dans la caisse de Joe's à tout moment.
- **Ce que le compte achète :** des objets de collection, qui donnent du prestige au Parrain et des bonus permanents.

| Catégorie | Exemples | Effets |
|---|---|---|
| Voitures de collection | Rolls-Royce, Hispano-Suiza, Bugatti Atlantic | réputation |
| Œuvres d'art | toile impressionniste, portrait de la Renaissance, Stradivarius, vase Ming | procès, diplomatie, loyauté |
| Planques | Cicero, chalet du Wisconsin, villa à La Havane | moins de preuves fédérales, la pression retombe plus vite |
| Propriétés | Oak Park, manoir de Lake Forest, domaine de Palm Beach | réputation, diplomatie, loyauté, pression, procès |

Le prestige du Parrain apparaît dans le bilan de fin de partie.

### Une campagne calée sur l'Histoire
Chaque acte a son époque :
- acte I : 1930-1931 ;
- acte II : 1932-1933, jusqu'à la fin de la Prohibition ;
- acte III : 1934-1938 ;
- acte IV : 1939-1945.

Avec le rythme « Calé sur la campagne », réglage par défaut dans les Options, le calendrier avance de 3 à 40 jours par journée de jeu, pour que chaque acte se termine vers la fin de son époque. Si l'époque est finie avant l'acte, le temps ralentit à 1 jour par journée jusqu'à ce que tu le termines. Durée visée : environ 180 journées de jeu, soit 15 à 20 heures, pour une victoire vers 1945. Après la victoire, le calendrier avance d'une semaine par journée.

### Réapprovisionnement automatique de l'entrepôt (Bureau → Stocks)
Pour chaque matière première, tu règles la quantité voulue à l'entrepôt (−10, −, +, +10).
- **Livraison :** chaque matin, le camion du grossiste apporte ce qui manque. S'il n'y a pas assez d'argent ou de place, les quantités sont réduites et une bannière te prévient.
- **Commandes :** un bouton permet de commander tout de suite, un autre de mettre la livraison automatique en pause. Il n'y a qu'un camion automatique à la fois.
- **Risque :** le camion peut se faire attaquer, comme une commande normale.

### De nouveaux hommes à corrompre (Famille → Corruption & élections)

| Contact | Ce qu'il fait pour toi |
|---|---|
| Wilbur Finch, inspecteur des impôts | blanchiment +30 % |
| Procureur Martin Shaw | tes hommes arrêtés sortent deux fois plus vite ; preuves fédérales −10 % |
| Commissaire Frank Doherty, chef de la police | plus de descente tant que la pression reste sous 90 ; le flic de patrouille demande deux fois moins |
| Harold Pryce, directeur adjoint du Bureau fédéral | preuves −30 % ; le dossier baisse de 3 chaque matin ; pendant un procès, un témoin perd sa déposition chaque semaine |
| Général Harlan Whitcomb, intendance de l'armée | faux papiers : lots de surplus douteux 4 fois moins risqués, détournements de chargements presque sans risque |
| Sénateur Everett Caldwell | fait voter des lois au Sénat |

S'ils ne sont plus payés, ils se vengent.

**Les lois du sénateur.** Une seule à la fois : vote 7 jours plus tard, puis 20 jours d'attente avant la suivante. Les chances d'adoption tournent autour de 65 % et dépendent du maire et du prestige du Parrain. Un vote raté fait monter le dossier fédéral.

| Loi | Effet |
|---|---|
| Loi sur les jeux de hasard | casino et tripot légaux : plus de pression, +15 % de recettes |
| Réforme fiscale du Trésor | l'argent sale fait monter le dossier 40 % moins vite |
| Coupes dans le budget de la police | la pression retombe 30 % plus vite |
| Accord douanier avec le Canada | contrebande 25 % moins chère, saisies divisées par deux |
| Loi sur les permis de port d'armes « spéciaux » (3 500 $) | plus aucune arrestation pour port d'arme à New York et Detroit |
| Loi d'amnistie générale | tes hommes emprisonnés sont libérés et une condamnation du boss est effacée |

### Les trafics (Famille → Trafics)

| Trafic | Comment ça marche |
|---|---|
| Loterie clandestine (« numbers ») | Tu recrutes des runners quartier par quartier. Les quartiers pauvres rapportent le plus. Il arrive que le numéro gagnant sorte et que la banque paie. |
| Prêt usuraire | Trois commerçants aux abois demandent un prêt à rembourser avec 60 % d'intérêts en 14 jours. Si l'un ne paie pas, envoie un homme le « convaincre ». |
| Racket syndical | Le syndicat des projectionnistes de cinéma (à partir de 1934, 5 quartiers) et le syndicat du bâtiment (à partir de 1936, 7 quartiers, ×1,5 pendant la guerre). |
| Marché noir du rationnement (1942-1946) | Imprimerie de faux tickets (jusqu'à 3 presses), réseau de revente (nylon, cigarettes, viande) et camions-citernes détournés. Les soupçons de l'OPA (bureau fédéral des prix) montent ; à 100, c'est la descente. L'inspecteur Moss s'achète dans l'onglet Corruption. |
| Docks de New York | Chelsea et Brooklyn rapportent chaque jour. En 1942, la Navy propose l'« Opération Underworld » : surveiller les saboteurs en échange de 25 % de preuves en moins pendant la guerre. |
| Contrats de l'armée (1941-1945) | Le transport pour Fort Sheridan rapporte de l'argent propre. Tu peux détourner des chargements, avec un risque de scandale. |
| Recel des surplus (à partir d'août 1945) | Trois lots par jour (jeeps, camions, motos au garage ; pneus, radios, moteurs à l'entrepôt). Les lots « en règle » rapportent peu sans risque ; les lots « douteux » se revendent jusqu'à 2,5 fois leur prix mais peuvent finir dans le dossier de Kane. |

**Les lois sur les armes**
- **Chicago :** pas de loi stricte.
- **Detroit (loi du Michigan de 1927) :** les armes automatiques sont interdites. Un homme qui en porte risque l'arrestation après chaque opération.
- **New York (loi Sullivan de 1911) :** tout homme armé risque l'arrestation après chaque opération, et davantage avec une arme automatique.
- **Partout, après la National Firearms Act de juin 1934 :** les mitraillettes coûtent 50 % de plus au marché noir.

### Améliorer les speakeasies (carte → ton quartier → speakeasy)

| Amélioration | Niveau 1 | Niveau 2 |
|---|---|---|
| Agrandir la salle | arrière-salle, +2 tables, ventes +50 % (600 $) | salle du fond, +3 tables, ventes +100 % au total (1 500 $) |
| Monter en gamme | moquette, lustre et piano, +20 % par bouteille (500 $) | velours, cristal, comptoir doré et chanteuse de jazz : +45 % au total, et la réputation monte chaque jour (1 400 $) |

Une salle agrandie attire un peu plus la police. Pense à relever les quantités visées du stock. Les améliorations se voient dans la vue 3D du speakeasy.

### Famille, Commission et deux fins (Famille → Famille et Commission)

**La famille du boss.** Deux façons de se marier :
- avec une fille du quartier : les hommes sont plus loyaux et la réputation monte ;
- par un mariage arrangé avec la fille d'un parrain rival : alliance définitive avec sa famille. Si tu attaques un jour ta belle-famille, ton épouse part et tes hommes sont écœurés.

Des enfants naissent et grandissent avec le calendrier. Un héritier majeur reprend la famille si le boss finit à Alcatraz, au lieu de la fin de partie. Sans gardes du corps (400 $ puis 20 $ par jour), une famille rancunière peut enlever ton épouse : tu paies la rançon ou tu envoies tes hommes la libérer.

**La Commission.** Dès 1931, avec 5 quartiers, les grands parrains t'invitent à Atlantic City. Si tu acceptes :
- droit d'entrée de 2 000 $, puis 300 $ de cotisation par mois ;
- une réunion tous les 30 jours, avec un vote ;
- la rancune des familles membres retombe plus vite ;
- pour attaquer une famille membre, il faut le feu vert du conseil. Une infraction te vaut un avertissement ; à la deuxième, tu es condamné et toutes les familles membres jurent ta perte.

**Deux fins possibles.** Victoire par la conquête (la campagne), ou retraite respectable. La respectabilité monte avec la licence du bar, les façades, la collection du Parrain, Las Vegas, la loi sur les jeux, l'armée, la famille et l'héritier. Elle baisse avec le dossier fédéral, les condamnations, le marché noir et un procès en cours. À 75, avec 20 000 $ sur le compte du Parrain et sans procès, tu peux te retirer : c'est la fin « L'homme d'affaires respectable ».

### Hommes de main, musique et conseiller
- **Les spécialités :** tireur d'élite, chauffeur, perceur de coffres, cogneur, comptable, ancien infirmier.
- **La progression :** l'expérience au feu fait monter les rangs (Recrue, Soldat, Vétéran, Légende), et chaque rang donne +1 en combat. Un vétéran gagne un nouveau surnom.
- **Les funérailles :** à la mort d'un homme, tu choisis de grandes funérailles (cortège dans State Street, loyauté +8) ou un enterrement discret.
- **La musique :** elle suit l'époque (hot jazz, blues, swing de big band, boogie-woogie). Un juke-box posé dans le bar permet de changer de disque.
- **Le conseiller du matin :** il résume ce qui a le plus rapporté, les menaces et une idée. Il se désactive dans le menu.

### Le calendrier historique (1930 → 1945)
- Une vraie date en haut de l'écran. Par défaut, chaque journée de jeu fait avancer le calendrier d'**une semaine** (réglable dans le Menu : 1 jour, 1 semaine ou 1 mois).
- **Saisons** : jours courts en hiver et longs en été, neige et pluie (elles ralentissent la rue mais remplissent le bar).
- **Fêtes**, avec décoration de la façade : Saint-Patrick, 4 Juillet (feu d'artifice la nuit), Halloween, Noël (guirlandes, sapin), Nouvel An. Elles attirent plus de monde.
- **Grands événements** en une du journal : la Grande Dépression (les ouvriers ont moins d'argent), la condamnation de Capone, Wall Street au plus bas, l'élection de Roosevelt, la bière légale, **la fin de la Prohibition le 5 décembre 1933** (prix plus bas, police moins présente, **licence** de débit de boissons à acheter), la guerre en 1939 et 1941 (salaires +30 %), le rationnement du sucre en 1942, la fin de la guerre en 1945.
- Vitesse jusqu'à **x8**.

### Sauvegarde
- Sauvegarde automatique toutes les 2 minutes, chaque matin et en quittant. La partie se recharge au lancement.
- Le **Menu** propose aussi de recharger la dernière sauvegarde ou de commencer une nouvelle partie.

## Organisation du code

- `scripts/data.gd` : tout l'équilibrage (prix, recettes, objets, personnel, clients). C'est le fichier à modifier pour régler le jeu.
- `scripts/props.gd` : les modèles 3D (véhicules d'époque, mobilier, alambics, bâtiments).
- `scripts/person.gd` : un personnage (passant, client, barman, serveuse, pianiste, distillateur, policier).
- `scripts/main.gd` : le monde, la simulation, la caméra, le mode construction, la sauvegarde et l'interface.

## Les années 50 (même partie, actes V et VI)

- La campagne ne s'arrête plus en 1945. Après la victoire, on continue avec le même empire :
  - **acte V, Le Syndicat national** (1946-1952) ;
  - **acte VI, Le Parrain de l'Amérique** (1953-1959).
- **7 voitures d'après-guerre**, de la Mercury 49 à l'Impala 58. Elles arrivent avec le calendrier, au garage et dans la circulation.
- **9 armes d'après-guerre :** S&W Model 10, Detective Special, PPK, pistolet à silencieux, lupara, Auto-5, M1 et M3 de surplus, gilet M1952.
- **Affaires des années 50** (onglet Trafics) : Vegas, La Havane, juke-box, Teamsters, quais, drive-in, concession auto, rock, lotissements, loterie, stupéfiants.
- **Événements de la décennie**, avec leurs effets : Kefauver, Eisenhower, rock'n'roll, McClellan, Apalachin, révolution cubaine.

## Armes visibles et aperçu des voitures

- Chaque arme a une icône dans le marché noir, la fiche des hommes et le boss.
- Les hommes de garde au bar tiennent leur arme en main. Les policiers de la protection portent un revolver.
- Le garage affiche un aperçu 3D tournant de la voiture choisie (bouton 👁).

## Menu développeur (bouton « 🛠 Dev » en bas à gauche)

- Changer l'année (±1, ±5 ans, ou une année précise de 1930 à 1959).
- Ajouter de l'argent en caisse ou sur le compte du Parrain.
- Remettre la pression et les preuves à 0, gagner un niveau de boss.
- Donner une arme au boss, à un homme ou à tous les hommes, et remplir l'armurerie.

## Les commerces de State Street (Bureau → onglet Commerces, ou clic sur la devanture)

Six bâtiments au bord de la rue de départ. Fermés, ils ont les vitrines condamnées et un panneau « À vendre ». Achetés, leur enseigne s'allume.

- **Façades de blanchiment :** Blanchisserie Wong, Garage Hudson & Fils, Cinéma Le Paradis. Ce sont les mêmes façades que dans la fenêtre Famille : chaque jour, elles blanchissent l'argent sale.
- **Usines de transformation :** on achète de la matière brute bon marché, et l'usine produit chaque jour pour l'entrepôt (ou la cave). Une livraison automatique de matière brute peut passer chaque matin.
  - Raffinerie de sucre Kessler : 2 ballots de canne → 1 sac de sucre + ½ tonneau de mélasse. Elle devient très rentable avec le rationnement du sucre en 1942.
  - Malterie Kowalski : 2 sacs d'orge brute → 1 sac d'orge maltée.
  - Verrerie Lindqvist : 3 tombereaux de sable → 1 caisse de bouteilles.
- Ce que l'entrepôt ne peut plus stocker est vendu en gros à 60 % du prix, en argent propre.

## Marque d'alcool légale (Bureau → onglet Marque, après décembre 1933)

- **Licence fédérale de distillateur :** 2 500 $.
- **Nom de la marque :** libre, ou une proposition. Il s'affiche en grand sur le mur de l'entrepôt.
- **Présentation :** 4 niveaux d'étiquettes et de bouteilles. Chacun augmente le prix payé et ajoute un contrat simultané.
- **Contrats :**
  - Les clients sont des épiceries, des restaurants, des hôtels et des clubs. Les plus prestigieux exigent de la réputation.
  - Chaque jour, des bouteilles partent de l'entrepôt puis de la cave.
  - Une livraison manquée coûte une pénalité et de la réputation. Au bout de 3 ratés, le contrat est rompu.

## Impôts des commerces (onglet Commerces)

- Chaque semaine, les revenus légaux sont déclarés : argent blanchi, surplus d'usine, ventes de la marque, marchés publics.
- **Comptabilité honnête :** 20 % d'impôt.
- **Double comptabilité :** 5 % d'impôt, mais des preuves pour Kane chaque semaine et un risque de contrôle fiscal (amende de 3 fois l'impôt évité, preuves +10). Un inspecteur du fisc corrompu réduit ce risque.

## Usines : niveaux et ouvriers, tonnellerie et moulin

- **Niveaux :** 3 niveaux par usine (production ×1 / ×1,5 / ×2,2), avec jusqu'à 2, 4 puis 6 ouvriers (5 $/jour, +25 % de production chacun).
- **2 nouvelles usines en face, côté sud :**
  - Tonnellerie Dubois : douelles de chêne → fûts.
  - Moulin Henderson : épis → sacs de maïs.

## Préparation des voitures (Famille → Garage, sous l'aperçu)

Chaque voiture garde ses propres réglages :
- **Blindage :** +10 % de protection.
- **Moteur gonflé :** +6 % d'attaque.
- **Double fond :** embuscades −30 %.
- **Fausses plaques :** preuves −10 %, embuscades −15 %.

## Mairie et élections (Famille → Politique)

- **Élections municipales** (avril 1931, 1935… 1959) :
  - Tu peux financer la machine du parti ou le réformateur, et faire bourrer les urnes (2 hommes).
  - Si ton candidat gagne : pression ×0,8 et marchés publics (argent propre).
  - S'il perd : le nouveau maire te déclare la guerre.
- **Le maire en place :**
  - Le corrompre : enveloppe chaque semaine. Un réformateur refuse souvent.
  - Le faire suivre, puis le faire chanter.
  - Le faire disparaître : énorme pression, FBI, élection anticipée. En cas d'échec, un homme est arrêté.

## Fêtes de l'année

- Saint-Patrick, 4 juillet, Noël, réveillon : clients +40 %, prix mieux acceptés, pression +50 %.
- Guirlande sur la façade de Joe's, sapin à Noël.

## Voitures low-poly (style de la Bugatti Atlantic)

- **Les fichiers :** toutes les voitures du jeu sont des modèles à facettes dans `assets/models/cars/*.glb`.
- **Comment ils sont faits :** ils sont générés par `tools/carkit/` (`kit.py` contient les outils de modélisation, `cars.py` décrit chaque voiture). Pour les régénérer : `python3 tools/carkit/cars.py`, puis copier `out/*.glb` dans `assets/models/cars/`.
- **Dans le jeu :** chaque voiture garde sa couleur (matières « Carrosserie » et « Carrosserie2 » repeintes à la volée) et ses roues qui tournent (nœuds « Roue_* »). Le chargement des camions est le nœud « Chargement ».
- **Repli :** si un fichier manque, le jeu reprend l'ancien modèle en formes simples.
- **La Bugatti du Parrain** est le modèle fourni, dans `assets/models/bugatti_atlantic.glb`.

## Bars légaux : la propriété du bar est distincte du contrôle du quartier

- **Légaliser un speakeasy :** après l'abrogation (décembre 1933), chaque speakeasy peut être légalisé (bouton dans le panneau du quartier, licence de 300 $ × époque). Il devient un bar légal : argent propre déclaré, taxe de 15 % sur l'alcool comme chez Joe's, aucune pression policière.
- **Si le quartier tombe :** un bar légal reste à toi même si une famille rivale prend le quartier, si un lieutenant te le vole ou après une condamnation. Un speakeasy clandestin, lui, disparaît avec le quartier.
- **En territoire ennemi :**
  - le bar continue à vendre, mais avec 25 % de clients en moins ;
  - ses camions de réassort sont pris en embuscade par la famille du quartier dans 35 % des cas (moins avec des escortes) ;
  - hors de Chicago, les livraisons par train sont détournées dans 20 % des cas ;
  - la famille rivale peut toujours l'incendier lors d'une vendetta.
- **Avec une famille en paix avec toi :** aucune de ces pénalités.

## Deux comptes : argent propre et argent sale

- **Affichage :** en haut de l'écran, « X propre · Y sale ».
- **Revenus illégaux** (bar avant la licence, salon, tripot, casino, racket, speakeasies clandestins, braquages, trafics…) : ils vont sur le compte sale.
- **Blanchiment :** chaque jour, il fait passer l'argent sale vers le compte propre, moins les frais.
- **Payé en argent sale :** recrutement et primes des hommes, armes, speakeasies clandestins (ouverture et améliorations), pots-de-vin (contacts, jurés, témoins, policiers, lois, libération), contrats, Commission, mariage d'alliance, gardes de la famille, maire (enveloppes, filature, urnes, attentat), trafics (paris, usure, syndicats, faux papiers, lots douteux), tripot et casino, whisky canadien de contrebande, fausses plaques et double fond, et les salaires quotidiens des hommes et des lieutenants.
- **Payé en argent propre :** tout le reste.
- **Pertes** (vols, rançons, détournements) : elles sont prises d'abord sur le compte sale.
- **Anciennes sauvegardes :** elles sont converties automatiquement.

## Cortège funèbre

State Street est fermée pendant le passage :
- barrières « RUE FERMÉE · OBSÈQUES » gardées par des policiers, plus de circulation ;
- une voiture ouvreuse précède le corbillard ;
- le Parrain ferme la marche dans sa voiture (de collection s'il en a une).

## Travaux de chaque décennie (renovation.gd)

Au passage de 1940, puis de 1950, des travaux démarrent automatiquement : échafaudages sur Joe's et quelques façades voisines, panneau « TRAVAUX · BAR OUVERT », bétonnière et ouvriers. Deux jours plus tard, le bar et toute la rue sont au goût du jour.

| | Années 40 | Années 50 |
|---|---|---|
| Façade de Joe's | grande enseigne verticale au néon « JOE'S », « BAR & GRILL », drapeau | néon rose géant « Joe's », flèche lumineuse « COCKTAILS », bandeau de chrome |
| Intérieur (décor par défaut) | murs crème, linoléum, radio de salon, affiches des bons de guerre | murs turquoise, damier, comptoir en formica rouge cerclé de chrome, télévision, horloge au néon |
| Rue | enseignes et affiches d'époque (radio, drugstore, bons de guerre, rationnement), drapeaux étoilés | néons partout (motel, TV, drive-in, laverie…) encadrés de néon, auvents plats en aluminium, réverbères « tête de cobra », affiches rock'n'roll et télévision |

- Les décorations achetées par le joueur restent prioritaires sur le style de l'époque.
- Menu dev : un bouton applique tout de suite le style de l'année en cours.

## Camions des usines et voiture du matin

- **Camions des usines :** chaque usine a son camion de livraison, aux couleurs de l'usine, avec un panneau sur les ridelles indiquant le nom de l'usine et la cargaison.
  - Le matin, la production part en file d'attente et les camions roulent à tour de rôle jusqu'à l'entrepôt (un départ toutes les 25 minutes de jeu au plus).
  - Le stock n'est crédité qu'au déchargement.
  - Le réappro automatique compte la marchandise encore en route.
- **Voiture du matin** (onglet Compte du Parrain) : au hasard, la voiture du garage, ou la Rolls-Royce, l'Hispano-Suiza ou la Bugatti si elles sont dans la collection. Le choix vaut aussi pour les cortèges funèbres.
- **Plafond des usines :** une usine ne livre pas plus que la quantité voulue du réappro automatique de l'entrepôt, plus 10 % (stock et marchandise en route compris). Le surplus reste à l'usine et le grossiste le rachète chaque jour à 10 h (60 % du prix, argent propre, déclaré aux impôts).

## Menus regroupés et thème

- **Thème commun** : boutons sombres à liseré doré, bouton actif doré, survol plus clair, infobulles, champs de saisie, barres de défilement fines et séparateurs dorés. Les titres de section sont soulignés d'un filet doré.
- **Fenêtre Famille** : 5 catégories avec sous-onglets.
  - Carte.
  - Hommes de main : Hommes, Lieutenants, Armurerie (marché noir).
  - Le Boss : Profil & compétences, Compte du Parrain & collection, Garage, Famille & Commission.
  - Finances : Argent sale & fédéraux, Contrebande, Trafics, Affaires (après 1933).
  - Politique : Corruption & élections, Diplomatie.
- **Bureau de Joe** : 5 catégories.
  - Approvisionnement : Catalogue, Stocks.
  - Production.
  - Équipe & scène : Personnel, Cabaret.
  - La salle : Décoration, Publicité.
  - Argent & affaires : Finances, Commerces, Marque.
- Chaque catégorie se souvient du dernier sous-onglet ouvert.

## Alambics et alertes de production

- Au-dessus de chaque alambic flotte une petite bouteille qui tourne doucement. Sa couleur indique l'alcool en cours (gin clair, whisky ambré, rhum brun, bière dorée, bourbon cuivré), et le liquide monte avec la progression de la fournée. À l'arrêt, la bouteille est vide et sombre.
- En cas de problème, un encart « Production » apparaît en bas à droite de l'écran : ingrédients manquants (lesquels) ou aucun distillateur disponible. Le bouton « Voir » ouvre l'onglet de production.
- Les prix du verre se règlent maintenant au Bureau, dans Argent & affaires → Finances, avec le prix conseillé pour chaque alcool. Le bouton « +20 $ » a été supprimé.

### Sept villes, plus de quartiers et des clans mineurs
- **Plus de quartiers.** Chicago passe à 16 quartiers (Cicero, Berwyn, Englewood, Chinatown). Detroit et New York passent à 12 chacune.
- **Clans mineurs.** Des petites bandes tiennent 1 ou 2 quartiers : la bande Rizzo, le Tong de Chinatown, les Dearborn Boys, le gang d'Ecorse, la bande du Bronx, les Feldman, et un clan dans chaque nouvelle ville. Ils ne comptent pas pour l'objectif « faire tomber les familles de Chicago ».
- **Quatre nouvelles villes**, chacune avec une grande famille, un clan mineur et sa scène 3D :
  - **Kansas City** (6 000 $, acte 3) : clubs de jazz de la 18e rue, Union Station, silos et trains de marchandises ;
  - **La Nouvelle-Orléans** (8 000 $, acte 4) : balcons en fer forgé, cathédrale, bateau à aubes sur le Mississippi ;
  - **Las Vegas** (15 000 $, acte 5, à partir de 1946) : désert, casinos et grands panneaux au néon, palmiers et montagnes ;
  - **La Havane** (20 000 $, acte 6, à partir de 1953) : arcades coloniales, Malecón, phare du Morro, voitures américaines des années 50. La ville est perdue à la révolution de janvier 1959.
- **Ouvrir une ville se paie en argent sale.**


### Prendre la tête de la Commission
- Une fois membre, tu peux acheter la présidence du conseil pour 15 000 $ en argent sale (Boss → Famille & Commission).
- Tu ne peux plus être exclu, tes avertissements sont effacés, et attaquer un membre sans feu vert (ou lancer la drogue) ne compte plus comme infraction.
- En échange : dossier de Kane +20 et pression policière +25 tout de suite, puis +0,3 et +1,5 chaque jour.

### Les années 40 (Famille → Finances → Années 40)
- **Machines à sous** (dès 1938) : jusqu'à 3 par bar (recette pour toi, mais une descente saisit les machines et perturbe le service), ou chez des commerçants partenaires (moitié-moitié, selon leur fiabilité : ils peuvent tricher, se faire saisir ou parler). Après la loi Johnson (1951), les saisies sont bien plus fréquentes.
- **Recel automobile** (dès 1940, avec le Garage Hudson) : pièces détachées ou voitures entières. Pendant le rationnement, un lot de 400 pneus : le revendre, ou le garder pour que tes camions échappent à la pénurie (+8 % sur les matières premières) pendant un an.
- **Entente sur les chantiers** (dès juin 1940, avec le syndicat du bâtiment ou 6 quartiers) : 12 % de chaque chantier livré. Si un entrepreneur fait défaut, tu finances (15 % du marché) ou le chantier reste à l'arrêt (pression, puis scandale au bout de 12 jours).
- **Conscription** (nov. 1940 – août 1945) : un homme appelé environ chaque mois. Faux certificat, le cacher (déserteur recherché) ou le laisser partir : il revient en octobre 1945 en vétéran (combat +3, loyauté 95), s'il survit.
- **Bons de guerre** (déc. 1941 – 1945) : achetés en argent propre, remboursés avec un tiers en plus après la guerre ; respectabilité en hausse. Gala patriotique au bar tous les 45 jours.
- **Pénicilline** (juin 1943 – 1946) : détourner des lots de 40 doses, en vendre 10 par jour ; coupée, elle rapporte presque le double mais peut tuer. Enquête de la police militaire.
- **GI en permission** (1942 – 1946) : soldats et marins dans la rue et au bar (+12 % de clients), bagarres, soirs de police militaire. **V-J Day (14 août 1945)** : défilé dans State Street fermée, confettis, affluence record pendant 2 jours.

### Soirée au manoir et première bouteille (Boss → Compte du Parrain)
- Avec le manoir de Lake Forest ou le domaine de Palm Beach, un dîner par mois (500 $) : un grand hôtelier (gros contrat de 12 à 20 bouteilles par jour pendant 20 jours, 25 % au-dessus du prix, que la distillerie doit pouvoir servir) ou un parrain rival (trêve de 40 jours : plus d'embuscades sur les livraisons de tes bars dans ses quartiers).
- **La première bouteille de Joe's** : avant l'abrogation, garde une bouteille de ta première fournée. Elle reste dans la collection et passe à l'héritier. À partir de 1946, avec une marque légale et un héritier majeur (ou après une succession), expose-la : vitrine dans le bar, derrière les barmans, réputation de la marque +15 et contrats +10 %.

### Étage de Joe's, casinos et maisons closes
- **Premier étage** (Bureau → Immobilier) : 24 places de plus, un comptoir avec son barman, un escalier extérieur en fer. Bouton « Étage » en bas pour y monter. Le **bureau** quitte le sous-sol et s'installe à l'étage dans une pièce de luxe (bibliothèque, coffre, lustre de cristal) ; au sous-sol, sa place devient une salle de baccara avec un bar.
- **Casino du sous-sol** (disponible dès le début) : plus lumineux, colonnes dorées, bandits manchots, néon.
- **Dans chaque ville entièrement tenue** (hors Chicago), depuis la carte : une **maison close** (5 filles, +2,5 de pression par jour) et, à partir de 1940, un **casino clandestin** (+2 de pression par jour). Ils occupent des étages de l'hôtel sous la planque, vus en coupe ; l'hôtel grandit d'autant.

### Le journal et les vedettes
- **Le Chicago Evening Star** (Famille → Politique → Le journal) : rachat en argent propre (respectabilité +5). Une « Une » tous les 3 jours : calmer la police (pression −15), salir un rival (2 hommes le quittent), salir le maire (en campagne : son camp perd des voix ; sinon le dossier sur lui avance), vanter ta marque (+8). Chaque commande augmente le malaise de la rédaction ; au-delà de 50, un journaliste peut démissionner et tout révéler (preuves +20, pression +20).
- **Les vedettes** (Bureau → Cabaret) : dix artistes fictifs (jazz, chanteuses, comiques), engagés une semaine. Ils remplacent le numéro du soir, attirent les gens chics et la presse. Leur célébrité et leur cachet montent à chaque engagement. Caprices (céder ou les voir bouder) et rivaux qui tentent de les débaucher (surenchérir ou les perdre).

### Le testament et le juge
- **Le testament** (Boss → Famille & Commission) : le fondateur a 35 ans en 1930. À 60 ans, il désigne l'héritier et le lieutenant qui deviendra consigliere. Les enfants écartés réclament leur part (payer depuis le compte du Parrain, ou risquer qu'ils passent chez un rival) ; les lieutenants déçus complotent (acheter leur loyauté ou les chasser). Passé 70 ans, le patron peut mourir de sa belle mort : l'héritier désigné prend la relève.
- **Le juge fédéral** : une nuit, une hôtesse du Salon Rouge reconnaît le juge Harold T. Whitfield et des photos sont prises. Les garder (+25 % d'acquittement au prochain procès), les vendre à un rival, ou les échanger contre la libération d'un homme en prison. S'il découvre qui le tient, il devient ton pire ennemi (−15 % à chaque procès).

### Les années 60 (acte VII, 1960-1969) — en préparation
- **Acte VII — L'empire face aux Kennedy** : ouvrir 4 affaires des années 60, amasser 400 000 $, placer 500 000 $ sur le compte du Parrain, atteindre 80 de respectabilité. La victoire finale arrive à la fin des années 60.
- **Affaires** (Finances → Trafics, sous celles des années 50) : prêts du fonds de pension des camionneurs, ramassage des ordures, distributeurs automatiques, paris par téléphone, fret d'O'Hare (1963), autoroutes inter-États, casinos des Bahamas (1963), discothèques (1964), voyages de joueurs vers Las Vegas.
- **Événements** : l'élection Kennedy de 1960 (faire voter Chicago… et être trahi par Robert Kennedy), la croisade de RFK, la baie des Cochons (prêter des hommes à la CIA), les audiences Valachi, Dallas, les Beatles, les émeutes de la convention de 1968, les premiers pas sur la Lune.
- La rue se met à la mode des années 60 (néons, affiches) ; menu dev : années 1961, 1964, 1968.
- **Voitures** : Cadillac 1959 à ailerons, Lincoln Continental 1961, Chevrolet Impala 1964, Ford Mustang 1964 (garage du boss et circulation). La circulation suit l'époque : chaque modèle est courant pendant ~8 ans puis disparaît peu à peu, dans la rue de Joe's comme dans les villes.
- **Collection du Parrain (1936-1961)** : Delahaye 135, Talbot-Lago « Goutte d'eau », Jaguar XK120, Cadillac Eldorado 1953, Mercedes 300 SL, Rolls-Royce Silver Cloud, Ferrari 250 GT, Cadillac Biarritz 1959, Lincoln Continental 1961 — toutes utilisables pour l'arrivée du matin.
- **Armes** : Colt Python, S&W Model 29, High Standard .22 à silencieux, Ithaca 37, M14, AR-15/M16 (automatique), gilet pare-balles en nylon.
- **Juke-box** : « West Side Twist » à partir de 1960. **Villes** : tours de verre et d'acier dès 1960, mises à jour à chaque nouvelle décennie.

### Coups & activités (Famille → Hommes de main → Coups & activités)
- **Voitures volées sur commande** : des clients commandent un modèle de l'époque (★ à ★★★ selon la rareté) ; un homme libre la vole en un jour. Livrer au client, démonter (mieux avec le Garage Hudson) ou la garder pour la famille.
- **Courses clandestines** sur Lake Shore Drive : une voiture du garage (récente et gonflée = plus rapide), trois mises possibles, course truquée en option. Risque d'accident.
- **Braquages préparés** : bijouterie, fourgon blindé, banque, coffre de l'hippodrome (1940). Repérage, perceur, plans, voiture de fuite : une étape par jour, puis on frappe.
- **Juke-box et flippers** (dès 1934, flippers en 1947) dans les 60 bars indépendants de Chicago, contre un concurrent qui te prend des bars.
- **Contrebande de cigarettes** (dès 1935) : trois routes du Sud vers le Nord, escorte pour réduire le risque.
- **Club de boxe** : trois jeunes boxeurs à faire monter ; au rang 5, le grand match (gagner pour la gloire, ou se coucher pour un gros pari).

## Quartier et charité (Bureau → Améliorations → Quartier & charité)
Six petits commerces de trottoir à acheter (kiosque, cireur, hot-dogs, fleuriste, glacier, cabine téléphonique à partir de 1935). Ils sortent de terre devant le bar, rapportent un peu d'argent propre chaque jour, attirent des passants et donnent du respect. Les œuvres de charité (soupe populaire, funérailles, orphelinat, bourses, hôpital, fêtes de fin d'année) dépensent de l'argent propre ou sale contre de la réputation et du respect, et font baisser la pression.

Cigarettes de contrebande : à l'arrivée, revends la cargaison en gros ou range-la à l'entrepôt (100 cartouches). Le bar de Joe's en écoule 8 par jour et le Salon Rouge 6 (50 % plus cher). Une fois l'entrepôt acheté, sucre, maïs et whisky des camions braqués y arrivent au lieu du sous-sol.

## Organigramme et lieutenants (Famille → Hommes de main → Organigramme / Lieutenants)
L'organigramme montre toute la famille : Parrain, consigliere, bras droit (sottocapo), associés, lieutenants spécialisés, un caporegime par ville tenue et ses soldats. On nomme le bras droit et les capos parmi ses hommes. Un capo donne +15 % de racket et +25 % de défense dans sa ville. On peut confier à chaque capo un budget quotidien : il paie ses hommes sur sa propre caisse, en embauche (jusqu'à 2 par quartier tenu dans la ville, +1) et les poste en garnison dans ses quartiers, les plus riches d'abord. Sans argent, ses hommes perdent leur loyauté et partent. Il peut aussi gérer les bars de sa ville (option activée par défaut). Il règle les commandes de chaque bar selon les ventes et le stock de l'entrepôt, achète ce qui manque à des contrebandiers (4 $ la bouteille, sur sa caisse), escorte les livraisons hors de Chicago (4 fois moins de détournements) et investit le surplus de sa caisse pour agrandir ou monter en gamme ses bars. Le bras droit donne +5 % de racket partout et garde 92 % du racket quand le boss est en prison, mais il peut vouloir la couronne.

Chaque lieutenant a un caractère : fidèle, vorace, ambitieux, prudent ou sanguin. Quand son ambition monte, sa loyauté baisse. Il se sert alors dans la caisse (le comptable peut le découvrir), complote (le bras droit ou le consigliere préviennent) ou fait sécession avec des quartiers et des hommes. Une prime (20 jours de salaire, argent sale d'abord) calme un lieutenant ou le bras droit : ambition −25 et loyauté +12. Plusieurs primes en moins de 15 jours font de moins en moins d'effet, un vorace en profite moins et un fidèle davantage. Un bouton donne une prime à tout l'état-major. Les lieutenants des familles rivales s'achètent avec de l'argent sale : on peut leur faire faire scission (leur famille perd des hommes et des quartiers) ou les recruter. Un transfuge sur cinq reste une taupe.

## Investissements (Famille → Investissements)
- **Chantier de Las Vegas (dès 1946)** : le Mirage d'Or se construit en cinq étapes, de 20 000 à 55 000 $ chacune, en argent propre ou sale. Le chantier subit dépassements, grèves, sabotages de Castellano, pénuries et un associé qui se sert. Une fois ouvert, il rapporte environ 1 600 $ propres par jour. On peut écrémer les recettes et l'agrandir (showroom, golf, tour, enseigne, congrès). Le chantier, puis l'hôtel, apparaissent dans la vue 3D de Las Vegas.
- **Bourse et immobilier** : sept actions suivent l'histoire (guerre, Corée, télévision, autoroutes, krachs de 1937, 1946 et 1962). On peut acheter un tuyau ou faire monter un cours artificiellement, au risque d'attirer la SEC. Six immeubles rapportent des loyers et prennent de la valeur (les terrains de Skokie explosent après 1946). Payer par un prête-nom en argent sale coûte 10 % de plus.
- **Fisc, FBI et rivaux** : selon la fortune visible, cinq niveaux de menace, de « Discret » à « Cible n° 1 ». Ils déclenchent des contrôles fiscaux, des taupes du FBI parmi tes hommes (à démasquer par une enquête interne) et des coalitions de familles annoncées deux jours avant l'attaque.

## Succès (Famille → Le Boss → Succès)
37 succès gardés d'une partie à l'autre (user://succes.json). Ils sont transmis à Steam si GodotSteam est présent.

## L'Europe et la Suisse (Famille → Investissements)
- **Colis pour l'Europe (fin 1943 à 1949)** : on achète le sergent de l'intendance de Brooklyn. Les colis partent dans les convois de l'armée vers Naples (dès octobre 1943), Marseille (dès l'été 1944) ou Brême (dès mi-1945). Ils transportent des cigarettes (prises d'abord dans le stock de l'entrepôt), des bas nylon, du café, du sucre ou de la pénicilline (dès mi-1944). Des billets glissés dans le colis (5 % ou 12 % de sa valeur) réduisent le risque de fouille par la police militaire. Autres risques : sous-marins jusqu'en 1944, part de la Camorra à Naples (un accord la supprime), part du milieu marseillais. On est payé sur le compte suisse ou en dollars sales. Après 1947, les marges fondent.
- **Colis gratuits pour nos garçons (guerre)** : chewing-gum et Coca-Cola en gros pour les soldats alliés. Réputation +5 %, respectabilité, pression −5, et un peu d'opinion des autres familles.
- **Suisse** : compte numéroté en francs suisses (5,18 CHF pour 1 $ avant 1936, 4,30 ensuite), invisible pour le fisc, le FBI et les rivaux. Il se remplit par valise (−6 %) et rapporte 1 % d'intérêts par mois. L'or s'achète en kilos à Zurich, revient en bateau (saisie possible, moins risquée en payant les douaniers ou avec les docks de New York) et se revend aux États-Unis avec 30 % de prime, en dollars propres ou sur le compte du Parrain. La villa Belvédère à Montreux (380 000 CHF) donne +10 de respectabilité et +25 de prestige au Parrain. On peut y envoyer le Parrain en vacances pour 10, 20 ou 40 jours, payés en francs suisses. Pendant ce temps, le dossier de Kane ne peut plus monter et baisse d'environ 1,2 point par jour, aucun procès n'est possible, mais le boss ne participe à aucun coup. Impossible de partir s'il attend un procès.

## L'Europe d'après-guerre (Famille → Investissements → Europe d'après-guerre)
- **Tanger (1946-1956)** : jusqu'à 4 vedettes rapides à 6 000 $, environ 320 $ par jour chacune, versés en Suisse ou en liquide. La Guardia di Finanza en arraisonne parfois ; la payer réduit le risque. La zone franche ferme fin 1956.
- **Le parrain exilé à Naples (1946)** : Don Salvatore Lucci. Le rencontrer (5 000 $) supprime la part de la Camorra, rend Tanger 15 % plus rentable, donne +5 de respectabilité et vaut une invitation à la conférence de La Havane (opinion de toutes les familles +15).
- **Juke-box et machines à sous pour l'Europe (dès 1947)** : trois niveaux, revenus propres.
- **Plan Marshall (1948-1952)** : quatre chantiers obtenus contre une enveloppe et payés à la livraison. Un sur huit finit en scandale.
- **Bella Sicilia, importations** : façade d'huile d'olive qui blanchit 500 $ par jour.
- **La filière marseillaise (1952)** : un choix. Refuser donne +5 de respectabilité. Accepter rapporte beaucoup d'argent sale, mais le dossier monte et la respectabilité baisse. Après l'interdiction de la Commission en 1957, continuer peut valoir l'exclusion.
- **Les « zips » siciliens (dès 1955)** : trois recrues très loyales, par l'ami de Naples.
- **Le prêt suisse (dès 1955)** : l'argent du compte suisse rentre propre (3 % de frais).
- **L'art européen** : cinq tableaux payés en francs suisses (prestige du Parrain). Un sur quatre a une provenance douteuse.

## EU Export Limited Inc. (Famille → Investissements → Colis pour l'Europe)
Un deuxième entrepôt, sur Maxwell Street (côté est, au sud de State Street), acheté 25 000 $ en argent propre ou sale. Il stocke la marchandise pour l'Europe : cigarettes, bas nylon, café, sucre et pénicilline, achetés en gros 15 % moins cher, jusqu'à 80 lots. Les colis puisent d'abord dans ce stock. Quatre gardes armés se tiennent devant la porte et deux patrouillent à l'intérieur, visibles sous la verrière (18 $ par jour). Les caisses empilées montrent le stock.

## Deuxième livraison de l'entrepôt de la 12e rue
Si une matière tombe sous la moitié de la quantité voulue, les usines envoient une deuxième livraison à 14 h (une demi-journée de production en plus, avec la matière brute en réserve) et le grossiste repasse à 15 h.

## Présidence de la Commission (en test) (Famille → Le Boss → Présidence)
Actif quand le boss préside la Commission. La présidence apporte :
- **la dîme** : tous les 10 jours, en argent sale, avec un taux léger, normal ou lourd qui influe sur l'opinion des familles ;
- **les arbitrages** : disputes de quartier, de dette ou vendettas à trancher. Le gagnant paie, le perdant peut déclencher une guerre ;
- **les feux verts** : des familles paient pour attaquer une autre famille membre ;
- **les contrats** : on fait voter l'élimination du patron d'une famille, et d'autres familles exécutent le contrat ;
- **les règles du milieu**, mises au vote : pas de drogue, Las Vegas ville ouverte, casinos de La Havane jusqu'en 1959, pas de flics ni de journalistes tués.

## Carte des villes et menus art déco
- Chaque ville a son fond de carte dessiné en vectoriel, inspiré de la géographie de 1930 : rues et pâtés de maisons, parcs arborés, eau animée, bateaux et trains qui circulent, repères d'époque. Les quartiers ont des contours irréguliers mais partagent leurs frontières. Le survol les éclaire, le clic les sélectionne.
- Les menus passent au style art déco : laque noire, filets dorés, onglet actif plein d'or, polices Poiret One (texte) et Limelight (titres). Les deux polices sont sous licence OFL, rangées dans assets/fonts.

## Fortune suisse (Famille → Investissements → Fortune suisse)
Tout se paie en francs suisses, depuis le compte numéroté.
- **Avocats de Zurich** : +15 % d'acquittement pendant 30 jours.
- **Corruption invisible**, chaque achat pour 30 jours :
  - un sénateur : la pression policière retombe 30 % plus vite ;
  - un juge fédéral : +10 % d'acquittement ;
  - un directeur adjoint du FBI : preuves −25 %, et −0,5 point par jour.
- **Banque Lombard & Cie** (900 000 CHF) : blanchiment sans frais au niveau choisi (jusqu'à tout l'argent sale), plus de commissions suisses, +1 % par mois et +20 de prestige.
- **Casinos européens** (Campione dès 1946, Monte-Carlo dès 1950) et **hôtels de la Riviera** : revenus quotidiens en CHF et prestige.
- **Le Rosey** : l'héritier gagne 5 points de formation et +5 de respectabilité.
- **Retraite dorée** : fin de partie « suisse », avec la villa, 2 millions de CHF et aucun procès en cours.

## Trafic d'armes (Famille → Finances → Trafic d'armes)
- **Surplus de l'armée (mi-1945 à 1950)** : trois lots tous les 8 jours, à 25 à 45 % du prix, livrés dans l'armurerie. On s'en sert pour équiper ses hommes ou on les revend au marché noir à 75 % du prix. La police militaire (CID) enquête parfois.
- **Armes pour Cuba (mi-1953 à 1958, depuis La Nouvelle-Orléans ou La Havane)** : livraisons aux rebelles (170 % de la valeur, une cargaison sur six saisie) ou au gouvernement Batista (125 %, peu de risque). En janvier 1959, avoir surtout armé les rebelles permet de garder La Havane et vaut 250 000 CHF. Avoir armé Batista, ou personne, fait tout perdre là-bas : quartiers, casino, maison close et hommes.

## Le Boeing 314 Clipper (Investissements → Suisse, dès 1946)
Un hydravion transatlantique à 650 000 CHF, avec 250 CHF d'entretien par jour.
- Vacances du Parrain sans frais de voyage, et valises vers la Suisse sans passeur.
- L'or revient en 2 jours, sans fret, avec 6 % de risque de saisie.
- La contrebande part pour l'Europe dans sa soute : 2 jours, 300 $, 8 % de fouille, sans le sergent de l'armée et même après 1949.
- On le voit survoler la carte de Chicago.

## Berlin (Famille → Investissements → Berlin)
- **Marché noir (été 1945 à juin 1948)** : Berlin devient une destination des colis, et on peut s'y faire payer en Reichsmarks. Le 20 juin 1948, la réforme monétaire ne laisse que 6,5 % des Reichsmarks. Pour s'en protéger, on peut changer au marché noir (−45 %), acheter des immeubles (qui rapportent ensuite des loyers en DM) ou acheter un tuyau à l'OMGUS pour connaître la date.
- **Pont aérien (juin 1948 à mai 1949)** : avec le Clipper, un vol tous les 2 jours (6 000 à 9 000 $). L'US Air Force contrôle un vol sur sept environ ; payer les contrôleurs réduit le risque à 5 %.
- **Rideau de fer (dès 1949)** : contrebande vers l'Est (Leica, montres, café, jazz). La Vopo fouille environ une voiture sur huit ; acheter un garde réduit le risque.
- **Secrets (dès 1950)** : de vrais documents à vendre à la CIA (Kane freiné) ou au KGB (FBI aux trousses), et de faux dossiers fabriqués à Zurich.
- **Tunnels sous le Mur (dès août 1961)** : de la respectabilité et une presse héroïque.

### Exportations de contrebande (menu Contrebande)
- `scripts/exports.gd` : cigarettes, bas nylon (1940) et pénicilline (1945) vers Ciudad Juárez, Veracruz (depuis La Nouvelle-Orléans), Windsor (depuis Detroit) et La Havane. Les marchandises sont prises d'abord dans le hangar EU Export puis dans les cartouches de l'entrepôt, sinon achetées en gros. Il y a un délai de livraison, un risque de saisie et une option mordida. Les envois s'affichent dans les missions en cours.
- Convois de l'armée détournés : quand le hangar EU Export est acheté et qu'il reste de la place, le chargement (cigarettes, sucre, café, nylon, parfois pénicilline) y est stocké en lots, prêt à partir pour l'Europe ou le Mexique. Sinon il est vendu au marché noir comme avant.

### Négoce européen et pègre d'outre-Atlantique (`scripts/negoce.gd`)
Deux nouveaux onglets dans la catégorie Europe du menu Famille : « Négoce » et « Sicile, dockers & Marshall ».
- **Clients réguliers** (dès mi-1945, avec le hangar EU Export) : des grossistes de Naples, Marseille, Brême et Berlin passent des contrats de livraison hebdomadaire. Une réputation sur 100 fixe les prix. Option pour acheter automatiquement les lots manquants (+20 %). Deux livraisons manquées et le client part.
- **Cargo Liberty Ship « Santa Rosalia »** (dès 1946) : c'est une nouvelle route pour les colis (gratuite, fouilles divisées par 2, plus besoin du sergent). Il livre les clients sans frais et transporte le luxe et les montres. Il peut être confisqué.
- **Montres suisses** (dès 1946) : achetées en CHF à Genève et revendues à New York. Trois routes : valise, Clipper ou cargo.
- **Luxe européen** : parfums, champagne et scotch vendus chaque jour dans les bars (prestige +5 tant qu'il en reste).
- **Enchères à Genève** (dès 1947) : revente des tableaux de la collection en argent propre. On peut placer un enchérisseur complice pour blanchir. Une toile douteuse a 40 % de risques d'être reconnue.
- **Élections italiennes de 1948** : financer la Démocratie chrétienne rapporte des services siciliens (escorte des envois, zips offerts, témoin qui oublie) et rend les zips disponibles dès 1948.
- **Syndicats de dockers** de Marseille et de Naples : fouilles divisées par 2,5 et plus de part prélevée par le milieu local.
- **Société écran du plan Marshall** : deux chantiers de plus (le Pirée, Kaprun) et l'option de gonfler les factures (+50 %, risque de scandale 1 sur 3).

### Fêtes, prison & audiences (`scripts/chroniques.gd`, onglet Boss → Fêtes, prison & audiences)
- **Mariages et baptêmes** : les familles en paix apportent des enveloppes (et leur opinion monte). On peut inviter un ennemi pour négocier une trêve. Le FBI photographie les plaques, sauf si le parking est gardé.
- **Diriger depuis la prison** : un avocat messager (ambition et vols des lieutenants divisés par 2, ordres plus rapides et jamais interceptés), une cellule de luxe (petit racket, délais réduits) et des ordres du parloir (calmer les lieutenants, geler la caisse, enveloppes aux hommes, embaucher un détenu libéré).
- **Commission Kefauver (mai 1950)** : témoigner et mentir, invoquer le 5e amendement, ou fuir 4 mois à la villa en Suisse.
- **Apalachin (novembre 1957)** : y aller, envoyer le consigliere ou décliner. Descente de police dans 70 % des cas.

### Fêtes du quartier et trattoria (`scripts/fetes.gd`)
- **San Gennaro (12-22 septembre)** : c'est une nouvelle fête. Arches lumineuses, stands des forains et protection encaissée chaque jour. On peut financer la fête (+12 % d'affluence au lieu de +6 %, jamais cumulé avec une autre fête). Les Siciliens réclament leur part.
- **Saint-Patrick** : banderoles vertes en travers de la rue et défilé à payer (opinion des Irlandais, pression −5). Aucun bonus d'affluence en plus de celui qui existe déjà.
- **Noël** : la tournée des enveloppes (pression −15) et les dindes pour le quartier (respectabilité). Aucun bonus d'affluence en plus.
- **Trattoria Mamma Rosa (Investissements)** : QG à l'abri des micros (dossier −0,25 par jour), façade de blanchiment, sit-downs avec les lieutenants ou les autres familles, et le micro du FBI à débusquer.

### Taxis
- De temps en temps, un taxi (jaune, ou vert et crème) dépose un client devant Joe's. Il y en a plus souvent le soir, avec les pourboires aux chauffeurs ou avec la nouvelle pub.
- Nouvelle publicité « Panneaux BAR CHEZ JOE sur les taxis » (après la Prohibition) : un panneau sur le toit, des taxis plus fréquents, et leurs clients entrent à coup sûr. Elle n'ajoute pas d'autre bonus d'affluence.
- Joe's et le Salon Rouge reprennent automatiquement des cigarettes au hangar EU Export.

### Garage de la villa (Montreux) et nouvelles voitures (`scripts/villa_garage.gd`)
- Le garage s'affiche dans l'onglet Suisse, sous la villa. Il est réservé au propriétaire de la villa, les achats se font en CHF et chaque voiture ne s'achète qu'une fois. Les voitures restent à Montreux et donnent du prestige.
  - Le catalogue : BMW 327 Cabriolet (d'occasion, dès 1937), Mercedes 300 « Adenauer » (1951), BMW 501 (1952), Mercedes 300 SL (1954), BMW 503 (1956), BMW 507 (fin 1956).
  - Les prix sont des valeurs d'équilibrage.
- Sportives européennes de 1949-1952 (Ferrari 166 MM, Aston Martin DB2, Bentley R-Type Continental) : achetées en CHF en Europe, puis expédiées dans la collection de Chicago (12 jours en cargo, 3 jours avec le Clipper).
- Nouvelles voitures américaines dans la collection de Chicago : Lincoln Continental 1941, Chrysler Town & Country 1946, Tucker 48, Cunningham C-3 (1952) et Buick Skylark (1953).
- 13 nouveaux modèles générés par `tools/carkit/cars.py`.
- Journal : rubrique « Salon de l'automobile », avec une photo (rendu 3D figé) et le prix de chaque nouvelle voiture mise en vente.

### Luxe américain vers l'Europe et garage de recel (`scripts/recel_garage.gd`)
- **Nouvelles marchandises pour les colis et le hangar EU Export :** cigares de La Havane, bourbon (40 % moins cher avec le permis de la marque), disques de jazz, frigidaires et radios (dès mi-1946), télévisions (dès 1950). Le prix du luxe résiste à la fin du rationnement. Les frigos et les télés ne voyagent que dans la cale du Santa Rosalia.
- **Garage Kowalski, Archer Avenue (Investissements) :** un atelier en 3D (béton, briques, établi, lampes suspendues, voitures en apprêt gris avec papier de masquage, peintre).
  - Maquillage en 3 jours. Les voitures volées viennent des coups ou des voleurs du quartier, puis sont revendues à Gary (prime × 1,3).
  - Amélioration 1 : cabine de peinture et pont élévateur, 4 places.
  - Amélioration 2 : concession Hudson avec hall vitré. Elle permet d'exporter vers Naples ou Marseille (4 voitures par traversée, 7 jours, prime × 2,4, payé en CHF), d'importer des voitures européennes par la Suisse (vendues une par jour en argent propre) et d'acheter les sportives de collection européennes sans la villa. Elle blanchit 600 $ par jour.

### Refonte des menus
- Le Bureau et la fenêtre Famille ne forment plus qu'un seul menu, organisé en 7 domaines : ★ Bord, Joe's, La famille, Les affaires, L'empire légal, Outre-mer, La loi. On passe de 48 à 33 onglets : les onglets voisins sont regroupés sur une même page, avec un intertitre pour chaque partie.
- Le **Tableau de bord** (bouton « ★ Bord ») affiche l'argent propre, sale, en CHF et sur le compte du Parrain, le dossier, la pression, une liste « À faire » avec des boutons « Y aller », et les missions en cours.
- **Pastilles ●n** sur les onglets quand une action attend : voiture volée, voitures maquillées prêtes, offres de clients, points de compétence, baptême ou mariage.
- Les anciens noms d'onglets (clics dans le décor, boutons, dialogues) sont redirigés automatiquement vers leur nouvel emplacement.

### Délégation (`scripts/delegation.gd`, La famille → Délégation)
Quatre hommes de confiance, chacun payé à la journée et activé par un interrupteur :
- **le comptable** envoie chaque matin à Zurich ce qui dépasse le seuil réglé (argent sale par valise, compte du Parrain par virement) ;
- **le consigliere** signe la meilleure offre de contrat de la marque dès qu'une place se libère, si les stocks suivent ;
- **l'expéditeur** envoie automatiquement un colis depuis le hangar EU Export (seuil et destination réglables) ;
- **le chef d'atelier** vend les voitures maquillées à Gary, ou les embarque pour l'Europe par quatre avec la concession.

### Planque et villa Bellavista
- **Planque derrière EU Export** (Les affaires → Voitures) : un hangar en tôle de 8 places. Les voitures maquillées y attendent leur export sous des bâches, gardées par un homme et un chien. Laissées à l'atelier, elles risquent chaque jour d'être repérées (2 % par voiture).
- **Villa Bellavista** (`scripts/manoir.gd`, La famille → Villa Bellavista) : un manoir au bout de State Street, après la blanchisserie, acheté sur le compte du Parrain. Il a une grille en fer forgé, une fontaine, quatre gardes et un chien, et six voitures choisies par le joueur sont exposées dans la cour. Le Parrain part de chez lui chaque matin. Respectabilité +8, prestige +30, et plus d'enlèvement possible.
- Villa Bellavista : la voiture du Parrain y rentre vers 23 h. Les fenêtres s'allument au crépuscule et s'éteignent par vagues. Il y a des réceptions de gala (limousines, orchestre, guirlandes), une piscine et une roseraie à l'ouest, et des aires de stationnement éclairées par des candélabres.
