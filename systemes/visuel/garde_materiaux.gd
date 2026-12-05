# garde_materiaux.gd
# Autoload « GardeMateriaux » : il évite des ralentissements (étape 210).
#
# Pourquoi ? Pour dessiner un matériau, la carte graphique a besoin d'un petit programme,
# le « shader ». Godot le fabrique (le « compile ») la première fois qu'il le dessine :
# sur téléphone et dans le navigateur, ça prend du temps, et le jeu se fige un instant.
# Les matériaux qui se ressemblent (mêmes réglages, même s'ils n'ont pas la même couleur)
# partagent le même shader. Mais quand le DERNIER matériau qui s'en sert disparaît (le cercle
# d'apparition des ennemis d'une vague, l'aura de Surcharge qui s'éteint...), Godot jette le
# shader... et doit le refabriquer la fois suivante : le jeu se fige à nouveau.
#
# La solution : chaque fois qu'un objet 3D arrive dans le jeu, on regarde ses matériaux, et on
# garde de côté UNE copie de chaque « sorte » de matériau (pour toute la séance de jeu). Tant
# que la copie existe, Godot garde le shader : il n'est fabriqué qu'une seule fois.
# (Ces copies ne sont jamais dessinées : elles prennent très peu de place.)
extends Node

# Les réglages d'un BaseMaterial3D qui changent son shader (voir MaterialKey dans le code
# de Godot, scene/resources/material.h). La couleur, les images, les nombres n'en font pas
# partie : ils sont donnés au shader sans le changer.
const REGLAGES_DU_SHADER: Array[String] = [
	"detail_uv_layer", "blend_mode", "depth_draw_mode", "depth_test", "cull_mode",
	"texture_filter", "transparency", "shading_mode", "roughness_texture_channel",
	"detail_blend_mode", "diffuse_mode", "specular_mode", "billboard_mode",
	"heightmap_deep_parallax", "grow", "proximity_fade_enabled", "distance_fade_mode",
	"emission_operator", "alpha_antialiasing_mode", "stencil_mode", "stencil_flags",
	"stencil_compare", "stencil_reference",
]
# Au-delà de ce nombre de matériaux déjà examinés, on oublie la liste (elle se refait).
const MATERIAUX_VUS_MAX: int = 5000

# Une copie de chaque sorte de matériau : « clé » (texte) -> la copie (ou le shader).
var gardes: Dictionary = {}
# Les matériaux déjà examinés (numéro de l'objet -> vrai) : on ne les regarde pas deux fois.
var vus: Dictionary = {}
# Les objets 3D arrivés pendant cette image, examinés à la fin de l'image (après leur _ready,
# qui leur donne souvent leurs matériaux).
var a_examiner: Array[Node] = []


func _ready() -> void:
	# Toujours actif, même quand le jeu est en pause.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# node_added : le signal de l'arbre de scène émis pour CHAQUE nœud qui arrive dans le jeu.
	get_tree().node_added.connect(_quand_noeud_ajoute)


# Garde une copie de ce matériau s'il est d'une sorte encore jamais vue (et de ses
# « passes suivantes », comme le contour du style toon). À appeler pour un matériau donné
# plus tard à un objet (ex. le voile blanc du flash d'un ennemi touché).
func garder(materiau: Material) -> void:
	# Une passe suivante dessine le même objet une 2e fois (ex. le contour) : on la suit aussi.
	# (Au plus 4, au cas où des matériaux se suivraient en boucle.)
	var tours := 0
	while materiau != null and tours < 4:
		tours += 1
		_garder_un(materiau)
		materiau = materiau.next_pass


# Garde une copie des matériaux de tous les objets 3D sous ce nœud (lui compris).
func garder_tout(noeud: Node) -> void:
	if noeud is GeometryInstance3D:
		_garder_materiaux_de(noeud as GeometryInstance3D)
	for enfant in noeud.find_children("*", "GeometryInstance3D", true, false):
		_garder_materiaux_de(enfant as GeometryInstance3D)


func _quand_noeud_ajoute(noeud: Node) -> void:
	if not noeud is GeometryInstance3D:
		return
	# Le premier de l'image : on prévoit l'examen pour la fin de l'image.
	if a_examiner.is_empty():
		_examiner.call_deferred()
	a_examiner.append(noeud)


func _examiner() -> void:
	var liste := a_examiner
	a_examiner = []
	for noeud in liste:
		# is_instance_valid : faux si le nœud a déjà été détruit entre-temps.
		if is_instance_valid(noeud):
			_garder_materiaux_de(noeud as GeometryInstance3D)


# Tous les matériaux qu'un objet 3D peut dessiner : celui qui remplace tout (override),
# celui posé par-dessus (overlay), et ceux de sa forme (mesh).
func _garder_materiaux_de(objet: GeometryInstance3D) -> void:
	garder(objet.material_override)
	garder(objet.material_overlay)
	var forme: Mesh = null
	if objet is MeshInstance3D:
		var instance := objet as MeshInstance3D
		forme = instance.mesh
		for index in instance.get_surface_override_material_count():
			garder(instance.get_surface_override_material(index))
	elif objet is CPUParticles3D:
		forme = (objet as CPUParticles3D).mesh
	elif objet is MultiMeshInstance3D:
		var multi := (objet as MultiMeshInstance3D).multimesh
		if multi != null:
			forme = multi.mesh
	if forme != null:
		for index in forme.get_surface_count():
			garder(forme.surface_get_material(index))


func _garder_un(materiau: Material) -> void:
	var numero := materiau.get_instance_id()
	if vus.has(numero):
		return
	if vus.size() > MATERIAUX_VUS_MAX:
		vus.clear()
	vus[numero] = true
	var cle := _cle(materiau)
	if cle.is_empty() or gardes.has(cle):
		return
	if materiau is ShaderMaterial:
		# Un ShaderMaterial a son shader à lui (un fichier .gdshader) : on garde ce shader.
		gardes[cle] = (materiau as ShaderMaterial).shader
	else:
		# Une COPIE : si l'original change de réglages plus tard, la copie, elle, ne change pas.
		var copie := materiau.duplicate() as Material
		# get_rid : demande tout de suite à Godot le matériau « côté carte graphique », ce qui
		# accroche la copie à son shader (sinon Godot le ferait plus tard).
		copie.get_rid()
		gardes[cle] = copie


# La « clé » d'un matériau : un texte identique pour deux matériaux qui partagent le
# même shader. Vide si on ne sait pas faire (on ne garde rien).
func _cle(materiau: Material) -> String:
	if materiau is ShaderMaterial:
		var shader := (materiau as ShaderMaterial).shader
		return "" if shader == null else "shader %d" % shader.get_instance_id()
	if not materiau is BaseMaterial3D:
		return ""
	var base := materiau as BaseMaterial3D
	# get_class : « StandardMaterial3D » ou « ORMMaterial3D » (ils n'ont pas le même shader).
	var valeurs: Array = [base.get_class()]
	for reglage in REGLAGES_DU_SHADER:
		# get : lit un réglage d'après son nom (null s'il n'existe pas dans cette version).
		valeurs.append(base.get(reglage))
	# Les cases à cocher « features » (émission, relief...) et « flags » (sans lumière...).
	for index in BaseMaterial3D.FEATURE_MAX:
		valeurs.append(base.get_feature(index as BaseMaterial3D.Feature))
	for index in BaseMaterial3D.FLAG_MAX:
		valeurs.append(base.get_flag(index as BaseMaterial3D.Flags))
	return str(valeurs)
