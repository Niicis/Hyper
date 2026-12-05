# bonus_potion.gd
# Une carte d'élément de la spéciale quand la spéciale choisie est la POTION (étape 215,
# demande du 05/12/2026). Elle remplace la carte de l'Estoc du même élément (« remplace ») :
# elle n'est proposée qu'avec la Potion, et l'Estoc de cet élément ne l'est plus.
# Comme toute carte d'élément, elle pose son élément sur la spéciale (ses cumuls en plus
# aussi), puis elle ajoute ses effets quand le joueur boit :
# - Feu : une zone de feu sous ses pieds, pendant 10 s (« duree_zone ») ;
# - Eau : la Régénération, 2 PV par seconde pendant 10 s (« statut_joueur ») ;
# - Foudre : la Célérité, +20 % de vitesse de déplacement pendant 5 s (« statut_joueur ») ;
# - Vent : les ennemis autour de lui sont repoussés (« rayon_poussee »).
# Les cartes des combinaisons (Njord, Supersub, Vents ardents) font les deux à la fois.
class_name BonusPotion
extends BonusElement

## La carte de l'Estoc qu'elle remplace (ex. Estoc de vent pour la Potion de vent) : elle
## compte comme elle pour les prérequis (Coupe-vent demande l'Estoc de vent ou sa Potion).
@export var remplace: Bonus

@export_group("Effets de la potion")
## Statut posé sur le joueur quand il boit (ex. Régénération, Célérité).
@export var statut_joueur: Statut
## Si plus de 0 : la zone de l'élément (le feu) reste sous le joueur pendant ce temps (s).
@export var duree_zone: float = 0.0
## Si plus de 0 : les ennemis dans ce rayon autour du joueur (m) sont repoussés quand il boit.
## (La potion devient un coup sans dégâts, tout autour de lui, qui porte ses éléments.)
@export var rayon_poussee: float = 0.0


func sorte_de_speciale() -> StringName:
	return &"potion"


func bonus_remplace() -> Bonus:
	return remplace


func appliquer(joueur: Joueur) -> void:
	# D'abord comme toute carte d'élément : l'élément (et ses cumuls en plus) sur la potion.
	super(joueur)
	for attaque in joueur.combat.arme.attaques_de_la_partie(partie):
		if statut_joueur != null and not statut_joueur in attaque.statuts_lanceur:
			attaque.statuts_lanceur.append(statut_joueur)
		attaque.duree_zone_lanceur = maxf(attaque.duree_zone_lanceur, duree_zone)
		if rayon_poussee > 0.0:
			attaque.portee = maxf(attaque.portee, rayon_poussee)
			attaque.angle = 360.0
