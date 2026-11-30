# partie.gd
# Le chef d'orchestre d'une partie (une « run ») :
# - la partie commence par une salle de combat ;
# - quand une salle est terminée, 2 portes s'ouvrent, chacune annonçant le type
#   de la salle suivante (combat, combat difficile, fontaine de soin) ;
# - après le nombre de salles prévu, une seule porte mène au mini-boss ;
# - le mini-boss vaincu, c'est la victoire.
# Le joueur, la caméra et le HUD restent les mêmes d'une salle à l'autre :
# seul le décor change. Ainsi, le niveau, l'expérience et les bonus suivent le joueur.
extends Node3D

## Nombre de salles avant le mini-boss.
@export var nombre_salles: int = 6
## Le type de la toute première salle (pas de choix au départ).
@export var type_premiere_salle: TypeSalle
## Les types de salle qui peuvent être proposés derrière les portes.
@export var types_au_choix: Array[TypeSalle] = []
## Le type de la salle finale.
@export var type_boss: TypeSalle
## La scène du portail utilisé comme porte.
@export var scene_portail: PackedScene
## Le coffre des salles au trésor.
@export var scene_coffre: PackedScene
## Le Shopper, qui apparaît parfois à la fin d'une salle (jamais chez le mini-boss).
@export var scene_shopper: PackedScene
## Chance (de 0 à 1) que le Shopper apparaisse à la fin d'une salle.
@export_range(0.0, 1.0) var chance_boutique: float = 0.3

## Essence donnée en plus quand on gagne la partie (mini-boss vaincu).
@export var prime_victoire: int = 25

@export_group("Nœuds de la scène")
@export var joueur: Joueur
@export var camera: CameraSuiveuse
@export var hud: Hud
@export var conteneur_salle: Node3D
@export var message: Label

# Numéro de la salle actuelle (1 = la première).
var numero_salle: int = 0
var salle_actuelle: Salle = null
var type_actuel: TypeSalle = null
# Le tirage au hasard des portes et des plans de salle.
var hasard := RandomNumberGenerator.new()


func _ready() -> void:
	hasard.randomize()
	Jeu.en_partie = true
	Statistiques.commencer(nombre_salles)
	# On attend que toute la scène soit prête avant de construire la première salle.
	_entrer_dans_salle.call_deferred(type_premiere_salle)


func _entrer_dans_salle(type: TypeSalle) -> void:
	numero_salle += 1
	type_actuel = type
	Statistiques.noter_salle(numero_salle, type == type_boss)
	# 1. On retire l'ancienne salle (avec ses portes), et les pièges posés par le joueur.
	for ancienne in conteneur_salle.get_children():
		conteneur_salle.remove_child(ancienne)
		ancienne.queue_free()
	# call_group : appelle queue_free() sur chaque nœud du groupe « pieges ».
	get_tree().call_group(&"pieges", "queue_free")
	# 2. On fabrique la nouvelle à partir d'un des plans possibles, tiré au hasard.
	var plan: PackedScene = type.plans[hasard.randi_range(0, type.plans.size() - 1)]
	salle_actuelle = plan.instantiate() as Salle
	salle_actuelle.type = type
	conteneur_salle.add_child(salle_actuelle)
	salle_actuelle.vague_lancee.connect(_quand_vague_lancee)
	salle_actuelle.terminee.connect(_quand_salle_terminee)
	# 3. On place le joueur à l'entrée, et la caméra le rejoint d'un coup.
	joueur.global_position = salle_actuelle.point_depart.global_position
	# Une roulade ou une attaque commencée dans l'ancienne salle ne continue pas ici.
	joueur.arreter_actions()
	joueur.rotation.y = 0.0
	joueur.reset_physics_interpolation()
	camera.recentrer()
	_afficher(_titre_salle())


func _titre_salle() -> String:
	if type_actuel == type_boss:
		return "Mini-boss !"
	return "Salle %d / %d : %s" % [numero_salle, nombre_salles, type_actuel.nom]


