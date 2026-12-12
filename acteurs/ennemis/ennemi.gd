# ennemi.gd
# Un ennemi de base : il poursuit le joueur, prépare son attaque (il
# s'allume et sa zone apparaît au sol : c'est le moment d'esquiver !),
# frappe, puis reprend la poursuite. Un coup reçu l'étourdit un instant.
# Il peut porter des statuts (brûlure, foudre...) et rapporte de
# l'expérience à celui qui le termine.
# Les ennemis plus complexes (comme le mini-boss) « héritent » de ce script
# et changent seulement ce qui les rend différents (voir boss.gd).
class_name Ennemi
extends CharacterBody3D

# Sa machine à états (voir combat_joueur.gd pour l'explication).
enum Etat { POURSUITE, PREPARATION, ACTIVE, RECUPERATION, ETOURDI, MORT }

# L'ennemi frappe les nœuds du groupe « joueur »...
const GROUPE_CIBLES: StringName = &"joueur"
# ... et ceux du groupe « allies » : les alliés du joueur (Buddy, étape 220).
const GROUPE_ALLIES: StringName = &"allies"
# Il choisit sa cible (le joueur ou un allié, le plus proche) toutes les 0,5 s.
const INTERVALLE_CHOIX_CIBLE: float = 0.5
# Un allié doit être plus proche que le joueur d'au moins 1 m pour l'attirer (sinon l'ennemi
# hésiterait sans cesse entre les deux).
const PREFERENCE_JOUEUR: float = 1.0
const FREINAGE_RECUL: float = 20.0
# Amélioration « Collision » : vitesse de recul minimale pour que le choc compte (m/s).
const VITESSE_COLLISION: float = 3.0
const COULEUR_ALERTE: Color = Color(1.0, 0.6, 0.1)
# Le groupe des effets au sol posés par les ennemis (zones de M le Maudit, ondes de choc...) :
# chacun a une propriété « source » (qui l'a posé).
const GROUPE_EFFETS: StringName = &"effets_ennemis"
# Distance gardée avec les murs par un ennemi qui les traverse (fantôme, corbeau).
const MARGE_MURS: float = 0.6
# Un coup du joueur avec au moins ce recul (ou un élément qui déplace, comme le vent)
# « déplace » l'ennemi (voir Objet.quand_ennemi_deplace).
const RECUL_DEPLACEMENT: float = 14.0
# Calcul de chemin : le chemin est recalculé tous les INTERVALLE_CHEMIN secondes ; un point
# du chemin est « atteint » à moins de DISTANCE_POINT_ATTEINT mètres.
const INTERVALLE_CHEMIN: float = 0.25
const DISTANCE_POINT_ATTEINT: float = 0.4
# Pour fuir : on vérifie qu'il y a de la place à cette distance devant soi.
const DISTANCE_TEST_FUITE: float = 1.5
# Les directions essayées pour fuir, en degrés autour de « tout droit à l'opposé ».
const ANGLES_FUITE: Array[float] = [0.0, 45.0, -45.0, 90.0, -90.0, 135.0, -135.0]
# La couleur des PV qu'il se rend en volant de la vie (vampire).
const COULEUR_VOL_DE_VIE: Color = Color(0.9, 0.15, 0.25)

@export var vitesse: float = 3.0
@export var vitesse_rotation: float = 8.0
## Distance au joueur à partir de laquelle il commence son attaque.
@export var distance_attaque: float = 1.5
## Son attaque, décrite comme celles du joueur (une ressource Attaque).
@export var attaque: Attaque
## Tous ses dégâts (coups, projectiles, brûlures qu'il pose...) sont multipliés par ce nombre.
## 1,2 par défaut : +20 % pour tous les ennemis depuis l'étape 163 ; M le Maudit : 2,4 (le double).
@export var facteur_degats: float = 1.2
@export var couleur: Color = Color(0.75, 0.15, 0.15)
## Son modèle 3D animé (vide, ou fichier introuvable = sa forme simple, une capsule).
## Pas pour un fantôme transparent (opacite < 1), qui garde sa forme simple.
@export var modele: DescriptionModele
## Expérience gagnée par le joueur qui le termine.
@export var experience_donnee: float = 10.0
## Pièces d'or lâchées quand il est vaincu (elles volent vers le joueur).
@export var or_donne: int = 5
## Essence lâchée à sa mort, pendant une partie (la monnaie permanente).
@export var essence_donnee: int = 1

## Son nom, affiché dans le bestiaire de Zango le Dozo (hub).
@export var nom_bestiaire: String = ""

@export_group("Résistance")
## Si vrai, les coups du joueur l'interrompent : tout coup qui le touche PENDANT son attaque
## (préparation ou frappe) l'arrête net (étape 193), et les gros coups (attaque chargée,
## spéciale, dernier coup du combo) l'étourdissent un instant même hors attaque.
## Faux pour les boss, les mini-boss, M le Maudit et le golem de glace.
@export var interrompu_par_les_coups: bool = true
## Si vrai, les coups qui étourdissent (Coup de pommeau) l'étourdissent, même s'il résiste
## aux interruptions (boss, mini-boss, M le Maudit). Faux pour le golem de glace.
@export var etourdi_par_les_coups: bool = true
## Durée (s) pendant laquelle il est sonné après avoir reçu un coup.
@export var duree_etourdissement: float = 0.35
## Résistance au recul : 0 = repoussé normalement, 1 = inébranlable.
@export_range(0.0, 1.0) var resistance_recul: float = 0.0
## Éléments sans effet sur lui : leurs statuts ne sont pas posés (« Immunisé »).
@export var immunites: Array[Element] = []

@export_group("Apparition")
## Temps (s) pendant lequel il « sort de terre » à son arrivée : un cercle au sol l'annonce et
## il grandit ; pendant ce temps, il ne bouge pas, n'attaque pas et ne peut pas être touché.
## 0 = il apparaît d'un coup.
@export var duree_apparition: float = 0.9

@export_group("Abri (ennemis à distance)")
## Après avoir tiré (ou invoqué), il court se cacher derrière un mur ou un pilier proche,
## et y reste ce temps (s), avant de ressortir. 0 = il ne se cache jamais.
@export var duree_abri: float = 0.0
## Il cherche un abri à moins de cette distance (sinon, il ne se cache pas).
@export var distance_abri: float = 6.5

