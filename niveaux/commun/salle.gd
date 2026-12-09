# salle.gd
# Le script commun à tous les plans de salle (niveaux/salles/).
# Un plan de salle ne contient que le décor et des repères :
# - PointDepart : où le joueur arrive ;
# - PointsApparition : où les ennemis apparaissent ;
# - PointsPortes : où s'ouvrent les portes vers la salle suivante.
# C'est la partie qui lui donne son « type » (combat, fontaine...) avant de
# la placer dans le jeu. Les ennemis arrivent par vagues ; après la dernière,
# la salle prévient la partie (signal « terminee »). Une vague arrive quand la précédente est
# vaincue, ou au plus tard DELAI_VAGUE_SUIVANTE secondes après elle (étape 163).
class_name Salle
extends Node3D

signal vague_lancee(numero: int, total: int)
signal mini_boss_apparu(mini_boss: Ennemi)
signal terminee

# Le groupe de la salle en cours.
const GROUPE: StringName = &"salle"
# Les ennemis n'apparaissent pas à moins de cette distance du joueur (s'il y a d'autres points).
const DISTANCE_APPARITION_MIN: float = 5.0
# Si une vague n'est pas vaincue au bout de ce temps (s), la suivante arrive quand même.
const DELAI_VAGUE_SUIVANTE: float = 27.0
## Les PV de TOUS les ennemis qui apparaissent en partie (créatures invoquées comprises) sont
## multipliés par ça (étape 228, demande du 07/12/2026 : +10 %).
const FACTEUR_VIE_ENNEMIS: float = 1.1
## Les PV des boss (boss de monde, mini-boss, M le Maudit) sont multipliés par ça (+20 %).
const FACTEUR_VIE_BOSS: float = 1.2

## Où le joueur arrive dans la salle.
@export var point_depart: Marker3D
## Le nœud dont les enfants (des Marker3D) indiquent où les ennemis apparaissent.
@export var points_apparition: Node3D
## Le nœud dont les enfants (des Marker3D) indiquent où placer les portes.
@export var points_portes: Node3D

# Le type de la salle, donné par la partie avant qu'elle soit ajoutée au jeu.
var type: TypeSalle = null
# Les points de vie des ennemis sont multipliés par ce nombre (réglé par la partie, selon le monde).
var multiplicateur_vie: float = 1.0
# L'expérience des ennemis de ce monde (Monde.multiplicateur_experience, réglé par la partie).
var multiplicateur_experience: float = 1.0
# Les dégâts des ennemis sont multipliés par ce nombre (réglé par la partie : la difficulté monte).
var multiplicateur_degats: float = 1.0
# Ennemis en plus dans chaque vague (la difficulté monte pendant la partie ; réglé par la partie).
var ennemis_en_plus_par_vague: int = 0
# Ennemis d'élite (réglé par la partie, à partir du 3e monde) : chaque groupe de ce nombre
# d'ennemis en plus devient UN élite (0 = pas d'élites).
var ennemis_par_elite: int = 0
# Vrai dans la salle du boss d'un monde (réglé par la partie) : sa mort termine la salle.
var salle_du_boss: bool = false
# Un événement de salle (ex. la maison de monstres), tiré par la partie ; null = aucun.
var evenement: EvenementSalle = null
# Le mini-boss qui apparaît après la dernière vague (null = aucun), et s'il est déjà là.
var mini_boss: PackedScene = null
var mini_boss_lance: bool = false
var vagues_lancees: int = 0
# Le temps (s) depuis l'arrivée de la dernière vague.
var temps_depuis_vague: float = 0.0
var est_terminee: bool = false
# Vrai pendant que la partie prépare la salle derrière l'écran noir (étape 211) :
# les vagues d'ennemis attendent.
var en_attente: bool = false


func _ready() -> void:
	# Le groupe « salle » : on retrouve la salle en cours de partout (ex. Second souffle).
	add_to_group(GROUPE)
	# La carte de navigation de la salle : les ennemis s'en servent pour contourner
	# les obstacles (voir carte_navigation.gd).
	add_child(CarteNavigation.new())


