# course_bras_en_arriere.gd
# Une course « buste penché en avant, bras tendus vers l'arrière » (tenue Ninja de l'ombre,
# étape 249, demande du 10/12/2026).
# L'animation de course du modèle joue normalement ; ce « modificateur de squelette » passe
# juste après elle, à chaque image, et change la pose de quelques os : le buste se penche,
# puis chaque bras (épaule, puis coude) est tourné pour pointer vers l'arrière.
# ModeleAnime le crée (fiche : course_bras_en_arriere) et règle sa force avec suivre() :
# 1 pendant la course, 0 sinon, avec un court fondu (pas de saut de pose).
class_name CourseBrasEnArriere
extends SkeletonModifier3D

## Les os du buste, penchés chacun d'une part de l'angle (squelette KayKit).
const OS_BUSTE: Array[String] = ["spine", "chest"]
## Chaque bras : épaule, coude, poignet (le poignet sert à savoir où pointe l'avant-bras).
const BRAS_GAUCHE: Array[String] = ["upperarm.l", "lowerarm.l", "wrist.l"]
const BRAS_DROIT: Array[String] = ["upperarm.r", "lowerarm.r", "wrist.r"]
## Le buste se penche en avant de cet angle en tout (0,5 radian = environ 29°).
const PENCHE: float = 0.5
## Où pointent les bras, dans le repère du modèle (il regarde vers +Z, sa gauche est +X) :
## surtout vers l'arrière, un peu vers le bas et un peu écartés du corps.
const ARRIERE: float = 1.0
const BAS: float = 0.35
const ECART: float = 0.25
## La vitesse du fondu (8 = un huitième de seconde pour passer de 0 à 1).
const VITESSE_FONDU: float = 8.0

# Le modèle (le fichier .glb posé dans le jeu) : son repère dit où sont l'avant et le haut.
var modele: Node3D = null
var os_buste: Array[int] = []
var bras: Array[PackedInt32Array] = []
# Le côté de chaque bras : 1 = la gauche du modèle (+X), -1 = sa droite.
var cotes: PackedFloat32Array = []


# Crée le modificateur sous le squelette du modèle ; null s'il n'a pas les os attendus.
static func creer(instance: Node3D) -> CourseBrasEnArriere:
	var squelettes := instance.find_children("*", "Skeleton3D", true, false)
	if squelettes.is_empty():
		return null
	var squelette := squelettes[0] as Skeleton3D
	var modificateur := CourseBrasEnArriere.new()
	modificateur.modele = instance
	for nom in OS_BUSTE:
		var index := squelette.find_bone(nom)
		if index >= 0:
			modificateur.os_buste.append(index)
	for noms in [BRAS_GAUCHE, BRAS_DROIT]:
		var indices := PackedInt32Array()
		for nom: String in noms:
			indices.append(squelette.find_bone(nom))
		if not indices.has(-1):
			modificateur.bras.append(indices)
			modificateur.cotes.append(1.0 if noms == BRAS_GAUCHE else -1.0)
	if modificateur.bras.is_empty():
		modificateur.free()
		return null
	modificateur.influence = 0.0
	modificateur.active = false
	squelette.add_child(modificateur)
	return modificateur


# Appelé à chaque image par ModeleAnime : « en_course » = l'animation de course joue.
func suivre(delta: float, en_course: bool) -> void:
	influence = move_toward(influence, 1.0 if en_course else 0.0, delta * VITESSE_FONDU)
	# Sans effet, il ne calcule rien (on ne change « active » que s'il le faut).
	var utile := influence > 0.0
	if active != utile:
		active = utile


# Le travail du modificateur, juste après l'animation (Godot l'appelle tout seul).
func _process_modification_with_delta(_delta: float) -> void:
	var squelette := get_skeleton()
	if squelette == null or modele == null:
		return
	# Le passage du repère du modèle à celui du squelette (souvent le même).
	var vers_squelette := squelette.global_basis.orthonormalized().inverse() \
		* modele.global_basis.orthonormalized()
	# 1. Le buste se penche : rotation autour de l'axe gauche-droite, la tête vers l'avant.
	var axe := (vers_squelette * Vector3.RIGHT).normalized()
	for index in os_buste:
		_tourner(squelette, index, Basis(axe, PENCHE / os_buste.size()))
	# 2. Les bras, tendus vers l'arrière (l'épaule d'abord, puis le coude, bien droit).
	for numero in bras.size():
		var indices := bras[numero]
		var vers := Vector3(ECART * cotes[numero], -BAS, -ARRIERE)
		var direction := (vers_squelette * vers).normalized()
		_pointer(squelette, indices[0], indices[1], direction)
		_pointer(squelette, indices[1], indices[2], direction)


# Tourne cet os (dans le repère du squelette), en gardant ses enfants attachés.
func _tourner(squelette: Skeleton3D, index: int, tour: Basis) -> void:
	var globale := squelette.get_bone_global_pose(index).basis.orthonormalized()
	_poser(squelette, index, tour * globale)


# Tourne cet os pour que son segment (de lui jusqu'à l'os « enfant ») pointe dans « direction ».
func _pointer(squelette: Skeleton3D, index: int, enfant: int, direction: Vector3) -> void:
	var pose := squelette.get_bone_global_pose(index)
	var segment := squelette.get_bone_global_pose(enfant).origin - pose.origin
	if segment.length_squared() < 0.000001:
		return
	# Quaternion(de, vers) : le plus petit tour qui amène une direction sur l'autre.
	var tour := Basis(Quaternion(segment.normalized(), direction))
	_poser(squelette, index, tour * pose.basis.orthonormalized())


# Donne à cet os cette orientation (repère du squelette) : on la ramène dans le repère de son
# parent, car un os est toujours posé par rapport à son parent.
func _poser(squelette: Skeleton3D, index: int, globale: Basis) -> void:
	var parent := squelette.get_bone_parent(index)
	var base_parent := Basis()
	if parent >= 0:
		base_parent = squelette.get_bone_global_pose(parent).basis.orthonormalized()
	var locale := base_parent.inverse() * globale
	squelette.set_bone_pose_rotation(index, locale.get_rotation_quaternion())
