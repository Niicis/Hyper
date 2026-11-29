# menu_armes.gd
# Le menu du maître d'armes :
# - en haut, les armes du jeu et l'avancement de celle qui est choisie ;
# - au milieu, les 3 emplacements du combo ;
# - en bas, tous les coups de l'arme (débloqués ou encore verrouillés).
# On choisit un emplacement, puis un coup débloqué pour l'y placer. Un coup déjà
# dans le combo change simplement de place (pas de doublon). « Retirer le coup »
# vide l'emplacement choisi (le combo garde toujours au moins un coup).
# Chaque changement est sauvegardé tout de suite.
class_name MenuArmes
extends CanvasLayer

const COULEUR_CHOISIE: Color = Color(1, 0.85, 0.35)
const COULEUR_VERROUILLE: Color = Color(0.55, 0.55, 0.6)
const TEXTE_AIDE: String = "Choisis un emplacement du combo, puis un coup débloqué pour l'y placer."

## La liste des armes à afficher.
@export var catalogue: CatalogueArmes

var arme: Arme = null
# Le combo en cours de modification : 3 cases, chacune une Attaque ou null (vide).
var combo_edite: Array = []
var emplacement_choisi: int = 0

@onready var boite_armes: HBoxContainer = $Centre/Panneau/Boite/Armes
@onready var infos_arme: Label = $Centre/Panneau/Boite/InfosArme
@onready var barre_progression: ProgressBar = $Centre/Panneau/Boite/BarreProgression
@onready var boite_emplacements: HBoxContainer = $Centre/Panneau/Boite/Emplacements
@onready var boite_coups: GridContainer = $Centre/Panneau/Boite/Coups
@onready var aide: Label = $Centre/Panneau/Boite/Aide
@onready var bouton_retirer: Button = $Centre/Panneau/Boite/Actions/BoutonRetirer
@onready var bouton_fermer: Button = $Centre/Panneau/Boite/Actions/BoutonFermer


func _ready() -> void:
	visible = false
	bouton_retirer.pressed.connect(_retirer_coup)
	bouton_fermer.pressed.connect(fermer)


func est_ouvert() -> bool:
	return visible


func ouvrir() -> void:
	if catalogue == null or catalogue.armes.is_empty():
		return
	# Pause : le hub s'arrête, sauf ce menu (réglé sur « Process > Mode : Always »).
	get_tree().paused = true
	visible = true
	_choisir_arme(catalogue.armes[0])


func fermer() -> void:
	visible = false
	# À la fin de l'image : la touche utilisée pour fermer ne déclenche rien d'autre.
	get_tree().set_deferred("paused", false)


# Échap (ou B sur la manette) ferme aussi le menu.
func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		fermer()
		get_viewport().set_input_as_handled()


func _choisir_arme(nouvelle_arme: Arme) -> void:
	arme = nouvelle_arme
	combo_edite = []
	for attaque in Progression.combo_choisi(arme):
		combo_edite.append(attaque)
	while combo_edite.size() < Arme.TAILLE_COMBO_MAX:
		combo_edite.append(null)
	emplacement_choisi = 0
	_rafraichir.call_deferred(TEXTE_AIDE)


func _choisir_emplacement(index: int) -> void:
	emplacement_choisi = index
	_rafraichir.call_deferred(TEXTE_AIDE)


# Place un coup dans l'emplacement choisi. S'il est déjà ailleurs dans le combo,
# les deux emplacements échangent leur contenu.
func _placer_coup(attaque: Attaque) -> void:
	var ancien_index := combo_edite.find(attaque)
	if ancien_index >= 0 and ancien_index != emplacement_choisi:
		combo_edite[ancien_index] = combo_edite[emplacement_choisi]
	combo_edite[emplacement_choisi] = attaque
	_enregistrer("%s est placé dans l'emplacement %d." % [attaque.nom, emplacement_choisi + 1])


func _retirer_coup() -> void:
	if combo_edite[emplacement_choisi] == null:
		_rafraichir.call_deferred("Cet emplacement est déjà vide.")
		return
	if _nombre_de_coups() <= 1:
		_rafraichir.call_deferred("Le combo doit garder au moins un coup.")
		return
	combo_edite[emplacement_choisi] = null
	_enregistrer("Emplacement %d vidé." % (emplacement_choisi + 1))


func _nombre_de_coups() -> int:
	var nombre := 0
	for attaque in combo_edite:
		if attaque != null:
			nombre += 1
	return nombre


