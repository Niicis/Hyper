# vampire.gd
# Le Vampire, boss de la Crypte. Il hérite du boss (Boss) : sa morsure (proche) et ses
# orbes de sang (de loin) sont les attaques « balayage » et « charge » du boss, réglées
# dans sa scène (vol de vie : il se soigne quand elles touchent).
# En plus, il a la NUÉE DE CHAUVES-SOURIS :
#   1. il se ramasse un instant (préparation) ;
#   2. il devient une nuée (son corps disparaît, il est intangible) et file vers le joueur ;
#   3. il réapparaît juste derrière ou à côté du joueur, et frappe presque aussitôt.
# Seconde phase (à la moitié de sa vie) : plus rapide, des nuées bien plus fréquentes (deux de
# suite à chaque fois), la PLUIE DE SANG (de loin, plusieurs vagues d'orbes de sang),
# l'APPEL DES CORBEAUX (il devient intangible 3 s et fait venir 5 corbeaux : réglages
# « Invocation » du boss) et le FESTIN : il se téléporte sur un de ses corbeaux et se
# régénère (20 PV/s) jusqu'à ce que sa vie soit pleine, ou qu'un coup du joueur le touche.
class_name Vampire
extends Boss

@export_group("Nuée de chauves-souris")
## Le vol en nuée (une Attaque sans dégâts ; sa « durée active » = la durée maximale du vol).
@export var attaque_nuee: Attaque
## Le coup donné en réapparaissant (sa préparation courte laisse le temps d'esquiver).
@export var attaque_frappe: Attaque
## Vitesse de la nuée (m/s).
@export var vitesse_nuee: float = 14.0
## Il ne lance la nuée que si le joueur est au moins à cette distance.
@export var distance_nuee_min: float = 4.0
@export var recharge_nuee: float = 7.0
@export var recharge_nuee_colere: float = 3.5
## Une fois énervé : nombre de nuées enchaînées à chaque fois.
@export var nuees_d_affilee_colere: int = 2
## Il réapparaît à cette distance du joueur.
@export var distance_reapparition: float = 1.8

@export_group("Pluie de sang (seulement une fois énervé)")
## Une attaque à distance (des projectiles en éventail), lancée en plusieurs vagues de suite.
## Sa « durée active » doit couvrir toutes les vagues.
@export var attaque_vagues: Attaque
@export var nombre_vagues: int = 3
## Temps (s) entre deux vagues.
@export var intervalle_vagues: float = 0.4
## Il ne la lance que si le joueur est au moins à cette distance.
@export var distance_vagues_min: float = 6.0
@export var recharge_vagues: float = 6.0

@export_group("Corbeaux et festin (seulement une fois énervé)")
## En appelant ses créatures, il devient intangible pendant ce temps (s).
@export var duree_intangible_invocation: float = 3.0
## Le festin (une Attaque sans dégâts, à la « Duree Active » très longue : il s'arrête quand
## sa vie est pleine, ou quand un coup du joueur lui fait des dégâts).
@export var attaque_festin: Attaque
## Points de vie regagnés par seconde pendant le festin.
@export var regeneration_par_seconde: float = 20.0
## Il ne commence un festin que s'il a perdu au moins cette part de sa vie (0,15 = 15 %).
@export_range(0.0, 1.0) var perte_min_festin: float = 0.15
@export var recharge_festin: float = 10.0

var temps_avant_nuee: float = 3.0
var temps_avant_vagues: float = 2.0
# Pendant la pluie de sang : les vagues déjà tirées, et le temps avant la prochaine.
var vagues_tirees: int = 0
var temps_avant_vague: float = 0.0
# Les nuées qu'il lui reste à enchaîner, et le côté du joueur où il va réapparaître.
var nuees_restantes: int = 0
var direction_reapparition: Vector3 = Vector3.BACK
# La nuée visible pendant le vol (des chauves-souris qui tournoient, voir nuee_chauves_souris.gd).
var nuee_visuelle: NueeChauvesSouris = null
# Intangible encore ce temps (après l'appel des corbeaux).
var temps_intangible: float = 0.0
var temps_avant_festin: float = 4.0
# Pendant le festin : les PV regagnés pas encore affichés, et le temps avant le prochain « +PV ».
var soin_a_afficher: float = 0.0
var temps_avant_affichage: float = 0.0


func _ready() -> void:
	super()
	_creer_nuee_visuelle()
	# Pour pouvoir devenir presque transparent quand il est intangible.
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _physics_process(delta: float) -> void:
	# Coop : un miroir ne pense pas (ses attaques, invocations, téléportations... viennent du serveur).
	if miroir:
		super(delta)
		return
	temps_avant_nuee = maxf(temps_avant_nuee - delta, 0.0)
	temps_avant_vagues = maxf(temps_avant_vagues - delta, 0.0)
	temps_intangible = maxf(temps_intangible - delta, 0.0)
	temps_avant_festin = maxf(temps_avant_festin - delta, 0.0)
	super(delta)
	_mettre_a_jour_nuee(delta)
	_mettre_a_jour_vagues(delta)
	_mettre_a_jour_festin(delta)


