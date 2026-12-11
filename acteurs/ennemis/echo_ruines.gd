# echo_ruines.gd
# L'Écho des Ruines, second boss des Ruines (étape 251) : un mage de pierre qui combat à distance.
# Chacune de ses attaques est REJOUÉE 1,5 s plus tard, au même endroit, par son ÉCHO (une
# silhouette bleu pâle reste là où il l'a lancée). Il garde ses distances.
# 1. DALLES LEVÉES : une ligne de dalles jaillit du sol, l'une après l'autre, vers le héros.
# 2. DISQUE RICOCHET : un disque de pierre qui rebondit 3 fois sur les murs (DisqueRicochet).
# 3. STATUES D'ÉCHO : il pose 3 statues (StatueEcho), qui se brisent en 3 coups ; tant qu'elles
#    sont debout, ses dalles et ses disques partent AUSSI de chaque statue.
# 4. ONDE DE PIERRE (de près) : il repousse le héros (l'attaque « balayage » du boss).
# À la moitié de sa vie, il s'énerve : DEUX échos au lieu d'un (1,5 s puis 3 s plus tard), et s'il
# est trop frappé, il se CACHE dans une statue (il prend sa place, la statue vole en éclats).
# Synergies : la FOUDRE saute de statue en statue jusqu'à lui (StatueEcho) ; le VENT renvoie son
# disque (DisqueRicochet).
class_name EchoRuines
extends Boss

const COULEUR_ECHO := Color(0.45, 0.85, 1.0)
const SCENE_POUSSIERE: PackedScene = preload("res://acteurs/effets/sorts/fumee_substitution.tscn")
# Une statue ne naît pas à moins de cette distance (m) du héros (elle le coincerait).
const DISTANCE_MIN_STATUE_HEROS: float = 1.8
const HAUTEUR_FANTOME: float = 2.6
# Le trait de visée au sol pendant qu'il prépare ses dalles ou son disque (étape 261).
const LARGEUR_VISEE: float = 0.4
const LONGUEUR_VISEE_DISQUE: float = 10.0

@export_group("Écho")
## Temps (s) entre une attaque et son écho (et entre le premier et le second écho, énervé).
@export var delai_echo: float = 1.5
## L'élément de la foudre (un coup de foudre sur une statue saute jusqu'à lui).
@export var element_foudre: Element

@export_group("Dalles levées")
## Les dalles (une Attaque : ses dégâts sont ceux de CHAQUE dalle ; sa portée est 0).
@export var attaque_dalles: Attaque
@export var nombre_dalles: int = 7
## Distance (m) entre deux dalles de la ligne.
@export var ecart_dalles: float = 1.6
@export var rayon_dalle: float = 0.9
## Temps (s) entre l'apparition du cercle d'une dalle et son jaillissement.
@export var delai_dalle: float = 0.8
## Temps (s) entre deux dalles de la ligne (la vague avance).
@export var pas_dalles: float = 0.09
@export var recharge_dalles: float = 4.5

@export_group("Disque ricochet")
## Le disque (une Attaque avec « Scene Projectile » = disque_ricochet.tscn).
@export var attaque_disque: Attaque
@export var recharge_disque: float = 7.0

@export_group("Statues d'écho")
@export var attaque_statues: Attaque
@export var scene_statue: PackedScene
@export var nombre_statues: int = 3
## Distance (m) entre lui et ses statues.
@export var distance_statues: float = 5.5
## Il ne repose des statues que quand elles sont toutes brisées, et pas avant ce temps (s).
@export var recharge_statues: float = 20.0

@export_group("Distance")
## Il recule si le héros est plus près que cette distance (m).
@export var distance_garde: float = 5.0

@export_group("Cachette (seconde phase)")
## Énervé : s'il perd cette part de sa vie en peu de temps, il se cache dans une statue.
@export_range(0.0, 1.0) var part_vie_cachette: float = 0.06
## Le « peu de temps » (s) : les dégâts reçus sont oubliés en ce temps.
@export var fenetre_cachette: float = 3.0
@export var recharge_cachette: float = 10.0

