# piege.gd
# Un piège posé au sol (le « piège à kunai » de l'arme de jet). Il ne bouge pas :
# une fois armé, il explose dès qu'une cible entre dans sa zone (le cercle au sol).
# S'il ne touche rien, il disparaît au bout d'un moment, ou quand on change de salle.
# « extends Projectile » : c'est une sorte de projectile. Il en reprend l'explosion
# et la fabrication des coups (dégâts, éléments, objets du joueur), et ne remplace
# que ce qui change : il ne vole pas, et il ignore les murs et le sol.
class_name Piege
extends Projectile

## Temps (s) avant que le piège disparaisse s'il n'a rien touché.
@export var duree_de_vie: float = 20.0
## Temps (s) entre la pose et le moment où le piège est prêt à exploser.
@export var delai_armement: float = 0.3

var temps: float = 0.0


func _ready() -> void:
	# super() : on fait d'abord ce que fait le _ready() du Projectile.
	super()
	# Les pièges sont retirés quand on change de salle (voir partie.gd).
	add_to_group(&"pieges")


# Remplace celle du Projectile : le piège reste sur place.
func _physics_process(delta: float) -> void:
	_faire_tourner_la_forme(delta)
	temps += delta
	if temps >= duree_de_vie:
		queue_free()
		return
	if a_touche or temps < delai_armement:
		return
	# get_overlapping_bodies() : les corps qui sont dans la zone en ce moment
	# (même ceux qui y étaient déjà quand le piège a été posé).
	for corps in get_overlapping_bodies():
		if _est_une_cible(corps):
			a_touche = true
			_exploser()
			queue_free()
			return


# Remplace celle du Projectile : le piège surveille lui-même sa zone (ci-dessus)
# et ne réagit ni aux murs ni au sol.
func _quand_un_corps_entre(_corps: Node3D) -> void:
	pass
