# coffre.gd
# Le coffre d'une salle au trésor : il apparaît quand les ennemis sont vaincus.
# En l'ouvrant (E ou B), on choisit 1 trésor parmi 3 (sorts et objets). Une seule fois.
# Le coffre de statistique (coffre_statistique.tscn) est le même coffre, avec un autre
# catalogue (les bonus généraux) et d'autres couleurs. Le trésor de Midas
# (coffre_midas.tscn) propose TOUS les trésors du catalogue, dans une liste.
extends StaticBody3D

const COULEUR_OUVERT: Color = Color(0.35, 0.3, 0.25)

## Les trésors possibles (sorts et objets).
@export var catalogue: CatalogueBonus
## Le titre et le sous-titre de l'écran de choix.
@export var titre: String = "Trésor !"
@export var sous_titre: String = "Choisis un trésor"
## Si coché : on peut choisir n'importe quel trésor du catalogue (pas encore possédé), dans
## une liste, au lieu de 3 tirés au hasard (le trésor de Midas).
@export var tout_proposer: bool = false
## La boîte de dialogue qui affiche cette liste (interface/boite_dialogue.tscn).
@export var scene_dialogue: PackedScene

var ouvert: bool = false
# Les trésors proposés dans la liste (trésor de Midas), et la boîte de dialogue.
var offres_liste: Array[Bonus] = []
var dialogue: BoiteDialogue = null

@onready var interaction: Interactif = $Interaction
@onready var couvercle: MeshInstance3D = $Couvercle
@onready var etiquette: Label3D = $Etiquette


func _ready() -> void:
	interaction.interagi.connect(_ouvrir)


func _ouvrir() -> void:
	if tout_proposer:
		_ouvrir_liste()
		return
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if ouvert or hud == null or catalogue == null:
		return
	_marquer_ouvert()
	hud.ouvrir_tresor(catalogue, titre, sous_titre)


# Le coffre est ouvert : on ne peut plus s'en servir ; le couvercle pivote vers l'arrière
# et devient terne.
func _marquer_ouvert() -> void:
	ouvert = true
	interaction.actif = false
	etiquette.text = "Coffre ouvert"
	var materiau := StandardMaterial3D.new()
	materiau.albedo_color = COULEUR_OUVERT
	couvercle.material_override = materiau
	couvercle.rotation.x = -1.1


# Le trésor de Midas : la liste de tous les trésors (débloqués, pas encore possédés).
# « Plus tard » referme la liste : le coffre reste fermé, on peut revenir.
func _ouvrir_liste() -> void:
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if ouvert or joueur == null or catalogue == null or scene_dialogue == null:
		return
	var aucun: Array[Bonus] = []
	offres_liste = catalogue.disponibles_pour(aucun, joueur)
	var choix := PackedStringArray()
	for bonus in offres_liste:
		choix.append("%s\n%s" % [bonus.nom_avec_icone(), bonus.description])
	choix.append("Plus tard")
	if dialogue == null:
		dialogue = scene_dialogue.instantiate() as BoiteDialogue
		add_child(dialogue)
	var message := sous_titre if not offres_liste.is_empty() else "Tu as déjà tous les trésors !"
	dialogue.montrer(titre, message, choix, _quand_tresor_choisi)


func _quand_tresor_choisi(index: int) -> void:
	if index >= offres_liste.size():
		return
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if joueur == null:
		return
	joueur.appliquer_bonus(offres_liste[index])
	_marquer_ouvert()