var temps_avant_dalles: float = 2.0
var temps_avant_disque: float = 4.0
var temps_avant_statues: float = 5.0
var temps_avant_cachette: float = 0.0
var degats_recents: float = 0.0
var vie_precedente: float = -1.0
# Les échos à rejouer : { "temps", "sorte", "depart", "direction" }.
var echos: Array[Dictionary] = []
# Les traits de visée (un par point de départ : lui et chacune de ses statues).
var visees: Array[MeshInstance3D] = []
var materiau_visee: StandardMaterial3D = null


func _physics_process(delta: float) -> void:
	# Coop : un miroir ne pense pas (ses attaques viennent du serveur).
	if miroir or etat == Etat.MORT:
		if etat == Etat.MORT:
			_montrer_les_visees(false)
		super(delta)
		return
	temps_avant_dalles = maxf(temps_avant_dalles - delta, 0.0)
	temps_avant_disque = maxf(temps_avant_disque - delta, 0.0)
	temps_avant_statues = maxf(temps_avant_statues - delta, 0.0)
	temps_avant_cachette = maxf(temps_avant_cachette - delta, 0.0)
	var oubli := points_de_vie.maximum * part_vie_cachette / maxf(fenetre_cachette, 0.1)
	degats_recents = maxf(degats_recents - oubli * delta, 0.0)
	_rejouer_les_echos(delta)
	super(delta)


# Ses attaques, de la plus importante à la moins importante.
func _choisir_attaque(distance: float) -> Attaque:
	var sans_statue := _statues().is_empty()
	if attaque_statues != null and scene_statue != null and sans_statue and temps_avant_statues <= 0.0:
		temps_avant_statues = recharge_statues
		return attaque_statues
	if attaque_balayage != null and distance <= distance_balayage:
		return attaque_balayage
	if attaque_disque != null and temps_avant_disque <= 0.0:
		temps_avant_disque = recharge_disque
		return attaque_disque
	if attaque_dalles != null and temps_avant_dalles <= 0.0:
		temps_avant_dalles = recharge_dalles
		return attaque_dalles
	return null


# Un mage : il recule si le héros s'approche, et reste sur place à moyenne distance.
func _poursuivre(delta: float) -> Vector3:
	var vitesse_voulue := super(delta)
	if etat != Etat.POURSUITE or cible == null:
		return vitesse_voulue
	var vers_cible := cible.global_position - global_position
	vers_cible.y = 0.0
	var distance := vers_cible.length()
	if distance < distance_garde:
		return _direction_de_fuite(cible.global_position) * vitesse
	if distance < distance_garde + 3.0:
		return Vector3.ZERO
	return vitesse_voulue


func _debut_attaque_active() -> void:
	if attaque_en_cours == attaque_dalles and attaque_dalles != null:
		_lancer(&"dalles")
	elif attaque_en_cours == attaque_disque and attaque_disque != null:
		_lancer(&"disque")
	elif attaque_en_cours == attaque_statues and attaque_statues != null:
		_poser_statues()
	else:
		super()


# Les dalles, le disque et les statues ne touchent rien eux-mêmes.
func _toucher_les_cibles() -> void:
	if _attaque_a_distance(attaque_en_cours):
		return
	super()


# Pendant ses attaques à distance, pas de zone autour de lui (les annonces sont au sol), mais un
# trait de visée au sol pendant qu'il prépare ses dalles ou son disque (étape 261).
func _mettre_a_jour_visuel() -> void:
	super()
	if _attaque_a_distance(attaque_en_cours) and (etat == Etat.PREPARATION or etat == Etat.ACTIVE):
		visuel_arc.cacher()
	_montrer_les_visees(etat == Etat.PREPARATION and _vise_au_loin())


# Prépare-t-il ses dalles ou son disque ? (Par le nom : sur un téléphone en coop, ou une fois
# énervé, l'attaque en cours peut être une copie.)
func _vise_au_loin() -> bool:
	if attaque_en_cours == null:
		return false
	var nom := attaque_en_cours.nom
	return (attaque_dalles != null and nom == attaque_dalles.nom) \
		or (attaque_disque != null and nom == attaque_disque.nom)


func _attaque_a_distance(attaque_testee: Attaque) -> bool:
	if attaque_testee == null:
		return false
	return attaque_testee in [attaque_dalles, attaque_disque, attaque_statues]


