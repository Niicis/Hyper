# objet_sort_sur_victoire.gd
# Objet : chaque ennemi que le joueur achève l'aide à retrouver son sort : il rend des
# utilisations (sans dépasser le maximum) et/ou raccourcit l'attente de la recharge.
# Exemple : la « Baguette vorace » (donnees/objets/baguette_vorace.tres : 10 % de la
# recharge en moins par ennemi vaincu depuis l'étape 218 ; 30 % depuis l'étape 90 ;
# avant : 1 utilisation).
class_name ObjetSortSurVictoire
extends Objet

## Utilisations du sort rendues à chaque ennemi vaincu.
@export var utilisations: int = 0
## Part de la recharge du sort retirée de l'attente à chaque ennemi vaincu (0,3 = 30 %).
@export_range(0.0, 1.0) var reduction_recharge: float = 0.0


func quand_ennemi_vaincu(joueur: Joueur, _ennemi: Node3D) -> void:
	if utilisations > 0:
		joueur.lanceur_sort.recuperer_utilisations(utilisations)
	if reduction_recharge > 0.0:
		joueur.lanceur_sort.raccourcir_recharge(reduction_recharge)
