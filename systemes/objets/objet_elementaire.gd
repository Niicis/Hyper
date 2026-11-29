# objet_elementaire.gd
# Objet élémentaire : il renforce un élément sur tous les coups du joueur qui le portent.
# - plus de cumuls par coup (ex. 2 charges de foudre au lieu d'1) ;
# - un statut qui dure plus longtemps (ex. brûlure +2 s) ;
# - plus de recul (ex. vent +50 %).
class_name ObjetElementaire
extends Objet

## L'élément renforcé.
@export var element: Element
## Cumuls posés en plus à chaque coup.
@export var cumuls_en_plus: int = 0
## Secondes ajoutées à la durée du statut.
@export var duree_en_plus: float = 0.0
## Multiplie le recul apporté par l'élément (1,5 = 50 % de plus).
@export var multiplicateur_recul: float = 1.0


func modifier_coup(_joueur: Joueur, coup: Coup, _partie: int, _numero: int) -> void:
	if not element in coup.elements:
		return
	coup.cumuls_bonus[element] = coup.cumuls_bonus.get(element, 0) + cumuls_en_plus
	coup.duree_bonus[element] = coup.duree_bonus.get(element, 0.0) + duree_en_plus
	coup.recul += element.recul_bonus * (multiplicateur_recul - 1.0)
