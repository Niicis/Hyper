# maree_lave.gd
# La Marée de lave du Roi des cendres (Volcan, étape 240) : la MOITIÉ de la salle où se tient
# le joueur devient rouge (elle clignote : il faut changer de côté !), puis se couvre de lave
# pendant quelques secondes. Toutes les « intervalle » secondes, la lave blesse et brûle le
# joueur et ses alliés qui sont dedans (pas pendant une roulade). Le Roi, lui, ne craint rien.
# Elle est dans le groupe des effets de sa « source » : elle disparaît si le Roi est vaincu.
# Tout est fabriqué par le code (une nappe plate et des braises).
class_name MareeLave
extends Node3D

const INTERVALLE: float = 0.5
# La nappe est posée un peu au-dessus du sol (au-dessus des dalles du décor).
const HAUTEUR_NAPPE: float = 0.08
const DUREE_EFFACEMENT: float = 0.5
const COULEUR_ANNONCE := Color(1.0, 0.12, 0.05)
const COULEUR_LAVE := Color(1.0, 0.38, 0.05)

## Le Roi des cendres (ses dégâts dans le temps suivent les siens).
var source: Ennemi = null
## L'élément de la lave (le feu : chaque passage pose une Brûlure).
var element: Element = null
## La zone couverte, vue de dessus (x et z, dans le monde).
var zone: Rect2 = Rect2()
## La hauteur du sol (y).
var hauteur_sol: float = 0.0
var duree_annonce: float = 2.0
var duree: float = 6.0
## Dégâts de chaque passage (toutes les « intervalle » secondes).
var degats: float = 8.0

var temps: float = 0.0
var temps_avant_degats: float = 0.0
var materiau := StandardMaterial3D.new()
var braises: CPUParticles3D = null


func _ready() -> void:
	if source != null:
		add_to_group(Ennemi.GROUPE_EFFETS)
	top_level = true
	position = Vector3(zone.get_center().x, hauteur_sol + HAUTEUR_NAPPE, zone.get_center().y)
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.albedo_color = Color(COULEUR_ANNONCE, 0.2)
	var forme := BoxMesh.new()
	forme.size = Vector3(zone.size.x, 0.02, zone.size.y)
	var nappe := MeshInstance3D.new()
	nappe.mesh = forme
	nappe.material_override = materiau
	nappe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nappe)
	_ajouter_braises()


func _physics_process(delta: float) -> void:
	temps += delta
	if temps < duree_annonce:
		# L'annonce : du rouge qui clignote de plus en plus vite.
		var avancement := temps / maxf(duree_annonce, 0.01)
		var clignotement := 0.5 + 0.5 * sin(temps * (6.0 + 14.0 * avancement))
		materiau.albedo_color = Color(COULEUR_ANNONCE, 0.15 + 0.25 * clignotement)
		return
	var dans_la_lave := temps - duree_annonce
	if not braises.emitting:
		braises.emitting = true
	# La lave palpite, puis s'efface à la fin.
	var fin := clampf((dans_la_lave - (duree - DUREE_EFFACEMENT)) / DUREE_EFFACEMENT, 0.0, 1.0)
	materiau.albedo_color = Color(COULEUR_LAVE, (0.72 + 0.08 * sin(temps * 4.0)) * (1.0 - fin))
	if dans_la_lave >= duree:
		queue_free()
		return
	temps_avant_degats -= delta
	if temps_avant_degats <= 0.0 and fin <= 0.0:
		temps_avant_degats = INTERVALLE
		_bruler()


# Blesse et brûle le joueur et ses alliés qui sont dans la lave.
func _bruler() -> void:
	if element == null or element.statut == null:
		return
	var lanceur: Ennemi = source if is_instance_valid(source) else null
	for groupe: StringName in [Ennemi.GROUPE_CIBLES, Ennemi.GROUPE_ALLIES]:
		for noeud in get_tree().get_nodes_in_group(groupe):
			var cible := noeud as Node3D
			if cible == null:
				continue
			if not zone.has_point(Vector2(cible.global_position.x, cible.global_position.z)):
				continue
			if cible.has_method("peut_etre_touche") and not cible.call("peut_etre_touche"):
				continue
			# Des dégâts « dans le temps » (sans recul) : comme une brûlure, multipliés par la
			# difficulté du Roi chez le joueur.
			if cible.has_method("subir_degats_statut"):
				cible.call("subir_degats_statut", degats, element.statut, lanceur)
			var statuts := cible.get("statuts") as Statuts
			if statuts != null:
				statuts.appliquer(element.statut, lanceur, element)


# Des braises qui montent de la lave (elles ne commencent qu'avec la lave).
func _ajouter_braises() -> void:
	braises = CPUParticles3D.new()
	var forme := QuadMesh.new()
	forme.size = Vector2(0.16, 0.16)
	forme.material = MateriauxEffets.materiau_lumineux(
		MateriauxEffets.image_ronde(), Color(1.0, 0.55, 0.15, 0.9), true, true
	)
	braises.mesh = forme
	braises.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Placé et éteint AVANT d'entrer dans l'arbre (sinon il émet tout de suite).
	braises.emitting = false
	braises.amount = 40
	braises.lifetime = 1.2
	braises.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	braises.emission_box_extents = Vector3(zone.size.x / 2.0, 0.05, zone.size.y / 2.0)
	braises.direction = Vector3.UP
	braises.spread = 25.0
	braises.gravity = Vector3(0.0, 1.0, 0.0)
	braises.initial_velocity_min = 0.5
	braises.initial_velocity_max = 1.5
	add_child(braises)
