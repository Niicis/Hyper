# orbe_distante.gd
# Coop (étape 322) : sur notre téléphone, la copie d'une orbe d'eau créée par un AUTRE joueur. On la
# voit flotter ; si notre héros la touche (une fois armée), on demande au serveur de la ramasser :
# le premier qui la touche est soigné (avec ses propres bonus), et l'orbe disparaît pour tout le
# monde (voir Reseau).
class_name OrbeDistante
extends Node3D

const RAYON_RAMASSAGE: float = 0.9

var proprietaire: int = 0
var id_orbe: int = 0
var cible: Vector3 = Vector3.ZERO
var ramassable: bool = false
var demandee: bool = false
# Le soin de l'orbe (celui de son créateur ; on y ajoute nos propres bonus d'orbe).
var soin: float = 1.0
var temps: float = 0.0
var forme: Node3D = null


static func creer(parent: Node, chemin_scene: String, lieu: Vector3, qui: int,
		numero: int) -> OrbeDistante:
	var orbe := OrbeDistante.new()
	orbe.name = "OrbeDistante"
	orbe.proprietaire = qui
	orbe.id_orbe = numero
	orbe.cible = lieu
	parent.add_child(orbe)
	orbe.global_position = lieu
	var scene := load(chemin_scene) as PackedScene
	if scene != null:
		var vraie := scene.instantiate() as Node3D
		var sa_forme := vraie.get_node_or_null(^"Forme") as Node3D
		if sa_forme != null:
			orbe.forme = sa_forme.duplicate() as Node3D
			orbe.add_child(orbe.forme)
		vraie.free()
	return orbe


func recevoir(lieu: Vector3, peut_etre_ramassee: bool) -> void:
	cible = lieu
	ramassable = peut_etre_ramassee


func _process(delta: float) -> void:
	temps += delta
	global_position = global_position.lerp(cible, 1.0 - exp(-15.0 * delta))
	if forme != null:
		forme.position.y = 0.6 + sin(temps * 3.0) * 0.1
	if not ramassable or demandee:
		return
	var scene := get_tree().current_scene
	var joueur := scene.get_node_or_null(^"Joueur") as Joueur if scene != null else null
	if joueur == null or joueur.est_mort:
		return
	var ecart := Vector2(joueur.global_position.x - global_position.x,
			joueur.global_position.z - global_position.z)
	if ecart.length() <= RAYON_RAMASSAGE:
		demandee = true
		Reseau.demander_orbe(proprietaire, id_orbe)
