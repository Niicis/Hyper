# mare_serpent.gd
# Une MARE DE LAVE du Serpent des braises (Volcan, étape 254), posée au sol (une FrappeAuSol
# qui dure) :
# - un CRACHAT : une boule de magma part de sa gueule (« depart ») et vole jusqu'au cercle
#   annoncé ; à l'impact, ceux qui sont dessus sont touchés ;
# - le PLONGEON : la lave BOUILLONNE (des bulles) là où il va ressortir, puis il jaillit ;
# - puis une mare de lave RESTE « duree_mare » secondes : le héros de CET appareil qui marche
#   dedans reçoit des Brûlures (pas en roulade). Le serpent plonge et nage sous la lave.
# L'EAU la DURCIT (durcir) : elle devient de l'obsidienne noire, sans danger ; le serpent qui
# veut en sortir s'y cogne la tête (SerpentBraises). Un coup d'eau du joueur qui touche la mare
# la durcit (CombatJoueur, groupe des frappables au sol), et l'eau posée sur le serpent durcit
# les mares autour de lui.
# Coop : chaque téléphone a sa copie (même classe), qui brûle SON héros.
class_name MareSerpent
extends FrappeAuSol

const GROUPE: StringName = &"mares_serpent"
const COULEUR_LAVE := Color(1.0, 0.42, 0.06)
const ELEMENT_EAU: Element = preload("res://donnees/elements/eau.tres")
const SCENE_VAPEUR: PackedScene = preload("res://acteurs/effets/sorts/fumee_substitution.tscn")
# Les Brûlures sont posées toutes les INTERVALLE_BRULURE s.
const INTERVALLE_BRULURE: float = 0.5
# Elle s'efface pendant ce temps (s), à la fin.
const FONDU: float = 0.8
# La boule d'un crachat monte jusqu'à cette hauteur (m) au milieu de son vol.
const HAUTEUR_VOL: float = 4.0

static var _image_lave: GradientTexture2D = null
static var _image_obsidienne: GradientTexture2D = null

## Crachat : la boule part de ce point (vide = pas de boule).
var depart: Vector3 = Vector3.INF
## Temps (s) pendant lequel la mare reste après l'impact (0 = pas de mare).
var duree_mare: float = 12.0
## L'élément posé à ceux qui marchent dedans (le feu : des Brûlures).
var element: Element = null
## Le plongeon : la lave bouillonne pendant l'annonce (le serpent arrive par en dessous).
var bouillonne: bool = false

var durcie: bool = false
var temps_avant_brulure: float = 0.0
var mare: MeshInstance3D = null
var boule: MeshInstance3D = null
var bulles: CPUParticles3D = null
var materiau_mare := StandardMaterial3D.new()


func _ready() -> void:
	add_to_group(GROUPE)
	add_to_group(GROUPE_FRAPPABLES)
	duree_effacement = maxf(duree_mare, 0.35)
	super()
	_creer_la_mare()
	if depart != Vector3.INF:
		_creer_la_boule()
	if bouillonne:
		_creer_les_bulles()


func _teinte_impact() -> Color:
	return COULEUR_LAVE


func reglages_coop() -> Dictionary:
	return {
		"depart": depart,
		"duree": duree_mare,
		"element": element.resource_path if element != null else "",
		"bouillonne": bouillonne,
	}


func appliquer_reglages_coop(reglages: Dictionary) -> void:
	depart = reglages.get("depart", depart) as Vector3
	duree_mare = float(reglages.get("duree", duree_mare))
	bouillonne = bool(reglages.get("bouillonne", false))
	var chemin := str(reglages.get("element", ""))
	if not chemin.is_empty():
		element = load(chemin) as Element


# Une nouvelle mare de « source » (le serpent), posée à « lieu » (au sol) dans « parent » :
# « attaque_mare » = les dégâts de l'impact (null = aucun), puis une mare de « duree » s.
# « depart_mare » : un crachat (la boule part de là) ; « bouillonne_mare » : le plongeon.
static func poser(
	source_mare: Ennemi, parent: Node, lieu: Vector3, attaque_mare: Attaque, rayon_mare: float,
	delai_mare: float, duree: float, depart_mare: Vector3 = Vector3.INF, bouillonne_mare: bool = false
) -> MareSerpent:
	var mare_posee := MareSerpent.new()
	mare_posee.depart = depart_mare
	mare_posee.bouillonne = bouillonne_mare
	# Seul le serpent qui jaillit secoue l'écran (pas chaque crachat).
	mare_posee.secousse = bouillonne_mare
	mare_posee.source = source_mare
	mare_posee.attaque = attaque_mare
	mare_posee.element = source_mare.get("element_feu") as Element
	mare_posee.rayon = rayon_mare
	mare_posee.delai = delai_mare
	mare_posee.duree_mare = duree
	mare_posee.couleur = COULEUR_LAVE
	mare_posee.top_level = true
	mare_posee.position = Vector3(lieu.x, source_mare.global_position.y, lieu.z)
	parent.add_child(mare_posee)
	return mare_posee


