# Journal de bord

Une entrée par étape : ce qu'on a fait, et les notions apprises.

---

## Étape 1 : Installation et création du projet

**Ce qu'on a fait**
- Créé le projet Godot (`project.godot`) avec le moteur de rendu « Mobile », adapté aux
  iPhone, iPad et téléphones Android (il marche aussi sur Mac et PC).
- Créé une salle de test : un sol, une lumière, un ciel, une caméra inclinée et un cube qui tourne.
- Écrit le premier script : `niveaux/cube_tournant.gd` (un cube qui tourne, retiré à l'étape 2).

**Notions apprises**
- **Projet** : un dossier qui contient un fichier `project.godot`. Tous les chemins du projet
  commencent par `res://` (« ressources »), qui désigne ce dossier.
- **Nœud** : la brique de base de Godot. Chaque nœud sait faire une chose
  (`Camera3D` filme, `DirectionalLight3D` éclaire, `MeshInstance3D` affiche une forme…).
- **Scène** : un arbre de nœuds enregistré dans un fichier `.tscn`. Une scène peut en contenir
  d'autres : plus tard, le joueur et les ennemis seront des scènes placées dans la salle.
- **Script** : un fichier `.gd` (GDScript) attaché à un nœud pour lui donner un comportement.
  `extends` indique le type de nœud qu'il complète.
- **`_process(delta)`** : fonction appelée à chaque image ; `delta` est le temps écoulé depuis
  l'image précédente. Multiplier un mouvement par `delta` le rend indépendant de la vitesse de l'ordinateur.
- **`@export`** : rend une variable réglable dans l'Inspecteur, sans toucher au code.
- **Git** : chaque étape qui marche est enregistrée dans un « commit ». On peut toujours revenir
  à une version précédente, donc on peut expérimenter sans peur.

---

## Étape 2 : Un personnage qui se déplace dans une salle

**Ce qu'on a fait**
- Le joueur (`acteurs/joueur/`) : une capsule bleue avec un « nez » jaune qui montre où elle regarde.
  Elle se déplace au clavier ou à la manette et pivote vers sa direction de marche.
- La salle de test : quatre murs et trois piliers, pour tester les collisions.
- Une caméra fixe qui suit le joueur en douceur (`niveaux/commun/camera_suiveuse.gd`).
- Les contrôles : ZQSD (ou WASD sur un clavier QWERTY), les flèches, le stick gauche et la croix d'une manette.

**Notions apprises**
- **`CharacterBody3D`** : un corps physique pour personnage. C'est notre code qui fixe sa vitesse
  (`velocity`), et `move_and_slide()` le déplace en glissant le long des murs.
- **`StaticBody3D` + `CollisionShape3D`** : un objet immobile et solide (mur, sol, pilier).
  La forme visible (`MeshInstance3D`) et la forme de collision sont deux nœuds séparés.
- **`_physics_process(delta)`** : comme `_process`, mais appelée au rythme régulier de la physique
  (60 fois par seconde). On y met les mouvements.
- **Carte des contrôles (Input Map)** : on donne un nom à une action (`deplacement_gauche`) et on y
  associe des touches et des boutons. Le code ne connaît que le nom de l'action, donc changer une touche
  ne demande pas de toucher au code.
- **Instancier une scène** : le joueur est une scène à part (`joueur.tscn`) placée dans la salle.
  On pourra le placer dans n'importe quelle salle.
- **`lerp`** (interpolation) : avancer d'une fraction du chemin restant, pour un mouvement doux
  (caméra qui suit, personnage qui pivote).
- **Interpolation physique** (réglage du projet) : Godot lisse l'affichage entre deux pas de physique,
  ce qui évite les saccades sur les écrans rapides (120 ou 144 Hz).
