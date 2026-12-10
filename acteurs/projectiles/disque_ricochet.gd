# disque_ricochet.gd
# Le Disque ricochet de l'Écho des Ruines (étape 251) : un disque de pierre qui tourne sur
# lui-même et REBONDIT sur les murs et les piliers (« rebonds » fois), au lieu de s'y briser.
# Il traverse ce qu'il touche (réglage « Perforant » de son attaque) et peut retoucher la même
# cible après un rebond : il faut le suivre des yeux.
# Synergie : le VENT le renvoie. Une attaque qui dissipe les projectiles (la Bourrasque) ne le
# dissipe pas : il repart vers celui qui l'a lancé et le frappe (« facteur_renvoi » fois plus fort).
# Le disque de l'ÉCHO (« spectral ») est bleu pâle et transparent.
class_name DisqueRicochet
extends Projectile

# Le rayon (m) du disque : il rebondit quand son bord touche un mur.
const RAYON_DISQUE: float = 0.5
const COULEUR_RENVOI := Color(0.65, 1.0, 0.85)
const COULEUR_SPECTRALE := Color(0.45, 0.85, 1.0)
# Le rayon de test passe au plus ce nombre de corps (joueur, ennemis...) avant de trouver un mur.
const ESSAIS_RAYON: int = 4

## Le nombre de rebonds sur les murs avant de s'y briser.
@export var rebonds: int = 3
## Renvoyé par le vent : ses dégâts sont multipliés par ce nombre.
@export var facteur_renvoi: float = 4.0

## Vrai : c'est le disque de l'écho (bleu pâle, transparent).
var spectral: bool = false
var renvoye: bool = false


func _ready() -> void:
	super()
	if spectral:
		_rendre_spectral()


func _physics_process(delta: float) -> void:
	if attaque != null and not a_touche:
		_ricocher_si_mur(attaque.vitesse_projectile * delta)
	super(delta)


# Un mur : il l'ignore ici (le rebond est calculé juste avant, dans _ricocher_si_mur), sauf
# s'il n'a plus de rebond (il s'y brise, comme un projectile normal).
func _quand_un_corps_entre(corps: Node3D) -> void:
	if Projectile.est_un_obstacle(corps) and rebonds > 0:
		return
	super(corps)


# Va-t-il toucher un mur (ou un pilier) pendant ce pas ? Alors il rebondit : sa direction est
# renvoyée comme une balle sur le mur (bounce), et il pourra retoucher ses cibles.
func _ricocher_si_mur(pas: float) -> void:
	if rebonds <= 0:
		return
	var espace := get_world_3d().direct_space_state
	var depart := global_position
	var arrivee := depart + direction * (pas + RAYON_DISQUE)
	var requete := PhysicsRayQueryParameters3D.create(depart, arrivee)
	var exclus: Array[RID] = []
	for i in ESSAIS_RAYON:
		requete.exclude = exclus
		var resultat := espace.intersect_ray(requete)
		if resultat.is_empty():
			return
		var corps := resultat.get("collider") as Node3D
		if corps != null and Projectile.est_un_obstacle(corps):
			_rebondir(resultat.get("normal", Vector3.ZERO) as Vector3)
			return
		# Un personnage (pas un mur) : on regarde ce qu'il y a derrière.
		exclus.append(resultat.get("rid") as RID)


func _rebondir(normale: Vector3) -> void:
	normale.y = 0.0
	if normale.length() < 0.1:
		return
	direction = direction.bounce(normale.normalized())
	direction.y = 0.0
	direction = direction.normalized()
	look_at(global_position + direction, Vector3.UP)
	rebonds -= 1
	deja_touches.clear()


# Le vent ne le dissipe pas : il le RENVOIE vers celui qui l'a lancé, qu'il frappe fort.
func dissiper(couleur: Color) -> void:
	var lanceur := source as Ennemi
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if renvoye or lanceur == null or not is_instance_valid(lanceur) or joueur == null:
		super(couleur)
		return
	renvoye = true
	ChiffreDegats.afficher_texte(self, "Renvoyé !", COULEUR_RENVOI)
	var vers_lanceur := lanceur.global_position - global_position
	vers_lanceur.y = 0.0
	if vers_lanceur.length() > 0.01:
		direction = vers_lanceur.normalized()
		look_at(global_position + direction, Vector3.UP)
	# Il vise maintenant les ennemis, et c'est le coup du joueur (ses bonus comptent).
	source = joueur
	groupe_cibles = &"ennemis"
	multiplicateur_degats *= facteur_renvoi
	distance_parcourue = 0.0
	rebonds = maxi(rebonds, 1)
	deja_touches.clear()


func _rendre_spectral() -> void:
	if forme == null:
		return
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	materiau.albedo_color = Color(COULEUR_SPECTRALE, 0.6)
	for maillage in forme.find_children("*", "MeshInstance3D", true, false):
		(maillage as MeshInstance3D).material_override = materiau
	if forme is MeshInstance3D:
		(forme as MeshInstance3D).material_override = materiau
