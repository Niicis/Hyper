# parchemin_explosif.gd
# Le « Parchemin explosif », une spéciale de l'arme de jet (étape 242, demande du 08/12/2026).
# (Sert aussi aux kunai d'ombre de la Danse des ombres, étape 243 : plantés par planter().)
# Lancé devant le joueur (qui fait en même temps un saut périlleux arrière), il vole en
# culbutant et S'ACCROCHE :
# - au premier ennemi qu'il touche (il le suit dans ses déplacements) ;
# - à un mur ou un pilier qu'il heurte ;
# - sinon, il tombe au sol au bout de sa portée (5 m).
# « Delai Explosion » secondes plus tard (2 s), il explose : tous les ennemis à moins de
# « Rayon Explosion » (1,5 m, réglé dans l'attaque) sont touchés.
# Pendant l'attente, un disque rouge se remplit au sol (la zone de l'explosion) et le sceau
# du parchemin palpite de plus en plus vite. Si l'ennemi porteur est vaincu avant, le
# parchemin tombe là où il était, et explose quand même.
# « extends Projectile » : il en reprend le vol, l'explosion et la fabrication des coups
# (dégâts, éléments, objets du joueur).
class_name ParcheminExplosif
extends Projectile

# Hauteur du parchemin posé au sol.
const HAUTEUR_AU_SOL: float = 0.08
# Vitesse de sa chute (m/s) quand il tombe au sol.
const VITESSE_CHUTE: float = 6.0
# Le disque au sol : un peu au-dessus du sol, pour ne pas s'y mélanger.
const HAUTEUR_DISQUE: float = 0.04

## Temps (s) entre l'accrochage et l'explosion.
@export var delai_explosion: float = 2.0
## Vitesse de culbute en vol (degrés par seconde, autour de son axe gauche-droite).
@export var culbute: float = 900.0

# Vrai dès qu'il est accroché (à un ennemi, un mur ou le sol).
var accroche: bool = false
# L'ennemi qui le porte (null : accroché à un mur ou au sol), et où il est sur lui.
var porteur: Node3D = null
var decalage: Vector3 = Vector3.ZERO
# Vrai s'il doit descendre jusqu'au sol (au bout de sa portée, ou son porteur est vaincu).
var tombe: bool = false
var temps_accroche: float = 0.0
# Le disque de la zone (pâle) et son remplissage (qui grandit jusqu'à l'explosion).
var disque: MeshInstance3D = null
var remplissage: MeshInstance3D = null
var materiau_disque := StandardMaterial3D.new()
var materiau_remplissage := StandardMaterial3D.new()

# Le sceau du parchemin (il palpite avant l'explosion), s'il y en a un dans la scène.
@onready var sceau: Node3D = get_node_or_null(^"Forme/Sceau") as Node3D


func _ready() -> void:
	super()
	# Retiré quand on change de salle, comme les pièges (voir partie.gd).
	add_to_group(&"pieges")


# Remplace celle du Projectile : il vole, puis attend accroché, puis explose.
func _physics_process(delta: float) -> void:
	_allumer_la_trainee()
	if not accroche:
		_voler(delta)
		return
	_suivre_son_appui(delta)
	temps_accroche += delta
	_annoncer_l_explosion()
	# (a_touche : il n'explose qu'une fois, même si deux pas de physique passent avant
	# qu'il ne disparaisse.)
	if temps_accroche >= delai_explosion and not a_touche:
		a_touche = true
		_exploser()
		_disparaitre()


func _voler(delta: float) -> void:
	if forme != null:
		forme.rotate_x(deg_to_rad(culbute) * delta)
	var pas := attaque.vitesse_projectile * delta
	global_position += direction * pas
	distance_parcourue += pas
	# Au bout de sa portée sans rien toucher : il tombe au sol, là où il est.
	if distance_parcourue >= attaque.portee_projectile:
		_accrocher(null)
		tombe = true


