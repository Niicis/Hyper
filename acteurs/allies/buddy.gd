# buddy.gd
# Buddy, le compagnon de l'élément neutre (étape 220, demande du 06/12/2026) : un petit
# chevalier blanc et or qui suit le joueur et se bat à ses côtés. Réglages : la carte
# « Buddy ! » (AmeliorationBuddy, donnees/bonus/buddy.tres).
# - Il suit le joueur. Dès qu'un ennemi est près du joueur, il fonce dessus et l'attaque.
# - Son combo a 3 coups, débloqués quand il évolue (niveau neutre 14, puis 21) :
#   1. Bond griffu : il bondit sur l'ennemi et le lacère (3 griffures de lumière) ;
#   2. Toupie : il tourne sur lui-même, sa lame frappe 2 fois tout autour de lui ;
#   3. Écrasement : il saute très haut et retombe : onde de choc qui repousse et étourdit.
# - Les ennemis plus près de lui que du joueur le prennent pour cible (Ennemi._choisir_cible) :
#   il peut mourir. Il revient alors 30 s plus tard, à côté du joueur.
# - Au niveau neutre 14, il propose d'ÉVOLUER (étape 224, AmeliorationEvolutionBuddy) : selon la
#   carte neutre la plus prise, il devient Buddy Puissance, Vigueur, Agilité ou Concentration
#   (nouveau modèle, et des pouvoirs : le nœud PouvoirsBuddy, acteurs/allies/pouvoirs_buddy.gd).
#   Il porte des statuts (composant Statuts : la Fureur, le Fouet de l'Osa).
#   Évolué, il grandit : un peu plus petit que le héros (étape 247).
# - Vie basse : il se bat avec PRUDENCE (étape 247, acteurs/allies/prudence_buddy.gd) : il
#   s'écarte des ennemis qui vont frapper, recule après son combo, achève plutôt les blessés.
# - Salle terminée : il saute de joie (étape 247, feter(), appelée par sa carte AmeliorationBuddy ;
#   la fête elle-même : acteurs/allies/fete_buddy.gd).
# Il suit le joueur d'une salle à l'autre : c'est un enfant du joueur, mais « top_level »
# (sa position ne suit pas celle du joueur : il se déplace tout seul).
class_name Buddy
extends CharacterBody3D

# POUVOIR : un pouvoir de son évolution le tient occupé (le tournoiement).
enum Etat { SUIVRE, POURSUITE, PREPARATION, ACTIVE, RECUPERATION, KO, POUVOIR }

const NOM_NOEUD: String = "Buddy"
## Groupe des alliés du joueur : les ennemis peuvent les viser et les toucher.
const GROUPE: StringName = &"allies"
const COULEUR: Color = Color(1.0, 0.86, 0.45)
const COULEUR_DEGATS_RECUS: Color = Color(1.0, 0.45, 0.4)
## Il n'attaque que les ennemis à moins de cette distance (m) du JOUEUR : il ne part pas loin.
const RAYON_CHASSE: float = 10.0
## Distance (m) à laquelle il lance chaque coup de son combo (le bond part de loin).
const DISTANCES_COUPS: Array[float] = [4.5, 1.6, 2.2]
## Il ne colle pas l'ennemi de plus près que ça (m) quand il attend.
const DISTANCE_CONTACT: float = 1.2
const VITESSE: float = 6.5
## Loin du joueur : il court plus vite pour le rattraper.
const VITESSE_RATTRAPAGE: float = 9.5
const VITESSE_ROTATION: float = 14.0
## Sa place à côté du joueur (un peu en arrière, côté caméra) ; il y retourne s'il s'en écarte.
const DECALAGE_SUIVI: Vector3 = Vector3(1.3, 0.0, 0.8)
const DISTANCE_SUIVI: float = 1.8
## Trop loin du joueur (coincé derrière un mur...) : il le rejoint d'un coup.
const DISTANCE_TELEPORTATION: float = 18.0
## Après un changement de salle, il attend un instant (que le joueur soit placé) puis le rejoint.
const ATTENTE_NOUVELLE_SALLE: float = 0.3
## Pause (s) après la fin de son combo, avant d'en recommencer un.
const PAUSE_APRES_COMBO: float = 0.7
## Hauteur (m) de ses sauts : le bond, l'écrasement.
const HAUTEUR_BOND: float = 0.9
const HAUTEUR_ECRASEMENT: float = 2.6
## Le bond s'arrête à cette distance (m) de l'ennemi.
const ARRET_DEVANT_CIBLE: float = 0.9
const TREMBLEMENT_ECRASEMENT: float = 0.15
const INTERVALLE_CHEMIN: float = 0.3
const DISTANCE_POINT_ATTEINT: float = 0.4
const INTERVALLE_NIVEAU: float = 0.5
const DUREE_FLASH: float = 0.12
## Sa barre de vie et son nom, au-dessus de sa tête (plus haut une fois évolué : il est plus grand).
const HAUTEUR_BARRE: float = 1.45
const HAUTEUR_BARRE_EVOLUE: float = 1.95
## Sa forme de collision une fois évolué (rayon et hauteur, en m).
const RAYON_EVOLUE: float = 0.35
const HAUTEUR_EVOLUE: float = 1.5
const LARGEUR_BARRE: float = 0.8
## Pendant un pouvoir (le tournoiement), il avance vers son ennemi à cette part de sa vitesse.
const PART_VITESSE_POUVOIR: float = 0.45

