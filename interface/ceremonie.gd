# ceremonie.gd
# La « cérémonie des meilleurs » (étape 248, demande du 09/12/2026) : après l'écran de fin d'une
# partie À PLUSIEURS, le bouton « La cérémonie ! » la lance (Hud). En 10 secondes au plus :
#   1. le prix du Soutien (le plus de soins et de bonus donnés aux alliés) ;
#   2. le prix du Sauveteur (le plus d'alliés relevés) ;
#   3. le prix du Chasseur (le plus d'ennemis vaincus) ;
#   4. le MVP (le plus de dégâts) : son héros monte sur le podium en tournant, sous les projecteurs,
#      avec des confettis, puis il fête sa victoire.
# Puis retour au hub (le bouton « Passer » y va tout de suite).
# Tout est construit en code. La scène 3D est dans un SubViewport qui a son PROPRE monde
# (own_world_3d) : la salle de la partie, derrière, ne s'y voit pas.
# Le jeu est en pause (écran de fin) : ce calque est réglé sur « Always ». Les temps sont comptés
# en temps réel (Time.get_ticks_msec), car Engine.time_scale peut changer (Ressenti).
class_name Ceremonie
extends CanvasLayer

# Au-dessus du HUD, de ses menus et du Rideau (90).
const COUCHE: int = 95
# Durée totale (la personne a demandé 10 s au plus).
const DUREE: float = 10.0
# Moments (en secondes) où chaque prix apparaît, puis le MVP, puis le fondu de la fin.
const MOMENTS_PRIX: Array[float] = [0.7, 1.9, 3.1]
const MOMENT_MVP: float = 4.5
const DEBUT_FONDU: float = 9.3
# Les prix : clé du bilan (BilanCoop._mon_bilan), emoji, titre, et texte de la valeur.
const PRIX: Array[Dictionary] = [
	{
		"cle": "soutien", "icone": "💚", "titre": "Le plus grand soutien",
		"valeur": "%d points de soin et de bonus",
	},
	{"cle": "releves", "icone": "🩹", "titre": "Le sauveteur", "valeur": "%d allié(s) relevé(s)"},
	{"cle": "vaincus", "icone": "💀", "titre": "Le chasseur", "valeur": "%d ennemis vaincus"},
]
const PERSONNE: String = "Personne cette fois-ci"
# La scène 3D.
const COULEUR_OR: Color = Color(1.0, 0.82, 0.35)
const COULEUR_FOND: Color = Color(0.05, 0.04, 0.09)
const HAUTEUR_PODIUM: float = 0.5
const RAYON_PODIUM: float = 1.0
const PROFONDEUR_DEPART: float = 2.2
const DUREE_MONTEE: float = 1.3
const TOURS_MONTEE: float = 2.0
const LAMPES: Array[Vector3] = [
	Vector3(-2.4, 5.0, 1.2), Vector3(2.4, 5.0, 1.2), Vector3(0.0, 5.5, -1.5),
]
# La caméra, et la largeur gardée libre au milieu pour le héros (écran en largeur).
const POSITION_CAMERA: Vector3 = Vector3(0.0, 1.9, 5.6)
const POINT_VISE: Vector3 = Vector3(0.0, 1.75, 0.0)
const LARGEUR_MILIEU: float = 380.0
const LARGEUR_PANNEAU_MAX: float = 460.0
const ENERGIE_LAMPE: float = 7.0
const OPACITE_FAISCEAU: float = 0.22
const ANIMATION_JOIE: String = "Cheer"
# Couleurs des confettis.
const COULEURS_CONFETTIS: Array[Color] = [
	Color(1.0, 0.82, 0.3), Color(0.95, 0.3, 0.35), Color(0.35, 0.65, 1.0), Color(0.45, 0.95, 0.5),
	Color(0.9, 0.5, 1.0),
]

# Les bilans de la partie (un par joueur), reçus par Reseau.bilan.
var bilans: Array[Dictionary] = []
var debut_ms: int = 0
var etape: int = 0
var fini: bool = false
var dernier_ms: int = 0

