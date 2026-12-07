# typhon_mystique.gd
# L'effet de l'amélioration « Typhon mystique » (étape 168). Ce nœud est ajouté au joueur
# quand il prend la carte, et attend :
# - que le joueur lance son sort (signal LanceurSort.sort_lance) : s'il y a au moins une orbe
#   d'eau sur le terrain, il les capture toutes et les fait tourner autour du joueur ;
# - qu'il reçoive un Vent arrière (signal Statuts.statut_applique) : le typhon dure 1 s de plus.
# Les orbes capturées volent vers leur place sur le cercle, puis tournent avec lui. Chacune
# frappe chaque ennemi qu'elle croise, au plus une fois par tour. À la fin, elles sont relâchées
# là où elles sont et reprennent leur vie normale.
class_name TyphonMystique
extends Node3D

const COULEUR: Color = Color(0.35, 0.75, 1.0)
# Vitesse (m/s) à laquelle une orbe rejoint sa place (assez pour suivre le joueur qui court).
const VITESSE_ORBES: float = 25.0

# Les réglages (la carte prise par le joueur).
var reglages: AmeliorationTyphon
var joueur: Joueur
# Les orbes qui tournent en ce moment (vide = pas de typhon).
var orbes: Array[OrbeEau] = []
var temps_restant: float = 0.0
# L'angle (radians) parcouru depuis le début du typhon : un tour = TAU (2 × pi).
var angle: float = 0.0
# Pour frapper au plus une fois par tour : { "orbe_ennemi" -> angle au moment du coup }.
var touches: Dictionary = {}
# Un anneau d'eau au sol, visible pendant le typhon.
var anneau: MeshInstance3D


# Ajoute l'effet au joueur (une seule fois, même si la carte était reprise).
static func ajouter(le_joueur: Joueur, ses_reglages: AmeliorationTyphon) -> void:
	for enfant in le_joueur.get_children():
		if enfant is TyphonMystique:
			(enfant as TyphonMystique).reglages = ses_reglages
			return
	var typhon := TyphonMystique.new()
	typhon.name = "TyphonMystique"
	typhon.reglages = ses_reglages
	le_joueur.add_child(typhon)


# Le typhon de ce joueur (null s'il n'a pas la carte, ou si ce n'est pas un joueur).
static func de(noeud: Node) -> TyphonMystique:
	if not is_instance_valid(noeud):
		return null
	return noeud.get_node_or_null(^"TyphonMystique") as TyphonMystique


func _ready() -> void:
	joueur = get_parent() as Joueur
	joueur.lanceur_sort.sort_lance.connect(_quand_sort_lance)
	joueur.statuts.statut_applique.connect(_quand_statut_applique)
	anneau = _creer_anneau()
	anneau.visible = false
	set_physics_process(false)


func _creer_anneau() -> MeshInstance3D:
	var forme := TorusMesh.new()
	forme.inner_radius = 0.9
	forme.outer_radius = 1.0
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.albedo_color = Color(COULEUR, 0.35)
	forme.material = materiau
	var nouvel_anneau := MeshInstance3D.new()
	nouvel_anneau.mesh = forme
	nouvel_anneau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Aplati, à la taille du cercle des orbes.
	nouvel_anneau.scale = Vector3(reglages.rayon, 0.05, reglages.rayon)
	nouvel_anneau.position.y = 0.08
	add_child(nouvel_anneau)
	return nouvel_anneau


func est_actif() -> bool:
	return not orbes.is_empty()


# Le joueur lance son sort : on capture les orbes d'eau du terrain (il en faut au moins une).
func _quand_sort_lance(_sort: Sort) -> void:
	var nouvelles := _orbes_libres()
	if nouvelles.is_empty():
		return
	var deja_actif := est_actif()
	for orbe in nouvelles:
		orbe.capturer()
		orbes.append(orbe)
	# 3 s + 1 s par Vent arrière porté (un sort relancé pendant le typhon le relance aussi).
	var cumuls := joueur.statuts.cumuls_de(reglages.statut_prolongeant)
	var duree := reglages.duree_de_base + reglages.secondes_par_statut * cumuls
	temps_restant = maxf(temps_restant, duree)
	if not deja_actif:
		angle = 0.0
		touches.clear()
		anneau.visible = true
		set_physics_process(true)
		ChiffreDegats.afficher_texte(joueur, reglages.nom, COULEUR)


