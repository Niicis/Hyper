# ennemi_distant.gd
# Sur un TÉLÉPHONE en coop : le « pantin » d'un ennemi calculé par le serveur (PC B). Il ne pense
# pas : il glisse vers les positions reçues (15 par seconde) et joue la marche de son modèle.
# Il disparaît quand le serveur ne l'envoie plus (ennemi vaincu).
# Comme le mannequin du hub, il est dans le groupe « ennemis » avec une forme solide : les coups du
# joueur le trouvent, et recevoir_coup() les envoie au serveur, qui les applique au vrai ennemi.
class_name EnnemiDistant
extends StaticBody3D

var id_reseau: int = 0

var cible: Vector3 = Vector3.ZERO
var angle_cible: float = 0.0
var vitesse: float = 0.0
var anime: ModeleAnime = null
var barre: MeshInstance3D = null
# La zone de son attaque au sol (copie de celle du vrai), montrée quand il prépare un coup.
var visuel_arc: VisuelArc = null
var chemin_menace: String = ""
var est_mort: bool = false


static func creer(parent: Node, id: int, chemin_scene: String, lieu: Vector3) -> EnnemiDistant:
	var pantin := EnnemiDistant.new()
	pantin.name = "EnnemiDistant%d" % id
	pantin.id_reseau = id
	pantin.cible = lieu
	pantin.add_to_group(&"ennemis")
	parent.add_child(pantin)
	pantin.global_position = lieu
	pantin._habiller(chemin_scene)
	# Il apparaît dans un cercle, comme le vrai.
	pantin.add_child(CercleApparition.creer(Color(0.9, 0.3, 0.35), 0.6))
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
	# Sa forme solide (pour être touché par les coups et les projectiles du joueur).
	var forme := modele_vrai.get_node_or_null(^"Collision") as Node3D
	if forme != null:
		add_child(forme.duplicate() as Node3D)
	var arc := modele_vrai.get_node_or_null(^"VisuelArc") as VisuelArc
	if arc != null:
		visuel_arc = arc.duplicate() as VisuelArc
		add_child(visuel_arc)
	modele_vrai.free()
	barre = MeshInstance3D.new()
	var plaque := QuadMesh.new()
	plaque.size = Vector2(1.0, 0.08)
	barre.mesh = plaque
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


# Le serveur dit quelle attaque il prépare ou porte (vide : aucune) : on montre sa zone au sol,
# et il se teinte de rouge, comme le vrai.
func menacer(chemin_attaque: String) -> void:
	if chemin_attaque == chemin_menace:
		return
	chemin_menace = chemin_attaque
	var attaque := load(chemin_attaque) as Attaque if not chemin_attaque.is_empty() else null
	# Le geste de son attaque (coup d'épée, sort, bond...), comme le vrai au début de son attaque.
	if anime != null and attaque != null:
		anime.jouer_attaque(attaque, 1.0)
	if visuel_arc != null:
		if attaque != null:
			visuel_arc.montrer(attaque, 0.35, true)
		else:
			visuel_arc.cacher()
	if anime != null:
		anime.voiler(Color(1.0, 0.2, 0.1, 0.35) if attaque != null else Color.TRANSPARENT)


# Un coup du joueur : on l'affiche tout de suite (chiffre, micro-pause) et on l'envoie au serveur.
func recevoir_coup(coup: Coup) -> void:
	if est_mort:
		return
	if coup.degats > 0.0:
		ChiffreDegats.afficher(self, coup.degats, Color.WHITE)
	# Il accuse le coup (sans couper son attaque).
	if anime != null and chemin_menace.is_empty():
		anime.jouer_action(anime.description.anim_touche, 0.4, false)
	if coup.source is Joueur:
		Ressenti.quand_coup_porte(coup)
		(coup.source as Joueur).combat.compter_coup_pour_la_speciale(coup)
	Reseau.envoyer_coup(id_reseau, coup)


func peut_etre_touche() -> bool:
	return not est_mort


# Le serveur ne l'envoie plus : il est vaincu. Il tombe, rétrécit, puis disparaît.
func mourir() -> void:
	est_mort = true
	remove_from_group(&"ennemis")
	set_process(false)
	if visuel_arc != null:
		visuel_arc.cacher()
	var animation := create_tween()
	if anime != null:
		anime.voiler(Color.TRANSPARENT)
		anime.mourir()
		animation.tween_interval(0.7)
		animation.tween_property(anime, "scale", anime.scale * 0.01, 0.3)
	else:
		animation.tween_property(self, "scale", Vector3.ONE * 0.01, 0.3)
	animation.tween_callback(queue_free)


func _process(delta: float) -> void:
	var poids := 1.0 - exp(-12.0 * delta)
	global_position = global_position.lerp(cible, poids)
	rotation.y = lerp_angle(rotation.y, angle_cible, poids)
	if anime != null:
		anime.mettre_a_jour(delta, vitesse)