# La nuée passe avant ses autres attaques (quand elle est prête et le joueur assez loin).
# Énervé, le festin et l'appel des corbeaux passent encore avant.
func _choisir_attaque(distance: float) -> Attaque:
	if _peut_festoyer():
		temps_avant_festin = recharge_festin
		return attaque_festin
	if en_colere and _peut_invoquer():
		temps_avant_invocation = recharge_invocation
		return attaque_invocation
	# Énervé, et le joueur est loin : la pluie de sang.
	if _peut_lancer_vagues(distance):
		temps_avant_vagues = recharge_vagues
		return attaque_vagues
	if _peut_lancer_nuee(distance):
		temps_avant_nuee = recharge_nuee_colere if en_colere else recharge_nuee
		nuees_restantes = nuees_d_affilee_colere if en_colere else 1
		_viser_reapparition()
		return attaque_nuee
	return super(distance)


func _peut_lancer_nuee(distance: float) -> bool:
	return (
		attaque_nuee != null and attaque_frappe != null and cible != null
		and temps_avant_nuee <= 0.0 and distance >= distance_nuee_min
	)


func _peut_lancer_vagues(distance: float) -> bool:
	return (
		en_colere and attaque_vagues != null and cible != null
		and temps_avant_vagues <= 0.0 and distance >= distance_vagues_min
	)


# Où réapparaître : derrière le joueur (vu depuis le vampire), un peu à gauche ou à droite.
func _viser_reapparition() -> void:
	if cible == null:
		return
	var vers_joueur := cible.global_position - global_position
	vers_joueur.y = 0.0
	if vers_joueur.length() < 0.1:
		vers_joueur = Vector3.FORWARD
	var ecart := randf_range(-PI / 2, PI / 2)
	direction_reapparition = vers_joueur.normalized().rotated(Vector3.UP, ecart)


# Au moment où la nuée part : son corps disparaît, la nuée apparaît.
func _debut_attaque_active() -> void:
	if attaque_en_cours == attaque_festin and attaque_festin != null:
		_teleporter_sur_une_creature()
		return
	if attaque_en_cours == attaque_nuee and attaque_nuee != null:
		corps.visible = false
		nuee_visuelle.visible = true
		return
	if attaque_en_cours == attaque_vagues and attaque_vagues != null:
		# La pluie de sang commence : les vagues partent une à une (voir _mettre_a_jour_vagues).
		vagues_tirees = 0
		temps_avant_vague = 0.0
		return
	super()


# Pendant la pluie de sang : une vague toutes les « intervalle » secondes. Il vise de nouveau
# le joueur à chaque vague, et décale un peu l'éventail une vague sur deux (pour boucher les trous).
func _mettre_a_jour_vagues(delta: float) -> void:
	if attaque_en_cours != attaque_vagues or attaque_vagues == null or etat != Etat.ACTIVE:
		return
	temps_avant_vague -= delta
	if temps_avant_vague > 0.0 or vagues_tirees >= nombre_vagues:
		return
	if cible != null:
		_regarder_vers(cible.global_position - global_position)
	if vagues_tirees % 2 == 1 and attaque_vagues.nombre_projectiles > 1:
		var demi_ecart := attaque_vagues.ecart_projectiles / (attaque_vagues.nombre_projectiles - 1) / 2.0
		rotation.y += deg_to_rad(demi_ecart)
	_tirer_projectiles()
	vagues_tirees += 1
	temps_avant_vague = intervalle_vagues


# À chaque pas, pendant le vol : la nuée file vers le point de réapparition (qui suit le joueur).
func _mettre_a_jour_nuee(delta: float) -> void:
	if attaque_en_cours != attaque_nuee or attaque_nuee == null or etat != Etat.ACTIVE:
		return
	if cible == null:
		return
	var arrivee := cible.global_position + direction_reapparition * distance_reapparition
	arrivee.y = global_position.y
	global_position = global_position.move_toward(arrivee, vitesse_nuee * delta)
	# Arrivé : il réapparaît (_changer_etat enchaîne la frappe au lieu de la récupération).
	if global_position.distance_to(arrivee) < 0.3:
		_changer_etat(Etat.RECUPERATION)


func _changer_etat(nouvel_etat: Etat) -> void:
	if attaque_nuee != null and etat == Etat.ACTIVE and nouvel_etat == Etat.RECUPERATION:
		# Fin du vol : il réapparaît et prépare sa frappe.
		if attaque_en_cours == attaque_nuee:
			_reapparaitre()
			attaque_en_cours = attaque_frappe
			super(Etat.PREPARATION)
			return
		# Fin de la frappe : s'il doit enchaîner une autre nuée (seconde phase), il repart.
		if attaque_en_cours == attaque_frappe and nuees_restantes > 1:
			nuees_restantes -= 1
			_viser_reapparition()
			attaque_en_cours = attaque_nuee
			super(Etat.PREPARATION)
			return
	# Vol coupé (étourdi, vaincu) : il redevient visible là où il est.
	if etat == Etat.ACTIVE and attaque_en_cours == attaque_nuee and nouvel_etat != Etat.ACTIVE:
		_reapparaitre()
	super(nouvel_etat)


