# bonus_element.gd
# Un bonus qui imprègne une partie du set d'attaques d'un élément :
# par exemple « Combo de feu » ajoute le feu aux 3 coups du combo.
# « extends Bonus » : c'est une sorte de Bonus (une classe fille), qui hérite
# de son nom, sa description et sa couleur.
class_name BonusElement
extends Bonus

## L'élément ajouté.
@export var element: Element
## La partie du set d'attaques qui reçoit l'élément.
@export var partie: Arme.Partie = Arme.Partie.COMBO

@export_group("Effets en plus")
## Si coché : la spéciale qui achève un ennemi est prête aussitôt (ex. l'Estoc de foudre).
@export var recharge_rendue_si_victoire: bool = false
## Si coché : quand l'attaque part, un éclair pose 1 cumul de l'élément sur tous les ennemis
## qui en portent déjà, à n'importe quelle distance (ex. le Tourbillon de foudre).
@export var eclair_sur_les_ennemis_marques: bool = false


# Son élément : celui qu'il pose.
func element_du_bonus() -> Element:
	return element


func categorie() -> String:
	return "Élément"


func appliquer(joueur: Joueur) -> void:
	for attaque in joueur.combat.arme.attaques_de_la_partie(partie):
		if not element in attaque.elements:
			attaque.elements.append(element)
		# Les effets en plus se règlent sur l'attaque (la copie de la partie : rien n'est gardé
		# pour la partie suivante).
		if recharge_rendue_si_victoire:
			attaque.recharge_rendue_si_victoire = true
		if eclair_sur_les_ennemis_marques:
			attaque.element_eclair = element
