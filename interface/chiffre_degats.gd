# chiffre_degats.gd
# Un chiffre qui s'envole au-dessus d'un personnage touché, puis s'efface.
# Label3D : un texte placé dans le monde 3D.
class_name ChiffreDegats
extends Label3D

const DUREE: float = 0.8
# Taille du texte : normale jusqu'à DEGATS_NORMAUX, puis de plus en plus grande, jusqu'à
# TAILLE_MAX fois plus grande pour DEGATS_ENORMES ou plus (les gros coups se voient).
const TAILLE_POLICE: int = 48
const DEGATS_NORMAUX: float = 20.0
const DEGATS_ENORMES: float = 150.0
const TAILLE_MAX: float = 2.2
## Taille de police VRAIMENT utilisée (une seule) : la taille voulue se fait en agrandissant le
## dessin (pixel_size). Godot garde en mémoire les lettres de chaque taille de police utilisée,
## pour toujours : avec une taille par montant de dégâts, la mémoire montait sans fin pendant
## les combats, et l'iPhone rechargeait la page vers le 3e monde (étape 325).
const POLICE_UNIQUE: int = 64
const TAILLE_POINT: float = 0.01

## Au plus ce nombre de chiffres à la fois (étape 249 : dans une salle pleine, avec les
## brûlures et les coups multiples, des dizaines de textes 3D ralentissaient le jeu) : au-delà,
## le plus ancien s'efface tout de suite.
const NOMBRE_MAX: int = 24

# Les chiffres affichés en ce moment, du plus ancien au plus récent. (Array[Node] et pas
# Array[ChiffreDegats] : jamais de liste de son propre type dans un script, voir CLAUDE.md.)
static var en_vol: Array[Node] = []

var taille_police: int = TAILLE_POLICE


# « static » : on appelle cette fonction sur la classe elle-même, sans avoir
# besoin d'un chiffre déjà existant : ChiffreDegats.afficher(ennemi, 10, Color.WHITE)
# Plus le montant est gros, plus le chiffre est grand (dégâts faits ou reçus).
static func afficher(cible: Node3D, montant: float, couleur: Color) -> void:
	var avancement := clampf((montant - DEGATS_NORMAUX) / (DEGATS_ENORMES - DEGATS_NORMAUX), 0.0, 1.0)
	var taille := roundi(TAILLE_POLICE * lerpf(1.0, TAILLE_MAX, avancement))
	afficher_texte(cible, str(roundi(montant)), couleur, taille)


# Même chose avec un texte quelconque (par exemple « Immunisé »).
static func afficher_texte(
	cible: Node3D, texte: String, couleur: Color, taille: int = TAILLE_POLICE
) -> void:
	while en_vol.size() >= NOMBRE_MAX:
		var ancien: Node = en_vol.pop_front()
		if is_instance_valid(ancien):
			ancien.queue_free()
	var chiffre := ChiffreDegats.new()
	en_vol.append(chiffre)
	chiffre.taille_police = taille
	chiffre.text = texte
	chiffre.modulate = couleur
	# top_level : le chiffre ne suit pas les mouvements de son parent.
	chiffre.top_level = true
	# On l'ajoute à la salle (et pas à la cible, qui peut disparaître).
	var salle: Node = cible.get_tree().current_scene
	if salle == null:
		salle = cible.get_parent()
	salle.add_child(chiffre)
	chiffre.global_position = cible.global_position + Vector3(randf_range(-0.3, 0.3), 2.2, 0.0)
	chiffre.animer()


func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED  # toujours tourné vers la caméra
	no_depth_test = true  # visible même derrière un mur
	font_size = POLICE_UNIQUE
	outline_size = roundi(10.0 * POLICE_UNIQUE / TAILLE_POLICE)
	# La taille à l'écran = font_size × pixel_size : même résultat qu'avant, police unique.
	pixel_size = TAILLE_POINT * taille_police / POLICE_UNIQUE
	# Il est animé hors du rythme de la physique : on ne le lisse pas.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _exit_tree() -> void:
	en_vol.erase(self)


func animer() -> void:
	# Un « tween » fait varier une propriété en douceur pendant un temps donné.
	# set_parallel(true) : les animations suivantes se jouent en même temps.
	var animation := create_tween().set_parallel(true)
	animation.tween_property(self, "position:y", position.y + 1.0, DUREE)
	animation.tween_property(self, "modulate:a", 0.0, DUREE * 0.6).set_delay(DUREE * 0.4)
	animation.tween_property(self, "outline_modulate:a", 0.0, DUREE * 0.6).set_delay(DUREE * 0.4)
	# chain() : attendre la fin des animations, puis supprimer le chiffre.
	animation.chain().tween_callback(queue_free)
