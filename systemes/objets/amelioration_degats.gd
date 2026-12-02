# amelioration_degats.gd
# Amélioration de niveau : certains dégâts d'un élément sont plus forts.
# - « categorie_attaques » : les coups des attaques de cette catégorie (ex. &"eau" : les gouttes
#   et les orbes d'eau ; réglage « Categorie » des Attaques) ;
# - « statut » : les dégâts de ce statut (ex. la brûlure dans le temps, ou les éclairs de l'Arc
#   électrique pour les charges de foudre).
# Exemples : Marée haute (eau), Fournaise (feu), Haute tension (foudre), donnees/bonus/.
class_name AmeliorationDegats
extends Amelioration

@export var categorie_attaques: StringName = &""
@export var statut: Statut
## Les dégâts concernés sont multipliés par ce nombre (1,2 = +20 %).
@export var multiplicateur: float = 1.2


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	if categorie_attaques != &"":
		var actuel: float = joueur.multiplicateurs_categories.get(categorie_attaques, 1.0)
		joueur.multiplicateurs_categories[categorie_attaques] = actuel * multiplicateur
	if statut != null:
		var actuel_statut: float = joueur.multiplicateurs_statuts.get(statut.tag, 1.0)
		joueur.multiplicateurs_statuts[statut.tag] = actuel_statut * multiplicateur
