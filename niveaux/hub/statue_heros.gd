# statue_heros.gd
# La grande statue en or du héros, au centre du hub (étape 202) : un socle de pierre à
# plusieurs étages, et dessus le chevalier du joueur, figé l'épée levée, tout en or.
# Le modèle est celui du héros, repeint en or (donnees/modeles/statue_heros.tres).
# Il regarde vers le bas de l'écran (la caméra) : son support « Modele » est tourné d'un
# demi-tour dans la scène (étape 222).
# Quand le héros passe derrière la statue (caché à la caméra), elle devient transparente,
# pour qu'on le voie toujours.
# Étape 249 (le jeu ralentissait quand on passait derrière) : changer la transparence d'un
# matériau oblige Godot à fabriquer un nouveau « shader » (le petit programme de la carte
# graphique), et le jeu se figeait. Maintenant, les matériaux transparents sont préparés à
# l'avance (des copies), dessinés une fois dès l'arrivée au hub, puis simplement échangés.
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
# Leurs copies transparentes (sans contour), préparées à l'avance.
var materiaux_transparents: Array[BaseMaterial3D] = []
# Chaque surface du modèle : [forme, numéro de la surface, matériau opaque, copie transparente].
var surfaces: Array[Array] = []
var opacite: float = 1.0
var transparente: bool = false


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
	_preparer_la_transparence()
	# Échauffement : les copies transparentes sont dessinées 2 images dès l'arrivée (opacité
	# pleine : ça ne se voit pas), pour que leur shader soit fabriqué tout de suite.
	_rendre_transparente(true)
	for _i in 2:
		await get_tree().process_frame
	if opacite >= 0.99:
		_rendre_transparente(false)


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


# Une copie transparente (et sans contour) de chaque matériau d'or, et la liste des surfaces
# du modèle qui les utilisent, pour les échanger d'un coup.
func _preparer_la_transparence() -> void:
	for materiau in materiaux_or:
		var copie := materiau.duplicate() as BaseMaterial3D
		copie.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		copie.next_pass = null
		GardeMateriaux.garder(copie)
		materiaux_transparents.append(copie)
	for forme in anime.formes:
		for index in forme.mesh.get_surface_count():
			var place := materiaux_or.find(forme.get_surface_override_material(index))
			if place >= 0:
				surfaces.append([forme, index, materiaux_or[place], materiaux_transparents[place]])


# Vrai si le héros est juste derrière la statue (plus loin de la caméra, qui regarde
# depuis le sud, c'est-à-dire du côté des z positifs).
func _heros_cache() -> bool:
	var heros := get_tree().get_first_node_in_group(&"joueur") as Node3D
	if heros == null:
		return false
	var ecart := heros.global_position - global_position
	return ecart.z < -0.5 and ecart.z > -PROFONDEUR_CACHEE and absf(ecart.x) < LARGEUR_CACHEE


# Rend la statue plus ou moins transparente. Pendant le fondu, ce sont les copies
# transparentes (sans contour : on le verrait à travers la statue) ; seule leur couleur change.
func _appliquer_opacite() -> void:
	_rendre_transparente(opacite < 0.99)
	for copie in materiaux_transparents:
		copie.albedo_color.a = opacite


# Pose sur le modèle les copies transparentes (vrai) ou les matériaux d'or opaques (faux),
# seulement si ça change.
func _rendre_transparente(oui: bool) -> void:
	if oui == transparente:
		return
	transparente = oui
	for surface in surfaces:
		var forme := surface[0] as MeshInstance3D
		forme.set_surface_override_material(surface[1] as int, surface[3 if oui else 2] as Material)
