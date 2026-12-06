# amelioration_utilisation_sort.gd
# Amélioration générale « Focus » : le sort du joueur gagne une utilisation d'affilée, comme
# avec le Parchemin d'écho (ObjetUtilisationSort), mais proposée sur la carte « Élément neutre ».
# Seulement pour un sort OFFENSIF (pas la Surcharge) : sinon elle ne servirait à rien.
class_name AmeliorationUtilisationSort
extends Amelioration

## Utilisations ajoutées aux sorts offensifs.
@export var utilisations: int = 1


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	joueur.lanceur_sort.ajouter_utilisations(utilisations)


func est_disponible(joueur: Joueur) -> bool:
	if not super(joueur):
		return false
	var sort := joueur.lanceur_sort.sort
	return sort != null and sort.est_offensif()
