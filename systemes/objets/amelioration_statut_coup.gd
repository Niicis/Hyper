# amelioration_statut_coup.gd
# Amélioration : chaque coup d'une partie du set (ex. l'attaque chargée) qui porte un élément
# (ex. le vent) pose un statut sur l'ennemi touché, et/ou en donne un au joueur.
# Exemples : « Tourbillon de vent 2 » (l'ennemi est Sonné 0,5 s), « Tourbillon de vent 3 »
# (le joueur gagne 1 Vent arrière par ennemi touché).
class_name AmeliorationStatutCoup
extends Amelioration

## La partie du set concernée (combo, attaque chargée, spéciale).
@export var partie: Arme.Partie = Arme.Partie.CHARGEE
## Le coup doit porter cet élément (vide = n'importe quel coup de cette partie).
@export var element_du_coup: Element
## Le statut posé sur l'ennemi touché (vide = aucun). Ex. Sonné. Pas sur ceux qui résistent
## aux interruptions (boss, mini-boss...), comme le Coup de pommeau.
@export var statut_ennemi: Statut
## Le statut reçu par le joueur, une fois par ennemi touché (vide = aucun). Ex. Vent arrière.
@export var statut_joueur: Statut


func quand_coup_porte(joueur: Joueur, ennemi: Ennemi, coup: Coup) -> void:
	if coup.partie != partie or coup.par_sort:
		return
	if element_du_coup != null and not element_du_coup in coup.elements:
		return
	var vivant := ennemi.etat != Ennemi.Etat.MORT
	if statut_ennemi != null and vivant and ennemi.interrompu_par_les_coups:
		ennemi.statuts.appliquer(statut_ennemi, joueur)
	if statut_joueur != null:
		joueur.statuts.appliquer(statut_joueur, joueur)
