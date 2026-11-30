# objet_sort_sur_victoire.gd
# Objet : chaque ennemi que le joueur achève lui rend des utilisations de son sort
# (sans dépasser le maximum). Exemple : la « Baguette vorace »
# (donnees/objets/baguette_vorace.tres : 1 utilisation par ennemi vaincu).
class_name ObjetSortSurVictoire
extends Objet

## Utilisations du sort rendues à chaque ennemi vaincu.
@export var utilisations: int = 1


func quand_ennemi_vaincu(joueur: Joueur, _ennemi: Node3D) -> void:
	joueur.lanceur_sort.recuperer_utilisations(utilisations)
