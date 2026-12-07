# fontaine.gd
# Une fontaine de soin : quand le joueur entre dedans, elle lui rend une
# partie de ses points de vie, une seule fois, puis elle s'éteint.
# Son allure (étape 233, demande du 07/12/2026 : « plus belle ») est construite en code :
# un socle et un bassin de pierre à 8 côtés (style toon), une eau verte qui brille doucement,
# un jet d'eau au centre (des gouttes qui montent puis retombent), des étincelles de soin qui
# s'élèvent et une lueur verte au sol. Vide, l'eau devient grise et tout s'arrête.
extends Area3D

## Groupe de toutes les fontaines (M le Maudit ne surgit pas dans leur salle).
const GROUPE: StringName = &"fontaines"
const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)
const COULEUR_VIDE: Color = Color(0.35, 0.35, 0.4)
const COULEUR_PIERRE: Color = Color(0.62, 0.62, 0.68)
const COULEUR_SOCLE: Color = Color(0.45, 0.45, 0.52)
## Le rayon du bassin (m) et la hauteur de l'eau.
const RAYON_BASSIN: float = 1.45
const HAUTEUR_EAU: float = 0.36

## Part des points de vie maximum rendue (0,5 = la moitié).
@export_range(0.0, 1.0) var part_soignee: float = 0.5

var utilisee: bool = false
var materiau_eau := StandardMaterial3D.new()
var jet: CPUParticles3D
var etincelles: CPUParticles3D
var lueur: MeshInstance3D

@onready var etiquette: Label3D = $Etiquette


func _ready() -> void:
	add_to_group(GROUPE)
	_construire()
	body_entered.connect(_quand_un_corps_entre)


# L'eau « respire » : sa lumière monte et descend doucement (temps réel : Ressenti change
# parfois la vitesse du jeu).
func _process(_delta: float) -> void:
	if utilisee:
		return
	var temps := Time.get_ticks_msec() / 1000.0
	materiau_eau.emission_energy_multiplier = 0.7 + 0.3 * sin(temps * 2.5)


func _quand_un_corps_entre(corps: Node3D) -> void:
	if utilisee or not corps is Joueur:
		return
	var joueur := corps as Joueur
	if joueur.est_mort:
		return
	utilisee = true
	var montant := joueur.points_de_vie.maximum * part_soignee
	var rendu := joueur.soigner(montant, true)
	if rendu > 0.0:
		ChiffreDegats.afficher(joueur, rendu, COULEUR_SOIN)
	# La fontaine est vide : l'eau devient grise et ne brille plus (la lumière est mise au
	# noir plutôt que coupée : couper « emission_enabled » ferait recompiler le matériau).
	materiau_eau.albedo_color = COULEUR_VIDE
	materiau_eau.emission = Color.BLACK
	jet.emitting = false
	etincelles.emitting = false
	lueur.visible = false
	etiquette.text = "Fontaine vide"


# --- Construction -------------------------------------------------------------------------

func _construire() -> void:
	var pierre := _materiau_pierre(COULEUR_PIERRE)
	# Le socle : une dalle à 8 côtés, un peu plus large que le bassin.
	var socle := _materiau_pierre(COULEUR_SOCLE)
	_ajouter_cylindre(RAYON_BASSIN + 0.3, RAYON_BASSIN + 0.35, 0.12, 0.06, socle)
	# Le bassin : un cylindre à 8 côtés, et son rebord (un anneau aplati) au-dessus de l'eau.
	_ajouter_cylindre(RAYON_BASSIN, RAYON_BASSIN + 0.08, 0.34, 0.12 + 0.17, pierre)
	var rebord := TorusMesh.new()
	rebord.inner_radius = RAYON_BASSIN - 0.22
	rebord.outer_radius = RAYON_BASSIN + 0.02
	rebord.rings = 8
	rebord.ring_segments = 6
	rebord.material = pierre
	var noeud_rebord := MeshInstance3D.new()
	noeud_rebord.mesh = rebord
	noeud_rebord.position.y = HAUTEUR_EAU + 0.06
	noeud_rebord.scale = Vector3(1.0, 0.7, 1.0)
	add_child(noeud_rebord)
	# L'eau : un disque vert qui brille.
	materiau_eau.albedo_color = COULEUR_SOIN
	materiau_eau.emission_enabled = true
	materiau_eau.emission = COULEUR_SOIN
	materiau_eau.emission_energy_multiplier = 0.7
	_ajouter_cylindre(RAYON_BASSIN - 0.15, RAYON_BASSIN - 0.15, 0.04, HAUTEUR_EAU, materiau_eau)
	# Au centre, une petite colonne de pierre d'où part le jet.
	_ajouter_cylindre(0.12, 0.18, 0.4, HAUTEUR_EAU + 0.2, pierre)
	lueur = _creer_lueur()
	add_child(lueur)
	jet = _creer_jet()
	add_child(jet)
	etincelles = _creer_etincelles()
	add_child(etincelles)