@export_group("Fantôme")
## Si coché : il passe à travers les obstacles (ou au-dessus) et flotte (il ne tombe pas) :
## un fantôme (spectre), ou une créature qui vole (corbeau). Il reste quand même dans la salle.
@export var traverse_les_obstacles: bool = false
## Si coché : pendant qu'il prépare son attaque, il est intangible (les coups le traversent).
@export var intangible_pendant_preparation: bool = false
## Son opacité : 1 = opaque ; 0,6 = un peu transparent, comme un spectre.
@export_range(0.1, 1.0) var opacite: float = 1.0

var etat: Etat = Etat.POURSUITE
# La taille normale du corps (notée au départ, avant l'apparition qui le fait grandir).
var echelle_corps: Vector3 = Vector3.ONE
# Temps restant avant la fin de son apparition (voir duree_apparition) ; 0 = il est arrivé.
var temps_apparition: float = 0.0
var temps_dans_etat: float = 0.0
# L'attaque en train d'être préparée ou portée.
var attaque_en_cours: Attaque = null
var cible: Node3D = null
var recul: Vector3 = Vector3.ZERO
# Le joueur qui marche contre lui le pousse doucement (étape 230) : vitesse donnée par le joueur
# à chaque pas de physique où ils se touchent (voir Joueur._pousser_les_ennemis), remise à zéro
# après chaque pas. Tous les ennemis, boss compris : encerclé, le joueur n'est jamais bloqué.
var poussee_joueur: Vector3 = Vector3.ZERO
# Amélioration « Collision » : juste après avoir été déplacé par le joueur (pendant
# temps_collision secondes), s'il heurte un mur ou un autre ennemi, il subit degats_collision,
# et/ou il reçoit statut_collision (Œil du cyclone : Sonné).
var degats_collision: float = 0.0
var statut_collision: Statut = null
var temps_collision: float = 0.0
var source_collision: Joueur = null
var temps_flash: float = 0.0
var cibles_touchees: Array[Node3D] = []
# Le dernier à nous avoir fait des dégâts (il gagnera l'expérience).
var dernier_attaquant: Node3D = null
# Coop, sur un téléphone : ce « miroir » d'un ennemi du serveur ne pense pas. Il suit ce que le
# serveur envoie (Reseau), et les dégâts et statuts qu'il reçoit partent au serveur. Comme c'est un
# vrai ennemi, tous les bonus du joueur marchent dessus comme en solo.
var miroir: bool = false
var lieu_serveur: Vector3 = Vector3.ZERO
var angle_serveur: float = 0.0
var vitesse_serveur: Vector3 = Vector3.ZERO
var temps_avant_choix_cible: float = 0.0
# Les points de vie des créatures qu'il invoque (boss, nécromancien) sont multipliés par ce
# nombre (réglé par la salle, selon le monde).
var multiplicateur_vie_invocations: float = 1.0
# Ses dégâts sont multipliés par ce nombre : la difficulté qui monte au fil des salles (voir
# Partie.bonus_degats_par_salle). Réglé par la salle (ou par qui le fait apparaître) avant de
# l'ajouter au jeu ; ses invocations reçoivent le même. Appliqué par le joueur quand il est touché.
var multiplicateur_degats: float = 1.0
# Le sol de la salle (vu de dessus), pour y garder un ennemi qui traverse les murs ;
# cherché une seule fois, au premier pas.
var limites_salle: Rect2 = Rect2()
var limites_cherchees: bool = false
# Calcul de chemin (voir direction_vers) : les points à suivre, le prochain point visé,
# et le temps avant de recalculer le chemin.
var chemin: PackedVector3Array = PackedVector3Array()
var index_chemin: int = 0
var temps_avant_chemin: float = 0.0
# L'abri choisi (Vector3.INF = aucun) et le temps qu'il doit encore y rester.
var abri: Vector3 = Vector3.INF
var temps_a_l_abri: float = 0.0
var materiau := StandardMaterial3D.new()
# Le voile blanc posé sur le corps quand il est touché (flash), créé une seule fois.
var materiau_flash: StandardMaterial3D = null
# Son modèle 3D animé (null = il garde sa forme simple), et ce que le modèle a déjà joué :
# l'état et l'attaque (pour lancer le geste d'une attaque une seule fois, à son début).
var modele_anime: ModeleAnime = null
var etat_anime: int = -1
var attaque_animee: Attaque = null

@onready var points_de_vie: PointsDeVie = $PointsDeVie
@onready var corps: MeshInstance3D = $Corps
@onready var collision: CollisionShape3D = $Collision
@onready var visuel_arc: VisuelArc = $VisuelArc
@onready var statuts: Statuts = $Statuts


func _ready() -> void:
	echelle_corps = corps.scale
	corps.material_override = materiau
	# Un fantôme ne touche rien (collision_mask = 0 : il ne « voit » aucun obstacle).
	if traverse_les_obstacles:
		collision_mask = 0
	# Transparence possible (spectre) : le matériau doit l'autoriser.
	if opacite < 1.0 or intangible_pendant_preparation:
		materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Style toon : ombres en aplats (le contour est posé par _mettre_a_jour_visuel).
	StyleToon.rendre_toon(materiau)
	# Son modèle 3D animé, s'il en a un (pas pour un fantôme transparent) : il remplace
	# la forme simple, qu'on cache.
	if opacite >= 1.0 and not intangible_pendant_preparation:
		modele_anime = ModeleAnime.creer(self, modele)
	if modele_anime != null:
		corps.visible = false
		modele_anime.montrer_objets("")
	Elite.habiller(self)  # Un ennemi d'élite (étape 248) : plus grand, doré.
	BarreVieEnnemi.ajouter(self)  # Petite barre de vie au-dessus de lui (étape 325).
	# On « branche » le signal « mort » des points de vie sur notre fonction _mourir.
	points_de_vie.mort.connect(_mourir)
	if duree_apparition > 0.0:
		_commencer_apparition()


