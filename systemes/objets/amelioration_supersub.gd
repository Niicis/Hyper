# amelioration_supersub.gd
# Amélioration « Supersub » (élément combiné Supersub = Vent + Foudre, étape 172).
# - Chaque ennemi que le joueur étourdit lui donne 1 cumul de « Supersub » (affiché
#   au-dessus de lui).
# - À 10 cumuls, il entre dans l'ÉTAT Supersub : chaque ennemi touché par une attaque de son arme
#   (combo, attaque chargée, spéciale) reçoit une lame, en alternance : une lame d'éclair
#   (10 dégâts, 1 charge de foudre), puis une lame de vent (10 dégâts, attire l'ennemi vers le
#   joueur), etc.
# - L'état consomme 2 cumuls par seconde et s'arrête à 0 (donc 5 s). Pendant l'état, on ne gagne
#   pas de cumul.
# Ce fichier contient les RÉGLAGES et reçoit les crochets ; l'état lui-même est le nœud
# EtatSupersub (acteurs/effets/etat_supersub.gd), ajouté au joueur quand il prend la carte.
class_name AmeliorationSupersub
extends Amelioration

## Le statut qui donne un cumul quand le joueur le pose sur un ennemi (Étourdi).
@export var statut_declencheur: Statut
## Le statut qui compte les cumuls sur le joueur (« Supersub », 10 au plus).
@export var statut_cumuls: Statut
## Cumuls consommés par seconde pendant l'état.
@export var cumuls_consommes_par_seconde: float = 2.0
## La lame d'éclair : 10 dégâts et la foudre (1 charge).
@export var attaque_lame_eclair: Attaque
## La lame de vent : 10 dégâts et le vent (elle attire, voir « attraction_lame_vent »).
@export var attaque_lame_vent: Attaque
## Vitesse (m/s) à laquelle la lame de vent attire l'ennemi vers le joueur.
@export var attraction_lame_vent: float = 7.0


func appliquer(joueur: Joueur) -> void:
	# super() : la carte est rangée avec les objets du joueur (inventaire).
	super(joueur)
	EtatSupersub.ajouter(joueur, self)


func quand_statut_pose(joueur: Joueur, _ennemi: Ennemi, statut: Statut) -> void:
	if statut_declencheur == null or statut.tag != statut_declencheur.tag:
		return
	var etat := EtatSupersub.de(joueur)
	if etat != null:
		# Plus tard (fin de l'image) : on est en pleine pose de l'étourdissement.
		etat.gagner_cumul.call_deferred()


func quand_coup_porte(joueur: Joueur, ennemi: Ennemi, coup: Coup) -> void:
	# Seulement les coups de l'arme (partie 0, 1 ou 2), pas les sorts ni les effets (partie -1,
	# dont les lames elles-mêmes : pas de lame qui en lance une autre).
	if coup.partie < 0 or coup.par_sort:
		return
	var etat := EtatSupersub.de(joueur)
	if etat != null and etat.actif:
		etat.lancer_lame.call_deferred(ennemi)
