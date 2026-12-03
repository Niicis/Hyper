# objet_statut_pose.gd
# Objet : quand le joueur pose un certain statut sur un ennemi (ex. il l'étourdit), quelque chose
# se passe :
# - le joueur reçoit un statut (ex. la « Boucle d'Enel » : +10 % de vitesse d'attaque, 5 s,
#   3 fois au plus) ;
# - et/ou un éclair tombe sur cet ennemi (ex. « Mjölnir » : 30 dégâts et 1 charge de foudre).
# Le crochet quand_statut_pose() n'est appelé que si le statut est vraiment posé (pas quand
# l'ennemi résiste à un nouvel étourdissement).
class_name ObjetStatutPose
extends Objet

## Le statut qui déclenche l'objet quand le joueur le pose sur un ennemi (ex. Étourdi).
@export var statut_declencheur: Statut
## Le statut que reçoit alors le joueur (vide = aucun). Ex. la Boucle d'Enel.
@export var statut_joueur: Statut
## L'attaque de l'éclair qui frappe alors l'ennemi (vide = aucun). Ex. Mjölnir.
@export var attaque_eclair: Attaque


func quand_statut_pose(joueur: Joueur, ennemi: Ennemi, statut: Statut) -> void:
	if statut_declencheur == null or statut.tag != statut_declencheur.tag:
		return
	# « call_deferred » : un peu plus tard (à la fin de l'image). On est en plein milieu de la pose
	# du statut : en poser d'autres tout de suite (la charge de l'éclair) pourrait la perturber.
	_reagir.call_deferred(joueur, ennemi)


# (Paramètres de type Object : l'ennemi a pu disparaître entre-temps.)
func _reagir(qui: Object, cible: Object) -> void:
	if not is_instance_valid(qui):
		return
	var joueur := qui as Joueur
	if joueur.est_mort:
		return
	if statut_joueur != null:
		joueur.statuts.appliquer(statut_joueur, joueur)
	if attaque_eclair != null and is_instance_valid(cible):
		var ennemi := cible as Ennemi
		Eclair.frapper(joueur, ennemi, attaque_eclair, Eclair.depuis_le_ciel(ennemi))
