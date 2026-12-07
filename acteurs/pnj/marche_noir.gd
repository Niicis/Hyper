# marche_noir.gd
# Le Shopper du marché noir (étape 196, demande du 05/12/2026) : un marchand encapuchonné qui
# apparaît très rarement quand une salle est terminée (10 fois plus rarement que le Shopper).
# Il vend des AMÉLIORATIONS : chacune se choisit comme une montée de niveau (un élément ou
# « Neutre », puis 1 bonus parmi 3), sans gagner de niveau. 300 or l'une, autant qu'on veut
# tant qu'on a l'or.
extends StaticBody3D

const TITRE: String = "Marché noir"
## L'animation jouée à chaque vente (celle du voleur KayKit : bras levé).
const ANIMATION_VENTE: String = "Cheer"

## Le prix d'une amélioration (en or).
@export var prix: int = 300
## La boîte de dialogue (interface/boite_dialogue.tscn).
@export var scene_dialogue: PackedScene
## Son modèle 3D : le voleur à capuche, repeint en violet sombre et or
## (donnees/modeles/marchand_noir.tres). Sans modèle, il garde sa forme simple.
@export var modele: DescriptionModele

var dialogue: BoiteDialogue = null
var anime: ModeleAnime = null
# Vrai si la boîte de dialogue ouverte propose d'acheter (son 1er choix).
var achat_propose: bool = false

@onready var interaction: Interactif = $Interaction


func _ready() -> void:
	interaction.interagi.connect(_parler)
	# Le modèle 3D se pose dans le nœud « Modele » (tourné vers le joueur) ; la forme simple
	# est alors cachée.
	var support := $Modele as Node3D
	anime = ModeleAnime.creer(support, modele)
	if anime != null:
		for enfant in support.get_children():
			if enfant != anime:
				(enfant as Node3D).visible = false


func _process(delta: float) -> void:
	if anime != null:
		anime.mettre_a_jour(delta, 0.0)


func _parler() -> void:
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if joueur == null or scene_dialogue == null:
		return
	if dialogue == null:
		dialogue = scene_dialogue.instantiate() as BoiteDialogue
		add_child(dialogue)
	var message := "Psst... Des améliorations, comme si tu montais de niveau.\n" \
		+ "%d 🪙 l'une. Tu as %d 🪙." % [prix, joueur.or_possede]
	var choix := PackedStringArray(["Acheter (%d 🪙)" % prix, "Plus tard"])
	achat_propose = true
	if not _reste_des_ameliorations(joueur):
		message = "Je n'ai plus rien pour toi... Tu as déjà tout."
		choix = PackedStringArray(["Partir"])
		achat_propose = false
	elif joueur.or_possede < prix:
		message += "\nReviens quand tu auras assez d'or."
		choix = PackedStringArray(["Plus tard"])
		achat_propose = false
	dialogue.montrer(TITRE, message, choix, _quand_choisi)


func _quand_choisi(choix: int) -> void:
	if not achat_propose or choix != 0:
		return
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if joueur == null or not joueur.depenser_or(prix):
		return
	if anime != null:
		anime.jouer_action(ANIMATION_VENTE)
	# La boîte de dialogue relance le jeu à la fin de cette image : on attend l'image suivante
	# pour ouvrir l'écran de choix (sinon il serait aussitôt « dépausé »).
	await get_tree().process_frame
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if hud != null:
		hud.offrir_ameliorations(1, TITRE)


# Vrai s'il reste au moins un bonus de montée de niveau à proposer (sinon, on ne vend rien :
# le joueur paierait pour un écran de choix vide).
func _reste_des_ameliorations(joueur: Joueur) -> bool:
	# Par le joueur : le marchand n'est pas encore dans la salle quand la partie pose la question.
	var hud := joueur.get_tree().get_first_node_in_group(&"hud") as Hud
	if hud == null or hud.catalogue == null:
		return false
	return not hud.catalogue.disponibles_pour(joueur.bonus_obtenus, joueur).is_empty()


# Vrai s'il a quelque chose à vendre (appelée par la partie avant de le placer dans la salle).
func a_quelque_chose_a_vendre(joueur: Joueur) -> bool:
	return _reste_des_ameliorations(joueur)
