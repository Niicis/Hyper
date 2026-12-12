# aura_buddy.gd
# Buddy au niveau 3 (niveau neutre 28 depuis l'étape 264 ; étape 249, demande du 10/12/2026) :
# - il devient GÉANT : 1,5 fois la taille du héros (taille_voulue(), lue par Buddy._taille()) ;
#   sa barre de vie, son nom et sa forme de collision suivent (rapport_de_taille()) ;
# - une AURA l'entoure, qui dépend de son évolution (AmeliorationEvolutionBuddy.style_aura et
#   couleur_aura) : flammes qui montent (Puissance), bulles de vie (Vigueur), vent qui tourne
#   (Agilité), éclats d'arcanes en orbite (Concentration). Sans évolution : des éclats dorés.
# Son 3e coup (l'Écrasement) vient avec le niveau 3 (Buddy._coups_debloques()).
# (buddy.gd approche 1000 lignes : ce qui concerne le niveau 3 vit ici.)
class_name AuraBuddy
extends Node3D

enum Style { FLAMMES, VIE, VENT, ARCANES }

## Le niveau de Buddy qui le rend géant.
const NIVEAU: int = 3
## Sa taille à l'écran au niveau 3, par rapport à celle du héros.
const FACTEUR_TAILLE: float = 1.5
## La taille à l'écran d'un Buddy évolué (échelle des fiches buddy_*.tres, environ 0,72) : c'est
## pour elle que sont réglées sa barre de vie et sa collision (Buddy.HAUTEUR_BARRE_EVOLUE...).
const TAILLE_EVOLUE: float = 0.72
const NOM_NOEUD: String = "AuraBuddy"
## Rayon (m) de l'anneau au sol, pour un Buddy évolué (grandit avec lui).
const RAYON_ANNEAU: float = 0.75
const COULEUR_SANS_EVOLUTION: Color = Color(1.0, 0.85, 0.4)

var buddy: Buddy
var evolution_montree: AmeliorationEvolutionBuddy = null
var anneau: MeshInstance3D
var materiau_anneau: StandardMaterial3D
var particules: CPUParticles3D
var style: Style = Style.ARCANES
var couleur: Color = COULEUR_SANS_EVOLUTION
var deja_construite: bool = false


# Appelée par Buddy quand il change de niveau : au niveau 3, il reçoit son aura (une seule fois).
static func verifier(le_buddy: Buddy) -> void:
	if le_buddy.niveau < NIVEAU or le_buddy.has_node(NOM_NOEUD):
		return
	var aura := AuraBuddy.new()
	aura.name = NOM_NOEUD
	aura.buddy = le_buddy
	le_buddy.add_child(aura)


# L'échelle de son support (pivot) pour qu'il mesure 1,5 fois le héros à l'écran.
# « fiche » : la fiche de son modèle (son échelle compte aussi).
static func taille_voulue(le_buddy: Buddy, fiche: DescriptionModele) -> float:
	var echelle := 1.0
	if fiche != null and le_buddy.modele_anime != null:
		echelle = maxf(fiche.echelle, 0.01)
	return FACTEUR_TAILLE * _taille_du_heros(le_buddy) / echelle


# Combien de fois il est plus grand qu'un Buddy évolué (1 avant le niveau 3) : sa barre de vie,
# son nom, ses statuts et sa collision sont placés d'après ça.
static func rapport_de_taille(le_buddy: Buddy) -> float:
	if le_buddy.niveau < NIVEAU:
		return 1.0
	return FACTEUR_TAILLE * _taille_du_heros(le_buddy) / TAILLE_EVOLUE


# La taille du héros à l'écran : l'échelle de la fiche de sa tenue (0,82 pour le chevalier).
static func _taille_du_heros(le_buddy: Buddy) -> float:
	var joueur := le_buddy.joueur
	if joueur != null and joueur.modele_anime != null and joueur.modele != null:
		return joueur.modele.echelle
	return 0.82


func _ready() -> void:
	_construire()


# Construit l'aura selon l'évolution du moment (et la refait si elle change).
func _construire() -> void:
	evolution_montree = buddy.evolution
	style = Style.ARCANES
	couleur = COULEUR_SANS_EVOLUTION
	if evolution_montree != null:
		style = evolution_montree.style_aura as Style
		couleur = evolution_montree.couleur_aura
	if is_instance_valid(anneau):
		anneau.queue_free()
	if is_instance_valid(particules):
		particules.queue_free()
	_poser_l_anneau()
	_poser_les_particules()
	if deja_construite:
		particules.emitting = true
	deja_construite = true


