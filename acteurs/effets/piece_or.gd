# piece_or.gd
# Les pièces d'or lâchées par un ennemi vaincu : elles sautent, puis volent
# vers le joueur, qui les ramasse automatiquement.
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
	var piece := PieceOr.new()
	piece.joueur = joueur_cible
	piece.montant = montant_or
	var forme := CylinderMesh.new()
	forme.top_radius = 0.2
	forme.bottom_radius = 0.2
	forme.height = 0.06
	var materiau := StandardMaterial3D.new()
	materiau.albedo_color = COULEUR_OR
	materiau.emission_enabled = true
	materiau.emission = COULEUR_OR
	forme.material = materiau
	piece.mesh = forme
	piece.top_level = true
	piece.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	depuis.get_parent().add_child(piece)
	piece.global_position = depuis.global_position + Vector3(0.0, 1.0, 0.0)
	piece.animer()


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
		joueur.gagner_or(montant)
		ChiffreDegats.afficher_texte(joueur, "+%d or" % montant, COULEUR_OR)
	queue_free()