var joueur: Joueur
var reglages: AmeliorationBuddy
var niveau: int = 0
var etat: Etat = Etat.SUIVRE
var temps_dans_etat: float = 0.0
var cible: Ennemi = null
## Le coup du combo en cours : 0, 1 ou 2.
var numero_coup: int = 0
var attaque_en_cours: Attaque = null
var cibles_touchees: Array[Node3D] = []
var frappes_faites: int = 0
var pause_restante: float = 0.0
var en_route: bool = false
var vie_max: float = 80.0
var vie: float = 80.0
var temps_avant_retour: float = 0.0
var temps_flash: float = 0.0
var temps_avant_niveau: float = 0.0
## Le saut en cours (bond, écrasement) : d'où, vers où (à plat), et sa hauteur.
var depart_saut: Vector3 = Vector3.ZERO
var arrivee_saut: Vector3 = Vector3.ZERO
var hauteur_saut: float = 0.0
## La salle où il est : si elle change, il rejoint le joueur.
var salle_connue: Node = null
var attente_rejoindre: float = 0.0
var chemin := PackedVector3Array()
var index_chemin: int = 0
var temps_avant_chemin: float = 0.0
## Son évolution (niveau neutre 14), ou null ; ses pouvoirs ; a-t-on déjà proposé d'évoluer ?
var evolution: AmeliorationEvolutionBuddy = null
var pouvoirs: PouvoirsBuddy = null
var evolution_proposee: bool = false
var temps_avant_evolution: float = 0.0
## Sa prudence quand sa vie est basse (étape 247).
var prudence: PrudenceBuddy = PrudenceBuddy.new()
## Sa joie à la fin d'une salle (étape 247).
var fete: FeteBuddy = FeteBuddy.new()

var modele_anime: ModeleAnime = null
## Porte le modèle : sa hauteur suit les sauts, son échelle la taille de Buddy.
var pivot: Node3D
var collision: CollisionShape3D
var visuel_arc: VisuelArc
var etiquette: Label3D
var forme_barre: QuadMesh
var barre: Node3D
var statuts: Statuts


# Ajoute Buddy au joueur (une seule fois : une 2e carte change seulement ses réglages).
static func ajouter(le_joueur: Joueur, ses_reglages: AmeliorationBuddy) -> void:
	var existant := de(le_joueur)
	if existant != null:
		existant.reglages = ses_reglages
		return
	var buddy := Buddy.new()
	buddy.name = NOM_NOEUD
	buddy.joueur = le_joueur
	buddy.reglages = ses_reglages
	buddy.top_level = true
	le_joueur.add_child(buddy)


# Le Buddy du joueur, ou null s'il n'a pas la carte.
static func de(le_joueur: Node) -> Buddy:
	if not is_instance_valid(le_joueur):
		return null
	return le_joueur.get_node_or_null(NodePath(NOM_NOEUD)) as Buddy


func _ready() -> void:
	_construire()
	# Il ne pousse pas le joueur, et le joueur ne le pousse pas.
	add_collision_exception_with(joueur)
	joueur.add_collision_exception_with(self)
	salle_connue = get_tree().get_first_node_in_group(Salle.GROUPE)
	global_position = _place_pres_du_joueur()
	reset_physics_interpolation()
	_changer_niveau(reglages.niveau_pour(joueur))
	vie = vie_max
	_mettre_a_jour_barre()
	_apparaitre()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(joueur) or reglages == null:
		return
	temps_flash = maxf(temps_flash - delta, 0.0)
	_verifier_evolution(delta)
	if etat == Etat.KO:
		_attendre_retour(delta)
		return
	_verifier_niveau(delta)
	prudence.mettre_a_jour(self)
	if _rejoindre_le_joueur_si_besoin(delta):
		return
	# Pendant un coup, le temps passe plus vite s'il attaque plus vite (la Fureur...).
	temps_dans_etat += delta * (_rythme() if _attaque_en_cours() else 1.0)
	if pouvoirs != null:
		pouvoirs.mettre_a_jour(delta)
	var vitesse_voulue := Vector3.ZERO
	match etat:
		Etat.SUIVRE, Etat.POURSUITE:
			# Pendant sa fête de fin de salle, il reste sur place.
			vitesse_voulue = Vector3.ZERO if fete.en_cours(self, delta) else _se_deplacer(delta)
		Etat.PREPARATION:
			vitesse_voulue = _preparer_le_coup(delta)
		Etat.ACTIVE:
			_frapper()
			if temps_dans_etat >= attaque_en_cours.duree_active:
				_changer_etat(Etat.RECUPERATION)
		Etat.RECUPERATION:
			if temps_dans_etat >= attaque_en_cours.duree_recuperation:
				_coup_suivant()
		Etat.POUVOIR:
			vitesse_voulue = _avancer_pendant_le_pouvoir(delta)
	velocity.x = vitesse_voulue.x
	velocity.z = vitesse_voulue.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
	_mettre_a_jour_visuel(delta)


# --- Coups reçus -------------------------------------------------------------------------

# Appelée par une attaque ennemie qui le touche (comme pour le joueur).
func recevoir_coup(coup: Coup) -> void:
	if etat == Etat.KO:
		return
	var degats := coup.degats
	# Les ennemis frappent plus fort au fil de la partie (comme contre le joueur).
	if is_instance_valid(coup.source) and coup.source is Ennemi:
		var ennemi := coup.source as Ennemi
		degats *= ennemi.multiplicateur_degats * ennemi.facteur_degats
	_subir(degats)


# Les dégâts dans le temps (s'il en reçoit un jour) : de simples dégâts.
func subir_degats_statut(montant: float, _statut: Statut, _source: Node3D) -> void:
	if etat != Etat.KO:
		_subir(montant)


# Peut-on le toucher ? Pas quand il est K.O. (il a disparu).
func peut_etre_touche() -> bool:
	return etat != Etat.KO


