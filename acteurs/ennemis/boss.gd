# boss.gd
# Le mini-boss de fin de partie. Il « hérite » de l'ennemi de base
# (extends Ennemi) : il poursuit, prépare, frappe, porte des statuts... comme lui.
# Ce qui change, c'est qu'il a plusieurs attaques et qu'il choisit selon la distance :
# - proche : un balayage circulaire tout autour de lui ;
# - loin : une charge en ligne droite (avec un temps de recharge entre deux charges).
# À la moitié de sa vie, il S'ÉNERVE (sa seconde phase) : il change de couleur, va et
# frappe plus vite, et gagne des attaques (selon les réglages de sa scène) :
# - l'onde de choc : un anneau qui s'élargit autour de lui (à éviter) ;
# - l'invocation : il fait apparaître des créatures du bestiaire ;
# - la course du loup (le loup-garou du Glacier) : il court en cercle autour de l'arène,
#   puis bondit en ligne droite à travers elle, jusqu'au côté opposé (gros dégâts sur la ligne) ;
#   1 à 3 fois d'affilée (étape 248, « Courses Min / Max »).
# Le tourbillon (le Boss des Ruines, dès le début du combat) : il tourne sur lui-même, hache
# tendue, en avançant vers sa cible (toute la zone autour de lui frappe plusieurs fois), puis
# il a le TOURNIS : il titube sur place et prend plus de dégâts (le moment de le punir).
# Le reste de sa différence est dans sa scène (boss.tscn) : plus grand, beaucoup
# de points de vie, pas interrompu par les coups, et 4 fois plus de cumuls
# nécessaires pour l'étourdir (réglage « Multiplicateur Cumuls » de ses Statuts).
class_name Boss
extends Ennemi

# La course du loup : il bondit dès que le joueur est à moins de 1 m du bord de sa ligne.
const MARGE_LIGNE_RUEE: float = 1.0

## Attaque utilisée quand le joueur est proche.
@export var attaque_balayage: Attaque
## Attaque utilisée quand le joueur est loin.
@export var attaque_charge: Attaque
## En dessous de cette distance, il balaie.
@export var distance_balayage: float = 3.0
## Au-dessus de cette distance, il peut charger.
@export var distance_charge_min: float = 5.0
## Temps (s) minimum entre deux charges.
@export var recharge_charge: float = 4.0

