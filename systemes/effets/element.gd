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
## Le statut posé sur la cible à chaque coup (brûlure, charge de foudre...).
@export var statut: Statut