# Il sort de terre : un cercle de sa couleur au sol, et son corps grandit (après un instant).
func _commencer_apparition() -> void:
	temps_apparition = duree_apparition
	add_child(CercleApparition.creer(couleur.lightened(0.25), duree_apparition))
	if modele_anime != null:
		modele_anime.apparaitre(duree_apparition)
		return
	var echelle := echelle_corps
	corps.scale = echelle * 0.05
	var animation := create_tween()
	animation.tween_interval(duree_apparition * 0.35)
	# TRANS_BACK : il grandit un peu trop, puis revient à sa taille (un petit « pop »).
	animation.tween_property(corps, "scale", echelle, duree_apparition * 0.65) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	if etat == Etat.MORT:
		return
	if miroir:
		_suivre_le_serveur(delta)
		return
	# Il apparaît encore : il ne fait rien d'autre.
	if temps_apparition > 0.0:
		temps_apparition -= delta
		_mettre_a_jour_visuel()
		return
	# Les phases d'une attaque passent plus vite si un statut accélère ses attaques (Fureur).
	temps_dans_etat += delta * _rythme_attaque()
	temps_a_l_abri = maxf(temps_a_l_abri - delta, 0.0)
	temps_flash = maxf(temps_flash - delta, 0.0)
	# On oublie la cible si elle a disparu ou n'est plus visable (joueur mort, allié K.O.).
	if cible != null and (not is_instance_valid(cible) or not _est_visable(cible)):
		cible = null
	# Il cherche sa cible s'il n'en a pas, et la change peut-être toutes les 0,5 s pendant
	# qu'il poursuit : le joueur, ou un allié (Buddy) s'il est plus proche.
	temps_avant_choix_cible -= delta
	if cible == null or (etat == Etat.POURSUITE and temps_avant_choix_cible <= 0.0):
		temps_avant_choix_cible = INTERVALLE_CHOIX_CIBLE
		cible = _choisir_cible()

	# Immobilisé par un statut (étourdi...) : il reste sonné et son attaque est annulée.
	# On remet l'état ETOURDI à zéro à chaque pas, tant que le statut dure.
	if statuts.est_immobilise():
		_changer_etat(Etat.ETOURDI)

	var vitesse_voulue := Vector3.ZERO
	match etat:
		Etat.POURSUITE:
			# Les statuts peuvent le ralentir.
			vitesse_voulue = _poursuivre(delta) * statuts.produit(&"facteur_vitesse")
		Etat.PREPARATION:
			# Il ajuste encore sa visée pendant qu'il prend son élan.
			_tourner_vers_cible(delta)
			if temps_dans_etat >= attaque_en_cours.duree_preparation:
				cibles_touchees.clear()
				_changer_etat(Etat.ACTIVE)
				_debut_attaque_active()
		Etat.ACTIVE:
			var duree := maxf(attaque_en_cours.duree_active, 0.01)
			# (Plus rapide si ses attaques sont accélérées : il parcourt la même distance.)
			vitesse_voulue = direction_regard() * (attaque_en_cours.avancee / duree) 				* _rythme_attaque()
			_toucher_les_cibles()
			if temps_dans_etat >= attaque_en_cours.duree_active:
				_changer_etat(Etat.RECUPERATION)
		Etat.RECUPERATION:
			if temps_dans_etat >= attaque_en_cours.duree_recuperation:
				_changer_etat(Etat.POURSUITE)
		Etat.ETOURDI:
			if temps_dans_etat >= duree_etourdissement:
				_changer_etat(Etat.POURSUITE)

	vitesse_voulue = _ceder_a_la_poussee(vitesse_voulue)
	velocity.x = vitesse_voulue.x + recul.x + poussee_joueur.x
	velocity.z = vitesse_voulue.z + recul.z + poussee_joueur.z
	poussee_joueur = Vector3.ZERO
	recul = recul.move_toward(Vector3.ZERO, FREINAGE_RECUL * delta)
	# La gravité (sauf pour un fantôme, qui flotte).
	if not is_on_floor() and not traverse_les_obstacles:
		velocity += get_gravity() * delta
	move_and_slide()
	if traverse_les_obstacles:
		_rester_dans_la_salle()
	else:
		_verifier_collision(delta)
	_mettre_a_jour_visuel()


# Poussé par le joueur pendant qu'il le poursuit : il cesse d'avancer vers lui (sinon il
# avancerait plus vite qu'il n'est poussé, et la poussée ne servirait à rien). Le reste de son
# mouvement est gardé. En pleine attaque (une ruée...), son élan n'est pas annulé.
func _ceder_a_la_poussee(vitesse_voulue: Vector3) -> Vector3:
	if poussee_joueur.length() < 0.01 or etat != Etat.POURSUITE:
		return vitesse_voulue
	var sens := poussee_joueur.normalized()
	# dot() : la part de son mouvement qui va contre la poussée (vers le joueur).
	var contre := vitesse_voulue.dot(-sens)
	if contre > 0.0:
		vitesse_voulue += sens * contre
	return vitesse_voulue


# La vitesse des phases d'attaque (préparation, coup, récupération) : 1 = normale ; un statut
# peut l'accélérer (« facteur_vitesse_attaque », ex. la Fureur du loup-garou : +15 % par cumul).
func _rythme_attaque() -> float:
	if etat == Etat.PREPARATION or etat == Etat.ACTIVE or etat == Etat.RECUPERATION:
		return statuts.facteur_vitesse_attaque()
	return 1.0


# Un ennemi qui traverse les murs (fantôme, corbeau) ne doit pas sortir de la salle,
# même repoussé par un coup : on le ramène à l'intérieur du sol (clampf : borner un nombre).
func _rester_dans_la_salle() -> void:
	if not limites_cherchees:
		limites_cherchees = true
		limites_salle = Salle.limites_du_sol(self, MARGE_MURS)
	if not limites_salle.has_area():
		return
	global_position.x = clampf(global_position.x, limites_salle.position.x, limites_salle.end.x)
	global_position.z = clampf(global_position.z, limites_salle.position.y, limites_salle.end.y)


# Avance vers le joueur ; renvoie la vitesse voulue.
# S'il décide d'attaquer, il s'arrête et commence sa préparation.
func _poursuivre(delta: float) -> Vector3:
	if cible == null:
		return Vector3.ZERO
	var vers_cible := cible.global_position - global_position
	vers_cible.y = 0.0
	_tourner_vers_cible(delta)
	var choix := _choisir_attaque(vers_cible.length())
	if choix != null:
		attaque_en_cours = choix
		_changer_etat(Etat.PREPARATION)
		return Vector3.ZERO
	return direction_vers(cible.global_position, delta) * vitesse


