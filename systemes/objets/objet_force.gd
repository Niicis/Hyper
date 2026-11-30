# objet_force.gd
# Objet : chaque roulade (esquive) donne au joueur 1 cumul d'un statut de renfort, la « Force »
# (donnees/statuts/force.tres : 10 cumuls au plus, perdus 5 s après le dernier gagné).
# Chaque attaque de l'arme (combo, chargée, spéciale) DÉPENSE un cumul (étape 64 ; avant :
# tous) : ses coups font + 30 % de dégâts. Avec 3 cumuls, les 3 attaques suivantes sont renforcées.
# Les sorts ne la dépensent pas (sauf si « Aussi Les Sorts » est coché).
# Exemple : les « Gantelets de force » (donnees/objets/gantelets_de_force.tres).
class_name ObjetForce
extends Objet

## Le statut gagné à chaque roulade (ses cumuls max et sa durée sont dans son fichier).
@export var statut: Statut
## Dégâts en plus par cumul dépensé (0,3 = + 30 %).
@export var bonus_par_cumul: float = 0.3
## Cumuls dépensés par chaque attaque (0 = tous d'un coup).
@export var cumuls_par_attaque: int = 1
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
	# On dépense un cumul (ou tous, si « Cumuls Par Attaque » vaut 0).
	var depenses := cumuls if cumuls_par_attaque <= 0 else mini(cumuls_par_attaque, cumuls)
	joueur.statuts.retirer_cumuls(statut.tag, depenses)
	return 1.0 + bonus_par_cumul * depenses
