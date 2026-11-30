# visuel_arc.gd
# Dessine au sol, en transparence, la zone touchée par une attaque
# (une part de « camembert » devant le personnage).
# Sert au joueur (voir où frappe son coup) et aux ennemis (prévenir
# de leur attaque pour qu'on puisse l'esquiver). Pour une attaque qui fait
# avancer (une charge), on peut aussi dessiner le couloir parcouru.
class_name VisuelArc
extends MeshInstance3D

# Nombre de petits triangles qui forment l'arc (plus = plus arrondi).
const NB_SEGMENTS: int = 24

var materiau := StandardMaterial3D.new()
# Les formes déjà fabriquées, pour ne pas les recalculer à chaque fois.
# Clé : Vector3(portée, angle, longueur du couloir) -> valeur : la forme (ArrayMesh).
var formes_en_memoire: Dictionary = {}


func _ready() -> void:
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # pas d'ombre ni de lumière
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # transparence autorisée
	materiau.cull_mode = BaseMaterial3D.CULL_DISABLED  # visible des deux côtés
	material_override = materiau
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


# Affiche la zone de « attaque », avec une opacité de 0 (invisible) à 1 (opaque).
# avec_couloir : ajoute le couloir que l'attaque va parcourir (charge) ou tirer (projectile).
func montrer(attaque: Attaque, opacite: float, avec_couloir: bool = false) -> void:
	var couloir := attaque.longueur_couloir() if avec_couloir else 0.0
	# La clé : de quoi reconnaître une forme déjà fabriquée (arc ou rectangle).
	var cle: Variant = Vector3(attaque.portee, attaque.angle, couloir)
	if attaque.largeur_rectangle > 0.0:
		cle = Vector4(attaque.largeur_rectangle, attaque.portee, couloir, -1.0)
	if not formes_en_memoire.has(cle):
		if attaque.largeur_rectangle > 0.0:
			formes_en_memoire[cle] = _fabriquer_rectangle(attaque.largeur_rectangle, attaque.portee)
		else:
			formes_en_memoire[cle] = _fabriquer_forme(attaque.portee, attaque.angle, couloir)
	mesh = formes_en_memoire[cle]
	var couleur := attaque.couleur_affichee()
	couleur.a = opacite
	materiau.albedo_color = couleur
	visible = true


func cacher() -> void:
	visible = false


# Fabrique un arc de cercle plat, tourné vers l'avant (axe -Z),
# précédé d'un couloir rectangulaire si « longueur_couloir » est plus grand que 0.
func _fabriquer_forme(rayon: float, angle_degres: float, longueur_couloir: float) -> ArrayMesh:
	var sommets := PackedVector3Array()
	var demi_angle := deg_to_rad(angle_degres) / 2.0
	if longueur_couloir > 0.0:
		# Le couloir : un rectangle (2 triangles) aussi large que l'arc, devant le personnage.
		# L'arc est alors dessiné au bout du couloir, là où la charge s'arrête.
		var demi_largeur := rayon * sin(minf(demi_angle, PI / 2.0))
		var bout := -longueur_couloir
		sommets.append_array(PackedVector3Array([
			Vector3(-demi_largeur, 0.0, 0.0), Vector3(demi_largeur, 0.0, 0.0),
			Vector3(demi_largeur, 0.0, bout), Vector3(-demi_largeur, 0.0, 0.0),
			Vector3(demi_largeur, 0.0, bout), Vector3(-demi_largeur, 0.0, bout),
		]))
	var decalage := Vector3(0.0, 0.0, -longueur_couloir)
	for i in NB_SEGMENTS:
		var a1 := lerpf(-demi_angle, demi_angle, float(i) / NB_SEGMENTS)
		var a2 := lerpf(-demi_angle, demi_angle, float(i + 1) / NB_SEGMENTS)
		# Un triangle : le centre, puis deux points sur le bord de l'arc.
		sommets.append(decalage)
		sommets.append(decalage + Vector3(-sin(a1), 0.0, -cos(a1)) * rayon)
		sommets.append(decalage + Vector3(-sin(a2), 0.0, -cos(a2)) * rayon)
	var tableaux := []
	tableaux.resize(Mesh.ARRAY_MAX)
	tableaux[Mesh.ARRAY_VERTEX] = sommets
	var forme := ArrayMesh.new()
	forme.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	return forme


# Un rectangle plat devant le personnage (axe -Z) : « largeur » mètres de large,
# « profondeur » mètres de long.
func _fabriquer_rectangle(largeur: float, profondeur: float) -> ArrayMesh:
	var demi := largeur / 2.0
	var sommets := PackedVector3Array([
		Vector3(-demi, 0.0, 0.0), Vector3(demi, 0.0, 0.0), Vector3(demi, 0.0, -profondeur),
		Vector3(-demi, 0.0, 0.0), Vector3(demi, 0.0, -profondeur), Vector3(-demi, 0.0, -profondeur),
	])
	var tableaux := []
	tableaux.resize(Mesh.ARRAY_MAX)
	tableaux[Mesh.ARRAY_VERTEX] = sommets
	var forme := ArrayMesh.new()
	forme.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	return forme
