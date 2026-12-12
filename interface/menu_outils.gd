# menu_outils.gd
# Le menu du pupitre de la salle d'essai : des outils pour tester rapidement.
# - faire apparaître n'importe quel ennemi, ou vider la salle ;
# - obtenir n'importe quel bonus d'élément, sort ou objet ;
# - se soigner, devenir invincible, gagner un niveau, gagner de l'or, poser un coffre,
#   tout réinitialiser.
# Les listes viennent des catalogues : un nouvel ennemi, sort ou objet ajouté
# à ces listes apparaît automatiquement ici.
# Sur un écran étroit, le menu est moins large (les boutons passent à la ligne)
# et on peut le faire défiler du doigt. Le titre et la ligne d'aide passent à la ligne eux aussi
# (« autowrap ») : sinon un long message élargissait tout le menu hors de l'écran (étape 169).
class_name MenuOutils
extends CanvasLayer

# Largeur du contenu du menu, au plus ; et la place prise par les marges (panneau + écran).
const LARGEUR_MAX: float = 820.0
const MARGES: float = 80.0

## Les ennemis qu'on peut faire apparaître.
@export var ennemis: Array[PackedScene] = []
## Les bonus d'éléments (cartes de niveau).
@export var catalogue_elements: CatalogueBonus
## Les objets (trésors).
@export var catalogue_tresors: CatalogueBonus
## Les sorts (on ne les trouve plus dans les trésors : ils sont listés ici pour les tester).
@export var catalogue_sorts: CatalogueBonus
## Où apparaissent les ennemis.
@export var point_apparition: Node3D
## Les coffres qu'on peut poser (coffre au trésor, coffre de statistique).
@export var coffres: Array[PackedScene] = []

# Étape 248 : les prochains ennemis apparus sont des élites (bouton « Élite : oui/non »).
var en_elite: bool = false

@onready var boite: VBoxContainer = $Defilement/Centre/Panneau/Boite
@onready var boite_ennemis: HFlowContainer = $Defilement/Centre/Panneau/Boite/Ennemis
@onready var boite_elements: HFlowContainer = $Defilement/Centre/Panneau/Boite/Elements
@onready var boite_tresors: HFlowContainer = $Defilement/Centre/Panneau/Boite/Tresors
@onready var boite_joueur: HFlowContainer = $Defilement/Centre/Panneau/Boite/Joueur
@onready var aide: Label = $Defilement/Centre/Panneau/Boite/Aide
@onready var bouton_fermer: Button = $Defilement/Centre/Panneau/Boite/BoutonFermer


func _ready() -> void:
	visible = false
	bouton_fermer.pressed.connect(fermer)
	Ecran.disposition_changee.connect(_adapter_a_l_ecran)


func ouvrir() -> void:
	_adapter_a_l_ecran()
	get_tree().paused = true
	visible = true
	_construire(
		"Choisis un outil. (Les objets qui agissent sur un ennemi ne marchent pas sur les"
		+ " mannequins : fais apparaître des ennemis.)"
	)


func _adapter_a_l_ecran() -> void:
	boite.custom_minimum_size.x = minf(LARGEUR_MAX, Ecran.largeur() - MARGES)


func fermer() -> void:
	visible = false
	get_tree().set_deferred("paused", false)


# Échap (ou B sur la manette) ferme aussi le menu.
func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		fermer()
		get_viewport().set_input_as_handled()


func _joueur() -> Joueur:
	return get_tree().get_first_node_in_group(&"joueur") as Joueur


