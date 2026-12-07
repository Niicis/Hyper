# explosion_calcinee.gd
# L'explosion d'un Squelette calciné, juste après sa mort (Volcan, étape 238).
# - Un disque orange au sol se remplit pendant « delai » secondes : c'est le signal pour
#   s'éloigner (ou rouler : la roulade rend invulnérable).
# - Puis il explose : il blesse le joueur et ses alliés (Buddy) qui sont dessus, ET les autres
#   ennemis. Le joueur peut s'en servir : achever le squelette au milieu de ses amis.
# Elle n'est pas dans le groupe des effets de son squelette : elle doit survivre à sa mort.
# Tout est fabriqué par le code : aucun fichier à importer.
class_name ExplosionCalcinee
extends Node3D

# Temps (s) pour s'effacer après l'explosion.
const DUREE_EFFACEMENT: float = 0.35
# Une cible est « dessus » si elle est à moins de rayon + cette marge (la moitié d'un corps).
const MARGE_CORPS: float = 0.3
# Les flammes de l'explosion (les mêmes que l'impact de la boule de feu).
const SCENE_IMPACT: PackedScene = preload("res://acteurs/effets/sorts/impact_feu.tscn")

## L'explosion contre le joueur et ses alliés (ses dégâts, ses éléments).
var attaque: Attaque = null
## Multiplicateur des dégâts contre le joueur : celui du squelette (la difficulté de la salle).
var multiplicateur: float = 1.0
## Dégâts contre les autres ennemis.
var degats_ennemis: float = 0.0
## Le joueur qui a vaincu le squelette : un ennemi vaincu par l'explosion compte pour lui
## (expérience, or). null si personne.
var vainqueur: Joueur = null
var rayon: float = 2.5
var delai: float = 1.1
var couleur: Color = Color(1.0, 0.45, 0.1)

var temps: float = 0.0
var a_explose: bool = false
var materiau_disque := StandardMaterial3D.new()
var materiau_remplissage := StandardMaterial3D.new()
var disque: MeshInstance3D = null
var remplissage: MeshInstance3D = null


func _ready() -> void:
	for materiau: StandardMaterial3D in [materiau_disque, materiau_remplissage]:
		materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_disque.albedo_color = Color(couleur.darkened(0.2), 0.3)
	materiau_remplissage.albedo_color = Color(couleur, 0.5)
	disque = _creer_disque(0.03, materiau_disque)
	remplissage = _creer_disque(0.05, materiau_remplissage)
	remplissage.scale = Vector3(0.01, 1.0, 0.01)


func _physics_process(delta: float) -> void:
	temps += delta
	if a_explose:
		# Elle s'efface : de plus en plus transparente, un peu plus grande.
		var fin := clampf((temps - delai) / DUREE_EFFACEMENT, 0.0, 1.0)
		materiau_remplissage.albedo_color.a = 0.85 * (1.0 - fin)
		materiau_disque.albedo_color.a = 0.3 * (1.0 - fin)
		remplissage.scale = Vector3.ONE * (1.0 + 0.3 * fin)
		if fin >= 1.0:
			queue_free()
		return
	# Le disque intérieur grandit jusqu'à l'explosion, et clignote de plus en plus vite.
	var avancement := clampf(temps / maxf(delai, 0.01), 0.0, 1.0)
	remplissage.scale = Vector3(avancement, 1.0, avancement)
	var clignotement := 0.5 + 0.5 * sin(temps * (8.0 + 20.0 * avancement))
	materiau_remplissage.albedo_color.a = 0.35 + 0.3 * clignotement
	if temps >= delai:
		_exploser()


func _exploser() -> void:
	a_explose = true
	materiau_remplissage.albedo_color = Color(couleur.lightened(0.5), 0.85)
	Ressenti.quand_explosion()
	EffetPonctuel.creer(SCENE_IMPACT, get_parent(), global_position, rayon)
	if attaque == null:
		return
	# Le joueur et ses alliés : les dégâts de l'attaque, renforcés comme ceux du squelette.
	for groupe: StringName in [Ennemi.GROUPE_CIBLES, Ennemi.GROUPE_ALLIES]:
		for noeud in get_tree().get_nodes_in_group(groupe):
			var cible := noeud as Node3D
			if not _peut_toucher(cible):
				continue
			var coup := attaque.creer_coup(null, _sens_vers(cible))
			coup.degats *= multiplicateur
			cible.call("recevoir_coup", coup)
	# Les autres ennemis (et les autres Squelettes calcinés : ils explosent à leur tour).
	if degats_ennemis <= 0.0:
		return
	var source: Node3D = vainqueur if is_instance_valid(vainqueur) else null
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi == null or not _peut_toucher(ennemi):
			continue
		var coup := attaque.creer_coup(source, _sens_vers(ennemi))
		coup.degats = degats_ennemis
		ennemi.recevoir_coup(coup)


# Peut-elle toucher cette cible : sur le disque, et pas en roulade (ni intangible) ?
func _peut_toucher(cible: Node3D) -> bool:
	if cible == null or not cible.has_method("recevoir_coup"):
		return false
	if cible.has_method("peut_etre_touche") and not cible.call("peut_etre_touche"):
		return false
	var ecart := Vector2(cible.global_position.x - global_position.x,
		cible.global_position.z - global_position.z)
	return ecart.length() <= rayon + MARGE_CORPS


# La direction du recul : du centre de l'explosion vers la cible.
func _sens_vers(cible: Node3D) -> Vector3:
	var sens := cible.global_position - global_position
	sens.y = 0.0
	return sens if sens.length() > 0.01 else Vector3.FORWARD


func _creer_disque(hauteur: float, materiau: Material) -> MeshInstance3D:
	var forme := CylinderMesh.new()
	forme.top_radius = rayon
	forme.bottom_radius = rayon
	forme.height = 0.01
	var maillage := MeshInstance3D.new()
	maillage.mesh = forme
	maillage.material_override = materiau
	maillage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	maillage.position.y = hauteur
	add_child(maillage)
	return maillage
