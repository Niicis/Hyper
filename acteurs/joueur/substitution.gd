# substitution.gd
# La « Substitution », une spéciale de l'arme de jet (étape 244, demande du 08/12/2026), la
# technique des ninjas : pendant 2 s après l'avoir lancée (statut « Substitution » sur le joueur),
# le PREMIER coup que le joueur reçoit ne lui fait rien. À sa place :
# - une bûche apparaît dans un nuage de fumée, là où le coup l'a frappé, et explose aussitôt
#   (une scène ParcheminExplosif, avec les dégâts et le rayon de l'attaque de la spéciale) ;
# - le joueur récupère 10 PV (« Soin Substitution » de l'attaque, étape 274) ;
# - le joueur réapparaît DERRIÈRE l'ennemi qui l'a frappé, tourné vers lui. (Jusqu'à l'étape 247,
#   il devenait aussi « Invisible » 1,5 s : retiré à l'étape 248. Le réglage « Statut Apres
#   Substitution » de l'attaque et est_cache() restent prêts pour un autre usage.)
# Ici, rien que des fonctions « static » (pas de nœud) : le joueur appelle tenter() quand il
# reçoit un coup, et les ennemis appellent est_cache() pour savoir s'ils peuvent le viser.
class_name Substitution
extends RefCounted

# Hauteur (m) des nuages de fumée (au niveau du buste).
const HAUTEUR_FUMEE: float = 0.9
# Sans ennemi qui l'a frappé (ex. en coop), on cherche l'ennemi le plus proche jusqu'à tant de m.
const PORTEE_RECHERCHE: float = 12.0
const COULEUR_TEXTE: Color = Color(1.0, 0.85, 0.55)
const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)


# Appelée par le joueur quand un coup va le toucher. Renvoie vrai si la Substitution l'a
# remplacé (le joueur ne subit alors rien de ce coup).
static func tenter(joueur: Joueur, coup: Coup) -> bool:
	var combat := joueur.combat
	var attaque := combat.attaque_substitution
	if attaque == null or attaque.statut_substitution == null:
		return false
	if not joueur.statuts.a_le_statut(attaque.statut_substitution.tag):
		return false
	# Une seule substitution par spéciale lancée.
	combat.attaque_substitution = null
	joueur.statuts.retirer(attaque.statut_substitution.tag)
	var impact := joueur.global_position
	EffetPonctuel.creer(
		attaque.scene_fumee, joueur.get_parent(), impact + Vector3(0.0, HAUTEUR_FUMEE, 0.0)
	)
	_poser_la_buche(joueur, attaque, impact)
	var attaquant := _attaquant(joueur, coup)
	if attaquant != null:
		_reapparaitre_derriere(joueur, attaquant, impact)
		EffetPonctuel.creer(
			attaque.scene_fumee, joueur.get_parent(),
			joueur.global_position + Vector3(0.0, HAUTEUR_FUMEE, 0.0)
		)
	if attaque.statut_apres_substitution != null:
		joueur.statuts.appliquer(attaque.statut_apres_substitution, joueur)
	ChiffreDegats.afficher_texte(joueur, "Substitution !", COULEUR_TEXTE)
	# Le coup esquivé rend quelques PV (étape 274) ; on affiche ce qui a vraiment été rendu.
	if attaque.soin_substitution > 0.0:
		var rendu := joueur.soigner(attaque.soin_substitution)
		if rendu > 0.0:
			ChiffreDegats.afficher(joueur, rendu, COULEUR_SOIN)
	return true


# Vrai si ce personnage porte un statut qui le cache (« Invisible ») : les ennemis ne le visent pas.
static func est_cache(personnage: Node3D) -> bool:
	if personnage == null:
		return false
	var statuts := personnage.get("statuts") as Statuts
	if statuts == null:
		return false
	for valeur in statuts.actifs.values():
		var actif := valeur as Statuts.StatutActif
		if actif.statut.invisible:
			return true
	return false


# La bûche : posée au sol là où le coup a frappé, elle explose « Delai Marques » s plus tard.
static func _poser_la_buche(joueur: Joueur, attaque: Attaque, impact: Vector3) -> void:
	if attaque.scene_marque == null:
		return
	var buche := attaque.scene_marque.instantiate() as ParcheminExplosif
	if buche == null:
		return
	var combat := joueur.combat
	# Comme un projectile de l'arme : mêmes bonus, et une utilisation de l'arme si elle touche.
	combat._preparer_projectile(buche, attaque, {"compte": false})
	buche.partie = Arme.Partie.SPECIALE
	buche.multiplicateur_degats = combat.multiplicateur_substitution
	joueur.get_parent().add_child(buche)
	buche.global_position = impact
	buche.reset_physics_interpolation()
	buche.planter(null, attaque.delai_marques)


# L'ennemi qui a porté le coup ; à défaut (coup venu d'ailleurs, coop...), le plus proche.
static func _attaquant(joueur: Joueur, coup: Coup) -> Node3D:
	# (is_instance_valid d'abord : l'ennemi a pu disparaître depuis, ex. un tireur vaincu.)
	if is_instance_valid(coup.source) and coup.source is Ennemi:
		var source := coup.source as Ennemi
		if source.etat != Ennemi.Etat.MORT and source.is_in_group(CombatJoueur.GROUPE_CIBLES):
			return source
	var meilleur: Node3D = null
	var distance_min := PORTEE_RECHERCHE
	for noeud in joueur.get_tree().get_nodes_in_group(CombatJoueur.GROUPE_CIBLES):
		var ennemi := noeud as Ennemi
		if ennemi == null or ennemi.etat == Ennemi.Etat.MORT:
			continue
		var distance := ennemi.global_position.distance_to(joueur.global_position)
		if distance < distance_min:
			distance_min = distance
			meilleur = ennemi
	return meilleur


# Le joueur réapparaît de l'autre côté de l'ennemi (vu depuis l'endroit du coup), juste derrière
# son corps, sur le sol où l'on peut marcher (jamais dans un mur), et se tourne vers lui.
static func _reapparaitre_derriere(joueur: Joueur, attaquant: Node3D, impact: Vector3) -> void:
	var sens := attaquant.global_position - impact
	sens.y = 0.0
	if sens.length() < 0.05:
		sens = joueur.direction_regard()
	sens = sens.normalized()
	var ecart := joueur.combat._rayon_au_sol(attaquant) + CombatJoueur.DISTANCE_DERRIERE
	var point := attaquant.global_position + sens * ecart
	var carte := joueur.get_world_3d().navigation_map
	if not NavigationServer3D.map_get_regions(carte).is_empty():
		point = NavigationServer3D.map_get_closest_point(carte, point)
	point.y = joueur.global_position.y
	joueur.global_position = point
	joueur.velocity = Vector3.ZERO
	joueur.recul = Vector3.ZERO
	joueur.elan = Vector3.ZERO
	joueur.reset_physics_interpolation()
	var vers := attaquant.global_position - point
	if Vector2(vers.x, vers.z).length() > 0.05:
		joueur.rotation.y = atan2(-vers.x, -vers.z)
