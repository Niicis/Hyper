# amelioration_recharge_victoire.gd
# Amélioration : chaque ennemi vaincu par le joueur raccourcit l'attente de sa spéciale.
# Exemple : « Récupération » (1 s de moins par ennemi vaincu).
class_name AmeliorationRechargeVictoire
extends Amelioration

## Secondes retirées à l'attente de la spéciale, à chaque ennemi vaincu.
@export var secondes: float = 1.0


func quand_ennemi_vaincu(joueur: Joueur, _ennemi: Node3D) -> void:
	joueur.combat.recharge_speciale = maxf(joueur.combat.recharge_speciale - secondes, 0.0)
