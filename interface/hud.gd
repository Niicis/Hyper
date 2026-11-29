# hud.gd
# L'interface affichée par-dessus le jeu (« HUD ») :
# - en haut à gauche : la barre de vie, la jauge d'expérience et les éléments de l'arme ;
# - en bas à gauche : l'aide des commandes ;
# - l'écran de montée de niveau : choisir 1 bonus parmi 3 ;
# - l'écran « Tu es mort » et l'écran « Victoire ! », avec le bouton de retour au hub.
class_name Hud
extends CanvasLayer

# Temps (s) entre la mort et l'apparition de l'écran (pour voir le personnage tomber).
const DELAI_ECRAN_MORT: float = 1.2
# Nombre de bonus proposés à chaque niveau.
const NOMBRE_DE_CHOIX: int = 3
# Le nom affiché pour chaque partie du set d'attaques.
const NOMS_PARTIES: Dictionary = {
	Arme.Partie.COMBO: "Combo",
	Arme.Partie.CHARGEE: "Attaque chargée",
	Arme.Partie.SPECIALE: "Attaque spéciale",
}

## La liste des bonus qui peuvent être proposés.
@export var catalogue: CatalogueBonus

var joueur: Joueur = null
# Niveaux gagnés dont le bonus n'a pas encore été choisi.
var niveaux_en_attente: int = 0
var choix_en_cours: bool = false

@onready var barre_vie: ProgressBar = $BarreVie
@onready var texte_vie: Label = $BarreVie/TexteVie
@onready var barre_experience: ProgressBar = $BarreExperience
@onready var texte_niveau: Label = $BarreExperience/TexteNiveau
@onready var texte_arme: Label = $TexteArme
@onready var ecran_niveau: Control = $EcranNiveau
@onready var titre_niveau: Label = $EcranNiveau/Centre/Boite/Titre
@onready var cartes: HBoxContainer = $EcranNiveau/Centre/Boite/Cartes
@onready var ecran_mort: Control = $EcranMort
@onready var bouton_hub: Button = $EcranMort/Centre/Boite/BoutonHub
@onready var ecran_victoire: Control = $EcranVictoire
@onready var bouton_hub_victoire: Button = $EcranVictoire/Centre/Boite/BoutonHub


func _ready() -> void:
	ecran_mort.visible = false
	ecran_niveau.visible = false
	ecran_victoire.visible = false
	bouton_hub.pressed.connect(_quand_bouton_hub_appuye)
	bouton_hub_victoire.pressed.connect(_quand_bouton_hub_appuye)
	# call_deferred : on attend que toute la scène soit prête (le joueur compris)
	# avant d'aller chercher ses composants.
	_brancher_joueur.call_deferred()


func _brancher_joueur() -> void:
	joueur = get_tree().get_first_node_in_group(&"joueur") as Joueur
	if joueur == null:
		push_warning("HUD : aucun joueur trouvé dans la scène.")
		return
	# On écoute les signaux des composants du joueur.
	var points_de_vie := joueur.points_de_vie
	points_de_vie.points_changes.connect(_afficher_vie)
	points_de_vie.mort.connect(_quand_joueur_meurt)
	_afficher_vie(points_de_vie.actuels, points_de_vie.maximum)
	var experience := joueur.experience
	experience.experience_changee.connect(_afficher_experience)
	experience.niveau_gagne.connect(_quand_niveau_gagne)
	_afficher_experience(experience.actuelle, experience.necessaire(), experience.niveau)
	_afficher_arme()


func _afficher_vie(actuels: float, maximum: float) -> void:
	barre_vie.max_value = maximum
	barre_vie.value = actuels
	# « %d / %d » : les deux %d sont remplacés par les deux nombres du tableau.
	texte_vie.text = "%d / %d" % [roundi(actuels), roundi(maximum)]


func _afficher_experience(actuelle: float, necessaire: float, niveau: int) -> void:
	barre_experience.max_value = necessaire
	barre_experience.value = actuelle
	texte_niveau.text = "Niveau %d   %d / %d" % [niveau, roundi(actuelle), roundi(necessaire)]


# Liste les éléments portés par chaque partie de l'arme.
func _afficher_arme() -> void:
	var lignes := PackedStringArray()
	for partie in Arme.Partie.values():
		var noms := PackedStringArray()
		for element in joueur.combat.arme.elements_de_la_partie(partie):
			noms.append(element.nom)
		if not noms.is_empty():
			lignes.append("%s : %s" % [NOMS_PARTIES[partie], ", ".join(noms)])
	texte_arme.text = "\n".join(lignes)


# --- Montée de niveau -------------------------------------------------------

