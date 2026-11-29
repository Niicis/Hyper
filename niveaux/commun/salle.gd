# salle.gd
# Le script d'une salle du donjon. Les ennemis arrivent par vagues :
# quand une vague est vaincue, la suivante apparaît. Après la dernière,
# la salle est terminée et le portail de sortie s'allume.
extends Node3D

## La scène de l'ennemi à faire apparaître.
@export var scene_ennemi: PackedScene
## Nombre d'ennemis de chaque vague (une case = une vague).
@export var vagues: Array[int] = [2, 3, 4]
## Le nœud dont les enfants (des Marker3D) indiquent où les ennemis apparaissent.
@export var points_apparition: Node3D
## Le nœud dans lequel on range les ennemis créés.
@export var conteneur_ennemis: Node3D
## Le portail qui s'allume quand la salle est terminée.
@export var portail_sortie: Portail
## Le texte affiché en haut de l'écran.
@export var message: Label

# Nombre de vagues déjà lancées.
var vagues_lancees: int = 0
var terminee: bool = false


# « _delta » commence par « _ » : c'est la convention pour dire
# qu'on reçoit cette valeur mais qu'on ne s'en sert pas.
func _physics_process(_delta: float) -> void:
	if terminee:
		return
	# Il reste des ennemis : la vague en cours n'est pas finie.
	if not get_tree().get_nodes_in_group(&"ennemis").is_empty():
		return
	if vagues_lancees < vagues.size():
		_lancer_vague()
	else:
		_terminer()


func _lancer_vague() -> void:
	var nombre := vagues[vagues_lancees]
	vagues_lancees += 1
	_afficher("Vague %d / %d" % [vagues_lancees, vagues.size()])
	if scene_ennemi == null or points_apparition == null or conteneur_ennemis == null:
		push_warning("Salle : réglages incomplets dans l'Inspecteur (ennemi, points, conteneur).")
		return
	# On mélange les points d'apparition pour varier d'une vague à l'autre.
	var points := points_apparition.get_children()
	points.shuffle()
	for i in nombre:
		var point := points[i % points.size()] as Node3D
		# instantiate() fabrique un nouvel exemplaire de la scène.
		var ennemi := scene_ennemi.instantiate() as Node3D
		conteneur_ennemis.add_child(ennemi)
		# Si plusieurs ennemis partagent un point, on les décale un peu.
		var decalage := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
		if i < points.size():
			decalage = Vector3.ZERO
		ennemi.global_position = point.global_position + decalage


func _terminer() -> void:
	terminee = true
	if portail_sortie != null:
		portail_sortie.activer()
	_afficher("Salle terminée ! Prends le portail pour revenir au hub.")


func _afficher(texte: String) -> void:
	if message != null:
		message.text = texte
