# serpent_braises.gd
# Le Serpent des braises, second boss du Volcan (étape 254) : un long serpent de roche et de
# lave. Sa TÊTE est le boss ; son CORPS est une file d'anneaux (AnneauSerpent, menés par un
# CorpsSerpent) qui suivent sa trace.
# - La tête est son point faible : les coups y font « facteur_degats_tete » fois plus de dégâts.
#   Les coups sur le corps sont transmis à la tête, mais moins forts (« facteur_degats_corps »).
# - Le corps BRÛLE au contact : on peut le traverser, mais en roulant.
# Ses attaques :
# 1. PLONGEON : il plonge dans la lave (une mare se forme), nage sous le sol, puis la lave
#    BOUILLONNE sous le héros... et il jaillit (une nouvelle mare reste là).
# 2. ANNEAU DE FEU : il s'enroule autour du héros ; le cercle se remplit de feu pendant qu'il
#    en fait le tour, puis tout l'intérieur s'embrase. Il faut sortir avant (ou rouler par-dessus
#    son corps).
# 3. CRACHATS DE MAGMA : des boules de lave qui retombent en mares (MareSerpent).
# 4. MORSURE (de près) : l'attaque « balayage » du boss.
# À la moitié de sa vie, il s'énerve et SE DIVISE : la moitié arrière de son corps devient un
# second serpent, le Serpenteau (SerpenteauBraises), qui chasse le héros de son côté.
# Synergies : l'EAU durcit la lave (une mare touchée par un coup d'eau devient de l'obsidienne ;
# Mouillé, il durcit les mares autour de lui) : s'il veut jaillir d'une mare durcie, il s'y
# COGNE (sonné) ; la FOUDRE court le long de tous ses anneaux (des dégâts par anneau).
# Coop : « il plonge » et « il s'enroule » partent avec l'état des ennemis (etat_special) ;
# chaque anneau est un ennemi comme un autre pour les téléphones.
class_name SerpentBraises
extends Boss

const COULEUR_LAVE := Color(1.0, 0.45, 0.08)
# Quand il plonge, sa tête descend de cette profondeur (m) sous le sol, à cette vitesse (part
# de la plongée par seconde).
const PROFONDEUR: float = 2.2
const VITESSE_ENFONCEMENT: float = 4.0
# Le plongeon, en part de sa « durée active » : il est sous le sol à PART_ENFONCEMENT, et il
# jaillit à PART_SORTIE.
const PART_ENFONCEMENT: float = 0.15
const PART_SORTIE: float = 0.7
# L'anneau de feu reste à cette distance (m) des bords du sol.
const MARGE_SOL: float = 1.2
# Synergies : au plus une fois par ... millisecondes ; l'eau durcit les mares dans ce rayon (m).
const ATTENTE_SYNERGIE_MS: int = 1000
const RAYON_DURCISSEMENT: float = 5.0
# Les bits de etat_special().
const BIT_PLONGE: int = 0
const BIT_ANNEAU: int = 1

@export_group("Corps")
@export var scene_anneau: PackedScene
@export var nombre_anneaux: int = 10
## Distance (m) entre deux anneaux.
@export var ecart_anneaux: float = 1.0
## La brûlure du corps (un anneau qui touche le héros).
@export var attaque_contact: Attaque
## Les coups sur la tête sont multipliés par ce nombre ; ceux sur le corps, par l'autre.
@export var facteur_degats_tete: float = 2.0
@export var facteur_degats_corps: float = 0.5

@export_group("Synergies")
## Le feu de ses mares (des Brûlures).
@export var element_feu: Element
@export var element_eau: Element
@export var element_foudre: Element
@export var statut_sonnee: Statut
@export var duree_sonnee: float = 2.5
## Un coup de foudre lui fait ces dégâts en plus, par anneau parcouru.
@export var degats_foudre_par_anneau: float = 6.0

@export_group("Plongeon")
## Sa « durée active » : la plongée, la nage, puis le jaillissement (voir PART_SORTIE).
@export var attaque_plongeon: Attaque
@export var rayon_plongeon: float = 2.2
## Temps (s) pendant lequel une mare de lave reste au sol.
@export var duree_mares: float = 12.0
@export var recharge_plongeon: float = 12.0

