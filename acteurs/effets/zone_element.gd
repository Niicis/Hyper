# zone_element.gd
# Une zone au sol qui pose un élément sur les ennemis qui s'y trouvent
# (ex. la traînée de feu des Bottes de braise), puis disparaît.
class_name ZoneElement
extends Area3D

## Durée de vie de la zone, en secondes.
@export var duree: float = 2.0
## Temps (s) entre deux applications de l'élément sur les ennemis présents.
@export var intervalle: float = 0.5

# Réglés par celui qui crée la zone, avant de l'ajouter.
var element: Element
var source: Node3D

var temps_restant: float = 0.0
var temps_avant_effet: float = 0.0
var materiau := StandardMaterial3D.new()

@onready var forme: MeshInstance3D = $Forme


func _ready() -> void:
	temps_restant = duree
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var couleur := element.couleur if element != null else Color.WHITE
	materiau.albedo_color = Color(couleur, 0.45)
	forme.material_override = materiau


func _physics_process(delta: float) -> void:
	temps_restant -= delta
	temps_avant_effet -= delta
	if temps_avant_effet <= 0.0:
		temps_avant_effet = intervalle
		_appliquer_aux_ennemis()
	# La zone pâlit pendant sa dernière demi-seconde.
	materiau.albedo_color.a = 0.45 * clampf(temps_restant / 0.5, 0.0, 1.0)
	if temps_restant <= 0.0:
		queue_free()


func _appliquer_aux_ennemis() -> void:
	if element == null:
		return
	var lanceur: Node3D = source if is_instance_valid(source) else null
	for corps in get_overlapping_bodies():
		if corps is Ennemi:
			(corps as Ennemi).appliquer_element(element, lanceur)
