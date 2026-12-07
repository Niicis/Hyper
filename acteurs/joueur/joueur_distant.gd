# joueur_distant.gd
# Sur le SERVEUR de coop (PC B) seulement : la « doublure » d'un joueur connecté, placée là où son
# téléphone dit qu'il est. Elle est dans le groupe « joueur » : les vrais ennemis (calculés par le
# serveur) la visent et l'attaquent. Les coups qu'elle reçoit sont renvoyés à son téléphone, qui
# les applique au vrai héros (avec ses défenses, sa roulade...). À terre, elle n'est plus visée.
class_name JoueurDistant
extends CharacterBody3D

var id_reseau: int = 0
# Étape 322 : doublure du Buddy d'un joueur (groupe « allies ») au lieu du joueur lui-même.
var est_buddy: bool = false
var sans_nouvelles: float = 0.0
# Envoyés par le téléphone : peut-il être touché (pas en roulade) ? Est-il à terre ?
var touchable: bool = true
var a_terre: bool = false


static func creer(parent: Node, id: int, lieu: Vector3, buddy: bool = false) -> JoueurDistant:
	var doublure := JoueurDistant.new()
	doublure.name = ("BuddyDistant%d" if buddy else "JoueurDistant%d") % id
	doublure.id_reseau = id
	doublure.est_buddy = buddy
	var forme := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	forme.shape = capsule
	forme.position.y = 0.9
	doublure.add_child(forme)
	doublure.add_to_group(doublure._groupe())
	parent.add_child(doublure)
	doublure.global_position = lieu
	return doublure


func placer(lieu: Vector3, angle: float, peut_etre_touchee: bool, est_a_terre: bool) -> void:
	global_position = lieu
	rotation.y = angle
	sans_nouvelles = 0.0
	touchable = peut_etre_touchee
	a_terre = est_a_terre
	# À terre : les ennemis arrêtent de le viser (comme le héros mort du jeu seul).
	if a_terre and is_in_group(_groupe()):
		remove_from_group(_groupe())
	elif not a_terre and not is_in_group(_groupe()):
		add_to_group(_groupe())


func _groupe() -> StringName:
	return Ennemi.GROUPE_ALLIES if est_buddy else &"joueur"


func _process(delta: float) -> void:
	sans_nouvelles += delta
	if sans_nouvelles > 2.0:
		queue_free()


# Les dégâts sont multipliés ici par la force de l'ennemi (il n'existe que sur le serveur).
func recevoir_coup(coup: Coup) -> void:
	if not peut_etre_touche():
		return
	Reseau.serveur_blesser(id_reseau, coup.degats * Joueur._multiplicateur_de(coup.source), coup,
			est_buddy)


func subir_degats_statut(montant: float, statut: Statut, source: Node3D) -> void:
	if a_terre:
		return
	if est_buddy:
		Reseau.serveur_blesser(id_reseau, montant * Joueur._multiplicateur_de(source), Coup.new(), true)
		return
	Reseau.serveur_blesser_statut(id_reseau, montant * Joueur._multiplicateur_de(source), statut)


func peut_etre_touche() -> bool:
	return touchable and not a_terre