func _subir(degats: float) -> void:
	# Une part de la protection du joueur (Peau dure : 8 % de moins -> 0,8 % de moins pour lui).
	degats *= 1.0 - _part_du_joueur() * (1.0 - joueur.facteur_degats_subis)
	if degats <= 0.0:
		return
	vie = maxf(vie - degats, 0.0)
	temps_flash = DUREE_FLASH
	ChiffreDegats.afficher(self, degats, COULEUR_DEGATS_RECUS)
	_mettre_a_jour_barre()
	if vie <= 0.0:
		_tomber()


# K.O. : il tombe, puis disparaît ; il reviendra dans « duree_retour » secondes.
func _tomber() -> void:
	_changer_etat(Etat.KO)
	remove_from_group(GROUPE)
	cible = null
	fete.arreter(self)
	statuts.vider()
	pivot.rotation.y = 0.0
	temps_avant_retour = reglages.duree_retour
	collision.set_deferred("disabled", true)
	visuel_arc.cacher()
	barre.visible = false
	etiquette.visible = false
	pivot.position.y = 0.0
	ChiffreDegats.afficher_texte(
		joueur, "Buddy est K.O. (retour dans %d s)" % roundi(temps_avant_retour), COULEUR
	)
	var animation := create_tween()
	if modele_anime != null:
		modele_anime.voiler(Color.TRANSPARENT)
		modele_anime.mourir()
		animation.tween_interval(0.8)
	animation.tween_property(pivot, "scale", Vector3.ONE * 0.01, 0.3)
	animation.tween_callback(func() -> void: pivot.visible = false)


func _attendre_retour(delta: float) -> void:
	temps_avant_retour -= delta
	if temps_avant_retour <= 0.0:
		_revenir()


# Il revient à côté du joueur, avec toute sa vie ; il se relève (même modèle, étape 273).
func _revenir() -> void:
	vie = vie_max
	_changer_etat(Etat.SUIVRE)
	add_to_group(GROUPE)
	collision.set_deferred("disabled", false)
	salle_connue = get_tree().get_first_node_in_group(Salle.GROUPE)
	global_position = _place_pres_du_joueur()
	reset_physics_interpolation()
	if modele_anime == null or not modele_anime.ranimer(_fiche_modele()):
		_creer_le_modele()
	pivot.visible = true
	pivot.scale = Vector3.ONE * _taille()
	barre.visible = true
	etiquette.visible = true
	_mettre_a_jour_barre()
	_apparaitre()
	ChiffreDegats.afficher_texte(self, "Buddy est de retour !", COULEUR)


# --- Déplacements --------------------------------------------------------------------------

# Hors combat, il suit le joueur ; s'il y a un ennemi près du joueur, il fonce dessus.
func _se_deplacer(delta: float) -> Vector3:
	pause_restante = maxf(pause_restante - delta, 0.0)
	# Prudent (vie basse) : un ennemi tout près va frapper, il s'écarte d'abord (étape 247).
	if prudence.active:
		var danger := prudence.menace(self)
		if danger != null:
			return _aller_a_l_abri(danger, delta)
	if not _cible_valable(cible):
		cible = _chercher_cible()
		numero_coup = 0
	if cible == null or joueur.est_mort:
		etat = Etat.SUIVRE
		return _suivre_le_joueur(delta)
	etat = Etat.POURSUITE
	var vers_cible := cible.global_position - global_position
	vers_cible.y = 0.0
	_tourner_vers(vers_cible, delta)
	var distance := vers_cible.length()
	var distance_du_coup := DISTANCES_COUPS[mini(numero_coup, DISTANCES_COUPS.size() - 1)]
	if pause_restante <= 0.0 and distance <= distance_du_coup:
		_commencer_coup()
		return Vector3.ZERO
	# Prudent : pendant sa pause après un combo, il recule un peu (il ne reste pas collé).
	if prudence.active and pause_restante > 0.0 and distance < PrudenceBuddy.DISTANCE_ATTENTE:
		return -vers_cible.normalized() * VITESSE * 0.6 * _facteur_vitesse()
	# Pendant sa pause après un combo, il reste au contact sans coller l'ennemi.
	if distance <= DISTANCE_CONTACT:
		return Vector3.ZERO
	return _direction_vers(cible.global_position, delta) * VITESSE * _facteur_vitesse()


# Prudent : il s'éloigne de l'ennemi qui va frapper (ou sort de la ligne d'un tireur), en
# regardant où il va ; il reviendra frapper quand l'ennemi aura fini son attaque.
func _aller_a_l_abri(danger: Ennemi, delta: float) -> Vector3:
	etat = Etat.POURSUITE
	var abri := prudence.point_d_abri(self, danger)
	var direction := _direction_vers(abri, delta)
	_tourner_vers(direction, delta)
	return direction * VITESSE_RATTRAPAGE * _facteur_vitesse()


func _suivre_le_joueur(delta: float) -> Vector3:
	var place := joueur.global_position + DECALAGE_SUIVI
	var vers_place := place - global_position
	vers_place.y = 0.0
	var distance := vers_place.length()
	# Il repart quand il s'est trop écarté, et s'arrête une fois à sa place.
	if distance > DISTANCE_SUIVI:
		en_route = true
	elif distance < DISTANCE_POINT_ATTEINT:
		en_route = false
	if not en_route:
		_tourner_vers(-joueur.global_transform.basis.z, delta)
		return Vector3.ZERO
	_tourner_vers(vers_place, delta)
	var vitesse := VITESSE_RATTRAPAGE if distance > 5.0 else VITESSE
	return _direction_vers(place, delta) * vitesse * _facteur_vitesse()