# Les orbes d'eau du terrain qui ne tournent pas déjà (ni en route vers le nuage de Kirin).
func _orbes_libres() -> Array[OrbeEau]:
	var libres: Array[OrbeEau] = []
	for noeud in get_tree().get_nodes_in_group(&"orbes"):
		var orbe := noeud as OrbeEau
		if orbe == null or orbe.capturee or orbe.nuage != null:
			continue
		if not orbe.is_queued_for_deletion():
			libres.append(orbe)
	return libres


# Chaque nouveau Vent arrière reçu pendant le typhon le prolonge d'1 s.
func _quand_statut_applique(statut: Statut) -> void:
	var prolongeant := reglages.statut_prolongeant
	if not est_actif() or prolongeant == null or statut.tag != prolongeant.tag:
		return
	temps_restant += reglages.secondes_par_statut
	ChiffreDegats.afficher_texte(joueur, "+%d s" % roundi(reglages.secondes_par_statut), COULEUR)


func _physics_process(delta: float) -> void:
	# Les orbes disparues (changement de salle...) sont oubliées (en partant de la fin de la
	# liste, pour retirer sans sauter de case).
	for i in range(orbes.size() - 1, -1, -1):
		if not is_instance_valid(orbes[i]):
			orbes.remove_at(i)
	temps_restant -= delta
	if orbes.is_empty() or temps_restant <= 0.0 or joueur.est_mort:
		_finir()
		return
	# Typhon mystique 2 : plus vite, selon les Vent arrière que porte le joueur.
	var cumuls := joueur.statuts.cumuls_de(reglages.statut_prolongeant)
	var vitesse := reglages.tours_par_seconde * (1.0 + reglages.acceleration_par_statut * cumuls)
	angle += TAU * vitesse * delta
	for i in orbes.size():
		var orbe := orbes[i]
		# Les orbes sont réparties régulièrement sur le cercle.
		var angle_orbe := angle + TAU * i / float(orbes.size())
		var place := joueur.global_position
		place += Vector3(cos(angle_orbe), 0.0, sin(angle_orbe)) * reglages.rayon
		orbe.global_position = orbe.global_position.move_toward(place, VITESSE_ORBES * delta)
		_frapper_avec(orbe)


# L'orbe frappe les ennemis qu'elle touche (chacun au plus une fois par tour).
func _frapper_avec(orbe: OrbeEau) -> void:
	if reglages.attaque == null:
		return
	for corps in orbe.get_overlapping_bodies():
		var ennemi := corps as Ennemi
		if ennemi == null or not ennemi.is_in_group(&"ennemis") or not ennemi.peut_etre_touche():
			continue
		var cle := "%d_%d" % [orbe.get_instance_id(), ennemi.get_instance_id()]
		if touches.has(cle) and angle - float(touches[cle]) < TAU:
			continue
		touches[cle] = angle
		var coup := reglages.attaque.creer_coup(joueur, ennemi.global_position - orbe.global_position)
		# Un coup du joueur (partie -1 : ni l'arme ni un sort) : ses bonus et objets comptent.
		joueur.preparer_coup(coup, -1, 0)
		ennemi.recevoir_coup(coup)


# Fin du typhon : les orbes sont relâchées là où elles sont.
func _finir() -> void:
	_relacher_les_orbes()
	touches.clear()
	temps_restant = 0.0
	anneau.visible = false
	set_physics_process(false)


# Si le joueur disparaît (fin de partie), les orbes ne restent pas bloquées.
func _exit_tree() -> void:
	_relacher_les_orbes()


func _relacher_les_orbes() -> void:
	for i in orbes.size():
		if is_instance_valid(orbes[i]):
			orbes[i].liberer()
	orbes.clear()
