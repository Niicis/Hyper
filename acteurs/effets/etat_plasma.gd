# etat_plasma.gd
# L'état « Plasma » (étape 223), un nœud ajouté au joueur par l'amélioration Blaster.
# - gagner_charge(nombre) : des charges (statut « Plasma » sur le joueur ; 2 pour un boss
#   étourdi, étape 227) ; à 5, l'état commence (si le délai depuis le dernier état est passé ;
#   sinon, il commence dès la fin du délai).
# - Pendant l'état (7 s) : le statut « État plasma » sur le joueur (vitesse +25 %, aura), et le
#   3e coup du combo lance un rayon d'énergie (RayonPlasma) : dégâts (× 2 sur un boss),
#   Brûlures, traînée de feu (une seule ZoneTrainee par rayon).
# - À la fin : 10 s avant de pouvoir recommencer. Pendant l'état, on ne gagne pas de charge.
class_name EtatPlasma
extends Node

const NOM_NOEUD: StringName = &"EtatPlasma"
const COULEUR: Color = Color(1.0, 0.82, 0.25)
## Hauteur (m) d'où part le rayon (à peu près la poitrine du héros).
const HAUTEUR_RAYON: float = 1.0
## La traînée de feu n'est posée que là où le sol où l'on marche est à moins de ça (m) : pas
## dans les murs, ni hors de la salle.
const ECART_SOL_MAX: float = 0.6
## Hauteur (m) de la traînée au-dessus du sol (pour qu'elle ne se mélange pas avec lui).
const HAUTEUR_TRAINEE: float = 0.02
const TREMBLEMENT: float = 0.12

var reglages: AmeliorationBlaster
var joueur: Joueur
var actif: bool = false
var temps_restant: float = 0.0
var temps_avant_reactivation: float = 0.0


# Ajoute l'état au joueur (une seule fois).
static func ajouter(le_joueur: Joueur, ses_reglages: AmeliorationBlaster) -> void:
	var existant := de(le_joueur)
	if existant != null:
		existant.reglages = ses_reglages
		return
	var etat := EtatPlasma.new()
	etat.name = NOM_NOEUD
	etat.reglages = ses_reglages
	le_joueur.add_child(etat)


# L'état Plasma du joueur, ou null s'il n'a pas la carte.
static func de(le_joueur: Joueur) -> EtatPlasma:
	return le_joueur.get_node_or_null(NodePath(NOM_NOEUD)) as EtatPlasma


func _ready() -> void:
	joueur = get_parent() as Joueur
	joueur.combat.frappe_lancee.connect(_quand_frappe)


func _physics_process(delta: float) -> void:
	if actif:
		temps_restant -= delta
		if temps_restant <= 0.0 or joueur.est_mort:
			_finir()
		return
	if temps_avant_reactivation > 0.0:
		temps_avant_reactivation -= delta
		# Le délai est passé, et les 5 charges attendaient : l'état commence.
		if temps_avant_reactivation <= 0.0 and _charges() >= _charges_max():
			_commencer()


# Un ennemi vient d'être étourdi : des charges en plus (1, ou 2 pour un boss), sauf pendant
# l'état. Jamais plus que le maximum (5).
func gagner_charge(nombre: int = 1) -> void:
	if actif or joueur.est_mort or reglages.statut_charges == null:
		return
	var a_gagner := mini(nombre, _charges_max() - _charges())
	if a_gagner > 0:
		joueur.statuts.appliquer(reglages.statut_charges, joueur, null, a_gagner)
	if _charges() >= _charges_max() and temps_avant_reactivation <= 0.0:
		_commencer()


func _charges() -> int:
	return joueur.statuts.cumuls_de(reglages.statut_charges)


func _charges_max() -> int:
	return maxi(joueur.statuts.cumuls_max_de(reglages.statut_charges), 1)


func _commencer() -> void:
	actif = true
	joueur.statuts.retirer(reglages.statut_charges.tag)
	if reglages.statut_etat != null:
		joueur.statuts.appliquer(reglages.statut_etat, joueur)
		temps_restant = reglages.statut_etat.duree
	else:
		temps_restant = 7.0
	ChiffreDegats.afficher_texte(joueur, "PLASMA !", COULEUR, 64)
	EffetPonctuel.creer(
		LanceurSort.SCENE_ECLAT_LANCER, joueur.get_parent(),
		joueur.global_position + Vector3(0.0, 1.0, 0.0), 2.0, COULEUR
	)


func _finir() -> void:
	actif = false
	temps_avant_reactivation = reglages.delai_reactivation
	if reglages.statut_etat != null:
		joueur.statuts.retirer(reglages.statut_etat.tag)


# Un coup de l'arme part : pendant l'état, le 3e coup du combo lance le rayon.
func _quand_frappe(_attaque: Attaque, partie: int, numero: int) -> void:
	if not actif or partie != Arme.Partie.COMBO or numero != reglages.numero_coup_rayon:
		return
	_tirer_rayon()


