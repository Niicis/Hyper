# ruee_buddy.gd
# La RUÉE de Buddy (carte « Buddy Puissance 2 », étape 277) : quand un ennemi est assez près,
# Buddy fonce tout droit vers lui sur 5 m (en 0,3 s) et traverse tous les ennemis sur son
# passage : 400 dégâts à chacun. Puis il attend 20 s. Ses réglages : AmeliorationRueeBuddy.
# Un objet de ce script est gardé par PouvoirsBuddy, qui l'appelle à chaque pas de physique
# (buddy.gd est presque plein : tout est ici). Pendant la ruée, Buddy est dans son état POUVOIR
# et PouvoirsBuddy.tournoyer() passe la main à avancer().
class_name RueeBuddy
extends RefCounted

const COULEUR: Color = Color(1.0, 0.55, 0.3)
## Hauteur (m) de la traînée lumineuse et du rayon qui cherche les murs.
const HAUTEUR: float = 0.6
## Marge (m) pour le corps des ennemis (ajoutée à la demi-largeur du couloir).
const MARGE_CORPS: float = 0.5
## Il s'arrête à tant de m d'un mur.
const ECART_MUR: float = 0.5
## Taille de l'éclat au départ et à l'arrivée.
const TAILLE_ECLAT: float = 1.5

var reglages: AmeliorationRueeBuddy = null
var recharge: float = 0.0
var en_cours: bool = false
var temps: float = 0.0
var depart: Vector3 = Vector3.ZERO
var arrivee: Vector3 = Vector3.ZERO
## Les ennemis déjà touchés par cette ruée (une fois chacun). (Listes sans type : un ennemi
## vaincu entre-temps y reste, libéré, sans erreur.)
var touches: Array = []
## Les ennemis qu'il traverse (exceptions de collision, retirées à la fin).
var traverses: Array = []


# Appelée à chaque pas de physique : la recharge descend.
func attendre(delta: float) -> void:
	recharge = maxf(recharge - delta, 0.0)


# Vrai s'il peut foncer maintenant : il a la carte, il est libre, et son ennemi est assez près.
func peut_foncer(buddy: Buddy) -> bool:
	reglages = AmeliorationRueeBuddy.de(buddy.joueur)
	if reglages == null or recharge > 0.0 or en_cours or not buddy.est_disponible():
		return false
	var cible := buddy.cible
	if not is_instance_valid(cible) or not cible.peut_etre_touche():
		return false
	return buddy.global_position.distance_to(cible.global_position) <= reglages.longueur_ruee


func commencer(buddy: Buddy) -> void:
	var sens := buddy.cible.global_position - buddy.global_position
	sens.y = 0.0
	if sens.length() < 0.05:
		sens = -buddy.global_transform.basis.z
	sens = sens.normalized()
	en_cours = true
	temps = 0.0
	recharge = reglages.recharge_ruee
	touches.clear()
	traverses.clear()
	depart = buddy.global_position
	arrivee = _point_d_arrivee(buddy, sens)
	# Il passe à travers les ennemis du couloir (sinon il les pousserait).
	for ennemi in _ennemis_du_couloir(buddy, depart.distance_to(arrivee)):
		_traverser(buddy, ennemi)
	buddy.regarder_vers(sens)
	buddy.visuel_arc.cacher()
	buddy.commencer_pouvoir()
	var modele := buddy.modele_anime
	if modele != null:
		modele.jouer_action(modele.description.anim_estoc, reglages.duree_ruee)
	ChiffreDegats.afficher_texte(buddy, "Ruée !", COULEUR)
	EffetPonctuel.creer(
		LanceurSort.SCENE_ECLAT_LANCER, buddy.joueur.get_parent(), depart, TAILLE_ECLAT, COULEUR
	)


# Appelée pendant la ruée (par PouvoirsBuddy.tournoyer) : il avance sur sa ligne et frappe ce
# qu'il traverse. Renvoie faux quand la ruée est finie.
func avancer(buddy: Buddy, delta: float) -> bool:
	temps += delta
	var part := clampf(temps / maxf(reglages.duree_ruee, 0.01), 0.0, 1.0)
	var point := depart.lerp(arrivee, part)
	point.y = buddy.global_position.y
	buddy.global_position = point
	_frapper_sur_le_passage(buddy, depart.distance_to(arrivee) * part)
	if part < 1.0:
		return true
	_finir(buddy)
	return false


