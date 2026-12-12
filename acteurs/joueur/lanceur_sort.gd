# lanceur_sort.gd
# Le sort du joueur (un seul à la fois), lancé avec le bouton « sort »
# (L, molette de la souris, RB). Après un lancer, il faut attendre la recharge.
# Certains sorts ont plusieurs utilisations (ex. le Torrent : 2) : on peut les lancer
# d'affilée, puis elles reviennent une par une.
# Le sort de départ est celui choisi chez le maître d'armes ; en partie, un trésor
# peut le remplacer par un autre.
class_name LanceurSort
extends Node3D

signal sort_change(sort: Sort)
# Le joueur vient de lancer son sort (n'importe lequel). Écouté par le Typhon mystique.
signal sort_lance(sort: Sort)

# L'éclat de lumière à chaque sort lancé (un anneau et des étincelles de la couleur du sort).
const SCENE_ECLAT_LANCER: PackedScene = preload("res://acteurs/effets/sorts/lancer_sort.tscn")
## Couleur du chiffre d'un soin donné par le sort (Fouet de l'Osa).
const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)
## Visée automatique des sorts (étape 226, option du menu Pause) : on cherche un ennemi à moins
## de cette distance (m), et à moins de cet angle (degrés) de chaque côté du regard du joueur.
const PORTEE_VISEE_AUTO: float = 14.0
const ANGLE_VISEE_AUTO: float = 60.0

## La liste des sorts (pour retrouver le sort de départ choisi).
@export var catalogue: CatalogueSorts

# Le sort en main (la version au niveau atteint), et son sort de base (niveau 1).
var sort: Sort = null
var sort_de_base: Sort = null
# Le niveau du sort atteint pendant la partie (gardé si on change de sort).
var niveau_sort: int = 1
# Temps avant de récupérer la prochaine utilisation.
var recharge_restante: float = 0.0
# Les utilisations disponibles en ce moment.
var charges: int = 0
# Utilisations ajoutées par des objets (Parchemin d'écho) aux sorts offensifs.
var utilisations_en_plus: int = 0
# Temps restant d'affichage de la zone du sort au sol.
var temps_visuel: float = 0.0
# Les échos du sort (Bourrasque niv. 2 et 3) : combien il en reste, et dans combien de temps.
var echos_restants: int = 0
var temps_avant_echo: float = 0.0
# Torrent niv. 3 : le temps avant que toutes les orbes d'eau explosent (0 = rien de prévu).
var temps_avant_explosion_orbes: float = 0.0

@onready var joueur: Joueur = get_parent() as Joueur
@onready var visuel_arc: VisuelArc = $VisuelArc


func _ready() -> void:
	if catalogue != null:
		equiper(Progression.sort_de_depart(catalogue))


func equiper(nouveau_sort: Sort) -> void:
	sort_de_base = nouveau_sort
	# Le nouveau sort arrive directement au niveau déjà atteint.
	sort = nouveau_sort.version_au_niveau(niveau_sort) if nouveau_sort != null else null
	recharge_restante = 0.0
	charges = charges_max()
	sort_change.emit(sort)


# Un ennemi vient d'être vaincu par le joueur : un sort d'amélioration actif peut se
# prolonger (ex. Surcharge niv. 2 : + 1 s par ennemi vaincu).
func quand_ennemi_vaincu() -> void:
	if sort == null or sort.statut_lanceur == null or sort.prolongation_par_victoire <= 0.0:
		return
	if joueur.statuts.a_le_statut(sort.statut_lanceur.tag):
		joueur.statuts.prolonger(sort.statut_lanceur.tag, sort.prolongation_par_victoire)
		var texte := "+%s s" % String.num(sort.prolongation_par_victoire, 1)
		ChiffreDegats.afficher_texte(joueur, texte, sort.couleur)


# Le sort a-t-il un niveau suivant ? (proposé aux niveaux 10 et 20 du joueur)
func peut_ameliorer() -> bool:
	return sort != null and sort.niveau_suivant != null


# Passe le sort au niveau suivant (ses utilisations sont toutes rendues).
func ameliorer() -> void:
	if not peut_ameliorer():
		return
	sort = sort.niveau_suivant
	niveau_sort = sort.niveau
	recharge_restante = 0.0
	charges = charges_max()
	sort_change.emit(sort)


# Le nombre d'utilisations du sort (0 sans sort), objets compris.
func charges_max() -> int:
	if sort == null:
		return 0
	var nombre := maxi(sort.utilisations, 1)
	if sort.est_offensif():
		nombre += utilisations_en_plus
	return nombre