@export_group("Colère (à la moitié de sa vie)")
## Son nom dans l'annonce « ... s'énerve ! ».
@export var nom_annonce: String = "Le mini-boss"
## Part de sa vie en dessous de laquelle il s'énerve (0,5 = la moitié ; 0 = jamais).
@export_range(0.0, 1.0) var seuil_colere: float = 0.5
## Une fois énervé, il se déplace et attaque ce nombre de fois plus vite (1,25 = 25 % plus vite).
@export var acceleration_colere: float = 1.25
## Sa couleur une fois énervé.
@export var couleur_colere: Color = Color(0.9, 0.12, 0.08)
## Une lueur une fois énervé (ex. des reflets rouges). Son alpha règle sa force (0 = aucune lueur).
@export var lueur_colere: Color = Color(0, 0, 0, 0)
## L'onde de choc (une Attaque qui pose la scène onde_de_choc.tscn).
@export var attaque_onde: Attaque
## Il lance l'onde quand le joueur est à moins de cette distance.
@export var distance_onde: float = 7.0
@export var recharge_onde: float = 7.0
## L'invocation (une Attaque sans dégâts : sa préparation montre un cercle au sol).
@export var attaque_invocation: Attaque
## Les créatures qu'il peut invoquer (tirées au hasard).
@export var creatures: Array[PackedScene] = []
@export var nombre_invocations: int = 2
## Nombre de créatures invoquées à la fois une fois énervé (0 = comme avant).
@export var nombre_invocations_colere: int = 0
@export var recharge_invocation: float = 12.0
## Si coché : il peut invoquer dès le début du combat (sinon, seulement une fois énervé).
@export var invocation_des_le_debut: bool = false
## Au plus ce nombre de créatures invoquées en même temps.
@export var invocations_max: int = 4
## Le statut qu'il gagne chaque fois qu'une de ses créatures est vaincue ;
## vide = rien. Ex. la Fureur du loup-garou (+15 % de vitesse et d'attaque par cumul).
@export var statut_fureur: Statut
## Le nombre de cumuls de ce statut gagnés par créature vaincue (loup-garou : 2).
@export var cumuls_fureur_par_invocation: int = 1
## La course en cercle (une Attaque sans dégâts ; sa « durée active » = la durée maximale
## de la course). Seulement une fois énervé. Elle s'enchaîne avec la ruée.
@export var attaque_course: Attaque
## Le bond en ligne droite qui suit la course : sa zone (portée, angle) touche tout au long
## de la ligne ; son « avancée » est la longueur du bond (le diamètre du cercle de course).
@export var attaque_ruee: Attaque
## Rayon (m) du cercle de course, autour du centre de la salle.
@export var rayon_course: float = 8.0
## Vitesse de course (m/s).
@export var vitesse_course: float = 11.0
## Il court un temps tiré au hasard entre ces deux durées (s), puis bondit dès que le
## joueur est sur sa ligne (ou à la fin de la « durée active » de la course).
@export var duree_course_min: float = 1.0
@export var duree_course_max: float = 3.0
## Pendant la course, il peut faire demi-tour : un essai toutes les 0,5 à 1,3 s, avec
## cette chance (0,5 = une fois sur deux).
@export_range(0.0, 1.0) var chance_demi_tour: float = 0.5
@export var recharge_course: float = 9.0
## Il enchaîne entre « Courses Min » et « Courses Max » courses (chacune suivie de sa ruée)
## d'affilée, nombre tiré au hasard (étape 248 : 1 à 3). La recharge part de la dernière ruée.
@export var courses_min: int = 1
@export var courses_max: int = 3
## Hauteur du bond (m), pour l'effet visuel.
@export var hauteur_ruee: float = 1.2

@export_group("Tourbillon")
## Le tourbillon ; vide = il ne le fait pas (seul le Boss des Ruines l'a : boss_ruines.tscn).
## Sa « durée active » = la durée de la toupie ; son « avancée » = la distance parcourue
## pendant ce temps (10,5 m en 3 s = 3,5 m/s) ; sa « récupération » = la durée du tournis.
## (Il n'est pas accéléré quand le boss s'énerve : en coop, les téléphones le reconnaissent.)
@export var attaque_tourbillon: Attaque
## Il le lance si sa cible est à moins de cette distance (m).
@export var distance_tourbillon: float = 9.0
## Temps (s) entre deux tourbillons (divisé par l'accélération de la colère une fois énervé).
@export var recharge_tourbillon: float = 12.0
## Une même cible peut être touchée de nouveau toutes les ... secondes (un tour de toupie).
@export var intervalle_tourbillon: float = 0.5
## Vitesse à laquelle il se tourne vers sa cible pendant la toupie (petit = il la suit mal).
@export var rotation_tourbillon: float = 2.5
## Pendant son tournis, les dégâts qu'il reçoit sont multipliés par ce nombre.
@export var facteur_degats_tournis: float = 1.5

