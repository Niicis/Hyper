# amelioration_soif_de_sang.gd
# Amélioration « Soif de sang » : tous les 3 coups de l'arme qui touchent un ennemi, le joueur
# regagne 1 % de sa vie maximum, plus 10 % des dégâts du coup qui déclenche le soin.
# Seuls les coups de l'ARME comptent (combo, attaque chargée, spéciale ; au corps à corps comme
# à distance), pas les sorts ni les effets des éléments. Un coup qui achève l'ennemi compte aussi.
class_name AmeliorationSoifDeSang
extends Amelioration

const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)
# On note le compte des coups sur le joueur (pas sur la ressource, qui est partagée d'une
# partie à l'autre).
const META_COUPS: StringName = &"soif_de_sang_coups"

## Nombre de coups de l'arme pour déclencher un soin.
@export var coups_necessaires: int = 3
## Part de la vie maximum rendue (0,01 = 1 %).
@export var part_vie_max: float = 0.01
## Part des dégâts du coup déclencheur rendue en plus (0,1 = 10 %).
@export var part_degats: float = 0.1


func quand_coup_porte(joueur: Joueur, _ennemi: Ennemi, coup: Coup) -> void:
	# Partie -1 : un sort ou un effet d'élément : on ne compte pas.
	if coup.partie < 0 or coup.par_sort:
		return
	var coups: int = int(joueur.get_meta(META_COUPS, 0)) + 1
	if coups < coups_necessaires:
		joueur.set_meta(META_COUPS, coups)
		return
	joueur.set_meta(META_COUPS, 0)
	var soin := joueur.points_de_vie.maximum * part_vie_max + coup.degats * part_degats
	var rendu := joueur.soigner(soin)
	if rendu > 0.0:
		ChiffreDegats.afficher(joueur, rendu, COULEUR_SOIN)
