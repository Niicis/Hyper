# verifier_decor.gd
# Une vérification lancée par GitHub à chaque construction de la version web (jamais
# pendant une vraie partie). Le jeu, lancé sans écran avec « -- --verifier-decor » à la fin
# de la commande, ajoute ce nœud (voir jeu.gd), qui :
# 1. regarde le hub (le décor de sa clairière) ;
# 2. commence une vraie partie et regarde la première salle du monde 1 ;
# 3. construit le décor de chaque plan de salle aux couleurs de chaque monde ;
# 4. traverse les 4 mondes salle après salle en notant la mémoire (lignes « VERIF mémoire ») ;
# et écrit tout dans le journal (lignes « VERIF »). Lancée deux fois : avec l'éditeur
# (les scripts tels quels), puis avec la version « publiée » de Godot sur le jeu exporté
# (comme le navigateur). Sert à trouver une erreur qu'on ne verrait sinon qu'en jouant.
# Ce script ne nomme aucune classe du jeu (seulement des chemins, avec load()).
extends Node

const MONDES: Array[String] = [
	"res://donnees/mondes/ruines.tres",
	"res://donnees/mondes/crypte.tres",
	"res://donnees/mondes/glacier.tres",
	"res://donnees/mondes/volcan.tres",
]
const DOSSIER_PLANS: String = "res://niveaux/salles/"
## Au bout de tant de secondes, on quitte quoi qu'il arrive (même après une erreur).
const DUREE_MAX: float = 215.0
## Chaque boss essayé dans la salle (étape 251) : temps (s) de chaque moment (calme, attaques
## prêtes, énervé).
const DUREE_MOMENT_BOSS: float = 1.6
## La traversée (étape 257) : salles visitées dans chaque monde (la dernière = celle du boss),
## temps passé dans chacune (s), groupes dont on compte les nœuds, nombre de classes écrites.
const SALLES_PAR_MONDE: int = 4
const DUREE_PAR_SALLE: float = 3.0
const GROUPES_SUIVIS: Array[StringName] = [
	&"ennemis", &"effets_ennemis", &"projectiles", &"pieges", &"orbes", &"invocations",
]
const CLASSES_ECRITES: int = 10
## Les constructeurs de décor, et les étapes de leur construire(), essayées une à une :
## la version publiée de Godot n'écrit pas les erreurs de script (la fonction s'arrête
## sans rien dire), alors on écrit le résultat de chaque étape.
const PROPRIETES: Array[String] = [
	"plein_air", "kit", "kit_en_plus", "palette", "mur_devant", "objets_par_10_m",
	"lumieres_max", "couleur_lumieres", "dalles", "murs", "objets_au_sol", "hauteur_murs",
]
## Les tenues du héros (étape 235) : leur texture et leur ornement doivent se charger.
const TENUES: String = "res://donnees/tenues/catalogue.tres"
## Les armes (étape 243) : les scènes de leurs coups (projectiles, pièges...) doivent se charger.
const ARMES: String = "res://donnees/armes/catalogue.tres"
const SCENES_DES_COUPS: Array[String] = [
	"scene_projectile", "scene_posee", "scene_marque", "scene_trainee", "scene_zone_impact",
]
const CONSTRUCTEUR: String = "res://systemes/visuel/constructeur_decor.gd"
const PLEIN_AIR: String = "res://systemes/visuel/constructeur_plein_air.gd"
const ETAPES_DONJON: Array[String] = [
	"_habiller_sol", "_habiller_murs", "_habiller_obstacles", "_reserver_les_places",
	"_poser_les_accroches", "_poser_les_objets_au_sol", "_eparpiller", "_creer_les_formes",
]
const ETAPES_PLEIN_AIR: Array[String] = [
	"_hauteur_des_murs_du_kit", "_habiller_sol", "_habiller_murs", "_habiller_obstacles",
	"_reserver_les_places", "_tracer_les_chemins", "_poser_les_accroches",
	"_poser_les_objets_au_sol", "_eparpiller", "_semer_les_touffes", "_planter_le_dehors",
	"_creer_les_formes",
]


