# cercle_apparition.gd
# Le cercle lumineux qui annonce l'arrivée d'un ennemi : un anneau qui se resserre et un
# disque qui se remplit au sol, pendant que l'ennemi « sort de terre » (voir Ennemi).
# Puis il s'efface tout seul. Tout est fabriqué par le code : aucun fichier à importer.
class_name CercleApparition
extends Node3D

# Temps (s) pour s'effacer, une fois l'ennemi arrivé.
const DUREE_EFFACEMENT: float = 0.3

# Les formes (disque, anneau) partagées par tous les cercles (étape 249) : une vague de
# 8 ennemis en fabriquait 16 d'un coup, et le jeu marquait un petit arrêt.
static var _forme_disque: CylinderMesh = null
static var _forme_anneau: TorusMesh = null

var couleur: Color = Color(0.9, 0.3, 0.35)
var duree: float = 0.9
var temps: float = 0.0
var materiau_disque := StandardMaterial3D.new()
var materiau_anneau := StandardMaterial3D.new()
var anneau: MeshInstance3D = null


# Fabrique un cercle de cette couleur, qui dure « duree_cercle » secondes.
# « static » : on l'appelle sur la classe : CercleApparition.creer(couleur, 0.9).
static func creer(couleur_cercle: Color, duree_cercle: float) -> CercleApparition:
	var cercle := CercleApparition.new()
	cercle.couleur = couleur_cercle
	cercle.duree = maxf(duree_cercle, 0.05)
	return cercle


func _ready() -> void:
	# Juste au-dessus du sol.
	position.y = 0.03
	for materiau: StandardMaterial3D in [materiau_disque, materiau_anneau]:
		materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if _forme_disque == null:
		_forme_disque = CylinderMesh.new()
		_forme_disque.top_radius = 0.9
		_forme_disque.bottom_radius = 0.9
		_forme_disque.height = 0.01
		_forme_anneau = TorusMesh.new()
		_forme_anneau.inner_radius = 0.85
		_forme_anneau.outer_radius = 1.0
	var disque := MeshInstance3D.new()
	disque.mesh = _forme_disque
	disque.material_override = materiau_disque
	add_child(disque)
	anneau = MeshInstance3D.new()
	anneau.mesh = _forme_anneau
	anneau.material_override = materiau_anneau
	add_child(anneau)
	_mettre_a_jour()


func _process(delta: float) -> void:
	temps += delta
	_mettre_a_jour()
	if temps >= duree + DUREE_EFFACEMENT:
		queue_free()


# 1. pendant « duree » : l'anneau se resserre (de 1,8 à 1 fois sa taille) et le disque se remplit ;
# 2. ensuite, tout s'efface en DUREE_EFFACEMENT secondes.
func _mettre_a_jour() -> void:
	var avancement := clampf(temps / duree, 0.0, 1.0)
	var effacement := 1.0 - clampf((temps - duree) / DUREE_EFFACEMENT, 0.0, 1.0)
	var taille := lerpf(1.8, 1.0, avancement)
	anneau.scale = Vector3(taille, 1.0, taille)
	materiau_anneau.albedo_color = Color(couleur, 0.9 * effacement)
	materiau_disque.albedo_color = Color(couleur, 0.4 * avancement * effacement)