# La direction (à plat, de longueur 1) à prendre pour aller vers « point » en contournant
# les obstacles. Elle suit un chemin calculé sur la carte de navigation de la salle
# (CarteNavigation), recalculé régulièrement car le joueur bouge. Sans carte (ou pour un
# ennemi qui traverse les obstacles), on va tout droit.
func direction_vers(point: Vector3, delta: float) -> Vector3:
	var tout_droit := point - global_position
	tout_droit.y = 0.0
	if traverse_les_obstacles:
		return tout_droit.normalized()
	temps_avant_chemin -= delta
	if temps_avant_chemin <= 0.0:
		temps_avant_chemin = INTERVALLE_CHEMIN
		_calculer_chemin(point)
	# On vise le prochain point du chemin pas encore atteint.
	while index_chemin < chemin.size():
		var vers_point := chemin[index_chemin] - global_position
		vers_point.y = 0.0
		if vers_point.length() > DISTANCE_POINT_ATTEINT:
			return vers_point.normalized()
		index_chemin += 1
	return tout_droit.normalized()


# Une direction pour s'éloigner de « danger » sans foncer dans un mur : tout droit à
# l'opposé si c'est libre, sinon de biais (45°, 90°, 135°, d'un côté puis de l'autre).
# Vector3.ZERO s'il est coincé. (Sans carte de navigation : tout droit à l'opposé.)
func _direction_de_fuite(danger: Vector3) -> Vector3:
	var oppose := global_position - danger
	oppose.y = 0.0
	if oppose.length() < 0.01:
		oppose = -direction_regard()
	oppose = oppose.normalized()
	var carte := get_world_3d().navigation_map
	var sans_carte := NavigationServer3D.map_get_regions(carte).is_empty()
	if sans_carte or NavigationServer3D.map_get_iteration_id(carte) == 0:
		return oppose
	for angle_degres in ANGLES_FUITE:
		var essai := oppose.rotated(Vector3.UP, deg_to_rad(angle_degres))
		if _passage_libre(carte, essai):
			return essai
	return Vector3.ZERO


# Le point du sol (carte de navigation de la salle) le plus proche de ce point : pour poser une
# créature invoquée à côté de soi sans qu'elle naisse dans un mur (et tombe dans le vide).
func _au_sol_le_plus_proche(point: Vector3) -> Vector3:
	var carte := get_world_3d().navigation_map
	if NavigationServer3D.map_get_regions(carte).is_empty():
		return point
	return NavigationServer3D.map_get_closest_point(carte, point)


# Y a-t-il de la place dans cette direction ? On regarde si le point situé un peu plus loin
# est sur la carte de navigation (sinon, c'est un mur ou un pilier).
func _passage_libre(carte: RID, direction: Vector3) -> bool:
	var point := global_position + direction * DISTANCE_TEST_FUITE
	var proche := NavigationServer3D.map_get_closest_point(carte, point)
	var ecart_a_plat := Vector2(proche.x - point.x, proche.z - point.z).length()
	return ecart_a_plat < 0.25 and absf(proche.y - point.y) < 0.5


# Le joueur est-il visible, sans mur ni pilier entre nous ?
func _voit_la_cible() -> bool:
	if cible == null:
		return false
	return _vue_degagee(global_position + Vector3.UP, cible.global_position + Vector3.UP)


# La vue est-elle dégagée entre ces deux points ? On lance un « rayon » invisible ; les
# personnages (autres ennemis...) ne cachent pas la vue : on les ignore.
func _vue_degagee(depart: Vector3, arrivee: Vector3) -> bool:
	var ignores: Array[RID] = [get_rid()]
	var espace := get_world_3d().direct_space_state
	for essai in 4:
		var requete := PhysicsRayQueryParameters3D.create(depart, arrivee, 1, ignores)
		var resultat := espace.intersect_ray(requete)
		if resultat.is_empty() or (cible != null and resultat["collider"] == cible):
			return true
		# Un mur, un pilier, un coffre... : la vue est bouchée.
		if resultat["collider"] is StaticBody3D:
			return false
		ignores.append(resultat["rid"])
	return true


# Après un tir (ou une invocation) : il cherche un abri et s'y cache (voir duree_abri).
# Les ennemis à distance appellent cette fonction quand leur coup part.
func _commencer_abri() -> void:
	if duree_abri <= 0.0:
		return
	abri = _chercher_abri()
	temps_a_l_abri = duree_abri if abri != Vector3.INF else 0.0


# Pendant qu'il se cache : la vitesse pour rejoindre son abri (ZERO s'il y est déjà).
func _vitesse_vers_abri(delta: float) -> Vector3:
	var vers_abri := abri - global_position
	vers_abri.y = 0.0
	if vers_abri.length() <= DISTANCE_POINT_ATTEINT:
		return Vector3.ZERO
	return direction_vers(abri, delta) * vitesse


# Un abri : le point le plus proche (sur la carte de navigation, à moins de distance_abri)
# d'où l'on ne voit pas la cible, parce qu'un mur ou un pilier est entre les deux, et pas
# trop près d'elle. On essaie 16 directions et 4 distances. Vector3.INF s'il n'y en a aucun.
func _chercher_abri() -> Vector3:
	if cible == null:
		return Vector3.INF
	var carte := get_world_3d().navigation_map
	if NavigationServer3D.map_get_regions(carte).is_empty():
		return Vector3.INF
	var meilleur := Vector3.INF
	var meilleure_distance := INF
	for i in 16:
		var direction := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
		for etape in 4:
			var distance := distance_abri * (etape + 1) / 4.0
			var voulu := global_position + direction * distance
			var point := NavigationServer3D.map_get_closest_point(carte, voulu)
			# Le point voulu est dans un mur ou un pilier : on passe au suivant.
			if Vector2(point.x - voulu.x, point.z - voulu.z).length() > 0.3:
				continue
			if point.distance_to(cible.global_position) < 3.0:
				continue
			if _vue_degagee(point + Vector3.UP, cible.global_position + Vector3.UP):
				continue
			if distance < meilleure_distance:
				meilleure_distance = distance
				meilleur = point
	return meilleur


# Demande au serveur de navigation le chemin le plus court jusqu'à « point ».
# (Vide si la salle n'a pas de carte : on ira alors tout droit.)
func _calculer_chemin(point: Vector3) -> void:
	chemin = PackedVector3Array()
	index_chemin = 0
	var carte := get_world_3d().navigation_map
	# La carte n'a encore jamais été mise à jour (tout début de la salle) : on attend.
	if NavigationServer3D.map_get_iteration_id(carte) == 0:
		return
	chemin = NavigationServer3D.map_get_path(carte, global_position, point, true)
	# Le premier point du chemin est l'endroit où l'on est déjà.
	index_chemin = 1


