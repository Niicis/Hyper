# objet_degats_zone.gd
# Objet : tant que le joueur se tient dans une zone au sol de cet élément, ses coups qui
# portent cet élément font plus de dégâts. Exemple : le « Cœur de volcan »
# (donnees/objets/coeur_de_volcan.tres) : + 20 % aux coups de feu, dans une zone de feu.
class_name ObjetDegatsZone
extends Objet

## L'élément (de la zone et des coups renforcés), ex. le feu.
@export var element: Element
## Les dégâts sont multipliés par ce nombre (1,2 = + 20 %).
@export var multiplicateur: float = 1.2


func modifier_coup(joueur: Joueur, coup: Coup, _partie: int, _numero: int) -> void:
	if element == null or not element in coup.elements:
		return
	if ZoneElement.joueur_dans_zone(joueur, element):
		coup.degats *= multiplicateur