func _ready() -> void:
	# create_timer(durée, même en pause, en physique, en temps réel)
	get_tree().create_timer(DUREE_MAX, true, false, true).timeout.connect(_quitter)
	_verifier.call_deferred()


func _verifier() -> void:
	printerr("VERIF début")
	await get_tree().create_timer(3.0, true, false, true).timeout
	printerr("VERIF hub : ", _decrire(get_tree().current_scene))
	_verifier_tenues()
	_verifier_armes()
	# Une vraie partie, comme en jouant : le jeu construit la première salle du monde 1.
	get_node(^"/root/Jeu").call("commencer_partie")
	await get_tree().create_timer(8.0, true, false, true).timeout
	for salle in get_tree().get_nodes_in_group(&"salle"):
		printerr("VERIF partie, ", salle.name, " : ", _decrire(salle))
	await _essayer_les_boss()
	_pas_a_pas(MONDES[0], PLEIN_AIR, ETAPES_PLEIN_AIR)
	_pas_a_pas(MONDES[1], CONSTRUCTEUR, ETAPES_DONJON)
	for chemin_monde in MONDES:
		_essayer_le_monde(chemin_monde)
	await _traverser_les_mondes()
	printerr("VERIF fin")
	_quitter()


func _quitter() -> void:
	get_tree().quit()


# Dit si ce mot est écrit dans le fichier de cette ressource (dans le jeu exporté, une
# fiche .tres est remplacée par un fichier .res, indiqué dans un petit fichier « .remap »).
func _chercher_dans_le_fichier(chemin: String, mot: String) -> void:
	var fichier := chemin
	if FileAccess.file_exists(chemin + ".remap"):
		var remap := ConfigFile.new()
		remap.load(chemin + ".remap")
		fichier = str(remap.get_value("remap", "path", chemin))
	var octets := FileAccess.get_file_as_bytes(fichier)
	var trouve := octets.hex_encode().find(mot.to_utf8_buffer().hex_encode()) >= 0
	printerr("VERIF     fichier ", fichier, " (", octets.size(), " octets) contient « ", mot,
		" » : ", trouve)
	# La même fiche, relue sans le cache (comme neuve).
	var neuve := ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
	if neuve != null:
		printerr("VERIF     relue : dalles = ", neuve.get("dalles"))


# Construit le décor d'un plan étape par étape, en écrivant ce que chaque étape renvoie
# (« <null> » pour une étape sans résultat... ou arrêtée par une erreur).
func _pas_a_pas(chemin_monde: String, chemin_constructeur: String, etapes: Array[String]) -> void:
	var decor: Resource = load(chemin_monde).get("decor")
	var script_decor := decor.get_script() as Script
	printerr("VERIF pas à pas ", chemin_monde, " : script ", script_decor.resource_path)
	for propriete in PROPRIETES:
		var valeur: Variant = decor.get(propriete)
		printerr("VERIF     ", propriete, " = ", valeur, " (", type_string(typeof(valeur)), ")")
	_chercher_dans_le_fichier(decor.resource_path, "dalle_cassee_a")
	var salle := (load(DOSSIER_PLANS + "salle_cour.tscn") as PackedScene).instantiate()
	var forme := salle.get_node_or_null(^"Sol/Forme")
	var maillage: Variant = forme.get("mesh") if forme != null else null
	printerr("VERIF     Sol/Forme = ", forme, ", mesh = ", maillage, ", boîte = ", maillage is BoxMesh)
	var script_constructeur := load(chemin_constructeur) as GDScript
	printerr("VERIF     constructeur valide = ", script_constructeur.can_instantiate())
	var constructeur: Object = script_constructeur.new(decor, salle)
	printerr("VERIF     constructeur = ", constructeur)
	constructeur.call("_lire_kit", decor.get("kit"))
	constructeur.call("_lire_kit", decor.get("kit_en_plus"))
	var dalle: Variant = constructeur.call("_piece_au_hasard", decor.get("dalles"))
	printerr("VERIF     une dalle = ", dalle)
	for etape in etapes:
		printerr("VERIF     ", etape, " -> ", constructeur.call(etape))
	printerr("VERIF     sols = ", constructeur.get("sols"), ", ", _decrire(salle))
	salle.free()


