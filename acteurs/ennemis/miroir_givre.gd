# miroir_givre.gd
# Un Miroir de givre, posé par la Valseuse de givre (Glacier, étape 253) : une grande plaque de
# glace polie dans un cadre de givre. Il ne bouge pas et n'attaque pas : la Valseuse lance ses
# ÉCLATS vers ses miroirs, qui les RENVOIENT vers le héros (EclatGivre) : ils arrivent de côté.
# Il se brise en 3 COUPS, quelle que soit leur force (comme la Statue d'écho) ; les malus ne lui
# font rien. Briser un miroir fait perdre l'équilibre à la Valseuse : elle est SONNÉE.
class_name MiroirGivre
extends Ennemi

const COULEUR := Color(0.75, 0.93, 1.0)

## La Valseuse qui l'a posé (cherchée dans la salle s'il n'est pas donné : un miroir en coop).
var maitre: Node3D = null

var materiau_glace: StandardMaterial3D = null


func _ready() -> void:
	super()
	# Rien ne le pousse : ni les coups, ni le héros qui marche contre lui.
	resistance_recul = 1.0
	var glace := get_node_or_null(^"Corps/Glace") as MeshInstance3D
	if glace != null:
		# Un matériau à lui : il s'illumine quand un éclat rebondit dessus.
		materiau_glace = (glace.mesh.surface_get_material(0) as StandardMaterial3D).duplicate()
		glace.material_override = materiau_glace


func _physics_process(delta: float) -> void:
	# Coop : un miroir de réseau ne pense pas.
	if miroir:
		super(delta)
		return
	poussee_joueur = Vector3.ZERO
	recul = Vector3.ZERO
	super(delta)


# Chaque coup ne lui retire qu'UN point (3 coups pour le briser).
func _multiplicateur_degats_recus(coup: Coup) -> float:
	if coup.degats <= 0.0:
		return 1.0
	return 1.0 / coup.degats


# La glace ne brûle pas : les dégâts des malus ne lui font rien.
func subir_degats_statut(_montant: float, _statut: Statut, _source: Node3D) -> void:
	pass


# Un éclat rebondit dessus : la glace s'illumine un instant.
func reflechir() -> void:
	if materiau_glace == null:
		return
	materiau_glace.emission_energy_multiplier = 2.5
	var retour := create_tween()
	retour.tween_property(materiau_glace, "emission_energy_multiplier", 0.6, 0.35)


# Brisé : la Valseuse perd l'équilibre (seulement là où elle pense : seule, ou sur le serveur).
func _mourir() -> void:
	super()
	if miroir:
		return
	var valseuse := _trouver_maitre()
	if valseuse != null:
		valseuse.call("miroir_brise", self)


func _trouver_maitre() -> Node3D:
	if is_instance_valid(maitre):
		return maitre
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		if noeud.has_method("miroir_brise"):
			return noeud as Node3D
	return null
