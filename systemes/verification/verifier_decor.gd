# verifier_decor.gd
# Une vérification lancée par GitHub à chaque construction de la version web (jamais
# pendant une vraie partie). Le jeu, lancé sans écran avec « -- --verifier-decor » à la fin
# de la commande, ajoute ce nœud (voir jeu.gd), qui :
# 1. regarde le hub (le décor de sa clairière) ;
# 2. commence une vraie partie et regarde la première salle du monde 1 ;
# 3. construit le décor de chaque plan de salle aux couleurs de chaque monde ;
# et écrit tout dans le journal (lignes « VERIF »). Lancée deux fois : avec l'éditeur
# (les scripts tels quels), puis avec la version « publiée » de Godot sur le jeu exporté
# (comme le navigateur). Sert à trouver une erreur qu'on ne verrait sinon qu'en jouant.
# Ce script ne nomme aucune classe du jeu (seulement des chemins, avec load()).
extends Node

const MONDES: Array[String] = [
	"res://donnees/mondes/ruines.tres",
	"res://donnees/mondes/crypte.tres",
	"res://donnees/mondes/glacier.tres",
]
const DOSSIER_PLANS: String = "res://niveaux/salles/"
## Au bout de tant de secondes, on quitte quoi qu'il arrive (même après une erreur).
const DUREE_MAX: float = 90.0


func _ready() -> void:
	# create_timer(durée, même en pause, en physique, en temps réel)
	get_tree().create_timer(DUREE_MAX, true, false, true).timeout.connect(_quitter)
	_verifier.call_deferred()


func _verifier() -> void:
	printerr("VERIF début")
	await get_tree().create_timer(3.0, true, false, true).timeout
	printerr("VERIF hub : ", _decrire(get_tree().current_scene))
	# Une vraie partie, comme en jouant : le jeu construit la première salle du monde 1.
	get_node(^"/root/Jeu").call("commencer_partie")
	await get_tree().create_timer(8.0, true, false, true).timeout
	for salle in get_tree().get_nodes_in_group(&"salle"):
		printerr("VERIF partie, ", salle.name, " : ", _decrire(salle))
	for chemin_monde in MONDES:
		_essayer_le_monde(chemin_monde)
	printerr("VERIF fin")
	_quitter()


func _quitter() -> void:
	get_tree().quit()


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
