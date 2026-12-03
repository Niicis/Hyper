# objet_arc_elementaire.gd
# Effet déclenché : quand un coup du joueur touche un ennemi chargé d'un statut
# (ex. les charges de foudre), des arcs partent vers les ennemis les plus proches de lui
# et leur infligent des dégâts.
# Exemple : l'« Arc électrique » (donnees/objets/arc_electrique.tres) : les 2 ennemis les plus
# proches subissent 5 dégâts (étape 169 ; avant : le plus proche, 1 dégât par charge).
# Les arcs ne posent pas de statut et ne déclenchent pas d'autres objets
# (pas de réaction en chaîne).
class_name ObjetArcElementaire
extends Objet

## L'élément dont on regarde les cumuls (ex. la foudre) : il en faut au moins 1 sur l'ennemi.
@export var element: Element
## Dégâts infligés à chaque ennemi visé (fixes).
@export var degats: float = 5.0
## Dégâts en plus par cumul porté par l'ennemi touché (0 = aucun).
@export var degats_par_cumul: float = 0.0
## Nombre d'ennemis visés (les plus proches de l'ennemi touché).
@export var nombre_cibles: int = 2
## Distance maximale (m) jusqu'aux ennemis visés par les arcs.
@export var portee: float = 8.0


func quand_coup_porte(joueur: Joueur, ennemi: Ennemi, _coup: Coup) -> void:
	if element == null or element.statut == null:
		return
	var cumuls := ennemi.statuts.cumuls_de(element.statut)
	if cumuls <= 0:
		return
	# Des dégâts « de statut » : ni étourdissement, ni recul, ni nouveau déclenchement d'objet.
	# Une amélioration peut renforcer ces éclairs (ex. Haute tension : la foudre).
	var bonus := float(joueur.multiplicateurs_statuts.get(element.statut.tag, 1.0))
	var montant := (degats + cumuls * degats_par_cumul) * bonus
	var hauteur := Vector3(0.0, 1.0, 0.0)
	for voisin in _les_plus_proches(ennemi):
		voisin.subir_degats_statut(montant, element.statut, joueur)
		TraitLumineux.eclair(
			ennemi.get_parent(), ennemi.global_position + hauteur, voisin.global_position + hauteur,
			element.couleur
		)


# Les « nombre_cibles » ennemis les plus proches de l'ennemi touché (à portée), du plus proche
# au plus lointain : on prend le plus proche, puis le plus proche des autres, etc.
func _les_plus_proches(ennemi: Ennemi) -> Array[Ennemi]:
	var choisis: Array[Ennemi] = []
	for i in nombre_cibles:
		var suivant := _plus_proche_hors(ennemi, choisis)
		if suivant == null:
			break
		choisis.append(suivant)
	return choisis


func _plus_proche_hors(ennemi: Ennemi, exclus: Array[Ennemi]) -> Ennemi:
	var meilleur: Ennemi = null
	var distance_min := portee
	for noeud in ennemi.get_tree().get_nodes_in_group(&"ennemis"):
		var autre := noeud as Ennemi
		if autre == null or autre == ennemi or autre in exclus or autre.etat == Ennemi.Etat.MORT:
			continue
		var ecart := autre.global_position - ennemi.global_position
		ecart.y = 0.0
		if ecart.length() < distance_min:
			distance_min = ecart.length()
			meilleur = autre
	return meilleur
