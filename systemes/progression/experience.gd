# experience.gd
# Un composant qui donne au joueur de l'expérience et des niveaux.
# Chaque ennemi vaincu rapporte de l'expérience ; quand la jauge est pleine,
# le joueur monte de niveau et le HUD lui propose de choisir un bonus.
class_name Experience
extends Node

signal experience_changee(actuelle: float, necessaire: float, niveau: int)
signal niveau_gagne(niveau: int)

## Expérience nécessaire pour passer du niveau 1 au niveau 2.
@export var experience_base: float = 20.0
## Expérience demandée en plus à chaque nouveau niveau (20, puis 40, puis 60...).
@export var experience_par_niveau: float = 20.0

var niveau: int = 1
var actuelle: float = 0.0


# L'expérience à atteindre pour passer au niveau suivant.
func necessaire() -> float:
	return experience_base + experience_par_niveau * (niveau - 1)


func gagner(montant: float) -> void:
	actuelle += montant
	# « while » : tant que la jauge est pleine, on monte de niveau
	# (un gros gain peut faire passer plusieurs niveaux d'un coup).
	while actuelle >= necessaire():
		actuelle -= necessaire()
		niveau += 1
		niveau_gagne.emit(niveau)
	experience_changee.emit(actuelle, necessaire(), niveau)
