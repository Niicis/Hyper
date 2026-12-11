# zone_element.gd
# Une zone au sol qui pose un élément sur les ennemis qui s'y trouvent
# (ex. la traînée de feu des Bottes de braise), puis disparaît.
class_name ZoneElement
extends Area3D

# Toutes les zones sont dans ce groupe (pour savoir si le joueur se tient dans une zone de feu).
const GROUPE: StringName = &"zones_element"

# Vrai pendant qu'une zone pose son élément (étape 255) : la Sangsue ne soigne pas ces malus-là
# (posés par un effet au sol, pas par un coup).
static var pose_en_cours: bool = false

## Durée de vie de la zone, en secondes.
@export var duree: float = 2.0
## Temps (s) entre deux applications de l'élément sur les ennemis présents.
## (Ex. la zone du Tourbillon de feu : 2 s, pour une brûlure qui monte 4 fois moins vite.)
@export var intervalle: float = 0.5
## Temps (s) entre deux « le joueur est dans la zone » (objets : l'Écaille de dragon soigne).
@export var intervalle_joueur: float = 0.5

# Réglés par celui qui crée la zone, avant de l'ajouter.
var element: Element
var source: Node3D

var temps_restant: float = 0.0
var temps_avant_effet: float = 0.0
var temps_avant_joueur: float = 0.0
var materiau := StandardMaterial3D.new()

@onready var forme: MeshInstance3D = $Forme
@onready var collision: CollisionShape3D = $Collision


func _ready() -> void:
	add_to_group(GROUPE)
	temps_restant = duree
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var couleur := element.couleur if element != null else Color.WHITE
	materiau.albedo_color = Color(couleur, 0.45)
	forme.material_override = materiau


func _physics_process(delta: float) -> void:
	temps_restant -= delta
	temps_avant_effet -= delta
	temps_avant_joueur -= delta
	# Deux comptes à rebours séparés : l'élément posé sur les ennemis, et le joueur prévenu.
	if temps_avant_effet <= 0.0:
		temps_avant_effet = intervalle
		_appliquer_aux_ennemis()
	if temps_avant_joueur <= 0.0:
		temps_avant_joueur = intervalle_joueur
		_prevenir_le_joueur()
	# La zone pâlit pendant sa dernière demi-seconde.
	materiau.albedo_color.a = 0.45 * clampf(temps_restant / 0.5, 0.0, 1.0)
	if temps_restant <= 0.0:
		queue_free()


# Le rayon de la zone (celui de sa forme de collision, un cylindre).
func rayon() -> float:
	var cylindre := collision.shape as CylinderShape3D
	return cylindre.radius if cylindre != null else 0.8


# Ce point est-il dans la zone ? (vu de dessus : on ignore la hauteur)
func contient(point: Vector3) -> bool:
	var ecart := point - global_position
	ecart.y = 0.0
	return ecart.length() <= rayon()


# Le joueur se tient-il dans une zone de cet élément (ex. une zone de feu) ?
static func joueur_dans_zone(joueur: Node3D, element_voulu: Element) -> bool:
	for noeud in joueur.get_tree().get_nodes_in_group(GROUPE):
		var zone := noeud as ZoneElement
		if zone != null and zone.element == element_voulu and zone.contient(joueur.global_position):
			return true
	return false


# Le joueur est dans la zone : ses objets peuvent réagir (ex. l'Écaille de dragon soigne).
func _prevenir_le_joueur() -> void:
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if joueur != null and contient(joueur.global_position):
		Objet.notifier_joueur_dans_zone(joueur, element)
		# Exploits : le temps passé dans une zone de cet élément (ex. « temps_zone_feu »).
		Exploits.ajouter(Exploits.cle("temps_zone_", element), intervalle_joueur)


func _appliquer_aux_ennemis() -> void:
	if element == null:
		return
	var lanceur: Node3D = source if is_instance_valid(source) else null
	pose_en_cours = true
	for corps in get_overlapping_bodies():
		if corps is Ennemi:
			(corps as Ennemi).appliquer_element(element, lanceur)
	pose_en_cours = false