# L'interface.
var racine: Control = null
var titre: Label = null
var liste_prix: VBoxContainer = null
var panneaux_prix: Array[Control] = []
var panneau_mvp: Control = null
var bouton_passer: Button = null

# La scène 3D.
var monde: SubViewport = null
var pivot_heros: Node3D = null
var modele: ModeleAnime = null
var lampes: Array[SpotLight3D] = []
var materiaux_faisceaux: Array[StandardMaterial3D] = []
var confettis: CPUParticles3D = null
var etincelles: CPUParticles3D = null


# Lance la cérémonie (au-dessus de « parent », le HUD). Renvoie null s'il n'y a aucun bilan :
# on va alors directement au hub.
static func lancer(parent: Node, liste: Array[Dictionary]) -> Ceremonie:
	if liste.is_empty():
		return null
	var ceremonie := Ceremonie.new()
	ceremonie.bilans = liste
	parent.add_child(ceremonie)
	return ceremonie


func _ready() -> void:
	layer = COUCHE
	process_mode = Node.PROCESS_MODE_ALWAYS
	debut_ms = Time.get_ticks_msec()
	dernier_ms = debut_ms
	_construire_la_scene()
	_construire_l_interface()


func _process(_delta: float) -> void:
	# Le temps réel écoulé (pas celui du jeu, qui peut être ralenti).
	var maintenant := Time.get_ticks_msec()
	var delta_reel := (maintenant - dernier_ms) / 1000.0
	dernier_ms = maintenant
	var temps := (maintenant - debut_ms) / 1000.0
	if modele != null:
		modele.mettre_a_jour(delta_reel, 0.0)
	while etape < MOMENTS_PRIX.size() and temps >= MOMENTS_PRIX[etape]:
		_montrer(panneaux_prix[etape])
		etape += 1
	if etape == MOMENTS_PRIX.size() and temps >= MOMENT_MVP:
		etape += 1
		_couronner_le_mvp()
	if etape == MOMENTS_PRIX.size() + 1 and temps >= DEBUT_FONDU:
		etape += 1
		var fondu := _animation()
		fondu.tween_property(racine, "modulate", Color.BLACK, DUREE - DEBUT_FONDU)
	if temps >= DUREE:
		_terminer()


# Échap, B ou Entrée : on passe.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_terminer()


func _terminer() -> void:
	if fini:
		return
	fini = true
	Jeu.aller_au_hub()


# Une animation en temps réel (Engine.time_scale ne la ralentit pas).
func _animation() -> Tween:
	return create_tween().set_ignore_time_scale(true)


# --- Les prix --------------------------------------------------------------------------------

# Les meilleurs pour cette clé (plusieurs en cas d'égalité ; aucun si tout le monde a 0).
func _meilleurs(cle: String) -> Array[Dictionary]:
	var gagnants: Array[Dictionary] = []
	var record := 0.0
	for bilan in bilans:
		var valeur := float(bilan.get(cle, 0))
		if valeur <= 0.0:
			continue
		if valeur > record + 0.01:
			record = valeur
			gagnants.clear()
			gagnants.append(bilan)
		elif valeur > record - 0.01:
			gagnants.append(bilan)
	return gagnants


# « Léa », « Léa et Tom », « Léa, Tom et Zoé ».
static func _noms(gagnants: Array[Dictionary]) -> String:
	var noms := PackedStringArray()
	for bilan in gagnants:
		noms.append(str(bilan.get("pseudo", "Héros")))
	if noms.size() <= 1:
		return "".join(noms)
	return ", ".join(noms.slice(0, noms.size() - 1)) + " et " + noms[noms.size() - 1]


