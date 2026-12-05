# orbe_eau.gd
# Une orbe d'eau posée au sol (élément Eau : elle apparaît tous les 5 coups d'eau).
# - Le joueur qui la ramasse est soigné.
# - Un ennemi qui la touche est blessé.
# Dans les deux cas, elle disparaît. Sinon, elle s'évapore au bout de quelques secondes,
# ou quand on change de salle (groupe « orbes »).
# Elle n'est active qu'une seconde après son apparition : pendant ce temps, elle grossit
# (elle est encore petite = on ne peut pas encore la prendre).
# Avec l'amélioration Kirin (étape 171), elle a 3 vies : chaque contact (joueur ou monstre) lui
# en enlève une et lui donne 1 charge de foudre ; au 3e, elle lance un éclair sur un ennemi au
# hasard, puis disparaît. Après chaque contact, elle fait une pause d'1 s (elle regrossit).
# Depuis l'étape 204, Kirin la rend NOIRE et 50 % plus grosse ; avec Kirin 2, les éclairs du
# joueur passent par elle et la chargent (charger()).
# Le Typhon mystique peut la « capturer » : elle tourne alors autour du joueur, sans pouvoir
# être ramassée, ni s'user, ni exploser, jusqu'à la fin du typhon.
class_name OrbeEau
extends Area3D

const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)
const COULEUR_FOUDRE: Color = Color(0.7, 0.6, 1.0)

## Points de vie rendus au joueur qui la ramasse (8 avant l'étape 40, 4 avant l'étape 83,
## 2 avant l'étape 152). L'amélioration Ressac 2 en ajoute (Joueur.soin_orbes_en_plus).
@export var soin: float = 1.0
## Le coup reçu par l'ennemi qui la touche.
@export var attaque: Attaque
## Temps (s) avant qu'elle s'évapore (10 avant l'étape 56).
@export var duree_de_vie: float = 15.0
## Temps (s) avant qu'elle soit active (juste après son apparition).
@export var delai_armement: float = 1.0
## Sa taille à l'apparition (1 = sa taille normale, atteinte quand elle devient active).
@export var taille_depart: float = 0.4
## Pour son explosion (Torrent niv. 3) : le statut dont elle lance les gouttes (le Mouillé).
@export var statut_eclats: Statut

# Le joueur qui l'a créée (les ennemis blessés lui rapportent l'expérience...).
var lanceur: Node3D = null
var temps: float = 0.0
# Vrai pendant qu'un Typhon mystique la fait tourner : c'est lui qui la déplace et qui frappe
# avec elle. Elle est alors indestructible et ne s'évapore pas.
var capturee: bool = false
# Kirin : contacts déjà subis (1 vie en moins chacun), charges de foudre gardées, et la pause
# après un contact (elle ne réagit à rien pendant ce temps).
var contacts: int = 0
var charges: int = 0
var pause_restante: float = 0.0
var pause_totale: float = 1.0
# Le texte « Foudre ×2 » au-dessus d'elle (créé à la 1re charge).
var etiquette_charges: Label3D = null
# Sa taille (1 = normale ; 1,5 avec Kirin).
var echelle: float = 1.0

@onready var forme: Node3D = $Forme


func _ready() -> void:
	add_to_group(&"orbes")
	var kirin := _kirin()
	if kirin != null:
		_prendre_l_apparence_de_kirin(kirin)
	forme.scale = Vector3.ONE * taille_depart * echelle