var temps_avant_charge: float = 2.0
var en_colere: bool = false
var temps_avant_onde: float = 0.0
var temps_avant_invocation: float = 0.0
var temps_avant_course: float = 0.0
# Le tourbillon : prêt quelques secondes après le début du combat.
var temps_avant_tourbillon: float = 5.0
var temps_avant_frappe_tourbillon: float = 0.0
# (Visuel) l'animation de toupie est relancée à chaque tour ; le tournis déjà annoncé ?
var temps_avant_tour: float = 0.0
var tournis_montre: bool = false
# La course : le centre du cercle, l'angle et la distance au centre en ce moment,
# et le sens (1 ou -1).
var centre_course: Vector3 = Vector3.ZERO
var angle_course: float = 0.0
var rayon_actuel: float = 0.0
var sens_course: float = 1.0
# Le temps de course tiré au hasard, et le temps avant le prochain essai de demi-tour.
var duree_course_tiree: float = 0.0
var temps_avant_demi_tour: float = 0.0
# Les courses qu'il lui reste à enchaîner après celle en cours (voir « Courses Max »).
var courses_restantes: int = 0
# La ruée : d'où il part, et dans quelle direction (vers le centre, puis au-delà).
var depart_ruee: Vector3 = Vector3.ZERO
var direction_ruee: Vector3 = Vector3.FORWARD
# La hauteur normale de son corps (il monte pendant le bond).
var hauteur_corps: float = 0.0
# Boss d'un monde (réglé par la salle du boss) : sa mort termine la salle, tous les autres
# ennemis s'effondrent avec lui.
var fin_de_salle_a_sa_mort: bool = false
# Vrai pendant que la course ou la ruée change l'allure du corps (penché, tassé, étiré).
var corps_anime: bool = false


func _ready() -> void:
	super()
	points_de_vie.points_changes.connect(_quand_points_changent)
	hauteur_corps = corps.position.y
	# Il laisse quelques secondes avant sa première invocation.
	if invocation_des_le_debut:
		temps_avant_invocation = 6.0


func _physics_process(delta: float) -> void:
	# Coop : un miroir ne pense pas (ses attaques, invocations, téléportations... viennent du serveur).
	if miroir:
		super(delta)
		return
	temps_avant_charge = maxf(temps_avant_charge - delta, 0.0)
	temps_avant_onde = maxf(temps_avant_onde - delta, 0.0)
	temps_avant_invocation = maxf(temps_avant_invocation - delta, 0.0)
	temps_avant_course = maxf(temps_avant_course - delta, 0.0)
	temps_avant_tourbillon = maxf(temps_avant_tourbillon - delta, 0.0)
	_guider_le_tourbillon(delta)
	# super() : on exécute ensuite tout le comportement normal de l'ennemi.
	super(delta)
	_mettre_a_jour_course()


# On remplace le choix d'attaque de l'ennemi de base.
func _choisir_attaque(distance: float) -> Attaque:
	if (en_colere or invocation_des_le_debut) and _peut_invoquer():
		temps_avant_invocation = recharge_invocation
		return attaque_invocation
	var de_colere := _attaque_de_colere(distance)
	if de_colere != null:
		return de_colere
	if _peut_tourbillonner(distance):
		temps_avant_tourbillon = recharge_tourbillon
		return attaque_tourbillon
	if attaque_balayage != null and distance <= distance_balayage:
		return attaque_balayage
	if attaque_charge != null and distance >= distance_charge_min and temps_avant_charge <= 0.0:
		temps_avant_charge = recharge_charge
		return attaque_charge
	return null


# Une fois énervé : l'onde de choc si sa cible est assez proche, sinon la course du loup ;
# null = ni l'une ni l'autre pour l'instant.
func _attaque_de_colere(distance: float) -> Attaque:
	if not en_colere:
		return null
	if attaque_onde != null and distance <= distance_onde and temps_avant_onde <= 0.0:
		temps_avant_onde = recharge_onde
		return attaque_onde
	if _peut_courir():
		temps_avant_course = recharge_course
		courses_restantes = randi_range(courses_min, maxi(courses_max, courses_min)) - 1
		_commencer_course()
		return attaque_course
	return null


func _peut_invoquer() -> bool:
	if attaque_invocation == null or creatures.is_empty() or temps_avant_invocation > 0.0:
		return false
	# Les créatures invoquées sont dans le groupe « invocations » : un nœud qui
	# disparaît quitte ses groupes tout seul, le compte est donc toujours juste.
	return get_tree().get_nodes_in_group(&"invocations").size() < invocations_max


