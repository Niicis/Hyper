# bonus_sort.gd
# Un trésor qui donne un sort. Le joueur n'a qu'un sort : le nouveau remplace l'ancien.
class_name BonusSort
extends Bonus

@export var sort: Sort


func appliquer(joueur: Joueur) -> void:
	joueur.lanceur_sort.equiper(sort)


func categorie() -> String:
	return "Sort"


func icone_affichee() -> String:
	if not icone.is_empty() or sort == null:
		return icone
	return sort.icone


# C'est le sort qui se débloque chez la Collectionneuse.
func contenu_a_debloquer() -> Resource:
	return sort


# On ne propose pas le sort que le joueur a déjà (quel que soit son niveau).
func est_disponible(joueur: Joueur) -> bool:
	return joueur.lanceur_sort.sort_de_base != sort