func _physics_process(delta: float) -> void:
	if capturee:
		# Son temps de vie ne s'écoule pas ; elle est à sa taille normale, un peu plus haute.
		forme.scale = Vector3.ONE * echelle
		forme.position.y = 0.8
		return
	temps += delta
	# Elle flotte doucement de haut en bas.
	forme.position.y = 0.6 + sin(temps * 3.0) * 0.1
	if temps >= duree_de_vie:
		queue_free()
		return
	if temps < delai_armement:
		# Pas encore active : elle grossit jusqu'à sa taille normale.
		forme.scale = Vector3.ONE * lerpf(taille_depart, 1.0, temps / delai_armement) * echelle
		return
	if pause_restante > 0.0:
		# Kirin : la pause après un contact ; elle regrossit jusqu'à sa taille normale.
		pause_restante -= delta
		var avancee := 1.0 - pause_restante / maxf(pause_totale, 0.01)
		forme.scale = Vector3.ONE * lerpf(taille_depart, 1.0, clampf(avancee, 0.0, 1.0)) * echelle
		return
	forme.scale = Vector3.ONE * echelle
	for corps in get_overlapping_bodies():
		if corps is Joueur and not (corps as Joueur).est_mort:
			_soigner(corps as Joueur)
			return
		if corps is Ennemi and corps.is_in_group(&"ennemis"):
			_blesser(corps as Ennemi)
			return


func _soigner(joueur: Joueur) -> void:
	var rendu := joueur.soigner(soin + joueur.soin_orbes_en_plus)
	Exploits.ajouter("orbes_eau_ramassees")
	Exploits.ajouter("soins_orbes_eau", rendu)
	if rendu > 0.0:
		ChiffreDegats.afficher(joueur, rendu, COULEUR_SOIN)
	_apres_contact()


func _blesser(ennemi: Ennemi) -> void:
	if attaque != null:
		var source: Node3D = lanceur if is_instance_valid(lanceur) else null
		var coup := attaque.creer_coup(source, ennemi.global_position - global_position)
		# Un coup du joueur (partie -1 : ni l'arme ni un sort) : ses bonus et objets comptent.
		if source is Joueur:
			(source as Joueur).preparer_coup(coup, -1, 0)
		ennemi.recevoir_coup(coup)
	_apres_contact()


# Après un contact : normalement, elle disparaît. Avec Kirin, elle perd 1 vie et gagne 1 charge
# de foudre ; assez de charges = un éclair ; plus de vie = elle disparaît ; sinon, une pause.
func _apres_contact() -> void:
	var kirin := _kirin()
	if kirin == null:
		queue_free()
		return
	contacts += 1
	charges += 1
	if charges >= kirin.charges_pour_eclair:
		charges = 0
		_lancer_eclair(kirin)
	if contacts >= kirin.vies:
		queue_free()
		return
	pause_totale = kirin.pause_apres_contact
	pause_restante = pause_totale
	_afficher_charges()


# L'amélioration Kirin du joueur qui l'a créée (null s'il ne l'a pas).
func _kirin() -> AmeliorationKirin:
	if not is_instance_valid(lanceur) or not (lanceur is Joueur):
		return null
	for objet in (lanceur as Joueur).objets:
		if objet is AmeliorationKirin:
			return objet as AmeliorationKirin
	return null


# Un éclair part de l'orbe vers un ennemi au hasard (30 dégâts et 1 charge de foudre).
# (Avec Kirin 2, il passe d'abord par une AUTRE orbe : voir Eclair.frapper.)
func _lancer_eclair(kirin: AmeliorationKirin) -> void:
	var cible := Eclair.ennemi_au_hasard(get_tree())
	if cible != null:
		var depart := global_position + Vector3(0.0, 1.0, 0.0)
		Eclair.frapper(lanceur as Joueur, cible, kirin.attaque_eclair, depart, self)


# Kirin 2 : un éclair passe par elle et lui donne des charges de foudre (sans lui enlever de
# vie). Assez de charges : elle lance à son tour un éclair.
func charger(nombre: int) -> void:
	if capturee or is_queued_for_deletion():
		return
	var kirin := _kirin()
	if kirin == null:
		return
	charges += nombre
	if charges >= kirin.charges_pour_eclair:
		charges = 0
		_lancer_eclair(kirin)
	_afficher_charges()


