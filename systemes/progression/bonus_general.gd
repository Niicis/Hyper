# bonus_general.gd
# Un bonus « général » de montée de niveau : une amélioration simple du personnage
# (vie, dégâts, vitesse, recharge, roulade), sans élément.
# Contrairement aux autres bonus, on peut le prendre autant de fois qu'on veut :
# chaque prise s'ajoute aux précédentes. On le trouve derrière la carte « Général »
# de la 1re étape de la montée de niveau (voir hud.gd).
class_name BonusGeneral
extends Bonus

## Points de vie maximum en plus (le joueur est aussi soigné d'autant).
@export var vie_max: float = 0.0
## Dégâts en plus pour les coups de l'arme (corps à corps et arme de jet ; pas les sorts ni les
## effets des éléments) (0.08 = +8 %).
@export var degats: float = 0.0
## Vitesse de déplacement en plus (0.06 = +6 %).
@export var vitesse: float = 0.0
## Dégâts en plus pour les sorts et les effets « indirects » des éléments : brûlure et autres
## dégâts dans le temps, gouttes, orbes, éclats... (0.15 = +15 %).
@export var degats_indirects: float = 0.0
## Temps de recharge en moins pour la spéciale et le sort (0.08 = 8 % de moins).
## Chaque prise réduit le temps qui reste : la recharge ne tombe jamais à zéro.
@export var recharge: float = 0.0
## Roulade plus rapide (0.2 = 20 % plus vite : même distance, en moins de temps).
## Les prises s'additionnent : +20 %, +40 %...
@export var rapidite_roulade: float = 0.0


func appliquer(joueur: Joueur) -> void:
	if vie_max > 0.0:
		joueur.points_de_vie.maximum += vie_max
		joueur.soigner(vie_max)
	joueur.facteur_degats += degats
	joueur.facteur_degats_indirects += degats_indirects
	joueur.bonus_vitesse += vitesse
	# Ex. deux prises de 8 % : 0,92 × 0,92 = 0,85 (15 % de recharge en moins).
	joueur.facteur_recharge *= 1.0 - recharge
	joueur.roulade.rapidite += rapidite_roulade


func categorie() -> String:
	return "Général"


func est_cumulable() -> bool:
	return true


func est_general() -> bool:
	return true
