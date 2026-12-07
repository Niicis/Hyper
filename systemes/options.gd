# options.gd
# Autoload « Options » : les réglages choisis par la personne qui joue (menu Pause).
# Ils sont sauvegardés dans user://options.cfg et gardés d'une partie à l'autre.
extends Node

signal options_changees
## Une autre tenue a été choisie (chez Zango) : le joueur refait son modèle 3D.
signal tenue_changee

const CHEMIN: String = "user://options.cfg"

# Au tactile : si on attaque sans diriger le joystick, le personnage se tourne
# tout seul vers l'ennemi le plus proche.
var aide_visee: bool = true
# Visée automatique des sorts (étape 226, demande du 07/12/2026), au clavier, à la manette et au
# doigt : un sort part vers l'ennemi le plus « en face » du personnage (voir LanceurSort).
var visee_auto_sorts: bool = true
# L'écran tremble un peu aux gros coups et quand on est touché (voir l'autoload Ressenti).
var tremblement_ecran: bool = true
# Les torches et bougies du décor éclairent vraiment autour d'elles (plus beau, mais plus
# lourd à dessiner : à décocher si le jeu rame). Voir LueurDecor.
var lumieres_torches: bool = true
# Affiche le compteur d'images par seconde en haut à gauche (voir CompteurImages).
var compteur_images: bool = false
# La tenue du héros (étape 235) : le chemin de son fichier (donnees/tenues/*.tres) ; vide =
# la tenue de base. Choisie gratuitement chez Zango le Dozo, onglet « Sapologie ».
var tenue: String = ""


func _ready() -> void:
	charger()


func definir_aide_visee(active: bool) -> void:
	aide_visee = active
	sauvegarder()
	options_changees.emit()


func definir_visee_auto_sorts(active: bool) -> void:
	visee_auto_sorts = active
	sauvegarder()
	options_changees.emit()


func definir_tremblement_ecran(active: bool) -> void:
	tremblement_ecran = active
	sauvegarder()
	options_changees.emit()


func definir_lumieres_torches(active: bool) -> void:
	lumieres_torches = active
	sauvegarder()
	options_changees.emit()


func definir_compteur_images(active: bool) -> void:
	compteur_images = active
	sauvegarder()
	options_changees.emit()


func definir_tenue(chemin: String) -> void:
	tenue = chemin
	sauvegarder()
	tenue_changee.emit()


func charger() -> void:
	var fichier := ConfigFile.new()
	if fichier.load(CHEMIN) != OK:
		# Pas encore de fichier (premier lancement) : on garde les valeurs par défaut.
		return
	aide_visee = bool(fichier.get_value("commandes", "aide_visee", aide_visee))
	visee_auto_sorts = bool(fichier.get_value("commandes", "visee_auto_sorts", visee_auto_sorts))
	tremblement_ecran = bool(fichier.get_value("affichage", "tremblement_ecran", tremblement_ecran))
	lumieres_torches = bool(fichier.get_value("affichage", "lumieres_torches", lumieres_torches))
	compteur_images = bool(fichier.get_value("affichage", "compteur_images", compteur_images))
	tenue = str(fichier.get_value("apparence", "tenue", tenue))


func sauvegarder() -> void:
	var fichier := ConfigFile.new()
	fichier.set_value("commandes", "aide_visee", aide_visee)
	fichier.set_value("commandes", "visee_auto_sorts", visee_auto_sorts)
	fichier.set_value("affichage", "tremblement_ecran", tremblement_ecran)
	fichier.set_value("affichage", "lumieres_torches", lumieres_torches)
	fichier.set_value("affichage", "compteur_images", compteur_images)
	fichier.set_value("apparence", "tenue", tenue)
	fichier.save(CHEMIN)
