# salle.gd
# Le script d'une salle du donjon : quand tous les ennemis sont vaincus,
# la salle est terminée et le portail de sortie s'allume.
extends Node3D

## Le portail qui s'allume quand la salle est terminée.
@export var portail_sortie: Portail
## Le texte affiché en haut de l'écran.
@export var message: Label

var terminee: bool = false


func _ready() -> void:
	if message != null:
		message.text = "Élimine tous les ennemis !"


# « _delta » commence par « _ » : c'est la convention pour dire
# qu'on reçoit cette valeur mais qu'on ne s'en sert pas.
func _physics_process(_delta: float) -> void:
	if terminee:
		return
	# Plus aucun nœud dans le groupe « ennemis » : la salle est vidée.
	if get_tree().get_nodes_in_group(&"ennemis").is_empty():
		terminee = true
		if portail_sortie != null:
			portail_sortie.activer()
		if message != null:
			message.text = "Salle terminée ! Prends le portail pour revenir au hub."
