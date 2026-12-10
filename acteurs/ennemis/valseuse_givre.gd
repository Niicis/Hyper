# valseuse_givre.gd
# La Valseuse de givre, second boss du Glacier (étape 253) : une patineuse rapide et gracieuse.
# 1. ARABESQUE : elle patine un grand HUIT au milieu de la salle, en laissant derrière elle des
#    MURS DE GLACE (MurGlace) : ils bloquent le héros, fondent en « duree_murs » secondes, se
#    brisent en 3 coups ; la toucher pendant qu'elle patine fait mal.
# 2. VERGLAS : elle frappe la glace du talon ; des plaques de verglas prennent (sous le héros et
#    ailleurs) : on y GLISSE (PlaqueVerglas, statut Verglas).
# 3. STALACTITES : des pointes de glace tombent du plafond ; leur OMBRE grandit au sol avant.
# 4. GALERIE DES GLACES : elle pose des Miroirs de givre (MiroirGivre). Tant qu'ils sont debout,
#    elle lance des ÉCLATS vers eux, qui REBONDISSENT vers le héros (EclatGivre). Briser un miroir
#    lui fait perdre l'équilibre : elle est SONNÉE.
# 5. PIROUETTE (de près) : l'attaque « balayage » du boss, tout autour d'elle.
# À la moitié de sa vie, elle s'énerve : un BLIZZARD (BlizzardValseuse) pousse tout le monde
# d'un côté de la salle toutes les « intervalle_blizzard » secondes, et ses stalactites tombent
# plus nombreuses.
# Synergies : le FEU fait fondre ses murs et son verglas (un coup de feu porté à elle fait fondre
# la glace autour du héros ; les zones de feu du joueur fondent la glace qu'elles touchent) ; le
# VENT la déséquilibre : un coup de vent pendant qu'elle patine la fait tomber (sonnée), et sur
# son propre verglas elle glisse bien plus loin.
# Coop : le blizzard et l'Arabesque partent avec l'état des ennemis (etat_special) ; chaque
# téléphone pousse et fait glisser son propre héros.
class_name ValseuseGivre
extends Boss

const COULEUR_GIVRE := Color(0.72, 0.92, 1.0)
# Les pans de glace ne sont pas posés plus près que cela (m) des bords du sol.
const MARGE_HUIT: float = 2.0
# La glace autour du héros fond (coup de feu) dans ce rayon (m) ; une fois par seconde au plus.
const RAYON_FONTE: float = 4.5
const RECHARGE_SYNERGIE: float = 1.0
# Sur son verglas, un coup de vent la pousse ce nombre de fois plus loin.
const GLISSADE_VENT: float = 2.5
# Un pan n'est pas posé à moins de cette distance (m) d'un héros (il ne doit pas l'enfermer).
const DISTANCE_MUR_HEROS: float = 1.2
# Les bits de etat_special() : la phase du blizzard (2 bits), son sens (2 bits), l'Arabesque.
const BITS_PHASE: int = 3
const DECALAGE_SENS: int = 2
const BIT_ARABESQUE: int = 4

@export_group("Synergies")
@export var element_feu: Element
@export var element_vent: Element
## Déséquilibrée (vent pendant l'Arabesque, miroir brisé) : sonnée (ce statut) « duree_sonnee » s.
@export var statut_sonnee: Statut
@export var duree_sonnee: float = 2.0

@export_group("Arabesque")
## L'Arabesque (une Attaque : ses dégâts sont ceux du contact ; sa phase active est coupée quand
## le huit est fini).
@export var attaque_arabesque: Attaque
@export var vitesse_arabesque: float = 10.0
## La demi-longueur (m) du huit, et la demi-largeur de chaque boucle (au plus).
@export var longueur_huit: float = 7.0
@export var largeur_huit: float = 3.5
## Distance (m) entre deux pans de glace, leur longueur et leur durée (s).
@export var ecart_murs: float = 1.7
@export var longueur_murs: float = 1.8
@export var duree_murs: float = 10.0
@export var recharge_arabesque: float = 16.0

