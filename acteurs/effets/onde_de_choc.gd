# onde_de_choc.gd
# Une onde de choc : un anneau rouge qui part de son lanceur et s'élargit au sol.
# Elle touche les cibles au moment où l'anneau passe sur elles (une seule fois chacune).
# Pour l'éviter : rester loin, ou rouler à travers au bon moment (invulnérable en roulade).
# C'est un « objet posé » : une Attaque qui a cette scène dans « Scene Posee »
# (ex. l'onde de choc du mini-boss énervé). Ses dégâts viennent de cette Attaque.
class_name OndeDeChoc
extends Node3D

## Rayon (m) au départ et à la fin.
@export var rayon_depart: float = 1.0
@export var rayon_final: float = 9.0
## Temps (s) pour passer du rayon de départ au rayon final.
@export var duree: float = 1.1
## Épaisseur (m) de l'anneau qui fait mal.
@export var epaisseur: float = 0.8

# Réglés par le lanceur, comme pour un projectile.
var attaque: Attaque
var source: Node3D
var groupe_cibles: StringName = &"joueur"

var temps: float = 0.0
var deja_touches: Array[Node3D] = []
var forme := TorusMesh.new()
var materiau := StandardMaterial3D.new()

@onready var anneau: MeshInstance3D = $Anneau


func _ready() -> void:
	# Elle disparaît si celui qui l'a posée meurt (voir Ennemi._effacer_ses_effets).
	add_to_group(Ennemi.GROUPE_EFFETS)
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var couleur := attaque.couleur_affichee() if attaque != null else Color(1, 0.2, 0.1)
	materiau.albedo_color = Color(couleur, 0.75)
	forme.material = materiau
	forme.rings = 48
	anneau.mesh = forme
	_dessiner(rayon_depart)


func _physics_process(delta: float) -> void:
	temps += delta
	var avancement := clampf(temps / maxf(duree, 0.01), 0.0, 1.0)
	var rayon := lerpf(rayon_depart, rayon_final, avancement)
	_dessiner(rayon)
	_toucher(rayon)
	if avancement >= 1.0:
		queue_free()


# L'anneau : un « tore » (une bouée) très aplati, de l'épaisseur voulue.
func _dessiner(rayon: float) -> void:
	forme.inner_radius = maxf(rayon - epaisseur / 2.0, 0.01)
	forme.outer_radius = rayon + epaisseur / 2.0
	# La fin de l'onde s'efface doucement.
	materiau.albedo_color.a = 0.75 * (1.0 - clampf(temps / maxf(duree, 0.01), 0.0, 1.0) * 0.6)


# Touche les cibles qui se trouvent sur l'anneau en ce moment.
func _toucher(rayon: float) -> void:
	if attaque == null:
		return
	for noeud in get_tree().get_nodes_in_group(groupe_cibles):
		var cible := noeud as Node3D
		if cible == null or cible in deja_touches or not cible.has_method("recevoir_coup"):
			continue
		if cible.has_method("peut_etre_touche") and not cible.call("peut_etre_touche"):
			continue
		var ecart := cible.global_position - global_position
		ecart.y = 0.0
		if absf(ecart.length() - rayon) <= epaisseur / 2.0 + Attaque.RAYON_CIBLE:
			deja_touches.append(cible)
			var lanceur: Node3D = source if is_instance_valid(source) else null
			cible.call("recevoir_coup", attaque.creer_coup(lanceur, ecart))
