# meteore_volcan.gd
# Un météore de la Pluie de météores du Roi des cendres (Volcan, étape 239).
# C'est une frappe annoncée au sol (FrappeAuSol) : un cercle rouge se remplit, et pendant la
# fin de l'annonce, une boule de lave tombe du ciel. À l'impact, ceux qui sont dessus sont
# touchés, et un ROCHER de basalte reste planté là (RocherMeteore) : un mur pour quelques
# secondes, qui arrête les projectiles... et la charge du Roi (il s'y assomme).
# Pas de rocher si quelqu'un est dessus (le joueur, un allié, un ennemi) : il resterait coincé.
class_name MeteoreVolcan
extends FrappeAuSol

# Le météore tombe pendant la fin de l'annonce, pendant ce temps (s).
const DUREE_CHUTE: float = 0.55
# Il part de cette hauteur (m), un peu décalé (il arrive en biais).
const HAUTEUR_DEPART: float = 14.0
const DECALAGE_DEPART := Vector3(3.0, 0.0, -4.0)
# Pas de rocher si quelqu'un est à moins de rayon du rocher + cette marge.
const MARGE_ROCHER: float = 0.6

## Durée (s) du rocher laissé par le météore (0 = pas de rocher).
var duree_rocher: float = 8.0
## Rayon (m) du rocher.
var rayon_rocher: float = 0.95

var boule: MeshInstance3D = null


func _ready() -> void:
	super()
	# La boule de lave qui tombe : une sphère orange qui brille, cachée jusqu'à sa chute.
	var forme := SphereMesh.new()
	forme.radius = 0.6
	forme.height = 1.2
	forme.radial_segments = 8
	forme.rings = 4
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.albedo_color = couleur.lightened(0.2)
	boule = MeshInstance3D.new()
	boule.mesh = forme
	boule.material_override = materiau
	boule.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	boule.visible = false
	add_child(boule)


# La boule tombe en accélérant, du ciel jusqu'au centre du cercle.
func _pendant_l_annonce(ecoule: float) -> void:
	var chute := clampf((ecoule - (delai - DUREE_CHUTE)) / DUREE_CHUTE, 0.0, 1.0)
	boule.visible = chute > 0.0
	if not boule.visible:
		return
	var reste := 1.0 - chute * chute
	boule.position = (Vector3.UP * HAUTEUR_DEPART + DECALAGE_DEPART) * reste + Vector3.UP * 0.4


func _frapper() -> void:
	boule.visible = false
	super()
	if duree_rocher > 0.0 and _place_libre():
		RocherMeteore.creer(get_parent(), global_position, rayon_rocher, duree_rocher, source)


# Personne sur la place du rocher (le joueur, ses alliés, les ennemis, le boss) ?
func _place_libre() -> bool:
	for groupe: StringName in [Ennemi.GROUPE_CIBLES, Ennemi.GROUPE_ALLIES, &"ennemis"]:
		for noeud in get_tree().get_nodes_in_group(groupe):
			var corps := noeud as Node3D
			if corps != null and _distance_a_plat(corps.global_position) < rayon_rocher + MARGE_ROCHER:
				return false
	return true