# Un anneau lumineux au sol, qui respire doucement.
func _poser_l_anneau() -> void:
	var plan := PlaneMesh.new()
	plan.size = Vector2.ONE * RAYON_ANNEAU * 2.0 / MateriauxEffets.PLACE_ANNEAU
	materiau_anneau = MateriauxEffets.materiau_lumineux(
		MateriauxEffets.image_anneau(), Color(couleur, 0.55), true, false
	)
	GardeMateriaux.garder(materiau_anneau)
	plan.material = materiau_anneau
	anneau = MeshInstance3D.new()
	anneau.mesh = plan
	anneau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anneau.position.y = 0.04
	add_child(anneau)


# Les particules, selon le style. Placées et éteintes AVANT d'entrer dans l'arbre.
func _poser_les_particules() -> void:
	particules = CPUParticles3D.new()
	particules.emitting = false
	particules.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	particules.emission_ring_axis = Vector3.UP
	particules.emission_ring_height = 0.05
	particules.direction = Vector3.UP
	particules.spread = 12.0
	var taille_point := 0.16
	match style:
		Style.FLAMMES:
			# Des braises qui montent vite autour de lui (elles restent derrière s'il court).
			particules.local_coords = false
			particules.amount = 22
			particules.lifetime = 0.9
			particules.emission_ring_radius = RAYON_ANNEAU * 0.9
			particules.emission_ring_inner_radius = RAYON_ANNEAU * 0.4
			particules.gravity = Vector3(0.0, 2.5, 0.0)
			particules.initial_velocity_min = 0.6
			particules.initial_velocity_max = 1.4
		Style.VIE:
			# De grosses bulles vertes qui montent lentement.
			particules.local_coords = false
			particules.amount = 12
			particules.lifetime = 1.8
			particules.emission_ring_radius = RAYON_ANNEAU
			particules.emission_ring_inner_radius = RAYON_ANNEAU * 0.5
			particules.gravity = Vector3(0.0, 0.6, 0.0)
			particules.initial_velocity_min = 0.3
			particules.initial_velocity_max = 0.6
			taille_point = 0.24
		Style.VENT:
			# Des filets de vent qui tournent vite autour de lui (le nœud tourne : voir _process).
			particules.local_coords = true
			particules.amount = 26
			particules.lifetime = 0.7
			particules.emission_ring_radius = RAYON_ANNEAU * 1.1
			particules.emission_ring_inner_radius = RAYON_ANNEAU * 0.9
			particules.gravity = Vector3.ZERO
			particules.initial_velocity_min = 0.8
			particules.initial_velocity_max = 1.8
			taille_point = 0.12
		Style.ARCANES:
			# Des éclats qui flottent en orbite à mi-hauteur (le nœud tourne lentement).
			particules.local_coords = true
			particules.amount = 14
			particules.lifetime = 1.4
			particules.position.y = 0.5
			particules.emission_ring_radius = RAYON_ANNEAU
			particules.emission_ring_inner_radius = RAYON_ANNEAU * 0.85
			particules.gravity = Vector3.ZERO
			particules.initial_velocity_min = 0.05
			particules.initial_velocity_max = 0.25
			taille_point = 0.2
	var point := QuadMesh.new()
	point.size = Vector2.ONE * taille_point
	var materiau := MateriauxEffets.materiau_lumineux(
		MateriauxEffets.image_ronde(), couleur, true, true
	)
	GardeMateriaux.garder(materiau)
	point.material = materiau
	particules.mesh = point
	particules.scale_amount_min = 0.6
	particules.scale_amount_max = 1.2
	# Elles s'effacent en fin de vie.
	var effacement := Gradient.new()
	effacement.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	particules.color_ramp = effacement
	add_child(particules)


func _process(delta: float) -> void:
	if not is_instance_valid(buddy):
		return
	# Il a évolué depuis (ou changé d'évolution) : on refait l'aura à ses couleurs.
	if buddy.evolution != evolution_montree:
		_construire()
	# K.O. : son modèle est caché, son aura aussi.
	var montree := buddy.pivot != null and buddy.pivot.visible
	if visible != montree:
		visible = montree
		particules.emitting = montree
	if not visible:
		return
	# L'aura grandit avec lui (il est géant au niveau 3).
	var taille := AuraBuddy.rapport_de_taille(buddy)
	scale = Vector3.ONE * taille
	# L'anneau respire ; le vent et les arcanes tournent autour de lui.
	var instant := Time.get_ticks_msec() / 1000.0
	materiau_anneau.albedo_color.a = 0.4 + 0.2 * sin(instant * 3.0)
	if style == Style.VENT:
		particules.rotation.y += 7.0 * delta
	elif style == Style.ARCANES:
		particules.rotation.y += 1.2 * delta
	if not particules.emitting:
		particules.emitting = true
