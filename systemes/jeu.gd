# jeu.gd
# Le « chef d'orchestre » du jeu. C'est un « autoload » : Godot le crée
# automatiquement au lancement, il existe en permanence (même quand on
# change de salle) et on peut l'appeler de partout sous le nom « Jeu ».
# (Il est déclaré dans Projet > Paramètres du projet, onglet « Globals ».)
# Pour l'instant, il s'occupe de passer d'un lieu à l'autre.
extends Node

const SCENE_HUB: String = "res://niveaux/hub.tscn"
const SCENE_PREMIERE_SALLE: String = "res://niveaux/salle_test.tscn"


# Retour au hub de démarrage (après une mort ou une victoire).
func aller_au_hub() -> void:
	_changer_de_scene(SCENE_HUB)


# Départ d'une nouvelle partie depuis le hub.
func commencer_partie() -> void:
	_changer_de_scene(SCENE_PREMIERE_SALLE)


func _changer_de_scene(chemin: String) -> void:
	# Si le jeu était en pause (écran de mort), on le relance.
	get_tree().paused = false
	# Remplace toute la scène actuelle par une autre.
	get_tree().change_scene_to_file(chemin)
