# doxe.gd
# Doxe, le marchand de la salle d'entrée (l'antichambre, avant le donjon ; étape 249, demande
# du 10/12/2026). Il montre 2 objets tirés au hasard parmi ceux que le joueur a débloqués (et
# qu'il n'a pas encore), et en vend UN seul, contre de l'Essence (400 💎) : l'objet est tout de
# suite dans le sac du joueur, qui entre donc dans le donjon avec.
extends StaticBody3D

const TITRE: String = "Doxe"
const ANIMATION_VENTE: String = "Cheer"

## La boîte de dialogue (interface/boite_dialogue.tscn).
@export var scene_dialogue: PackedScene
## Son modèle 3D : le voleur à capuche, en bleu Essence (donnees/modeles/doxe.tres).
@export var modele: DescriptionModele
## Les objets qu'il peut vendre (les mêmes que le Shopper).
@export var catalogue: CatalogueBonus
@export var nombre_offres: int = 2
## Le prix d'un objet, en Essence (la monnaie permanente).
@export var prix_essence: int = 400

var dialogue: BoiteDialogue = null
var anime: ModeleAnime = null
var offres: Array[Bonus] = []
var vendu: bool = false

@onready var interaction: Interactif = $Interaction
@onready var nom: Label3D = $Nom


func _ready() -> void:
	interaction.interagi.connect(_parler)
	anime = PersonnageAntichambre.habiller($Modele as Node3D, modele)


func _process(delta: float) -> void:
	if anime != null:
		anime.mettre_a_jour(delta, 0.0)


func _parler() -> void:
	var joueur := _joueur()
	if joueur == null or scene_dialogue == null:
		return
	if vendu:
		_montrer("Il est dans ton sac. Bon voyage, et reviens-moi vivant !", ["Merci !"])
		return
	if offres.is_empty() and catalogue != null:
		var aucun: Array[Bonus] = []
		offres = catalogue.tirer(nombre_offres, aucun, joueur)
	if offres.is_empty():
		_montrer("Je n'ai rien pour toi aujourd'hui : tu as déjà tout ce que je vends !",
			["Dommage"])
		return
	var message := "Moi, c'est Doxe. Un objet pour la route ? Il sera déjà dans ton sac en " \
		+ "entrant dans le donjon.\nUn seul, %d 💎 (tu as %d 💎).\n" \
		% [prix_essence, Progression.essence()]
	var choix: Array[String] = []
	for offre in offres:
		message += "\n%s : %s" % [offre.nom_avec_icone(), offre.description]
		choix.append("%s (%d 💎)" % [offre.nom_avec_icone(), prix_essence])
	choix.append("Non merci")
	_montrer(message, choix, _quand_choisi)


func _quand_choisi(choix: int) -> void:
	var joueur := _joueur()
	if choix >= offres.size() or joueur == null:
		return
	var manque := prix_essence - Progression.essence()
	if manque > 0:
		_montrer("Il te manque %d 💎... Reviens quand tu en auras assez !" % manque, ["D'accord"])
		return
	var objet := offres[choix]
	Progression.ajouter_essence(-prix_essence)
	Progression.sauvegarder()
	joueur.appliquer_bonus(objet)
	vendu = true
	nom.text = "Doxe\n(vendu)"
	if anime != null:
		anime.jouer_action(ANIMATION_VENTE)
	_montrer("Marché conclu ! %s est dans ton sac. Bon voyage !" % objet.nom_avec_icone(),
		["Merci !"])


func _montrer(message: String, choix: Array, rappel: Callable = Callable()) -> void:
	if dialogue == null:
		dialogue = scene_dialogue.instantiate() as BoiteDialogue
		add_child(dialogue)
	var quand_choisi := rappel if rappel.is_valid() else Callable(self, "_rien")
	dialogue.montrer(TITRE, message, PackedStringArray(choix), quand_choisi)


# Pour un message sans suite : le choix ne fait rien de plus (la boîte se ferme).
func _rien(_choix: int) -> void:
	pass


func _joueur() -> Joueur:
	for noeud in get_tree().get_nodes_in_group(&"joueur"):
		if noeud is Joueur:
			return noeud as Joueur
	return null
