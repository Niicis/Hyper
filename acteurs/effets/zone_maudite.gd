# zone_maudite.gd
# Une zone maudite, posée au sol par M le Maudit : un disque violet sombre.
# - Tant que le joueur se tient dessus, il est ENTRAVÉ (ralenti).
# - Un disque intérieur grandit : quand il remplit la zone (au bout de « delai » secondes),
#   la zone EXPLOSE et blesse le joueur s'il est encore dessus (l'attaque porte la
#   Malédiction : Anti-soin). Puis elle s'efface.
# Tout est fabriqué par le code : aucun fichier à importer.
class_name ZoneMaudite
extends Node3D

# Temps (s) pour s'effacer après l'explosion.
const DUREE_EFFACEMENT: float = 0.35
# Le joueur est « dessus » s'il est à moins de rayon + cette marge (la moitié de son corps).
const MARGE_CORPS: float = 0.3

## L'explosion (ses dégâts, ses éléments).
var attaque: Attaque = null
## Qui a posé la zone (M le Maudit).
var source: Node3D = null
## Le statut posé sur le joueur qui se tient dessus (Entrave).
var statut_ralenti: Statut = null
var rayon: float = 1.6
var delai: float = 3.0
var couleur: Color = Color(0.55, 0.2, 0.8)

var temps: float = 0.0
var a_explose: bool = false
var materiau_disque := StandardMaterial3D.new()
var materiau_remplissage := StandardMaterial3D.new()
var remplissage: MeshInstance3D = null
var disque: MeshInstance3D = null


func _ready() -> void:
	# Elle disparaît si celui qui l'a posée meurt (voir Ennemi._effacer_ses_effets).
	add_to_group(Ennemi.GROUPE_EFFETS)
	for materiau: StandardMaterial3D in [materiau_disque, materiau_remplissage]:
		materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_disque.albedo_color = Color(couleur.darkened(0.3), 0.35)
	materiau_remplissage.albedo_color = Color(couleur.lightened(0.2), 0.55)
	disque = _creer_disque(rayon, 0.02, materiau_disque)
	remplissage = _creer_disque(rayon, 0.04, materiau_remplissage)
	remplissage.scale = Vector3(0.01, 1.0, 0.01)


func _physics_process(delta: float) -> void:
	temps += delta
	if a_explose:
		# Elle s'efface : de plus en plus transparente, un peu plus grande.
		var fin := clampf((temps - delai) / DUREE_EFFACEMENT, 0.0, 1.0)
		materiau_remplissage.albedo_color.a = 0.8 * (1.0 - fin)
		materiau_disque.albedo_color.a = 0.35 * (1.0 - fin)
		remplissage.scale = Vector3.ONE * (1.0 + 0.3 * fin)
		if fin >= 1.0:
			queue_free()
		return
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if joueur != null and statut_ralenti != null and _contient(joueur.global_position):
		joueur.statuts.appliquer(statut_ralenti, _source_valide())
	# Le disque intérieur grandit jusqu'à l'explosion.
	var avancement := clampf(temps / delai, 0.0, 1.0)
	remplissage.scale = Vector3(avancement, 1.0, avancement)
	if temps >= delai:
		_exploser(joueur)


func _exploser(joueur: Joueur) -> void:
	a_explose = true
	materiau_remplissage.albedo_color = Color(couleur.lightened(0.5), 0.8)
	Ressenti.quand_explosion()
	if joueur == null or attaque == null or not _contient(joueur.global_position):
		return
	var sens := joueur.global_position - global_position
	joueur.recevoir_coup(attaque.creer_coup(_source_valide(), sens))


# Le point est-il dans la zone (vu de dessus) ?
func _contient(point: Vector3) -> bool:
	var ecart := Vector2(point.x - global_position.x, point.z - global_position.z)
	return ecart.length() <= rayon + MARGE_CORPS


# M a peut-être été vaincu entre-temps : la zone explose quand même, sans lui.
func _source_valide() -> Node3D:
	return source if is_instance_valid(source) else null


func _creer_disque(rayon_disque: float, hauteur: float, materiau: Material) -> MeshInstance3D:
	var forme := CylinderMesh.new()
	forme.top_radius = rayon_disque
	forme.bottom_radius = rayon_disque
	forme.height = 0.01
	var maillage := MeshInstance3D.new()
	maillage.mesh = forme
	maillage.material_override = materiau
	maillage.position.y = hauteur
	add_child(maillage)
	return maillage
