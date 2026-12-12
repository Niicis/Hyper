# Essai sans écran : une partie JOUÉE toute seule, des 4 mondes, pour chercher les plantages.
# Lancement : godot --headless --fixed-fps 60 -- --partie-auto
# Le héros (invincible) fonce sur l'ennemi le plus proche et attaque (épée, spéciale, sort,
# roulades), prend les cartes au hasard à chaque niveau et un trésor après chaque salle. À chaque
# salle : une ligne « AUTO » (mémoire, pic de mémoire, nœuds, objets, ennemis, effets, temps).
# (Dans outils/ : pas exporté avec le jeu.)
extends Node

const SALLE_MAX: float = 90.0
const XP_EN_PLUS_PAR_SALLE: float = 60.0
const DEPLACEMENTS: Array[StringName] = [
	&"deplacement_droite", &"deplacement_gauche", &"deplacement_bas", &"deplacement_haut",
]
const CATALOGUE_TRESOR: String = "res://donnees/bonus/catalogue_tresor.tres"

var partie: Node = null
var joueur: Node3D = null
var temps_action: float = 0.0
var hasard := RandomNumberGenerator.new()
var debut_ms: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hasard.seed = 7
	_jouer.call_deferred()


func _jouer() -> void:
	await get_tree().create_timer(1.0).timeout
	get_node(^"/root/Jeu").call("commencer_partie")
	while partie == null or joueur == null:
		await get_tree().process_frame
		partie = get_tree().get_first_node_in_group(&"partie")
		joueur = get_tree().get_first_node_in_group(&"joueur") as Node3D
	await _attendre_le_changement()
	joueur.set("invulnerable", true)
	debut_ms = Time.get_ticks_msec()
	var mondes: Array = partie.get("mondes")
	var salles_avant := 0
	for index in mondes.size():
		var monde: Resource = mondes[index]
		partie.set("salles_traversees", salles_avant)
		if index > 0:
			partie.call("_entrer_dans_monde", index)
			await _attendre_le_changement()
		await _combattre("monde %d, entrée" % (index + 1))
		var types: Array = monde.get("types_au_choix")
		for numero in int(monde.get("nombre_salles")) - 1:
			partie.call("_changer_de_salle", types[numero % types.size()])
			await _attendre_le_changement()
			await _combattre("monde %d, salle %d" % [index + 1, numero + 2])
		partie.call("_changer_de_salle", monde.get("type_boss"))
		await _attendre_le_changement()
		await _combattre("monde %d, BOSS" % (index + 1))
		salles_avant += int(monde.get("nombre_salles"))
	printerr("AUTO fin, %d s de jeu" % ((Time.get_ticks_msec() - debut_ms) / 1000))
	get_tree().quit()


# Joue la salle jusqu'à ce qu'elle soit finie (ou SALLE_MAX secondes), puis note la mémoire.
func _combattre(moment: String) -> void:
	var salle: Node = partie.get("salle_actuelle")
	var temps := 0.0
	var pic_noeuds := 0
	while is_instance_valid(salle) and not bool(salle.get("est_terminee")) and temps < SALLE_MAX:
		await get_tree().physics_frame
		var delta := get_physics_process_delta_time()
		temps += delta
		_choisir_les_cartes()
		# (Une roulade ou une Traversée remet « invulnerable » à faux en finissant.)
		joueur.set("invulnerable", true)
		# (Les malus font des dégâts même à un héros invincible : on le garde en vie.)
		var vie := joueur.get("points_de_vie") as PointsDeVie
		vie.actuels = vie.maximum
		_piloter(delta)
		if fmod(temps, 20.0) < delta:
			printerr("AUTO   pendant le combat (%.0f s) : %s" % [temps, _compter_les_groupes()])
		pic_noeuds = maxi(pic_noeuds, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	_relacher()
	# Comme une vraie partie qui avance : de l'expérience en plus et un trésor.
	var bonus_xp := XP_EN_PLUS_PAR_SALLE * (1.0 + float(partie.get("index_monde")))
	(joueur.get("experience") as Node).call("gagner", bonus_xp)
	var hud := get_tree().get_first_node_in_group(&"hud")
	hud.call("ouvrir_tresor", load(CATALOGUE_TRESOR))
	for _i in 120:
		await get_tree().process_frame
		_choisir_les_cartes()
	var modele := "AUTO %s : %.0f s%s, mémoire %.1f Mo (pic %.1f), nœuds %d (pic %d), " \
		+ "objets %d, ressources %d, niveau %d, cartes %d ; %s"
	printerr(modele % [
		moment, temps, _pourquoi_pas_finie(salle) if temps >= SALLE_MAX else "",
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), pic_noeuds,
		Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		int((joueur.get("experience") as Node).get("niveau")), (joueur.get("objets") as Array).size(),
		_compter_les_groupes(),
	])


