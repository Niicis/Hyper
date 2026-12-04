# materiaux_effets.gd
# Les images et les matériaux des effets des sorts (étape 191), fabriqués en code
# (pas de fichier image à importer) :
# - l'image RONDE : blanche au centre, transparente au bord (lueurs, éclairs de lumière,
#   traits de vent) ;
# - l'image ANNEAU : un cercle lumineux près du bord, vide au centre (l'onde au sol).
# Les images sont partagées ; chaque appel à materiau_lumineux() donne un matériau NOUVEAU,
# car chaque effet anime sa propre transparence.
class_name MateriauxEffets
extends RefCounted

# Dans l'image ANNEAU, le cercle le plus lumineux est à 86 % du bord.
const PLACE_ANNEAU: float = 0.86

static var _ronde: GradientTexture2D
static var _anneau: GradientTexture2D


# L'image ronde : blanche au centre, de plus en plus transparente vers le bord.
static func image_ronde() -> GradientTexture2D:
	if _ronde == null:
		_ronde = _image_radiale(
			PackedFloat32Array([0.0, 0.3, 1.0]),
			PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		)
	return _ronde


# L'image anneau : transparente au centre, un cercle lumineux, puis transparente au bord.
static func image_anneau() -> GradientTexture2D:
	if _anneau == null:
		_anneau = _image_radiale(
			PackedFloat32Array([0.0, 0.6, PLACE_ANNEAU, 1.0]),
			PackedColorArray([
				Color(1, 1, 1, 0), Color(1, 1, 1, 0.1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)
			])
		)
	return _anneau


# Un matériau qui brille tout seul (pas d'ombrage) et transparent, avec cette image.
# « additif » : sa couleur s'ajoute à ce qu'il y a derrière (comme une vraie lumière).
# « face_camera » : la forme est toujours tournée vers la caméra (et peut grandir).
static func materiau_lumineux(
	image: Texture2D, couleur: Color, additif: bool, face_camera: bool
) -> StandardMaterial3D:
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additif:
		materiau.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	materiau.albedo_color = couleur
	materiau.albedo_texture = image
	materiau.disable_receive_shadows = true
	if face_camera:
		materiau.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		materiau.billboard_keep_scale = true
	return materiau


# Une image carrée remplie d'un dégradé en cercles, du centre (0) au bord (1).
static func _image_radiale(
	decalages: PackedFloat32Array, couleurs: PackedColorArray
) -> GradientTexture2D:
	var degrade := Gradient.new()
	degrade.offsets = decalages
	degrade.colors = couleurs
	var image := GradientTexture2D.new()
	image.gradient = degrade
	image.fill = GradientTexture2D.FILL_RADIAL
	image.fill_from = Vector2(0.5, 0.5)
	image.fill_to = Vector2(1.0, 0.5)
	image.width = 64
	image.height = 64
	return image