@export_group("Anneau de feu")
## Le contact de sa tête pendant qu'il tourne (une fois par anneau).
@export var attaque_anneau: Attaque
## L'embrasement de tout l'intérieur du cercle, quand il se referme.
@export var attaque_cercle: Attaque
@export var rayon_anneau: float = 3.6
## Temps (s) pour faire le tour du héros (le temps pour sortir du cercle).
@export var duree_tour: float = 2.2
## Vitesse (m/s) pour rejoindre le cercle.
@export var vitesse_approche: float = 12.0
## Il s'enroule si sa cible est à moins de cette distance (m).
@export var distance_anneau: float = 10.0
@export var recharge_anneau: float = 16.0

@export_group("Crachats")
@export var attaque_crachat: Attaque
@export var nombre_crachats: int = 3
@export var crachats_en_plus_colere: int = 2
@export var rayon_crachat: float = 1.5
## Durée (s) du vol d'une boule de magma.
@export var duree_vol_crachat: float = 1.1
## Il crache si sa cible est à plus de cette distance (m).
@export var distance_crachat: float = 3.0
@export var recharge_crachat: float = 7.0

@export_group("Division")
@export var scene_serpenteau: PackedScene
## La vie du Serpenteau, en part de la vie maximale du boss.
@export var part_vie_serpenteau: float = 0.18

var corps_serpent: CorpsSerpent = null
var temps_avant_plongeon: float = 5.0
var temps_avant_anneau: float = 9.0
var temps_avant_crachat: float = 2.5
var derniere_foudre_ms: int = -100000
var dernier_durcissement_ms: int = -100000
# Le plongeon : sous la lave (voulu), la part de la plongée faite (0 à 1, animée), où il va
# ressortir, et la mare qui l'annonce.
var plonge: bool = false
var enfoncement: float = 0.0
var sortie: Vector3 = Vector3.ZERO
var sortie_faite: bool = false
var eruption: MareSerpent = null
# L'anneau de feu : le centre, l'angle où il est, l'angle déjà parcouru, le sens.
var en_anneau: bool = false
var sur_le_cercle: bool = false
var centre_anneau: Vector3 = Vector3.ZERO
var angle_anneau: float = 0.0
var angle_parcouru: float = 0.0
var sens_anneau: float = 1.0
# Les héros passent-ils à travers sa tête en ce moment ? (plongeon, anneau)
var heros_traversent: bool = false
# Un coup sur le corps en cours (voir _multiplicateur_degats_recus), et les derniers coups.
var coup_par_le_corps: bool = false
var derniers_coups: Dictionary = {}
var divise: bool = false


func _ready() -> void:
	super()
	statuts.statut_applique.connect(_quand_statut_applique)
	# Le corps n'existe que là où le serpent pense (seul, ou sur le serveur en coop).
	if not miroir:
		_creer_le_corps.call_deferred()


func _creer_le_corps() -> void:
	if etat == Etat.MORT or not is_inside_tree() or scene_anneau == null:
		return
	corps_serpent = CorpsSerpent.new()
	corps_serpent.creer(self, scene_anneau, nombre_anneaux, ecart_anneaux, 1.0, 0.5, false)


# (Les anneaux reconnaissent ainsi leur tête : le grand serpent, pas le Serpenteau.)
func est_petit() -> bool:
	return false


func _physics_process(delta: float) -> void:
	if miroir or etat == Etat.MORT:
		super(delta)
		return
	temps_avant_plongeon = maxf(temps_avant_plongeon - delta, 0.0)
	temps_avant_anneau = maxf(temps_avant_anneau - delta, 0.0)
	temps_avant_crachat = maxf(temps_avant_crachat - delta, 0.0)
	if plonge:
		_nager()
	if en_anneau:
		_s_enrouler(delta)
	super(delta)
	if corps_serpent != null and etat != Etat.MORT:
		var tete := global_position - Vector3.UP * (PROFONDEUR * enfoncement)
		corps_serpent.suivre(tete)
		corps_serpent.bruler_au_contact(attaque_contact, delta)


