# amelioration_soin_orbes.gd
# Amélioration : chaque orbe d'eau ramassée soigne de quelques PV en plus.
# Exemple : « Ressac 2 » (donnees/bonus/ressac_2.tres) : +1 PV par orbe.
class_name AmeliorationSoinOrbes
extends Amelioration

## PV en plus rendus par chaque orbe d'eau.
@export var soin_en_plus: float = 1.0


func appliquer(joueur: Joueur) -> void:
	# super() : d'abord ce que fait toute amélioration (elle rejoint les objets du joueur).
	super(joueur)
	joueur.soin_orbes_en_plus += soin_en_plus
