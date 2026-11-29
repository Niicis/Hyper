# projectile.gd
# Un projectile (une flèche...) : il avance tout droit, touche la première cible
# qu'il rencontre et disparaît. Les murs et les piliers l'arrêtent : on peut
# s'abriter derrière. Pendant une roulade, il traverse le joueur.
# Ses dégâts, sa vitesse et sa portée viennent de l'Attaque qui l'a tiré.
class_name Projectile
extends Area3D

# Réglés par celui qui tire, avant d'ajouter le projectile à la salle.
var attaque: Attaque
var source: Node3D
var direction: Vector3 = Vector3.FORWARD
## Le groupe des cibles qu'il peut toucher.
var groupe_cibles: StringName = &"joueur"

var distance_parcourue: float = 0.0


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
	if corps == source:
		return
	if corps.is_in_group(groupe_cibles):
		# Une cible qui ne peut pas être touchée (joueur en roulade) : on la traverse.
		if corps.has_method("peut_etre_touche") and not corps.call("peut_etre_touche"):
			return
		if corps.has_method("recevoir_coup"):
			# Le tireur a peut-être été vaincu entre-temps.
			var tireur: Node3D = source if is_instance_valid(source) else null
			corps.call("recevoir_coup", attaque.creer_coup(tireur, direction))
		queue_free()
	elif corps is StaticBody3D:
		# Un mur, un pilier : la flèche s'y plante.
		queue_free()
