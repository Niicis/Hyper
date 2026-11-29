# projectile.gd
# Un projectile (une flèche, une boule de feu...) : il avance tout droit et touche
# la première cible qu'il rencontre. Les murs et les piliers l'arrêtent : on peut
# s'abriter derrière. Pendant une roulade, il traverse le joueur.
# S'il a un rayon d'explosion, il explose à l'impact et touche tout autour.
# Ses dégâts, sa vitesse et sa portée viennent de l'Attaque qui l'a tiré.
class_name Projectile
extends Area3D

# Réglés par celui qui tire, avant d'ajouter le projectile à la salle.
var attaque: Attaque
var source: Node3D
var direction: Vector3 = Vector3.FORWARD
## Le groupe des cibles qu'il peut toucher (« joueur » ou « ennemis »).
var groupe_cibles: StringName = &"joueur"

var distance_parcourue: float = 0.0
# Vrai dès qu'il a touché quelque chose (il ne touche qu'une fois, même s'il
# rencontre deux corps au même instant).
var a_touche: bool = false


func _ready() -> void:
	body_entered.connect(_quand_un_corps_entre)


func _physics_process(delta: float) -> void:
	var pas := attaque.vitesse_projectile * delta
	global_position += direction * pas
	distance_parcourue += pas
	# Trop loin : il disparaît.
	if distance_parcourue >= attaque.portee_projectile:
		queue_free()


func _quand_un_corps_entre(corps: Node3D) -> void:
	if a_touche or corps == source:
		return
	if corps.is_in_group(groupe_cibles):
		# Une cible qui ne peut pas être touchée (joueur en roulade) : on la traverse.
		if corps.has_method("peut_etre_touche") and not corps.call("peut_etre_touche"):
			return
		a_touche = true
		if attaque.rayon_explosion > 0.0:
			_exploser()
		elif corps.has_method("recevoir_coup"):
			corps.call("recevoir_coup", _creer_coup(direction))
		queue_free()
	elif corps is StaticBody3D:
		# Un mur, un pilier : le projectile s'y écrase (et explose s'il le peut).
		a_touche = true
		if attaque.rayon_explosion > 0.0:
			_exploser()
		queue_free()


# Touche toutes les cibles dans le rayon d'explosion.
func _exploser() -> void:
	for noeud in get_tree().get_nodes_in_group(groupe_cibles):
		var cible := noeud as Node3D
		if cible == null or not cible.has_method("recevoir_coup"):
			continue
		if cible.has_method("peut_etre_touche") and not cible.call("peut_etre_touche"):
			continue
		var vers_cible := cible.global_position - global_position
		vers_cible.y = 0.0
		if vers_cible.length() <= attaque.rayon_explosion + Attaque.RAYON_CIBLE:
			cible.call("recevoir_coup", _creer_coup(vers_cible))
	_afficher_explosion()


# Fabrique le coup. Si c'est le joueur qui a tiré, ses objets peuvent le modifier.
func _creer_coup(sens: Vector3) -> Coup:
	# Le tireur a peut-être été vaincu entre-temps.
	var tireur: Node3D = source if is_instance_valid(source) else null
	var coup := attaque.creer_coup(tireur, sens)
	if tireur is Joueur:
		(tireur as Joueur).preparer_coup(coup, -1, 0)
	return coup


# Un disque de la couleur de l'attaque, qui grandit puis s'efface.
func _afficher_explosion() -> void:
	var disque := MeshInstance3D.new()
	var forme := CylinderMesh.new()
	forme.top_radius = attaque.rayon_explosion
	forme.bottom_radius = attaque.rayon_explosion
	forme.height = 0.05
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.albedo_color = Color(attaque.couleur_affichee(), 0.6)
	forme.material = materiau
	disque.mesh = forme
	disque.top_level = true
	disque.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_parent().add_child(disque)
	disque.global_position = Vector3(global_position.x, 0.06, global_position.z)
	disque.scale = Vector3(0.3, 1.0, 0.3)
	var animation := disque.create_tween().set_parallel(true)
	animation.tween_property(disque, "scale", Vector3.ONE, 0.2)
	animation.tween_property(materiau, "albedo_color:a", 0.0, 0.4)
	animation.chain().tween_callback(disque.queue_free)
