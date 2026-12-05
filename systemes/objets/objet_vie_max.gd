# objet_vie_max.gd
# Objet : le joueur gagne des points de vie maximum (et il est soigné d'autant tout de suite).
# Ex. la « Larme d'ondine » (donnees/objets/larme_d_ondine.tres : +50).
class_name ObjetVieMax
extends Objet

## Points de vie maximum en plus.
@export var vie_max: float = 50.0


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	joueur.points_de_vie.maximum += vie_max
	joueur.soigner(vie_max)
