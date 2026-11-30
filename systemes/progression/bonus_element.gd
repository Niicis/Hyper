# bonus_element.gd
# Un bonus qui imprègne une partie du set d'attaques d'un élément :
# par exemple « Combo de feu » ajoute le feu aux 3 coups du combo.
# « extends Bonus » : c'est une sorte de Bonus (une classe fille), qui hérite
# de son nom, sa description et sa couleur.
class_name BonusElement
extends Bonus

## L'élément ajouté.
@export var element: Element
## La partie du set d'attaques qui reçoit l'élément.
@export var partie: Arme.Partie = Arme.Partie.COMBO


func categorie() -> String:
	return "Élément"


func appliquer(joueur: Joueur) -> void:
	for attaque in joueur.combat.arme.attaques_de_la_partie(partie):
		if not element in attaque.elements:
			attaque.elements.append(element)
