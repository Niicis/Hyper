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

var cible: Ennemi = null
var source: Joueur = null
var degats: float = 100.0
var delai: float = 3.0
var temps: float = 0.0
var materiau_lame := StandardMaterial3D.new()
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
	# Lame (pointe en bas), garde et poignée : trois boîtes. Le nœud est à la POINTE.
	materiau_lame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_lame.albedo_color = COULEUR_LAME
	_ajouter_boite(Vector3(0.14, 1.2, 0.05), Vector3(0.0, 0.6, 0.0), materiau_lame)
	var materiau_garde := StandardMaterial3D.new()
	materiau_garde.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_garde.albedo_color = COULEUR_GARDE
	_ajouter_boite(Vector3(0.5, 0.08, 0.1), Vector3(0.0, 1.22, 0.0), materiau_garde)
	_ajouter_boite(Vector3(0.07, 0.3, 0.07), Vector3(0.0, 1.41, 0.0), materiau_garde)
	# Le fil qui la retient, au-dessus de la poignée.
	var materiau_fil := StandardMaterial3D.new()
	materiau_fil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_fil.albedo_color = Color(0.9, 0.9, 0.9, 0.7)
	materiau_fil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fil = _ajouter_boite(Vector3(0.015, 2.5, 0.015), Vector3(0.0, 2.8, 0.0), materiau_fil)


func _ajouter_boite(
	taille: Vector3, position_locale: Vector3, materiau: Material
) -> MeshInstance3D:
	var boite := MeshInstance3D.new()
	var forme := BoxMesh.new()
	forme.size = taille
	forme.material = materiau
	boite.mesh = forme
	boite.position = position_locale
	boite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(boite)
	return boite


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
