# objet_force.gd
# Objet : chaque roulade (esquive) donne au joueur 1 cumul d'un statut de renfort, la « Force »
# (donnees/statuts/force.tres : 10 cumuls au plus, perdus 5 s après le dernier gagné).
# La prochaine attaque de l'arme (combo, chargée, spéciale) DÉPENSE tous les cumuls :
# chacun de ses coups fait + 30 % de dégâts par cumul (ex. 3 cumuls : + 90 %).
# Les sorts ne la dépensent pas (sauf si « Aussi Les Sorts » est coché).
# Exemple : les « Gantelets de force » (donnees/objets/gantelets_de_force.tres).
class_name ObjetForce
extends Objet

## Le statut gagné à chaque roulade (ses cumuls max et sa durée sont dans son fichier).
@export var statut: Statut
## Dégâts en plus par cumul (0,3 = + 30 %).
@export var bonus_par_cumul: float = 0.3
## Si coché : les sorts offensifs dépensent aussi la Force (sinon, seulement les attaques).
@export var aussi_les_sorts: bool = false


func debut_roulade(joueur: Joueur) -> void:
	if statut != null:
		joueur.statuts.appliquer(statut, joueur)


# L'attaque qui part dépense toute la Force accumulée (un sort, non : la Force reste).
func quand_attaque_lancee(joueur: Joueur, par_sort: bool) -> float:
	if statut == null or (par_sort and not aussi_les_sorts):
		return 1.0
	var cumuls := joueur.statuts.cumuls_de(statut)
	if cumuls <= 0:
		return 1.0
	joueur.statuts.retirer(statut.tag)
	return 1.0 + bonus_par_cumul * cumuls