# Un ennemi qu'il peut attaquer : vivant, touchable, et pas trop loin du joueur.
func _cible_valable(ennemi: Variant) -> bool:  # (Variant : la cible peut être déjà libérée.)
	if not is_instance_valid(ennemi) or not (ennemi as Node).is_in_group(&"ennemis"):
		return false
	if not (ennemi as Ennemi).peut_etre_touche():
		return false
	return (ennemi as Ennemi).global_position.distance_to(joueur.global_position) <= RAYON_CHASSE + 2.0


# L'ennemi le plus proche de lui, parmi ceux qui sont près du joueur (null s'il n'y en a pas).
func _chercher_cible() -> Ennemi:
	var meilleure: Ennemi = null
	var meilleure_distance := INF
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi == null or not ennemi.peut_etre_touche():
			continue
		if ennemi.global_position.distance_to(joueur.global_position) > RAYON_CHASSE:
			continue
		# Prudent, il préfère un ennemi blessé à achever, et évite celui qui attaque.
		var distance := prudence.score_cible(ennemi, global_position.distance_to(ennemi.global_position))
		if distance < meilleure_distance:
			meilleure = ennemi
			meilleure_distance = distance
	return meilleure


# Nouvelle salle, ou trop loin du joueur : il le rejoint d'un coup. Après un changement de
# salle, il est caché et attend que l'écran se rallume (ArriveeBuddy). Vrai pendant qu'il attend.
func _rejoindre_le_joueur_si_besoin(delta: float) -> bool:
	var salle := get_tree().get_first_node_in_group(Salle.GROUPE)
	if salle != salle_connue:
		salle_connue = salle
		attente_rejoindre = ATTENTE_NOUVELLE_SALLE
		cible = null
		ArriveeBuddy.cacher(self)
	if attente_rejoindre > 0.0:
		attente_rejoindre -= delta
		if attente_rejoindre > 0.0 or ArriveeBuddy.changement_en_cours(self):
			return true
		_rejoindre()
		return false
	if global_position.distance_to(joueur.global_position) > DISTANCE_TELEPORTATION:
		_rejoindre()
	return false


func _rejoindre() -> void:
	_changer_etat(Etat.SUIVRE)
	cible = null
	fete.arreter(self)
	pivot.position.y = 0.0
	pivot.rotation.y = 0.0
	chemin.clear()
	global_position = _place_pres_du_joueur()
	reset_physics_interpolation()
	visible = true
	_apparaitre()


# Sa place à côté du joueur, ramenée sur le sol où l'on marche (pas dans un mur).
func _place_pres_du_joueur() -> Vector3:
	var place := joueur.global_position + DECALAGE_SUIVI
	var carte := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(carte) > 0:
		var proche := NavigationServer3D.map_get_closest_point(carte, place)
		if proche.distance_to(place) < 3.0:
			place = proche
	return place


# La direction à prendre pour aller vers « point » en contournant les obstacles (le chemin
# de la carte de navigation de la salle, comme les ennemis ; sans carte : tout droit).
func _direction_vers(point: Vector3, delta: float) -> Vector3:
	var tout_droit := point - global_position
	tout_droit.y = 0.0
	temps_avant_chemin -= delta
	if temps_avant_chemin <= 0.0:
		temps_avant_chemin = INTERVALLE_CHEMIN
		chemin = PackedVector3Array()
		index_chemin = 0
		var carte := get_world_3d().navigation_map
		if NavigationServer3D.map_get_iteration_id(carte) > 0:
			chemin = NavigationServer3D.map_get_path(carte, global_position, point, true)
			index_chemin = 1
	while index_chemin < chemin.size():
		var vers_point := chemin[index_chemin] - global_position
		vers_point.y = 0.0
		if vers_point.length() > DISTANCE_POINT_ATTEINT:
			return vers_point.normalized()
		index_chemin += 1
	return tout_droit.normalized()


func _tourner_vers(direction: Vector3, delta: float) -> void:
	if Vector2(direction.x, direction.z).length() < 0.01:
		return
	var angle := atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, angle, clampf(VITESSE_ROTATION * delta, 0.0, 1.0))


func _direction_regard() -> Vector3:
	var devant := -global_transform.basis.z
	devant.y = 0.0
	return devant.normalized()


# --- Le combo ------------------------------------------------------------------------------

func _commencer_coup() -> void:
	attaque_en_cours = reglages.combo[numero_coup]
	cibles_touchees.clear()
	frappes_faites = 0
	hauteur_saut = 0.0
	_changer_etat(Etat.PREPARATION)
	if modele_anime != null:
		modele_anime.jouer_attaque(attaque_en_cours, _rythme())
	var vers_cible := cible.global_position - global_position
	vers_cible.y = 0.0
	var arret := ARRET_DEVANT_CIBLE
	match numero_coup:
		0:
			# Bond griffu : il saute sur l'ennemi.
			_preparer_saut(vers_cible, arret, HAUTEUR_BOND)
		2:
			# Écrasement : il saute très haut, et retombe tout près de l'ennemi.
			_preparer_saut(vers_cible, arret * 0.6, HAUTEUR_ECRASEMENT)


func _preparer_saut(vers_cible: Vector3, arret: float, hauteur: float) -> void:
	depart_saut = global_position
	var distance := maxf(vers_cible.length() - arret, 0.0)
	arrivee_saut = global_position + vers_cible.normalized() * distance
	hauteur_saut = hauteur


