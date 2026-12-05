# bonus_element.gd
# Un bonus qui imprègne une partie du set d'attaques d'un élément :
# par exemple « Tourbillon de feu » ajoute le feu à l'attaque chargée.
# Le combo a 3 niveaux (3 fichiers, chacun demande le précédent) : « Combo de feu 1 » met le
# feu sur le dernier coup (le 3e), « 2 » lui fait poser 2 brûlures, « 3 » le met sur tous les coups.
# Les cartes d'un élément COMBINÉ (étape 158, ex. Vents ardents) posent tous ses éléments à la
# fois (le feu ET le vent), et ne sont proposées qu'une fois la combinaison débloquée.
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
## Attaque chargée : pendant la charge, les ennemis proches sont attirés vers le joueur, à
## cette vitesse (m/s ; 0 = rien). Ex. le Tourbillon de vent.
@export var attraction_pendant_charge: float = 0.0
## Multiplie la poussée des coups de cette partie (0,5 = deux fois moins loin ; 1 = rien ne
## change). Ex. le Tourbillon de vent.
@export var facteur_recul: float = 1.0

@export_group("Niveaux (combo)")
## Si coché : l'élément ne va que sur le DERNIER coup de cette partie (ex. Combo d'eau 1 et 2 :
## le 3e coup du combo). Sinon : sur tous ses coups (ex. Combo d'eau 3).
@export var seulement_dernier_coup: bool = false
## Cumuls en plus posés par le dernier coup de cette partie (ex. Combo d'eau 2 : 1, soit
## 2 Mouillé au lieu de 1). Ils s'ajoutent à ceux des niveaux d'avant.
@export var cumuls_en_plus_dernier_coup: int = 0
## Poussée du DERNIER coup de cette partie (étape 177) : -1 = rien ne change ; 0 = il ne repousse
## plus (Combo de vent) ; 0,5 = deux fois moins loin (Combo de vent 2). Elle REMPLACE celle des
## niveaux d'avant (la carte prise en dernier l'emporte).
@export var recul_dernier_coup: float = -1.0


# Son élément : celui qu'il pose.
func element_du_bonus() -> Element:
	return element


func categorie() -> String:
	return "Élément"


# Les cartes d'un élément combiné (Vents ardents) ne sont proposées qu'une fois la combinaison
# débloquée : niveau 10 dans chacun de ses éléments (voir Bonus.combinaison_debloquee).
# Les cartes de la spéciale dépendent de la spéciale choisie (étape 215) : celles de l'Estoc
# pour une attaque, celles de la Potion (BonusPotion) pour la Potion.
func est_disponible(joueur: Joueur) -> bool:
	if partie == Arme.Partie.SPECIALE and joueur != null and joueur.combat.arme != null:
		if joueur.combat.arme.sorte_speciale != sorte_de_speciale():
			return false
	return element == null or combinaison_debloquee(joueur, element)


# La sorte de spéciale pour laquelle cette carte est faite : vide = une attaque (l'Estoc...).
# BonusPotion renvoie « potion ».
func sorte_de_speciale() -> StringName:
	return &""


# Dans la ligne « Débloqué par » (ex. Coupe-vent) : la carte de l'Estoc, ou celle de la Potion.
func nom_dans_prerequis() -> String:
	if partie == Arme.Partie.SPECIALE:
		return "%s ou sa Potion" % nom_avec_icone()
	return nom_avec_icone()


# Le prérequis écrit sur la carte, avec celui de la combinaison s'il y en a une.
func texte_prerequis() -> String:
	var texte := super()
	if element == null or not element.est_combine():
		return texte
	var combinaison := element.texte_combinaison()
	return combinaison if texte.is_empty() else "%s, %s" % [texte, combinaison]


func appliquer(joueur: Joueur) -> void:
	var attaques := joueur.combat.arme.attaques_de_la_partie(partie)
	if attaques.is_empty():
		return
	var dernier: Attaque = attaques.back()
	if recul_dernier_coup >= 0.0:
		dernier.facteur_recul = recul_dernier_coup
	if cumuls_en_plus_dernier_coup > 0:
		# (Seulement pour les éléments qui posent un statut : pas le vent.)
		for pose in _elements_poses():
			if pose.statut != null:
				var avant: int = dernier.cumuls_par_element.get(pose, 0)
				dernier.cumuls_par_element[pose] = avant + cumuls_en_plus_dernier_coup
	if seulement_dernier_coup:
		# slice : la liste à partir du dernier coup (donc lui seul).
		attaques = attaques.slice(attaques.size() - 1)
	for attaque in attaques:
		# Un élément combiné (Vents ardents) pose tous ses éléments (le feu ET le vent).
		for pose in _elements_poses():
			if not pose in attaque.elements:
				attaque.elements.append(pose)
		# Les effets en plus se règlent sur l'attaque (la copie de la partie : rien n'est gardé
		# pour la partie suivante).
		if recharge_rendue_si_victoire:
			attaque.recharge_rendue_si_victoire = true
		if eclair_sur_les_ennemis_marques:
			attaque.element_eclair = element
		if attraction_pendant_charge > 0.0:
			attaque.attraction_pendant_charge = attraction_pendant_charge
		attaque.facteur_recul *= facteur_recul


# Les éléments que pose la carte : les composants d'un élément combiné (le feu ET le vent),
# sinon son élément seul. (Ici et pas dans element.gd : un script ne doit pas contenir de
# liste de son propre type, voir Element.composants.)
func _elements_poses() -> Array[Element]:
	var poses: Array[Element] = []
	if element == null:
		return poses
	if not element.est_combine():
		poses.append(element)
		return poses
	for composant in element.composants:
		poses.append(composant as Element)
	return poses
