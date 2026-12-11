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
#
# Étape 211 : le PRÉCHAUFFAGE. Chaque sorte de matériau vue est aussi notée dans un fichier
# (user://materiaux_vus.json), sous forme de « recette » (ses réglages). Au lancement suivant,
# on refait un matériau de chaque recette ; puis, à l'entrée d'un monde, derrière l'écran
# « Chargement », prechauffer() dessine une fois chaque sorte devant la caméra : les shaders
# sont fabriqués à l'abri des regards, au lieu de figer le jeu en pleine action.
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
# Le fichier des recettes, et le délai (s) avant de l'écrire après une nouvelle sorte de matériau.
const FICHIER_RECETTES: String = "user://materiaux_vus.json"
const DELAI_SAUVEGARDE: float = 3.0
# Le préchauffage : la distance (m) devant la caméra, l'écart entre les 2 groupes de formes
# (l'un sans lampe, l'autre près d'une petite lampe), la taille des formes, la portée de la lampe.
const DISTANCE_PRECHAUFFAGE: float = 3.0
const ECART_GROUPES: float = 0.5
const TAILLE_FORME: float = 0.15
const PORTEE_LAMPE: float = 0.4
# Au plus ce nombre de ressources lues par garder_depuis() (au cas où la liste serait énorme).
const RESSOURCES_LUES_MAX: int = 3000

# Une copie de chaque sorte de matériau : « clé » (texte) -> la copie (ou le shader).
var gardes: Dictionary = {}
# Les matériaux déjà examinés (numéro de l'objet -> vrai) : on ne les regarde pas deux fois.
var vus: Dictionary = {}
# Les objets 3D arrivés pendant cette image, examinés à la fin de l'image (après leur _ready,
# qui leur donne souvent leurs matériaux).
var a_examiner: Array[Node] = []
# La recette de chaque sorte (clé -> réglages), écrite dans FICHIER_RECETTES.
var recettes: Dictionary = {}
# Les sortes déjà dessinées par prechauffer() pendant cette séance (clé -> vrai).
var prechauffees: Dictionary = {}
var sauvegarde_prevue: bool = false


func _ready() -> void:
	# Toujours actif, même quand le jeu est en pause.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# node_added : le signal de l'arbre de scène émis pour CHAQUE nœud qui arrive dans le jeu.
	get_tree().node_added.connect(_quand_noeud_ajoute)
	_charger_recettes()


