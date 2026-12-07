# verifier_decor.gd
# Une vérification lancée par GitHub à chaque construction de la version web (pas dans le
# jeu). Godot, sans écran :
# 1. charge tous les scripts du projet (une erreur de script s'écrit dans le journal) ;
# 2. construit le décor de chaque plan de salle aux couleurs de chaque monde, et écrit ce
#    qui a été posé (lignes « VERIF ») ; puis ouvre le hub et refait les salles du monde 1
#    (comme dans le jeu, où l'on passe par le hub avant une partie).
# Lancée deux fois : avec l'éditeur (les scripts tels quels), puis avec la version
# « publiée » de Godot sur le jeu exporté (comme le navigateur).
# Sert à trouver une erreur qu'on ne verrait sinon qu'en jouant, dans le navigateur.
# Lancer : godot --headless --script res://outils/tests/verifier_decor.gd
# Ce script ne nomme aucune classe du jeu (seulement des chemins, avec load()) : ainsi, il
# se charge avant les autoloads (Options...) sans rien compiler d'autre.
extends SceneTree

const MONDES: Array[String] = [
	"res://donnees/mondes/ruines.tres",
	"res://donnees/mondes/crypte.tres",
	"res://donnees/mondes/glacier.tres",
]
const DOSSIER_PLANS: String = "res://niveaux/salles/"
const HUB: String = "res://niveaux/hub.tscn"

# Le nombre d'images passées : on essaie tout à la 1re, on s'arrête à la 2e (même si une
# erreur a coupé les essais en route).
var images: int = 0


# Appelée à chaque image ; renvoyer vrai arrête Godot.
func _process(_delta: float) -> bool:
	images += 1
	if images == 1:
		printerr("VERIF début")
		_charger_les_scripts("res://")
		printerr("VERIF scripts chargés")
		for chemin_monde in MONDES:
			_essayer_le_monde(chemin_monde)
		_essayer_le_hub()
		_essayer_le_monde(MONDES[0])
		printerr("VERIF fin")
	return images >= 2


# Charge chaque script (.gd, ou .gdc dans le jeu exporté) de ce dossier et de ses
# sous-dossiers.
func _charger_les_scripts(dossier: String) -> void:
	for nom in DirAccess.get_directories_at(dossier):
		if not nom.begins_with("."):
			_charger_les_scripts(dossier.path_join(nom))
	for nom in DirAccess.get_files_at(dossier):
		var chemin := dossier.path_join(nom.trim_suffix("c"))
		if nom.ends_with(".gd") or nom.ends_with(".gdc"):
			var script := load(chemin) as GDScript
			if script == null or not script.can_instantiate():
				printerr("VERIF script à revoir : ", chemin)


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
		_decrire(chemin_plan, salle)
		salle.free()


# Ouvre le hub une image (sa clairière se construit dans son _ready), puis le ferme.
func _essayer_le_hub() -> void:
	var scene := load(HUB) as PackedScene
	if scene == null:
		printerr("VERIF hub illisible")
		return
	var hub := scene.instantiate()
	root.add_child(hub)
	printerr("VERIF hub ouvert : ", hub.get_child_count(), " enfants")
	root.remove_child(hub)
	hub.free()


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
	printerr(
		"VERIF   ", nom.get_file(), " : ", formes, " formes, ", copies, " copies, sol caché = ",
		sol_cache, ", herbe = ", herbe
	)
