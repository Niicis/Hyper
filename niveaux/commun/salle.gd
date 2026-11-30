# salle.gd
# Le script commun à tous les plans de salle (niveaux/salles/).
# Un plan de salle ne contient que le décor et des repères :
# - PointDepart : où le joueur arrive ;
# - PointsApparition : où les ennemis apparaissent ;
# - PointsPortes : où s'ouvrent les portes vers la salle suivante.
# C'est la partie qui lui donne son « type » (combat, fontaine...) avant de
# la placer dans le jeu. Les ennemis arrivent par vagues ; après la dernière,
# la salle prévient la partie (signal « terminee »).
class_name Salle
extends Node3D

signal vague_lancee(numero: int, total: int)
signal terminee

## Où le joueur arrive dans la salle.
@export var point_depart: Marker3D
## Le nœud dont les enfants (des Marker3D) indiquent où les ennemis apparaissent.
@export var points_apparition: Node3D
## Le nœud dont les enfants (des Marker3D) indiquent où placer les portes.
@export var points_portes: Node3D

# Le type de la salle, donné par la partie avant qu'elle soit ajoutée au jeu.
var type: TypeSalle = null
# Les points de vie des ennemis sont multipliés par ce nombre (réglé par la partie, selon le monde).
var multiplicateur_vie: float = 1.0
var vagues_lancees: int = 0
var est_terminee: bool = false


# « _delta » commence par « _ » : c'est la convention pour dire
# qu'on reçoit cette valeur mais qu'on ne s'en sert pas.
func _physics_process(_delta: float) -> void:
	if est_terminee or type == null:
		return
	# Il reste des ennemis : la vague en cours n'est pas finie.
	if not get_tree().get_nodes_in_group(&"ennemis").is_empty():
		return
	if vagues_lancees < type.vagues.size():
		_lancer_vague()
	else:
		est_terminee = true
		terminee.emit()


# Les positions des portes (dans l'ordre des repères).
func positions_portes() -> Array[Vector3]:
	var positions: Array[Vector3] = []
	if points_portes != null:
		for repere in points_portes.get_children():
			positions.append((repere as Node3D).global_position)
	return positions


func _lancer_vague() -> void:
	var nombre := type.vagues[vagues_lancees]
	vagues_lancees += 1
	vague_lancee.emit(vagues_lancees, type.vagues.size())
	if type.ennemis.is_empty() or points_apparition == null:
		push_warning("Salle : il manque les ennemis (type de salle) ou les points d'apparition.")
		return
	# On mélange les points d'apparition pour varier d'une vague à l'autre.
	var points := points_apparition.get_children()
	points.shuffle()
	for i in nombre:
		var point := points[i % points.size()] as Node3D
		# On tire un ennemi au hasard dans la liste, puis
		# instantiate() fabrique un nouvel exemplaire de sa scène.
		var scene: PackedScene = type.ennemis.pick_random()
		var ennemi := scene.instantiate() as Ennemi
		ennemi.experience_donnee *= type.multiplicateur_experience
		# Plus de points de vie dans les mondes suivants ; un boss garde les siens, mais
		# renforce les créatures qu'il invoque.
		if ennemi is Boss:
			(ennemi as Boss).multiplicateur_vie_invocations = multiplicateur_vie
		else:
			ennemi.renforcer_vie(multiplicateur_vie)
		add_child(ennemi)
		# Si plusieurs ennemis partagent un point, on les décale un peu.
		var decalage := Vector3.ZERO
		if i >= points.size():
			decalage = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
		ennemi.global_position = point.global_position + decalage