# Au moment où l'attaque part : la ruée commence, l'onde est posée, ou les créatures apparaissent.
func _debut_attaque_active() -> void:
	if attaque_en_cours == attaque_course:
		return
	if attaque_en_cours == attaque_ruee:
		# Le bond commence : on note d'où il part (voir _mettre_a_jour_course).
		depart_ruee = global_position
	elif attaque_en_cours == attaque_invocation:
		_invoquer()
	elif attaque_en_cours.scene_projectile != null:
		# Une attaque à distance (ex. les orbes de sang du vampire) : en éventail.
		_tirer_projectiles()
	elif attaque_en_cours.scene_posee != null:
		var objet := attaque_en_cours.scene_posee.instantiate() as Node3D
		# set() : l'onde de choc (comme un projectile) a besoin de son attaque et de son lanceur.
		objet.set("attaque", attaque_en_cours)
		objet.set("source", self)
		objet.set("groupe_cibles", GROUPE_CIBLES)
		get_parent().add_child(objet)
		objet.global_position = global_position


# Le balayage, la charge et la ruée touchent au corps à corps ; l'onde, l'invocation
# et la course, non.
func _toucher_les_cibles() -> void:
	if attaque_en_cours == attaque_invocation or attaque_en_cours == attaque_course:
		return
	if not attaque_en_cours.est_au_corps_a_corps():
		return
	super()


# Lance les projectiles de l'attaque en cours, en éventail (réglages de l'Attaque :
# « Nombre Projectiles », « Ecart Projectiles »).
func _tirer_projectiles() -> void:
	for direction in attaque_en_cours.directions_projectiles(direction_regard()):
		var projectile := attaque_en_cours.scene_projectile.instantiate() as Projectile
		projectile.attaque = attaque_en_cours
		projectile.source = self
		projectile.direction = direction
		projectile.groupe_cibles = GROUPE_CIBLES
		# Dans la salle (pas dans le boss) : il continue sa route même si le boss meurt.
		get_parent().add_child(projectile)
		projectile.global_position = global_position + Vector3(0.0, 1.3, 0.0) + direction * 1.0
		projectile.reset_physics_interpolation()


# Fait apparaître des créatures de chaque côté de lui.
func _invoquer() -> void:
	var cote := global_transform.basis.x.normalized()
	var nombre := nombre_invocations
	if en_colere and nombre_invocations_colere > 0:
		nombre = nombre_invocations_colere
	for i in nombre:
		var scene: PackedScene = creatures.pick_random()
		var creature := scene.instantiate() as Ennemi
		creature.renforcer_vie(multiplicateur_vie_invocations)
		creature.multiplicateur_degats = multiplicateur_degats
		# Les créatures invoquées ne rapportent pas d'Essence (sinon on pourrait en
		# gagner sans fin en faisant durer le combat).
		creature.essence_donnee = 0
		# Ni expérience (étape 65) : faire durer le combat ne fait pas monter de niveau.
		creature.experience_donnee = 0.0
		creature.add_to_group(&"invocations")
		get_parent().add_child(creature)
		# Sa mort le mettra en fureur (s'il a une fureur).
		if statut_fureur != null:
			creature.points_de_vie.mort.connect(_quand_invocation_meurt)
		# Une à droite, une à gauche, puis de nouveau à droite un peu plus loin...
		var sens := 1.0 if i % 2 == 0 else -1.0
		var distance := 2.5 + 1.0 * floorf(i / 2.0)
		creature.global_position = _au_sol_le_plus_proche(global_position + cote * sens * distance)
		creature.reset_physics_interpolation()
	ChiffreDegats.afficher_texte(self, "%s !" % attaque_invocation.nom, attaque_invocation.couleur)


# Vaincu : toutes les créatures qu'il a invoquées s'effondrent avec lui (et, pour un boss de
# monde, tous les ennemis encore là : la salle est terminée).
func _mourir() -> void:
	super()
	var groupe := &"ennemis" if fin_de_salle_a_sa_mort else &"invocations"
	for noeud in get_tree().get_nodes_in_group(groupe):
		var creature := noeud as Ennemi
		if creature != null:
			creature.s_effondrer()


# Une de ses créatures est vaincue : il gagne des cumuls de fureur.
func _quand_invocation_meurt() -> void:
	if etat == Etat.MORT or statut_fureur == null:
		return
	statuts.appliquer(statut_fureur, self, null, cumuls_fureur_par_invocation)
	ChiffreDegats.afficher_texte(self, "%s !" % statut_fureur.nom, statut_fureur.couleur)