func _choisir_attaque(distance: float) -> Attaque:
	if attaque_plongeon != null and temps_avant_plongeon <= 0.0:
		temps_avant_plongeon = recharge_plongeon
		return attaque_plongeon
	if attaque_anneau != null and temps_avant_anneau <= 0.0 and distance <= distance_anneau:
		temps_avant_anneau = recharge_anneau
		return attaque_anneau
	if attaque_crachat != null and temps_avant_crachat <= 0.0 and distance >= distance_crachat:
		temps_avant_crachat = recharge_crachat
		return attaque_crachat
	if attaque_balayage != null and distance <= distance_balayage:
		return attaque_balayage
	return null


func _debut_attaque_active() -> void:
	if attaque_en_cours == attaque_plongeon and attaque_plongeon != null:
		_plonger()
	elif attaque_en_cours == attaque_anneau and attaque_anneau != null:
		_commencer_l_anneau()
	elif attaque_en_cours == attaque_crachat and attaque_crachat != null:
		_cracher()
	else:
		super()


# Le plongeon et les crachats touchent ailleurs (par leurs mares) ; l'anneau, par sa tête.
func _toucher_les_cibles() -> void:
	if _touche_ailleurs(attaque_en_cours):
		return
	super()


func _touche_ailleurs(attaque_testee: Attaque) -> bool:
	return attaque_testee != null and attaque_testee in [attaque_plongeon, attaque_crachat]


# Pendant le plongeon et l'anneau, il suit son propre chemin (il ne se tourne pas vers le héros).
func _tourner_vers_cible(delta: float) -> void:
	if plonge or en_anneau:
		return
	super(delta)


# Quitter le plongeon ou l'anneau (fini, sonné, vaincu) : il ressort là où il est.
func _changer_etat(nouvel_etat: Etat) -> void:
	if etat == Etat.ACTIVE and nouvel_etat != Etat.ACTIVE:
		if plonge and not sortie_faite and is_instance_valid(eruption) and not eruption.a_frappe:
			eruption.queue_free()
		plonge = false
		en_anneau = false
		_laisser_passer_les_heros(false)
	super(nouvel_etat)


# Sa tête s'enfonce sous la lave (plongeon) ou en ressort ; elle se dresse pour cracher et
# pique du nez pour plonger. Pas de zone au sol pour ce qui touche ailleurs ou l'anneau.
func _mettre_a_jour_visuel() -> void:
	super()
	var delta := get_physics_process_delta_time()
	enfoncement = move_toward(enfoncement, 1.0 if plonge else 0.0, VITESSE_ENFONCEMENT * delta)
	corps.position.y = hauteur_corps - PROFONDEUR * enfoncement
	visible = enfoncement < 0.95
	var levee := 0.0
	if etat == Etat.PREPARATION and attaque_en_cours != null:
		var t := clampf(temps_dans_etat / maxf(attaque_en_cours.duree_preparation, 0.01), 0.0, 1.0)
		if attaque_en_cours == attaque_crachat:
			levee = 0.45 * t
		elif attaque_en_cours == attaque_plongeon:
			levee = -0.5 * t
	corps.rotation.x = levee
	var special := _touche_ailleurs(attaque_en_cours) or attaque_en_cours == attaque_anneau
	if special and (etat == Etat.PREPARATION or etat == Etat.ACTIVE):
		visuel_arc.cacher()


# Sous la lave, on ne peut pas le toucher.
func peut_etre_touche() -> bool:
	return super() and enfoncement < 0.5


func recevoir_coup(coup: Coup) -> void:
	if enfoncement >= 0.5 or etat == Etat.MORT:
		return
	if not coup_par_le_corps:
		CorpsSerpent.accepter_coup(derniers_coups, coup, false)
	var foudre := element_foudre != null and coup.elements.has(element_foudre) \
		and coup.source is Joueur
	super(coup)
	if foudre and etat != Etat.MORT:
		_faire_courir_la_foudre()


