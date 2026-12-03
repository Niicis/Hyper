# element.gd
# Un élément (feu, foudre...). Quand une attaque imprégnée d'un élément
# touche une cible, l'élément pose son statut sur elle.
# Ajouter un élément = créer un fichier .tres (dans donnees/elements/),
# sans toucher au code.
class_name Element
extends Resource

@export var nom: String = "Élément"
## Couleur de l'élément (zone d'attaque, lame, textes...).
@export var couleur: Color = Color(1, 1, 1)
## Son emoji (ex. 🔥), affiché sur sa carte quand on monte de niveau.
@export var icone: String = ""
## Ce qu'il fait, en une ou deux phrases (carte de la montée de niveau).
@export_multiline var description: String = ""
## Le statut posé sur la cible à chaque coup (brûlure, charge de foudre...).
## Peut rester vide : le vent, par exemple, ne pose pas de statut.
@export var statut: Statut
## Recul ajouté à chaque coup (le vent repousse les ennemis bien plus loin).
@export var recul_bonus: float = 0.0
## Sur le COMBO du joueur : les coups avant le dernier ATTIRENT la cible vers lui, avec cette
## force, au lieu de la repousser ; le dernier coup la repousse (0 = rien de spécial).
## Ex. le vent (étape 94) : deux coups qui rapprochent les ennemis, le troisième qui les chasse.
@export var attraction_combo: float = 0.0
## La zone que laisse au sol une attaque « qui laisse une zone » quand elle porte cet élément
## (ex. le feu : une zone qui brûle les ennemis ; voir Attaque.laisse_zone_element).
@export var scene_zone: PackedScene
## Les RÉACTIONS que déclenchent les coups de cet élément sur un ennemi qui porte beaucoup
## de cumuls d'un autre statut (ex. le vent : la Tornade de fuego, sur 10 Brûlures ou plus).
@export var reactions: Array[ReactionElementaire] = []

@export_group("Orbes")
## Si renseigné : tous les « Coups Par Orbe » coups de cet élément qui touchent, une orbe
## apparaît près de l'ennemi touché (ex. l'eau : une orbe qui soigne le joueur qui la
## ramasse, ou blesse l'ennemi qui la touche).
@export var scene_orbe: PackedScene
@export var coups_par_orbe: int = 5


# Le nom précédé de son emoji : « 🔥 Feu ».
func nom_avec_icone() -> String:
	return nom if icone.is_empty() else "%s %s" % [icone, nom]
