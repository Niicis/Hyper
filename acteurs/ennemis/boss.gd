# boss.gd
# Le mini-boss de fin de partie. Il « hérite » de l'ennemi de base
# (extends Ennemi) : il poursuit, prépare, frappe, porte des statuts... comme lui.
# Ce qui change, c'est qu'il a DEUX attaques et qu'il choisit selon la distance :
# - proche : un balayage circulaire tout autour de lui ;
# - loin : une charge en ligne droite (avec un temps de recharge entre deux charges).
# Le reste de sa différence est dans sa scène (boss.tscn) : plus grand, beaucoup
# de points de vie, pas interrompu par les coups, et 4 fois plus de cumuls
# nécessaires pour l'étourdir (réglage « Multiplicateur Cumuls » de ses Statuts).
class_name Boss
extends Ennemi

## Attaque utilisée quand le joueur est proche.
@export var attaque_balayage: Attaque
## Attaque utilisée quand le joueur est loin.
@export var attaque_charge: Attaque
## En dessous de cette distance, il balaie.
@export var distance_balayage: float = 3.0
## Au-dessus de cette distance, il peut charger.
@export var distance_charge_min: float = 5.0
## Temps (s) minimum entre deux charges.
@export var recharge_charge: float = 4.0

var temps_avant_charge: float = 2.0


func _physics_process(delta: float) -> void:
	temps_avant_charge = maxf(temps_avant_charge - delta, 0.0)
	# super() : on exécute ensuite tout le comportement normal de l'ennemi.
	super(delta)


# On remplace le choix d'attaque de l'ennemi de base.
func _choisir_attaque(distance: float) -> Attaque:
	if attaque_balayage != null and distance <= distance_balayage:
		return attaque_balayage
	if attaque_charge != null and distance >= distance_charge_min and temps_avant_charge <= 0.0:
		temps_avant_charge = recharge_charge
		return attaque_charge
	return null
