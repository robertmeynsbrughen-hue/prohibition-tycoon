# Prohibition Tycoon II : les années 50 — document de conception

> Statut : préparation. Les données sont déjà écrites dans `scripts/data_50s.gd`, et trois modèles 3D de voitures dans `scripts/props_50s.gd`. Rien n'est encore branché dans le jeu actuel.

## 1. L'idée en une phrase

En 1950, la Prohibition n'est plus qu'un souvenir. La famille de Joe's, devenue une organisation nationale, doit écrémer les casinos de Las Vegas et de La Havane, tenir les syndicats et les juke-box, et survivre aux caméras de télévision des commissions du Sénat.

## 2. Lien avec le premier jeu

- **Importer la fin du jeu 1** dans le jeu 2 :
  - le boss (ou son héritier) et ses bonus de parcours ;
  - la fortune du compte du Parrain ;
  - la collection, l'appartenance à la Commission et la respectabilité.
- **La fin du jeu 1 change le départ :**
  - après la fin « respectable », on démarre avec des affaires légales, mais un FBI méfiant ;
  - après la fin « roi de Chicago », on démarre avec plus d'hommes, mais une enquête Kefauver qui s'ouvre tout de suite.
- **Nouvelle partie sans import :** on joue le neveu de Joe, qui débarque de Sicile en 1950.

## 3. Structure de la campagne (1950-1959)

| Acte | Années | Thème | Grands objectifs |
|---|---|---|---|
| I — L'héritage | 1950-1951 | Survivre à la commission Kefauver | Témoigner sans parler (5ᵉ amendement), garder les syndicats |
| II — Le Strip | 1952-1955 | Las Vegas sort du désert | Financer un casino avec le fonds de pension des camionneurs, écrémer la salle des comptes |
| III — La Havane | 1955-1958 | Palaces et cabarets sous les palmiers | Construire un hôtel-casino sur le Malecón, s'allier au régime |
| IV — Apalachin | 1957-1959 | Le FBI se réveille | Survivre à la descente d'Apalachin et à la révolution cubaine, transmettre l'empire |

Le calendrier calé sur la campagne (déjà en place dans le jeu 1) se réutilise tel quel.

## 4. Les nouvelles activités (voir `ACTIVITIES` dans `data_50s.gd`)

- **Légales :**
  - drive-in et cinémas ;
  - concessions automobiles ;
  - lotissements de banlieue.

  Elles servent à blanchir et font monter la respectabilité.
- **Grises :**
  - juke-box et distributeurs automatiques, qu'on place de force dans les bars ;
  - clubs de rock'n'roll et « payola » (payer les disc-jockeys) ;
  - loterie clandestine.
- **Lourdes :**
  - écrémage des casinos de Las Vegas ;
  - hôtels-casinos de La Havane, perdus d'un coup en 1959 ;
  - fonds de pension des camionneurs ;
  - racket des quais.
- **Le choix moral : les stupéfiants (« French Connection »).** C'est l'activité la plus rentable. Mais la Commission est contre, le Bureau des narcotiques ne lâche rien, et les familles qui refusent ce trafic peuvent se retourner contre toi. Ce sera un vrai dilemme, présenté comme tel dans le jeu.

## 5. Les nouveaux ennemis

- **Les commissions du Sénat** (Kefauver en 1950-51, McClellan en 1957). Nouvelle mécanique d'audience publique : le boss est convoqué et choisit sa ligne de défense.
  - se taire (5ᵉ amendement) : réputation en baisse, mais aucune preuve ;
  - mentir : risque d'inculpation pour parjure ;
  - négocier : le boss obtient l'immunité en donnant un rival, mais il est marqué à vie.
- **Le FBI de Hoover :** peu actif jusqu'en 1957, puis très dangereux après Apalachin.
- **Le fisc (IRS) :** le dossier fédéral du jeu 1 devient un dossier fiscal.
- **Le Bureau des narcotiques :** il ne s'active que si l'on touche à la drogue.

## 6. Les villes

- **New York :** les cinq familles, le port, Broadway.
- **Las Vegas :** le Strip, avec des casinos à construire étage par étage, en 3D.
- **La Havane :** le Malecón, les palaces et les cabarets. Tout est perdu le 1er janvier 1959, sauf si le joueur a vendu à temps.
- **Chicago :** l'Outfit, qui sert de base arrière.

## 7. Voitures et armes (déjà préparées)

- **Voitures :**
  - Mercury 1949 « lead sled » ;
  - Hudson Hornet 1951 ;
  - Cadillac Eldorado 1953 (modèle 3D prêt) ;
  - Chevrolet Bel Air 1955 (modèle 3D prêt) ;
  - Ford Thunderbird 1956 (modèle 3D prêt) ;
  - Lincoln Continental Mark II 1956 ;
  - Chevrolet Impala 1958.
- **Armes :**
  - Smith & Wesson Model 10, Colt Detective Special, Walther PPK, pistolet .22 à silencieux. Les armes « discrètes » serviront à une mécanique de contrats sans témoin ;
  - lupara, Browning Auto-5 ;
  - surplus de l'armée (carabine M1, Grease Gun M3) ;
  - gilet pare-éclats de Corée (1952).

## 8. Ambiance

- **Musique :** rhythm'n'blues, crooners, mambo à La Havane, puis le rock'n'roll à partir de 1955. Le générateur de musique du jeu 1 peut produire ces styles.
- **Télévision :** un poste dans le bureau du boss diffuse les audiences du Sénat en direct. Elles remplacent la radio du matin.
- **Décors :** néons du Strip, enseignes « Googie », drive-in, palmiers de La Havane.

## 9. Ce qu'on réutilise du jeu 1

- tout le moteur : rues 3D, personnages, voitures générées, journal, dialogues, calendrier, campagne, finances, Famille, Commission, dynastie ;
- les systèmes de trafics (`trafics.gd`) et de corruption (contacts et lois) ;
- le personnage du boss (`boss_creator.gd`), avec de nouveaux costumes (costumes croisés, chapeaux « pork pie », lunettes de soleil).

## 10. Prochaines étapes conseillées

1. Finir et équilibrer le jeu 1 (tests de la campagne complète).
2. Décider : extension (« DLC » années 50 qui prolonge la partie après 1945) ou jeu séparé. L'extension est plus simple, car tout le code est déjà là.
3. Prototyper Las Vegas en 3D, la ville la plus spectaculaire, avec un casino à construire.
4. Prototyper l'audience Kefauver, la mécanique la plus originale de la suite.