# Remplace celle du Projectile : il ne disparaît pas en touchant, il s'accroche.
func _quand_un_corps_entre(corps: Node3D) -> void:
	if accroche or corps == source:
		return
	if _est_une_cible(corps):
		_accrocher(corps)
	elif Projectile.est_un_obstacle(corps):
		# Un mur, un pilier : il s'y colle (pas au sol : il y tombe tout seul en fin de course).
		_accrocher(null)


func _accrocher(corps: Node3D) -> void:
	accroche = true
	porteur = corps
	if corps != null:
		decalage = global_position - corps.global_position
	# Il arrête de culbuter : on le remet à plat.
	if forme != null:
		forme.rotation = Vector3.ZERO
	_creer_les_disques()


# Le planter tout de suite dans « corps » (un ennemi ; null = là où il est), pour qu'il explose
# dans « delai » secondes, sans voler (Danse des ombres : les kunai plantés pendant la ruée).
# À appeler une fois l'objet ajouté à la salle et placé.
func planter(corps: Node3D, delai: float) -> void:
	delai_explosion = delai
	_accrocher(corps)


# Il suit l'ennemi qui le porte ; sans porteur (vaincu, ou jamais eu), il reste en place, ou
# descend jusqu'au sol s'il tombe.
func _suivre_son_appui(delta: float) -> void:
	if porteur != null:
		if is_instance_valid(porteur) and porteur.is_in_group(groupe_cibles):
			global_position = porteur.global_position + decalage
		else:
			porteur = null
			tombe = true
	if tombe:
		global_position.y = move_toward(global_position.y, HAUTEUR_AU_SOL, VITESSE_CHUTE * delta)
	var au_sol := Vector3(global_position.x, HAUTEUR_DISQUE, global_position.z)
	disque.global_position = au_sol
	remplissage.global_position = au_sol + Vector3(0.0, 0.005, 0.0)


# Le disque se remplit jusqu'à l'explosion, et le tout clignote de plus en plus vite.
func _annoncer_l_explosion() -> void:
	var avancement := clampf(temps_accroche / maxf(delai_explosion, 0.01), 0.0, 1.0)
	remplissage.scale = Vector3(maxf(avancement, 0.01), 1.0, maxf(avancement, 0.01))
	var clignotement := 0.5 + 0.5 * sin(temps_accroche * (8.0 + 22.0 * avancement))
	materiau_remplissage.albedo_color.a = 0.3 + 0.35 * clignotement
	if sceau != null:
		sceau.scale = Vector3.ONE * (1.0 + 0.5 * clignotement * avancement)


# Deux disques plats au sol, de la taille de l'explosion (posés à part : « top_level »).
func _creer_les_disques() -> void:
	var couleur := attaque.couleur_affichee()
	for materiau: StandardMaterial3D in [materiau_disque, materiau_remplissage]:
		materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_disque.albedo_color = Color(couleur.darkened(0.2), 0.25)
	materiau_remplissage.albedo_color = Color(couleur, 0.45)
	disque = _creer_disque(materiau_disque)
	remplissage = _creer_disque(materiau_remplissage)
	remplissage.scale = Vector3(0.01, 1.0, 0.01)


func _creer_disque(materiau: StandardMaterial3D) -> MeshInstance3D:
	var forme_disque := CylinderMesh.new()
	forme_disque.top_radius = attaque.rayon_explosion
	forme_disque.bottom_radius = attaque.rayon_explosion
	forme_disque.height = 0.02
	forme_disque.radial_segments = 32
	forme_disque.rings = 1
	forme_disque.material = materiau
	var noeud := MeshInstance3D.new()
	noeud.mesh = forme_disque
	noeud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	noeud.top_level = true
	noeud.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(noeud)
	noeud.global_position = Vector3(global_position.x, HAUTEUR_DISQUE, global_position.z)
	return noeud
