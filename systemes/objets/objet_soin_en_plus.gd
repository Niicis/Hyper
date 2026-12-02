# objet_soin_en_plus.gd
# Objet : chaque soin que reçoit le joueur lui rend quelques points de vie de plus
# (orbes d'eau, fontaine, Coupe du vainqueur, bonus de vie...).
# Exemple : le « Baume du guérisseur » (donnees/objets/baume_du_guerisseur.tres) : +1 PV par soin.
class_name ObjetSoinEnPlus
extends Objet

## Points de vie en plus à chaque soin reçu.
@export var soin_en_plus: float = 1.0


func appliquer(joueur: Joueur) -> void:
	# super() : d'abord ce que fait tout objet (il rejoint la liste des objets du joueur).
	super(joueur)
	joueur.soin_en_plus += soin_en_plus