# Pendant la préparation : le saut (s'il y en a un). Renvoie la vitesse voulue.
func _preparer_le_coup(delta: float) -> Vector3:
	# Il garde l'ennemi en face (sauf en plein saut : il file tout droit).
	if _cible_valable(cible) and hauteur_saut <= 0.0:
		var vers_cible := cible.global_position - global_position
		_tourner_vers(vers_cible, delta)
	var duree := maxf(attaque_en_cours.duree_preparation, 0.01)
	var avancement := clampf(temps_dans_etat / duree, 0.0, 1.0)
	if hauteur_saut > 0.0:
		pivot.position.y = _hauteur_du_saut(avancement) * hauteur_saut
	if avancement >= 1.0:
		pivot.position.y = 0.0
		_changer_etat(Etat.ACTIVE)
		_debut_de_la_frappe()
		return Vector3.ZERO
	if hauteur_saut <= 0.0:
		return Vector3.ZERO
	return (arrivee_saut - depart_saut) / duree * _rythme()


# La forme du saut (0 au départ et à l'arrivée, 1 au plus haut). L'écrasement monte vite,
# plane un peu, puis retombe d'un coup ; le bond est un arc simple.
func _hauteur_du_saut(avancement: float) -> float:
	if numero_coup != 2:
		return sin(PI * avancement)
	if avancement < 0.75:
		return sin(avancement / 0.75 * PI / 2.0)
	var chute := (avancement - 0.75) / 0.25
	return 1.0 - chute * chute


# Le coup part : son effet (griffures, éclat, onde de choc).
func _debut_de_la_frappe() -> void:
	var salle := joueur.get_parent()
	var devant := _direction_regard()
	match numero_coup:
		0:
			# 3 griffures de lumière en travers de l'ennemi (ou devant lui).
			var centre := global_position + devant * 1.0 + Vector3.UP * 0.7
			if _cible_valable(cible):
				centre = cible.global_position + Vector3.UP * 0.9
			var cote := devant.cross(Vector3.UP).normalized()
			for i in 3:
				var decalage := cote * (i - 1) * 0.22
				var haut := centre + decalage + cote * 0.35 + Vector3.UP * 0.4
				var bas := centre + decalage - cote * 0.35 - Vector3.UP * 0.4
				TraitLumineux.tracer(salle, haut, bas, Color.WHITE)
		1:
			EffetPonctuel.creer(
				LanceurSort.SCENE_ECLAT_LANCER, salle, global_position, -1.0, COULEUR
			)
		2:
			var portee := attaque_en_cours.portee
			DisqueExplosion.afficher(salle, global_position, portee, COULEUR)
			EffetPonctuel.creer(
				LanceurSort.SCENE_ECLAT_LANCER, salle, global_position, portee, COULEUR
			)
			Ressenti.secouer(TREMBLEMENT_ECRASEMENT)


# Pendant la phase active : touche les ennemis dans la zone (« nombre_frappes » fois : la
# Toupie frappe 2 fois ; chaque ennemi n'est touché qu'une fois par frappe).
func _frapper() -> void:
	var frappes := maxi(attaque_en_cours.nombre_frappes, 1)
	var duree := maxf(attaque_en_cours.duree_active, 0.01)
	var frappe := mini(int(temps_dans_etat / duree * frappes), frappes - 1)
	if frappe >= frappes_faites:
		frappes_faites = frappe + 1
		cibles_touchees.clear()
	var facteur := facteur_degats()
	for touche in attaque_en_cours.trouver_cibles(self, _direction_regard(), &"ennemis"):
		if touche in cibles_touchees:
			continue
		cibles_touchees.append(touche)
		var ennemi := touche as Ennemi
		if ennemi == null or not ennemi.peut_etre_touche():
			continue
		var coup := attaque_en_cours.creer_coup(self, ennemi.global_position - global_position)
		coup.degats *= facteur
		# Seul un coup qui étourdit (l'Écrasement) coupe l'attaque des ennemis.
		coup.interrompt = attaque_en_cours.statut_pose != null
		ennemi.recevoir_coup(coup)
		if pouvoirs != null:
			pouvoirs.quand_coup_porte(ennemi)


# Le coup est fini : le suivant du combo (s'il l'a débloqué), sinon une pause.
func _coup_suivant() -> void:
	numero_coup += 1
	if numero_coup >= mini(_coups_debloques(), reglages.combo.size()) or not _cible_valable(cible):
		numero_coup = 0
		pause_restante = PAUSE_APRES_COMBO
		# Prudent : il souffle plus longtemps entre deux combos.
		if prudence.active:
			pause_restante *= PrudenceBuddy.FACTEUR_PAUSE
	_changer_etat(Etat.POURSUITE)


func _changer_etat(nouvel_etat: Etat) -> void:
	etat = nouvel_etat
	temps_dans_etat = 0.0


# --- Niveau (évolution) --------------------------------------------------------------------

func _verifier_niveau(delta: float) -> void:
	temps_avant_niveau -= delta
	if temps_avant_niveau > 0.0:
		return
	temps_avant_niveau = INTERVALLE_NIVEAU
	var nouveau := reglages.niveau_pour(joueur)
	if nouveau != niveau:
		_changer_niveau(nouveau)
	_suivre_la_vie_du_joueur()


# Sa vie max : celle de son niveau, + une part des PV max du joueur (étape 231), qui grandit
# de 10 % à chaque niveau (étape 264, voir AmeliorationBuddy.part_de_vie).
func _vie_max_voulue() -> float:
	var de_son_niveau := AmeliorationBuddy.selon_niveau(reglages.vie_par_niveau, niveau, 80.0)
	var part := reglages.part_de_vie(_part_du_joueur(), niveau)
	return (de_son_niveau + part * joueur.points_de_vie.maximum) * reglages.renfort(joueur)


