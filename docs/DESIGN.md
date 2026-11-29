# Décisions de design

Nom du jeu (provisoire) : **Hyper**.

Ce qu'on a décidé ensemble, et ce qui reste à décider. On le met à jour à chaque décision.

---

## Décidé

### Caméra
- Vue de dessus inclinée, **fixe** : elle ne tourne jamais, elle suit le personnage en douceur.

### Visée
- Le personnage attaque **dans la direction où il regarde**, c'est-à-dire là où il marche.

### Armes
- **Une arme = une classe** : l'arme définit la façon de jouer.
- Chaque arme possède **un seul set d'attaques**.
- Ce set **évolue** en fonction de l'utilisation de l'arme et d'autres facteurs, à définir plus tard.
- Le set d'attaques a trois parties :
  - **appui court** sur « attaque » : un **combo** de plusieurs coups enchaînés ;
  - **appui long** puis relâcher : une **attaque chargée** ;
  - **2e bouton** : une **attaque spéciale**, avec un temps de recharge.
- Technique : une arme et ses attaques sont des fichiers de données (`donnees/armes/*.tres`),
  pour pouvoir faire évoluer une attaque sans réécrire le code du joueur.

### Première arme : l'épée (`donnees/armes/epee.tres`)
| Partie | Attaque | Dégâts | Description |
|---|---|---|---|
| Combo 1 | Taille | 10 | Coup en arc de gauche à droite |
| Combo 2 | Revers | 10 | Le même, de droite à gauche |
| Combo 3 | Coup puissant | 20 | Arc plus large, fort recul, plus lent |
| Chargée | Tourbillon | 30 | Coup circulaire tout autour du personnage |
| Spéciale | Estoc | 25 | Bond de 4 m vers l'avant, recharge 2,5 s |

### Ennemis
- Avant de frapper, un ennemi **s'allume** et sa zone d'attaque apparaît au sol : le joueur peut esquiver.
- Pour le prototype, chaque coup reçu **interrompt** l'ennemi (étourdissement court). À rééquilibrer
  plus tard (certains ennemis pourraient résister).

---

## À décider
- Forme du set d'attaques : un combo sur un seul bouton, ou plusieurs boutons ?
- Moment du choix de l'arme : au début de la partie (comme une classe), ou pendant la partie ?
- Facteurs d'évolution du set (utilisation, éléments, objets…) et leur durée : pendant la partie seulement, ou d'une partie à l'autre ?
- Les 2 premiers éléments du prototype (étape 5).