# Habille chaque plan aux couleurs de ce monde, puis dit ce qui a été posé.
func _essayer_le_monde(chemin_monde: String) -> void:
	var monde := load(chemin_monde)
	if monde == null:
		printerr("VERIF ", chemin_monde, " : monde illisible")
		return
	printerr("VERIF ", chemin_monde, " : decor = ", monde.get("decor"))
	for nom in DirAccess.get_files_at(DOSSIER_PLANS):
		var chemin_plan := DOSSIER_PLANS + nom.trim_suffix(".remap")
		if not chemin_plan.ends_with(".tscn"):
			continue
		var scene := load(chemin_plan) as PackedScene
		if scene == null:
			printerr("VERIF   ", chemin_plan, " : plan illisible")
			continue
		var salle := scene.instantiate()
		monde.call("habiller", salle)
		printerr("VERIF   ", nom.get_basename(), " : ", _decrire(salle))
		salle.free()


# Le nombre de formes de décor posées (et de copies), le sol caché ou non, l'herbe.
func _decrire(lieu: Node) -> String:
	if lieu == null:
		return "rien"
	var formes := 0
	var copies := 0
	for enfant in lieu.find_children("*", "MultiMeshInstance3D", true, false):
		formes += 1
		var dessin := enfant as MultiMeshInstance3D
		if dessin.multimesh != null:
			copies += dessin.multimesh.instance_count
	var sol := lieu.get_node_or_null(^"Sol/Forme") as Node3D
	var sol_cache := sol != null and not sol.visible
	var herbe := lieu.get_node_or_null(^"Herbe") != null
	return "%d formes, %d copies, sol caché = %s, herbe = %s" % [formes, copies, sol_cache, herbe]


# Chaque coup de chaque arme (combo, coups à débloquer, spéciales, étape 243) : ses scènes
# se créent-elles, avec leur script ? (Une erreur de script ne se verrait qu'en jouant.)
func _verifier_armes() -> void:
	var catalogue: Resource = load(ARMES)
	if catalogue == null:
		printerr("VERIF armes : catalogue introuvable")
		return
	for arme: Resource in catalogue.get("armes"):
		var attaques: Array[Resource] = []
		for attaque: Resource in arme.get("combo"):
			attaques.append(attaque)
		for coup: Resource in arme.get("coups"):
			attaques.append(coup.get("attaque"))
		for speciale: Resource in arme.get("speciales"):
			attaques.append(speciale.get("attaque"))
		attaques.append(arme.get("attaque_chargee"))
		attaques.append(arme.get("attaque_speciale"))
		var scenes := 0
		var problemes: Array[String] = []
		for attaque: Resource in attaques:
			if attaque == null:
				continue
			for propriete in SCENES_DES_COUPS:
				var scene := attaque.get(propriete) as PackedScene
				if scene == null:
					continue
				scenes += 1
				var noeud := scene.instantiate()
				if noeud == null:
					problemes.append("%s (%s)" % [attaque.get("nom"), propriete])
					continue
				var script := noeud.get_script() as Script
				if _a_un_script(scene) and (script == null or not script.can_instantiate()):
					problemes.append("%s (%s)" % [attaque.get("nom"), propriete])
				noeud.free()
		printerr(
			"VERIF arme ", arme.get("nom"), " : ", attaques.size(), " coups, ", scenes,
			" scènes, en erreur : ", problemes
		)


# La scène dit-elle que son nœud principal a un script ? (Une traînée de particules n'en a pas.)
func _a_un_script(scene: PackedScene) -> bool:
	var etat := scene.get_state()
	for i in etat.get_node_property_count(0):
		if etat.get_node_property_name(0, i) == &"script":
			return true
	return false


