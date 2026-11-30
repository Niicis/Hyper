# sort.gd
# Un sort : une attaque spéciale lancée avec le bouton « sort » (L, molette, RB),
# puis un temps de recharge. Le joueur a un seul sort à la fois.
# L'effet du sort est décrit par une Attaque : une zone devant soi (comme un coup
# d'épée), ou un projectile si l'attaque a une « Scene Projectile ».
# Un sort d'amélioration (ex. Surcharge) n'a pas d'attaque : il pose un statut
# sur le joueur lui-même (« Statut Lanceur »), par exemple plus de vitesse.
# Ajouter un sort = créer un fichier .tres dans donnees/sorts/.
class_name Sort
extends Resource

@export var nom: String = "Sort"
## Ce que fait le sort, en une ou deux phrases (affiché chez le maître d'armes).
@export_multiline var description: String = ""
@export var couleur: Color = Color(1, 1, 1)
## Son « image » : un emoji (ex. 🔥), qui doit faire partie de la police des emojis.
@export var icone: String = ""
## L'effet du sort (dégâts, zone, éléments, projectile...). Vide pour un sort d'amélioration.
@export var attaque: Attaque
## Sort d'amélioration : le statut posé sur le joueur qui lance le sort.
@export var statut_lanceur: Statut
## Temps (s) avant de pouvoir relancer le sort (pour récupérer une utilisation).
@export var recharge: float = 4.0
## Nombre d'utilisations d'affilée avant de devoir attendre ; elles reviennent une par une.
@export var utilisations: int = 1
## Son élément, pour le ranger chez le maître d'armes. Vide = l'élément de son attaque.
@export var element: Element


# Le nom précédé de son emoji : « 🔥 Boule de feu ».
# L'élément du sort : celui qu'on a choisi, sinon le premier de son attaque (null s'il n'en a pas).
func element_du_sort() -> Element:
	if element != null:
		return element
	if attaque != null and not attaque.elements.is_empty():
		return attaque.elements[0]
	return null


# Un sort offensif touche les ennemis (boule de feu, bourrasque...). Un sort
# d'amélioration (Surcharge) n'a pas d'attaque : il pose un statut sur le joueur.
func est_offensif() -> bool:
	return attaque != null


func nom_avec_icone() -> String:
	return nom if icone.is_empty() else "%s %s" % [icone, nom]
