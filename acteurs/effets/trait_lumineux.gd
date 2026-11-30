# trait_lumineux.gd
# Un trait de lumière entre deux points, qui s'efface très vite : l'arc électrique,
# la braise qui saute d'un ennemi à l'autre...
# TraitLumineux.tracer(parent, depart, arrivee, couleur) le crée et l'anime.
class_name TraitLumineux
extends MeshInstance3D

const EPAISSEUR: float = 0.08
const DUREE: float = 0.25


static func tracer(parent: Node, depart: Vector3, arrivee: Vector3, couleur: Color) -> void:
	var longueur := depart.distance_to(arrivee)
	if parent == null or longueur < 0.01:
		return
	var trait_lumineux := TraitLumineux.new()
	var forme := BoxMesh.new()
	forme.size = Vector3(EPAISSEUR, EPAISSEUR, longueur)
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.albedo_color = couleur
	forme.material = materiau
	trait_lumineux.mesh = forme
	trait_lumineux.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trait_lumineux.top_level = true
	trait_lumineux.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(trait_lumineux)
	# Au milieu des deux points, tourné de l'un vers l'autre (une boîte allongée sur Z).
	trait_lumineux.global_position = (depart + arrivee) / 2.0
	trait_lumineux.look_at(arrivee, Vector3.UP)
	var animation := trait_lumineux.create_tween()
	animation.tween_property(materiau, "albedo_color:a", 0.0, DUREE)
	animation.tween_callback(trait_lumineux.queue_free)