# Chaque tenue du héros (étape 235) : sa texture repeinte et son ornement se chargent-ils ?
# (Ils sont chargés par leur chemin écrit en texte : un oubli ne se verrait qu'en jouant.)
func _verifier_tenues() -> void:
	var catalogue: Resource = load(TENUES)
	if catalogue == null:
		printerr("VERIF tenues : catalogue introuvable")
		return
	for tenue: Resource in catalogue.get("tenues"):
		var fiche: Resource = tenue.get("modele")
		var texture := str(fiche.get("texture"))
		var ornement := str(fiche.get("objet_tete"))
		# Les objets d'arme faits d'une scène (le kunai de l'arme de jet, étape 242).
		var objets_ok := true
		var objets: Dictionary = fiche.get("objets_des_armes")
		for objet: Variant in objets.values():
			if str(objet).begins_with("res://") and load(str(objet)) == null:
				objets_ok = false
		printerr(
			"VERIF tenue ", tenue.get("nom"), " : texture ",
			texture.is_empty() or load(texture) != null, ", ornement ",
			ornement.is_empty() or load(ornement) != null, ", objets d'arme ", objets_ok
		)
		# Les modèles de Buddy avec cette tenue (étape 265 : les grenouilles de la tenue Ninja).
		var modeles_buddy: Array = tenue.get("modeles_buddy")
		if not modeles_buddy.is_empty():
			var charges := 0
			for modele_buddy: Resource in modeles_buddy:
				if modele_buddy != null and load(str(modele_buddy.get("fichier"))) != null:
					charges += 1
			printerr(
				"VERIF tenue ", tenue.get("nom"), " : modèles de Buddy chargés ", charges,
				" sur ", modeles_buddy.size()
			)


# Les boss de chaque monde (étape 251 : deux par monde) : chacun est posé un instant dans la
# première salle de la partie, puis ses attaques sont rendues prêtes, puis il s'énerve. Une erreur
# dans son script s'écrit alors dans le journal (avec l'éditeur).
func _essayer_les_boss() -> void:
	var salle := get_tree().get_first_node_in_group(&"salle") as Node3D
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Node3D
	if salle == null or joueur == null:
		printerr("VERIF boss : pas de salle ou pas de héros")
		return
	joueur.set("invulnerable", true)
	for chemin_monde in MONDES:
		var monde: Resource = load(chemin_monde)
		var type_boss: Resource = monde.get("type_boss")
		for scene: PackedScene in type_boss.get("ennemis"):
			await _essayer_le_boss(scene, salle, joueur)
	if is_instance_valid(joueur):
		joueur.set("invulnerable", false)


func _essayer_le_boss(scene: PackedScene, salle: Node3D, joueur: Node3D) -> void:
	var boss := scene.instantiate() as Node3D
	var script := boss.get_script() as Script
	var nom := str(boss.get("nom_bestiaire"))
	if script == null or not script.can_instantiate():
		printerr("VERIF boss ", nom, " : script en erreur")
		boss.free()
		return
	salle.add_child(boss)
	boss.global_position = joueur.global_position + Vector3(0.0, 0.0, -4.0)
	await get_tree().create_timer(DUREE_MOMENT_BOSS, true, false, true).timeout
	_rendre_les_attaques_pretes(boss)
	await get_tree().create_timer(DUREE_MOMENT_BOSS, true, false, true).timeout
	if is_instance_valid(boss) and boss.has_method("_s_enerver"):
		boss.call("_s_enerver")
		_rendre_les_attaques_pretes(boss)
	await get_tree().create_timer(DUREE_MOMENT_BOSS, true, false, true).timeout
	printerr(
		"VERIF boss ", nom, " : essayé (jeu en pause = ", get_tree().paused,
		"), encore là = ", is_instance_valid(boss)
	)
	for groupe: StringName in [&"ennemis", &"effets_ennemis", &"projectiles"]:
		for noeud in get_tree().get_nodes_in_group(groupe):
			noeud.queue_free()
	await get_tree().process_frame


# Toutes ses recharges (« temps_avant_... ») à 0 : il choisit tout de suite une autre attaque.
func _rendre_les_attaques_pretes(boss: Node) -> void:
	if not is_instance_valid(boss):
		return
	for propriete in boss.get_property_list():
		var nom := str(propriete["name"])
		if nom.begins_with("temps_avant_") and typeof(boss.get(nom)) == TYPE_FLOAT:
			boss.set(nom, 0.0)


