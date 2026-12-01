# camera_suiveuse.gd
# Une caméra fixe (elle ne tourne jamais) qui suit une cible en douceur,
# en restant toujours à la même distance au-dessus et derrière elle.
# Elle s'adapte à la forme de l'écran (autoload Ecran) :
# - écran plus large que haut (PC, téléphone couché) : les réglages de la scène ;
# - écran plus haut que large (téléphone debout, « portrait ») : elle regarde plus
#   vers le bas et garde une largeur de vue fixe, pour voir assez loin sur les côtés.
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

@export_group("Écran en portrait")
## Inclinaison vers le bas, en degrés (90 = vue tout à fait de dessus).
@export_range(30.0, 90.0) var inclinaison_portrait: float = 64.0
## Distance entre la caméra et le joueur, en mètres.
@export var distance_portrait: float = 16.0
## Largeur du champ de vision, en degrés (plus grand = on voit plus large).
@export_range(20.0, 120.0) var largeur_vue_portrait: float = 52.0

@export_group("Tremblement")
## Décalage maximal de l'image (en mètres) quand l'écran tremble le plus fort.
@export var amplitude_tremblement: float = 0.35
## Vitesse à laquelle le tremblement s'arrête (plus grand = plus court).
@export var amortissement_tremblement: float = 2.5

# Les réglages « paysage » de la scène, mémorisés au démarrage.
var rotation_paysage: Vector3 = Vector3.ZERO
var champ_paysage: float = 50.0
# Le décalage utilisé en ce moment (paysage ou portrait).
var decalage_actif: Vector3 = Vector3.ZERO
# L'orientation déjà réglée : -1 = pas encore, 0 = paysage, 1 = portrait.
var orientation_reglee: int = -1
# Le tremblement en cours (0 = aucun, 1 = le plus fort) ; il diminue tout seul.
var tremblement: float = 0.0


# _ready() est appelée une seule fois, quand le nœud apparaît dans le jeu.
func _ready() -> void:
	rotation_paysage = rotation
	champ_paysage = fov
	decalage_actif = decalage
	Ecran.disposition_changee.connect(_adapter_a_l_ecran)
	_adapter_a_l_ecran()
	if cible == null:
		push_warning("CameraSuiveuse : aucune cible à suivre, choisis-en une dans l'Inspecteur.")


# Choisit les réglages selon l'orientation de l'écran.
func _adapter_a_l_ecran() -> void:
	# La fenêtre change souvent un peu de taille (barre du navigateur...) :
	# on ne fait rien tant que l'orientation reste la même.
	var orientation := 1 if Ecran.portrait else 0
	if orientation == orientation_reglee:
		return
	orientation_reglee = orientation
	if Ecran.portrait:
		var angle := deg_to_rad(inclinaison_portrait)
		# La caméra est placée sur la ligne qui part du joueur, vers le haut et
		# vers l'arrière, avec cette inclinaison : le joueur reste au centre de l'écran.
		decalage_actif = Vector3(0.0, sin(angle), cos(angle)) * distance_portrait
		rotation = Vector3(-angle, 0.0, 0.0)
		# KEEP_WIDTH : l'angle de vue (fov) règle la LARGEUR vue, pas la hauteur.
		keep_aspect = Camera3D.KEEP_WIDTH
		fov = largeur_vue_portrait
	else:
		decalage_actif = decalage
		rotation = rotation_paysage
		keep_aspect = Camera3D.KEEP_HEIGHT
		fov = champ_paysage
	recentrer()


# Se place directement à la bonne position, sans glisser (au démarrage,
# ou quand le joueur change de salle).
func recentrer() -> void:
	if cible == null:
		return
	global_position = cible.global_position + decalage_actif
	# On prévient Godot que ce saut est voulu, pour qu'il ne l'adoucisse pas.
	reset_physics_interpolation()


# Fait trembler l'image (appelée par l'autoload Ressenti) ; les tremblements s'additionnent.
func secouer(force: float) -> void:
	tremblement = minf(tremblement + force, 1.0)


# Chaque image : l'image est décalée au hasard (h_offset, v_offset : un décalage de la vue,
# sans bouger la caméra elle-même). Le carré du tremblement rend les petits tremblements
# très doux et les gros bien visibles.
func _process(delta: float) -> void:
	if tremblement <= 0.0:
		return
	# delta est ralenti par Engine.time_scale (micro-pause) : on compte en temps réel.
	var vrai_delta := delta / maxf(Engine.time_scale, 0.01)
	tremblement = maxf(tremblement - amortissement_tremblement * vrai_delta, 0.0)
	# (À zéro, la force est nulle : l'image revient à sa place.)
	var force := tremblement * tremblement * amplitude_tremblement
	h_offset = randf_range(-1.0, 1.0) * force
	v_offset = randf_range(-1.0, 1.0) * force


# On suit la cible au même rythme que la physique, pour éviter les tremblements.
func _physics_process(delta: float) -> void:
	if cible == null:
		return
	var position_voulue: Vector3 = cible.global_position + decalage_actif
	# lerp() = « se rapprocher d'une fraction du chemin restant ».
	# À chaque pas, la caméra parcourt une partie de la distance qui la sépare
	# de sa position idéale : rapide quand elle est loin, douce à l'arrivée.
	var poids: float = clampf(douceur * delta, 0.0, 1.0)
	global_position = global_position.lerp(position_voulue, poids)
