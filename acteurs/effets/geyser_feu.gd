# geyser_feu.gd
# Un geyser de feu des Geysers en spirale du Roi des cendres (Volcan, étape 240).
# C'est une frappe annoncée au sol (FrappeAuSol) : un petit cercle se remplit, puis une COLONNE
# DE FEU jaillit (elle monte d'un coup, puis s'efface). Le Roi en pose toute une spirale, l'un
# après l'autre (« attente » de plus en plus longue) : il faut lire la spirale pour l'esquiver.
# Pas de secousse de l'écran (il y en a beaucoup à la suite).
class_name GeyserFeu
extends FrappeAuSol

const HAUTEUR_COLONNE: float = 3.8

var colonne: MeshInstance3D = null
var materiau_colonne := StandardMaterial3D.new()


func _ready() -> void:
	secousse = false
	duree_effacement = 0.6
	super()
	# La colonne de feu : un cône lumineux (sa couleur s'ajoute à ce qu'il y a derrière),
	# cachée jusqu'au jaillissement.
	var forme := CylinderMesh.new()
	forme.top_radius = rayon * 0.35
	forme.bottom_radius = rayon * 0.75
	forme.height = HAUTEUR_COLONNE
	forme.radial_segments = 10
	forme.rings = 1
	materiau_colonne.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_colonne.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_colonne.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	materiau_colonne.albedo_color = Color(couleur.lightened(0.3), 0.9)
	colonne = MeshInstance3D.new()
	colonne.mesh = forme
	colonne.material_override = materiau_colonne
	colonne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	colonne.visible = false
	add_child(colonne)


func _frapper() -> void:
	super()
	colonne.visible = true


# La colonne jaillit d'un coup (le premier quart de l'effacement), puis s'efface.
func _pendant_l_effacement(fin: float) -> void:
	var hauteur := clampf(fin * 4.0, 0.05, 1.0)
	colonne.scale = Vector3(1.0 - 0.3 * fin, hauteur, 1.0 - 0.3 * fin)
	colonne.position.y = HAUTEUR_COLONNE / 2.0 * hauteur
	materiau_colonne.albedo_color.a = 0.9 * (1.0 - fin)