func _physics_process(delta: float) -> void:
	# En coop, un téléphone ne fait pas apparaître d'ennemis : c'est le serveur (Reseau) qui les
	# calcule et qui dit quand la salle est finie (terminer_a_distance).
	if est_terminee or type == null or en_attente or Reseau.ennemis_du_serveur():
		return
	# Il reste des ennemis : la vague en cours n'est pas finie. Mais au bout de 7 s, la
	# vague suivante (s'il y en a une) arrive quand même : il faut se dépêcher.
	if not get_tree().get_nodes_in_group(&"ennemis").is_empty():
		temps_depuis_vague += delta
		var reste_des_vagues := vagues_lancees > 0 and vagues_lancees < type.vagues.size()
		if reste_des_vagues and temps_depuis_vague >= DELAI_VAGUE_SUIVANTE:
			_lancer_vague()
		return
	if vagues_lancees < type.vagues.size():
		_lancer_vague()
	elif mini_boss != null and not mini_boss_lance:
		# Toutes les vagues sont vaincues : le mini-boss surgit (maison de monstres).
		_lancer_mini_boss()
	else:
		est_terminee = true
		# Le dernier ennemi est tombé : un instant au ralenti (voir Ressenti).
		# (Pas dans une salle sans ennemis, comme la fontaine.)
		if vagues_lancees > 0:
			Ressenti.ralenti_final()
		terminee.emit()


# Le rectangle (vu de dessus : x et z) du sol du lieu qui contient « noeud », moins une
# marge : là où l'on peut se tenir sans entrer dans un mur. On remonte les parents de
# « noeud » jusqu'à trouver un nœud « Sol » avec sa forme de collision (une boîte) ;
# ça marche dans les salles et dans le bac à sable. Rect2() (vide) si on ne trouve rien.
# « static » : on l'appelle sur la classe (Salle.limites_du_sol(...)), sans salle précise.
# Coop : le serveur a fini cette salle.
func terminer_a_distance() -> void:
	if est_terminee:
		return
	est_terminee = true
	terminee.emit()


static func limites_du_sol(noeud: Node, marge: float) -> Rect2:
	var lieu := noeud.get_parent()
	while lieu != null:
		var collision := lieu.get_node_or_null(^"Sol/Collision") as CollisionShape3D
		if collision != null and collision.shape is BoxShape3D:
			var taille := (collision.shape as BoxShape3D).size
			var centre := collision.global_position
			var coin := Vector2(centre.x - taille.x / 2.0, centre.z - taille.z / 2.0)
			return Rect2(coin, Vector2(taille.x, taille.z)).grow(-marge)
		lieu = lieu.get_parent()
	return Rect2()


# Les positions des portes (dans l'ordre des repères).
func positions_portes() -> Array[Vector3]:
	var positions: Array[Vector3] = []
	if points_portes != null:
		for repere in points_portes.get_children():
			positions.append((repere as Node3D).global_position)
	return positions


func _lancer_vague() -> void:
	# Élites (étape 248) : chaque groupe de « ennemis_par_elite » ennemis en plus devient UN
	# ennemi d'élite (aussi fort qu'eux tous) ; le reste de la division donne des ennemis normaux.
	var en_plus := ennemis_en_plus_par_vague
	var elites := 0
	if ennemis_par_elite > 0:
		elites = floori(en_plus / float(ennemis_par_elite))
		en_plus -= elites * ennemis_par_elite
	var nombre := type.vagues[vagues_lancees] + en_plus + elites
	# Un événement peut augmenter le nombre d'ennemis (maison de monstres : × 2).
	if evenement != null:
		nombre = roundi(nombre * evenement.multiplicateur_vagues)
	vagues_lancees += 1
	temps_depuis_vague = 0.0
	vague_lancee.emit(vagues_lancees, type.vagues.size())
	if type.ennemis.is_empty() or points_apparition == null:
		push_warning("Salle : il manque les ennemis (type de salle) ou les points d'apparition.")
		return
	# On mélange les points d'apparition pour varier d'une vague à l'autre.
	var points := _points_loin_du_joueur()
	points.shuffle()
	for i in nombre:
		var point := points[i % points.size()] as Node3D
		# On tire un ennemi au hasard dans la liste, puis
		# instantiate() fabrique un nouvel exemplaire de sa scène.
		var scene: PackedScene = type.ennemis.pick_random()
		# Si plusieurs ennemis partagent un point, on les décale un peu.
		var decalage := Vector3.ZERO
		if i >= points.size():
			decalage = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
		# Les premiers de la vague sont les élites.
		_faire_apparaitre(scene, point.global_position + decalage, i < elites)