func _reapparaitre() -> void:
	corps.visible = true
	nuee_visuelle.visible = false
	if cible != null:
		_regarder_vers(cible.global_position - global_position)


# Pendant le vol, il est intangible : les coups le traversent. Aussi juste après l'appel
# des corbeaux.
func est_intangible() -> bool:
	var vole := attaque_en_cours == attaque_nuee and attaque_nuee != null and etat == Etat.ACTIVE
	return super() or vole or temps_intangible > 0.0


# Le vol et le festin ne touchent personne.
func _toucher_les_cibles() -> void:
	if attaque_en_cours == attaque_nuee or attaque_en_cours == attaque_festin:
		return
	super()


# Pendant le vol et le festin, pas de zone au sol.
func _mettre_a_jour_visuel() -> void:
	super()
	var vole := attaque_en_cours == attaque_nuee and attaque_nuee != null and etat == Etat.ACTIVE
	if vole or _en_festin():
		visuel_arc.cacher()


# L'appel des corbeaux (l'invocation du boss) : il devient intangible un moment.
func _invoquer() -> void:
	super()
	temps_intangible = duree_intangible_invocation


# Pendant le festin, un coup du joueur qui lui fait des dégâts l'interrompt.
func recevoir_coup(coup: Coup) -> void:
	var en_festin := _en_festin()
	var vie_avant := points_de_vie.actuels
	super(coup)
	var blesse := points_de_vie.actuels < vie_avant
	if en_festin and blesse and etat == Etat.ACTIVE and coup.source is Joueur:
		ChiffreDegats.afficher_texte(self, "Festin interrompu !", Color(1.0, 0.85, 0.35))
		_changer_etat(Etat.RECUPERATION)


# --- Le festin -----------------------------------------------------------------------

func _en_festin() -> bool:
	return attaque_festin != null and attaque_en_cours == attaque_festin and etat == Etat.ACTIVE


# Énervé, blessé, festin prêt, et au moins une de ses créatures est là.
func _peut_festoyer() -> bool:
	if not en_colere or attaque_festin == null or temps_avant_festin > 0.0:
		return false
	if points_de_vie.actuels > points_de_vie.maximum * (1.0 - perte_min_festin):
		return false
	return not _creatures_presentes().is_empty()


# Ses créatures invoquées encore en vie (et déjà sorties de terre).
func _creatures_presentes() -> Array[Ennemi]:
	var creatures: Array[Ennemi] = []
	for noeud in get_tree().get_nodes_in_group(&"invocations"):
		var creature := noeud as Ennemi
		if creature != null and creature.etat != Etat.MORT and creature.temps_apparition <= 0.0:
			creatures.append(creature)
	return creatures


# Le festin commence : il se téléporte juste à côté d'une de ses créatures.
func _teleporter_sur_une_creature() -> void:
	var creatures := _creatures_presentes()
	if creatures.is_empty():
		_changer_etat(Etat.RECUPERATION)
		return
	var creature := creatures.pick_random() as Ennemi
	_eclair(global_position)
	var cote := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * 0.9
	var arrivee := creature.global_position + cote
	global_position = Vector3(arrivee.x, global_position.y, arrivee.z)
	reset_physics_interpolation()
	_eclair(global_position)
	soin_a_afficher = 0.0
	temps_avant_affichage = 0.5
	ChiffreDegats.afficher_texte(self, "Festin !", attaque_festin.couleur)


# Pendant le festin : il regagne ses PV, et s'arrête quand sa vie est pleine.
func _mettre_a_jour_festin(delta: float) -> void:
	if not _en_festin():
		return
	var montant := regeneration_par_seconde * delta
	points_de_vie.soigner(montant)
	soin_a_afficher += montant
	temps_avant_affichage -= delta
	if temps_avant_affichage <= 0.0:
		temps_avant_affichage = 0.5
		ChiffreDegats.afficher_texte(self, "+%d" % roundi(soin_a_afficher), COULEUR_VOL_DE_VIE)
		soin_a_afficher = 0.0
	if points_de_vie.actuels >= points_de_vie.maximum:
		_changer_etat(Etat.RECUPERATION)


# Un éclair rouge au sol, là où il disparaît et là où il réapparaît.
func _eclair(position_eclair: Vector3) -> void:
	var cercle := CercleApparition.creer(couleur_colere, 0.25)
	get_parent().add_child(cercle)
	cercle.global_position = Vector3(position_eclair.x, 0.03, position_eclair.z)


# Énervé : sa prochaine nuée arrive presque tout de suite.
func _s_enerver() -> void:
	super()
	temps_avant_nuee = 1.0


# La nuée de chauves-souris, cachée tant qu'il ne vole pas.
func _creer_nuee_visuelle() -> void:
	nuee_visuelle = NueeChauvesSouris.new()
	add_child(nuee_visuelle)
	nuee_visuelle.visible = false
