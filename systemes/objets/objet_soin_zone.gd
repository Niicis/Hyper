# objet_soin_zone.gd
# Objet : le joueur est soigné quand il se tient dans une zone au sol de cet élément.
# Exemple : l'« Écaille de dragon » (donnees/objets/ecaille_de_dragon.tres) : dans une zone
# de feu (Tourbillon de feu, Bottes de braise, Boule de feu niv. 3), 1 PV toutes les 0,5 s.
class_name ObjetSoinZone
extends Objet

const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)

## L'élément de la zone qui soigne (ex. le feu).
@export var element: Element
## PV rendus à chaque fois.
@export var soin: float = 1.0
## Au plus un soin toutes les ces secondes (même dans plusieurs zones à la fois).
@export var intervalle: float = 0.5

# Le moment du dernier soin, en millisecondes depuis le lancement du jeu.
var dernier_soin_ms: int = -100000


func quand_dans_une_zone(joueur: Joueur, element_zone: Element) -> void:
	if element_zone != element:
		return
	# Plusieurs zones qui se chevauchent ne soignent pas plusieurs fois.
	var maintenant := Time.get_ticks_msec()
	if maintenant - dernier_soin_ms < intervalle * 1000.0 * 0.9:
		return
	if joueur.points_de_vie.actuels >= joueur.points_de_vie.maximum:
		return
	dernier_soin_ms = maintenant
	var rendu := joueur.soigner(soin)
	if rendu > 0.0:
		ChiffreDegats.afficher(joueur, rendu, COULEUR_SOIN)