@export_group("Verglas")
## La prise du verglas (une Attaque : ses dégâts sont ceux de chaque plaque qui prend).
@export var attaque_verglas: Attaque
@export var statut_verglas: Statut
@export var nombre_plaques: int = 3
@export var rayon_plaques: float = 2.4
@export var duree_plaques: float = 12.0
@export var recharge_verglas: float = 10.0

@export_group("Stalactites")
## La chute (une Attaque : ses dégâts sont ceux de CHAQUE stalactite).
@export var attaque_stalactites: Attaque
@export var nombre_stalactites: int = 7
@export var stalactites_en_plus_colere: int = 4
@export var rayon_stalactite: float = 1.2
## Temps (s) entre l'apparition de l'ombre et l'impact.
@export var delai_stalactite: float = 1.4
@export var recharge_stalactites: float = 9.0

@export_group("Galerie des glaces")
@export var attaque_miroirs: Attaque
@export var scene_miroir: PackedScene
@export var nombre_miroirs: int = 3
## Distance (m) entre le centre du sol et les miroirs.
@export var distance_miroirs: float = 6.5
## Elle ne repose des miroirs que quand ils sont tous brisés, et pas avant ce temps (s).
@export var recharge_miroirs: float = 22.0
## Les éclats (une Attaque : son projectile est l'EclatGivre) ; un par miroir, plus un sur le héros.
@export var attaque_eclats: Attaque
@export var recharge_eclats: float = 4.5

@export_group("Blizzard")
## Énervée : un blizzard toutes les « intervalle_blizzard » s (annonce, puis souffle).
@export var intervalle_blizzard: float = 8.0
@export var duree_annonce_blizzard: float = 1.0
@export var duree_souffle_blizzard: float = 2.5
@export var force_blizzard: float = 3.6

var temps_avant_arabesque: float = 6.0
var temps_avant_verglas: float = 3.0
var temps_avant_stalactites: float = 8.0
var temps_avant_miroirs: float = 11.0
var temps_avant_eclats: float = 0.0
var temps_avant_blizzard: float = 0.0
var temps_avant_fonte: float = 0.0
# L'Arabesque : en patinage, le centre du huit, ses deux axes, son avancée (0 à TAU) et son sens.
var patine: bool = false
var sur_le_huit: bool = false
var centre_huit: Vector3 = Vector3.ZERO
var axe_long: Vector3 = Vector3.RIGHT
var axe_large: Vector3 = Vector3.BACK
var demi_longueur: float = 7.0
var demi_largeur: float = 3.5
var avancee_huit: float = 0.0
var sens_huit: float = 1.0
var dernier_mur: Vector3 = Vector3.ZERO
var vitesse_patin: Vector3 = Vector3.ZERO
var croisement_passe: bool = false
var blizzard: BlizzardValseuse = null
var phase_blizzard: int = BlizzardValseuse.Phase.CALME
var sens_blizzard: int = 0
var temps_phase_blizzard: float = 0.0


func _ready() -> void:
	super()
	blizzard = BlizzardValseuse.new()
	blizzard.force = force_blizzard
	add_child(blizzard)
	_couvrir_la_salle.call_deferred()


# (Les murs de glace la reconnaissent ainsi : elle patine à travers.)
func est_une_valseuse() -> bool:
	return true


func _physics_process(delta: float) -> void:
	# Le blizzard pousse le héros de CET appareil (aussi sur un miroir en coop).
	blizzard.pousser(delta)
	# Coop : un miroir ne pense pas (ses attaques viennent du serveur).
	if miroir or etat == Etat.MORT:
		super(delta)
		return
	temps_avant_arabesque = maxf(temps_avant_arabesque - delta, 0.0)
	temps_avant_verglas = maxf(temps_avant_verglas - delta, 0.0)
	temps_avant_stalactites = maxf(temps_avant_stalactites - delta, 0.0)
	temps_avant_miroirs = maxf(temps_avant_miroirs - delta, 0.0)
	temps_avant_eclats = maxf(temps_avant_eclats - delta, 0.0)
	temps_avant_fonte = maxf(temps_avant_fonte - delta, 0.0)
	if en_colere:
		_faire_souffler_le_blizzard(delta)
	if patine:
		_patiner(delta)
	super(delta)