# Rend des utilisations du sort tout de suite, sans dépasser le maximum
# (ex. la Baguette vorace : 1 par ennemi vaincu).
func recuperer_utilisations(nombre: int) -> void:
	if sort == null:
		return
	charges = mini(charges + nombre, charges_max())
	# Toutes les utilisations sont là : plus de recharge en cours.
	if charges >= charges_max():
		recharge_restante = 0.0


# Raccourcit l'attente de la prochaine utilisation d'une part du délai total
# (ex. 0,3 : 30 % de la recharge en moins ; la Baguette vorace, à chaque ennemi vaincu).
# Si l'attente tombe à zéro, l'utilisation revient au pas suivant.
func raccourcir_recharge(part: float) -> void:
	if sort == null or charges >= charges_max():
		return
	recharge_restante = maxf(recharge_restante - _duree_recharge() * part, 0.001)


# Un objet donne des utilisations en plus : elles sont disponibles tout de suite.
func ajouter_utilisations(nombre: int) -> void:
	utilisations_en_plus += nombre
	if sort != null and sort.est_offensif():
		charges = mini(charges + nombre, charges_max())
		if charges >= charges_max():
			recharge_restante = 0.0
	# Le HUD réaffiche le sort (avec son nombre d'utilisations).
	sort_change.emit(sort)


func _physics_process(delta: float) -> void:
	# Les utilisations dépensées reviennent une par une.
	if charges < charges_max():
		recharge_restante -= delta
		if recharge_restante <= 0.0:
			charges += 1
			recharge_restante = _duree_recharge() if charges < charges_max() else 0.0
	if temps_visuel > 0.0:
		temps_visuel -= delta
		if temps_visuel <= 0.0:
			visuel_arc.cacher()
	_mettre_a_jour_echos(delta)
	_mettre_a_jour_explosion_orbes(delta)
	if sort != null and Input.is_action_just_pressed("sort") and peut_lancer():
		lancer()


# Pas pendant qu'un coup d'épée part, ni en roulade, ni étourdi, ni mort.
# Sauf un sort « lançable à tout moment » (la Bourrasque) : seulement pas étourdi, ni mort.
func peut_lancer() -> bool:
	if charges <= 0:
		return false
	if sort != null and sort.lancable_a_tout_moment:
		return not joueur.est_mort and not joueur.statuts.est_immobilise()
	return joueur.peut_agir() and joueur.combat.peut_etre_interrompu()


func lancer() -> void:
	# Le sort coupe la fin d'une attaque d'épée (comme la roulade). Pas la Bourrasque : la
	# roulade, l'attaque ou la spéciale en cours continue pendant qu'elle part.
	if not sort.lancable_a_tout_moment:
		joueur.combat.interrompre()
	charges -= 1
	Exploits.ajouter("sorts_lances")
	sort_lance.emit(sort)
	EffetPonctuel.creer(
		SCENE_ECLAT_LANCER, joueur.get_parent(), joueur.global_position, -1.0, sort.couleur
	)
	# Le compte à rebours de la prochaine utilisation démarre (s'il ne tourne pas déjà).
	if recharge_restante <= 0.0:
		recharge_restante = _duree_recharge()
	# Sort d'amélioration : un statut sur le joueur lui-même.
	if sort.statut_lanceur != null:
		joueur.statuts.appliquer(sort.statut_lanceur, joueur, null, 1, _duree_en_plus_du_bonus())
		ChiffreDegats.afficher_texte(joueur, sort.statut_lanceur.nom, sort.couleur)
	# Un soin d'une part de la vie maximum (Fouet de l'Osa : 10 %).
	if sort.part_soin_lanceur > 0.0:
		var rendu := joueur.soigner(joueur.points_de_vie.maximum * sort.part_soin_lanceur)
		if rendu > 0.0:
			ChiffreDegats.afficher_texte(joueur, "+%d PV" % roundi(rendu), COULEUR_SOIN)
	# Fouet de l'Osa : le même bonus et le même soin pour tous les alliés présents.
	if sort.aux_allies:
		_donner_aux_allies()
	var attaque := sort.attaque
	if attaque == null:
		return
	# Les objets du joueur peuvent renforcer ce sort (ex. la Force).
	var multiplicateur := Objet.multiplicateur_attaque_lancee(joueur, true)
	var direction := _direction_du_sort()
	if attaque.scene_projectile != null:
		# Sort à projectile (boule de feu...).
		var projectile := attaque.scene_projectile.instantiate() as Projectile
		projectile.attaque = attaque
		projectile.source = joueur
		projectile.direction = direction
		projectile.groupe_cibles = &"ennemis"
		projectile.par_sort = true
		projectile.multiplicateur_degats = multiplicateur
		joueur.get_parent().add_child(projectile)
		projectile.global_position = joueur.global_position + Vector3(0.0, 1.1, 0.0) + direction * 0.7
		# Placé après son ajout : il ne doit pas « glisser » depuis là où il a été ajouté.
		projectile.reset_physics_interpolation()
		# Torrent niv. 2 et 3 : des orbes autour de l'ennemi touché.
		if sort.orbes_autour_cible > 0 and sort.scene_orbe != null:
			projectile.quand_cible_touchee = _quand_sort_touche
		# Boule de feu niv. 2 : des boules en plus qui tournent autour.
		projectile.creer_satellites()
	else:
		# Sort de zone devant soi (bourrasque...) : touche tout ce qui est dans la zone.
		_frapper_zone(attaque, direction, multiplicateur, 0.5)
		# Bourrasque niv. 2 et 3 : le vent continue de souffler (les échos).
		if sort.echos > 0 and sort.attaque_echo != null:
			echos_restants = sort.echos
			temps_avant_echo = sort.intervalle_echos
	_apres_lancer(direction)


