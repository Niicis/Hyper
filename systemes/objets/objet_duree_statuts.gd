# objet_duree_statuts.gd
# Objet : les malus que le joueur pose sur les ennemis (brûlure, charges de foudre,
# étourdissement, mouillé...) durent plus longtemps. Exemple : le « Sablier ensorcelé »
# (donnees/objets/sablier_ensorcele.tres), qui double leur durée.
class_name ObjetDureeStatuts
extends Objet

## La durée des malus est multipliée par ce nombre (2 = deux fois plus longue).
@export var multiplicateur: float = 2.0


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	joueur.facteur_duree_statuts *= multiplicateur
