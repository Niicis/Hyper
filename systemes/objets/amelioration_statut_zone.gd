# amelioration_statut_zone.gd
# Amélioration : tant que le joueur se tient dans une zone au sol de cet élément, il porte un
# statut (renouvelé à chaque effet de la zone, environ toutes les 0,5 s).
# Exemple : « Doux foyer » (donnees/bonus/doux_foyer.tres) : dans un sol enflammé, le joueur
# a le Bouclier de feu (-30 % de dégâts directs reçus, et infligés).
class_name AmeliorationStatutZone
extends Amelioration

## L'élément des zones qui donnent le statut (ex. le feu : Tourbillon de feu, Bottes de braise...).
@export var element_zone: Element
## Le statut reçu (sa durée doit dépasser 0,5 s pour ne pas clignoter).
@export var statut: Statut


func quand_dans_une_zone(joueur: Joueur, element: Element) -> void:
	if statut != null and element == element_zone:
		joueur.statuts.appliquer(statut, joueur)
