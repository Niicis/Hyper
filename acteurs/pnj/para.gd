# para.gd
# Para, le héraut de la salle d'entrée (l'antichambre, avant le donjon ; étape 249, demande du
# 10/12/2026). Il garde l'entrée et connaît tous les boss : bientôt, il présentera les nouveaux.
# Pour l'instant, il le dit quand on lui parle.
extends StaticBody3D

const TITRE: String = "Para"
## Le geste qu'il fait en saluant le joueur (animation du mage KayKit : bras levés).
const ANIMATION_SALUT: String = "Cheer"

## La boîte de dialogue (interface/boite_dialogue.tscn).
@export var scene_dialogue: PackedScene
## Son modèle 3D : le mage, en bleu nuit et argent (donnees/modeles/para.tres).
@export var modele: DescriptionModele

var dialogue: BoiteDialogue = null
var anime: ModeleAnime = null

@onready var interaction: Interactif = $Interaction


func _ready() -> void:
	interaction.interagi.connect(_parler)
	anime = PersonnageAntichambre.habiller($Modele as Node3D, modele)


func _process(delta: float) -> void:
	if anime != null:
		anime.mettre_a_jour(delta, 0.0)


func _parler() -> void:
	if scene_dialogue == null:
		return
	if dialogue == null:
		dialogue = scene_dialogue.instantiate() as BoiteDialogue
		add_child(dialogue)
	var message := "Bienvenue, voyageur ! Moi, c'est Para.\n" \
		+ "Je garde l'entrée du donjon, et je connais tous ses boss...\n" \
		+ "Bientôt, je te présenterai de nouveaux boss. Reviens me voir !"
	dialogue.montrer(TITRE, message, PackedStringArray(["J'ai hâte !"]), _quand_salue)


func _quand_salue(_choix: int) -> void:
	if anime != null:
		anime.jouer_action(ANIMATION_SALUT)
