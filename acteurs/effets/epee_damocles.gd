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
	epee.degats = montant
	epee.delai = attente
	# top_level : elle ne suit pas les rotations de l'ennemi (on la place nous-mêmes).
	epee.top_level = true
	cible_visee.get_parent().add_child(epee)
	epee.global_position = cible_visee.global_position + Vector3.UP * HAUTEUR
	return epee


func _ready() -> void:
	# Le nœud est à la POINTE de l'épée ; la lame monte au-dessus, puis la garde, la poignée,
	# le pommeau et enfin le fil qui la retient.
	_preparer(materiau_lame, COULEUR_LAME)
	_preparer(materiau_rainure, COULEUR_RAINURE)
	# La pointe : un prisme (triangle) retourné pour pointer vers le bas.
	var pointe := PrismMesh.new()
	pointe.size = Vector3(0.16, 0.28, 0.04)
	var morceau_pointe := _ajouter_forme(pointe, Vector3(0.0, 0.14, 0.0), materiau_lame)
	morceau_pointe.rotation.z = PI
	# La lame, et sa rainure sombre au milieu (un peu plus épaisse pour dépasser des deux côtés).
	_ajouter_boite(Vector3(0.16, 0.95, 0.04), Vector3(0.0, 0.755, 0.0), materiau_lame)
	_ajouter_boite(Vector3(0.04, 0.85, 0.046), Vector3(0.0, 0.76, 0.0), materiau_rainure)
	# La garde dorée, avec une boule à chaque bout et une gemme rouge au centre.
	var materiau_garde := _preparer(StandardMaterial3D.new(), COULEUR_GARDE)
	_ajouter_boite(Vector3(0.56, 0.08, 0.1), Vector3(0.0, 1.27, 0.0), materiau_garde)
	for cote: float in [-1.0, 1.0]:
		_ajouter_forme(_boule(0.065), Vector3(0.3 * cote, 1.27, 0.0), materiau_garde)
	var materiau_gemme := _preparer(StandardMaterial3D.new(), COULEUR_GEMME)
	var gemme := _ajouter_forme(_boule(0.06), Vector3(0.0, 1.27, 0.0), materiau_gemme)
	gemme.scale = Vector3(1.0, 1.0, 1.1)  # elle dépasse un peu devant et derrière la garde
	# La poignée (un cylindre de cuir) et le pommeau doré.
	var poignee := CylinderMesh.new()
	poignee.top_radius = 0.035
	poignee.bottom_radius = 0.035
	poignee.height = 0.3
	var materiau_poignee := _preparer(StandardMaterial3D.new(), COULEUR_POIGNEE)
	_ajouter_forme(poignee, Vector3(0.0, 1.46, 0.0), materiau_poignee)
	_ajouter_forme(_boule(0.075), Vector3(0.0, 1.65, 0.0), materiau_garde)
	# Le fil qui la retient, au-dessus du pommeau.
	var materiau_fil := _preparer(StandardMaterial3D.new(), Color(0.9, 0.9, 0.9, 0.7))
	materiau_fil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fil = _ajouter_boite(Vector3(0.015, 2.5, 0.015), Vector3(0.0, 2.97, 0.0), materiau_fil)


# Règle un matériau : couleur unie, sans ombres ni lumière (bien visible partout).
func _preparer(materiau: StandardMaterial3D, couleur: Color) -> StandardMaterial3D:
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.albedo_color = couleur
	return materiau


func _boule(rayon: float) -> SphereMesh:
	var boule := SphereMesh.new()
	boule.radius = rayon
	boule.height = rayon * 2.0
	return boule


func _ajouter_boite(
	taille: Vector3, position_locale: Vector3, materiau: Material
) -> MeshInstance3D:
	var forme := BoxMesh.new()
	forme.size = taille
	return _ajouter_forme(forme, position_locale, materiau)


# Ajoute une forme (boîte, boule, cylindre...) à l'épée, à cette position.
func _ajouter_forme(
	forme: PrimitiveMesh, position_locale: Vector3, materiau: Material
) -> MeshInstance3D:
	var morceau := MeshInstance3D.new()
	forme.material = materiau
	morceau.mesh = forme
	morceau.position = position_locale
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


# Les dégâts sont fixes (pas de bonus de l'arme) : 100, comme écrit sur la carte.
func _frapper() -> void:
	var coup := Coup.new()
	coup.source = source if is_instance_valid(source) else null
	coup.degats = degats
	coup.direction = Vector3.DOWN
	cible.recevoir_coup(coup)
	Ressenti.quand_explosion()
	queue_free()
