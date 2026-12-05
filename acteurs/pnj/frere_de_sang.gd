# frere_de_sang.gd
# Le Frère de sang, le personnage de la salle du même nom (salle spéciale rare, comme le
# Parieur). Il ressemble au joueur, mais tout noir, avec une cape rouge. Quand on lui parle,
# il offre 3 améliorations : chacune se choisit comme une montée de niveau (un élément ou
# « Général », puis 1 bonus parmi 3), sans gagner de niveau. Il ne les donne qu'une fois.
extends StaticBody3D

const NOMBRE_AMELIORATIONS: int = 3
const TITRE: String = "Le Frère de sang"
## L'animation jouée quand on accepte son pacte (celle du chevalier KayKit : bras levé).
const ANIMATION_PACTE: String = "Cheer"

## La boîte de dialogue (interface/boite_dialogue.tscn).
@export var scene_dialogue: PackedScene
## Son modèle 3D (étape 195) : le chevalier du héros, repeint en noir avec une cape rouge
## (donnees/modeles/frere_de_sang.tres). Sans modèle, il garde sa forme simple (capsule).
@export var modele: DescriptionModele

var dialogue: BoiteDialogue = null
var deja_donne: bool = false
var anime: ModeleAnime = null

@onready var interaction: Interactif = $Interaction


func _ready() -> void:
	interaction.interagi.connect(_parler)
	# Le modèle 3D se pose dans le nœud « Modele » (tourné vers le joueur) ; la forme simple
	# (capsule, cape, lame) est alors cachée.
	var support := $Modele as Node3D
	anime = ModeleAnime.creer(support, modele)
	if anime != null:
		for enfant in support.get_children():
			if enfant != anime:
				(enfant as Node3D).visible = false


func _process(delta: float) -> void:
	# Il reste immobile : son animation de repos (et ses gestes, puis le retour au repos).
	if anime != null:
		anime.mettre_a_jour(delta, 0.0)


func _parler() -> void:
	if deja_donne or scene_dialogue == null:
		return
	if dialogue == null:
		dialogue = scene_dialogue.instantiate() as BoiteDialogue
		add_child(dialogue)
	var message := "Tu me ressembles, voyageur... Nous sommes du même sang.\n" \
		+ "Prends ceci : %d améliorations, à choisir comme si tu montais de niveau." \
		% NOMBRE_AMELIORATIONS
	dialogue.montrer(TITRE, message, PackedStringArray(["Accepter"]), _quand_accepte)


func _quand_accepte(_choix: int) -> void:
	deja_donne = true
	interaction.actif = false
	# Il lève son épée, satisfait du pacte.
	if anime != null:
		anime.jouer_action(ANIMATION_PACTE)
	# La boîte de dialogue relance le jeu à la fin de cette image : on attend l'image suivante
	# pour ouvrir l'écran de choix (sinon il serait aussitôt « dépausé »).
	await get_tree().process_frame
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if hud != null:
		hud.offrir_ameliorations(NOMBRE_AMELIORATIONS, TITRE)
