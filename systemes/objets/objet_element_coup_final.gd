# objet_element_coup_final.gd
# Effet déclenché : un coup précis du combo (le 3e par défaut) porte un élément en plus.
class_name ObjetElementCoupFinal
extends Objet

## L'élément ajouté.
@export var element: Element
## Le numéro du coup du combo concerné (3 = le dernier d'un combo complet).
@export var numero_du_coup: int = 3


func modifier_coup(_joueur: Joueur, coup: Coup, partie: int, numero: int) -> void:
	if partie == Arme.Partie.COMBO and numero == numero_du_coup and not element in coup.elements:
		coup.elements.append(element)
