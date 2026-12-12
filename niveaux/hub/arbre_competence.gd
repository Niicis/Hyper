# arbre_competence.gd (étape 327)
# L'arbre de compétence du hub : un vieil arbre magique (modèle choisi par Nicolas le 12/12/2026).
# Pour l'instant c'est un DÉCOR : il ne fait rien quand on s'approche (ce qu'il fera en jeu sera
# décidé plus tard). À ses branches pendent des orbes de compétence, une par élément, qui
# flottent doucement ; autour, un cercle de pierres runiques et un anneau lumineux au sol.
# Formes : outils/modeles/construire_effets.py (arbre_tronc, arbre_feuillage, arbre_pierres).
class_name ArbreCompetence
extends Node3D

const FORME_TRONC: Mesh = preload("res://modeles/effets/arbre_tronc.obj")
const FORME_FEUILLAGE: Mesh = preload("res://modeles/effets/arbre_feuillage.obj")
const FORME_PIERRES: Mesh = preload("res://modeles/effets/arbre_pierres.obj")
# Où pendent les orbes (bout des branches, dans le repère de l'arbre), et leurs couleurs :
# feu, eau, foudre, vent et neutre (les couleurs des éléments du jeu).
const ORBES: Array[Vector3] = [
	Vector3(1.34, 2.23, -0.27), Vector3(0.02, 2.51, -0.9), Vector3(-1.33, 2.57, -0.29),
	Vector3(-0.84, 2.08, 0.72), Vector3(0.81, 2.42, 0.74),
]
const COULEURS: Array[Color] = [
	Color(1, 0.42, 0.12), Color(0.3, 0.6, 1), Color(0.7, 0.6, 1), Color(0.7, 1, 0.85),
	Color(1, 0.9, 0.55),
]
const COULEUR_RUNES: Color = Color(0.6, 0.9, 1.0)
# Rayon (m) du tronc, qui bloque le passage.
const RAYON_TRONC: float = 0.45

var orbes: Array[Node3D] = []
var temps: float = 0.0


func _ready() -> void:
	_poser(FORME_TRONC, _toon(Color(0.36, 0.25, 0.18)))
	_poser(FORME_FEUILLAGE, _toon(Color(0.3, 0.58, 0.56)))
	_poser(FORME_PIERRES, _toon(Color(0.58, 0.58, 0.62)))
	var anneau := TorusMesh.new()
	anneau.inner_radius = 1.25
	anneau.outer_radius = 1.33
	_poser(anneau, _lumineux(COULEUR_RUNES)).position.y = 0.03
	for i in ORBES.size():
		_suspendre_une_orbe(ORBES[i], COULEURS[i])
	_bloquer_le_tronc()


func _process(delta: float) -> void:
	temps += delta
	for i in orbes.size():
		orbes[i].position.y = ORBES[i].y + sin(temps * 1.6 + i * 1.3) * 0.06


func _suspendre_une_orbe(lieu: Vector3, couleur: Color) -> void:
	var fil := CylinderMesh.new()
	fil.top_radius = 0.012
	fil.bottom_radius = 0.012
	fil.height = 0.5
	_poser(fil, _toon(Color(0.8, 0.75, 0.5))).position = lieu + Vector3(0.0, 0.4, 0.0)
	var boule := SphereMesh.new()
	boule.radius = 0.2
	boule.height = 0.4
	var orbe := _poser(boule, _lumineux(couleur))
	orbe.position = lieu
	orbes.append(orbe)


func _poser(forme: Mesh, materiau: Material) -> MeshInstance3D:
	var morceau := MeshInstance3D.new()
	morceau.mesh = forme
	morceau.material_override = materiau
	add_child(morceau)
	return morceau


func _toon(couleur: Color) -> StandardMaterial3D:
	var materiau := StandardMaterial3D.new()
	materiau.albedo_color = couleur
	StyleToon.habiller(materiau)
	return materiau


func _lumineux(couleur: Color) -> StandardMaterial3D:
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.albedo_color = couleur
	return materiau


func _bloquer_le_tronc() -> void:
	var obstacle := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var forme := CylinderShape3D.new()
	forme.radius = RAYON_TRONC
	forme.height = 3.0
	collision.shape = forme
	collision.position.y = 1.5
	obstacle.add_child(collision)
	add_child(obstacle)
