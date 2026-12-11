# cierge_dame.gd
# Un cierge de la Dame aux Cierges (Crypte, étape 252) : un grand chandelier de fer posé au sol.
# Allumé, il fait un CERCLE DE LUMIÈRE au sol : dedans, le héros est à l'abri des Ténèbres
# (voir DameCierges). Le Souffle glacé de la Dame l'éteint ; sa Danse des flammes le rallume
# (pas quand elle est énervée : elle en avale la flamme) ; un coup de FEU sur la Dame rallume le
# cierge éteint le plus proche du héros.
# Ce n'est pas un ennemi : on ne peut pas le frapper, et on passe à travers.
# Tout est fabriqué par le code (aucun fichier à importer).
class_name CiergeDame
extends Node3D

# Le centre de la flamme, au-dessus du cierge (m).
const HAUTEUR_FLAMME: float = 2.0
const COULEUR_FLAMME := Color(1.0, 0.72, 0.3)
const COULEUR_LUMIERE := Color(1.0, 0.74, 0.45)
const COULEUR_CERCLE := Color(1.0, 0.72, 0.38)
const ENERGIE_LUMIERE: float = 2.2
# Vitesse à laquelle il s'allume ou s'éteint (de 0 à 1 en 1 / VITESSE_ECLAT secondes).
const VITESSE_ECLAT: float = 4.0
const SCENE_FUMEE: PackedScene = preload("res://acteurs/effets/sorts/fumee_substitution.tscn")
const SCENE_FEU: PackedScene = preload("res://acteurs/effets/sorts/impact_feu.tscn")

# Les formes et les matériaux du chandelier sont les mêmes pour tous les cierges (partagés).
static var _pieces: Array[Array] = []
static var _forme_flamme: QuadMesh = null
static var _image_cercle: GradientTexture2D = null

## Le rayon (m) du cercle de lumière.
var rayon_lumiere: float = 3.2
var allume: bool = true
## Vrai : sa VRAIE lumière (OmniLight3D) peut briller. Étape 268 : la Dame ne la laisse qu'aux
## cierges allumés les plus proches du héros (DameCierges._choisir_les_lumieres) ; les autres
## n'ont que leur cercle au sol. Trop de vraies lumières faisaient chuter les images.
var lumiere_permise: bool = false
# De 0 à 1 : sa vraie lumière s'allume et s'éteint en douceur.
var force_lumiere: float = 0.0
# De 0 (éteint) à 1 (allumé) : il s'allume et s'éteint en douceur.
var eclat: float = 1.0
var temps: float = 0.0
var lumiere: OmniLight3D = null
var flamme: MeshInstance3D = null
var cercle: MeshInstance3D = null
var materiau_cercle: StandardMaterial3D = null


func _ready() -> void:
	temps = randf() * 10.0
	_construire_le_chandelier()
	_construire_la_flamme()
	_construire_le_cercle()
	eclat = 1.0 if allume else 0.0
	_montrer(true)


func _process(delta: float) -> void:
	temps += delta
	var eclat_avant := eclat
	eclat = move_toward(eclat, 1.0 if allume else 0.0, VITESSE_ECLAT * delta)
	force_lumiere = move_toward(force_lumiere, 1.0 if lumiere_permise else 0.0, VITESSE_ECLAT * delta)
	_montrer(eclat != eclat_avant)


# Ce point (vu de dessus) est-il dans son cercle de lumière ?
func eclaire(point: Vector3) -> bool:
	if not allume:
		return false
	var ecart := Vector2(point.x - global_position.x, point.z - global_position.z)
	return ecart.length() <= rayon_lumiere


func allumer(avec_effet: bool = true) -> void:
	if allume:
		return
	allume = true
	if avec_effet:
		EffetPonctuel.creer(SCENE_FEU, get_parent(), global_position + Vector3.UP * HAUTEUR_FLAMME, 0.6)


func eteindre(avec_effet: bool = true) -> void:
	if not allume:
		return
	allume = false
	if avec_effet:
		EffetPonctuel.creer(
			SCENE_FUMEE, get_parent(), global_position + Vector3.UP * HAUTEUR_FLAMME, 0.5,
			Color(0.7, 0.7, 0.75)
		)


