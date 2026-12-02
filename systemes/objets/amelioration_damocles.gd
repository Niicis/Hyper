# amelioration_damocles.gd
# Amélioration « Épée de Damoclès » : quand un ennemi reçoit le 3e coup de l'arme du joueur,
# une épée apparaît au-dessus de lui ; au bout de 3 s, elle tombe et lui inflige 100 dégâts.
# Ensuite, le compte repart : 3 nouveaux coups sur lui = une nouvelle épée (une seule à la fois
# par ennemi). Seuls les coups de l'ARME comptent (combo, attaque chargée, spéciale ; au corps
# à corps comme à distance), pas les sorts ni les effets des éléments.
class_name AmeliorationDamocles
extends Amelioration

# Ce qu'on note sur chaque ennemi : ses coups reçus, et l'épée qui le menace.
const META_COUPS: StringName = &"damocles_coups"
const META_EPEE: StringName = &"damocles_epee"

## Nombre de coups de l'arme sur un même ennemi pour faire apparaître l'épée.
@export var coups_necessaires: int = 3
## Temps (s) avant que l'épée tombe.
@export var delai: float = 3.0
## Dégâts de l'épée (fixes).
@export var degats: float = 100.0


func quand_coup_porte(joueur: Joueur, ennemi: Ennemi, coup: Coup) -> void:
	# Partie -1 : un sort ou un effet d'élément (et l'épée elle-même) : on ne compte pas.
	if coup.partie < 0 or ennemi.etat == Ennemi.Etat.MORT:
		return
	# Une épée le menace déjà : on attend qu'elle tombe.
	if is_instance_valid(ennemi.get_meta(META_EPEE, null)):
		return
	var coups: int = int(ennemi.get_meta(META_COUPS, 0)) + 1
	if coups < coups_necessaires:
		ennemi.set_meta(META_COUPS, coups)
		return
	ennemi.set_meta(META_COUPS, 0)
	ennemi.set_meta(META_EPEE, EpeeDamocles.suspendre(ennemi, joueur, degats, delai))
