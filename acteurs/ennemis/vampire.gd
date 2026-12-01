# vampire.gd
# Le Vampire, boss de la Crypte. Il hérite du boss (Boss) : sa morsure (proche) et ses
# orbes de sang (de loin) sont les attaques « balayage » et « charge » du boss, réglées
# dans sa scène (vol de vie : il se soigne quand elles touchent).
# En plus, il a la NUÉE DE CHAUVES-SOURIS :
#   1. il se ramasse un instant (préparation) ;
#   2. il devient une nuée (son corps disparaît, il est intangible) et file vers le joueur ;
#   3. il réapparaît juste derrière ou à côté du joueur, et frappe presque aussitôt.
# Seconde phase (à la moitié de sa vie) : plus rapide, des nuées bien plus fréquentes (deux de
# suite à chaque fois), et la PLUIE DE SANG : de loin, plusieurs vagues d'orbes de sang.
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

var temps_avant_nuee: float = 3.0
var temps_avant_vagues: float = 2.0
# Pendant la pluie de sang : les vagues déjà tirées, et le temps avant la prochaine.
var vagues_tirees: int = 0
var temps_avant_vague: float = 0.0
# Les nuées qu'il lui reste à enchaîner, et le côté du joueur où il va réapparaître.
var nuees_restantes: int = 0
var direction_reapparition: Vector3 = Vector3.BACK
# La nuée visible pendant le vol (quelques chauves-souris qui tournent).
var nuee_visuelle: Node3D = null


func _ready() -> void:
	super()
	_creer_nuee_visuelle()


func _physics_process(delta: float) -> void:
	temps_avant_nuee = maxf(temps_avant_nuee - delta, 0.0)
	temps_avant_vagues = maxf(temps_avant_vagues - delta, 0.0)
	super(delta)
	_mettre_a_jour_nuee(delta)
	_mettre_a_jour_vagues(delta)


# La nuée passe avant ses autres attaques (quand elle est prête et le joueur assez loin).
func _choisir_attaque(distance: float) -> Attaque:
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
	if nuee_visuelle.visible:
		nuee_visuelle.rotate_y(8.0 * delta)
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


# Pendant le vol, il est intangible : les coups le traversent.
func est_intangible() -> bool:
	var vole := attaque_en_cours == attaque_nuee and attaque_nuee != null and etat == Etat.ACTIVE
	return super() or vole


# Le vol ne touche personne.
func _toucher_les_cibles() -> void:
	if attaque_en_cours == attaque_nuee:
		return
	super()


# Pendant le vol, pas de zone au sol.
func _mettre_a_jour_visuel() -> void:
	super()
	if attaque_en_cours == attaque_nuee and attaque_nuee != null and etat == Etat.ACTIVE:
		visuel_arc.cacher()


# Énervé : sa prochaine nuée arrive presque tout de suite.
func _s_enerver() -> void:
	super()
	temps_avant_nuee = 1.0


# Quelques chauves-souris (des boîtes plates rouge sombre) en cercle autour de lui.
func _creer_nuee_visuelle() -> void:
	nuee_visuelle = Node3D.new()
	add_child(nuee_visuelle)
	var materiau_nuee := StandardMaterial3D.new()
	materiau_nuee.albedo_color = Color(0.35, 0.05, 0.1)
	var forme := BoxMesh.new()
	forme.size = Vector3(0.45, 0.05, 0.2)
	forme.material = materiau_nuee
	for i in 7:
		var chauve_souris := MeshInstance3D.new()
		chauve_souris.mesh = forme
		var angle := TAU * i / 7.0
		chauve_souris.position = Vector3(cos(angle) * 0.7, 1.0 + 0.15 * (i % 3), sin(angle) * 0.7)
		chauve_souris.rotation.y = -angle
		nuee_visuelle.add_child(chauve_souris)
	nuee_visuelle.visible = false
