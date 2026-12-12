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

---

## Étape 4 : Vie, mort, hub et roulade

**Ce qu'on a fait**
- Un **hub** de départ (`niveaux/hub.tscn`) : le jeu démarre ici, avec le mannequin et un portail.
- Des **portails** (`niveaux/commun/portail.tscn`) : vers la partie, ou retour au hub.
- La salle de combat allume son portail de sortie quand tous les ennemis sont vaincus (`niveaux/commun/salle.gd`).
- Un **HUD** (`interface/hud.tscn`) : barre de vie, aide des commandes, écran « Tu es mort ».
- La **mort** du joueur : il s'effondre, les ennemis arrêtent de le viser, l'écran de mort apparaît.
- La **roulade** (`acteurs/joueur/roulade.gd`) : esquive avec invulnérabilité et temps de recharge.
- Le chef d'orchestre **`Jeu`** (`systemes/jeu.gd`) qui fait passer d'une scène à l'autre.

**Notions apprises**
- **Autoload** : un script chargé automatiquement au lancement, qui existe en permanence et
  qu'on appelle de partout par son nom (`Jeu.aller_au_hub()`). Réglage : Projet > Paramètres du projet > Globals.
- **Changer de scène** : `get_tree().change_scene_to_file(...)` remplace toute la scène actuelle.
- **Scène principale** : celle qui se lance avec F5 (Projet > Paramètres du projet > Application > Exécuter).
- **`Area3D`** : une zone qui détecte ce qui entre (signal `body_entered`), sans bloquer le passage.
- **Interface (Control)** : `ProgressBar` (barre), `Label` (texte), `Button` (bouton) ; les
  conteneurs (`CenterContainer`, `VBoxContainer`) rangent automatiquement leurs enfants.
- **Ancres** : elles accrochent un élément d'interface à un bord de l'écran (la barre en haut à gauche,
  l'aide en bas à gauche), quelle que soit la taille de l'écran.
- **Pause** : `get_tree().paused = true` arrête tout, sauf les nœuds réglés sur « Process > Mode : Always »
  (ici le HUD, pour que le bouton marche).
- **`await`** : attendre un évènement (la fin d'un minuteur) avant de continuer la fonction.
- **Focus** : l'élément d'interface qui reçoit le clavier ou la manette (Entrée / A valide le bouton).
- **Frames d'invulnérabilité** : pendant une esquive, les coups ne comptent pas. C'est un grand
  classique des jeux d'action, qui récompense le bon timing.

---

## Étape 5 : Éléments, expérience et bonus de niveau

**Ce qu'on a fait**
- Le socle des effets (`systemes/effets/`) : un **élément** pose un **statut** ; le composant
  **Statuts** les gère sur chaque ennemi (durée, dégâts dans le temps, cumuls, immobilisation).
- Deux éléments en données : le **feu** (brûlure) et la **foudre** (charges, étourdi à 5).
- L'**expérience** et les **niveaux** du joueur (`systemes/progression/experience.gd`).
- Les **bonus** : à chaque niveau, choisir 1 bonus parmi 3 pour imprégner une partie de l'arme.
- Le HUD affiche la jauge d'expérience et les éléments de l'arme.
- La salle de combat envoie les ennemis par **vagues**.

**Notions apprises**
- **Héritage** : `BonusElement extends Bonus`. La classe « fille » reprend tout ce qu'a la classe
  « mère » (nom, description, couleur) et remplace la fonction `appliquer()` par la sienne.
  Demain, `BonusSoin extends Bonus` pourra s'ajouter sans toucher au reste.
- **Données qui pointent vers d'autres données** : le bonus « Combo de foudre » pointe vers
  l'élément Foudre, qui pointe vers le statut « charge de foudre », qui pointe vers « Étourdi ».
  Changer la durée de l'étourdissement = modifier un seul fichier.
- **Dictionnaire** (`Dictionary`) : une liste rangée par « clé » (`{ tag -> statut actif }`).
- **Classe interne** : une petite classe déclarée dans un script (`StatutActif` dans `statuts.gd`).
- **Copier une ressource** : chaque joueur travaille sur une copie de l'épée (`arme.copier()`),
  sinon les bonus modifieraient le fichier d'origine pour toutes les parties suivantes.
- **Instancier par le code** : `scene_ennemi.instantiate()` fabrique un ennemi, `add_child()`
  le place dans la salle. Les `Marker3D` servent de repères invisibles.
- **`bind()`** : attacher une valeur à une fonction appelée plus tard (chaque carte sait quel
  bonus elle représente).
- **`set_deferred()`** : changer une valeur à la fin de l'image en cours, au bon moment.

---

## Étape 6 (jalon 2) : La boucle roguelike

**Ce qu'on a fait**
- Une scène **Partie** (`niveaux/partie.tscn`) qui garde le joueur, la caméra et le HUD, et change
  seulement le décor d'une salle à l'autre (`niveaux/partie.gd`).
- 5 **plans de salle** (`niveaux/salles/`) : 3 arènes, une salle de fontaine, l'arène du mini-boss.
- Des **types de salle** en données (`donnees/salles/`) : combat, combat difficile, fontaine, mini-boss.
- **2 portes au choix** après chaque salle, une **fontaine de soin**, un **mini-boss** et un écran de victoire.

**Notions apprises**
- **Garder ce qui doit durer, remplacer le reste** : au lieu de changer de scène à chaque salle (ce qui
  recréerait le joueur à zéro), la partie retire l'ancienne salle (`remove_child` + `queue_free`) et
  ajoute la nouvelle. Le joueur, lui, ne bouge pas de l'arbre de la scène.
- **Héritage de script et `super()`** : `Boss extends Ennemi` reprend tout le comportement de l'ennemi.
  Il remplace seulement `_choisir_attaque()`, et dans son `_physics_process()` il appelle `super(delta)`
  pour exécuter aussi la version de l'ennemi.
- **Fonction « à remplacer »** : l'ennemi de base prévoit `_choisir_attaque()` exprès pour que des
  ennemis plus complexes puissent changer ce choix sans réécrire le reste.
- **Hasard pondéré** : `RandomNumberGenerator.rand_weighted()` tire plus souvent ce qui a un poids élevé.
- **Repères (`Marker3D`)** : les plans de salle indiquent où arrive le joueur, où apparaissent les
  ennemis et où s'ouvrent les portes. Le code lit ces repères au lieu de coordonnées écrites en dur.
- **Exporter un nœud** (`@export var joueur: Joueur`) : on relie les nœuds entre eux dans l'Inspecteur.

---

## Étape 7 : Le tableau de statistiques

**Ce qu'on a fait**
- Un second autoload, **`Statistiques`** (`systemes/statistiques.gd`), qui compte tout pendant la partie.
- Les scripts du jeu lui signalent les évènements (coup porté, dégâts subis, brûlure, étourdissement…).
- Un écran de fin unique (mort ou victoire) qui affiche le tableau en deux colonnes.

**Notions apprises**
- **Collecter des informations venues de partout** : au lieu que chaque script garde ses propres
  compteurs, ils appellent tous `Statistiques.noter_...()`. Un seul endroit sait tout, facile à afficher.
- **Paramètre avec valeur par défaut** : `soigner(montant, depuis_fontaine = false)`. Si on ne précise
  rien, c'est `false` ; la fontaine, elle, passe `true`.
- **Construire une interface par le code** : `Label.new()`, `HBoxContainer.new()`, `add_child()`.
  Pratique quand le nombre de lignes change d'une partie à l'autre (éléments, bonus).
- **Formater des nombres** : `"%.1f s"` (un chiffre après la virgule), `"%02d"` (toujours 2 chiffres : 05).

---

## Étape 8 (jalon 3) : L'archer, les élémentaires et le vent

**Ce qu'on a fait**
- L'**archer** (`acteurs/ennemis/archer.gd`) et son **projectile** (`acteurs/projectiles/`).
- L'**élémentaire** (`elementaire.gd`) et ses deux variantes, feu et foudre.
- Le **vent** : un élément sans statut, qui ajoute du recul ; 3 nouveaux bonus (9 au total).
- Les **immunités** des ennemis, et des **statuts sur le joueur**.
- Les types de salle tirent leurs ennemis dans une **liste**.

**Notions apprises**
- **Scène héritée** : `elementaire_feu.tscn` reprend toute la scène `elementaire.tscn` et ne change
  qu'un réglage (l'élément). Créer un élémentaire de vent = un petit fichier de plus.
- **Fonctions « crochets »** : l'ennemi de base prévoit des fonctions faites pour être remplacées
  (`_poursuivre`, `_choisir_attaque`, `_debut_attaque_active`, `_toucher_les_cibles`). L'archer remplace
  celles qui le rendent différent ; tout le reste (statuts, mort, expérience…) est hérité.
- **Projectile** : une `Area3D` qu'on déplace soi-même à chaque pas de physique, et qui réagit à ce
  qu'elle rencontre (`body_entered`).
- **Tirage pondéré par répétition** : dans la liste des ennemis d'une salle, un ennemi présent 3 fois
  sort 3 fois plus souvent qu'un ennemi présent 1 fois.

---

## Étape 9 (jalon 3) : La maîtrise des armes et le maître d'armes

**Ce qu'on a fait**
- L'autoload **`Progression`** (`systemes/progression/progression.gd`) : utilisations de chaque arme,
  coups débloqués, combo choisi, le tout **sauvegardé** sur l'appareil.
- Les coups de l'épée en fichiers séparés (`donnees/armes/epee/`), et la liste des coups déblocables
  dans `epee.tres` (`CoupDeblocable` : un coup + le nombre d'utilisations nécessaires).
- Le **maître d'armes** (`acteurs/pnj/`) et son menu (`interface/menu_armes.tscn`).
- Une annonce à l'écran quand un coup se débloque, et une section « Arme » dans le tableau de fin.

**Notions apprises**
- **Sauvegarder** : `ConfigFile` écrit un petit fichier texte rangé en sections. `user://` est un
  dossier réservé au jeu sur l'appareil (il existe sur PC, Mac, iPhone et Android).
- **Progression permanente ou temporaire** : le niveau et les bonus repartent à zéro à chaque partie
  (dans le joueur), la maîtrise des armes est gardée (dans l'autoload `Progression` et la sauvegarde).
- **Identifier une donnée** : chaque coup est un fichier ; son chemin (`res://donnees/armes/epee/fente.tres`)
  sert d'identifiant dans la sauvegarde.
- **Interagir avec un PNJ** : une `Area3D` détecte le joueur à côté, une action « interagir » ouvre le menu.
- **Menus construits par le code** : on reconstruit les boutons après chaque changement, avec
  `call_deferred` pour ne pas supprimer un bouton pendant qu'il signale un clic.

---

## Étape 10 (jalon 3) : Sorts, objets, or, trésors et Shopper

**Ce qu'on a fait**
- Les **sorts** (`systemes/sorts/`, `donnees/sorts/`) et le **lanceur de sort** du joueur.
- Les **objets** (`systemes/objets/`, `donnees/objets/`) : 5 types d'objets, 7 objets.
- L'**or** lâché par les ennemis (`acteurs/effets/piece_or.gd`), le **Shopper**, la **salle au trésor**
  et son **coffre**.
- Un **point d'interaction** réutilisable (`acteurs/pnj/interaction.tscn`).
- L'onglet **Sorts** du maître d'armes, et le choix du sort de départ.

**Notions apprises**
- **Réutiliser plutôt que réécrire** : un sort est une `Attaque` (déjà capable de toucher en zone ou
  de tirer un projectile) + une recharge. La Bourrasque, c'est un coup d'épée géant avec du vent.
- **Les crochets des objets** : la classe `Objet` prévoit des moments (`modifier_coup`,
  `quand_ennemi_vaincu`, `pendant_roulade`...). Le joueur prévient tous ses objets à ces moments ;
  chaque objet ne réagit qu'à ceux qui le concernent. Un nouvel effet = une petite classe fille.
- **Une fonction qui sert à plusieurs écrans** : l'écran de choix du HUD sert aux niveaux, aux
  trésors et à la boutique, avec une variable « mode » (`enum ModeChoix`) pour les différences.
- **Fonction « anonyme » (lambda)** : `func() -> void: action.call_deferred()` est une petite fonction
  sans nom, écrite directement là où on en a besoin.

---

## Étape 11 (jalon 3) : La salle d'essai

**Ce qu'on a fait**
- Une **salle d'essai** (`niveaux/bac_a_sable.tscn`) reliée au hub, avec trois mannequins.
- Un **pupitre** et son menu d'outils (`interface/menu_outils.gd`) : ennemis, bonus, sorts, objets,
  soin, invincibilité, niveau, or, réinitialisation.

**Notions apprises**
- **Construire un menu à partir des données** : le pupitre lit les catalogues (ennemis, bonus,
  trésors). Un nouvel ennemi, sort ou objet ajouté à ces listes apparaît tout seul dans le menu.
- **Connexion de signal dans une scène** : `[connection signal="interagi" from="Pupitre/Interaction"
  to="MenuOutils" method="ouvrir"]` relie deux nœuds sans écrire de code (onglet Nœud > Signaux).
- **Recharger une scène** : `get_tree().reload_current_scene()` remet tout à zéro.

---

## Étape 12 (jalon 4) : La version web automatique

**Ce qu'on a fait**
- Un **préréglage d'export « Web »** (`export_presets.cfg`).
- Un **workflow GitHub Actions** (`.github/workflows/version_web.yml`) qui exporte le jeu et le publie
  sur **GitHub Pages** à chaque mise à jour.
- La version web utilise le moteur de rendu « Compatibility » (réglage `rendering_method.web`).

**Notions apprises**
- **Exporter** : transformer le projet Godot en jeu autonome (ici une page web : `index.html`,
  `index.wasm`, `index.pck`…). Les « modèles d'export » sont les moteurs déjà compilés pour chaque plateforme.
- **Intégration continue (CI)** : GitHub peut exécuter des tâches automatiquement à chaque envoi de code,
  sur ses propres machines. Ici : lancer Godot sans écran (`--headless`), exporter, publier.
- **Réglage par plateforme** : `renderer/rendering_method.web` ne s'applique qu'à la version web
  (les navigateurs ne savent faire que le rendu « Compatibility »).
- **Pourquoi pas d'application iPhone ?** Construire une application iOS exige un Mac (Xcode).
  La version web permet de tester le tactile sur l'iPhone en attendant.

---

## Étape 13 (jalon 4) : Les commandes tactiles et l'écran vertical

**Ce qu'on a fait**
- Des **commandes tactiles** (`interface/commandes_tactiles.gd`, dans le HUD) :
  - un joystick flottant ;
  - les boutons Attaque, Spéciale, Roulade, Sort et Interagir ;
  - un bouton Pause.
- Un autoload **Ecran** (`systemes/ecran.gd`) qui détecte :
  - le mode tactile ;
  - l'orientation (portrait ou paysage) ;
  - et règle la taille de l'interface.
- L'interface s'adapte aux écrans étroits :
  - vie, expérience et or agrandis ;
  - cartes de bonus et tableau de fin empilés ;
  - menus moins larges et qui défilent ;
  - caméra « portrait ».
- Un **menu Pause** avec une première option, l'**aide à la visée**, sauvegardée par l'autoload
  **Options** (`systemes/options.gd`, fichier `user://options.cfg`).

**Notions apprises**
- **Toucher l'écran** : chaque doigt envoie `InputEventScreenTouch` (posé, levé) et
  `InputEventScreenDrag` (il glisse). Chaque doigt a un numéro (`index`) : on sait ainsi quel doigt
  tient le joystick et quel doigt appuie sur un bouton, même avec deux doigts à la fois.
- **Appuyer sur une action par le code** : `Input.action_press("attaque")` fait comme si on appuyait
  sur la touche. Le reste du jeu (combat, roulade…) ne voit aucune différence avec le clavier.
  `Input.action_press("deplacement_droite", 0.5)` : un appui « à moitié », pour marcher doucement.
- **Faux clics** : Godot transforme chaque toucher en clic de souris (pour les boutons des menus).
  Ils viennent de l'« appareil » n° -1 ; dans la liste des actions (Input Map), les clics de souris
  sont réglés sur l'appareil 0 (la vraie souris) pour que toucher l'écran ne fasse pas attaquer.
- **Dessiner soi-même** : `_draw()` avec `draw_circle()`, `draw_arc()`, `draw_string()`,
  `draw_colored_polygon()` (le « camembert » de recharge du sort). `queue_redraw()` redessine.
- **Taille de l'interface** : `content_scale_size` est la taille d'écran que « voit » l'interface ;
  Godot agrandit le tout pour remplir la vraie fenêtre. Plus elle est petite, plus tout paraît grand.
- **Ancres et décalages** (`set_anchor_and_offset`) : placer un élément par rapport aux bords de l'écran,
  quelle que soit sa taille.
- **Conteneurs qui s'adaptent** : un `BoxContainer` peut passer de « en ligne » à « en colonne »
  (`vertical = true`) ; un `ScrollContainer` fait défiler ce qui est trop grand.
- **Caméra** : `keep_aspect` choisit si l'angle de vue (`fov`) règle la hauteur ou la largeur de l'image.

---

## Étape 13 bis : Retours du premier test sur iPhone

**Ce qu'on a fait**
- Les cartes de choix affichent leur **catégorie** (SORT, OBJET, ÉLÉMENT).
- Correction : le personnage pouvait **partir tout seul dans une direction** après un portail.
- En changeant de salle, une roulade ou une attaque commencée avant la porte s'arrête net.

**Notions apprises**
- **`_exit_tree()`** : appelée quand un nœud quitte le jeu (par exemple quand on change de scène).
  Les appuis faits par le code avec `Input.action_press()` ne s'effacent pas tout seuls : les commandes
  tactiles les relâchent donc en partant. Sinon, la direction tenue en franchissant un portail restait
  « appuyée » dans la scène suivante.
- **Remplacer une fonction dans une classe fille** : `Bonus.categorie()` renvoie « Bonus » ;
  `BonusSort`, `Objet` et `BonusElement` la remplacent par « Sort », « Objet », « Élément ».
  Le HUD appelle `bonus.categorie()` sans savoir de quelle sorte de bonus il s'agit.

---

## Étape 14 (jalon 3) : La deuxième arme, l'arme de jet

**Ce qu'on a fait**
- L'**arme de jet** (`donnees/armes/jet.tres`), une arme à distance :
  - combo : 2 shurikens, 3 kunai, puis un shuriken géant qui traverse les ennemis ;
  - attaque chargée : un kunai explosif ;
  - attaque spéciale : un piège à kunai posé au sol ;
  - 4 coups à débloquer.
- Le **choix de l'arme** chez le maître d'armes (« Partir avec : … »), sauvegardé.
- Des attaques plus riches, sans code propre à l'arme de jet :
  - plusieurs projectiles en éventail ;
  - projectiles qui traversent les cibles ;
  - objet posé au sol.
  Une prochaine arme pourra s'en servir avec de simples fichiers de données.

**Notions apprises**
- **Hériter d'une classe et remplacer ses fonctions** : `Piege extends Projectile`. Le piège reprend
  tout du projectile (explosion, fabrication des coups) et remplace seulement `_physics_process()`
  (il ne vole pas) et `_quand_un_corps_entre()` (il ignore les murs). `super()` appelle la version
  de la classe mère.
- **Callable et bind()** : une fonction rangée dans une variable (`quand_cible_touchee`), que le
  projectile appelle quand il touche. `bind(lancer)` y attache une information en plus.
- **Un dictionnaire partagé** : les projectiles d'un même lancer partagent le même `{"compte": false}` ;
  le premier qui touche le passe à `true`, et l'arme ne compte qu'une utilisation.
- **Groupes et call_group()** : `get_tree().call_group("pieges", "queue_free")` retire d'un coup
  tous les pièges en changeant de salle.
- **Tourner un vecteur** : `rotated(Vector3.UP, angle)` donne les directions de l'éventail.

---

## Étape 15 (jalon 5) : L'Essence et la Collectionneuse

**Ce qu'on a fait**
- **L'Essence**, une monnaie permanente :
  - lâchée par les ennemis en partie ;
  - gardée même en mourant ;
  - une prime de 25 en cas de victoire.
- **La Collectionneuse**, nouveau personnage du hub : on y débloque l'arme de jet, la Bourrasque et les 7 objets.
- Au départ : l'épée, la Boule de feu, aucun objet. Ce qui n'est pas débloqué n'apparaît plus en partie.

**Notions apprises**
- **Une liste de données qui décide de tout** : `donnees/collection/catalogue.tres` liste ce qu'on
  peut débloquer et son prix (une ressource `Deblocage` par ligne). Ce qui n'y est pas est gratuit.
  Ajouter quelque chose à débloquer = une ligne de plus, sans toucher au code.
- **Filtrer au bon endroit** : tous les tirages (coffres, Shopper) passent par `CatalogueBonus.tirer()`.
  On y a ajouté une seule condition (« est-ce débloqué ? »), et tout le jeu en tient compte.
- **Encore l'héritage** : `GoutteEssence extends PieceOr`. La goutte vole comme une pièce ; elle
  remplace seulement `fabriquer_forme()` (une boule bleue) et `encaisser()` (de l'Essence au lieu de l'or).
- **Lire une propriété par son nom** : `contenu.get("nom")` marche pour une arme, un sort ou un objet,
  sans savoir lequel des trois on a.
- **`is`** : `contenu is Arme` vérifie de quelle sorte est une ressource (pour la ranger dans la bonne section).

---

## Étape 16 (jalon 5) : Nouveaux objets, mini-boss énervé, emojis

**Ce qu'on a fait**
- Deux objets :
  - 🦠 **Braise contagieuse** : un ennemi qui meurt passe ses brûlures au plus proche ;
  - ⚡ **Arc électrique** : toucher un ennemi chargé de foudre blesse son voisin, 1 dégât par charge.
  Les deux sont à débloquer chez la Collectionneuse.
- Le **mini-boss s'énerve** à la moitié de sa vie :
  - il devient rouge et plus rapide ;
  - il gagne une **onde de choc** et une **invocation** de 2 créatures.
- Des **emojis** comme images des sorts et des objets, avec une police d'emojis embarquée (pour la version web).

**Notions apprises**
- **Un nouveau « crochet »** : `quand_coup_porte()`. L'ennemi touché prévient le joueur, qui prévient
  ses objets. Un objet n'a qu'à remplacer ce crochet pour réagir à chaque coup.
- **L'ordre compte** : l'ennemi qui meurt prévient maintenant les objets *avant* d'effacer ses statuts,
  sinon la Braise contagieuse n'aurait plus rien à transmettre.
- **Éviter les réactions en chaîne infinies** : l'arc électrique fait des dégâts « de statut »
  (`subir_degats_statut`), qui ne redéclenchent pas les objets.
- **Copier avant de modifier** : le mini-boss énervé accélère des *copies* de ses attaques
  (`Attaque.copier()`), pour ne pas changer les fichiers de données.
- **Compter avec un groupe** : les créatures invoquées sont dans le groupe « invocations ». Un nœud qui
  disparaît quitte ses groupes tout seul : le compte est toujours juste.
- **Police de secours** : quand la police n'a pas un caractère (un emoji), Godot le cherche dans ses
  polices de secours (`fallbacks`). Dans un navigateur, Godot n'a pas accès aux emojis du système :
  on embarque donc une petite police d'emojis.

---

## Étape 16 bis : La recharge de l'attaque spéciale sur le bouton tactile

**Ce qu'on a fait**
- Comme pour le sort, le bouton « Spéciale » montre sa recharge : une part sombre qui diminue, et
  les secondes restantes au milieu (le sort affiche aussi ses secondes).

**Notions apprises**
- **Une fonction pour deux usages** : `_dessiner_recharge(bouton, reste, secondes)` dessine la recharge
  de n'importe quel bouton ; on l'appelle pour la Spéciale et pour le Sort.
- **Arrondir** : `ceili(3.4)` donne 4 (arrondi au-dessus), pour afficher « 4 » tant qu'il reste plus de 3 s.

---

## Étape 17 (jalon 5) : Vendre une amélioration de niveau

**Ce qu'on a fait**
- À la montée de niveau, un bouton « Prendre de l'or à la place (+X or) » : on renonce au bonus et on
  gagne 10 or × le niveau atteint.

**Notions apprises**
- **Ajouter une possibilité sans tout refaire** : un bouton de plus dans la scène (`BoutonVendre`),
  affiché seulement dans le mode « niveau » de l'écran de choix (`visible = mode == ModeChoix.NIVEAU`),
  et une petite fonction qui donne l'or puis ferme l'écran comme après un choix.

---

## Étape 17 bis : L'estoc coupe le combo de l'épée

**Ce qu'on a fait**
- L'attaque spéciale de l'épée (l'estoc) peut maintenant partir pendant ou juste après un coup du combo,
  sans attendre la fin du combo. Réglage par arme : `speciale_coupe_combo` (coché pour l'épée).

**Notions apprises**
- **Mémoriser un appui (« tampon »)** : un appui sur « Spéciale » pendant que le coup frappe est
  retenu (`demande_speciale`), puis exécuté dès que c'est permis (au début de la récupération du coup).
  Le jeu paraît plus réactif, sans couper un coup au milieu.
- **Une règle dans les données** : l'arme dit si sa spéciale peut couper le combo ; le code de combat
  est le même pour toutes les armes.

---

## Étape 17 ter : La brûlure se cumule

**Ce qu'on a fait**
- La brûlure se cumule jusqu'à **10 cumuls**, et ses dégâts sont multipliés par le nombre de cumuls
  (5 dégâts par seconde par cumul).

**Notions apprises**
- **Changer une règle par les données** : deux réglages dans `donnees/statuts/brulure.tres`
  (`cumuls_max = 10`, `degats_par_cumul = true`) ; le code ne fait que multiplier les dégâts par les
  cumuls quand la case est cochée. Un futur statut (poison...) pourra faire pareil.
- **Une exception bien placée** : la résistance du mini-boss (« il faut 4 fois plus de cumuls ») ne vaut
  que pour les statuts qui en déclenchent un autre (foudre → étourdi), sinon il aurait pu cumuler
  40 brûlures.

---

## Étape 18 (jalon 5) : Plume du vent et sort Surcharge

**Ce qu'on a fait**
- 🪶 **Plume du vent** (objet) : une roulade de plus d'affilée. Au tactile, de petits ronds sous le
  bouton Roulade montrent les roulades disponibles.
- 🌩 **Surcharge** (sort de foudre) : +30 % de vitesse de déplacement et d'attaque pendant 10 s,
  recharge 20 s.
- Les deux sont à débloquer chez la Collectionneuse.

**Notions apprises**
- **Des « charges »** : au lieu d'un simple temps d'attente, la roulade a un nombre de charges.
  Chaque roulade en utilise une, et elles reviennent une par une. Un objet n'a qu'à augmenter
  `charges_max`.
- **Un sort qui agit sur soi** : le sort pose un **statut** sur le joueur (comme la brûlure sur un
  ennemi), mais un statut « positif » : sa vitesse est multipliée par 1,3 au lieu d'être réduite.
  Le système de statuts (durée, texte au-dessus de la tête, couleur) sert donc aussi aux bonus.
- **Accélérer le temps d'une action** : les coups vont plus vite en faisant avancer leur chronomètre
  plus vite (`temps_dans_etat += delta × vitesse d'attaque`).

---

## Étape 19 (jalon 5) : La Sangsue

**Ce qu'on a fait**
- 🩸 **Sangsue** (objet, à débloquer chez la Collectionneuse) : chaque malus posé sur un ennemi
  (brûlure, charge de foudre, étourdissement) rend 1 PV.

**Notions apprises**
- **Prévenir au bon endroit** : tous les statuts passent par `Statuts.appliquer()`. C'est donc là
  qu'on prévient les objets du joueur (nouveau crochet `quand_statut_pose`), quelle que soit l'origine
  du malus (coup d'épée, projectile, sort, traînée de feu, braise contagieuse...).
- **`is_instance_valid()`** : vérifie qu'un nœud existe encore avant de s'en servir (le joueur qui a
  posé le statut a pu disparaître entre-temps).

---

## Étape 20 (jalon 5) : Deux mondes, les Ruines et le Glacier

**Ce qu'on a fait**
- Une partie traverse maintenant **deux mondes** : les Ruines (6 salles et le mini-boss), puis le
  **Glacier** (une fontaine, 6 salles et son boss). Le mini-boss vaincu, un portail mène au Glacier.
- Le Glacier a son décor : sol et murs de glace, ciel froid, lumière bleutée.

**Notions apprises**
- **Une ressource qui décrit un monde** (`Monde`) : ses types de salle, son boss, ses couleurs.
  La partie lit ces données ; un 3e monde = un nouveau fichier `.tres` dans `donnees/mondes/`.
- **Réutiliser les plans de salle** : le Glacier utilise les mêmes plans que les Ruines, mais remplace
  leurs matériaux (`material_override`) sur les nœuds Sol, Murs et Obstacles.
- **`find_children()`** : trouver tous les nœuds d'un type sous un nœud (ici, toutes les formes).
- **Changer l'ambiance** : on remplace l'`Environment` du `WorldEnvironment` (le ciel, la lumière
  ambiante) et la couleur du soleil.

---

## Étape 21 (jalon 5) : L'élément Eau

**Ce qu'on a fait**
- L'élément **Eau** et ses 3 bonus de niveau :
  - un coup d'eau rend l'ennemi **Mouillé** (5 cumuls au plus) ;
  - à 5 cumuls, ou à sa mort, il lâche une **goutte par cumul**, qui fonce sur les ennemis proches ;
  - tous les 5 coups d'eau, une **orbe d'eau** apparaît : elle soigne le joueur qui la ramasse, ou
    blesse l'ennemi qui la touche.
- Le sort 💧 **Torrent** (jet d'eau), à débloquer chez la Collectionneuse.

**Notions apprises**
- **Un projectile qui suit sa cible** (`ProjectileChercheur extends Projectile`) : à chaque instant,
  il recalcule sa direction vers la cible (`direction_to`).
- **Trier une liste** avec sa propre règle : `sort_custom()` (les ennemis du plus proche au plus loin).
- **Des données qui décrivent un comportement** : « éclater » est un réglage du statut (scène des
  gouttes, leurs dégâts, le délai) ; « faire des orbes » est un réglage de l'élément. Un futur élément
  pourra les réutiliser sans nouveau code.

---

## Étape 22 (jalon 5) : Les ennemis du Glacier

**Ce qu'on a fait**
- Trois ennemis :
  - le **loup des glaces**, rapide, qui bondit ;
  - le **golem de glace**, lent et solide, qui frappe le sol ;
  - l'**esprit du blizzard**, qui tire des éclats de glace.
- Le **givre**, un élément des ennemis : il pose la **Gelure** sur le joueur (ralenti).
- Ils peuplent les salles du Glacier et sont dans le pupitre de la salle d'essai.

**Notions apprises**
- **Les scènes héritées** : le loup et le golem sont des « copies modifiables » de l'ennemi de base
  (`instance=ExtResource(...)`) ; l'esprit, de l'archer. On ne réécrit que ce qui change : la vitesse,
  l'attaque, la couleur, la forme du corps, les points de vie. Le comportement vient du script parent.
- **Réutiliser les systèmes** : le bond du loup est une attaque avec « avancée » (comme la charge du
  mini-boss) ; la Gelure est un statut qui ralentit (comme ceux du joueur), posé par un élément.

---

## Étape 23 (jalon 5) : Le loup-garou, boss du Glacier

**Ce qu'on a fait**
- Le **loup-garou** : morsure en rectangle, souffle de givre, appel de la meute (2 loups des glaces).
- Les attaques peuvent maintenant toucher une zone **en rectangle** (et l'afficher au sol).

**Notions apprises**
- **Produit scalaire** (`dot`) : pour savoir si une cible est dans le rectangle, on mesure de combien
  elle est « devant » le loup-garou (`vers_cible.dot(devant)`) et « sur le côté »
  (`vers_cible.dot(droite)`). C'est un outil de base des jeux 3D.
- **Hériter d'une scène qui hérite déjà** : le loup-garou reprend le mini-boss (lui-même un ennemi) ;
  seules ses attaques, ses chiffres et son apparence changent.

---

## Étape 24 (jalon 5) : Glacier plus lisible et améliorations de niveau

**Ce qu'on a fait**
- Le Glacier, trop blanc, a de nouvelles couleurs :
  - sol gris-bleu, murs bleu sombre, piliers de glace pâle ;
  - des monstres bien visibles : loup gris clair, golem cyan, esprit mauve.
- Deux **améliorations** sur les cartes de niveau, proposées seulement si on a l'élément :
  - 🌊 **Ressac** (eau) : l'attaque chargée laisse une orbe d'eau par ennemi touché ;
  - ✨ **Pas de l'éclair** (foudre) : roulade 30 % plus rapide, et une charge de foudre sur l'ennemi
    le plus proche à chaque roulade.

**Notions apprises**
- **Le contraste** : pour bien voir un personnage, sa couleur doit trancher avec le sol (clair sur
  sombre, ou saturé sur terne). Un décor tout clair « mange » les monstres clairs.
- **Une condition pour proposer un bonus** : `est_disponible()` d'une amélioration vérifie que
  l'élément demandé est déjà sur l'arme.
- **Étiqueter un coup** : `coup.partie` dit s'il vient du combo, de l'attaque chargée ou de la
  spéciale ; un objet peut alors ne réagir qu'à l'attaque chargée.

---

## Étape 25 (jalon 5) : Le Sablier ensorcelé

**Ce qu'on a fait**
- ⌛ **Sablier ensorcelé** (objet, à débloquer chez la Collectionneuse) : les malus que le joueur pose
  sur les ennemis durent deux fois plus longtemps.

**Notions apprises**
- **Un seul endroit pour une règle commune** : toutes les durées de statuts sont calculées dans
  `Statuts.appliquer()`. On y multiplie la durée par `facteur_duree_statuts` du joueur (1 au départ,
  2 avec le Sablier). Coups, sorts, traînées de feu, éclairs de roulade : tout en profite.

---

## Étape 26 (jalon 5) : Le Torrent a 2 utilisations

**Ce qu'on a fait**
- Un sort peut maintenant avoir **plusieurs utilisations** (`Sort.utilisations`, 1 par défaut).
  On les lance d'affilée, puis elles reviennent **une par une** (une recharge chacune).
- 💧 **Torrent** : 2 utilisations, recharge de 4 s.
- Affichage : « ×2 » à côté du nom du sort (HUD et maître d'armes) ; sur le téléphone, deux petits
  ronds au-dessus du bouton Sort (pleins = prêts). Le bouton ne s'assombrit que quand il n'en reste plus.

**Notions apprises**
- **Réutiliser une idée qui marche** : c'est exactement le système des roulades (Plume du vent).
  Même logique (`charges`, `charges_max`), et le même dessin de petits ronds, rangé dans une seule
  fonction `_dessiner_charges()` utilisée pour les deux boutons.

---

## Étape 27 (jalon 5) : Pas de choix de bonus par erreur

**Ce qu'on a fait**
- Quand l'écran de choix s'ouvre (montée de niveau, coffre, Shopper), on ne peut rien choisir
  pendant **0,7 seconde** : les cartes apparaissent en fondu, puis deviennent utilisables.
  Un appui donné en tapant vite pour attaquer ne prend donc plus une carte par erreur.

**Notions apprises**
- **Un compte à rebours pendant la pause** : le jeu est en pause, mais le HUD continue de tourner
  (réglage « Process > Mode : Always »). Son `_process(delta)` fait donc avancer l'attente.
- **Le focus** : c'est le bouton qui réagit à Espace ou au bouton A. On ne le donne à la première
  carte qu'à la fin de l'attente (`gui_release_focus()` l'enlève à l'ouverture).
- **`modulate.a`** : l'opacité d'un élément d'interface (0 = invisible, 1 = opaque), pratique
  pour un fondu.

---

## Étape 28 (jalon 5) : L'inventaire dans le menu Pause

**Ce qu'on a fait**
- Le menu Pause contient un **inventaire** en deux onglets :
  - **Améliorations** : les éléments de l'arme (combo, attaque chargée, spéciale), puis les
    améliorations choisies en montant de niveau, avec leur description ;
  - **Objets** : les objets trouvés dans les coffres ou achetés au Shopper.
- L'écran de jeu est **allégé** : le texte en haut à gauche (éléments de l'arme, objets) est retiré,
  puisqu'on le retrouve dans l'inventaire.

**Notions apprises**
- **`TabContainer`** : un nœud d'onglets de Godot. Chaque enfant devient un onglet ; on n'en voit
  qu'un à la fois. Le titre d'un onglet est le nom du nœud, sauf si on le change avec
  `set_tab_title()` (ici pour écrire « Améliorations » avec son accent).
- **Une liste qui défile** : chaque onglet est un `ScrollContainer` (hauteur fixe) qui contient
  une `VBoxContainer`. On fait glisser le doigt ou on utilise la molette pour voir la suite.
- **Remplir une liste par le code** : `Label.new()` crée une étiquette, `add_child()` l'ajoute.
  On vide la liste et on la remplit à chaque ouverture : elle est toujours à jour.

---

## Étape 29 (jalon 5) : De l'or au lieu d'un trésor

**Ce qu'on a fait**
- Quand on ouvre un coffre, le bouton « Prendre de l'or à la place » apparaît aussi (comme pour
  les niveaux) : **10 or × le niveau du joueur**, au lieu d'un des 3 trésors.

**Notions apprises**
- **Réutiliser un bouton** : l'écran de choix est le même pour les niveaux, les coffres et la
  boutique. On montre simplement le bouton dans un mode de plus (`visible = ... or ...`), et la
  fonction `_or_de_vente()` choisit le bon réglage selon le mode.

---

## Étape 30 (jalon 5) : La Bourrasque dissipe les projectiles

**Ce qu'on a fait**
- 💨 La **Bourrasque** détruit maintenant les **projectiles ennemis** (flèches de l'archer, éclats
  de l'esprit du blizzard...) qui sont dans son cône de vent au moment où on la lance.
  « Dissipé » s'affiche à leur place.
- C'est un réglage d'attaque, « Annule Projectiles » : on pourra le cocher sur un autre sort ou
  sur un coup d'arme (il marche aussi pour les coups d'arme du joueur).

**Notions apprises**
- **Un groupe pour tout retrouver** : chaque projectile entre dans le groupe « projectiles » dès
  sa création (`add_to_group()` dans son `_ready()`). Les pièges et projectiles chercheurs, qui
  héritent de `Projectile`, y entrent aussi grâce à `super()`.
- **Réutiliser une zone** : on se sert de la même fonction `trouver_cibles()` que pour toucher
  les ennemis, mais sur le groupe des projectiles. On ne garde que ceux qui visent le joueur.

---

## Étape 31 (jalon 5) : Le message du lieu passe dans le menu Pause

**Ce qu'on a fait**
- Le texte en haut de l'écran (« Salle 3 / 6 : Combat (vague 1 / 2) », « Salle terminée ! »,
  l'accueil du hub et de la salle d'essai) n'est **plus affiché en jeu**.
- On le retrouve en haut du **menu Pause**, sous le titre, au-dessus de l'inventaire.

**Notions apprises**
- **Séparer l'information de son affichage** : le Label du message existe toujours et reçoit
  toujours son texte (de l'éditeur ou de `partie.gd`), mais il est caché (`visible = false`).
  Le HUD le retrouve grâce à un groupe (`get_first_node_in_group()`) et recopie son texte
  dans le menu Pause. Ainsi, `partie.gd` n'a pas eu besoin de changer.

---

## Étape 32 (jalon 5) : Les orbes d'eau s'activent après 1 seconde

**Ce qu'on a fait**
- Une orbe d'eau n'est **active qu'une seconde après son apparition** (avant : 0,4 s). Pendant
  cette seconde, elle grossit : petite = pas encore prête. Ensuite, elle soigne le joueur ou
  blesse l'ennemi qui la touche, comme avant.

**Notions apprises**
- **`lerpf(a, b, t)`** : une valeur entre `a` et `b` selon `t` (0 = `a`, 1 = `b`). Ici,
  `t = temps / delai_armement` fait passer la taille de 0,4 à 1 pendant la seconde d'attente.
- **`scale`** : la taille d'un nœud 3D (`Vector3.ONE` = taille normale). On ne grossit que la
  forme visible, pas la zone de contact.

---

## Étape 33 (jalon 5) : Amulette des marées et Parchemin d'écho

**Ce qu'on a fait**
- 🧿 **Amulette des marées** : tes coups d'eau posent **2 cumuls de Mouillé** au lieu d'1. Les
  ennemis atteignent les 5 cumuls (et éclatent en gouttes) deux fois plus vite.
- 📜 **Parchemin d'écho** : tes **sorts offensifs** ont **une utilisation de plus** (le Torrent
  passe à 3, la boule de feu et la bourrasque à 2). Il ne fait rien sur un sort d'amélioration
  (Surcharge), donc il n'est proposé que si ton sort actuel est offensif.
- Les deux sont à débloquer chez la Collectionneuse (30 et 40 Essence), puis apparaissent dans les
  coffres et chez le Shopper (45 or).

**Notions apprises**
- **Data-driven, pour de vrai** : l'Amulette n'a demandé **aucune ligne de code**. C'est un
  `ObjetElementaire` (le même script que le Conducteur) réglé sur l'eau avec « +1 cumul ».
  Un nouveau fichier `.tres`, et c'est tout.
- **Un bonus qui suit le joueur** : le Parchemin ne change pas le fichier du sort. Il ajoute
  `utilisations_en_plus` au lanceur de sorts ; si on change de sort, le bonus vaut aussi pour
  le nouveau (s'il est offensif).

---

## Étape 34 (jalon 5) : La Lentille du mage

**Ce qu'on a fait**
- 🔮 **Lentille du mage** (objet, à débloquer : 35 Essence ; 45 or chez le Shopper) : les
  projectiles des **sorts** (boule de feu, torrent) et des **éléments** (gouttes d'eau du Mouillé)
  font **50 % de dégâts en plus**. Les projectiles de l'arme (shurikens, kunai, pièges de l'arme
  de jet) ne changent pas.

**Notions apprises**
- **Étiqueter un coup** : un `Coup` sait maintenant s'il vient d'un projectile (`par_projectile`,
  rempli par le projectile lui-même). Avec `partie` (-1 = sort ou élément, 0 ou plus = un coup
  de l'arme), l'objet sait exactement quels coups renforcer.
- **Un réglage pour plus tard** : la case « Aussi Ceux De L Arme » permettrait de faire un autre
  objet qui renforce TOUS les projectiles, sans écrire de code.

---

## Étape 35 (jalon 5) : Fiole d'averse et Allonge

**Ce qu'on a fait**
- 🧪 **Fiole d'averse** (objet, à débloquer : 35 Essence ; 45 or) : quand une **attaque ou un
  sort** touche un ennemi **déjà mouillé**, une goutte d'eau jaillit de lui et file vers l'ennemi
  le plus proche (6 dégâts).
- 🎯 **Allonge** (amélioration, sur les cartes de niveau, sans élément demandé) : l'**attaque
  chargée** porte **50 % plus loin** (tourbillon plus large pour l'épée, kunai qui vont plus loin).

**Notions apprises**
- **Éviter une réaction en chaîne sans fin** : la goutte touche un ennemi mouillé... qui ferait
  jaillir une goutte, qui toucherait un ennemi mouillé... Pour l'empêcher, chaque coup dit d'où
  il vient : `partie` (0 ou plus = l'arme) et `par_sort` (un sort). Les gouttes ne sont ni l'un
  ni l'autre : elles ne déclenchent pas la Fiole.
- **« Avant » ou « après » le coup** : quand le coup arrive, l'ennemi note ses statuts AVANT
  qu'on lui en ajoute (`coup.statuts_avant`). Ainsi, le premier coup d'eau (qui le mouille)
  ne compte pas : il faut qu'il soit déjà mouillé.
- **Ne pas recopier du code** : les gouttes de l'éclatement et celles de la Fiole sont créées
  par la même fonction, `Statuts.lancer_eclats()`.

---

## Étape 36 (jalon 5) : Le 3e monde, la Crypte

**Ce qu'on a fait**
- Une partie traverse maintenant **trois mondes** : les Ruines, le Glacier, puis **la Crypte**.
  Le loup-garou vaincu, un portail mène à la Crypte : une fontaine, 6 salles, puis son gardien.
- Le décor de la Crypte : sol de pierre sombre, murs presque noirs, tombeaux de pierre pâle,
  ciel violet avec une brume verte, lumière de lune verdâtre.
- Pour l'instant, ses ennemis et son boss sont **provisoires** (ennemis des deux autres mondes,
  et le loup-garou comme gardien) : les vrais arrivent aux étapes suivantes.

**Notions apprises**
- **La récompense d'une bonne architecture** : ajouter un monde entier n'a demandé **aucune ligne
  de code**. Seulement des fichiers de données : le monde (`donnees/mondes/crypte.tres`), ses types
  de salle (`donnees/salles/crypte/`), et une ligne dans la liste « Mondes » de la partie.

---

## Étape 37 (jalon 5) : La seconde phase du loup-garou

**Ce qu'on a fait**
- À la moitié de sa vie, le **loup-garou s'énerve**, comme le premier boss : son pelage devient
  **noir aux reflets rouges**, il va et frappe 25 % plus vite, rappelle sa meute, et gagne le **Bond**.
- **Le Bond** : un cercle rouge apparaît sous le joueur et se colore ; 1,1 s plus tard, le loup-garou
  saute en arc et retombe dedans (30 dégâts). Il faut sortir du cercle à temps.

**Notions apprises**
- **Réutiliser l'héritage** : le loup-garou est une scène héritée du boss (`boss.tscn`). La colère
  existait déjà ; elle était seulement coupée (seuil à 0). Il a suffi de la régler dans sa scène.
- **Remplacer une fonction et appeler `super()`** : le boss remplace `_changer_etat()` pour savoir
  quand le saut se termine, puis appelle `super()` pour garder le comportement normal.
- **Un mouvement en arc** : `lerp()` fait glisser le boss du départ à l'arrivée, et `sin(PI * t)`
  (0, puis 1 au milieu, puis 0) fait monter puis redescendre son corps.
- **Une lueur** (`emission`) : le matériau « émet » un peu de rouge, même dans l'ombre.

---

## Étape 38 (jalon 5) : La course du loup

**Ce qu'on a fait**
- Le Bond du loup-garou est remplacé par un vrai comportement de loup, dans sa seconde phase :
  - il **court en cercle** autour de l'arène, très vite ;
  - dès que le joueur se trouve sur la ligne qui traverse l'arène (ou au bout de 4 s), il s'arrête,
    la ligne s'affiche au sol, puis il **bondit en ligne droite** jusqu'au côté opposé :
    **45 dégâts** pour qui reste sur la ligne.

**Notions apprises**
- **Enchaîner deux attaques** : la course est une attaque (sans dégâts) dont la phase « active » est
  la course. Quand elle se termine, au lieu de passer en récupération, le boss démarre la ruée
  (on remplace `_changer_etat()` pour ça).
- **Courir en cercle** : un point sur un cercle, c'est `centre + (cos(angle), 0, sin(angle)) × rayon`.
  On augmente l'angle à chaque pas : le point tourne autour du centre.
- **La distance à une ligne** : on « projette » la position du joueur sur la ligne (produit
  scalaire, `dot`) pour trouver le point le plus proche, puis on mesure l'écart.
- **Réutiliser l'affichage des charges** : la ligne au sol est dessinée par le même code que les
  charges des autres boss (le « couloir » d'une attaque qui avance).

---

## Étape 39 (jalon 5) : Réglages (Shopper, loup-garou, ennemis plus solides)

**Ce qu'on a fait**
- **Shopper** : le prix de tous les objets est **doublé** (60 à 100 or).
- **Loup-garou**, seconde phase :
  - sa **ruée** est plus rapide (ligne affichée 0,7 s au lieu de 0,9 ; bond en 0,35 s au lieu de 0,5) ;
  - il fait **demi-tour au hasard** pendant sa course, et court un **temps tiré au hasard** avant de
    bondir : on ne sait plus d'où il va partir ;
  - il est **40 % plus rapide** une fois énervé (au lieu de 25 %), et appelle **3 loups** à la fois.
- **Ennemis plus solides** à partir du 2e monde : PV × 1,5 dans le Glacier, × 2 dans la Crypte
  (pas les boss ; mais les loups invoqués par le loup-garou, oui).

**Notions apprises**
- **Le hasard** : `randf()` donne un nombre entre 0 et 1 (« une chance sur deux » : `randf() < 0.5`),
  `randf_range(a, b)` un nombre entre a et b.
- **Régler avant d'ajouter à la scène** : la salle multiplie le maximum de PV d'un ennemi AVANT de
  l'ajouter (`add_child`). Quand il arrive dans la scène, son composant PointsDeVie se remplit au
  nouveau maximum (dans son `_ready()`).

---

## Étape 40 (jalon 5) : Orbes d'eau moins généreuses

**Ce qu'on a fait**
- Une orbe d'eau ramassée rend **4 PV** au lieu de 8.

**Notions apprises**
- **Une valeur à un seul endroit** : le soin est réglé dans `orbe_eau.gd` (`soin`), et toutes les
  orbes (tous les 5 coups d'eau, Ressac) utilisent la même scène : un seul nombre à changer.

---

## Étape 41 (jalon 5) : Les sorts rangés par élément chez le maître d'armes

**Ce qu'on a fait**
- Dans l'onglet « Sorts » du maître d'armes, les sorts sont rangés sous un titre par élément
  (Feu, Vent, Foudre, Eau), de la couleur de l'élément.
- La Surcharge (qui n'a pas d'attaque) est rangée dans la Foudre grâce à un nouveau réglage du sort,
  « Element ».

**Notions apprises**
- **Regrouper une liste** : on parcourt les sorts ; pour chacun, on cherche le groupe de son élément,
  on le crée s'il n'existe pas encore, puis on y ajoute le sort. Un groupe est un `Dictionary`
  (`{"element": ..., "sorts": [...]}`).
- **Découper une grosse fonction** : la fabrication d'un bouton de sort est maintenant dans sa propre
  fonction (`_creer_bouton_sort`), plus facile à lire.

---

## Étape 42 (jalon 5) : Les Gantelets de force

**Ce qu'on a fait**
- 🧤 **Gantelets de force** (objet, à débloquer : 35 Essence ; 90 or chez le Shopper) : chaque
  roulade donne **1 cumul de Force** (10 au plus ; ils disparaissent 5 s après le dernier gagné).
  La **prochaine attaque ou le prochain sort** les dépense tous : **+30 % de dégâts par cumul**,
  sur tous ses coups (y compris ses projectiles). « Force 3/10 » s'affiche au-dessus du joueur.

**Notions apprises**
- **Un statut « bonus » sur le joueur** : la Force utilise le même système que les malus des
  ennemis (cumuls, durée, texte au-dessus de la tête). Seul son effet est différent.
- **Un nouveau crochet** : `quand_attaque_lancee()` est appelé quand une attaque ou un sort part ;
  il renvoie un multiplicateur de dégâts. Les projectiles le gardent (`multiplicateur_degats`)
  jusqu'à ce qu'ils touchent.
- **Une fonction « static »** : `Objet.multiplicateur_attaque_lancee(joueur)` s'appelle sur la
  classe elle-même, sans avoir besoin d'un objet précis.

---

## Étape 43 (jalon 5) : La Baguette vorace

**Ce qu'on a fait**
- 🪄 **Baguette vorace** (objet, à débloquer : 40 Essence ; 90 or chez le Shopper) : chaque
  ennemi que tu achèves te rend **1 utilisation de ton sort** (sans dépasser le maximum).

**Notions apprises**
- **Brancher un objet sur un crochet existant** : il suffit de remplacer `quand_ennemi_vaincu()`,
  que le joueur appelle déjà pour tous ses objets. Le lanceur de sorts a juste reçu une petite
  fonction, `recuperer_utilisations()`.

---

## Étape 44 (jalon 5) : La maison de monstres

**Ce qu'on a fait**
- Un **événement de salle** : en entrant dans une salle de combat (pas le boss ni la fontaine),
  **1 chance sur 10** de tomber sur une **maison de monstres**, annoncée **en rouge**.
- Chaque vague a **deux fois plus d'ennemis**, puis le **mini-boss du monde** surgit :
  - Ruines : le **Champion des Ruines** (balayage, charge) ;
  - Glacier : le **Loup alpha** (morsure, bond, il appelle 2 loups des glaces) ;
  - Crypte : le **Colosse d'os** (fauchage, charge ; à 50 % : lueur verte et onde maudite).
- Les trois mini-boss sont aussi au pupitre du bac à sable.

**Notions apprises**
- **Un nouveau type de données** (`EvenementSalle`) : la chance, le multiplicateur des vagues, le
  mini-boss... Un autre événement plus tard (une salle piégée, une salle dorée) = un nouveau fichier.
- **Un signal de plus** : la salle prévient la partie quand le mini-boss apparaît
  (`mini_boss_apparu`), et la partie l'annonce. La salle n'a pas besoin de connaître le HUD.
- **Une valeur par défaut** : `annoncer(texte, couleur = jaune)` : on peut donner une couleur, ou
  pas ; sans couleur, c'est le jaune habituel.
- **Tester un événement rare** : dans Godot, ouvre `donnees/evenements/maison_de_monstres.tres`,
  mets « Chance » à 1 (toujours), teste, puis remets 0,1.

---

## Étape 45 (jalon 5) : La Force, seulement pour les attaques

**Ce qu'on a fait**
- Les **Gantelets de force** ne concernent plus que les **attaques de l'arme** (combo, attaque
  chargée, spéciale). Un sort lancé ne dépense plus la Force : elle attend la prochaine attaque.

**Notions apprises**
- **Donner plus d'informations à un crochet** : `quand_attaque_lancee(joueur, par_sort)` dit
  maintenant si c'est un sort. Chaque objet décide quoi en faire ; les Gantelets ont une case
  « Aussi Les Sorts » (décochée) si on veut un jour un objet qui marche avec les deux.

---

## Étape 46 (jalon 5) : Deux coffres après une maison de monstres

**Ce qu'on a fait**
- Si la maison de monstres tombe dans une **salle au trésor**, **deux coffres** apparaissent à la fin
  (côte à côte) : deux trésors à choisir.

**Notions apprises**
- **Placer des objets côte à côte** : le coffre n° i est décalé de `(i - (nombre - 1) / 2) × 3` m :
  pour 2 coffres, -1,5 m et +1,5 m, bien centrés.

---

## Étape 47 (jalon 5) : Pas de Shopper dans la première salle

**Ce qu'on a fait**
- Le Shopper ne vient plus jamais à la fin de la **toute première salle** de la partie (premier monde,
  salle 1) : on n'a pas encore d'or à dépenser.

**Notions apprises**
- **Une condition de plus** : `index_monde == 0 and numero_salle == 1` dit « première salle du premier
  monde » ; on l'ajoute au tirage du Shopper avec `and not premiere_salle`.

---

## Étape 48 (jalon 5) : Monter de niveau en deux étapes

**Ce qu'on a fait**
- Quand tu montes de niveau :
  1. **3 éléments** tirés au hasard te sont proposés (🔥 Feu, ⚡ Foudre, 💨 Vent, 💧 Eau), avec ce
     qu'ils font et le nombre d'améliorations qui restent ;
  2. une fois l'élément choisi, **3 améliorations de cet élément** (combo, attaque chargée, spéciale,
     cartes « Amélioration ») : tu en prends une.
- On peut toujours « Prendre de l'or à la place », aux deux étapes.

**Notions apprises**
- **Un écran en deux temps** : le même écran de choix sert deux fois. Choisir un élément ne ferme pas
  l'écran : il le remplit à nouveau avec d'autres cartes (mode `ELEMENT`, puis mode `NIVEAU`).
- **Trier selon une propriété** : pour chaque bonus, on regarde son élément (`_element_du_bonus`) et
  on ne garde que ceux de l'élément choisi.
- **`slice(0, 3)`** : les 3 premiers éléments d'une liste (après l'avoir mélangée avec `shuffle()`).
- **Ne pas recopier du code** : les deux sortes de cartes (bonus, élément) partagent leur apparence
  grâce à `_styliser_carte()`.

---

## Étape 49 (jalon 5) : Le Corbeau (Crypte)

**Ce qu'on a fait**
- Premier ennemi de la Crypte : le **Corbeau**, violet avec des ailes, qui vole à hauteur de tête.
  Il arrive très vite, **s'immobilise** un instant (son couloir s'affiche au sol), **pique** sur toi,
  puis reste **2 secondes** sans bouger avant de repartir : c'est le moment de le frapper.
- Il est au pupitre du bac à sable.

**Notions apprises**
- **Un nouvel ennemi sans code** : une scène héritée de l'ennemi de base, avec une attaque qui fait
  avancer (« Avancee » = le piqué) et une longue « Duree Recuperation » (les 2 s de repos).
- **Changer la forme dans une scène héritée** : on remplace le maillage du nœud « Corps » et on lui
  ajoute un enfant « Ailes » (une boîte plate).

---

## Étape 50 (jalon 5) : Le Spectre (Crypte)

**Ce qu'on a fait**
- Le **Spectre** : un fantôme bleu pâle et transparent, qui flotte et **traverse les murs et les
  piliers**. Quand il prépare sa griffe, il devient presque invisible et **intangible** : tes coups
  le traversent (« Intangible »). Le bon moment pour frapper : juste après son attaque.
- Il est au pupitre du bac à sable.

**Notions apprises**
- **Les couches de collision** : `collision_mask = 0` veut dire « je ne heurte rien » : le spectre
  passe à travers tout. Sans sol sous lui, on lui retire aussi la gravité.
- **La transparence** : l'alpha d'une couleur (0 = invisible, 1 = opaque) ; le matériau doit
  l'autoriser (`transparency`).
- **Des réglages réutilisables** : « Traverse Les Obstacles », « Intangible Pendant Preparation » et
  « Opacite » sont dans l'ennemi de base : un autre fantôme pourra s'en servir sans code.

---

## Étape 51 (jalon 5) : Le Nécromancien (Crypte)

**Ce qu'on a fait**
- Le **Nécromancien** (robe vert pâle) : il ne frappe pas. Il **garde ses distances** (il recule
  quand tu t'approches) et **relève des squelettes** (un cercle vert s'affiche pendant qu'il les
  appelle), 2 au plus à la fois. Quand il est vaincu, **ses squelettes s'effondrent** : vise-le en premier !
- Le **Squelette** (couleur d'os) : un ennemi simple, à l'épée, relevé par le nécromancien.
- Les deux sont au pupitre du bac à sable.

**Notions apprises**
- **Remplacer `_poursuivre()`** : au lieu de foncer sur le joueur, le nécromancien choisit selon la
  distance : reculer (vecteur opposé, `-vers_cible`), s'approcher, ou rester sur place.
- **Un groupe à son nom** : `get_instance_id()` donne un numéro unique à chaque nœud ; le groupe
  « squelettes_1234 » contient seulement SES squelettes, pour les compter et les faire s'effondrer.
- **Changer le script dans une scène héritée** : `necromancien.tscn` hérite de l'ennemi de base mais
  utilise `necromancien.gd` (qui hérite lui-même d'`Ennemi`).

---

## Étape 52 (jalon 5) : La Crypte a ses propres ennemis

**Ce qu'on a fait**
- Les salles de la Crypte (combat, combat difficile, trésor) n'ont plus les ennemis provisoires :
  on y croise des **corbeaux** (souvent), des **spectres** et, plus rarement, des **nécromanciens**.
- Le boss reste provisoire (le loup-garou) jusqu'à l'arrivée du **Vampire**.

**Notions apprises**
- **La fréquence par répétition** : dans la liste des ennemis d'un type de salle, le corbeau est écrit
  3 fois, le spectre 2 fois, le nécromancien 1 fois : il y a 3 chances sur 6 de tirer un corbeau.

---

## Étape 53 (jalon 5) : 2 éléments à la montée de niveau

**Ce qu'on a fait**
- À la 1re étape de la montée de niveau, le jeu propose maintenant **2 éléments** (au lieu de 3).
  La 2e étape propose toujours 3 améliorations de l'élément choisi.

**Notions apprises**
- **Une constante pour chaque réglage** : `NOMBRE_D_ELEMENTS` (2) est séparée de `NOMBRE_DE_CHOIX` (3) :
  on peut changer l'une sans toucher à l'autre.

---

## Étape 54 (jalon 5) : La Sangsue boit aussi la brûlure

**Ce qu'on a fait**
- La 🩸 **Sangsue** rend toujours 1 PV par malus posé sur un ennemi, et maintenant **aussi 1 PV
  chaque fois qu'un malus lui inflige des dégâts** : chaque seconde de brûlure soigne.

**Notions apprises**
- **Un crochet de plus** : `quand_statut_agit()` est appelé à chaque petit coup d'un malus (la
  brûlure tape une fois par seconde). Le composant Statuts de l'ennemi prévient les objets du joueur
  qui a posé ce malus.
- **Ne pas écrire deux fois la même chose** : les deux crochets de la Sangsue appellent la même
  fonction `_soigner()`.

---

## Étape 55 (jalon 5) : Le Vampire, boss de la Crypte

**Ce qu'on a fait**
- Le **Vampire** (pâle, cape rouge sombre, 1000 PV) remplace le gardien provisoire de la Crypte :
  - **Morsure vampirique** de près : il se soigne des dégâts qu'il t'inflige ;
  - **Orbes de sang** de loin : 3 en éventail, chacune qui te touche le soigne un peu ;
  - **Nuée de chauves-souris** : il disparaît en nuée (intangible), file vers toi, réapparaît derrière
    ou à côté de toi et frappe presque aussitôt.
- **Seconde phase** à 50 % : plus rapide, et il enchaîne **deux nuées de suite**, bien plus souvent.
- Il est au pupitre du bac à sable.

**Notions apprises**
- **Le vol de vie** : un nouveau réglage d'attaque (« Vol De Vie ») ; quand l'attaque touche
  vraiment (pas pendant ta roulade), l'ennemi se rend une part des dégâts. Les projectiles le font
  aussi (les orbes).
- **Hériter d'un héritier** : `Vampire` hérite de `Boss`, qui hérite d'`Ennemi`. Il garde tout
  (colère, morsure, orbes) et n'ajoute que sa nuée.
- **Enchaîner les phases** : comme la course du loup-garou, la nuée remplace la « récupération » par
  la frappe, puis (énervé) la frappe par une deuxième nuée.
- **Cacher un nœud** : `corps.visible = false` fait disparaître le corps pendant la nuée ; on montre à
  la place 7 petites chauves-souris (des boîtes plates) qui tournent.

---

## Étape 56 (jalon 5) : Réglages (Surcharge, orbes d'eau)

**Ce qu'on a fait**
- 🌩 **Surcharge** : recharge de **16 s** (au lieu de 12).
- Les **orbes d'eau** restent **15 s** sur le terrain (au lieu de 10).

**Notions apprises**
- **Régler sans coder** : la recharge est dans le fichier du sort (`donnees/sorts/surcharge.tres`),
  la durée des orbes dans le réglage « Duree De Vie » de leur script.

---

## Étape 57 (jalon 5) : Relancer les cartes

**Ce qu'on a fait**
- Un petit bouton **« Relancer »** sous les cartes, quand tu montes de niveau (aux deux étapes) et quand
  tu ouvres un coffre : il tire de nouvelles cartes, en évitant celles que tu viens de voir.
- **3 relances par partie** : le bouton affiche combien il en reste (« Relancer (2 restantes) »).

**Notions apprises**
- **Retenir ce qui est affiché** : pour relancer, il faut savoir quel élément est choisi
  (`element_choisi`) ou quel coffre est ouvert (`catalogue_tresor_actuel`).
- **Mélanger en évitant** : on mélange (`shuffle()`), puis on range d'abord les cartes « nouvelles »
  et ensuite celles déjà vues : s'il n'y en a pas assez de nouvelles, on complète quand même.
- **`assign()`** : remplir une liste typée (`Array[Bonus]`) avec le contenu d'une autre liste.

---

## Étape 58 (jalon 5) : Les niveaux de sort

**Ce qu'on a fait**
- Aux **niveaux 10 et 20**, la montée de niveau propose l'**amélioration de ton sort** (niveau 2, puis 3)
  à la place du choix d'élément : une seule carte, qui dit ce que le niveau apporte.
- Si tu changes de sort pendant la partie, le nouveau arrive **au même niveau**.
- Au pupitre du bac à sable : « Améliorer le sort », pour tester sans monter jusqu'au niveau 10.
- (Rangement) L'inventaire du menu Pause a maintenant son propre script, `interface/inventaire.gd` :
  le script du HUD devenait trop long (plus de 1000 lignes).

**Notions apprises**
- **Une chaîne de ressources** : chaque niveau d'un sort est un fichier, qui pointe vers le suivant
  (« Niveau Suivant »). Pour trouver le niveau 3, on suit la chaîne : niveau 1 → 2 → 3.
- **Découper un script trop long** : quand un fichier grossit, on range une partie dans un autre script,
  attaché à un nœud de la scène (ici, le nœud des onglets).

---

## Étape 59 (jalon 5) : La Boule de feu, niveaux 2 et 3

**Ce qu'on a fait**
- 🔥 **Niveau 2** : deux boules de feu en plus **tournent autour** de la première.
- 🔥 **Niveau 3** : en plus, l'**explosion est plus grande**, le sol **s'embrase** (une zone de feu de 3 s),
  et chaque boule **se divise en 3 petites boules** qui partent vers l'avant (elles ne se divisent pas).

**Notions apprises**
- **Faire tourner un objet autour d'un autre** : à chaque instant, position = centre + (cos, 0, sin) × rayon,
  avec un angle qui augmente. Quand le centre explose, les satellites continuent tout droit.
- **Ajouter « en différé »** (`add_child.call_deferred`) : pendant qu'une collision est traitée, Godot
  préfère qu'on attende la fin du calcul pour ajouter de nouvelles zones de collision.
- **Des réglages réutilisables** : « Projectiles En Orbite », « Eclats A L Impact », « Scene Zone Impact »
  sont des réglages d'attaque : une arme de jet pourrait s'en servir un jour, sans code.

---

## Étape 60 (jalon 5) : La Surcharge, niveaux 2 et 3

**Ce qu'on a fait**
- 🌩 **Niveau 2** : vitesse d'attaque +40 % (au lieu de 30), et chaque ennemi vaincu pendant l'effet le
  **prolonge de 1 s** (« +1 s » s'affiche).
- 🌩 **Niveau 3** : attaque +50 %, déplacement +40 %, et chaque ennemi vaincu le **prolonge de 2 s**.

**Notions apprises**
- **Un statut par niveau** : `surcharge_2.tres` et `surcharge_3.tres` ont la même étiquette (« tag »
  `surcharge`) mais des vitesses différentes : relancer le sort remplace l'ancien effet.
- **Prolonger un statut** : `Statuts.prolonger()` ajoute du temps à un effet déjà actif.

---

## Étape 61 (jalon 5) : La Bourrasque, niveaux 2 et 3

**Ce qu'on a fait**
- 💨 **Niveau 2** : le vent souffle sur **180°** devant toi avec **200 %** des dégâts ; ensuite, il
  **continue de souffler** devant toi une fois par seconde pendant 2 s (100 % des dégâts).
- 💨 **Niveau 3** : **160°**, **300 %** des dégâts, puis **3 souffles** (200 %).
- Les souffles suivent ta direction : tourne-toi vers les ennemis ! Ils attendent si tu roules.

**Notions apprises**
- **Un compte à rebours qui se répète** : `echos_restants` et `temps_avant_echo` ; à chaque fois que le
  temps tombe à 0, on frappe, on retire un écho et on relance le compte à rebours.
- **Une fonction pour ne pas se répéter** : `_frapper_zone()` sert au sort ET à ses échos.

---

## Étape 62 (jalon 5) : Le Torrent, niveaux 2 et 3

**Ce qu'on a fait**
- 💧 **Niveau 2** : le jet pose **2 cumuls** de Mouillé ; une orbe d'eau apparaît **derrière toi** au
  lancer, et **2 à côté** de l'ennemi touché.
- 💧 **Niveau 3** : **4 cumuls** ; 1 orbe derrière toi, **3 autour** de l'ennemi ; et **3 s après le
  lancer, toutes les orbes d'eau explosent**, chacune en 3 gouttes qui filent vers les ennemis.

**Notions apprises**
- **Prévenir quand un projectile touche** : le projectile appelle la fonction qu'on lui a donnée
  (`quand_cible_touchee`, un `Callable`) ; le lanceur de sorts s'en sert pour poser les orbes.
- **Agir sur tout un groupe** : au bout des 3 s, on prend tous les nœuds du groupe « orbes » et on
  appelle `exploser()` sur chacun.
- **Trier avec sa propre règle** : `sort_custom(_plus_proche)` range les ennemis du plus proche au plus loin.

---

## Étape 63 (jalon 5) : Des sous-onglets par élément chez le maître d'armes

**Ce qu'on a fait**
- Dans l'onglet « Sorts » du maître d'armes, une rangée de **sous-onglets** (🔥 Feu, 💨 Vent,
  ⚡ Foudre, 💧 Eau) : on ne voit que les sorts de l'élément choisi. À l'ouverture, c'est l'onglet de
  ton sort de départ.

**Notions apprises**
- **Un bouton qui reste enfoncé** : `toggle_mode = true` et `button_pressed = true` pour l'onglet ouvert.
- **`HFlowContainer`** : une rangée qui passe à la ligne toute seule quand l'écran est trop étroit
  (pratique sur téléphone).
- **Retenir un choix** : `element_affiche` garde l'onglet ouvert ; quand on choisit un sort, la liste
  est reconstruite et reste sur le même onglet.

---

## Étape 64 (jalon 5) : La Force, un cumul à la fois

**Ce qu'on a fait**
- 🧤 Gantelets de force : chaque attaque ne dépense plus **qu'un seul cumul** de Force (+30 %).
  Avec 3 cumuls, tes 3 attaques suivantes sont renforcées (au lieu d'une seule très forte).

**Notions apprises**
- **Retirer une partie des cumuls** : `Statuts.retirer_cumuls(tag, 1)` enlève un cumul ; le statut ne
  disparaît que quand il n'en reste plus.

---

## Étape 65 (jalon 5) : Pas d'expérience pour les créatures invoquées

**Ce qu'on a fait**
- Les créatures **invoquées** (loups du loup-garou et du Loup alpha, créatures du mini-boss des Ruines,
  squelettes du nécromancien) ne donnent plus **d'expérience** (elles ne donnaient déjà pas d'Essence).
  On ne peut plus monter de niveau en faisant durer un combat de boss.

**Notions apprises**
- **Régler un ennemi au moment de le créer** : avant de l'ajouter à la salle, on change ses réglages
  (`experience_donnee = 0`) : cet exemplaire-là seulement, pas la scène d'origine.

---

## Étape 66 (jalon 5) : Une brûlure moins forte

**Ce qu'on a fait**
- La **brûlure** fait **3 dégâts par seconde et par cumul** (au lieu de 5) : à 10 cumuls, 30 par
  seconde au lieu de 50.

**Notions apprises**
- **Équilibrer avec un seul nombre** : « Degats Par Seconde » du fichier `donnees/statuts/brulure.tres`
  est multiplié par le nombre de cumuls (réglage « Degats Par Cumul »).

---

## Étape 67 (jalon 5) : La difficulté monte pendant la partie

**Ce qu'on a fait**
- À chaque salle traversée, les ennemis deviennent un peu plus solides : **+3 % de PV par salle**
  (en plus du bonus de chaque monde).
- Les vagues grossissent : **un ennemi de plus par vague toutes les 5 salles**.
- Les boss ne changent pas.

**Notions apprises**
- **Un compteur pour toute la partie** : `salles_traversees` compte les salles de tous les mondes ;
  `numero_salle`, lui, repart à 1 dans chaque monde.
- **Arrondir vers le bas** : `floori(7 / 5.0)` donne 1 (une division « à virgule », puis on garde la
  partie entière).

---

## Étape 68 (jalon 5) : Le Tourbillon de feu

**Ce qu'on a fait**
- Quand le **Tourbillon** (l'attaque chargée de l'épée) porte le **feu**, il laisse au sol une **zone de
  feu** (de la taille du tourbillon, pendant 3 s) qui brûle les ennemis qui s'y trouvent.

**Notions apprises**
- **Deux réglages qui se rencontrent** : le feu a une « zone au sol » (`Element.scene_zone`), et le
  Tourbillon est une attaque « qui laisse une zone » (`Attaque.laisse_zone_element`). Ensemble : une zone
  de feu. Avec un autre élément qui aurait une zone (une flaque d'eau ?), ça marcherait tout seul.

---

## Étape 69 (jalon 5) : Deux objets pour les zones de feu

**Ce qu'on a fait**
- 🐉 **Écaille de dragon** : dans une zone de feu, tu regagnes **1 PV toutes les 0,5 s**.
- 🌋 **Cœur de volcan** : dans une zone de feu, tes **coups de feu** font **+20 % de dégâts**.
- Les deux sont à débloquer chez la Collectionneuse (35 Essence), puis 90 or chez le Shopper.

**Notions apprises**
- **Être « dans » un cercle** : la distance (vue de dessus) entre le joueur et le centre de la zone
  est plus petite que son rayon.
- **Empêcher un effet de se répéter trop vite** : `Time.get_ticks_msec()` donne l'heure du jeu en
  millisecondes ; l'Écaille retient l'heure de son dernier soin et attend 0,5 s avant le suivant
  (même si plusieurs zones se chevauchent).

---

## Étape 70 (jalon 5) : Une partie plus difficile, des boss plus coriaces

**Ce qu'on a fait**
- La difficulté monte plus vite : **+5 % de PV par salle** traversée (au lieu de 3 %), et **un ennemi
  de plus par vague toutes les 4 salles** (au lieu de 5).
- Les **boss et mini-boss** ont **50 % de PV en plus** (ex. loup-garou 1350, Vampire 1500) et se
  déplacent **environ 25 % plus vite**.

**Notions apprises**
- **Régler beaucoup de fichiers d'un coup** : la vitesse et les PV de chaque boss sont des réglages de
  leur scène (« Vitesse » du nœud racine, « Maximum » de PointsDeVie).

---

## Étape 71 (jalon 5) : Le Vampire plus rapide, et sa Pluie de sang

**Ce qu'on a fait**
- La **nuée** du Vampire est bien plus rapide (22 m/s au lieu de 14) et part plus vite.
- Une fois énervé, il a une nouvelle attaque, la **Pluie de sang** : de loin, **3 vagues de 5 orbes de
  sang** en éventail, à 0,4 s d'intervalle. Il vise de nouveau à chaque vague, et l'éventail se décale
  une vague sur deux : il faut bouger, ou rouler au bon moment.

**Notions apprises**
- **Plusieurs tirs dans une seule attaque** : la phase « active » dure 1 s ; pendant ce temps, un petit
  compte à rebours lance une vague toutes les 0,4 s (`vagues_tirees`, `temps_avant_vague`).
- **Décaler un éventail** : tourner le boss d'un demi-écart entre deux projectiles (`rotation.y`), une
  vague sur deux, place les orbes dans les trous de la vague précédente.

---

## Étape 72 (jalon 5) : Les bonus simples, toujours disponibles

**Ce qu'on a fait**
- À la montée de niveau, à côté des 2 éléments, une 3e carte **« ⭐ Général »** propose 3 bonus simples,
  tirés parmi 4 : **❤ Vigueur** (+15 PV max et 15 PV soignés), **🗡 Puissance** (+8 % de dégâts à tous
  tes coups), **👢 Agilité** (+6 % de vitesse), **⏳ Concentration** (recharge de la spéciale et du sort
  8 % plus courte).
- Ils sont **cumulables sans limite** : on peut reprendre le même autant de fois qu'on veut. L'inventaire
  (menu Pause) et le tableau de fin de partie les affichent une fois, avec « ×2 », « ×3 »…
- Une longue partie propose donc toujours des cartes. C'était le dernier point du jalon 5 ;
  l'élément Ombre est mis de côté pour le peaufinage.

**Notions apprises**
- **Une nouvelle sorte de bonus = une classe fille** : `BonusGeneral extends Bonus` remplace
  `appliquer()` (ce qu'il fait) et `est_cumulable()` (vrai : il peut revenir). Le catalogue
  (`disponibles_pour`) ne retire plus des tirages un bonus déjà pris s'il est cumulable.
- **Additionner ou multiplier** : les dégâts et la vitesse s'additionnent (+8 %, +16 %…), mais la recharge
  se multiplie (× 0,92 à chaque prise) : ainsi elle diminue de moins en moins et ne tombe jamais à zéro.
- **Un seul endroit pour tous les coups** : le bonus de dégâts est appliqué dans `Joueur.preparer_coup()`,
  par où passent l'épée, les sorts et les projectiles.
- **`Array.count(x)`** : compte combien de fois une valeur est dans une liste (pour afficher « ×3 »).

---

## Étape 73 (jalon 6, peaufinage n° 39) : De vraies chauves-souris pour la nuée du Vampire

**Ce qu'on a fait**
- On commence le **jalon 6** par les sujets de peaufinage 39 à 53. Pour l'équilibrage (Vampire, Crypte,
  Glacier, loup-garou, mini-boss), on **garde les chiffres** : on les reverra après d'autres parties.
- La nuée du Vampire n'est plus un cercle de boîtes : **12 chauves-souris** (un petit corps sombre, deux
  yeux rouges qui brillent, deux ailes qui battent) tournoient autour de lui, à des hauteurs et des
  vitesses différentes, certaines dans l'autre sens.

**Notions apprises**
- **Un pivot pour faire tourner une pièce** : chaque aile est accrochée à un nœud vide placé au bord du
  corps. En tournant ce pivot, l'aile bat comme une charnière (au lieu de tourner sur son milieu).
- **`sin()` pour un mouvement qui va et vient** : `sin(temps × vitesse + décalage)` oscille entre -1 et 1.
  Un décalage différent par chauve-souris évite qu'elles battent toutes des ailes en même temps.
- **Fabriquer une forme par le code** (`MeshInstance3D` + `BoxMesh`) : aucun fichier à importer.

---

## Étape 74 (peaufinage n° 40) : Spectres et corbeaux restent dans la salle

**Ce qu'on a fait**
- Les **spectres** traversent toujours les murs et les piliers, mais ne peuvent plus **sortir de la salle**,
  même repoussés par un coup.
- Le **corbeau** vole vraiment : il passe **au-dessus des piliers** au lieu d'être arrêté par eux,
  et reste lui aussi dans la salle.

**Notions apprises**
- **Borner une valeur** : `clampf(x, minimum, maximum)` ramène x entre les deux bornes. À chaque pas,
  la position de l'ennemi est bornée au rectangle du sol de la salle (moins une marge de 0,6 m).
- **Trouver le sol** : `Salle.limites_du_sol()` remonte les parents de l'ennemi jusqu'à un nœud « Sol »
  et lit la taille de sa forme de collision (`BoxShape3D.size`). Une fonction `static` s'appelle sur la
  classe elle-même (`Salle.limites_du_sol(...)`), sans avoir besoin d'une salle précise.
- **`Rect2`** : un rectangle en 2D (ici x et z vus de dessus) ; `grow(-0.6)` le rétrécit de 0,6 de chaque côté.

---

## Étape 75 (peaufinage n° 41) : Le coffre de statistique

**Ce qu'on a fait**
- À la fin d'une **maison de monstres**, un **coffre de statistique** apparaît (gris, au couvercle doré,
  étiquette « Statistique »). En l'ouvrant, on choisit 1 bonus parmi 3 bonus généraux : Vigueur,
  Puissance, Agilité ou Concentration (ou de l'or, ou une relance).
- Dans une **salle au trésor**, rien ne change : la maison de monstres y donne toujours 2 coffres au trésor.
- Au pupitre du bac à sable : deux boutons « Poser : Coffre » et « Poser : Coffre statistique ».

**Notions apprises**
- **Une scène héritée** : `coffre_statistique.tscn` reprend tout `coffre.tscn` (forme, ouverture,
  interaction) et ne change que quelques réglages : le catalogue, les couleurs, l'étiquette, le titre.
  Si on améliore le coffre, le coffre de statistique en profite aussi.
- **Des paramètres par défaut** : `ouvrir_tresor(catalogue, titre = "Trésor !", ...)` : sans titre
  précisé, l'écran garde « Trésor ! » ; le coffre de statistique donne le sien.

---

## Étape 76 (peaufinage n° 42) : Seuls les gros coups interrompent les ennemis

**Ce qu'on a fait**
- Avant, chaque coup interrompait l'ennemi : en frappant sans arrêt, on pouvait l'empêcher d'attaquer.
- Maintenant, seuls les **gros coups** l'interrompent : l'**attaque chargée**, la **spéciale** et le
  **dernier coup du combo**. Les autres coups (premiers coups du combo, sorts, orbes, gouttes) font leurs
  dégâts, mais l'ennemi continue son attaque : il faut esquiver.

**Notions apprises**
- **Une information de plus dans le message** : le `Coup` porte maintenant `interrompt` (vrai ou faux).
  Le joueur le remplit dans `preparer_coup()` (par où passent tous ses coups), et l'ennemi le lit dans
  `recevoir_coup()`. Les deux scripts ne se connaissent pas : ils se parlent par le coup.

---

## Étape 77 (peaufinage n° 43) : Les ennemis contournent les piliers

**Ce qu'on a fait**
- Avant, les ennemis fonçaient tout droit vers toi et restaient coincés derrière un pilier.
- Maintenant, chaque salle (et le bac à sable) calcule à son arrivée une **carte de navigation** : la
  surface où l'on peut marcher, sans les murs ni les piliers. Les ennemis y cherchent le **chemin le plus
  court** jusqu'à toi et le suivent ; il est recalculé 4 fois par seconde, puisque tu bouges.
- Spectres et corbeaux (qui traversent ou survolent les obstacles) vont toujours tout droit.

**Notions apprises**
- **La navigation de Godot** : une `NavigationRegion3D` contient un `NavigationMesh` (la surface où l'on
  peut marcher). On le « cuit » (bake) à partir des formes de collision des StaticBody3D, en gardant une
  marge de 0,5 m (le rayon d'un ennemi) autour des obstacles.
- **Demander un chemin** : `NavigationServer3D.map_get_path(carte, départ, arrivée, true)` renvoie la liste
  des points à suivre. L'ennemi vise le prochain point ; une fois à moins de 0,4 m, il passe au suivant.
- **Ne pas tout recalculer à chaque image** : le chemin est gardé 0,25 s avant d'être recalculé.

---

## Étape 78 (peaufinage n° 44 et 49) : Les ennemis sortent de terre

**Ce qu'on a fait**
- Avant, les ennemis apparaissaient d'un coup, sans prévenir, parfois juste à côté de toi.
- Maintenant, chaque ennemi **sort de terre** en 0,9 s : un **cercle de sa couleur** se resserre au sol,
  puis son corps grandit avec un petit « pop ». Pendant ce temps, il ne bouge pas, n'attaque pas et ne
  peut pas être touché.
- Les vagues apparaissent aux points d'apparition situés à **au moins 5 m** de toi (s'il y en a).
- Les **créatures invoquées** (loups, squelettes...) et les boss ont le même effet.

**Notions apprises**
- **Un état de plus, sans toucher aux autres** : tant que `temps_apparition` est positif, l'ennemi
  s'arrête au début de `_physics_process()` (« return ») : son comportement habituel ne s'exécute pas.
- **Un Tween** anime une propriété toute seule : ici la taille du corps (`scale`), après une attente
  (`tween_interval`). `TRANS_BACK` fait dépasser un peu la taille finale avant d'y revenir.
- **Un effet qui se détruit tout seul** : le cercle compte son temps et appelle `queue_free()` à la fin.

---

## Étape 79 (peaufinage n° 45 et 46) : Un archer plus malin, une vraie flèche

**Ce qu'on a fait**
- L'archer ne recule plus **dans un mur** : s'il n'a pas de place derrière lui, il part de biais.
  Le nécromancien fuit de la même façon.
- Il ne tire plus **à travers un pilier** : s'il ne te voit pas, il se déplace (en contournant
  l'obstacle) jusqu'à te voir.
- Sa flèche a enfin une **forme de flèche** : une tige en bois, une pointe rouge qui brille, des plumes.

**Notions apprises**
- **Un rayon invisible** (`PhysicsRayQueryParameters3D` + `intersect_ray`) : on demande au moteur
  physique le premier objet rencontré entre deux points. Un StaticBody3D (mur, pilier) = la vue est
  bouchée ; un autre ennemi est ignoré (on relance le rayon en l'excluant).
- **Tester une direction sur la carte de navigation** : `map_get_closest_point()` donne le point
  de la carte le plus proche. S'il est loin du point voulu, c'est qu'il y a un mur ou un pilier.
- **Essayer plusieurs directions dans l'ordre** : tout droit, puis 45°, 90°, 135° d'un côté et de l'autre.

---

## Étape 80 (peaufinage n° 47) : Le loup-garou bondit vraiment

**Ce qu'on a fait**
- Pendant sa course en cercle, le loup-garou court **penché en avant, par petits bonds** (un galop).
- Avant la ruée, il se **ramasse** : tassé et penché, prêt à bondir. Pendant le bond, il s'**étire
  presque à l'horizontale** ; en retombant, il s'**écrase** un instant puis reprend sa forme.
- Les chiffres (vitesse, dégâts, rythme) ne changent pas.

**Notions apprises**
- **Animer avec des formes simples** : sans modèle 3D, on change seulement la capsule du corps :
  son inclinaison (`rotation.x`), sa forme (`scale` : plus large et moins haute = tassée) et sa
  hauteur (`position.y`, avec `absf(sin(...))` pour des petits bonds réguliers).
- **Revenir à la normale une seule fois** : la variable `corps_anime` retient qu'on a changé l'allure
  du corps ; quand la course ou la ruée se termine, `_redresser_corps()` remet tout en place.

---

## Étape 81 (peaufinage n° 51) : Le ressenti des coups

**Ce qu'on a fait**
- **Micro-pause** : à chaque coup qui touche au corps à corps, le jeu se fige une fraction de seconde
  (un peu plus pour un gros coup, et quand tu es touché). Ça donne du poids aux coups.
- **Tremblement de l'écran** : aux gros coups, aux explosions et quand tu es touché. Une case
  « Tremblement de l'écran » dans le menu Pause permet de le couper (le réglage est sauvegardé).
- **Flash blanc** : un ennemi touché devient bien blanc un instant.
- **Ralenti** : quand le dernier ennemi d'une salle tombe (ou un boss), un court ralenti.
- Les mannequins du bac à sable ont aussi la micro-pause, pour tester.

**Notions apprises**
- **`Engine.time_scale`** règle la vitesse de tout le jeu (1 = normal, 0,3 = au ralenti). Un autoload
  (`Ressenti`) décide de cette vitesse à chaque image, d'après la fin prévue de la micro-pause et du
  ralenti, comptée en **temps réel** (`Time.get_ticks_msec()`), sinon le ralenti se ralentirait lui-même.
- **`process_mode = ALWAYS`** : un nœud qui continue de tourner même quand le jeu est en pause.
- **Trembler sans bouger la caméra** : `h_offset` et `v_offset` décalent seulement l'image ; le tremblement
  diminue tout seul et on utilise son carré (doux quand il est petit, net quand il est fort).
- **`material_overlay`** : un second matériau posé par-dessus le premier (ici un voile blanc).

---

## Étape 82 (peaufinage n° 52 et 53) : Des portes plus claires

**Ce qu'on a fait**
- Pendant sa première seconde, une porte reste **terne** (elle ne marche pas encore), puis elle
  **s'illumine** peu à peu : on voit quand elle devient utilisable.
- Si une porte s'ouvre **juste sous toi**, plus besoin d'en sortir et d'y revenir : reste **1 seconde**
  dessus. Un anneau se remplit au sol et la porte affiche « reste dessus ». Si tu en sors, l'attente
  s'annule (et tu pourras y revenir normalement).
- Les sujets 48 (Glacier : chiffres gardés) et 50 (icônes : plus tard, avec le style graphique) sont
  notés dans le peaufinage. Les sujets 39 à 53 sont tous traités.

**Notions apprises**
- **Entrer et sortir d'une zone** : une `Area3D` émet `body_entered` quand un corps y entre, et
  `body_exited` quand il en sort. En écoutant les deux, on sait si le joueur est resté dessus.
- **Un compteur qui se remplit** : `temps_dessus` augmente à chaque pas ; l'anneau grandit avec
  `scale` (de 0 à 1) ; à 1 seconde, la porte s'ouvre.

---

## Étape 83 : Les orbes d'eau soignent deux fois moins

**Ce qu'on a fait**
- Une orbe d'eau ramassée rend maintenant **2 PV** (au lieu de 4).

**Notions apprises**
- **La valeur par défaut d'un script** : la scène de l'orbe ne change pas « Soin » ; c'est donc la valeur
  écrite dans le script (`@export var soin: float = 2.0`) qui compte pour toutes les orbes.

---

## Étape 84 : Des monstres deux fois plus solides

**Ce qu'on a fait**
- Les **points de vie de tous les monstres** sont doublés, boss et mini-boss compris (ex. archer 50,
  golem 240, loup-garou 2700, Vampire 3000). Le reste (multiplicateur du monde, +5 % par salle) s'y ajoute.

**Notions apprises**
- **Les scènes héritées** : l'élémentaire de feu et celui de foudre ne changent pas les PV de
  l'élémentaire de base : en doublant la base (`elementaire.tscn`), on les double aussi.

---

## Étape 85 : L'objet Source vive

**Ce qu'on a fait**
- Nouvel objet **💙 Source vive** (90 or ; 35 Essence chez la Collectionneuse) : chaque fois que tu es
  **soigné**, une **goutte d'eau** jaillit de toi et file vers l'ennemi le plus proche (6 dégâts).
- Pour ne pas créer des dizaines de gouttes (Sangsue...), il faut au moins 0,3 s entre deux gouttes.

**Notions apprises**
- **Un nouveau crochet** : `quand_soigne(joueur, montant)` dans `Objet`. Le joueur l'appelle pour chacun
  de ses objets dans `soigner()` (par où passent tous les soins). Les autres objets n'en font rien.
- **`call_deferred`** : un soin arrive souvent pendant le calcul des collisions (une orbe ramassée) ;
  on lance la goutte juste après, quand Godot permet d'ajouter un objet qui détecte les collisions.

---

## Étape 86 : La Fureur du loup-garou

**Ce qu'on a fait**
- Chaque fois qu'un des loups invoqués par le loup-garou est vaincu, il gagne **1 cumul de Fureur** :
  **+15 % de vitesse de déplacement et d'attaque** par cumul, **10 cumuls au plus** (+150 %),
  jusqu'à la fin du combat. Il prend une teinte rouge et affiche « Fureur ! ».

**Notions apprises**
- **Un statut sur un ennemi, posé par lui-même** : la Fureur est un `Statut` comme la brûlure
  (`donnees/statuts/fureur.tres`), avec 10 cumuls et une très longue durée.
- **Un réglage de plus, utile à tous** : `vitesse_par_cumul` compte les facteurs de vitesse une fois par
  cumul (1 + 0,15 × cumuls). Et les ennemis suivent maintenant `facteur_vitesse_attaque` : leurs phases
  d'attaque (préparation, coup, récupération) passent plus vite.
- **Écouter la mort d'un autre** : en invoquant un loup, le boss branche le signal `mort` des points de
  vie du loup sur sa propre fonction `_quand_invocation_meurt()`.

---

## Étape 87 : Les tireurs se mettent à l'abri

**Ce qu'on a fait**
- Après chaque tir, l'**archer** et l'**esprit du blizzard** courent se cacher derrière le mur ou le pilier
  le plus proche, y restent 2,5 s, puis ressortent pour tirer. Le **nécromancien** fait de même après avoir
  relevé ses squelettes (3 s). S'il n'y a aucun abri près d'eux, ils gardent leurs distances comme avant.
- Rappel : depuis l'étape 77, tous les ennemis qui marchent **contournent les murs et les piliers** pour
  venir t'attaquer (calcul de chemin).
- Le document de design affiche maintenant les PV doublés des ennemis du Glacier et de la Crypte.

**Notions apprises**
- **Chercher un abri** : on essaie 64 points autour de l'ennemi (16 directions × 4 distances). On garde
  ceux qui sont sur la carte de navigation (pas dans un mur), pas trop près du joueur, et d'où un rayon
  invisible vers le joueur est **bouché** par un mur ou un pilier. Le plus proche gagne.
- **Partager une fonction** : `_vue_degagee(départ, arrivée)` sert à la fois à « est-ce que je vois le
  joueur ? » et à « cet endroit est-il caché ? ».

---

## Étape 88 : M le Maudit

**Ce qu'on a fait**
- Une nouvelle **embuscade** : quand tu touches une porte pour quitter une salle (sauf celle du boss), il y a
  **1 chance sur 20** que les portes disparaissent : « **« M le Maudit » vous attaque !** », en grand et en rouge.
- **M le Maudit** est un boss violet sombre qui garde ses distances. Ses trois attaques :
  - des **zones maudites** au sol, qui te **ralentissent** et **explosent** 3 s après leur apparition ;
  - un **rayon** continu pendant 3 s, qui te suit lentement (les piliers l'arrêtent), puis 2 s de repos ;
  - **2 à 5 téléportations** de suite, avec une **boule d'énergie** lancée sur toi à chaque fois.
- Toutes ses attaques posent l'**Anti-soin** : aucun soin pendant 4 s (renouvelé à chaque coup).
- Vaincu, il laisse un **coffre au trésor** et les portes reviennent.

**Notions apprises**
- **Un nouvel effet par les données** : l'Anti-soin est un `Statut` avec une nouvelle case `bloque_soins`.
  Il est porté par un `Element` « Malédiction » : on l'ajoute aux « Elements » de chaque attaque de M, et
  la chaîne habituelle (attaque → coup → statut) fait le reste.
- **Une fonction qui répond** : `Joueur.soigner()` renvoie maintenant vrai ou faux (le soin a-t-il eu lieu ?).
  Les orbes, les objets et la fontaine n'affichent leur « +PV » vert que si c'est vrai.
- **Attendre dans une fonction** : `await get_tree().create_timer(1.0).timeout` met la fonction en pause
  1 seconde (le temps de voir M tomber), puis elle continue : le coffre, puis les portes.
- **Réutiliser plutôt que copier** : l'ouverture des portes est devenue une fonction (`_ouvrir_portes()`),
  appelée à la fin de la salle ET après la victoire contre M.

---

## Étape 89 : Une Boule de feu plus forte, mais plus lente à revenir

**Ce qu'on a fait**
- La **Boule de feu** fait **+50 % de dégâts** (30 au lieu de 20 ; éclats du niveau 3 : 12 au lieu de 8),
  mais sa **recharge passe à 12 s** (au lieu de 4), à ses 3 niveaux.

**Notions apprises**
- **Un fichier par niveau de sort** : il faut changer les trois (`boule_de_feu.tres`, `_2`, `_3`), et la
  description du trésor de sort qui répète les chiffres.

---

## Étape 90 : La Baguette vorace raccourcit la recharge du sort

**Ce qu'on a fait**
- La **Baguette vorace** ne rend plus une utilisation : chaque ennemi que tu achèves retire de l'attente
  de ton sort **30 % de sa recharge** (Boule de feu, 12 s de recharge : 3,6 s de moins par ennemi).

**Notions apprises**
- **Faire évoluer un objet sans tout casser** : le script garde son ancien réglage (`utilisations`, mis à 0)
  et en gagne un nouveau (`reduction_recharge`). Un autre objet pourrait combiner les deux.

---

## Étape 91 : Plus de sorts dans les trésors

**Ce qu'on a fait**
- Les coffres ne proposent plus de **sorts**, seulement des **objets**. Ton sort est celui que tu as choisi
  chez le maître d'armes, pour toute la partie.
- Au pupitre du bac à sable, les 4 sorts restent dans la liste « trésors » pour pouvoir les tester.

**Notions apprises**
- **Un catalogue, c'est une liste** : retirer les sorts du fichier `catalogue_tresor.tres` suffit. Pour le
  bac à sable, un nouveau petit catalogue (`catalogue_sorts.tres`) les regroupe.

---

## Étape 92 : Le Tourbillon de feu ne laisse sa zone que s'il touche

**Ce qu'on a fait**
- Le **Tourbillon de feu** (attaque chargée de l'épée avec le feu) ne laisse plus sa zone de feu à chaque
  fois : seulement s'il **touche au moins un ennemi** (ou un mannequin dans le bac à sable).

**Notions apprises**
- **Déplacer une action au bon moment** : la zone n'est plus posée quand le coup part, mais au moment où
  il touche sa première cible (quand la liste `cibles_touchees` est encore vide).

---

## Étape 93 : Les invocations tombent avec leur boss

**Ce qu'on a fait**
- Quand un boss ou un mini-boss est vaincu, **toutes les créatures qu'il a invoquées s'effondrent** en même
  temps que lui (loups du loup-garou, créatures du mini-boss, corbeaux du Vampire...).

**Notions apprises**
- **Compléter un comportement hérité** : `Boss._mourir()` appelle d'abord `super()` (la mort habituelle d'un
  ennemi), puis fait s'effondrer chaque nœud du groupe « invocations ». Le nécromancien faisait déjà pareil
  avec ses squelettes.

---

## Étape 94 : Le combo du vent attire, puis repousse

**Ce qu'on a fait**
- Avec le **vent sur le combo**, les **deux premiers coups attirent** les ennemis vers toi, et le **troisième
  les repousse** loin (comme avant). On regroupe les ennemis, puis on les chasse d'un coup.

**Notions apprises**
- **Un recul négatif** : le recul pousse l'ennemi dans le sens du coup (du joueur vers lui). Avec une valeur
  négative, il part dans l'autre sens : vers le joueur.
- **Un réglage de l'élément** (`attraction_combo` dans `vent.tres`), lu par le joueur dans `preparer_coup()`,
  APRÈS les objets (pour qu'un objet de vent ne vienne pas l'annuler).

---

## Étape 95 : La Roulade tempête va deux fois plus loin

**Ce qu'on a fait**
- Avec l'objet **Roulade tempête**, la roulade parcourt **8 m au lieu de 4**. Elle dure aussi un peu plus
  longtemps (0,49 s au lieu de 0,35), pour ne pas devenir trop rapide à suivre des yeux.

**Notions apprises**
- **Un objet qui change une caractéristique** : en le prenant (`appliquer()`), il multiplie la `distance` et
  la `duree` du composant Roulade du joueur. Comme le joueur est recréé à chaque partie, l'effet ne dure que
  la partie.

---

## Étape 96 : Deux nouveaux objets, Marteau sonnant et Chandelle infernale

**Ce qu'on a fait**
- **🔨 Marteau sonnant** (90 or ; 35 Essence) : les **étourdissements** que tu poses sur les ennemis durent
  **2 fois plus longtemps** (la foudre : 2 s au lieu de 1).
- **🕯 Chandelle infernale** (90 or ; 35 Essence) : la **brûlure** peut monter jusqu'à **20 cumuls** au lieu
  de 10. L'étiquette au-dessus de l'ennemi affiche « Brûlure 15/20 ».

**Notions apprises**
- **Réutiliser un script d'objet** : le Marteau sonnant est un `ObjetDureeStatuts`, comme le Sablier, avec une
  case de plus (« seulement les étourdissements »).
- **Un dictionnaire** (`multiplicateurs_cumuls`) : il associe une clé (le tag du statut, `&"brulure"`) à une
  valeur (× 2). Le composant Statuts de l'ennemi le lit quand le joueur pose un malus.

---

## Étape 97 : Abandonner la partie

**Ce qu'on a fait**
- Dans le **menu Pause**, pendant une partie, un bouton **« Abandonner la partie »**. Au premier appui, il
  demande de confirmer ; au second, l'écran de fin « **Partie abandonnée** » s'affiche avec les
  statistiques, puis on revient au hub. L'Essence déjà gagnée est gardée.

**Notions apprises**
- **Une confirmation simple** : le texte du bouton change au premier appui ; le second appui (quand le texte
  est celui de la confirmation) déclenche l'abandon. Le texte est remis à zéro à chaque ouverture du menu.
- **Réutiliser l'écran de fin** : `_afficher_fin(titre, couleur)` sert pour la mort, la victoire, et l'abandon.

---

## Étape 98 : Le Vampire appelle ses corbeaux et festoie

**Ce qu'on a fait**
- La **nuée** du Vampire est encore plus rapide (32 m/s au lieu de 22) et part plus vite (0,25 s).
- Une fois énervé, deux nouveaux pouvoirs :
  - l'**Appel des corbeaux** : il devient **intangible 3 s** (presque transparent) et fait venir **5 corbeaux** ;
    il les rappelle quand il n'en reste plus ;
  - le **Festin de sang** : blessé, il se **téléporte à côté d'un de ses corbeaux** et **se régénère de
    20 PV par seconde**, jusqu'à ce que sa vie soit pleine... ou qu'un de tes coups le touche (« Festin
    interrompu ! »).

**Notions apprises**
- **Réutiliser l'invocation des boss** : les corbeaux passent par les réglages « Invocation » du boss
  (créatures, nombre, recharge). Le Vampire remplace seulement `_invoquer()` pour devenir intangible après.
- **Comparer avant et après** : pour savoir si un coup a vraiment blessé le Vampire (et pas traversé un
  corps intangible), on note sa vie avant `super(coup)`, puis on compare.
- **Une attaque « sans fin »** : la durée active du festin est très longue (999 s) ; c'est le code qui
  l'arrête (vie pleine, ou coup reçu) en passant à la récupération.

---

## Étape 99 : La maison de monstres donne un trésor

**Ce qu'on a fait**
- À la fin d'une **maison de monstres** (hors salle au trésor), c'est maintenant un **coffre au trésor** qui
  apparaît, à la place du coffre de statistique. Dans une salle au trésor : toujours 2 coffres au trésor.

**Notions apprises**
- **Changer une récompense sans toucher au code** : il suffit de changer la scène choisie dans le fichier de
  l'événement (`maison_de_monstres.tres`, réglage « Coffre Sans Tresor »).

---

## Étape 100 : L'Allonge rejoint les bonus généraux

**Ce qu'on a fait**
- L'amélioration **🎯 Allonge** (attaque chargée 50 % plus loin) est maintenant proposée derrière la carte
  **« Général »** de la montée de niveau, avec Vigueur, Puissance, Agilité et Concentration. Elle ne se
  prend qu'une fois (elle n'est pas cumulable).

**Notions apprises**
- **Une case pour ranger** : `dans_general`, cochée dans `allonge.tres`, et une fonction `est_general()` que
  le HUD utilise pour trier les bonus (les bonus généraux répondent toujours « oui »).

---

## Étape 101 : La Fureur retombe

**Ce qu'on a fait**
- La **Fureur** (+15 % de vitesse et d'attaque par cumul, 10 au plus) **perd 1 cumul toutes les 3 secondes**.
  Le loup-garou, qui gagne un cumul à chaque loup vaincu, se calme donc peu à peu.

**Notions apprises**
- **Un statut qui s'use** : un nouveau réglage, `perte_cumul_intervalle` (3 s pour la Fureur). Chaque statut
  actif garde son propre compte à rebours ; à zéro cumul, il disparaît.

---

## Étape 102 : La Surcharge électrise les coups

**Ce qu'on a fait**
- Pendant la **Surcharge**, chaque coup (arme, projectile, sort) pose **1 charge de foudre en plus** ; un coup
  qui n'avait pas la foudre la pose (1 charge). À 5 charges, l'ennemi est étourdi.

**Notions apprises**
- **Un statut qui modifie les coups de son porteur** : le statut Surcharge a maintenant un « élément des
  coups » (la foudre). Le joueur demande à ses statuts, dans `preparer_coup()`, quels éléments ajouter.

---

## Étape 103 : Le bonus Maîtrise élémentaire

**Ce qu'on a fait**
- Un 5e bonus simple derrière la carte « Général » (et dans le coffre de statistique) : **🌟 Maîtrise
  élémentaire**, **+15 % de dégâts aux sorts** et aux **effets des éléments** (brûlure, gouttes, orbes,
  éclats...). Cumulable sans limite.
- Les orbes d'eau qui touchent un ennemi passent maintenant par `preparer_coup()` comme les autres coups du
  joueur : les bonus de dégâts s'y appliquent aussi.

**Notions apprises**
- **Où appliquer un bonus** : les coups directs passent par `Joueur.preparer_coup()` (on y reconnaît un sort
  avec `par_sort`, et un effet d'élément avec `partie = -1`) ; les dégâts dans le temps passent par le
  composant Statuts de l'ennemi (`_infliger_degats`).

---

## Étape 104 : Éclat de rage et Aimant brutal

**Ce qu'on a fait**
- **💥 Éclat de rage** (90 or ; 35 Essence) : chaque fois que tu **étourdis** un ennemi, tu gagnes **1 cumul
  de Fureur** (+15 % de vitesse de déplacement et d'attaque par cumul, 10 au plus, -1 toutes les 3 s).
- **🧲 Aimant brutal** (90 or ; 35 Essence) : chaque ennemi que tu **déplaces** (repoussé ou attiré par le
  vent, la Bourrasque, la Roulade tempête, ou un coup très fort) subit **20 dégâts**.

**Notions apprises**
- **Un même statut pour tous** : la Fureur du loup-garou sert aussi au joueur ; le composant Statuts du joueur
  applique déjà les vitesses de ses statuts.
- **Un nouveau crochet** : `quand_ennemi_deplace`. Le coup de 20 dégâts n'a ni recul ni élément : il ne
  « déplace » pas, donc il ne relance pas l'objet (pas de boucle sans fin).

---

## Étape 105 : La mort du boss de monde termine la salle

**Ce qu'on a fait**
- Quand le **boss d'un monde** (loup-garou, Vampire...) tombe, **tous les ennemis encore présents**
  s'effondrent avec lui : la salle est aussitôt terminée (portail vers le monde suivant, ou victoire).
  (Les mini-boss, eux, ne font tomber que leurs propres invocations.)

**Notions apprises**
- **Passer une information de la partie au boss** : la partie dit à la salle « tu es la salle du boss »
  (`salle_du_boss`), et la salle le dit au boss qu'elle fait apparaître (`fin_de_salle_a_sa_mort`).

---

## Étape 106 : Des ralentis selon les dégâts, des gros chiffres pour les gros coups

**Ce qu'on a fait**
- Les **micro-pauses** (le jeu qui se fige un instant) sont plus discrètes : rien pour les petits coups, et
  de plus en plus longues avec les **dégâts du coup** (jusqu'à 0,07 s pour 100 dégâts). Pareil pour les
  coups reçus et pour le tremblement de l'écran.
- Les **chiffres de dégâts** grandissent avec les dégâts : un coup de 150 s'affiche 2,2 fois plus grand.

**Notions apprises**
- **Une règle « proportionnelle »** : `(dégâts - seuil) / (très gros - seuil)`, bornée entre 0 et 1, donne
  une « force » qui multiplie la durée de la pause, le tremblement ou la taille du texte.

---

## Étape 107 : Le Combat doré

**Ce qu'on a fait**
- Un nouveau type de salle dans les 3 mondes : le **Combat doré** (porte dorée). C'est un combat difficile
  (plus d'ennemis, expérience × 1,5), mais ses ennemis lâchent **2 fois plus d'or**.

**Notions apprises**
- **Un type de salle = un fichier** : `combat_dore.tres` est une copie de `combat_difficile.tres` avec un
  réglage de plus, `multiplicateur_or`, appliqué par la salle à chaque ennemi qu'elle fait apparaître. On
  l'ajoute ensuite à la liste « Types Au Choix » de chaque monde.

---

## Étape 108 : Le coffre-fort de Midas

**Ce qu'on a fait**
- Une **salle spéciale** : le **Coffre-fort de Midas** (porte dorée). Une fois sur vingt, elle remplace une
  des portes (jamais celle du boss). Pas de combat : **2 coffres au trésor**, et le **trésor de Midas**, un
  coffre doré qui laisse choisir **n'importe quel objet** des trésors (pas encore possédé), dans une liste.
- Une **boîte de dialogue** réutilisable (titre, message, boutons) : elle sert à cette liste, et servira au
  Parieur.
- Au pupitre du bac à sable : « Poser : Coffre midas ».

**Notions apprises**
- **Une salle spéciale par les données** : la partie a une liste « Types Speciaux » ; chaque type a sa
  « Chance Speciale » (0,05). Après le tirage habituel des portes, chaque salle spéciale tente sa chance.
- **Une scène héritée de plus** : `coffre_midas.tscn` reprend le coffre, avec « Tout Proposer » coché et une
  boîte de dialogue au lieu de l'écran des 3 cartes.

---

## Étape 109 : La salle du Parieur

**Ce qu'on a fait**
- Une nouvelle **salle spéciale** (une fois sur vingt derrière une porte) : **le Parieur** te propose une
  partie de **pierre-feuille-ciseaux**.
  - Tu gagnes : **1 trésor**, ou **quitte ou double** (2 trésors... ou 3 mini-boss).
  - Il gagne : **2 mini-boss** surgissent ; vaincus, il propose une **revanche** (2 trésors ou 3 mini-boss),
    ou tu pars sans rien. Les 3 mini-boss vaincus rapportent aussi 2 trésors.
- Pendant les combats, les portes disparaissent, puis reviennent.

**Notions apprises**
- **Une machine à états** : le Parieur retient où on en est (`Etape` : accueil, combat, revanche, fini) et
  ce qui se joue (`Enjeu` : première manche ou quitte ou double). Chaque bouton de la boîte de dialogue
  appelle la fonction de l'étape suivante.
- **Qui gagne ?** `(joueur - parieur + 3) % 3` vaut 1 quand le joueur gagne : c'est le reste de la division
  (« modulo ») qui fait « tourner » Pierre → Feuille → Ciseaux → Pierre.
- **Compter les vaincus** : chaque mini-boss prévient le Parieur à sa mort (signal `mort`) ; à zéro, les
  portes reviennent.

**Correction (étape 109)** : la version web refusait le script du Parieur : une constante (`const`) ne peut
pas être fabriquée par un appel comme `PackedStringArray([...])`. On écrit maintenant une liste typée,
`const COUPS: Array[String] = ["Pierre", "Feuille", "Ciseaux"]`, convertie au moment de s'en servir.

---

## Étape 110 : M le Maudit, plus généreux et plus insaisissable

**Ce qu'on a fait**
- **M le Maudit** rapporte **2 fois plus d'expérience** (120 au lieu de 60).
- Ses **téléportations** vont maintenant de **2 à 8** de suite (au lieu de 2 à 5).

**Notions apprises**
- **Penser aux durées liées** : 8 téléportations espacées de 0,6 s prennent 4,8 s ; la « durée active » de
  l'attaque passe donc de 4 à 5,5 s pour qu'elles aient toutes le temps de partir.

---

## Étape 111 : Puissance pour l'arme seulement ; des cartes d'éléments plus courtes

**Ce qu'on a fait**
- Le bonus **🗡 Puissance** ne renforce plus que les **coups de l'arme** (corps à corps et arme de jet).
  Les sorts et les effets des éléments ont leur propre bonus : la Maîtrise élémentaire.
- À la montée de niveau, la carte d'un **élément** n'explique plus ce qu'il fait (nom et nombre
  d'améliorations seulement) : l'explication sera dans le **Lexique** du menu Pause.

**Notions apprises**
- **« sinon »** (`else`) : un coup est soit un coup de l'arme (Puissance), soit un sort ou un effet
  d'élément (Maîtrise élémentaire), jamais les deux.

---

## Étape 112 : Un ennemi vaincu emporte ses attaques

**Ce qu'on a fait**
- Quand un ennemi meurt, ses **projectiles encore en vol** (flèches, orbes de sang, boules d'énergie...) et
  ses **effets au sol** (zones maudites, ondes de choc) **disparaissent** aussitôt.

**Notions apprises**
- **Retrouver ce qu'un ennemi a lancé** : chaque projectile ou effet retient sa « source ». À sa mort,
  l'ennemi parcourt les groupes (projectiles, effets des ennemis) et supprime ceux dont il est la source.

---

## Étape 113 : L'Anneau des marées

**Ce qu'on a fait**
- Nouvel objet **💍 Anneau des marées** (90 or ; 35 Essence) : quand le **dernier coup du combo** touche un
  ennemi, **3 gouttes d'eau** jaillissent de lui (pour chaque ennemi touché) et filent vers les ennemis
  les plus proches.

**Notions apprises**
- **Une information de plus sur le coup** : `Coup.numero` (sa place dans le combo), rempli par
  `preparer_coup()`, pour que les objets sachent si c'est le dernier coup.

---

## Étape 114 : Trois nouvelles améliorations d'élément

**Ce qu'on a fait**
- **💎 Marée haute** (eau) : gouttes et orbes d'eau **+20 %** de dégâts.
- **☀ Fournaise** (feu) : brûlure **+20 %**.
- **💜 Haute tension** (foudre) : éclairs de l'Arc électrique **+20 %**.
  Elles apparaissent à la montée de niveau, avec les autres améliorations de leur élément.

**Notions apprises**
- **Étiqueter des attaques** : une « Categorie » sur une Attaque (&"eau" pour l'éclaboussure des gouttes et
  le coup de l'orbe) permet à une amélioration de les reconnaître, sans connaître chaque fichier.
- **Deux dictionnaires chez le joueur** : multiplicateurs par catégorie d'attaque et par statut. Le joueur
  les applique dans `preparer_coup()`, le composant Statuts dans les dégâts dans le temps.

---

## Étape 115 : Le voyageur D.D et Zango le Dozo

**Ce qu'on a fait**
- Deux nouveaux personnages dans le **hub** :
  - **le voyageur D.D** : il liste tous les objets ; tu peux en **retirer jusqu'à 3** de tes parties (on ne
    les trouve plus nulle part). Ta sélection est sauvegardée et tu peux la changer quand tu veux ;
  - **Zango le Dozo** : son **bestiaire** donne les PV et l'expérience de chaque ennemi, classés par monde,
    avec une page « Partout » pour M le Maudit.

**Notions apprises**
- **Sauvegarder une liste** : les chemins des objets retirés sont rangés dans le fichier de progression
  (`ObjetsRetires`, des fonctions `static`). Le catalogue les saute quand il propose des objets.
- **Lire une scène sans l'afficher** : pour connaître les PV d'un ennemi, Zango fabrique l'ennemi
  (`instantiate()`), lit ses réglages, puis le détruit aussitôt (`free()`), sans jamais l'ajouter au jeu.

---

## Étape 116 : Le Lexique

**Ce qu'on a fait**
- Le menu Pause a un 3e onglet, **« Lexique »** : les commandes, les gros coups, les niveaux, l'or, l'Essence,
  la difficulté, les **éléments**, les **statuts**, les **salles**, les **événements**, les **personnages du
  hub**, les **bonus et objets**.
- La description des éléments (enlevée des cartes de la montée de niveau) est maintenant ici.
- Il sera complété à chaque nouveauté du jeu.

**Notions apprises**
- **Des données plutôt que du code** : chaque explication est une petite ressource (`EntreeLexique` :
  catégorie, titre, emoji, texte) rangée dans `donnees/lexique.tres`. L'onglet se construit tout seul
  à partir de cette liste ; ajouter une explication, c'est ajouter une entrée.

**Correction (étape 115)** : la version web refusait le script de Zango : en parcourant une copie de liste
(`duplicate()`), Godot ne sait plus le type des éléments ; on l'écrit donc nous-mêmes
(`for scene: PackedScene in ...`, `var ennemi: Node = ...`).

---

## Étape 117 : Zango répond

**Ce qu'on a fait**
- Zango ne répondait pas : la version web refusait son script (erreur de typage corrigée juste après
  l'étape 116). Sans script, le personnage s'affiche avec son invite, mais rien n'écoute le bouton.
- Il est aussi un peu déplacé : sa zone de discussion touchait celle du maître d'armes, et un appui
  près des deux pouvait les déclencher ensemble.

**Notions apprises**
- **Un script refusé ne fait pas planter la scène** : le nœud est là, ses enfants aussi (l'invite
  « E ou B : parler » s'affiche), mais son code ne tourne pas. Quand un personnage « ne répond pas »,
  il faut d'abord chercher une erreur de script dans le journal (log) du jeu.

---

## Étape 118 : Le Baume du guérisseur

**Ce qu'on a fait**
- Nouvel objet **🩹 Baume du guérisseur** (coffres, Shopper ; 35 Essence chez la Collectionneuse) :
  chaque soin reçu rend **1 PV de plus**. Le « +PV » vert affiche le vrai total.

**Notions apprises**
- **Une fonction qui renvoie plus qu'un oui/non** : `Joueur.soigner()` renvoyait « vrai » si le soin avait
  eu lieu. Elle renvoie maintenant **le nombre de PV rendus** (0 s'il n'a pas eu lieu). Ceux qui soignent
  affichent ce nombre : ils n'ont pas besoin de connaître le Baume pour afficher le bon chiffre.

---

## Étape 119 : La Souplesse

**Ce qu'on a fait**
- Nouveau bonus général **🌿 Souplesse** (carte « Général » et coffre de statistique) : la roulade est
  **20 % plus rapide** : même distance, parcourue en moins de temps. Cumulable (+20 %, +40 %...).

**Notions apprises**
- **Diviser plutôt que modifier** : la roulade garde sa durée de base (`duree`) et une `rapidite`
  (1,2 = 20 % plus vite). Sa vraie durée est `duree / rapidite`. Les objets qui changent la durée
  (Roulade tempête) et ce bonus ne se gênent pas, dans n'importe quel ordre.

---

## Étape 120 : Deux salles au lieu du Combat doré

**Ce qu'on a fait**
- Le Combat doré est séparé en deux salles distinctes, dans les trois mondes :
  - **Combat doré** : les ennemis lâchent **2 fois plus d'or** ;
  - **Combat de sagesse** (porte bleu clair) : ils rapportent **1,5 fois plus d'expérience**.
- Les deux ont autant d'ennemis qu'un combat normal (le Combat difficile reste celui qui en a plus).

**Notions apprises**
- **Une salle = un fichier** : chaque type de salle (`TypeSalle`) est une ressource avec ses réglages
  (vagues, multiplicateurs d'or et d'expérience, poids pour le tirage). Créer une salle, c'est copier
  un fichier, changer quelques nombres, et l'ajouter à la liste `types_au_choix` du monde.

---

## Étape 121 : Des cartes d'élément plus courtes

**Ce qu'on a fait**
- Les 12 bonus d'élément (Combo de feu, Vague chargée, Spéciale d'eau...) n'ont plus qu'une phrase :
  ce qu'ils font. Le détail des statuts (Brûlure, charges de foudre, Mouillé) est dans le **Lexique**.

**Notions apprises**
- **Un texte à un seul endroit** : le détail d'un statut était recopié dans 3 cartes ; s'il changeait,
  il fallait penser à corriger les 3. Maintenant il n'est écrit qu'une fois, dans le Lexique.

---

## Étape 122 : Les familles d'objets

**Ce qu'on a fait**
- Chaque objet appartient à une **famille** : **Feu**, **Eau**, **Vent**, **Foudre** ou **Neutre**.
- Elle est écrite sur sa carte (« OBJET · FEU »), l'onglet « Objets » du menu Pause range les objets par
  famille (un titre par famille), et le voyageur D.D les liste dans cet ordre (« Feu · 👢 Bottes de braise »).

**Notions apprises**
- **Réutiliser une ressource** : la famille d'un objet est simplement l'**élément** (`feu.tres`...) ; son nom
  et son emoji servent au titre. « Neutre » = pas d'élément (la case reste vide).
- **Trier avec sa propre règle** : `sort_custom()` reçoit une petite fonction qui dit si `a` passe avant `b`
  (ici : d'abord le rang de la famille, puis le nom).

---

## Étape 123 : Des ennemis 20 % plus solides

**Ce qu'on a fait**
- Les **points de vie de tous les ennemis** augmentent de **20 %**, boss de monde, mini-boss et M le Maudit
  compris (ex. ennemi de base 96, archer 60, golem 288, loup-garou 3240, Vampire 3600, M le Maudit 1200).
  Le multiplicateur du monde et le +5 % par salle s'y ajoutent toujours. Le bestiaire de Zango suit tout seul.

**Notions apprises**
- **Changer un réglage dans beaucoup de fichiers** : chaque ennemi a ses PV dans sa scène (nœud
  `PointsDeVie`, réglage `maximum`). Un petit programme les a tous multipliés par 1,2 d'un coup ;
  les scènes héritées (élémentaires de feu et de foudre) suivent leur scène de base.

---

## Étape 124 : Des ennemis qui frappent plus fort au fil de la partie

**Ce qu'on a fait**
- Les **dégâts des ennemis** montent de **+2 % par salle traversée** : à peine visible d'une salle à
  l'autre, mais +12 % au premier boss et +40 % vers la 20e salle. Tous les ennemis sont concernés (boss,
  mini-boss, M le Maudit, créatures invoquées), et tous leurs dégâts (coups, flèches, zones, brûlures...).
- Le Lexique (« La difficulté ») et le bestiaire de Zango le disent.

**Notions apprises**
- **Un seul endroit pour appliquer une règle** : chaque ennemi garde son `multiplicateur_degats`, mais c'est
  le **joueur** qui l'applique quand il est touché (`recevoir_coup`). Ainsi, toutes les attaques (épée,
  flèche, onde de choc, zone maudite...) sont concernées sans modifier chacune d'elles.
- **`is_instance_valid()`** : vérifie qu'un nœud existe encore (une brûlure peut durer après la mort de
  l'ennemi qui l'a posée).

---

## Étape 125 : Une récompense après le boss d'un monde

**Ce qu'on a fait**
- Quand le boss d'un monde est vaincu (Ruines, Glacier), un **coffre de statistique** apparaît devant le
  portail : il propose **un bonus général au choix** (Vigueur, Puissance, Souplesse...).

**Notions apprises**
- **Réutiliser une scène** : ce coffre existait déjà (fin d'une maison de monstres). La partie a juste un
  nouveau réglage, `scene_coffre_boss`, rempli dans `partie.tscn` avec cette scène.

---

## Étape 126 : La Fureur retombe moins vite

**Ce qu'on a fait**
- La Fureur perd toujours **1 cumul toutes les 3 s**, mais **chaque cumul gagné relance ces 3 s** : un cumul
  tout juste gagné ne peut plus retomber aussitôt.
- Le **loup-garou** gagne **2 cumuls de Fureur** par loup vaincu (au lieu d'1) : il faut d'autant plus viser
  le boss que ses loups.

**Notions apprises**
- **Un compte à rebours qu'on relance** : chaque statut actif garde son `temps_avant_perte`. Avant, il
  tournait sans s'arrêter : un cumul gagné à 2,9 s pouvait être perdu à 3 s. Maintenant, chaque gain le
  remet à 3 s.
- **Un nouveau réglage plutôt qu'un chiffre écrit dans le code** : `Boss.cumuls_fureur_par_invocation`
  (1 par défaut, 2 dans `loup_garou.tscn`).

---

## Étape 127 : La Surcharge change la vitesse en dégâts

**Ce qu'on a fait**
- Pendant la **Surcharge**, tous tes coups gagnent **10 % de ta vitesse de déplacement en dégâts** :
  à 30 % de vitesse en plus (la Surcharge seule), **+13 % de dégâts** ; avec l'Agilité ou la Fureur, plus.
  Les 3 niveaux du sort en profitent.

**Notions apprises**
- **Calculer une valeur à un seul endroit** : la vitesse de déplacement du joueur (bonus d'Agilité × statuts)
  est maintenant donnée par `_facteur_vitesse_deplacement()`. La marche et le bonus de dégâts l'utilisent
  tous les deux : ils ne peuvent pas « se désaccorder ».

---

## Étape 128 : Trois prises pour Marée haute, Fournaise et Haute tension

**Ce qu'on a fait**
- **Marée haute**, **Fournaise** et **Haute tension** peuvent être choisies **3 fois** chacune à la montée de
  niveau. Chaque prise ajoute **+20 %** (+20 %, puis +40 %, puis +60 %). Après la 3e, elles ne sont plus
  proposées. L'inventaire affiche « ×2 », « ×3 ».

**Notions apprises**
- **Compter dans une liste** : `bonus_obtenus.count(self)` dit combien de fois le joueur a pris ce bonus.
  La fonction `est_disponible()` de ces améliorations le compare à `prises_max` (3).
- **Additionner plutôt que multiplier** : 1,2 × 1,2 × 1,2 donnerait +73 % ; on ajoute +0,2 à chaque prise
  pour arriver à +60 %, plus simple à comprendre.

---

## Étape 129 : L'épée perd le Revers et le Fauchage

**Ce qu'on a fait**
- Les coups **Revers** et **Fauchage** sont supprimés de l'épée.
- Le combo de départ n'a plus que **2 coups : Taille, puis Coup puissant**. Le 3e emplacement se remplit
  chez le **maître d'armes**, avec un coup débloqué (Fente, Moulinet, Écrasement, puis les nouveaux coups
  des étapes suivantes).

**Notions apprises**
- **Supprimer un fichier sans casser la sauvegarde** : le combo choisi est sauvé sous forme de chemins de
  fichiers (`res://donnees/armes/epee/revers.tres`...). Au chargement, `Progression.combo_choisi()` ne garde
  que les chemins qui correspondent à un coup débloqué : un fichier disparu est simplement ignoré. Une
  sauvegarde « Taille, Revers, Coup puissant » devient donc « Taille, Coup puissant ».
- **`git rm`** : supprime un fichier ET dit à git de noter cette suppression dans le prochain commit.

---

## Étape 130 : Nouveau coup d'épée, la Percée

**Ce qu'on a fait**
- **Percée** (débloquée à **320 utilisations**) : un estoc en ligne droite, **4 m de long et 0,8 m de large**,
  qui touche **tous les ennemis alignés**. 11 dégâts, un peu lent à partir.
- Chez le maître d'armes, un coup qui a un effet spécial l'affiche en 3e ligne (« Touche tous les ennemis
  alignés. »), et un coup en ligne affiche « 11 dégâts · ligne de 4 m ».

**Notions apprises**
- **Réutiliser un réglage existant** : la zone en rectangle (`largeur_rectangle`) servait déjà à la morsure
  du loup-garou. La Percée n'a demandé **aucun nouveau code** de combat : juste un fichier
  `donnees/armes/epee/percee.tres` et une ligne dans `epee.tres`. C'est l'intérêt des données (« data-driven »).
- **Un nouveau champ de texte** : `Attaque.description` (vide pour les coups simples).

---

## Étape 131 : Nouveau coup d'épée, la Marque élémentaire

**Ce qu'on a fait**
- **Marque élémentaire** (débloquée à **400 utilisations**) : un coup faible (**5 dégâts**) qui pose
  **2 cumuls de plus** de chaque élément du combo (3 au lieu de 1). La brûlure monte vite, le Mouillé
  éclate plus tôt, les charges de foudre étourdissent plus vite.
- Sans élément sur le combo, il ne pose rien : c'est un vrai choix de le prendre.

**Notions apprises**
- **Encore un coup sans nouveau code** : le réglage `cumuls_en_plus` existait déjà (pour le Torrent niv. 2).
  `Attaque.creer_coup()` le recopie dans le coup, pour chaque élément de l'attaque ; l'ennemi touché
  pose alors 1 + 2 cumuls.

---

## Étape 132 : Nouveau coup d'épée, l'Onde tranchante

**Ce qu'on a fait**
- **Onde tranchante** (débloquée à **500 utilisations**) : la lame lance une **onde** en forme de croissant,
  qui **traverse les ennemis** sur 6 m (7 dégâts chacun). Elle porte les éléments du combo : une épée de feu
  enflamme à distance.
- Nouvelle petite scène : `acteurs/projectiles/onde_tranchante.tscn` (3 plaques claires et transparentes).

**Notions apprises**
- **Une épée qui tire** : un coup d'épée peut lancer un projectile, comme l'arme de jet. Il suffit de
  remplir `scene_projectile` dans le fichier du coup. Le code du combat sait déjà le faire.
- **`Transform3D` dans une scène** : les 9 premiers nombres disent comment l'objet est tourné, les 3
  derniers où il est placé. Les deux « ailes » sont tournées de 25° pour dessiner un croissant.
- **La transparence** : `transparency = 1` (alpha) dans le matériau, et une couleur dont le 4e nombre
  (0,75) dit l'opacité.

---

## Étape 133 : Nouveau coup d'épée, la Double entaille

**Ce qu'on a fait**
- **Double entaille** (débloquée à **600 utilisations**) : **2 frappes** rapides dans le même coup
  (2 × 6 dégâts). La lame fait l'aller, puis le retour. Chaque frappe pose l'élément du combo et réveille
  les objets « à chaque coup » (Fiole d'averse, Arc électrique...).
- Nouveau réglage des coups : **Nombre Frappes** (1 par défaut).

**Notions apprises**
- **Couper un temps en parts égales** : pendant le moment où le coup touche, on calcule
  `progression × nombre de frappes` (de 0 à 2) ; sa partie entière (0 ou 1) dit quelle frappe est en cours.
  Quand elle change, on vide la liste des cibles déjà touchées : chacune peut être touchée une 2e fois.
- **Un drapeau de plus** : avant, « la liste est vide » voulait dire « 1re cible touchée » (pour compter une
  utilisation). Avec 2 frappes, la liste se vide en cours de route : on garde donc à part un booléen
  `attaque_a_touche`, pour ne compter qu'une utilisation par coup.
- **L'opérateur `%` (modulo)** : `frappe % 2 == 0` veut dire « frappe paire » (l'aller), sinon le retour.

---

## Étape 134 : Nouveau coup d'épée, la Retraite tranchante

**Ce qu'on a fait**
- **Retraite tranchante** (débloquée à **700 utilisations**) : une frappe en arc large (140°, 9 dégâts)
  pendant laquelle le personnage **recule de 2,5 m**. On frappe, et on est déjà hors de portée de la riposte.

**Notions apprises**
- **Un nombre négatif pour aller dans l'autre sens** : `avancee` multiplie la direction du regard. Avec
  `-2.5`, la vitesse est tournée vers l'arrière. Le code ne l'acceptait que si elle était plus grande que 0 ;
  il suffisait d'écrire `!= 0.0` (« différent de 0 »).
- **`maxf(a, b)`** : le plus grand des deux nombres. `maxf(avancee, 0.0)` évite de dessiner au sol un
  « couloir de charge » à l'envers.

---

## Étape 135 : Nouveau coup d'épée, le Coup de pommeau

**Ce qu'on a fait**
- **Coup de pommeau** (débloqué à **850 utilisations**) : un tout petit coup (4 dégâts, 1,5 m) qui
  **étourdit 0,6 s**. Les ennemis qui résistent aux interruptions (boss, mini-boss, golem de glace) ne sont
  pas étourdis. L'**Éclat de rage** donne de la Fureur à chaque étourdissement, et le **Marteau sonnant**
  le fait durer 2 fois plus (1,2 s).
- Nouveau réglage des coups : **Statut Pose** (et sa durée). Le Lexique (Étourdi) en parle.

**Notions apprises**
- **Réutiliser un statut** : on n'a pas créé de nouvel « étourdissement ». Le coup pose le statut Étourdi
  déjà utilisé par la foudre (`donnees/statuts/etourdi.tres`). Tout ce qui réagit à l'Étourdi (objets,
  statistiques, étiquette au-dessus de l'ennemi) marche donc tout seul.
- **Éviter de « cacher » une variable** : dans `Ennemi`, une variable s'appelle déjà `attaque` (l'attaque
  de l'ennemi). Dans la nouvelle fonction, on nomme celle du coup `son_attaque`, pour ne pas les confondre.

---

## Étape 136 : Nouveau coup d'épée, la Traversée

**Ce qu'on a fait**
- **Traversée** (débloquée à **1000 utilisations**) : le personnage fait une **roulade invincible** vers
  l'ennemi le plus proche devant lui (jusqu'à 5 m), **passe à travers** et atterrit **dans son dos**. Il se
  retourne aussitôt et frappe (**15 dégâts**, arc de 140°). Sans ennemi devant, il roule de 3 m, puis frappe
  vers l'arrière.
- Les murs arrêtent toujours la roulade (on ne traverse que les ennemis).
- Nouveaux réglages des coups : **Traverse La Cible**, **Portee Traversee**, **Roulade Sans Cible**.

**Notions apprises**
- **Les exceptions de collision** : `add_collision_exception_with(autre)` dit à un corps d'ignorer un autre
  corps. On l'ajoute dans les deux sens (joueur → ennemi et ennemi → joueur), pour chaque ennemi, au
  début de la roulade ; on les retire toutes à la fin du coup (`remove_collision_exception_with`).
- **Toujours « ranger » ce qu'on a changé** : invulnérabilité et exceptions sont retirées à la fin du coup,
  mais aussi si le coup est interrompu (changement de salle, mort). Sinon le joueur pourrait rester
  invincible, ou traverser les ennemis pour toujours.
- **Atterrir derrière un gros ennemi** : on lit le rayon de sa forme de collision (une capsule de 0,9 m
  pour un boss, 0,45 m pour un ennemi normal) pour savoir où se poser.
- **`atan2()` pour se retourner** : regarder dans une direction `d`, c'est `atan2(-d.x, -d.z)` ; regarder
  dans la direction opposée, c'est `atan2(d.x, d.z)`.

---

## Étape 137 : Plus de Combat de sagesse

**Ce qu'on a fait**
- Les salles **Combat de sagesse** (expérience × 1,5) sont supprimées des 3 mondes, et du Lexique.
  Le **Combat doré** (or × 2) reste.

**Notions apprises**
- **Retirer un type de salle** : chaque monde (`donnees/mondes/*.tres`) a une liste `types_au_choix`.
  On enlève la salle de cette liste, puis la ligne `ext_resource` qui la chargeait, et enfin le fichier
  lui-même (`git rm`). Si on oubliait la liste, Godot chercherait un fichier qui n'existe plus.

---

## Étape 138 : Le téléporteur du trésor ne promet plus de sort

**Ce qu'on a fait**
- Au-dessus du téléporteur d'une **salle au trésor**, le texte dit maintenant « Des ennemis gardent un
  trésor (un objet) ». Les trésors ne donnent plus de sorts depuis longtemps : le texte était resté.

**Notions apprises**
- **Un texte dans les données** : la phrase affichée au-dessus d'une porte est la `description` du type de
  salle (`donnees/salles/tresor.tres`, et ses copies du Glacier et de la Crypte). La changer ne demande
  aucun code.

---

## Étape 139 : La zone du Tourbillon de feu brûle 4 fois moins vite

**Ce qu'on a fait**
- La zone de feu laissée par l'**attaque chargée** (Tourbillon de feu) pose un cumul de brûlure
  **toutes les 2 s** au lieu de toutes les 0,5 s. Les autres zones de feu (Boule de feu niv. 3, Bottes de
  braise) ne changent pas.
- L'**Écaille de dragon** soigne toujours toutes les 0,5 s dans cette zone.

**Notions apprises**
- **Une scène héritée pour une variante** : `zone_feu_tourbillon.tscn` reprend `zone_feu_large.tscn`
  (même taille, même durée) et ne change qu'un réglage (`intervalle = 2.0`). L'élément Feu pointe
  maintenant vers cette variante pour le Tourbillon.
- **Deux comptes à rebours au lieu d'un** : la zone avait un seul minuteur, pour brûler les ennemis ET
  prévenir le joueur (soin de l'Écaille). En le ralentissant, on aurait aussi ralenti le soin. On les a
  donc séparés : `intervalle` (ennemis) et `intervalle_joueur` (joueur).

---

## Étape 140 : La brûlure fait 2 fois moins de dégâts

**Ce qu'on a fait**
- La **Brûlure** fait **1,5 dégât par seconde et par cumul** (au lieu de 3) : 15 par seconde à 10 cumuls.
  C'est vrai pour tout le monde : les ennemis que tu brûles, et toi quand un élémentaire de feu te touche.
- Le Lexique donne maintenant le chiffre.

**Notions apprises**
- **Un seul chiffre pour tout le monde** : le statut Brûlure est un seul fichier
  (`donnees/statuts/brulure.tres`), utilisé par l'élément Feu du joueur comme par les ennemis de feu.
  Changer `degats_par_seconde` change donc toutes les brûlures du jeu d'un coup.

---

## Étape 141 : Estoc de foudre et Tourbillon de foudre renforcés

**Ce qu'on a fait**
- **Estoc de foudre** (bonus de la spéciale) : si l'attaque spéciale **achève un ennemi**, elle est
  **prête aussitôt** (« Spéciale prête ! »). On peut enchaîner les estocs tant qu'on achève quelqu'un.
- **Tourbillon de foudre** (bonus de l'attaque chargée) : quand elle part, un **éclair** tombe du ciel sur
  **chaque ennemi déjà chargé de foudre**, même à l'autre bout de la salle, et lui ajoute **1 charge**.
  Avec 4 charges, l'éclair l'étourdit.

**Notions apprises**
- **Un bonus qui règle l'attaque** : un bonus d'élément ajoute déjà l'élément aux attaques d'une partie
  du set. Il peut maintenant aussi allumer des réglages de ces attaques (`recharge_rendue_si_victoire`,
  `element_eclair`). Comme le joueur travaille sur une **copie** de son arme, tout repart de zéro à la
  partie suivante.
- **Savoir si un coup a achevé l'ennemi** : après le coup, on regarde l'état de l'ennemi
  (`ennemi.etat == Ennemi.Etat.MORT`).
- **Chercher dans tout un groupe** : `get_nodes_in_group("ennemis")` donne tous les ennemis de la salle,
  où qu'ils soient ; `statuts.cumuls_de(...)` dit combien de charges de foudre chacun porte.

---

## Étape 142 : Une notification discrète pour les nouveaux coups

**Ce qu'on a fait**
- Quand un coup d'arme se débloque en partie, son nom s'affiche **en haut à droite** (« Nouveau coup :
  Percée ») pendant 3 s, puis s'efface en douceur. Plus de grand message au milieu de l'écran.
- Il reste une **petite icône « ⚔ ! »** dans ce coin, et dans le hub un **« ! » jaune flotte au-dessus du
  maître d'armes**. Les deux disparaissent dès qu'on ouvre son menu, où le nouveau coup est marqué **✨**.
- C'est **sauvegardé** : si tu quittes le jeu avant d'aller voir le maître d'armes, le « ! » est encore là
  la fois suivante.

**Notions apprises**
- **Un nœud qui se débrouille seul** : `notification_nouveaute.gd` se branche lui-même sur les signaux de
  la Progression (`coup_debloque`, `nouveautes_changees`). Le HUD n'a qu'à le contenir : son script
  (près de la limite des 1000 lignes) a même perdu quelques lignes.
- **Un signal pour prévenir tout le monde** : quand la liste des nouveautés change, `nouveautes_changees`
  est émis ; l'icône du HUD et le « ! » du maître d'armes l'écoutent et se mettent à jour.
- **Un Tween** : `create_tween()` enchaîne une attente (3 s), puis un fondu de l'opacité (`modulate:a`
  jusqu'à 0), puis cache le texte.

---

## Étape 143 : Des améliorations qui se débloquent pendant la partie

**Ce qu'on a fait**
- Certaines améliorations ne sont plus proposées dès le niveau 2 : il faut d'abord prendre d'autres bonus
  pendant la partie. Exemples : **Souplesse** n'arrive qu'après **3 Agilité**, **Ressac** qu'après
  **Vague chargée**, **Fournaise** qu'après **2 bonus de feu** (n'importe lesquels).
- Sur la carte d'une amélioration ainsi débloquée, une ligne « ✨ Débloqué par : 👢 Agilité × 3 »
  explique d'où elle vient.

**Notions apprises**
- **Un prérequis décrit par des données** : chaque bonus a un groupe « Prérequis » dans l'Inspecteur
  (`bonus_requis` + `prises_requises`, ou `element_des_bonus_requis` + `nombre_bonus_element_requis`).
  Ajouter une branche à l'arbre = remplir ces cases, sans toucher au code.
- **Compter dans une liste** : `joueur.bonus_obtenus.count(agilite)` dit combien de fois le joueur a pris
  Agilité pendant la partie.
- **Une fonction que chaque classe remplace** : `element_du_bonus()` renvoie `null` dans `Bonus` ;
  `BonusElement` la remplace pour donner l'élément qu'il pose, `Amelioration` celui qu'elle demande. Le HUD
  n'a plus besoin de tester lui-même chaque sorte de bonus.

---

## Étape 144 : Les exploits débloquent les achats de la Collectionneuse

**Ce qu'on a fait**
- La plupart des choses de la Collectionneuse demandent maintenant un **exploit**, réussi en jouant.
  Exemple : **se soigner de 100 PV avec les orbes d'eau** rend **Source vive** achetable.
- Tant que l'exploit n'est pas réussi, la chose est un **mystère** : « 🗝 ??? », avec l'exploit et ta
  progression (« 🏆 Se soigner de 100 PV avec les orbes d'eau : 37 / 100 »).
- Les exploits **s'additionnent d'une partie à l'autre**. Quand l'un d'eux est réussi : un bandeau
  « 🏆 Exploit réussi ! » en haut à droite, un « ! » au-dessus de la Collectionneuse, et la chose révélée
  est marquée ✨ dans son menu. Il faut ensuite l'acheter avec de l'Essence, comme avant.
- 5 objets restent achetables dès le départ (les moins chers). Ce que tu avais déjà acheté reste à toi.

**Notions apprises**
- **Un nouvel autoload, `Exploits`** : il tient des compteurs (« roulades », « soins_orbes_eau »...)
  dans un fichier à part, `user://exploits.cfg`. Pour ne pas écrire sur le téléphone à chaque roulade,
  on ne sauvegarde qu'à chaque salle, en fin de partie, quand un exploit est réussi et quand le jeu se
  ferme.
- **Brancher sans tout réécrire** : la plupart des compteurs avancent depuis les fonctions
  `Statistiques.noter_...()` qui existaient déjà ; quelques autres depuis la roulade, les orbes d'eau,
  les zones de feu et le lanceur de sort.
- **`@export_enum`** : le champ « compteur » d'un exploit est une **liste déroulante** dans l'Inspecteur.
  Impossible de faire une faute de frappe dans son nom.
- **Trier une liste avec sa propre règle** : `sort_custom()` range les choses de la Collectionneuse :
  d'abord celles qu'on peut acheter, puis les mystères, puis celles déjà débloquées.

---

## Étape 145 : Quatre nouveaux bonus généraux

**Ce qu'on a fait**
- Derrière la carte « ⭐ Général », quatre nouveaux bonus, pensés pour toutes les armes (corps à corps ou
  à distance) :
  - **🛡 Peau dure** (après 3 Vigueur) : 8 % de dégâts subis en moins, cumulable ;
  - **🔪 Cadence** (après 2 Puissance) : le combo est 10 % plus rapide, cumulable ;
  - **🧨 Charge rapide** (après 1 Concentration) : l'attaque chargée est prête 25 % plus vite, une fois ;
  - **💰 Avarice** (dès le départ) : +25 % d'or ramassé, une fois.

**Notions apprises**
- **Un réglage « nombre de prises maximum »** : `BonusGeneral.prises_max` (0 = sans limite). Un bonus
  général pouvait jusqu'ici être repris sans fin ; Charge rapide et Avarice ne se prennent qu'une fois.
- **Multiplier ou additionner ?** Les dégâts subis sont **multipliés** à chaque prise (0,92 × 0,92…) :
  on ne peut jamais atteindre 0 dégât. La vitesse du combo est **additionnée** (+10 %, +20 %…).
- **Une fonction pour éviter de se répéter** : `_duree_charge()` calcule le temps de charge avec le bonus ;
  le combat et la couleur de la lame l'utilisent tous les deux.

---

## Étape 146 : Second souffle, Élan et Récupération

**Ce qu'on a fait**
- Trois nouvelles améliorations derrière la carte « ⭐ Général » (une seule fois chacune) :
  - **💚 Second souffle** (après 5 Vigueur) : la première fois, dans chaque salle, que ta vie passe sous
    30 %, tu regagnes 25 PV ;
  - **🏹 Élan** (après 3 Agilité) : après chaque roulade, tu te déplaces 15 % plus vite pendant 2 s ;
  - **🍀 Récupération** (après 5 Concentration) : chaque ennemi achevé raccourcit de 1 s l'attente de
    ta spéciale.

**Notions apprises**
- **Écouter un signal depuis une ressource** : Second souffle se branche sur le signal
  `points_changes` des points de vie du joueur. `bind(joueur)` ajoute le joueur aux valeurs reçues.
- **Ranger un souvenir sur le bon objet** : la ressource d'une amélioration est **partagée** d'une partie
  à l'autre. La salle où Second souffle a servi est donc notée sur le **joueur** (`set_meta`), qui est
  recréé à chaque partie.
- **Un groupe pour retrouver la salle** : chaque salle entre dans le groupe `salle`
  (`Salle.GROUPE`) ; `get_first_node_in_group()` la retrouve de n'importe où.
- **Durée « après » une action** : Élan est posé au début de la roulade, avec la durée de la roulade en
  plus (`duree_en_plus`) : il dure bien 2 s une fois la roulade finie.

---

## Étape 147 : L'Épée de Damoclès

**Ce qu'on a fait**
- Nouvelle amélioration derrière la carte « ⭐ Général », **après 10 Puissance** : au **3e coup de ton
  arme** sur un même ennemi, une épée apparaît au-dessus de lui, pendue à un fil. Elle se balance et
  rougit pendant **3 s**, puis le fil cède : elle tombe et inflige **100 dégâts**.
- Ensuite, le compte repart : 3 nouveaux coups sur lui = une nouvelle épée (une seule à la fois).
- Seuls les coups de l'arme comptent (combo, attaque chargée, spéciale), pas les sorts.

**Notions apprises**
- **Un effet fabriqué en code** : `EpeeDamocles` crée elle-même ses boîtes (lame, garde, poignée, fil)
  dans `_ready()`. Pas besoin de scène `.tscn`.
- **Une fonction « static » qui fabrique** : `EpeeDamocles.suspendre(ennemi, joueur, 100, 3)` crée
  l'épée, la règle et l'ajoute à la salle, en une ligne.
- **Retenir des choses sur un ennemi** : `set_meta()` / `get_meta()` notent sur l'ennemi le nombre de
  coups reçus et son épée. Chaque ennemi a donc son propre compte.
- **Une chute qui accélère** : la position suit `progression²` (au carré) : lente au début, rapide à la fin.

---

## Étape 148 : Combustion, Eau lourde, Réaction en chaîne, Champ électrique

**Ce qu'on a fait**
- Quatre nouvelles améliorations d'élément (cartes « Amélioration »), qui marchent avec n'importe
  quelle arme :
  - **💣 Combustion** (feu, après Combo de feu) : un ennemi qui atteint le maximum de brûlures explose
    (20 dégâts autour de lui) et enflamme ses voisins (3 brûlures). Les voisins peuvent exploser à leur
    tour ;
  - **⚗ Eau lourde** (eau, après Spéciale d'eau) : les ennemis mouillés te font 15 % de dégâts en moins ;
  - **⛓ Réaction en chaîne** (foudre, après Combo de foudre) : quand la foudre étourdit un ennemi,
    2 charges sautent sur son voisin le plus proche ;
  - **🕸 Champ électrique** (foudre, après Tourbillon de foudre) : +3 % de dégâts par charge de foudre
    sur l'ennemi touché.

**Notions apprises**
- **Un nouveau « crochet » d'objet** : `quand_cumuls_max(joueur, ennemi, statut)` est appelé quand un
  malus du joueur **vient d'atteindre** son maximum (10 brûlures, 5 charges de foudre). « Vient
  d'atteindre » : on compare le nombre de cumuls **avant** et **après** la pose.
- **`call_deferred` pour éviter les embouteillages** : l'explosion pose d'autres brûlures, qui peuvent
  faire exploser d'autres ennemis... On attend donc la fin de la pose en cours avant de continuer.
- **Des réglages rangés sur le joueur** : `reductions_selon_statut` (Eau lourde) et
  `bonus_degats_par_cumul` (Champ électrique) sont des dictionnaires : demain, une autre amélioration
  pourra s'en servir pour un autre statut, sans nouveau code.
- **Un dessin réutilisable** : `DisqueExplosion.afficher(...)` dessine un disque qui grandit puis s'efface.

## Étape 149 : Collision, Vent arrière, Coupe-vent

**Ce qu'on a fait**
- Trois améliorations du vent (cartes « Amélioration »), qui jouent toutes sur les ennemis que le joueur
  **déplace** (repoussés ou attirés) :
  - **🪨 Collision** (après Tourbillon de vent) : un ennemi déplacé qui cogne un mur ou un autre ennemi
    subit 10 dégâts (« Collision ! ») ;
  - **💨 Vent arrière** (après Combo de vent) : chaque ennemi déplacé te rend 15 % plus rapide pendant
    2 s (jusqu'à 3 fois) ;
  - **🪓 Coupe-vent** (après Estoc de vent) : un ennemi déplacé est « Fragilisé » 2 s : +20 % de dégâts
    subis.
- Deux nouveaux statuts : « Vent arrière » (sur le joueur) et « Fragilisé » (sur l'ennemi), au Lexique.

**Notions apprises**
- **Les collisions de `move_and_slide()`** : après le déplacement, `get_slide_collision_count()` et
  `get_slide_collision(i)` disent ce que le corps a touché. La **normale** d'une collision est la flèche
  qui sort de la surface touchée : verticale pour le sol (`normale.y` proche de 1), horizontale pour un
  mur ou le flanc d'un autre ennemi.
- **Le produit scalaire (`dot`)** : `normale.dot(sens)` est négatif quand la surface fait face au
  mouvement (on fonce dedans), proche de 0 quand on la longe. Ça évite qu'un ennemi qui frôle un mur
  compte comme une collision.
- **Une classe pour plusieurs améliorations** : `AmeliorationStatutDeplacement` pose un statut sur le
  joueur et/ou sur l'ennemi déplacé. Vent arrière et Coupe-vent sont deux fichiers `.tres` de cette même
  classe, avec des réglages différents.
- **Un nouveau réglage de statut** : `Statut.degats_recus_en_plus`. Tout statut pourra désormais rendre
  son porteur plus fragile, sans nouveau code.

## Étape 150 : Cadence, Souplesse, et un choix « Général » après chaque boss

**Ce qu'on a fait**
- **Cadence** arrive après **5 Agilité** (au lieu de 2 Puissance), donne **+20 %** de vitesse au combo
  et ne se prend **qu'une fois**. **Souplesse** (après 3 Agilité) ne se prend plus qu'une fois.
- Après chaque **boss de monde** (sauf le dernier : c'est la victoire), chaque **mini-boss** de maison de
  monstres et **M le Maudit**, l'écran de choix s'ouvre avec **3 bonus généraux**, comme la carte
  « ⭐ Général » d'une montée de niveau. Si un niveau est gagné en même temps, les deux choix se suivent.
- **Épée de Damoclès** : elle marchait, mais les améliorations n'agissent pas sur les **mannequins** du
  bac à sable (ce ne sont pas des ennemis). Le pupitre le rappelle maintenant.
- Le tableau des statistiques de fin de partie a déménagé dans `interface/tableau_fin.gd` : `hud.gd`
  approchait de la limite de 1000 lignes.

**Notions apprises**
- **Une file d'attente avec un simple compteur** : `generaux_en_attente`, comme `niveaux_en_attente`.
  Quand un choix se ferme, on regarde s'il en reste un à proposer.
- **Des fonctions `static`** : `TableauFin.remplir(...)` s'appelle sur la classe, sans créer d'objet.
  C'est pratique pour ranger des outils dans un fichier à part.
- **Se brancher sur la mort d'un ennemi précis** : `mini_boss.points_de_vie.mort.connect(...)`.

## Étape 151 : niveaux d'élément, et un combo en 3 niveaux

**Ce qu'on a fait**
- **Niveau d'élément** : chaque carte d'un élément prise pendant la partie augmente de 1 son niveau
  (Combo d'eau 1, 2, 3, Vague chargée, Ressac, chaque prise de Marée haute...). On le voit dans le
  **menu Pause**, onglet Améliorations, rubrique « Niveaux d'élément ».
- **Le combo d'eau, de feu et de foudre en 3 niveaux** :
  - niveau 1 : le dernier coup du combo (le 3e à l'épée) pose 1 cumul ;
  - niveau 2 : il en pose 2 ;
  - niveau 3 : chaque coup du combo pose 1 cumul (le dernier toujours 2).
- **Nouvelles conditions** des améliorations :
  - eau : Ressac = Vague chargée + niveau 4, Marée haute = niveau 5, Eau lourde = niveau 8 ;
  - feu : Combustion = Combo de feu 1 + niveau 4, Fournaise = niveau 5 ;
  - foudre : Pas de l'éclair = Estoc de foudre + niveau 4, Haute tension = niveau 5,
    Champ électrique = Tourbillon de foudre + niveau 6, Réaction en chaîne = niveau 8.
  Le vent ne change pas encore.

**Notions apprises**
- **Un niveau = un fichier** : « Combo d'eau 2 » est un nouveau fichier `.tres` qui demande
  « Combo d'eau 1 » (prérequis `bonus_requis`). Pas de nouveau code pour chaque niveau : seulement deux
  réglages de `BonusElement` (`seulement_dernier_coup`, `cumuls_en_plus_dernier_coup`).
- **Un dictionnaire par élément** : `Attaque.cumuls_par_element` dit « pour l'eau, 1 cumul en plus ». Une
  attaque qui porte aussi le feu n'en profite pas pour le feu.
- **`slice()`** : `liste.slice(n)` renvoie la liste à partir de la case n (ici, le dernier coup seul).
- **Corriger une hypothèse cachée** : `Arme.elements_de_la_partie()` ne regardait que le 1er coup.
  Maintenant qu'un élément peut n'être que sur le dernier, elle réunit ceux de tous les coups.

## Étape 152 : orbes d'eau, Ressac 2, Combo 3 et ennemis plus solides

**Ce qu'on a fait**
- Une **orbe d'eau** ramassée soigne maintenant de **1 PV** (2 avant).
- Nouvelle amélioration **🌊 Ressac 2** (après Ressac) : chaque orbe d'eau soigne de **1 PV de plus**.
- Les cartes **Combo d'eau 3, Combo de feu 3 et Combo de foudre 3** demandent aussi le **niveau 5** de
  leur élément.
- Les **points de vie de tous les ennemis** augmentent encore de **20 %** (boss compris).

**Notions apprises**
- **`super()` dans une fonction remplacée** : `AmeliorationSoinOrbes.appliquer()` appelle d'abord
  `super(joueur)` (ce que fait toute amélioration : rejoindre les objets du joueur), puis ajoute son
  effet (`joueur.soin_orbes_en_plus += 1`).
- **Deux prérequis à la fois** : un bonus précis (Combo 2) ET un niveau d'élément (5). Les deux doivent
  être remplis.

## Étape 153 : Voyageur masqué, éclairs, épée de Damoclès et résistance à l'étourdissement

**Ce qu'on a fait**
- **Le voyageur D.D** cache les objets encore à découvrir, comme la Collectionneuse : « 🗝 ??? » tant que
  leur exploit n'est pas réussi (on ne peut pas les retirer). Ceux à acheter montrent leur nom avec
  « (à débloquer chez la Collectionneuse) ».
- **Les éclairs** sont bien plus visibles : un zigzag, un cœur blanc, un halo coloré, un éclat à l'arrivée.
- **L'épée de Damoclès** a un plus joli modèle : pointe, rainure sombre (qui rougit aussi), garde dorée avec
  des boules, gemme rouge, poignée de cuir, pommeau.
- **Résistance à l'étourdissement** : un ennemi qui vient d'être étourdi ne peut plus l'être pendant 10 s
  (« Résiste » s'affiche).

**Notions apprises**
- **Un compte à rebours dans un composant** : `Statuts.temps_resistance_etourdi` diminue de `delta` à
  chaque image ; tant qu'il est au-dessus de 0, `appliquer()` refuse les étourdissements (`return` tout de
  suite, avant même de prévenir les objets).
- **Trier avec plusieurs règles** : le Voyageur range d'abord par « rang » (débloqué, à acheter, mystère),
  puis, à rang égal, par famille et par nom (`Objet.avant`).
- **Un zigzag au hasard** : on coupe la ligne en 7 morceaux et on décale chaque coude avec `randf_range()`
  dans deux directions perpendiculaires à l'éclair (calculées avec `cross()`, le « produit vectoriel »).
- **Le mélange additif** (`BLEND_MODE_ADD`) : la couleur s'AJOUTE à ce qu'il y a derrière, comme une vraie
  lumière ; `no_depth_test` : l'objet se dessine même s'il est caché derrière un autre.
- **`Basis.looking_at()`** : tourne un objet vers une direction ; il faut un « haut » qui ne soit pas dans
  la même direction (pour un éclair vertical, on prend `Vector3.RIGHT`).

## Étape 154 : la salle du Frère de sang

**Ce qu'on a fait**
- Nouvelle **salle spéciale** rare (1 chance sur 20, comme le Parieur) : **le Frère de sang**, un double du
  joueur tout noir avec une cape rouge. Il offre **2 améliorations**, chacune choisie comme une montée de
  niveau (élément ou Général, puis 1 bonus parmi 3), une seule fois.
- On peut le poser dans la salle d'essai (pupitre).

**Notions apprises**
- **Réutiliser plutôt que recopier** : la montée de niveau du HUD a été coupée en deux. `_proposer_niveau()`
  garde ce qui est propre au niveau (le titre « Niveau 12 ! », l'amélioration du sort aux niveaux 10 et 20),
  puis appelle `_proposer_amelioration(titre)`, que le Frère de sang utilise aussi.
- **Une file d'attente** : `cadeaux_en_attente` compte les améliorations offertes pas encore choisies, comme
  `niveaux_en_attente`. Quand un choix se ferme, le HUD propose le suivant.
- **Attendre une image** (`await get_tree().process_frame`) : la boîte de dialogue relance le jeu à la fin
  de l'image ; si on ouvrait l'écran de choix tout de suite, il serait aussitôt « dépausé ». On attend donc
  l'image suivante.
- **Tourner un modèle d'un demi-tour** : le nœud « Modele » a une rotation de 180° (`Transform3D(-1, 0, 0,
  0, 1, 0, 0, 0, -1, ...)`) pour que le Frère de sang regarde l'entrée de la salle.

## Étape 155 : Vent arrière, Œil du cyclone, Bourrasque à tout moment, objets et niveau d'élément

**Ce qu'on a fait**
- **Vent arrière** : pendant son bonus, la roulade est aussi **5 % plus rapide par cumul** (jusqu'à +15 %).
- **Œil du cyclone** : un ennemi que tu déplaces et qui heurte un mur ou un autre ennemi est **Sonné 0,5 s**
  (nouveau statut, à part de l'Étourdi et de sa résistance de 10 s).
- **Bourrasque** : se lance **à tout moment** (en roulade, en attaque, pendant une spéciale), sans rien couper.
- Chaque **objet** possédé compte **+1** dans le niveau de sa famille (Feu, Eau, Vent, Foudre).

**Notions apprises**
- **Un réglage plutôt qu'une règle écrite dans le code** : la résistance de 10 s n'est plus « tout statut
  qui immobilise », mais un réglage de chaque statut (`Statut.resistance_apres`, 10 pour Étourdi, 0 pour
  Sonné). On peut donc avoir deux sortes d'immobilisation qui se comportent différemment.
- **Un dictionnaire de minuteurs** : `Statuts.resistances` = { tag -> secondes restantes }. On parcourt
  `keys()` (une copie) pour pouvoir effacer une case pendant la boucle.
- **`get(nom)`** : `statut.get(&"facteur_vitesse_roulade")` lit une propriété par son nom. Ainsi une seule
  fonction (`Statuts.produit()`) sert pour tous les facteurs, au lieu d'une fonction par facteur.
- **Un paramètre facultatif** : `armer_collision(degats, duree, source, statut = null)`. Les anciens appels
  (Collision) ne changent pas ; l'Œil du cyclone ajoute un statut.
- **`is`** : `objet is Amelioration` vérifie la classe, pour ne pas compter deux fois les améliorations.

## Étape 156 : Doux foyer, Bouclier de feu, Épines et Doux foyer 2

**Ce qu'on a fait**
- **🌞 Doux foyer** (après Tourbillon de feu) : dans un sol enflammé, le joueur a le **Bouclier de feu**
  (dégâts directs reçus ET infligés -30 %). On ne peut pas avoir à la fois Doux foyer et **Combustion**.
- **🪤 Doux foyer 2** : chaque ennemi qui te touche prend feu (1 brûlure par coup, même de loin), et tu gagnes
  **1 Épine** (5 % des dégâts renvoyés par Épine, 10 au plus, 5 s, toutes partent ensemble).

**Notions apprises**
- **Une incompatibilité écrite d'un seul côté** : `Doux foyer.bonus_incompatibles = [Combustion]`. Le code
  vérifie les deux sens (« ce bonus interdit-il celui-là ? » et « celui-là interdit-il ce bonus ? »).
  Écrire la liste des deux côtés ferait que chaque fichier charge l'autre : une boucle que Godot n'aime pas.
- **Un nouveau « crochet » pour les objets** : `quand_joueur_touche(joueur, attaquant, degats)`. Le joueur
  prévient tous ses objets quand un ennemi le frappe ; seul Doux foyer 2 y réagit pour l'instant.
- **Lire une classe interne d'un autre script** : `Statuts.StatutActif` (le petit paquet qui décrit un
  statut actif) sert au joueur pour compter ses Épines.

## Étape 157 : la Tornade de fuego

**Ce qu'on a fait**
- **🌪 Tornade de fuego** (réaction élémentaire, toujours active) : un coup de **vent** sur un ennemi qui a
  **10 Brûlures ou plus** consomme ses Brûlures et fait naître une **tornade de feu** : 0,5 s et
  10 dégâts par seconde **par Brûlure consommée**. Les attaques qui déplacent les ennemis la poussent.
- Les **échos de la Bourrasque** continuent pendant une roulade ou une attaque.

**Notions apprises**
- **Une ressource qui décrit une règle** : `ReactionElementaire` (« tel statut, tant de cumuls → tel
  effet »). La Tornade de fuego est un fichier `.tres` rangé dans la liste `reactions` du vent. Une autre
  réaction (ex. eau + foudre) = un nouveau fichier, et peut-être une nouvelle scène d'effet.
- **`call("preparer", ...)`** : la réaction ne sait pas quelle sorte d'effet elle crée ; elle appelle une
  fonction par son nom. Il suffit que la racine de la scène ait une fonction `preparer`.
- **Un groupe pour être trouvé** : la tornade est dans le groupe `tornades`. Les attaques du joueur cherchent
  déjà leurs cibles dans le groupe `ennemis` avec `trouver_cibles()` : on réutilise la même fonction avec
  le groupe `tornades` pour savoir quelles tornades sont dans la zone d'une attaque.
- **Freiner une vitesse** : `recul.move_toward(Vector3.ZERO, FREINAGE * delta)` rapproche la vitesse de
  zéro un peu à chaque image : la tornade glisse puis s'arrête, comme un ennemi repoussé.
- **`clampf`** : garder une valeur entre deux bornes (ici, la tornade reste sur le sol de la salle).

## Étape 158 : la combinaison élémentaire (Incendie = Feu + Vent)

**Ce qu'on a fait**
- Au **niveau 10 en Feu ET en Vent**, un nouvel élément est débloqué : **🔥💨 Incendie**, aux couleurs du feu
  (cadre) et du vent (texte et lueur). Il est proposé tout de suite à la montée de niveau suivante, avec une
  annonce. Ses 3 cartes (Combo, Tourbillon et Estoc d'incendie) posent le feu ET le vent à la fois.

**Notions apprises**
- **Un élément fait d'autres éléments** : `Element.composants = [feu, vent]`. Les cartes de l'Incendie
  ajoutent ses composants aux coups (`elements_poses()`), pas l'Incendie lui-même : la brûlure, le recul du
  vent et la Tornade de fuego marchent donc sans rien réécrire.
- **Remplacer une fonction et appeler celle du parent** : `BonusElement.texte_prerequis()` commence par
  `super()` (le texte normal), puis ajoute « 🔥 Feu niveau 10, 💨 Vent niveau 10 ».
- **Un paramètre avec une valeur par défaut** : `_styliser_carte(carte, couleur, couleur_bis := ...)` : les
  anciens appels ne changent pas ; seules les cartes d'un élément combiné donnent une 2e couleur.
- **Une lueur avec une ombre** : `StyleBoxFlat.shadow_color` + `shadow_size` dessinent un halo coloré
  autour d'un cadre.

## Étape 159 : Vents ardents, Tempête de fuego 1 et 2

**Ce qu'on a fait**
- L'élément combiné Feu + Vent s'appelle maintenant **🔥💨 Vents ardents** (ses cartes : Combo ardent,
  Tourbillon ardent, Estoc ardent).
- La tornade de feu devient une **carte** des Vents ardents : **🌪 Tempête de fuego**. Sans elle, plus de tornade.
- **🌋 Tempête de fuego 2** (après Tempête de fuego) : la tornade laisse une **traînée de feu** qui reste
  toute sa vie et 2 s après.

**Notions apprises**
- **Renommer un fichier avec git** : `git mv ancien nouveau` garde l'historique du fichier. Godot retrouve
  les fichiers par leur UID (`uid://...`), mais on corrige quand même les chemins écrits dans les autres
  fichiers.
- **Une boucle de fichiers à éviter** : si le vent rangeait la réaction, la réaction sa carte, et la carte
  les Vents ardents (qui contiennent le vent), chaque fichier chargerait l'autre en rond. On a donc mis la
  réaction DANS la carte, et c'est l'ennemi touché qui regarde les cartes du joueur.
- **`as` pour essayer une classe** : `var carte := objet as AmeliorationReaction` donne `null` si l'objet
  n'est pas de cette classe : on le saute.
- **Des scripts qui dépendent les uns des autres en rond** : la construction web signalait des ressources
  « encore utilisées » à la fermeture. On a retiré deux de ces boucles (l'élément ne demande plus rien aux
  bonus ; le script de base des bonus ne nomme plus sa classe fille « Amélioration »).

## Étape 160 : Tourbillon de vent 1, 2 et 3

**Ce qu'on a fait**
- **Tourbillon de vent** : pendant qu'on charge l'attaque chargée, les ennemis proches (6 m) sont attirés.
- **🌀 Tourbillon de vent 2** : les ennemis touchés par l'attaque chargée de vent sont **Sonnés 0,5 s**.
- **💨 Tourbillon de vent 3** : chaque ennemi touché donne **1 Vent arrière** au joueur.

**Notions apprises**
- **Une seule classe pour deux cartes** : `AmeliorationStatutCoup` (« un coup de telle partie, avec tel
  élément, pose tel statut sur l'ennemi et/ou sur le joueur »). Tourbillon de vent 2 et 3 sont deux fichiers
  `.tres` de cette classe, avec des réglages différents.
- **Agir chaque image pendant qu'un bouton est maintenu** : `Input.is_action_pressed("attaque")` est vrai
  tant que le bouton est enfoncé ; on attire les ennemis à chaque image de la charge.
- **Ne pas écraser un mouvement plus fort** : on ne remplace la vitesse de recul d'un ennemi que si elle est
  plus faible que l'attraction (sinon un ennemi qu'on vient de frapper perdrait son recul).

## Étape 161 : PV des ennemis -10 %, Tourbillon de feu sans sol enflammé, Doux foyer au niveau 4

**Ce qu'on a fait**
- **PV de tous les ennemis -10 %**, sauf les **boss de monde** (boss des Ruines, loup-garou, Vampire). Les
  mini-boss et M le Maudit baissent aussi.
- Le **Tourbillon de feu** ne laisse plus de sol enflammé.
- **Doux foyer** demande maintenant le Tourbillon de feu **et** le **niveau 4 en Feu**.

**Notions apprises**
- **Scènes héritées** : l'élémentaire de feu et celui de foudre héritent de `elementaire.tscn` sans changer
  leurs PV : en baissant ceux de l'élémentaire, les deux baissent. Le loup-garou et le Vampire héritent de
  `boss.tscn` mais ont leurs propres PV : on a pu les laisser tels quels.
- **Deux prérequis à la fois** : un bonus peut demander un bonus précis (`bonus_requis`) ET un niveau
  d'élément (`element_des_bonus_requis` + `nombre_bonus_element_requis`) ; il faut les deux.

## Étape 162 : l'avertissement de la version web corrigé

**Ce qu'on a fait**
- Rien ne change dans le jeu. La fabrication de la version web affichait « 2 resources still in use at
  exit » : à la fermeture, Godot n'arrivait pas à libérer `element.gd` et `bonus.gd`.
- La cause : chacun de ces deux scripts contenait une liste de son **propre type** (`Element.composants`
  : une liste d'éléments ; `Bonus.bonus_incompatibles` : une liste de bonus). Ces listes sont maintenant
  des listes de « ressources » (`Array[Resource]`), le type plus général dont Element et Bonus héritent.

**Notions apprises**
- **Un script qui se garde lui-même** : une liste typée (`Array[Element]`) retient le script de son type.
  Si cette liste est DANS ce même script, le script se retient lui-même et ne peut jamais être libéré.
  (Une simple variable `var x: Bonus` dans `bonus.gd` ne pose pas ce problème : Godot la gère à part.)
- **Lire le journal de construction** : le message disait QUELS fichiers restaient en mémoire. Chercher
  ce qu'ils avaient en commun (une liste de leur propre type, et eux seuls) a donné la cause.
- **`as` pour retrouver le vrai type** : dans une `Array[Resource]`, on écrit `composant as Element`
  pour pouvoir utiliser ce qui est propre aux éléments (`nom_avec_icone()`).

## Étape 163 : vagues pressées, ennemis plus forts, M le Maudit plus rapide

**Ce qu'on a fait**
- Une **vague** qui n'est pas vaincue en **7 secondes** est rejointe par la **vague suivante** (s'il en reste).
- **Tous les ennemis font 20 % de dégâts en plus** (boss compris).
- **M le Maudit** se téléporte **2 fois plus vite** (toutes les 0,3 s au lieu de 0,6 s) et ses **dégâts sont
  doublés**.

**Notions apprises**
- **Un minuteur dans `_physics_process(delta)`** : `delta` est le temps écoulé depuis l'image précédente.
  En l'ajoutant à `temps_depuis_vague` à chaque image, on compte les secondes ; on remet le compteur à 0 quand
  une vague arrive.
- **Un réglage par défaut pour tous, changé pour un seul** : `facteur_degats` vaut 1,2 dans le script
  `ennemi.gd`, donc pour tous les ennemis ; la scène de M le Maudit le remplace par 2,4. Dans l'inspecteur
  de Godot, une valeur changée par une scène a une petite flèche « rétablir » à côté.
- **Un seul endroit pour un calcul** : tous les dégâts d'un ennemi sur le joueur (coups, projectiles, zones,
  brûlures) passent par `Joueur._multiplicateur_de()`. En y ajoutant le facteur, on les change tous d'un coup.

## Étape 164 : Œil du cyclone, Chandelle infernale et Fournaise

**Ce qu'on a fait**
- **🌀 Œil du cyclone** : le vent ne repousse plus 50 % plus loin (il garde seulement « Sonné » quand
  l'ennemi déplacé heurte un mur ou un autre ennemi).
- **🕯 Chandelle infernale** : la brûlure monte à **15 cumuls** au lieu de 10 (**+5**, au lieu de × 2).
- **☀ Fournaise** : elle renforce maintenant **tous les dégâts de feu** du joueur (+20 % par prise) : les
  coups qui portent le feu (donc aussi les cartes des Vents ardents), la brûlure, la Combustion et la
  Tempête de fuego.

**Notions apprises**
- **Ajouter au lieu de multiplier** : `maximum += 5` au lieu de `maximum *= 2`. Le dictionnaire du joueur
  `cumuls_max_en_plus` part de 0 (rien en plus) au lieu de 1 (fois 1 = rien de changé).
- **Un crochet de plus sur une classe existante** : `AmeliorationDegats` est déjà un objet du joueur ; en
  lui donnant la fonction `modifier_coup()`, elle agit sur chaque coup avant qu'il parte, sans toucher au
  code du joueur.
- **Compter les prises** : `joueur.bonus_obtenus.count(self)` dit combien de fois la carte a été prise
  (1, 2 ou 3) : +20 % chacune.

## Étape 165 : l'Aspiration, Tourbillon de vent 2 et le Siphon

**Ce qu'on a fait**
- Nouveau statut **Aspiration** (2 s) : le monstre qui la porte attire tout à 5 m autour de lui : les autres
  ennemis, les projectiles des ennemis (déviés vers lui, puis avalés) et les Tempêtes de fuego.
- **🌀 Tourbillon de vent 2** : en plus d'être Sonnés, les ennemis touchés par l'attaque chargée de vent
  reçoivent l'Aspiration (même les boss : elle ne les immobilise pas).
- Nouvel objet **🌑 Siphon** (famille Vent, 35 Essence chez la Collectionneuse, 70 or chez le Shopper) : le
  **3e coup du combo** donne l'Aspiration à l'ennemi touché.

**Notions apprises**
- **Un statut qui transporte un effet** : `Statut.scene_pendant` est une scène que le composant Statuts pose
  sur le porteur quand le statut commence, et retire (`queue_free()`) quand il finit. Tout nouveau statut
  « qui fait quelque chose autour de lui » pourra s'en servir, sans toucher au code des statuts.
- **`top_level = true`** : un nœud enfant qui ne suit plus la rotation ni la taille de son parent. Les anneaux
  de l'Aspiration restent bien à plat sous le monstre, et on les replace nous-mêmes à chaque image.
- **`slerp`** : tourner doucement une direction vers une autre (ici, un projectile ennemi vers le monstre
  aspirant), un peu à chaque image, au lieu de le faire changer de direction d'un coup.
- **Une seule règle pour deux statuts** : un statut qui IMMOBILISE (Sonné) n'est pas posé sur les ennemis
  qui résistent aux interruptions ; un statut qui n'immobilise pas (Aspiration) l'est.

## Étape 166 : des Tempêtes de fuego plus larges, et à la taille des Brûlures

**Ce qu'on a fait**
- La zone où la tornade brûle les ennemis est **50 % plus large** (2,4 m au lieu de 1,6 m).
- Sa **taille** dépend du nombre de **Brûlures consommées** : normale pour 10, 1,5 fois plus grande pour 15
  (avec la Chandelle infernale). Le dessin et la zone grandissent ensemble.

**Notions apprises**
- **`scale`** : la taille d'un nœud 3D et de tous ses enfants. La tornade était déjà animée par sa
  taille (elle grandit en apparaissant, rétrécit en disparaissant) : on multiplie simplement ce nombre par
  sa taille à elle.
- **Le dessin et la zone de dégâts sont deux choses** : le dessin vient des formes (cône, anneaux) ; la
  zone qui brûle est un simple calcul de distance dans `_bruler()`. On peut agrandir l'une sans l'autre.
- **`float(cumuls) / float(...)`** : diviser deux nombres entiers donne un entier (15 / 10 = 1) ; en les
  changeant d'abord en nombres à virgule, on obtient bien 1,5.

## Étape 167 : l'onglet Options et le niveau des éléments en fin de partie

**Ce qu'on a fait**
- Le menu Pause a un 4e onglet, **« Options »**, où sont rangés l'**aide à la visée** et le **tremblement de
  l'écran** (avant, ces cases étaient sous les onglets).
- Le **tableau de statistiques** de fin de partie montre le **niveau de chaque élément** (« Feu · niv. 7 »),
  y compris les éléments venus seulement des améliorations ou de la famille des objets.

**Notions apprises**
- **Un onglet = un enfant du TabContainer** : on a ajouté un nœud « Options » (avec une liste dedans) sous
  « Onglets », puis on y a déplacé les cases en changeant leur `parent=` dans la scène. Le titre affiché
  vient de `set_tab_title(3, "Options")` (le nœud, lui, n'a pas d'accent).
- **Un chemin de nœud change quand on déplace le nœud** : `hud.gd` trouvait les cases par leur chemin
  (`$EcranPause/.../Boite/CaseAideVisee`) ; il a fallu y ajouter `Onglets/Options/Liste/`.

## Étape 168 : la combinaison Njord (Eau + Vent) et le Typhon mystique

**Ce qu'on a fait**
- Une 2e **combinaison élémentaire** : **💧💨 Njord**, débloquée au **niveau 10 en Eau ET en Vent**. Ses
  3 cartes (Combo, Tourbillon et Estoc de Njord) posent l'eau ET le vent à la fois (le dernier coup pose
  2 Mouillé).
- Sa carte d'amélioration **🌀 Typhon mystique** : quand tu lances ton sort et qu'il y a au moins une orbe
  d'eau sur le terrain, toutes les orbes volent vers toi et tournent autour de toi (1 tour par seconde).
  Chacune inflige **20 dégâts par tour** à chaque ennemi touché. Pendant le typhon, elles sont
  **indestructibles** (pas de soin, pas d'évaporation, pas d'explosion). Durée : **3 s + 1 s par Vent
  arrière** sur toi, puis **+1 s à chaque nouveau Vent arrière** reçu.

**Notions apprises**
- **Les signaux, pour écouter sans tout modifier** : le lanceur de sort crie `sort_lance` quand un sort
  part, le composant des statuts crie `statut_applique` quand un statut est posé. Le typhon s'y
  **branche** (`connect`) et réagit, sans que le lanceur ni les statuts aient besoin de le connaître.
- **Un nœud ajouté par une carte** : la carte (`AmeliorationTyphon`) ne contient que les réglages ;
  en la prenant, elle ajoute au joueur un nœud `TyphonMystique` qui fait le travail à chaque image.
- **Un « mode » dans un script** : la variable `capturee` de l'orbe d'eau. Quand elle est vraie, sa
  fonction `_physics_process` s'arrête tout de suite (`return`) : l'orbe ne s'use plus et ne réagit plus,
  c'est le typhon qui la déplace.
- **Les orbes en cercle** : la place de l'orbe n° i est à l'angle `angle + TAU × i / nombre` ; `cos` et
  `sin` de cet angle donnent un point du cercle. `TAU` = un tour complet (2 × pi).
- **Retirer des éléments d'une liste en la parcourant** : on part de la fin (`range(taille - 1, -1, -1)`),
  sinon on sauterait la case qui suit chaque case retirée.

## Étape 169 : Arc électrique, Avarice retirée, pupitre de la salle d'essai, vagues plus patientes

**Ce qu'on a fait**
- **Arc électrique** : quand tu touches un ennemi chargé de foudre, les **2 ennemis les plus proches** de lui
  subissent **5 dégâts** (avant : le plus proche, 1 dégât par charge).
- Le bonus général **Avarice** (+25 % d'or) est **supprimé**.
- Le **pupitre de la salle d'essai** ne sort plus de l'écran : son titre et sa ligne d'aide passent à la ligne.
- La vague suivante arrive au bout de **17 s** au lieu de 7 s (+10 s).

**Notions apprises**
- **Les « N plus proches »** : on cherche le plus proche, on le met de côté, puis on cherche le plus proche
  parmi les autres, et ainsi de suite (`_les_plus_proches()` dans `objet_arc_elementaire.gd`).
- **Pourquoi un texte peut élargir un menu** : un `Label` sans retour à la ligne demande toute la place de
  sa phrase. Dans un conteneur, c'est le plus large des enfants qui décide de la largeur. Avec
  `autowrap_mode` (« retour à la ligne automatique »), le texte s'adapte à la largeur disponible.
- **Supprimer une carte** : on la retire de la liste du catalogue (et le fichier), sans toucher au
  mécanisme (`bonus_or`) qui pourra resservir.

## Étape 170 : deux objets de foudre, la Boucle d'Enel et Mjölnir

**Ce qu'on a fait**
- **📿 Boucle d'Enel** : chaque ennemi que tu étourdis te donne **+10 % de vitesse d'attaque** pendant 5 s
  (jusqu'à 3 fois : +30 % ; chaque étourdissement relance les 5 s).
- **🌩 Mjölnir** : chaque ennemi que tu étourdis reçoit un **éclair** : **30 dégâts et 1 charge de foudre**.
- L'**éclair** est maintenant une chose réutilisable (`Eclair`), qui servira aussi à Kirin.
- Les deux objets sont dans les coffres et chez le Shopper, à débloquer chez la Collectionneuse (35 Essence).

**Notions apprises**
- **Un seul script pour deux objets** : `ObjetStatutPose` dit « quand le joueur pose CE statut, alors… ».
  La Boucle d'Enel et Mjölnir sont deux fichiers `.tres` du même script, réglés différemment (l'un donne
  un statut au joueur, l'autre lance un éclair). C'est l'idée « une nouveauté = de nouveaux fichiers ».
- **`call_deferred`** : « fais-le un peu plus tard, à la fin de l'image ». On l'utilise quand on est au
  milieu d'une opération (ici, la pose de l'étourdissement) qu'il ne faut pas perturber.
- **Une classe de fonctions `static`** : `Eclair` n'est pas un objet posé dans la scène ; on l'appelle
  directement (`Eclair.frapper(...)`), comme une boîte à outils.

## Étape 171 : la combinaison Aquafulgur (Eau + Foudre) et Kirin

**Ce qu'on a fait**
- 3e **combinaison élémentaire** : **💧⚡ Aquafulgur**, débloquée au **niveau 10 en Eau ET en Foudre**. Ses
  3 cartes (Combo, Tourbillon et Estoc d'Aquafulgur) mouillent ET chargent de foudre (2 de chaque au dernier
  coup).
- Sa carte d'amélioration **🐉 Kirin** : les orbes d'eau ont **3 vies**. Chaque contact (toi : soin ; un
  monstre : dégâts) leur enlève 1 vie et leur donne **1 charge de foudre**. Au **3e contact**, l'orbe lance un
  **éclair** sur un ennemi au hasard (30 dégâts, 1 charge de foudre) puis disparaît. Entre deux contacts :
  1 s de pause.

**Notions apprises**
- **Remplacer une action par une fonction** : avant, l'orbe faisait `queue_free()` (« disparais ») après
  un soin ou un coup. Maintenant elle appelle `_apres_contact()`, qui décide : disparaître (sans Kirin),
  ou perdre une vie, gagner une charge, lancer l'éclair...
- **Chercher une carte dans les objets du joueur** : `for objet in joueur.objets: if objet is
  AmeliorationKirin`. Le mot `is` teste « est-ce une chose de ce type ? ».
- **Réutiliser ce qui existe** : l'éclair de Kirin est le même que celui de Mjölnir (`Eclair.frapper`),
  il part juste de l'orbe au lieu du ciel.

## Étape 172 : la combinaison Supersub (Vent + Foudre) et l'état Supersub

**Ce qu'on a fait**
- 4e **combinaison élémentaire** : **💨⚡ Supersub**, débloquée au **niveau 10 en Vent ET en Foudre**. Ses
  3 cartes (Combo, Tourbillon et Estoc Supersub) déplacent ET chargent de foudre (2 charges au dernier coup).
- Sa carte d'amélioration **🌙 Supersub** : chaque ennemi que tu étourdis te donne **1 cumul** de Supersub.
  À **10 cumuls**, tu entres dans l'**état Supersub** : chaque ennemi touché par ton arme reçoit une lame,
  à tour de rôle **d'éclair** (10 dégâts, 1 charge de foudre) et **de vent** (10 dégâts, il est attiré vers
  toi). L'état mange 2 cumuls par seconde (5 s) ; pendant ce temps, tu n'en gagnes pas.

**Notions apprises**
- **Un statut comme compteur** : les cumuls de Supersub sont un simple statut posé sur le joueur (très
  long, 10 cumuls au plus). On profite ainsi de ce qui existe déjà : l'affichage « Supersub 3/10 »
  au-dessus du joueur, et `retirer_cumuls()` pour les consommer.
- **Un booléen qui alterne** : `prochaine_eclair = not prochaine_eclair` (« not » inverse vrai et faux).
  Une fois sur deux, c'est donc une lame d'éclair, l'autre une lame de vent.
- **Éviter les boucles** : les lames sont des coups « partie -1 » (ni l'arme, ni un sort). Comme seuls
  les coups de l'arme lancent une lame, une lame ne peut pas en lancer une autre à l'infini.

## Étape 173 : quatre réglages (Marée haute, Tourbillon de vent, M le Maudit, Boss des Ruines)

**Ce qu'on a fait**
- **💎 Marée haute** est proposée dès le **niveau 3 en Eau** (au lieu de 5).
- **Tourbillon de vent** : l'attaque chargée de vent repousse **2 fois moins loin**.
- **M le Maudit** : il surgit **2 fois moins souvent** (1 fois sur 40 au lieu de 20), et ses
  téléportations sont **2 fois plus lentes** (une toutes les 0,6 s au lieu de 0,3 s).
- **Le Boss des Ruines** (1er monde) invoque ses créatures toutes les **8 s** au lieu de 12 s.

**Notions apprises**
- **Un réglage hérité** : plusieurs boss sont des scènes héritées de `boss.tscn`. Changer un réglage
  dans `boss.tscn` le change aussi pour ceux qui ne le remplacent pas. Ici, aucun autre boss hérité
  n'invoque (ou il a déjà sa propre recharge, 14 s) : seul le Boss des Ruines est touché.
- **Un multiplicateur plutôt qu'un nombre fixe** : la poussée d'un coup = recul de l'attaque + recul
  du vent. Pour la diviser par 2 quelle que soit l'arme, on la multiplie par 0,5 (`facteur_recul`)
  au lieu d'écrire un nouveau chiffre.
- **Deux réglages liés** : les téléportations de M ont lieu pendant la phase « active » de son attaque.
  En les espaçant 2 fois plus, il a fallu allonger cette phase (2,75 s → 5 s), sinon elle se serait
  arrêtée avant la fin des téléportations.

## Étape 174 : six réglages (Aspiration, Combat doré, M le Maudit, Sablier, Boss des Ruines, Éclair)

**Ce qu'on a fait**
- **Aspiration** : anneaux un peu plus transparents, et force divisée par 2 (ennemis attirés à 3 m/s au
  lieu de 6, projectiles déviés 2 fois moins vite).
- **Combat doré** : les ennemis lâchent **3 fois** plus d'or (au lieu de 2).
- **M le Maudit** : encore 2 fois plus rare, **1 fois sur 80**.
- **⌛ Sablier ensorcelé** : il n'allonge plus les **étourdissements** (seul le Marteau sonnant le fait).
- **Boss des Ruines** : **-10 % de PV** (1944 au lieu de 2160).
- **L'Éclair** (Mjölnir, Kirin) fige et secoue un peu moins le jeu quand il frappe (× 0,6).
- L'icône de **Supersub** devient 🌙 : ⭐ était déjà celle des cartes « Général ».

**Notions apprises**
- **Interpolation (`lerpf`)** : `lerpf(a, b, t)` donne un nombre entre `a` (quand `t` = 0) et `b` (quand
  `t` = 1). L'opacité des anneaux de l'Aspiration passe ainsi doucement de 0,4 (au bord) à 0,06 (au centre).
- **Un « return » qui choisit** : dans `_facteur_duree`, un étourdissement renvoie tout de suite le
  facteur du Marteau sonnant ; seuls les autres malus arrivent à la ligne suivante (celle du Sablier).
- **Un réglage par attaque** : `facteur_ressenti` (1 par défaut) permet d'adoucir la micro-pause d'une seule
  attaque (l'Éclair) sans changer celle des autres.

## Étape 175 : l'objet Coup de grâce

**Ce qu'on a fait**
- Nouvel objet **neutre ☠ Coup de grâce** (90 or, 35 Essence chez la Collectionneuse) : tes coups font
  **2 fois plus de dégâts aux ennemis étourdis**.

**Notions apprises**
- **Ranger un réglage chez le joueur, le lire chez l'ennemi** : l'objet écrit `{ "etourdi": 2 }` dans une
  liste du joueur (`multiplicateurs_contre_statut`). Quand un ennemi reçoit un coup, il regarde cette liste
  et, s'il porte le statut, multiplie les dégâts. L'objet n'a donc rien à faire pendant le combat.
- **Un dictionnaire** associe des clés à des valeurs (`{ clé: valeur }`), comme un petit carnet : ici,
  le nom d'un statut → le multiplicateur de dégâts.

## Étape 176 : Pas de l'éclair (15 dégâts) et Pas de l'éclair 2

**Ce qu'on a fait**
- **✨ Pas de l'éclair** : l'éclair lancé par la roulade fait maintenant **15 dégâts** (en plus de la charge
  de foudre).
- Nouvelle carte **✨ Pas de l'éclair 2** (après Pas de l'éclair) : l'éclair touche **les 2 ennemis les plus
  proches**, fait **30 dégâts**, va **2 fois plus loin** (20 m) et **compte comme un projectile** (la
  Lentille du mage le renforce, par exemple).

**Notions apprises**
- **Trier une liste** : `sort_custom(func(a, b): return ...)` range les ennemis du plus proche au plus loin ;
  `slice(0, 2)` garde ensuite les 2 premiers. La petite fonction écrite sur place s'appelle une **lambda**.
- **Une carte qui en renforce une autre** : Pas de l'éclair 2 ne fait rien seule. À chaque roulade, le Pas
  de l'éclair regarde les objets du joueur et additionne ce que ses renforts lui apportent.
- **L'ordre compte** : on marque le coup « projectile » AVANT `preparer_coup`, car c'est là que les objets
  des projectiles (Lentille du mage) regardent s'il en est un.

## Étape 177 : Combo de vent, Combo de vent 2, et les prérequis du Pas de l'éclair

**Ce qu'on a fait**
- **Combo de vent** : les premiers coups attirent toujours l'ennemi, mais le **dernier ne le repousse plus**.
- Nouvelle carte **Combo de vent 2** (après Combo de vent) : le dernier coup **repousse légèrement** (deux
  fois moins loin qu'un coup de vent ordinaire).
- **✨ Pas de l'éclair** : demande l'Estoc de foudre et le **niveau 3** en Foudre (au lieu de 4).
- **✨ Pas de l'éclair 2** : demande Pas de l'éclair et le **niveau 4** en Foudre.

**Notions apprises**
- **Remplacer plutôt que multiplier** : la poussée du dernier coup est REMPLACÉE par chaque carte
  (0, puis 0,5). Si on la multipliait, 0 × 0,5 donnerait encore 0 : le niveau 2 ne changerait rien !
- **-1 pour dire « rien »** : `recul_dernier_coup = -1` veut dire « cette carte ne touche pas à la
  poussée » (une poussée ne peut pas être négative ici, donc -1 ne gêne personne).

## Étape 178 : les boss peuvent être étourdis

**Ce qu'on a fait**
- Le **Coup de pommeau** étourdit maintenant aussi les **boss, mini-boss et M le Maudit** (avant, ils y
  échappaient). Seul le **golem de glace** y reste insensible.
- Un boss étourdi **arrête net son attaque en cours** : le loup-garou retombe de sa ruée, le Vampire
  redevient visible au milieu de sa nuée, le rayon de M le Maudit s'éteint...
- La foudre pouvait déjà les étourdir, mais il leur faut toujours plus de charges (20 pour un boss de
  monde, 10 pour un mini-boss).

**Notions apprises**
- **Séparer deux réglages** : « résister aux interruptions » (les gros coups ne coupent pas son attaque) et
  « être étourdi par un coup » étaient le même réglage. On en a fait deux (`etourdi_par_les_coups`), pour
  qu'un boss résiste aux gros coups mais pas au Coup de pommeau.
- **Un seul endroit qui arrête tout** : chaque attaque spéciale d'un boss vérifie « suis-je en train
  d'attaquer ? » à chaque instant. Passer à l'état ÉTOURDI suffit donc à toutes les arrêter.

## Étape 179 : Soif de sang

**Ce qu'on a fait**
- Nouvelle amélioration générale **🦇 Soif de sang** (carte « Général », proposée après **5 Puissance**) :
  tous les **3 coups de ton arme qui touchent** (combo, attaque chargée, spéciale), tu regagnes **1 % de ta
  vie maximum + 10 % des dégâts du coup** qui déclenche le soin. Le nombre de PV rendus s'affiche en vert.
- Les sorts et les effets des éléments (brûlure, éclairs, orbes...) ne comptent pas. Un coup qui achève un
  ennemi compte.

**Notions apprises**
- **Un compteur rangé sur le joueur** : la carte (la ressource) est partagée d'une partie à l'autre ; on
  range donc le compte des coups sur le joueur avec `set_meta`, qui disparaît avec lui à la fin de la partie.
- **Le pourcentage de la vie max** : `points_de_vie.maximum * 0.01` donne 1 % de la vie maximum du moment
  (elle grandit avec Vigueur : le soin aussi).

## Étape 180 : l'objet Transformateur

**Ce qu'on a fait**
- Nouvel objet de la famille Foudre **⚙ Transformateur** (trésors, Shopper ; 35 Essence chez la
  Collectionneuse) : tu gagnes **10 % de ta vitesse de déplacement actuelle en vitesse d'attaque**.
  À vitesse normale : +10 % ; si tu vas 30 % plus vite (Agilité, Surcharge, Vent arrière...) : +13 %.
- Le nouvel emoji ⚙ a été ajouté à la police des emojis du jeu.

**Notions apprises**
- **Une propriété** : `facteur_vitesse_attaque` se lit comme une variable, mais un petit bout de code
  (`get:`) la recalcule à chaque lecture. Ainsi, la vitesse d'attaque suit la vitesse du moment, sans
  qu'on ait à la mettre à jour nous-mêmes.
- **Un seul endroit pour une règle** : toutes les parties du combat lisent la vitesse d'attaque au même
  endroit. Le jour où un autre objet la change, il suffira de toucher cette propriété.

## Étape 181 : armes plus fortes, premier boss moins solide

**Ce qu'on a fait**
- **Tous les dégâts des armes +30 %** : chaque coup de l'épée et de l'arme de jet (combo, attaques chargées,
  spéciales). Exemples : Taille 10 → 13, Tourbillon 30 → 39, Estoc 25 → 32,5, Piège à kunai 35 → 45,5.
- **Boss des Ruines** (premier boss de monde) : **-20 % de points de vie**, 1944 → 1555.

**Notions apprises**
- **Changer les données, pas le code** : les dégâts de chaque coup sont écrits dans son fichier `.tres`.
  On a multiplié chaque nombre par 1,3 : le jeu ET le menu du maître d'armes utilisent ces nombres.
- **Les nombres à virgule** : un coup peut faire 5,2 dégâts. Le jeu garde la virgule pour ses calculs,
  et arrondit seulement pour l'affichage (5).

## Étape 182 : le style toon (dessin animé)

**Ce qu'on a fait**
- Le jeu passe en **style toon** : la lumière est faite d'**aplats nets** (éclairé / à l'ombre, sans long
  dégradé ni reflet brillant), et un **contour sombre** entoure le héros, les ennemis, le mannequin, les
  murs et les obstacles des salles.
- Un ennemi transparent (spectre, vampire intangible) perd son contour le temps d'être transparent.

**Notions apprises**
- **Le mode de lumière « toon »** : un matériau Godot sait calculer la lumière de plusieurs façons
  (`diffuse_mode`). En mode `DIFFUSE_TOON`, il passe d'un coup de la lumière à l'ombre. La netteté de cette
  limite dépend de la rugosité (`roughness`) : petite = limite nette.
- **La coque inversée** (le contour) : on redessine la forme un peu plus grosse, en noir, en ne gardant que
  ses faces de **derrière** (`cull_mode = CULL_FRONT`). La vraie forme cache presque tout : seul le bord qui
  dépasse se voit, et c'est le contour.
- **`next_pass` et `material_overlay`** : deux façons de dessiner un 2e matériau sur la même forme.
  `next_pass` est attaché au matériau (celui du personnage, rien qu'à lui) ; `material_overlay` est
  attaché à la forme (pratique pour les murs, dont le matériau est partagé).
- **Un shader** (`contour_boite.gdshader`) : un petit programme exécuté par la carte graphique pour chaque
  sommet et chaque pixel. Le nôtre pousse chaque coin d'une boîte vers l'extérieur, pour un contour sans trou.
- **Des fonctions « static »** : `StyleToon.contour()` s'appelle sans créer d'objet StyleToon. Une
  variable `static var` est partagée par tout le jeu : on y garde les matériaux de contour déjà créés.

## Étape 183 : le héros en 3D (le Chevalier)

**Ce qu'on a fait**
- Le héros n'est plus une capsule bleue : c'est un **chevalier animé** (modèle gratuit KayKit, licence
  CC0), en style toon avec contour. Il respire au repos, marche ou court selon sa vitesse, roule, accuse
  les coups, lance ses sorts, et tombe quand il meurt.
- Chaque coup a un **geste** : taille, balayage, estoc (coup droit), tournoiement, lancer, écrasement.
  Par défaut, le jeu le devine d'après la zone du coup (un tour complet = tournoiement...). On peut le
  choisir à la main dans l'Inspecteur (champ « Geste » d'une attaque).
- La lame de couleur (élément du combo, orange pendant la charge) devient une **traînée lumineuse**
  qu'on voit seulement pendant le coup : c'est le chevalier qui tient l'épée.
- Si le modèle ne se charge pas, le héros redevient la capsule : le jeu marche quand même.

**Notions apprises**
- **Un fichier glTF (.glb)** : le format standard des modèles 3D animés (Blender sait l'exporter).
  Il contient les formes, le squelette (les « os » qui font bouger les formes) et les animations.
- **L'importation** : Godot transforme le .glb en scène qu'il sait lire vite, et note ses réglages dans
  un fichier `.import` (à committer avec le modèle).
- **AnimationPlayer** : le lecteur d'animations du modèle. `play(nom, fondu)` passe d'une animation à
  l'autre en douceur ; `speed_scale` la joue plus vite ou plus lentement (pour caler un coup d'épée de
  1 seconde sur une attaque de 0,3 seconde).
- **Une fiche de modèle** (`DescriptionModele`) : le code ne connaît pas les noms des animations ; ils sont
  écrits dans la fiche. Un modèle fait dans Blender aura sa propre fiche, sans changer le code.
- **Les signaux** : le combat annonce « une attaque part » (`attaque_lancee`) ; le joueur l'écoute et
  fait jouer le geste. Le combat n'a pas besoin de savoir qu'il y a un modèle.

## Étape 184 : les ennemis en 3D

**Ce qu'on a fait**
- Les ennemis « humains » ont maintenant un **modèle 3D animé** (KayKit, licence CC0), en style toon :
  barbare (ennemi de base), voleur à l'arbalète (archer), squelettes (squelette, nécromancien, Champion
  des Ruines, Colosse d'os), chef barbare géant (boss des Ruines), mage géant (M le Maudit).
- Ils marchent, courent, attaquent avec un geste (coup de hache, tir d'arbalète, sort, tour sur
  soi-même, coup au sol...), accusent les coups, et tombent quand ils meurent. Les squelettes sortent de
  terre et s'effondrent en tas d'os.
- On les « lit » toujours aussi bien : un **voile rouge** monte pendant qu'ils préparent leur coup, un
  **flash blanc** quand ils sont touchés, la couleur de leurs statuts, et une lueur quand un boss s'énerve.
- Loups, golem, corbeau, spectre, élémentaires, Vampire... gardent leur forme simple (en style toon), en
  attendant leurs modèles faits dans Blender.

**Notions apprises**
- **Un os et un « BoneAttachment3D »** : les armes des squelettes sont des fichiers à part. On les accroche
  à l'os de la main (`handslot.r`) : le BoneAttachment3D suit cet os pendant les animations.
- **Les scènes héritées** : le squelette « hérite » de la scène de l'ennemi de base. Il reprend tout ce
  qu'elle contient, y compris son modèle (le barbare) ! On écrit donc `modele = null` (ou un autre modèle)
  dans chaque scène héritée qui ne doit pas l'avoir.
- **Garder un fichier en mémoire** : Godot oublie un fichier dès que plus rien ne s'en sert. Une
  variable `static var` (partagée par tout le jeu) garde les modèles déjà lus : pas de nouvelle lecture
  (ni d'à-coup) à chaque vague.

## Étape 185 : le décor des salles

**Ce qu'on a fait**
- Les salles ne sont plus de grosses boîtes de couleur : le sol est fait de **dalles de pierre**, les
  murs sont en **pierre taillée** (3 m de haut au fond et sur les côtés), et le mur du bas de l'écran est
  un **muret** bas, pour qu'il ne cache jamais le héros. Les piliers et les murets du plan sont remplacés
  par de vrais piliers et murets en pierre.
- Des **objets** sont posés le long des murs (tonneaux, caisses, tombes, cristaux...) et accrochés aux murs
  (torches, bannières), jamais devant une porte, au point de départ ou au centre de la salle (coffre,
  fontaine, marchand). Leur place change à chaque salle.
- Chaque monde a son allure : **Ruines** (dalles envahies d'herbes et de terre, bannières rouges, tonneaux),
  **Glacier** (pierre de glace bleue, piliers en cristaux, amas de cristaux), **Crypte** (pierre violacée,
  dalles d'ardoise, tombes, cercueils, crânes à bougies, os éparpillés, bannières vertes).
- Le jeu ne change pas : les collisions restent les boîtes du plan de salle (elles sont seulement cachées).
- Pièces 3D : packs **KayKit Dungeon Remastered** et **KayKit Halloween Bits** (licence CC0, Kay Lousberg).

**Notions apprises**
- **Un « kit » de pièces** : un seul fichier .glb qui contient plein de petites pièces (une dalle, un mur,
  un tonneau...), chacune avec son nom. Le jeu le lit une fois, puis pioche les pièces par leur nom.
- **Une palette de couleurs** : les pièces KayKit ne sont pas peintes une par une ; chaque endroit de la
  pièce pointe vers une case d'une petite image de couleurs (la « palette »). Changer la palette change
  les couleurs de toutes les pièces d'un coup : c'est ainsi que les mêmes murs deviennent de la glace
  (Glacier) ou de la pierre violacée (Crypte).
- **MultiMesh** : 100 dalles identiques dessinées en **une seule fois** (une forme, 100 places), au lieu
  de 100 objets. C'est beaucoup plus rapide, surtout sur téléphone.
- **Séparer l'allure et le jeu** : ce qu'on voit (le décor) et ce qui bloque (les boîtes de collision)
  sont deux choses différentes. On peut embellir sans rien casser au jeu.


## Étape 186 : l'ambiance lumineuse des mondes

**Ce qu'on a fait**
- Chaque monde a maintenant sa **lumière** à lui (fichiers `donnees/ambiances/*.tres`) :
  - **Ruines** : un soleil de fin d'après-midi, doré et bas (longues ombres bleutées), une brume chaude
    au loin et de la **poussière dorée** qui flotte dans l'air ;
  - **Glacier** : une lumière froide et claire, des ombres bleues, une brume bleue et de la **neige** qui
    tombe doucement ;
  - **Crypte** : un **clair de lune** violet, une brume basse au ras du sol et des **feux follets** verts.
- Les **flammes brillent** : les torches, les bougies des crânes et de l'autel, les lanternes, et un peu
  les cristaux de glace. Chaque flamme a un **halo** qui vacille, une tache de lumière chaude au sol, et
  les plus proches **éclairent vraiment** les murs et le héros autour d'elles (3 ou 4 par salle au plus).
- Les **bords de l'écran** sont doucement assombris (la « vignette »), d'une couleur propre à chaque monde.
- Nouvelle option dans **Pause → Options** : « Lumières des torches ». Décochée, les flammes brillent
  toujours mais n'éclairent plus autour d'elles (plus léger pour un téléphone qui rame).

**Notions apprises**
- **La lumière ambiante** : ce qui éclaire les zones à l'ombre. En lui donnant une couleur (bleu,
  violet...), on teinte toutes les ombres : c'est ce qui donne le plus de « caractère » à une image.
- **Un soleil bas** fait de longues ombres ; sa couleur (dorée, blanche, bleue) dit l'heure et l'humeur.
- **L'émission** : une partie d'un objet qui brille par elle-même (même dans le noir). Une image en
  noir (« ne brille pas ») avec les flammes en couleur (« brille ») dit au jeu quoi faire briller.
- **Le halo (« glow »)** : ce qui est très lumineux « déborde » un peu autour, comme dans un vrai œil.
- **La brume** : les choses lointaines (ou proches du sol) prennent peu à peu la couleur de la brume.
- **Une vraie lumière (OmniLight3D)** éclaire tout autour d'un point, mais elle coûte cher à dessiner,
  surtout sur téléphone : on en met peu, et une option permet de les couper.
- **Les particules** : beaucoup de petites images qui naissent, bougent et s'effacent (poussière,
  flocons) ; le jeu en met plus dans une grande salle.
- **Un shader** : un petit programme qui dit au téléphone de quelle couleur dessiner chaque point.
  La vignette en est un : plus on va vers les coins, plus c'est sombre.
- **Le « tonemap »** : la façon de ramener les lumières très fortes vers des couleurs affichables
  sans que tout devienne blanc.

## Étape 187 : le style « Grimoire » des menus

**Ce qu'on a fait**
- Trois maquettes de style ont été dessinées (Grimoire, Parchemin, Toon) ; la personne a choisi **Grimoire**.
- Tous les menus du jeu changent d'un coup : montée de niveau, trésors, boutique, menu Pause (et ses
  onglets), Collectionneuse, maître d'armes, pupitre de la salle d'essai, boîtes de dialogue, fin de partie.
  Panneaux sombres à bordure dorée, titres en lettres gravées dorées, texte couleur parchemin, boutons
  à cadre doré, onglets et barres de défilement assortis.
- Deux nouvelles polices (gratuites, licence OFL) : **Cinzel** pour les titres, **Alegreya** pour le texte.

**Notions apprises**
- **Un thème (Theme)** : un fichier qui dit à quoi ressemble chaque sorte de contrôle (bouton, panneau,
  texte, onglet...). On le donne au projet entier (Projet > Paramètres du projet > GUI > Theme > Custom) :
  tous les menus le suivent, sans toucher à chacun.
- **Les « overrides »** (réglages propres à un nœud) passent avant le thème. On a retiré les cadres et
  couleurs posés à la main dans chaque menu, pour que le thème s'applique partout.
- **Une variante de type (theme_type_variation)** : une version d'un contrôle dans le thème, par exemple
  « Titre » = un Label en lettres gravées dorées. On l'écrit sur le nœud (inspecteur : Theme > Type Variation).
- **Une StyleBox** : la « boîte » dessinée derrière un contrôle : couleur de fond, bordure, coins arrondis,
  ombre, marges intérieures. Un bouton en a une par état : normal, survolé, appuyé, désactivé, choisi.
- **Une police de secours (fallback)** : quand une police n'a pas un caractère (un emoji), Godot le cherche
  dans la police de secours.
- **Préparer une police** : on peut n'en garder que les caractères utiles (plus léger pour le web),
  choisir une graisse, et même l'agrandir, avec l'outil `fonttools`.

## Étape 188 : des cartes de choix animées

**Ce qu'on a fait**
- Les cartes de la montée de niveau, des trésors, de la boutique et de l'amélioration du sort sont
  refaites dans le style Grimoire : un bandeau de la couleur de l'élément en haut (deux couleurs pour une
  combinaison), la catégorie en petites capitales, un médaillon rond avec l'emoji, le nom en lettres
  gravées, la description, puis les prérequis, ce que le sort remplace ou le prix.
- Elles apparaissent l'une après l'autre en grandissant, grossissent un peu au survol (ou quand on les
  choisit au clavier / à la manette) avec une lueur de leur couleur, et un reflet de lumière les traverse.
- Sur téléphone, on peut maintenant faire défiler la liste en glissant le doigt sur une carte.

**Notions apprises**
- **Un contrôle fait maison** : `CarteChoix` est un `PanelContainer` (un cadre qui prend la taille de ce
  qu'il contient) avec son propre signal `pressed`, comme un bouton. Un `Button` ne grandit pas avec ce
  qu'on met dedans : d'où ce choix.
- **`_draw()`** : une fonction où l'on dessine soi-même (rectangles, polygones). Le bandeau, le filet doré
  et le reflet sont dessinés ainsi ; `queue_redraw()` demande de redessiner.
- **Un Tween** anime une propriété d'un nœud (transparence, taille) en douceur. `set_delay()` le fait
  attendre, `from()` dit d'où partir, `TRANS_BACK` le fait dépasser un peu puis revenir (effet « ressort »).
  `set_ignore_time_scale(true)` : il avance même quand le jeu est ralenti.
- **Le pivot** (`pivot_offset`) : le point autour duquel un contrôle grossit ou tourne ; au centre de la
  carte, elle grossit « sur place ».
- **Le filtre de souris « Pass »** : la carte reçoit le toucher, puis le laisse aussi à son parent (la
  liste qui défile). On ne choisit la carte que si le doigt n'a presque pas bougé.
- **Le focus caché** : `grab_focus(true)` donne le focus (pour la manette) sans le montrer ; au tactile,
  aucune carte n'est mise en avant avant qu'on la touche.

## Étape 189 : la Collectionneuse, le maître d'armes et le menu Pause en cartes

**Ce qu'on a fait**
- La **Collectionneuse** montre des cartes : la sorte de chose (arme, sort, objet et son élément),
  son emoji, sa description et son prix en 💎 Essence. Ce qui est débloqué est marqué « Débloqué » en
  vert ; ce qu'on vient d'acheter fait une petite fête. Les « ??? » montrent l'exploit à réussir avec
  une barre qui se remplit.
- Chez le **maître d'armes**, les coups et les sorts sont aussi des cartes : ceux du combo et le sort
  de départ brillent, ceux qui sont verrouillés sont grisés.
- Dans le **menu Pause**, les améliorations et les objets sont de petites cartes à lire.

**Notions apprises**
- **Réutiliser un contrôle** : la même `CarteChoix` sert partout. On lui a ajouté des réglages
  (« choisissable », « choisie », version compacte) plutôt que de refaire une carte par menu.
- **Une barre d'avancement (ProgressBar)** : une valeur entre 0 et un maximum, dessinée par le thème.
- **`await`** : « attendre » quelque chose (ici, l'image suivante) au milieu d'une fonction, le temps
  que les cartes soient placées, avant de faire défiler la liste jusqu'à l'une d'elles.

## Étape 190 : l'interface en jeu

**Ce qu'on a fait**
- En haut à gauche, une « plaque » : le niveau dans un médaillon doré, entouré d'un anneau violet qui
  se remplit avec l'expérience ; la barre de vie (avec une traînée claire quand on perd de la vie, une
  lueur verte quand on se soigne, une bordure qui bat quand il reste peu de vie) ; l'or et l'Essence.
- En bas à droite (clavier et manette) : le sort dans un médaillon rond, avec sa recharge en « camembert »,
  ses utilisations et un anneau de lumière quand il est prêt. Au tactile, le bouton du sort a aussi cet
  anneau.

**Notions apprises**
- **Dessiner l'interface soi-même** (`_draw()`) : cercles (`draw_circle`), arcs (`draw_arc` : l'anneau
  d'expérience), boîtes (`draw_style_box`), textes (`draw_string`, avec un contour pour bien les lire).
- **`draw_set_transform()`** : déplacer et agrandir ce qu'on dessine ensuite (le nombre qui « saute »).
- **Une valeur affichée qui rattrape la vraie** : à chaque image, on la rapproche un peu de la vraie
  (`lerpf`, `move_toward`) ; c'est ce qui rend les barres fluides.
- **Le temps réel** : `Time.get_ticks_msec()` avance même quand le jeu est ralenti, contrairement au
  `delta` de `_process()`.

## Étape 191 : les effets visuels des sorts

**Ce qu'on a fait**
- Chaque sort lancé fait un **éclat** de sa couleur aux pieds du héros (anneau qui s'élargit, étincelles).
- La **Boule de feu** a un halo et une traînée de flammes ; son explosion est une boule de flammes avec
  des braises, de la fumée et une onde au sol qui montre jusqu'où elle a touché.
- Le **Torrent** est une goutte allongée qui laisse des gouttelettes et éclabousse en touchant.
- La **Bourrasque** souffle des traits de vent qui filent dans le cône, avec des bouffées de poussière.
- La **Surcharge** entoure le héros de petits éclairs qui crépitent et d'une lueur violette.

**Notions apprises**
- **Les particules (CPUParticles3D)** : un nœud qui fait naître plein de petites images. On règle combien
  (`amount`), combien de temps elles vivent (`lifetime`), d'où elles partent (`emission_shape`), dans
  quelle direction et à quelle vitesse, la pesanteur (`gravity`), le freinage (`damping`), leur taille
  au fil de leur vie (une courbe, `Curve`) et leur couleur (un dégradé, `Gradient`).
- **Une seule fois ou en continu** : `one_shot` pour une explosion (toutes d'un coup grâce à
  `explosiveness`), en continu pour une traînée.
- **Coordonnées du monde** (`local_coords` décoché) : les particules restent là où elles sont nées, même si
  le projectile avance ; c'est ce qui dessine une traînée. Quand le projectile disparaît, on garde sa
  traînée un instant (`reparent()` : changer un nœud de parent sans le recréer).
- **Le mélange additif** (`blend_mode` ADD) : la couleur s'ajoute à ce qu'il y a derrière, comme de la
  lumière ; le noir devient donc invisible.
- **Une image fabriquée en code** (`GradientTexture2D` en cercles) : un rond doux, sans fichier à importer.
- **Un effet réglable dans l'éditeur** : les explosions sont des scènes (`acteurs/effets/sorts/`) dont on
  peut changer les particules à la main ; le script `EffetPonctuel` les lance puis les efface.

## Étape 192 : dix réglages (demande du 04/12/2026)

**Ce qu'on a fait**
- **M le Maudit** ne surgit plus jamais dans une salle où il y a une **fontaine**.
- **Combat doré** : les ennemis lâchent **4 fois** plus d'or (3 avant).
- **Marée haute** renforce aussi les **sorts d'eau** (le Torrent) : +20 % par prise.
- Les **combinaisons élémentaires** (Vents ardents, Njord, Aquafulgur, Supersub) arrivent au **niveau 8**
  dans les deux éléments (10 avant).
- L'**aspiration** (anneaux verts au sol) est encore plus transparente.
- La **lumière** est plus douce : moins de halo, des flammes de torches moins fortes.
- Avec **Souplesse**, le héros esquive d'une **vraie roulade** : un tour complet vers l'avant.
- La vague suivante arrive **10 s plus tard** (27 s au lieu de 17).
- Les **maisons de monstres** sont 2 fois plus rares (une salle sur vingt).
- Le **tableau de fin**, après une mort, dit **dans quelle salle** on est tombé (« Mort dans », « Salle »).

**Notions apprises**
- **Tourner autour d'un point** : pour faire tourner le modèle autour de sa taille (et pas de ses pieds),
  on le ramène au point de rotation, on le tourne, puis on le remet en place : c'est ce que calcule
  `Transform3D(base, pivot - base * pivot)`.
- **Un groupe pour retrouver des nœuds** : chaque fontaine rejoint le groupe « fontaines » ; la partie
  regarde si l'une d'elles est dans la salle (`is_ancestor_of` : « ce nœud est-il à l'intérieur de
  celui-là ? »).
- **Un paramètre facultatif** (`nom_salle: String = ""`) : on ajoute une information à une fonction sans
  changer les endroits qui l'appellent déjà.

## Étape 193 : réglages du 05/12/2026

**Ce qu'on a fait**
- Les **combinaisons élémentaires** demandent maintenant le **niveau 7** dans les deux éléments.
- Le **coffre-fort de Midas**, le **Parieur** et le **Frère de sang** sont 2 fois plus rares (1 porte sur 40).
- **Tout coup du joueur interrompt un ennemi qui attaque** (pas les boss, les mini-boss, M le Maudit ni le
  golem de glace).
- Le **Glacier** a **une salle de plus** avant son boss (7 au lieu de 6).
- On peut ouvrir le **menu Pause pendant le choix d'un bonus** (Échap, Start ou le bouton « Menu Pause »),
  pour regarder son inventaire avant de choisir.

**Notions apprises**
- **Mémoriser d'où l'on vient** : la variable `pause_sur_choix` retient que la pause a été ouverte depuis
  l'écran de choix ; en la fermant, on rouvre ce choix au lieu de relancer le jeu.
- **Une fonction qui répond par vrai ou faux** (`_est_interrompu_par(coup)`) rend une règle à plusieurs
  conditions facile à lire et à changer à un seul endroit.

## Étape 194 : de vrais coffres (05/12/2026)

**Ce qu'on a fait**
- Les coffres sont maintenant de **vrais coffres 3D** (pack KayKit) au lieu de deux boîtes. Le couvercle
  **bascule** quand on l'ouvre, et des **étincelles jaillissent**. Fermé, un coffre a une lueur au sol
  et quelques étincelles qui montent.
- **Trésor** : bois et fer. **Statistique** : argent et bleu nuit. **Trésor de Midas** : bien plus grand,
  or et pourpre, plein de pièces, sur un **socle de marbre**, entouré de **tas de pièces d'or**, sous un
  **rayon de lumière dorée** ; il est au milieu des coffres de la salle.

**Notions apprises**
- **Une palette** : une seule petite image contient toutes les couleurs des pièces KayKit (une case par
  matière). En la repeignant (le fer devient de l'or, le bois devient pourpre), on obtient un autre
  coffre sans toucher à sa forme.
- **Une charnière** : le couvercle est rangé dans un nœud vide placé à l'endroit de la charnière ; il
  suffit de faire tourner ce nœud (`rotation.x`) pour que le couvercle s'ouvre comme un vrai.
- **Un shader** (`rayon_lumiere.gdshader`) : un petit programme qui dit au GPU comment colorier chaque
  point d'une forme ; ici, un cylindre de lumière qui s'efface en montant et sur ses bords.
- **`process_mode = ALWAYS`** : ce nœud continue de bouger même quand le jeu est en pause (les étincelles
  et le couvercle s'animent derrière l'écran de choix).

## Étape 195 : le vrai Frère de sang (05/12/2026)

**Ce qu'on a fait**
- Le **Frère de sang** n'est plus une capsule : c'est **le modèle du héros** (le chevalier), **repeint** :
  armure noire, cape rouge sang, visage blême, épée et bouclier noirs. Une lueur rouge l'entoure au sol,
  et il lève le bras quand on accepte son pacte.

**Notions apprises**
- **Repeindre un modèle sans le refaire** : on garde ses formes et ses animations, on change seulement
  son image des couleurs (sa *texture*). La fiche du modèle (`DescriptionModele`) a maintenant un réglage
  `texture` pour ça : le même chevalier sert au héros et à son double.
- **Un personnage qui ne bouge pas peut quand même être animé** : on appelle `mettre_a_jour(delta, 0.0)`
  à chaque image (vitesse 0 = animation de repos).

## Étape 196 : le Shopper du marché noir (05/12/2026)

**Ce qu'on a fait**
- Un nouveau marchand, **très rare** (3 % des salles terminées, 10 fois moins que le Shopper) : le
  **marché noir**, encapuchonné en violet sombre. Il vend des **améliorations de niveau, 300 or l'une**,
  autant qu'on veut : chacune se choisit comme une montée de niveau, sans gagner de niveau.

**Notions apprises**
- **Réutiliser plutôt que réécrire** : l'écran « montée de niveau sans niveau » existait déjà pour le
  Frère de sang (`Hud.offrir_ameliorations`) ; le marché noir n'a qu'à faire payer, puis l'appeler.
- **Extraire une fonction** (`_placer_marchand`) : le Shopper et le marché noir se posent de la même
  façon ; une seule fonction, deux appels.
- **Vérifier avant de faire payer** : s'il n'y a plus rien à proposer, le marchand ne vend rien (on ne
  paie jamais pour un écran vide).

## Étape 197 : les créatures du Glacier ont leurs modèles (05/12/2026)

**Ce qu'on a fait**
- Les ennemis du 2e monde ne sont plus des capsules :
  - **loup des glaces** : un vrai loup à quatre pattes, gris-bleu glacé, yeux bleus ;
  - **loup alpha** (mini-boss) : le même loup, beaucoup plus grand et plus sombre, yeux ambre ;
  - **golem de glace** : un robot de glace qui saute en arrivant (il garde sa résistance aux coups) ;
  - **esprit du blizzard** : un mage de glace, blanc et bleu ;
  - **Loup-garou** (boss) : une bête debout, fourrure sombre, oreilles pointues, yeux jaunes ; il lève
    les bras pour hurler quand il appelle la meute.
- Le loup vient d'un renard gratuit (exemples glTF de Khronos), le golem d'un robot gratuit (Quaternius) :
  ils sont repeints aux couleurs du Glacier par un petit programme (`outils/modeles/preparer_creatures.py`).

**Notions apprises**
- **Les unités d'un modèle** : le renard était en centimètres (1,5 m de long = 150 unités) et le robot
  cachait une échelle × 100 dans son squelette. On les remet en **mètres**, sans rien changer à leur
  allure : sinon le contour du style toon (épais de quelques centimètres) devient 100 fois trop gros.
- **Les licences** : « CC0 » = libre, sans rien à faire ; « CC BY » = libre **à condition de citer les
  auteurs**. Le squelette du renard est en CC BY : leurs noms sont dans `modeles/creatures/LICENCE_loup.txt`.
- **Accrocher un objet à un os** : les oreilles du Loup-garou sont un petit modèle à part, posé sur l'os
  de la tête (`objet_tete`) : elles suivent la tête dans toutes les animations.
- **Un modèle sans animation d'attaque** : le loup n'en a pas ; il bondit avec son animation de course.
  Et quand le Loup-garou court autour de la salle, on ne joue pas de geste (`anim_estoc` vide) : il garde
  l'animation de course, à la bonne vitesse.

## Étape 198 : réglages du 05/12 (Torrent, Voyageur, mondes, Frère de sang, M le Maudit) (05/12/2026)

**Ce qu'on a fait**
- **Torrent** : 15 dégâts par jet (10 avant), aux trois niveaux du sort.
- **Voyageur D.D** : on peut retirer jusqu'à **5 objets** (3 avant).
- **Expérience** : les ennemis du Glacier en donnent **+50 %**, ceux de la Crypte **+100 %** (boss compris).
- **Plus de salles** : 9 salles avant le boss au Glacier (7 avant) et dans la Crypte (6 avant).
- **Frère de sang** : 3 améliorations au lieu de 2.
- **M le Maudit** vaincu laisse **trois coffres** : le coffre au trésor, un trésor de Midas et un coffre de
  statistique.

**Notions apprises**
- **Un réglage par monde** (`Monde.multiplicateur_experience`) plutôt qu'un réglage par ennemi : on change
  un seul nombre dans `glacier.tres` et tous les ennemis du monde suivent.
- **Passer un réglage de proche en proche** : le monde le donne à la partie, la partie à la salle, la salle à
  chaque ennemi qu'elle fait apparaître (comme les PV et les dégâts).
- **Une boucle pour placer une rangée d'objets** : on calcule l'écart entre deux coffres et le milieu de la
  rangée, puis chaque coffre se place à « milieu − demi-rangée + numéro × écart ».

## Étape 199 : Larme d'ondine, Combativité et Focus (05/12/2026)

**Ce qu'on a fait**
- Un nouvel objet d'eau, **Larme d'ondine** 💧 : +50 PV maximum (dans les coffres et chez le Shopper).
- Deux améliorations générales (carte « Général », une fois chacune) :
  - **Combativité** 🌱, après 2 Vigueur : +30 PV maximum, et +20 PV à la fin de chaque salle ;
  - **Focus** 👁, après 2 Concentration : une utilisation de plus pour le sort (s'il est offensif).

**Notions apprises**
- **Un nouveau « crochet »** : `quand_salle_terminee()` ne fait rien dans `Amelioration` ; Combativité
  le remplace. La partie n'a qu'à prévenir toutes les améliorations du joueur à la fin d'une salle :
  une future amélioration « fin de salle » n'aura rien à changer dans la partie.
- **`is`** (« est-ce un ... ? ») : dans la liste des objets du joueur, on ne prévient que ceux qui sont des
  `Amelioration` (les autres objets n'ont pas ce crochet).
- **Réutiliser une fonction existante** : Focus appelle `ajouter_utilisations()`, déjà écrite pour le
  Parchemin d'écho.

## Étape 200 : la salle de la Loterie (05/12/2026)

**Ce qu'on a fait**
- Une nouvelle salle, **une fois par monde** (toujours avant le boss) : **le forain** (un mage en
  costume rouge et or) et sa **grande roue**. On lui parle : un tirage gratuit. La roue tourne, ralentit
  et s'arrête sur un lot : Vigueur, Puissance, Agilité ou Concentration (1 à 3 fois), 2 niveaux,
  300 pièces d'or ou un trésor de Midas. Puis la roue disparaît.
- La Loterie remplace une porte à un moment tiré au hasard ; si on ne la prend pas, elle revient, et au
  dernier choix avant le boss c'est la seule porte.

**Notions apprises**
- **Construire une forme en code** (`SurfaceTool`) : les parts colorées de la roue sont des triangles
  (le centre + deux points du bord), avec une couleur par sommet.
- **Les angles** : un point du cercle à l'angle θ est en (sin θ, cos θ) × rayon. Pour qu'une part
  s'arrête sous l'aiguille, on calcule l'angle d'arrivée, puis on ajoute plusieurs tours complets.
- **Un Tween qui ralentit** (`EASE_OUT`, `TRANS_QUART`) : rapide au début, très lent à la fin, comme
  une vraie roue de foire.
- **`await`** : « attends ce signal » ; le forain attend que la roue s'arrête (`arretee`) avant de
  donner le lot.

## Étape 201 : 10 plans de salle (05/12/2026)

**Ce qu'on a fait**
- **10 nouveaux plans de salle** pour les combats et les trésors des 3 mondes : la cour, la galerie, la
  croix, les alcôves, l'équerre, les murets, la nef, l'éboulis, le T et le vestibule. Ils restent
  presque carrés ou rectangulaires (des niches, une aile, une entrée), pour garder un bon gameplay.
- Les salles **alternent** : un plan vu dans les 4 dernières salles n'est pas repris tout de suite.
- **2 nouvelles arènes de boss** (la grande cour, la grande croix), très dégagées au milieu.
- Le décor de chaque monde (dalles, murs, torches, objets) habille aussi les salles qui ne sont pas de
  simples rectangles.

**Notions apprises**
- **Générer des fichiers avec un petit programme** : on décrit chaque salle en quelques lignes
  (rectangles du sol, obstacles, repères) dans `outils/salles/generer_plans.py`, et le programme écrit
  les scènes `.tscn`. Il calcule lui-même les murs tout autour du sol, vérifie que rien n'est mal placé
  (repères sur le sol, coffres hors des piliers, centre libre) et dessine un aperçu de chaque plan.
- **Un sol en plusieurs morceaux** : une salle en T = 2 rectangles (« Forme » et « Forme2 »). Le premier
  reste le sol « principal » (son centre = le centre de la salle).
- **« Tâter » de chaque côté** : pour savoir de quel côté un mur regarde, on teste si le point juste devant
  chacune de ses faces est sur le sol. Plus sûr que « vers le centre » quand la salle a des coins rentrants.
- **Éviter les répétitions** : on garde une petite liste des derniers plans tirés ; quand elle dépasse
  4, on retire le plus ancien (`pop_front()`), comme une file d'attente.

## Étape 202 : la clairière du hub (05/12/2026)

**Ce qu'on a fait**
- Le hub devient une **grande clairière ronde en ruines** : herbe, arbres d'automne, rochers, colonnes
  brisées, chemins de pierres et feuilles qui tombent.
- Au centre : une **grande statue en or du héros**, sur un socle de pierre. Elle devient transparente
  quand on passe derrière, pour ne jamais cacher le héros.
- **Chaque personnage a son coin** : armes pour le maître d'armes, étagères de fioles pour la
  Collectionneuse, malles pour le Voyageur, trophées de monstres pour Zango, enclos du mannequin, grande
  arche pour le portail des parties.

**Notions apprises**
- **Construire un décor en code** : au lieu de placer 200 pièces à la main dans l'éditeur, le script
  `clairiere.gd` les pose avec des règles (« un arbre tous les 3 m autour du cercle », « une colonne là où
  il n'y a rien »). Un **nombre de départ** (`graine`) rend le hasard toujours identique : la clairière
  est la même à chaque visite.
- **Réserver des places** : chaque chose posée note sa place et sa taille ; avant de poser autre chose,
  on vérifie que c'est libre (la distance entre deux centres doit dépasser la somme des rayons).
- **Une image créée en code** (`Image`, `ImageTexture`) : l'herbe est dessinée pixel par pixel (trois
  verts en vagues + un peu de hasard + des fleurs), donc pas de fichier image à importer.
- **Figer une animation** : `play()`, puis `seek()` (aller à un instant précis), puis `pause()` : la
  statue garde la pose du héros qui lève son épée.
- **La transparence** d'un matériau (`transparency` + l'alpha de sa couleur) : pour que la statue
  s'efface doucement, on fait varier son opacité un peu à chaque image (`move_toward`).

**Réglage (après essai)** : l'image du hub était un peu floue et trop lumineuse, et des sapins paraissaient
blancs. Dans `donnees/ambiances/hub.tres` : moins de halo (0,5 → 0,25, et seulement sur ce qui brille
beaucoup : seuil 1,25), deux fois moins de brume (0,012 → 0,006, et plus sombre), un soleil un peu plus
doux (1,05 → 0,95) et un peu plus de contraste. Le **halo** (« glow ») fait déborder la lumière des choses
très claires : les sapins jaune pâle, en plein soleil, en étaient délavés.


**Correctif (décor tout blanc)** : sur la version web, les arbres, l'arche, les dalles... étaient tout
blancs. La cause : la lueur des pièces du décor. On voulait « blanc × l'image des lueurs » (noir = ne
brille pas), mais Godot, par défaut, **ajoute** la couleur et l'image (`emission_operator = ADD`) :
blanc + noir = blanc, donc tout le décor brillait en blanc (et le halo débordait sur l'herbe). Une ligne
corrige tout : `emission_operator = EMISSION_OP_MULTIPLY`. Les salles (Ruines, Crypte, Glacier) en
profitent aussi : seules les flammes et les cristaux brillent maintenant.
- **Notion** : lire le code de Godot lui-même (il est public) quand un réglage ne fait pas ce qu'on
  croit : la formule de la lueur y est écrite noir sur blanc.

## Étape 203 : réglages (bouton Pause, Fureur, Bourrasque, Roulade tempête)

**Ce qu'on a fait**
- Pendant une montée de niveau (et tout écran de choix), le bouton du **menu Pause** est maintenant un
  rond « II » **en haut à droite**, à la même place qu'en jeu (avant : un bouton sous les cartes).
- Le **Loup-garou** (boss du Glacier) gagne **1 cumul de Fureur** par loup vaincu, au lieu de 2.
- La **Bourrasque** fait **deux fois plus de dégâts** à tous ses niveaux (16, puis 32 et 48 ; ses
  souffles suivants aussi).
- La **Roulade tempête** va **1,5 fois plus loin** (6 m) au lieu de 2 fois.

**Notions apprises**
- **Les ancres** (`anchor_left`, `anchor_right`...) : elles accrochent un bouton à un bord de l'écran.
  Ancré à droite (1,0) avec des décalages négatifs (`offset_left = -74`), le bouton reste collé au coin
  haut-droit, quelle que soit la largeur de l'écran.
- **Une variante du thème** (`BoutonRond`) : un style de bouton rond (coins arrondis à la moitié de sa
  taille) rangé dans le thème, réutilisable par n'importe quel bouton via `theme_type_variation`.

## Étape 204 : Aquafulgur = Kirin puis Kirin 2

**Ce qu'on a fait**
- **Aquafulgur** (Eau + Foudre) n'a plus que deux cartes : **Kirin** puis **Kirin 2**. Les trois autres
  (Combo, Tourbillon et Estoc d'Aquafulgur) sont retirées. Ces cartes sont **proposées seules** : la
  première fois qu'on choisit Aquafulgur, Kirin est le seul choix.
- **Kirin** rend les orbes d'eau **noires** (avec une lueur violette) et **50 % plus grosses**.
- **Kirin 2** (nouvelle carte) : chaque **éclair** passe d'abord par l'orbe d'eau la plus proche (même
  très loin) et lui donne **1 charge de foudre**, puis file vers l'**ennemi le plus proche du héros**.
  Une orbe à 3 charges lance à son tour un éclair : on peut avoir de belles réactions en chaîne !

**Notions apprises**
- **Un réglage dans les données** (`Element.cartes_seules`) plutôt qu'un « si c'est Aquafulgur » dans le
  code : demain, un autre élément pourra faire pareil en cochant une case.
- **Copier une ressource partagée** (`shape.duplicate()`) : toutes les orbes partagent la même forme de
  collision ; pour en grossir UNE, on lui donne sa propre copie.
- **`call_deferred`** : l'orbe chargée par l'éclair réagit « un peu plus tard » (à la fin de l'image).
  Sinon, un éclair lancerait un éclair qui lancerait un éclair... tous en même temps, les uns dans les
  autres.
- **Une réaction en chaîne qui s'arrête toute seule** : chaque éclair coûte 3 charges et n'en donne
  qu'une ; il y a donc forcément de moins en moins d'éclairs.

## Étape 205 : objet vent « Voile du zéphyr »

**Ce qu'on a fait**
- Nouvel objet de la famille **Vent** : le **Voile du zéphyr** 💨 (90 or chez le Shopper, ou dans les
  coffres). Pendant la roulade, on reste **invulnérable 50 % plus longtemps**.
- Sans lui, on est invulnérable pendant les 80 % du début de la roulade. Avec lui : 120 %, c'est-à-dire
  toute la roulade, et encore un tout petit instant après (le héros reste blanchi pendant ce temps).

**Notions apprises**
- **Un multiplicateur plutôt qu'une valeur** : l'objet multiplie `facteur_invulnerabilite` (× 1,5) au lieu
  de changer la part d'invulnérabilité. Si un autre objet fait pareil un jour, les deux se cumulent.
- **Faire durer un effet après la fin d'une action** : à la fin de la roulade, on calcule ce qui reste
  (`invulnerabilite_apres`) et on le décompte à chaque image, comme un petit chronomètre.

## Étape 206 : la Collectionneuse rangée en onglets

**Ce qu'on a fait**
- Le menu de la Collectionneuse a maintenant **3 onglets** : **Armes**, **Sorts**, **Objets**. Pour les
  sorts et les objets, des **sous-onglets par élément** (🔥 Feu, 💧 Eau, 💨 Vent, ⚡ Foudre, Neutre).
- Chaque onglet dit où on en est : « Objets 12/32 » = 12 débloqués sur 32 (✨ devant s'il y a un exploit
  tout juste réussi dedans).
- Dans chaque sous-onglet, les cartes sont rangées sous trois titres : **À débloquer**, **Exploits à
  réussir**, **Déjà débloqués** (ces dernières en plus petit).
- À l'ouverture, le menu va tout seul là où on peut **acheter quelque chose** avec son Essence.

**Notions apprises**
- **Des onglets faits avec des boutons** : un bouton « à bascule » (`toggle_mode`) reste enfoncé quand on
  appuie dessus ; dans un **`ButtonGroup`**, un seul bouton du groupe peut être enfoncé à la fois (comme
  les boutons d'une vieille radio).
- **`HFlowContainer`** : il range ses enfants en ligne et passe à la ligne suivante quand il n'y a plus de
  place : sur un téléphone étroit, les sous-onglets se mettent sur deux lignes tout seuls.
- **`filter()` avec une petite fonction** (`func(d) -> bool: return ...`) : garder seulement les éléments
  d'une liste qui répondent « vrai » (ex. les objets de la famille Feu).

## Étape 207 : la Collectionneuse, onglet « À acheter » et Voile du zéphyr

**Ce qu'on a fait**
- Le **Voile du zéphyr** 💨 et la **Larme d'ondine** 💧 sont maintenant chez la Collectionneuse
  (35 Essence chacun) : il faut les débloquer avant de les trouver dans les coffres ou chez le Shopper.
- Un nouvel onglet, le premier : **💎 À acheter**. Il réunit tout ce qu'on peut acheter tout de suite
  (armes, sorts et objets mélangés), rangé par sorte, du moins cher au plus cher. Ce qu'on vient
  d'acheter y reste en bas (« Tout juste débloqués ») jusqu'à ce qu'on ferme le menu.
- Sur un téléphone, le nombre de chaque onglet passe sous son titre (« Objets » puis « 12/34 »), pour
  que les 4 onglets tiennent.
- Nouvelle règle : chaque nouvelle arme, chaque nouveau sort et chaque nouvel objet ira chez la
  Collectionneuse. Les onglets se remplissent tout seuls à partir de sa liste.

**Notions apprises**
- **Un retour à la ligne dans un texte** : `"\n"` dans une chaîne de caractères veut dire « passe à la
  ligne ». Un bouton l'affiche sur deux lignes.
- **Trier avec plusieurs critères** : on compare deux petits tableaux `[sorte, prix, nom]` case par case ;
  la 2e case ne compte que si les 1res sont égales (comme l'ordre alphabétique, lettre par lettre).
- **Les données décident** : le menu ne connaît aucun objet par son nom ; il lit la liste de la
  Collectionneuse. Ajouter une ligne à cette liste suffit pour qu'un objet apparaisse dans le bon onglet.

## Étape 208 : les dégâts de tous les sorts doublés

**Ce qu'on a fait**
- **Boule de feu** : 60 dégâts (au lieu de 30), et ses éclats (niveau 3) 24 au lieu de 12.
- **Bourrasque** : 32 dégâts (niveau 2 : 64, puis 32 par souffle ; niveau 3 : 96, puis 64 par souffle).
- **Torrent** : 30 dégâts par jet, à tous les niveaux.
- La Surcharge ne fait pas de dégâts elle-même : rien à doubler. Les gouttes qui jaillissent des orbes
  (Torrent niveau 3) viennent du Mouillé, partagé avec d'autres effets : elles ne changent pas.

**Notions apprises**
- **Les chiffres sont dans les données** : on n'a touché à aucun script, seulement la ligne `degats = ...`
  de chaque fichier de sort (`donnees/sorts/*.tres`). C'est l'intérêt d'une architecture « data-driven ».
- **Une attaque peut en contenir d'autres** : un sort de niveau 3 décrit son coup principal, mais aussi ses
  éclats ou ses souffles d'écho, chacun avec ses propres dégâts : il faut penser à tous les doubler.

## Étape 209 : la Surcharge agrandit la zone des coups

**Ce qu'on a fait**
- Pendant la **Surcharge** (à tous ses niveaux), la **zone touchée par les coups de l'arme est 2 fois
  plus grande** : elle porte 2 fois plus loin, et un coup en rectangle est aussi 2 fois plus large.
  Les projectiles et les pièges de l'arme (jet) sont 2 fois plus gros.
- Quand un coup frappe, la zone dessinée au sol **s'illumine** (couleur violette de la Surcharge, qui
  clignote un peu) et **crépite de petits éclairs**. La lame (ou sa traînée) s'allonge pendant l'attaque.
- Les sorts ne changent pas (seulement les coups de l'arme).

**Notions apprises**
- **Un paramètre facultatif** : `trouver_cibles(lanceur, direction, groupe, echelle := 1.0)`. Si on ne
  donne pas `echelle`, elle vaut 1 : les ennemis, qui utilisent la même fonction, ne changent pas.
- **Agrandir un dessin sans le refaire** : la zone au sol est un `MeshInstance3D` ; changer son `scale`
  (sur X et Z seulement, pour qu'elle reste plate) l'étire, au lieu de fabriquer une nouvelle forme.
- **`to_global()`** : transforme un point « vu depuis la zone » (devant elle, à 1 m) en position dans le
  monde, en tenant compte de sa place, de son orientation et de son échelle. Pratique pour faire
  naître les petits éclairs au hasard DANS la zone.
- **Réutiliser du code** : le dessin en zigzag de l'éclair a été mis à part (`_zigzag`), puis utilisé par
  le grand éclair ET par les petits éclairs, avec d'autres réglages (plus fins, plus brefs).

## Étape 210 : moins d'à-coups (shaders gardés, carte de navigation gardée)

**Ce qu'on a fait**
- Le jeu se figeait un instant à certains moments : Surcharge, nouvelle salle, apparition des ennemis,
  premier boss... La cause la plus probable : la **fabrication des shaders** (voir plus bas).
- Nouveau « gardien » `GardeMateriaux` (autoload) : chaque fois qu'un objet 3D arrive dans le jeu, il
  regarde ses matériaux et garde de côté **une copie de chaque sorte de matériau**, pour toute la séance.
  Ainsi, Godot ne jette plus les shaders : chacun n'est fabriqué **qu'une seule fois**. Avant, le cercle
  d'apparition (ou l'aura de Surcharge) refabriquait son shader à CHAQUE vague (ou activation).
- La **carte de navigation** (le chemin des ennemis) d'un plan de salle n'est plus recalculée à chaque
  fois : elle est gardée et réutilisée la prochaine fois qu'on tombe sur ce plan.
- Rien ne change à l'écran : c'est seulement plus fluide (surtout à partir de la 2e fois).

**Notions apprises**
- **Shader** : le petit programme que la carte graphique exécute pour dessiner un matériau. Godot le
  « compile » (le traduit pour la carte graphique) la première fois qu'il dessine ce matériau. Sur
  téléphone et dans un navigateur (WebGL), ça peut prendre une fraction de seconde : le jeu se fige.
- **Des matériaux partagent un shader** : deux matériaux avec les mêmes cases cochées (transparence,
  « sans lumière »...) mais des couleurs différentes utilisent le même shader ; la couleur lui est
  simplement donnée. Quand plus AUCUN matériau ne s'en sert, Godot le jette pour libérer de la place.
- **Le signal `node_added`** de l'arbre de scène : émis pour chaque nœud qui arrive dans le jeu. Un
  autoload peut l'écouter pour « surveiller » tout ce qui apparaît, sans toucher aux autres scripts.
- **`call_deferred()`** : on attend la fin de l'image pour examiner les objets arrivés, car c'est
  souvent dans leur `_ready()` (juste après leur arrivée) qu'ils reçoivent leurs matériaux.
- **Un cache** (variable `static`) : on garde un résultat long à calculer (la carte de navigation) pour
  le réutiliser au lieu de le recalculer.

## Étape 211 : préchauffage derrière l'écran « Chargement… », fondu entre les salles

**Ce qu'on a fait**
- **Entrée d'un monde** (début de partie, portail) : un écran noir « Chargement… » s'affiche. Derrière, le
  jeu prépare le monde : il charge les **modèles 3D** de tous ses ennemis (boss, mini-boss, M le Maudit,
  créatures invoquées comprises), cherche les matériaux des sorts, objets, projectiles et effets dans les
  fichiers, puis **dessine une fois chaque sorte de matériau** devant la caméra. Les shaders sont donc
  fabriqués pendant l'écran noir, pas en plein combat. Puis l'écran revient en fondu.
- **Changement de salle** : court **fondu au noir**, la salle se construit à l'abri des regards, puis
  l'écran revient. Les ennemis attendent la fin du fondu pour arriver.
- Le gardien note chaque sorte de matériau vue dans un fichier (`user://materiaux_vus.json`) : à la
  partie suivante, même les effets fabriqués en code (éclairs, auras...) sont préparés dès le départ.

**Notions apprises**
- **Préchauffer** : on ne peut pas éviter la fabrication d'un shader, mais on peut choisir QUAND elle a
  lieu : pendant un écran de chargement plutôt qu'en plein jeu.
- **Une scène se lit sans être fabriquée** : `PackedScene.get_state()` donne les réglages écrits dans le
  fichier (`SceneState`), ce qui permet d'y trouver des matériaux sans faire apparaître la scène (un
  projectile fabriqué « pour voir » se mettrait à voler !).
- **Parcourir des données liées** avec une **pile** : on part de quelques ressources (un monde, le
  catalogue des bonus), on lit ce qu'elles citent, qu'on ajoute à la pile, et ainsi de suite. Une liste
  « déjà vues » évite de tourner en rond.
- **Des fonctions qui attendent** (`await`) : `await get_tree().process_frame` attend l'image suivante ;
  une fonction qui contient `await` peut elle-même être attendue (`await rideau.fermer(0.15)`).
- **JSON** : un format de texte simple pour enregistrer des listes et des dictionnaires dans un fichier
  (`JSON.stringify` pour écrire, `JSON.parse_string` pour relire).

## Étape 212 : 2 salles de plus dans chaque monde

**Ce qu'on a fait**
- Chaque monde a **2 salles de plus** avant le boss : les Ruines 8 (au lieu de 6), le Glacier et la
  Crypte 11 (au lieu de 9). La fiche du Lexique sur les boss est à jour.

**Notions apprises**
- **Un seul chiffre à changer** : le nombre de salles est un réglage du fichier de chaque monde
  (`nombre_salles` dans `donnees/mondes/*.tres`). Tout le reste (Loterie tirée parmi les salles,
  compteur « salle / N », porte unique vers le boss) s'adapte tout seul.

## Étape 213 : 3 nouveaux lots à la Loterie

**Ce qu'on a fait**
- La grande roue a maintenant **10 parts** (au lieu de 7) :
  - 🎰 **Super bingo** : 5 améliorations générales, choisies l'une après l'autre (3 cartes à chaque fois) ;
  - 🔄 **Choix supplémentaire** : 3 relances de la boutique du Shopper pour la partie (nouveau bouton
    « 🔄 Relancer » dans la boutique, visible seulement si on a gagné ces relances) ;
  - 🎫 **Carte de fidélité** : les objets du Shopper coûtent 30 % moins cher pour la partie (le sous-titre
    de la boutique le rappelle : « 🎫 Prix -30 % »).
- Les 3 emojis 🎰 🔄 🎫 ont été ajoutés à la police des emojis du jeu.

**Notions apprises**
- **Ranger l'état « de la partie » sur le joueur** : le joueur est recréé à chaque partie. Deux variables
  (`relances_boutique`, `facteur_prix_boutique`) suffisent donc pour un effet qui dure « seulement pour cette
  run » : à la partie suivante, elles repartent à 0 et à 1.
- **Une liste est partagée, pas copiée** : en GDScript, donner un `Array` à une fonction donne la MÊME
  liste. La boutique remplit avec `assign()` la liste du Shopper lui-même : quand on revient lui parler,
  il propose les objets de la relance.
- **Paramètres par défaut** : `offrir_bonus_general(nombre = 1, titre = "Victoire sur le boss !")` garde
  les anciens appels tels quels, et la Loterie peut demander `(5, "🎰 Super bingo !")`.

## Étape 214 : choisir l'attaque spéciale, et la Potion

**Ce qu'on a fait**
- Chez le maître d'armes, une nouvelle section **« Attaque spéciale (une au choix) »** : une carte par
  spéciale de l'arme. Pour l'épée : l'**Estoc** (celle d'avant) ou la **🧪 Potion**. Le choix est sauvegardé.
- La **Potion** ne frappe pas : le héros boit, et regagne **50 PV**. Elle ne se recharge pas avec le temps
  mais avec les **coups** : 25 coups de l'arme qui touchent un ennemi. « Potion prête ! » s'affiche quand
  c'est bon ; au téléphone, le bouton Spéciale montre combien de coups il manque.

**Notions apprises**
- **Une nouvelle sorte de ressource** (`SpecialeArme`) : un « paquet de réglages » (l'attaque, la recharge,
  l'emoji...) qu'on range dans un fichier `.tres`. Ajouter une autre spéciale plus tard = un fichier de plus,
  ajouté à la liste `speciales` de l'arme.
- **Recharge en temps ou en événements** : le temps se compte dans `_physics_process` (on retire `delta`) ;
  les coups se comptent à chaque fois qu'un coup touche (un « crochet » appelé par l'ennemi touché).
- **Sauvegarder un choix par son chemin de fichier** : c'est ce qui reste stable d'une partie à l'autre
  (d'où la règle : ne plus déplacer ce fichier).

## Étape 215 : les potions élémentaires

**Ce qu'on a fait**
- Avec la Potion comme spéciale, les cartes d'élément de la spéciale deviennent des **potions** :
  🔥 zone de feu sous toi (10 s), 💧 Régénération (2 PV/s pendant 10 s), ⚡ Célérité (+20 % de vitesse, 5 s),
  💨 les ennemis autour de toi sont repoussés. Les combinaisons (Njord, Supersub, Vents ardents) font les deux.
- Les cartes de l'Estoc ne sont plus proposées avec la Potion (et inversement). Coupe-vent et Pas de l'éclair,
  qui demandaient un Estoc, acceptent aussi sa Potion.
- Deux nouveaux statuts sur le joueur : **Régénération** (un statut qui soigne, nouveau réglage
  « Soin Par Seconde ») et **Célérité**.

**Notions apprises**
- **Une classe fille qui ajoute des effets** : `BonusPotion extends BonusElement`. `super(joueur)` fait d'abord
  tout ce que fait une carte d'élément (poser l'élément), puis on ajoute les effets de la potion.
- **Remplacer une fonction pour changer un comportement** : `sorte_de_speciale()` renvoie « » pour une carte
  d'Estoc et « potion » pour une carte de potion ; la même règle (« la carte doit être de la même sorte que la
  spéciale équipée ») choisit alors les bonnes cartes, sans liste à tenir à jour.
- **Un « 0 » qu'on n'affiche pas** : la poussée de la Potion de vent est un coup sans dégâts ; l'ennemi
  n'affiche un chiffre que si les dégâts sont plus grands que 0.

## Étape 216 : le nuage de Kirin

**Ce qu'on a fait**
- La Potion se recharge maintenant en **50 coups** qui touchent (au lieu de 25).
- **Kirin** est refait : les orbes d'eau s'envolent et forment au-dessus du héros un **nuage noir** qui le
  suit et grossit avec chaque orbe. Dès 10 orbes, il **pleut** (+5 PV par seconde). À 15, 20, 25, 30 et 35
  orbes, il **foudroie** : un gros éclair bleu de 200 dégâts dans une large zone, là où il y a le plus
  d'ennemis. Après le 5e, il se dissipe, et il faut attendre 30 s pour qu'un nouveau nuage se forme (en
  attendant, les orbes restent au sol, normales).
- **Kirin 2** renforce le nuage : 45 orbes (donc 7 foudroiements), 300 dégâts, pluie de 10 PV par seconde.
  L'ancien Kirin 2 (les éclairs qui passaient par les orbes) est retiré.

**Notions apprises**
- **Une machine à états** : le nuage est toujours dans UN état (prêt, en formation, en train de se dissiper,
  en attente). Chaque image, il fait ce que demande son état ; certains événements le font changer d'état
  (35 orbes et plus de foudre à lancer → dissipation ; fin du délai de 30 s → prêt).
- **Réserver une place** : quand une orbe part vers le nuage, il lui garde une place (`orbes_en_vol`) ; ainsi,
  plusieurs orbes en route ne peuvent pas dépasser le maximum. Si l'orbe disparaît en route (changement de
  salle), `_exit_tree()` (appelée quand un nœud quitte le jeu) rend sa place.
- **`top_level`** : le nuage est un enfant du joueur (il le suit de salle en salle et disparaît avec lui),
  mais il ne bouge pas automatiquement avec lui : il se place lui-même, en retard, pour un mouvement plus doux.
- **Deux cartes, une seule classe** : Kirin et Kirin 2 sont deux fichiers `.tres` de la même classe
  `AmeliorationKirin`, avec des réglages différents. La dernière prise règle le nuage.

## Étape 217 : des loups moins pressés

**Ce qu'on a fait**
- Les loups des glaces (Glacier) attaquaient trop vite : un bond toutes les 1,3 s. Après chaque bond, ils
  reprennent maintenant leur souffle 1,6 s (au lieu de 0,6 s) : un bond toutes les 2,3 s au plus. Les loups
  appelés par le loup alpha et le Loup-garou sont les mêmes : eux aussi sont plus lents.
- L'idée d'une image sur l'écran « Chargement… » est notée dans le fichier de peaufinage (image à choisir).

**Notions apprises**
- **Le rythme d'une attaque** : chaque attaque a 3 phases (préparation : l'ennemi prend son élan ; active :
  le coup part ; récupération : il se remet). Le temps entre deux attaques est la somme des trois. Allonger
  la récupération donne au joueur une ouverture pour contre-attaquer, sans rendre le bond plus facile à voir.
- **Une scène héritée profite du changement** : le loup alpha et le Loup-garou font apparaître la scène du
  loup des glaces ; modifier cette scène change tous les loups qu'ils appellent.

## Étape 218 : réglages de cartes et nouvelle Lame ardente

**Ce qu'on a fait**
- La recharge de la Potion (50 coups) et le nuage de Kirin étaient déjà faits à l'étape 216 : rien n'a changé.
- **Kirin 2** : le nuage peut contenir **50 orbes** (au lieu de 45), donc 8 foudroiements (à 15, 20, ... 50 orbes).
  Les foudroiements restent à 300 dégâts et la pluie à 10 PV par seconde.
- **Maîtrise élémentaire** : on ne peut plus la prendre que **3 fois** (+45 % au plus).
- Prérequis : **Cadence** après 3 Agilité (au lieu de 5), **Élan** après 5 Agilité (au lieu de 3),
  **Épée de Damoclès** après 7 Puissance (au lieu de 10).
- **Baguette vorace** : chaque ennemi achevé retire 10 % de la recharge du sort (au lieu de 30 %).
- **Lame ardente** refaite : tous les 6 coups de ton arme qui touchent un ennemi, tu reçois le **Bouclier de
  feu pendant 3 s** (le même que Doux foyer : dégâts directs reçus ET infligés -30 %).

**Notions apprises**
- **Changer un réglage sans toucher au code** : la plupart de ces changements sont des nombres dans des
  fichiers `.tres` (`prises_requises`, `prises_max`, `reduction_recharge`, `orbes_max`). C'est l'intérêt
  d'une architecture « data-driven » : le code lit ces nombres, on les règle dans l'Inspecteur de Godot.
- **Changer l'effet d'un objet = changer sa classe** : la Lame ardente utilise maintenant une nouvelle
  classe, `ObjetStatutTousLesCoups`. Son fichier garde le même nom et le même UID : la sauvegarde
  (déblocage chez la Collectionneuse) et les catalogues la retrouvent sans rien changer.
- **Réutiliser un statut** : le Bouclier de feu existait déjà (Doux foyer). L'objet le pose avec une durée
  plus longue (`duree_en_plus` de `Statuts.appliquer`) au lieu d'en créer un nouveau.


## Correctif : le hub s'arrêtait au lancement depuis l'éditeur (PC)

**Ce qu'on a vu**
- Sur PC (F5 dans Godot), le hub restait nu : héros en capsule, ni arbres, ni chemins, ni barre de vie.
  Le Débogueur montrait une flèche jaune dans `interface/vignette.gd` : le jeu était **en pause sur une erreur**.
  Sur le téléphone, tout allait bien.

**La cause**
- Godot prépare les nœuds d'une scène **dans l'ordre de l'arbre** (`_ready()` de haut en bas). Dans
  `hub.tscn`, le nœud `Clairiere` est **au-dessus** de `Vignette`. La Clairière demandait donc à la vignette
  de se régler (`regler()`) avant que la vignette ait rempli sa variable `@onready var voile` : elle était
  encore vide (`null`), d'où l'erreur.
- La correction : `regler()` cherche le voile au moment où on l'appelle (`get_node_or_null(^"Voile")`).
  Les enfants d'une scène existent dès sa création ; seules les variables `@onready` attendent le `_ready()`.

**Notions apprises**
- **`@onready` n'est rempli qu'au `_ready()` du nœud.** Une fonction qu'un AUTRE nœud peut appeler tôt ne doit
  pas compter dessus.
- **Version de l'éditeur ≠ version exportée** : lancé depuis l'éditeur, le jeu **s'arrête** à la première
  erreur de script (pour qu'on la voie). La version web, elle, saute la fonction en erreur et continue : c'est
  pour ça que le téléphone ne montrait rien. Le panneau **Débogueur → Erreurs** est le premier endroit où
  regarder quand le jeu se fige.

## Étape 219 : l'élément neutre et le sort Fouet de l'Osa

**Ce qu'on a fait**
- La carte « ⭐ Général » de la montée de niveau s'appelle maintenant **« ⭐ Neutre »** (catégorie « ÉLÉMENT »).
  Elle a un **niveau** comme les autres éléments : le nombre de cartes neutres prises (Vigueur ×3 = 3 niveaux).
  Il est écrit sur la carte, dans le menu Pause (onglet Améliorations) et dans le tableau de fin.
- Une carte peut maintenant demander un niveau neutre (`niveau_neutre_requis`) : ce sera le cas de Buddy (niveau 7).
- Nouveau sort neutre, **🌟 Fouet de l'Osa** : il soigne de 10 % de la vie maximum, puis donne pendant 7 s
  +10 % de vitesse d'attaque, de vitesse de déplacement et de dégâts. Recharge : 30 s. On le débloque chez la
  Collectionneuse (40 Essence, après avoir lancé 60 sorts), puis on le choisit chez le maître d'armes
  (onglet Sorts, sous-onglet « ⭐ Neutre »).

**Notions apprises**
- **Une constante partagée** : le nom « Neutre », son emoji et sa couleur sont écrits UNE fois dans `bonus.gd`
  (`const NOM_NEUTRE`...). Le HUD, l'inventaire et le maître d'armes les lisent : pour renommer plus tard, un
  seul endroit à changer.
- **Une fonction `static`** (`Bonus.niveau_neutre(joueur)`) se lance sans avoir de bonus sous la main : elle
  appartient à la classe, pas à un fichier `.tres` en particulier.
- **Réutiliser un mécanisme** : le Fouet est un « sort d'amélioration » comme la Surcharge (un statut posé sur
  le joueur). Il a suffi d'un nouveau statut (`fouet_de_l_osa.tres`) et d'un réglage en plus pour le soin
  (`Sort.part_soin_lanceur`).

## Étape 220 : Buddy, le compagnon de l'élément neutre

**Ce qu'on a fait**
- Nouvelle carte neutre **🛡 Buddy !** (il faut le niveau neutre 7) : un petit chevalier blanc et or se bat à
  côté du héros. Il le suit, fonce sur les ennemis proches et les attire à lui (les ennemis plus près de lui que
  du héros le prennent pour cible).
- Il **évolue** avec le niveau neutre : au niveau 7 il n'a que le **Bond griffu** ; au niveau 14 il gagne la
  **Toupie** (et plus de vie, de force, de taille) ; au niveau 21 l'**Écrasement** (onde de choc qui étourdit).
- Il a une barre de vie. Vaincu, il revient **30 s plus tard**. Ses victoires rapportent expérience et or au héros.

**Notions apprises**
- **Un allié = un personnage qui n'est ni le joueur ni un ennemi.** Les ennemis ne connaissaient qu'une cible,
  le groupe « joueur ». On a ajouté un 2e groupe, « allies » : l'ennemi choisit, toutes les 0,5 s, le plus proche
  des deux (`Ennemi._choisir_cible()`), et ses coups touchent les deux groupes. Buddy n'a eu qu'à se mettre
  dans ce groupe et à savoir « recevoir un coup » (`recevoir_coup`), comme le joueur.
- **`top_level`** : Buddy est rangé SOUS le joueur (il le suit de salle en salle, comme le nuage de Kirin), mais
  avec `top_level = true` sa position ne suit pas celle du joueur : il se déplace tout seul.
- **Un saut sans physique** : le corps de Buddy reste au sol ; seul son modèle monte et descend (le nœud
  « pivot »), selon une courbe (`sin`) calculée à chaque image. C'est plus simple et plus sûr qu'un vrai saut.
- **Une liste par niveau** (`vie_par_niveau = [80, 120, 160]`) : pour changer l'équilibre, on modifie le
  fichier `donnees/bonus/buddy.tres`, sans toucher au code.

## Étape 221 : les Ruines en plein air (monde 1)

**Ce qu'on a fait**
- Le monde 1 n'est plus un donjon : ce sont des **ruines à ciel ouvert**, en plein jour, « comme le hub ».
  Le décor est posé tout seul sur chaque plan de salle : une **prairie** avec une place pavée au centre et
  quelques coins pavés, des chemins de pierres plates depuis chaque porte, des **murs en ruine** (hauteurs
  inégales, pans effondrés, colonnes, **lierre**), et dehors une **forêt** derrière les murs du fond et des
  côtés. Au sud (vers la caméra), seulement des buissons et des pierres : rien ne cache le héros.
- De nouvelles pièces 3D, faites en code (pas de fichier à dessiner) : **lierre**, **buissons**, **touffes
  d'herbe**, **arbres feuillus**, **sapins verts** (les sapins jaunes du pack, repeints), petit tas de pierres.

**Notions apprises**
- **Une classe qui en prolonge une autre** (`ConstructeurPleinAir extends ConstructeurDecor`) : elle garde
  tout le travail de la classe de départ (lire les kits, poser les pièces, les dessiner d'un coup) et
  **remplace** seulement certaines fonctions (`_habiller_sol()`, `_habiller_murs()`, `construire()`).
  La fiche du monde choisit laquelle utiliser (`DecorMonde.plein_air`).
- **Une forme faite de nombres** : un buisson, c'est quelques « boules à facettes » (un icosaèdre = 20
  triangles) un peu cabossées au hasard. La couleur vient d'une **case de la texture** : on a peint de
  nouveaux verts dans des cases grises inutilisées, et les sapins verts sont les sapins jaunes dont les
  faces vont chercher leur couleur dans une autre case.
- **Penser à la caméra** : elle regarde depuis le sud et d'en haut, donc le haut d'un grand arbre se dessine
  **au nord** de son pied. Un arbre n'est planté que si aucune partie du sol n'est juste au nord de lui
  (`_cacherait_le_sol()`).
- **Une même forme, avec ou sans ombre** : les arbres proches font une ombre, les arbres lointains non
  (elle ne se verrait pas et coûterait cher). Les copies sont rangées par « forme + ombre ».

## Correctif : le décor des salles manquait sur le web

**Ce qui n'allait pas**
- Sur iPhone, le monde 1 montrait des boîtes grises toutes simples : aucun décor. En fait, **aucune salle
  d'aucun monde** n'avait de décor dans la version web (le hub, lui, était bon). Dans l'éditeur, tout allait bien.
- La cause : pour la version web, Godot **transforme les fiches `.tres` (texte) en fichiers binaires**
  (plus petits, plus rapides à lire). Pendant cette transformation, les **listes de mots**
  (`PackedStringArray`, comme la liste des dalles `dalles = ["dalle", "dalle_cassee_a", ...]`) étaient
  perdues. Sans dalle, le constructeur de décor s'arrêtait tout de suite.
- Le correctif : un réglage du projet, `convert_text_resources_to_binary=false` dans `project.godot`
  (« ne pas convertir les ressources texte en binaire à l'export »). Les fiches restent en texte, comme dans l'éditeur.

**Notions apprises**
- **L'éditeur et le jeu exporté ne sont pas identiques** : le jeu exporté utilise une version
  « publiée » (release) de Godot, plus rapide, qui **n'écrit pas les erreurs de script** : une fonction
  qui plante s'arrête sans rien dire. Une erreur peut donc n'exister QUE dans la version exportée.
- **Une vérification automatique** : à chaque construction de la version web, GitHub lance le jeu sans
  écran avec `-- --verifier-decor`. Le jeu ajoute alors un nœud de vérification
  (`systemes/verification/verifier_decor.gd`) qui construit le décor de chaque salle et écrit ce qu'il voit
  dans le journal de GitHub (lignes « VERIF »), une fois avec l'éditeur et une fois avec le jeu exporté.
  C'est en comparant les deux qu'on a vu la liste des dalles vide d'un seul côté.
- **Chercher pas à pas** : on a d'abord regardé si le décor était construit (non), puis chaque étape de la
  construction (la 1re renvoyait « faux »), puis la fiche (listes vides), puis le fichier exporté lui-même
  (le mot « dalle_cassee_a » n'y était plus). Chaque essai élimine une hypothèse.

## Étape 222 : la statue tournée et le panneau des nouveautés (hub)

**Ce qu'on a fait**
- La statue d'or du héros regarde maintenant vers le bas de l'écran (vers toi).
- Devant elle, un **panneau en bois** affiche le numéro de la dernière mise à jour. En s'approchant
  (E ou B), on lit le résumé de tout ce qui a changé, et on peut remonter aux mises à jour d'avant.

**Notions apprises**
- **Tourner un modèle** : un nœud porte le modèle (« Modele ») ; on tourne ce support d'un demi-tour
  (180° autour de l'axe vertical). Dans le fichier de la scène, ça s'écrit avec un `Transform3D` dont
  les nombres `1` de l'axe X et de l'axe Z deviennent `-1`.
- **Des textes rangés dans une fiche** : chaque mise à jour est une petite ressource (`MiseAJour` :
  numéro, date, résumé), et toutes sont dans une liste (`donnees/mises_a_jour.tres`). Pour ajouter une
  mise à jour, on ajoute une entrée à la fiche : le panneau n'a pas besoin d'être modifié.
- **Trier une liste** avec `sort_custom()` : on lui donne une petite fonction qui dit si `a` passe
  avant `b` (ici : le plus grand numéro d'abord).

## Étape 223 : l'élément Plasma et la carte Blaster

**Ce qu'on a fait**
- Un nouvel élément combiné, **🔥⚡ Plasma** (Feu niveau 7 + Foudre niveau 7), sur le modèle d'Aquafulgur :
  une seule carte, **💥 Blaster**, proposée seule.
- Avec Blaster, les coups de l'arme ne brûlent plus. Chaque ennemi étourdi donne une charge de plasma ;
  à 5 charges, l'**état Plasma** (7 s) rend plus rapide et le 3e coup du combo lance un **rayon d'énergie**
  qui traverse toute la salle (200 dégâts, 5 Brûlures, traînée de feu au sol).

**Notions apprises**
- **Retirer quelque chose d'un coup avant qu'il parte** : tous les coups du joueur passent par
  `Joueur.preparer_coup()`. On y a ajouté une liste `elements_retires_de_l_arme` : si le coup vient de
  l'arme (partie 0, 1 ou 2), ces éléments sont enlevés du coup. Les sorts (partie -1) ne sont pas touchés.
- **Un signal pour prévenir « le coup part »** : `CombatJoueur` émet maintenant `frappe_lancee` au début
  de la phase active d'un coup. L'état Plasma l'écoute (`connect`) pour savoir quand le 3e coup part, sans
  que le combat ait besoin de connaître le Plasma.
- **Dessiner un rayon en code** : deux longues boîtes (`BoxMesh`) l'une dans l'autre, la grande rouge et
  transparente, la petite jaune. Un `Tween` les élargit d'un coup, attend, puis les amincit en les effaçant.
- **Savoir si un point est sur le sol** : la carte de navigation (`NavigationServer3D.map_get_closest_point`)
  donne le point de sol le plus proche ; s'il est loin, c'est qu'on est dans un mur : pas de flamme là.

## Étape 224 : les 4 évolutions de Buddy

**Ce qu'on a fait**
- Au **niveau neutre 14**, Buddy propose d'évoluer, selon la carte neutre la plus prise :
  **Puissance** (petit barbare : tournoiement, épées de Damoclès), **Vigueur** (petit paladin : soigne le
  joueur), **Agilité** (petit voleur : Fouet de l'Osa, Fureur), **Concentration** (petit mage : Torrent et
  Boule de feu, Fureur).
- 4 nouveaux modèles : les personnages KayKit en petit, repeints (barbare rouge, chevalier vert, voleur vert
  feuille, mage bleu).

**Notions apprises**
- **Un composant réutilisé** : Buddy a reçu le même composant `Statuts` que le joueur et les ennemis. Sans
  rien réécrire, il peut porter la Fureur et le Fouet de l'Osa, avec leurs textes au-dessus de sa tête.
- **Ranger les pouvoirs à part** : plutôt que de grossir `buddy.gd`, ses pouvoirs sont dans un nœud enfant
  (`PouvoirsBuddy`) qui n'existe qu'une fois Buddy évolué. Buddy lui « passe la main » avec un nouvel état
  (`POUVOIR`) pendant le tournoiement.
- **Une file d'attente** : le HUD garde les choix à faire dans une liste (`cartes_en_attente`) ; s'il y a
  déjà un écran de choix ouvert, l'évolution attend son tour.
- **Le « temps qui passe plus vite »** : pour que la Fureur accélère les coups de Buddy, on multiplie le
  temps écoulé pendant ses attaques par sa vitesse d'attaque.
- **Repeindre une texture** : une texture KayKit est une grille de cases de couleur ; le script
  `outils/modeles/repeindre_textures.py` change la couleur de certaines cases (cape, armure...).

## Étape 225 : réglages du 07/12 (roulade, Potion, combos, eau, étourdissement)

**Ce qu'on a fait**
- La **roulade** part à tout moment, même en pleine frappe : elle coupe l'attaque. Une spéciale coupée
  avant de frapper est rendue.
- La **Potion** se recharge en **2 minutes** (au lieu de 50 coups) ; le bouton tactile écrit « 1:45 ».
- **Combo 3** (feu, eau, foudre) : Combo 2 + niveau 2 de l'élément suffisent.
- **Orbes d'eau** : 36 dégâts (× 3). **Gouttes d'eau** : 12 dégâts (× 2).
- **Étourdissement** : 1,5 s partout (statut Étourdi, Coup de pommeau, Écrasement de Buddy).
- Les cartes d'élément de la montée de niveau affichent leur **niveau**.

**Notions apprises**
- **Une condition qui bloque** : la roulade vérifiait `peut_etre_interrompu()` (« le combat accepte-t-il
  d'être coupé ? »). Enlever cette condition suffit : `_commencer()` appelait déjà `interrompre()`.
- **Rendre ce qu'on a payé** : la recharge de la spéciale est « dépensée » au lancement. Si le coup est
  coupé pendant sa préparation (état `PREPARATION`), on remet la recharge à zéro.
- **Un réglage partagé** : toutes les gouttes d'eau (statut Mouillé, Fiole d'averse, Source vive, Anneau des
  marées) utilisent la même attaque, celle du statut Mouillé : on change un seul chiffre.

## Étape 226 : la visée automatique des sorts

**Ce qu'on a fait**
- Quand on lance un sort qui part devant (Boule de feu, Torrent, Bourrasque...), il vise l'ennemi **le plus
  en face** du personnage (jusqu'à 60° de chaque côté, à 14 m au plus), et le personnage se tourne vers lui.
- Nouvelle case **« Visée automatique des sorts »** dans Pause > Options (cochée au départ), sauvegardée.

**Notions apprises**
- **L'angle entre deux directions** : `regard.angle_to(vers_ennemi)` donne l'écart (en radians) entre là où
  l'on regarde et là où est l'ennemi. On garde l'ennemi qui a le plus petit écart.
- **`deg_to_rad(60)`** : Godot compte les angles en radians (un tour = `TAU`, environ 6,28) ; cette fonction
  convertit des degrés, plus faciles à lire.
- **Une option sauvegardée** : l'autoload `Options` garde le réglage dans `user://options.cfg`
  (`ConfigFile`) ; la case du menu l'appelle quand on la coche (`toggled`).

## Étape 227 : le Blaster contre les boss, et les ralentissements du rayon

**Ce qu'on a fait**
- Un **boss étourdi** (boss de monde, mini-boss, M le Maudit) donne **2 charges de plasma** au lieu d'une.
- Le **rayon d'énergie** fait **2 fois plus de dégâts aux boss** (400 au lieu de 200).
- **Ralentissements** : la cause principale était la traînée de feu du rayon. Chaque rayon posait une petite zone
  ronde tous les 1,6 m, soit près de **20 zones par rayon**, et chacune restait 10 s. Pendant l'état Plasma, on
  tire environ 5 rayons : près de **100 zones** en même temps, chacune avec sa forme de collision, son dessin
  transparent et son calcul à chaque image. Maintenant, chaque rayon laisse **une seule traînée** (`ZoneTrainee`) :
  une longue bande, coupée là où il n'y a pas de sol.
- Le rayon faisait aussi une **micro-pause** (l'image qui se fige un instant, voir le Ressenti) à chaque tir, au
  maximum de sa force car il fait 200 dégâts : elle est 3 fois plus courte (`facteur_ressenti` = 0,3).
- **Buddy** vérifié : ce qu'il calcule à chaque image (chercher un ennemi, son chemin toutes les 0,3 s) est léger ;
  il n'était pas la cause.

**Notions apprises**
- **Le coût d'un nœud** : chaque nœud qui a un `_physics_process`, une forme de collision et un dessin
  transparent coûte un peu à chaque image. Un seul, ça ne se voit pas ; une centaine en même temps, ça ralentit,
  surtout sur téléphone. Mieux vaut un seul nœud plus gros que beaucoup de petits.
- **Un dessin fait en code** (`ArrayMesh`) : on donne une liste de points (`ARRAY_VERTEX`) et, trois par trois,
  les numéros des points de chaque triangle (`ARRAY_INDEX`). Godot montre la face d'un triangle dont les points
  tournent dans le sens des aiguilles d'une montre quand on la regarde.
- **Hériter pour changer une seule chose** : `ZoneTrainee extends ZoneElement` garde tout (élément posé, joueur
  prévenu, disparition) et ne refait que la forme et `contient()`. Le reste du jeu (Écaille de dragon,
  exploits...) la traite comme n'importe quelle zone.
- **Un repère tourné** : `Basis(travers, haut, devant)` donne à la traînée ses propres axes (Z = le long du
  rayon) ; `to_local(point)` dit où est un point dans ce repère.

## Étape 228 : réglages du vent, des potions, du Torrent et des PV des ennemis

**Ce qu'on a fait**
- **Vent arrière** : la carte demande maintenant Combo de vent **et** le niveau 2 de vent ; le bonus dure 3 s.
- **Combo de vent 3** (nouvelle carte, après Combo de vent 2 + vent niveau 2) : tous les 6 coups du combo de vent
  qui touchent, le joueur gagne 1 Vent arrière. **Tourbillon de vent 3** est retiré du jeu.
- **Cartes Potion** élémentaires : elles demandent le niveau 4 de leur élément.
- **Torrent** : 7 s de recharge (4 avant).
- **PV des ennemis** : +10 % pour tous (créatures invoquées comprises), +20 % pour les boss (mini-boss, M le
  Maudit et mini-boss du Parieur compris). Zango les affiche déjà multipliés.

**Notions apprises**
- **Réutiliser une classe avec un réglage de plus** : `AmeliorationStatutCoup` donnait un statut au joueur à
  chaque coup ; avec le nouveau réglage `coups_par_statut_joueur` (1 par défaut, donc rien ne change pour les
  anciennes cartes), la même classe fait aussi « 1 statut tous les 6 coups ». Combo de vent 3 n'est qu'un
  nouveau fichier `.tres`.
- **Un compteur rangé sur le joueur** : `joueur.set_meta(cle, valeur)` / `get_meta(cle, 0)`. La carte (une
  ressource) est partagée entre toutes les parties : si elle gardait le compte elle-même, il continuerait
  d'une partie à l'autre.
- **Une constante de classe** (`const FACTEUR_VIE_BOSS: float = 1.2` dans `salle.gd`) se lit de partout avec
  le nom de la classe : `Salle.FACTEUR_VIE_BOSS` (ainsi Zango, la partie et le Parieur utilisent le même chiffre).

## Étape 229 : Njord (Typhon mystique 2 et 3, Source de Njord)

**Ce qu'on a fait**
- La 1re fois qu'on choisit 💧💨 Njord, **seul Typhon mystique** est proposé : les autres cartes de Njord (Combo,
  Tourbillon, Estoc, Source de Njord, Typhon 2) demandent maintenant Typhon mystique, et Njord a des « cartes
  seules » (pas de cartes sans élément pour compléter, comme Aquafulgur).
- **Typhon mystique** : 5 dégâts par tour (20 avant).
- **Typhon mystique 2** (Njord niveau 3) : les orbes tournent 15 % plus vite par Vent arrière porté.
- **Typhon mystique 3** (après le 2, Njord niveau 5) : les orbes d'eau du joueur sont 50 % plus grosses, et le
  typhon fait 10 dégâts par tour.
- **Source de Njord** (après Typhon mystique) : chaque spéciale fait apparaître 3 orbes d'eau autour du joueur.

**Notions apprises**
- **Une carte « niveau 2 » qui reprend la classe du niveau 1** : Typhon 2 et 3 sont des `AmeliorationTyphon` avec
  des réglages en plus (`acceleration_par_statut`, `taille_orbes`). Le nœud `TyphonMystique` garde la DERNIÈRE
  carte prise ; chaque carte contient donc aussi les effets des cartes d'avant.
- **`scale` d'un nœud** : agrandir l'orbe entière (`scale = Vector3.ONE * 1.5`) agrandit son dessin ET sa zone de
  collision (ses enfants suivent).
- **`signal.connect(fonction.bind(valeur))`** : `bind` ajoute une valeur (ici le joueur) à celles que le signal
  envoie ; la carte (une ressource) sait ainsi quel joueur a lancé sa spéciale.

## Étape 230 : pousser les ennemis

**Ce qu'on a fait**
- En marchant (ou en roulant) contre un ennemi, le joueur le pousse doucement : la moitié de sa vitesse, au plus
  3 m/s. Tous les ennemis, boss compris : encerclé, on n'est plus bloqué.
- L'ennemi poussé cesse d'avancer vers le joueur, mais garde le reste de son mouvement.

**Notions apprises**
- **Les contacts d'un `move_and_slide()`** : après le mouvement, `get_slide_collision_count()` dit combien d'objets
  le corps a touchés, et `get_slide_collision(i)` donne chaque contact : `get_collider()` (l'objet touché) et
  `get_normal()` (la direction du contact, de l'objet touché vers nous).
- **Le produit scalaire `dot()`** : `a.dot(b)` (avec `b` de longueur 1) donne la part de `a` qui va dans le sens
  de `b`. Positif = vers lui, négatif = à l'opposé. Il sert deux fois ici : « le joueur va-t-il vers l'ennemi ? »
  et « l'ennemi avance-t-il contre la poussée ? ».
- **Un corps ne pousse pas un autre corps tout seul** : deux `CharacterBody3D` se bloquent l'un l'autre. Pour une
  poussée, le joueur donne une vitesse à l'ennemi (`poussee_joueur`), que l'ennemi ajoute à la sienne à son
  prochain pas de physique, puis remet à zéro.

## Étape 231 : Buddy suit les caractéristiques du joueur

**Ce qu'on a fait**
- Buddy gagne 10 % des caractéristiques du héros (25 % une fois évolué) : 10 % de ses PV max en plus de sa vie,
  et 10 % de ses bonus de dégâts, de vitesse, de vitesse d'attaque (Cadence) et de protection (Peau dure).
- Quand le héros gagne des PV max, Buddy aussi (et ce gain lui est rendu tout de suite).

**Notions apprises**
- **Calculer plutôt que copier** : Buddy ne garde pas une copie des bonus du joueur ; il les relit au moment où il
  en a besoin (`joueur.facteur_degats` dans `facteur_degats()`, `joueur.bonus_vitesse` dans `_facteur_vitesse()`).
  Ainsi, une nouvelle carte prise par le joueur compte aussitôt, sans rien prévenir.
- **Prendre une part d'un bonus** : un bonus de +40 % s'écrit 1,4 ; la part du bonus est `facteur - 1` (0,4) ;
  10 % de cette part = 0,04, donc Buddy multiplie par `1 + 0,1 × (1,4 - 1)` = 1,04 (+4 %).
- **L'opérateur ternaire** `a if condition else b` : `reglages.part_du_joueur_evolue if evolution != null else
  reglages.part_du_joueur` choisit 25 % une fois évolué, 10 % sinon, en une ligne.

## Étape 232 : une courbe d'expérience plus longue

**Ce qu'on a fait**
- Jusqu'au niveau 13, rien ne change (20 XP × le niveau). Ensuite, chaque niveau coûte 10 % de plus, et ces 10 %
  se cumulent : × 1,1 au niveau 14, × 1,21 au 15, × 1,33 au 16... Le niveau 29 → 30 demande 2665 XP (580 avant).
- Pour choisir le chiffre, on a estimé l'XP gagnée dans chaque monde à partir des données du jeu (salles,
  vagues, ennemis en plus, XP des ennemis et des boss, multiplicateurs des mondes), en supposant les mondes 4 et
  5 semblables à la Crypte (XP × 2,5 et × 3). Résultat : niveau ≈ 9 à la fin des Ruines, 18 au Glacier,
  23 à la Crypte, 27 au monde 4 et 30 au monde 5 (avant : 29 dès la Crypte).
- Le lot « Niveaux » de la Loterie utilise la même courbe.

**Notions apprises**
- **Une croissance « composée »** (comme des intérêts à la banque) : `pow(1.1, n)` multiplie n fois par 1,1. Petite
  au début (+10 %), elle devient grande à la fin (× 4,6 au bout de 16 niveaux) : c'est ce qui rend les derniers
  niveaux « de plus en plus longs ».
- **Une seule fonction pour un calcul** : `Experience.necessaire_au_niveau(n)` est utilisée par la jauge ET par la
  Loterie. Avant, la Loterie recopiait la formule : en changeant la courbe, elle se serait trompée.
- **Estimer avant de régler** : un petit programme (Python, hors du jeu : `outils/equilibrage/estimer_experience.py`) a simulé une partie « moyenne » pour
  trouver le taux qui donne le niveau 30 à la fin du monde 5 (recherche par dichotomie : on coupe l'intervalle
  en deux jusqu'à tomber sur le bon chiffre, ici 0,103, arrondi à 0,1).

## Étape 233 : piliers du Glacier et fontaines

**Ce qu'on a fait**
- **Glacier** : chaque obstacle carré est maintenant une colonne gelée pleine (la colonne du kit, aux couleurs de
  la glace), 1,4 fois plus haute (3,5 m), avec des cristaux autour de son pied. Avant, un simple amas de
  cristaux, qu'on prenait pour du décor.
- **Fontaine de soin** : socle et bassin de pierre à 8 côtés, rebord, eau verte qui brille doucement, jet d'eau
  au centre, étincelles qui montent, lueur verte au sol.

**Notions apprises**
- **Ce qu'on voit et ce qui bloque sont deux choses différentes** : la boîte de collision du pilier (dans le plan
  de salle) ne change pas ; seule la pièce de décor posée dessus est plus haute. On peut donc rendre un obstacle
  plus imposant sans changer le jeu.
- **Poser deux pièces au même endroit** : la colonne (étirée à la taille de la boîte) puis les cristaux (un peu
  plus larges, tournés d'un demi-tour une fois sur deux), pour un pilier qui a l'air « habillé ».
- **Construire en code** (`TorusMesh`, `CylinderMesh` à 8 côtés, `CPUParticles3D`) : pas de fichier à importer.
  Un `CPUParticles3D` fait jaillir de petites formes (gouttes, étincelles) ; la gravité les fait retomber.
- **Éviter une recompilation** : pour « éteindre » l'eau, on met sa lumière au noir (`emission = Color.BLACK`)
  plutôt que de couper `emission_enabled`, qui changerait le shader du matériau (à-coup sur le web).

## Étape 234 : le Fouet de l'Osa pour tous les alliés

**Ce qu'on a fait**
- Quand tu lances le **Fouet de l'Osa**, tous tes alliés présents (aujourd'hui : Buddy, s'il n'est pas K.O.)
  reçoivent le même bonus de 7 s et sont soignés de 10 % de **leur** vie maximum.
- Quand **Buddy Agilité** le lance, il te soigne aussi de 10 % de ta vie maximum (avant : seulement le bonus).

**Notions apprises**
- **Un réglage plutôt qu'un cas particulier** : on n'écrit pas « si le sort s'appelle Fouet de l'Osa » dans le
  code. On ajoute une case à cocher au sort (`aux_allies`), cochée dans son fichier `.tres`. Un futur sort pourra
  faire pareil sans toucher au code.
- **Parcourir un groupe** : `get_tree().get_nodes_in_group(&"allies")` donne tous les alliés présents ;
  `as Buddy` vérifie que c'est bien un Buddy (sinon on obtient `null` et on passe au suivant).

## Étape 235 : 5 tenues et la Sapologie de Zango

**Ce qu'on a fait**
- **5 nouvelles tenues** pour le héros (le même chevalier, avec ses animations et son épée) : ✨ Paladin
  d'ivoire, 🪓 Chef de clan, 🪶 Nomade des sables, ⚔ Légionnaire de bronze, 🌙 Prince de la nuit. Chacune a ses
  couleurs, et son armure change : casque ou tête nue, cape ou non, forme du bouclier, et un ornement sur la tête
  (auréole, cornes, plume, crête, couronne).
- **Zango le Dozo** a deux onglets : 📜 Bestiaire (comme avant) et ✨ **Sapologie**, où l'on change de tenue
  gratuitement. Le choix est sauvegardé et gardé en partie.

**Notions apprises**
- **Repeindre une texture** : l'image des couleurs du chevalier est une grille de 8 × 4 cases, une couleur par
  case (armure, cape, cuir...). Un petit programme remplace la couleur de certaines cases en gardant le dégradé
  (les reliefs) : même modèle, autre allure, sans toucher au modèle 3D.
- **Cacher des morceaux d'un modèle** : le fichier du chevalier contient plusieurs boucliers, un casque et une
  cape. La fiche du modèle (`objets_caches`) dit lesquels cacher : tête nue = cacher le casque.
- **Fabriquer une forme en code** : les cornes, la plume ou l'auréole sont des « tubes » qui suivent un chemin de
  points, avec un rayon qui diminue jusqu'à la pointe. On les « accroche » à l'os de la tête (`BoneAttachment3D`) :
  elles suivent la tête quand le chevalier bouge.
- **Un signal pour prévenir** : quand on choisit une tenue, les réglages (`Options`) envoient le signal
  `tenue_changee` ; le joueur l'écoute et refait son modèle. Zango n'a pas besoin de connaître le joueur.
- **Faire d'abord, défaire ensuite** : le nouveau modèle est créé AVANT de jeter l'ancien ; si le nouveau ne se
  charge pas, on garde l'ancien (rien ne casse).

## Étape 236 : le nuage de Kirin plus discret, des ennemis qui frappent plus fort

**Ce qu'on a fait**
- Le **nuage de Kirin** est un peu **transparent** : on voit le terrain à travers. Il flotte **plus haut**
  (8 m au lieu de 5,5 m sur un téléphone debout, et un peu plus vers le haut de l'écran ; 6 m sur un écran large).
- Ses **dégâts et ses soins sont divisés par 2** : foudroiements de 100 dégâts (150 avec Kirin 2) ; la pluie
  soigne 5 PV toutes les 2 secondes (10 PV avec Kirin 2).
- Les **dégâts de tous les ennemis** montent de **3 % par salle traversée** (au lieu de 2 %) : rien ne change au
  début, mais l'écart grandit à mesure qu'on avance (20e salle : +60 % au lieu de +40 %).

**Notions apprises**
- **La transparence** : la 4e valeur d'une couleur (`Color(r, g, b, a)`), « alpha », dit à quel point elle
  cache ce qui est derrière (1 = opaque, 0 = invisible). Il faut aussi dire au matériau de la prendre en compte
  (`transparency = TRANSPARENCY_ALPHA`).
- **Pourquoi enlever le contour** : le contour du style toon est une coque noire un peu plus grosse, dessinée
  derrière la forme. À travers un nuage transparent, on verrait cette coque noire : on la retire pour ce nuage.
- **Où est-ce que ça tombe à l'écran ?** Téléphone debout, la caméra regarde plus vers le bas et voit bien plus
  haut que sur un écran large. Une même hauteur ne donne donc pas la même place à l'écran : le nuage a deux
  places (`DECALAGE` et `DECALAGE_PORTRAIT`), choisies avec `Ecran.portrait`.
- **Afficher un nombre rond** : 2,5 PV par seconde s'afficherait « 3 ». On soigne plutôt 5 PV toutes les
  2 secondes (`soin_pluie` + `intervalle_pluie`) : même total, chiffre juste.

## Étape 237 : le 4e monde, le Volcan

**Ce qu'on a fait**
- Après le Vampire, un portail mène maintenant au **Volcan** : une fontaine, 11 salles, puis son gardien.
  C'est le nouveau dernier monde : la victoire arrive quand son gardien tombe.
- Son décor : basalte sombre, **dalles fissurées de lave** qui brillent, cristaux de magma (aussi au pied des
  piliers), flaques de lave, rochers, braseros allumés, fumerolles, cristaux d'obsidienne ; ciel rouge sombre,
  lumière orangée, brume rouge et **braises** qui montent dans l'air.
- Ses ennemis ont **2,5 fois** leurs PV de base et rapportent **2,5 fois** plus d'expérience.
- Pour l'instant, ses ennemis, son mini-boss et son gardien sont **provisoires** (ceux de la Crypte) :
  les vrais arrivent aux étapes suivantes.

**Notions apprises**
- **Un monde = des fichiers de données** : le monde (`donnees/mondes/volcan.tres`), ses types de salle
  (`donnees/salles/volcan/`), son décor (`donnees/decors/volcan.tres`) et son ambiance
  (`donnees/ambiances/volcan.tres`), plus une ligne dans la liste « Mondes » de la partie (et de Zango).
- **Fabriquer des pièces de décor en code** : un petit programme Python (`outils/decor/construire_volcan.py`)
  assemble des formes simples (cristaux à 6 faces, boules cabossées, prismes) et les range dans un seul
  fichier `.glb`, avec une petite image de couleurs (une grille de 8 × 4 cases). Chaque face prend sa couleur
  dans une case : changer la case, c'est changer la couleur.
- **Ce qui brille** : une 2e image (« lueurs »), noire partout sauf là où ça brille (lave, magma, flammes).
  Le jeu s'en sert comme lumière émise par le matériau : la lave luit même dans l'ombre.
- **Repeindre sans redessiner** : les murs et les dalles sont les mêmes pièces que dans la Crypte, avec
  une autre palette (`palette_volcan.png`) : du basalte au lieu de la pierre grise.

## Étape 238 : les ennemis du Volcan et son mini-boss

**Ce qu'on a fait**
- Le Volcan a maintenant ses propres ennemis (à la place de ceux de la Crypte), et leurs coups brûlent tous :
  - le **Molosse de lave** : un loup de basalte au poitrail de lave, rapide, qui bondit et mord ;
  - le **Pyromancien** : un mage en robe de cendre qui lance des **boules de lave** lentes ; elles
    **explosent** en touchant le joueur ou un mur (se cacher juste derrière un mur ne suffit pas toujours) ;
  - le **Squelette calciné** : à sa mort, un **disque orange** se remplit au sol pendant un peu plus d'une
    seconde, puis il **explose**. L'explosion blesse le joueur (sauf en roulade)... mais aussi **les autres
    ennemis** : l'achever au milieu de ses amis est une bonne idée (et un autre squelette calciné touché
    explose à son tour : réaction en chaîne).
- Le mini-boss du Volcan : le **Titan de magma**, un géant de basalte aux articulations de lave qui brillent.
  Poing de magma (tout autour de lui), Ruée de lave ; énervé, **Séisme de magma** (onde de choc) et **Appel des
  cendres** : des Squelettes calcinés... dont l'explosion le blesse aussi.
- Les 4 nouveaux ennemis sont dans le pupitre de la salle d'essai.

**Notions apprises**
- **Réutiliser plutôt que tout refaire** : le molosse est le loup des glaces avec une autre image de couleurs,
  le pyromancien est le mage, le squelette calciné est le squelette, le Titan est le golem. Seules les couleurs
  changent (`outils/modeles/preparer_volcan.py` et `repeindre_textures.py`).
- **Un matériau qui brille tout seul** : dans un fichier `.glb`, chaque matériau peut avoir une couleur
  d'« émission » (`emissiveFactor`). Les pièces de lave du Titan brillent donc même dans l'ombre.
- **Un effet qui survit à son lanceur** : les effets d'un ennemi (ondes, zones) disparaissent normalement avec
  lui. L'explosion du squelette, elle, est posée dans la salle et n'est pas rangée avec ses effets : elle
  arrive APRÈS sa mort. Elle garde ce qu'il lui faut (dégâts, difficulté, qui l'a vaincu) au moment où il meurt.
- **`call_deferred`** : la mort peut arriver au milieu d'un calcul de la physique ; on ajoute alors le nouvel
  objet « un tout petit peu plus tard », quand Godot a fini ce calcul.

**Comment tester (éditeur Godot)**
1. Lancer le jeu (F5), aller à la **salle d'essai**, ouvrir le **pupitre**.
2. Faire apparaître « Squelette calcine » 2 ou 3 fois près de « Molosse lave », les grouper, puis vaincre un
   squelette : un disque orange se remplit, puis explosion (flammes) ; le joueur dessus perd des PV et brûle,
   les ennemis dessus aussi (chiffres de dégâts sur eux).
3. Rouler pendant l'explosion : pas de dégât.
4. « Pyromancien » : il garde ses distances et lance des boules de lave ; une boule qui frappe un mur près de
   toi explose quand même.
5. « Titan magma » : le frapper jusqu'à la moitié de ses PV : « Le Titan de magma s'énerve ! », il brille,
   fait des ondes et appelle 2 squelettes calcinés.
6. Chez **Zango**, onglet Bestiaire : le Volcan montre ses nouveaux ennemis.

## Étape 239 : le boss du Volcan, le Roi des cendres (ses 4 premières attaques)

**Ce qu'on a fait**
- Le gardien provisoire du Volcan (une copie du Vampire) est remplacé par le **Roi des cendres** : le barbare
  en géant, repeint en obsidienne et lave (barbe de flammes, yeux de braise), avec un **marteau de forge** fait
  en code (manche de bois brûlé, tête d'obsidienne cerclée de lave qui brille).
- Ses 4 attaques (sa seconde phase viendra à l'étape suivante) :
  - **Marteau de forge** (de près) : il frappe le sol devant lui ; une **fissure de lave** reste 6 s et pose des
    Brûlures à qui marche dessus (on peut la franchir en roulant) ;
  - **Pluie de météores** : 5 cercles rouges au sol, dont un sous le joueur ; les météores tombent 1,5 s plus
    tard et laissent des **rochers** pendant 8 s. Ce sont de vrais murs : on s'y cogne, les projectiles s'y
    écrasent... et la charge du Roi aussi ;
  - **Charge du titan** (de loin) : il fonce en ligne droite ; s'il heurte un mur ou un rocher de face, il est
    **sonné 2 s** : c'est le moment de frapper. Astuce : se mettre devant un rocher ;
  - **Souffle ardent** : un cône de flammes devant lui, qui pose 5 Brûlures d'un coup.
- L'explosion du Squelette calciné et les météores partagent maintenant le même code : la **frappe au sol**
  (`FrappeAuSol`), un disque qui se remplit puis frappe.

**Notions apprises**
- **L'héritage pour partager** : `ExplosionCalcinee` et `MeteoreVolcan` « héritent » de `FrappeAuSol`. Le disque,
  son remplissage et les dégâts sont écrits une seule fois ; chacun ajoute seulement ce qui lui est propre
  (les dégâts aux autres ennemis pour l'explosion, la boule qui tombe et le rocher pour le météore).
- **Un « crochet » vide** : `FrappeAuSol._pendant_l_annonce()` ne fait rien ; le météore la remplace pour faire
  tomber sa boule pendant l'annonce. C'est la même idée que les crochets des ennemis (`_choisir_attaque()`...).
- **Un obstacle qui apparaît pendant le combat** : le rocher est un `StaticBody3D` (comme les murs) avec une
  forme de collision (un cylindre). On ne déforme pas le corps physique lui-même (Godot n'aime pas ça) : on
  anime seulement son dessin, rangé dans un nœud à part.
- **Savoir ce qu'on a heurté** : après `move_and_slide()`, Godot donne la liste des chocs
  (`get_slide_collision()`), avec ce qu'on a touché et la « normale » (la direction de la surface). Si la
  surface est presque verticale et nous fait face, c'est un mur : le Roi est sonné.
- **Une scène « héritée »** : `souffle_feu.tscn` reprend `souffle_vent.tscn` (la Bourrasque) en changeant
  seulement ses couleurs et sa taille.

**Comment tester (éditeur Godot)**
1. Fermer Godot avant de récupérer la mise à jour (nouveaux `class_name`), puis le rouvrir.
2. Lancer le jeu (F5), aller à la **salle d'essai**, ouvrir le **pupitre**, faire apparaître « Roi cendres ».
3. Rester près de lui : une bande s'allume devant lui, il frappe le sol ; une fissure rouge reste 6 s. Marcher
   dessus : des Brûlures apparaissent. La traverser en roulant : rien.
4. Attendre la **Pluie de météores** (son texte s'affiche) : 5 cercles rouges, un sous toi ; s'écarter avant
   la chute. Des colonnes de basalte restent 8 s : on ne peut pas les traverser.
5. S'éloigner de lui (plus de 5 m) : il prépare sa **charge** (un couloir s'allume au sol). Se placer devant un
   rocher ou un mur puis s'écarter au dernier moment : il s'écrase dessus, « Assommé ! » puis « Sonné ».
6. À moyenne distance : le **Souffle ardent** (un cône orange au sol, puis des flammes) ; touché, tu as
   5 Brûlures.
7. Le frapper jusqu'à la moitié de ses PV : « Le Roi des cendres s'énerve ! », il brille et va plus vite.

## Étape 240 : la seconde phase du Roi des cendres (3 attaques de plus)

**Ce qu'on a fait**
- À la moitié de sa vie, le Roi des cendres s'énerve et gagne 3 attaques (le « Choc thermique » n'a pas été fait,
  comme demandé) :
  - **Marée de lave** : la salle est coupée en deux ; la moitié où tu te tiens **clignote en rouge 2 s**, puis se
    couvre de **lave pendant 6 s** (dégâts et Brûlures toutes les 0,5 s). Il faut changer de côté ;
  - **Geysers en spirale** : 16 petits cercles s'allument l'un après l'autre en **spirale** autour de lui, et une
    **colonne de feu** jaillit de chacun. Il faut lire la spirale pour passer entre les geysers ;
  - **Cœur en fusion** : il se couvre d'un **bouclier de basalte** (il ne subit presque plus de dégâts et ne
    bouge plus) et appelle **3 Squelettes calcinés**. Seule l'**explosion d'un Squelette calciné** près de lui
    brise le bouclier : il est alors **sonné 2 s**. S'il n'y a plus de squelette pendant 3 s, il en rappelle ;
    le bouclier se fissure tout seul après 25 s (au cas où).
- Ses « grandes » attaques (météores, marée, geysers, cœur) ont au moins 3 s entre elles, pour souffler.

**Notions apprises**
- **Réutiliser une classe** : chaque geyser est une `FrappeAuSol` (comme les météores) ; il ajoute seulement sa
  colonne de feu, grâce à un nouveau crochet vide, `_pendant_l_effacement()`.
- **Un rectangle vu de dessus** (`Rect2`) : la zone du sol de la salle ; on le coupe en deux en divisant sa
  largeur (ou sa profondeur) par 2, et `has_point()` dit si quelqu'un est dedans.
- **Une spirale** : un angle qui augmente (`cos` et `sin` donnent la direction) et une distance qui augmente
  en même temps.
- **Remplacer une fonction du parent pour un cas précis** : pendant le bouclier, le Roi remplace
  `_multiplicateur_degats_recus()` (× 0,1) et `_poursuivre()` (vitesse nulle), puis appelle `super()` pour
  garder tout le reste.
- **« Demander » si une méthode existe** (`has_method("briser_bouclier")`) : l'explosion du squelette n'a pas
  besoin de connaître le Roi ; tout ennemi qui aurait un bouclier à briser serait traité pareil.

**Comment tester (éditeur Godot)**
1. Fermer Godot avant de récupérer la mise à jour (nouveaux `class_name` : `GeyserFeu`, `MareeLave`), puis le
   rouvrir.
2. Lancer le jeu (F5), aller à la **salle d'essai**, ouvrir le **pupitre**, faire apparaître « Roi cendres ».
3. Le frapper jusqu'à la moitié de ses PV : « ÉNERVÉ ! », puis presque tout de suite **« Cœur en fusion ! »** :
   une coque sombre et orange l'entoure, « Bouclier de basalte » s'affiche, 3 Squelettes calcinés arrivent.
4. Le frapper : « Protégé » et de tout petits dégâts. Il ne se déplace plus.
5. Attirer un squelette tout près de lui et l'achever là : un disque orange, puis l'explosion :
   **« Bouclier brisé ! »**, la coque disparaît et il est sonné. Le frapper : les dégâts sont normaux.
6. Attendre la **Marée de lave** : la moitié de la salle où tu es clignote en rouge ; passer de l'autre côté
   avant qu'elle devienne orange. Rester dedans : des dégâts et des Brûlures.
7. Attendre les **Geysers en spirale** : des cercles s'allument en spirale autour de lui, puis des colonnes
   de feu ; un geyser touché = dégâts + Brûlure.
## Étape 301 : le compteur d'images par seconde

**Ce qu'on a fait** : une option « Images par seconde » dans Pause > Options. Cochée, elle affiche en haut à
gauche le nombre d'images dessinées par seconde et la plus longue image des dernières 0,5 s. Avant
d'optimiser, on mesure : sinon on risque de passer du temps sur ce qui ne ralentit rien.

**Notions apprises**
- **Images par seconde et durée d'une image** : à 60 images/s, chaque image dure environ 16 ms. La moyenne
  peut sembler bonne alors qu'UNE image a duré 100 ms : c'est cet à-coup qu'on sent. Le compteur montre donc
  aussi la « pire » image (jaune au-dessus de 25 ms, rouge au-dessus de 50 ms).
- **Temps réel ou temps du jeu** : le `delta` de `_process` ralentit quand `Engine.time_scale` change (les
  micro-pauses de `Ressenti`). Pour mesurer, on lit l'horloge réelle : `Time.get_ticks_usec()`.
- **Une option de plus** : une variable dans l'autoload `Options`, sauvée dans `user://options.cfg`, une case
  `CheckButton` dans le menu Pause, et le signal `options_changees` pour que le compteur s'affiche ou se cache.

## Étape 302 : premier essai de coop en ligne (se voir dans le hub)

**Ce qu'on a fait** : le PC B fait tourner le jeu SANS ÉCRAN en « serveur » ; un tunnel Cloudflare lui donne
une adresse https. Chaque téléphone s'y connecte (Pause > Options > Coop) et envoie 15 fois par seconde la
position de son héros ; le serveur la renvoie aux autres, qui affichent un `Coequipier` à cet endroit.

**Notions apprises**
- **Client et serveur** : le serveur est le point de rendez-vous ; les clients (les téléphones) s'y
  connectent. Un jeu dans Safari ne peut être que client : c'est pour ça qu'il faut le PC B.
- **WebSocket** : une connexion qui reste ouverte entre la page web et le serveur, pour s'envoyer des
  messages dans les deux sens. En https, l'adresse commence par `wss://`.
- **RPC** (« appel à distance ») : une fonction marquée `@rpc` peut être appelée sur les AUTRES appareils
  avec `.rpc(...)`. `unreliable_ordered` = rapide, sans renvoi si un message se perd (une position perdue
  n'est pas grave : la suivante arrive aussitôt).
- **Lisser** : les positions arrivent 15 fois par seconde, l'écran en dessine 30 à 60 ; le coéquipier glisse
  donc vers la dernière position reçue (`lerp`) au lieu de sauter.
- **Un tunnel** : `cloudflared` relie le PC B à Cloudflare, qui donne une adresse https publique sans
  ouvrir de porte sur la box internet.

## Étape 303 : partir ensemble en salle (coop)

**Ce qu'on a fait** : le premier joueur connecté est l'HÔTE. Quand il prend le portail du hub, le serveur
dit à tout le monde de lancer la partie ; quand il franchit une porte, tout le monde le suit. Pour que
chacun ait LA MÊME salle, l'hôte envoie aussi une « graine » de hasard.

**Notions apprises**
- **La graine du hasard** : un `RandomNumberGenerator` à qui on donne la même graine (`seed`) sort
  exactement les mêmes nombres, dans le même ordre. Chaque téléphone tire donc le même plan de salle
  sans qu'on ait à l'envoyer. On renvoie une nouvelle graine à chaque porte : même si un joueur a
  tiré d'autres nombres entre-temps, tout le monde repart du même point.
- **Qui décide** : le serveur vérifie que le message « on part » vient bien de l'hôte avant de le
  renvoyer à tous (`get_remote_sender_id()`).
- **Un objet effacé** : un ennemi peut disparaître (changement de salle) alors qu'un statut se souvient
  encore de lui. Le passer à une fonction qui attend un `Node3D` fait planter le script : on vérifie
  avec `is_instance_valid()` (ou on ne type pas ce paramètre).

## Étape 304 : les mêmes ennemis pour tous (coop)

**Ce qu'on a fait** : en coop, le PC B joue la salle sans écran : lui seul fait apparaître les ennemis et
les fait réfléchir. Il place une « doublure » invisible de chaque joueur (là où son téléphone dit qu'il
est) : les ennemis la poursuivent. 15 fois par seconde, il envoie à chaque téléphone où sont les ennemis ;
le téléphone montre des « pantins » qui imitent les vrais.

**Notions apprises**
- **Serveur qui fait autorité** : un seul appareil décide (ici le PC B). Les autres affichent ce qu'il
  dit. C'est ce qui garantit que tout le monde voit la même chose.
- **Un pantin** : une copie qui ne réfléchit pas, elle suit seulement les positions reçues. On fabrique
  son allure à partir de la scène du vrai ennemi (`instantiate()` sans `add_child` : son script ne
  démarre pas), puis on la jette (`free()`).
- **Un numéro par ennemi** : pour savoir quel pantin bouger, chaque ennemi reçoit un numéro réseau
  (`set_meta`). Un ennemi qui n'est plus envoyé a été vaincu : son pantin disparaît.

## Étape 305 : nos coups touchent les ennemis du serveur (coop)

**Ce qu'on a fait** : le pantin d'un ennemi est maintenant « solide » et dans le groupe `ennemis`, comme le
mannequin du hub : l'épée, les sorts et les projectiles le trouvent. Quand il reçoit un coup, il affiche
le chiffre de dégâts tout de suite, puis envoie le coup au serveur ; le serveur le rejoue sur le vrai
ennemi. Quand il n'y a plus d'ennemis, la salle se termine chez tout le monde.

**Notions apprises**
- **Réutiliser un modèle qui marche** : le mannequin du hub prouvait déjà qu'une cible qui n'est pas un
  `Ennemi` peut être frappée, si elle a `recevoir_coup()`. Le pantin fait pareil.
- **Envoyer une ressource par le réseau** : on n'envoie pas l'objet `Element` lui-même, mais le chemin de
  son fichier (`resource_path`) ; le serveur le recharge avec `load()`.
- **Réponse immédiate** : le chiffre de dégâts s'affiche sans attendre le serveur, pour que le jeu reste
  vif même avec un peu de délai sur internet.

## Étape 306 : une partie complète à plusieurs (coop)

**Ce qu'on a fait** : quand un ennemi du serveur frappe la doublure d'un joueur, le coup est renvoyé à son
téléphone, qui l'applique au vrai héros (avec ses défenses et sa roulade). À 0 PV, on tombe à terre ; un
allié qui reste 3 s à côté nous relève. Toute l'équipe à terre : partie perdue. Chaque ennemi vaincu donne
son expérience et son or à tous. Les téléphones montrent aussi la zone d'attaque des ennemis et leurs tirs.
Test automatique : deux « robots » ont traversé 9 salles ensemble (combats, fontaine, trésor, loterie,
mini-boss), avec le même niveau et le même or ; un robot à terre a été relevé par l'autre ; les deux à
terre ont vu « Tu es mort » en même temps. Puis une partie ENTIÈRE à deux robots : les 3 mondes (34 salles,
boss du 1er monde, Loup-garou, Vampire) jusqu'à « Victoire ! » chez les deux, au niveau 28 avec le même
or (3873). Ce long test a aussi trouvé un bug ancien du Marché noir (corrigé).

**Notions apprises**
- **Qui décide quoi** : le serveur décide QUI est touché (il connaît les ennemis), le téléphone décide
  COMBIEN ça fait (il connaît les défenses du héros et sait s'il roule).
- **Un robot de test** : un petit script qui joue tout seul (se place devant un ennemi, appuie sur
  « attaque », choisit une carte, prend la porte). On le lance avec le serveur et deux joueurs, sans
  écran, pour vérifier une partie entière sans téléphone.
- **Un piège classique** : un héros à terre quitte le groupe « joueur ». Si on le cherche par ce groupe,
  on ne le trouve plus... et on arrête d'envoyer sa position. On le cherche donc par son nom de nœud.

## Étape 307 : pause partagée, M le Maudit, ondes de choc et gestes (coop)

**Ce qu'on a fait** : quand un joueur ouvre le menu ou choisit une carte, le serveur met ses ennemis en pause.
M le Maudit peut surgir (même hasard pour tous) ; le serveur prévient quand il est vaincu. Les effets posés
par les ennemis (onde de choc des boss, zones et éclairs de M) sont recréés sur chaque téléphone, qui
calcule leurs coups sur son propre héros. Les pantins font leurs gestes d'attaque et tombent quand ils sont
vaincus. Testé avec les robots : M à chaque porte sur 4 salles, ses 36 zones et 52 éclairs identiques chez
les deux joueurs, ondes de choc reçues et encaissées, ennemis immobiles pendant la pause.

**Notions apprises**
- **Être prévenu quand un nœud apparaît** : le signal `node_added` de l'arbre de scène dit chaque nœud
  ajouté. Le serveur s'en sert pour repérer les effets des ennemis, sans toucher au code des boss.
- **Charger une ressource « intérieure »** : une attaque écrite DANS une scène a un chemin du genre
  `res://boss.tscn::Resource_onde` ; `load()` sait la retrouver.

## Étape 308 : les ennemis « miroirs » (coop) : tous les bonus marchent

**Ce qu'on a fait** : sur chaque téléphone, les pantins sont remplacés par de VRAIS ennemis (la même scène
qu'en solo) en mode « miroir » : ils ne pensent pas, ils suivent la position, la vie et l'état envoyés par
le serveur. Comme ce sont de vrais ennemis, tout le code des bonus du joueur marche dessus sans rien
changer. Ce qu'ils subissent part au serveur : les dégâts (déjà calculés avec les bonus), les statuts qui
changent leur comportement (étourdi, ralenti), les étourdissements et les reculs. Test : deux robots avec
le Combo de feu et le Combo de foudre ; brûlures et charges de foudre posées, 53 étourdissements arrivés
sur les vrais ennemis du serveur, 6 salles traversées.

**Notions apprises**
- **Un « mode » plutôt qu'une copie** : au lieu de réécrire un faux ennemi qui imite le vrai, on ajoute au
  vrai un réglage (`miroir`) qui coupe son « cerveau ». Tout le reste (look, zones, statuts, bonus) marche
  tout seul.
- **Un relais** : le composant `PointsDeVie` peut confier ses dégâts à une fonction (`relais`, un
  `Callable`) au lieu de les retirer lui-même.
- **Qui compte quoi** : les dégâts des brûlures sont comptés par le téléphone de celui qui les a posées ;
  le serveur, lui, ne les compte plus (sinon ils seraient comptés deux fois).

## Étape 309 : aspirer, attirer et cogner les murs (coop)

**Ce qu'on a fait** : l'Aspiration et l'attraction du Tourbillon de vent tirent les ennemis par leur
« recul », qui est déjà envoyé au serveur. La collision contre un mur (Vent arrière, Œil du cyclone) est
partagée : le téléphone « arme » la collision, le serveur (qui calcule les vrais déplacements) voit le
choc et prévient ce téléphone, qui fait l'effet (dégâts, Sonné) sur son miroir, avec ses bonus.
Test : 4 collisions sur 4 (25 dégâts chacune), attraction reçue par le serveur pendant l'Aspiration.

**Notion apprise**
- **Partager le travail** : chacun fait ce qu'il sait faire. Le serveur sait OÙ sont les ennemis (il voit
  le mur), le téléphone sait COMBIEN ça fait (il connaît les bonus du joueur).

## Étape 310 : corrections après le premier vrai test (coop)

**Ce qu'on a corrigé** :
- Ennemis figés et invincibles en salle 5 : un appareil avait gardé l'ANCIENNE version du jeu (mémoire du
  navigateur). Ses messages arrivaient décalés au serveur (une position comprise comme autre chose). Le jeu
  vérifie maintenant sa version à la connexion.
- Un joueur en pause fige maintenant tout le monde.
- Les ennemis visaient toujours le premier joueur de la liste (l'hôte) : ils visent le plus proche.
- On voit les attaques, roulades et sorts des autres joueurs.

**Notions apprises**
- **Les numéros des messages** : Godot ne transmet pas le nom d'une fonction `@rpc`, mais son NUMÉRO dans la
  liste. Si deux versions n'ont pas la même liste, les numéros se décalent : d'où la vérification de
  version, faite AVANT tout message (`auth_callback`, une « poignée de main » prévue par Godot).
- **Une copie n'a pas de fichier** : les attaques du héros sont des copies (`Arme.copier()`) ; leur
  `resource_path` est vide. Pour dire au réseau quelle attaque part, on envoie son geste et sa durée.

## Étape 311 : le trésor de Midas vide

**Ce qu'on a corrigé** : les trésors des coffres sont tous des objets à débloquer chez la Collectionneuse.
Sans objet débloqué, le coffre normal donnait déjà de l'Essence en l'expliquant, mais le trésor de Midas
disait « Tu as déjà tous les trésors ! » et ne donnait rien. Il fait maintenant comme le coffre normal, en
disant la vraie raison.

**Notion apprise**
- **Un message doit dire la vraie cause** : « tu as tout » et « tu n'as rien débloqué » donnent la même
  liste vide, mais pas du tout la même chose à faire pour le joueur. On compte donc les objets débloqués
  pour choisir le bon message.

## Étape 312 : les sorts des alliés et la chasse au bug de la salle 4 (coop)

**Ce qu'on a fait** : on voit les projectiles et les effets des sorts des autres joueurs ; le message de
pause est centré. Pour le bug « ennemis dehors et invincibles » (pas reproduit avec les robots sur 15
salles), chaque téléphone envoie maintenant le plan exact de sa salle : s'il n'a pas le même que le
serveur, il le dit à l'écran et le serveur l'écrit dans son journal.

**Notion apprise**
- **Instrumenter avant de corriger** : quand on ne sait pas reproduire un bug, on ajoute de quoi le
  repérer et le décrire la prochaine fois qu'il arrive (ici, le plan de chacun), plutôt que de deviner.

## Étape 313 : un filet de sécurité pour les ennemis hors de la salle (coop)

**Ce qu'on a fait** : le bug des ennemis « dehors et invincibles » est revenu, sans désynchro de salle. Comme
on ne trouve pas encore sa cause, le serveur surveille chaque seconde que les ennemis sont au-dessus du sol ;
un ennemi dehors depuis 2 s est ramené au point d'apparition le plus proche, et le journal le note avec
sa position, son état et sa poussée. On voit aussi le souffle de la Bourrasque et les auras des alliés.
Les essais avec les robots utilisent maintenant un autre port (8911), pour ne pas déranger une vraie
partie en cours.

**Notion apprise**
- **Un filet de sécurité** : quand un bug rare bloque le jeu, on peut d'abord en réparer l'effet (ramener
  l'ennemi) tout en notant de quoi trouver la cause. Le joueur n'est plus bloqué pendant qu'on cherche.

## Étape 314 : le bug des ennemis « dehors » enfin trouvé (coop)

**Ce qu'on a trouvé** (grâce à l'indice de Nicolas : « on était tous les deux sur le portail ») : sur le
serveur, les doublures des joueurs sont dans le groupe « joueur ». Le portail réagissait donc aussi à elles :
le serveur changeait de salle TOUT SEUL (avec son propre tirage), puis une 2e fois sur l'ordre de l'hôte.
Il n'était plus dans la même salle que les téléphones. Reproduit avec deux robots qui marchent dans le
portail (le serveur sautait de la salle 2 à la salle 4), puis corrigé : le portail ignore les doublures.
Vérifié sur 7 salles.

**Notions apprises**
- **Un indice du terrain** : les robots appelaient directement « franchir la porte » sans marcher dessus ;
  ils ne pouvaient donc pas voir ce bug. Un test doit imiter ce que font VRAIMENT les joueurs.
- **Reproduire avant de corriger** : on a d'abord fait apparaître le bug exprès, puis vérifié qu'il
  disparaissait avec la correction.

## Étapes 315 et 316 : le Volcan en coop, et des statuts communs

**Ce qu'on a fait** : les nouveaux effets du Volcan (frappes au sol, météores et leurs rochers, fissures de
lave, explosion des squelettes calcinés) sont recopiés sur les téléphones. Et les statuts des ennemis sont
maintenant communs : chaque statut posé par un joueur part au serveur, qui additionne les cumuls de tout le
monde et les renvoie à tous ; les dégâts des Brûlures ne sont comptés qu'une fois, par le serveur. Test :
A puis B posent chacun 1 Brûlure sur le même ennemi : 2 Brûlures sur le serveur et chez les deux joueurs.

**Notion apprise**
- **Une seule source de vérité** : quand plusieurs appareils modifient la même chose (les statuts d'un
  ennemi), un seul (le serveur) fait le compte et dit aux autres le résultat. Sinon chacun a sa version.

## Étape 317 : la seconde phase du Roi des cendres en coop

**Ce qu'on a fait** : le bouclier du Roi est envoyé aux téléphones (ils calculent les dégâts : sans le savoir,
ils auraient frappé à pleine force) ; la marée de lave et les geysers sont recopiés. Et les boss qui ont leur
propre « cerveau » en plus (Maudit, Vampire, Loup-garou, Roi) ne le font plus tourner sur les miroirs : sinon
un miroir aurait pu invoquer, téléporter ou lancer des rayons en double. Test : un coup de 1000 sur le Roi
protégé ne retire que 100 PV ; aucun ennemi en double sur les téléphones.

**Notion apprise**
- **`super()` et l'héritage** : un boss « hérite » de l'ennemi de base et ajoute du comportement après
  `super(delta)`. Couper le cerveau du miroir dans l'ennemi de base ne suffit donc pas : chaque boss doit
  aussi s'arrêter là s'il est un miroir.

## Étape 318 : une partie « comme de vrais joueurs » avec deux robots

**Ce qu'on a fait** : deux robots qui jouent comme des joueurs : ils marchent avec les commandes (et
contournent les obstacles), frappent, roulent, lancent leur sort, ouvrent les coffres, parlent aux
personnages, choisissent leurs cartes, marchent ensemble dans les portails (vers des types de salles pas
encore vus), se mettent en pause, et l'un relève l'autre. 39 salles sur 4 mondes. Deux bugs trouvés et
corrigés : les squelettes invoqués près d'un mur tombaient sous la salle (même en solo : salle bloquée), et
le lot « niveaux » de la loterie ne faisait monter que celui qui tournait la roue.

**Notions apprises**
- **La carte de navigation** sait où est le sol : `map_get_closest_point()` donne le point du sol le plus
  proche. Pratique pour poser une créature sans qu'elle naisse dans un mur.
- **Un robot plus réaliste trouve plus de bugs** : les robots qui se téléportaient ne voyaient ni les
  portails, ni les obstacles, ni les invocations près des murs.

## Étape 319 : choisir sans tout arrêter, et des portails qui attendent (coop)

**Ce qu'on a fait** : un joueur à terre gardait mal les niveaux de l'équipe (il ne pouvait pas choisir) : ils
sont maintenant gardés et proposés quand il est relevé. Une fois la salle finie, ouvrir un coffre ou parler
à un personnage ne met plus tout le monde en pause. En échange, les portails restent éteints tant qu'un
joueur n'a pas ouvert ses coffres ou a un menu ouvert, et ils disent qui on attend. Testé avec deux robots :
le portail de A affiche « on attend : B » pendant que B ouvre son coffre, puis s'allume ; B, à terre, garde
ses 2 niveaux et les choisit une fois relevé.

**Notion apprise**
- **Un mouchard pour comprendre un test** : quand un résultat surprend, on ajoute un message au moment exact
  où la chose arrive (ici : « niveau gagné, à terre ? »). Il a montré que le jeu faisait bien son travail et
  que c'était le test qui regardait trop tard.

## Étape 320 : deux serveurs, et une version vérifiée plus strictement (coop)

**Ce qu'on a fait** : le PC B fait tourner deux serveurs. L'OFFICIEL suit la version de Noé : toutes les 5
minutes, il regarde GitHub ; si Noé a publié, il attend que personne ne joue, installe la nouvelle version et
redémarre. Celui d'ESSAI suit la copie de Nicolas, pour tester les nouveautés sans gêner les parties sur le
site de Noé. Chaque site web lit l'adresse de « son » serveur. Et la version vérifiée à la connexion contient
maintenant le numéro de la dernière mise à jour du panneau : un serveur en retard est refusé avec un message
clair, au lieu de jouer une partie un peu différente des téléphones.

**Notions apprises**
- **Un service qui se met à jour tout seul** : une boucle qui compare la version installée (`git rev-parse
  HEAD`) à celle de GitHub (`origin/main`) et n'agit que quand c'est sans danger (aucun joueur connecté,
  compté avec `ss`).
- **`--import`** : la commande de Godot qui prépare les fichiers d'un projet (images, modèles) sans ouvrir
  l'éditeur.

## Étape 241 : le Tourbillon du Boss des Ruines, et 7 réglages

**Ce qu'on a fait**
- **Boss des Ruines : Tourbillon de hache** (dès le début du combat, toutes les 12 s). Il se ramasse (zone
  rouge autour de lui), puis tourne sur lui-même 3 s en avançant vers toi : sa zone touche toutes les 0,5 s.
  Il va moins vite que toi (3,5 m/s contre 6) : on le fuit, ou on roule à travers. Ensuite il a le **tournis**
  2 s : il titube sur place et prend **50 % de dégâts en plus**. Le boss devient plus dangereux, mais il offre
  un moment pour le punir.
- PV : **Vampire 4 320 → 5 616** (+30 %), **Roi des cendres 4 800 → 6 720** (+40 %).
- Coop : chaque joueur en plus donne aux ennemis **+100 % de vie** (× 2 à deux) au lieu de +50 %.
- **Surcharge** niveau 2 : **+15 % de dégâts** ; niveau 3 : **+30 %**.
- **Potion** : recharge de **1 min 30** (le texte affiche « Recharge : 1 min 30 s »).
- **Allonge** : en plus de l'attaque chargée (+50 %), les **coups du combo portent 30 % plus loin**.
- **Buddy** : vérifié, ce n'était PAS garanti (la carte était tirée au hasard parmi les cartes neutres). Maintenant,
  la première fois qu'elle peut sortir (niveau neutre 7), elle est forcément parmi les 3 cartes neutres ; si
  on ne la prend pas, elle revient au hasard comme les autres.

**Notions apprises**
- **Une scène héritée pour un seul boss** : `boss.tscn` sert de base à 8 autres boss. Pour donner le Tourbillon
  au Boss des Ruines seulement, on crée `boss_ruines.tscn`, héritée de `boss.tscn`, qui ajoute l'attaque ; la
  salle du boss des Ruines utilise cette nouvelle scène.
- **Réutiliser la phase « active » de l'ennemi de base** : pendant la toupie, l'ennemi avance tout droit devant
  lui (son « avancée ») ; on le tourne simplement peu à peu vers le joueur, et on vide la liste des cibles déjà
  touchées toutes les 0,5 s pour qu'elles puissent l'être de nouveau.
- **Une case à cocher dans une ressource** (`Bonus.propose_d_office`) plutôt qu'un cas écrit pour Buddy dans le
  code : n'importe quelle carte pourra être « proposée d'office » plus tard.
- **Le reste d'une division entière** (`%`) : 90 s = 1 min (90 / 60) et 30 s (90 % 60).

**Comment tester (éditeur Godot)**
1. Récupérer la mise à jour (Pull dans GitHub Desktop), ouvrir le projet.
2. **Tourbillon** : lancer le jeu (F5) → aller dans la salle d'essai → menu des outils → faire apparaître
   « Le Boss des Ruines ». Rester à 5-8 m : il se ramasse puis tourne en te poursuivant (zone rouge au sol).
   Courir : il ne te rattrape pas. Après, « Tournis ! » : il titube 2 s ; tes coups font des chiffres plus gros.
3. **Potion** : chez le maître d'armes, choisir la spéciale Potion : sa fiche indique « Recharge : 1 min 30 s ».
4. **Surcharge** : au maître d'armes, la fiche de la Surcharge 2 / 3 parle des dégâts en plus ; dans la salle
   d'essai, avec Surcharge niveau 2, les chiffres de dégâts pendant l'effet sont 15 % plus gros.
5. **Allonge** : dans la salle d'essai, prendre Allonge : la zone rouge des coups du combo est plus grande.
6. **Buddy** : en partie, une fois le niveau neutre 7 atteint, choisir « ⭐ Neutre » : la carte « Buddy ! » est
   dans les 3 cartes. Ne pas la prendre : au choix neutre suivant, elle peut revenir ou non (hasard).
7. **PV des boss** : dans la salle d'essai, faire apparaître le Vampire (5 616 PV) et le Roi des cendres (6 720).

## Étape 321 : continuer seul si le serveur disparaît (coop)

**Ce qu'on a fait** : si la connexion au serveur se coupe en pleine partie (PC B éteint, internet coupé), chaque
joueur continue en solo. Les miroirs redeviennent de vrais ennemis (il suffit de leur rendre leur
« cerveau » : `miroir` = faux), la salle se termine quand ils sont vaincus, puis tout se joue normalement.
Testé en coupant exprès le serveur d'essai au milieu d'une salle : les deux joueurs finissent la salle et
passent seuls à la suivante.

**Notion apprise**
- **Prévoir la panne** : un jeu en réseau doit dire quoi faire quand le réseau tombe. Ici, c'est simple
  parce que les miroirs étaient déjà de vrais ennemis : on n'a rien à reconstruire.

## Étape 322 : tout ce que crée un joueur se voit chez les autres (coop)

**Ce qu'on a fait** : le Buddy de chacun se voit chez tous et les ennemis peuvent le frapper ; les orbes d'eau
sont communes (le premier qui touche l'orbe la ramasse, le serveur arbitre) ; les effets durables (nuage de
Kirin, Typhon, épée de Damoclès, tornades, zones, rayons...) ont des « reflets » chez les autres ; les éclairs
sont retracés ; la Bourrasque et l'Aspiration agissent sur les vrais tirs ennemis du serveur ; le Fouet de
l'Osa profite aux coéquipiers.

**Notions apprises**
- **Un reflet** : plutôt que de recopier chaque effet un par un, on décrit ses formes 3D simples (une sphère
  de tel rayon, de telle couleur) et leurs positions. Les autres reconstruisent la même image, sans le
  comportement : c'est une copie « pour les yeux ».
- **Un arbitre** : quand deux joueurs touchent la même orbe en même temps, le serveur dit qui l'a eue
  (le premier message arrivé), pour qu'elle ne soigne pas deux fois.

## Étape 323 : ranger le code de la coop (gdlint)

**Ce qu'on a fait** : installé `gdlint` sur le PC B (l'outil de vérification que demandent les consignes du
projet) et corrigé toutes ses remarques sur le code de la coop : lignes trop longues (plus de 100 caractères),
variables déclarées au milieu des fonctions dans `coequipier.gd`, une fonction en trop dans `statuts.gd`
(devenue `static`), et surtout `reseau.gd` (1 840 lignes, limite 1 000) découpé en 4 fichiers. Rien ne change
dans le jeu : les tests des robots (Buddy, orbes, reflets, Fouet, tirs, coupure) donnent les mêmes résultats.

**Notions apprises**
- **Un « linter »** (gdlint) : un programme qui relit le code sans le lancer et signale ce qui ne respecte pas
  les règles de style (longueur des lignes, ordre des déclarations, taille des fichiers). Ça garde le code
  lisible quand il grossit.
- **Découper par héritage** : `reseau.gd` « hérite » de `reseau_allies.gd`, qui hérite de `reseau_ennemis.gd`,
  qui hérite de `reseau_base.gd`. Comme des étages : chaque étage voit tout ce qu'il y a en dessous, mais pas
  au-dessus. Au final, c'est toujours un seul objet `Reseau` : rien à changer ailleurs dans le jeu.
- **Une fonction `static`** appartient à la classe, pas à un objet : on lui passe l'objet en paramètre
  (`Statuts.synchroniser(miroir.statuts, etat)`).

## Étape 324 : le Parieur en coop

**Ce qu'on a fait** : avant, les mini-boss du Parieur n'apparaissaient que chez le joueur qui avait parié. Maintenant,
c'est un pari pour toute l'équipe : le premier qui parle au Parieur le « réserve » (les autres voient « joue avec
... ») ; s'il perd, les mini-boss surgissent sur le serveur, donc chez tout le monde, et on les combat ensemble ;
chaque trésor gagné est donné à chaque joueur. En passant, un vrai bug corrigé : dès qu'un joueur avait ouvert un
dialogue (Parieur, Loterie, Frère de sang, Marché noir), une ligne du code réseau plantait à chaque image et son
téléphone arrêtait d'envoyer sa position.

**Notions apprises**
- **Un verrou** : quand une seule personne à la fois doit faire quelque chose (parler au Parieur), on demande au
  serveur, qui est le seul à décider : il répond à tout le monde « c'est X qui joue ». Comme ça, deux joueurs qui
  arrivent en même temps ne peuvent pas parier tous les deux.
- **`as` qui rate** : `boite as CanvasItem` donne « rien » (null) si la boîte n'est pas un CanvasItem (c'est un
  CanvasLayer) ; lire `.visible` sur « rien » plante. Le bon type était `CanvasLayer`.

**Comment tester** : à deux en coop, aller dans la salle du Parieur (rare). Le premier lui parle : l'autre voit
« joue avec ... ». S'il perd, les mini-boss apparaissent chez les deux et les portes disparaissent ; une fois
vaincus, la revanche peut être prise par n'importe qui. Trésors gagnés : chacun voit apparaître ses coffres.

## Étape 325 : petite barre de vie des ennemis, et la vraie cause des plantages du 3e monde

**Ce qu'on a fait**
- Une **petite barre de vie rouge** au-dessus de chaque ennemi, fine (70 cm de large), montrée seulement une fois
  l'ennemi touché : à pleine vie, rien. Pas de petite barre pour les boss qui ont déjà la grande barre en haut.
- **Plantages (la page se rechargeait vers le 3e monde)** : un nouvel essai, `outils/essais/partie_auto.gd`
  (`godot --headless --fixed-fps 60 -- --partie-auto`), joue une VRAIE partie des 4 mondes tout seul (le héros fonce,
  frappe, prend des cartes et des trésors) en notant la mémoire à chaque salle. Résultat : pendant les combats, la
  mémoire montait sans jamais redescendre (209 → 289 Mo). La cause : les **chiffres de dégâts**. Leur police
  grandissait avec les dégâts (une taille par montant) et Godot garde pour toujours les lettres de chaque taille de
  police utilisée. Plus on frappe fort (3e monde...), plus il y a de tailles. Maintenant : une seule taille de police,
  et le chiffre est agrandi comme un dessin. Même partie : 240 Mo à la fin, presque tout étant le chargement des mondes.
- L'essai a aussi trouvé une erreur répétée plus de 1 000 fois : Buddy regardait un ennemi déjà disparu. Corrigé.

**Notions apprises**
- **Le cache des polices** : pour écrire vite, Godot dessine chaque lettre une fois par taille et garde ce dessin.
  C'est très bien pour 3 ou 4 tailles, mais c'est une fuite si la taille change sans arrêt.
- **Reproduire un bug** : la première vérification ne se battait pas, donc elle ne voyait rien. Il faut refaire ce
  que fait le joueur (ici, frapper beaucoup) pour faire apparaître le problème.
- **Une comparaison A/B** : on change UNE chose (une seule taille de police) et on refait la même partie. Si le
  résultat change, on tient la cause.

**Comment tester**
1. Lancer une partie : frapper un ennemi. Une petite barre rouge apparaît au-dessus de lui et se vide à gauche.
   Un ennemi pas encore touché n'a pas de barre. Le boss d'un monde n'a que la grande barre en haut.
2. Les chiffres de dégâts ont la même taille qu'avant (petits pour les petits coups, gros pour les gros).
3. Sur iPhone : faire une partie jusqu'au 4e monde, la page ne devrait plus se recharger.

## Étape 326 : le pacte de sang du Frère de sang

**Ce qu'on a fait** : le Frère de sang n'offre plus 3 améliorations gratuites. Il propose un pacte : une
amélioration contre une part de ta vie, 10 % de tes PV max la première fois, puis 15 %, 20 %... Tu peux recommencer
autant de fois que tu veux, tant qu'il te reste au moins 1 PV après avoir payé.

**Notions apprises**
- **Un prix qui monte** : on compte les pactes déjà faits (`pactes`) et on calcule le prix à partir de ce compteur
  (10 % + 5 % × pactes). Pas besoin de garder une liste des prix.
- **Payer en vie sans être « touché »** : on retire les PV directement (`points_de_vie.subir_degats`), sans passer par
  `recevoir_coup` (qui compterait la protection, la roulade, les objets qui réagissent aux coups).

**Comment tester** : bac à sable, pupitre → « Poser : Frere De Sang ». Lui parler : « Accepter (-X PV) » coûte 10 % des
PV max, puis on choisit l'amélioration. Lui reparler : le prix est à 15 %, puis 20 %... À vie basse, il refuse.

## Étape 242 : +5 PV par niveau, Parchemin explosif, arme de jet redessinée, tenue Ninja

**Ce qu'on a fait**
- **Montée de niveau** : à chaque niveau, le héros gagne **+5 PV maximum** et récupère ces 5 PV.
- **Parchemin explosif**, nouvelle spéciale de l'arme de jet (au choix chez le maître d'armes, à la place du
  Piège) : le héros lance un parchemin devant lui et fait **en même temps un saut périlleux arrière**. Le
  parchemin s'accroche au **premier ennemi** touché, ou tombe **au sol au bout de 5 m**. Un cercle au sol se
  remplit pendant **2 secondes**, puis tout explose (rayon **1,5 m**, 91 dégâts). Recharge : **10 s**.
- **Arme de jet redessinée** : shurikens à 4 lames, kunai avec poignée enroulée et anneau, shuriken géant à
  anneau rouge, kunai explosif avec un papier-sceau, traînées d'air ou d'étincelles, piège = kunai planté dans
  un cercle. Le héros tient maintenant un **kunai** dans la main.
- **Tenue « Ninja de l'ombre »** chez Zango (Sapologie) : le voleur à capuche du kit, repeint en bleu nuit, avec
  un **masque sur la bouche** et une **longue écharpe rouge** à deux pans qui **flotte** derrière lui (1,5 fois
  la longueur des capes des autres modèles).

**Notions apprises**
- **L'héritage** : `ParcheminExplosif extends Projectile` reprend tout ce que sait un projectile (voler, toucher,
  exploser, disparaître) et ne change que ce qui est nouveau : s'accrocher puis attendre 2 s.
- **Un ruban simulé** : l'écharpe est une chaîne de 12 morceaux. À chaque image, chaque morceau se rapproche
  de la place qu'il « voudrait » (derrière le morceau d'avant, un peu vers le bas, avec une ondulation), sans
  changer de longueur. Comme ces places sont calculées dans le monde, l'écharpe traîne quand le héros court.
  On la dessine avec un `ImmediateMesh` (des triangles refaits à chaque image).
- **Lancer des rayons** pour fabriquer le masque : depuis l'intérieur de la tête, le script lance des rayons
  vers l'avant et regarde où ils sortent du visage ; le masque suit ainsi exactement la forme du visage, avec
  un petit écart.
- **Un angle négatif** : la roulade fait tourner le modèle vers l'avant (angle positif) ; le saut périlleux
  utilise la même fonction avec un angle négatif (vers l'arrière), plus une petite levée (un arc de sinus).
- **Un chemin de scène dans une fiche** : `objets_des_armes` pouvait seulement montrer/cacher un objet du
  modèle ; il accepte maintenant aussi le chemin d'une scène (`res://...`), accrochée à la main au besoin.

**Comment tester (éditeur Godot)**
1. **Fermer Godot**, faire le Pull dans GitHub Desktop, puis rouvrir le projet (deux nouvelles classes :
   `ParcheminExplosif`, `EcharpeFlottante`). Laisser Godot importer les nouveaux fichiers.
2. **Tenue Ninja** : lancer le jeu (F5), aller voir **Zango** → **✨ Sapologie** → choisir **🌑 Ninja de
   l'ombre**. Le héros a une capuche, un masque et une écharpe rouge. Courir : l'écharpe flotte derrière lui.
3. **Kunai en main** : chez le **maître d'armes**, choisir l'**arme de jet** : le héros tient un kunai.
4. **Parchemin explosif** : chez le maître d'armes (arme de jet), choisir la spéciale **📜 Parchemin
   explosif**. Aller dans la **salle d'essai** (ou une partie), viser un ennemi et appuyer sur Spéciale : le
   héros fait un saut périlleux arrière, le parchemin se colle à l'ennemi, le cercle se remplit et clignote,
   puis explosion 2 s plus tard. Sans ennemi devant : le parchemin tombe au sol à 5 m et explose aussi.
5. **+5 PV** : en partie, monter d'un niveau : le maximum de la barre de vie gagne 5 (100 → 105).
6. **Lexique** (menu Pause) : nouvelle entrée « L'arme de jet » ; « Niveaux » parle des +5 PV.

---

## Étape 243 : Lune revenante, Grues de papier, Danse des ombres (arme de jet)

**Ce qu'on a fait**
- **Lune revenante** (nouveau coup du combo, débloqué après **30 utilisations** de l'arme de jet, à la place
  d'Éventail) : un grand shuriken en croissant de lune qui part à 9 m en ralentissant, puis **revient comme un
  boomerang**. Il touche chaque ennemi à l'aller ET au retour. Si le héros le **rattrape**, il gagne « **Lune
  rattrapée** » : ses attaques vont **50 % plus vite pendant 2,5 s**.
- **Grues de papier** (nouveau coup, débloqué après **150 utilisations**, à la place de Salve) : trois
  talismans qui filent tout droit, puis **se plient en grues de papier** et **chassent** chacune un ennemi
  (en virant peu à peu vers lui, par-dessus les murs).
- **Danse des ombres** (3e spéciale au choix, recharge **12 s**, disponible tout de suite) : le héros devient
  une **ombre**, fonce tout droit sur **6 m**, invincible, à travers les ennemis, et plante un **kunai d'ombre**
  dans chacun ; tous explosent **ensemble 1 s après**.
- **Éventail et Salve sont retirés.** Un combo sauvegardé qui en contenait un revient au combo de départ.
- La vérification automatique de GitHub crée maintenant chaque scène des coups de chaque arme et signale celle
  dont le script ne marche pas (lignes « VERIF arme ... »).

**Notions apprises**
- **Un projectile en deux phases** : la Lune revenante a une variable `revient` (faux à l'aller, vrai au
  retour). Sa fonction `_physics_process` choisit quoi faire selon cette variable : `_partir()` ou `_revenir()`.
  C'est une petite « machine à états », comme les ennemis (PREPARATION, ACTIVE...).
- **`get_overlapping_bodies()`** : une `Area3D` sait quels corps sont DÉJÀ dedans. Au demi-tour, le shuriken
  touche ainsi un ennemi sur lequel il se trouve (le signal `body_entered` ne prévient qu'à l'entrée).
- **Viser en tournant peu à peu** : une grue ne se tourne pas d'un coup vers sa cible. À chaque image, elle
  calcule l'angle qui manque (`angle_to`) et n'en fait qu'une partie (`slerp` = un mélange de deux directions,
  ici limité à 320° par seconde). C'est ce qui donne la jolie courbe des missiles « à tête chercheuse ».
- **Une animation de pliage avec un `Tween`** : au pliage, la grue apparaît toute petite et grandit en 0,15 s ;
  `TRANS_BACK` la fait un peu dépasser sa taille avant de revenir (effet « pop »).
- **Réutiliser plutôt que réécrire** : la Danse des ombres reprend la Traversée (déjà là pour l'épée :
  invincibilité, ennemis qu'on traverse) avec un nouveau réglage `traverse_tout`, et ses kunai d'ombre sont des
  `ParcheminExplosif` (étape 242) plantés tout de suite par une nouvelle fonction `planter()`.
- **Une sauvegarde qui reste valable** : le combo choisi est sauvé avec les chemins des fichiers des coups. Un
  fichier supprimé (Éventail, Salve) ne se charge plus ; `combo_choisi()` voit qu'il manque un coup et reprend
  le combo de départ, au lieu de laisser un combo troué.

**Comment tester (éditeur Godot)**
1. **Fermer Godot**, faire le Pull dans GitHub Desktop, puis rouvrir le projet (deux nouvelles classes :
   `ShurikenRevenant`, `GruePapier`).
2. **Danse des ombres** : lancer le jeu (F5), aller voir le **maître d'armes**, choisir l'**arme de jet**, puis la
   spéciale **🌑 Danse des ombres**. Aller dans la **salle d'essai** (ou une partie), se placer face à 2 ou 3
   ennemis et appuyer sur Spéciale : le héros devient sombre, fonce à travers eux en laissant une fumée
   violette, un kunai reste planté dans chacun et ils explosent tous ensemble 1 s plus tard.
3. **Les deux coups** se débloquent après 30 et 150 utilisations de l'arme de jet. Pour les essayer tout de
   suite : dans le panneau FileSystem, double-cliquer `donnees/armes/jet.tres` ; dans l'Inspecteur, ouvrir
   **Coups**, puis le coup « Lune revenante » et mettre **Utilisations Requises** à 0 (pareil pour « Grues de
   papier »). Chez le maître d'armes, les mettre dans le combo. **Après l'essai**, remettre 30 et 150 (ou, dans
   GitHub Desktop, clic droit sur `jet.tres` → « Discard changes »).
4. **Lune revenante** : en salle d'essai, la lancer vers un ennemi : elle le traverse, ralentit, revient et le
   touche encore. Rester sur place pour la rattraper : « Rattrapée ! » s'affiche et les coups suivants partent
   plus vite. En se déplaçant, elle suit le héros.
5. **Grues de papier** : les lancer à côté des ennemis (pas droit dessus) : les talismans tournoient, se plient
   en grues qui battent des ailes, puis virent chacune vers un ennemi différent.
6. **Lexique** (menu Pause) : « L'arme de jet » parle des nouveaux coups et des trois spéciales ; « Le maître
   d'armes » cite la Danse des ombres. Le **panneau en bois** devant la statue montre la mise à jour n° 33.

---

## Étape 244 : la Substitution (arme de jet)

**Ce qu'on a fait**
- **Substitution**, 4e attaque spéciale de l'arme de jet (au choix chez le maître d'armes, recharge **10 s**) :
  le héros fait un signe et des **feuilles tourbillonnent** autour de lui pendant **2 s**. Le **premier coup**
  reçu pendant ce temps ne lui fait **rien** : une **bûche piégée** apparaît à sa place dans un nuage de fumée
  et **explose** (50 dégâts, rayon 2 m), et le héros **réapparaît derrière l'ennemi** qui l'a frappé, tourné
  vers lui.
- Après la substitution, le héros est **Invisible pendant 1,5 s** : il devient pâle comme de la fumée et **les
  ennemis ne le visent plus** (ils oublient leur cible ; Buddy peut être visé à sa place).
- Lexique : fiches « Lune rattrapée », « Substitution » et « Invisible » (onglet Statuts).

**Notions apprises**
- **Intercepter un évènement** : quand un coup arrive, `Joueur.recevoir_coup()` demande d'abord à la
  Substitution « veux-tu ce coup ? ». Si oui (`tenter()` renvoie vrai), la fonction s'arrête tout de suite avec
  `return` : le reste (perdre des PV, reculer...) n'est jamais fait.
- **Une classe sans nœud** : `Substitution extends RefCounted` ne contient que des fonctions `static`. On ne la
  place nulle part dans une scène : on l'appelle directement par son nom (`Substitution.tenter(...)`), depuis
  le joueur comme depuis les ennemis (`Substitution.est_cache(...)`).
- **Un statut comme « fenêtre de temps »** : plutôt que de compter 2 s nous-mêmes, on pose un statut de 2 s sur
  le joueur. Tant qu'il l'a, la substitution est prête ; le composant `Statuts` le retire tout seul à la fin
  (et retire l'aura de feuilles avec lui).
- **Un réglage partagé par tous les ennemis** : l'invisibilité est une simple case à cocher du `Statut`
  (`invisible`). La fonction des ennemis qui choisit leur cible saute les joueurs qui ont ce statut : TOUS les
  ennemis (et les boss) en profitent sans rien changer à chacun d'eux.
- **Se téléporter sans tomber dans un mur** : le point « derrière l'ennemi » peut être dans un mur ou un
  pilier. On demande à la carte de navigation le point marchable le plus proche
  (`NavigationServer3D.map_get_closest_point`), comme pour les créatures invoquées.

**Comment tester (éditeur Godot)**
1. **Fermer Godot**, faire le Pull dans GitHub Desktop, puis rouvrir le projet (nouvelle classe :
   `Substitution`).
2. Lancer le jeu (F5), aller voir le **maître d'armes**, choisir l'**arme de jet**, puis la spéciale
   **💨 Substitution**.
3. Aller dans la **salle d'essai**, faire apparaître un ennemi qui frappe au corps à corps (ex. un
   squelette), s'en approcher et appuyer sur **Spéciale** : des feuilles tournent autour du héros
   (« Substitution » s'écrit au-dessus de lui).
4. Se laisser frapper dans les 2 s : « Substitution ! » s'affiche, aucun PV n'est perdu, une bûche apparaît dans
   la fumée là où le héros était, puis explose (cercle orange au sol). Le héros est **derrière l'ennemi**,
   tourné vers lui, tout pâle.
5. Pendant 1,5 s, l'ennemi ne le poursuit plus (il s'arrête ou attaque ailleurs). Ensuite, il le vise de
   nouveau.
6. Essayer aussi avec un **archer** (tir de loin) : le héros réapparaît derrière l'archer.
7. **Lexique** (menu Pause) : « L'arme de jet » parle des quatre spéciales ; onglet **Statuts** : nouvelles
   fiches. Le **panneau en bois** du hub montre la mise à jour n° 34.

## Étape 245 : Parchemin explosif et Danse des ombres deviennent des coups ; luminosité et contraste

**Ce qu'on a fait** (demande du 08/12/2026)
- Arme de jet : le **📜 Parchemin explosif** et la **🌑 Danse des ombres** ne sont plus des attaques
  spéciales mais des **coups du combo**, à débloquer en jouant puis à placer chez le maître d'armes :
  - Parchemin explosif : **350 utilisations**, **26 dégâts** (91 en spéciale), recul 8 ; toujours collé au
    premier ennemi, explosion 2 s après (1,5 m) et saut périlleux arrière ;
  - Danse des ombres : **450 utilisations**, **15,6 dégâts par kunai** (39 en spéciale) ; toujours une ruée
    invincible de 6 m, kunai qui explosent ensemble 1 s après.
  Les dégâts sont baissés car un coup du combo n'a pas de recharge : on peut le relancer à chaque tour de
  combo (un même coup ne peut être qu'une fois dans le combo).
- Les spéciales de l'arme de jet sont maintenant le Piège à kunai et la Substitution. Si le Parchemin ou la
  Danse était la spéciale choisie, le jeu reprend le Piège (rien à faire : `Arme.speciale_choisie()` ne
  trouve plus le fichier dans la liste des spéciales).
- Chez le maître d'armes, la carte de la Danse des ombres dit « 16 dégâts · ruée 6 m · explosion 1,2 m ».
- Menu Pause > **Options** : nouvelle section **Image**, avec deux curseurs, **Luminosité** et **Contraste**
  (de 50 % à 150 %), et un bouton **« Par défaut »** qui remet les deux à 100 %. Les réglages sont sauvegardés.
- Les curseurs ont le style du thème Grimoire (glissière sombre bordée d'or, partie remplie dorée).

**Notions apprises**
- **Changer le type d'un fichier sans changer son chemin** : `parchemin_explosif.tres` était une
  `SpecialeArme` (une attaque + une recharge) ; il devient une simple `Attaque`. On garde le même chemin et
  le même UID : le combo est sauvegardé par chemin de fichier, et l'arme (`jet.tres`) y fait déjà référence.
- **Les « réglages de couleurs » d'un Environment** (`adjustment_brightness`, `adjustment_contrast`) : Godot
  les applique à toute l'image 3D, après le calcul de la lumière, presque sans coût. Les menus (dessinés
  par-dessus) ne changent pas.
- **Étendre un nœud de Godot avec un script** : `EnvironnementReglable extends WorldEnvironment` garde tout ce
  que fait un WorldEnvironment et ajoute notre réglage. On a seulement mis ce script sur le nœud
  « Environnement » du hub, de la partie et du bac à sable.
- **Régler une copie** : si on modifiait l'Environment de la scène, il resterait modifié en mémoire et serait
  assombri encore une fois à chaque retour au hub. On travaille donc sur une copie (`duplicate()`).
- **Repérer un changement** : la partie remplace l'Environment à chaque nouveau monde. Chaque image,
  `_process` compare l'Environment actuel avec celui qu'on a réglé ; s'ils sont différents, on règle le nouveau.
- **Ne pas écrire le fichier à chaque petit pas** : en faisant glisser un curseur, la valeur change des dizaines
  de fois. L'autoload Options attend 0,5 s (un minuteur qui marche même en pause) avant de sauvegarder.

**Comment tester (éditeur Godot)**
1. **Fermer Godot**, faire le Pull dans GitHub Desktop, puis rouvrir le projet (nouvelle classe :
   `EnvironnementReglable`).
2. Lancer le jeu (F5). Ouvrir le **menu Pause** (Échap), onglet **Options** : sous « Images par seconde »,
   la section **Image** montre Luminosité 100 % et Contraste 100 %.
3. Faire glisser **Luminosité** vers la gauche : le hub derrière le menu s'assombrit, le pourcentage baisse.
   Même chose avec **Contraste** : les couleurs deviennent plus grises.
4. Fermer le menu, entrer dans une partie : l'image reste réglée (dans chaque monde). Quitter le jeu et le
   relancer : les réglages sont gardés.
5. Appuyer sur **Par défaut** : les deux curseurs reviennent à 100 % et l'image redevient normale.
6. **Maître d'armes**, arme de jet : il n'y a plus que deux spéciales (Piège à kunai, Substitution). Dans les
   coups, **Parchemin explosif** (« Débloqué à 350 utilisations ») et **Danse des ombres** (450).
7. Pour les essayer tout de suite : dans le panneau FileSystem, double-cliquer `donnees/armes/jet.tres` ;
   dans l'Inspecteur, ouvrir **Coups**, puis « Parchemin explosif » et « Danse des ombres », et mettre
   **Utilisations Requises** à 0. Chez le maître d'armes, les mettre dans le combo, puis frapper en salle
   d'essai : le 📜 parchemin se colle et explose 2 s après (26 dégâts), la 🌑 Danse traverse les ennemis
   (16 dégâts par kunai). **Après l'essai**, remettre 350 et 450 (ou, dans GitHub Desktop, clic droit sur
   `jet.tres` → « Discard changes »).
8. Le **panneau en bois** du hub montre la mise à jour n° 35.

## Étape 246 : la Substitution se recharge en 15 s

**Ce qu'on a fait** (demande du 08/12/2026)
- La recharge de la 💨 Substitution (spéciale de l'arme de jet) passe de 10 s à **15 s** (réglage
  « Recharge » du fichier `donnees/armes/jet/substitution.tres`). Lexique et mise à jour n° 36 à jour.

**Notions apprises**
- **Régler sans toucher au code** : la recharge d'une spéciale est une donnée de sa fiche (`SpecialeArme`).
  Changer un nombre dans le fichier suffit ; le maître d'armes et le bouton Spéciale lisent cette valeur.

**Comment tester (éditeur Godot)**
1. Faire le Pull dans GitHub Desktop (pas besoin de fermer Godot : aucune nouvelle classe).
2. **Maître d'armes**, arme de jet : la carte de la Substitution indique une recharge de **15 s**.
3. En salle d'essai, lancer la Substitution : le bouton Spéciale redevient prêt 15 s plus tard (et non 10 s).
4. Le **panneau en bois** du hub montre la mise à jour n° 36.

## Étape 247 : Shuriken géant et Surcharge, arme de jet rééquilibrée, monstres plus forts, Buddy plus malin

**Ce qu'on a fait** (demande du 08/12/2026, 8 points)
- **Bug** : pendant la Surcharge, le **Shuriken géant** ne partait pas. La Surcharge rend les projectiles 2 fois
  plus gros ; sa sphère de collision (0,75 m de rayon → 1,5 m), lancée à 1,1 m de haut, **touchait le sol** dès le
  départ. Or le projectile prenait tout `StaticBody3D` pour un mur : il disparaissait aussitôt. Le sol (nœud
  « Sol ») n'est plus un obstacle (`Projectile.est_un_obstacle()`).
- **Arme de jet** : dégâts des **coups du combo ÷ 2** (pas l'attaque chargée ni les spéciales) ; **Grues de papier
  à 7** dégâts et **2,4 fois plus grandes** (l'animation du pliage remettait leur taille à 1).
- **Coup à plusieurs projectiles** : un ennemi touché par plusieurs projectiles du même lancer prend tous les
  dégâts, mais ne reçoit **qu'une fois** les effets (statuts, cumuls, objets, compteurs).
- **Monstres** : +4 % de dégâts par salle, puis la hausse accélère après 13 salles (× 2,2 après 20 salles,
  × 5,8 après 40), comme la courbe d'expérience.
- **Buddy** : il grandit en évoluant (un peu plus petit que le héros) ; **prudent** sous 35 % de vie (il s'écarte
  des ennemis qui vont frapper, recule après son combo, achève les blessés) ; **saute de joie** à la fin de
  chaque salle (« Youpi ! »). Salle d'essai : nouveau bouton **Finir la salle**.

**Notions apprises**
- **Formes de collision et échelle** : agrandir un nœud (`scale`) agrandit aussi sa forme de collision ; un objet
  agrandi peut donc toucher des choses qu'il ne touchait pas (ici le sol).
- **Une donnée partagée** : un même dictionnaire (`lancer`) donné à plusieurs projectiles est le MÊME objet pour
  tous ; ce que l'un y écrit (« j'ai touché cet ennemi »), les autres le lisent.
- **Courbe qui accélère** : `pow(1.03, n)` multiplie n fois par 1,03 : +3 % qui se cumulent (intérêts composés).
- **Hystérésis** : deux seuils différents (35 % pour devenir prudent, 55 % pour redevenir hardi), pour que Buddy
  ne change pas d'avis à chaque petit coup.
- **Découper un script trop long** : la prudence et la fête de Buddy sont dans deux petits scripts à part
  (`RefCounted` : de simples objets de données), car `buddy.gd` approchait les 1000 lignes.

**Comment tester (éditeur Godot)**
1. **Fermer Godot** avant le Pull dans GitHub Desktop (deux nouvelles classes : `PrudenceBuddy`, `FeteBuddy`),
   puis le rouvrir.
2. **Shuriken géant** : chez le maître d'armes, prendre l'arme de jet ; entrer dans la **salle d'essai** ; dans le
   menu des outils, se donner la **Surcharge** et faire apparaître un ennemi. Lancer la Surcharge, puis faire le
   combo : au 3e coup, un **très gros** shuriken part, traverse l'ennemi et le blesse.
3. **Dégâts** : chez le maître d'armes, les cartes des coups montrent « 2 × 4 dégâts » (Deux shurikens),
   « 3 × 3 dégâts » (Trois kunai), « 12 dégâts » (Shuriken géant) ; les Grues « 3 × 7 dégâts ».
   Pour voir les grues : dans `donnees/armes/jet.tres`, Inspecteur → **Coups** → « Grues de papier » →
   **Utilisations Requises** à 0, les mettre dans le combo et frapper : de grandes grues blanches chassent les
   ennemis. **Après l'essai**, remettre 150 (ou « Discard changes » dans GitHub Desktop).
4. **Un seul effet par ennemi** : en salle d'essai, se donner une carte de **feu** pour le combo, se coller à un
   ennemi et lancer **Trois kunai** : même si les 3 kunai le touchent, il ne prend **qu'une** Brûlure par lancer
   (3 chiffres de dégâts, 1 cumul).
5. **Monstres** : chez **Zango**, le bestiaire d'un monde dit maintenant « +4 % par salle traversée, puis de plus
   en plus vite après 13 salles ». En partie, les coups font mal plus vite au fil des salles.
6. **Buddy** : en salle d'essai, se donner la carte **Buddy !**, puis une évolution (ex. **Buddy Vigueur**) : il
   grandit d'un coup jusqu'à presque ta taille, barre de vie au-dessus de sa tête. Faire apparaître plusieurs
   ennemis et le laisser se faire taper : sous 35 % de vie, « **Prudence !** » s'affiche ; il recule quand un
   ennemi prépare son coup, puis revient frapper. Enfin, bouton **Finir la salle** du menu des outils, puis fermer
   le menu : Buddy se tourne vers toi et **saute deux fois de joie** (« Youpi ! »). En partie, il le fait à la fin
   de chaque salle.
7. Le **panneau en bois** du hub montre la mise à jour n° 37.

## Étape 248 : cérémonie des meilleurs (coop), ennemis d'élite, spéciales à tout moment, Plasma −1/3

**Ce qu'on a fait** (demande du 09/12/2026, 14 points ; 4 choix posés à Noé, réponses : les options conseillées)
- **Cérémonie des meilleurs** (coop) : après l'écran de fin d'une partie à plusieurs, le bouton « **La cérémonie !** »
  lance 10 s de remise des prix : 💚 soutien (PV soignés + 20 points par bonus donné), 🩹 sauveteur (alliés
  relevés), 💀 chasseur (ennemis vaincus), puis le ⭐ **MVP** (le plus de dégâts) : son héros monte sur un podium en
  tournant, sous trois projecteurs, avec des confettis, et fête sa victoire. Bouton « Passer ».
- **Fouet de l'Osa** : en coop, il soigne et renforce aussi les coéquipiers à moins de 10 m (sinon, le prix du
  soutien n'aurait presque rien à compter).
- **Ennemis d'élite** (« trop d'ennemis à partir du monde 3 ») : dès la Crypte, 3 ennemis ajoutés par la
  difficulté deviennent UN élite (plus grand, doré, anneau d'or) : PV × 3, coups +30 %, expérience et or × 3.
- **Spéciales** : elles partent à tout moment dès qu'elles sont prêtes (combo, attaque chargée, geste d'un sort),
  sauf pendant une roulade.
- **Arme de jet** : le kunai explosif (attaque chargée) profite de l'aide à la visée ; la Substitution ne rend plus
  invisible ; la Danse des ombres tourne le héros vers sa cible avant ET après la ruée.
- **Textes** : cartes « Estoc de ... » → « Spéciale de ... », « Tourbillon de ... » → « Attaque chargée de ... ».
- **Plasma** : rayon 133 dégâts (au lieu de 200), 178 sur un boss (au lieu de 400).
- **Bug** : des traces de feu au sol restaient d'une salle à l'autre (elles appartenaient à la partie, pas à la
  salle) : elles sont maintenant effacées à chaque changement de salle.
- **Loup-garou** : une fois énervé, il enchaîne course + ruée 1 à 3 fois de suite.
- Salle d'essai : boutons « **Élite : oui/non** » et « **Cérémonie (essai)** ».

**Notions apprises**
- **SubViewport** : une « fenêtre » qui dessine sa propre scène 3D (ici avec son PROPRE monde, `own_world_3d`) ;
  un `SubViewportContainer` l'affiche comme un élément d'interface. La cérémonie a ainsi son podium, sa caméra
  et ses lumières, sans rien voir de la salle derrière.
- **Message réseau d'un joueur à un autre** : `rpc_id(numero, ...)` envoie un message à UN joueur ; le serveur le
  fait passer (relais), et `get_remote_sender_id()` dit qui l'a envoyé (ici : « merci, ton Fouet m'a soigné de
  37 PV » revient vers celui qui l'a lancé, qui compte ses points de soutien).
- **Données de jeu en « dictionnaire »** : le bilan de chaque joueur est un `Dictionary` (« pseudo », « dégâts »...),
  facile à envoyer par le réseau et à comparer.
- **Un nœud qui appartient à qui ?** Les traces de feu étaient ajoutées à la partie (qui dure toute la run) et pas
  à la salle (remplacée à chaque porte) : il fallait donc les effacer nous-mêmes, comme les pièges et les orbes.
- **Égalité** : pour trouver « le meilleur », on garde la liste de TOUS ceux qui ont le record.

**Comment tester (éditeur Godot)**
1. **Fermer Godot** avant le Pull dans GitHub Desktop (nouvelles classes : `Elite`, `BilanCoop`, `Ceremonie`),
   puis le rouvrir.
2. **Cérémonie** : entrer dans la **salle d'essai**, ouvrir le menu des outils, bouton **Cérémonie (essai)** (dans
   « Joueur »). On doit voir : le titre « 🏆 Cérémonie des meilleurs », puis l'un après l'autre « Le plus grand
   soutien : Léa », « Le sauveteur : Tom », « Le chasseur : Léa » ; vers 4,5 s, « ⭐ MVP de la partie : Toi » :
   les projecteurs s'allument, ton héros (avec ta tenue et ton arme) sort du podium en tournant, les confettis
   jaillissent, il fait un geste de joie. Vers 9 s l'écran s'assombrit, puis retour au hub. Recommencer et appuyer
   sur **Passer** : retour au hub tout de suite. Essayer aussi avec la fenêtre en largeur et en hauteur.
3. **Élites** : menu des outils, **Élite : non** → il passe à « oui » ; faire apparaître un ennemi : il est plus
   grand, brille en doré, avec un anneau d'or à ses pieds, et a 3 fois plus de vie. En partie, c'est à partir de
   la Crypte (3e monde), quand la difficulté ajoute 3 ennemis ou plus à une vague.
4. **Spéciales** : en salle d'essai, faire le combo et appuyer sur la spéciale au milieu d'un coup : elle part
   aussitôt (avant, il fallait attendre que le coup ait frappé). Pendant une roulade : elle ne part pas.
5. **Substitution** (arme de jet) : lancer la Substitution, se faire frapper : la bûche explose, tu réapparais
   derrière l'ennemi, tourné vers lui, et les ennemis te visent tout de suite (plus de silhouette pâle).
6. **Danse des ombres** : mettre le coup dans le combo (dans `donnees/armes/jet.tres`, Utilisations Requises à 0
   pour l'essai, puis remettre 450) : le héros se tourne vers l'ennemi, fonce à travers lui, puis se retourne
   vers lui.
7. **Cartes** : menu des outils, onglet des éléments : les cartes « Spéciale de feu », « Attaque chargée de
   foudre »... (plus de « Estoc » ni de « Tourbillon »).
8. **Plasma** : se donner Feu 7 + Foudre 7 puis le **Blaster** : la carte dit « 133 dégâts (178 sur un boss) ».
9. **Loup-garou** : en salle d'essai, faire apparaître le loup-garou et le descendre sous la moitié de sa vie : il
   tourne autour de la salle puis bondit, et parfois recommence tout de suite (jusqu'à 3 fois).
10. **Traces de feu** : en partie, avec l'attaque chargée de feu (ou le rayon du Plasma), laisser du feu au sol
    et passer une porte juste après : dans la salle suivante, plus aucune trace.
11. **Kunai explosif visé** : sur le téléphone (version web), arme de jet, sans diriger le héros, maintenir puis
    lâcher l'attaque : le kunai part vers l'ennemi le plus proche.
12. **Coop** (2 téléphones) : le Fouet de l'Osa de l'un soigne l'autre s'il est à moins de 10 m (« +N PV » vert) ;
    à la fin de la partie, le bouton dit « La cérémonie ! ».
13. Le **panneau en bois** du hub montre la mise à jour n° 38.

## Étape 249 : l'antichambre (Para et Doxe), barre de vie des boss, carrés des statuts, Buddy géant, moins de ralentissements

**Ce qu'on a fait** (demande du 10/12/2026, 14 points ; 3 choix posés à Noé : Doxe montre 2 objets à 400 💎 Essence ;
ralentissements dans les salles pleines, les effets et sorts, les changements de lieu et derrière la statue du hub ;
barre des boss en haut de l'écran)
- **L'antichambre** : après le portail du hub, une salle sans ennemis (elle ne compte pas dans les salles du monde),
  avec **Para** (héraut en bleu nuit et argent : il présentera bientôt les nouveaux boss) et **Doxe** (marchand en
  bleu Essence : 2 objets débloqués au choix, UN seul acheté, 400 💎, tout de suite dans le sac). Une seule porte,
  « Vers le donjon ».
- **Barre de vie des boss** (boss de monde et M le Maudit) en haut de l'écran : nom, vie avec la traînée des dégâts,
  pourcentage ; rouge vif et battante en colère.
- **Bonus et malus du héros** : petits carrés de couleur sous la ligne des images par seconde (1re ligne : bonus,
  2e : malus), qui se vident avec le temps, clignotent à la fin et montrent leurs cumuls. Plus de textes au-dessus du
  héros.
- **Après une montée de niveau** : 0,5 s sans dégâts une fois l'amélioration choisie.
- **Fureur** : 3 cumuls au plus pour le héros (10 pour le loup-garou et Buddy).
- **Buddy niveau 3** (niveau neutre 21) : géant (1,5 fois le héros) et une aura selon son évolution ; son 3e coup
  (l'Écrasement) venait déjà avec ce niveau.
- **Parieur** : pendant le combat des mini-boss, les personnages de la salle disparaissent dans un nuage, puis
  reviennent.
- **Ninja de l'ombre** : il court penché en avant, les bras tendus vers l'arrière.
- **Plasma** ÷ 2 (66,5 dégâts, 89 sur un boss). **Estoc** : 49,5 dégâts, portée 3 m.
- **Ralentissements** : statue du hub (matériaux transparents préparés à l'avance), écran « Chargement… » pendant la
  construction du hub et de la partie, ombres du soleil en une seule passe (au lieu de 4), éclairs et cercles
  d'apparition qui partagent leurs formes, 24 chiffres de dégâts au plus, textes des statuts des ennemis mis à jour
  seulement quand ils changent, ennemis qui ne renvoient plus leurs couleurs à la carte graphique à chaque image.

**Notions apprises**
- **Modificateur de squelette** (`SkeletonModifier3D`) : un nœud placé sous le squelette, qui passe JUSTE APRÈS
  l'animation, à chaque image, et peut changer la pose des os. Sa force (`influence`, de 0 à 1) mélange sa pose avec
  celle de l'animation : on s'en sert pour un fondu doux entre la course normale et la course « bras en arrière ».
- **Repère d'un os** : un os est toujours posé par rapport à son parent. Pour le tourner « dans le monde », on calcule
  l'orientation voulue, puis on la ramène dans le repère du parent (`parent.inverse() * voulue`).
- **Pourquoi un jeu se fige** : la carte graphique a besoin d'un petit programme (shader) par sorte de matériau ; en
  changer un réglage comme la transparence en fabrique un nouveau. Mieux vaut préparer les deux versions à l'avance
  et les échanger.
- **Partager une forme** : 100 éclairs peuvent utiliser la MÊME boîte de 1 m, chacun étirée à sa taille (`scale`) et
  avec son propre matériau (`material_override`), au lieu de fabriquer 100 formes.
- **Ombres en « morceaux »** : le soleil découpe la vue en 4 parties pour ses ombres (4 dessins de chaque objet) ; avec
  notre caméra fixe et proche, une seule partie suffit.
- **Monnaie qu'on dépense** : `Progression.ajouter_essence(-400)` retire de l'Essence (jamais sous 0), puis on
  sauvegarde.

**Comment tester (éditeur Godot)**
1. **Fermer Godot** avant le Pull dans GitHub Desktop (nouvelles classes : `AuraBuddy`, `BarreBoss`,
   `StatutsHeros`, `CourseBrasEnArriere`, `PersonnageAntichambre`), puis le rouvrir. Deux nouvelles images
   (`mage_para_texture.png`, `voleur_doxe_texture.png`) ont leur `.import` déjà écrit : si Godot en modifie un,
   committer le changement.
2. **Antichambre** : depuis le hub, prendre le portail de la partie : on arrive dans « L'antichambre, avant Ruines »,
   sans ennemis, avec Para (à gauche) et Doxe (à droite). Parler à Para (E ou B) : il annonce de nouveaux boss.
   Parler à Doxe : 2 objets avec leur effet et leur prix (400 💎). Sans assez d'Essence : « Il te manque N 💎 ». Avec
   assez : l'objet choisi est dans le sac (Pause > Objets), l'Essence baisse de 400, Doxe devient « Doxe (vendu) ».
   La porte « Vers le donjon » mène à la salle 1 / 8 des Ruines.
3. **Barre des boss** : salle d'essai, faire apparaître un boss : sa barre apparaît en haut (nom, vie, %). Le
   descendre sous 50 % : elle devient rouge vif et bat. En partie : au boss de chaque monde et contre M le Maudit.
4. **Carrés des statuts** : salle d'essai, se donner un sort qui pose un bonus (Fouet de l'Osa, Surcharge) : un
   carré de sa couleur apparaît sous les images par seconde, se vide, clignote, disparaît. Se faire brûler par un
   ennemi de feu : un carré sur la 2e ligne.
5. **Protection** : salle d'essai, menu des outils, « Gagner un niveau », choisir : pendant 0,5 s, les coups ne font
   rien (le héros a un léger voile).
6. **Fureur** : avec l'Éclat de rage, les cumuls de Fureur s'arrêtent à 3 (carré « 3 »).
7. **Buddy** : se donner Buddy puis monter le niveau neutre jusqu'à 21 (cartes neutres) : il devient plus grand que
   le héros, avec une aura (dorée sans évolution ; flammes, bulles, vent ou arcanes s'il a évolué au niveau 14).
8. **Parieur** : en partie, perdre au pierre-feuille-ciseaux : le Parieur disparaît dans un nuage pendant le combat
   des mini-boss, puis revient.
9. **Ninja de l'ombre** : chez Zango, Sapologie, prendre la tenue ; courir dans le hub : buste penché, bras tendus
   vers l'arrière ; en marchant, attaquant ou roulant, les bras reprennent leurs gestes habituels.
10. **Plasma / Estoc** : carte Blaster « 66,5 dégâts (89 sur un boss) » ; l'Estoc va plus loin (3 m) et frappe plus
    fort.
11. **Ralentissements** : passer derrière la statue du hub (plus d'arrêt) ; prendre le portail : écran
    « Chargement… » au lieu d'une image figée ; dans une salle pleine avec des éclairs, comparer le compteur
    d'images par seconde.
12. Le **panneau en bois** du hub montre la mise à jour n° 39.

## Étape 250 : la fausse barre de chargement, la place des barres en haut de l'écran, une antichambre plus petite

**Ce qu'on a fait**
- La « grosse barre de chargement » qu'on voyait au lancement du jeu et au début d'une partie était en fait la
  **barre de vie des boss** (étape 249) : elle commençait PLEINE alors qu'il n'y avait pas de boss, s'affichait, puis
  se vidait toute seule. Elle commence maintenant VIDE et ne se montre qu'avec un vrai boss.
- La barre des boss est **plus haute** : sur téléphone (écran étroit), juste sous la plaque du héros ; sur grand
  écran, toujours tout en haut, un peu décalée vers la droite pour laisser la place aux carrés des statuts.
- Les **carrés des bonus et malus** sont **à droite de la barre de vie** du héros (1re ligne les bonus, 2e les malus).
  S'il y en a trop, une ligne de plus se forme en dessous, sans passer sous le bouton Pause ni sous la barre des boss.
- **L'antichambre** a son propre petit plan : 12 m sur 10 (au lieu de l'arène de 18 sur 18), ajouté au générateur de
  plans `outils/salles/generer_plans.py`.

**Notions apprises**
- **Une valeur de départ compte** : `var _part_vie: float = 1.0` suffisait à faire croire au script qu'il y avait une
  barre à montrer. Quand on écrit une interface qui « apparaît quand il se passe quelque chose », il faut vérifier
  ce qu'elle fait au tout premier instant, quand rien ne s'est encore passé.
- **Placer en code plutôt qu'avec des ancres** : la barre et les carrés se placent dans `_se_placer()`, appelée à
  chaque changement d'écran (`Ecran.disposition_changee`, en différé avec `CONNECT_DEFERRED` pour que la nouvelle
  taille soit connue). Les carrés se règlent sur la plaque du héros (constantes `GAUCHE`, `HAUT`).
- **Générer un plan de salle** : on décrit le sol, les obstacles et les repères dans le script Python ; il calcule les
  murs et écrit la scène `.tscn` (en gardant les UID des plans qui existent déjà).

**Comment tester (éditeur Godot)**
1. Lancer le jeu (F5) : plus de barre qui apparaît puis se vide au hub. Prendre le portail : pas de barre non plus.
2. **Antichambre** : elle est nettement plus petite ; Para et Doxe au milieu, la porte « Vers le donjon » juste derrière.
3. **Carrés** : dans la salle d'essai, lancer la Surcharge ou le Fouet de l'Osa : le carré apparaît juste à droite de la
   barre de vie (1re ligne) ; se faire brûler : un carré sur la 2e ligne.
4. **Barre des boss** : dans la salle d'essai, faire apparaître un boss : sur grand écran, la barre est en haut, à droite
   des carrés ; en fenêtre étroite (rétrécir la fenêtre en largeur), elle est juste sous la plaque du héros.
5. Le **panneau en bois** du hub montre la mise à jour n° 40.

## Étape 251 : deux boss par monde, et l'Écho des Ruines (10/12/2026)

**Ce qu'on a fait**
- **Deux boss par monde** : la salle du boss tire son boss au hasard dans sa liste d'ennemis (comme une salle normale
  tire ses ennemis). La porte n'en dit plus le nom : « Le boss — Qui garde la sortie ? ».
- **L'Écho des Ruines**, le second boss des Ruines : un mage de pierre qui combat de loin. Son **écho** rejoue chacune
  de ses attaques 1,5 s plus tard au même endroit. Il lève des **dalles** en ligne, lance un **disque qui ricoche**
  sur les murs, et pose des **statues** (3 coups chacune) d'où partent aussi ses attaques.
- **Synergies** : la foudre saute de statue en statue jusqu'à lui ; la Bourrasque lui renvoie son disque.
- **Essai automatique des boss** : sur GitHub, chaque boss est posé quelques secondes dans une vraie salle, ses
  attaques prêtes, puis énervé : une erreur dans son script apparaît dans le journal (lignes « VERIF boss »).
- **Coop** : une frappe au sol (dalle, météore...) est recopiée sur les téléphones avec SA classe exacte
  (`Reseau._nouvelle_frappe`) : les dalles y sont de vraies dalles, pas un simple disque.

**Notions apprises**
- **Un « écho » = une liste de choses à refaire plus tard** : à chaque attaque, on note `{temps, sorte, départ,
  direction}` dans un tableau ; à chaque pas de physique, on retire du temps à chacune, et celles arrivées à 0 sont
  rejouées puis retirées (on parcourt le tableau à l'envers pour pouvoir retirer sans se tromper d'indice).
- **Faire rebondir un objet** : un « rayon de test » (`intersect_ray`) regarde s'il va toucher un mur pendant ce
  pas ; s'il en touche un, `direction.bounce(normale)` donne la nouvelle direction, comme une balle (la normale = la
  direction perpendiculaire au mur).
- **Compter les coups au lieu des dégâts** : la statue multiplie chaque coup par `1 / dégâts` : il ne lui retire
  donc qu'un point, et elle a 3 points de vie.
- **Une classe recréée depuis son chemin** : `load(chemin).new()` fabrique un objet du même script ; c'est ainsi que
  la coop recopie n'importe quelle frappe au sol sans devoir les connaître toutes.

**Comment tester (éditeur Godot)**
1. **Fermer Godot avant le Pull** (nouvelles classes : `EchoRuines`, `StatueEcho`, `DalleLevee`, `DisqueRicochet`), puis
   le rouvrir. Il importera la nouvelle texture `mage_pierre_texture.png` : committer le `.import` s'il change.
2. Salle d'essai (bouton du hub, ou `Jeu.aller_au_bac_a_sable()`) : menu des outils > « Echo ruines ». Il apparaît,
   recule si tu t'approches, puis lance ses dalles (cercles gris en ligne vers toi, puis dalles de pierre) ; 1,5 s
   après, les mêmes dalles en bleu pâle au même endroit (une silhouette bleue y attend).
3. Son disque : il rebondit 3 fois sur les murs. Avec la Bourrasque (sort de vent), lance-la quand le disque arrive :
   « Renvoyé ! », il repart vers l'Écho et le frappe fort.
4. Ses statues (3, autour de lui) : chacune se brise en 3 coups. Tant qu'il en reste, ses dalles partent aussi d'elles.
   Avec une arme de foudre : frappe une statue, un éclair saute vers les autres et vers lui.
5. Enlève-lui la moitié de sa vie : « L'Écho des Ruines s'énerve ! », « Double écho ! » (deux échos par attaque) ;
   frappe-le très vite : « Caché ! », il prend la place d'une statue.
6. Une partie : à la fin des Ruines, la porte dit « Le boss — Qui garde la sortie ? » ; c'est l'un ou l'autre des deux
   boss (plusieurs parties pour voir les deux).
7. Le **panneau en bois** du hub montre la mise à jour n° 41.

## Étape 252 : la Dame aux Cierges, second boss de la Crypte (10/12/2026)

**Ce qu'on a fait**
- **La Dame aux Cierges** : quand elle arrive, la salle s'assombrit. Six grands cierges font des cercles de lumière
  au sol ; dans le noir, le héros reçoit le malus **Ténèbres** (des dégâts tant qu'il y reste).
- Ses attaques : **Souffle glacé** (il éteint les cierges), **Pluie de cire** (des flaques qui collent aux pieds),
  **Danse des flammes** (elle file de cierge en cierge en flamme, avec une traînée de feu), **Coup de chandelier**.
- **Énervée** : tous les cierges s'éteignent ; il ne reste que sa lueur autour d'elle.
- **Synergies** : le feu rallume un cierge ; l'eau éteint sa cire et ses flammes, et la sonne si elle danse.
- **Coop** : un boss peut maintenant envoyer aux téléphones un petit nombre qui résume son état (`etat_special()` /
  `recevoir_etat_special()`) : ici, quels cierges sont allumés.

**Notions apprises**
- **Assombrir une scène** : la lumière d'une scène 3D vient du soleil (`DirectionalLight3D.light_energy`) et de
  l'environnement (`Environment.ambient_light_energy`). On les baisse avec un `Tween`, après avoir noté leur valeur
  d'avant (`set_meta`) pour pouvoir la remettre.
- **Une lumière ponctuelle** (`OmniLight3D`) éclaire autour d'elle, comme une bougie (`omni_range` = sa portée).
- **Ranger plusieurs vrai/faux dans un seul nombre** (« bits ») : le cierge n° 3 allumé = le bit 3 vaut 1
  (`code |= 1 << 3`) ; pour le relire : `(code & (1 << 3)) != 0`. Pratique pour envoyer beaucoup d'informations en
  une seule valeur sur le réseau.
- **Écouter un signal** : `statuts.statut_applique.connect(...)` : la Dame est prévenue chaque fois qu'un statut lui
  est posé (une Brûlure = un coup de feu, Mouillé = de l'eau).
- **Passer à travers quelqu'un** : `add_collision_exception_with(corps)` fait que deux corps ne se bloquent plus
  (pendant la danse), `remove_collision_exception_with()` remet tout comme avant.

**Comment tester (éditeur Godot)**
1. **Fermer Godot avant le Pull** (nouvelles classes : `DameCierges`, `CiergeDame`, `CireAuSol`, `ObscuriteSalle`),
   puis le rouvrir. Il importera la nouvelle texture `mage_cierges_texture.png` : committer le `.import` s'il change.
2. Salle d'essai : menu des outils > « Dame cierges ». La salle devient sombre, six cierges s'allument en cercle.
   Sors des cercles : un carré violet « Ténèbres » apparaît à droite de ta barre de vie, et tu perds de la vie.
3. Approche-toi : son Souffle glacé (cône bleu) éteint les cierges devant elle (petite fumée).
4. Pluie de cire : des cercles pâles au sol, des gouttes tombent du plafond ; marche dans une flaque : tu es ralenti
   (carré « Cire collante »).
5. Danse des flammes : elle disparaît dans une grande flamme, file de cierge en cierge (ils se rallument) en laissant
   une traînée de feu (Brûlures si tu marches dedans).
6. Avec un coup de feu (Tourbillon de feu...) : « Rallumé ! » sur un cierge éteint. Avec de l'eau pendant sa danse :
   « Éteinte ! », elle est sonnée et ses flammes disparaissent en vapeur.
7. Enlève-lui la moitié de sa vie : tous les cierges s'éteignent, un cercle bleu pâle l'entoure : c'est la seule
   lumière. À sa mort, la lumière revient.
8. Une partie : à la fin de la Crypte, c'est le Vampire OU la Dame (plusieurs parties pour voir les deux). Le panneau
   du hub montre la mise à jour n° 42.

## Étape 253 : la Valseuse de givre, second boss du Glacier (10/12/2026)

**Ce qu'on a fait**
- **La Valseuse de givre** : une patineuse de glace, qui alterne au hasard avec le Loup-garou à la fin du Glacier.
- Ses attaques : **Arabesque** (elle patine un grand 8 et laisse des murs de glace), **Verglas** (des plaques où
  l'on glisse), **Pluie de stalactites**, **Galerie des glaces** (des miroirs où rebondissent ses éclats ; chaque
  miroir brisé la fait tomber), **Pirouette** de près.
- **Énervée** : le **blizzard** souffle et pousse le héros (une flèche annonce d'où vient le vent).
- **Synergies** : le feu fait fondre sa glace autour du héros ; le vent la fait tomber quand elle patine.
- Nouveau réglage des statuts : **l'adhérence** (`Statut.adherence`). En dessous de 1, le héros glisse : il met du
  temps à démarrer et à s'arrêter. Le malus **Verglas** l'utilise ; un futur sol glissant pourra le réutiliser.

**Notions apprises**
- **L'inertie (glisser)** : au lieu de donner tout de suite au héros la vitesse voulue, on la fait approcher peu à
  peu avec `move_toward(voulue, pas)` : `pas` = accélération × délai d'une image. Plus `pas` est petit, plus on
  glisse.
- **Un chemin en forme de 8** (une « lemniscate ») : `x = A × sin(t)` et `z = B × sin(2t)`. Quand `t` va de 0 à
  2π (`TAU`), le point dessine un 8 complet. Pour avancer à vitesse constante, on avance `t` d'un pas = distance /
  longueur de la dérivée.
- **Créer un mur en code** : un `StaticBody3D` avec une `CollisionShape3D` (une `BoxShape3D`) bloque les corps.
  `add_collision_exception_with()` laisse passer un corps précis (la Valseuse traverse ses propres murs).
- **Un projectile qui rebondit** : il vise d'abord un miroir ; arrivé tout près, il change de direction vers le
  héros le plus proche et remet sa distance parcourue à 0.
- **Ranger plusieurs informations dans un nombre (bits)** : la phase du blizzard (2 bits), sa direction (2 bits) et
  « elle patine » (1 bit) partent en un seul nombre vers les téléphones.

**Comment tester (éditeur Godot)**
1. **Fermer Godot avant le Pull** (nouvelles classes : `ValseuseGivre`, `MurGlace`, `PlaqueVerglas`,
   `StalactiteGivre`, `BlizzardValseuse`, `MiroirGivre`, `EclatGivre`), puis le rouvrir. Il importera la nouvelle
   texture `voleur_givre_texture.png` : committer le `.import` s'il change.
2. Salle d'essai : menu des outils > « Valseuse Givre ». Une patineuse blanche et bleue arrive.
3. Arabesque : elle file au centre puis patine en grand 8 ; des murs de glace se dressent derrière elle. Frappe un
   mur 3 fois : il se fend puis se brise.
4. Verglas : des cercles bleus au sol, puis des plaques de glace. Marche dessus : tu glisses (carré « Verglas » à
   droite de ta barre de vie), tu as du mal à t'arrêter.
5. Stalactites : des ombres au sol, un pic tremble au-dessus puis tombe.
6. Galerie des glaces : 3 miroirs sortent du sol ; ses éclats foncent vers un miroir, brillent, puis repartent vers
   toi. Brise un miroir (3 coups) : « Reflet brisé ! », elle tombe, sonnée.
7. Avec un coup de feu sur elle : « Fondu ! », les murs et le verglas près de toi fondent. Avec un coup de vent
   pendant son arabesque : « Déséquilibrée ! », elle tombe.
8. Enlève-lui la moitié de sa vie : « Le blizzard se lève ! ». Une flèche « Blizzard → » annonce le vent, puis la
   neige file et te pousse.
9. Une partie : à la fin du Glacier, c'est le Loup-garou OU la Valseuse (plusieurs parties pour voir les deux). Le
   panneau du hub montre la mise à jour n° 43.

## Étape 254 : le Serpent des braises, second boss du Volcan (11/12/2026)

**Ce qu'on a fait**
- **Le Serpent des braises** : un long serpent de roche et de lave, qui alterne au hasard avec le Roi des cendres à
  la fin du Volcan. Les quatre mondes ont maintenant chacun **deux boss**.
- Sa **tête** prend double dégâts ; son **corps** (10 anneaux) en prend moitié moins, et brûle au contact.
- Ses attaques : **Plongeon** (il nage sous la lave et jaillit sous le héros), **Anneau de feu** (il s'enroule autour
  du héros, puis l'intérieur s'embrase), **Crachats de magma** (des mares de lave), **Morsure** de près.
- **Énervé**, il **se divise** : l'arrière de son corps devient un **Serpenteau**.
- **Synergies** : l'**eau** durcit la lave (il se cogne s'il jaillit d'une mare durcie) ; la **foudre** court le
  long de tous ses anneaux.
- Les coups du joueur peuvent maintenant toucher des **effets au sol** (groupe `frappables_au_sol`) : les murs de
  glace de la Valseuse et les mares du Serpent.

**Notions apprises**
- **Un corps qui suit comme un train** : la tête note ses positions (une « trace ») ; chaque anneau est posé sur
  cette trace, à 1 m du précédent, en mesurant la distance LE LONG de la trace. Les anneaux passent donc exactement
  par où la tête est passée, même dans les virages.
- **Plonger sous le sol** : la tête ne s'enfonce pas vraiment (sa collision reste au sol) ; on note une trace SOUS le
  sol, et seuls son dessin et ses anneaux descendent. Un anneau plus bas que le sol est caché et ne peut être touché.
- **Les exceptions de collision** : `add_collision_exception_with(corps)` laisse deux corps se traverser (le héros
  et les anneaux, la tête et son propre corps).
- **Des fonctions `static`** partagées par deux classes (le boss et le Serpenteau) : `CorpsSerpent.accepter_coup()`,
  `faire_courir_la_foudre()`... écrites une seule fois.
- **Ranger plusieurs informations dans un nombre (bits)** : un anneau envoie aux téléphones « sous terre » (1 bit),
  « du Serpenteau » (1 bit) et sa taille (4 bits) en un seul nombre.

**Comment tester (éditeur Godot)**
1. **Fermer Godot avant le Pull** (nouvelles classes : `SerpentBraises`, `AnneauSerpent`, `CorpsSerpent`,
   `SerpenteauBraises`, `MareSerpent`), puis le rouvrir.
2. Salle d'essai : menu des outils > « Serpent Braises ». Une tête ronde à cornes arrive, suivie de 10 anneaux.
3. Frappe la tête : gros chiffres. Frappe le corps : chiffres plus petits. Marche dans le corps : tu brûles ; roule
   à travers : rien.
4. Plongeon : il pique du nez et disparaît dans une mare ; un cercle bouillonne sous toi : écarte-toi, il jaillit !
   Marche dans une mare de lave : Brûlures.
5. Anneau de feu : « Anneau de feu ! », il tourne autour de toi et le cercle se remplit : sors avant qu'il se
   referme (ou roule par-dessus son corps).
6. Crachats : il se dresse et crache 3 boules qui retombent en mares.
7. Avec un coup d'eau sur une mare : « Durcie ! », elle devient noire. S'il jaillit dessus : « Il se cogne ! », il est
   sonné. Avec un coup de foudre : un éclair court le long de ses anneaux, « Court-circuit ! ».
8. Enlève-lui la moitié de sa vie : « Il se divise ! », un Serpenteau part de l'arrière de son corps.
9. Une partie : à la fin du Volcan, c'est le Roi des cendres OU le Serpent (plusieurs parties pour voir les deux). Le
   panneau du hub montre la mise à jour n° 44.

## Étape 255 : réglages de Kirin, Vent arrière, Sangsue, Tempête de fuego et des boss (11/12/2026)

**Ce qu'on a fait**
- 🐉 **Kirin** en deux temps : le nuage se **charge** (pas de pluie ; un éclair toutes les 5 orbes), puis, **plein**,
  il **pleut** 35 s (50 s avec Kirin 2) en soignant et en foudroyant toutes les 5 s.
- 💨 **Vent arrière** : 1 cumul tous les 5 ennemis déplacés.
- 🩸 **Sangsue** : plus de soin quand une brûlure fait ses dégâts, ni quand une zone au sol pose un malus.
- 🌪 **Tempête de fuego** : −20 % de dégâts, et 10 s avant que le même ennemi puisse en refaire naître une.
- 🔥💨 **Vents ardents** : la 1re fois, la carte Tempête de fuego est proposée seule (Njord le faisait déjà avec
  Typhon mystique).
- **Boss de monde** : +20 % de vie.

**Notions apprises**
- **Un état de plus dans une « machine à états »** : le nuage avait PRET / FORMATION / DISSIPATION / ATTENTE ; on
  ajoute PLUIE. Chaque état dit ce que le nuage fait à chaque image (`match etat`), et on passe de l'un à l'autre à
  un moment précis (nuage plein → PLUIE ; temps écoulé → DISSIPATION).
- **Le reste d'une division (`%`)** : `orbes % 5 == 0` est vrai à 5, 10, 15... orbes : un éclair toutes les 5 orbes.
- **Une variable `static var`** partagée par toutes les zones : `ZoneElement.pose_en_cours` vaut vrai PENDANT qu'une
  zone pose son élément ; la Sangsue la lit pour savoir que le malus ne vient pas d'un coup.
- **Une « meta » avec une date** : l'ennemi note jusqu'à quand il ne peut plus déclencher la tempête
  (`set_meta` + `Time.get_ticks_msec()`, des millisecondes).
- **Surcharger une valeur dans une scène héritée** : `boss_ruines.tscn` hérite de `boss.tscn` (partagé par d'autres
  boss) ; on écrit sa vie dans SA scène plutôt que de changer la scène de base.

**Comment tester (éditeur Godot)**
1. Salle d'essai, menu des outils : prends **Kirin**. Fais tomber des orbes d'eau (coups d'eau) : le nuage grossit
   sans pleuvoir ; à 5, 10, 15... orbes, un éclair tombe sur l'ennemi le plus proche. À 35 : « Pluie de Kirin », il
   pleut, le nuage affiche les secondes qui restent (35), soin toutes les 2 s, gros éclair bleu toutes les 5 s.
   Avec Kirin 2 : 50 orbes, 50 s.
2. **Vent arrière** : repousse des ennemis : le carré « Vent arrière » n'apparaît qu'au 5e ennemi déplacé.
3. **Sangsue** (objet) : un coup de feu → +1 PV ; la brûlure qui tique ensuite ne soigne plus ; marcher les ennemis
   dans une zone de feu ne soigne pas.
4. **Tempête de fuego** : 10 Brûlures sur un ennemi puis un coup de vent : tornade. Remets-lui 10 Brûlures et frappe
   de vent tout de suite : pas de tornade (ses Brûlures restent) ; 10 s plus tard, ça marche.
5. Une partie avec Feu 7 + Vent 7 : en choisissant **Vents ardents** la 1re fois, une seule carte : Tempête de fuego.
6. Un boss de monde (menu des outils) : sa barre de vie est 20 % plus longue (ex. Roi des cendres 8 064 PV).
7. Le panneau du hub montre la mise à jour n° 45.

## Étape 256 : une cérémonie plus longue et pleine de suspense (11/12/2026)

**Ce qu'on a fait**
- La cérémonie des meilleurs dure **20 s** (au lieu de 10).
- **Suspense** : pour chaque prix, les pseudos **défilent** comme une machine à sous, de plus en plus lentement,
  puis le gagnant tombe et son chiffre monte. Avant le MVP : « **Et le MVP est...** », le titre bat comme un cœur, les
  **projecteurs cherchent** dans le noir puis se posent sur le podium ; à l'arrivée du héros, un éclair blanc et
  les confettis.
- La caméra recule : le héros du MVP est plus loin.
- Le bouton **« Passer »** est en haut à droite dès le début ; il ne ramène au hub que ce joueur.

**Notions apprises**
- **Une frise du temps** : tout est réglé par des moments (constantes en secondes) comparés au temps écoulé ; changer
  la mise en scène = changer ces chiffres.
- **Ralentir un défilement** : le temps entre deux pseudos va de 0,05 s à 0,32 s avec `lerpf(rapide, lent, avancée²)`
  (au carré : il ralentit surtout à la fin, comme une roue qui s'arrête).
- **`tween_method`** : une animation qui appelle une fonction avec un nombre qui change (le compteur qui monte de 0
  au score) ; `bind()` lui donne en plus l'étiquette à écrire.
- **Orienter une lumière vers un point** : `Basis.looking_at(direction, haut)` (avec un autre « haut » si la
  direction est presque verticale, sinon le calcul échoue).

**Comment tester (éditeur Godot)**
1. Salle d'essai, menu des outils : « Cérémonie (essai) ».
2. Trois prix arrivent l'un après l'autre : « ? », puis les noms défilent et ralentissent, puis le gagnant (le
   panneau saute, son chiffre monte).
3. « Et le MVP est... » : les points arrivent un à un, le titre bat ; les projecteurs se baladent sur le sol, puis
   se posent tous sur le podium. Le héros monte en tournant (plus petit qu'avant : la caméra a reculé) ; à son
   arrivée : son nom, un flash blanc, les confettis.
4. Le bouton « Passer » (en haut à droite) ramène au hub tout de suite. Sans le toucher, retour au hub après 20 s.
5. Le panneau du hub montre la mise à jour n° 46.

## Étape 257 : chercher la cause des plantages (11/12/2026)

**Ce qu'on a fait**
- La vérification automatique de GitHub **traverse les 4 mondes** comme en jouant (héros invincible) : l'entrée,
  3 salles et la salle du boss de chaque monde. À chaque salle, elle écrit une ligne « VERIF mémoire » : objets,
  nœuds, ressources, mémoire, ennemis, et les sortes de nœuds les plus nombreuses.
- Résultat : **pas de fuite**. Dans une salle vide, on retrouve ~520 nœuds et ~5 400 objets, du monde 1 au monde 4 ;
  la mémoire passe de 198 à 203 Mo (les modèles des nouveaux mondes), sans monter de salle en salle.
- Le compteur d'images (Pause > Options) a une **2e ligne** : nœuds, dessins par image, mémoire vidéo.
- Les lumières de la Dame aux Cierges suivent l'option « Lumières des torches ».

**Notions apprises**
- **Une fuite de mémoire** : des objets créés et jamais libérés. Elle se voit comme un nombre qui **monte sans jamais
  redescendre** quand on refait la même chose (ici : changer de salle).
- **`Performance.get_monitor()`** : les compteurs du moteur (objets, nœuds, ressources, mémoire, dessins par image,
  mémoire vidéo). La version publiée ne compte pas la mémoire (elle affiche 0).
- **Un nœud orphelin** : un nœud créé mais jamais ajouté à l'arbre (ni libéré) : il reste en mémoire pour rien.
  Ici : 0.
- **« draw call » (dessin)** : chaque objet visible demande au moins un dessin à la carte graphique ; sur téléphone,
  c'est souvent ce nombre qui fait ramer.

**Comment tester (éditeur Godot)**
1. Pause > Options : cocher « Images par seconde ». En haut à gauche : la ligne habituelle, puis « … nœuds · …
   dessins · … Mo vidéo ».
2. Changer plusieurs fois de salle : le nombre de nœuds monte pendant les combats puis redescend.
3. Sur le téléphone, si le jeu plante : refaire la partie avec le compteur affiché, et faire une capture d'écran
   peu avant (surtout pendant un boss).
4. Le panneau du hub montre la mise à jour n° 47.

## Étape 258 : jouer d'une seule main (11/12/2026)

**Ce qu'on a fait**
- Au doigt, un seul doigt fait tout, n'importe où sur l'écran : **glisser** pour marcher (le joystick apparaît sous
  le doigt), **toucher** pour attaquer, **rester appuyé** pour l'attaque chargée (on peut marcher pendant qu'elle se
  charge), **balayer** vite pour une roulade dans ce sens.
- Les boutons Attaque et Roulade disparaissent ; Spéciale et Sort restent, à droite.
- Une case « Contrôle à une main (tactile) » dans Pause > Options pour revenir aux anciens boutons.

**Notions apprises**
- **Reconnaître un geste** : on note où et quand le doigt se pose, puis on regarde ce qu'il fait. Il bouge peu et se
  lève vite : un toucher. Il ne bouge pas pendant 0,25 s : un appui long. Il bouge beaucoup : un glissement. Il bouge
  beaucoup ET se lève vite : un balayage.
- **Un appui bref** : le jeu lit ses commandes à chaque image de physique ; un appui fait puis relâché dans la même
  image serait invisible. On garde donc l'action appuyée 2 images de physique (`Engine.get_physics_frames()`).
- **Une classe à l'intérieur d'une autre** (`class Geste`) : une petite fiche par doigt posé.
- **`static var`** : une variable partagée par tout le jeu, qui garde sa valeur d'une scène à l'autre (l'aide en bas
  de l'écran ne revient pas après le premier geste).
- **Une case à cocher réutilisable** (`CaseOption`) : elle lit et écrit seule son réglage d'après son nom
  (`Options.get(nom)` / `set(nom, valeur)`), sans rien ajouter dans `hud.gd`.

**Comment tester (éditeur Godot)**
1. Le plus simple : sur le téléphone (version web). Lancer une partie : l'aide « Glisse : marcher • Touche :
   attaquer • Balaie : esquiver » est en bas de l'écran, jusqu'au premier geste.
2. Glisser le doigt : le joystick apparaît sous le doigt et le héros marche. Un toucher court : un coup du combo.
3. Rester appuyé sans bouger : l'attaque chargée se prépare ; glisser en gardant appuyé : le héros marche ; lâcher :
   l'attaque chargée part.
4. Glisser vite et lâcher aussitôt : une roulade dans ce sens.
5. Pause > Options : décocher « Contrôle à une main (tactile) » : les boutons Attaque et Roulade reviennent, avec le
   joystick à gauche.
6. Le panneau du hub montre la mise à jour n° 48.

## Étape 259 : des textes plus courts (11/12/2026)

**Ce qu'on a fait**
- L'annonce de la maison de monstres dit seulement « MAISON DE MONSTRES ! ».
- Les portes montrent le nom de la salle et, dessous, l'essentiel en quelques mots (rien pour un simple combat).
- Une cinquantaine de descriptions de cartes (plus de 150 caractères) réécrites en une ou deux phrases.
- Les messages des personnages (Loterie, marché noir, Doxe, Frère de sang, Voyageur) et ceux du menu Pause
  sont plus courts.

**Notions apprises**
- **Les textes sont des données** : presque tous les textes des cartes et des portes sont dans des fichiers `.tres`
  (champ `description`), pas dans le code. On peut donc les réécrire sans toucher au moindre script.
- **Un texte vide** : `if not texte.is_empty()` évite d'écrire une ligne vide sous le nom d'une porte.
- **Écrire pour un joueur** : l'effet d'abord, puis les chiffres qui comptent ; le détail des règles va dans le
  Lexique, où on a le temps de lire.

**Comment tester (éditeur Godot)**
1. Lancer une partie et finir la 1re salle : les portes montrent « Combat difficile / XP × 1,5 », « Combat doré /
   Or × 4 », « Salle au trésor / Un objet »... et « Combat » tout seul.
2. Bac à sable (salle d'essai) : prendre Buddy, Kirin ou Blaster dans le menu des outils, puis ouvrir Pause >
   Améliorations : leurs textes tiennent en deux phrases.
3. Dans une maison de monstres (rare), l'annonce rouge dit seulement « MAISON DE MONSTRES ! ».
4. Le panneau du hub montre la mise à jour n° 49.

## Étape 260 : les bonus importants au-dessus du héros (11/12/2026)

**Ce qu'on a fait**
- Substitution, Plasma (charges puis état), Supersub, Surcharge et Fouet de l'Osa s'écrivent de nouveau au-dessus
  de la tête du héros, avec leurs cumuls (ex. « Plasma 3/5 »). Les autres restent en petits carrés.

**Notions apprises**
- **Une case à cocher dans une ressource** : `Statut.montre_sur_le_heros` (vrai/faux). Chaque fichier de statut dit
  lui-même s'il doit être écrit : pour en ajouter un, on coche la case dans l'Inspecteur, sans toucher au code.
- **Garder un script lisible** : l'outil `gdlint` limite un script à 20 fonctions publiques. On a remplacé
  `facteur_vitesse()` par `produit(&"facteur_vitesse")`, qui faisait déjà le même calcul.

**Comment tester (éditeur Godot)**
1. Salle d'essai : menu des outils, prendre le sort Surcharge, le lancer : « Surcharge » s'écrit au-dessus du héros.
2. Prendre la carte Blaster (Plasma) et étourdir des ennemis : « Plasma 1/5 », « 2/5 »... puis « État plasma ».
3. Arme de jet avec la spéciale Substitution : la lancer ; « Substitution » s'écrit au-dessus du héros.
4. Les autres bonus (ex. Célérité) restent seulement dans les petits carrés à côté de la barre de vie.
5. Le panneau du hub montre la mise à jour n° 50.

## Étape 261 : l'Écho des Ruines, plus fort et plus lisible (11/12/2026)

**Ce qu'on a fait**
- Ses dégâts sont doublés (réglage « Facteur dégâts » de sa scène : 2,4 au lieu de 1,2).
- Les Dalles levées : toute la ligne de cercles apparaît d'un coup, en orange, avec un bord lumineux ; chaque cercle
  se remplit ensuite à son tour, puis la dalle jaillit.
- Pendant qu'il prépare ses dalles ou son disque, un trait clignotant au sol montre la direction (de lui, et de
  chacune de ses statues).
- Le disque est plus gros, laisse une traînée et a une marque au sol sous lui (plus facile à suivre vu de haut).
- La silhouette de l'écho est plus visible, et un cercle grandit à ses pieds jusqu'au moment où l'écho rejoue.

**Notions apprises**
- **Un réglage hérité** : `facteur_degats` est défini dans `Ennemi` ; chaque scène d'ennemi peut le changer pour
  elle seule (comme M le Maudit à 2,4).
- **Une variable `static` partagée** (`DalleLevee._formes_bord`) : une seule forme d'anneau pour toutes les dalles de
  même taille, au lieu d'une par dalle (moins de travail pour le téléphone).
- **`look_at()` et l'échelle** : on tourne une bande vers le héros avec `look_at`, puis on l'allonge avec son échelle
  en Z (sa longueur).

**Comment tester (éditeur Godot)**
1. Salle d'essai : menu des outils, faire apparaître « L'Écho des Ruines ».
2. Pendant qu'il lève le bras : un trait orange clignote au sol vers le héros ; puis toute une ligne de cercles orange
   apparaît, qui se remplissent l'un après l'autre.
3. Son disque : plus gros, avec une traînée bleue et une tache bleue au sol sous lui.
4. Après chaque attaque, sa silhouette bleue reste sur place, avec un cercle qui grandit à ses pieds : quand il est
   plein, l'écho rejoue l'attaque.
5. Ses coups font 2 fois plus mal qu'avant. Le panneau du hub montre la mise à jour n° 51.

## Étape 262 : les objets aux couleurs de leur élément (11/12/2026)

**Ce qu'on a fait**
- 23 objets avaient une couleur à eux (rose, violet, gris...). Maintenant, chaque objet prend la couleur de son
  élément (sa « famille ») ; les objets sans élément ont le doré pâle de l'élément neutre.

**Notions apprises**
- **Une règle vérifiée par un petit programme** : un script Python a lu la famille de chaque objet, la couleur de cet
  élément, et corrigé les 23 fichiers qui ne suivaient pas la règle (plutôt que de les ouvrir un par un).

**Comment tester (éditeur Godot)**
1. Chez la Collectionneuse, onglet Objets : les cartes de chaque sous-onglet (Feu, Eau, Vent, Foudre, Neutre) ont
   toutes la même couleur.
2. En partie, un coffre au trésor : la couleur de la carte dit l'élément de l'objet.
3. Le panneau du hub montre la mise à jour n° 52.

## Étape 263 : un plus bel écran pour le trésor de Midas (11/12/2026)

**Ce qu'on a fait**
- Avant : une longue liste de boutons de texte. Maintenant : un écran à lui (`interface/liste_midas.gd`) avec les
  mêmes cartes que chez la Collectionneuse, rangées par élément sous un titre de la couleur de l'élément, et des
  pastilles en haut (« Tous », « 🔥 Feu 5 »...) pour n'afficher qu'un élément.
- On touche une carte pour la choisir, puis « Prendre » : en faisant défiler la liste du doigt, on ne prend plus
  un objet par erreur.

**Notions apprises**
- **Un écran construit en code** : `ListeMidas.new()` crée tout (fond, panneau, pastilles, liste qui défile,
  boutons) dans `_init()`, sans fichier de scène.
- **GridContainer** : range ses enfants en colonnes (`columns = 2` sur un grand écran, 1 sur un téléphone).
- **Un rappel qui reçoit un objet** : `montrer(..., rappel)` ; la liste appelle `rappel` avec l'objet pris, ou
  `null` pour « Plus tard ».

**Comment tester (éditeur Godot)**
1. Salle d'essai : poser un trésor de Midas (menu des outils) ou entrer dans un coffre-fort de Midas en partie.
2. Ouvrir le coffre (E ou B) : les objets sont des cartes groupées par élément ; toucher la pastille « 💧 Eau »
   ne montre que les objets d'eau.
3. Toucher une carte : cadre lumineux, le bouton devient « Prendre ... ». Le toucher : l'objet est à toi.
4. « Plus tard » (ou Échap) : la liste se ferme, le coffre reste fermé, on peut revenir.
5. Le panneau du hub montre la mise à jour n° 53.

## Étape 264 : Buddy plus solide, et des soins partagés (11/12/2026)

**Ce qu'on a fait**
- Le 3e niveau de Buddy (2e évolution : géant, aura, Écrasement) arrive au niveau neutre **28** au lieu de 21
  (un seul chiffre à changer dans `donnees/bonus/buddy.tres` : `paliers`).
- Ses PV : la part des PV max du héros grandit de **10 % à chaque niveau** (10 %, puis 20 % ou 35 % s'il a évolué,
  puis 30 % ou 45 %). Nouveau réglage `part_vie_en_plus_par_niveau` et petite fonction `part_de_vie()`.
- Nouvelle carte neutre **💚 Soins partagés** (il faut avoir Buddy) : à chaque soin du héros, Buddy reçoit 25 %
  de ce soin.

**Notions apprises**
- **Un crochet déjà prêt** : `Joueur.soigner()` appelle `quand_soigne()` sur chaque objet du joueur. La nouvelle
  carte n'a qu'à remplir ce crochet (3 lignes) : aucune autre partie du jeu n'a changé.
- **Prérequis dans les données** : `bonus_requis = buddy.tres` dans la fiche de la carte suffit pour qu'elle ne
  sorte qu'une fois Buddy pris.

**Comment tester (éditeur Godot)**
1. Salle d'essai : prendre la carte « Buddy ! » (menu des outils), puis « Soins partagés ».
2. Se faire un peu toucher, puis se soigner (orbe d'eau, Fouet de l'Osa...) : « +N PV » en vert au-dessus de Buddy.
3. Monter le niveau neutre à 14 : la barre de vie de Buddy est plus longue qu'avant (35 % de tes PV max s'il évolue).
4. Il ne devient géant qu'au niveau neutre 28.
5. Le panneau du hub montre la mise à jour n° 54.

## Étape 265 : Buddy en grenouille avec la tenue Ninja (11/12/2026)

**Ce qu'on a fait**
- 3 nouveaux modèles 3D : une grenouille **verte** toute simple, une **orange** avec un shuriken dans le dos, une
  **rouge** avec une écharpe bleue et 2 katanas croisés dans le dos (`modeles/creatures/grenouille_*.glb`).
- Avec la tenue 🌑 Ninja de l'ombre, Buddy prend la grenouille de son niveau : verte (niveau 1), orange (niveau
  neutre 14), rouge (niveau neutre 28). Elle remplace le modèle de son évolution ; ses pouvoirs ne changent pas.
- Correction (avant cette étape) : `trait` est un mot réservé de Godot 4.7 ; deux scripts l'utilisaient comme nom
  de variable (Écho des Ruines, liste de Midas) et ne se chargeaient plus. Renommés.

**Notions apprises**
- **Un modèle fait par un programme** : `outils/modeles/construire_grenouilles.py` reprend le squelette et les
  animations du chevalier, enlève ses formes, et pose à la place des formes simples (sphères étirées, tubes,
  disques). Chaque forme est « collée » à un os (la tête à l'os `head`, la main à `hand.l`...) : quand l'os bouge
  dans une animation, la forme suit. C'est le **skinning** (poids des os sur chaque point).
- **Une donnée dans la tenue** : la liste `modeles_buddy` de la fiche de la tenue Ninja suffit ; une autre tenue
  pourrait un jour changer Buddy autrement, sans toucher au code.
- **Le fichier `.import`** : Godot en crée un pour chaque modèle ; il est déjà écrit pour les grenouilles.

**Comment tester (éditeur Godot)**
1. Fermer Godot, faire le Pull, rouvrir Godot (nouvelles classes) : il importe les 3 grenouilles.
2. Au hub, chez Zango le Dozo, onglet Sapologie : choisir 🌑 Ninja de l'ombre.
3. Salle d'essai : se donner Buddy (menu des outils) : c'est une petite grenouille verte qui court et frappe.
4. Monter le niveau neutre à 14 (cartes neutres) : elle devient orange, avec un shuriken dans le dos ; choisir une
   évolution : elle reste orange (les pouvoirs de l'évolution marchent).
5. Monter le niveau neutre à 28 : grenouille rouge géante, écharpe bleue et 2 katanas, avec l'aura.
6. Reprendre une autre tenue : Buddy redevient le petit chevalier (à la partie suivante).
7. Le panneau du hub montre la mise à jour n° 55.

## Étape 266 : trois petits réglages (11/12/2026)

**Ce qu'on a fait**
- Les cartes Vigueur, Puissance, Agilité, Concentration et Peau dure ne disent plus « Cumulable : tu peux le reprendre
  autant de fois que tu veux » (textes plus courts).
- Buddy a 20 % de PV de base en plus : 96, 144 et 192 selon son niveau (au lieu de 80, 120 et 160).
- L'Écho des Ruines fait de nouveau 2 fois moins de dégâts (réglage « Facteur dégâts » de sa scène : 1,2).

**Notions apprises**
- **Des réglages dans les données** : aucun de ces changements ne touche au code ; seulement des nombres et des
  textes dans des fichiers `.tres` / `.tscn` (ce qu'on voit dans l'Inspecteur de Godot).

**Comment tester (éditeur Godot)**
1. En partie, choisir l'élément neutre ⭐ : la carte Vigueur s'arrête à « (et 15 PV soignés tout de suite) ».
2. Salle d'essai : se donner Buddy : sa barre affiche 96 PV de base (plus sa part de tes PV max).
3. Faire apparaître l'Écho des Ruines : ses coups font 2 fois moins mal qu'à la mise à jour n° 51.

## Étape 267 : Buddy arrive APRÈS le héros (11/12/2026)

**Le problème**
Buddy suit le héros, mais il ne fait pas partie de la salle (il est rangé sous le héros, en `top_level`). Au
changement de salle, l'ancienne salle disparaît et la nouvelle est construite au même endroit du monde 3D. Le héros
est posé tout de suite à l'entrée ; Buddy, lui, attendait 0,3 s à sa place d'avant… qui, dans la nouvelle salle,
tombe souvent près des portes. Quand l'écran se rallumait vite, on le voyait donc dans la salle avant le héros,
puis il sautait à côté de lui.

**Ce qu'on a fait**
- Nouveau petit script `acteurs/allies/arrivee_buddy.gd` (`ArriveeBuddy`) : dès que la salle change, Buddy est
  caché (`visible = false`, lui et tout ce qu'il porte) ;
- il attend tant que la partie dit `changement_en_cours` (fondu au noir, construction, préparation des dessins) ;
- puis il réapparaît à côté du héros, avec son cercle doré, au moment où l'écran se rallume.
- Revenu d'un K.O. pendant un changement de salle : il ne réapparaît plus deux fois.

**Notions apprises**
- **`visible` d'un nœud 3D** : le mettre à `false` cache aussi tous ses enfants (modèle, barre de vie, nom).
- **Lire une variable d'un autre script sans le connaître** : `partie.get(&"changement_en_cours")` demande la
  valeur par son nom (ici, la partie est trouvée par son groupe `partie`).

**Comment tester (éditeur Godot)**
1. Lancer une partie, prendre la carte Buddy (élément neutre ⭐, niveau 7).
2. Finir une salle et passer une porte en regardant bien l'écran qui se rallume.
3. Attendu : le héros est seul à l'entrée, puis Buddy apparaît à côté de lui (cercle doré). Il n'est plus jamais
   vu près des portes de la nouvelle salle.
4. Le panneau du hub montre la mise à jour n° 57.

## Étape 268 : la Dame aux Cierges sans chute d'images (11/12/2026)

**Le problème**
Pendant ce combat, le jeu ramait. Trois causes, trouvées en lisant le code :
1. **Trop de vraies lampes** : chaque cierge avait sa lampe (`OmniLight3D`), en plus des 4 torches du décor, du
   chandelier de la Dame et de sa flamme : jusqu'à 12 lampes. La carte graphique calcule, pour CHAQUE point du sol,
   l'effet de chaque lampe proche (8 au plus par objet) : c'est le plus cher.
2. **Des formes fabriquées à chaque flamme** : chaque flamme de la traînée (une tous les 1,1 m, une douzaine par
   seconde pendant la Danse) fabriquait 2 disques et une flaque tout neufs.
3. **Des matériaux retouchés à chaque image** : chaque flamme (une trentaine) et chaque cierge changeaient la
   transparence de leurs matériaux 60 fois par seconde, même quand rien ne changeait.

**Ce qu'on a fait**
- Seuls les **2 cierges allumés les plus proches du héros** gardent leur vraie lampe (choix refait 3 fois par
  seconde, la lampe s'allume et s'éteint en douceur). Les autres gardent leur cercle de lumière au sol.
- Les disques des frappes au sol (`FrappeAuSol`, utilisés par tous les boss qui frappent le sol) et les flaques de
  cire sont **partagés** : une seule forme par taille, pour toutes.
- Un matériau n'est plus retouché que s'il change vraiment (fondu de la fin, cierge qui s'allume ou s'éteint).
- La traînée de feu pose une flamme tous les **1,5 m** (au lieu de 1,1) : les flammes se touchent encore.

**Notions apprises**
- **Le coût d'une lampe** : une vraie lumière coûte pour tout ce qu'elle éclaire, à chaque image. Un cercle lumineux
  peint au sol (un matériau « unshaded », sans calcul de lumière) donne presque le même effet pour presque rien.
- **Partager une ressource** : une forme (`Mesh`) peut servir à des centaines de nœuds `MeshInstance3D` à la fois ; on
  la garde dans une variable `static` (une seule pour toute la classe), rangée dans un dictionnaire par taille.
- **Ne rien faire quand rien ne change** : tester avant d'écrire (`if reste < FONDU:`) évite du travail à chaque image.

**Comment tester (éditeur Godot)**
1. Salle d'essai (bac à sable) : menu des outils, faire apparaître **La Dame aux Cierges**.
2. Se promener entre les cierges : la lumière suit le héros (les 2 cierges les plus proches éclairent le héros et le
   sol autour ; les autres ont leur cercle au sol, toujours bien visible). Les Ténèbres marchent comme avant.
3. Attendre sa **Danse des flammes** : la traînée de feu est continue, et le jeu ne ralentit plus.
4. En haut de l'écran, la ligne des IPS (images par seconde) doit rester stable pendant tout le combat.
5. Le panneau du hub montre la mise à jour n° 58.

## Étape 269 : l'objet Talisman étoilé (11/12/2026)

**Ce qu'on a fait**
- Nouvel objet NEUTRE 🌟 **Talisman étoilé** (`donnees/objets/talisman_etoile.tres`) : tes coups font **+1 % de
  dégâts par niveau neutre** ⭐ (niveau 20 = +20 %).
- Son script `systemes/objets/objet_degats_niveau_neutre.gd` (`ObjetDegatsNiveauNeutre`) remplace le crochet
  `modifier_coup` : le joueur l'appelle pour CHAQUE coup (épée, sort, projectile), juste avant qu'il parte.
- Il est dans les trésors, les boutiques (Shopper, Doxe) et chez la Collectionneuse (35 Essence, dès le départ),
  et a son entrée dans le Lexique.

**Notions apprises**
- **Un crochet** (« hook ») : une fonction vide de la classe de base (`Objet.modifier_coup`) que chaque objet peut
  remplacer. Le joueur appelle la fonction de tous ses objets sans savoir ce qu'ils font.
- **Calculer au moment voulu** : le bonus n'est pas stocké, il est recalculé à chaque coup avec
  `Bonus.niveau_neutre(joueur)` : il suit donc tout seul les cartes neutres prises plus tard.

**Comment tester (éditeur Godot)**
1. Salle d'essai : menu des outils, prendre l'objet **Talisman étoilé**, puis quelques cartes neutres (Vigueur...).
2. Frapper le mannequin : sans carte neutre, les dégâts ne changent pas ; avec 10 cartes neutres, +10 %.
3. Hub : la Collectionneuse le propose (onglet Objets, Neutre) pour 35 Essence.
4. Le panneau du hub montre la mise à jour n° 59.

## Étape 270 : la carte Complicité (11/12/2026)

**Ce qu'on a fait**
- Nouvelle carte NEUTRE ⚔ **Complicité** (`donnees/bonus/complicite.tres`) : Buddy gagne **+0,5 % d'attaque par
  niveau neutre** ⭐ du héros. Elle n'est proposée qu'à partir du **niveau neutre 25**, et seulement si on a Buddy
  (deux prérequis écrits dans la fiche : `niveau_neutre_requis = 25`, `bonus_requis` = la carte Buddy).
- Son script `systemes/objets/amelioration_force_buddy.gd` (`AmeliorationForceBuddy`) a une fonction `static`
  `facteur(joueur)` ; Buddy la multiplie dans `facteur_degats()` (ses coups, ses sorts, ses pouvoirs).
- Entrée du Lexique ajoutée. (Une carte de montée de niveau ne passe pas par la Collectionneuse.)

**Notions apprises**
- **Les prérequis dans les données** : on ne code pas « niveau 25 » dans le script ; c'est un réglage de la fiche
  `.tres`, vérifié pour toutes les cartes par `Bonus.prerequis_remplis()`.
- **Un fichier presque plein** : `buddy.gd` est à 999 lignes (la limite est 1000). Au lieu d'ajouter une fonction, on
  a seulement allongé une ligne existante, et le calcul vit dans le script de la carte.

**Comment tester (éditeur Godot)**
1. Salle d'essai : menu des outils, prendre « Buddy ! », puis des cartes neutres jusqu'au niveau neutre 25.
2. Avant 25, la carte Complicité n'est jamais proposée ; à partir de 25, elle peut sortir (ou la prendre dans le menu).
3. Comparer les chiffres de dégâts de Buddy sur le mannequin avant/après : au niveau neutre 30, +15 %.
4. Le panneau du hub montre la mise à jour n° 60.

## Étape 271 : l'objet Sablier complice (11/12/2026)

**Ce qu'on a fait**
- Nouvel objet NEUTRE ⌛ **Sablier complice** (`donnees/objets/sablier_complice.tres`) : les bonus des **sorts
  neutres** (Fouet de l'Osa, sur toi et sur Buddy) et des **sorts de Buddy** durent **50 % plus longtemps**.
- Son script `systemes/objets/objet_duree_bonus_sorts.gd` (`ObjetDureeBonusSorts`) donne, avec une fonction `static`,
  le temps à ajouter ; le lanceur de sorts du joueur (`LanceurSort`) et les pouvoirs de Buddy (`PouvoirsBuddy`) le
  passent à `Statuts.appliquer(..., duree_en_plus)`, un réglage qui existait déjà.
- Trésors, boutiques, Collectionneuse (35 Essence, dès le départ), Lexique.

**Notions apprises**
- **Les paramètres par défaut** : `appliquer(statut, source, element = null, nombre_cumuls = 1, duree_en_plus = 0.0)`.
  Pour donner le 5e, il faut aussi écrire les 3e et 4e (`null, 1`), même s'ils gardent leur valeur habituelle.
- **Un sort « neutre »** : un sort sans élément (`element_du_sort()` renvoie `null`).

**Comment tester (éditeur Godot)**
1. Salle d'essai : choisir le sort **Fouet de l'Osa** chez le maître d'armes (ou dans le menu des outils).
2. Le lancer : le carré du bonus (à droite de ta barre de vie) dure 7 s.
3. Prendre l'objet **Sablier complice** dans le menu des outils, relancer le sort : 10,5 s, pour toi et pour Buddy.
4. Avec Buddy évolué en Agilité (il lance aussi le Fouet), son bonus dure aussi 50 % de plus.
5. Le panneau du hub montre la mise à jour n° 61.

## Étape 272 : le Voyageur D.D présenté comme le trésor de Midas (11/12/2026)

**Ce qu'on a fait**
- Le Voyageur D.D n'utilise plus une boîte de dialogue avec une longue liste de boutons : il ouvre une
  **ListeVoyageur** (`interface/liste_voyageur.gd`), la même présentation que le trésor de Midas : cartes rangées par
  élément, pastilles en haut pour filtrer, objets encore mystérieux à part, à la fin (« 🗝 Mystères »).
- Toucher une carte **retire** l'objet (cadre lumineux, « ✖ RETIRÉ ») ; la toucher encore le **remet**. Sous le
  titre : « Retirés : n / 5 ». Bouton « Terminé » (ou Échap) pour fermer.
- `ListeMidas` a reçu deux petits « crochets » (`_avant_dans_la_liste`, `_texte_du_sous_titre`) pour que
  `ListeVoyageur` puisse changer l'ordre et le texte sans recopier le reste.

**Notions apprises**
- **L'héritage pour réutiliser un écran** : `class_name ListeVoyageur extends ListeMidas`. La classe fille garde tout
  (panneau, pastilles, défilement) et ne **remplace** que quelques fonctions (`_creer_carte`, `_famille_de`...).
  Dans une fonction remplacée, `super(...)` appelle la version de la classe mère.
- **Un écran fait en code** : `ListeVoyageur.new()` puis `add_child()` : pas besoin de scène `.tscn`.

**Comment tester (éditeur Godot)**
1. Lancer le jeu (hub), aller voir le **Voyageur D.D** (sac à dos), appuyer sur E (ou B).
2. Une grande liste s'ouvre, comme celle du coffre de Midas : objets rangés par élément, pastilles en haut.
3. Toucher un objet : il passe en « ✖ RETIRÉ » avec un cadre lumineux, le compte devient « Retirés : 1 / 5 ».
4. Le toucher encore : il est remis. Au 6e objet : message « remets-en un d'abord ».
5. Un objet « 🗝 ??? » (exploit pas réussi) ne peut pas être retiré.
6. « Terminé » ferme la liste ; la sélection est gardée (rouvrir pour vérifier).
7. Le panneau du hub montre la mise à jour n° 62.

## Étape 273 : un jeu plus fluide (11/12/2026)

**Ce qu'on a fait**
- **Roue de la Loterie** : avant, chaque part, chaque séparation et chaque texte (avec son contour) était un objet
  dessiné à part (une cinquantaine de « dessins »). Maintenant la face de la roue est **une seule image**, peinte une
  fois au début (`FaceRoue`), et les 14 ampoules sont 2 groupes (`MultiMeshInstance3D`).
- **Retour de Buddy** : après un K.O., le jeu recréait tout son modèle 3D (chargement + copie des matériaux), d'où
  l'à-coup de 150 ms au « Buddy est de retour ! ». Maintenant il **relève le même modèle** (`ModeleAnime.ranimer`).
- **Épée de Damoclès** : chaque épée fabriquait 10 formes et 5 matériaux. Maintenant les formes sont faites **une
  seule fois** et partagées par toutes les épées (6 dessins au lieu de 10).
- **Beaucoup d'effets en même temps** : au plus **14 effets de sort** à l'écran ; au-delà, l'effet en plus n'est pas
  montré (les dégâts, eux, sont toujours faits). Le flash, l'onde et la lueur des effets partagent leurs formes.
- **Ombres** : les particules et les textes 3D ne font plus d'ombre ; au hub, les ombres s'arrêtent à 40 m
  (comme en partie).

**Notions apprises**
- **Un « dessin » (draw call)** : chaque objet visible demande au processeur graphique un travail à part. Sur
  téléphone, c'est souvent le nombre de dessins qui ralentit, plus que la taille des objets. Le compteur d'images
  affiche ce nombre (« dessins »).
- **Peindre une image une seule fois** : un `SubViewport` en mode `UPDATE_ONCE` dessine son contenu (ici avec
  `_draw()`, des polygones et du texte) puis garde le résultat comme une texture, qu'on colle sur un disque.
- **MultiMesh** : beaucoup de copies d'une même forme en un seul dessin.
- **`static var`** : une variable partagée par toutes les instances d'un script (les formes de l'épée).

**Comment tester (éditeur Godot)**
1. **Fermer Godot avant le Pull**, puis le rouvrir (nouvelle classe `FaceRoue`).
2. Afficher le compteur d'images (s'il n'est pas affiché : menu Pause > Options).
3. **Loterie** : en partie, aller jusqu'à la salle de la Loterie (dernière porte avant le boss) ; la roue doit
   montrer les mêmes parts, emojis et noms qu'avant, les ampoules clignoter, et la roue tourner. Comparer les
   « dessins » et les images par seconde avec la photo d'avant (23 images/s, 366 dessins).
4. **Buddy** : avec Buddy, le laisser tomber K.O. ; à son retour, il se relève sans figer le jeu.
5. **Damoclès** : prendre l'Épée de Damoclès (salle d'essai, menu des outils) : les épées tombent comme avant.
6. **Effets** : dans la salle d'essai, lancer beaucoup de sorts sur un groupe d'ennemis : le jeu doit moins ramer.
7. Le panneau du hub montre la mise à jour n° 63.

## Étape 274 : réglages (11/12/2026)

**Ce qu'on a fait**
- **Moins de salles** : le Glacier (monde 2) passe de 11 à **10 salles**, la Crypte (monde 3) de 11 à **9 salles**
  (`nombre_salles` dans `donnees/mondes/glacier.tres` et `crypte.tres`).
- **Substitution** : quand elle évite un coup, le héros **récupère 10 PV** (nouveau réglage « Soin Substitution »
  de l'attaque, dans `donnees/armes/jet/substitution.tres`).
- **Blaster** : le rayon fait les **mêmes dégâts** sur un boss que sur un autre ennemi (« Facteur Degats Boss » = 1).
  Un boss étourdi donne toujours 2 charges.
- **Buddy** : à son **dernier niveau** (niveau 3, niveau neutre 28), il gagne **90 %** des PV max du héros (45 %
  avant s'il avait évolué).

**Notions apprises**
- **Un réglage dans les données** : plutôt qu'écrire « 10 » dans le code, on ajoute une variable exportée
  (`soin_substitution`) à l'attaque. On peut ensuite la changer dans l'Inspecteur de Godot, sans toucher au code.
- **`maxf(a, b)`** : garde le plus grand des deux nombres (Buddy n'a jamais moins de 90 % à son dernier niveau).

**Comment tester (éditeur Godot)**
1. **Substitution** : chez le maître d'armes, arme de jet, spéciale « Substitution ». En partie (ou salle d'essai),
   perdre quelques PV, lancer la spéciale et se faire frapper : bûche, réapparition derrière l'ennemi et un
   chiffre vert **+10** (rien si la vie est pleine).
2. **Salles** : dans une partie, le Glacier affiche « Salle … / 10 » et la Crypte « … / 9 ».
3. **Blaster** : salle d'essai, menu des outils, prendre Blaster, étourdir des ennemis jusqu'à 5 charges, puis
   tirer le rayon sur un boss : 66,5 dégâts (avant : 89).
4. **Buddy** : salle d'essai, prendre Buddy et monter le niveau neutre à 28 : sa vie doit beaucoup grandir.
5. Le panneau du hub montre la mise à jour n° 64.

## Étape 275 : l'objet Os du compagnon (11/12/2026)

**Ce qu'on a fait**
- Nouvel objet NEUTRE 🦴 **Os du compagnon** (`donnees/objets/os_du_compagnon.tres`) : tes invocations (Buddy) ont
  **+20 %** de PV max, de dégâts, de vitesse de déplacement et de vitesse d'attaque.
- Son script `systemes/objets/objet_renfort_invocations.gd` (`ObjetRenfortInvocations`) donne le multiplicateur
  (× 1,2) avec une fonction `static`. Buddy le lit à travers ses réglages (`AmeliorationBuddy.renfort()`, `force()`,
  `vitesse()`), car son propre script est presque plein (près de 1 000 lignes).
- Trésors, boutiques, Collectionneuse (35 Essence, dès le départ), Lexique.

**Notions apprises**
- **Passer par un intermédiaire** : quand un fichier est trop long, on met le calcul ailleurs (ici dans les réglages
  de Buddy) et on ne change qu'un mot dans le fichier plein (`reglages.renfort(joueur)`).
- **Multiplier plutôt qu'additionner** : (PV de base + part du héros) × 1,2 : le bonus s'applique à tout le total.

**Comment tester (éditeur Godot)**
1. Salle d'essai : prendre **Buddy** dans le menu des outils, regarder sa barre de vie.
2. Prendre l'objet **Os du compagnon** : sa vie max grandit de 20 % (sa barre se remplit d'autant), il court et
   frappe un peu plus vite, et ses chiffres de dégâts sont 20 % plus grands.
3. Le panneau du hub montre la mise à jour n° 65.

## Étape 276 : la carte Épée de Damoclès 2 (11/12/2026)

**Ce qu'on a fait**
- Nouvelle carte NEUTRE ⚔ **Épée de Damoclès 2** (`donnees/bonus/epee_de_damocles_2.tres`, dans
  `donnees/bonus/catalogue.tres`) : les épées de Damoclès font **+1 % de dégâts par niveau neutre** ⭐.
- Elle n'est proposée qu'avec la carte **Épée de Damoclès** ET le **niveau neutre 20** (les « prérequis » de la fiche :
  `bonus_requis` et `niveau_neutre_requis`).
- Son script `AmeliorationForceDamocles` donne le multiplicateur ; l'épée le lit au moment où elle apparaît
  (`EpeeDamocles.suspendre`). Comme les épées de Buddy (évolution Puissance) passent par là aussi, elles en profitent.

**Notions apprises**
- **Les prérequis d'une carte** : rien à coder, ce sont des réglages de la fiche (la carte demandée, le niveau neutre).
  Le jeu les vérifie avant de la proposer et les écrit sur la carte (« ✨ Débloqué par »).
- **Un seul endroit pour un calcul** : comme toutes les épées naissent dans `suspendre()`, un seul changement suffit
  pour celles du héros et celles de Buddy.

**Comment tester (éditeur Godot)**
1. Salle d'essai, menu des outils : prendre **Épée de Damoclès** puis **Épée de Damoclès 2**.
2. Frapper 3 fois un mannequin : l'épée tombe et fait 100 dégâts + 1 % par niveau neutre (ex. niveau neutre 10 :
   110). Prendre des cartes neutres pour monter le niveau : les épées suivantes frappent plus fort.
3. En partie, la carte n'apparaît qu'au niveau neutre 20 avec l'Épée de Damoclès.
4. Le panneau du hub montre la mise à jour n° 66.

## Étape 277 : la carte Buddy Puissance 2 (11/12/2026)

**Ce qu'on a fait**
- Nouvelle carte NEUTRE 🪓 **Buddy Puissance 2** (`donnees/bonus/buddy_puissance_2.tres`) : proposée au **niveau
  neutre 28** (le dernier niveau de Buddy), seulement si Buddy a évolué en **Puissance**.
- Buddy fait **2 fois plus de dégâts** : ses coups, son tournoiement et ses épées de Damoclès. (Les cartes Complicité
  et l'objet Os du compagnon renforcent maintenant aussi son tournoiement et ses épées.)
- **La Ruée** (`acteurs/allies/ruee_buddy.gd`, `RueeBuddy`) : toutes les 20 s, quand un ennemi est à moins de 5 m,
  Buddy crie « Ruée ! » et fonce tout droit sur 5 m en 0,3 s. Il **traverse** les ennemis (on retire un moment les
  collisions entre eux) et inflige **400 dégâts** à chacun quand il passe. Il s'arrête avant un mur.

**Notions apprises**
- **Un rayon (raycast)** : `intersect_ray` demande au moteur physique « qu'est-ce qui est touché entre ces deux
  points ? ». On s'en sert pour arrêter la ruée avant un mur.
- **Les exceptions de collision** : `add_collision_exception_with(ennemi)` laisse deux corps se traverser, puis
  `remove_collision_exception_with` les rend solides à nouveau.
- **Le produit scalaire** (`dot`) : il dit « de combien un point est devant moi » le long d'une direction. On l'utilise
  pour savoir si un ennemi est dans le couloir de la ruée, et s'il est déjà dépassé.
- **`RefCounted`** : un petit objet en mémoire, sans nœud dans la scène, gardé par `PouvoirsBuddy`.

**Comment tester (éditeur Godot)**
1. **Fermer Godot avant le Pull**, puis le rouvrir (nouvelles classes).
2. Salle d'essai, menu des outils : prendre **Buddy !**, puis **Buddy Puissance**, puis **Buddy Puissance 2**
   (monter le niveau neutre à 28 avec des cartes neutres pour voir son 3e coup).
3. Faire apparaître des ennemis : quand l'un d'eux est près de Buddy, il crie « Ruée ! », fonce et traverse ceux qui
   sont devant lui (chiffres de 400). Pas d'autre ruée pendant 20 s.
4. Près d'un mur : il s'arrête avant le mur, sans le traverser.
5. Les chiffres de ses coups et de son tournoiement sont 2 fois plus grands qu'avant la carte.
6. Le panneau du hub montre la mise à jour n° 67.

## Étape 327 : les premiers modèles faits avec Blender

**Ce qu'on a fait**
- Blender (logiciel libre de modélisation 3D) est installé sur le PC. On a d'abord fait des **images d'aperçu** de
  plusieurs idées, puis Nicolas a choisi (version A pour les orbes, les gouttes et les fantômes).
- Le script `outils/modeles/construire_effets.py` fabrique dans Blender les formes du jeu et les écrit en `.obj`
  dans `modeles/effets/` (des formes seules, sans couleurs : le jeu leur met ses matériaux).
- **Boule de feu** : une comète de feu (tête ronde et flammes qui ondulent derrière), et une **explosion** en gerbe
  de feu qui gonfle puis se résorbe (`BouleExplosion`). Les deux utilisent le shader `systemes/visuel/feu.gdshader`.
- **Torrent** : une goutte d'eau (avant rond, pointe fine) avec un reflet. **Orbe d'eau** : une bulle avec un
  tourbillon qui tourne dedans, un reflet et trois gouttelettes autour (`TourneSurPlace`).
- **Nuage de Kirin** : bleu-gris clair, deux cornes d'éclair bleu, et même ses petits éclairs sont bleus.
- **Élémentaires** : un corps de roche qui flotte, une queue d'énergie, un cœur et des yeux lumineux, une chevelure
  de flammes (feu) ou d'éclairs (foudre), et deux poings qui reculent puis frappent quand il attaque.
- **Spectre** : une robe à capuche avec de longs bras griffus, un visage sombre aux yeux lumineux, une chaîne brisée.
- **Arbre de compétence** dans le hub (à l'est, entre Zango et le mannequin) : décor pour l'instant.

**Notions apprises**
- **Un shader** : un petit programme exécuté par la carte graphique pour chaque point d'une forme. Le nôtre colore le
  feu selon l'angle avec la caméra (centre tourné vers nous = jaune presque blanc, bords = rouge) et fait bouger les
  sommets avec le temps (`TIME`) : les flammes dansent sans aucune animation à faire à la main.
- **Le format `.obj`** : un fichier texte qui décrit une forme (des points et des triangles). Godot l'importe
  directement comme une forme (`Mesh`) qu'on donne à un `MeshInstance3D`.
- **Lisser une forme** : la « subdivision » coupe chaque face en plus petites pour arrondir, et l'« ombrage doux »
  cache les arêtes. Attention : sur un cône, la subdivision écrase la pointe.
- **Animer en code sans squelette** : les poings de l'élémentaire suivent son état (préparation, coup) en glissant vers
  une place voulue (`lerp`), comme une petite marionnette.

**Comment tester (éditeur Godot)**
1. **Fermer Godot avant le Pull**, puis le rouvrir (nouvelles classes et nouveaux fichiers à importer).
2. Hub : l'arbre de compétence est à droite, entre Zango et le mannequin ; ses orbes flottent doucement.
3. Salle d'essai, menu des outils : prendre le sort **Boule de feu**, la lancer : une comète de feu qui explose en gerbe.
   Le **Torrent** lance des gouttes. Une carte qui donne des orbes d'eau : bulles avec tourbillon. La carte **Kirin**
   (Aquafulgur) : nuage clair à cornes, foudre bleue.
4. Faire apparaître un **élémentaire de feu** et **de foudre** : il flotte, ses poings frappent ; un **Spectre** :
   robe à capuche.
5. Le panneau du hub montre la mise à jour n° 75.

## Étape 328 : des coups secrets, et un Spectre qui attaque vraiment

**Ce qu'on a fait**
- Chez le **maître d'armes**, un coup pas encore débloqué ne montre plus son nom : sa carte dit « VERROUILLÉ — ??? »
  et à combien d'utilisations il arrive (l'en-tête aussi : « Prochain coup : ???, à 300 utilisations »). On sait qu'il
  existe, mais c'est une surprise (constante `COUP_SECRET` de `interface/menu_armes.gd`).
- Le **Spectre** a son script (`acteurs/ennemis/spectre.gd`, `Spectre extends Ennemi`) : il flotte en ondulant, se
  **cabre** quand il prépare son coup (il monte et se penche en arrière) et **plonge** en avant quand il frappe.
  Les élémentaires frappaient déjà avec leurs poings (étape 327).

**Notions apprises**
- **Animer selon l'état** : chaque image, on calcule la « pose voulue » d'après l'état de l'ennemi (poursuite,
  préparation, coup) et le corps la rejoint en douceur (`lerp`). Pas besoin de squelette ni de fichier d'animation.
- **`rotation.x`** : tourner autour de l'axe X penche le corps en avant ou en arrière.

**Comment tester (éditeur Godot)**
1. **Fermer Godot avant le Pull**, puis le rouvrir (nouvelle classe `Spectre`).
2. Maître d'armes : les coups verrouillés affichent « ??? » (plus leur nom).
3. Salle d'essai : faire apparaître un Spectre et le laisser attaquer : il se cabre puis plonge.
4. Le panneau du hub montre la mise à jour n° 76.

