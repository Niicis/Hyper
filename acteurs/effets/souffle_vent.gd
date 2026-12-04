# souffle_vent.gd
# Le dessin d'un souffle de vent (étape 191) : la Bourrasque et ses échos. Des traits de vent
# filent du joueur jusqu'au bord du cône touché, en se courbant un peu, et des bouffées de
# poussière (les particules de la scène, nœud « Bouffees ») partent devant.
# Il ne touche rien : c'est seulement un dessin (les coups sont donnés par LanceurSort).
# SouffleVent.afficher(scene, parent, origine, direction, attaque, intensite) le pose.
class_name SouffleVent
extends Node3D

## Nombre de traits de vent (pour un souffle d'intensité 1).
@export var nombre_traits: int = 12
@export var couleur: Color = Color(0.8, 1.0, 0.9, 0.8)
## Durée (s) du voyage d'un trait, du joueur au bord du cône.
@export var duree_trait: float = 0.32
## Les traits ne partent pas tous en même temps : retard (s) au plus.
@export var retard_max: float = 0.1
## Longueur et largeur d'un trait (m).
@export var longueur_trait: float = 1.6
@export var largeur_trait: float = 0.16
## Hauteurs (m) entre lesquelles volent les traits.
@export var hauteur_min: float = 0.25
@export var hauteur_max: float = 1.5
## Courbure des traits (degrés gagnés ou perdus pendant le voyage, au plus).
@export var courbure_max: float = 14.0

# Réglés par afficher() : la portée (m) et l'angle (degrés) du cône, et l'intensité du souffle
# (1 = la Bourrasque ; moins pour un écho, plus faible).
var portee: float = 5.0
var angle: float = 70.0
var intensite: float = 1.0

# Chaque trait : sa forme, et (angle de départ, courbure, hauteur, retard) dans « _reglages ».
var _traits: Array[MeshInstance3D] = []
var _reglages: Array[Vector4] = []
var _temps: float = 0.0


# Pose un souffle dans « parent » (la salle) : il part de « origine » vers « direction »,
# et couvre le cône de « attaque » (sa portée, son angle).
static func afficher(
	scene: PackedScene,
	parent: Node,
	origine: Vector3,
	direction: Vector3,
	attaque: Attaque,
	nouvelle_intensite: float = 1.0
) -> void:
	if scene == null or attaque == null or parent == null or not parent.is_inside_tree():
		return
	var noeud := scene.instantiate()
	var souffle := noeud as SouffleVent
	if souffle == null:
		noeud.free()
		return
	souffle.portee = attaque.portee
	souffle.angle = attaque.angle
	souffle.intensite = nouvelle_intensite
	# Tourné vers la direction du souffle (à plat) : son « devant » (axe -Z) est le cône.
	var a_plat := Vector3(direction.x, 0.0, direction.z)
	if a_plat.length() < 0.01:
		a_plat = Vector3.FORWARD
	souffle.top_level = true
	souffle.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	souffle.transform = Transform3D(
		Basis.looking_at(a_plat.normalized(), Vector3.UP), Vector3(origine.x, 0.0, origine.z)
	)
	parent.add_child(souffle)


func _ready() -> void:
	var demi_angle := deg_to_rad(angle) / 2.0
	var nombre := maxi(roundi(nombre_traits * intensite), 1)
	var forme := PlaneMesh.new()
	forme.size = Vector2(largeur_trait, longueur_trait)
	for i in nombre:
		var trait_vent := MeshInstance3D.new()
		trait_vent.mesh = forme
		# Chaque trait a son matériau : il s'efface à son propre rythme.
		trait_vent.material_override = MateriauxEffets.materiau_lumineux(
			MateriauxEffets.image_ronde(), couleur, true, false
		)
		trait_vent.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trait_vent.visible = false
		add_child(trait_vent)
		_traits.append(trait_vent)
		# Les traits sont répartis dans le cône (un peu au hasard).
		var part := (i + randf_range(0.15, 0.85)) / float(nombre)
		var angle_trait := lerpf(-demi_angle, demi_angle, part) * 0.9
		var courbure := deg_to_rad(randf_range(-courbure_max, courbure_max))
		var hauteur := randf_range(hauteur_min, hauteur_max)
		_reglages.append(Vector4(angle_trait, courbure, hauteur, randf() * retard_max))
	_lancer_les_bouffees(demi_angle)
	get_tree().create_timer(retard_max + duree_trait + 0.7).timeout.connect(queue_free)


# Les bouffées de poussière : elles partent dans le cône et ralentissent vers son bord.
func _lancer_les_bouffees(demi_angle: float) -> void:
	var bouffees := get_node_or_null("Bouffees") as CPUParticles3D
	if bouffees == null:
		return
	bouffees.amount = maxi(roundi(bouffees.amount * intensite), 1)
	bouffees.direction = Vector3.FORWARD
	bouffees.spread = rad_to_deg(demi_angle) * 0.85
	# Freinées de 2 × portée chaque seconde : elles s'arrêteraient vers le bord du cône.
	bouffees.initial_velocity_min = portee * 1.7
	bouffees.initial_velocity_max = portee * 2.4
	bouffees.damping_min = portee * 2.0
	bouffees.damping_max = portee * 2.0
	bouffees.one_shot = true
	bouffees.restart()


func _process(delta: float) -> void:
	_temps += delta
	for i in _traits.size():
		_placer_trait(_traits[i], _reglages[i])


# Place un trait sur son chemin : il file vers le bord du cône (vite au départ, puis moins),
# s'allonge, et apparaît puis s'efface.
func _placer_trait(trait_vent: MeshInstance3D, reglage: Vector4) -> void:
	var t := (_temps - reglage.w) / duree_trait
	if t < 0.0 or t > 1.0:
		trait_vent.visible = false
		return
	trait_vent.visible = true
	var avancee := 1.0 - (1.0 - t) * (1.0 - t)
	var distance := lerpf(0.6, portee * 0.95, avancee)
	var angle_trait := reglage.x + reglage.y * t
	# Le trait est allongé sur son axe Z : tourné autour de la verticale, il suit le vent.
	var base := Basis(Vector3.UP, angle_trait)
	var etirement := lerpf(0.5, 1.1, t) * sqrt(intensite)
	trait_vent.transform = Transform3D(
		base * Basis.from_scale(Vector3(1.0, 1.0, etirement)),
		base * Vector3(0.0, 0.0, -distance) + Vector3.UP * reglage.z
	)
	var materiau := trait_vent.material_override as StandardMaterial3D
	materiau.albedo_color.a = couleur.a * sin(PI * t)