# Le préchauffage (à faire derrière un écran noir) : fabrique ces modèles 3D (ceux des
# ennemis d'un monde) et dessine une fois, devant la caméra, chaque sorte de matériau pas
# encore dessinée. Dure quelques images ; ne fait rien s'il n'y a rien de nouveau.
# « await GardeMateriaux.prechauffer(...) » attend la fin.
# « sources » : des ressources (un monde, le catalogue des bonus...) où chercher d'autres
# matériaux à préparer, sans rien faire apparaître (voir garder_depuis).
func prechauffer(
	camera: Camera3D, modeles: Array[DescriptionModele], sources: Array[Resource]
) -> void:
	if camera == null or not camera.is_inside_tree() or camera.get_parent() == null:
		return
	garder_depuis(sources)
	var a_dessiner := _sortes_pas_prechauffees()
	if modeles.is_empty() and a_dessiner.is_empty():
		return
	# Un support placé comme la caméra : ses enfants sont posés « devant elle » (vers -z).
	var support := Node3D.new()
	support.name = "Prechauffage"
	camera.get_parent().add_child(support)
	support.global_transform = camera.global_transform
	var groupe_a := _point(support, Vector3(-ECART_GROUPES, 0.0, -DISTANCE_PRECHAUFFAGE))
	var groupe_b := _point(support, Vector3(ECART_GROUPES, 0.0, -DISTANCE_PRECHAUFFAGE))
	# Une petite lampe près du groupe B : un objet éclairé par une lampe (une torche) n'utilise
	# pas tout à fait la même version du shader.
	var lampe := OmniLight3D.new()
	lampe.omni_range = PORTEE_LAMPE
	lampe.shadow_enabled = false
	groupe_b.add_child(lampe)
	if not modeles.is_empty():
		# 1. Les modèles des ennemis : leurs fichiers sont chargés (et gardés), et leurs
		# matériaux (style toon, contour, voile) arrivent dans le jeu, donc chez le gardien.
		for fiche in modeles:
			var modele := ModeleAnime.creer(groupe_a, fiche)
			if modele != null:
				modele.voiler(Color(1.0, 1.0, 1.0, 0.5))
		# Quelques matériaux fabriqués en code, très fréquents (cercle d'apparition, éclairs,
		# effets lumineux).
		groupe_a.add_child(CercleApparition.creer(Color.WHITE, 1.0))
		var milieu := groupe_a.global_position
		TraitLumineux.eclair(groupe_a, milieu, milieu + Vector3.UP * TAILLE_FORME, Color.WHITE)
		for additif in [false, true]:
			for face_camera in [false, true]:
				garder(MateriauxEffets.materiau_lumineux(null, Color.WHITE, additif, face_camera))
		# À la fin de cette image, le gardien examine les nouveaux objets (voir _examiner).
		await get_tree().process_frame
		a_dessiner = _sortes_pas_prechauffees()
	# 2. Une petite forme par sorte de matériau, dans chaque groupe : une simple, et une
	# « multiple » (MultiMesh, comme les particules et le décor : encore une autre version).
	var carre := QuadMesh.new()
	carre.size = Vector2.ONE * TAILLE_FORME
	for cle in a_dessiner:
		var materiau := gardes[cle] as Material
		for groupe in [groupe_a, groupe_b]:
			_poser_formes(groupe as Node3D, carre, materiau)
		prechauffees[cle] = true
	# 3. On laisse le jeu dessiner 2 images (c'est là que les shaders sont fabriqués), puis
	# on retire tout.
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(support):
		support.queue_free()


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


# Cherche des matériaux dans ces ressources, et dans tout ce qu'elles citent : un monde cite
# ses salles, qui citent leurs ennemis (des scènes), qui citent leurs attaques, qui citent
# leurs projectiles... On LIT seulement les fichiers (rien n'apparaît dans le jeu) : les
# matériaux rangés dans les scènes (particules des effets, projectiles...) sont gardés.
func garder_depuis(sources: Array[Resource]) -> void:
	# Une pile : on prend la dernière ressource, et on y ajoute celles qu'elle cite.
	var a_lire: Array[Resource] = []
	a_lire.append_array(sources)
	var vues: Dictionary = {}
	while not a_lire.is_empty() and vues.size() < RESSOURCES_LUES_MAX:
		var ressource: Resource = a_lire.pop_back()
		if ressource == null or vues.has(ressource.get_instance_id()):
			continue
		vues[ressource.get_instance_id()] = true
		if ressource is Material:
			garder(ressource as Material)
		elif ressource is Mesh:
			var forme := ressource as Mesh
			for index in forme.get_surface_count():
				garder(forme.surface_get_material(index))
		elif ressource is PackedScene:
			_lire_scene(ressource as PackedScene, a_lire)
		elif ressource.get_script() != null:
			# Une de nos ressources (Monde, Attaque, Sort, Bonus...) : on lit ses réglages.
			for propriete in ressource.get_property_list():
				if int(propriete["usage"]) & PROPERTY_USAGE_STORAGE:
					_empiler(ressource.get(str(propriete["name"])), a_lire)


# Lit une scène SANS la fabriquer : son « état » (SceneState) donne les réglages de chaque
# nœud tels qu'ils sont écrits dans le fichier.
func _lire_scene(scene: PackedScene, a_lire: Array[Resource]) -> void:
	var etat := scene.get_state()
	for noeud in etat.get_node_count():
		# Un nœud qui est lui-même une scène (une scène dans la scène).
		_empiler(etat.get_node_instance(noeud), a_lire)
		for index in etat.get_node_property_count(noeud):
			_empiler(etat.get_node_property_value(noeud, index), a_lire)


