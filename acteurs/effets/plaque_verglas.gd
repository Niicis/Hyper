# plaque_verglas.gd
# Une plaque de VERGLAS de la Valseuse de givre (Glacier, étape 253), posée au sol (une
# FrappeAuSol qui dure) : le givre s'étend sur le cercle annoncé (ce qui est dessus au moment où
# il prend est touché : un peu de dégâts et de la Gelure), puis une plaque de glace lisse RESTE
# « duree_plaque » secondes. Le héros qui marche dessus reçoit le statut Verglas : il GLISSE
# (sa marche change de direction lentement, il garde son élan, voir Joueur._glisser()).
# La roulade ne glisse pas : elle reste le bon moyen d'en sortir vite.
# Le FEU la fait fondre (une zone de feu du joueur dessus, ou un coup de feu porté à la Valseuse
# tout près). Les plaques et les murs de glace (MurGlace) cherchent le feu avec feu_tout_pres().
# Coop : chaque téléphone a sa copie (même classe), qui pose le Verglas sur SON héros.
class_name PlaqueVerglas
extends FrappeAuSol

const GROUPE: StringName = &"verglas_valseuse"
const COULEUR := Color(0.75, 0.92, 1.0)
const ELEMENT_FEU: Element = preload("res://donnees/elements/feu.tres")
# Le Verglas est posé toutes les INTERVALLE_GLISSADE s ; le feu est cherché toutes les
# INTERVALLE_FEU s.
const INTERVALLE_GLISSADE: float = 0.2
const INTERVALLE_FEU: float = 0.3
# Elle s'efface pendant ce temps (s), à la fin.
const FONDU: float = 0.8
const SCENE_VAPEUR: PackedScene = preload("res://acteurs/effets/sorts/fumee_substitution.tscn")
const SCENE_GIVRE: PackedScene = preload("res://acteurs/effets/sorts/impact_eau.tscn")

static var _image_glace: GradientTexture2D = null

## Temps (s) pendant lequel la plaque reste au sol après avoir pris.
var duree_plaque: float = 12.0
## Le statut posé à ceux qui marchent dessus (Verglas : ils glissent).
var statut_glissade: Statut = null

var fondue: bool = false
var temps_avant_glissade: float = 0.0
var temps_avant_feu: float = INTERVALLE_FEU
var plaque: MeshInstance3D = null
var reflet: MeshInstance3D = null
var materiau_plaque := StandardMaterial3D.new()
var materiau_reflet := StandardMaterial3D.new()


func _init() -> void:
	scene_impact = SCENE_GIVRE
	secousse = false


func _ready() -> void:
	add_to_group(GROUPE)
	duree_effacement = duree_plaque
	super()
	_creer_la_plaque()


func _teinte_impact() -> Color:
	return COULEUR


func reglages_coop() -> Dictionary:
	return {
		"duree": duree_plaque,
		"statut": statut_glissade.resource_path if statut_glissade != null else "",
	}


func appliquer_reglages_coop(reglages: Dictionary) -> void:
	duree_plaque = float(reglages.get("duree", duree_plaque))
	var chemin := str(reglages.get("statut", ""))
	if not chemin.is_empty():
		statut_glissade = load(chemin) as Statut


# Y a-t-il du feu du joueur tout près de ce nœud (à moins de « distance » m, vu de dessus) :
# une zone de feu (Tourbillon de feu, traînées...) ou une tornade de feu ?
static func feu_tout_pres(noeud: Node3D, distance: float) -> bool:
	var ici := Vector2(noeud.global_position.x, noeud.global_position.z)
	for groupe: StringName in [ZoneElement.GROUPE, TornadeFeu.GROUPE]:
		for autre in noeud.get_tree().get_nodes_in_group(groupe):
			var feu := autre as Node3D
			if feu == null:
				continue
			var portee := distance + 1.0
			var zone := feu as ZoneElement
			if zone != null:
				if zone.element != ELEMENT_FEU:
					continue
				if zone.contient(noeud.global_position):
					return true
				# (Une traînée de feu est une longue bande : seul contient() la décrit bien.)
				if zone is ZoneTrainee:
					continue
				portee = distance + zone.rayon()
			if ici.distance_to(Vector2(feu.global_position.x, feu.global_position.z)) <= portee:
				return true
	return false


# Ce point (vu de dessus) est-il sur une plaque de verglas qui a pris ?
static func sur_la_glace(arbre: SceneTree, point: Vector3) -> bool:
	for noeud in arbre.get_nodes_in_group(GROUPE):
		var plaque_testee := noeud as PlaqueVerglas
		if plaque_testee != null and plaque_testee.a_frappe and not plaque_testee.fondue \
				and plaque_testee._distance_a_plat(point) <= plaque_testee.rayon:
			return true
	return false


