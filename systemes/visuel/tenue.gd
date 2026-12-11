# tenue.gd
# Une tenue du héros (étape 235, demande du 07/12/2026) : le même chevalier (mêmes animations,
# même épée), avec d'autres couleurs et d'autres pièces d'armure (casque ou tête nue, cape ou non,
# forme du bouclier, ornement sur la tête). Tout cela est dans sa fiche de modèle (« Modele »).
# On la choisit gratuitement chez Zango le Dozo (onglet « Sapologie ») ; le choix est gardé dans
# les réglages (Options.tenue = le chemin du fichier de la tenue).
# Ajouter une tenue = une fiche de modèle (donnees/modeles/), un fichier .tres dans
# donnees/tenues/, et l'ajouter au catalogue donnees/tenues/catalogue.tres.
class_name Tenue
extends Resource

@export var nom: String = ""
## Son « image » : un emoji, qui doit faire partie de la police des emojis.
@export var icone: String = ""
## Une phrase pour la décrire (affichée chez Zango).
@export_multiline var description: String = ""
## La fiche du modèle 3D : couleurs (texture repeinte), pièces cachées, ornement sur la tête.
@export var modele: DescriptionModele
## Le modèle que prend Buddy (l'allié) avec cette tenue, un par niveau de Buddy (étape 265 :
## la tenue Ninja le change en grenouille). Vide = son modèle habituel. Voir TenueBuddy.
@export var modeles_buddy: Array[DescriptionModele] = []


# « 🌙 Prince de la nuit ».
func nom_avec_icone() -> String:
	if icone.is_empty():
		return nom
	return "%s %s" % [icone, nom]


# La tenue choisie (Options.tenue), ou null si aucune n'est choisie (ou si son fichier
# ne se charge plus).
static func choisie() -> Tenue:
	var chemin := Options.tenue
	if chemin.is_empty() or not ResourceLoader.exists(chemin):
		return null
	return load(chemin) as Tenue


# La fiche du modèle de la tenue choisie, ou « par_defaut » s'il n'y en a pas.
static func modele_choisi(par_defaut: DescriptionModele) -> DescriptionModele:
	var tenue := choisie()
	if tenue == null or tenue.modele == null:
		return par_defaut
	return tenue.modele