# Énervé : ses attaques à distance aussi deviennent plus rapides, et il a deux échos.
func _s_enerver() -> void:
	super()
	attaque_dalles = _accelerer(attaque_dalles)
	attaque_disque = _accelerer(attaque_disque)
	ChiffreDegats.afficher_texte(self, "Double écho !", COULEUR_ECHO)


# --- Lancer une attaque (lui, ses statues, ses échos) --------------------------------


# Il lance l'attaque vers sa cible ; ses statues la lancent aussi ; son écho la rejouera.
func _lancer(sorte: StringName) -> void:
	var vise := cible.global_position if cible != null else global_position + direction_regard() * 5.0
	var depart := global_position
	var direction := _direction_entre(depart, vise)
	_jouer(sorte, depart, direction, false)
	_noter_echo(sorte, depart, direction)
	for statue in _statues():
		var depart_statue := statue.global_position
		_jouer(sorte, depart_statue, _direction_entre(depart_statue, vise), false)
	var son_attaque := attaque_dalles if sorte == &"dalles" else attaque_disque
	ChiffreDegats.afficher_texte(self, "%s !" % son_attaque.nom, son_attaque.couleur)


# L'attaque elle-même, partie de « depart » dans « direction » (« spectrale » : celle de l'écho).
func _jouer(sorte: StringName, depart: Vector3, direction: Vector3, spectrale: bool) -> void:
	if sorte == &"dalles":
		_lever_les_dalles(depart, direction, spectrale)
	else:
		_lancer_le_disque(depart, direction, spectrale)


# Une ligne de dalles, l'une après l'autre, tant qu'on est sur le sol de la salle.
func _lever_les_dalles(depart: Vector3, direction: Vector3, spectrale: bool) -> void:
	var sol := Salle.limites_du_sol(self, 0.5)
	for i in nombre_dalles:
		var point := depart + direction * ecart_dalles * (i + 1)
		if sol.has_area() and not sol.has_point(Vector2(point.x, point.z)):
			break
		var dalle := DalleLevee.new()
		dalle.attaque = attaque_dalles
		dalle.source = self
		dalle.rayon = rayon_dalle
		dalle.delai = delai_dalle
		dalle.attente = i * pas_dalles
		dalle.couleur = COULEUR_ECHO if spectrale else attaque_dalles.couleur
		dalle.spectrale = spectrale
		dalle.top_level = true
		dalle.position = Vector3(point.x, global_position.y, point.z)
		get_parent().add_child(dalle)


func _lancer_le_disque(depart: Vector3, direction: Vector3, spectrale: bool) -> void:
	if attaque_disque.scene_projectile == null:
		return
	var disque := attaque_disque.scene_projectile.instantiate() as Projectile
	disque.attaque = attaque_disque
	disque.source = self
	disque.direction = direction
	disque.groupe_cibles = GROUPE_CIBLES
	if disque is DisqueRicochet:
		(disque as DisqueRicochet).spectral = spectrale
	get_parent().add_child(disque)
	disque.global_position = Vector3(depart.x, global_position.y + 1.2, depart.z) + direction * 0.9
	disque.reset_physics_interpolation()


# Les traits de visée : de lui (et de chaque statue) vers le héros, là où les dalles vont jaillir
# ou le disque partir. Ils clignotent ; « montrer » faux : tous cachés.
func _montrer_les_visees(montrer: bool) -> void:
	var departs: Array[Vector3] = []
	if montrer:
		departs.append(global_position)
		for statue in _statues():
			departs.append(statue.global_position)
	while visees.size() < departs.size():
		visees.append(_creer_visee())
	if departs.is_empty():
		for trait in visees:
			trait.visible = false
		return
	var vise := cible.global_position if cible != null else global_position + direction_regard() * 5.0
	var longueur := LONGUEUR_VISEE_DISQUE
	if attaque_dalles != null and attaque_en_cours.nom == attaque_dalles.nom:
		longueur = ecart_dalles * nombre_dalles
	var eclat := 0.4 + 0.3 * sin(Time.get_ticks_msec() * 0.018)
	materiau_visee.albedo_color = Color(attaque_en_cours.couleur.lightened(0.3), eclat)
	for i in visees.size():
		var trait := visees[i]
		trait.visible = i < departs.size()
		if not trait.visible:
			continue
		var direction := _direction_entre(departs[i], vise)
		var milieu := departs[i] + direction * longueur / 2.0
		trait.global_position = Vector3(milieu.x, global_position.y + 0.07, milieu.z)
		trait.look_at(trait.global_position + direction, Vector3.UP)
		trait.scale = Vector3(1.0, 1.0, longueur)