# Ses attaques, de la plus importante à la moins importante ; de près, la pirouette.
func _choisir_attaque(distance: float) -> Attaque:
	var choix := _attaque_prete()
	if choix == null and attaque_balayage != null and distance <= distance_balayage:
		choix = attaque_balayage
	return choix


# La première de ses grandes attaques dont la recharge est finie (null : aucune).
func _attaque_prete() -> Attaque:
	if attaque_arabesque != null and temps_avant_arabesque <= 0.0:
		temps_avant_arabesque = recharge_arabesque
		return attaque_arabesque
	var sans_miroir := _miroirs().is_empty()
	if attaque_miroirs != null and scene_miroir != null and sans_miroir and temps_avant_miroirs <= 0.0:
		temps_avant_miroirs = recharge_miroirs
		return attaque_miroirs
	if attaque_eclats != null and not sans_miroir and temps_avant_eclats <= 0.0:
		temps_avant_eclats = recharge_eclats
		return attaque_eclats
	if attaque_stalactites != null and temps_avant_stalactites <= 0.0:
		temps_avant_stalactites = recharge_stalactites
		return attaque_stalactites
	if attaque_verglas != null and temps_avant_verglas <= 0.0:
		temps_avant_verglas = recharge_verglas
		return attaque_verglas
	return null


func _debut_attaque_active() -> void:
	if attaque_en_cours == attaque_arabesque and attaque_arabesque != null:
		_commencer_l_arabesque()
	elif attaque_en_cours == attaque_verglas and attaque_verglas != null:
		_poser_le_verglas()
	elif attaque_en_cours == attaque_stalactites and attaque_stalactites != null:
		_faire_tomber_les_stalactites()
	elif attaque_en_cours == attaque_miroirs and attaque_miroirs != null:
		_poser_les_miroirs()
	elif attaque_en_cours == attaque_eclats and attaque_eclats != null:
		_lancer_les_eclats()
	else:
		super()


# Le verglas, les stalactites, les miroirs et les éclats ne touchent rien eux-mêmes.
func _toucher_les_cibles() -> void:
	if _touche_ailleurs(attaque_en_cours):
		return
	super()


# Le verglas, les stalactites, les miroirs et les éclats agissent ailleurs (au sol, de loin).
func _touche_ailleurs(attaque_testee: Attaque) -> bool:
	return attaque_testee in [attaque_verglas, attaque_stalactites, attaque_miroirs, attaque_eclats]


# Pas de zone autour d'elle pour ce qui touche ailleurs (cercles au sol, miroirs, éclats), ni
# pendant qu'elle se prépare à patiner.
func _mettre_a_jour_visuel() -> void:
	# En patinage, sa vitesse sert à animer ses jambes (elle se déplace sans « velocity »).
	# (Un miroir en coop a déjà la vitesse envoyée par le serveur.)
	if patine and not miroir:
		velocity = vitesse_patin
	super()
	var ailleurs := _touche_ailleurs(attaque_en_cours)
	var avant_arabesque := attaque_arabesque != null and attaque_en_cours == attaque_arabesque \
		and etat == Etat.PREPARATION
	if (ailleurs and (etat == Etat.PREPARATION or etat == Etat.ACTIVE)) or avant_arabesque:
		visuel_arc.cacher()


# Quitter l'Arabesque (finie, sonnée, vaincue).
func _changer_etat(nouvel_etat: Etat) -> void:
	if patine and nouvel_etat != Etat.ACTIVE:
		_finir_de_patiner()
	super(nouvel_etat)


func _s_enerver() -> void:
	super()
	attaque_arabesque = _accelerer(attaque_arabesque)
	attaque_verglas = _accelerer(attaque_verglas)
	attaque_stalactites = _accelerer(attaque_stalactites)
	attaque_miroirs = _accelerer(attaque_miroirs)
	attaque_eclats = _accelerer(attaque_eclats)
	vitesse_arabesque *= acceleration_colere
	temps_avant_blizzard = 2.0
	ChiffreDegats.afficher_texte(self, "Le blizzard se lève !", COULEUR_GIVRE)


