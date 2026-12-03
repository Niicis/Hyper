# amelioration_roulade.gd
# Amélioration de la roulade : elle revient plus vite, et chaque roulade pose un élément
# sur l'ennemi le plus proche. Exemple : le « Pas de l'éclair » (foudre).
class_name AmeliorationRoulade
extends Amelioration

## Le temps pour récupérer une roulade est multiplié par ce nombre (0,7 = 30 % plus rapide).
@export var facteur_recharge: float = 0.7
## L'élément posé (1 cumul) sur l'ennemi le plus proche au début de chaque roulade.
@export var element_pose: Element
## Distance maximale (m) jusqu'à cet ennemi.
@export var portee: float = 10.0


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	joueur.roulade.recharge *= facteur_recharge


func debut_roulade(joueur: Joueur) -> void:
	if element_pose == null:
		return
	var cible := ennemi_le_plus_proche(joueur, portee)
	if cible == null:
		return
	cible.appliquer_element(element_pose, joueur)
	var hauteur := Vector3(0.0, 1.0, 0.0)
	TraitLumineux.eclair(
		joueur.get_parent(), joueur.global_position + hauteur, cible.global_position + hauteur,
		element_pose.couleur
	)
