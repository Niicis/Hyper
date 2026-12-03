# objet_cumuls_max.gd
# Objet : un malus que le joueur pose sur les ennemis peut se cumuler davantage.
# Exemple : la « Chandelle infernale » (donnees/objets/chandelle_infernale.tres) :
# la brûlure monte jusqu'à 15 cumuls au lieu de 10 (+5 ; étape 164, avant : × 2).
class_name ObjetCumulsMax
extends Objet

## Le statut concerné (ex. la Brûlure).
@export var statut: Statut
## Son maximum de cumuls augmente de ce nombre (ex. 5 : 10 -> 15).
@export var cumuls_en_plus: int = 5


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	if statut == null:
		return
	var actuel: int = joueur.cumuls_max_en_plus.get(statut.tag, 0)
	joueur.cumuls_max_en_plus[statut.tag] = actuel + cumuls_en_plus