# La ruée est coupée (Buddy K.O., changement de salle...) : on remet tout en ordre.
func annuler(buddy: Buddy) -> void:
	if en_cours:
		en_cours = false
		_rendre_les_collisions(buddy)


func _finir(buddy: Buddy) -> void:
	en_cours = false
	_rendre_les_collisions(buddy)
	var salle := buddy.joueur.get_parent()
	TraitLumineux.tracer(
		salle, depart + Vector3.UP * HAUTEUR, arrivee + Vector3.UP * HAUTEUR, COULEUR
	)
	EffetPonctuel.creer(LanceurSort.SCENE_ECLAT_LANCER, salle, arrivee, TAILLE_ECLAT, COULEUR)


# Où il s'arrête : « longueur_ruee » m plus loin, avant un mur, sur le sol où l'on marche.
func _point_d_arrivee(buddy: Buddy, sens: Vector3) -> Vector3:
	var haut := Vector3.UP * HAUTEUR
	var fin := depart + sens * reglages.longueur_ruee
	var espace := buddy.get_world_3d().direct_space_state
	var requete := PhysicsRayQueryParameters3D.create(depart + haut, fin + haut)
	var exclus: Array[RID] = [buddy.get_rid()]
	# On ignore ce qui n'est pas un mur ou un obstacle (ennemis, joueur...), 8 fois au plus.
	for i in 8:
		requete.exclude = exclus
		var resultat := espace.intersect_ray(requete)
		if resultat.is_empty():
			break
		var corps := resultat.collider as Node3D
		if corps != null and Projectile.est_un_obstacle(corps):
			var avant_mur: Vector3 = resultat.position - sens * ECART_MUR
			fin = Vector3(avant_mur.x, depart.y, avant_mur.z)
			break
		exclus.append(resultat.rid)
	var carte := buddy.get_world_3d().navigation_map
	if not NavigationServer3D.map_get_regions(carte).is_empty():
		fin = NavigationServer3D.map_get_closest_point(carte, fin)
	fin.y = depart.y
	return fin


# Les ennemis vivants dans le couloir, du départ jusqu'à « parcouru » m.
func _ennemis_du_couloir(buddy: Buddy, parcouru: float) -> Array[Ennemi]:
	var liste: Array[Ennemi] = []
	var sens := arrivee - depart
	sens.y = 0.0
	if sens.length() < 0.01:
		return liste
	sens = sens.normalized()
	var demi := reglages.largeur_ruee * 0.5 + MARGE_CORPS
	for noeud in buddy.get_tree().get_nodes_in_group(CombatJoueur.GROUPE_CIBLES):
		var ennemi := noeud as Ennemi
		if ennemi == null or ennemi.etat == Ennemi.Etat.MORT:
			continue
		var ecart := ennemi.global_position - depart
		ecart.y = 0.0
		var avance := ecart.dot(sens)
		if avance < -MARGE_CORPS or avance > parcouru + MARGE_CORPS:
			continue
		if (ecart - sens * avance).length() <= demi:
			liste.append(ennemi)
	return liste


# Chaque ennemi du couloir déjà dépassé reçoit les dégâts (une fois par ruée).
func _frapper_sur_le_passage(buddy: Buddy, parcouru: float) -> void:
	var sens := (arrivee - depart).normalized()
	for ennemi in _ennemis_du_couloir(buddy, parcouru):
		if ennemi in touches or not ennemi.peut_etre_touche():
			continue
		touches.append(ennemi)
		_traverser(buddy, ennemi)
		var coup := Coup.new()
		coup.source = buddy
		coup.degats = reglages.degats_ruee
		coup.direction = sens
		coup.recul = reglages.recul_ruee
		ennemi.recevoir_coup(coup)
		if buddy.pouvoirs != null:
			buddy.pouvoirs.quand_coup_porte(ennemi)


func _traverser(buddy: Buddy, ennemi: Ennemi) -> void:
	if not ennemi in traverses:
		traverses.append(ennemi)
		buddy.add_collision_exception_with(ennemi)


func _rendre_les_collisions(buddy: Buddy) -> void:
	for objet: Variant in traverses:
		if is_instance_valid(objet):
			buddy.remove_collision_exception_with(objet as Node)
	traverses.clear()