# Le héros va vers l'ennemi le plus proche et l'attaque.
func _piloter(delta: float) -> void:
	var cible: Node3D = null
	var meilleure := INF
	for ennemi in get_tree().get_nodes_in_group(&"ennemis"):
		var distance := joueur.global_position.distance_squared_to((ennemi as Node3D).global_position)
		if distance < meilleure:
			meilleure = distance
			cible = ennemi as Node3D
	_relacher_deplacement()
	if cible == null:
		return
	var vers := cible.global_position - joueur.global_position
	vers.y = 0.0
	if vers.length() > 1.6:
		var direction := vers.normalized()
		_presser("deplacement_droite", direction.x)
		_presser("deplacement_gauche", -direction.x)
		_presser("deplacement_bas", direction.z)
		_presser("deplacement_haut", -direction.z)
	temps_action -= delta
	if temps_action > 0.0:
		return
	temps_action = 0.15
	if Input.is_action_pressed(&"attaque"):
		Input.action_release(&"attaque")
	else:
		Input.action_press(&"attaque")
	for action in [&"attaque_speciale", &"sort", &"esquive"]:
		Input.action_release(action)
		if hasard.randf() < 0.08:
			Input.action_press(action)


func _presser(action: StringName, force: float) -> void:
	if force > 0.1:
		Input.action_press(action, force)


func _relacher_deplacement() -> void:
	for action in DEPLACEMENTS:
		Input.action_release(action)


func _relacher() -> void:
	_relacher_deplacement()
	for action in [&"attaque", &"attaque_speciale", &"sort", &"esquive"]:
		Input.action_release(action)


# Écran de choix ouvert (niveau, trésor, bonus) : une carte au hasard.
func _choisir_les_cartes() -> void:
	var hud := get_tree().get_first_node_in_group(&"hud")
	if hud == null or not (hud.get("ecran_niveau") as Control).visible:
		return
	var possibles: Array[Node] = []
	for carte in (hud.get("cartes") as Node).get_children():
		var une := carte as CarteChoix
		if une != null and not une.disabled and une.choisissable:
			possibles.append(carte)
	if not possibles.is_empty():
		(possibles[hasard.randi() % possibles.size()] as CarteChoix).pressed.emit()


func _compter_les_groupes() -> String:
	var textes: Array[String] = []
	var groupes: Array[StringName] = [&"ennemis", &"invocations", &"effets_ennemis",
		Projectile.GROUPE, &"pieges", &"orbes", ZoneElement.GROUPE, TornadeFeu.GROUPE]
	for groupe in groupes:
		textes.append("%s %d" % [groupe, get_tree().get_nodes_in_group(groupe).size()])
	textes.append("Label3D %d" % get_tree().root.find_children("*", "Label3D", true, false).size())
	var barres := 0
	for barre in get_tree().root.find_children("BarreVie", "", true, false):
		barres += 1 if (barre as Node3D).visible else 0
	textes.append("barres de vie montrées %d" % barres)
	var particules := get_tree().root.find_children("*", "CPUParticles3D", true, false)
	textes.append("particules %d" % particules.size())
	return ", ".join(textes)


func _attendre_le_changement() -> void:
	await get_tree().create_timer(0.2).timeout
	var tours := 0
	while is_instance_valid(partie) and bool(partie.get("changement_en_cours")) and tours < 200:
		await get_tree().create_timer(0.1).timeout
		tours += 1


# Une salle pas finie : en pause ? écran ouvert ? vague en attente ?
func _pourquoi_pas_finie(salle: Node) -> String:
	var ouverts: Array[String] = []
	for calque in get_tree().root.find_children("*", "CanvasLayer", true, false):
		for enfant in calque.get_children():
			if enfant is Control and (enfant as Control).visible and enfant.name.begins_with("Ecran"):
				ouverts.append(str(enfant.name))
	return " (PAS FINIE : pause %s, attente %s, ouverts %s)" % [
		get_tree().paused, salle.get("en_attente") if is_instance_valid(salle) else "?", ouverts]
