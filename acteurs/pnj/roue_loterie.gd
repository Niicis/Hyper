# roue_loterie.gd
# La grande roue de la Loterie (étape 200) : une roue de foire colorée, posée sur une estrade,
# avec une aiguille en haut, des ampoules qui clignotent et un panneau « LA LOTERIE ».
# Elle est construite ici, en code (formes simples : cylindres, boîtes, tore), à partir de la
# liste des lots (« remplir »). « tourner(index) » la fait tourner plusieurs tours, puis ralentir
# jusqu'à s'arrêter sur ce lot ; le signal « arretee » prévient à la fin.
# La roue est un peu penchée vers l'arrière pour bien se voir avec la caméra du jeu (vue de haut).
class_name RoueLoterie
extends StaticBody3D

signal arretee(index: int)

const RAYON: float = 1.5
## La hauteur du centre de la roue (son axe).
const HAUTEUR_CENTRE: float = 2.15
## L'inclinaison de la roue vers l'arrière (en degrés), pour la caméra vue de haut.
const INCLINAISON: float = 28.0
const NOMBRE_AMPOULES: int = 14
## Couleurs des parties de la roue.
const COULEUR_OR: Color = Color(0.98, 0.76, 0.26)
const COULEUR_BOIS: Color = Color(0.36, 0.2, 0.1)
const COULEUR_ESTRADE: Color = Color(0.62, 0.1, 0.13)
const COULEUR_AIGUILLE: Color = Color(0.92, 0.12, 0.12)
const COULEUR_AMPOULE: Color = Color(1.0, 0.92, 0.55)
const COULEUR_AMPOULE_ETEINTE: Color = Color(1.0, 0.55, 0.25)

## Durée d'un tirage (en secondes) et nombre de tours au moins.
@export var duree_tirage: float = 4.5
@export var tours: int = 5

var nombre_lots: int = 0
var en_rotation: bool = false
# Le pivot penché (toute la tête de la roue) et le disque qui tourne.
var pivot: Node3D = null
var disque: Node3D = null
# Les deux matériaux des ampoules : on échange leurs couleurs pour les faire clignoter.
var ampoules_a: StandardMaterial3D = null
var ampoules_b: StandardMaterial3D = null
var temps_clignotement: float = 0.0
var clignote_vite: bool = false


func _process(delta: float) -> void:
	# Les ampoules clignotent doucement, et très vite pendant un tirage.
	temps_clignotement += delta
	var periode := 0.12 if clignote_vite else 0.6
	if temps_clignotement >= periode and ampoules_a != null:
		temps_clignotement = 0.0
		var couleur := ampoules_a.albedo_color
		ampoules_a.albedo_color = ampoules_b.albedo_color
		ampoules_b.albedo_color = couleur


# Construit la roue : une part par lot, avec sa couleur, son emoji et un petit texte.
# « lots » : une liste de dictionnaires { "icone", "texte", "couleur" }.
func remplir(lots: Array[Dictionary]) -> void:
	nombre_lots = lots.size()
	_construire_support()
	pivot = Node3D.new()
	pivot.position = Vector3(0.0, HAUTEUR_CENTRE, 0.0)
	pivot.rotation.x = deg_to_rad(-INCLINAISON)
	add_child(pivot)
	disque = Node3D.new()
	pivot.add_child(disque)
	# Le corps de la roue (bois), son cercle doré, ses parts colorées et leurs séparations.
	var corps := CylinderMesh.new()
	corps.top_radius = RAYON
	corps.bottom_radius = RAYON
	corps.height = 0.16
	_forme(disque, corps, COULEUR_BOIS, Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0))
	var cercle := TorusMesh.new()
	cercle.inner_radius = RAYON - 0.06
	cercle.outer_radius = RAYON + 0.1
	_forme(disque, cercle, COULEUR_OR, Vector3(0.0, 0.0, 0.04), Vector3(PI / 2.0, 0.0, 0.0))
	_construire_parts(lots)
	var moyeu := CylinderMesh.new()
	moyeu.top_radius = 0.24
	moyeu.bottom_radius = 0.24
	moyeu.height = 0.12
	_forme(disque, moyeu, COULEUR_OR, Vector3(0.0, 0.0, 0.14), Vector3(PI / 2.0, 0.0, 0.0))
	_construire_ampoules()
	# L'aiguille (fixe) en haut, pointe vers le bas, et le panneau au-dessus.
	var aiguille := PrismMesh.new()
	aiguille.size = Vector3(0.42, 0.5, 0.14)
	_forme(pivot, aiguille, COULEUR_AIGUILLE, Vector3(0.0, RAYON + 0.12, 0.2), Vector3(0.0, 0.0, PI))
	var panneau := Label3D.new()
	panneau.text = "LA LOTERIE"
	panneau.font_size = 72
	panneau.pixel_size = 0.007
	panneau.outline_size = 14
	panneau.modulate = COULEUR_OR
	panneau.outline_modulate = Color(0.35, 0.05, 0.08)
	panneau.position = Vector3(0.0, RAYON + 0.75, 0.0)
	pivot.add_child(panneau)


