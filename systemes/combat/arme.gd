# arme.gd
# Décrit une arme et son set d'attaques. Dans Hyper, une arme = une classe :
# elle définit toute la façon de combattre.
# Le set d'attaques a trois parties :
# - un combo (appui court sur « attaque », plusieurs fois de suite) ;
# - une attaque chargée (maintenir « attaque » puis relâcher) ;
# - une attaque spéciale (bouton « attaque_speciale »), avec un temps de recharge.
# Plus tard, ce set évoluera selon l'utilisation de l'arme (voir docs/DESIGN.md).
class_name Arme
extends Resource

# Les trois parties du set d'attaques (utilisées par les bonus d'éléments).
enum Partie { COMBO, CHARGEE, SPECIALE }

# Le nom affiché de chaque partie du set.
const NOMS_PARTIES: Dictionary = {
	Partie.COMBO: "Combo",
	Partie.CHARGEE: "Attaque chargée",
	Partie.SPECIALE: "Attaque spéciale",
}

@export var nom: String = "Arme"

@export_group("Combo (appui court)")
## Les coups enchaînés en appuyant plusieurs fois sur « attaque ».
@export var combo: Array[Attaque] = []
## Temps (s) sans attaquer au bout duquel le combo repart du premier coup.
@export var delai_enchainement: float = 0.6

@export_group("Attaque chargée (appui long)")
## L'attaque lancée en relâchant le bouton après l'avoir maintenu.
@export var attaque_chargee: Attaque
## Temps (s) qu'il faut maintenir le bouton pour que l'attaque soit chargée.
@export var duree_charge: float = 0.45

@export_group("Attaque spéciale (2e bouton)")
## L'attaque lancée avec le bouton « attaque_speciale ».
@export var attaque_speciale: Attaque
## Temps (s) avant de pouvoir réutiliser l'attaque spéciale.
@export var recharge_speciale: float = 2.5


# Une copie indépendante de l'arme et de toutes ses attaques. Chaque joueur
# travaille sur sa copie : les bonus d'une partie ne modifient pas le fichier
# epee.tres, et tout repart de zéro à la partie suivante.
func copier() -> Arme:
	var copie := duplicate() as Arme
	var nouveau_combo: Array[Attaque] = []
	for attaque in combo:
		nouveau_combo.append(attaque.copier())
	copie.combo = nouveau_combo
	if attaque_chargee != null:
		copie.attaque_chargee = attaque_chargee.copier()
	if attaque_speciale != null:
		copie.attaque_speciale = attaque_speciale.copier()
	return copie


# Les attaques qui composent une partie du set (les 3 coups pour le combo).
func attaques_de_la_partie(partie: Partie) -> Array[Attaque]:
	var resultat: Array[Attaque] = []
	match partie:
		Partie.COMBO:
			resultat.append_array(combo)
		Partie.CHARGEE:
			if attaque_chargee != null:
				resultat.append(attaque_chargee)
		Partie.SPECIALE:
			if attaque_speciale != null:
				resultat.append(attaque_speciale)
	return resultat


# Les éléments portés par une partie du set (ceux de sa première attaque).
func elements_de_la_partie(partie: Partie) -> Array[Element]:
	var attaques := attaques_de_la_partie(partie)
	if attaques.is_empty():
		var aucun: Array[Element] = []
		return aucun
	return attaques[0].elements
