# pouvoirs_buddy.gd
# Les pouvoirs de Buddy évolué (étape 224) : un nœud ajouté à Buddy par Buddy.evoluer().
# Ses réglages : la carte d'évolution choisie (AmeliorationEvolutionBuddy).
# - Tournoiement (Puissance) : il tourne sur lui-même 3 s, 50 dégâts toutes les 0,5 s autour
#   de lui ; il recommence au plus tôt 8 s après la fin.
# - Soin (Vigueur) : quand la vie du joueur passe sous 50 %, il le soigne de 30 % de sa vie
#   maximum (toutes les 30 s au plus).
# - Sorts (Agilité, Concentration) : il lance ses sorts quand il se bat (le Fouet de l'Osa
#   le renforce, lui et le joueur ; Torrent et Boule de feu partent vers son ennemi).
# - Tous les N coups qui touchent : une épée de Damoclès (Puissance), ou des cumuls de Fureur
#   (Agilité, Concentration).
class_name PouvoirsBuddy
extends Node

const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)
## Il ne lance un sort de projectile que si son ennemi est à moins de ça (m).
const PORTEE_SORTS: float = 12.0
## Il commence à tournoyer quand son ennemi est à moins de ça (m).
const DISTANCE_TOURNOIEMENT: float = 3.0
## Tours par seconde pendant le tournoiement.
const TOURS_PAR_SECONDE: float = 2.5
## Temps (s) au moins entre deux sorts.
const PAUSE_ENTRE_SORTS: float = 1.0
## Durée (s) de son geste quand il lance un sort.
const DUREE_GESTE_SORT: float = 0.6
## Hauteur (m) d'où partent ses projectiles.
const HAUTEUR_TIR: float = 0.8

var buddy: Buddy
var evolution: AmeliorationEvolutionBuddy
## Coups de Buddy qui ont touché (pour l'épée de Damoclès et la Fureur).
var coups_portes: int = 0
var recharge_tournoiement: float = 0.0
var recharge_soin: float = 0.0
var recharges_sorts: Array[float] = []
var pause_sorts: float = 0.0
## Le tournoiement en cours : temps restant, et temps avant la prochaine frappe.
var temps_tournoiement: float = 0.0
var avant_frappe: float = 0.0
## La ruée de la carte « Buddy Puissance 2 » (étape 277).
var ruee: RueeBuddy = RueeBuddy.new()


func _ready() -> void:
	for i in evolution.sorts.size():
		recharges_sorts.append(0.0)


# Appelée par Buddy à chaque pas de physique (sauf quand il est K.O.).
func mettre_a_jour(delta: float) -> void:
	recharge_tournoiement = maxf(recharge_tournoiement - delta, 0.0)
	recharge_soin = maxf(recharge_soin - delta, 0.0)
	pause_sorts = maxf(pause_sorts - delta, 0.0)
	for i in recharges_sorts.size():
		recharges_sorts[i] = maxf(recharges_sorts[i] - delta, 0.0)
	ruee.attendre(delta)
	# Une ruée coupée (K.O., changement de salle...) : on remet tout en ordre.
	if ruee.en_cours and buddy.etat != Buddy.Etat.POUVOIR:
		ruee.annuler(buddy)
	_soigner_le_joueur_si_besoin()
	if not buddy.est_disponible():
		return
	if ruee.peut_foncer(buddy):
		ruee.commencer(buddy)
		return
	if _peut_tournoyer():
		_commencer_tournoiement()
		return
	_lancer_un_sort()


# --- Tournoiement (Puissance) -----------------------------------------------------------

func _peut_tournoyer() -> bool:
	if evolution.attaque_tournoiement == null or recharge_tournoiement > 0.0:
		return false
	var cible := buddy.cible
	if not is_instance_valid(cible) or not cible.peut_etre_touche():
		return false
	return buddy.global_position.distance_to(cible.global_position) <= DISTANCE_TOURNOIEMENT


func _commencer_tournoiement() -> void:
	buddy.commencer_pouvoir()
	temps_tournoiement = evolution.duree_tournoiement
	avant_frappe = 0.0