func _mourir() -> void:
	if patine:
		_finir_de_patiner()
	_changer_de_phase(BlizzardValseuse.Phase.CALME, sens_blizzard)
	super()
	# Sa glace fond avec elle.
	for groupe: StringName in [MurGlace.GROUPE, PlaqueVerglas.GROUPE]:
		for noeud in get_tree().get_nodes_in_group(groupe):
			noeud.call("fondre")


# Un de ses miroirs est brisé : elle perd l'équilibre (sonnée).
func miroir_brise(_miroir_brise: Node3D) -> void:
	if etat == Etat.MORT:
		return
	_tomber("Reflet brisé !")


# --- Coop : le blizzard et l'Arabesque ----------------------------------------------------

func etat_special() -> int:
	var code := phase_blizzard & BITS_PHASE
	code |= (sens_blizzard & 3) << DECALAGE_SENS
	if patine:
		code |= 1 << BIT_ARABESQUE
	return code


func recevoir_etat_special(code: int) -> void:
	_changer_de_phase(code & BITS_PHASE, (code >> DECALAGE_SENS) & 3)
	patine = (code & (1 << BIT_ARABESQUE)) != 0


# --- Synergies (là où le coup est porté : seule, ou sur le téléphone en coop) -------------

func recevoir_coup(coup: Coup) -> void:
	var vent := coup.elements.has(element_vent) if element_vent != null else false
	var feu := coup.elements.has(element_feu) if element_feu != null else false
	super(coup)
	if etat == Etat.MORT or not (coup.source is Joueur):
		return
	if feu:
		_faire_fondre_autour_de(coup.source as Node3D)
	if vent:
		if patine:
			_tomber("Déséquilibrée !")
		elif PlaqueVerglas.sur_la_glace(get_tree(), global_position):
			# Sur son propre verglas, elle glisse bien plus loin.
			recul *= GLISSADE_VENT
			ChiffreDegats.afficher_texte(self, "Elle glisse !", element_vent.couleur)


# Elle tombe : sonnée (son attaque est coupée). Sur un miroir en coop, l'étourdissement et le
# statut partent au serveur.
func _tomber(texte: String) -> void:
	_changer_etat(Etat.ETOURDI)
	if statut_sonnee != null:
		statuts.appliquer(statut_sonnee, self, null, 1, maxf(duree_sonnee - statut_sonnee.duree, 0.0))
	ChiffreDegats.afficher_texte(self, texte, COULEUR_GIVRE)


# FEU : sa glace (murs et verglas) fond autour du héros qui l'a frappée.
func _faire_fondre_autour_de(heros: Node3D) -> void:
	if temps_avant_fonte > 0.0 or heros == null:
		return
	temps_avant_fonte = RECHARGE_SYNERGIE
	var fondues := 0
	for groupe: StringName in [MurGlace.GROUPE, PlaqueVerglas.GROUPE]:
		for noeud in get_tree().get_nodes_in_group(groupe):
			var glace := noeud as Node3D
			if glace != null and glace.global_position.distance_to(heros.global_position) <= RAYON_FONTE:
				glace.call("fondre")
				fondues += 1
	if fondues > 0:
		ChiffreDegats.afficher_texte(heros, "Fondu !", element_feu.couleur)


# --- Arabesque -----------------------------------------------------------------------------