# Le joueur a gagné (ou perdu) des PV max : sa vie max suit. Un gain lui est aussi rendu.
func _suivre_la_vie_du_joueur() -> void:
	var voulue := _vie_max_voulue()
	if is_equal_approx(voulue, vie_max):
		return
	vie = clampf(vie + maxf(voulue - vie_max, 0.0), 0.0, voulue)
	vie_max = voulue
	_mettre_a_jour_barre()


# La part des caractéristiques du joueur qu'il gagne : 10 %, 25 % une fois évolué (étape 231).
func _part_du_joueur() -> float:
	if not is_instance_valid(joueur):
		return 0.0
	return reglages.part_du_joueur_evolue if evolution != null else reglages.part_du_joueur


# Sa vitesse : ses statuts, une part du bonus de vitesse du joueur, l'Os du compagnon.
func _facteur_vitesse() -> float:
	return statuts.produit(&"facteur_vitesse") * reglages.vitesse(joueur, _part_du_joueur())


# Il passe à ce niveau : plus de vie (rendue en entier s'il évolue), plus grand, un coup de plus.
func _changer_niveau(nouveau: int) -> void:
	var evolue := niveau > 0 and nouveau > niveau
	var premier_niveau := niveau == 0
	var taille_avant := _taille_visible()
	niveau = nouveau
	if niveau >= AuraBuddy.NIVEAU:
		_s_adapter_a_sa_taille()
		AuraBuddy.verifier(self)
	vie_max = _vie_max_voulue()
	# À son arrivée, toute sa vie (avec la part des PV max du joueur).
	vie = vie_max if premier_niveau else minf(vie, vie_max)
	etiquette.text = "%s niv. %d" % [_titre(), niveau]
	if not evolue:
		TenueBuddy.remplacer_modele(self)
		pivot.scale = Vector3.ONE * _taille()
		_mettre_a_jour_barre()
		return
	vie = vie_max
	_mettre_a_jour_barre()
	# Tenue Ninja : la grenouille suivante (étape 265), qui grandit depuis la taille d'avant.
	if TenueBuddy.remplacer_modele(self):
		_grandir_depuis(taille_avant)
	else:
		create_tween().tween_property(pivot, "scale", Vector3.ONE * _taille(), 0.4) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	EffetPonctuel.creer(
		LanceurSort.SCENE_ECLAT_LANCER, joueur.get_parent(), global_position, 2.0, COULEUR
	)
	var nouveau_coup := ""
	if niveau - 1 < reglages.combo.size():
		nouveau_coup = " Nouveau coup : %s" % reglages.combo[niveau - 1].nom
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if hud != null:
		hud.annoncer("Buddy évolue ! (niveau %d)%s" % [niveau, nouveau_coup], COULEUR)


# Sa taille (échelle du support du modèle). Évolué, c'est la fiche de son nouveau modèle qui la
# règle (un peu plus petit que le héros, étape 247) : il ne grandit plus avec son niveau.
func _taille() -> float:
	# Au niveau 3, il devient géant : 1,5 fois le héros (étape 249, AuraBuddy).
	if niveau >= AuraBuddy.NIVEAU:
		return AuraBuddy.taille_voulue(self, _fiche_modele())
	if evolution != null or TenueBuddy.fiche(self) != null:
		return 1.0
	return AmeliorationBuddy.selon_niveau(reglages.taille_par_niveau, niveau, 1.0)


# Sa taille à l'écran : celle du support × celle de la fiche du modèle.
func _taille_visible() -> float:
	var fiche := _fiche_modele()
	var echelle := fiche.echelle if fiche != null and modele_anime != null else 1.0
	return pivot.scale.x * echelle


# --- Évolution (étape 224) ------------------------------------------------------------------

# Il évolue (la carte d'évolution choisie) : nouveau modèle, son 2e coup, et ses pouvoirs.
func evoluer(carte: AmeliorationEvolutionBuddy) -> void:
	if evolution != null or carte == null:
		return
	var taille_avant := _taille_visible()
	evolution = carte
	# Évolué, il prend 25 % des caractéristiques du joueur (au lieu de 10 %) : plus de vie.
	vie_max = _vie_max_voulue()
	pouvoirs = PouvoirsBuddy.new()
	pouvoirs.name = "Pouvoirs"
	pouvoirs.buddy = self
	pouvoirs.evolution = carte
	add_child(pouvoirs)
	etiquette.text = "%s niv. %d" % [_titre(), niveau]
	_s_adapter_a_sa_taille()
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if hud != null:
		hud.annoncer("Buddy évolue : %s !" % _titre(), carte.couleur)
	# K.O. : il reviendra évolué (_revenir lui donne son nouveau modèle).
	if etat == Etat.KO:
		pivot.scale = Vector3.ONE * _taille()
		return
	if modele_anime != null:
		modele_anime.queue_free()
	_creer_le_modele()
	_grandir_depuis(taille_avant)
	vie = vie_max
	_mettre_a_jour_barre()
	EffetPonctuel.creer(
		LanceurSort.SCENE_ECLAT_LANCER, joueur.get_parent(), global_position, 2.0, carte.couleur
	)
	_apparaitre()


