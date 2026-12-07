# maudit.gd
# M le Maudit : un boss qui surgit parfois quand on veut quitter une salle (voir partie.gd).
# Toutes ses attaques portent la Malédiction : chaque coup pose l'ANTI-SOIN sur le joueur
# (aucun soin pendant 4 s). Il garde ses distances et choisit au hasard parmi trois attaques :
# - ZONES MAUDITES : des disques au sol (un sous le joueur, les autres au hasard) qui
#   ralentissent le joueur qui marche dessus, puis explosent 3 s après leur apparition ;
# - RAYON MAUDIT : un rayon continu pendant 3 s, qui suit lentement le joueur (les murs et
#   les piliers l'arrêtent), puis 2 s de repos ;
# - TÉLÉPORTATIONS : 2 à 5 fois de suite, il disparaît et réapparaît ailleurs dans la salle,
#   et lance à chaque fois une boule d'énergie sur le joueur.
# Il hérite du boss (Boss) : points de vie, pas interrompu par les coups, apparition...
class_name Maudit
extends Boss

@export_group("Distance")
## Plus près que ça, il recule ; plus loin (ou s'il ne te voit pas), il s'approche.
@export var distance_min_maudit: float = 5.0
@export var distance_max_maudit: float = 10.0

@export_group("Zones maudites")
## L'explosion des zones (dégâts, éléments) ; sa préparation = le temps pour les poser.
@export var attaque_zones: Attaque
@export var nombre_zones: int = 4
@export var rayon_zone: float = 1.6
## Temps (s) entre l'apparition d'une zone et son explosion.
@export var delai_explosion: float = 3.0
## Le statut posé sur le joueur qui marche sur une zone (Entrave : ralenti).
@export var statut_ralenti: Statut
@export var recharge_zones: float = 7.0

@export_group("Rayon maudit")
## Le rayon : « Degats » = dégâts de chaque petit coup ; « Portee » = longueur maximale ;
## « Largeur Rectangle » = largeur ; « Duree Active » = 3 s ; « Duree Recuperation » = 2 s de repos.
@export var attaque_rayon: Attaque
## Temps (s) entre deux petits coups du rayon.
@export var intervalle_rayon: float = 0.25
## Vitesse (degrés par seconde) à laquelle le rayon suit le joueur.
@export var vitesse_rotation_rayon: float = 45.0
@export var recharge_rayon: float = 8.0

@export_group("Téléportations")
## L'attaque « téléportations » (sans dégâts ; sa « Duree Active » doit couvrir toutes les
## téléportations).
@export var attaque_teleportation: Attaque
## La boule d'énergie lancée à chaque téléportation (une attaque à projectile).
@export var attaque_boule: Attaque
@export var teleportations_min: int = 2
@export var teleportations_max: int = 5
## Temps (s) entre deux téléportations.
@export var intervalle_teleportations: float = 0.6
@export var recharge_teleportations: float = 9.0

var temps_avant_zones: float = 1.5
var temps_avant_rayon: float = 3.0
var temps_avant_teleportations: float = 4.5
# Rayon en cours : le temps avant le prochain petit coup, et sa longueur actuelle.
var temps_avant_coup_rayon: float = 0.0
var longueur_rayon: float = 0.0
var rayon_visuel: MeshInstance3D = null
# Téléportations en cours : combien il en reste, et le temps avant la prochaine.
var teleportations_restantes: int = 0
var temps_avant_teleportation: float = 0.0


func _ready() -> void:
	super()
	# Il luit d'un violet sombre.
	materiau.emission_enabled = true
	materiau.emission = couleur.lightened(0.2)
	materiau.emission_energy_multiplier = 0.4
	_creer_rayon_visuel()


func _physics_process(delta: float) -> void:
	# Coop : un miroir ne pense pas (ses attaques, invocations, téléportations... viennent du serveur).
	if miroir:
		super(delta)
		return
	temps_avant_zones = maxf(temps_avant_zones - delta, 0.0)
	temps_avant_rayon = maxf(temps_avant_rayon - delta, 0.0)
	temps_avant_teleportations = maxf(temps_avant_teleportations - delta, 0.0)
	super(delta)
	_mettre_a_jour_rayon(delta)
	_mettre_a_jour_teleportations(delta)