# Ses points de vie changent : passe-t-il sous la moitié ?
func _quand_points_changent(actuels: float, maximum: float) -> void:
	if not en_colere and actuels > 0.0 and actuels <= maximum * seuil_colere:
		_s_enerver()


func _s_enerver() -> void:
	en_colere = true
	couleur = couleur_colere
	vitesse *= acceleration_colere
	recharge_charge /= acceleration_colere
	recharge_tourbillon /= acceleration_colere
	# Ses attaques deviennent plus rapides : on travaille sur des copies (les fichiers
	# d'origine ne changent pas, et la prochaine partie le retrouvera calme).
	attaque_balayage = _accelerer(attaque_balayage)
	attaque_charge = _accelerer(attaque_charge)
	attaque_onde = _accelerer(attaque_onde)
	# Une lueur (le loup-garou : des reflets rouges sur son pelage noir).
	if lueur_colere.a > 0.0:
		materiau.emission_enabled = true
		materiau.emission = Color(lueur_colere, 1.0)
		materiau.emission_energy_multiplier = lueur_colere.a
	# Avec un modèle 3D (sa couleur ne se voit pas) : il brille de la couleur de sa colère.
	if modele_anime != null:
		var lueur := Color(lueur_colere, 1.0) if lueur_colere.a > 0.0 else couleur_colere
		modele_anime.faire_briller(lueur, 0.35)
	# Il invoque presque tout de suite, pour montrer qu'il s'est énervé.
	temps_avant_invocation = 1.0
	temps_avant_onde = 3.0
	temps_avant_course = 2.0
	# Le texte « ÉNERVÉ ! » est écrit dans une couleur vive (la lueur, sinon sa couleur).
	var couleur_texte := Color(lueur_colere, 1.0) if lueur_colere.a > 0.0 else couleur_colere
	ChiffreDegats.afficher_texte(self, "ÉNERVÉ !", couleur_texte)
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if hud != null:
		hud.annoncer("%s s'énerve !" % nom_annonce)


# Une copie de l'attaque, avec des durées plus courtes. La distance d'une charge
# reste la même : elle est simplement parcourue plus vite.
func _accelerer(attaque_origine: Attaque) -> Attaque:
	if attaque_origine == null:
		return null
	var copie := attaque_origine.copier()
	copie.duree_preparation /= acceleration_colere
	copie.duree_active /= acceleration_colere
	copie.duree_recuperation /= acceleration_colere
	return copie


# --- La course du loup (seconde phase du loup-garou) ----------------------------


func _peut_courir() -> bool:
	return (
		en_colere and attaque_course != null and attaque_ruee != null and cible != null
		and temps_avant_course <= 0.0
	)


# La course commence là où il est : il rejoint le cercle tout en tournant autour du centre.
func _commencer_course() -> void:
	# Le centre de la salle (là où se trouve le nœud qui le contient, au sol).
	var salle := get_parent() as Node3D
	var centre := salle.global_position if salle != null else Vector3.ZERO
	centre_course = Vector3(centre.x, global_position.y, centre.z)
	var depuis_centre := global_position - centre_course
	angle_course = atan2(depuis_centre.z, depuis_centre.x)
	rayon_actuel = Vector2(depuis_centre.x, depuis_centre.z).length()
	# Il part au hasard dans un sens ou dans l'autre, et court un temps tiré au hasard.
	sens_course = 1.0 if randf() < 0.5 else -1.0
	duree_course_tiree = randf_range(duree_course_min, duree_course_max)
	temps_avant_demi_tour = randf_range(0.5, 1.3)