# Un panneau de prix : l'emoji et le titre, puis le(s) gagnant(s) et sa valeur.
func _panneau_prix(icone: String, titre_prix: String, cle: String, texte_valeur: String) -> Control:
	var gagnants := _meilleurs(cle)
	var panneau := PanelContainer.new()
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 2)
	panneau.add_child(boite)
	boite.add_child(_etiquette(icone + " " + titre_prix, &"Section"))
	if gagnants.is_empty():
		boite.add_child(_etiquette(PERSONNE, &"Explication"))
	else:
		boite.add_child(_etiquette(_noms(gagnants), &"SousTitre"))
		var valeur := roundi(float(gagnants[0].get(cle, 0)))
		boite.add_child(_etiquette(texte_valeur % valeur, &"Explication"))
	# Caché jusqu'à son moment (on garde sa place pour que rien ne saute).
	panneau.modulate.a = 0.0
	return panneau


func _etiquette(texte: String, variation: StringName) -> Label:
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.theme_type_variation = variation
	etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiquette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return etiquette


# Un panneau apparaît : il glisse un peu et devient visible.
func _montrer(panneau: Control) -> void:
	panneau.pivot_offset = panneau.size / 2.0
	panneau.scale = Vector2(0.7, 0.7)
	var animation := _animation().set_parallel(true)
	animation.tween_property(panneau, "modulate:a", 1.0, 0.35)
	animation.tween_property(panneau, "scale", Vector2.ONE, 0.45) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Le MVP ----------------------------------------------------------------------------------

func _couronner_le_mvp() -> void:
	_montrer(panneau_mvp)
	# Les autres prix s'effacent un peu : place au MVP.
	for panneau in panneaux_prix:
		_animation().tween_property(panneau, "modulate:a", 0.55, 0.6)
	var gagnants := _meilleurs("degats")
	if gagnants.is_empty():
		return
	_allumer_les_projecteurs()
	_faire_monter_le_heros(gagnants[0])
	confettis.restart()
	etincelles.emitting = true


func _allumer_les_projecteurs() -> void:
	var animation := _animation().set_parallel(true)
	for index in lampes.size():
		# Les projecteurs s'allument l'un après l'autre.
		var attente := index * 0.15
		animation.tween_property(lampes[index], "light_energy", ENERGIE_LAMPE, 0.4).set_delay(attente)
		var faisceau := materiaux_faisceaux[index]
		var couleur := faisceau.albedo_color
		couleur.a = OPACITE_FAISCEAU
		animation.tween_property(faisceau, "albedo_color", couleur, 0.4).set_delay(attente)