# Quelle attaque lancer, à cette distance du joueur ? (null = aucune, on continue d'avancer)
# Les ennemis plus complexes remplacent cette fonction pour choisir parmi plusieurs attaques.
func _choisir_attaque(distance: float) -> Attaque:
	if attaque != null and distance <= distance_attaque:
		return attaque
	return null


func _tourner_vers_cible(delta: float) -> void:
	if cible == null:
		return
	var vers_cible := cible.global_position - global_position
	if Vector2(vers_cible.x, vers_cible.z).length() < 0.01:
		return
	var angle_cible := atan2(-vers_cible.x, -vers_cible.z)
	rotation.y = lerp_angle(rotation.y, angle_cible, clampf(vitesse_rotation * delta, 0.0, 1.0))


# Appelée au moment où le coup part. Rien de spécial pour un ennemi au corps à corps ;
# l'archer, lui, remplace cette fonction pour tirer sa flèche.
func _debut_attaque_active() -> void:
	pass


# Pendant le coup : touche les cibles dans la zone (corps à corps).
func _toucher_les_cibles() -> void:
	var touches := attaque_en_cours.trouver_cibles(self, direction_regard(), GROUPE_CIBLES)
	# Ses coups touchent aussi les alliés du joueur (Buddy).
	touches.append_array(attaque_en_cours.trouver_cibles(self, direction_regard(), GROUPE_ALLIES))
	for touche in touches:
		if touche in cibles_touchees:
			continue
		cibles_touchees.append(touche)
		if touche.has_method("recevoir_coup"):
			# Le joueur en roulade n'est pas vraiment touché : pas de vol de vie.
			var touche_vraiment := true
			if touche.has_method("peut_etre_touche"):
				touche_vraiment = bool(touche.call("peut_etre_touche"))
			var vers_touche := touche.global_position - global_position
			var coup := attaque_en_cours.creer_coup(self, vers_touche)
			touche.call("recevoir_coup", coup)
			if touche_vraiment and attaque_en_cours.vol_de_vie > 0.0:
				voler_vie(coup.degats * attaque_en_cours.vol_de_vie)


# Les dégâts du coup sont multipliés : +20 % s'il est Fragilisé, +3 % par charge de foudre
# avec le Champ électrique...
func _multiplicateur_degats_recus(coup: Coup) -> float:
	# Ses statuts peuvent le rendre plus fragile (ex. Fragilisé, posé par le Coupe-vent).
	var facteur := statuts.facteur_degats_recus()
	if coup.source is Joueur:
		var bonus := (coup.source as Joueur).bonus_degats_par_cumul
		for cle: Variant in bonus:
			facteur *= 1.0 + float(bonus[cle]) * statuts.cumuls_de(cle as Statut)
		# Ex. le Coup de grâce : dégâts × 2 s'il est étourdi.
		var contre := (coup.source as Joueur).multiplicateurs_contre_statut
		for tag: StringName in contre:
			if statuts.a_le_statut(tag):
				facteur *= float(contre[tag])
	return facteur


func _changer_etat(nouvel_etat: Etat) -> void:
	etat = nouvel_etat
	temps_dans_etat = 0.0
	# Miroir (coop) : un coup qui l'interrompt doit aussi étourdir le vrai, sur le serveur.
	if miroir and nouvel_etat == Etat.ETOURDI:
		Reseau.envoyer_etourdissement(self)


# Miroir (coop) : il glisse vers la position du serveur ; ses reculs partent au serveur.
func _suivre_le_serveur(delta: float) -> void:
	temps_apparition = maxf(temps_apparition - delta, 0.0)
	temps_flash = maxf(temps_flash - delta, 0.0)
	temps_dans_etat += delta
	var poids := 1.0 - exp(-12.0 * delta)
	global_position = global_position.lerp(lieu_serveur, poids)
	rotation.y = lerp_angle(rotation.y, angle_serveur, poids)
	velocity = vitesse_serveur
	if recul.length() > 0.1 or poussee_joueur.length() > 0.1:
		Reseau.envoyer_recul(self, recul + poussee_joueur)
	recul = Vector3.ZERO
	poussee_joueur = Vector3.ZERO
	_mettre_a_jour_visuel()


func direction_regard() -> Vector3:
	return -global_transform.basis.z


# Appelée par une attaque du joueur qui nous touche.
func recevoir_coup(coup: Coup) -> void:
	if etat == Etat.MORT or temps_apparition > 0.0:
		return
	# Intangible (un spectre qui prépare son attaque) : le coup le traverse.
	if est_intangible():
		ChiffreDegats.afficher_texte(self, "Intangible", Color(0.8, 0.9, 1.0))
		return
	# On note ses statuts d'avant le coup (ex. la Fiole d'averse : « déjà mouillé ? »).
	coup.statuts_avant = statuts.tags_actifs()
	# Ses faiblesses du moment et les bonus du joueur contre lui (ex. Champ électrique).
	coup.degats *= _multiplicateur_degats_recus(coup)
	dernier_attaquant = coup.source
	if coup.source is Joueur:
		Statistiques.noter_coup_porte(coup)
	# (Un coup sans dégâts, ex. la poussée de la Potion de vent : pas de « 0 » affiché.)
	if coup.degats > 0.0:
		ChiffreDegats.afficher(self, coup.degats, Color.WHITE)
	temps_flash = 0.12
	# Son modèle accuse le coup, s'il n'est pas en train d'attaquer.
	if modele_anime != null and etat == Etat.POURSUITE:
		modele_anime.jouer_action(modele.anim_touche, 0.4, false)
	# Un coup du joueur : micro-pause (et tremblement pour un gros coup), voir Ressenti.
	if coup.source is Joueur:
		Ressenti.quand_coup_porte(coup)
	var sens := Vector3(coup.direction.x, 0.0, coup.direction.z).normalized()
	recul = sens * coup.recul * (1.0 - resistance_recul)
	# Un coup du joueur pendant son attaque l'interrompt, et un gros coup l'étourdit un court
	# instant même s'il n'attaquait pas (sauf s'il résiste : boss, mini-boss, golem).
	if _est_interrompu_par(coup):
		_changer_etat(Etat.ETOURDI)
	# Un autre projectile du même lancer l'a déjà touché (Trois kunai...) : ce coup ne fait que
	# ses dégâts, sans statut, ni réaction, ni effet d'objet (étape 247).
	if coup.effets_deja_poses:
		points_de_vie.subir_degats(coup.degats)
		return
	# Une réaction élémentaire (ex. du vent sur 10 Brûlures : Tempête de fuego), avant les
	# dégâts : elle a lieu même si ce coup le termine.
	_declencher_reactions(coup)
	# Si ses points de vie tombent à 0, le signal « mort » appelle _mourir().
	points_de_vie.subir_degats(coup.degats)
	# Toujours vivant : chaque élément du coup pose son statut (sauf immunité).
	if etat != Etat.MORT:
		var immunise := false
		for element in coup.elements:
			if element in immunites:
				immunise = true
				continue
			# Les objets du joueur peuvent ajouter des cumuls ou prolonger le statut.
			var cumuls: int = 1 + coup.cumuls_bonus.get(element, 0)
			var duree_en_plus: float = coup.duree_bonus.get(element, 0.0)
			statuts.appliquer(element.statut, coup.source, element, cumuls, duree_en_plus)
			if coup.source is Joueur:
				Statistiques.noter_statut_pose(element)
				# Certains éléments font apparaître une orbe tous les quelques coups (l'eau).
				(coup.source as Joueur).noter_coup_element(element, self)
		if immunise:
			ChiffreDegats.afficher_texte(self, "Immunisé", Color(0.8, 0.8, 0.85))
		_poser_statut_du_coup(coup)
	# Les objets du joueur peuvent réagir au coup (ex. l'arc électrique, le ressac),
	# même si ce coup vient de nous vaincre.
	if coup.source is Joueur:
		(coup.source as Joueur).notifier_coup_porte(self, coup)
		if _coup_deplace(coup):
			Objet.notifier_ennemi_deplace(coup.source as Joueur, self)


