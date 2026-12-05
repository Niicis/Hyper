# visuel_arc.gd
# Dessine au sol, en transparence, la zone touchée par une attaque
# (une part de « camembert » devant le personnage).
# Sert au joueur (voir où frappe son coup) et aux ennemis (prévenir
# de leur attaque pour qu'on puisse l'esquiver). Pour une attaque qui fait
# avancer (une charge), on peut aussi dessiner le couloir parcouru.
# Étape 209 : la zone peut être agrandie (« echelle », Surcharge du joueur) et s'illuminer
# de petits éclairs (electrifier()).
class_name VisuelArc
extends MeshInstance3D

# Nombre de petits triangles qui forment l'arc (plus = plus arrondi).
const NB_SEGMENTS: int = 24
# Les petits éclairs : un toutes les INTERVALLE_PETITS_ECLAIRS secondes, et quelques-uns d'un
# coup quand la zone apparaît ; leur longueur (en mètres, au hasard entre x et y).
const INTERVALLE_PETITS_ECLAIRS: float = 0.04
const PETITS_ECLAIRS_AU_DEBUT: int = 4
const LONGUEUR_PETIT_ECLAIR := Vector2(0.4, 1.0)

var materiau := StandardMaterial3D.new()
# Les formes déjà fabriquées, pour ne pas les recalculer à chaque fois.
# Clé : Vector3(portée, angle, longueur du couloir) -> valeur : la forme (ArrayMesh).
var formes_en_memoire: Dictionary = {}
# La couleur des petits éclairs (transparente : pas d'éclairs).
var couleur_eclairs := Color.TRANSPARENT
var attente_petit_eclair: float = 0.0
# Vrai tant que la zone est montrée avec ses éclairs (pour la salve du début).
var eclairs_en_cours: bool = false
# La zone montrée (pour placer les éclairs dedans) : portée, angle, largeur (rectangle).
var portee_montree: float = 0.0
var angle_montre: float = 0.0
var largeur_montree: float = 0.0


func _ready() -> void:
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # pas d'ombre ni de lumière
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # transparence autorisée
	materiau.cull_mode = BaseMaterial3D.CULL_DISABLED  # visible des deux côtés
	material_override = materiau
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	# Pas d'éclairs au départ : _process() ne sert à rien.
	set_process(false)


# Affiche la zone de « attaque », avec une opacité de 0 (invisible) à 1 (opaque).
# avec_couloir : ajoute le couloir que l'attaque va parcourir (charge) ou tirer (projectile).
# echelle : la zone est agrandie d'autant (2 pendant la Surcharge du joueur) ; la forme n'est
# pas refaite, le nœud est simplement « étiré » à plat (scale sur X et Z).
func montrer(attaque: Attaque, opacite: float, avec_couloir: bool = false, echelle := 1.0) -> void:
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
	scale = Vector3(echelle, 1.0, echelle)
	portee_montree = attaque.portee
	angle_montre = attaque.angle
	largeur_montree = attaque.largeur_rectangle
	var couleur := attaque.couleur_affichee()
	couleur.a = opacite
	if couleur_eclairs.a > 0.0:
		# Électrifiée : la zone prend la couleur des éclairs, éclaircie, et clignote un peu
		# (une opacité un peu différente à chaque image).
		couleur = couleur.lerp(couleur_eclairs.lerp(Color.WHITE, 0.35), 0.7)
		couleur.a = minf(opacite * randf_range(1.2, 1.8), 0.85)
	materiau.albedo_color = couleur
	visible = true


func cacher() -> void:
	visible = false


# La zone s'illumine de petits éclairs de cette couleur chaque fois qu'elle est montrée
# (Surcharge). Color.TRANSPARENT (ou une couleur d'opacité 0) : plus d'éclairs.
# À appeler AVANT montrer().
func electrifier(couleur: Color) -> void:
	couleur_eclairs = couleur
	# Plus d'éclairs : la prochaine fois, la salve du début repartira.
	if couleur.a <= 0.0:
		eclairs_en_cours = false
	set_process(couleur.a > 0.0)


# Les petits éclairs : une salve quand la zone apparaît, puis un à intervalles réguliers
# tant qu'elle est visible.
func _process(delta: float) -> void:
	if not visible or couleur_eclairs.a <= 0.0:
		eclairs_en_cours = false
		return
	if not eclairs_en_cours:
		eclairs_en_cours = true
		attente_petit_eclair = INTERVALLE_PETITS_ECLAIRS
		for i in PETITS_ECLAIRS_AU_DEBUT:
			_petit_eclair()
	attente_petit_eclair -= delta
	while attente_petit_eclair <= 0.0:
		attente_petit_eclair += INTERVALLE_PETITS_ECLAIRS
		_petit_eclair()


# Un petit éclair qui part d'un point au hasard de la zone, au ras du sol, et file un peu plus
# loin (en montant un peu). Ajouté à la scène (pas à la zone : il ne doit pas disparaître
# avec elle quand elle se cache).
func _petit_eclair() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var point := Vector3.ZERO
	if largeur_montree > 0.0:
		point = Vector3(
			randf_range(-largeur_montree, largeur_montree) / 2.0, 0.0, -randf() * portee_montree
		)
	else:
		# Un angle au hasard dans l'arc ; la racine carrée répartit les points sur toute la
		# surface (sinon ils seraient serrés près du centre).
		var demi_angle := deg_to_rad(angle_montre) / 2.0
		var angle := randf_range(-demi_angle, demi_angle)
		point = Vector3(-sin(angle), 0.0, -cos(angle)) * portee_montree * sqrt(randf())
	# to_global() tient compte de la position, de l'orientation et de l'échelle de la zone.
	var depart := to_global(point) + Vector3(0.0, 0.05, 0.0)
	var direction := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	var longueur := randf_range(LONGUEUR_PETIT_ECLAIR.x, LONGUEUR_PETIT_ECLAIR.y)
	var arrivee := depart + direction * longueur + Vector3(0.0, randf_range(0.05, 0.4), 0.0)
	TraitLumineux.petit_eclair(scene, depart, arrivee, couleur_eclairs)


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
