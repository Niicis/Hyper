# modele_coffre.gd
# L'allure d'un coffre (étape 194) : un vrai coffre 3D (pièces KayKit) au lieu de deux boîtes.
# Les pièces viennent du kit modeles/kaykit/donjon/coffres.glb (construit par
# outils/decor/construire_coffres.py) : le corps du coffre, son couvercle, un socle, des tas
# de pièces d'or. La PALETTE (l'image des couleurs) change d'un coffre à l'autre :
# bois et fer pour le trésor, or et pourpre pour Midas, argent et bleu pour la statistique.
# Les effets (lueur au sol, étincelles, rayon de lumière, jaillissement à l'ouverture) sont
# des nœuds enfants posés dans la scène du coffre : ce script les anime s'ils existent.
# Si le kit ne se charge pas, construit reste faux : le coffre garde ses boîtes.
class_name ModeleCoffre
extends Node3D

## Où est la charnière du couvercle sur le coffre (taille 1) : le couvercle tourne autour.
const CHARNIERE := Vector3(0.0, 0.5, -0.565)
## Le couvercle ouvert : il bascule vers l'arrière (en radians ; -1,9 = un peu plus d'un
## quart de tour).
const ANGLE_OUVERT: float = -1.9
const DUREE_OUVERTURE: float = 0.55
## Les tas de pièces autour du coffre (trésor de Midas) : la pièce du kit, sa place
## (x, z), sa taille et son angle.
const TAS_NOMS: Array[String] = ["pieces_moyen", "pieces_petit", "pieces_grand", "pieces_petit"]
const TAS_PLACES: Array[Vector2] = [
	Vector2(-1.55, 1.0), Vector2(1.6, 0.9), Vector2(1.5, -1.1), Vector2(-1.5, -1.0)
]
const TAS_TAILLES: Array[float] = [0.7, 0.65, 0.6, 0.6]

# Les formes déjà lues (« chemin du kit|nom de la pièce » -> Mesh) et les matériaux déjà
# faits (un par forme et par palette), partagés par tous les coffres.
static var _formes: Dictionary = {}
static var _kits_lus: Dictionary = {}
static var _materiaux: Dictionary = {}

## Le kit des pièces (chemin écrit en texte : chargé pendant le jeu).
@export_file("*.glb") var kit: String = "res://modeles/kaykit/donjon/coffres.glb"
## L'image des couleurs des pièces (vide = celle du kit).
@export_file("*.png") var palette: String = "res://modeles/kaykit/donjon/palette_donjon.png"
## Les pièces du kit pour le corps et le couvercle.
@export var piece_corps: String = "coffre"
@export var piece_couvercle: String = "couvercle"
## La taille du coffre (1 = le coffre KayKit : 1,7 m de large).
@export var echelle: float = 0.7
## Un socle sous le coffre (pièce du kit ; vide = aucun) et sa hauteur.
@export var piece_socle: String = ""
@export var hauteur_socle: float = 0.0
## Le nombre de tas de pièces d'or posés autour (0 à 4).
@export_range(0, 4) var nombre_tas: int = 0
## La lueur au sol « respire » (un peu plus grande, un peu plus petite).
@export var respiration: float = 0.08

var construit: bool = false
var ouvert: bool = false
var charniere: Node3D


func _ready() -> void:
	# Les effets continuent derrière l'écran de choix (le jeu est alors en pause).
	process_mode = Node.PROCESS_MODE_ALWAYS
	_lire_kit(kit)
	var corps := _forme(piece_corps)
	var couvercle := _forme(piece_couvercle)
	if corps == null or couvercle == null:
		return
	if not piece_socle.is_empty():
		_poser(_forme(piece_socle), self, Transform3D.IDENTITY)
	# Le coffre, à sa taille, posé sur le socle.
	var support := Node3D.new()
	support.name = "Support"
	support.position.y = hauteur_socle
	support.scale = Vector3.ONE * echelle
	add_child(support)
	_poser(corps, support, Transform3D.IDENTITY)
	charniere = Node3D.new()
	charniere.name = "Charniere"
	charniere.position = CHARNIERE
	support.add_child(charniere)
	_poser(couvercle, charniere, Transform3D.IDENTITY)
	for i in mini(nombre_tas, TAS_NOMS.size()):
		var place := Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3.ONE * TAS_TAILLES[i]),
			Vector3(TAS_PLACES[i].x, 0.0, TAS_PLACES[i].y))
		_poser(_forme(TAS_NOMS[i]), self, place)
	construit = true