# Appelée par Buddy pendant son état POUVOIR : il tourne et frappe tout autour de lui.
# Renvoie faux quand le tournoiement est fini.
func tournoyer(delta: float) -> bool:
	# Pendant la ruée (Buddy Puissance 2), c'est elle qui le fait avancer.
	if ruee.en_cours:
		return ruee.avancer(buddy, delta)
	temps_tournoiement -= delta
	avant_frappe -= delta
	buddy.pivot.rotation.y += TAU * TOURS_PAR_SECONDE * delta
	var attaque := evolution.attaque_tournoiement
	buddy.visuel_arc.montrer(attaque, 0.35)
	if avant_frappe <= 0.0:
		avant_frappe = evolution.intervalle_tournoiement
		_frapper_autour(attaque)
	if temps_tournoiement > 0.0:
		return true
	# Fini : il se remet droit, et attend avant de recommencer.
	buddy.pivot.rotation.y = 0.0
	recharge_tournoiement = evolution.recharge_tournoiement
	return false


# Une frappe du tournoiement : chaque ennemi autour de lui (50 dégâts, × les cartes qui renforcent
# Buddy depuis l'étape 277).
func _frapper_autour(attaque: Attaque) -> void:
	var salle := buddy.joueur.get_parent()
	EffetPonctuel.creer(
		LanceurSort.SCENE_ECLAT_LANCER, salle, buddy.global_position, attaque.portee,
		attaque.couleur
	)
	if buddy.modele_anime != null:
		buddy.modele_anime.jouer_action(
			buddy.modele_anime.description.anim_tournoiement, evolution.intervalle_tournoiement
		)
	for touche in attaque.trouver_cibles(buddy, Vector3.FORWARD, &"ennemis"):
		var ennemi := touche as Ennemi
		if ennemi == null or not ennemi.peut_etre_touche():
			continue
		var coup := attaque.creer_coup(buddy, ennemi.global_position - buddy.global_position)
		# Comme ses coups de combo : il ne coupe pas l'attaque des ennemis.
		coup.interrompt = false
		# Les cartes qui renforcent Buddy (Complicité, Buddy Puissance 2, Os du compagnon).
		coup.degats *= buddy.reglages.force(buddy.joueur)
		ennemi.recevoir_coup(coup)
		quand_coup_porte(ennemi)


# --- Coups portés : épée de Damoclès, Fureur ---------------------------------------------

# Appelée par Buddy (et par le tournoiement) chaque fois qu'un de ses coups touche un ennemi.
func quand_coup_porte(ennemi: Ennemi) -> void:
	coups_portes += 1
	var damocles := evolution.coups_pour_damocles
	if damocles > 0 and coups_portes % damocles == 0:
		_suspendre_une_epee(ennemi)
	var fureur := evolution.coups_pour_fureur
	if evolution.statut_fureur != null and fureur > 0 and coups_portes % fureur == 0:
		buddy.statuts.appliquer(evolution.statut_fureur, buddy, null, evolution.cumuls_fureur)


# Une épée de Damoclès au-dessus de cet ennemi (sauf s'il en a déjà une).
func _suspendre_une_epee(ennemi: Ennemi) -> void:
	if ennemi.etat == Ennemi.Etat.MORT:
		return
	if is_instance_valid(ennemi.get_meta(AmeliorationDamocles.META_EPEE, null)):
		return
	var epee := EpeeDamocles.suspendre(
		ennemi, buddy.joueur, evolution.degats_damocles * buddy.reglages.force(buddy.joueur),
		evolution.delai_damocles
	)
	ennemi.set_meta(AmeliorationDamocles.META_EPEE, epee)


# --- Soin (Vigueur) -----------------------------------------------------------------------

func _soigner_le_joueur_si_besoin() -> void:
	if evolution.part_soin_joueur <= 0.0 or recharge_soin > 0.0:
		return
	var joueur := buddy.joueur
	if joueur.est_mort:
		return
	var vie := joueur.points_de_vie
	if vie.actuels >= vie.maximum * evolution.seuil_vie_joueur:
		return
	var rendu := joueur.soigner(vie.maximum * evolution.part_soin_joueur)
	if rendu <= 0.0:
		# Pas de soin possible (Anti-soin) : il réessaiera dans 1 s.
		recharge_soin = 1.0
		return
	recharge_soin = evolution.recharge_soin
	ChiffreDegats.afficher_texte(joueur, "Soin de Buddy : +%d PV" % roundi(rendu), COULEUR_SOIN)
	var salle := joueur.get_parent()
	EffetPonctuel.creer(
		LanceurSort.SCENE_ECLAT_LANCER, salle, joueur.global_position, 1.5, COULEUR_SOIN
	)
	EffetPonctuel.creer(
		LanceurSort.SCENE_ECLAT_LANCER, salle, buddy.global_position, -1.0, COULEUR_SOIN
	)
	TraitLumineux.tracer(
		salle, buddy.global_position + Vector3.UP * 0.8,
		joueur.global_position + Vector3.UP * 1.0, COULEUR_SOIN
	)
	_faire_le_geste()


