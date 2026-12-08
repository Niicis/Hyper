# grue_papier.gd
# Les « Grues de papier », un coup de l'arme de jet (étape 243, demande du 08/12/2026).
# Le joueur lance des talismans de papier. Chacun file tout droit un court instant en
# ralentissant, puis se PLIE en grue de papier (origami) qui CHASSE un ennemi : elle vire peu à
# peu vers lui (elle ne tourne pas d'un coup) et le touche. Les grues d'un même lancer préfèrent
# des ennemis différents. Elles volent au-dessus des murs et des piliers.
# Si sa cible disparaît, la grue en cherche une autre ; sans ennemi, elle continue tout droit
# puis disparaît au bout de sa portée.
# « extends Projectile » : elle en reprend les coups (dégâts, objets du joueur) et la traînée.
class_name GruePapier
extends Projectile

# Hauteur (m) visée sur l'ennemi (à peu près sa poitrine), et distance à laquelle elle le touche.
const HAUTEUR_VISEE: float = 0.9
const DISTANCE_TOUCHE: float = 0.55
# Un ennemi déjà chassé par une autre grue compte comme s'il était plus loin de ce nombre de mètres.
const DETOUR_CIBLE_PRISE: float = 6.0

## Temps (s) pendant lequel le talisman vole tout droit avant de se plier en grue.
@export var delai_pliage: float = 0.3
## Vitesse du talisman, en part de la vitesse de l'attaque : au départ, puis au moment du pliage.
@export var elan_depart: float = 1.4
@export var elan_pliage: float = 0.5
## Vitesse de virage de la grue (degrés par seconde).
@export var virage: float = 320.0
## Distance (m) jusqu'à laquelle une grue repère un ennemi.
@export var portee_recherche: float = 14.0
## Battements d'ailes par seconde.
@export var battements: float = 5.0
## Durée de vie (s) au plus.
@export var duree_max: float = 4.0

var temps: float = 0.0
var pliee: bool = false
var cible: Node3D = null
# Taille de la grue réglée dans la scène (nœud Forme/Grue) : elle grandit jusqu'à elle en se pliant.
var taille_grue: Vector3 = Vector3.ONE

@onready var talisman: Node3D = get_node_or_null(^"Forme/Talisman") as Node3D
@onready var grue: Node3D = get_node_or_null(^"Forme/Grue") as Node3D
@onready var aile_gauche: Node3D = get_node_or_null(^"Forme/Grue/AileGauche") as Node3D
@onready var aile_droite: Node3D = get_node_or_null(^"Forme/Grue/AileDroite") as Node3D


func _ready() -> void:
	super()
	if grue != null:
		taille_grue = grue.scale
		grue.visible = false


# Remplace celle du Projectile : le talisman, puis la grue qui chasse.
func _physics_process(delta: float) -> void:
	_allumer_la_trainee()
	if a_touche:
		return
	temps += delta
	if temps >= duree_max:
		_disparaitre()
		return
	if not pliee:
		_voler_en_talisman(delta)
		return
	_battre_des_ailes()
	if not _cible_valide():
		cible = _choisir_cible()
	if cible != null:
		var point := cible.global_position + Vector3(0.0, HAUTEUR_VISEE, 0.0)
		if global_position.distance_to(point) <= DISTANCE_TOUCHE:
			_toucher_la_cible()
			return
		_virer_vers(global_position.direction_to(point), delta)
	var pas := attaque.vitesse_projectile * delta
	global_position += direction * pas
	distance_parcourue += pas
	_regarder_devant()
	if distance_parcourue >= attaque.portee_projectile:
		_disparaitre()


# Le talisman file tout droit en ralentissant, et tournoie sur lui-même (un papier qui vole).
func _voler_en_talisman(delta: float) -> void:
	var avancement := clampf(temps / maxf(delai_pliage, 0.01), 0.0, 1.0)
	var pas := attaque.vitesse_projectile * lerpf(elan_depart, elan_pliage, avancement) * delta
	global_position += direction * pas
	distance_parcourue += pas
	if talisman != null:
		talisman.rotate_z(TAU * 2.0 * delta)
	if temps >= delai_pliage:
		_se_plier()


# Le talisman devient une grue : elle apparaît en grandissant d'un coup (« pop »).
func _se_plier() -> void:
	pliee = true
	if talisman != null:
		talisman.visible = false
	if grue != null:
		grue.visible = true
		grue.scale = taille_grue * 0.2
		create_tween().tween_property(grue, "scale", taille_grue, 0.15) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Tourne la direction vers « voulue », de « virage » degrés par seconde au plus.
func _virer_vers(voulue: Vector3, delta: float) -> void:
	var angle := direction.angle_to(voulue)
	if angle < 0.001:
		return
	var part := minf(1.0, deg_to_rad(virage) * delta / angle)
	direction = direction.slerp(voulue, part).normalized()


# Le projectile regarde dans sa direction (sauf presque à la verticale, impossible avec look_at).
func _regarder_devant() -> void:
	if absf(direction.y) < 0.95:
		look_at(global_position + direction, Vector3.UP)


func _battre_des_ailes() -> void:
	var angle := sin(temps * TAU * battements) * 0.7
	if aile_gauche != null:
		aile_gauche.rotation.z = -angle
	if aile_droite != null:
		aile_droite.rotation.z = angle


func _toucher_la_cible() -> void:
	a_touche = true
	_toucher(cible, direction)
	_apres_impact(cible)
	_disparaitre()


func _cible_valide() -> bool:
	if not is_instance_valid(cible) or not cible.is_in_group(groupe_cibles):
		return false
	return not (cible.has_method("peut_etre_touche") and not cible.call("peut_etre_touche"))


# L'ennemi le plus proche (à moins de « portee_recherche » m) ; ceux déjà chassés par une autre
# grue comptent comme plus loin : les grues se partagent les ennemis.
func _choisir_cible() -> Node3D:
	var prises := {}
	for noeud in get_tree().get_nodes_in_group(GROUPE):
		var autre := noeud as GruePapier
		if autre != null and autre != self and is_instance_valid(autre.cible):
			prises[autre.cible] = true
	var meilleure: Node3D = null
	var meilleur_score := INF
	for noeud in get_tree().get_nodes_in_group(groupe_cibles):
		var ennemi := noeud as Node3D
		if ennemi == null:
			continue
		if ennemi.has_method("peut_etre_touche") and not ennemi.call("peut_etre_touche"):
			continue
		var distance := global_position.distance_to(ennemi.global_position)
		if distance > portee_recherche:
			continue
		var score := distance + (DETOUR_CIBLE_PRISE if prises.has(ennemi) else 0.0)
		if score < meilleur_score:
			meilleur_score = score
			meilleure = ennemi
	return meilleure


# Remplace celle du Projectile : elle passe au-dessus des murs et des piliers.
func _quand_un_corps_entre(corps: Node3D) -> void:
	if corps is StaticBody3D:
		return
	super(corps)
