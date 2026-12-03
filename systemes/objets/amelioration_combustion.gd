# amelioration_combustion.gd
# Amélioration « Combustion » (feu) : quand un ennemi atteint le maximum de brûlures (10),
# il explose : lui et les ennemis autour subissent des dégâts, et ses voisins prennent feu
# (3 brûlures). Si un voisin atteint à son tour le maximum, il explose aussi.
class_name AmeliorationCombustion
extends Amelioration

## Le statut qui déclenche l'explosion à son maximum (la brûlure).
@export var statut: Statut
## L'élément posé sur les voisins (le feu).
@export var element: Element
## Rayon de l'explosion (m).
@export var rayon: float = 3.5
## Dégâts de l'explosion, pour chaque ennemi touché (avant les bonus des effets d'élément).
@export var degats: float = 20.0
## Cumuls de l'élément posés sur les voisins.
@export var cumuls_voisins: int = 3


func quand_cumuls_max(joueur: Joueur, ennemi: Ennemi, statut_au_max: Statut) -> void:
	if statut == null or statut_au_max != statut:
		return
	# call_deferred : on attend la fin de la pose du statut avant d'en poser d'autres.
	_exploser.call_deferred(joueur, ennemi)


func _exploser(joueur: Joueur, ennemi: Ennemi) -> void:
	if not is_instance_valid(ennemi) or not is_instance_valid(joueur) or not ennemi.is_inside_tree():
		return
	var centre := ennemi.global_position
	var couleur := element.couleur if element != null else statut.couleur
	DisqueExplosion.afficher(ennemi.get_parent(), centre, rayon, couleur)
	Ressenti.quand_explosion()
	# Un effet d'élément : renforcé par la Maîtrise élémentaire, et par les améliorations de
	# son statut (Fournaise pour la brûlure).
	var montant := degats * joueur.facteur_degats_indirects
	montant *= float(joueur.multiplicateurs_statuts.get(statut.tag, 1.0))
	for noeud in ennemi.get_tree().get_nodes_in_group(&"ennemis"):
		var autre := noeud as Ennemi
		if autre == null or not autre.peut_etre_touche():
			continue
		var ecart := autre.global_position - centre
		ecart.y = 0.0
		if ecart.length() > rayon:
			continue
		autre.subir_degats_statut(montant, statut, joueur)
		if autre != ennemi and element != null:
			autre.appliquer_element(element, joueur, cumuls_voisins)