# Un matériau de pierre en style toon, avec un contour (comme le reste du décor).
func _materiau_pierre(couleur: Color) -> StandardMaterial3D:
	var materiau := StandardMaterial3D.new()
	materiau.albedo_color = couleur
	StyleToon.habiller(materiau)
	return materiau


# Ajoute un cylindre à 8 côtés (rayons du haut et du bas, hauteur, centre à cette hauteur).
func _ajouter_cylindre(
	rayon_haut: float, rayon_bas: float, hauteur: float, centre_y: float, materiau: Material
) -> void:
	var forme := CylinderMesh.new()
	forme.top_radius = rayon_haut
	forme.bottom_radius = rayon_bas
	forme.height = hauteur
	forme.radial_segments = 8
	forme.rings = 1
	forme.material = materiau
	var noeud := MeshInstance3D.new()
	noeud.mesh = forme
	noeud.position.y = centre_y
	add_child(noeud)


# Une lueur verte, douce, posée à plat au sol autour de la fontaine.
func _creer_lueur() -> MeshInstance3D:
	var forme := QuadMesh.new()
	forme.size = Vector2(5.0, 5.0)
	forme.orientation = PlaneMesh.FACE_Y
	forme.material = MateriauxEffets.materiau_lumineux(
		MateriauxEffets.image_ronde(), Color(COULEUR_SOIN, 0.3), true, false
	)
	var noeud := MeshInstance3D.new()
	noeud.mesh = forme
	noeud.position.y = 0.14
	noeud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return noeud


# Le jet d'eau : des gouttes lancées vers le haut depuis la colonne, qui retombent dans le
# bassin. Réglé AVANT d'être ajouté (un CPUParticles3D émet dès son entrée dans le jeu).
func _creer_jet() -> CPUParticles3D:
	var particules := CPUParticles3D.new()
	particules.amount = 60
	particules.lifetime = 0.8
	particules.direction = Vector3.UP
	particules.spread = 14.0
	particules.gravity = Vector3(0.0, -9.8, 0.0)
	particules.initial_velocity_min = 3.4
	particules.initial_velocity_max = 4.0
	particules.scale_amount_min = 0.7
	particules.scale_amount_max = 1.2
	var goutte := SphereMesh.new()
	goutte.radius = 0.05
	goutte.height = 0.1
	goutte.radial_segments = 6
	goutte.rings = 3
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.albedo_color = COULEUR_SOIN.lerp(Color.WHITE, 0.45)
	goutte.material = materiau
	particules.mesh = goutte
	particules.position = Vector3(0.0, HAUTEUR_EAU + 0.42, 0.0)
	return particules


# Les étincelles de soin : de petites lueurs vertes qui montent lentement au-dessus de l'eau.
func _creer_etincelles() -> CPUParticles3D:
	var particules := CPUParticles3D.new()
	particules.amount = 18
	particules.lifetime = 2.2
	particules.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	particules.emission_ring_axis = Vector3.UP
	particules.emission_ring_radius = RAYON_BASSIN - 0.3
	particules.emission_ring_inner_radius = 0.3
	particules.emission_ring_height = 0.0
	particules.direction = Vector3.UP
	particules.spread = 10.0
	particules.gravity = Vector3.ZERO
	particules.initial_velocity_min = 0.5
	particules.initial_velocity_max = 0.9
	particules.scale_amount_min = 0.6
	particules.scale_amount_max = 1.1
	var forme := QuadMesh.new()
	forme.size = Vector2(0.22, 0.22)
	forme.material = MateriauxEffets.materiau_lumineux(
		MateriauxEffets.image_ronde(), COULEUR_SOIN, true, true
	)
	particules.mesh = forme
	particules.position = Vector3(0.0, HAUTEUR_EAU + 0.05, 0.0)
	return particules