# Vrai si ce coup arrête ce qu'il fait : un gros coup, ou n'importe quel coup du joueur
# (arme, sort, projectile, orbe...) qui le touche pendant qu'il prépare ou porte son attaque.
func _est_interrompu_par(coup: Coup) -> bool:
	if not interrompu_par_les_coups:
		return false
	if coup.interrompt:
		return true
	return coup.source is Joueur and (etat == Etat.PREPARATION or etat == Etat.ACTIVE)


# Les réactions élémentaires que le joueur a prises (cartes AmeliorationReaction, ex. Tempête
# de fuego) : chacune a lieu si le coup porte son élément (sauf si l'ennemi y est immunisé).
func _declencher_reactions(coup: Coup) -> void:
	if not coup.source is Joueur:
		return
	for objet in (coup.source as Joueur).objets:
		var carte := objet as AmeliorationReaction
		if carte == null or carte.reaction == null:
			continue
		var element := carte.reaction.element_declencheur
		if element in coup.elements and not element in immunites:
			carte.reaction.essayer(self, coup)


# Le statut posé par le coup lui-même (ex. le Coup de pommeau étourdit). Les boss aussi
# peuvent être étourdis ; seuls ceux qui y sont insensibles (golem de glace) y échappent.
func _poser_statut_du_coup(coup: Coup) -> void:
	var son_attaque := coup.attaque
	if son_attaque == null or son_attaque.statut_pose == null or not etourdi_par_les_coups:
		return
	# appliquer() ajoute « duree_en_plus » à la durée normale du statut (1 s pour Étourdi) :
	# pour 0,6 s, on ajoute donc -0,4 s.
	var duree_en_plus := 0.0
	if son_attaque.duree_statut_pose > 0.0:
		duree_en_plus = son_attaque.duree_statut_pose - son_attaque.statut_pose.duree
	statuts.appliquer(son_attaque.statut_pose, coup.source, null, 1, duree_en_plus)


# Ce coup le déplace-t-il ? Un élément qui repousse ou attire (le vent), ou un très gros recul.
func _coup_deplace(coup: Coup) -> bool:
	if etat == Etat.MORT:
		return false
	if absf(coup.recul) >= RECUL_DEPLACEMENT:
		return true
	for element in coup.elements:
		if element.recul_bonus > 0.0 or element.attraction_combo > 0.0:
			return true
	return false


# Ses projectiles encore en vol et ses effets au sol (zones, ondes de choc) disparaissent
# avec lui (choix du 02/12/2026).
func _effacer_ses_effets() -> void:
	for groupe: StringName in [Projectile.GROUPE, GROUPE_EFFETS]:
		for noeud in get_tree().get_nodes_in_group(groupe):
			if noeud.get("source") == self:
				noeud.queue_free()


# Multiplie ses points de vie (ex. × 1,5 dans le Glacier). À appeler AVANT de l'ajouter
# à la salle : ses points de vie actuels sont alors remplis au nouveau maximum.
func renforcer_vie(facteur: float) -> void:
	var vie := get_node("PointsDeVie") as PointsDeVie
	vie.maximum *= facteur


# Pose un élément sans coup ni dégâts (ex. une traînée de feu au sol),
# avec un ou plusieurs cumuls.
func appliquer_element(element: Element, source: Node3D, nombre_cumuls: int = 1) -> void:
	if etat == Etat.MORT or element in immunites:
		return
	statuts.appliquer(element.statut, source, element, nombre_cumuls)
	if source is Joueur:
		Statistiques.noter_statut_pose(element)


# Il se rend des PV en volant de la vie (ex. la morsure du vampire), affichés en rouge.
func voler_vie(montant: float) -> void:
	if etat == Etat.MORT or montant <= 0.0:
		return
	points_de_vie.soigner(montant)
	ChiffreDegats.afficher_texte(self, "+%d" % roundi(montant), COULEUR_VOL_DE_VIE)


# Il s'effondre d'un coup (ex. les squelettes, quand leur nécromancien est vaincu).
func s_effondrer() -> void:
	if etat != Etat.MORT:
		points_de_vie.subir_degats(points_de_vie.actuels)