# Les points d'apparition à au moins DISTANCE_APPARITION_MIN du joueur (tous, s'il n'y en a aucun).
func _points_loin_du_joueur() -> Array[Node]:
	var points := points_apparition.get_children()
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Node3D
	if joueur == null:
		return points
	var loin: Array[Node] = []
	for point in points:
		var distance := (point as Node3D).global_position.distance_to(joueur.global_position)
		if distance >= DISTANCE_APPARITION_MIN:
			loin.append(point)
	return loin if not loin.is_empty() else points


# Fabrique un ennemi de cette scène et le place à cette position (élite : voir Elite).
func _faire_apparaitre(
	scene: PackedScene, position_apparition: Vector3, elite: bool = false
) -> Ennemi:
	# instantiate() fabrique un nouvel exemplaire de la scène.
	var ennemi := scene.instantiate() as Ennemi
	ennemi.experience_donnee *= type.multiplicateur_experience * multiplicateur_experience
	ennemi.or_donne = roundi(ennemi.or_donne * type.multiplicateur_or)
	# Plus de points de vie dans les mondes suivants ; un boss garde les siens (+20 % pour
	# tous), mais les créatures invoquées (par un boss ou un nécromancien) sont renforcées.
	ennemi.multiplicateur_vie_invocations = multiplicateur_vie * FACTEUR_VIE_ENNEMIS
	# Tous (boss compris) frappent un peu plus fort au fil de la partie.
	ennemi.multiplicateur_degats = multiplicateur_degats
	if not ennemi is Boss:
		ennemi.renforcer_vie(multiplicateur_vie * FACTEUR_VIE_ENNEMIS)
	else:
		ennemi.renforcer_vie(FACTEUR_VIE_BOSS)
		if salle_du_boss:
			(ennemi as Boss).fin_de_salle_a_sa_mort = true
	if elite and not ennemi is Boss:
		Elite.rendre_elite(ennemi)
	add_child(ennemi)
	ennemi.global_position = position_apparition
	return ennemi


# Le mini-boss apparaît au point d'apparition le plus éloigné du joueur.
func _lancer_mini_boss() -> void:
	mini_boss_lance = true
	if points_apparition == null or points_apparition.get_child_count() == 0:
		return
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Node3D
	var depart := joueur.global_position if joueur != null else Vector3.ZERO
	var ennemi := _faire_apparaitre(mini_boss, point_loin_de(depart))
	mini_boss_apparu.emit(ennemi)


# Les « nombre » points d'apparition les plus éloignés de « position_evitee » (s'il y en a moins,
# on reprend les premiers). Ex. les mini-boss du Parieur.
func points_loin_de(position_evitee: Vector3, nombre: int) -> Array[Vector3]:
	var candidats: Array[Vector3] = []
	if points_apparition != null:
		for repere in points_apparition.get_children():
			candidats.append((repere as Node3D).global_position)
	if candidats.is_empty():
		candidats.append(point_loin_de(position_evitee))
	# sort_custom : on trie du plus loin au plus proche.
	candidats.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return a.distance_to(position_evitee) > b.distance_to(position_evitee))
	var choisis: Array[Vector3] = []
	for i in nombre:
		choisis.append(candidats[i % candidats.size()])
	return choisis


# Le point d'apparition le plus éloigné de « position_evitee ». S'il n'y en a aucun (la
# fontaine), le coin du sol le plus éloigné, à 2 m des murs.
func point_loin_de(position_evitee: Vector3) -> Vector3:
	var candidats: Array[Vector3] = []
	if points_apparition != null:
		for repere in points_apparition.get_children():
			candidats.append((repere as Node3D).global_position)
	if candidats.is_empty() and point_depart != null:
		var sol := Salle.limites_du_sol(point_depart, 2.0)
		if sol.has_area():
			var coins: Array[Vector2] = [
				sol.position, sol.end,
				Vector2(sol.end.x, sol.position.y), Vector2(sol.position.x, sol.end.y)
			]
			for coin in coins:
				candidats.append(Vector3(coin.x, 0.0, coin.y))
	var meilleur := global_position
	var distance_max := -1.0
	for point in candidats:
		if point.distance_to(position_evitee) > distance_max:
			distance_max = point.distance_to(position_evitee)
			meilleur = point
	return meilleur
