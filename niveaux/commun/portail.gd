# portail.gd
# Un portail : quand le joueur entre dedans, il change de lieu.
# - PARTIE : depuis le hub, lance une nouvelle partie ;
# - HUB : revient au hub ;
# - SALLE : mène à la salle suivante de la partie (c'est la partie, qui
#   écoute le signal « franchi », qui décide quoi faire) ;
# - BAC_A_SABLE : mène à la salle d'essai.
# Area3D : une zone invisible qui détecte ce qui entre et sort,
# sans bloquer le passage.
# Un portail qui s'allume avec un délai (les portes de la partie) reste terne pendant ce
# délai, puis s'illumine. Si le joueur est déjà dessus quand il s'allume, il doit y
# RESTER une seconde (un anneau se remplit au sol) : pas de départ par accident.
class_name Portail
extends Area3D

# Émis quand le joueur entre dans le portail.
signal franchi

# Où mène le portail.
enum Destination { PARTIE, HUB, SALLE, BAC_A_SABLE }

# Temps (s) à rester sur un portail qui s'est allumé sous nos pieds.
const DUREE_RESTER: float = 1.0
# Lumière du socle et opacité du halo : portail terne (pas encore actif), puis allumé.
const LUMIERE_TERNE: float = 0.15
const LUMIERE_ALLUME: float = 1.5
const HALO_TERNE: float = 0.05
const HALO_ALLUME: float = 0.25

@export var destination: Destination = Destination.PARTIE
## Texte affiché au-dessus du portail.
@export_multiline var texte: String = "Commencer une partie"
## Couleur du portail.
@export var couleur: Color = Color(0.3, 0.85, 1)
## Si faux, le portail reste éteint jusqu'à ce qu'on l'active.
@export var actif_au_depart: bool = true
## Temps (s) avant que le portail fonctionne, une fois allumé (il reste terne pendant ce
## temps). Un joueur qui se trouve déjà dessus à ce moment-là doit y rester 1 seconde.
@export var delai_activation: float = 0.0

var actif: bool = false
var temps_avant_actif: float = 0.0
# Déjà utilisé (une seule fois).
var franchi_deja: bool = false
# Le joueur, s'il se trouvait déjà sur le portail avant qu'il s'allume (null sinon),
# et depuis combien de temps il y reste une fois le portail allumé.
var joueur_dessus: Node3D = null
var temps_dessus: float = 0.0
var materiau_socle := StandardMaterial3D.new()
var materiau_halo := StandardMaterial3D.new()
# L'anneau qui se remplit au sol quand il faut rester sur le portail.
var anneau_attente: MeshInstance3D = null

@onready var etiquette: Label3D = $Etiquette
@onready var socle: MeshInstance3D = $Socle
@onready var halo: MeshInstance3D = $Halo


func _ready() -> void:
	etiquette.text = texte
	_appliquer_couleur()
	_creer_anneau_attente()
	# Le signal « body_entered » est émis quand un corps physique entre dans la zone,
	# « body_exited » quand il en sort.
	body_entered.connect(_quand_un_corps_entre)
	body_exited.connect(_quand_un_corps_sort)
	if actif_au_depart:
		activer()
	else:
		desactiver()


func activer() -> void:
	visible = true
	temps_avant_actif = delai_activation
	actif = temps_avant_actif <= 0.0
	_montrer_allumage(1.0 if actif else 0.0)


func desactiver() -> void:
	actif = false
	visible = false
	temps_avant_actif = 0.0


func _physics_process(delta: float) -> void:
	# Compte à rebours avant que le portail fonctionne : il s'illumine peu à peu.
	if temps_avant_actif > 0.0:
		temps_avant_actif -= delta
		_montrer_allumage(1.0 - temps_avant_actif / maxf(delai_activation, 0.01))
		if temps_avant_actif <= 0.0:
			actif = true
	# Le joueur était déjà dessus : il doit y rester DUREE_RESTER secondes.
	if actif and joueur_dessus != null and not franchi_deja:
		temps_dessus += delta
		var remplissage := clampf(temps_dessus / DUREE_RESTER, 0.0, 1.0)
		anneau_attente.visible = true
		anneau_attente.scale = Vector3(remplissage, 1.0, remplissage)
		etiquette.text = "%s\n(reste dessus)" % texte
		if temps_dessus >= DUREE_RESTER:
			_franchir()


# De 0 (terne : pas encore actif) à 1 (allumé).
func _montrer_allumage(avancement: float) -> void:
	var a := clampf(avancement, 0.0, 1.0)
	materiau_socle.emission_energy_multiplier = lerpf(LUMIERE_TERNE, LUMIERE_ALLUME, a)
	materiau_socle.albedo_color = couleur.darkened(0.6 * (1.0 - a))
	materiau_halo.albedo_color = Color(couleur, lerpf(HALO_TERNE, HALO_ALLUME, a))


# Chaque portail a ses propres matériaux, pour pouvoir avoir sa propre couleur.
func _appliquer_couleur() -> void:
	materiau_socle.albedo_color = couleur
	materiau_socle.emission_enabled = true
	materiau_socle.emission = couleur
	materiau_socle.emission_energy_multiplier = 1.5
	socle.material_override = materiau_socle
	materiau_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_halo.cull_mode = BaseMaterial3D.CULL_DISABLED
	materiau_halo.albedo_color = Color(couleur.r, couleur.g, couleur.b, 0.25)
	halo.material_override = materiau_halo
	etiquette.modulate = couleur.lightened(0.4)


# Un anneau plat, de la couleur du portail, posé sur le socle ; caché au départ.
func _creer_anneau_attente() -> void:
	var forme := CylinderMesh.new()
	forme.top_radius = 1.0
	forme.bottom_radius = 1.0
	forme.height = 0.04
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.albedo_color = Color(couleur.lightened(0.5), 0.7)
	anneau_attente = MeshInstance3D.new()
	anneau_attente.mesh = forme
	anneau_attente.material_override = materiau
	anneau_attente.position.y = 0.12
	anneau_attente.visible = false
	add_child(anneau_attente)


func _quand_un_corps_entre(corps: Node3D) -> void:
	# On ne réagit qu'au joueur. (Coop : sur le serveur, les doublures des joueurs ne comptent pas,
	# seul l'hôte fait changer de salle, par le réseau.)
	if franchi_deja or not corps.is_in_group(&"joueur") or corps is JoueurDistant:
		return
	if actif:
		_franchir()
	else:
		# Pas encore allumé : on retient qu'il est dessus (voir _physics_process).
		joueur_dessus = corps
		temps_dessus = 0.0


# Le joueur sort du portail : l'attente est annulée.
func _quand_un_corps_sort(corps: Node3D) -> void:
	if corps != joueur_dessus:
		return
	joueur_dessus = null
	temps_dessus = 0.0
	anneau_attente.visible = false
	etiquette.text = texte


func _franchir() -> void:
	franchi_deja = true
	actif = false  # une seule fois
	anneau_attente.visible = false
	match destination:
		Destination.PARTIE:
			Jeu.commencer_partie()
		Destination.HUB:
			Jeu.aller_au_hub()
		Destination.SALLE:
			franchi.emit()
		Destination.BAC_A_SABLE:
			Jeu.aller_au_bac_a_sable()