# Sauvegarde le combo et le donne tout de suite au joueur du hub (pour l'essayer).
func _enregistrer(message: String) -> void:
	var combo: Array[Attaque] = []
	for attaque in combo_edite:
		if attaque != null:
			combo.append(attaque)
	Progression.definir_combo(arme, combo)
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if joueur != null and joueur.combat.arme_originale == arme:
		joueur.combat.charger_arme()
	_rafraichir.call_deferred(message)


# --- Affichage ----------------------------------------------------------------------

# Reconstruit tout le menu (armes, avancement, emplacements, coups).
# Elle est appelée avec call_deferred : on ne supprime pas un bouton au moment
# même où il signale qu'on vient de cliquer dessus.
func _rafraichir(message: String) -> void:
	_vider(boite_armes)
	for une_arme in catalogue.armes:
		var bouton := _creer_bouton(une_arme.nom, une_arme == arme)
		bouton.pressed.connect(_choisir_arme.bind(une_arme))
		boite_armes.add_child(bouton)

	# Avancement de l'arme.
	var utilisations := Progression.utilisations(arme)
	var prochain := Progression.prochain_coup(arme)
	var texte := "%s · Niveau %d · %d utilisations" % [
		arme.nom, Progression.niveau(arme), utilisations
	]
	if prochain != null:
		texte += "\nProchain coup : %s, à %d utilisations" % [
			prochain.attaque.nom, prochain.utilisations_requises
		]
		barre_progression.max_value = prochain.utilisations_requises
		barre_progression.value = utilisations
	else:
		texte += "\nTous les coups sont débloqués !"
		barre_progression.max_value = 1
		barre_progression.value = 1
	infos_arme.text = texte

	# Les 3 emplacements du combo.
	var bouton_choisi: Button = null
	_vider(boite_emplacements)
	for index in combo_edite.size():
		var attaque: Attaque = combo_edite[index]
		var nom := attaque.nom if attaque != null else "(vide)"
		var bouton := _creer_bouton("%d · %s" % [index + 1, nom], index == emplacement_choisi)
		bouton.custom_minimum_size = Vector2(200, 48)
		bouton.pressed.connect(_choisir_emplacement.bind(index))
		boite_emplacements.add_child(bouton)
		if index == emplacement_choisi:
			bouton_choisi = bouton

	# Tous les coups de l'arme (sur 2 colonnes, 2 lignes de texte par coup).
	_vider(boite_coups)
	for coup in arme.coups:
		var bouton := Button.new()
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.custom_minimum_size = Vector2(350, 56)
		bouton.add_theme_font_size_override("font_size", 16)
		if Progression.est_debloque(arme, coup):
			bouton.text = "%s\n%s" % [coup.attaque.nom, _decrire(coup.attaque)]
			if coup.attaque in combo_edite:
				bouton.text = "%s  (dans le combo)\n%s" % [coup.attaque.nom, _decrire(coup.attaque)]
				bouton.add_theme_color_override("font_color", COULEUR_CHOISIE)
			bouton.pressed.connect(_placer_coup.bind(coup.attaque))
		else:
			bouton.text = "Verrouillé : %s\nDébloqué à %d utilisations" % [
				coup.attaque.nom, coup.utilisations_requises
			]
			bouton.add_theme_color_override("font_disabled_color", COULEUR_VERROUILLE)
			bouton.disabled = true
		boite_coups.add_child(bouton)

	aide.text = message
	# Le focus revient sur l'emplacement choisi : on peut tout faire au clavier ou à la manette.
	if bouton_choisi != null:
		bouton_choisi.grab_focus.call_deferred()


# Ex. « 12 dégâts · portée 2,6 m · arc 35° ».
func _decrire(attaque: Attaque) -> String:
	var portee := ("%.1f" % attaque.portee).replace(".", ",")
	var degats := roundi(attaque.degats)
	return "%d dégâts · portée %s m · arc %d°" % [degats, portee, roundi(attaque.angle)]


func _creer_bouton(texte: String, choisi: bool) -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.add_theme_font_size_override("font_size", 18)
	if choisi:
		bouton.add_theme_color_override("font_color", COULEUR_CHOISIE)
		bouton.add_theme_color_override("font_focus_color", COULEUR_CHOISIE)
		bouton.add_theme_color_override("font_hover_color", COULEUR_CHOISIE)
	return bouton


func _vider(boite: Container) -> void:
	for enfant in boite.get_children():
		boite.remove_child(enfant)
		enfant.queue_free()
