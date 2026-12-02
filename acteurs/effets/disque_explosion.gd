# disque_explosion.gd
# Un disque coloré au sol qui grandit puis s'efface : le dessin d'une explosion.
# DisqueExplosion.afficher(parent, position, rayon, couleur) le crée et l'anime.
class_name DisqueExplosion
extends MeshInstance3D

const DUREE_CROISSANCE: float = 0.2
const DUREE_FONDU: float = 0.4


static func afficher(parent: Node, centre: Vector3, rayon: float, couleur: Color) -> void:
	if parent == null:
		return
	var disque := DisqueExplosion.new()
	var forme := CylinderMesh.new()
	forme.top_radius = rayon
	forme.bottom_radius = rayon
	forme.height = 0.05
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.albedo_color = Color(couleur, 0.6)
	forme.material = materiau
	disque.mesh = forme
	disque.top_level = true
	disque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disque.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(disque)
	disque.global_position = Vector3(centre.x, 0.06, centre.z)
	disque.scale = Vector3(0.3, 1.0, 0.3)
	var animation := disque.create_tween().set_parallel(true)
	animation.tween_property(disque, "scale", Vector3.ONE, DUREE_CROISSANCE)
	animation.tween_property(materiau, "albedo_color:a", 0.0, DUREE_FONDU)
	animation.chain().tween_callback(disque.queue_free)
