# visuel_arc.gd
# Dessine au sol, en transparence, la zone touchée par une attaque
# (une part de « camembert » devant le personnage).
# Sert au joueur (voir où frappe son coup) et aux ennemis (prévenir
# de leur attaque pour qu'on puisse l'esquiver).
class_name VisuelArc
extends MeshInstance3D

# Nombre de petits triangles qui forment l'arc (plus = plus arrondi).
const NB_SEGMENTS: int = 24

var materiau := StandardMaterial3D.new()
# Les formes déjà fabriquées, pour ne pas les recalculer à chaque fois.
# Clé : Vector2(portée, angle) -> valeur : la forme (ArrayMesh).
var formes_en_memoire: Dictionary = {}


func _ready() -> void:
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # pas d'ombre ni de lumière
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # transparence autorisée
	materiau.cull_mode = BaseMaterial3D.CULL_DISABLED  # visible des deux côtés
	material_override = materiau
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


# Affiche la zone de « attaque », avec une opacité de 0 (invisible) à 1 (opaque).
func montrer(attaque: Attaque, opacite: float) -> void:
	var cle := Vector2(attaque.portee, attaque.angle)
	if not formes_en_memoire.has(cle):
		formes_en_memoire[cle] = _fabriquer_forme(attaque.portee, attaque.angle)
	mesh = formes_en_memoire[cle]
	var couleur := attaque.couleur_affichee()
	couleur.a = opacite
	materiau.albedo_color = couleur
	visible = true


func cacher() -> void:
	visible = false


# Fabrique un arc de cercle plat, tourné vers l'avant (axe -Z).
func _fabriquer_forme(rayon: float, angle_degres: float) -> ArrayMesh:
	var sommets := PackedVector3Array()
	var demi_angle := deg_to_rad(angle_degres) / 2.0
	for i in NB_SEGMENTS:
		var a1 := lerpf(-demi_angle, demi_angle, float(i) / NB_SEGMENTS)
		var a2 := lerpf(-demi_angle, demi_angle, float(i + 1) / NB_SEGMENTS)
		# Un triangle : le centre, puis deux points sur le bord de l'arc.
		sommets.append(Vector3.ZERO)
		sommets.append(Vector3(-sin(a1), 0.0, -cos(a1)) * rayon)
		sommets.append(Vector3(-sin(a2), 0.0, -cos(a2)) * rayon)
	var tableaux := []
	tableaux.resize(Mesh.ARRAY_MAX)
	tableaux[Mesh.ARRAY_VERTEX] = sommets
	var forme := ArrayMesh.new()
	forme.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	return forme