# Fait tourner la roue jusqu'au lot « index » (plusieurs tours, puis elle ralentit).
func tourner(index: int) -> void:
	if en_rotation or disque == null or nombre_lots == 0:
		return
	en_rotation = true
	clignote_vite = true
	var part := TAU / nombre_lots
	# L'aiguille est en haut. Le milieu de la part « index » est à l'angle (index + 0,5) × part,
	# compté dans le sens des aiguilles d'une montre depuis le haut ; on s'arrête un peu au
	# hasard dans la part (sans toucher ses bords).
	var cible := (index + 0.5) * part + randf_range(-0.3, 0.3) * part
	# On tourne dans le sens des aiguilles d'une montre : l'angle de rotation (z) diminue.
	var depart := disque.rotation.z - TAU * tours
	var arrivee := depart - fposmod(depart - cible, TAU)
	var tween := create_tween()
	# EASE_OUT + TRANS_QUART : rapide au début, puis un long ralentissement.
	tween.tween_property(disque, "rotation:z", arrivee, duree_tirage) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	await tween.finished
	en_rotation = false
	clignote_vite = false
	arretee.emit(index)


# La roue disparaît (elle rétrécit en tournant sur elle-même), puis elle est retirée.
func disparaitre() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 0.01, 0.6) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "rotation:y", rotation.y + TAU, 0.6)
	await tween.finished
	queue_free()


# L'estrade rouge (bordée d'or) et les deux montants de bois qui tiennent la roue.
func _construire_support() -> void:
	var estrade := BoxMesh.new()
	estrade.size = Vector3(2.8, 0.3, 1.5)
	_forme(self, estrade, COULEUR_ESTRADE, Vector3(0.0, 0.15, 0.0), Vector3.ZERO)
	var bord := BoxMesh.new()
	bord.size = Vector3(2.9, 0.08, 1.6)
	_forme(self, bord, COULEUR_OR, Vector3(0.0, 0.31, 0.0), Vector3.ZERO)
	# Les montants partent des coins arrière et se rejoignent sous l'axe (un « A »).
	var bas := Vector3(0.75, 0.3, -0.45)
	var haut := Vector3(0.1, HAUTEUR_CENTRE, -0.2)
	var montant := BoxMesh.new()
	montant.size = Vector3(0.16, bas.distance_to(haut), 0.16)
	for cote: float in [-1.0, 1.0]:
		var miroir := Vector3(cote, 1.0, 1.0)
		var forme := _forme(self, montant, COULEUR_BOIS, (bas + haut) / 2.0 * miroir, Vector3.ZERO)
		# Le montant va de « bas » à « haut » (son axe y suit cette direction).
		forme.basis = Basis(Quaternion(Vector3.UP, ((haut - bas) * miroir).normalized()))
	var axe := CylinderMesh.new()
	axe.top_radius = 0.07
	axe.bottom_radius = 0.07
	axe.height = 0.5
	_forme(self, axe, COULEUR_OR, Vector3(0.0, HAUTEUR_CENTRE, -0.1), Vector3(PI / 2.0, 0.0, 0.0))


# Les parts colorées, leurs séparations dorées, et pour chaque part son emoji (au bord) et son
# texte (plus près du centre) : dessinés une seule fois dans une image (étape 273, voir FaceRoue).
func _construire_parts(lots: Array[Dictionary]) -> void:
	FaceRoue.creer(disque, lots, RAYON)


# Les ampoules tout autour de la roue, une sur deux de chaque couleur. Étape 273 : chaque
# couleur est UN seul dessin (MultiMesh : la même boule répétée), au lieu d'un par ampoule.
func _construire_ampoules() -> void:
	ampoules_a = _materiau_ampoule(COULEUR_AMPOULE)
	ampoules_b = _materiau_ampoule(COULEUR_AMPOULE_ETEINTE)
	var boule := SphereMesh.new()
	boule.radius = 0.07
	boule.height = 0.14
	boule.radial_segments = 12
	boule.rings = 6
	for groupe in 2:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = boule
		multi.instance_count = roundi(NOMBRE_AMPOULES / 2.0)
		for k in multi.instance_count:
			# Les ampoules paires (groupe 0) et impaires (groupe 1), en alternance.
			var angle := TAU * (2 * k + groupe) / NOMBRE_AMPOULES
			var lieu := Vector3(sin(angle), cos(angle), 0.0) * (RAYON + 0.02) \
				+ Vector3(0.0, 0.0, 0.14)
			multi.set_instance_transform(k, Transform3D(Basis.IDENTITY, lieu))
		var ampoules := MultiMeshInstance3D.new()
		ampoules.multimesh = multi
		ampoules.material_override = ampoules_a if groupe == 0 else ampoules_b
		ampoules.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disque.add_child(ampoules)


# Une ampoule brille toute seule (« unshaded » : ni ombre ni lumière).
func _materiau_ampoule(couleur: Color) -> StandardMaterial3D:
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.albedo_color = couleur
	return materiau


# Ajoute une forme (en style toon, avec un contour) à « parent ».
func _forme(
	parent: Node3D, mesh: Mesh, couleur: Color, lieu: Vector3, angles: Vector3,
	avec_contour: bool = true
) -> MeshInstance3D:
	var materiau := StandardMaterial3D.new()
	materiau.albedo_color = couleur
	StyleToon.rendre_toon(materiau)
	var forme := MeshInstance3D.new()
	forme.mesh = mesh
	forme.material_override = materiau
	forme.position = lieu
	forme.rotation = angles
	if avec_contour:
		if mesh is BoxMesh:
			forme.material_overlay = StyleToon.contour_boite()
		else:
			forme.material_overlay = StyleToon.contour()
	parent.add_child(forme)
	return forme
