# eclair.gd
# « L'éclair » (étape 170) : un éclair frappe un ennemi d'un coup du joueur. Son attaque est
# dans donnees/attaques/eclair.tres : 30 dégâts et la foudre (donc 1 charge de foudre).
# Utilisé par Mjölnir (un éclair tombe du ciel sur l'ennemi étourdi) et par le nuage de Kirin
# pendant qu'il se charge (étape 255 : un éclair toutes les 5 orbes).
# (Avant l'étape 216, les orbes de Kirin en lançaient aussi, et Kirin 2 les faisait passer
# par une orbe d'eau : Kirin est maintenant un nuage, voir acteurs/effets/nuage_kirin.gd.)
# Ce n'est pas un nœud : juste des fonctions « static », appelées par Eclair.frapper(...).
class_name Eclair
extends RefCounted

# Hauteur (m) d'où tombe un éclair venu du ciel.
const HAUTEUR_CIEL: float = 7.0
const RAYON_IMPACT: float = 0.9


# L'éclair part de « depart » (un point du monde) et frappe la cible.
static func frapper(joueur: Joueur, cible: Ennemi, attaque: Attaque, depart: Vector3) -> void:
	if attaque == null or not is_instance_valid(cible) or not cible.peut_etre_touche():
		return
	var parent := cible.get_parent()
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
