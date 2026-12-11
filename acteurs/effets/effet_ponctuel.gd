# effet_ponctuel.gd
# Un effet visuel d'un instant (étape 191) : l'explosion d'une boule de feu, l'éclaboussure du
# Torrent, l'éclat de lumière quand on lance un sort... Il joue une fois, puis disparaît seul.
# - Ses particules (nœuds CPUParticles3D enfants : flammes, braises, gouttes...) sont réglées
#   dans sa scène (acteurs/effets/sorts/) : on peut les modifier dans l'éditeur.
# - L'éclair de lumière, l'onde au sol (un anneau qui s'élargit) et la lueur au sol sont
#   fabriqués ici, d'après les réglages ci-dessous.
# EffetPonctuel.creer(scene, parent, lieu, taille, teinte) le pose dans la salle.
class_name EffetPonctuel
extends Node3D

# Hauteur (m) des dessins posés au sol (juste au-dessus des dalles).
const HAUTEUR_SOL: float = 0.06
# Le plus d'effets montrés à la fois (étape 273) : quand beaucoup d'effets arrivent en même
# temps (gros combat, beaucoup de bonus), les suivants ne sont pas montrés. Ils ne font que
# décorer, et trop de particules d'un coup font chuter les images sur téléphone.
const NOMBRE_MAX: int = 14

# Le nombre d'effets en ce moment (étape 273, voir NOMBRE_MAX).
static var nombre_actifs: int = 0
# Les formes des dessins (carré, plaque de l'onde, plaque de la lueur), faites une seule fois
# et partagées par tous les effets (chacun les agrandit à sa taille).
static var _formes: Dictionary = {}

## Durée de l'effet (s) : il disparaît ensuite (ses particules doivent avoir fini avant).
@export var duree: float = 1.0
## La taille « normale » de l'effet (m). Créé plus grand (ex. une explosion plus large), ses
## particules vont plus loin et sont plus grosses. L'onde au sol s'élargit jusqu'à sa taille.
@export var taille_reference: float = 1.0

@export_group("Éclair de lumière")
## Rayon de l'éclair de lumière, en part de la taille de l'effet (0 = aucun éclair).
@export var part_flash: float = 0.0
@export var couleur_flash: Color = Color(1.0, 0.95, 0.85, 0.9)
@export var duree_flash: float = 0.2
## Hauteur de l'éclair au-dessus du point de l'effet (m).
@export var hauteur_flash: float = 0.0

@export_group("Au sol")
## L'onde : un anneau de lumière qui s'élargit jusqu'à la taille de l'effet.
@export var avec_onde: bool = true
@export var couleur_onde: Color = Color(1.0, 1.0, 1.0, 0.8)
@export var duree_onde: float = 0.3
## Une lueur ronde au sol, en part de la taille de l'effet (0 = aucune lueur).
@export var part_lueur: float = 0.0
@export var couleur_lueur: Color = Color(1.0, 1.0, 1.0, 0.5)
@export var duree_lueur: float = 0.5

# Réglés par creer(), avant l'ajout à la salle : la taille de l'effet (-1 = sa taille de
# référence), et la teinte de tout l'effet (transparente = garder les couleurs de la scène).
var taille: float = -1.0
var teinte: Color = Color(0.0, 0.0, 0.0, 0.0)


# Pose l'effet de cette scène dans « parent » (la salle), au point « lieu » (dans le monde).
static func creer(
	scene: PackedScene,
	parent: Node,
	lieu: Vector3,
	nouvelle_taille: float = -1.0,
	nouvelle_teinte: Color = Color(0.0, 0.0, 0.0, 0.0)
) -> EffetPonctuel:
	if scene == null or parent == null or not parent.is_inside_tree():
		return null
	if nombre_actifs >= NOMBRE_MAX:
		return null
	var noeud := scene.instantiate()
	var effet := noeud as EffetPonctuel
	if effet == null:
		noeud.free()
		return null
	effet.taille = nouvelle_taille
	effet.teinte = nouvelle_teinte
	# « top_level » : sa position est directement celle du monde (même si la salle est décalée).
	effet.top_level = true
	effet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	effet.position = lieu
	parent.add_child(effet)
	return effet


func _enter_tree() -> void:
	nombre_actifs += 1


func _exit_tree() -> void:
	nombre_actifs -= 1


