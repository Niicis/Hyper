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

# Vrai pendant une partie (réglé par la partie elle-même), faux dans le hub.
var en_partie: bool = false


# Retour au hub de démarrage (après une mort ou une victoire).
func aller_au_hub() -> void:
	en_partie = false
	# La progression des armes est enregistrée à chaque retour au hub.
	Progression.sauvegarder()
	_changer_de_scene(SCENE_HUB)


# Départ d'une nouvelle partie depuis le hub.
func commencer_partie() -> void:
	_changer_de_scene(SCENE_PARTIE)


# La salle d'essai, à côté du hub (pour tester sorts, objets, ennemis...).
func aller_au_bac_a_sable() -> void:
	en_partie = false
	_changer_de_scene(SCENE_BAC_A_SABLE)


func _changer_de_scene(chemin: String) -> void:
	# Si le jeu était en pause (écran de mort), on le relance.
	get_tree().paused = false
	# Remplace toute la scène actuelle par une autre.
	get_tree().change_scene_to_file(chemin)
