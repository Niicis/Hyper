# etat_plasma.gd
# L'état « Plasma » (étape 223), un nœud ajouté au joueur par l'amélioration Blaster.
# - gagner_charge() : +1 charge (statut « Plasma » sur le joueur) ; à 5, l'état commence (si le
#   délai depuis le dernier état est passé ; sinon, il commence dès la fin du délai).
# - Pendant l'état (7 s) : le statut « État plasma » sur le joueur (vitesse +25 %, aura), et le
#   3e coup du combo lance un rayon d'énergie (RayonPlasma) : dégâts, Brûlures, traînée de feu.
# - À la fin : 10 s avant de pouvoir recommencer. Pendant l'état, on ne gagne pas de charge.
class_name EtatPlasma
extends Node

const NOM_NOEUD: StringName = &"EtatPlasma"
const COULEUR: Color = Color(1.0, 0.82, 0.25)
## Hauteur (m) d'où part le rayon (à peu près la poitrine du héros).
const HAUTEUR_RAYON: float = 1.0
## Une zone de feu n'est posée que si le sol où l'on marche est à moins de ça (m) : pas dans
## les murs, ni hors de la salle.
const ECART_SOL_MAX: float = 0.6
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


# Un ennemi vient d'être étourdi : +1 charge (sauf pendant l'état).
func gagner_charge() -> void:
	if actif or joueur.est_mort or reglages.statut_charges == null:
		return
	if _charges() < _charges_max():
		joueur.statuts.appliquer(reglages.statut_charges, joueur)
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
		# Un coup du joueur qui ne vient pas de l'arme (partie -1) : il garde son feu.
		joueur.preparer_coup(coup, -1, 0)
		ennemi.recevoir_coup(coup)
	# Comme tout coup de zone du joueur : le rayon pousse les tornades de feu sur sa ligne.
	for tornade in attaque.trouver_cibles(joueur, direction, TornadeFeu.GROUPE):
		(tornade as TornadeFeu).pousser(joueur, attaque, -1, 0)
	_laisser_la_trainee(direction, attaque)


func _laisser_la_trainee(direction: Vector3, attaque: Attaque) -> void:
	if reglages.scene_zone_rayon == null or attaque.elements.is_empty():
		return
	var carte := joueur.get_world_3d().navigation_map
	var a_une_carte := NavigationServer3D.map_get_iteration_id(carte) > 0
	var distance := reglages.ecart_zones_rayon * 0.5
	while distance <= attaque.portee:
		var point := joueur.global_position + direction * distance
		point.y = 0.0
		distance += maxf(reglages.ecart_zones_rayon, 0.5)
		if a_une_carte:
			var sol := NavigationServer3D.map_get_closest_point(carte, point)
			if Vector2(sol.x - point.x, sol.z - point.z).length() > ECART_SOL_MAX:
				continue
		var zone := reglages.scene_zone_rayon.instantiate() as ZoneElement
		zone.element = attaque.elements[0]
		zone.source = joueur
		zone.duree = reglages.duree_zone_rayon
		joueur.get_parent().add_child(zone)
		zone.global_position = Vector3(point.x, 0.02, point.z)
