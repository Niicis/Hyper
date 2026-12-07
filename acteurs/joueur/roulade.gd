# roulade.gd
# L'esquive du joueur : une roulade rapide dans la direction des commandes
# (ou droit devant si on ne touche à rien). Pendant presque toute la
# roulade, le joueur est invulnérable : c'est la réponse aux attaques
# annoncées des ennemis. Ensuite, il faut attendre un peu avant de recommencer.
# Le joueur a des « charges » de roulade : 1 au départ (des objets en ajoutent).
# Chaque roulade en utilise une ; elles reviennent une par une, toutes les « recharge » secondes.
class_name Roulade
extends Node

## Distance parcourue, en mètres.
@export var distance: float = 4.0
## Durée de la roulade, en secondes.
@export var duree: float = 0.35
## Temps (s) pour récupérer une roulade après l'avoir utilisée.
@export var recharge: float = 0.8
## Nombre de roulades possibles d'affilée (les objets peuvent en ajouter).
@export var charges_max: int = 1
## Part de la roulade (depuis le début) pendant laquelle on est invulnérable.
@export_range(0.0, 1.0) var part_invulnerable: float = 0.8

# Rapidité de la roulade (bonus général « Souplesse ») : 1,2 = 20 % plus rapide (même distance,
# parcourue en moins de temps). Chaque prise ajoute 0,2 : 1,2 puis 1,4...
var rapidite: float = 1.0
# Vraie roulade (bonus général « Souplesse ») : le modèle 3D fait un tour complet vers l'avant
# (sans elle, il fait un pas d'esquive). La capsule, elle, fait toujours le tour.
var roulade_complete: bool = false
# La durée de la roulade en cours (calculée au début : rapidité, bonus comme Vent arrière).
var duree_en_cours: float = 0.35
# Durée de l'invulnérabilité multipliée par ce nombre (objet Voile du zéphyr : 1,5 = +50 %).
# Ce qui dépasse la fin de la roulade continue juste après elle.
var facteur_invulnerabilite: float = 1.0
# L'invulnérabilité qui reste après la fin de la roulade (secondes).
var invulnerabilite_apres: float = 0.0

var en_cours: bool = false
var temps: float = 0.0
var recharge_restante: float = 0.0
# Les roulades disponibles en ce moment.
var charges: int = 1
var direction: Vector3 = Vector3.ZERO
# Les ennemis déjà touchés par un effet de cette roulade (objets de roulade).
var deja_touches: Array[Node3D] = []

@onready var joueur: Joueur = get_parent() as Joueur


func _ready() -> void:
	charges = charges_max


func _physics_process(delta: float) -> void:
	_finir_l_invulnerabilite(delta)
	# Hors roulade, les charges utilisées reviennent une par une.
	if not en_cours and charges < charges_max:
		recharge_restante -= delta
		if recharge_restante <= 0.0:
			charges += 1
			recharge_restante = recharge if charges < charges_max else 0.0
	if en_cours:
		_avancer(delta)
	elif Input.is_action_just_pressed("esquive") and peut_rouler():
		_commencer()


# Depuis l'étape 225 (demande du 07/12/2026), on peut rouler à TOUT moment, même pendant
# qu'un coup part : la roulade coupe net l'attaque en cours (une spéciale coupée avant de
# frapper est rendue, voir CombatJoueur.interrompre).
func peut_rouler() -> bool:
	return charges > 0 and not joueur.est_mort and not joueur.statuts.est_immobilise()


func _commencer() -> void:
	# La roulade coupe l'attaque en cours, à n'importe quel moment (c'est plus réactif).
	joueur.combat.interrompre()
	charges -= 1
	direction = joueur.direction_commandes()
	if direction.length() < 0.1:
		direction = joueur.direction_regard()
	direction = direction.normalized()
	# Le personnage se tourne tout de suite dans le sens de la roulade.
	joueur.rotation.y = atan2(-direction.x, -direction.z)
	joueur.peut_tourner = false
	joueur.facteur_vitesse = 0.0
	duree_en_cours = duree_reelle()
	en_cours = true
	temps = 0.0
	invulnerabilite_apres = 0.0
	deja_touches.clear()
	Exploits.ajouter("roulades")
	for objet in joueur.objets:
		objet.debut_roulade(joueur)


# Où en est la roulade en cours : 0 au début, 1 à la fin (0 hors roulade).
func avancee() -> float:
	if not en_cours:
		return 0.0
	return clampf(temps / duree_en_cours, 0.0, 1.0)


func _avancer(delta: float) -> void:
	temps += delta
	var progression := clampf(temps / duree_en_cours, 0.0, 1.0)
	joueur.elan = direction * (distance / duree_en_cours)
	joueur.invulnerable = temps < _duree_invulnerable()
	# Animation : le corps fait un tour complet vers l'avant.
	joueur.corps.rotation.x = -TAU * progression
	# Les objets de roulade (traînée de feu...) agissent pendant qu'on roule.
	for objet in joueur.objets:
		objet.pendant_roulade(joueur, delta)
	if temps >= duree_en_cours:
		arreter()


# Combien de temps dure une roulade, maintenant (même distance : plus rapide = plus courte).
# Les statuts du joueur peuvent l'accélérer (Vent arrière : +5 % par cumul).
func duree_reelle() -> float:
	var vitesse := rapidite * joueur.statuts.produit(&"facteur_vitesse_roulade")
	return maxf(duree / maxf(vitesse, 0.01), 0.01)


# Termine la roulade (normalement, ou plus tôt si le joueur meurt).
func arreter() -> void:
	if not en_cours:
		return
	en_cours = false
	joueur.elan = Vector3.ZERO
	# Une invulnérabilité plus longue que la roulade (Voile du zéphyr) continue un peu après.
	invulnerabilite_apres = 0.0 if joueur.est_mort else maxf(_duree_invulnerable() - temps, 0.0)
	joueur.invulnerable = invulnerabilite_apres > 0.0
	joueur.peut_tourner = true
	joueur.facteur_vitesse = 1.0
	joueur.corps.rotation.x = 0.0
	# Le compte à rebours pour récupérer la roulade commence (s'il ne tourne pas déjà).
	if recharge_restante <= 0.0:
		recharge_restante = recharge


# Combien de temps (s) on est invulnérable, depuis le début de la roulade en cours.
func _duree_invulnerable() -> float:
	return part_invulnerable * duree_en_cours * facteur_invulnerabilite


# Après la roulade : le reste de l'invulnérabilité s'écoule, puis on redevient vulnérable
# (sauf si une Traversée, qui rend aussi invulnérable, a commencé entre-temps).
func _finir_l_invulnerabilite(delta: float) -> void:
	if invulnerabilite_apres <= 0.0 or en_cours:
		return
	invulnerabilite_apres -= delta
	if invulnerabilite_apres <= 0.0 and not joueur.combat.traversee_en_cours:
		joueur.invulnerable = false
