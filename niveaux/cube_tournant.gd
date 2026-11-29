# cube_tournant.gd
# Notre tout premier script ! Il fait tourner sur lui-même le cube
# auquel il est attaché. Il servira juste à vérifier que tout marche :
# à l'étape 2, le cube sera remplacé par le personnage.

# « extends » indique sur quel type de nœud ce script se branche.
# Ici, un MeshInstance3D : un nœud qui affiche une forme en 3D.
# Notre script hérite donc de tout ce que sait faire ce nœud
# (s'afficher, se déplacer, tourner...).
extends MeshInstance3D

# Vitesse de rotation, en tours par seconde.
# « @export » fait apparaître la variable dans l'Inspecteur de Godot :
# on peut la régler à la souris, sans toucher au code.
# « : float » précise que c'est un nombre à virgule.
@export var tours_par_seconde: float = 0.25


# _process() est appelée automatiquement par Godot à chaque image
# affichée (environ 60 fois par seconde).
# « delta » = temps écoulé depuis l'image précédente, en secondes
# (environ 0,016). En multipliant par delta, le cube tourne à la même
# vitesse sur un ordinateur rapide ou lent.
func _process(delta: float) -> void:
	# TAU = un tour complet exprimé en radians (environ 6,28).
	# Angle à ajouter à cette image = tours/seconde × un tour × secondes écoulées.
	rotate_y(tours_par_seconde * TAU * delta)
