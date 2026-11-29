# camera_suiveuse.gd
# Une caméra fixe (elle ne tourne jamais) qui suit une cible en douceur,
# en restant toujours à la même distance au-dessus et derrière elle.
class_name CameraSuiveuse
extends Camera3D

# La cible à suivre (le joueur). Se règle dans l'Inspecteur.
@export var cible: Node3D

# Position de la caméra par rapport à la cible, en mètres :
# 12 m au-dessus et 9 m « derrière » (vers le bas de l'écran).
@export var decalage: Vector3 = Vector3(0.0, 12.0, 9.0)

# Rapidité du suivi. Plus c'est grand, plus la caméra colle à la cible ;
# plus c'est petit, plus elle « traîne » derrière avec souplesse.
@export var douceur: float = 5.0


# _ready() est appelée une seule fois, quand le nœud apparaît dans le jeu.
func _ready() -> void:
	if cible == null:
		push_warning("CameraSuiveuse : aucune cible à suivre, choisis-en une dans l'Inspecteur.")
		return
	recentrer()


# Se place directement à la bonne position, sans glisser (au démarrage,
# ou quand le joueur change de salle).
func recentrer() -> void:
	if cible == null:
		return
	global_position = cible.global_position + decalage
	# On prévient Godot que ce saut est voulu, pour qu'il ne l'adoucisse pas.
	reset_physics_interpolation()


# On suit la cible au même rythme que la physique, pour éviter les tremblements.
func _physics_process(delta: float) -> void:
	if cible == null:
		return
	var position_voulue: Vector3 = cible.global_position + decalage
	# lerp() = « se rapprocher d'une fraction du chemin restant ».
	# À chaque pas, la caméra parcourt une partie de la distance qui la sépare
	# de sa position idéale : rapide quand elle est loin, douce à l'arrivée.
	var poids: float = clampf(douceur * delta, 0.0, 1.0)
	global_position = global_position.lerp(position_voulue, poids)