func _quand_vague_lancee(numero: int, total: int) -> void:
	_afficher("%s   (vague %d / %d)" % [_titre_salle(), numero, total])


func _quand_salle_terminee() -> void:
	if type_actuel == type_boss:
		_afficher("Victoire !   Prime : +%d Essence" % prime_victoire)
		Progression.ajouter_essence(prime_victoire)
		Statistiques.noter_prime_victoire(prime_victoire)
		hud.afficher_victoire()
		return
	# Quels types derrière les portes ?
	var types: Array[TypeSalle] = []
	if numero_salle >= nombre_salles:
		types.append(type_boss)
		_afficher("Salle terminée ! Le mini-boss t'attend.")
	else:
		types = _tirer_types(2)
		_afficher("Salle terminée ! Choisis ta prochaine salle.")
	# On ouvre une porte par type, aux repères prévus dans le plan de la salle.
	var positions := salle_actuelle.positions_portes()
	_placer_tresor_et_boutique(positions)
	for i in mini(types.size(), positions.size()):
		var porte := scene_portail.instantiate() as Portail
		porte.destination = Portail.Destination.SALLE
		porte.texte = "%s\n%s" % [types[i].nom, types[i].description]
		porte.couleur = types[i].couleur
		porte.delai_activation = 1.0
		salle_actuelle.add_child(porte)
		porte.global_position = positions[i]
		# bind() : chaque porte sait vers quel type de salle elle mène.
		porte.franchi.connect(_quand_porte_franchie.bind(types[i]))


# Le coffre (salle au trésor) et, parfois, le Shopper, entre les portes et l'entrée.
func _placer_tresor_et_boutique(positions_portes: Array[Vector3]) -> void:
	if positions_portes.is_empty():
		return
	# Le milieu des portes, puis on recule vers l'entrée (le sud de la salle).
	var milieu := Vector3.ZERO
	for position_porte in positions_portes:
		milieu += position_porte
	milieu /= positions_portes.size()
	if type_actuel.contient_tresor and scene_coffre != null:
		var coffre := scene_coffre.instantiate() as Node3D
		salle_actuelle.add_child(coffre)
		coffre.global_position = milieu + Vector3(0.0, 0.0, 3.5)
		_afficher("Salle terminée ! Ouvre le coffre, puis choisis ta prochaine salle.")
	if scene_shopper != null and hasard.randf() < chance_boutique:
		var shopper := scene_shopper.instantiate() as Node3D
		# Rien à vendre (aucun objet débloqué chez la Collectionneuse) : il ne vient pas.
		var a_vendre: bool = shopper.call("a_quelque_chose_a_vendre", joueur)
		if not a_vendre:
			shopper.free()
			return
		salle_actuelle.add_child(shopper)
		shopper.global_position = milieu + Vector3(0.0, 0.0, 1.6)
		_afficher("Le Shopper est là ! Parle-lui pour acheter des objets.")


# Tire « nombre » types différents parmi types_au_choix, selon leur poids.
func _tirer_types(nombre: int) -> Array[TypeSalle]:
	var restants := types_au_choix.duplicate()
	var tirage: Array[TypeSalle] = []
	for i in nombre:
		if restants.is_empty():
			break
		var poids := PackedFloat32Array()
		for type in restants:
			poids.append(type.poids)
		# rand_weighted() : un tirage où les types au poids élevé sortent plus souvent.
		var index := hasard.rand_weighted(poids)
		tirage.append(restants[index])
		restants.remove_at(index)
	return tirage


func _quand_porte_franchie(type: TypeSalle) -> void:
	# call_deferred : on change de salle juste après, pas pendant le calcul de la physique
	# (on ne retire pas une zone de détection au moment même où elle détecte quelque chose).
	_entrer_dans_salle.call_deferred(type)


func _afficher(texte: String) -> void:
	if message != null:
		message.text = texte