# Le héros du MVP sort du podium en tournant, puis fête sa victoire.
func _faire_monter_le_heros(bilan: Dictionary) -> void:
	var chemin := str(bilan.get("fiche", ""))
	var fiche: DescriptionModele = null
	if not chemin.is_empty() and ResourceLoader.exists(chemin):
		fiche = load(chemin) as DescriptionModele
	modele = ModeleAnime.creer(pivot_heros, fiche)
	if modele != null:
		modele.montrer_objets(str(bilan.get("arme", "")))
		modele.faire_briller(COULEUR_OR, 0.12)
	else:
		# Pas de modèle 3D : la capsule des formes simples.
		pivot_heros.add_child(_capsule())
	pivot_heros.visible = true
	var animation := _animation().set_parallel(true)
	animation.tween_property(pivot_heros, "position:y", HAUTEUR_PODIUM, DUREE_MONTEE) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Il finit face à la caméra (les modèles regardent vers -Z, la caméra est du côté +Z).
	animation.tween_property(pivot_heros, "rotation:y", PI, DUREE_MONTEE) \
		.from(PI - TAU * TOURS_MONTEE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	animation.chain().tween_callback(_feter)


func _feter() -> void:
	if modele != null:
		modele.jouer_action(ANIMATION_JOIE)


func _capsule() -> MeshInstance3D:
	var forme := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.35
	capsule.height = 1.6
	forme.mesh = capsule
	forme.position.y = 0.8
	var materiau := StandardMaterial3D.new()
	materiau.albedo_color = COULEUR_OR
	StyleToon.habiller(materiau)
	GardeMateriaux.garder(materiau)
	forme.material_override = materiau
	return forme


# --- L'interface -----------------------------------------------------------------------------

func _construire_l_interface() -> void:
	racine = Control.new()
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(racine)
	# Le fond : la scène 3D, sur tout l'écran.
	var cadre := SubViewportContainer.new()
	cadre.set_anchors_preset(Control.PRESET_FULL_RECT)
	cadre.stretch = true
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.add_child(monde)
	racine.add_child(cadre)
	# Par-dessus : le titre et les prix en haut, le MVP et le bouton en bas.
	var marges := MarginContainer.new()
	marges.set_anchors_preset(Control.PRESET_FULL_RECT)
	for cote: String in ["left", "right", "top", "bottom"]:
		marges.add_theme_constant_override("margin_" + cote, 16)
	racine.add_child(marges)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	marges.add_child(colonne)
	titre = _etiquette("🏆 Cérémonie des meilleurs", &"Titre")
	colonne.add_child(titre)
	# Téléphone debout : les prix en haut, le MVP en bas. Écran en largeur : les prix à gauche,
	# le MVP à droite. Le héros, lui, est au milieu.
	var milieu := BoxContainer.new()
	milieu.vertical = Ecran.portrait
	milieu.size_flags_vertical = Control.SIZE_EXPAND_FILL
	milieu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	colonne.add_child(milieu)
	var largeur := minf(Ecran.largeur() - 32.0, LARGEUR_PANNEAU_MAX)
	if not Ecran.portrait:
		largeur = minf((Ecran.largeur() - 32.0 - LARGEUR_MILIEU) / 2.0, LARGEUR_PANNEAU_MAX)
	liste_prix = VBoxContainer.new()
	liste_prix.add_theme_constant_override("separation", 6)
	liste_prix.custom_minimum_size.x = largeur
	milieu.add_child(liste_prix)
	for prix in PRIX:
		var panneau := _panneau_prix(
			str(prix["icone"]), str(prix["titre"]), str(prix["cle"]), str(prix["valeur"])
		)
		liste_prix.add_child(panneau)
		panneaux_prix.append(panneau)
	# L'espace du milieu : là où le héros monte sur le podium.
	var espace := Control.new()
	espace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	espace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	espace.mouse_filter = Control.MOUSE_FILTER_IGNORE
	milieu.add_child(espace)
	panneau_mvp = _panneau_prix("⭐", "MVP de la partie", "degats", "%d dégâts infligés")
	panneau_mvp.custom_minimum_size.x = largeur
	milieu.add_child(panneau_mvp)
	if Ecran.portrait:
		liste_prix.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		panneau_mvp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	else:
		liste_prix.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		panneau_mvp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bouton_passer = Button.new()
	bouton_passer.text = "Passer"
	bouton_passer.size_flags_horizontal = Control.SIZE_SHRINK_END
	bouton_passer.custom_minimum_size = Vector2(140, 48)
	bouton_passer.pressed.connect(_terminer)
	colonne.add_child(bouton_passer)
	bouton_passer.grab_focus()
	titre.modulate.a = 0.0
	_animation().tween_property(titre, "modulate:a", 1.0, 0.4)


# --- La scène 3D -----------------------------------------------------------------------------

func _construire_la_scene() -> void:
	monde = SubViewport.new()
	monde.own_world_3d = true
	monde.msaa_3d = Viewport.MSAA_DISABLED
	# L'environnement : un fond sombre, une lumière ambiante faible (les projecteurs font le reste).
	var environnement := Environment.new()
	environnement.background_mode = Environment.BG_COLOR
	environnement.background_color = COULEUR_FOND
	environnement.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environnement.ambient_light_color = Color(0.55, 0.5, 0.75)
	environnement.ambient_light_energy = 0.35
	environnement.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var reglable := EnvironnementReglable.new()
	reglable.environment = environnement
	monde.add_child(reglable)
	var camera := Camera3D.new()
	camera.fov = 40.0
	camera.transform = Transform3D(
		Basis.looking_at(POINT_VISE - POSITION_CAMERA, Vector3.UP), POSITION_CAMERA
	)
	camera.current = true
	monde.add_child(camera)
	_poser_le_sol_et_le_podium()
	for lampe in LAMPES:
		_poser_un_projecteur(lampe)
	pivot_heros = Node3D.new()
	pivot_heros.position.y = HAUTEUR_PODIUM - PROFONDEUR_DEPART
	pivot_heros.visible = false
	monde.add_child(pivot_heros)
	confettis = _particules_confettis()
	monde.add_child(confettis)
	etincelles = _particules_etincelles()
	monde.add_child(etincelles)


func _poser_le_sol_et_le_podium() -> void:
	var sol := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = Vector2(30.0, 30.0)
	sol.mesh = plan
	sol.material_override = _materiau_toon(Color(0.16, 0.13, 0.2), false)
	monde.add_child(sol)
	# Le podium : un socle de pierre et un dessus doré.
	var socle := _cylindre(RAYON_PODIUM, RAYON_PODIUM * 1.08, HAUTEUR_PODIUM * 0.8)
	socle.position.y = HAUTEUR_PODIUM * 0.4
	socle.material_override = _materiau_toon(Color(0.35, 0.3, 0.42), true)
	monde.add_child(socle)
	var dessus := _cylindre(RAYON_PODIUM * 0.95, RAYON_PODIUM, HAUTEUR_PODIUM * 0.2)
	dessus.position.y = HAUTEUR_PODIUM * 0.9
	dessus.material_override = _materiau_toon(COULEUR_OR, true)
	monde.add_child(dessus)


func _cylindre(rayon_haut: float, rayon_bas: float, hauteur: float) -> MeshInstance3D:
	var forme := MeshInstance3D.new()
	var cylindre := CylinderMesh.new()
	cylindre.top_radius = rayon_haut
	cylindre.bottom_radius = rayon_bas
	cylindre.height = hauteur
	forme.mesh = cylindre
	return forme


func _materiau_toon(couleur: Color, avec_contour: bool) -> StandardMaterial3D:
	var materiau := StandardMaterial3D.new()
	materiau.albedo_color = couleur
	if avec_contour:
		StyleToon.habiller(materiau)
	else:
		StyleToon.rendre_toon(materiau)
	return materiau


# Un projecteur (éteint au début) et son faisceau de lumière visible (un cône transparent).
func _poser_un_projecteur(lieu: Vector3) -> void:
	var cible := Vector3(0.0, HAUTEUR_PODIUM, 0.0)
	var lampe := SpotLight3D.new()
	lampe.light_color = COULEUR_OR.lerp(Color.WHITE, 0.5)
	lampe.light_energy = 0.0
	lampe.spot_range = 12.0
	lampe.spot_angle = 22.0
	lampe.transform = Transform3D(Basis.looking_at(cible + Vector3.UP - lieu, Vector3.UP), lieu)
	monde.add_child(lampe)
	lampes.append(lampe)
	# Le faisceau : un cône étroit en haut (la lampe), large en bas (le podium).
	var longueur := lieu.distance_to(cible)
	var faisceau := _cylindre(0.08, RAYON_PODIUM * 0.9, longueur)
	# Sans « couvercles » (sinon un disque se verrait sur le podium).
	var cone := faisceau.mesh as CylinderMesh
	cone.cap_top = false
	cone.cap_bottom = false
	var materiau := MateriauxEffets.materiau_lumineux(null, COULEUR_OR, true, false)
	materiau.albedo_color.a = 0.0
	materiau.albedo_texture = _degrade_faisceau()
	materiau.cull_mode = BaseMaterial3D.CULL_DISABLED
	GardeMateriaux.garder(materiau)
	faisceau.material_override = materiau
	materiaux_faisceaux.append(materiau)
	# On couche le cône sur la ligne lampe -> podium (son axe Y va vers la lampe).
	var haut := (lieu - cible).normalized()
	var cote := haut.cross(Vector3.BACK)
	if cote.length() < 0.01:
		cote = Vector3.RIGHT
	cote = cote.normalized()
	faisceau.basis = Basis(cote, haut, cote.cross(haut))
	faisceau.position = (lieu + cible) / 2.0
	monde.add_child(faisceau)


# Le faisceau est plus lumineux près de la lampe (en haut) et s'efface vers le bas.
# (Le côté d'un CylinderMesh n'utilise que la moitié haute de l'image : de 0 à 0,5.)
static func _degrade_faisceau() -> GradientTexture2D:
	var degrade := Gradient.new()
	degrade.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	degrade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.08)])
	var image := GradientTexture2D.new()
	image.gradient = degrade
	image.fill_from = Vector2(0.0, 0.0)
	image.fill_to = Vector2(0.0, 1.0)
	image.width = 4
	image.height = 64
	return image