func _quand_niveau_gagne(_niveau: int) -> void:
	if joueur.est_mort:
		return
	niveaux_en_attente += 1
	if not choix_en_cours:
		_proposer_bonus()


func _proposer_bonus() -> void:
	niveaux_en_attente -= 1
	var offres: Array[Bonus] = []
	if catalogue != null:
		offres = catalogue.tirer(NOMBRE_DE_CHOIX, joueur.bonus_obtenus)
	if offres.is_empty():
		# Plus aucun bonus disponible : on ne bloque pas le jeu.
		return
	choix_en_cours = true
	# Pause : tout s'arrête, sauf ce HUD (réglé sur « Process > Mode : Always »).
	get_tree().paused = true
	titre_niveau.text = "Niveau %d !" % joueur.experience.niveau
	# On enlève les cartes de la fois précédente, puis on crée les nouvelles.
	for ancienne in cartes.get_children():
		ancienne.queue_free()
	var premiere_carte: Button = null
	for bonus in offres:
		var carte := _creer_carte(bonus)
		cartes.add_child(carte)
		# bind() : quand on clique, _choisir_bonus recevra ce bonus-là.
		carte.pressed.connect(_choisir_bonus.bind(bonus))
		if premiere_carte == null:
			premiere_carte = carte
	ecran_niveau.visible = true
	# La première carte reçoit le « focus » : on peut choisir au clavier ou à la manette.
	premiere_carte.grab_focus.call_deferred()


# Fabrique un bouton « carte » pour un bonus : son nom, sa description, sa couleur.
func _creer_carte(bonus: Bonus) -> Button:
	var carte := Button.new()
	carte.custom_minimum_size = Vector2(280, 170)
	carte.text = "%s\n\n%s" % [bonus.nom, bonus.description]
	carte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	carte.add_theme_font_size_override("font_size", 18)
	carte.add_theme_color_override("font_color", bonus.couleur)
	carte.add_theme_color_override("font_hover_color", Color.WHITE)
	carte.add_theme_color_override("font_focus_color", Color.WHITE)
	# Un cadre de la couleur du bonus (une « StyleBox »).
	var cadre := StyleBoxFlat.new()
	cadre.bg_color = Color(0.1, 0.1, 0.13, 0.95)
	cadre.border_color = bonus.couleur
	cadre.set_border_width_all(3)
	cadre.set_corner_radius_all(10)
	cadre.set_content_margin_all(14)
	carte.add_theme_stylebox_override("normal", cadre)
	# Survolée ou sélectionnée : le même cadre, un peu plus clair.
	var cadre_actif := cadre.duplicate() as StyleBoxFlat
	cadre_actif.bg_color = Color(0.2, 0.2, 0.26, 0.98)
	carte.add_theme_stylebox_override("hover", cadre_actif)
	carte.add_theme_stylebox_override("focus", cadre_actif)
	carte.add_theme_stylebox_override("pressed", cadre_actif)
	return carte


func _choisir_bonus(bonus: Bonus) -> void:
	joueur.appliquer_bonus(bonus)
	_afficher_arme()
	ecran_niveau.visible = false
	choix_en_cours = false
	# D'autres niveaux en attente ? On propose le bonus suivant ; sinon le jeu reprend.
	while niveaux_en_attente > 0 and not choix_en_cours:
		_proposer_bonus()
	if not choix_en_cours:
		# set_deferred : la pause s'arrête à la fin de l'image en cours. Ainsi, le
		# bouton utilisé pour choisir (Espace, A...) ne déclenche pas aussi une roulade.
		get_tree().set_deferred("paused", false)


# --- Mort ---------------------------------------------------------------------

func _quand_joueur_meurt() -> void:
	ecran_niveau.visible = false
	choix_en_cours = false
	niveaux_en_attente = 0
	# « await » : on attend que le minuteur se termine avant de continuer.
	await get_tree().create_timer(DELAI_ECRAN_MORT).timeout
	get_tree().paused = true
	ecran_mort.visible = true
	# Le bouton reçoit le « focus » : on peut le valider avec Entrée ou la manette.
	bouton_hub.grab_focus()


# --- Victoire ------------------------------------------------------------------

# Appelée par la partie quand le mini-boss est vaincu.
func afficher_victoire() -> void:
	# Un bonus est peut-être en train d'être choisi : on laisse d'abord finir ce choix.
	while choix_en_cours:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	get_tree().paused = true
	ecran_victoire.visible = true
	bouton_hub_victoire.grab_focus()


func _quand_bouton_hub_appuye() -> void:
	Jeu.aller_au_hub()
