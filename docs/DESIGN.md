# Décisions de design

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
- Conséquence technique : une arme et ses attaques seront décrites par des fichiers de données
  (ressources `.tres`), pour pouvoir faire évoluer une attaque sans réécrire le code du joueur.

---

## À décider
- Forme du set d'attaques : un combo sur un seul bouton, ou plusieurs boutons ?
- Moment du choix de l'arme : au début de la partie (comme une classe), ou pendant la partie ?
- Facteurs d'évolution du set (utilisation, éléments, objets…) et leur durée : pendant la partie seulement, ou d'une partie à l'autre ?
- Les 2 premiers éléments du prototype (étape 5).
