# tourne_sur_place.gd (étape 327)
# Fait tourner un objet sur lui-même, sans arrêt (tourbillon de l'orbe d'eau, gouttelettes qui
# tournent autour...). Pur décor : à poser sur n'importe quel nœud 3D.
class_name TourneSurPlace
extends Node3D

## Vitesse de rotation (degrés par seconde) ; négative = dans l'autre sens.
@export var vitesse: float = 90.0
## Axe de rotation (dans le repère du nœud).
@export var axe: Vector3 = Vector3.UP


func _process(delta: float) -> void:
	rotate_object_local(axe.normalized(), deg_to_rad(vitesse) * delta)