# Un coup sur un de ses anneaux (AnneauSerpent) : transmis à la tête, moins fort.
func recevoir_coup_du_corps(coup: Coup) -> void:
	if enfoncement >= 0.5 or etat == Etat.MORT:
		return
	if not CorpsSerpent.accepter_coup(derniers_coups, coup, true):
		return
	coup_par_le_corps = true
	recevoir_coup(coup)
	coup_par_le_corps = false


func _multiplicateur_degats_recus(coup: Coup) -> float:
	var facteur := super(coup)
	return facteur * (facteur_degats_corps if coup_par_le_corps else facteur_degats_tete)


func _s_enerver() -> void:
	super()
	attaque_plongeon = _accelerer(attaque_plongeon)
	attaque_anneau = _accelerer(attaque_anneau)
	attaque_crachat = _accelerer(attaque_crachat)
	duree_tour /= acceleration_colere
	recharge_plongeon /= acceleration_colere
	recharge_anneau /= acceleration_colere
	_se_diviser.call_deferred()


func _mourir() -> void:
	plonge = false
	en_anneau = false
	_laisser_passer_les_heros(false)
	super()
	if corps_serpent != null:
		corps_serpent.effondrer()


# --- Coop : le plongeon et l'anneau -------------------------------------------------------

func etat_special() -> int:
	var code := 0
	if plonge:
		code |= 1 << BIT_PLONGE
	if en_anneau:
		code |= 1 << BIT_ANNEAU
	return code


func recevoir_etat_special(code: int) -> void:
	plonge = (code & (1 << BIT_PLONGE)) != 0
	en_anneau = (code & (1 << BIT_ANNEAU)) != 0
	# Le héros de ce téléphone passe à travers sa tête pendant le plongeon et l'anneau.
	_laisser_passer_les_heros(plonge or en_anneau)


# Pendant le plongeon et l'anneau, sa tête ne bute pas contre les héros (elle passe dessous,
# ou les frôle et les brûle).
func _laisser_passer_les_heros(actif: bool) -> void:
	if actif == heros_traversent:
		return
	heros_traversent = actif
	for groupe: StringName in [GROUPE_CIBLES, GROUPE_ALLIES]:
		for noeud in get_tree().get_nodes_in_group(groupe):
			var corps_heros := noeud as PhysicsBody3D
			if corps_heros == null:
				continue
			if actif:
				add_collision_exception_with(corps_heros)
			else:
				remove_collision_exception_with(corps_heros)


# --- Plongeon ------------------------------------------------------------------------------

# Il plonge là où il est (une mare se forme), et la lave bouillonne sous sa cible.
func _plonger() -> void:
	plonge = true
	sortie_faite = false
	_laisser_passer_les_heros(true)
	var duree := maxf(attaque_en_cours.duree_active, 0.1)
	MareSerpent.poser(self, get_parent(), global_position, null, rayon_plongeon * 0.8, 0.2,
		duree_mares)
	var vise := cible.global_position if cible != null else global_position
	sortie = _sur_le_sol(vise)
	eruption = MareSerpent.poser(self, get_parent(), sortie, attaque_plongeon, rayon_plongeon,
		duree * PART_SORTIE, duree_mares, Vector3.INF, true)
	ChiffreDegats.afficher_texte(self, "%s !" % attaque_plongeon.nom, COULEUR_LAVE)


# Sous la lave, il nage jusqu'au point de sortie, puis jaillit.
func _nager() -> void:
	if etat != Etat.ACTIVE or attaque_en_cours != attaque_plongeon or sortie_faite:
		return
	poussee_joueur = Vector3.ZERO
	recul = Vector3.ZERO
	var duree := maxf(attaque_en_cours.duree_active, 0.1)
	var delta := get_physics_process_delta_time()
	if temps_dans_etat >= duree * PART_ENFONCEMENT:
		var reste := maxf(duree * (PART_SORTIE - 0.05) - temps_dans_etat, delta)
		var vers := sortie - global_position
		vers.y = 0.0
		if vers.length() > 0.01:
			global_position += vers * minf(delta / reste, 1.0)
			_regarder_vers(vers.normalized())
	if temps_dans_etat >= duree * PART_SORTIE:
		_jaillir()


