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