# Y a-t-il une mare DURCIE sous ce point (vu de dessus) ?
static func durcie_sous(arbre: SceneTree, point: Vector3) -> bool:
	for noeud in arbre.get_nodes_in_group(GROUPE):
		var mare_testee := noeud as MareSerpent
		if mare_testee != null and mare_testee.durcie \
				and mare_testee._distance_a_plat(point) <= mare_testee.rayon + MARGE_CORPS:
			return true
	return false


# Durcit les mares (qui ont pris) à moins de « distance » m de ce point. Renvoie leur nombre.
static func durcir_autour(arbre: SceneTree, point: Vector3, distance: float) -> int:
	var nombre := 0
	for noeud in arbre.get_nodes_in_group(GROUPE):
		var mare_testee := noeud as MareSerpent
		if mare_testee == null or mare_testee.durcie or not mare_testee.a_frappe:
			continue
		if mare_testee._distance_a_plat(point) <= distance + mare_testee.rayon:
			mare_testee.durcir()
			nombre += 1
	return nombre


# Un coup du joueur qui la touche (CombatJoueur) : de l'eau la durcit.
func frapper(attaque_recue: Attaque) -> void:
	if attaque_recue != null and attaque_recue.elements.has(ELEMENT_EAU) and a_frappe:
		durcir()


# L'eau : la lave refroidit en obsidienne (de la vapeur), elle ne brûle plus.
func durcir() -> void:
	if durcie or duree_mare <= 0.0:
		return
	durcie = true
	remove_from_group(GROUPE_FRAPPABLES)
	EffetPonctuel.creer(SCENE_VAPEUR, get_parent(), global_position, rayon, Color(0.85, 0.85, 0.9))
	ChiffreDegats.afficher_texte(self, "Durcie !", Color(0.7, 0.75, 0.95))
	materiau_mare.albedo_texture = _image_d_obsidienne()


# La boule du crachat vole en cloche, de la gueule jusqu'au centre du cercle.
func _pendant_l_annonce(ecoule: float) -> void:
	if boule != null:
		var t := clampf(ecoule / maxf(delai, 0.01), 0.0, 1.0)
		var de := depart - global_position
		boule.position = de.lerp(Vector3.ZERO, t) + Vector3.UP * (HAUTEUR_VOL * 4.0 * t * (1.0 - t) + 0.3)
		boule.visible = true
	if bulles != null and not bulles.emitting:
		bulles.emitting = true


func _frapper() -> void:
	if boule != null:
		boule.visible = false
	if bulles != null:
		bulles.emitting = false
	super()
	if duree_mare > 0.0:
		mare.visible = true


# Après l'impact : la mare reste, brûle ceux qui marchent dedans, puis s'efface.
func _pendant_l_effacement(fin: float) -> void:
	if duree_mare <= 0.0:
		return
	disque.visible = false
	remplissage.visible = false
	var depuis := fin * duree_effacement
	var reste := duree_effacement - depuis
	var apparition := clampf(depuis / 0.3, 0.0, 1.0)
	mare.scale = Vector3(lerpf(0.5, 1.0, apparition), 1.0, lerpf(0.5, 1.0, apparition))
	var opacite := clampf(reste / FONDU, 0.0, 1.0)
	# La lave palpite doucement (l'obsidienne, non).
	var palpitation := 0.0 if durcie else 0.08 * sin(depuis * 5.0)
	materiau_mare.albedo_color.a = (0.9 + palpitation) * opacite
	if durcie or reste <= FONDU:
		return
	temps_avant_brulure -= get_physics_process_delta_time()
	if temps_avant_brulure <= 0.0:
		temps_avant_brulure = INTERVALLE_BRULURE
		_bruler()


