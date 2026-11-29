# Hyper

Roguelike 3D fantasy en temps réel, vue de dessus inclinée, centré sur les **synergies** :
sorts, objets, éléments (feu, glace, poison, foudre…), ennemis et terrain interagissent entre eux.

Cibles : iPhone, iPad, Mac (App Store), puis Android (Google Play).
Contrôles : tactile, clavier/souris, manette.

- Plan du projet : [docs/PLAN.md](docs/PLAN.md)
- Décisions de design : [docs/DESIGN.md](docs/DESIGN.md)
- Journal de bord (ce qu'on a appris à chaque étape) : [docs/JOURNAL.md](docs/JOURNAL.md)

## Ouvrir le projet

1. Installer **Godot 4.7.2**, version « Standard » (pas la version .NET) : https://godotengine.org/download
2. Dans le gestionnaire de projets de Godot : **Importer**, choisir le fichier `project.godot` de ce dossier.
3. Lancer le jeu avec le bouton ▶ en haut à droite (raccourci : F5 sur PC, Cmd+B sur Mac).

## Organisation des dossiers

```
niveaux/     salles et scènes de jeu (niveaux/commun/ : ce qui sert à toutes les salles, comme la caméra)
acteurs/     joueur, ennemis, mannequin d'entraînement
systemes/    les règles du jeu : combat (attaques, armes, points de vie), puis tags, effets, éléments
donnees/     fichiers de données .tres : armes (puis éléments, sorts, objets…)
interface/   affichages : chiffres de dégâts (puis menus, barres de vie, contrôles tactiles)
docs/        plan et journal de bord
```

## Technique

- Moteur : Godot 4.7, langage GDScript, moteur de rendu « Mobile », physique Jolt.
- Code commenté en français ; nos noms (variables, fonctions, fichiers) sont en français sans accents,
  ce qui permet de distinguer d'un coup d'œil notre code (français) de celui de Godot (anglais).
