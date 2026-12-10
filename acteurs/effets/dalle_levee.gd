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

## Vrai : c'est la dalle de l'écho (bleu pâle, transparente).
var spectrale: bool = false

var dalle: MeshInstance3D = null
var materiau_dalle := StandardMaterial3D.new()


func _init() -> void:
	scene_impact = SCENE_POUSSIERE


func _ready() -> void:
	secousse = false
	duree_effacement = 1.0
	super()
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


# La dalle jaillit d'un coup, reste dressée, puis redescend dans le sol.
func _pendant_l_effacement(fin: float) -> void:
	var sortie := clampf(fin * 7.0, 0.0, 1.0)
	var rentree := clampf((fin - 0.6) / 0.4, 0.0, 1.0)
	var hauteur := sortie - rentree
	dalle.position.y = HAUTEUR_DALLE * (hauteur - 0.5) - 0.05
	if spectrale:
		materiau_dalle.albedo_color.a = 0.55 * (1.0 - rentree)


# La poussière est grise (ou bleu pâle pour l'écho).
func _teinte_impact() -> Color:
	return COULEUR_SPECTRALE if spectrale else Color(0.7, 0.68, 0.62)


func reglages_coop() -> Dictionary:
	return {"spectrale": spectrale}


func appliquer_reglages_coop(reglages: Dictionary) -> void:
	spectrale = bool(reglages.get("spectrale", false))