# Il garde ses distances (comme l'archer) au lieu de foncer sur le joueur.
func _poursuivre(delta: float) -> Vector3:
	if cible == null:
		return Vector3.ZERO
	var vers_cible := cible.global_position - global_position
	vers_cible.y = 0.0
	var distance := vers_cible.length()
	_tourner_vers_cible(delta)
	var choix := _choisir_attaque(distance)
	if choix != null:
		attaque_en_cours = choix
		_changer_etat(Etat.PREPARATION)
		return Vector3.ZERO
	if distance < distance_min_maudit:
		return _direction_de_fuite(cible.global_position) * vitesse
	if distance > distance_max_maudit or not _voit_la_cible():
		return direction_vers(cible.global_position, delta) * vitesse
	return Vector3.ZERO


# Une attaque prête, tirée au hasard (le rayon seulement s'il te voit et que tu es à portée).
func _choisir_attaque(distance: float) -> Attaque:
	var possibles: Array[Attaque] = []
	if attaque_zones != null and temps_avant_zones <= 0.0:
		possibles.append(attaque_zones)
	var a_portee := attaque_rayon != null and distance <= attaque_rayon.portee
	if a_portee and temps_avant_rayon <= 0.0 and _voit_la_cible():
		possibles.append(attaque_rayon)
	var peut_teleporter := attaque_teleportation != null and attaque_boule != null
	if peut_teleporter and temps_avant_teleportations <= 0.0:
		possibles.append(attaque_teleportation)
	if possibles.is_empty():
		return null
	var choix := possibles.pick_random() as Attaque
	if choix == attaque_zones:
		temps_avant_zones = recharge_zones
	elif choix == attaque_rayon:
		temps_avant_rayon = recharge_rayon
	else:
		temps_avant_teleportations = recharge_teleportations
	return choix


func _debut_attaque_active() -> void:
	if attaque_en_cours == attaque_zones:
		_poser_zones()
	elif attaque_en_cours == attaque_rayon:
		temps_avant_coup_rayon = 0.0
	elif attaque_en_cours == attaque_teleportation:
		teleportations_restantes = randi_range(teleportations_min, teleportations_max)
		temps_avant_teleportation = 0.0
	else:
		super()


# Aucun coup au corps à corps : ses attaques passent par les zones, le rayon et les boules.
func _toucher_les_cibles() -> void:
	pass


# Une zone sous le joueur, les autres au hasard dans la salle.
func _poser_zones() -> void:
	var limites := Salle.limites_du_sol(self, rayon_zone)
	for i in nombre_zones:
		var place := global_position
		if i == 0 and cible != null:
			place = cible.global_position
		elif limites.has_area():
			place = Vector3(
				randf_range(limites.position.x, limites.end.x), 0.0,
				randf_range(limites.position.y, limites.end.y)
			)
		var zone := ZoneMaudite.new()
		zone.attaque = attaque_zones
		zone.source = self
		zone.statut_ralenti = statut_ralenti
		zone.rayon = rayon_zone
		zone.delai = delai_explosion
		zone.couleur = attaque_zones.couleur
		get_parent().add_child(zone)
		zone.global_position = Vector3(place.x, 0.0, place.z)


# --- Le rayon --------------------------------------------------------------------------

func _creer_rayon_visuel() -> void:
	var forme := BoxMesh.new()
	forme.size = Vector3(0.4, 0.4, 1.0)
	var materiau_rayon := StandardMaterial3D.new()
	materiau_rayon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_rayon.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var couleur_rayon := attaque_rayon.couleur if attaque_rayon != null else couleur
	materiau_rayon.albedo_color = Color(couleur_rayon.lightened(0.3), 0.75)
	rayon_visuel = MeshInstance3D.new()
	rayon_visuel.mesh = forme
	rayon_visuel.material_override = materiau_rayon
	rayon_visuel.visible = false
	add_child(rayon_visuel)


func _rayon_actif() -> bool:
	return attaque_rayon != null and attaque_en_cours == attaque_rayon and etat == Etat.ACTIVE


# Pendant le rayon : il se tourne lentement vers le joueur, le rayon s'arrête au premier
# mur ou pilier, et touche le joueur à petits coups réguliers.
func _mettre_a_jour_rayon(delta: float) -> void:
	if not _rayon_actif():
		rayon_visuel.visible = false
		return
	if cible != null:
		var vers_cible := cible.global_position - global_position
		var angle_voulu := atan2(-vers_cible.x, -vers_cible.z)
		rotation.y = rotate_toward(rotation.y, angle_voulu, deg_to_rad(vitesse_rotation_rayon) * delta)
	longueur_rayon = _longueur_libre(attaque_rayon.portee)
	rayon_visuel.visible = true
	rayon_visuel.scale = Vector3(1.0, 1.0, longueur_rayon)
	rayon_visuel.position = Vector3(0.0, 1.2, -longueur_rayon / 2.0)
	temps_avant_coup_rayon -= delta
	if temps_avant_coup_rayon > 0.0:
		return
	temps_avant_coup_rayon = intervalle_rayon
	if cible != null and _cible_dans_le_rayon():
		cible.call("recevoir_coup", attaque_rayon.creer_coup(self, direction_regard()))


