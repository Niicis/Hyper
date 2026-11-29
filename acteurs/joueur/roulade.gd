# roulade.gd
# L'esquive du joueur : une roulade rapide dans la direction des commandes
# (ou droit devant si on ne touche à rien). Pendant presque toute la
# roulade, le joueur est invulnérable : c'est la réponse aux attaques
# annoncées des ennemis. Ensuite, il faut attendre un peu avant de recommencer.
class_name Roulade
extends Node

## Distance parcourue, en mètres.
@export var distance: float = 4.0
## Durée de la roulade, en secondes.
@export var duree: float = 0.35
## Temps d'attente (s) après une roulade avant de pouvoir en refaire une.
@export var recharge: float = 0.8
## Part de la roulade (depuis le début) pendant laquelle on est invulnérable.
@export_range(0.0, 1.0) var part_invulnerable: float = 0.8

var en_cours: bool = false
var temps: float = 0.0
var recharge_restante: float = 0.0
var direction: Vector3 = Vector3.ZERO
# Les ennemis déjà touchés par un effet de cette roulade (objets de roulade).
var deja_touches: Array[Node3D] = []

@onready var joueur: Joueur = get_parent() as Joueur


func _physics_process(delta: float) -> void:
	recharge_restante = maxf(recharge_restante - delta, 0.0)
	if en_cours:
		_avancer(delta)
	elif Input.is_action_just_pressed("esquive") and peut_rouler():
		_commencer()


func peut_rouler() -> bool:
	# Pas pendant qu'un coup part : seulement libre, ou en fin d'attaque.
	return (
		recharge_restante <= 0.0
		and not joueur.est_mort
		and not joueur.statuts.est_immobilise()
		and joueur.combat.peut_etre_interrompu()
	)


func _commencer() -> void:
	# La roulade annule la fin de l'attaque en cours (c'est plus réactif).
	joueur.combat.interrompre()
	direction = joueur.direction_commandes()
	if direction.length() < 0.1:
		direction = joueur.direction_regard()
	direction = direction.normalized()
	# Le personnage se tourne tout de suite dans le sens de la roulade.
	joueur.rotation.y = atan2(-direction.x, -direction.z)
	joueur.peut_tourner = false
	joueur.facteur_vitesse = 0.0
	en_cours = true
	temps = 0.0
	deja_touches.clear()
	for objet in joueur.objets:
		objet.debut_roulade(joueur)


func _avancer(delta: float) -> void:
	temps += delta
	var progression := clampf(temps / maxf(duree, 0.01), 0.0, 1.0)
	joueur.elan = direction * (distance / maxf(duree, 0.01))
	joueur.invulnerable = progression < part_invulnerable
	# Animation : le corps fait un tour complet vers l'avant.
	joueur.corps.rotation.x = -TAU * progression
	# Les objets de roulade (traînée de feu...) agissent pendant qu'on roule.
	for objet in joueur.objets:
		objet.pendant_roulade(joueur, delta)
	if temps >= duree:
		arreter()


# Termine la roulade (normalement, ou plus tôt si le joueur meurt).
func arreter() -> void:
	if not en_cours:
		return
	en_cours = false
	joueur.elan = Vector3.ZERO
	joueur.invulnerable = false
	joueur.peut_tourner = true
	joueur.facteur_vitesse = 1.0
	joueur.corps.rotation.x = 0.0
	recharge_restante = recharge