# À chaque pas : il court en cercle, puis, pendant la ruée, il vole en arc sur la ligne.
func _mettre_a_jour_course() -> void:
	if attaque_en_cours == attaque_course and attaque_course != null and etat == Etat.ACTIVE:
		_courir_en_cercle()
	elif attaque_en_cours == attaque_ruee and attaque_ruee != null:
		if etat == Etat.PREPARATION:
			_regarder_vers(direction_ruee)
		elif etat == Etat.ACTIVE:
			# t va de 0 (départ) à 1 (arrivée) ; sin(PI * t) monte puis redescend.
			var t := clampf(temps_dans_etat / maxf(attaque_ruee.duree_active, 0.01), 0.0, 1.0)
			var arrivee := depart_ruee + direction_ruee * attaque_ruee.avancee
			var au_sol := depart_ruee.lerp(arrivee, t)
			global_position = Vector3(au_sol.x, global_position.y, au_sol.z)
			corps.position.y = hauteur_corps + sin(PI * t) * hauteur_ruee
	_animer_corps()


# L'allure du loup pendant la course et la ruée (des formes simples : il penche, se tasse,
# s'étire). La capsule du corps tourne autour de son axe X : un angle négatif la penche
# vers l'avant (vers là où il regarde).
func _animer_corps() -> void:
	var dans_la_course := attaque_en_cours == attaque_course and attaque_course != null \
		and etat == Etat.ACTIVE
	var dans_la_ruee := attaque_en_cours == attaque_ruee and attaque_ruee != null \
		and (etat == Etat.PREPARATION or etat == Etat.ACTIVE)
	if not dans_la_course and not dans_la_ruee:
		return
	corps_anime = true
	var penche := -0.35
	var forme := Vector3.ONE
	if dans_la_course:
		# Il court penché en avant, par petits bonds (un galop).
		corps.position.y = hauteur_corps + absf(sin(temps_dans_etat * 14.0)) * 0.25
	elif etat == Etat.PREPARATION:
		# Il se ramasse : de plus en plus tassé et penché, prêt à bondir.
		var t := clampf(temps_dans_etat / maxf(attaque_ruee.duree_preparation, 0.01), 0.0, 1.0)
		corps.position.y = hauteur_corps
		penche = -0.35 - 0.25 * t
		forme = Vector3(1.0 + 0.2 * t, 1.0 - 0.3 * t, 1.0 + 0.2 * t)
	else:
		# Pendant le bond : étiré, presque à l'horizontale, comme un loup qui saute.
		penche = -1.1
		forme = Vector3(0.85, 1.2, 0.85)
	corps.rotation.x = penche
	corps.scale = echelle_corps * forme


# Fin de la course ou de la ruée : il se redresse. En retombant d'une ruée, il s'écrase
# un peu puis reprend sa forme (un petit Tween).
func _redresser_corps(apres_ruee: bool) -> void:
	if not corps_anime:
		return
	corps_anime = false
	corps.rotation.x = 0.0
	corps.position.y = hauteur_corps
	corps.scale = echelle_corps
	if apres_ruee:
		corps.scale = echelle_corps * Vector3(1.25, 0.7, 1.25)
		create_tween().tween_property(corps, "scale", echelle_corps, 0.25)


func _courir_en_cercle() -> void:
	var delta := get_physics_process_delta_time()
	# De temps en temps, il fait demi-tour (au hasard) : on ne sait pas d'où il va bondir.
	temps_avant_demi_tour -= delta
	if temps_avant_demi_tour <= 0.0:
		temps_avant_demi_tour = randf_range(0.5, 1.3)
		if randf() < chance_demi_tour:
			sens_course = -sens_course
	# Il rejoint peu à peu le cercle, et avance le long du cercle.
	# Ses statuts changent aussi la vitesse de sa course (la Fureur l'accélère, le givre le ralentit).
	var vitesse := vitesse_course * statuts.produit(&"facteur_vitesse")
	rayon_actuel = move_toward(rayon_actuel, rayon_course, vitesse * delta)
	angle_course += sens_course * vitesse / maxf(rayon_actuel, 1.0) * delta
	var voulu := centre_course + Vector3(cos(angle_course), 0.0, sin(angle_course)) * rayon_actuel
	var pas := voulu - global_position
	pas.y = 0.0
	if pas.length() > 0.01:
		_regarder_vers(pas)
	# On le place directement : il court par-dessus tout (comme un loup qui bondit).
	global_position = Vector3(voulu.x, global_position.y, voulu.z)
	# Assez couru, et le joueur est sur la ligne : il s'arrête et prépare sa ruée.
	# (_changer_etat enchaîne la ruée au lieu de la récupération.)
	var sur_le_cercle := absf(rayon_actuel - rayon_course) < 0.5
	if temps_dans_etat >= duree_course_tiree and sur_le_cercle and _joueur_sur_la_ligne():
		_changer_etat(Etat.RECUPERATION)


