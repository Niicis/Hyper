# objet_cumuls_max.gd
# Objet : un malus que le joueur pose sur les ennemis peut se cumuler davantage.
# Exemple : la « Chandelle infernale » (donnees/objets/chandelle_infernale.tres) :
# la brûlure monte jusqu'à 20 cumuls au lieu de 10 (donc 2 fois plus de dégâts au maximum).
class_name ObjetCumulsMax
extends Objet

## Le statut concerné (ex. la Brûlure).
@export var statut: Statut
## Son maximum de cumuls est multiplié par ce nombre.
@export var multiplicateur: int = 2


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	if statut == null:
		return
	var actuel: int = joueur.multiplicateurs_cumuls.get(statut.tag, 1)
	joueur.multiplicateurs_cumuls[statut.tag] = actuel * multiplicateur