# Ajoute à la pile les ressources contenues dans cette valeur (seule ou dans une liste).
func _empiler(valeur: Variant, a_lire: Array[Resource]) -> void:
	if valeur is Resource:
		a_lire.append(valeur as Resource)
	elif valeur is Array:
		for element: Variant in valeur:
			if element is Resource:
				a_lire.append(element as Resource)
	elif valeur is Dictionary:
		for element: Variant in (valeur as Dictionary).values():
			if element is Resource:
				a_lire.append(element as Resource)


# Garde une copie des matériaux de tous les objets 3D sous ce nœud (lui compris).
func garder_tout(noeud: Node) -> void:
	if noeud is GeometryInstance3D:
		_garder_materiaux_de(noeud as GeometryInstance3D)
	for enfant in noeud.find_children("*", "GeometryInstance3D", true, false):
		_garder_materiaux_de(enfant as GeometryInstance3D)


# Les sortes de matériaux gardées mais pas encore dessinées par prechauffer().
func _sortes_pas_prechauffees() -> Array[String]:
	var liste: Array[String] = []
	for cle: String in gardes:
		if not prechauffees.has(cle):
			liste.append(cle)
	return liste


func _point(parent: Node3D, lieu: Vector3) -> Node3D:
	var point := Node3D.new()
	parent.add_child(point)
	point.position = lieu
	return point


# Une forme simple et une forme « multiple » (1 exemplaire) avec ce matériau.
func _poser_formes(groupe: Node3D, carre: QuadMesh, materiau: Material) -> void:
	# Un shader de ShaderMaterial peut être fait pour la 2D : on ne le dessine pas en 3D.
	if materiau is ShaderMaterial:
		var shader := (materiau as ShaderMaterial).shader
		if shader == null or shader.get_mode() != Shader.MODE_SPATIAL:
			return
	var simple := MeshInstance3D.new()
	simple.mesh = carre
	simple.material_override = materiau
	groupe.add_child(simple)
	var multiple := MultiMesh.new()
	multiple.transform_format = MultiMesh.TRANSFORM_3D
	multiple.use_colors = true
	multiple.mesh = carre
	multiple.instance_count = 1
	var dessin_multiple := MultiMeshInstance3D.new()
	dessin_multiple.multimesh = multiple
	dessin_multiple.material_override = materiau
	groupe.add_child(dessin_multiple)


