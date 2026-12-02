# amelioration_collision.gd
# Amélioration « Collision » (vent) : un ennemi que le joueur déplace (repoussé, attiré) et
# qui heurte aussitôt un mur ou un autre ennemi subit des dégâts (10).
class_name AmeliorationCollision
extends Amelioration

## Dégâts du choc (avant les bonus des effets d'élément).
@export var degats: float = 10.0
## Temps (s) pendant lequel le choc compte, après le déplacement.
@export var duree: float = 0.8


func quand_ennemi_deplace(joueur: Joueur, ennemi: Ennemi) -> void:
	# Un effet d'élément : renforcé par la Maîtrise élémentaire.
	ennemi.armer_collision(degats * joueur.facteur_degats_indirects, duree, joueur)