# Le héros de CET appareil (pas les doublures du serveur en coop), s'il est dedans, brûle.
func _bruler() -> void:
	if element == null or element.statut == null:
		return
	var lanceur: Ennemi = source if is_instance_valid(source) else null
	for noeud in get_tree().get_nodes_in_group(Ennemi.GROUPE_CIBLES):
		var heros := noeud as Joueur
		if heros == null or not heros.peut_etre_touche():
			continue
		if _distance_a_plat(heros.global_position) <= rayon:
			heros.statuts.appliquer(element.statut, lanceur, element, 1)


# La mare : un disque de lave (cachée jusqu'à l'impact).
func _creer_la_mare() -> void:
	materiau_mare.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_mare.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_mare.albedo_texture = _image_de_lave()
	materiau_mare.albedo_color = Color(1.0, 1.0, 1.0, 0.9)
	var forme := PlaneMesh.new()
	forme.size = Vector2(rayon * 2.2, rayon * 2.2)
	mare = MeshInstance3D.new()
	mare.mesh = forme
	mare.material_override = materiau_mare
	mare.position.y = 0.07
	mare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mare.visible = false
	add_child(mare)


# La boule de magma du crachat (une sphère orange qui brille).
func _creer_la_boule() -> void:
	var forme := SphereMesh.new()
	forme.radius = 0.4
	forme.height = 0.8
	forme.radial_segments = 8
	forme.rings = 4
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.albedo_color = COULEUR_LAVE.lightened(0.25)
	boule = MeshInstance3D.new()
	boule.mesh = forme
	boule.material_override = materiau
	boule.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	boule.visible = false
	add_child(boule)


# Les bulles du plongeon : des boules de lave qui montent du cercle.
func _creer_les_bulles() -> void:
	bulles = CPUParticles3D.new()
	var forme := SphereMesh.new()
	forme.radius = 0.12
	forme.height = 0.24
	forme.radial_segments = 6
	forme.rings = 3
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.albedo_color = COULEUR_LAVE
	forme.material = materiau
	bulles.mesh = forme
	bulles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bulles.amount = 24
	bulles.lifetime = 0.6
	bulles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bulles.emission_sphere_radius = rayon * 0.7
	bulles.direction = Vector3.UP
	bulles.spread = 15.0
	bulles.gravity = Vector3(0.0, -4.0, 0.0)
	bulles.initial_velocity_min = 1.5
	bulles.initial_velocity_max = 3.0
	bulles.scale_amount_min = 0.6
	bulles.scale_amount_max = 1.4
	# Éteintes AVANT d'entrer dans l'arbre (elles émettent pendant l'annonce seulement).
	bulles.emitting = false
	bulles.position = Vector3(0.0, 0.05, 0.0)
	add_child(bulles)


# L'image de l'obsidienne : une pierre noire et violette, avec un reflet plus clair au bord.
static func _image_d_obsidienne() -> GradientTexture2D:
	if _image_obsidienne == null:
		_image_obsidienne = _degrade_rond(PackedColorArray([
			Color(0.1, 0.08, 0.14, 1.0),
			Color(0.16, 0.12, 0.22, 1.0),
			Color(0.3, 0.26, 0.4, 1.0),
			Color(0.12, 0.1, 0.15, 1.0),
			Color(0.08, 0.06, 0.1, 0.0),
		]))
	return _image_obsidienne


# L'image de la lave : jaune au centre, orange, un bord de croûte sombre, puis transparent
# (partagée par toutes les mares).
static func _image_de_lave() -> GradientTexture2D:
	if _image_lave == null:
		_image_lave = _degrade_rond(PackedColorArray([
			Color(1.0, 0.85, 0.3, 1.0),
			Color(1.0, 0.45, 0.08, 1.0),
			Color(0.75, 0.18, 0.04, 1.0),
			Color(0.18, 0.07, 0.05, 1.0),
			Color(0.1, 0.05, 0.04, 0.0),
		]))
	return _image_lave


# Un dégradé rond de 5 couleurs (du centre vers le bord).
static func _degrade_rond(couleurs: PackedColorArray) -> GradientTexture2D:
	var degrade := Gradient.new()
	degrade.offsets = PackedFloat32Array([0.0, 0.45, 0.8, 0.92, 1.0])
	degrade.colors = couleurs
	var image := GradientTexture2D.new()
	image.gradient = degrade
	image.fill = GradientTexture2D.FILL_RADIAL
	image.fill_from = Vector2(0.5, 0.5)
	image.fill_to = Vector2(1.0, 0.5)
	image.width = 64
	image.height = 64
	return image
