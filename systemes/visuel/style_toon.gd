# style_toon.gd
# Le style « toon » (dessin animé) du jeu :
# - la lumière en aplats nets : une partie éclairée, une partie à l'ombre, sans long dégradé ;
# - un contour sombre autour des personnages et des obstacles.
# Le contour utilise l'astuce de la « coque inversée » : on redessine la forme un peu plus
# grosse, en noir, en ne montrant que ses faces de DERRIÈRE (cull_front). Seul le bord qui
# dépasse autour de la forme se voit : c'est le contour.
# Tout est fait par des fonctions « static » : on écrit StyleToon.rendre_toon(materiau),
# sans créer d'objet StyleToon.
class_name StyleToon
extends RefCounted

## Épaisseur (en mètres) du contour. La caméra étant toujours à la même distance,
## une épaisseur fixe donne un trait d'environ 2 pixels partout.
const EPAISSEUR_CONTOUR: float = 0.06
## Couleur du contour : presque noir, un peu violet (plus doux qu'un noir pur).
const COULEUR_CONTOUR: Color = Color(0.07, 0.05, 0.1)
## Netteté de la limite entre ombre et lumière (petit = limite nette).
const NETTETE: float = 0.08
## Le programme (« shader ») du contour des boîtes (murs, obstacles).
const SHADER_CONTOUR_BOITE: Shader = preload("res://systemes/visuel/contour_boite.gdshader")

# Les matériaux de contour déjà créés, rangés par épaisseur : on les partage
# entre toutes les formes au lieu d'en créer un par forme.
static var _contours: Dictionary = {}
static var _contours_boite: Dictionary = {}


# Passe un matériau en style toon (s'il réagit à la lumière : un matériau « unshaded »,
# qui brille tout seul, n'a pas d'ombre et reste tel quel).
static func rendre_toon(materiau: Material) -> void:
	var base := materiau as BaseMaterial3D
	if base == null or base.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return
	# DIFFUSE_TOON : la lumière passe d'un coup de « éclairé » à « dans l'ombre ».
	# Sa netteté dépend de la rugosité (roughness) : petite = limite nette.
	base.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	base.roughness = NETTETE
	# Pas de reflet brillant ni de reflet du ciel : des couleurs franches, comme peintes.
	base.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	base.metallic_specular = 0.0


# Style toon + contour : pour un matériau rien qu'à lui (celui d'un personnage).
# next_pass = un 2e matériau dessiné juste après le premier, sur la même forme.
static func habiller(materiau: BaseMaterial3D, epaisseur: float = EPAISSEUR_CONTOUR) -> void:
	rendre_toon(materiau)
	materiau.next_pass = contour(epaisseur)


# Le matériau du contour pour une forme arrondie (capsule, sphère, personnage) :
# « grow » gonfle la forme le long de ses normales (la direction de chaque face).
static func contour(epaisseur: float = EPAISSEUR_CONTOUR) -> StandardMaterial3D:
	if _contours.has(epaisseur):
		return _contours[epaisseur] as StandardMaterial3D
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.cull_mode = BaseMaterial3D.CULL_FRONT
	materiau.albedo_color = COULEUR_CONTOUR
	materiau.grow = true
	materiau.grow_amount = epaisseur
	_contours[epaisseur] = materiau
	return materiau


# Le matériau du contour pour une boîte : gonfler le long des normales ouvrirait
# des trous aux coins (chaque face partirait de son côté). On agrandit plutôt la boîte
# vers ses coins (voir contour_boite.gdshader).
static func contour_boite(epaisseur: float = EPAISSEUR_CONTOUR) -> ShaderMaterial:
	if _contours_boite.has(epaisseur):
		return _contours_boite[epaisseur] as ShaderMaterial
	var materiau := ShaderMaterial.new()
	materiau.shader = SHADER_CONTOUR_BOITE
	materiau.set_shader_parameter("epaisseur", epaisseur)
	materiau.set_shader_parameter("couleur", COULEUR_CONTOUR)
	_contours_boite[epaisseur] = materiau
	return materiau


# Pose un contour sur toutes les formes (MeshInstance3D) sous ce nœud (murs, obstacles).
# material_overlay = un matériau dessiné EN PLUS de celui de la forme, sans le remplacer.
static func contourer(noeud: Node, epaisseur: float = EPAISSEUR_CONTOUR) -> void:
	if noeud == null:
		return
	for trouve in noeud.find_children("*", "MeshInstance3D", true, false):
		var forme := trouve as MeshInstance3D
		if forme.mesh is BoxMesh:
			forme.material_overlay = contour_boite(epaisseur)
		else:
			forme.material_overlay = contour(epaisseur)
