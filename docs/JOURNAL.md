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

---

## Étape 3 : L'épée et un ennemi

**Ce qu'on a fait**
- Le socle du combat (`systemes/combat/`) : une **attaque** (`attaque.gd`), une **arme** et son set
  d'attaques (`arme.gd`), le **coup** envoyé à une cible touchée (`coup.gd`), des **points de vie**
  (`points_de_vie.gd`) et l'affichage au sol de la zone touchée (`visuel_arc.gd`).
- L'épée (`donnees/armes/epee.tres`) : combo de 3 coups, attaque chargée, attaque spéciale.
- Le combat du joueur (`acteurs/joueur/combat_joueur.gd`).
- Un ennemi (`acteurs/ennemis/`) qui poursuit, prévient, frappe, et peut mourir.
- Un mannequin d'entraînement (`acteurs/mannequin/`) qui affiche le total des dégâts d'une série.
- Des chiffres de dégâts qui s'envolent (`interface/chiffre_degats.gd`).

**Notions apprises**
- **Ressource personnalisée** (`extends Resource` + `class_name`) : on invente notre propre type de
  données (Attaque, Arme), qu'on enregistre dans un fichier `.tres` et qu'on règle dans l'Inspecteur.
- **`class_name`** : donne un nom à un script pour que les autres puissent l'utiliser comme un type.
- **Machine à états** (`enum` + `match`) : un personnage est toujours dans un seul état
  (préparation, coup actif, récupération…), et des règles disent quand passer au suivant.
- **Composant** : un nœud réutilisable qui ajoute une capacité (`PointsDeVie` sert au joueur ET aux ennemis).
- **Signal** : un nœud annonce un évènement (« mort ») et d'autres s'y branchent avec `connect()`,
  sans que l'émetteur ait besoin de les connaître.
- **Groupes** : une étiquette posée sur des nœuds (« ennemis », « joueur ») pour les retrouver tous
  d'un coup avec `get_tree().get_nodes_in_group()`.
- **Tween** : faire varier une propriété en douceur dans le temps (le chiffre qui monte et s'efface).
- **Fonction `static`** : une fonction qu'on appelle sur la classe elle-même (`ChiffreDegats.afficher(...)`).
- **Lisibilité du combat** : chaque attaque a une préparation (on la voit venir), un moment actif
  (elle touche) et une récupération (on est vulnérable). C'est ce rythme qui rend un combat juste.
