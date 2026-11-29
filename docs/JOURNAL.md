# Journal de bord

Une entrée par étape : ce qu'on a fait, et les notions apprises.

---

## Étape 1 : Installation et création du projet

**Ce qu'on a fait**
- Créé le projet Godot (`project.godot`) avec le moteur de rendu « Mobile », adapté aux
  iPhone, iPad et téléphones Android (il marche aussi sur Mac et PC).
- Créé une salle de test : un sol, une lumière, un ciel, une caméra inclinée et un cube qui tourne.
- Écrit le premier script : `niveaux/cube_tournant.gd`.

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