# Le feu : elle fond (un nuage de vapeur) et disparaît vite.
func fondre() -> void:
	if fondue:
		return
	fondue = true
	EffetPonctuel.creer(SCENE_VAPEUR, get_parent(), global_position, rayon, COULEUR)
	if not a_frappe:
		queue_free()
		return
	duree_effacement = maxf(temps - attente - delai, 0.0) + FONDU * 0.5


func _frapper() -> void:
	super()
	plaque.visible = true
	reflet.visible = true


# Après la frappe : la glace reste, fait glisser ceux qui marchent dessus, puis s'efface.
func _pendant_l_effacement(fin: float) -> void:
	disque.visible = false
	remplissage.visible = false
	var depuis := fin * duree_effacement
	var reste := duree_effacement - depuis
	var apparition := clampf(depuis / 0.25, 0.0, 1.0)
	plaque.scale = Vector3(lerpf(0.6, 1.0, apparition), 1.0, lerpf(0.6, 1.0, apparition))
	var opacite := clampf(reste / FONDU, 0.0, 1.0)
	materiau_plaque.albedo_color.a = 0.8 * opacite
	# Le reflet tourne doucement : la glace brille.
	reflet.rotation.y += get_physics_process_delta_time() * 0.6
	materiau_reflet.albedo_color.a = 0.35 * opacite
	var delta := get_physics_process_delta_time()
	if fondue or reste <= FONDU:
		return
	temps_avant_glissade -= delta
	if temps_avant_glissade <= 0.0:
		temps_avant_glissade = INTERVALLE_GLISSADE
		_faire_glisser()
	temps_avant_feu -= delta
	if temps_avant_feu <= 0.0:
		temps_avant_feu = INTERVALLE_FEU
		if PlaqueVerglas.feu_tout_pres(self, rayon):
			fondre()


# Le héros de CET appareil (pas les doublures du serveur en coop), s'il est dessus, glisse.
func _faire_glisser() -> void:
	if statut_glissade == null:
		return
	var lanceur: Ennemi = source if is_instance_valid(source) else null
	for noeud in get_tree().get_nodes_in_group(Ennemi.GROUPE_CIBLES):
		var heros := noeud as Joueur
		if heros != null and _distance_a_plat(heros.global_position) <= rayon:
			heros.statuts.appliquer(statut_glissade, lanceur)


# La plaque de glace lisse et son reflet (cachés jusqu'à ce que le givre prenne).
func _creer_la_plaque() -> void:
	materiau_plaque.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_plaque.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_plaque.albedo_texture = _image_de_glace()
	materiau_plaque.albedo_color = Color(1.0, 1.0, 1.0, 0.8)
	var forme := PlaneMesh.new()
	forme.size = Vector2(rayon * 2.0, rayon * 2.0)
	plaque = MeshInstance3D.new()
	plaque.mesh = forme
	plaque.material_override = materiau_plaque
	plaque.position.y = 0.06
	plaque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plaque.visible = false
	add_child(plaque)
	materiau_reflet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_reflet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_reflet.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	materiau_reflet.albedo_texture = MateriauxEffets.image_anneau()
	materiau_reflet.albedo_color = Color(1.0, 1.0, 1.0, 0.35)
	var forme_reflet := PlaneMesh.new()
	forme_reflet.size = Vector2(rayon * 1.3, rayon * 0.5)
	reflet = MeshInstance3D.new()
	reflet.mesh = forme_reflet
	reflet.material_override = materiau_reflet
	reflet.position.y = 0.08
	reflet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reflet.visible = false
	add_child(reflet)


# L'image de la glace : bleu très pâle au centre, plus bleu vers le bord, un liseré blanc, puis
# transparent (partagée par toutes les plaques).
static func _image_de_glace() -> GradientTexture2D:
	if _image_glace == null:
		var degrade := Gradient.new()
		degrade.offsets = PackedFloat32Array([0.0, 0.75, 0.9, 0.96, 1.0])
		degrade.colors = PackedColorArray([
			Color(0.88, 0.97, 1.0, 0.75), Color(0.62, 0.84, 1.0, 0.7),
			Color(0.55, 0.8, 1.0, 0.8), Color(0.95, 1.0, 1.0, 0.95), Color(1.0, 1.0, 1.0, 0.0),
		])
		_image_glace = GradientTexture2D.new()
		_image_glace.gradient = degrade
		_image_glace.fill = GradientTexture2D.FILL_RADIAL
		_image_glace.fill_from = Vector2(0.5, 0.5)
		_image_glace.fill_to = Vector2(1.0, 0.5)
	return _image_glace