# La traversée (étape 257 : le jeu semblait plus fragile à partir de la fin du monde 3) : chaque
# monde, salle après salle, comme en jouant (héros invincible), en notant la mémoire et le nombre
# d'objets. Une fuite se voit comme un nombre qui monte sans jamais redescendre.
func _traverser_les_mondes() -> void:
	var partie := get_tree().get_first_node_in_group(&"partie")
	var joueur := get_tree().get_first_node_in_group(&"joueur")
	if partie == null or joueur == null:
		printerr("VERIF traversée : pas de partie ou pas de héros")
		return
	joueur.set("invulnerable", true)
	_noter_la_memoire("avant la traversée")
	var mondes: Array = partie.get("mondes")
	var salles_avant := 0
	for index in mondes.size():
		var monde: Resource = mondes[index]
		# Comme en vraie partie : la difficulté (ennemis en plus, élites) suit les salles passées.
		partie.set("salles_traversees", salles_avant)
		partie.call("_entrer_dans_monde", index)
		await _attendre_le_changement(partie)
		await _attendre(DUREE_PAR_SALLE)
		_noter_la_memoire("monde %d, entrée" % (index + 1))
		var a_visiter: Array[Resource] = []
		for type: Resource in monde.get("types_au_choix"):
			if a_visiter.size() < SALLES_PAR_MONDE - 1:
				a_visiter.append(type)
		a_visiter.append(monde.get("type_boss"))
		for type in a_visiter:
			partie.call("_changer_de_salle", type)
			await _attendre_le_changement(partie)
			await _attendre(DUREE_PAR_SALLE)
			_noter_la_memoire("monde %d, %s" % [index + 1, type.get("nom")])
		salles_avant += int(monde.get("nombre_salles"))
	if is_instance_valid(joueur):
		joueur.set("invulnerable", false)


func _attendre(duree: float) -> void:
	await get_tree().create_timer(duree, true, false, true).timeout


# Attend la fin du changement de salle ou de monde (écran noir), 10 s au plus.
func _attendre_le_changement(partie: Node) -> void:
	await _attendre(0.1)
	var tours := 0
	while is_instance_valid(partie) and bool(partie.get("changement_en_cours")) and tours < 100:
		await _attendre(0.1)
		tours += 1


# Une ligne « VERIF mémoire » : objets, nœuds, ressources, mémoire, puis les groupes suivis et
# les classes de nœuds les plus nombreuses dans tout le jeu.
func _noter_la_memoire(moment: String) -> void:
	# (Mémoire vidéo : 0 sans carte graphique, comme sur GitHub ; mesurée avec un vrai affichage.)
	var modele := "objets %d, nœuds %d, orphelins %d, ressources %d, mémoire %.1f Mo, " \
		+ "vidéo %.1f Mo (textures %.1f)"
	var texte := modele % [
		Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
	]
	var groupes: Array[String] = []
	for groupe in GROUPES_SUIVIS:
		groupes.append("%s %d" % [groupe, get_tree().get_nodes_in_group(groupe).size()])
	printerr("VERIF mémoire ", moment, " : ", texte, " ; ", ", ".join(groupes))
	printerr("VERIF   classes : ", _classes_nombreuses())


# Les classes de nœuds les plus nombreuses (le nom du script s'il y en a un).
func _classes_nombreuses() -> String:
	var comptes: Dictionary = {}
	for noeud in get_tree().root.find_children("*", "", true, false):
		var nom := noeud.get_class()
		var script := noeud.get_script() as Script
		if script != null and not script.resource_path.is_empty():
			nom = script.resource_path.get_file().get_basename()
		comptes[nom] = int(comptes.get(nom, 0)) + 1
	var noms: Array = comptes.keys()
	noms.sort_custom(func(a: Variant, b: Variant) -> bool: return comptes[a] > comptes[b])
	var morceaux: Array[String] = []
	for nom: Variant in noms.slice(0, CLASSES_ECRITES):
		morceaux.append("%s %d" % [nom, comptes[nom]])
	return ", ".join(morceaux)
