# eclat_givre.gd
# Un ÉCLAT de givre de la Valseuse de givre (Glacier, étape 253) : elle le lance vers un de ses
# Miroirs de givre ; arrivé au miroir, il REBONDIT vers le héros le plus proche (le miroir
# s'illumine). Le héros est donc visé de côté, d'où il ne l'attend pas. Si le miroir est brisé
# pendant que l'éclat vole, il continue tout droit.
# Il touche aussi le héros qui se trouve sur son chemin vers le miroir. Les murs de glace
# l'arrêtent (comme tout obstacle).
class_name EclatGivre
extends Projectile

# L'éclat rebondit quand il est à moins de cette distance (m, vue de dessus) du miroir.
const DISTANCE_REBOND: float = 0.8

## Le miroir vers lequel il vole (null : il va tout droit).
var miroir_vise: Node3D = null
var rebondi: bool = false


func _physics_process(delta: float) -> void:
	if not rebondi and not a_touche and is_instance_valid(miroir_vise):
		var vers := miroir_vise.global_position - global_position
		vers.y = 0.0
		if vers.length() <= DISTANCE_REBOND:
			_rebondir()
		elif vers.length() > 0.01:
			direction = vers.normalized()
	super(delta)


# Il repart du miroir vers le héros (ou l'allié) le plus proche, et sa portée repart à zéro.
func _rebondir() -> void:
	rebondi = true
	if miroir_vise.has_method("reflechir"):
		miroir_vise.call("reflechir")
	var vise := _cible_la_plus_proche()
	if vise == null:
		return
	var vers := vise.global_position - global_position
	vers.y = 0.0
	if vers.length() < 0.01:
		return
	direction = vers.normalized()
	distance_parcourue = 0.0
	look_at(global_position + direction, Vector3.UP)


func _cible_la_plus_proche() -> Node3D:
	var meilleure: Node3D = null
	var meilleure_distance := INF
	for groupe: StringName in [groupe_cibles, Ennemi.GROUPE_ALLIES]:
		for noeud in get_tree().get_nodes_in_group(groupe):
			var cible := noeud as Node3D
			if cible == null or Substitution.est_cache(cible):
				continue
			var distance := cible.global_position.distance_to(global_position)
			if distance < meilleure_distance:
				meilleure_distance = distance
				meilleure = cible
	return meilleure