# Un trait de visée : une bande plate au sol (longueur réglée par son échelle en Z).
func _creer_visee() -> MeshInstance3D:
	if materiau_visee == null:
		materiau_visee = StandardMaterial3D.new()
		materiau_visee.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materiau_visee.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		materiau_visee.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		GardeMateriaux.garder(materiau_visee)
	var forme := BoxMesh.new()
	forme.size = Vector3(LARGEUR_VISEE, 0.02, 1.0)
	var trait := MeshInstance3D.new()
	trait.mesh = forme
	trait.material_override = materiau_visee
	trait.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trait.top_level = true
	trait.visible = false
	add_child(trait)
	return trait


# La direction (à plat) de « depart » vers « vise ».
func _direction_entre(depart: Vector3, vise: Vector3) -> Vector3:
	var direction := vise - depart
	direction.y = 0.0
	if direction.length() < 0.01:
		direction = direction_regard()
		direction.y = 0.0
	return direction.normalized()


# --- L'écho ----------------------------------------------------------------------------


# L'écho rejouera l'attaque au même endroit, 1,5 s plus tard (et 3 s plus tard, énervé).
# Une silhouette bleu pâle reste là, en attendant.
func _noter_echo(sorte: StringName, depart: Vector3, direction: Vector3) -> void:
	var nombre := 2 if en_colere else 1
	for i in nombre:
		echos.append({
			"temps": delai_echo * (i + 1),
			"sorte": sorte,
			"depart": depart,
			"direction": direction,
		})
	_poser_fantome(depart, delai_echo * nombre)


func _rejouer_les_echos(delta: float) -> void:
	for i in range(echos.size() - 1, -1, -1):
		var echo := echos[i]
		echo["temps"] = float(echo["temps"]) - delta
		if float(echo["temps"]) > 0.0:
			continue
		echos.remove_at(i)
		var depart := echo["depart"] as Vector3
		var direction := echo["direction"] as Vector3
		_jouer(echo["sorte"] as StringName, depart, direction, true)
		EffetPonctuel.creer(SCENE_POUSSIERE, get_parent(), depart, 1.0, COULEUR_ECHO)


# La silhouette de l'écho : une forme bleu pâle et transparente, qui apparaît, attend, puis
# s'efface après le dernier écho. (Enfant du boss mais « top_level » : elle reste à sa place,
# et disparaît avec lui.)
func _poser_fantome(lieu: Vector3, duree: float) -> void:
	var forme := CapsuleMesh.new()
	forme.radius = 0.55
	forme.height = HAUTEUR_FANTOME
	forme.radial_segments = 12
	forme.rings = 4
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	materiau.albedo_color = Color(COULEUR_ECHO, 0.0)
	var fantome := MeshInstance3D.new()
	fantome.mesh = forme
	fantome.material_override = materiau
	fantome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fantome.top_level = true
	fantome.position = lieu + Vector3.UP * HAUTEUR_FANTOME / 2.0
	add_child(fantome)
	# Étape 261 : plus visible, et un cercle au sol qui se remplit jusqu'au moment de l'écho.
	var cercle := _cercle_du_fantome(fantome, materiau)
	var animation := fantome.create_tween()
	animation.tween_property(materiau, "albedo_color:a", 0.6, 0.25)
	animation.parallel().tween_property(cercle, "scale", Vector3.ONE, maxf(duree, 0.1))
	animation.tween_interval(maxf(duree - 0.25, 0.0))
	animation.tween_property(materiau, "albedo_color:a", 0.0, 0.4)
	animation.tween_callback(fantome.queue_free)


# Le cercle au pied de la silhouette de l'écho (même matériau : il apparaît et s'efface avec elle).
func _cercle_du_fantome(fantome: MeshInstance3D, materiau: Material) -> MeshInstance3D:
	var forme := CylinderMesh.new()
	forme.top_radius = 1.1
	forme.bottom_radius = 1.1
	forme.height = 0.01
	var cercle := MeshInstance3D.new()
	cercle.mesh = forme
	cercle.material_override = materiau
	cercle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cercle.position.y = 0.06 - HAUTEUR_FANTOME / 2.0
	cercle.scale = Vector3(0.15, 1.0, 0.15)
	fantome.add_child(cercle)
	return cercle