func _jaillir() -> void:
	sortie_faite = true
	global_position = Vector3(sortie.x, global_position.y, sortie.z)
	plonge = false
	# Une mare durcie (l'eau) : il s'y cogne la tête.
	if MareSerpent.durcie_sous(get_tree(), sortie):
		_tomber("Il se cogne !")


# Un point au sol, dans la salle (près de « point »).
func _sur_le_sol(point: Vector3) -> Vector3:
	var sol := Salle.limites_du_sol(self, MARGE_SOL)
	if sol.has_area():
		point.x = clampf(point.x, sol.position.x, sol.end.x)
		point.z = clampf(point.z, sol.position.y, sol.end.y)
	return Vector3(point.x, global_position.y, point.z)


# Il tombe : sonné (son attaque est coupée). Sur un miroir en coop, l'étourdissement et le
# statut partent au serveur.
func _tomber(texte: String) -> void:
	_changer_etat(Etat.ETOURDI)
	if statut_sonnee != null:
		statuts.appliquer(statut_sonnee, self, null, 1, maxf(duree_sonnee - statut_sonnee.duree, 0.0))
	ChiffreDegats.afficher_texte(self, texte, COULEUR_LAVE)


# --- Anneau de feu -------------------------------------------------------------------------

# Le cercle est centré sur sa cible (dans la salle) ; il le rejoint, puis en fait le tour.
func _commencer_l_anneau() -> void:
	var vise := cible.global_position if cible != null else global_position
	var sol := Salle.limites_du_sol(self, rayon_anneau + MARGE_SOL)
	if sol.has_area():
		vise.x = clampf(vise.x, sol.position.x, sol.end.x)
		vise.z = clampf(vise.z, sol.position.y, sol.end.y)
	centre_anneau = Vector3(vise.x, global_position.y, vise.z)
	var depuis := global_position - centre_anneau
	depuis.y = 0.0
	angle_anneau = atan2(depuis.z, depuis.x) if depuis.length() > 0.1 else randf() * TAU
	sens_anneau = 1.0 if randf() < 0.5 else -1.0
	angle_parcouru = 0.0
	sur_le_cercle = false
	en_anneau = true
	_laisser_passer_les_heros(true)
	ChiffreDegats.afficher_texte(self, "%s !" % attaque_anneau.nom, COULEUR_LAVE)


func _point_du_cercle(angle: float) -> Vector3:
	return centre_anneau + Vector3(cos(angle), 0.0, sin(angle)) * rayon_anneau


func _s_enrouler(delta: float) -> void:
	if etat != Etat.ACTIVE or attaque_en_cours != attaque_anneau:
		return
	poussee_joueur = Vector3.ZERO
	recul = Vector3.ZERO
	var depart := global_position
	if not sur_le_cercle:
		var but := _point_du_cercle(angle_anneau)
		var vers := but - global_position
		vers.y = 0.0
		var pas := vitesse_approche * delta
		if vers.length() <= pas:
			global_position = Vector3(but.x, global_position.y, but.z)
			sur_le_cercle = true
			_poser_le_cercle()
		else:
			global_position += vers.normalized() * pas
	else:
		var pas_angle := TAU / maxf(duree_tour, 0.2) * delta
		angle_parcouru += pas_angle
		angle_anneau += pas_angle * sens_anneau
		var point := _point_du_cercle(angle_anneau)
		global_position = Vector3(point.x, global_position.y, point.z)
		if angle_parcouru >= TAU:
			_changer_etat(Etat.RECUPERATION)
			return
	var deplacement := global_position - depart
	deplacement.y = 0.0
	if deplacement.length() > 0.01:
		_regarder_vers(deplacement.normalized())


# Le cercle se remplit de feu pendant qu'il en fait le tour, puis tout l'intérieur s'embrase.
func _poser_le_cercle() -> void:
	if attaque_cercle == null:
		return
	var cercle := FrappeAuSol.new()
	cercle.attaque = attaque_cercle
	cercle.source = self
	cercle.rayon = maxf(rayon_anneau - 0.3, 0.5)
	cercle.delai = duree_tour
	cercle.couleur = COULEUR_LAVE
	cercle.top_level = true
	cercle.position = centre_anneau
	get_parent().add_child(cercle)


