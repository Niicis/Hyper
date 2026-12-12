# mur_glace.gd
# Un pan de MUR DE GLACE de la Valseuse de givre (Glacier, étape 253). Son Arabesque (un huit
# patiné au milieu de la salle) laisse derrière elle une traînée de pans de glace qui sortent du
# sol : c'est une FrappeAuSol qui dure (son « annonce » = le pan qui monte, sa « frappe » = le pan
# devient solide).
# - Un pan BLOQUE le héros et ses alliés, et arrête les projectiles (c'est un StaticBody3D).
# - Il FOND tout seul après « duree_mur » secondes.
# - On peut le BRISER : COUPS_POUR_BRISER coups de l'arme (CombatJoueur appelle frapper()), ou
#   autant de projectiles du joueur (Projectile appelle ebrecher()).
# - Le FEU le fait fondre d'un coup : un coup de feu, une zone de feu du joueur posée dessus, ou
#   un coup de feu porté à la Valseuse tout près (ValseuseGivre).
# La Valseuse le traverse (elle patine sur sa propre glace).
# Coop : chaque téléphone a sa copie (même classe, tournée d'après « angle ») ; un pan brisé
# l'est seulement chez celui qui l'a brisé.
class_name MurGlace
extends FrappeAuSol

## Le groupe des pans de glace (le joueur y cherche ce que ses coups touchent).
const GROUPE: StringName = &"murs_glace"
const COULEUR := Color(0.72, 0.9, 1.0)
const COUPS_POUR_BRISER: int = 3
const HAUTEUR: float = 1.8
const EPAISSEUR: float = 0.5
# Il ne sort pas si un héros (ou un allié) est à moins de cette marge (m) du pan : il ne doit
# jamais l'enfermer DANS la glace.
const MARGE_CORPS_MUR: float = 0.45
# Le feu est cherché toutes les INTERVALLE_FEU secondes.
const INTERVALLE_FEU: float = 0.3
# Il s'enfonce dans le sol pendant ce temps (s), à la fin.
const FONDU: float = 0.8
const SCENE_BRIS: PackedScene = preload("res://acteurs/effets/sorts/impact_eau.tscn")
const SCENE_VAPEUR: PackedScene = preload("res://acteurs/effets/sorts/fumee_substitution.tscn")

static var _materiau: StandardMaterial3D = null
static var _materiau_fissure: StandardMaterial3D = null

## La longueur (m) du pan (le long de la traînée).
var longueur: float = 1.8
## Temps (s) pendant lequel il reste debout après être sorti.
var duree_mur: float = 10.0
## Tourné de cet angle (radians, autour de l'axe vertical) : envoyé aux téléphones.
var angle: float = 0.0

var coups_restants: int = COUPS_POUR_BRISER
var fondu: bool = false
var temps_avant_feu: float = INTERVALLE_FEU
var corps_mur: StaticBody3D = null
var visuel := Node3D.new()
var fissure: MeshInstance3D = null


func _init() -> void:
	scene_impact = null
	secousse = false


func _ready() -> void:
	rotation.y = angle
	duree_effacement = duree_mur
	super()
	# Pas de disque au sol : l'annonce, c'est le pan qui monte.
	disque.visible = false
	remplissage.visible = false
	add_child(visuel)
	_creer_le_visuel()
	visuel.scale = Vector3(1.0, 0.05, 1.0)


func reglages_coop() -> Dictionary:
	return {"longueur": longueur, "duree": duree_mur, "angle": angle}


func appliquer_reglages_coop(reglages: Dictionary) -> void:
	longueur = float(reglages.get("longueur", longueur))
	duree_mur = float(reglages.get("duree", duree_mur))
	angle = float(reglages.get("angle", angle))


# Le pan sort du sol pendant l'annonce.
func _pendant_l_annonce(ecoule: float) -> void:
	var avancement := clampf(ecoule / maxf(delai, 0.01), 0.0, 1.0)
	visuel.scale = Vector3(1.0, maxf(avancement, 0.05), 1.0)


# Il devient solide... sauf si quelqu'un se tient là (il se brise aussitôt, sans l'enfermer).
func _frapper() -> void:
	super()
	visuel.scale = Vector3.ONE
	if _quelqu_un_dedans():
		_se_briser(false)
		return
	corps_mur = StaticBody3D.new()
	corps_mur.name = "MurGlace"
	var forme := BoxShape3D.new()
	forme.size = Vector3(longueur, HAUTEUR, EPAISSEUR)
	var collision := CollisionShape3D.new()
	collision.shape = forme
	collision.position.y = HAUTEUR / 2.0
	corps_mur.add_child(collision)
	add_child(corps_mur)
	add_to_group(GROUPE)
	add_to_group(GROUPE_FRAPPABLES)
	_laisser_passer_la_valseuse()


# Debout : il attend, cherche le feu, puis fond (il s'enfonce dans le sol).
func _pendant_l_effacement(fin: float) -> void:
	var reste := duree_effacement * (1.0 - fin)
	if reste < FONDU:
		visuel.scale = Vector3(1.0, maxf(reste / FONDU, 0.02), 1.0)
		if corps_mur != null:
			_retirer_le_corps()
	temps_avant_feu -= get_physics_process_delta_time()
	if temps_avant_feu <= 0.0 and not fondu:
		temps_avant_feu = INTERVALLE_FEU
		if PlaqueVerglas.feu_tout_pres(self, longueur / 2.0 + 0.5):
			fondre()


