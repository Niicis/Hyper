# objet_force.gd
# Objet : chaque roulade (esquive) donne au joueur 1 cumul d'un statut de renfort, la « Force »
# (donnees/statuts/force.tres : 10 cumuls au plus, perdus 5 s après le dernier gagné).
# La prochaine attaque (arme) ou le prochain sort offensif DÉPENSE tous les cumuls :
# chacun de ses coups fait + 30 % de dégâts par cumul (ex. 3 cumuls : + 90 %).
# Exemple : les « Gantelets de force » (donnees/objets/gantelets_de_force.tres).
class_name ObjetForce
extends Objet

## Le statut gagné à chaque roulade (ses cumuls max et sa durée sont dans son fichier).
@export var statut: Statut
## Dégâts en plus par cumul (0,3 = + 30 %).
@export var bonus_par_cumul: float = 0.3


func debut_roulade(joueur: Joueur) -> void:
	if statut != null:
		joueur.statuts.appliquer(statut, joueur)


# L'attaque qui part dépense toute la Force accumulée.
func quand_attaque_lancee(joueur: Joueur) -> float:
	if statut == null:
		return 1.0
	var cumuls := joueur.statuts.cumuls_de(statut)
	if cumuls <= 0:
		return 1.0
	joueur.statuts.retirer(statut.tag)
	return 1.0 + bonus_par_cumul * cumuls