# Crée tous les boutons (on les recrée pour mettre à jour « Invincible : oui/non »).
func _construire(message: String) -> void:
	for boite in [boite_ennemis, boite_elements, boite_tresors, boite_joueur]:
		for enfant in (boite as Node).get_children():
			boite.remove_child(enfant)
			enfant.queue_free()
	for scene in ennemis:
		_ajouter_bouton(boite_ennemis, _nom_de_scene(scene), _faire_apparaitre.bind(scene))
	_ajouter_bouton(boite_ennemis, "Élite : %s" % ("oui" if en_elite else "non"), _basculer_elite)
	_ajouter_bouton(boite_ennemis, "Vider la salle", _vider_la_salle)
	_ajouter_bouton(boite_ennemis, "Finir la salle", _finir_la_salle)
	if catalogue_elements != null:
		for bonus in catalogue_elements.bonus:
			_ajouter_bouton(boite_elements, bonus.nom_avec_icone(), _donner.bind(bonus))
	for catalogue: CatalogueBonus in [catalogue_sorts, catalogue_tresors]:
		if catalogue == null:
			continue
		for bonus in catalogue.bonus:
			_ajouter_bouton(boite_tresors, bonus.nom_avec_icone(), _donner.bind(bonus))
	var joueur := _joueur()
	var invincible := joueur != null and joueur.invincible
	_ajouter_bouton(boite_joueur, "Soigner", _soigner)
	var texte_invincible := "Invincible : %s" % ("oui" if invincible else "non")
	_ajouter_bouton(boite_joueur, texte_invincible, _basculer_invincible)
	_ajouter_bouton(boite_joueur, "Gagner un niveau", _gagner_niveau)
	_ajouter_bouton(boite_joueur, "Améliorer le sort", _ameliorer_sort)
	_ajouter_bouton(boite_joueur, "+100 or", _gagner_or)
	for scene in coffres:
		var nom_coffre := "Poser : %s" % _nom_de_scene(scene)
		_ajouter_bouton(boite_joueur, nom_coffre, _poser_coffre.bind(scene))
	_ajouter_bouton(boite_joueur, "Cérémonie (essai)", _essayer_la_ceremonie)
	_ajouter_bouton(boite_joueur, "Tout réinitialiser", _reinitialiser)
	aide.text = message


func _ajouter_bouton(boite: HFlowContainer, texte: String, action: Callable) -> void:
	var bouton := Button.new()
	bouton.text = texte
	bouton.add_theme_font_size_override("font_size", 16)
	# call_deferred : l'action s'exécute juste après le clic (on peut ainsi recréer les boutons).
	bouton.pressed.connect(func() -> void: action.call_deferred())
	boite.add_child(bouton)


# « res://acteurs/ennemis/elementaire_feu.tscn » -> « Elementaire feu ».
func _nom_de_scene(scene: PackedScene) -> String:
	return scene.resource_path.get_file().get_basename().replace("_", " ").capitalize()


# --- Actions -------------------------------------------------------------------------

func _faire_apparaitre(scene: PackedScene) -> void:
	var ennemi := scene.instantiate() as Node3D
	if en_elite and ennemi is Ennemi and not ennemi is Boss:
		Elite.rendre_elite(ennemi as Ennemi)
	# Salle d'essai : tout boss (mini-boss compris) a sa grande barre de vie en haut (BarreBoss).
	if ennemi is Boss:
		ennemi.add_to_group(BarreBoss.GROUPE)
	get_tree().current_scene.add_child(ennemi)
	var depart := point_apparition.global_position if point_apparition != null else Vector3.ZERO
	ennemi.global_position = depart + Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-1.0, 1.0))
	_construire("%s est apparu. (Ferme le menu pour le combattre.)" % _nom_de_scene(scene))


func _basculer_elite() -> void:
	en_elite = not en_elite
	_construire("Les prochains ennemis seront des élites." if en_elite else "Ennemis normaux.")


# La cérémonie des meilleurs (coop) avec des bilans inventés : toi (MVP) et 2 coéquipiers.
func _essayer_la_ceremonie() -> void:
	var joueur := _joueur()
	var fiche := joueur.modele.resource_path if joueur != null and joueur.modele != null else ""
	var arme := joueur.combat.arme.identifiant if joueur != null and joueur.combat.arme != null else ""
	var bilans: Array[Dictionary] = [
		_bilan_invente("Toi", fiche, arme, [5200, 31, 1, 60]),
		_bilan_invente("Léa", "", "", [3900, 38, 0, 245]),
		_bilan_invente("Tom", "", "", [2600, 22, 3, 0]),
	]
	fermer()
	# Après le « plus de pause » de fermer() (lui aussi en différé) : tout s'arrête derrière.
	get_tree().set_deferred("paused", true)
	Ceremonie.lancer(get_tree().current_scene, bilans)


