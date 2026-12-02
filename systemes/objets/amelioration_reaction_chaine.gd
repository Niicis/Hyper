# amelioration_reaction_chaine.gd
# Amélioration « Réaction en chaîne » (foudre) : quand un ennemi atteint le maximum de charges
# de foudre (il va être étourdi), des charges sautent sur l'ennemi le plus proche. Si celui-ci
# atteint à son tour le maximum, la foudre saute encore : une réaction en chaîne.
class_name AmeliorationReactionChaine
extends Amelioration

## Le statut qui déclenche le saut à son maximum (les charges de foudre).
@export var statut: Statut
## L'élément qui saute (la foudre).
@export var element: Element
## Cumuls posés sur le voisin.
@export var cumuls_transmis: int = 2
## Distance maximale (m) jusqu'au voisin.
@export var portee: float = 8.0


func quand_cumuls_max(joueur: Joueur, ennemi: Ennemi, statut_au_max: Statut) -> void:
	if statut == null or statut_au_max != statut:
		return
	# call_deferred : on attend que l'ennemi soit étourdi avant de toucher son voisin.
	_transmettre.call_deferred(joueur, ennemi)


func _transmettre(joueur: Joueur, ennemi: Ennemi) -> void:
	if not is_instance_valid(ennemi) or not is_instance_valid(joueur) or not ennemi.is_inside_tree():
		return
	var voisin := ennemi_le_plus_proche(ennemi, portee, ennemi)
	if voisin == null or element == null:
		return
	var hauteur := Vector3(0.0, 1.0, 0.0)
	TraitLumineux.tracer(
		ennemi.get_parent(), ennemi.global_position + hauteur, voisin.global_position + hauteur,
		element.couleur
	)
	voisin.appliquer_element(element, joueur, cumuls_transmis)
