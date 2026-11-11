# Prohibition Tycoon : les années 50 (actes V et VI) — document de conception

> Ce n'est pas un deuxième jeu : c'est la suite de **la même partie**. Après la victoire de 1945, on continue avec le même boss, le même argent, les mêmes hommes et les mêmes quartiers jusqu'en 1959.
>
> Déjà en place dans le jeu :
> - les actes V (1946-1952) et VI (1953-1959) de la campagne ;
> - 7 voitures d'après-guerre débloquées par le calendrier, avec leur modèle 3D (aussi dans la circulation) ;
> - la musique qui continue après 1945.
>
> Aussi branchés : les armes d'après-guerre (boutique), les affaires des années 50 (onglet Trafics, `fifties.gd`) et les événements de la décennie. Restent à faire : Las Vegas et La Havane en villes 3D, l'audience Kefauver.

## 1. L'idée en une phrase

En 1950, la Prohibition n'est plus qu'un souvenir. La famille de Joe's, devenue une organisation nationale, doit écrémer les casinos de Las Vegas et de La Havane, tenir les syndicats et les juke-box, et survivre aux caméras de télévision des commissions du Sénat.

## 2. Continuité avec la partie

- Rien n'est importé : tout continue. Le boss (ou son héritier), le compte du Parrain, la collection, la Commission, la respectabilité, les procès en cours, les rivaux survivants.
- À la fin de l'acte IV (1945), un écran propose : **continuer dans les années 50**, partie sans fin, ou écran titre.
- Une ancienne sauvegarde où la campagne était déjà gagnée reprend directement à l'acte V.
- La fin « homme d'affaires respectable » reste possible à tout moment.

## 3. Structure de la campagne complète (1930-1959)

| Acte | Années | Thème | Objectifs |
|---|---|---|---|
| I à IV | 1930-1945 | Du petit bar au roi de Chicago | (inchangés) |
| V — Le Syndicat national | 1946-1952 | L'après-guerre, la Commission, Kefauver | Siéger à la Commission, 50 000 $ au compte du Parrain, 6 quartiers à New York, 4 objets de collection |
| VI — Le Parrain de l'Amérique | 1953-1959 | Vegas, La Havane, Apalachin | 150 000 $ en caisse, 200 000 $ au compte du Parrain, 20 quartiers, 75 de respect |

Le calendrier calé sur la campagne avance selon ces époques, comme pour les quatre premiers actes. Comptez environ 10 h de jeu de plus pour les deux actes.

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
- **Le fisc (IRS) :** le dossier fédéral du jeu devient un dossier fiscal.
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

- **Musique :** rhythm'n'blues, crooners, mambo à La Havane, puis le rock'n'roll à partir de 1955. Le générateur de musique du jeu peut produire ces styles.
- **Télévision :** un poste dans le bureau du boss diffuse les audiences du Sénat en direct. Elles remplacent la radio du matin.
- **Décors :** néons du Strip, enseignes « Googie », drive-in, palmiers de La Havane.

## 9. Ce qui est réutilisé

- tout le moteur : rues 3D, personnages, voitures générées, journal, dialogues, calendrier, campagne, finances, Famille, Commission, dynastie ;
- les systèmes de trafics (`trafics.gd`) et de corruption (contacts et lois) ;
- le personnage du boss (`boss_creator.gd`), avec de nouveaux costumes (costumes croisés, chapeaux « pork pie », lunettes de soleil).

## 10. Prochaines étapes conseillées

1. Brancher les armes d'après-guerre dans la boutique (datées par le calendrier).
2. Brancher les activités des années 50 dans l'onglet Trafics.
3. Prototyper Las Vegas en 3D, la ville la plus spectaculaire, avec un casino à construire.
4. Prototyper l'audience Kefauver, la mécanique la plus originale des années 50.