# Un coup de l'arme du joueur : un point de moins (un coup de FEU le fait fondre d'un coup).
func frapper(attaque_recue: Attaque) -> void:
	if fondu or corps_mur == null:
		return
	if attaque_recue != null and attaque_recue.elements.has(PlaqueVerglas.ELEMENT_FEU):
		fondre()
		return
	coups_restants -= 1
	if coups_restants <= 0:
		_se_briser(true)
		return
	fissure.visible = true
	# Il tremble un peu.
	var secoue := create_tween()
	secoue.tween_property(visuel, "position:x", 0.08, 0.04)
	secoue.tween_property(visuel, "position:x", -0.08, 0.06)
	secoue.tween_property(visuel, "position:x", 0.0, 0.04)


# Un projectile du joueur s'écrase sur ce corps : si c'est un pan de glace, il s'ébrèche.
static func ebrecher(corps: Node3D, attaque_recue: Attaque) -> void:
	var mur := corps.get_parent() as MurGlace if corps != null else null
	if mur != null:
		mur.frapper(attaque_recue)


# Le feu : il fond tout de suite (un nuage de vapeur).
func fondre() -> void:
	if fondu:
		return
	fondu = true
	EffetPonctuel.creer(SCENE_VAPEUR, get_parent(), global_position, longueur * 0.6, COULEUR)
	if not a_frappe:
		queue_free()
		return
	_retirer_le_corps()
	duree_effacement = maxf(temps - attente - delai, 0.0) + FONDU * 0.5


func _se_briser(avec_bruit: bool) -> void:
	fondu = true
	EffetPonctuel.creer(SCENE_BRIS, get_parent(), global_position + Vector3.UP * 0.8,
		longueur * 0.6, COULEUR)
	if avec_bruit:
		ChiffreDegats.afficher_texte(self, "Brisé !", COULEUR)
	queue_free()


func _retirer_le_corps() -> void:
	remove_from_group(GROUPE)
	remove_from_group(GROUPE_FRAPPABLES)
	if corps_mur != null:
		corps_mur.queue_free()
		corps_mur = null


# Quelqu'un (le héros, un coéquipier, un allié) se tient-il là où le pan va sortir ?
func _quelqu_un_dedans() -> bool:
	for groupe: StringName in [Ennemi.GROUPE_CIBLES, Ennemi.GROUPE_ALLIES]:
		for noeud in get_tree().get_nodes_in_group(groupe):
			var corps := noeud as Node3D
			if corps == null:
				continue
			# Le point vu « dans le repère du pan » : x le long du pan, z dans son épaisseur.
			var local := global_transform.affine_inverse() * corps.global_position
			var dedans_x := absf(local.x) <= longueur / 2.0 + MARGE_CORPS_MUR
			if dedans_x and absf(local.z) <= EPAISSEUR / 2.0 + MARGE_CORPS_MUR:
				return true
	return false


# La Valseuse (le vrai boss, ou son miroir en coop) patine à travers ses murs.
func _laisser_passer_la_valseuse() -> void:
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var corps := noeud as CharacterBody3D
		if corps != null and corps.has_method("est_une_valseuse"):
			corps.add_collision_exception_with(corps_mur)


# Ce qu'on voit : un bloc de glace bleutée (un peu transparent), et une fissure blanche
# (cachée jusqu'au premier coup).
func _creer_le_visuel() -> void:
	if _materiau == null:
		_materiau = StandardMaterial3D.new()
		_materiau.albedo_color = Color(COULEUR, 0.82)
		_materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materiau.emission_enabled = true
		_materiau.emission = Color(0.35, 0.6, 0.85)
		_materiau.emission_energy_multiplier = 0.35
		StyleToon.rendre_toon(_materiau)
		GardeMateriaux.garder(_materiau)
		_materiau_fissure = StandardMaterial3D.new()
		_materiau_fissure.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materiau_fissure.albedo_color = Color(0.95, 0.98, 1.0)
		GardeMateriaux.garder(_materiau_fissure)
	var forme := BoxMesh.new()
	forme.size = Vector3(longueur, HAUTEUR, EPAISSEUR)
	var bloc := MeshInstance3D.new()
	bloc.mesh = forme
	bloc.material_override = _materiau
	bloc.position.y = HAUTEUR / 2.0
	bloc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visuel.add_child(bloc)
	# Une petite pointe sur le dessus (le pan ressemble à un éclat).
	var pointe_forme := PrismMesh.new()
	pointe_forme.size = Vector3(longueur * 0.8, 0.45, EPAISSEUR * 0.8)
	var pointe := MeshInstance3D.new()
	pointe.mesh = pointe_forme
	pointe.material_override = _materiau
	pointe.position.y = HAUTEUR + 0.22
	pointe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visuel.add_child(pointe)
	var fissure_forme := BoxMesh.new()
	fissure_forme.size = Vector3(0.06, HAUTEUR * 0.7, EPAISSEUR + 0.04)
	fissure = MeshInstance3D.new()
	fissure.mesh = fissure_forme
	fissure.material_override = _materiau_fissure
	fissure.position = Vector3(longueur * 0.1, HAUTEUR * 0.5, 0.0)
	fissure.rotation.z = 0.35
	fissure.visible = false
	visuel.add_child(fissure)
