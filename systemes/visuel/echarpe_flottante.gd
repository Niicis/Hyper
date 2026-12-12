# echarpe_flottante.gd
# Un long pan d'écharpe qui flotte derrière le personnage (tenue « Ninja de l'ombre »,
# étape 242, demande du 08/12/2026 : 1,5 fois la longueur des capes des autres modèles).
# Ce nœud est posé dans le dos du personnage (sur l'os de la tête, dans modeles/tenues/ninja.tscn).
# Le pan est une suite de points (des « morceaux ») :
# - le premier suit ce nœud ;
# - chacun des autres veut se placer derrière le précédent (et un peu vers le bas), mais il le
#   rejoint avec du retard : quand le personnage court, le pan traîne derrière lui et ondule ;
#   à l'arrêt, il retombe doucement ;
# - chaque morceau garde toujours la même longueur (le pan ne s'étire pas).
# La forme (un ruban, visible des deux côtés) est refaite à chaque image avec ces points.
class_name EcharpeFlottante
extends Node3D

## Longueur du pan, dans la taille du FICHIER du modèle (la cape des modèles KayKit mesure 1,12 :
## 1,5 fois plus = 1,68). La taille du modèle (son échelle) est appliquée en plus.
@export var longueur: float = 1.68
## Largeur du ruban au départ et au bout (même unité).
@export var largeur_depart: float = 0.22
@export var largeur_bout: float = 0.16
## Nombre de morceaux (plus il y en a, plus le pan est souple).
@export var morceaux: int = 12
@export var couleur: Color = Color(0.8, 0.1, 0.12)
## Décalage de l'ondulation (deux pans qui ne bougent pas exactement pareil).
@export var phase: float = 0.0
## Rapidité avec laquelle un morceau rejoint sa place (plus petit = plus de retard, plus fluide).
@export var souplesse: float = 9.0

# Les points du pan, dans le monde (le premier = ce nœud).
var points: PackedVector3Array = PackedVector3Array()
var temps: float = 0.0
var position_avant: Vector3 = Vector3.ZERO
var forme: MeshInstance3D = null
var maillage := ImmediateMesh.new()
var materiau := StandardMaterial3D.new()


func _ready() -> void:
	# Il flotte même quand le jeu est en pause (aperçu d'une tenue dans un menu).
	process_mode = Node.PROCESS_MODE_ALWAYS
	materiau.albedo_color = couleur
	materiau.cull_mode = BaseMaterial3D.CULL_DISABLED
	StyleToon.rendre_toon(materiau)
	# Posé en code : on le montre au gardien des shaders (étape 210).
	GardeMateriaux.garder(materiau)
	forme = MeshInstance3D.new()
	forme.name = "Pan"
	forme.mesh = maillage
	forme.material_override = materiau
	forme.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# « top_level » : la forme ne suit pas ce nœud, ses points sont déjà donnés dans le monde.
	forme.top_level = true
	forme.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(forme)
	forme.global_transform = Transform3D.IDENTITY


func _process(delta: float) -> void:
	if not is_inside_tree():
		return
	temps += delta
	var echelle := global_basis.get_scale().x
	var morceau := longueur * echelle / maxi(morceaux, 1)
	var racine := global_position
	# Le personnage regarde vers +Z dans le fichier du modèle : son dos est vers -Z.
	var arriere := -global_basis.z.normalized()
	var droite := global_basis.x.normalized()
	# Sa vitesse (au sol) : plus il va vite, plus le pan est soulevé et ondule.
	var vitesse := (racine - position_avant) / maxf(delta, 0.001)
	position_avant = racine
	var vent := clampf(Vector2(vitesse.x, vitesse.z).length() / 6.0, 0.0, 1.0)
	# Première image, ou le personnage a été déplacé d'un coup (nouvelle salle) : on remet le pan
	# en place, pendu derrière lui.
	if points.size() != morceaux + 1 or points[1].distance_to(racine) > morceau * 3.0:
		_remettre_en_place(racine, arriere, morceau)
	points[0] = racine
	for i in range(1, morceaux + 1):
		var t := float(i) / morceaux
		var onde := sin(temps * (5.0 + 4.0 * vent) - i * 0.55 + phase) * (0.2 + 0.4 * vent) * t
		var voulue := (
			arriere * (0.55 + 0.6 * vent) + Vector3.DOWN * (0.9 - 0.7 * vent)
			+ droite * onde + Vector3.UP * absf(onde) * vent
		).normalized()
		var cible := points[i - 1] + voulue * morceau
		var point := points[i].lerp(cible, 1.0 - exp(-souplesse * delta))
		# Le morceau garde sa longueur.
		points[i] = points[i - 1] + (point - points[i - 1]).normalized() * morceau
	_dessiner(droite, echelle)


# Le pan pendu derrière le personnage (un peu en arrière, surtout vers le bas).
func _remettre_en_place(racine: Vector3, arriere: Vector3, morceau: float) -> void:
	points.resize(morceaux + 1)
	var direction := (arriere * 0.5 + Vector3.DOWN).normalized()
	for i in morceaux + 1:
		points[i] = racine + direction * morceau * i
	position_avant = racine


# Refait le ruban : deux sommets par point, de part et d'autre du pan (vers la droite du
# personnage), un peu tourné par l'ondulation.
func _dessiner(droite: Vector3, echelle: float) -> void:
	maillage.clear_surfaces()
	maillage.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var dernier := points.size() - 1
	for i in points.size():
		var t := float(i) / maxi(dernier, 1)
		var sens := (points[mini(i + 1, dernier)] - points[maxi(i - 1, 0)]).normalized()
		var cote := droite - sens * droite.dot(sens)
		if cote.length_squared() < 0.0001:
			# (Le pan va exactement vers la droite : on prend une autre direction de côté.)
			cote = Vector3.UP.cross(sens)
		cote = cote.normalized()
		if sens.is_zero_approx() or cote.is_zero_approx():
			continue
		cote = cote.rotated(sens, sin(temps * 3.0 - i * 0.4 + phase) * 0.5 * t)
		var demi := lerpf(largeur_depart, largeur_bout, t) * echelle / 2.0
		maillage.surface_set_normal(sens.cross(cote).normalized())
		maillage.surface_add_vertex(points[i] - cote * demi)
		maillage.surface_add_vertex(points[i] + cote * demi)
	maillage.surface_end()
