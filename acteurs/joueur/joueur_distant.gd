# joueur_distant.gd
# Sur le SERVEUR de coop (PC B) seulement : la « doublure » d'un joueur connecté, placée là où son
# téléphone dit qu'il est. Elle est dans le groupe « joueur » : les vrais ennemis (calculés par le
# serveur) la visent et l'attaquent. Pour l'instant, les coups reçus ne sont pas encore renvoyés au
# téléphone (étape suivante).
class_name JoueurDistant
extends CharacterBody3D

var id_reseau: int = 0
var sans_nouvelles: float = 0.0


static func creer(parent: Node, id: int, lieu: Vector3) -> JoueurDistant:
	var doublure := JoueurDistant.new()
	doublure.name = "JoueurDistant%d" % id
	doublure.id_reseau = id
	var forme := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	forme.shape = capsule
	forme.position.y = 0.9
	doublure.add_child(forme)
	doublure.add_to_group(&"joueur")
	parent.add_child(doublure)
	doublure.global_position = lieu
	return doublure


func placer(lieu: Vector3, angle: float) -> void:
	global_position = lieu
	rotation.y = angle
	sans_nouvelles = 0.0


func _process(delta: float) -> void:
	sans_nouvelles += delta
	if sans_nouvelles > 2.0:
		queue_free()


func recevoir_coup(_coup: Coup) -> void:
	pass


func subir_degats_statut(_montant: float, _statut: Statut, _source: Node3D) -> void:
	pass


func peut_etre_touche() -> bool:
	return true
