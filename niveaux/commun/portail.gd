# portail.gd
# Un portail : quand le joueur entre dedans, il change de lieu.
# - PARTIE : depuis le hub, lance une nouvelle partie ;
# - HUB : revient au hub ;
# - SALLE : mène à la salle suivante de la partie (c'est la partie, qui
#   écoute le signal « franchi », qui décide quoi faire) ;
# - BAC_A_SABLE : mène à la salle d'essai.
# Area3D : une zone invisible qui détecte ce qui entre et sort,
# sans bloquer le passage.
class_name Portail
extends Area3D

# Émis quand le joueur entre dans le portail.
signal franchi

# Où mène le portail.
enum Destination { PARTIE, HUB, SALLE, BAC_A_SABLE }

@export var destination: Destination = Destination.PARTIE
## Texte affiché au-dessus du portail.
@export_multiline var texte: String = "Commencer une partie"
## Couleur du portail.
@export var couleur: Color = Color(0.3, 0.85, 1)
## Si faux, le portail reste éteint jusqu'à ce qu'on l'active.
@export var actif_au_depart: bool = true
## Temps (s) avant que le portail fonctionne, une fois allumé. Un joueur qui se trouve
## déjà dedans à ce moment-là devra en sortir puis y revenir (pas de départ par accident).
@export var delai_activation: float = 0.0

var actif: bool = false
var temps_avant_actif: float = 0.0

@onready var etiquette: Label3D = $Etiquette
@onready var socle: MeshInstance3D = $Socle
@onready var halo: MeshInstance3D = $Halo


func _ready() -> void:
	etiquette.text = texte
	_appliquer_couleur()
	# Le signal « body_entered » est émis quand un corps physique entre dans la zone.
	body_entered.connect(_quand_un_corps_entre)
	if actif_au_depart:
		activer()
	else:
		desactiver()


func activer() -> void:
	visible = true
	temps_avant_actif = delai_activation
	actif = temps_avant_actif <= 0.0


func desactiver() -> void:
	actif = false
	visible = false
	temps_avant_actif = 0.0


func _physics_process(delta: float) -> void:
	# Compte à rebours avant que le portail fonctionne.
	if temps_avant_actif > 0.0:
		temps_avant_actif -= delta
		if temps_avant_actif <= 0.0:
			actif = true


# Chaque portail a ses propres matériaux, pour pouvoir avoir sa propre couleur.
func _appliquer_couleur() -> void:
	var materiau_socle := StandardMaterial3D.new()
	materiau_socle.albedo_color = couleur
	materiau_socle.emission_enabled = true
	materiau_socle.emission = couleur
	materiau_socle.emission_energy_multiplier = 1.5
	socle.material_override = materiau_socle
	var materiau_halo := StandardMaterial3D.new()
	materiau_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_halo.cull_mode = BaseMaterial3D.CULL_DISABLED
	materiau_halo.albedo_color = Color(couleur.r, couleur.g, couleur.b, 0.25)
	halo.material_override = materiau_halo
	etiquette.modulate = couleur.lightened(0.4)


func _quand_un_corps_entre(corps: Node3D) -> void:
	# On ne réagit qu'au joueur, et seulement si le portail est allumé.
	if not actif or not corps.is_in_group(&"joueur"):
		return
	actif = false  # une seule fois
	match destination:
		Destination.PARTIE:
			Jeu.commencer_partie()
		Destination.HUB:
			Jeu.aller_au_hub()
		Destination.SALLE:
			franchi.emit()
		Destination.BAC_A_SABLE:
			Jeu.aller_au_bac_a_sable()
