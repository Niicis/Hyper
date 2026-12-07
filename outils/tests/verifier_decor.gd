# verifier_decor.gd
# Une vérification lancée par GitHub à chaque construction de la version web (pas dans le
# jeu). Godot, sans écran :
# 1. charge tous les scripts du projet (une erreur de script s'écrit dans le journal) ;
# 2. construit le décor d'une salle et d'une arène de boss de chaque monde, et écrit ce
#    qui a été posé (lignes « VERIF »).
# Sert à trouver une erreur qu'on ne verrait sinon qu'en jouant, dans le navigateur.
# Lancer : godot --headless --script res://outils/tests/verifier_decor.gd
extends SceneTree

const MONDES: Array[String] = [
	"res://donnees/mondes/ruines.tres",
	"res://donnees/mondes/crypte.tres",
	"res://donnees/mondes/glacier.tres",
]
const PLANS: Array[String] = [
	"res://niveaux/salles/salle_cour.tscn",
	"res://niveaux/salles/arene_boss_cour.tscn",
]


func _initialize() -> void:
	_charger_les_scripts("res://")
	for chemin_monde in MONDES:
		_essayer_le_monde(chemin_monde)
	print("VERIF fin")
	quit()


# Charge chaque script (.gd) de ce dossier et de ses sous-dossiers.
func _charger_les_scripts(dossier: String) -> void:
	for nom in DirAccess.get_directories_at(dossier):
		if not nom.begins_with("."):
			_charger_les_scripts(dossier.path_join(nom))
	for nom in DirAccess.get_files_at(dossier):
		if nom.ends_with(".gd"):
			var script := load(dossier.path_join(nom)) as GDScript
			if script == null or not script.can_instantiate():
				print("VERIF script à revoir : ", dossier.path_join(nom))


# Habille chaque plan aux couleurs de ce monde, puis dit ce qui a été posé.
func _essayer_le_monde(chemin_monde: String) -> void:
	var monde := load(chemin_monde) as Monde
	if monde == null:
		print("VERIF ", chemin_monde, " : monde illisible")
		return
	print("VERIF ", chemin_monde, " : decor = ", monde.decor)
	for chemin_plan in PLANS:
		var scene := load(chemin_plan) as PackedScene
		var salle := scene.instantiate()
		monde.habiller(salle)
		_decrire(chemin_plan, salle)
		salle.free()


# Le nombre de formes de décor posées (et de copies), le sol caché ou non, l'herbe.
func _decrire(nom: String, salle: Node) -> void:
	var formes := 0
	var copies := 0
	for enfant in salle.find_children("*", "MultiMeshInstance3D", true, false):
		formes += 1
		var dessin := enfant as MultiMeshInstance3D
		if dessin.multimesh != null:
			copies += dessin.multimesh.instance_count
	var sol := salle.get_node_or_null(^"Sol/Forme") as Node3D
	var sol_cache := sol != null and not sol.visible
	var herbe := salle.get_node_or_null(^"Herbe") != null
	print(
		"VERIF   ", nom, " : ", formes, " formes, ", copies, " copies, sol caché = ",
		sol_cache, ", herbe = ", herbe
	)