# La direction du sort : là où regarde le joueur. Avec la visée automatique (option du menu
# Pause, étape 226) : vers l'ennemi le plus « en face » (le plus petit angle avec le regard,
# 60° au plus de chaque côté, 14 m au plus) ; le joueur se tourne vers lui s'il le peut (pas
# en pleine roulade). Aucun ennemi devant : tout droit, comme avant.
func _direction_du_sort() -> Vector3:
	var regard := joueur.direction_regard()
	regard.y = 0.0
	regard = regard.normalized()
	if not Options.visee_auto_sorts:
		return regard
	var meilleure := regard
	var plus_petit_angle := deg_to_rad(ANGLE_VISEE_AUTO)
	var trouve := false
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi == null or not ennemi.peut_etre_touche():
			continue
		# On compare « au sol » (sans tenir compte de la hauteur).
		var vers := ennemi.global_position - joueur.global_position
		vers.y = 0.0
		var distance := vers.length()
		if distance < 0.1 or distance > PORTEE_VISEE_AUTO:
			continue
		var angle := regard.angle_to(vers)
		if angle <= plus_petit_angle:
			plus_petit_angle = angle
			meilleure = vers / distance
			trouve = true
	if trouve and joueur.peut_tourner:
		joueur.rotation.y = atan2(-meilleure.x, -meilleure.z)
	return meilleure


# Après tout lancer offensif : les orbes derrière le joueur, et l'explosion prévue des orbes.
func _apres_lancer(direction: Vector3) -> void:
	if sort.scene_orbe != null:
		for i in sort.orbes_derriere:
			_poser_orbe(joueur.global_position - direction * (1.6 + 0.9 * i))
	if sort.explosion_orbes_apres > 0.0:
		temps_avant_explosion_orbes = sort.explosion_orbes_apres


# Le projectile du sort a touché un ennemi : des orbes d'eau tout autour de lui.
func _quand_sort_touche(cible: Node3D) -> void:
	if not cible is Ennemi or sort == null or sort.scene_orbe == null:
		return
	var nombre := sort.orbes_autour_cible
	for i in nombre:
		var angle := TAU * i / float(nombre)
		_poser_orbe(cible.global_position + Vector3(cos(angle), 0.0, sin(angle)) * 1.6)


# Une orbe d'eau à cette position (au sol). Ajoutée « en différé » : on est peut-être au
# milieu d'un calcul de collisions (quand le projectile touche).
func _poser_orbe(position_orbe: Vector3) -> void:
	var salle := joueur.get_parent()
	var orbe := sort.scene_orbe.instantiate() as Node3D
	orbe.set("lanceur", joueur)
	orbe.position = salle.to_local(Vector3(position_orbe.x, 0.0, position_orbe.z))
	salle.add_child.call_deferred(orbe)


# Torrent niv. 3 : quand le temps est écoulé, toutes les orbes d'eau explosent en gouttes.
func _mettre_a_jour_explosion_orbes(delta: float) -> void:
	if temps_avant_explosion_orbes <= 0.0:
		return
	temps_avant_explosion_orbes -= delta
	if temps_avant_explosion_orbes > 0.0 or sort == null:
		return
	for noeud in get_tree().get_nodes_in_group(&"orbes"):
		if noeud.has_method("exploser"):
			noeud.call("exploser", sort.projectiles_par_orbe)