# Le huit est centré sur le sol, allongé dans son grand côté ; elle y file d'abord, puis le
# parcourt dans un sens tiré au hasard.
func _commencer_l_arabesque() -> void:
	var sol := Salle.limites_du_sol(self, MARGE_HUIT)
	if not sol.has_area():
		sol = Rect2(global_position.x - 8.0, global_position.z - 8.0, 16.0, 16.0)
	var centre := sol.get_center()
	centre_huit = Vector3(centre.x, global_position.y, centre.y)
	var en_largeur := sol.size.x >= sol.size.y
	axe_long = Vector3.RIGHT if en_largeur else Vector3.BACK
	axe_large = Vector3.BACK if en_largeur else Vector3.RIGHT
	var grand_cote := sol.size.x if en_largeur else sol.size.y
	var petit_cote := sol.size.y if en_largeur else sol.size.x
	demi_longueur = minf(longueur_huit, grand_cote / 2.0)
	demi_largeur = minf(largeur_huit, petit_cote / 2.0)
	sens_huit = 1.0 if randf() < 0.5 else -1.0
	avancee_huit = 0.0
	sur_le_huit = false
	croisement_passe = false
	patine = true
	# Elle traverse les héros (elle les frôle et les blesse, sans s'y cogner).
	for noeud in get_tree().get_nodes_in_group(GROUPE_CIBLES):
		var corps_heros := noeud as PhysicsBody3D
		if corps_heros != null:
			add_collision_exception_with(corps_heros)
	ChiffreDegats.afficher_texte(self, "%s !" % attaque_arabesque.nom, COULEUR_GIVRE)


# Un point du huit : t va de 0 à TAU (0 et PI : le croisement au centre).
func _point_du_huit(t: float) -> Vector3:
	return centre_huit + axe_long * (demi_longueur * sin(t)) \
		+ axe_large * (demi_largeur * sin(2.0 * t))


func _patiner(delta: float) -> void:
	if etat != Etat.ACTIVE:
		_finir_de_patiner()
		return
	poussee_joueur = Vector3.ZERO
	recul = Vector3.ZERO
	var pas := vitesse_arabesque * delta
	var depart := global_position
	if not sur_le_huit:
		# D'abord, rejoindre le centre du huit (sans laisser de mur).
		var vers := centre_huit - global_position
		vers.y = 0.0
		if vers.length() <= pas:
			global_position = Vector3(centre_huit.x, global_position.y, centre_huit.z)
			sur_le_huit = true
			dernier_mur = global_position
		else:
			global_position += vers.normalized() * pas
	else:
		# Avancer d'un pas le long du huit (la vitesse du point dépend de t : on divise le pas
		# par la longueur de la dérivée).
		var derivee := axe_long * (demi_longueur * cos(avancee_huit)) \
			+ axe_large * (2.0 * demi_largeur * cos(2.0 * avancee_huit))
		avancee_huit += pas / maxf(derivee.length(), 0.5)
		if avancee_huit >= TAU:
			_finir_l_arabesque()
			return
		var point := _point_du_huit(avancee_huit * sens_huit)
		global_position = Vector3(point.x, global_position.y, point.z)
		# Au croisement du milieu, elle peut retoucher ceux qu'elle a déjà frôlés.
		if not croisement_passe and avancee_huit >= PI:
			croisement_passe = true
			cibles_touchees.clear()
		_laisser_un_mur()
	var deplacement := global_position - depart
	deplacement.y = 0.0
	vitesse_patin = deplacement / maxf(delta, 0.001)
	if deplacement.length() > 0.01:
		_regarder_vers(deplacement.normalized())


# Un pan de glace tous les « ecart_murs » mètres, tourné dans le sens de la glisse.
func _laisser_un_mur() -> void:
	var parcouru := global_position - dernier_mur
	parcouru.y = 0.0
	if parcouru.length() < ecart_murs:
		return
	var milieu := (global_position + dernier_mur) / 2.0
	var sens := parcouru.normalized()
	dernier_mur = global_position
	if _un_heros_pres_de(milieu, DISTANCE_MUR_HEROS):
		return
	var mur := MurGlace.new()
	mur.source = self
	mur.longueur = longueur_murs
	mur.duree_mur = duree_murs
	mur.delai = 0.3
	mur.rayon = 0.6
	mur.couleur = COULEUR_GIVRE
	# Le pan suit la traînée : son axe x (sa longueur) dans le sens de la glisse.
	mur.angle = atan2(-sens.z, sens.x)
	mur.top_level = true
	mur.position = Vector3(milieu.x, global_position.y, milieu.z)
	get_parent().add_child(mur)