# Le joueur est-il sur la ligne que la ruée va parcourir (du boss, à travers le centre) ?
func _joueur_sur_la_ligne() -> bool:
	if cible == null or attaque_ruee == null:
		return false
	var vers_centre := centre_course - global_position
	vers_centre.y = 0.0
	if vers_centre.length() < 0.1:
		return false
	var debut := Vector2(global_position.x, global_position.z)
	var fin := debut + Vector2(vers_centre.x, vers_centre.z).normalized() * attaque_ruee.avancee
	var joueur := Vector2(cible.global_position.x, cible.global_position.z)
	# Le point de la ligne le plus proche du joueur (projection, limitée au segment).
	var ligne := fin - debut
	var t := clampf((joueur - debut).dot(ligne) / maxf(ligne.length_squared(), 0.001), 0.0, 1.0)
	var plus_proche := debut + ligne * t
	return joueur.distance_to(plus_proche) <= _demi_largeur_ruee() + MARGE_LIGNE_RUEE


# La moitié de la largeur de la ligne touchée par la ruée.
func _demi_largeur_ruee() -> float:
	return attaque_ruee.portee * sin(deg_to_rad(minf(attaque_ruee.angle, 180.0)) / 2.0)


# La course finie (temps écoulé, ou joueur sur la ligne) : il se tourne vers le centre
# et prépare sa ruée (la ligne s'affiche au sol pendant la préparation).
func _commencer_ruee() -> void:
	attaque_en_cours = attaque_ruee
	var vers_centre := centre_course - global_position
	vers_centre.y = 0.0
	direction_ruee = vers_centre.normalized() if vers_centre.length() > 0.1 else direction_regard()
	_regarder_vers(direction_ruee)


func _regarder_vers(direction: Vector3) -> void:
	rotation.y = atan2(-direction.x, -direction.z)


# Pendant la course et la ruée, il ne se tourne pas vers le joueur : il suit sa trajectoire.
func _tourner_vers_cible(delta: float) -> void:
	var trajectoire := attaque_en_cours != null and (
		attaque_en_cours == attaque_course or attaque_en_cours == attaque_ruee
	)
	if trajectoire and (etat == Etat.PREPARATION or etat == Etat.ACTIVE):
		return
	super(delta)


func _changer_etat(nouvel_etat: Etat) -> void:
	# Fin de la course : au lieu de récupérer, il enchaîne la ruée.
	var fin_course := etat == Etat.ACTIVE and attaque_course != null \
		and attaque_en_cours == attaque_course and nouvel_etat == Etat.RECUPERATION
	if fin_course:
		_commencer_ruee()
		super(Etat.PREPARATION)
		return
	# Fin de la ruée (ou ruée coupée : étourdi, vaincu) : il retombe au sol.
	var fin_ruee := etat == Etat.ACTIVE and attaque_ruee != null \
		and attaque_en_cours == attaque_ruee and nouvel_etat != Etat.ACTIVE
	# Une ruée finie normalement : il repart courir s'il lui reste des courses (étape 248).
	if fin_ruee and nouvel_etat == Etat.RECUPERATION:
		if courses_restantes > 0 and cible != null:
			courses_restantes -= 1
			_redresser_corps(true)
			attaque_en_cours = attaque_course
			_commencer_course()
			super(Etat.PREPARATION)
			return
		# La série est finie : la recharge de la course part de maintenant.
		temps_avant_course = recharge_course
	if fin_ruee and nouvel_etat != Etat.RECUPERATION:
		courses_restantes = 0
	super(nouvel_etat)
	if fin_ruee:
		_redresser_corps(true)
	elif nouvel_etat != Etat.PREPARATION and nouvel_etat != Etat.ACTIVE:
		_redresser_corps(false)


