# amelioration_affaiblissement.gd
# Amélioration : les ennemis qui portent un statut frappent moins fort.
# Exemple : « Eau lourde » (eau) : les ennemis mouillés font 15 % de dégâts en moins.
class_name AmeliorationAffaiblissement
extends Amelioration

## Le statut qui affaiblit l'ennemi (ex. Mouillé).
@export var statut: Statut
## Part des dégâts en moins (0,15 = 15 % de moins).
@export_range(0.0, 0.9) var reduction: float = 0.15


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	if statut != null:
		joueur.reductions_selon_statut[statut.tag] = reduction