# --- Crachats de magma ---------------------------------------------------------------------

# Une boule sur le héros, les autres autour : chacune laisse une mare de lave.
func _cracher() -> void:
	var nombre := nombre_crachats + (crachats_en_plus_colere if en_colere else 0)
	var bouche := global_position + Vector3.UP * 1.4 + direction_regard() * 0.9
	var points := _points_autour_du_heros(nombre, rayon_crachat * 2.2, 2.0, 6.0)
	for i in points.size():
		MareSerpent.poser(self, get_parent(), points[i], attaque_crachat, rayon_crachat,
			duree_vol_crachat + 0.12 * i, duree_mares, bouche)


func _points_autour_du_heros(
	nombre: int, ecart: float, proche: float, loin: float
) -> Array[Vector3]:
	var sol := Salle.limites_du_sol(self, 0.8)
	var heros := cible.global_position if cible != null else global_position
	var points: Array[Vector3] = [heros]
	var essais := 0
	while points.size() < nombre and essais < nombre * 8:
		essais += 1
		var autour := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var point := heros + autour * randf_range(proche, loin)
		if sol.has_area() and not sol.has_point(Vector2(point.x, point.z)):
			continue
		if _trop_pres(point, points, ecart):
			continue
		points.append(point)
	return points


func _trop_pres(point: Vector3, points: Array[Vector3], distance: float) -> bool:
	for autre in points:
		if Vector2(point.x - autre.x, point.z - autre.z).length() < distance:
			return true
	return false


# --- Division (à la moitié de sa vie) --------------------------------------------------------

# La moitié arrière du corps se détache et devient le Serpenteau.
func _se_diviser() -> void:
	if divise or miroir or etat == Etat.MORT or corps_serpent == null or scene_serpenteau == null:
		return
	divise = true
	var garde := ceili(corps_serpent.anneaux.size() / 2.0)
	var lieu := corps_serpent.couper(garde)
	var petit := scene_serpenteau.instantiate() as Ennemi
	if petit == null:
		return
	var vie := petit.get_node("PointsDeVie") as PointsDeVie
	vie.maximum = maxf(points_de_vie.maximum * part_vie_serpenteau, 1.0)
	petit.multiplicateur_degats = multiplicateur_degats
	petit.experience_donnee = 0.0
	petit.essence_donnee = 0
	petit.or_donne = 0
	petit.add_to_group(&"invocations")
	get_parent().add_child(petit)
	petit.global_position = _au_sol_le_plus_proche(lieu)
	petit.rotation.y = rotation.y + PI
	petit.reset_physics_interpolation()
	EffetPonctuel.creer(FrappeAuSol.SCENE_IMPACT, get_parent(), lieu, 2.0, COULEUR_LAVE)
	ChiffreDegats.afficher_texte(self, "Il se divise !", COULEUR_LAVE)


# --- Synergies -----------------------------------------------------------------------------

# Mouillé (de l'eau sur lui) : la lave refroidit autour de lui (les mares durcissent).
func _quand_statut_applique(statut: Statut) -> void:
	if etat == Etat.MORT or element_eau == null or statut != element_eau.statut:
		return
	var maintenant := Time.get_ticks_msec()
	if maintenant - dernier_durcissement_ms < ATTENTE_SYNERGIE_MS:
		return
	dernier_durcissement_ms = maintenant
	MareSerpent.durcir_autour(get_tree(), global_position, RAYON_DURCISSEMENT)


# La foudre court le long de tous ses anneaux.
func _faire_courir_la_foudre() -> void:
	var maintenant := Time.get_ticks_msec()
	if maintenant - derniere_foudre_ms < ATTENTE_SYNERGIE_MS:
		return
	derniere_foudre_ms = maintenant
	var anneaux := CorpsSerpent.anneaux_de(self, corps_serpent, false)
	CorpsSerpent.faire_courir_la_foudre(self, anneaux, degats_foudre_par_anneau)
