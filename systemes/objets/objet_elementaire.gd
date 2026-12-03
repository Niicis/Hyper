# objet_elementaire.gd
# Objet élémentaire : il renforce un élément sur tous les coups du joueur qui le portent.
# - plus de cumuls par coup (ex. 2 charges de foudre au lieu d'1) ;
# - un statut qui dure plus longtemps (ex. brûlure +2 s) ;
# - plus de recul (ex. vent +50 %) ;
# - un statut si l'ennemi déplacé heurte un mur ou un autre ennemi (ex. Sonné).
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
## Un ennemi déplacé par le joueur qui heurte aussitôt un mur ou un autre ennemi reçoit ce
## statut (ex. l'Œil du cyclone : Sonné 0,5 s). Vide = rien.
@export var statut_collision: Statut
## Temps (s) pendant lequel le choc compte, après le déplacement.
@export var duree_collision: float = 0.8


func modifier_coup(_joueur: Joueur, coup: Coup, _partie: int, _numero: int) -> void:
	if not element in coup.elements:
		return
	coup.cumuls_bonus[element] = coup.cumuls_bonus.get(element, 0) + cumuls_en_plus
	coup.duree_bonus[element] = coup.duree_bonus.get(element, 0.0) + duree_en_plus
	coup.recul += element.recul_bonus * (multiplicateur_recul - 1.0)


func quand_ennemi_deplace(joueur: Joueur, ennemi: Ennemi) -> void:
	if statut_collision != null:
		ennemi.armer_collision(0.0, duree_collision, joueur, statut_collision)