func _un_heros_pres_de(point: Vector3, distance: float) -> bool:
	for groupe: StringName in [GROUPE_CIBLES, GROUPE_ALLIES]:
		for noeud in get_tree().get_nodes_in_group(groupe):
			var corps := noeud as Node3D
			if corps != null and Vector2(corps.global_position.x - point.x,
					corps.global_position.z - point.z).length() < distance:
				return true
	return false


func _finir_l_arabesque() -> void:
	if etat == Etat.ACTIVE:
		_changer_etat(Etat.RECUPERATION)
	else:
		_finir_de_patiner()


func _finir_de_patiner() -> void:
	patine = false
	sur_le_huit = false
	vitesse_patin = Vector3.ZERO
	for noeud in get_tree().get_nodes_in_group(GROUPE_CIBLES):
		var corps_heros := noeud as PhysicsBody3D
		if corps_heros != null:
			remove_collision_exception_with(corps_heros)


# --- Verglas et stalactites ----------------------------------------------------------------

# Une plaque sous le héros, les autres ailleurs sur le sol (pas les unes sur les autres).
func _poser_le_verglas() -> void:
	var points := _points_autour_du_heros(nombre_plaques + (1 if en_colere else 0),
		rayon_plaques * 2.0, 3.0, 9.0)
	for point in points:
		var plaque := PlaqueVerglas.new()
		plaque.attaque = attaque_verglas
		plaque.source = self
		plaque.rayon = rayon_plaques
		plaque.delai = 0.9
		plaque.couleur = PlaqueVerglas.COULEUR
		plaque.duree_plaque = duree_plaques
		plaque.statut_glissade = statut_verglas
		plaque.top_level = true
		plaque.position = Vector3(point.x, global_position.y, point.z)
		get_parent().add_child(plaque)
	ChiffreDegats.afficher_texte(self, "%s !" % attaque_verglas.nom, COULEUR_GIVRE)


# Une stalactite sur le héros, les autres autour de lui, l'une après l'autre.
func _faire_tomber_les_stalactites() -> void:
	var nombre := nombre_stalactites + (stalactites_en_plus_colere if en_colere else 0)
	var points := _points_autour_du_heros(nombre, rayon_stalactite * 1.4, 1.5, 6.0)
	for i in points.size():
		var stalactite := StalactiteGivre.new()
		stalactite.attaque = attaque_stalactites
		stalactite.source = self
		stalactite.rayon = rayon_stalactite
		stalactite.delai = delai_stalactite
		stalactite.attente = i * 0.15
		stalactite.top_level = true
		stalactite.position = Vector3(points[i].x, global_position.y, points[i].z)
		get_parent().add_child(stalactite)
	ChiffreDegats.afficher_texte(self, "%s !" % attaque_stalactites.nom, COULEUR_GIVRE)


# « nombre » points sur le sol : le premier sous le héros, les autres entre « proche » et
# « loin » mètres de lui, à « ecart » mètres au moins les uns des autres.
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


# --- Galerie des glaces ---------------------------------------------------------------------

func _miroirs() -> Array[MiroirGivre]:
	var resultat: Array[MiroirGivre] = []
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var miroir_trouve := noeud as MiroirGivre
		if miroir_trouve != null and miroir_trouve.etat != Etat.MORT:
			resultat.append(miroir_trouve)
	return resultat