# --- Statues ---------------------------------------------------------------------------


# Ses statues encore debout.
func _statues() -> Array[StatueEcho]:
	var resultat: Array[StatueEcho] = []
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var statue := noeud as StatueEcho
		if statue != null and statue.etat != Etat.MORT:
			resultat.append(statue)
	return resultat


# Des statues autour de lui, réparties en cercle (sur le sol, pas sur le héros).
func _poser_statues() -> void:
	var sol := Salle.limites_du_sol(self, 1.5)
	var angle_depart := randf() * TAU
	for i in nombre_statues:
		var point := _place_de_statue(angle_depart + TAU * i / float(nombre_statues), sol)
		var statue := scene_statue.instantiate() as StatueEcho
		if statue == null:
			continue
		statue.maitre = self
		statue.multiplicateur_degats = multiplicateur_degats
		# Ni expérience, ni or, ni Essence : on ne doit pas gagner à faire durer le combat.
		statue.experience_donnee = 0.0
		statue.or_donne = 0
		statue.essence_donnee = 0
		statue.add_to_group(&"invocations")
		get_parent().add_child(statue)
		statue.global_position = point
		statue.reset_physics_interpolation()
	ChiffreDegats.afficher_texte(self, "%s !" % attaque_statues.nom, attaque_statues.couleur)


# La place d'une statue : à « distance_statues » de lui dans cette direction, ramenée sur le sol,
# et un peu plus loin autour de lui si elle tomberait sur le héros.
func _place_de_statue(angle: float, sol: Rect2) -> Vector3:
	var point := global_position
	for essai in 4:
		var essai_angle := angle + 0.6 * essai
		point = global_position + Vector3(cos(essai_angle), 0.0, sin(essai_angle)) * distance_statues
		if sol.has_area():
			point.x = clampf(point.x, sol.position.x, sol.end.x)
			point.z = clampf(point.z, sol.position.y, sol.end.y)
		point = _au_sol_le_plus_proche(point)
		if cible == null or point.distance_to(cible.global_position) >= DISTANCE_MIN_STATUE_HEROS:
			break
	return point


# --- La cachette (seconde phase) ----------------------------------------------------------


# Ses points de vie changent : en colère, s'il en perd trop d'un coup, il se cache.
func _quand_points_changent(actuels: float, maximum: float) -> void:
	super(actuels, maximum)
	if vie_precedente >= 0.0 and actuels < vie_precedente:
		degats_recents += vie_precedente - actuels
	vie_precedente = actuels
	if miroir or not en_colere or actuels <= 0.0 or temps_avant_cachette > 0.0:
		return
	if degats_recents >= maximum * part_vie_cachette:
		_se_cacher_dans_une_statue()


# Il disparaît dans un nuage de poussière et réapparaît à la place de la statue la plus loin
# du héros (qui vole en éclats).
func _se_cacher_dans_une_statue() -> void:
	var choisie: StatueEcho = null
	var plus_loin := -1.0
	for statue in _statues():
		var distance := 0.0
		if cible != null:
			distance = statue.global_position.distance_to(cible.global_position)
		if distance > plus_loin:
			plus_loin = distance
			choisie = statue
	if choisie == null:
		return
	temps_avant_cachette = recharge_cachette
	degats_recents = 0.0
	EffetPonctuel.creer(SCENE_POUSSIERE, get_parent(), global_position, 1.6, COULEUR_ECHO)
	var lieu := choisie.global_position
	# (La statue brisée par lui ne rapporte rien au héros.)
	choisie.dernier_attaquant = null
	choisie.s_effondrer()
	global_position = Vector3(lieu.x, global_position.y, lieu.z)
	reset_physics_interpolation()
	EffetPonctuel.creer(SCENE_POUSSIERE, get_parent(), global_position, 1.6, COULEUR_ECHO)
	ChiffreDegats.afficher_texte(self, "Caché !", COULEUR_ECHO)
	if etat == Etat.PREPARATION or etat == Etat.ACTIVE:
		_changer_etat(Etat.POURSUITE)
