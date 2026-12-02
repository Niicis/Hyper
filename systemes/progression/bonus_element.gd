# bonus_element.gd
# Un bonus qui imprègne une partie du set d'attaques d'un élément :
# par exemple « Tourbillon de feu » ajoute le feu à l'attaque chargée.
# Le combo a 3 niveaux (3 fichiers, chacun demande le précédent) : « Combo de feu 1 » met le
# feu sur le dernier coup (le 3e), « 2 » lui fait poser 2 brûlures, « 3 » le met sur tous les coups.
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

@export_group("Niveaux (combo)")
## Si coché : l'élément ne va que sur le DERNIER coup de cette partie (ex. Combo d'eau 1 et 2 :
## le 3e coup du combo). Sinon : sur tous ses coups (ex. Combo d'eau 3).
@export var seulement_dernier_coup: bool = false
## Cumuls en plus posés par le dernier coup de cette partie (ex. Combo d'eau 2 : 1, soit
## 2 Mouillé au lieu de 1). Ils s'ajoutent à ceux des niveaux d'avant.
@export var cumuls_en_plus_dernier_coup: int = 0


# Son élément : celui qu'il pose.
func element_du_bonus() -> Element:
	return element


func categorie() -> String:
	return "Élément"


func appliquer(joueur: Joueur) -> void:
	var attaques := joueur.combat.arme.attaques_de_la_partie(partie)
	if attaques.is_empty():
		return
	var dernier: Attaque = attaques.back()
	if cumuls_en_plus_dernier_coup > 0:
		var avant: int = dernier.cumuls_par_element.get(element, 0)
		dernier.cumuls_par_element[element] = avant + cumuls_en_plus_dernier_coup
	if seulement_dernier_coup:
		# slice : la liste à partir du dernier coup (donc lui seul).
		attaques = attaques.slice(attaques.size() - 1)
	for attaque in attaques:
		if not element in attaque.elements:
			attaque.elements.append(element)
		# Les effets en plus se règlent sur l'attaque (la copie de la partie : rien n'est gardé
		# pour la partie suivante).
		if recharge_rendue_si_victoire:
			attaque.recharge_rendue_si_victoire = true
		if eclair_sur_les_ennemis_marques:
			attaque.element_eclair = element
