# bonus_sort.gd
# Un trésor qui donne un sort. Le joueur n'a qu'un sort : le nouveau remplace l'ancien.
class_name BonusSort
extends Bonus

@export var sort: Sort


func appliquer(joueur: Joueur) -> void:
	joueur.lanceur_sort.equiper(sort)


func categorie() -> String:
	return "Sort"


# On ne propose pas le sort que le joueur a déjà.
func est_disponible(joueur: Joueur) -> bool:
	return joueur.lanceur_sort.sort != sort
