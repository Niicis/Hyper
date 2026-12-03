# objet_duree_statuts.gd
# Objet : les malus que le joueur pose sur les ennemis (brûlure, charges de foudre, mouillé...)
# durent plus longtemps (pas les étourdissements depuis l'étape 174 :
# voir Statuts._facteur_duree). Exemple : le « Sablier ensorcelé »
# (donnees/objets/sablier_ensorcele.tres), qui double leur durée.
class_name ObjetDureeStatuts
extends Objet

## La durée des malus est multipliée par ce nombre (2 = deux fois plus longue).
@export var multiplicateur: float = 2.0
## Si coché : seulement les étourdissements (statuts qui immobilisent), pas les autres malus.
## Ex. le « Marteau sonnant » (donnees/objets/marteau_sonnant.tres).
@export var seulement_etourdissements: bool = false


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	if seulement_etourdissements:
		joueur.facteur_duree_etourdissements *= multiplicateur
	else:
		joueur.facteur_duree_statuts *= multiplicateur
