# etat_supersub.gd
# L'état « Supersub » (étape 172), un nœud ajouté au joueur par l'amélioration Supersub.
# - gagner_cumul() : +1 cumul (statut « Supersub » sur le joueur) ; à 10, l'état commence.
# - Pendant l'état : un anneau tourne à ses pieds (foudre et vent), 2 cumuls partent chaque
#   seconde, et lancer_lame(ennemi) frappe l'ennemi d'une lame d'éclair ou de vent (en alternance).
# - À 0 cumul, l'état s'arrête.
class_name EtatSupersub
extends Node3D

const NOM_NOEUD: StringName = &"EtatSupersub"
const COULEUR_FOUDRE: Color = Color(0.7, 0.6, 1.0)
const COULEUR_VENT: Color = Color(0.7, 1.0, 0.85)
const RAYON_ANNEAU: float = 1.3

var reglages: AmeliorationSupersub
var joueur: Joueur
var actif: bool = false
# Temps avant de consommer le prochain cumul.
var temps_avant_perte: float = 0.0
# La prochaine lame est-elle une lame d'éclair ? (Sinon, de vent.)
var prochaine_eclair: bool = true
var temps: float = 0.0
var anneau: MeshInstance3D
var materiau_anneau: StandardMaterial3D


# Ajoute l'état au joueur (une seule fois).
static func ajouter(le_joueur: Joueur, ses_reglages: AmeliorationSupersub) -> void:
	var existant := de(le_joueur)
	if existant != null:
		existant.reglages = ses_reglages
		return
	var etat := EtatSupersub.new()
	etat.name = NOM_NOEUD
	etat.reglages = ses_reglages
	le_joueur.add_child(etat)


# L'état Supersub du joueur, ou null s'il n'a pas la carte.
static func de(le_joueur: Joueur) -> EtatSupersub:
	return le_joueur.get_node_or_null(NodePath(NOM_NOEUD)) as EtatSupersub


func _ready() -> void:
	joueur = get_parent() as Joueur
	anneau = _creer_anneau()
	anneau.visible = false
	set_physics_process(false)


func _creer_anneau() -> MeshInstance3D:
	var forme := TorusMesh.new()
	forme.inner_radius = 0.85
	forme.outer_radius = 1.0
	materiau_anneau = StandardMaterial3D.new()
	materiau_anneau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_anneau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_anneau.albedo_color = Color(COULEUR_FOUDRE, 0.6)
	forme.material = materiau_anneau
	var nouvel_anneau := MeshInstance3D.new()
	nouvel_anneau.mesh = forme
	nouvel_anneau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nouvel_anneau.scale = Vector3(RAYON_ANNEAU, 0.05, RAYON_ANNEAU)
	nouvel_anneau.position.y = 0.1
	add_child(nouvel_anneau)
	return nouvel_anneau


# Un ennemi vient d'être étourdi : +1 cumul (sauf pendant l'état).
func gagner_cumul() -> void:
	if actif or joueur.est_mort or reglages.statut_cumuls == null:
		return
	joueur.statuts.appliquer(reglages.statut_cumuls, joueur)
	var maximum := joueur.statuts.cumuls_max_de(reglages.statut_cumuls)
	if _cumuls() >= maximum:
		_commencer()


func _cumuls() -> int:
	return joueur.statuts.cumuls_de(reglages.statut_cumuls)


func _commencer() -> void:
	actif = true
	prochaine_eclair = true
	temps_avant_perte = _intervalle_perte()
	anneau.visible = true
	set_physics_process(true)
	ChiffreDegats.afficher_texte(joueur, "SUPERSUB !", COULEUR_FOUDRE, 64)


func _intervalle_perte() -> float:
	return 1.0 / maxf(reglages.cumuls_consommes_par_seconde, 0.01)


func _physics_process(delta: float) -> void:
	temps += delta
	# L'anneau tourne et passe de la couleur de la foudre à celle du vent.
	anneau.rotation.y = temps * 4.0
	var melange := 0.5 + 0.5 * sin(temps * 8.0)
	materiau_anneau.albedo_color = Color(COULEUR_FOUDRE.lerp(COULEUR_VENT, melange), 0.6)
	temps_avant_perte -= delta
	while temps_avant_perte <= 0.0 and _cumuls() > 0:
		joueur.statuts.retirer_cumuls(reglages.statut_cumuls.tag, 1)
		temps_avant_perte += _intervalle_perte()
	if _cumuls() <= 0 or joueur.est_mort:
		_finir()


func _finir() -> void:
	actif = false
	anneau.visible = false
	set_physics_process(false)


# Une lame frappe l'ennemi touché : d'éclair (1 charge de foudre) ou de vent (il est attiré),
# chacune à son tour. (Paramètre de type Object : l'ennemi a pu disparaître entre-temps.)
func lancer_lame(cible: Object) -> void:
	if not actif or not is_instance_valid(cible):
		return
	var ennemi := cible as Ennemi
	if not ennemi.peut_etre_touche():
		return
	var eclair := prochaine_eclair
	prochaine_eclair = not prochaine_eclair
	var attaque := reglages.attaque_lame_eclair if eclair else reglages.attaque_lame_vent
	if attaque == null:
		return
	var vers_ennemi := ennemi.global_position - joueur.global_position
	var coup := attaque.creer_coup(joueur, vers_ennemi)
	if not eclair:
		# Un recul « à l'envers » : l'ennemi est attiré vers le joueur.
		coup.recul = -reglages.attraction_lame_vent
	# Un coup du joueur (partie -1 : ni l'arme ni un sort) : ses bonus et objets comptent.
	joueur.preparer_coup(coup, -1, 0)
	_dessiner_lame(ennemi, eclair)
	ennemi.recevoir_coup(coup)


func _dessiner_lame(ennemi: Ennemi, eclair: bool) -> void:
	var centre := ennemi.global_position + Vector3(0.0, 1.0, 0.0)
	var parent := ennemi.get_parent()
	if eclair:
		TraitLumineux.eclair(parent, centre + Vector3(-1.2, 1.4, -0.4), centre, COULEUR_FOUDRE)
	else:
		# Une entaille en travers de l'ennemi.
		var travers := Vector3(1.1, 0.35, 0.5)
		TraitLumineux.tracer(parent, centre - travers, centre + travers, COULEUR_VENT)