# Évolué, il est plus grand : sa barre de vie, son nom et ses statuts montent au-dessus de sa
# tête, et sa forme de collision grandit.
func _s_adapter_a_sa_taille() -> void:
	# Géant au niveau 3 : tout monte et grandit encore (rapport = 1 avant, voir AuraBuddy).
	var rapport := AuraBuddy.rapport_de_taille(self)
	barre.position.y = HAUTEUR_BARRE_EVOLUE * rapport
	etiquette.position.y = HAUTEUR_BARRE_EVOLUE * rapport + 0.22
	statuts.hauteur_textes = HAUTEUR_BARRE_EVOLUE * rapport + 0.55
	var forme := collision.shape as CapsuleShape3D
	if forme != null:
		forme.radius = RAYON_EVOLUE * minf(rapport, 1.4)
		forme.height = HAUTEUR_EVOLUE * rapport
		# Ses pieds restent au sol : sa capsule grandit vers le haut.
		collision.position.y = forme.height / 2.0


# Le nouveau modèle apparaît à la taille de l'ancien, puis grandit d'un coup (avec un petit
# rebond, TRANS_BACK) jusqu'à sa taille d'évolué.
func _grandir_depuis(taille_avant: float) -> void:
	var fiche := _fiche_modele()
	if fiche == null or modele_anime == null or fiche.echelle <= 0.0:
		pivot.scale = Vector3.ONE * _taille()
		return
	pivot.scale = Vector3.ONE * (taille_avant / fiche.echelle)
	create_tween().tween_property(pivot, "scale", Vector3.ONE * _taille(), 0.6) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# La salle est terminée (étape 247, appelée par sa carte, AmeliorationBuddy.quand_salle_terminee) :
# il fera la fête dès qu'il aura fini son coup en cours (voir FeteBuddy).
func feter() -> void:
	if etat != Etat.KO:
		fete.a_faire = true


# Libre pour un pouvoir ? (ni en train de frapper, ni K.O., ni déjà occupé)
func est_disponible() -> bool:
	return etat == Etat.SUIVRE or etat == Etat.POURSUITE


# Un pouvoir le tient occupé (le tournoiement) : PouvoirsBuddy.tournoyer() dit quand c'est fini.
func commencer_pouvoir() -> void:
	_changer_etat(Etat.POUVOIR)


# Il se tourne d'un coup dans cette direction (pour lancer un sort).
func regarder_vers(direction: Vector3) -> void:
	if Vector2(direction.x, direction.z).length() > 0.01:
		rotation.y = atan2(-direction.x, -direction.z)


# Il regagne des PV (le Fouet de l'Osa : 10 % de sa vie).
func soigner(montant: float) -> void:
	if etat == Etat.KO or montant <= 0.0:
		return
	var avant := vie
	vie = minf(vie + montant, vie_max)
	_mettre_a_jour_barre()
	if vie > avant:
		ChiffreDegats.afficher_texte(self, "+%d PV" % roundi(vie - avant), PouvoirsBuddy.COULEUR_SOIN)


# Ses dégâts : ceux de son niveau, × ses statuts (le Fouet de l'Osa : +10 %), × une part du
# bonus de dégâts du joueur (joueur à +40 % -> Buddy +4 %, +10 % une fois évolué).
func facteur_degats() -> float:
	var facteur := AmeliorationBuddy.selon_niveau(reglages.degats_par_niveau, niveau, 1.0)
	facteur *= 1.0 + _part_du_joueur() * (joueur.facteur_degats - 1.0)
	return facteur * statuts.produit(&"facteur_degats_infliges") * reglages.force(joueur)


# Au niveau neutre 14 (une seule fois) : il propose d'évoluer. Les cartes proposées : celles de
# la carte neutre la plus prise (voir _evolutions_a_proposer). Le HUD les montre dès que
# possible (après les autres choix en attente).
func _verifier_evolution(delta: float) -> void:
	if evolution != null or evolution_proposee:
		return
	temps_avant_evolution -= delta
	if temps_avant_evolution > 0.0:
		return
	temps_avant_evolution = INTERVALLE_NIVEAU
	if reglages.evolutions.is_empty() or joueur.est_mort:
		return
	if Bonus.niveau_neutre(joueur) < reglages.niveau_evolution:
		return
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if hud == null:
		return
	evolution_proposee = true
	hud.offrir_cartes(
		_evolutions_a_proposer(), "Buddy peut évoluer !",
		"Choisis son évolution (d'après ta carte neutre préférée)"
	)


# Les évolutions de la carte neutre que le joueur a prise le plus souvent (Puissance,
# Vigueur, Agilité, Concentration) : toutes celles à égalité ; s'il n'en a pris aucune, les 4.
func _evolutions_a_proposer() -> Array[Bonus]:
	var meilleures: Array[Bonus] = []
	var record := 0
	for carte in reglages.evolutions:
		if carte == null:
			continue
		var prises := 0
		for prise in joueur.bonus_obtenus:
			if prise == carte.carte_neutre:
				prises += 1
		if prises > record:
			record = prises
			meilleures.clear()
		if prises == record:
			meilleures.append(carte)
	return meilleures


# Pendant un pouvoir (le tournoiement) : il avance doucement vers son ennemi. À la fin du
# pouvoir, il reprend la poursuite (après une petite pause, comme après un combo).
func _avancer_pendant_le_pouvoir(delta: float) -> Vector3:
	if pouvoirs == null or not pouvoirs.tournoyer(delta):
		pivot.rotation.y = 0.0
		visuel_arc.cacher()
		numero_coup = 0
		pause_restante = PAUSE_APRES_COMBO
		_changer_etat(Etat.POURSUITE)
		return Vector3.ZERO
	if not _cible_valable(cible):
		cible = _chercher_cible()
	if cible == null:
		return Vector3.ZERO
	var vers_cible := cible.global_position - global_position
	vers_cible.y = 0.0
	if vers_cible.length() <= DISTANCE_CONTACT:
		return Vector3.ZERO
	var vitesse := VITESSE * PART_VITESSE_POUVOIR * _facteur_vitesse()
	return _direction_vers(cible.global_position, delta) * vitesse


