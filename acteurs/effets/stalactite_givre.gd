# stalactite_givre.gd
# Une STALACTITE de la Valseuse de givre (Glacier, étape 253) : une frappe annoncée au sol
# (FrappeAuSol). L'annonce est son OMBRE qui grandit (un disque sombre), pendant que la pointe de
# glace tremble là-haut ; à la fin elle tombe, blesse ce qui est dessous (Gelure), se plante dans
# le sol et fond.
# Coop : les téléphones en voient une copie de la même classe (sans dégâts : le serveur les
# calcule).
class_name StalactiteGivre
extends FrappeAuSol

const COULEUR_OMBRE := Color(0.16, 0.24, 0.4)
const COULEUR_GLACE := Color(0.78, 0.94, 1.0)
const HAUTEUR_DEPART: float = 8.0
# La chute dure ce temps (s), à la fin de l'annonce ; avant, la pointe tremble là-haut.
const DUREE_CHUTE: float = 0.3
const SCENE_ECLATS: PackedScene = preload("res://acteurs/effets/sorts/impact_eau.tscn")

static var _forme_pointe: CylinderMesh = null

var pointe: MeshInstance3D = null


func _init() -> void:
	scene_impact = SCENE_ECLATS
	couleur = COULEUR_OMBRE
	# Elle reste plantée un moment avant de fondre.
	duree_effacement = 1.2


func _ready() -> void:
	super()
	_creer_la_pointe()


func _teinte_impact() -> Color:
	return COULEUR_GLACE


# La pointe tremble là-haut, puis tombe à la fin de l'annonce.
func _pendant_l_annonce(ecoule: float) -> void:
	var avant_chute := delai - DUREE_CHUTE
	if ecoule < avant_chute:
		var tremble := 0.06 * sin(ecoule * 40.0)
		pointe.position = Vector3(tremble, HAUTEUR_DEPART, 0.0)
		return
	var chute := clampf((ecoule - avant_chute) / DUREE_CHUTE, 0.0, 1.0)
	pointe.position = Vector3(0.0, lerpf(HAUTEUR_DEPART, 0.6, chute * chute), 0.0)


func _frapper() -> void:
	super()
	pointe.position = Vector3(0.0, 0.6, 0.0)


# Plantée dans le sol, elle s'enfonce en fondant.
func _pendant_l_effacement(fin: float) -> void:
	pointe.position.y = lerpf(0.6, -1.2, fin)


# La pointe de glace (une forme partagée : un cône pointé vers le bas).
func _creer_la_pointe() -> void:
	if _forme_pointe == null:
		_forme_pointe = CylinderMesh.new()
		_forme_pointe.top_radius = 0.42
		_forme_pointe.bottom_radius = 0.02
		_forme_pointe.height = 1.8
		_forme_pointe.radial_segments = 6
		_forme_pointe.rings = 1
		var materiau := StandardMaterial3D.new()
		materiau.albedo_color = COULEUR_GLACE
		materiau.emission_enabled = true
		materiau.emission = Color(0.4, 0.7, 1.0)
		materiau.emission_energy_multiplier = 0.4
		StyleToon.habiller(materiau)
		_forme_pointe.material = materiau
	pointe = MeshInstance3D.new()
	pointe.mesh = _forme_pointe
	pointe.position.y = HAUTEUR_DEPART
	pointe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pointe)