func _ready() -> void:
	if taille <= 0.0:
		taille = taille_reference
	var facteur := taille / maxf(taille_reference, 0.01)
	for enfant in get_children():
		if enfant is CPUParticles3D:
			_lancer_particules(enfant as CPUParticles3D, facteur)
	if part_flash > 0.0:
		_eclair_de_lumiere()
	if avec_onde:
		_onde()
	if part_lueur > 0.0:
		_lueur()
	get_tree().create_timer(duree).timeout.connect(queue_free)


# Les particules de la scène : elles vont plus loin et sont plus grosses dans un grand effet,
# prennent la teinte de l'effet, et partent une seule fois.
func _lancer_particules(particules: CPUParticles3D, facteur: float) -> void:
	particules.initial_velocity_min *= facteur
	particules.initial_velocity_max *= facteur
	particules.emission_sphere_radius *= facteur
	particules.emission_ring_radius *= facteur
	particules.emission_ring_inner_radius *= facteur
	var grossir := sqrt(facteur)
	particules.scale_amount_min *= grossir
	particules.scale_amount_max *= grossir
	particules.color = _teinter(particules.color)
	particules.one_shot = true
	particules.restart()


# L'éclair de lumière : une boule lumineuse face à la caméra, qui grossit en s'effaçant.
# Elle passe devant le reste (comme un éblouissement).
func _eclair_de_lumiere() -> void:
	var flash := _forme(
		_forme_partagee(&"carre"), MateriauxEffets.image_ronde(), _teinter(couleur_flash)
	)
	var materiau := flash.material_override as StandardMaterial3D
	materiau.no_depth_test = true
	flash.position.y = hauteur_flash
	var diametre := 2.0 * taille * part_flash
	flash.scale = Vector3.ONE * diametre * 0.4
	var animation := flash.create_tween().set_parallel(true)
	animation.tween_property(flash, "scale", Vector3.ONE * diametre, duree_flash) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	animation.tween_property(materiau, "albedo_color:a", 0.0, duree_flash)


# L'onde : un anneau de lumière posé au sol, qui s'élargit jusqu'à la taille de l'effet
# (pour une explosion : jusqu'au bord de la zone touchée).
func _onde() -> void:
	var onde := _forme(
		_forme_partagee(&"onde"), MateriauxEffets.image_anneau(), _teinter(couleur_onde)
	)
	onde.position.y = HAUTEUR_SOL - position.y
	onde.scale = Vector3.ONE * taille * 0.15
	var animation := onde.create_tween().set_parallel(true)
	animation.tween_property(onde, "scale", Vector3.ONE * taille, duree_onde) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	animation.tween_property(onde.material_override, "albedo_color:a", 0.0, duree_onde) \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


# La lueur : une tache de lumière ronde au sol, qui s'efface (le sol éclairé par l'effet).
func _lueur() -> void:
	var lueur := _forme(
		_forme_partagee(&"lueur"), MateriauxEffets.image_ronde(), _teinter(couleur_lueur)
	)
	lueur.position.y = HAUTEUR_SOL + 0.01 - position.y
	lueur.scale = Vector3.ONE * taille * part_lueur
	var animation := lueur.create_tween()
	animation.tween_property(lueur.material_override, "albedo_color:a", 0.0, duree_lueur)


# Une forme lumineuse (additive) avec cette image, ajoutée à l'effet. Un carré (QuadMesh)
# regarde toujours la caméra ; une plaque (PlaneMesh) reste posée à plat.
func _forme(forme: PrimitiveMesh, image: Texture2D, couleur: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = forme
	instance.material_override = MateriauxEffets.materiau_lumineux(
		image, couleur, true, forme is QuadMesh
	)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance


# Une forme partagée par tous les effets (faite la première fois) : le carré qui regarde la
# caméra (« carre »), la plaque de l'onde (« onde ») ou celle de la lueur (« lueur »).
static func _forme_partagee(nom: StringName) -> PrimitiveMesh:
	if not _formes.has(nom):
		if nom == &"carre":
			_formes[nom] = QuadMesh.new()
		else:
			var plaque := PlaneMesh.new()
			var cote := 2.0 / MateriauxEffets.PLACE_ANNEAU if nom == &"onde" else 2.0
			plaque.size = Vector2.ONE * cote
			_formes[nom] = plaque
	return _formes[nom] as PrimitiveMesh


# Une couleur de la scène, prise dans la teinte de l'effet (si l'effet en a une).
func _teinter(couleur: Color) -> Color:
	if teinte.a <= 0.0:
		return couleur
	return Color(couleur.r * teinte.r, couleur.g * teinte.g, couleur.b * teinte.b, couleur.a)
