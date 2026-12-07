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

Où trouver chaque chose (mis à jour à l'étape 240). Règle générale : **le code** est dans `systemes/`,
`acteurs/`, `niveaux/` et `interface/` ; **le contenu** (armes, sorts, objets, ennemis des salles...) est
décrit par des fichiers `.tres` dans `donnees/` : ajouter une nouveauté, c'est surtout ajouter des fichiers.

```
hyper/
├── project.godot            réglages du projet Godot (scène de départ, autoloads, touches)
├── export_presets.cfg       réglages de l'export web (jamais de mot de passe ici)
├── README.md                ce fichier
├── CLAUDE.md                consignes de travail et notes techniques pour Claude
├── .github/workflows/       version_web.yml : construit, vérifie et publie la version web
│
├── docs/                    PLAN (avancement), DESIGN (décisions de jeu), JOURNAL (notions
│                            apprises à chaque étape), PEAUFINAGE (sujets mis de côté)
│
├── niveaux/                 les lieux
│   ├── hub.tscn             le hub : la clairière, ses personnages, la statue, le panneau
│   ├── partie.tscn / .gd    une partie : enchaîne les 4 mondes et leurs salles
│   ├── bac_a_sable.tscn     la salle d'essai (pupitre : faire apparaître ennemis, objets...)
│   ├── hub/                 clairière construite en code, statue du héros, panneau des nouveautés
│   ├── salles/              plans de salle (salle_*.tscn) et arènes de boss (arene_*.tscn)
│   ├── commun/              caméra, carte de navigation, script des salles, coffres, fontaine,
│   │                        portail
│   └── ambiances/           particules d'ambiance : feuilles, neige, poussière, feux follets,
│                            braises
│
├── acteurs/                 tout ce qui vit et bouge dans le jeu
│   ├── joueur/              le héros : déplacement, combat (combos, spéciale), sort, roulade
│   ├── allies/              Buddy (l'allié) et ses pouvoirs d'évolution
│   ├── ennemis/             Ennemi et Boss (les bases ; boss.tscn est aussi le boss des Ruines),
│   │                        puis chaque ennemi : archer, élémentaires, loups, golem, esprit,
│   │                        corbeau, spectre, squelettes, nécromancien, molosse, pyromancien,
│   │                        squelette calciné... mini-boss (champion des Ruines, loup alpha,
│   │                        colosse d'os, titan de magma), boss (loup-garou, Vampire, Roi des
│   │                        cendres) et M le Maudit
│   ├── projectiles/         base des projectiles, projectile chercheur, pièges ; flèche,
│   │                        shurikens, kunais, boules de feu, orbes de sang...
│   ├── effets/              ce qui apparaît dans le monde : zones au sol, orbes d'eau, éclairs,
│   │   │                    tornade de feu, Typhon, nuage de Kirin, Supersub, Plasma, épée de
│   │   │                    Damoclès, ondes de choc, frappes au sol, météores et rochers,
│   │   │                    fissure, marée de lave, geysers, pièces d'or, gouttes d'Essence...
│   │   └── sorts/           effets visuels des sorts : impacts, souffles, auras
│   ├── pnj/                 les personnages : maître d'armes, Collectionneuse, Shopper,
│   │                        Voyageur D.D, Zango le Dozo, Frère de sang, Parieur, Loterie (et sa
│   │                        roue), Marché noir ; interaction (E ou B)
│   └── mannequin/           le mannequin d'entraînement
│
├── systemes/                les règles du jeu (des scripts, sans dessin)
│   ├── jeu.gd ...           les autoloads : Jeu (hub ↔ partie), Ecran (téléphone, tactile),
│   │                        Options (réglages), Ressenti (coups), Statistiques (fin de partie)
│   ├── combat/              armes, attaques, coups, spéciales, points de vie, zone d'attaque
│   ├── effets/              éléments, statuts (Statuts = la liste portée par chacun),
│   │                        réactions élémentaires
│   ├── sorts/               les sorts et leur catalogue
│   ├── objets/              objets et améliorations : un script par sorte d'effet
│   ├── progression/         expérience, bonus et catalogues, Essence et déblocages, exploits,
│   │                        notes des mises à jour, objets retirés (Voyageur)
│   ├── partie/              mondes, types de salle, événements de salle
│   ├── lexique/             le Lexique du menu Pause
│   ├── visuel/              style toon, modèles animés, décor des salles et plein air, lueurs,
│   │                        ambiances, coffres 3D, tenues, garde des matériaux (fluidité)
│   └── verification/        la vérification automatique lancée à chaque construction web
│
├── donnees/                 le contenu du jeu, en fichiers .tres
│   ├── lexique.tres         les fiches du Lexique
│   ├── mises_a_jour.tres    les notes du panneau des nouveautés
│   ├── armes/               catalogue, épée et jet ; leurs coups dans epee/ et jet/
│   ├── attaques/            attaques partagées : éclair, foudroiement, lames, rayon plasma...
│   ├── elements/            eau, feu, foudre, vent, givre, malédiction ; combinaisons :
│   │                        Vents ardents, Njord, Aquafulgur, Supersub, Plasma
│   ├── statuts/             brûlure, mouillé, gelure, étourdi, sonné, fureur, régénération...
│   ├── reactions/           réactions élémentaires (Tempête de fuego)
│   ├── bonus/               les cartes de montée de niveau et leur catalogue
│   ├── objets/              les objets (trésors, boutique)
│   ├── sorts/               les sorts et leurs niveaux 2 et 3
│   ├── allies/buddy/        les coups de Buddy
│   ├── collection/          le catalogue de la Collectionneuse (prix en Essence)
│   ├── exploits/            les exploits (compteurs permanents)
│   ├── mondes/              les 4 mondes : Ruines, Glacier, Crypte, Volcan
│   ├── salles/              les types de salle (combat, trésor, fontaine, Midas, Parieur,
│   │                        Loterie, Frère de sang...) ; un dossier par monde : glacier/,
│   │                        crypte/, volcan/
│   ├── evenements/          les événements de salle (Maison de monstres)
│   ├── decors/              le décor de chaque monde et du hub
│   ├── ambiances/           la lumière et la brume de chaque monde et du hub
│   ├── modeles/             les fiches des modèles 3D : héros, tenues, ennemis, PNJ, Buddy
│   └── tenues/              les tenues du héros (Sapologie) et leur catalogue
│
├── interface/               ce qui s'affiche à l'écran : HUD, cartes de choix, plaque du joueur,
│   │                        icône du sort, inventaire (menu Pause), tableau de fin, menus
│   │                        (maître d'armes, Collectionneuse, pupitre), boîte de dialogue,
│   │                        rideau (fondus), vignette, commandes tactiles, chiffres de dégâts,
│   │                        thème Grimoire
│   └── polices/             les polices du thème et des emojis (LISEZMOI : emojis disponibles)
│
├── modeles/                 les modèles 3D (.glb) et leurs textures (.png) ; LISEZMOI
│   ├── kaykit/              personnages KayKit (chevalier, barbare, mage, voleur, squelettes)
│   │   │                    et leurs textures repeintes (tenues, ennemis, PNJ)
│   │   ├── donjon/          kit de décor, coffres, palettes et lueurs des mondes
│   │   ├── cimetiere/       kit de décor (ruines, arbres, plein air)
│   │   └── volcan/          pièces du Volcan
│   ├── creatures/           loup, golems, marteau du Roi des cendres, oreilles de loup
│   └── tenues/              les ornements des tenues (couronne, cornes, auréole...)
│
└── outils/                  scripts Python lancés hors de Godot (absents du jeu exporté)
    ├── decor/               construire les kits de décor, les coffres et le Volcan
    ├── modeles/             préparer les créatures et le Volcan, les tenues, repeindre les textures
    ├── salles/              générer les plans de salle
    ├── polices/             préparer les polices du thème
    └── equilibrage/         estimer le niveau du joueur à la fin de chaque monde
```

## Technique

- Moteur : Godot 4.7, langage GDScript, moteur de rendu « Mobile », physique Jolt.
- Code commenté en français ; nos noms (variables, fonctions, fichiers) sont en français sans accents,
  ce qui permet de distinguer d'un coup d'œil notre code (français) de celui de Godot (anglais).
