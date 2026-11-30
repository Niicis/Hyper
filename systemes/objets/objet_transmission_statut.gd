# objet_transmission_statut.gd
# Effet déclenché : quand un ennemi meurt, les cumuls d'un statut qu'il portait
# (ex. la brûlure) passent à l'ennemi le plus proche.
# Exemple : la « Braise contagieuse » (donnees/objets/braise_contagieuse.tres).
class_name ObjetTransmissionStatut
extends Objet

## L'élément dont le statut se transmet (ex. le feu, pour la brûlure).
@export var element: Element
## Distance maximale (m) jusqu'à l'ennemi qui reçoit le statut.
@export var portee: float = 8.0


func quand_ennemi_vaincu(joueur: Joueur, ennemi: Node3D) -> void:
	var mort := ennemi as Ennemi
	if mort == null or element == null or element.statut == null:
		return
	var cumuls := mort.statuts.cumuls_de(element.statut)
	if cumuls <= 0:
		return
	var voisin := ennemi_le_plus_proche(mort, portee)
	if voisin == null:
		return
	voisin.appliquer_element(element, joueur, cumuls)
	var hauteur := Vector3(0.0, 1.0, 0.0)
	TraitLumineux.tracer(
		mort.get_parent(), mort.global_position + hauteur, voisin.global_position + hauteur,
		element.couleur
	)
