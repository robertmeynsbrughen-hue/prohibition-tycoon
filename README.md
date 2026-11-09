# Prohibition Tycoon — prototype n°2

Chicago, 1930. Une rue en 3D isométrique, le bar clandestin **Joe's** et son **sous-sol**, où l'on distille ses propres bouteilles.

## Lancer le prototype

1. Dézippe le dossier `prohibition-tycoon` (remplace les anciens fichiers si tu avais la version précédente).
2. Ouvre Godot 4 (version standard) et importe `project.godot` (ou ouvre le projet s'il est déjà dans la liste).
3. Appuie sur **F5**.

## Commandes

| Action | Touche |
|---|---|
| Déplacer la vue | Z Q S D (ou les flèches), ou clic droit + glisser |
| Zoomer | Molette |
| Tourner la vue | A / E |
| Passer du bar au sous-sol | **Tab** ou Page suiv. / Page préc., les boutons « Bar / Sous-sol », ou un clic sur l'escalier |
| Ouvrir le bureau | Bouton « Bureau », ou clic sur le bureau au sous-sol |
| Gérer un alambic | Clic sur l'alambic |
| Fermer le bureau | Échap |
| Pause | Espace |
| Plein écran | F11 |

## Le sous-sol

- **Le bureau** : 4 onglets.
  - **Catalogue** : sucre, maïs, levure, baies de genièvre, charbon, bouteilles vides, whisky canadien de contrebande et alambics supplémentaires. On remplit un panier, on passe commande, et un camion vient livrer devant le bar.
  - **Production** : pour chaque alambic, choix de la recette (gin ou whisky), bouton « Lancer », et option « Relancer tout seul » tant qu'il y a des ingrédients.
  - **Personnel** : barmans (au bar) et distillateurs (au sous-sol). Un distillateur fait tourner deux alambics.
  - **Stocks** : matières premières, bouteilles prêtes et coût de revient d'un verre.
- **L'atelier** : les alambics en cuivre (le foyer s'allume quand ils chauffent), l'établi d'embouteillage et l'étagère des bouteilles pleines.
- **La réserve** : les sacs et caisses achetés s'y empilent.

## Recettes (12 bouteilles par fournée, 1 bouteille = 10 verres)

- **Gin de baignoire** (2 h) : 2 sucre, 1 levure, 1 genièvre, 1 charbon, 1 caisse de bouteilles.
- **Whisky de maïs** (3 h) : 3 maïs, 1 sucre, 1 levure, 1 charbon, 1 caisse de bouteilles.

## Le bar

- Deux prix à régler : gin et whisky. Chaque client a son alcool préféré, et il est moins content s'il doit prendre l'autre.
- Les distillations augmentent un peu la pression policière. Une descente arrête aussi les alambics.

## En cas de problème

Si une erreur s'affiche (panneau « Débogueur » en bas de Godot, en rouge), envoie une capture ou copie le texte.

## Organisation du code

- `scripts/main.gd` : décor, véhicules, bar, sous-sol, production, caméra, interface.
- `scripts/person.gd` : un personnage (passant, client, barman, distillateur, policier).
