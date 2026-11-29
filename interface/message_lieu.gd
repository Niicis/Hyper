# message_lieu.gd
# Le message d'un lieu (hub, salle d'essai, partie), en haut de l'écran.
# Il se place selon la largeur de l'écran (autoload Ecran) :
# - écran large : tout en haut, centré, en laissant la place de la vie à gauche ;
# - écran étroit (téléphone debout) : sous la vie et l'or, sur toute la largeur.
class_name MessageLieu
extends Label

const MARGE: float = 16.0
# Écran large : la place laissée de chaque côté (la vie est à gauche ; autant à droite
# pour que le message reste centré).
const PLACE_VIE: float = 340.0
const HAUT_ECRAN_LARGE: float = 16.0
const HAUT_ECRAN_ETROIT: float = 210.0
const HAUTEUR: float = 60.0


func _ready() -> void:
	# Le texte passe à la ligne tout seul s'il est trop long.
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Ecran.disposition_changee.connect(_placer)
	_placer()


func _placer() -> void:
	var etroit := Ecran.est_etroit()
	var cote := MARGE if etroit else PLACE_VIE
	var haut := HAUT_ECRAN_ETROIT if etroit else HAUT_ECRAN_LARGE
	# « Ancres » : 0 = bord gauche (ou haut) de l'écran, 1 = bord droit (ou bas).
	# « Offset » : décalage en pixels depuis l'ancre.
	# Ici : de « cote » pixels après le bord gauche à « cote » pixels avant le bord droit.
	set_anchor_and_offset(SIDE_LEFT, 0.0, cote)
	set_anchor_and_offset(SIDE_RIGHT, 1.0, -cote)
	set_anchor_and_offset(SIDE_TOP, 0.0, haut)
	set_anchor_and_offset(SIDE_BOTTOM, 0.0, haut + HAUTEUR)
