# epee_damocles.gd
# L'épée de Damoclès : une épée suspendue au-dessus d'un ennemi par un fil. Elle attend
# quelques secondes (en rougissant), puis tombe d'un coup et lui inflige de gros dégâts.
# Posée par l'amélioration « Épée de Damoclès » (amelioration_damocles.gd) :
# EpeeDamocles.suspendre(cible, joueur, degats, delai).
# Tout est fabriqué ici, en code : pas besoin de scène.
class_name EpeeDamocles
extends Node3D

# Hauteur de la pointe au-dessus des pieds de l'ennemi, avant la chute.
const HAUTEUR: float = 3.4
# Hauteur où la pointe s'arrête (le corps de l'ennemi).
const HAUTEUR_IMPACT: float = 0.9
const DUREE_CHUTE: float = 0.15
const COULEUR_LAME: Color = Color(0.85, 0.88, 0.95)
const COULEUR_MENACE: Color = Color(1.0, 0.25, 0.2)
const COULEUR_GARDE: Color = Color(0.95, 0.75, 0.3)
# La rainure au milieu de la lame (plus sombre), et sa couleur quand l'épée va tomber.
const COULEUR_RAINURE: Color = Color(0.5, 0.54, 0.62)
const COULEUR_RAINURE_MENACE: Color = Color(0.55, 0.05, 0.05)
const COULEUR_POIGNEE: Color = Color(0.32, 0.18, 0.1)
const COULEUR_GEMME: Color = Color(0.9, 0.1, 0.15)

# Partagés par toutes les épées (étape 273) : les formes (nom -> ArrayMesh) et les matériaux
# qui ne changent pas de couleur (nom -> matériau).
static var _formes: Dictionary = {}
static var _materiaux: Dictionary = {}

var cible: Ennemi = null
var source: Joueur = null
var degats: float = 100.0
var delai: float = 3.0
var temps: float = 0.0
var materiau_lame := StandardMaterial3D.new()
var materiau_rainure := StandardMaterial3D.new()
var fil: MeshInstance3D = null


# Suspend une épée au-dessus de « cible ». Elle tombe au bout de « delai » secondes.
static func suspendre(
	cible_visee: Ennemi, lanceur: Joueur, montant: float, attente: float
) -> EpeeDamocles:
	var epee := EpeeDamocles.new()
	epee.cible = cible_visee
	epee.source = lanceur
	# La carte « Épée de Damoclès 2 » (étape 276) : + 1 % par niveau neutre du joueur.
	epee.degats = montant * AmeliorationForceDamocles.facteur(lanceur)
	epee.delai = attente
	# top_level : elle ne suit pas les rotations de l'ennemi (on la place nous-mêmes).
	epee.top_level = true
	cible_visee.get_parent().add_child(epee)
	epee.global_position = cible_visee.global_position + Vector3.UP * HAUTEUR
	return epee


func _ready() -> void:
	# Le nœud est à la POINTE de l'épée ; la lame monte au-dessus, puis la garde, la poignée,
	# le pommeau et enfin le fil qui la retient. Étape 273 : les formes sont faites UNE fois
	# et partagées par toutes les épées (6 dessins par épée au lieu de 10).
	_preparer_les_formes()
	_preparer(materiau_lame, COULEUR_LAME)
	_preparer(materiau_rainure, COULEUR_RAINURE)
	_ajouter(_formes[&"lame"] as Mesh, materiau_lame)
	_ajouter(_formes[&"rainure"] as Mesh, materiau_rainure)
	for nom: StringName in [&"or", &"gemme", &"poignee"]:
		_ajouter(_formes[nom] as Mesh, _materiaux[nom] as Material)
	fil = _ajouter(_formes[&"fil"] as Mesh, _materiaux[&"fil"] as Material)


