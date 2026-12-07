# amelioration_statut_coup.gd
# Amélioration : chaque coup d'une partie du set (ex. l'attaque chargée) qui porte un élément
# (ex. le vent) pose un statut sur l'ennemi touché, et/ou en donne un au joueur.
# Exemples : « Tourbillon de vent 2 » (l'ennemi est Sonné 0,5 s et Aspire), « Combo de vent 3 »
# (étape 228 : tous les 6 coups du combo de vent qui touchent, le joueur gagne 1 Vent arrière).
class_name AmeliorationStatutCoup
extends Amelioration

## La partie du set concernée (combo, attaque chargée, spéciale).
@export var partie: Arme.Partie = Arme.Partie.CHARGEE
## Le coup doit porter cet élément (vide = n'importe quel coup de cette partie).
@export var element_du_coup: Element
## Le statut posé sur l'ennemi touché (vide = aucun). Ex. Sonné. Pas sur ceux qui résistent
## aux interruptions (boss, mini-boss...), comme le Coup de pommeau.
@export var statut_ennemi: Statut
## Un 2e statut posé sur l'ennemi touché (vide = aucun). Ex. Aspiration (étape 165).
@export var statut_ennemi_en_plus: Statut
## Le statut reçu par le joueur (vide = aucun). Ex. Vent arrière.
@export var statut_joueur: Statut
## Le joueur reçoit son statut une fois tous les « coups_par_statut_joueur » coups qui touchent
## (1 = à chaque ennemi touché). Un coup qui touche 3 ennemis compte 3 fois.
@export var coups_par_statut_joueur: int = 1


func quand_coup_porte(joueur: Joueur, ennemi: Ennemi, coup: Coup) -> void:
	if coup.partie != partie or coup.par_sort:
		return
	if element_du_coup != null and not element_du_coup in coup.elements:
		return
	if ennemi.etat != Ennemi.Etat.MORT:
		_poser(joueur, ennemi, statut_ennemi)
		_poser(joueur, ennemi, statut_ennemi_en_plus)
	if statut_joueur != null and _assez_de_coups(joueur):
		joueur.statuts.appliquer(statut_joueur, joueur)


# Compte les coups qui touchent : vrai tous les « coups_par_statut_joueur » coups. Le compte est
# noté sur le joueur (pas sur la carte, partagée d'une partie à l'autre), sous un nom propre à
# cette carte (ex. « coups_vent_combo_3 »).
func _assez_de_coups(joueur: Joueur) -> bool:
	if coups_par_statut_joueur <= 1:
		return true
	var cle := StringName("coups_" + resource_path.get_file().get_basename())
	var coups: int = int(joueur.get_meta(cle, 0)) + 1
	if coups < coups_par_statut_joueur:
		joueur.set_meta(cle, coups)
		return false
	joueur.set_meta(cle, 0)
	return true


# Pose un statut sur l'ennemi. Un statut qui IMMOBILISE (Sonné) n'est pas posé sur ceux qui
# résistent aux interruptions (boss, mini-boss...) ; les autres (Aspiration) le sont.
func _poser(joueur: Joueur, ennemi: Ennemi, statut: Statut) -> void:
	if statut == null or (statut.immobilise and not ennemi.interrompu_par_les_coups):
		return
	ennemi.statuts.appliquer(statut, joueur)
