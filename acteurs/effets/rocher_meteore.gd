# rocher_meteore.gd
# Le rocher laissé par un météore du Roi des cendres (Volcan, étape 239) : une colonne de
# basalte (un prisme à 6 côtés), au sommet encore rouge de lave. C'est un vrai obstacle
# (StaticBody3D) : le joueur et les ennemis s'y cognent, les projectiles s'y écrasent, et le
# Roi s'y assomme s'il le heurte en chargeant. Il s'enfonce dans le sol après « duree » secondes.
# Il disparaît aussi si le Roi est vaincu (groupe des effets de sa « source »).
# Tout est fabriqué par le code.
class_name RocherMeteore
extends StaticBody3D

const HAUTEUR: float = 2.3
# Temps (s) pour sortir du sol, et pour s'y enfoncer à la fin.
const DUREE_SORTIE: float = 0.15
const DUREE_ENFONCEMENT: float = 0.6
const COULEUR_BASALTE := Color(0.22, 0.15, 0.13)
const COULEUR_LAVE := Color(1.0, 0.45, 0.08)

var rayon: float = 0.95
var duree: float = 8.0
## Le Roi des cendres qui l'a fait tomber.
var source: Ennemi = null

var temps: float = 0.0
var s_enfonce: bool = false
var collision: CollisionShape3D = null
# Ce qu'on voit (animé à la place du corps physique, qu'il vaut mieux ne pas déformer).
var visuel := Node3D.new()


# Pose un rocher dans « parent » (la salle), au point « lieu » (au sol).
static func creer(
	parent: Node, lieu: Vector3, nouveau_rayon: float, nouvelle_duree: float, lanceur: Ennemi
) -> RocherMeteore:
	if parent == null or not parent.is_inside_tree():
		return null
	var rocher := RocherMeteore.new()
	rocher.rayon = nouveau_rayon
	rocher.duree = nouvelle_duree
	rocher.source = lanceur if is_instance_valid(lanceur) else null
	rocher.top_level = true
	rocher.position = lieu
	parent.add_child(rocher)
	return rocher


func _ready() -> void:
	if source != null:
		add_to_group(Ennemi.GROUPE_EFFETS)
	# Sa forme pour la physique : un cylindre.
	var forme_physique := CylinderShape3D.new()
	forme_physique.radius = rayon
	forme_physique.height = HAUTEUR
	collision = CollisionShape3D.new()
	collision.shape = forme_physique
	collision.position.y = HAUTEUR / 2.0
	add_child(collision)
	add_child(visuel)
	# Ce qu'on voit : une colonne de basalte (style toon, avec un contour), plus étroite en haut,
	# tournée au hasard...
	var colonne := CylinderMesh.new()
	colonne.radial_segments = 6
	colonne.rings = 1
	colonne.bottom_radius = rayon * 1.05
	colonne.top_radius = rayon * 0.75
	colonne.height = HAUTEUR
	var basalte := StandardMaterial3D.new()
	basalte.albedo_color = COULEUR_BASALTE
	StyleToon.habiller(basalte)
	var corps := MeshInstance3D.new()
	corps.mesh = colonne
	corps.material_override = basalte
	corps.position.y = HAUTEUR / 2.0
	corps.rotation.y = randf() * TAU
	visuel.add_child(corps)
	# ... et son sommet, encore rouge de lave (il brille tout seul).
	var sommet := CylinderMesh.new()
	sommet.radial_segments = 6
	sommet.rings = 1
	sommet.bottom_radius = rayon * 0.7
	sommet.top_radius = rayon * 0.45
	sommet.height = 0.18
	var lave := StandardMaterial3D.new()
	lave.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lave.albedo_color = COULEUR_LAVE
	var braise := MeshInstance3D.new()
	braise.mesh = sommet
	braise.material_override = lave
	braise.position.y = HAUTEUR / 2.0 + 0.09
	corps.add_child(braise)
	# Il sort du sol d'un coup (un petit « pop »).
	visuel.scale = Vector3(1.0, 0.2, 1.0)
	create_tween().tween_property(visuel, "scale", Vector3.ONE, DUREE_SORTIE) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	temps += delta
	if s_enfonce or temps < duree:
		return
	# Le temps est passé : il ne bloque plus rien, et s'enfonce dans le sol.
	s_enfonce = true
	collision.set_deferred("disabled", true)
	var animation := create_tween()
	animation.tween_property(visuel, "position:y", -HAUTEUR, DUREE_ENFONCEMENT) \
		.set_ease(Tween.EASE_IN)
	animation.tween_callback(queue_free)