# Amélioration « Collision » : pendant « duree » secondes, s'il heurte un mur ou un autre
# ennemi en étant encore lancé, il subit « degats » (une seule fois), et reçoit « statut » s'il
# y en a un (Œil du cyclone). Plusieurs objets peuvent l'armer : leurs effets s'ajoutent.
func armer_collision(degats: float, duree: float, source: Joueur, statut: Statut = null) -> void:
	# Pas encore armé : on part de zéro.
	if temps_collision <= 0.0:
		degats_collision = 0.0
		statut_collision = null
	if degats > 0.0:
		degats_collision = degats
	if statut != null:
		statut_collision = statut
	temps_collision = maxf(temps_collision, duree)
	source_collision = source
	# Miroir (coop) : c'est le serveur qui sait quand il heurte un mur ; il nous préviendra.
	if miroir:
		Reseau.envoyer_collision(self, duree)


func _verifier_collision(delta: float) -> void:
	if temps_collision <= 0.0:
		return
	temps_collision -= delta
	# Il faut qu'il soit encore lancé (sinon, il s'est juste arrêté contre le mur).
	if etat == Etat.MORT or recul.length() < VITESSE_COLLISION or not _heurte_un_obstacle():
		return
	temps_collision = 0.0
	# Coop, sur le serveur : le téléphone qui a armé la collision en fait l'effet (sur son miroir).
	if Reseau.serveur_signaler_collision(self):
		return
	_subir_collision()


# L'effet de la collision : sonné (Œil du cyclone) et/ou un petit coup.
func _subir_collision() -> void:
	var source := source_collision if is_instance_valid(source_collision) else null
	# Sonné par le choc (Œil du cyclone).
	if statut_collision != null:
		statuts.appliquer(statut_collision, source)
	if degats_collision <= 0.0:
		return
	ChiffreDegats.afficher_texte(self, "Collision !", Color(0.85, 0.95, 1.0))
	# Un petit coup sans recul ni élément : il ne déplace pas, donc il ne relance rien.
	var coup := Coup.new()
	coup.source = source
	coup.degats = degats_collision
	coup.direction = recul
	coup.interrompt = false
	recevoir_coup(coup)


# Vient-il de cogner un mur, un obstacle ou un autre ennemi EN FACE, dans le sens où il est
# projeté ? (Pas le sol, ni le joueur ou Buddy, ni un mur qu'il ne fait que longer.)
func _heurte_un_obstacle() -> bool:
	var sens := recul.normalized()
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		# (Le joueur et ses alliés, comme Buddy, ne comptent pas.)
		var heurte := collision.get_collider()
		if heurte is Joueur or heurte is Buddy:
			continue
		var normale := collision.get_normal()
		# Une surface presque verticale (mur, pilier, autre ennemi), qui lui barre la route.
		if absf(normale.y) < 0.5 and normale.dot(sens) < -0.3:
			return true
	return false


# Repoussé sans dégâts (ex. la roulade tempête).
# « source » : qui le pousse (le joueur : ses objets en sont prévenus).
func repousser(vitesse_recul: Vector3, source: Node3D = null) -> void:
	if etat != Etat.MORT:
		recul = vitesse_recul * (1.0 - resistance_recul)
		if source is Joueur:
			Objet.notifier_ennemi_deplace(source as Joueur, self)


# Appelée par le composant Statuts pour les dégâts dans le temps (brûlure...).
# Pas d'étourdissement ni de recul : juste des dégâts.
func subir_degats_statut(montant: float, statut: Statut, source: Node3D) -> void:
	if etat == Etat.MORT:
		return
	dernier_attaquant = source
	if source is Joueur:
		Statistiques.noter_degats_infliges(montant)
	ChiffreDegats.afficher(self, montant, statut.couleur)
	points_de_vie.subir_degats(montant)


func _mourir() -> void:
	# Coop : le serveur partage l'expérience et l'or de cet ennemi avec tous les joueurs.
	Reseau.serveur_ennemi_vaincu(self)
	_changer_etat(Etat.MORT)
	# Il quitte le groupe « ennemis » : on ne peut plus le viser.
	remove_from_group(&"ennemis")
	visuel_arc.cacher()
	_effacer_ses_effets()
	Statistiques.noter_ennemi_vaincu()
	Exploits.noter_ennemi_vaincu(self)
	# Celui qui l'a terminé gagne de l'expérience (si c'est le joueur).
	# Il lâche aussi ses pièces d'or, et prévient le joueur (pour ses objets) AVANT
	# qu'on efface ses statuts : un objet peut s'en servir (ex. la braise contagieuse).
	# (Vaincu par Buddy, l'allié du joueur : c'est comme si le joueur l'avait vaincu.)
	# (Un miroir de la coop : les récompenses viennent du serveur, voir Reseau.)
	var joueur: Joueur = null if miroir else _joueur_vainqueur()
	if joueur != null:
		joueur.experience.gagner(experience_donnee)
		PieceOr.lancer(self, joueur, or_donne)
		# Pas d'Essence dans la salle d'essai : elle ne compte que pendant une partie.
		if Jeu.en_partie:
			GoutteEssence.repandre(self, joueur, essence_donnee)
		joueur.notifier_ennemi_vaincu(self)
	# Les statuts qui savent éclater (mouillé) éclatent avant de disparaître.
	statuts.eclater_tout()
	statuts.vider()
	# set_deferred : on désactive la collision un peu plus tard, au bon moment pour la physique.
	collision.set_deferred("disabled", true)
	# Il rétrécit puis disparaît (queue_free supprime le nœud).
	# TWEEN_PROCESS_PHYSICS : l'animation avance au rythme de la physique (plus fluide ici).
	var animation := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if modele_anime != null:
		# Le modèle joue sa chute, puis rétrécit.
		modele_anime.voiler(Color.TRANSPARENT)
		modele_anime.mourir()
		animation.tween_interval(0.7)
		animation.tween_property(modele_anime, "scale", modele_anime.echelle_normale * 0.01, 0.3)
	else:
		animation.tween_property(corps, "scale", Vector3(0.01, 0.01, 0.01), 0.3)
	animation.tween_callback(queue_free)


# Le joueur qui gagne la victoire : celui qui a porté le dernier coup, ou le joueur de
# l'allié (Buddy) qui l'a porté. null si c'est autre chose (un piège, un autre ennemi...).
func _joueur_vainqueur() -> Joueur:
	if not is_instance_valid(dernier_attaquant):
		return null
	if dernier_attaquant is Joueur:
		return dernier_attaquant as Joueur
	var allie := dernier_attaquant as Buddy
	if allie != null and is_instance_valid(allie.joueur):
		return allie.joueur
	return null


