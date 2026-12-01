# nuee_chauves_souris.gd
# Une nuée de chauves-souris (formes simples) qui tournoient autour de leur centre :
# un petit corps sombre, deux yeux rouges et deux ailes qui battent.
# Le Vampire en crée une et la montre pendant son vol (voir vampire.gd).
# Tout est fabriqué par le code : aucun fichier à importer.
class_name NueeChauvesSouris
extends Node3D

## Nombre de chauves-souris.
@export var nombre: int = 12
## Distance au centre (au plus près, au plus loin).
@export var rayon_min: float = 0.45
@export var rayon_max: float = 1.15
## Hauteur au-dessus du sol (au plus bas, au plus haut).
@export var hauteur_min: float = 0.6
@export var hauteur_max: float = 1.7
## Battements d'ailes par seconde (environ).
@export var battements_par_seconde: float = 3.0

# Pour chaque chauve-souris, un dictionnaire : son nœud, ses deux ailes, et son vol
# (rayon, hauteur, angle de départ, vitesse, décalage).
var chauves_souris: Array[Dictionary] = []
var temps: float = 0.0


func _ready() -> void:
	var materiau_corps := StandardMaterial3D.new()
	materiau_corps.albedo_color = Color(0.13, 0.04, 0.08)
	var materiau_aile := StandardMaterial3D.new()
	materiau_aile.albedo_color = Color(0.3, 0.05, 0.1)
	var materiau_yeux := StandardMaterial3D.new()
	materiau_yeux.albedo_color = Color(1.0, 0.15, 0.1)
	materiau_yeux.emission_enabled = true
	materiau_yeux.emission = Color(1.0, 0.1, 0.05)
	materiau_yeux.emission_energy_multiplier = 2.0
	for i in nombre:
		chauves_souris.append(_creer_chauve_souris(i, materiau_corps, materiau_aile, materiau_yeux))


# _process : chaque image, les chauves-souris tournent, montent et descendent, et battent des ailes.
func _process(delta: float) -> void:
	if not visible:
		return
	temps += delta
	for chauve_souris in chauves_souris:
		var angle: float = chauve_souris["angle"] + chauve_souris["vitesse"] * temps
		var rayon: float = chauve_souris["rayon"]
		var phase: float = chauve_souris["phase"]
		var hauteur: float = chauve_souris["hauteur"] + sin(temps * 3.0 + phase) * 0.15
		var noeud: Node3D = chauve_souris["noeud"]
		noeud.position = Vector3(cos(angle) * rayon, hauteur, sin(angle) * rayon)
		# Elle regarde dans le sens où elle tourne (la tangente au cercle).
		noeud.rotation.y = PI - angle if chauve_souris["vitesse"] > 0.0 else -angle
		# Les ailes montent et descendent (sin : de -1 à 1, régulièrement).
		var battement := sin(temps * TAU * battements_par_seconde + phase) * 0.8
		(chauve_souris["aile_gauche"] as Node3D).rotation.z = battement
		(chauve_souris["aile_droite"] as Node3D).rotation.z = -battement


func _creer_chauve_souris(
	numero: int, materiau_corps: Material, materiau_aile: Material, materiau_yeux: Material
) -> Dictionary:
	var noeud := Node3D.new()
	add_child(noeud)
	# Le corps : une petite boîte, l'avant vers -Z (le « devant » dans Godot).
	_ajouter_boite(noeud, Vector3(0.11, 0.09, 0.2), Vector3.ZERO, materiau_corps)
	# Les deux yeux rouges, à l'avant.
	for cote: float in [-1.0, 1.0]:
		var place_oeil := Vector3(0.025 * cote, 0.02, -0.1)
		_ajouter_boite(noeud, Vector3(0.025, 0.025, 0.02), place_oeil, materiau_yeux)
	# Les ailes : chacune tourne autour d'un « pivot » placé au bord du corps.
	var aile_gauche := _creer_aile(noeud, -1.0, materiau_aile)
	var aile_droite := _creer_aile(noeud, 1.0, materiau_aile)
	# Chaque chauve-souris a son cercle, sa hauteur, sa vitesse (certaines tournent dans
	# l'autre sens) et son « décalage » pour ne pas battre des ailes toutes en même temps.
	var sens := 1.0 if numero % 3 != 0 else -1.0
	return {
		"noeud": noeud,
		"aile_gauche": aile_gauche,
		"aile_droite": aile_droite,
		"rayon": randf_range(rayon_min, rayon_max),
		"hauteur": randf_range(hauteur_min, hauteur_max),
		"angle": TAU * numero / float(nombre),
		"vitesse": randf_range(4.0, 7.0) * sens,
		"phase": randf() * TAU,
	}


# Une aile : un pivot au bord du corps, et une boîte plate qui part sur le côté.
func _creer_aile(corps: Node3D, cote: float, materiau: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(0.05 * cote, 0.0, 0.0)
	corps.add_child(pivot)
	_ajouter_boite(pivot, Vector3(0.18, 0.015, 0.16), Vector3(0.09 * cote, 0.0, 0.0), materiau)
	# Le bout de l'aile, plus petit et un peu en arrière : une silhouette de chauve-souris.
	_ajouter_boite(pivot, Vector3(0.12, 0.015, 0.1), Vector3(0.22 * cote, 0.0, 0.04), materiau)
	return pivot


func _ajouter_boite(
	parent: Node3D, taille: Vector3, position_boite: Vector3, materiau: Material
) -> void:
	var boite := MeshInstance3D.new()
	var forme := BoxMesh.new()
	forme.size = taille
	boite.mesh = forme
	boite.material_override = materiau
	boite.position = position_boite
	parent.add_child(boite)
