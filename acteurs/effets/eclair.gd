# eclair.gd
# « L'éclair » (étape 170) : un éclair frappe un ennemi d'un coup du joueur. Son attaque est
# dans donnees/attaques/eclair.tres : 30 dégâts et la foudre (donc 1 charge de foudre).
# Utilisé par Mjölnir (un éclair tombe du ciel sur l'ennemi étourdi) et par Kirin (l'orbe d'eau
# chargée lance un éclair sur un ennemi au hasard).
# Avec Kirin 2 (étape 204), l'éclair passe d'abord par l'orbe d'eau la plus proche de son
# départ (il la charge), puis file vers l'ennemi le plus proche du joueur.
# Ce n'est pas un nœud : juste des fonctions « static », appelées par Eclair.frapper(...).
class_name Eclair
extends RefCounted

# Hauteur (m) d'où tombe un éclair venu du ciel.
const HAUTEUR_CIEL: float = 7.0
const RAYON_IMPACT: float = 0.9


# L'éclair part de « depart » (un point du monde) et frappe la cible. « orbe_depart » :
# l'orbe d'eau qui le lance (Kirin), par laquelle il ne repasse pas (Kirin 2).
static func frapper(
	joueur: Joueur, cible: Ennemi, attaque: Attaque, depart: Vector3, orbe_depart: Node = null
) -> void:
	if attaque == null or not is_instance_valid(cible) or not cible.peut_etre_touche():
		return
	var parent := cible.get_parent()
	# Kirin 2 : un détour par une orbe d'eau (qui gagne une charge), puis vers l'ennemi le plus
	# proche du joueur.
	var relais := AmeliorationRelaisEclair.de(joueur)
	if relais != null:
		var orbe := OrbeEau.la_plus_proche(parent.get_tree(), depart, orbe_depart)
		if orbe != null:
			var point_orbe := orbe.global_position + Vector3(0.0, 0.6, 0.0)
			TraitLumineux.eclair(parent, depart, point_orbe, attaque.couleur)
			depart = point_orbe
			var proche := _ennemi_le_plus_proche(joueur)
			if proche != null:
				cible = proche
			# En différé : l'orbe peut lancer à son tour un éclair (pas au milieu de celui-ci).
			orbe.charger.call_deferred(relais.charges_donnees)
	var arrivee := cible.global_position + Vector3(0.0, 1.0, 0.0)
	TraitLumineux.eclair(parent, depart, arrivee, attaque.couleur)
	DisqueExplosion.afficher(parent, cible.global_position, RAYON_IMPACT, attaque.couleur)
	var source: Node3D = joueur if is_instance_valid(joueur) else null
	var coup := attaque.creer_coup(source, Vector3.FORWARD)
	# Un coup du joueur (partie -1 : ni l'arme ni un sort) : ses bonus et objets comptent.
	if source != null:
		joueur.preparer_coup(coup, -1, 0)
	cible.recevoir_coup(coup)


# Un point dans le ciel, au-dessus de la cible (un peu de côté, pour que l'éclair se voie).
static func depuis_le_ciel(cible: Node3D) -> Vector3:
	return cible.global_position + Vector3(0.8, HAUTEUR_CIEL, 0.5)


# Un ennemi au hasard parmi ceux qu'on peut toucher (null s'il n'y en a aucun).
static func ennemi_au_hasard(arbre: SceneTree) -> Ennemi:
	var possibles: Array[Ennemi] = []
	for noeud in arbre.get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi != null and ennemi.peut_etre_touche():
			possibles.append(ennemi)
	if possibles.is_empty():
		return null
	return possibles.pick_random() as Ennemi


# L'ennemi le plus proche du joueur, parmi ceux qu'on peut toucher (null s'il n'y en a pas).
static func _ennemi_le_plus_proche(joueur: Joueur) -> Ennemi:
	var meilleur: Ennemi = null
	var distance_min := INF
	for noeud in joueur.get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi == null or not ennemi.peut_etre_touche():
			continue
		var distance := ennemi.global_position.distance_to(joueur.global_position)
		if distance < distance_min:
			distance_min = distance
			meilleur = ennemi
	return meilleur
