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

@export_group("Combinaison")
## Élément COMBINÉ (étape 158) : les éléments qu'il réunit (ex. Vents ardents : Feu et Vent).
## Ses cartes posent TOUS ces éléments à la fois. Vide = un élément simple.
## (N'y mettre QUE des éléments. La liste est écrite « Array[Resource] » et pas
## « Array[Element] » : une liste de son propre type dans un script empêche Godot de libérer
## ce script en se fermant, voir l'étape 162 du journal.)
@export var composants: Array[Resource] = []
## Le niveau qu'il faut atteindre dans CHACUN de ses composants pour qu'il soit proposé.
@export var niveau_requis_composants: int = 7
## Sa 2e couleur (celle du 2e élément combiné), sur ses cartes. Transparente = aucune.
@export var couleur_secondaire: Color = Color(0, 0, 0, 0)
## Vrai : à la montée de niveau, seules SES cartes sont proposées (pas de cartes sans
## élément pour compléter jusqu'à 3). Ex. Aquafulgur : Kirin, seul, puis Kirin 2 (étape 204).
@export var cartes_seules: bool = false

@export_group("Orbes")
## Si renseigné : tous les « Coups Par Orbe » coups de cet élément qui touchent, une orbe
## apparaît près de l'ennemi touché (ex. l'eau : une orbe qui soigne le joueur qui la
## ramasse, ou blesse l'ennemi qui la touche).
@export var scene_orbe: PackedScene
@export var coups_par_orbe: int = 5


# Le nom précédé de son emoji : « 🔥 Feu ».
func nom_avec_icone() -> String:
	return nom if icone.is_empty() else "%s %s" % [icone, nom]


# Est-ce un élément combiné (une « combinaison élémentaire ») ?
func est_combine() -> bool:
	return not composants.is_empty()


# Ce qu'il faut pour le débloquer (« 🔥 Feu niveau 10, 💨 Vent niveau 10 ») ; vide pour un
# élément simple.
func texte_combinaison() -> String:
	var morceaux := PackedStringArray()
	for composant in composants:
		var nom_composant := (composant as Element).nom_avec_icone()
		morceaux.append("%s niveau %d" % [nom_composant, niveau_requis_composants])
	return ", ".join(morceaux)
