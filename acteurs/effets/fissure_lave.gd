# fissure_lave.gd
# La fissure de lave laissée par le Marteau de forge du Roi des cendres (Volcan, étape 239) :
# une crevasse rougeoyante qui part de lui, droit devant, et reste quelques secondes.
# Elle ne fait pas de dégâts tout de suite : toutes les « intervalle » secondes, elle pose des
# Brûlures (le statut de « element ») sur le joueur et ses alliés qui marchent dessus
# (pas pendant une roulade : on peut la franchir en roulant).
# Elle est dans le groupe des effets de sa « source » : elle disparaît si le Roi est vaincu.
# Tout est fabriqué par le code (des boîtes plates, quelques braises).
class_name FissureLave
extends Node3D

# La fissure est faite de tronçons un peu décalés (elle zigzague).
const NOMBRE_TRONCONS: int = 6
# Temps (s) pour s'ouvrir sur toute sa longueur, et pour s'effacer à la fin.
const DUREE_OUVERTURE: float = 0.25
const DUREE_EFFACEMENT: float = 0.5
# Une cible est « dessus » si elle est à moins de la demi-largeur + cette marge du milieu.
const MARGE_CORPS: float = 0.25
const COULEUR_BORD := Color(0.12, 0.04, 0.03, 0.85)
const COULEUR_LAVE := Color(1.0, 0.42, 0.06, 0.9)

## Le Roi des cendres qui l'a ouverte (ses dégâts dans le temps suivent les siens).
var source: Ennemi = null
## L'élément posé (le feu : son statut est la Brûlure).
var element: Element = null
## Cumuls posés à chaque fois.
var cumuls: int = 1
var longueur: float = 6.0
var largeur: float = 1.6
var duree: float = 6.0
var intervalle: float = 0.5

var temps: float = 0.0
var temps_avant_brulure: float = 0.0
var troncons: Array[Node3D] = []
var materiau_bord := StandardMaterial3D.new()
var materiau_lave := StandardMaterial3D.new()


func _ready() -> void:
	if source != null:
		add_to_group(Ennemi.GROUPE_EFFETS)
	for materiau: StandardMaterial3D in [materiau_bord, materiau_lave]:
		materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_bord.albedo_color = COULEUR_BORD
	materiau_lave.albedo_color = COULEUR_LAVE
	# Les tronçons, de lui vers l'avant (axe -Z) : un bord sombre et un cœur de lave.
	var pas := longueur / NOMBRE_TRONCONS
	for i in NOMBRE_TRONCONS:
		var troncon := Node3D.new()
		var ecart := randf_range(-0.2, 0.2) * largeur
		troncon.position = Vector3(ecart, 0.0, -pas * (i + 0.5))
		troncon.rotation.y = randf_range(-0.25, 0.25)
		troncon.add_child(_plaque(Vector3(largeur, 0.01, pas * 1.15), 0.035, materiau_bord))
		troncon.add_child(_plaque(Vector3(largeur * 0.45, 0.01, pas * 1.05), 0.05, materiau_lave))
		troncon.visible = false
		add_child(troncon)
		troncons.append(troncon)
	_ajouter_braises()


func _physics_process(delta: float) -> void:
	temps += delta
	# Elle s'ouvre peu à peu, de lui vers l'avant.
	var ouverts := ceili(clampf(temps / DUREE_OUVERTURE, 0.0, 1.0) * NOMBRE_TRONCONS)
	for i in troncons.size():
		troncons[i].visible = i < ouverts
	# La lave palpite, puis tout s'efface à la fin.
	var fin := clampf((temps - (duree - DUREE_EFFACEMENT)) / DUREE_EFFACEMENT, 0.0, 1.0)
	materiau_lave.albedo_color.a = (0.75 + 0.2 * sin(temps * 6.0)) * (1.0 - fin)
	materiau_bord.albedo_color.a = COULEUR_BORD.a * (1.0 - fin)
	if temps >= duree:
		queue_free()
		return
	temps_avant_brulure -= delta
	if temps_avant_brulure <= 0.0 and fin <= 0.0:
		temps_avant_brulure = intervalle
		_bruler()


# Pose ses Brûlures sur le joueur et ses alliés qui sont sur la fissure.
func _bruler() -> void:
	if element == null or element.statut == null:
		return
	var lanceur: Ennemi = source if is_instance_valid(source) else null
	for groupe: StringName in [Ennemi.GROUPE_CIBLES, Ennemi.GROUPE_ALLIES]:
		for noeud in get_tree().get_nodes_in_group(groupe):
			var cible := noeud as Node3D
			if cible == null or not _est_dessus(cible.global_position):
				continue
			if cible.has_method("peut_etre_touche") and not cible.call("peut_etre_touche"):
				continue
			var statuts := cible.get("statuts") as Statuts
			if statuts != null:
				statuts.appliquer(element.statut, lanceur, element, cumuls)


# Ce point est-il sur la fissure ? (Vu de dessus, dans le repère de la fissure.)
func _est_dessus(point: Vector3) -> bool:
	var local := to_local(point)
	return local.z <= 0.0 and local.z >= -longueur and absf(local.x) <= largeur / 2.0 + MARGE_CORPS


func _plaque(taille: Vector3, hauteur: float, materiau: Material) -> MeshInstance3D:
	var forme := BoxMesh.new()
	forme.size = taille
	var plaque := MeshInstance3D.new()
	plaque.mesh = forme
	plaque.material_override = materiau
	plaque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plaque.position.y = hauteur
	return plaque


# Des braises qui montent de la fissure (des petits points lumineux).
func _ajouter_braises() -> void:
	var braises := CPUParticles3D.new()
	var forme := QuadMesh.new()
	forme.size = Vector2(0.14, 0.14)
	forme.material = MateriauxEffets.materiau_lumineux(
		MateriauxEffets.image_ronde(), Color(1.0, 0.55, 0.15, 0.9), true, true
	)
	braises.mesh = forme
	braises.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	braises.amount = 18
	braises.lifetime = 1.0
	braises.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	braises.emission_box_extents = Vector3(largeur * 0.3, 0.05, longueur / 2.0)
	braises.direction = Vector3.UP
	braises.spread = 20.0
	braises.gravity = Vector3(0.0, 1.2, 0.0)
	braises.initial_velocity_min = 0.4
	braises.initial_velocity_max = 1.2
	# Placé AVANT d'entrer dans l'arbre : il émet dès qu'il y entre.
	braises.position = Vector3(0.0, 0.1, -longueur / 2.0)
	add_child(braises)
