# elementaire.gd
# Un élémentaire : un ennemi lié à un élément (feu, foudre...).
# - Il est immunisé contre son élément (son statut ne lui fait rien).
# - Ses coups posent son élément sur le joueur.
# - Il prend la couleur de son élément et brille un peu.
# Une seule scène de base (elementaire.tscn) ; chaque variante (elementaire_feu.tscn...)
# est une « scène héritée » qui ne change que le réglage « Element ».
class_name Elementaire
extends Ennemi

## L'élément de cet élémentaire.
@export var element: Element


func _ready() -> void:
	# super() : d'abord tout ce que fait l'ennemi de base à son arrivée.
	super()
	if element == null:
		return
	# Sa propre copie de l'attaque, imprégnée de son élément.
	attaque = attaque.copier()
	var elements_attaque: Array[Element] = [element]
	attaque.elements = elements_attaque
	# Sa propre liste d'immunités (on ne modifie pas celle des autres).
	immunites = immunites.duplicate()
	if not element in immunites:
		immunites.append(element)
	couleur = element.couleur.darkened(0.35)
	materiau.emission_enabled = true
	materiau.emission = element.couleur
	materiau.emission_energy_multiplier = 0.5