# --- Sorts (Agilité, Concentration) ---------------------------------------------------------

# Le premier sort prêt qui a une raison d'être lancé (il faut un ennemi à combattre).
func _lancer_un_sort() -> void:
	if pause_sorts > 0.0 or not is_instance_valid(buddy.cible):
		return
	for i in evolution.sorts.size():
		var sort := evolution.sorts[i]
		if sort == null or recharges_sorts[i] > 0.0:
			continue
		if not _lancer(sort):
			continue
		recharges_sorts[i] = evolution.recharge_sorts if evolution.recharge_sorts > 0.0 \
			else sort.recharge
		pause_sorts = PAUSE_ENTRE_SORTS
		return


# Lance ce sort ; faux s'il ne peut pas partir maintenant (ennemi trop loin...).
func _lancer(sort: Sort) -> bool:
	var attaque := sort.attaque
	var a_un_projectile := attaque != null and attaque.scene_projectile != null
	if a_un_projectile:
		var vers_cible := buddy.cible.global_position - buddy.global_position
		vers_cible.y = 0.0
		if vers_cible.length() > PORTEE_SORTS or vers_cible.length() < 0.1:
			return false
		buddy.regarder_vers(vers_cible)
		_tirer(attaque, vers_cible.normalized())
	elif sort.statut_lanceur == null:
		return false
	var salle := buddy.joueur.get_parent()
	EffetPonctuel.creer(
		LanceurSort.SCENE_ECLAT_LANCER, salle, buddy.global_position, -1.0, sort.couleur
	)
	# Sort d'amélioration (Fouet de l'Osa) : sur Buddy ET sur le joueur ; Buddy se soigne aussi.
	# (Le Sablier complice du joueur les fait durer plus longtemps : étape 271.)
	if sort.statut_lanceur != null:
		var en_plus := ObjetDureeBonusSorts.duree_en_plus(buddy.joueur, sort.statut_lanceur)
		buddy.statuts.appliquer(sort.statut_lanceur, buddy, null, 1, en_plus)
		if not buddy.joueur.est_mort:
			buddy.joueur.statuts.appliquer(sort.statut_lanceur, buddy.joueur, null, 1, en_plus)
			ChiffreDegats.afficher_texte(buddy.joueur, sort.statut_lanceur.nom, sort.couleur)
		ChiffreDegats.afficher_texte(buddy, "Buddy : %s" % sort.nom, sort.couleur)
		if sort.part_soin_lanceur > 0.0:
			buddy.soigner(buddy.vie_max * sort.part_soin_lanceur)
			# Le sort va à tous les alliés (étape 234) : pour Buddy, le joueur en est un.
			_soigner_le_joueur(sort)
	_faire_le_geste()
	return true


# Un projectile du sort, de Buddy vers « direction » (ses dégâts suivent ceux de Buddy).
func _tirer(attaque: Attaque, direction: Vector3) -> void:
	var projectile := attaque.scene_projectile.instantiate() as Projectile
	projectile.attaque = attaque
	projectile.source = buddy
	projectile.direction = direction
	projectile.groupe_cibles = &"ennemis"
	projectile.multiplicateur_degats = buddy.facteur_degats()
	buddy.joueur.get_parent().add_child(projectile)
	projectile.global_position = buddy.global_position + Vector3.UP * HAUTEUR_TIR \
		+ direction * 0.5
	# Placé après son ajout : il ne doit pas « glisser » depuis là où il a été ajouté.
	projectile.reset_physics_interpolation()


func _faire_le_geste() -> void:
	if buddy.modele_anime != null:
		buddy.modele_anime.jouer_action(
			buddy.modele_anime.description.anim_sort, DUREE_GESTE_SORT, false
		)


# Sort « aux alliés » lancé par Buddy (Fouet de l'Osa) : le joueur est aussi soigné d'une part
# de SA vie maximum.
func _soigner_le_joueur(sort: Sort) -> void:
	var joueur := buddy.joueur
	if not sort.aux_allies or joueur.est_mort:
		return
	var rendu := joueur.soigner(joueur.points_de_vie.maximum * sort.part_soin_lanceur)
	if rendu > 0.0:
		ChiffreDegats.afficher_texte(joueur, "+%d PV" % roundi(rendu), COULEUR_SOIN)
