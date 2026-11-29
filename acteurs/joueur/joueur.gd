# joueur.gd
# Le personnage contrôlé par le joueur : il se déplace, se tourne dans la
# direction où il marche (c'est là qu'il attaque) et encaisse les coups.
# Les attaques elles-mêmes sont gérées par son nœud enfant « Combat ».

# class_name donne un nom à ce type de nœud : les autres scripts peuvent
# écrire « Joueur » pour parler de lui.
class_name Joueur
# CharacterBody3D : un corps physique pensé pour les personnages.
# Il ne tombe pas et ne rebondit pas tout seul : c'est notre code qui
# décide de sa vitesse, et Godot gère les collisions (murs, obstacles).
extends CharacterBody3D

# Vitesse à laquelle le recul (après un coup reçu) s'arrête.
const FREINAGE_RECUL: float = 25.0
const COULEUR_BLESSE: Color = Color(1.0, 0.35, 0.35)

## Vitesse de déplacement, en mètres par seconde.
@export var vitesse: float = 6.0
## Rapidité avec laquelle le personnage se tourne (essaie 3 puis 30 pour comparer).
@export var vitesse_rotation: float = 12.0
@export var couleur: Color = Color(0.2, 0.45, 0.9)

# Ces trois variables sont réglées par le combat pendant les attaques :
# 1 = vitesse normale, 0 = immobile.
var facteur_vitesse: float = 1.0
# Faux pendant qu'un coup frappe : on garde la même direction.
var peut_tourner: bool = true
# Vitesse imposée par une attaque (par exemple l'estoc, qui fait bondir en avant).
var elan: Vector3 = Vector3.ZERO

# Vitesse due à un coup reçu ; elle diminue toute seule.
var recul: Vector3 = Vector3.ZERO
var temps_flash: float = 0.0
var materiau := StandardMaterial3D.new()

@onready var points_de_vie: PointsDeVie = $PointsDeVie
@onready var corps: MeshInstance3D = $Corps


func _ready() -> void:
	# Un matériau rien qu'à nous, pour pouvoir changer de couleur quand on est touché.
	corps.material_override = materiau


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

	# 3. Vitesse horizontale = notre marche + l'élan d'une attaque + le recul d'un coup reçu.
	velocity.x = direction.x * vitesse * facteur_vitesse + elan.x + recul.x
	velocity.z = direction.z * vitesse * facteur_vitesse + elan.z + recul.z
	# move_toward() rapproche le recul de zéro : il s'éteint en douceur.
	recul = recul.move_toward(Vector3.ZERO, FREINAGE_RECUL * delta)

	# 4. Gravité : si on n'est pas au sol, on accélère vers le bas.
	# get_gravity() donne la gravité du monde (9,8 m/s² vers le bas).
	if not is_on_floor():
		velocity += get_gravity() * delta

	# 5. Se tourner vers la direction de marche (seulement si on bouge,
	# sinon le personnage garde sa dernière orientation).
	if direction.length() > 0.1 and peut_tourner:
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

	# 7. Couleur : rouge un court instant après avoir été touché.
	temps_flash = maxf(temps_flash - delta, 0.0)
	materiau.albedo_color = COULEUR_BLESSE if temps_flash > 0.0 else couleur


# Direction dans laquelle le personnage regarde (c'est là qu'il attaque).
func direction_regard() -> Vector3:
	return -global_transform.basis.z


# Appelée par une attaque ennemie qui nous touche.
func recevoir_coup(coup: Coup) -> void:
	points_de_vie.subir_degats(coup.degats)
	ChiffreDegats.afficher(self, coup.degats, COULEUR_BLESSE)
	temps_flash = 0.15
	var sens := Vector3(coup.direction.x, 0.0, coup.direction.z).normalized()
	recul = sens * coup.recul
