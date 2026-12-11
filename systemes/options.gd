# options.gd
# Autoload « Options » : les réglages choisis par la personne qui joue (menu Pause).
# Ils sont sauvegardés dans user://options.cfg et gardés d'une partie à l'autre.
extends Node

signal options_changees
## Une autre tenue a été choisie (chez Zango) : le joueur refait son modèle 3D.
signal tenue_changee
## La luminosité ou le contraste a changé : les lieux règlent leur image (EnvironnementReglable).
signal image_changee

const CHEMIN: String = "user://options.cfg"
# Luminosité et contraste de l'image : 1 = 100 % = l'image normale du jeu.
const IMAGE_PAR_DEFAUT: float = 1.0
# Attente avant d'écrire le fichier quand on bouge un curseur (pas à chaque petit pas).
const DELAI_SAUVEGARDE: float = 0.5

# Au tactile : si on attaque sans diriger le joystick, le personnage se tourne
# tout seul vers l'ennemi le plus proche.
var aide_visee: bool = true
# Visée automatique des sorts (étape 226, demande du 07/12/2026), au clavier, à la manette et au
# doigt : un sort part vers l'ennemi le plus « en face » du personnage (voir LanceurSort).
var visee_auto_sorts: bool = true
# Contrôle à une main au tactile (étape 258, demande du 11/12/2026) : le doigt glisse pour
# marcher, touche pour attaquer, balaie pour esquiver (voir GestesUneMain). Faux = les anciens
# boutons Attaque et Roulade, avec le joystick à gauche.
var controle_une_main: bool = true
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
# Luminosité et contraste de l'image 3D (étape 245), de 0,5 à 1,5 (menu Pause > Options > Image).
var luminosite: float = IMAGE_PAR_DEFAUT
var contraste: float = IMAGE_PAR_DEFAUT
# Une sauvegarde est déjà prévue (voir _sauvegarder_bientot).
var sauvegarde_prevue: bool = false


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


# Un réglage à cocher, d'après son nom (les cases CaseOption du menu Pause, étape 258).
func definir_option(nom: StringName, active: bool) -> void:
	set(nom, active)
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


func definir_luminosite(valeur: float) -> void:
	luminosite = valeur
	image_changee.emit()
	_sauvegarder_bientot()


func definir_contraste(valeur: float) -> void:
	contraste = valeur
	image_changee.emit()
	_sauvegarder_bientot()


# Le bouton « Par défaut » de la section Image : luminosité et contraste à 100 %.
func remettre_image_par_defaut() -> void:
	luminosite = IMAGE_PAR_DEFAUT
	contraste = IMAGE_PAR_DEFAUT
	image_changee.emit()
	sauvegarder()


func charger() -> void:
	var fichier := ConfigFile.new()
	if fichier.load(CHEMIN) != OK:
		# Pas encore de fichier (premier lancement) : on garde les valeurs par défaut.
		return
	aide_visee = bool(fichier.get_value("commandes", "aide_visee", aide_visee))
	visee_auto_sorts = bool(fichier.get_value("commandes", "visee_auto_sorts", visee_auto_sorts))
	controle_une_main = bool(fichier.get_value("commandes", "une_main", controle_une_main))
	tremblement_ecran = bool(fichier.get_value("affichage", "tremblement_ecran", tremblement_ecran))
	lumieres_torches = bool(fichier.get_value("affichage", "lumieres_torches", lumieres_torches))
	compteur_images = bool(fichier.get_value("affichage", "compteur_images", compteur_images))
	tenue = str(fichier.get_value("apparence", "tenue", tenue))
	luminosite = clampf(float(fichier.get_value("affichage", "luminosite", luminosite)), 0.5, 1.5)
	contraste = clampf(float(fichier.get_value("affichage", "contraste", contraste)), 0.5, 1.5)


func sauvegarder() -> void:
	var fichier := ConfigFile.new()
	fichier.set_value("commandes", "aide_visee", aide_visee)
	fichier.set_value("commandes", "visee_auto_sorts", visee_auto_sorts)
	fichier.set_value("commandes", "une_main", controle_une_main)
	fichier.set_value("affichage", "tremblement_ecran", tremblement_ecran)
	fichier.set_value("affichage", "lumieres_torches", lumieres_torches)
	fichier.set_value("affichage", "compteur_images", compteur_images)
	fichier.set_value("apparence", "tenue", tenue)
	fichier.set_value("affichage", "luminosite", luminosite)
	fichier.set_value("affichage", "contraste", contraste)
	fichier.save(CHEMIN)


# Pendant qu'on fait glisser un curseur, la valeur change à chaque petit pas : on n'écrit le
# fichier qu'une fois, un peu après (minuteur qui marche aussi pendant la pause du jeu).
func _sauvegarder_bientot() -> void:
	if sauvegarde_prevue:
		return
	sauvegarde_prevue = true
	await get_tree().create_timer(DELAI_SAUVEGARDE, true, false, true).timeout
	sauvegarde_prevue = false
	sauvegarder()