# chiffres = [dégâts, ennemis vaincus, alliés relevés, soutien] (voir BilanCoop._mon_bilan).
func _bilan_invente(pseudo: String, fiche: String, arme: String, chiffres: Array) -> Dictionary:
	return {
		"pseudo": pseudo, "fiche": fiche, "arme": arme, "degats": chiffres[0],
		"vaincus": chiffres[1], "releves": chiffres[2], "soutien": chiffres[3],
	}


# Supprime les ennemis (pas les mannequins).
func _vider_la_salle() -> void:
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		if noeud is Ennemi:
			noeud.queue_free()
	_construire("Salle vidée.")


# Comme à la fin d'une vraie salle (étape 247) : les ennemis disparaissent, et les améliorations
# du joueur qui agissent en fin de salle se déclenchent (Combativité, joie de Buddy...).
func _finir_la_salle() -> void:
	_vider_la_salle()
	var joueur := _joueur()
	if joueur != null and not joueur.est_mort:
		Amelioration.notifier_salle_terminee(joueur)
	_construire("Salle finie : les effets de fin de salle ont lieu (Combativité, joie de Buddy...).")


func _donner(bonus: Bonus) -> void:
	var joueur := _joueur()
	if joueur == null:
		return
	if not bonus.est_disponible(joueur):
		var texte := "Pas disponible : %s (déjà obtenu, ou il manque ce qu'il demande :"
		_construire(texte % bonus.nom + " un élément, un sort offensif...).")
		return
	joueur.appliquer_bonus(bonus)
	var texte_obtenu := "Obtenu : %s." % bonus.nom
	if bonus is Objet:
		texte_obtenu += " (Essaie-le sur des ennemis : les mannequins ne comptent pas.)"
	_construire(texte_obtenu)


func _soigner() -> void:
	var joueur := _joueur()
	if joueur != null:
		joueur.soigner(joueur.points_de_vie.maximum)
	_construire("Points de vie remis au maximum.")


func _basculer_invincible() -> void:
	var joueur := _joueur()
	if joueur != null:
		joueur.invincible = not joueur.invincible
	_construire("Invincibilité changée.")


# On ferme le menu d'abord (la pause s'arrête à la fin de l'image), PUIS on gagne
# le niveau : l'écran du bonus de niveau remet la pause et s'affiche normalement.
func _gagner_niveau() -> void:
	fermer()
	_monter_d_un_niveau.call_deferred()


func _monter_d_un_niveau() -> void:
	var joueur := _joueur()
	if joueur != null:
		joueur.experience.gagner(joueur.experience.necessaire() - joueur.experience.actuelle)


# Passe le sort au niveau suivant, sans attendre les niveaux 10 et 20 (pour tester).
func _ameliorer_sort() -> void:
	var joueur := _joueur()
	if joueur == null:
		return
	if not joueur.lanceur_sort.peut_ameliorer():
		_construire("Ce sort est déjà à son niveau le plus haut.")
		return
	joueur.lanceur_sort.ameliorer()
	_construire("Sort amélioré : %s." % joueur.lanceur_sort.sort.nom_avec_niveau())


# Pose un coffre près du point d'apparition des ennemis (pour tester son ouverture).
func _poser_coffre(scene: PackedScene) -> void:
	var coffre := scene.instantiate() as Node3D
	get_tree().current_scene.add_child(coffre)
	var depart := point_apparition.global_position if point_apparition != null else Vector3.ZERO
	coffre.global_position = depart + Vector3(randf_range(-2.0, 2.0), 0.0, 2.0)
	_construire("Coffre posé. (Ferme le menu, puis ouvre-le avec E ou B.)")


func _gagner_or() -> void:
	var joueur := _joueur()
	if joueur != null:
		joueur.gagner_or(100)
	_construire("+100 or.")


# Recharge toute la salle d'essai : le joueur repart de zéro.
func _reinitialiser() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
