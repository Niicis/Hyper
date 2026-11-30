# projectile_chercheur.gd
# Un projectile qui flotte un court instant, puis file vers sa cible en la suivant
# (il tourne avec elle). Sert aux gouttes d'eau de l'éclatement « Mouillé ».
# Si sa cible disparaît, il en cherche une autre ; s'il n'y en a plus, il s'évapore.
# C'est une sorte de Projectile : il en reprend les coups, l'explosion, les murs...
class_name ProjectileChercheur
extends Projectile

# Réglés par celui qui le crée.
var cible: Node3D = null
# Temps (s) pendant lequel il flotte avant de partir.
var delai: float = 0.5
# Un corps qu'il ne touche pas (celui d'où il est parti).
var ignore: Node3D = null

var temps: float = 0.0


func _physics_process(delta: float) -> void:
	_faire_tourner_la_forme(delta)
	temps += delta
	if temps < delai or a_touche:
		return
	if not _cible_valide():
		cible = _nouvelle_cible()
		if cible == null:
			queue_free()
			return
	var point := cible.global_position + Vector3(0.0, 1.0, 0.0)
	# Tout près de sa cible : il la touche (même s'il était déjà collé à elle).
	if global_position.distance_to(point) < 0.5:
		a_touche = true
		_toucher(cible, direction)
		queue_free()
		return
	direction = global_position.direction_to(point)
	var pas := attaque.vitesse_projectile * delta
	global_position += direction * pas
	distance_parcourue += pas
	if distance_parcourue >= attaque.portee_projectile:
		queue_free()


func _quand_un_corps_entre(corps: Node3D) -> void:
	# Pendant qu'il flotte, il ne touche rien ; il ignore aussi son point de départ.
	if temps < delai or corps == ignore:
		return
	super(corps)


func _cible_valide() -> bool:
	return is_instance_valid(cible) and cible.is_in_group(groupe_cibles)


# La cible la plus proche dans le groupe (sans compter celle à ignorer).
func _nouvelle_cible() -> Node3D:
	var meilleure: Node3D = null
	var distance_min := INF
	for noeud in get_tree().get_nodes_in_group(groupe_cibles):
		var autre := noeud as Node3D
		if autre == null or autre == ignore:
			continue
		var distance := global_position.distance_to(autre.global_position)
		if distance < distance_min:
			distance_min = distance
			meilleure = autre
	return meilleure
