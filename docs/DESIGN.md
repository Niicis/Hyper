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

### Défense : la roulade
- Bouton « esquive » (Espace, Maj ou A) : roulade de 4 m en 0,35 s dans la direction des commandes
  (droit devant si on ne touche à rien).
- Invulnérable pendant les 80 % premiers de la roulade ; 0,8 s d'attente avant la suivante.
- Elle peut couper la fin d'une attaque (récupération), mais pas un coup en train de partir.

### Vie, mort et hub
- Barre de points de vie en haut à gauche de l'écran.
- À la mort : le personnage s'effondre, le message **« Tu es mort »** s'affiche avec un bouton
  **Retour au hub**.
- Le **hub** est le lieu de départ : on s'y entraîne (mannequin) et un portail lance une partie.
- Une salle vidée de ses ennemis allume un portail de retour au hub (en attendant l'enchaînement
  de plusieurs salles, au jalon 2).

### Ennemis
- Avant de frapper, un ennemi **s'allume** et sa zone d'attaque apparaît au sol : le joueur peut esquiver.
- Pour le prototype, chaque coup reçu **interrompt** l'ennemi (étourdissement court). À rééquilibrer
  plus tard (certains ennemis pourraient résister).

---

## À décider
- Forme du set d'attaques : un combo sur un seul bouton, ou plusieurs boutons ?
- Moment du choix de l'arme : dans le hub avant la partie (comme une classe), ou pendant la partie ?
- Ce qu'on trouvera dans le hub plus tard (personnages, améliorations, choix de l'arme…).
- Facteurs d'évolution du set (utilisation, éléments, objets…) et leur durée : pendant la partie seulement, ou d'une partie à l'autre ?
- Les 2 premiers éléments du prototype (étape 5).
