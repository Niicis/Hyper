# experience.gd
# Un composant qui donne au joueur de l'expérience et des niveaux.
# Chaque ennemi vaincu rapporte de l'expérience ; quand la jauge est pleine,
# le joueur monte de niveau et le HUD lui propose de choisir un bonus.
# Courbe (étape 232, demande du 07/12/2026) : comme avant jusqu'au niveau 13 (20, 40, 60...),
# puis chaque niveau demande 10 % de plus qu'avec l'ancienne courbe, en s'ajoutant
# (× 1,1, puis × 1,21...) : environ le niveau 30 à la fin du monde 5 (voir docs/DESIGN.md).
class_name Experience
extends Node

signal experience_changee(actuelle: float, necessaire: float, niveau: int)
signal niveau_gagne(niveau: int)

## Expérience nécessaire pour passer du niveau 1 au niveau 2.
@export var experience_base: float = 20.0
## Expérience demandée en plus à chaque nouveau niveau (20, puis 40, puis 60...).
@export var experience_par_niveau: float = 20.0
## À partir de ce niveau, chaque niveau devient plus long que l'ancienne courbe...
@export var niveau_debut_croissance: int = 13
## ... de cette part en plus, qui se cumule à chaque niveau (0,1 : × 1,1, puis × 1,21...).
@export var croissance_par_niveau: float = 0.1
## Points de vie maximum gagnés à chaque nouveau niveau (rendus tout de suite).
@export var vie_par_niveau: float = 5.0

var niveau: int = 1
var actuelle: float = 0.0


# L'expérience à atteindre pour passer au niveau suivant.
func necessaire() -> float:
	return necessaire_au_niveau(niveau)


# L'expérience à atteindre pour passer d'un niveau donné au suivant (ex. niveau 13 : 260 ;
# niveau 14 : 280 × 1,1 = 308 ; niveau 20 : 400 × 1,1^7 = 779 ; niveau 29 : 580 × 1,1^16 = 2665).
func necessaire_au_niveau(un_niveau: int) -> float:
	var de_base := experience_base + experience_par_niveau * (un_niveau - 1)
	# pow(a, b) = a multiplié b fois par lui-même (pow(1.1, 2) = 1,21).
	var niveaux_en_plus := maxi(un_niveau - niveau_debut_croissance, 0)
	return de_base * pow(1.0 + croissance_par_niveau, niveaux_en_plus)


func gagner(montant: float) -> void:
	actuelle += montant
	# « while » : tant que la jauge est pleine, on monte de niveau
	# (un gros gain peut faire passer plusieurs niveaux d'un coup).
	while actuelle >= necessaire():
		actuelle -= necessaire()
		niveau += 1
		_gagner_la_vie_du_niveau()
		niveau_gagne.emit(niveau)
	experience_changee.emit(actuelle, necessaire(), niveau)


# Chaque niveau rend le joueur plus solide (demande du 08/12/2026) : + vie_par_niveau PV
# maximum, et autant de PV rendus (pas rendus sous l'anti-soin de M le Maudit).
func _gagner_la_vie_du_niveau() -> void:
	var joueur := get_parent() as Joueur
	if joueur == null or vie_par_niveau <= 0.0:
		return
	var vie := joueur.points_de_vie
	vie.maximum += vie_par_niveau
	if joueur.soigner(vie_par_niveau) <= 0.0:
		# Pas de soin : on prévient quand même la plaque que le maximum a changé.
		vie.points_changes.emit(vie.actuels, vie.maximum)