# Les formes de l'épée (nom -> forme) et les matériaux qui ne changent pas, faits une fois.
static func _preparer_les_formes() -> void:
	if not _formes.is_empty():
		return
	var pointe := PrismMesh.new()
	pointe.size = Vector3(0.16, 0.28, 0.04)
	# La pointe : un prisme (triangle) retourné pour pointer vers le bas, puis la lame.
	_formes[&"lame"] = _assembler([
		[pointe, Transform3D(Basis(Vector3.BACK, PI), Vector3(0.0, 0.14, 0.0))],
		[_boite(Vector3(0.16, 0.95, 0.04)), _place(Vector3(0.0, 0.755, 0.0))],
	])
	# La rainure sombre au milieu (un peu plus épaisse pour dépasser des deux côtés).
	_formes[&"rainure"] = _assembler([
		[_boite(Vector3(0.04, 0.85, 0.046)), _place(Vector3(0.0, 0.76, 0.0))],
	])
	# La garde dorée, une boule à chaque bout, et le pommeau doré.
	_formes[&"or"] = _assembler([
		[_boite(Vector3(0.56, 0.08, 0.1)), _place(Vector3(0.0, 1.27, 0.0))],
		[_boule(0.065), _place(Vector3(-0.3, 1.27, 0.0))],
		[_boule(0.065), _place(Vector3(0.3, 1.27, 0.0))],
		[_boule(0.075), _place(Vector3(0.0, 1.65, 0.0))],
	])
	# La gemme rouge au centre de la garde (elle dépasse un peu devant et derrière).
	_formes[&"gemme"] = _assembler([
		[_boule(0.06), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 1.1)), Vector3(0.0, 1.27, 0.0))],
	])
	# La poignée (un cylindre de cuir).
	var poignee := CylinderMesh.new()
	poignee.top_radius = 0.035
	poignee.bottom_radius = 0.035
	poignee.height = 0.3
	_formes[&"poignee"] = _assembler([[poignee, _place(Vector3(0.0, 1.46, 0.0))]])
	# Le fil qui la retient, au-dessus du pommeau.
	_formes[&"fil"] = _assembler([
		[_boite(Vector3(0.015, 2.5, 0.015)), _place(Vector3(0.0, 2.97, 0.0))],
	])
	_materiaux[&"or"] = _preparer(StandardMaterial3D.new(), COULEUR_GARDE)
	_materiaux[&"gemme"] = _preparer(StandardMaterial3D.new(), COULEUR_GEMME)
	_materiaux[&"poignee"] = _preparer(StandardMaterial3D.new(), COULEUR_POIGNEE)
	var materiau_fil := _preparer(StandardMaterial3D.new(), Color(0.9, 0.9, 0.9, 0.7))
	materiau_fil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materiaux[&"fil"] = materiau_fil


# Règle un matériau : couleur unie, sans ombres ni lumière (bien visible partout).
static func _preparer(materiau: StandardMaterial3D, couleur: Color) -> StandardMaterial3D:
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.albedo_color = couleur
	return materiau


static func _boule(rayon: float) -> SphereMesh:
	var boule := SphereMesh.new()
	boule.radius = rayon
	boule.height = rayon * 2.0
	boule.radial_segments = 12
	boule.rings = 6
	return boule


static func _boite(taille: Vector3) -> BoxMesh:
	var boite := BoxMesh.new()
	boite.size = taille
	return boite


static func _place(lieu: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, lieu)


# Une seule forme faite de plusieurs morceaux : [[forme simple, place], ...].
static func _assembler(morceaux: Array) -> ArrayMesh:
	var outil := SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	for morceau: Array in morceaux:
		outil.append_from(morceau[0] as Mesh, 0, morceau[1] as Transform3D)
	return outil.commit()


# Ajoute à l'épée un morceau (une forme partagée, avec ce matériau).
func _ajouter(forme: Mesh, materiau: Material) -> MeshInstance3D:
	var morceau := MeshInstance3D.new()
	morceau.mesh = forme
	morceau.material_override = materiau
	morceau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(morceau)
	return morceau


func _physics_process(delta: float) -> void:
	# L'ennemi est mort ou a disparu : l'épée disparaît aussi.
	if not is_instance_valid(cible) or cible.etat == Ennemi.Etat.MORT:
		queue_free()
		return
	temps += delta
	var dessus := cible.global_position + Vector3.UP * HAUTEUR
	if temps < delai:
		# Elle se balance doucement au bout de son fil, et rougit à l'approche de la chute.
		global_position = dessus
		rotation.z = sin(temps * 3.0) * 0.08
		materiau_lame.albedo_color = COULEUR_LAME.lerp(COULEUR_MENACE, temps / delai)
		materiau_rainure.albedo_color = COULEUR_RAINURE.lerp(COULEUR_RAINURE_MENACE, temps / delai)
		return
	# La chute : le fil a cédé.
	fil.visible = false
	rotation.z = 0.0
	var progression := clampf((temps - delai) / DUREE_CHUTE, 0.0, 1.0)
	var impact := cible.global_position + Vector3.UP * HAUTEUR_IMPACT
	# progression² : elle accélère en tombant.
	global_position = dessus.lerp(impact, progression * progression)
	if progression >= 1.0:
		_frapper()


# Les dégâts sont fixes (pas de bonus de l'arme) : 100, comme écrit sur la carte (+ Damoclès 2).
func _frapper() -> void:
	var coup := Coup.new()
	coup.source = source if is_instance_valid(source) else null
	coup.degats = degats
	coup.direction = Vector3.DOWN
	cible.recevoir_coup(coup)
	Ressenti.quand_explosion()
	queue_free()
