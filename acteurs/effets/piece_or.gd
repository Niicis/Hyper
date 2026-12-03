# piece_or.gd
# Les pièces d'or lâchées par un ennemi vaincu : elles sautent, puis volent
# vers le joueur, qui les ramasse automatiquement.
# Les gouttes d'Essence (goutte_essence.gd) sont une sorte de pièce : elles volent
# pareil, mais ont une autre forme et rapportent de l'Essence.
class_name PieceOr
extends MeshInstance3D

const COULEUR_OR: Color = Color(1.0, 0.82, 0.25)

var joueur: Joueur
var montant: int = 0
# Position au moment où la pièce commence à voler vers le joueur.
var depart: Vector3 = Vector3.ZERO


# « static » : PieceOr.lancer(ennemi, joueur, 5) crée la pièce et la fait voler.
static func lancer(depuis: Node3D, joueur_cible: Joueur, montant_or: int) -> void:
	if montant_or <= 0 or joueur_cible == null:
		return
	PieceOr.faire_voler(PieceOr.new(), depuis, joueur_cible, montant_or)


# Commun aux pièces et aux gouttes d'Essence : place le butin et le fait voler.
static func faire_voler(butin: PieceOr, depuis: Node3D, joueur_cible: Joueur, valeur: int) -> void:
	butin.joueur = joueur_cible
	butin.montant = valeur
	butin.mesh = butin.fabriquer_forme()
	butin.top_level = true
	butin.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	depuis.get_parent().add_child(butin)
	butin.global_position = depuis.global_position + Vector3(0.0, 1.0, 0.0)
	butin.animer()


# La forme : une pièce dorée. (Une goutte d'Essence remplace cette fonction.)
func fabriquer_forme() -> Mesh:
	var forme := CylinderMesh.new()
	forme.top_radius = 0.2
	forme.bottom_radius = 0.2
	forme.height = 0.06
	var materiau := StandardMaterial3D.new()
	materiau.albedo_color = COULEUR_OR
	materiau.emission_enabled = true
	materiau.emission = COULEUR_OR
	forme.material = materiau
	return forme


func animer() -> void:
	var animation := create_tween()
	# 1. Elle saute un peu en tournant...
	animation.tween_property(self, "position:y", position.y + 1.0, 0.25)
	animation.parallel().tween_property(self, "rotation:z", PI, 0.25)
	# 2. ... puis vole vers le joueur (tween_method appelle _voler de 0 à 1).
	animation.tween_callback(_noter_depart)
	animation.tween_method(_voler, 0.0, 1.0, 0.35)
	animation.tween_callback(_encaisser)


func _noter_depart() -> void:
	depart = global_position


# t va de 0 (au départ) à 1 (arrivée sur le joueur, même s'il s'est déplacé).
func _voler(t: float) -> void:
	if not is_instance_valid(joueur):
		return
	var arrivee := joueur.global_position + Vector3(0.0, 1.0, 0.0)
	global_position = depart.lerp(arrivee, t)


func _encaisser() -> void:
	if is_instance_valid(joueur) and not joueur.est_mort:
		encaisser()
	queue_free()


# Ce que rapporte le butin en arrivant (une goutte d'Essence remplace cette fonction).
func encaisser() -> void:
	# Un bonus peut augmenter l'or ramassé (facteur_or ; arrondi à l'unité).
	var gain := roundi(montant * joueur.facteur_or)
	joueur.gagner_or(gain)
	ChiffreDegats.afficher_texte(joueur, "+%d or" % gain, COULEUR_OR)