func _quand_noeud_ajoute(noeud: Node) -> void:
	if not noeud is GeometryInstance3D:
		return
	# Étape 273 (fluidité) : les particules et les textes 3D ne font pas d'ombre (une ombre =
	# un dessin de plus par image, pour chaque effet ; on ne la voyait presque pas).
	if noeud is CPUParticles3D or noeud is Label3D:
		(noeud as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	var copie: Material = null
	if materiau is ShaderMaterial:
		# Un ShaderMaterial a son shader à lui (un fichier .gdshader) : un matériau neuf avec
		# le même shader suffit (sans les images ni les réglages de l'original).
		var neuf := ShaderMaterial.new()
		neuf.shader = (materiau as ShaderMaterial).shader
		copie = neuf
	else:
		# Une COPIE : si l'original change de réglages plus tard, la copie, elle, ne change pas.
		copie = materiau.duplicate() as Material
	# get_rid : demande tout de suite à Godot le matériau « côté carte graphique », ce qui
	# accroche la copie à son shader (sinon Godot le ferait plus tard).
	copie.get_rid()
	gardes[cle] = copie
	# La recette, notée dans le fichier (un peu plus tard, une fois pour plusieurs).
	var recette := _recette(materiau)
	if not recette.is_empty():
		recettes[cle] = recette
		_prevoir_sauvegarde()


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


# --- Les recettes (le fichier des sortes de matériaux déjà vues) ------------------------

# Les réglages qui suffisent à refaire un matériau de la même sorte (vide = on ne sait pas).
func _recette(materiau: Material) -> Dictionary:
	if materiau is ShaderMaterial:
		var shader := (materiau as ShaderMaterial).shader
		# Seulement un shader rangé dans son propre fichier : on saura le recharger.
		if shader == null or not shader.resource_path.begins_with("res://"):
			return {}
		if shader.resource_path.contains("::"):
			return {}
		return {"shader": shader.resource_path}
	if not materiau is BaseMaterial3D:
		return {}
	var base := materiau as BaseMaterial3D
	var reglages: Dictionary = {}
	for reglage in REGLAGES_DU_SHADER:
		var valeur: Variant = base.get(reglage)
		if valeur != null:
			reglages[reglage] = valeur
	var cases_features: Array[bool] = []
	for index in BaseMaterial3D.FEATURE_MAX:
		cases_features.append(base.get_feature(index as BaseMaterial3D.Feature))
	var cases_flags: Array[bool] = []
	for index in BaseMaterial3D.FLAG_MAX:
		cases_flags.append(base.get_flag(index as BaseMaterial3D.Flags))
	return {
		"classe": base.get_class(), "reglages": reglages,
		"features": cases_features, "flags": cases_flags,
	}


# Refait un matériau d'après sa recette (null si elle est abîmée ou si le fichier n'existe plus).
func _materiau_de_recette(recette: Dictionary) -> Material:
	if recette.has("shader"):
		var chemin := str(recette["shader"])
		if not ResourceLoader.exists(chemin):
			return null
		var shader := load(chemin) as Shader
		if shader == null:
			return null
		var materiau := ShaderMaterial.new()
		materiau.shader = shader
		return materiau
	var base: BaseMaterial3D = StandardMaterial3D.new()
	if str(recette.get("classe", "")) == "ORMMaterial3D":
		base = ORMMaterial3D.new()
	var reglages: Variant = recette.get("reglages")
	if reglages is Dictionary:
		for reglage: Variant in reglages:
			_regler(base, str(reglage), (reglages as Dictionary)[reglage])
	var cases_features: Variant = recette.get("features")
	if cases_features is Array:
		var liste_features := cases_features as Array
		for index in mini(liste_features.size(), BaseMaterial3D.FEATURE_MAX):
			base.set_feature(index as BaseMaterial3D.Feature, bool(liste_features[index]))
	var cases_flags: Variant = recette.get("flags")
	if cases_flags is Array:
		var liste_flags := cases_flags as Array
		for index in mini(liste_flags.size(), BaseMaterial3D.FLAG_MAX):
			base.set_flag(index as BaseMaterial3D.Flags, bool(liste_flags[index]))
	return base


# Change un réglage du matériau, seulement s'il existe, est du même type et est différent.
# (Dans le fichier JSON, les nombres entiers reviennent en nombres à virgule :
# on les remet entiers.)
func _regler(base: BaseMaterial3D, reglage: String, valeur: Variant) -> void:
	if valeur is float:
		valeur = int(valeur)
	var actuel: Variant = base.get(reglage)
	if actuel == null or typeof(actuel) != typeof(valeur):
		return
	if actuel != valeur:
		base.set(reglage, valeur)


func _charger_recettes() -> void:
	if not FileAccess.file_exists(FICHIER_RECETTES):
		return
	var donnees: Variant = JSON.parse_string(FileAccess.get_file_as_string(FICHIER_RECETTES))
	if not donnees is Dictionary:
		return
	for recette: Variant in (donnees as Dictionary).values():
		if not recette is Dictionary:
			continue
		var materiau := _materiau_de_recette(recette as Dictionary)
		if materiau == null:
			continue
		var cle := _cle(materiau)
		if cle.is_empty() or gardes.has(cle):
			continue
		materiau.get_rid()
		gardes[cle] = materiau
		recettes[cle] = recette


func _prevoir_sauvegarde() -> void:
	if sauvegarde_prevue:
		return
	sauvegarde_prevue = true
	# create_timer(durée, même en pause, pas dans la physique, sans tenir compte du ralenti).
	get_tree().create_timer(DELAI_SAUVEGARDE, true, false, true).timeout.connect(_sauvegarder)


func _sauvegarder() -> void:
	sauvegarde_prevue = false
	var fichier := FileAccess.open(FICHIER_RECETTES, FileAccess.WRITE)
	if fichier == null:
		return
	# JSON.stringify : transforme le dictionnaire en texte (format JSON).
	fichier.store_string(JSON.stringify(recettes))
	fichier.close()
