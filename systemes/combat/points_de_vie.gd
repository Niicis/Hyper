# points_de_vie.gd
# Un « composant » : un nœud qu'on ajoute à n'importe quel personnage pour
# lui donner des points de vie. Le joueur et les ennemis utilisent le même.
class_name PointsDeVie
extends Node

# Les signaux préviennent les autres nœuds qu'il s'est passé quelque chose,
# sans avoir besoin de savoir qui écoute (une barre de vie, un son...).
signal points_changes(actuels: float, maximum: float)
signal mort

@export var maximum: float = 100.0

var actuels: float = 0.0
# Coop : si ce relais est réglé (miroir d'un ennemi du serveur), les dégâts lui sont confiés au lieu
# d'être retirés ici ; la vie, elle, est recopiée depuis le serveur.
var relais: Callable = Callable()


func _ready() -> void:
	actuels = maximum


func subir_degats(montant: float) -> void:
	if est_mort():
		return
	if relais.is_valid():
		relais.call(montant)
		return
	actuels = maxf(actuels - montant, 0.0)
	points_changes.emit(actuels, maximum)
	if est_mort():
		mort.emit()


# Rend des points de vie, sans dépasser le maximum.
func soigner(montant: float) -> void:
	if est_mort():
		return
	actuels = minf(actuels + montant, maximum)
	points_changes.emit(actuels, maximum)


func est_mort() -> bool:
	return actuels <= 0.0
