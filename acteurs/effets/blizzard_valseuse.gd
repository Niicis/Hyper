# blizzard_valseuse.gd
# Le BLIZZARD de la Valseuse de givre énervée (Glacier, étape 253) : un nœud posé sur elle.
# 1. ANNONCE : la neige se lève et file dans une direction (une flèche de texte le dit) ;
# 2. SOUFFLE : pendant « duree_souffle » secondes, le vent pousse le héros de CET appareil dans
#    cette direction (il peut lutter en marchant contre, ou se mettre derrière un mur de glace) ;
# 3. puis tout se calme.
# La Valseuse choisit quand et dans quel sens ; en coop, ses miroirs le reçoivent dans son état
# spécial (ValseuseGivre.etat_special) et chaque téléphone pousse son propre héros.
# Tout est fabriqué par le code.
class_name BlizzardValseuse
extends Node3D

enum Phase { CALME, ANNONCE, SOUFFLE }

# Les 4 sens possibles du vent (vers +x, +z, -x, -z), rangés par numéro (envoyé en coop).
const SENS: Array[Vector3] = [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
const FLECHES: Array[String] = ["→", "↓", "←", "↑"]
const COULEUR := Color(0.85, 0.95, 1.0)

## La vitesse (m/s) à laquelle le vent pousse le héros.
var force: float = 3.6

var phase: int = Phase.CALME
var numero_sens: int = 0
var neige: CPUParticles3D = null


func _ready() -> void:
	# Le vent souffle dans le repère de la salle (pas tourné avec la Valseuse).
	top_level = true
	_creer_la_neige()


# Change de phase (et de sens). Rien ne se passe si c'est déjà la même.
func changer(nouvelle_phase: int, nouveau_sens: int) -> void:
	if nouvelle_phase == phase and nouveau_sens == numero_sens:
		return
	var avant := phase
	phase = nouvelle_phase
	numero_sens = clampi(nouveau_sens, 0, SENS.size() - 1)
	var sens := SENS[numero_sens]
	neige.direction = sens
	neige.gravity = sens * (14.0 if phase == Phase.SOUFFLE else 5.0) + Vector3.DOWN * 0.5
	neige.emitting = phase != Phase.CALME
	if phase == Phase.ANNONCE and avant != Phase.ANNONCE:
		var texte := "Blizzard %s" % FLECHES[numero_sens]
		ChiffreDegats.afficher_texte(get_parent() as Node3D, texte, COULEUR)


# Placé au-dessus du sol de la salle (« sol » : la boîte du sol, vue de dessus).
func couvrir(sol: Rect2, hauteur_sol: float) -> void:
	var centre := sol.get_center()
	global_position = Vector3(centre.x, hauteur_sol + 1.5, centre.y)
	neige.emission_box_extents = Vector3(sol.size.x / 2.0, 1.2, sol.size.y / 2.0)


# Pendant le souffle : le héros de CET appareil est poussé (son recul est tenu à « force » dans
# le sens du vent ; le reste de son recul, un coup reçu par exemple, est gardé).
func pousser(delta: float) -> void:
	if phase != Phase.SOUFFLE:
		return
	var sens := SENS[numero_sens]
	for noeud in get_tree().get_nodes_in_group(Ennemi.GROUPE_CIBLES):
		var heros := noeud as Joueur
		if heros == null or heros.est_mort:
			continue
		# (Le recul du héros diminue tout seul de FREINAGE_RECUL par seconde : on le compense.)
		var manque := clampf(force - heros.recul.dot(sens), 0.0, force)
		heros.recul += sens * (manque + Joueur.FREINAGE_RECUL * delta)


func _creer_la_neige() -> void:
	var forme := QuadMesh.new()
	forme.size = Vector2(0.09, 0.09)
	forme.material = MateriauxEffets.materiau_lumineux(
		MateriauxEffets.image_ronde(), Color(COULEUR, 0.9), false, true
	)
	neige = CPUParticles3D.new()
	neige.mesh = forme
	neige.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Éteinte AVANT d'entrer dans l'arbre (sinon elle émet tout de suite).
	neige.emitting = false
	neige.amount = 160
	neige.lifetime = 1.6
	neige.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	neige.emission_box_extents = Vector3(8.0, 1.2, 8.0)
	neige.spread = 12.0
	neige.initial_velocity_min = 6.0
	neige.initial_velocity_max = 11.0
	neige.scale_amount_min = 0.6
	neige.scale_amount_max = 1.6
	add_child(neige)