# Le rayon : tout droit devant le joueur, il touche chaque ennemi sur sa ligne (même derrière
# un mur), puis laisse une traînée de feu sur le sol.
func _tirer_rayon() -> void:
	var attaque := reglages.attaque_rayon
	if attaque == null:
		return
	var direction := joueur.direction_regard()
	var salle := joueur.get_parent()
	var depart := joueur.global_position + Vector3(0.0, HAUTEUR_RAYON, 0.0)
	RayonPlasma.creer(salle, depart, direction, attaque.portee, attaque.largeur_rectangle)
	Ressenti.secouer(TREMBLEMENT)
	for cible in attaque.trouver_cibles(joueur, direction, &"ennemis"):
		var ennemi := cible as Ennemi
		if ennemi == null or not ennemi.peut_etre_touche():
			continue
		var coup := attaque.creer_coup(joueur, ennemi.global_position - joueur.global_position)
		# 5 Brûlures : 1 normale + 4 en plus.
		for element in coup.elements:
			coup.cumuls_bonus[element] = int(coup.cumuls_bonus.get(element, 0)) \
				+ reglages.cumuls_brulure_rayon - 1
		# Contre un boss (boss de monde, mini-boss, M le Maudit) : dégâts × 1,34 (réglage de la carte).
		if ennemi is Boss:
			coup.degats *= reglages.facteur_degats_boss
		# Un coup du joueur qui ne vient pas de l'arme (partie -1) : il garde son feu.
		joueur.preparer_coup(coup, -1, 0)
		ennemi.recevoir_coup(coup)
	# Comme tout coup de zone du joueur : le rayon pousse les tornades de feu sur sa ligne.
	for tornade in attaque.trouver_cibles(joueur, direction, TornadeFeu.GROUPE):
		(tornade as TornadeFeu).pousser(joueur, attaque, -1, 0)
	_laisser_la_trainee(direction, attaque)


# La traînée de feu : UNE seule zone (ZoneTrainee) tout le long du rayon, coupée là où il
# n'y a pas de sol. (Avant l'étape 227 : une petite zone ronde tous les 1,6 m, soit près de 20
# zones par rayon qui restaient 10 s : c'était ce qui ralentissait le jeu.)
func _laisser_la_trainee(direction: Vector3, attaque: Attaque) -> void:
	if reglages.scene_zone_rayon == null or attaque.elements.is_empty():
		return
	var devant := Vector3(direction.x, 0.0, direction.z).normalized()
	if devant.length() < 0.01:
		return
	var depart := Vector3(joueur.global_position.x, HAUTEUR_TRAINEE, joueur.global_position.z)
	var troncons := _troncons_sur_le_sol(depart, devant, attaque.portee)
	if troncons.is_empty():
		return
	var noeud := reglages.scene_zone_rayon.instantiate()
	var zone := noeud as ZoneTrainee
	if zone == null:
		# La scène doit être une traînée (ZoneTrainee) : sinon, rien.
		noeud.free()
		return
	zone.largeur = attaque.largeur_rectangle
	zone.troncons = troncons
	zone.element = attaque.elements[0]
	zone.source = joueur
	zone.duree = reglages.duree_zone_rayon
	joueur.get_parent().add_child(zone)
	# Le repère de la traînée : X en travers, Y vers le haut, Z le long du rayon.
	var travers := Vector3.UP.cross(devant)
	zone.global_transform = Transform3D(Basis(travers, Vector3.UP, devant), depart)


# Les morceaux de sol le long du rayon (pour chacun : début et fin, en m depuis le départ). Tous
# les « ecart_zones_rayon » mètres, on regarde s'il y a du sol où marcher (la carte de
# navigation) tout près. Sans carte de navigation : tout le rayon.
func _troncons_sur_le_sol(depart: Vector3, devant: Vector3, longueur: float) -> PackedVector2Array:
	var troncons := PackedVector2Array()
	var carte := joueur.get_world_3d().navigation_map
	var a_une_carte := NavigationServer3D.map_get_iteration_id(carte) > 0
	var pas := maxf(reglages.ecart_zones_rayon, 0.4)
	var debut := -1.0
	var distance := 0.0
	while distance < longueur:
		var fin := minf(distance + pas, longueur)
		var milieu := depart + devant * ((distance + fin) * 0.5)
		var sur_le_sol := true
		if a_une_carte:
			var sol := NavigationServer3D.map_get_closest_point(carte, milieu)
			sur_le_sol = Vector2(sol.x - milieu.x, sol.z - milieu.z).length() <= ECART_SOL_MAX
		if sur_le_sol and debut < 0.0:
			debut = distance
		elif not sur_le_sol and debut >= 0.0:
			troncons.append(Vector2(debut, distance))
			debut = -1.0
		distance = fin
	if debut >= 0.0:
		troncons.append(Vector2(debut, longueur))
	return troncons
