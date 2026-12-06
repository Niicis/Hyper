# bonus_general.gd
# Un bonus « général » de montée de niveau : une amélioration simple du personnage
# (vie, dégâts, vitesse, recharge, roulade), sans élément.
# Contrairement aux autres bonus, on peut le prendre plusieurs fois (autant
# qu'on veut, sauf si « prises_max » le limite) : chaque prise s'ajoute aux précédentes.
# On le trouve derrière la carte « Élément neutre » (ancienne carte « Général », étape 219)
# de la 1re étape de la montée de niveau (voir hud.gd). Chaque prise = +1 niveau neutre.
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
## Le personnage fait une vraie roulade (un tour complet vers l'avant) au lieu d'un pas d'esquive.
@export var roulade_complete: bool = false
## Dégâts subis en moins (0.08 = 8 % de moins). Chaque prise réduit ce qui reste.
@export var protection: float = 0.0
## Combo plus rapide (0.1 = 10 % plus vite). Les prises s'additionnent.
@export var vitesse_combo: float = 0.0
## Attaque chargée prête plus vite (0.25 = il faut maintenir 25 % de temps en moins).
@export var rapidite_charge: float = 0.0
## Or ramassé en plus (0.25 = +25 %).
@export var bonus_or: float = 0.0
## Nombre de prises au plus pendant une partie (0 = sans limite, 1 = une seule fois).
@export var prises_max: int = 0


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
	if roulade_complete:
		joueur.roulade.roulade_complete = true
	joueur.facteur_degats_subis *= 1.0 - protection
	joueur.bonus_vitesse_combo += vitesse_combo
	joueur.facteur_charge *= 1.0 - rapidite_charge
	joueur.facteur_or += bonus_or


func categorie() -> String:
	return Bonus.NOM_NEUTRE


func est_cumulable() -> bool:
	return prises_max != 1


# Proposé tant qu'on ne l'a pas pris « prises_max » fois (toujours, si 0).
func est_disponible(joueur: Joueur) -> bool:
	return prises_max <= 0 or joueur.bonus_obtenus.count(self) < prises_max


func est_general() -> bool:
	return true
