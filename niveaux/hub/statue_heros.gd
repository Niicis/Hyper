# statue_heros.gd
# La grande statue en or du héros, au centre du hub (étape 202) : un socle de pierre à
# plusieurs étages, et dessus le chevalier du joueur, figé l'épée levée, tout en or.
# Le modèle est celui du héros, repeint en or (donnees/modeles/statue_heros.tres).
# Il regarde vers le bas de l'écran (la caméra) : son support « Modele » est tourné d'un
# demi-tour dans la scène (étape 222).
# Quand le héros passe derrière la statue (caché à la caméra), elle devient transparente,
# pour qu'on le voie toujours.
class_name StatueHeros
extends StaticBody3D

## Distance (m) derrière la statue où le héros est caché par elle (vu par la caméra),
## et demi-largeur de cette zone.
const PROFONDEUR_CACHEE: float = 6.0
const LARGEUR_CACHEE: float = 2.0
## Vitesse du fondu (opacité gagnée ou perdue par seconde).
const VITESSE_FONDU: float = 3.0

## La fiche du modèle (le chevalier du héros, repeint en or).
@export var modele: DescriptionModele
## La pose figée : une animation du modèle, et l'instant choisi (0 = début, 1 = fin).
@export var pose: String = "Cheer"
@export_range(0.0, 1.0, 0.01) var moment_pose: float = 0.45
## Opacité de la statue quand le héros est derrière (0 = invisible, 1 = pleine).
@export_range(0.0, 1.0, 0.05) var opacite_derriere: float = 0.3
## L'éclat de l'or : force du reflet de la lumière, et de la lueur propre.
@export_range(0.0, 1.0, 0.05) var reflet: float = 0.8
@export_range(0.0, 1.0, 0.05) var lueur: float = 0.2

var anime: ModeleAnime = null
# Les matériaux d'or du modèle, et leur contour (retiré pendant le fondu).
var materiaux_or: Array[BaseMaterial3D] = []
var contours: Array[Material] = []
var opacite: float = 1.0


func _ready() -> void:
	# Le contour du socle : celui des boîtes (sans trou aux bords des étages).
	for forme in $Socle.get_children():
		(forme as MeshInstance3D).material_overlay = StyleToon.contour_boite()
	var support := $Modele as Node3D
	anime = ModeleAnime.creer(support, modele)
	if anime == null:
		return
	anime.montrer_objets("epee")
	_figer()
	_dorer()


func _process(delta: float) -> void:
	var cible := opacite_derriere if _heros_cache() else 1.0
	if is_equal_approx(opacite, cible):
		return
	opacite = move_toward(opacite, cible, VITESSE_FONDU * delta)
	_appliquer_opacite()


# La statue ne bouge pas : on choisit un instant de l'animation et on l'arrête là.
func _figer() -> void:
	var lecteur := anime.lecteur
	if lecteur == null or not lecteur.has_animation(pose):
		return
	lecteur.play(pose, 0.0)
	lecteur.seek(lecteur.get_animation(pose).length * moment_pose, true)
	lecteur.pause()


# Tout en or : le modèle garde son style toon (aplats et contour), avec en plus un reflet
# net de la lumière (comme un métal poli) et une légère lueur dorée.
func _dorer() -> void:
	for materiau in anime.materiaux:
		materiau.specular_mode = BaseMaterial3D.SPECULAR_TOON
		materiau.metallic_specular = reflet
		materiau.emission_enabled = true
		materiau.emission = Color(1.0, 0.78, 0.35)
		materiau.emission_energy_multiplier = lueur
		materiaux_or.append(materiau)
		contours.append(materiau.next_pass)


# Vrai si le héros est juste derrière la statue (plus loin de la caméra, qui regarde
# depuis le sud, c'est-à-dire du côté des z positifs).
func _heros_cache() -> bool:
	var heros := get_tree().get_first_node_in_group(&"joueur") as Node3D
	if heros == null:
		return false
	var ecart := heros.global_position - global_position
	return ecart.z < -0.5 and ecart.z > -PROFONDEUR_CACHEE and absf(ecart.x) < LARGEUR_CACHEE


# Rend la statue plus ou moins transparente. Pendant le fondu, le contour est retiré
# (sinon on le verrait à travers la statue).
func _appliquer_opacite() -> void:
	var transparente := opacite < 0.99
	for i in materiaux_or.size():
		var materiau := materiaux_or[i]
		if transparente:
			materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			materiau.next_pass = null
		else:
			materiau.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			materiau.next_pass = contours[i]
		materiau.albedo_color.a = opacite