# Les confettis : une gerbe de petits papiers de couleur, lancée une fois (restart).
func _particules_confettis() -> CPUParticles3D:
	var particules := CPUParticles3D.new()
	# Placées et éteintes AVANT d'entrer dans l'arbre (sinon elles partent tout de suite).
	particules.emitting = false
	particules.one_shot = true
	particules.position = Vector3(0.0, HAUTEUR_PODIUM + 0.3, 0.0)
	particules.amount = 90
	particules.lifetime = 3.5
	particules.explosiveness = 0.85
	particules.direction = Vector3.UP
	particules.spread = 55.0
	particules.initial_velocity_min = 4.5
	particules.initial_velocity_max = 7.5
	particules.gravity = Vector3(0.0, -3.5, 0.0)
	particules.damping_min = 0.8
	particules.damping_max = 1.6
	particules.angular_velocity_min = -360.0
	particules.angular_velocity_max = 360.0
	particules.particle_flag_rotate_y = true
	var papier := QuadMesh.new()
	papier.size = Vector2(0.07, 0.11)
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.vertex_color_use_as_albedo = true
	materiau.cull_mode = BaseMaterial3D.CULL_DISABLED
	GardeMateriaux.garder(materiau)
	papier.material = materiau
	particules.mesh = papier
	var couleurs := Gradient.new()
	couleurs.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var decalages := PackedFloat32Array()
	var teintes := PackedColorArray()
	for index in COULEURS_CONFETTIS.size():
		decalages.append(float(index) / COULEURS_CONFETTIS.size())
		teintes.append(COULEURS_CONFETTIS[index])
	couleurs.offsets = decalages
	couleurs.colors = teintes
	particules.color_initial_ramp = couleurs
	return particules