# Touche tout ce qui est dans la zone de l'attaque, devant le joueur, et montre la zone
# (et le souffle du sort, s'il en a un : moins fort pour un écho).
# La Bourrasque dissipe aussi les projectiles ennemis (ceux qui visent le joueur).
func _frapper_zone(
	attaque: Attaque,
	direction: Vector3,
	multiplicateur: float,
	opacite: float,
	intensite_souffle: float = 1.0
) -> void:
	if attaque.annule_projectiles:
		attaque.annuler_projectiles(joueur, direction, &"joueur")
	for cible in attaque.trouver_cibles(joueur, direction, &"ennemis"):
		if cible.has_method("recevoir_coup"):
			var coup := attaque.creer_coup(joueur, cible.global_position - joueur.global_position)
			coup.par_sort = true
			coup.degats *= multiplicateur
			joueur.preparer_coup(coup, -1, 0)
			cible.call("recevoir_coup", coup)
	# Les tornades de feu dans la zone sont poussées aussi (la Bourrasque les chasse).
	for tornade in attaque.trouver_cibles(joueur, direction, TornadeFeu.GROUPE):
		(tornade as TornadeFeu).pousser(joueur, attaque, -1, 0)
	visuel_arc.montrer(attaque, opacite)
	temps_visuel = 0.3
	if sort != null:
		SouffleVent.afficher(
			sort.scene_souffle,
			joueur.get_parent(),
			joueur.global_position,
			direction,
			attaque,
			intensite_souffle
		)


# Les échos : toutes les « intervalle » secondes, le vent souffle encore devant le joueur.
func _mettre_a_jour_echos(delta: float) -> void:
	if echos_restants <= 0:
		return
	if sort == null or sort.attaque_echo == null or joueur.est_mort:
		echos_restants = 0
		return
	# Étourdi : le vent attend (il reprend juste après). En roulade ou en attaque aussi, sauf
	# pour un sort qui se lance à tout moment (la Bourrasque) : ses échos continuent.
	if sort.lancable_a_tout_moment:
		if joueur.statuts.est_immobilise():
			return
	elif not joueur.peut_agir():
		return
	temps_avant_echo -= delta
	if temps_avant_echo <= 0.0:
		echos_restants -= 1
		temps_avant_echo = sort.intervalle_echos
		_frapper_zone(sort.attaque_echo, joueur.direction_regard(), 1.0, 0.3, 0.6)


# De 0 (vient d'être lancé) à 1 (prêt), pour l'affichage de la recharge.
# (Pour la prochaine utilisation ; 1 si toutes les utilisations sont là.)
func progression_recharge() -> float:
	if sort == null or sort.recharge <= 0.0 or charges >= charges_max():
		return 1.0
	return clampf(1.0 - recharge_restante / _duree_recharge(), 0.0, 1.0)


# La recharge du sort, raccourcie par les bonus généraux « recharge ».
func _duree_recharge() -> float:
	return sort.recharge * joueur.facteur_recharge


# Le bonus d'un sort NEUTRE (sans élément : le Fouet de l'Osa) dure plus longtemps avec l'objet
# Sablier complice (étape 271). 0 pour les autres sorts.
func _duree_en_plus_du_bonus() -> float:
	if sort.element_du_sort() != null:
		return 0.0
	return ObjetDureeBonusSorts.duree_en_plus(joueur, sort.statut_lanceur)


# Donne le statut et le soin du sort à chaque allié présent (Buddy...), s'il n'est pas K.O. :
# chacun est soigné d'une part de SA vie maximum (10 % pour le Fouet de l'Osa).
func _donner_aux_allies() -> void:
	# Coop : les autres joueurs de la salle (et leurs Buddy) en profitent aussi (voir Reseau).
	Reseau.partager_sort_allies(sort)
	for noeud in get_tree().get_nodes_in_group(Ennemi.GROUPE_ALLIES):
		var allie := noeud as Buddy
		if allie == null or not allie.peut_etre_touche():
			continue
		if sort.statut_lanceur != null:
			allie.statuts.appliquer(sort.statut_lanceur, allie, null, 1, _duree_en_plus_du_bonus())
			ChiffreDegats.afficher_texte(allie, sort.statut_lanceur.nom, sort.couleur)
			Reseau.bilan.noter_soutien(BilanCoop.POINTS_PAR_BONUS)
		if sort.part_soin_lanceur > 0.0:
			var avant := allie.vie
			allie.soigner(allie.vie_max * sort.part_soin_lanceur)
			Reseau.bilan.noter_soutien(allie.vie - avant)
	# Coop (étape 248) : les coéquipiers proches reçoivent aussi le bonus et le soin.
	Reseau.bilan.donner_soutien(sort.statut_lanceur, sort.part_soin_lanceur, joueur.global_position)
