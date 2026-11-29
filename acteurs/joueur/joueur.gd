# joueur.gd
# Le personnage contrôlé par le joueur : il se déplace et se tourne
# dans la direction où il marche (c'est aussi là qu'il attaquera).

# CharacterBody3D : un corps physique pensé pour les personnages.
# Il ne tombe pas et ne rebondit pas tout seul : c'est notre code qui
# décide de sa vitesse, et Godot gère les collisions (murs, obstacles).
extends CharacterBody3D

# Vitesse de déplacement, en mètres par seconde.
@export var vitesse: float = 6.0

# Rapidité avec laquelle le personnage se tourne vers sa direction de marche.
# Plus c'est grand, plus il pivote vite (essaie 3 puis 30 pour comparer).
@export var vitesse_rotation: float = 12.0


# _physics_process() est appelée à chaque « pas » du moteur physique
# (60 fois par seconde, très régulièrement). On y met tout ce qui touche
# aux mouvements et aux collisions.
func _physics_process(delta: float) -> void:
	# 1. Lire les commandes.
	# Input.get_vector() combine 4 actions (définies dans Projet >
	# Paramètres du projet, onglet « Input Map ») en une seule flèche 2D :
	# x va de -1 (gauche) à 1 (droite), y de -1 (haut) à 1 (bas).
	# Ça marche pareil au clavier et au stick de la manette.
	var entree: Vector2 = Input.get_vector(
		"deplacement_gauche", "deplacement_droite", "deplacement_haut", "deplacement_bas"
	)

	# 2. Passer de 2D (l'écran) à 3D (le monde).
	# La caméra ne tourne jamais, donc :
	# droite de l'écran = axe X du monde, haut de l'écran = axe -Z du monde.
	var direction := Vector3(entree.x, 0.0, entree.y)

	# 3. Vitesse horizontale : direction × vitesse.
	velocity.x = direction.x * vitesse
	velocity.z = direction.z * vitesse

	# 4. Gravité : si on n'est pas au sol, on accélère vers le bas.
	# get_gravity() donne la gravité du monde (9,8 m/s² vers le bas).
	if not is_on_floor():
		velocity += get_gravity() * delta

	# 5. Se tourner vers la direction de marche (seulement si on bouge,
	# sinon le personnage garde sa dernière orientation).
	if direction.length() > 0.1:
		# Dans Godot, l'« avant » d'un objet est son axe -Z.
		# atan2() calcule l'angle qui fait pointer l'avant vers « direction ».
		var angle_cible: float = atan2(-direction.x, -direction.z)
		# lerp_angle() rapproche doucement l'angle actuel de l'angle voulu,
		# par le plus court chemin : le personnage pivote au lieu de sauter.
		var poids: float = clampf(vitesse_rotation * delta, 0.0, 1.0)
		rotation.y = lerp_angle(rotation.y, angle_cible, poids)

	# 6. Appliquer le mouvement. move_and_slide() déplace le corps selon
	# « velocity » et le fait glisser le long des murs au lieu de s'y bloquer.
	move_and_slide()


# Direction dans laquelle le personnage regarde (servira pour viser à l'étape 3).
func direction_regard() -> Vector3:
	return -global_transform.basis.z