# Le rythme de ses coups (1 = normal ; la Fureur et le Fouet de l'Osa l'accélèrent).
# Sa vitesse d'attaque : ses statuts (la Fureur...), × une part du bonus Cadence du joueur.
func _rythme() -> float:
	var du_joueur := (1.0 + _part_du_joueur() * joueur.bonus_vitesse_combo) * reglages.renfort(joueur)
	return statuts.facteur_vitesse_attaque() * du_joueur


func _attaque_en_cours() -> bool:
	return etat == Etat.PREPARATION or etat == Etat.ACTIVE or etat == Etat.RECUPERATION


# Les coups de son combo qu'il a : un par niveau, et au moins 2 une fois évolué.
func _coups_debloques() -> int:
	if evolution != null:
		return maxi(niveau, evolution.coups_minimum)
	return niveau


func _titre() -> String:
	return evolution.titre_buddy if evolution != null else "Buddy"


# Sa fiche de modèle : la grenouille de la tenue Ninja (TenueBuddy), sinon celle de son
# évolution, sinon le petit chevalier blanc et or.
func _fiche_modele() -> DescriptionModele:
	var de_la_tenue := TenueBuddy.fiche(self)
	if de_la_tenue != null:
		return de_la_tenue
	if evolution != null and evolution.modele != null:
		return evolution.modele
	return reglages.modele


func _creer_le_modele() -> void:
	modele_anime = ModeleAnime.creer(pivot, _fiche_modele())
	if modele_anime != null:
		modele_anime.montrer_objets("epee")


# --- Dessin --------------------------------------------------------------------------------

# Il apparaît (en arrivant, en revenant, en rejoignant le joueur) : un cercle doré au sol.
func _apparaitre() -> void:
	var cercle := CercleApparition.creer(COULEUR, 0.6)
	add_child(cercle)
	if modele_anime != null:
		modele_anime.apparaitre(0.6)


func _mettre_a_jour_visuel(delta: float) -> void:
	if modele_anime != null:
		modele_anime.mettre_a_jour(delta, Vector2(velocity.x, velocity.z).length())
		var voile := Color(1.0, 1.0, 1.0, 0.6) if temps_flash > 0.0 else Color.TRANSPARENT
		modele_anime.voiler(voile)
	if etat == Etat.ACTIVE:
		visuel_arc.montrer(attaque_en_cours, 0.45)
	elif etat != Etat.POUVOIR:
		visuel_arc.cacher()


func _mettre_a_jour_barre() -> void:
	var part := clampf(vie / maxf(vie_max, 1.0), 0.0, 1.0)
	forme_barre.size.x = LARGEUR_BARRE * part
	# La barre se vide vers la gauche : son centre glisse à gauche.
	forme_barre.center_offset.x = -LARGEUR_BARRE * (1.0 - part) / 2.0


# Fabrique Buddy : sa forme de collision, son modèle, sa zone au sol, son nom et sa barre.
func _construire() -> void:
	var forme := CapsuleShape3D.new()
	forme.radius = 0.3
	forme.height = 1.0
	collision = CollisionShape3D.new()
	collision.shape = forme
	collision.position.y = 0.5
	add_child(collision)
	pivot = Node3D.new()
	add_child(pivot)
	_creer_le_modele()
	if modele_anime == null:
		# Pas de modèle (fichier absent) : une petite capsule dorée.
		var corps := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.3
		capsule.height = 1.0
		var materiau := StandardMaterial3D.new()
		materiau.albedo_color = COULEUR
		capsule.material = materiau
		corps.mesh = capsule
		corps.position.y = 0.5
		pivot.add_child(corps)
	visuel_arc = VisuelArc.new()
	visuel_arc.position.y = 0.05
	add_child(visuel_arc)
	_construire_barre()
	# Ses statuts (la Fureur, le Fouet de l'Osa), écrits au-dessus de sa barre de vie.
	statuts = Statuts.new()
	statuts.name = "Statuts"
	statuts.hauteur_textes = HAUTEUR_BARRE + 0.55
	add_child(statuts)
	add_to_group(GROUPE)


func _construire_barre() -> void:
	barre = Node3D.new()
	barre.position.y = HAUTEUR_BARRE
	add_child(barre)
	var fond := MeshInstance3D.new()
	var forme_fond := QuadMesh.new()
	forme_fond.size = Vector2(LARGEUR_BARRE + 0.06, 0.13)
	fond.mesh = forme_fond
	fond.material_override = _materiau_barre(Color(0.08, 0.06, 0.04, 0.85), 0)
	barre.add_child(fond)
	var remplie := MeshInstance3D.new()
	forme_barre = QuadMesh.new()
	forme_barre.size = Vector2(LARGEUR_BARRE, 0.08)
	remplie.mesh = forme_barre
	remplie.material_override = _materiau_barre(COULEUR, 1)
	barre.add_child(remplie)
	etiquette = Label3D.new()
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiquette.no_depth_test = true
	etiquette.font_size = 28
	etiquette.outline_size = 8
	etiquette.pixel_size = 0.01
	etiquette.modulate = COULEUR
	etiquette.position.y = HAUTEUR_BARRE + 0.22
	add_child(etiquette)


# Un matériau de barre : toujours face à la caméra, sans lumière, dessiné par-dessus le décor
# (« priorite » : la partie pleine par-dessus le fond).
static func _materiau_barre(couleur: Color, priorite: int) -> StandardMaterial3D:
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	materiau.no_depth_test = true
	materiau.render_priority = priorite
	materiau.albedo_color = couleur
	return materiau
