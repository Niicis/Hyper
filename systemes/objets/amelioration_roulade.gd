# amelioration_roulade.gd
# Amélioration de la roulade : elle revient plus vite, et chaque roulade pose un élément
# sur l'ennemi le plus proche. Exemple : le « Pas de l'éclair » (foudre).
# Depuis l'étape 176, la charge peut aussi faire des dégâts (« attaque_charge » : 15 pour le
# Pas de l'éclair), et des cartes de renfort (AmeliorationRouladeRenfort, ex. « Pas de
# l'éclair 2 ») ajoutent des cibles, des dégâts et de la portée.
class_name AmeliorationRoulade
extends Amelioration

## Le temps pour récupérer une roulade est multiplié par ce nombre (0,7 = 30 % plus rapide).
@export var facteur_recharge: float = 0.7
## L'élément posé (1 cumul) sur l'ennemi le plus proche au début de chaque roulade.
@export var element_pose: Element
## Distance maximale (m) jusqu'à cet ennemi.
@export var portee: float = 10.0
## Le coup porté à la place (s'il y en a un) : ses dégâts, et ses éléments (la foudre : la
## charge). Ex. « Charge éclair » : 15 dégâts et 1 charge de foudre.
@export var attaque_charge: Attaque


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	joueur.roulade.recharge *= facteur_recharge


func debut_roulade(joueur: Joueur) -> void:
	if element_pose == null and attaque_charge == null:
		return
	# Les renforts pris (ex. Pas de l'éclair 2) : cibles, dégâts et portée en plus.
	var nombre_cibles := 1
	var degats_en_plus := 0.0
	var portee_reelle := portee
	var comme_projectile := false
	for objet in joueur.objets:
		var renfort := objet as AmeliorationRouladeRenfort
		if renfort != null and renfort.renforce == self:
			nombre_cibles += renfort.cibles_en_plus
			degats_en_plus += renfort.degats_en_plus
			portee_reelle *= renfort.facteur_portee
			comme_projectile = comme_projectile or renfort.comme_projectile
	for cible in _les_plus_proches(joueur, portee_reelle, nombre_cibles):
		_frapper(joueur, cible, degats_en_plus, comme_projectile)


# La charge part du joueur vers une cible (un éclair dessiné entre les deux).
func _frapper(joueur: Joueur, cible: Ennemi, degats_en_plus: float, comme_projectile: bool) -> void:
	var hauteur := Vector3(0.0, 1.0, 0.0)
	var couleur := attaque_charge.couleur if attaque_charge != null else element_pose.couleur
	TraitLumineux.eclair(
		joueur.get_parent(), joueur.global_position + hauteur, cible.global_position + hauteur,
		couleur
	)
	if attaque_charge == null:
		cible.appliquer_element(element_pose, joueur)
		return
	var coup := attaque_charge.creer_coup(joueur, cible.global_position - joueur.global_position)
	coup.degats += degats_en_plus
	# « Comme un projectile » : les objets des projectiles comptent (ex. Lentille du mage).
	# (Avant preparer_coup, qui les fait agir.)
	coup.par_projectile = comme_projectile
	# Un coup du joueur (partie -1 : ni l'arme ni un sort) : ses bonus et objets comptent.
	joueur.preparer_coup(coup, -1, 0)
	cible.recevoir_coup(coup)


# Les « nombre » ennemis les plus proches du joueur, à moins de « distance_max » mètres.
func _les_plus_proches(joueur: Joueur, distance_max: float, nombre: int) -> Array[Ennemi]:
	var possibles: Array[Ennemi] = []
	for noeud in joueur.get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi == null or not ennemi.peut_etre_touche():
			continue
		if joueur.global_position.distance_to(ennemi.global_position) <= distance_max:
			possibles.append(ennemi)
	# Du plus proche au plus loin, puis on garde les premiers.
	var position := joueur.global_position
	possibles.sort_custom(
		func(a: Ennemi, b: Ennemi) -> bool:
			return position.distance_to(a.global_position) < position.distance_to(b.global_position)
	)
	return possibles.slice(0, nombre)
