# amelioration_trainee_tornade.gd
# Amélioration « Tempête de fuego 2 » : la tornade de feu laisse derrière elle une traînée de
# zones de feu (des sols enflammés). Chaque zone reste toute la vie de la tornade, et encore
# quelques secondes après sa disparition.
# (C'est la tornade qui regarde si le joueur a cette carte : TornadeFeu._ready.)
class_name AmeliorationTraineeTornade
extends Amelioration

## L'élément posé par la traînée (le feu).
@export var element_trainee: Element
## La scène d'une zone de la traînée (ex. zone_element.tscn, comme les Bottes de braise).
@export var scene_zone: PackedScene
## Distance (m) que la tornade parcourt entre deux zones.
@export var espacement: float = 0.8
## Les zones restent encore ce temps (s) après la disparition de la tornade.
@export var duree_apres: float = 2.0
