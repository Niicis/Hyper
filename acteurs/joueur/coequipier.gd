# coequipier.gd
# Le héros d'un autre joueur, vu dans notre hub (coop, étape 226). Il ne fait que suivre les
# positions reçues par l'autoload Reseau, en glissant doucement de l'une à l'autre.
# Il disparaît s'il ne reçoit plus rien (l'autre est parti en partie ou s'est déconnecté).
class_name Coequipier
extends Node3D

const FICHE: DescriptionModele = preload("res://donnees/modeles/chevalier.tres")
const DELAI_DISPARITION: float = 1.5
const COULEUR_NOM: Color = Color(0.55, 0.85, 1.0)

var cible: Vector3 = Vector3.ZERO
var angle_cible: float = 0.0
var vitesse: float = 0.0
var sans_nouvelles: float = 0.0
var anime: ModeleAnime = null
var etiquette: Label3D = null


static func creer(parent: Node, lieu: Vector3) -> Coequipier:
	var coequipier := Coequipier.new()
	coequipier.name = "Coequipier"
	coequipier.cible = lieu
	parent.add_child(coequipier)
	coequipier.global_position = lieu
	return coequipier


func _ready() -> void:
	anime = ModeleAnime.creer(self, FICHE)
	etiquette = Label3D.new()
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiquette.no_depth_test = true
	etiquette.font_size = 28
	etiquette.outline_size = 8
	etiquette.pixel_size = 0.01
	etiquette.modulate = COULEUR_NOM
	etiquette.position.y = 2.3
	add_child(etiquette)


func recevoir(lieu: Vector3, angle: float, nouvelle_vitesse: float, nom: String) -> void:
	cible = lieu
	angle_cible = angle
	vitesse = nouvelle_vitesse
	sans_nouvelles = 0.0
	etiquette.text = nom


func _process(delta: float) -> void:
	sans_nouvelles += delta
	if sans_nouvelles > DELAI_DISPARITION:
		queue_free()
		return
	# On rattrape la dernière position reçue (15 par seconde) sans saccade.
	var poids := 1.0 - exp(-12.0 * delta)
	global_position = global_position.lerp(cible, poids)
	rotation.y = lerp_angle(rotation.y, angle_cible, poids)
	if anime != null:
		anime.mettre_a_jour(delta, vitesse)