# La flamme vacille, la lumière et le cercle suivent son éclat.
# « eclat_change » : le cercle au sol n'est retouché que s'il s'allume ou s'éteint (étape 268 :
# changer un matériau à chaque image, pour chaque cierge, coûte cher).
func _montrer(eclat_change: bool) -> void:
	var vacille := 0.9 + 0.1 * sin(temps * 11.0) * sin(temps * 7.3)
	var force := eclat * force_lumiere
	lumiere.light_energy = ENERGIE_LUMIERE * force * vacille
	# (Option « lumières des torches » éteinte : pas de vraie lumière, le cercle suffit.)
	lumiere.visible = force > 0.01 and Options.lumieres_torches
	flamme.visible = eclat > 0.05
	var taille_flamme := eclat * (0.92 + 0.12 * sin(temps * 13.0))
	flamme.scale = Vector3(taille_flamme, taille_flamme * (1.0 + 0.08 * sin(temps * 9.0)), 1.0)
	if eclat_change:
		materiau_cercle.albedo_color.a = 0.5 * eclat
		cercle.visible = eclat > 0.01


# Le chandelier : un socle, un pied, une tige, une coupelle et le cierge de cire.
func _construire_le_chandelier() -> void:
	if _pieces.is_empty():
		var fer := StandardMaterial3D.new()
		fer.albedo_color = Color(0.2, 0.19, 0.22)
		StyleToon.habiller(fer)
		var cire := StandardMaterial3D.new()
		cire.albedo_color = Color(0.95, 0.9, 0.78)
		StyleToon.habiller(cire)
		_pieces = [
			[_cylindre(0.22, 0.32, 0.1), fer, 0.05],
			[_cylindre(0.12, 0.2, 0.18), fer, 0.19],
			[_cylindre(0.04, 0.05, 1.2), fer, 0.88],
			[_cylindre(0.2, 0.08, 0.08), fer, 1.5],
			[_cylindre(0.085, 0.085, 0.32), cire, 1.7],
		]
	for piece in _pieces:
		var forme := MeshInstance3D.new()
		forme.mesh = piece[0] as Mesh
		forme.material_override = piece[1] as Material
		forme.position.y = float(piece[2])
		forme.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(forme)


# La flamme (toujours tournée vers la caméra) et sa lumière.
func _construire_la_flamme() -> void:
	if _forme_flamme == null:
		_forme_flamme = QuadMesh.new()
		_forme_flamme.size = Vector2(0.26, 0.42)
		_forme_flamme.material = MateriauxEffets.materiau_lumineux(
			MateriauxEffets.image_ronde(), Color(COULEUR_FLAMME, 1.0), true, true
		)
	flamme = MeshInstance3D.new()
	flamme.mesh = _forme_flamme
	flamme.position.y = HAUTEUR_FLAMME
	flamme.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flamme)
	lumiere = OmniLight3D.new()
	lumiere.light_color = COULEUR_LUMIERE
	lumiere.omni_range = rayon_lumiere + 1.2
	lumiere.shadow_enabled = false
	lumiere.position.y = HAUTEUR_FLAMME + 0.1
	add_child(lumiere)


# Le cercle de lumière au sol (plus lumineux près du bord : on voit bien la limite).
func _construire_le_cercle() -> void:
	if _image_cercle == null:
		var degrade := Gradient.new()
		degrade.offsets = PackedFloat32Array([0.0, 0.8, 0.93, 1.0])
		degrade.colors = PackedColorArray([
			Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.3), Color(1, 1, 1, 1), Color(1, 1, 1, 0)
		])
		_image_cercle = GradientTexture2D.new()
		_image_cercle.gradient = degrade
		_image_cercle.fill = GradientTexture2D.FILL_RADIAL
		_image_cercle.fill_from = Vector2(0.5, 0.5)
		_image_cercle.fill_to = Vector2(1.0, 0.5)
	materiau_cercle = MateriauxEffets.materiau_lumineux(_image_cercle, COULEUR_CERCLE, true, false)
	var forme := PlaneMesh.new()
	forme.size = Vector2(rayon_lumiere * 2.0, rayon_lumiere * 2.0)
	cercle = MeshInstance3D.new()
	cercle.mesh = forme
	cercle.material_override = materiau_cercle
	cercle.position.y = 0.06
	cercle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cercle)


static func _cylindre(haut: float, bas: float, hauteur: float) -> CylinderMesh:
	var forme := CylinderMesh.new()
	forme.top_radius = haut
	forme.bottom_radius = bas
	forme.height = hauteur
	forme.radial_segments = 10
	forme.rings = 1
	return forme
