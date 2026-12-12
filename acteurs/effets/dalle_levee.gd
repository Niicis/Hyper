# dalle_levee.gd
# Une dalle des « Dalles levées » de l'Écho des Ruines (étape 251).
# C'est une frappe annoncée au sol (FrappeAuSol) : un cercle gris se remplit, puis une DALLE de
# pierre jaillit du sol, reste un instant dressée, et redescend. L'Écho en lève toute une LIGNE
# vers le héros, l'une après l'autre (« attente » de plus en plus longue) : une vague de pierre.
# Une dalle « spectrale » est celle de son ÉCHO (la même attaque, rejouée 1,5 s plus tard au même
# endroit) : elle est bleu pâle et transparente.
# Tout est fabriqué par le code : aucun fichier à importer.
class_name DalleLevee
extends FrappeAuSol

# La poussière soulevée par la dalle (la fumée de la Substitution, teintée de gris).
const SCENE_POUSSIERE: PackedScene = preload("res://acteurs/effets/sorts/fumee_substitution.tscn")
const COULEUR_PIERRE := Color(0.56, 0.54, 0.5)
const COULEUR_SPECTRALE := Color(0.45, 0.85, 1.0)
const HAUTEUR_DALLE: float = 1.7
# Le bord lumineux du cercle (étape 261 : on voit mieux où la dalle va jaillir).
const EPAISSEUR_BORD: float = 0.14

# La forme du bord, partagée par toutes les dalles de même rayon : { rayon -> TorusMesh }.
static var _formes_bord: Dictionary = {}

## Vrai : c'est la dalle de l'écho (bleu pâle, transparente).
var spectrale: bool = false

var dalle: MeshInstance3D = null
var materiau_dalle := StandardMaterial3D.new()
var materiau_bord := StandardMaterial3D.new()


func _init() -> void:
	scene_impact = SCENE_POUSSIERE
	# Étape 261 : toute la ligne s'annonce d'un coup (cercles vides), puis chaque cercle se
	# remplit à son tour : on voit tout de suite où la vague de pierre va passer.
	visible_pendant_attente = true


func _ready() -> void:
	secousse = false
	duree_effacement = 1.0
	super()
	materiau_disque.albedo_color.a = 0.45
	_poser_le_bord()
	# La dalle : un bloc de pierre un peu penché, caché sous le sol jusqu'à la frappe.
	var forme := BoxMesh.new()
	forme.size = Vector3(rayon * 1.1, HAUTEUR_DALLE, rayon * 0.8)
	dalle = MeshInstance3D.new()
	dalle.mesh = forme
	dalle.material_override = materiau_dalle
	dalle.rotation = Vector3(randf_range(-0.15, 0.15), randf() * TAU, randf_range(-0.15, 0.15))
	dalle.visible = false
	add_child(dalle)
	if spectrale:
		materiau_dalle.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materiau_dalle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		materiau_dalle.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		materiau_dalle.albedo_color = Color(COULEUR_SPECTRALE, 0.55)
		dalle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		materiau_dalle.albedo_color = COULEUR_PIERRE
		StyleToon.habiller(materiau_dalle)


func _frapper() -> void:
	super()
	dalle.visible = true


# Un anneau lumineux au bord du cercle : la limite de la zone dangereuse.
func _poser_le_bord() -> void:
	materiau_bord.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_bord.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_bord.albedo_color = Color(couleur.lightened(0.35), 0.6)
	var bord := MeshInstance3D.new()
	bord.mesh = _forme_bord(rayon)
	bord.material_override = materiau_bord
	bord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bord.position.y = 0.06
	# Aplati : un trait au sol plutôt qu'un anneau épais.
	bord.scale = Vector3(1.0, 0.2, 1.0)
	add_child(bord)


static func _forme_bord(rayon_voulu: float) -> TorusMesh:
	if not _formes_bord.has(rayon_voulu):
		var forme := TorusMesh.new()
		forme.inner_radius = maxf(rayon_voulu - EPAISSEUR_BORD, 0.05)
		forme.outer_radius = rayon_voulu
		forme.rings = 24
		forme.ring_segments = 4
		_formes_bord[rayon_voulu] = forme
	return _formes_bord[rayon_voulu] as TorusMesh


# Pendant l'annonce, le bord brille de plus en plus fort.
func _pendant_l_annonce(ecoule: float) -> void:
	var avancement := clampf(ecoule / maxf(delai, 0.01), 0.0, 1.0)
	materiau_bord.albedo_color.a = 0.6 + 0.35 * avancement


# La dalle jaillit d'un coup, reste dressée, puis redescend dans le sol.
func _pendant_l_effacement(fin: float) -> void:
	var sortie := clampf(fin * 7.0, 0.0, 1.0)
	var rentree := clampf((fin - 0.6) / 0.4, 0.0, 1.0)
	var hauteur := sortie - rentree
	dalle.position.y = HAUTEUR_DALLE * (hauteur - 0.5) - 0.05
	materiau_bord.albedo_color.a = 0.95 * (1.0 - fin)
	if spectrale:
		materiau_dalle.albedo_color.a = 0.55 * (1.0 - rentree)


# La poussière est grise (ou bleu pâle pour l'écho).
func _teinte_impact() -> Color:
	return COULEUR_SPECTRALE if spectrale else Color(0.7, 0.68, 0.62)


func reglages_coop() -> Dictionary:
	return {"spectrale": spectrale}


func appliquer_reglages_coop(reglages: Dictionary) -> void:
	spectrale = bool(reglages.get("spectrale", false))
