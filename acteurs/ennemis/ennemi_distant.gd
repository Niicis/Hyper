# ennemi_distant.gd
# Sur un TÉLÉPHONE en coop : le « pantin » d'un ennemi calculé par le serveur (PC B). Il ne pense
# pas : il glisse vers les positions reçues (15 par seconde) et joue la marche de son modèle.
# Il disparaît quand le serveur ne l'envoie plus (ennemi vaincu).
class_name EnnemiDistant
extends Node3D

var cible: Vector3 = Vector3.ZERO
var angle_cible: float = 0.0
var vitesse: float = 0.0
var anime: ModeleAnime = null
var barre: MeshInstance3D = null


static func creer(parent: Node, chemin_scene: String, lieu: Vector3) -> EnnemiDistant:
	var pantin := EnnemiDistant.new()
	pantin.name = "EnnemiDistant"
	pantin.cible = lieu
	parent.add_child(pantin)
	pantin.global_position = lieu
	pantin._habiller(chemin_scene)
	return pantin


# Même allure que le vrai : son modèle animé, sinon une copie de sa forme simple (« Corps »).
# instantiate() sans add_child : son script ne démarre pas, on ne fait que le regarder.
func _habiller(chemin_scene: String) -> void:
	var scene := load(chemin_scene) as PackedScene
	if scene == null:
		return
	var modele_vrai := scene.instantiate() as Node3D
	var fiche := modele_vrai.get("modele") as DescriptionModele
	anime = ModeleAnime.creer(self, fiche)
	if anime == null:
		var corps := modele_vrai.get_node_or_null(^"Corps") as Node3D
		if corps != null:
			var copie := corps.duplicate() as Node3D
			add_child(copie)
	modele_vrai.free()
	barre = MeshInstance3D.new()
	var forme := QuadMesh.new()
	forme.size = Vector2(1.0, 0.08)
	barre.mesh = forme
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	materiau.no_depth_test = true
	materiau.albedo_color = Color(0.9, 0.2, 0.2)
	barre.material_override = materiau
	barre.position.y = 2.2
	add_child(barre)


func recevoir(lieu: Vector3, angle: float, nouvelle_vitesse: float, part_de_vie: float) -> void:
	cible = lieu
	angle_cible = angle
	vitesse = nouvelle_vitesse
	if barre != null:
		barre.scale.x = maxf(part_de_vie, 0.01)


func _process(delta: float) -> void:
	var poids := 1.0 - exp(-12.0 * delta)
	global_position = global_position.lerp(cible, poids)
	rotation.y = lerp_angle(rotation.y, angle_cible, poids)
	if anime != null:
		anime.mettre_a_jour(delta, vitesse)