# Peut-il viser ce nœud ? Le joueur (vivant) ou un allié (pas K.O.).
func _est_visable(noeud: Node3D) -> bool:
	# Un joueur caché (Invisible, après une Substitution) ne peut pas être visé.
	if Substitution.est_cache(noeud):
		return false
	return noeud.is_in_group(GROUPE_CIBLES) or noeud.is_in_group(GROUPE_ALLIES)


# Sa cible : le joueur, ou l'allié le plus proche s'il est nettement plus près que le joueur
# (Buddy attire les ennemis qui l'entourent). null si le joueur n'est plus là (mort).
func _choisir_cible() -> Node3D:
	# Le joueur le plus proche (en coop, il y en a plusieurs sur le serveur).
	var meilleure: Node3D = null
	var meilleure_distance := INF
	var un_joueur_cache := false
	for noeud in get_tree().get_nodes_in_group(GROUPE_CIBLES):
		var joueur := noeud as Node3D
		if joueur == null:
			continue
		# Un joueur caché (Invisible) n'est pas visé, mais ses alliés (Buddy) peuvent l'être.
		if Substitution.est_cache(joueur):
			un_joueur_cache = true
			continue
		if global_position.distance_to(joueur.global_position) < meilleure_distance:
			meilleure = joueur
			meilleure_distance = global_position.distance_to(joueur.global_position)
	if meilleure == null and not un_joueur_cache:
		return null
	for noeud in get_tree().get_nodes_in_group(GROUPE_ALLIES):
		var allie := noeud as Node3D
		if allie == null:
			continue
		var distance := global_position.distance_to(allie.global_position) + PREFERENCE_JOUEUR
		if distance < meilleure_distance:
			meilleure = allie
			meilleure_distance = distance
	return meilleure


func _mettre_a_jour_visuel() -> void:
	var couleur_affichee := couleur
	if etat == Etat.PREPARATION:
		# Il « s'allume » et sa zone apparaît de plus en plus nettement.
		# Pour une charge, on montre aussi le couloir qu'il va parcourir.
		var duree := maxf(attaque_en_cours.duree_preparation, 0.01)
		var avancement := clampf(temps_dans_etat / duree, 0.0, 1.0)
		couleur_affichee = couleur.lerp(COULEUR_ALERTE, avancement)
		visuel_arc.montrer(attaque_en_cours, 0.1 + 0.3 * avancement, true)
	elif etat == Etat.ACTIVE:
		visuel_arc.montrer(attaque_en_cours, 0.6)
	else:
		visuel_arc.cacher()
	# Teinté par ses statuts (orange s'il brûle, jaune s'il est étourdi...).
	var teinte := statuts.couleur_dominante()
	if teinte.a > 0.0:
		couleur_affichee = couleur_affichee.lerp(teinte, 0.5)
	# Blanc un court instant quand il est touché : sa couleur, plus un voile blanc
	# lumineux par-dessus (material_overlay), qui marche même s'il brille déjà (boss énervé).
	if temps_flash > 0.0:
		couleur_affichee = Color.WHITE
	# (Seulement quand ça change : beaucoup d'ennemis à chaque image, ça compte ; étape 249.)
	var voile_voulu: Material = _materiau_flash() if temps_flash > 0.0 else null
	if corps.material_overlay != voile_voulu:
		corps.material_overlay = voile_voulu
	# Transparent si c'est un spectre, et presque invisible quand il est intangible.
	couleur_affichee.a = opacite * (0.25 if est_intangible() else 1.0)
	if materiau.albedo_color != couleur_affichee:
		materiau.albedo_color = couleur_affichee
	# Style toon : un contour sombre, qui s'efface quand il devient transparent
	# (spectre, vampire intangible) : le contour, lui, resterait bien visible.
	var contour_voulu: Material = StyleToon.contour() if couleur_affichee.a >= 1.0 else null
	if materiau.next_pass != contour_voulu:
		materiau.next_pass = contour_voulu
	if modele_anime != null:
		_animer_modele(teinte)


# Le modèle 3D : le geste de chaque attaque à son début, une réaction quand il est étourdi,
# marche/course selon sa vitesse, et un voile de couleur (alerte rouge pendant qu'il prépare
# son coup, teinte de ses statuts, flash blanc quand il est touché).
func _animer_modele(teinte: Color) -> void:
	var nouvelle_attaque := etat_anime != Etat.PREPARATION or attaque_animee != attaque_en_cours
	if etat == Etat.PREPARATION and nouvelle_attaque:
		modele_anime.jouer_attaque(attaque_en_cours, _rythme_attaque())
		attaque_animee = attaque_en_cours
	elif etat == Etat.ETOURDI and etat_anime != Etat.ETOURDI:
		modele_anime.jouer_action(modele.anim_touche, 0.5)
	etat_anime = etat
	var vitesse_sol := Vector2(velocity.x, velocity.z).length()
	modele_anime.mettre_a_jour(get_physics_process_delta_time(), vitesse_sol)
	var voile := Color.TRANSPARENT
	if etat == Etat.PREPARATION:
		var duree := maxf(attaque_en_cours.duree_preparation, 0.01)
		voile = Color(COULEUR_ALERTE, 0.6 * clampf(temps_dans_etat / duree, 0.0, 1.0))
	if teinte.a > 0.0 and voile.a < 0.35:
		voile = Color(teinte, 0.35)
	if temps_flash > 0.0:
		voile = Color(1.0, 1.0, 1.0, 0.7)
	modele_anime.voiler(voile)


# Le voile blanc du flash : un matériau qui ne tient pas compte de la lumière (« unshaded »),
# blanc et à moitié transparent.
func _materiau_flash() -> StandardMaterial3D:
	if materiau_flash == null:
		materiau_flash = StandardMaterial3D.new()
		materiau_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materiau_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		materiau_flash.albedo_color = Color(1.0, 1.0, 1.0, 0.7)
		# Posé seulement pendant le flash : on le montre au gardien des shaders (étape 210).
		GardeMateriaux.garder(materiau_flash)
	return materiau_flash


# Intangible en ce moment ? (un spectre, pendant qu'il prépare son attaque)
func est_intangible() -> bool:
	return intangible_pendant_preparation and etat == Etat.PREPARATION


# Les projectiles demandent s'ils peuvent le toucher (pas mort, pas intangible).
func peut_etre_touche() -> bool:
	return etat != Etat.MORT and not est_intangible() and temps_apparition <= 0.0
