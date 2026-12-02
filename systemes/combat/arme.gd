# arme.gd
# Décrit une arme et son set d'attaques. Dans Hyper, une arme = une classe :
# elle définit toute la façon de combattre.
# Le set d'attaques a trois parties :
# - un combo (appui court sur « attaque », plusieurs fois de suite) ;
# - une attaque chargée (maintenir « attaque » puis relâcher) ;
# - une attaque spéciale (bouton « attaque_speciale »), avec un temps de recharge.
# Le combo évolue avec l'utilisation de l'arme : de nouveaux coups se débloquent
# (liste « coups ») et le joueur compose son combo chez le maître d'armes.
class_name Arme
extends Resource

# Les trois parties du set d'attaques (utilisées par les bonus d'éléments).
enum Partie { COMBO, CHARGEE, SPECIALE }

# Un combo contient au plus 3 coups.
const TAILLE_COMBO_MAX: int = 3

# Le nom affiché de chaque partie du set.
const NOMS_PARTIES: Dictionary = {
	Partie.COMBO: "Combo",
	Partie.CHARGEE: "Attaque chargée",
	Partie.SPECIALE: "Attaque spéciale",
}

@export var nom: String = "Arme"
## Le style de l'arme, en une phrase (affiché chez la Collectionneuse).
@export_multiline var description: String = ""
## Identifiant de l'arme dans la sauvegarde (ne plus le changer ensuite).
@export var identifiant: String = "arme"

@export_group("Combo (appui court)")
## Le combo de départ (3 coups au plus), avant tout changement chez le maître d'armes.
@export var combo: Array[Attaque] = []
## Tous les coups de combo de cette arme, avec l'utilisation nécessaire pour les débloquer.
@export var coups: Array[CoupDeblocable] = []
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
## Si coché : l'attaque spéciale peut couper un coup du combo. Appuyée pendant un coup,
## elle part dès que ce coup a frappé (au lieu d'attendre la fin du combo).
@export var speciale_coupe_combo: bool = false

@export_group("Apparence")
## Taille de l'arme tenue en main (largeur, épaisseur, longueur), en mètres.
@export var taille_lame: Vector3 = Vector3(0.08, 0.06, 1.1)
## Couleur de l'arme tenue en main.
@export var couleur_lame: Color = Color(0.8, 0.82, 0.86)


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


# Les éléments portés par une partie du set : ceux de TOUTES ses attaques (chacun une fois).
# (Avec « Combo d'eau 1 », seul le dernier coup du combo porte l'eau : elle compte quand même.)
func elements_de_la_partie(partie: Partie) -> Array[Element]:
	var resultat: Array[Element] = []
	for attaque in attaques_de_la_partie(partie):
		for element in attaque.elements:
			if not element in resultat:
				resultat.append(element)
	return resultat