# Les étincelles dorées qui montent autour du héros, tant que dure la cérémonie.
func _particules_etincelles() -> CPUParticles3D:
	var particules := CPUParticles3D.new()
	particules.emitting = false
	particules.position = Vector3(0.0, HAUTEUR_PODIUM, 0.0)
	particules.amount = 30
	particules.lifetime = 1.6
	particules.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	particules.emission_ring_axis = Vector3.UP
	particules.emission_ring_radius = RAYON_PODIUM * 0.85
	particules.emission_ring_inner_radius = RAYON_PODIUM * 0.6
	particules.emission_ring_height = 0.05
	particules.direction = Vector3.UP
	particules.spread = 10.0
	particules.gravity = Vector3.ZERO
	particules.initial_velocity_min = 0.8
	particules.initial_velocity_max = 1.6
	particules.scale_amount_min = 0.6
	particules.scale_amount_max = 1.2
	var point := QuadMesh.new()
	point.size = Vector2(0.14, 0.14)
	var materiau := MateriauxEffets.materiau_lumineux(
		MateriauxEffets.image_ronde(), COULEUR_OR, true, true
	)
	GardeMateriaux.garder(materiau)
	point.material = materiau
	particules.mesh = point
	# Elles s'effacent en montant.
	var effacement := Gradient.new()
	effacement.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	particules.color_ramp = effacement
	return particules