# La longueur du rayon devant lui, jusqu'au premier mur ou pilier (au plus « portee »).
func _longueur_libre(portee: float) -> float:
	var depart := global_position + Vector3(0.0, 1.2, 0.0)
	var requete := PhysicsRayQueryParameters3D.create(depart, depart + direction_regard() * portee)
	# Les personnages ne l'arrêtent pas : on ne garde que les corps immobiles.
	var ignores: Array[RID] = [get_rid()]
	for essai in 4:
		requete.exclude = ignores
		var resultat := get_world_3d().direct_space_state.intersect_ray(requete)
		if resultat.is_empty():
			return portee
		if resultat["collider"] is StaticBody3D:
			return depart.distance_to(resultat["position"])
		ignores.append(resultat["rid"])
	return portee


# Le joueur est-il dans le rayon ? (devant lui, assez près, et pas trop sur le côté)
func _cible_dans_le_rayon() -> bool:
	var vers_cible := cible.global_position - global_position
	vers_cible.y = 0.0
	var direction := direction_regard()
	var le_long := vers_cible.dot(direction)
	var de_cote := (vers_cible - direction * le_long).length()
	var demi_largeur := attaque_rayon.largeur_rectangle / 2.0 + 0.4
	return le_long > 0.0 and le_long <= longueur_rayon and de_cote <= demi_largeur


# --- Les téléportations -----------------------------------------------------------------

func _mettre_a_jour_teleportations(delta: float) -> void:
	if attaque_en_cours != attaque_teleportation or etat != Etat.ACTIVE:
		return
	temps_avant_teleportation -= delta
	if temps_avant_teleportation > 0.0:
		return
	if teleportations_restantes <= 0:
		_changer_etat(Etat.RECUPERATION)
		return
	teleportations_restantes -= 1
	temps_avant_teleportation = intervalle_teleportations
	_se_teleporter()
	_lancer_boule()


func _se_teleporter() -> void:
	var arrivee := _point_de_teleportation()
	_eclair(global_position)
	global_position = Vector3(arrivee.x, global_position.y, arrivee.z)
	reset_physics_interpolation()
	_eclair(global_position)
	if cible != null:
		_regarder_vers(cible.global_position - global_position)


# Un point au hasard dans la salle, sur la carte de navigation, ni trop près ni trop
# loin du joueur (on essaie plusieurs fois ; sinon il reste où il est).
func _point_de_teleportation() -> Vector3:
	var limites := Salle.limites_du_sol(self, 1.2)
	if not limites.has_area():
		return global_position
	var carte := get_world_3d().navigation_map
	var avec_carte := not NavigationServer3D.map_get_regions(carte).is_empty()
	for essai in 12:
		var point := Vector3(
			randf_range(limites.position.x, limites.end.x), 0.0,
			randf_range(limites.position.y, limites.end.y)
		)
		if avec_carte:
			point = NavigationServer3D.map_get_closest_point(carte, point)
		if cible == null:
			return point
		var distance := Vector2(point.x - cible.global_position.x, point.z - cible.global_position.z)
		if distance.length() >= 4.0 and distance.length() <= 12.0:
			return point
	return global_position


# Un éclair violet au sol, là où il disparaît et là où il réapparaît.
func _eclair(position_eclair: Vector3) -> void:
	var cercle := CercleApparition.creer(couleur.lightened(0.3), 0.25)
	get_parent().add_child(cercle)
	cercle.global_position = Vector3(position_eclair.x, 0.03, position_eclair.z)


# Une boule d'énergie droit sur le joueur.
func _lancer_boule() -> void:
	if cible == null or attaque_boule.scene_projectile == null:
		return
	var direction := cible.global_position - global_position
	direction.y = 0.0
	direction = direction.normalized()
	var boule := attaque_boule.scene_projectile.instantiate() as Projectile
	boule.attaque = attaque_boule
	boule.source = self
	boule.direction = direction
	boule.groupe_cibles = GROUPE_CIBLES
	get_parent().add_child(boule)
	boule.global_position = global_position + Vector3(0.0, 1.3, 0.0) + direction * 0.9
	boule.reset_physics_interpolation()


# Le rond au sol (VisuelArc) seulement pour le rayon : on voit le couloir qu'il va balayer.
func _mettre_a_jour_visuel() -> void:
	super()
	if attaque_en_cours != attaque_rayon:
		visuel_arc.cacher()