func _process(_delta: float) -> void:
	if ouvert:
		return
	# Temps réel : le Ressenti peut ralentir le jeu (Engine.time_scale).
	var temps := Time.get_ticks_msec() / 1000.0
	var lueur := get_node_or_null("Lueur") as Node3D
	if lueur != null:
		var taille := 1.0 + sin(temps * 2.4) * respiration
		lueur.scale = Vector3(taille, 1.0, taille)


# Le coffre s'ouvre : le couvercle bascule, des étincelles jaillissent, la lueur s'éteint.
func ouvrir() -> void:
	if ouvert:
		return
	ouvert = true
	var etincelles := get_node_or_null("Etincelles") as CPUParticles3D
	if etincelles != null:
		etincelles.emitting = false
	var jaillissement := get_node_or_null("Jaillissement") as CPUParticles3D
	if jaillissement != null:
		jaillissement.restart()
	var animation := create_tween().set_parallel()
	animation.set_ignore_time_scale(true)
	if charniere != null:
		animation.tween_property(charniere, "rotation:x", ANGLE_OUVERT, DUREE_OUVERTURE) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# La lueur et le rayon rétrécissent puis disparaissent (jamais une taille 0 : Godot
	# n'aime pas les objets « aplatis »).
	for nom in ["Lueur", "Rayon"]:
		var effet := get_node_or_null(nom) as Node3D
		if effet == null:
			continue
		animation.tween_property(effet, "scale", Vector3(0.05, effet.scale.y, 0.05), 0.8) \
			.set_ease(Tween.EASE_IN)
		animation.tween_callback(effet.hide).set_delay(0.8)


# Pose une forme du kit (avec son matériau) dans un nœud parent.
func _poser(forme: Mesh, parent: Node3D, place: Transform3D) -> void:
	if forme == null:
		return
	var noeud := MeshInstance3D.new()
	noeud.mesh = forme
	noeud.transform = place
	noeud.material_override = _materiau(forme)
	parent.add_child(noeud)


func _forme(nom: String) -> Mesh:
	return _formes.get(kit + "|" + nom) as Mesh


# Le matériau d'une forme : celui du kit, avec la palette de ce coffre, en style toon
# avec un contour.
func _materiau(forme: Mesh) -> Material:
	var source := forme.surface_get_material(0) as BaseMaterial3D
	var cle := "%d|%s" % [source.get_instance_id() if source != null else 0, palette]
	if _materiaux.has(cle):
		return _materiaux[cle] as Material
	var copie := StandardMaterial3D.new() as BaseMaterial3D
	if source != null:
		copie = source.duplicate() as BaseMaterial3D
	if not palette.is_empty() and ResourceLoader.exists(palette):
		copie.albedo_texture = load(palette) as Texture2D
	StyleToon.habiller(copie)
	_materiaux[cle] = copie
	return copie


# Lit un kit (une seule fois) : chaque enfant de sa racine est une pièce, appelée par son nom.
static func _lire_kit(chemin: String) -> void:
	if chemin.is_empty() or _kits_lus.has(chemin):
		return
	_kits_lus[chemin] = true
	if not ResourceLoader.exists(chemin):
		return
	var scene := load(chemin) as PackedScene
	if scene == null:
		return
	var racine := scene.instantiate()
	for enfant in racine.get_children():
		var noeud := enfant as MeshInstance3D
		if noeud != null and noeud.mesh != null:
			_formes[chemin + "|" + String(noeud.name)] = noeud.mesh
	# Les formes (Mesh) sont gardées dans _formes : la scène lue peut disparaître.
	racine.free()
