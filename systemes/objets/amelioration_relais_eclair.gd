# amelioration_relais_eclair.gd
# Amélioration « Kirin 2 » (élément combiné Aquafulgur, étape 204, après Kirin).
# Chaque ÉCLAIR du joueur (30 dégâts + 1 charge de foudre : celui des orbes de Kirin, de
# Mjölnir...) passe d'abord par une orbe d'eau, la plus proche de son point de départ, aussi
# loin soit-elle : il lui donne 1 charge de foudre. Puis il repart de l'orbe vers l'ennemi le
# plus proche du JOUEUR (et plus vers sa cible d'origine).
# Une orbe qui atteint 3 charges lance à son tour un éclair (qui passe par une autre orbe...).
# Ce fichier ne contient que les RÉGLAGES : c'est l'éclair (acteurs/effets/eclair.gd) qui
# regarde si le joueur a cette carte.
class_name AmeliorationRelaisEclair
extends Amelioration

## Charges de foudre données à l'orbe par laquelle passe l'éclair.
@export var charges_donnees: int = 1


# La carte Kirin 2 du joueur (null s'il ne l'a pas).
static func de(joueur: Joueur) -> AmeliorationRelaisEclair:
	if not is_instance_valid(joueur):
		return null
	for objet in joueur.objets:
		if objet is AmeliorationRelaisEclair:
			return objet as AmeliorationRelaisEclair
	return null
