# coffre.gd
# Le coffre d'une salle au trésor : il apparaît quand les ennemis sont vaincus.
# En l'ouvrant (E ou B), on choisit 1 trésor parmi 3 (sorts et objets). Une seule fois.
extends StaticBody3D

const COULEUR_OUVERT: Color = Color(0.35, 0.3, 0.25)

## Les trésors possibles (sorts et objets).
@export var catalogue: CatalogueBonus

var ouvert: bool = false

@onready var interaction: Interactif = $Interaction
@onready var couvercle: MeshInstance3D = $Couvercle
@onready var etiquette: Label3D = $Etiquette


func _ready() -> void:
	interaction.interagi.connect(_ouvrir)


func _ouvrir() -> void:
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if ouvert or hud == null or catalogue == null:
		return
	ouvert = true
	interaction.actif = false
	etiquette.text = "Coffre ouvert"
	# Le couvercle s'ouvre (il pivote vers l'arrière) et devient terne.
	var materiau := StandardMaterial3D.new()
	materiau.albedo_color = COULEUR_OUVERT
	couvercle.material_override = materiau
	couvercle.rotation.x = -1.1
	hud.ouvrir_tresor(catalogue)