# Kirin : l'orbe devient noire (un matériau rien qu'à elle, avec une lueur violette pour la
# voir sur un sol sombre) et plus grosse, ainsi que la zone où on la touche.
func _prendre_l_apparence_de_kirin(kirin: AmeliorationKirin) -> void:
	echelle = kirin.taille_orbe
	var materiau := StandardMaterial3D.new()
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.albedo_color = kirin.couleur_orbe
	materiau.emission_enabled = true
	materiau.emission = kirin.lueur_orbe
	materiau.emission_energy_multiplier = 0.8
	(forme as MeshInstance3D).material_override = materiau
	# La forme de la zone est partagée par toutes les orbes : on en fait une copie.
	var zone := $Zone as CollisionShape3D
	var cylindre := zone.shape.duplicate() as CylinderShape3D
	cylindre.radius *= echelle
	zone.shape = cylindre


# L'orbe d'eau la plus proche de ce point (null s'il n'y en a pas), sauf « exclue » et celles
# qu'un Typhon mystique fait tourner (Kirin 2 : l'orbe par laquelle passe un éclair).
static func la_plus_proche(arbre: SceneTree, point: Vector3, exclue: Node = null) -> OrbeEau:
	var meilleure: OrbeEau = null
	var distance_min := INF
	for noeud in arbre.get_nodes_in_group(&"orbes"):
		var orbe := noeud as OrbeEau
		if orbe == null or orbe == exclue or orbe.capturee or orbe.is_queued_for_deletion():
			continue
		var distance := orbe.global_position.distance_to(point)
		if distance < distance_min:
			distance_min = distance
			meilleure = orbe
	return meilleure


# « Foudre ×2 » au-dessus de l'orbe (caché quand elle n'a plus de charge).
func _afficher_charges() -> void:
	if etiquette_charges == null:
		etiquette_charges = Label3D.new()
		etiquette_charges.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		etiquette_charges.no_depth_test = true
		etiquette_charges.font_size = 26
		etiquette_charges.outline_size = 8
		etiquette_charges.pixel_size = 0.01
		etiquette_charges.modulate = COULEUR_FOUDRE
		etiquette_charges.position.y = 1.4
		add_child(etiquette_charges)
	etiquette_charges.text = "Foudre ×%d" % charges
	etiquette_charges.visible = charges > 0


# Le Typhon mystique la prend : elle devient aussitôt active (si elle grossissait encore).
func capturer() -> void:
	capturee = true
	temps = maxf(temps, delai_armement)


# Fin du Typhon mystique : elle reprend sa vie normale, là où elle se trouve.
func liberer() -> void:
	capturee = false


# Elle explose (Torrent niv. 3) : « nombre » gouttes partent vers les ennemis les plus proches,
# puis elle disparaît.
func exploser(nombre: int) -> void:
	# Prise dans un Typhon mystique : indestructible, elle n'explose pas.
	if capturee:
		return
	var ok := statut_eclats != null and statut_eclats.scene_eclatement != null
	if not ok or statut_eclats.attaque_eclatement == null:
		queue_free()
		return
	var ennemis := get_tree().get_nodes_in_group(&"ennemis")
	# Du plus proche au plus lointain.
	ennemis.sort_custom(_plus_proche)
	for i in nombre:
		var goutte := statut_eclats.scene_eclatement.instantiate() as ProjectileChercheur
		goutte.attaque = statut_eclats.attaque_eclatement
		goutte.source = lanceur if is_instance_valid(lanceur) else null
		goutte.groupe_cibles = &"ennemis"
		goutte.delai = statut_eclats.delai_eclatement
		if not ennemis.is_empty():
			goutte.cible = ennemis[i % ennemis.size()] as Node3D
		get_parent().add_child(goutte)
		var angle := TAU * i / float(nombre)
		goutte.global_position = global_position + Vector3(cos(angle) * 0.5, 1.0, sin(angle) * 0.5)
		goutte.reset_physics_interpolation()
	queue_free()


func _plus_proche(a: Node, b: Node) -> bool:
	var distance_a := (a as Node3D).global_position.distance_to(global_position)
	var distance_b := (b as Node3D).global_position.distance_to(global_position)
	return distance_a < distance_b
