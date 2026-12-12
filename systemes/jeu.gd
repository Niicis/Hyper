# jeu.gd
# Le « chef d'orchestre » du jeu. C'est un « autoload » : Godot le crée
# automatiquement au lancement, il existe en permanence (même quand on
# change de salle) et on peut l'appeler de partout sous le nom « Jeu ».
# (Il est déclaré dans Projet > Paramètres du projet, onglet « Globals ».)
# Pour l'instant, il s'occupe de passer d'un lieu à l'autre.
extends Node

const SCENE_HUB: String = "res://niveaux/hub.tscn"
const SCENE_PARTIE: String = "res://niveaux/partie.tscn"
const SCENE_BAC_A_SABLE: String = "res://niveaux/bac_a_sable.tscn"
## La vérification faite par GitHub à chaque construction de la version web.
const VERIFICATION: String = "res://systemes/verification/verifier_decor.gd"
## Essai sans écran : une partie jouée toute seule (« -- --partie-auto », dossier outils/ : absent
## de la version publiée).
const PARTIE_AUTO: String = "res://outils/essais/partie_auto.gd"
## Changement de lieu (étape 249) : images attendues avant (pour que l'écran « Chargement… »
## soit bien affiché) et après (le temps que le nouveau lieu se construise), puis le fondu (s).
const IMAGES_AVANT_CHANGEMENT: int = 2
const IMAGES_APRES_CHANGEMENT: int = 3
const DUREE_OUVERTURE: float = 0.35

# Vrai pendant une partie (réglé par la partie elle-même), faux dans le hub.
var en_partie: bool = false
# L'écran noir « Chargement… » des changements de lieu (étape 249). Le jeu se fige un instant
# le temps de fabriquer le nouveau lieu (hub, partie...) : derrière cet écran, ça ne se voit
# plus (avant, l'image restait bloquée sur l'ancien lieu).
var rideau: Rideau = null
var changement_en_cours: bool = false


func _ready() -> void:
	rideau = Rideau.new()
	add_child(rideau)
	# Seulement si le jeu est lancé avec « -- --verifier-decor » (par GitHub, sans écran) :
	# get_cmdline_user_args() = ce qui suit « -- » dans la commande.
	for essai: Array in [["--verifier-decor", VERIFICATION], ["--partie-auto", PARTIE_AUTO]]:
		if OS.get_cmdline_user_args().has(str(essai[0])) and ResourceLoader.exists(str(essai[1])):
			var script := load(str(essai[1])) as GDScript
			if script != null:
				get_tree().root.add_child.call_deferred(script.new() as Node)


# Retour au hub de démarrage (après une mort ou une victoire).
func aller_au_hub() -> void:
	en_partie = false
	# La progression des armes est enregistrée à chaque retour au hub.
	Progression.sauvegarder()
	_changer_de_scene(SCENE_HUB)


# Départ d'une nouvelle partie depuis le hub. En coop, c'est le réseau qui lance la partie pour
# tout le monde en même temps (Reseau.demander_depart, puis lancer_partie chez chacun).
func commencer_partie() -> void:
	if not Reseau.demander_depart():
		lancer_partie()


func lancer_partie() -> void:
	_changer_de_scene(SCENE_PARTIE)


# La salle d'essai, à côté du hub (pour tester sorts, objets, ennemis...).
func aller_au_bac_a_sable() -> void:
	en_partie = false
	_changer_de_scene(SCENE_BAC_A_SABLE)


func _changer_de_scene(chemin: String) -> void:
	# Si le jeu était en pause (écran de mort), on le relance.
	get_tree().paused = false
	if changement_en_cours:
		return
	changement_en_cours = true
	rideau.fermer_tout_de_suite(true)
	for _i in IMAGES_AVANT_CHANGEMENT:
		await get_tree().process_frame
	# Remplace toute la scène actuelle par une autre.
	get_tree().change_scene_to_file(chemin)
	for _i in IMAGES_APRES_CHANGEMENT:
		await get_tree().process_frame
	changement_en_cours = false
	rideau.ouvrir(DUREE_OUVERTURE)