# Pendant la course, pas de zone d'attaque au sol (elle ne touche pas).
func _mettre_a_jour_visuel() -> void:
	super()
	if attaque_en_cours == attaque_course and attaque_course != null:
		if etat == Etat.PREPARATION or etat == Etat.ACTIVE:
			visuel_arc.cacher()
	_montrer_le_tourbillon()


# --- Le tourbillon (le Boss des Ruines) -------------------------------------------


# Le tourbillon est-il prêt, et sa cible assez proche ?
func _peut_tourbillonner(distance: float) -> bool:
	return attaque_tourbillon != null and distance <= distance_tourbillon \
		and temps_avant_tourbillon <= 0.0


# En pleine toupie ?
func _en_tourbillon() -> bool:
	return attaque_tourbillon != null and attaque_en_cours == attaque_tourbillon \
		and etat == Etat.ACTIVE


# Il a le tournis (la récupération qui suit le tourbillon) : immobile et plus fragile.
func _a_le_tournis() -> bool:
	return attaque_tourbillon != null and attaque_en_cours == attaque_tourbillon \
		and etat == Etat.RECUPERATION


# Pendant la toupie, il avance tout droit devant lui (la phase active de l'ennemi de base) :
# ici, il se tourne peu à peu vers sa cible, et sa zone peut toucher de nouveau à chaque tour.
func _guider_le_tourbillon(delta: float) -> void:
	if not _en_tourbillon():
		temps_avant_frappe_tourbillon = intervalle_tourbillon
		return
	if cible != null:
		var vers := direction_vers(cible.global_position, delta)
		if vers.length() > 0.01:
			var angle := atan2(-vers.x, -vers.z)
			var poids := clampf(rotation_tourbillon * delta, 0.0, 1.0)
			rotation.y = lerp_angle(rotation.y, angle, poids)
	temps_avant_frappe_tourbillon -= delta
	if temps_avant_frappe_tourbillon <= 0.0:
		temps_avant_frappe_tourbillon = intervalle_tourbillon
		# Les cibles déjà touchées peuvent l'être de nouveau (voir _toucher_les_cibles).
		cibles_touchees.clear()


# Ce qui se voit (aussi sur les téléphones en coop, où le boss est un miroir) : la toupie
# relancée à chaque tour, puis le tournis (texte « Tournis ! », il titube d'un côté à l'autre).
func _montrer_le_tourbillon() -> void:
	if attaque_tourbillon == null:
		return
	if _en_tourbillon() and modele_anime != null:
		temps_avant_tour -= get_physics_process_delta_time()
		if temps_avant_tour <= 0.0:
			temps_avant_tour = intervalle_tourbillon
			modele_anime.jouer_action(modele.anim_tournoiement, intervalle_tourbillon)
	else:
		temps_avant_tour = 0.0
	var tournis := _a_le_tournis()
	if tournis and not tournis_montre:
		ChiffreDegats.afficher_texte(self, "Tournis !", Color(1.0, 0.85, 0.3))
		if modele_anime != null:
			modele_anime.jouer_action(modele.anim_touche, attaque_tourbillon.duree_recuperation)
	tournis_montre = tournis
	# Il titube : il penche d'un côté, puis de l'autre (0 = droit).
	var penche := sin(temps_dans_etat * 9.0) * 0.18 if tournis else 0.0
	if modele_anime != null:
		modele_anime.rotation.z = penche
	elif not corps_anime:
		corps.rotation.z = penche


# Pendant son tournis, il prend plus de dégâts (en coop, le miroir le sait aussi : son état et
# son attaque viennent du serveur).
func _multiplicateur_degats_recus(coup: Coup) -> float:
	var facteur := super(coup)
	return facteur * facteur_degats_tournis if _a_le_tournis() else facteur
