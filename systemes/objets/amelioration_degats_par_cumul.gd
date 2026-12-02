# amelioration_degats_par_cumul.gd
# Amélioration : tes coups font plus de dégâts selon le nombre de cumuls d'un statut sur
# l'ennemi. Exemple : « Champ électrique » (foudre) : +3 % par charge de foudre.
class_name AmeliorationDegatsParCumul
extends Amelioration

## Le statut compté sur l'ennemi (ex. les charges de foudre).
@export var statut: Statut
## Dégâts en plus par cumul (0,03 = +3 %).
@export var bonus_par_cumul: float = 0.03


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	if statut != null:
		joueur.bonus_degats_par_cumul[statut] = bonus_par_cumul
