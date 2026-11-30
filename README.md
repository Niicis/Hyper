# Hyper

Roguelike 3D fantasy en temps réel, vue de dessus inclinée, centré sur les **synergies** :
sorts, objets, éléments (feu, glace, poison, foudre…), ennemis et terrain interagissent entre eux.

Cibles : iPhone, iPad, Mac (App Store), puis Android (Google Play).
Contrôles : tactile, clavier/souris, manette.

- Plan du projet : [docs/PLAN.md](docs/PLAN.md)
- Décisions de design : [docs/DESIGN.md](docs/DESIGN.md)
- Sujets mis de côté pour le peaufinage : [docs/PEAUFINAGE.md](docs/PEAUFINAGE.md)
- Journal de bord (ce qu'on a appris à chaque étape) : [docs/JOURNAL.md](docs/JOURNAL.md)

## Jouer dans un navigateur (iPhone compris)

À chaque mise à jour de la branche `main`, GitHub construit et publie une version web du jeu
(workflow `.github/workflows/version_web.yml`). L'adresse est indiquée dans les réglages du dépôt :
Settings > Pages. Sur iPhone : l'ouvrir dans Safari, téléphone tenu à la verticale (on peut aussi
faire Partager > « Sur l'écran d'accueil »). Les commandes tactiles s'affichent dès qu'on touche l'écran.

## Ouvrir le projet

1. Installer **Godot 4.7.2**, version « Standard » (pas la version .NET) : https://godotengine.org/download
2. Dans le gestionnaire de projets de Godot : **Importer**, choisir le fichier `project.godot` de ce dossier.
3. Lancer le jeu avec le bouton ▶ en haut à droite (raccourci : F5 sur PC, Cmd+B sur Mac).

## Organisation des dossiers

```
niveaux/     le hub, la salle d'essai, la partie, les plans de salle (niveaux/salles/), et niveaux/commun/ :
             caméra, portail, fontaine, script commun des salles
acteurs/     joueur, ennemis, projectiles, effets (or, zones), mannequin, PNJ (maître d'armes, Shopper, Collectionneuse)
systemes/    les règles du jeu : Jeu (changements de scène), Ecran (forme de l'écran, mode tactile),
             Options (réglages), combat (attaques, armes, points de vie),
             effets (éléments, statuts), progression (expérience, bonus, sauvegarde), partie (types
             de salle), sorts, objets
donnees/     fichiers de données .tres : armes (et leurs coups), éléments, statuts, bonus, sorts, collection,
             objets, types de salle
interface/   affichages : HUD (vie, écrans de choix, de fin et de pause), commandes tactiles, menus,
             chiffres de dégâts
docs/        plan et journal de bord
```

## Technique

- Moteur : Godot 4.7, langage GDScript, moteur de rendu « Mobile », physique Jolt.
- Code commenté en français ; nos noms (variables, fonctions, fichiers) sont en français sans accents,
  ce qui permet de distinguer d'un coup d'œil notre code (français) de celui de Godot (anglais).
