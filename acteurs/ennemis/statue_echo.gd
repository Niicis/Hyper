# statue_echo.gd
# Une Statue d'écho, posée par l'Écho des Ruines (étape 251).
# Elle ne bouge pas et n'attaque pas elle-même : tant qu'elle est debout, chaque Dalle levée et
# chaque Disque de l'Écho part AUSSI d'elle (EchoRuines). Il faut donc la briser.
# Elle se brise en 3 COUPS, quelle que soit leur force (chaque coup lui retire 1 point : elle a
# 3 points de vie) ; les malus (brûlure...) ne lui font rien : c'est de la pierre.
# Synergie : un coup de FOUDRE sur une statue fait sauter un éclair vers les autres statues
# (elles se fissurent) et jusqu'à l'Écho lui-même, qui subit les dégâts du coup.
class_name StatueEcho
extends Ennemi

const COULEUR_FOUDRE := Color(0.75, 0.85, 1.0)

## La part (0 à 1) des dégâts du coup de foudre que l'éclair fait à l'Écho.
@export var part_foudre_echo: float = 1.0

## L'Écho qui l'a posée (cherché dans la salle s'il n'est pas donné : un miroir en coop).
var maitre: EchoRuines = null


func _ready() -> void:
	super()
	# Rien ne la pousse : ni les coups, ni le héros qui marche contre elle.
	resistance_recul = 1.0


func _physics_process(delta: float) -> void:
	# Coop : un miroir ne pense pas.
	if miroir:
		super(delta)
		return
	poussee_joueur = Vector3.ZERO
	recul = Vector3.ZERO
	super(delta)


# Chaque coup ne lui retire qu'UN point (3 coups pour la briser).
func _multiplicateur_degats_recus(coup: Coup) -> float:
	if coup.degats <= 0.0:
		return 1.0
	return 1.0 / coup.degats


func recevoir_coup(coup: Coup) -> void:
	var degats_du_coup := coup.degats
	var foudre := _porte_la_foudre(coup)
	super(coup)
	if foudre and coup.source is Joueur:
		_relayer_la_foudre(degats_du_coup)


# La pierre ne brûle pas : les dégâts des malus ne lui font rien.
func subir_degats_statut(_montant: float, _statut: Statut, _source: Node3D) -> void:
	pass


# Un éclair part d'elle vers les autres statues (un point de moins chacune) et vers l'Écho.
func _relayer_la_foudre(degats: float) -> void:
	var echo := _trouver_maitre()
	var depart := global_position + Vector3.UP * 1.6
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var autre := noeud as StatueEcho
		if autre == null or autre == self or autre.etat == Etat.MORT:
			continue
		var vers_autre := autre.global_position + Vector3.UP * 1.6
		TraitLumineux.eclair(get_parent(), depart, vers_autre, COULEUR_FOUDRE)
		autre.fissurer()
	if echo != null and echo.etat != Etat.MORT:
		var vers_echo := echo.global_position + Vector3.UP * 1.8
		TraitLumineux.eclair(get_parent(), depart, vers_echo, COULEUR_FOUDRE)
		var montant := degats * part_foudre_echo
		if montant > 0.0:
			ChiffreDegats.afficher(echo, montant, COULEUR_FOUDRE)
			echo.points_de_vie.subir_degats(montant)


# L'éclair d'une autre statue la fissure : un point de moins.
func fissurer() -> void:
	if etat == Etat.MORT:
		return
	temps_flash = 0.12
	points_de_vie.subir_degats(1.0)


func _porte_la_foudre(coup: Coup) -> bool:
	var echo := _trouver_maitre()
	return echo != null and echo.element_foudre != null and echo.element_foudre in coup.elements


func _trouver_maitre() -> EchoRuines:
	if is_instance_valid(maitre):
		return maitre
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		if noeud is EchoRuines:
			maitre = noeud as EchoRuines
			return maitre
	return null