# Des miroirs en cercle autour du centre du sol, tournés vers le centre (pas sur le héros).
func _poser_les_miroirs() -> void:
	var sol := Salle.limites_du_sol(self, 1.5)
	if not sol.has_area():
		sol = Rect2(global_position.x - 8.0, global_position.z - 8.0, 16.0, 16.0)
	var centre := sol.get_center()
	var rayon_cercle := minf(distance_miroirs, minf(sol.size.x, sol.size.y) / 2.0)
	var angle_depart := randf() * TAU
	for i in nombre_miroirs:
		var angle := angle_depart + TAU * i / float(nombre_miroirs)
		var point := Vector3(centre.x + cos(angle) * rayon_cercle, global_position.y,
			centre.y + sin(angle) * rayon_cercle)
		if _un_heros_pres_de(point, 1.6):
			point = Vector3(centre.x + cos(angle + 0.5) * rayon_cercle, global_position.y,
				centre.y + sin(angle + 0.5) * rayon_cercle)
		var nouveau := scene_miroir.instantiate() as MiroirGivre
		if nouveau == null:
			continue
		nouveau.maitre = self
		nouveau.multiplicateur_degats = multiplicateur_degats
		# Ni expérience, ni or, ni Essence : on ne doit pas gagner à faire durer le combat.
		nouveau.experience_donnee = 0.0
		nouveau.or_donne = 0
		nouveau.essence_donnee = 0
		nouveau.add_to_group(&"invocations")
		get_parent().add_child(nouveau)
		nouveau.global_position = _au_sol_le_plus_proche(point)
		# Tourné vers le centre de la salle.
		nouveau.rotation.y = atan2(-(centre.x - point.x), -(centre.y - point.z))
		nouveau.reset_physics_interpolation()
	ChiffreDegats.afficher_texte(self, "%s !" % attaque_miroirs.nom, attaque_miroirs.couleur)


# Un éclat vers chaque miroir (il rebondira vers le héros), et un droit sur le héros.
func _lancer_les_eclats() -> void:
	if attaque_eclats.scene_projectile == null:
		return
	var depart := global_position + Vector3(0.0, 1.2, 0.0)
	for miroir_vise in _miroirs():
		_lancer_un_eclat(depart, miroir_vise)
	_lancer_un_eclat(depart, null)


func _lancer_un_eclat(depart: Vector3, miroir_vise: Node3D) -> void:
	var vise := miroir_vise.global_position if miroir_vise != null else (
		cible.global_position if cible != null else global_position + direction_regard())
	var direction := vise - depart
	direction.y = 0.0
	direction = direction.normalized() if direction.length() > 0.01 else direction_regard()
	var eclat := attaque_eclats.scene_projectile.instantiate() as Projectile
	eclat.attaque = attaque_eclats
	eclat.source = self
	eclat.direction = direction
	eclat.groupe_cibles = GROUPE_CIBLES
	if eclat is EclatGivre:
		(eclat as EclatGivre).miroir_vise = miroir_vise
	get_parent().add_child(eclat)
	eclat.global_position = depart + direction * 0.9
	eclat.reset_physics_interpolation()


# --- Blizzard (énervée) ----------------------------------------------------------------------

# Le blizzard couvre tout le sol de la salle.
func _couvrir_la_salle() -> void:
	if not is_inside_tree():
		return
	var sol := Salle.limites_du_sol(self, 0.0)
	if not sol.has_area():
		sol = Rect2(global_position.x - 9.0, global_position.z - 9.0, 18.0, 18.0)
	blizzard.couvrir(sol, global_position.y)


# Calme → annonce → souffle → calme, toutes les « intervalle_blizzard » secondes.
func _faire_souffler_le_blizzard(delta: float) -> void:
	temps_phase_blizzard += delta
	if phase_blizzard == BlizzardValseuse.Phase.CALME:
		temps_avant_blizzard -= delta
		if temps_avant_blizzard <= 0.0:
			temps_avant_blizzard = intervalle_blizzard
			_changer_de_phase(BlizzardValseuse.Phase.ANNONCE, randi() % BlizzardValseuse.SENS.size())
	elif phase_blizzard == BlizzardValseuse.Phase.ANNONCE:
		if temps_phase_blizzard >= duree_annonce_blizzard:
			_changer_de_phase(BlizzardValseuse.Phase.SOUFFLE, sens_blizzard)
	elif temps_phase_blizzard >= duree_souffle_blizzard:
		_changer_de_phase(BlizzardValseuse.Phase.CALME, sens_blizzard)


func _changer_de_phase(nouvelle_phase: int, nouveau_sens: int) -> void:
	if nouvelle_phase != phase_blizzard:
		temps_phase_blizzard = 0.0
	phase_blizzard = nouvelle_phase
	sens_blizzard = nouveau_sens
	if blizzard != null:
		blizzard.changer(nouvelle_phase, nouveau_sens)
