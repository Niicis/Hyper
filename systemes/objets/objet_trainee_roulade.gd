# objet_trainee_roulade.gd
# Objet de roulade : la roulade laisse derrière elle une traînée de zones au sol
# qui posent un élément sur les ennemis (ex. une traînée de feu).
class_name ObjetTraineeRoulade
extends Objet

## L'élément posé par la traînée.
@export var element: Element
## La scène d'une zone de la traînée.
@export var scene_zone: PackedScene
## Temps (s) entre deux zones déposées pendant la roulade.
@export var intervalle: float = 0.1


func pendant_roulade(joueur: Joueur, delta: float) -> void:
	# On dépose une zone à chaque fois que le temps de roulade franchit un multiple
	# de « intervalle » (0,1 s, 0,2 s, 0,3 s...).
	var maintenant := joueur.roulade.temps
	if floori(maintenant / intervalle) == floori((maintenant - delta) / intervalle):
		return
	var zone := scene_zone.instantiate() as ZoneElement
	zone.element = element
	zone.source = joueur
	joueur.get_parent().add_child(zone)
	zone.global_position = Vector3(joueur.global_position.x, 0.02, joueur.global_position.z)
