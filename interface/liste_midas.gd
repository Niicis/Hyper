# liste_midas.gd
# La liste du trésor de Midas (étape 263) : TOUS les objets qu'on peut prendre, en cartes
# rangées par élément (Feu, Eau, Vent, Foudre, Neutre), chaque groupe sous un titre de la
# couleur de son élément. En haut, une pastille par élément pour n'en montrer qu'un.
# On touche une carte pour la choisir (cadre lumineux), puis « Prendre » (ou on touche la
# même carte une 2e fois). « Plus tard » (ou Échap) referme la liste sans rien prendre.
# Construite tout en code, comme le panneau de la coop.
# montrer(titre, sous_titre, offres, rappel) : « rappel » reçoit l'objet pris, ou null.
# Le Voyageur D.D a la même présentation (ListeVoyageur, étape 272) : il remplace les fonctions
# _avant_dans_la_liste, _texte_du_sous_titre, _famille_de, _creer_carte, _quand_carte_touchee...
class_name ListeMidas
extends CanvasLayer

# Largeur du panneau, au plus ; marges autour du panneau ; place prise à l'intérieur du
# panneau (marges du cadre + barre de défilement) ; largeur à partir de laquelle on range
# les cartes sur 2 colonnes.
const LARGEUR_MAX: float = 800.0
const MARGE_ECRAN: float = 12.0
const MARGE_HAUT: float = 20.0
const PLACE_INTERIEURE: float = 66.0
const LARGEUR_DEUX_COLONNES: float = 640.0
# Écart entre les cartes ; les cartes arrivent l'une après l'autre, les RANG_MAX_ANIME
# premières seulement (sinon ce serait trop long).
const ECART: int = 10
const RANG_MAX_ANIME: int = 10
const ECART_APPARITION: float = 0.04
# La pastille qui montre tout, et le groupe des trésors qui ne sont pas des objets.
const TOUS: String = "Tous"
const AUTRES: String = "Autres"

# La fonction à appeler quand on a choisi (avec l'objet pris, ou null pour « Plus tard »).
var rappel: Callable = Callable()
# Les trésors proposés, rangés par élément puis par nom.
var offres: Array[Bonus] = []
# La pastille enfoncée (TOUS ou le nom d'un élément) ; la carte et le trésor choisis.
var famille_choisie: String = TOUS
var carte_choisie: CarteChoix = null
var bonus_choisi: Bonus = null
# Vrai si c'est cette liste qui a mis le jeu en pause (pas en coop, salle finie).
var a_mis_en_pause: bool = false
# Un « ButtonGroup » : une seule pastille enfoncée à la fois.
var groupe_pastilles := ButtonGroup.new()

var _panneau := PanelContainer.new()
var _titre := Label.new()
var _sous_titre := Label.new()
var _pastilles := HFlowContainer.new()
var _defilement := ScrollContainer.new()
var _liste := VBoxContainer.new()
var _bouton_prendre := Button.new()
var _bouton_plus_tard := Button.new()


func _init() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var fond := ColorRect.new()
	fond.color = Color(0, 0, 0, 0.6)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	# Le panneau : centré, de toute la hauteur de l'écran (placé par _placer_le_panneau).
	_panneau.anchor_left = 0.5
	_panneau.anchor_right = 0.5
	_panneau.anchor_bottom = 1.0
	add_child(_panneau)
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", ECART)
	_panneau.add_child(boite)
	_titre.theme_type_variation = &"Titre"
	_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	boite.add_child(_titre)
	_sous_titre.theme_type_variation = &"Explication"
	_sous_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sous_titre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	boite.add_child(_sous_titre)
	_pastilles.alignment = FlowContainer.ALIGNMENT_CENTER
	_pastilles.add_theme_constant_override("h_separation", 6)
	_pastilles.add_theme_constant_override("v_separation", 6)
	boite.add_child(_pastilles)
	# La liste défile (au doigt aussi) ; le focus (clavier, manette) la fait défiler.
	_defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_defilement.follow_focus = true
	boite.add_child(_defilement)
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("separation", ECART)
	_defilement.add_child(_liste)
	var boutons := HBoxContainer.new()
	boutons.alignment = BoxContainer.ALIGNMENT_CENTER
	boutons.add_theme_constant_override("separation", ECART)
	boite.add_child(boutons)
	_bouton_plus_tard.text = "Plus tard"
	_bouton_plus_tard.custom_minimum_size.y = 48
	_bouton_plus_tard.pressed.connect(_fermer.bind(null))
	boutons.add_child(_bouton_plus_tard)
	_bouton_prendre.theme_type_variation = &"BoutonPrincipal"
	_bouton_prendre.custom_minimum_size.y = 48
	_bouton_prendre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bouton_prendre.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_bouton_prendre.pressed.connect(_prendre)
	boutons.add_child(_bouton_prendre)


func montrer(
	texte_titre: String, texte_sous_titre: String, liste: Array[Bonus], quand_choisi: Callable
) -> void:
	rappel = quand_choisi
	offres = liste.duplicate()
	offres.sort_custom(_avant_dans_la_liste)
	bonus_choisi = null
	if not famille_choisie in _familles():
		famille_choisie = TOUS
	_titre.text = texte_titre
	_sous_titre.text = _texte_du_sous_titre(texte_sous_titre)
	_placer_le_panneau()
	_remplir_pastilles()
	_remplir_liste()
	_mettre_a_jour_bouton()
	a_mis_en_pause = not Reseau.choix_sans_pause()
	if a_mis_en_pause:
		get_tree().paused = true
	visible = true
	_defilement.scroll_vertical = 0
	_donner_le_focus()


# L'ordre de la liste : par élément, puis par nom.
func _avant_dans_la_liste(a: Bonus, b: Bonus) -> bool:
	return Objet.avant(a, b)


func _texte_du_sous_titre(texte_sous_titre: String) -> String:
	return "%s (%d au choix)" % [texte_sous_titre, offres.size()]


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_fermer(null)


# Le panneau : centré, aussi large que possible (sans dépasser LARGEUR_MAX).
func _placer_le_panneau() -> void:
	var largeur := _largeur_panneau()
	_panneau.offset_left = -largeur / 2.0
	_panneau.offset_right = largeur / 2.0
	_panneau.offset_top = MARGE_HAUT
	_panneau.offset_bottom = -MARGE_ECRAN


func _largeur_panneau() -> float:
	return minf(LARGEUR_MAX, Ecran.largeur() - MARGE_ECRAN * 2.0)


# Les éléments présents parmi les trésors, dans l'ordre (Feu, Eau, Vent, Foudre, Neutre).
func _familles() -> Array[String]:
	var familles: Array[String] = [TOUS]
	for bonus in offres:
		var famille := _famille_de(bonus)
		if not famille in familles:
			familles.append(famille)
	return familles


func _famille_de(bonus: Bonus) -> String:
	return (bonus as Objet).nom_famille() if bonus is Objet else AUTRES


func _tresors_de(famille: String) -> Array[Bonus]:
	if famille == TOUS:
		return offres
	# filter() rend une liste sans type : assign() la recopie dans une liste de Bonus.
	var trouves: Array[Bonus] = []
	trouves.assign(offres.filter(func(bonus: Bonus) -> bool: return _famille_de(bonus) == famille))
	return trouves


# « 🔥 Feu » (avec l'emoji de l'élément), et sa couleur (crème pour le Neutre).
func _titre_de(famille: String) -> String:
	var trouves := _tresors_de(famille)
	if famille == TOUS or trouves.is_empty() or not trouves[0] is Objet:
		return famille
	return (trouves[0] as Objet).titre_famille()


func _couleur_de(famille: String) -> Color:
	var trouves := _tresors_de(famille)
	if famille == TOUS or trouves.is_empty():
		return Color.WHITE
	var objet := trouves[0] as Objet
	if objet == null:
		return trouves[0].couleur
	return objet.famille.couleur if objet.famille != null else Bonus.COULEUR_NEUTRE


# Une pastille par élément : « Tous 23 », « 🔥 Feu 5 »...
func _remplir_pastilles() -> void:
	for ancienne in _pastilles.get_children():
		_pastilles.remove_child(ancienne)
		ancienne.queue_free()
	for famille in _familles():
		var pastille := Button.new()
		pastille.theme_type_variation = &"SousOnglet"
		pastille.toggle_mode = true
		pastille.button_group = groupe_pastilles
		pastille.text = "%s %d" % [_titre_de(famille), _tresors_de(famille).size()]
		pastille.button_pressed = famille == famille_choisie
		pastille.pressed.connect(_choisir_famille.bind(famille))
		_pastilles.add_child(pastille)


func _choisir_famille(famille: String) -> void:
	if famille == famille_choisie:
		return
	famille_choisie = famille
	_remplir_liste()
	_defilement.scroll_vertical = 0


# Les cartes : sous un titre par élément (pastille « Tous »), sinon celles d'un seul élément.
# Sur un grand écran, 2 cartes par ligne.
func _remplir_liste() -> void:
	for ancien in _liste.get_children():
		_liste.remove_child(ancien)
		ancien.queue_free()
	carte_choisie = null
	var colonnes := 2 if _largeur_panneau() >= LARGEUR_DEUX_COLONNES else 1
	var place := _largeur_panneau() - PLACE_INTERIEURE - ECART * (colonnes - 1)
	var largeur_carte := floorf(place / colonnes)
	var rang := 0
	for famille in _familles():
		if famille == TOUS or (famille_choisie != TOUS and famille != famille_choisie):
			continue
		var trouves := _tresors_de(famille)
		if famille_choisie == TOUS:
			_liste.add_child(_titre_famille(famille, trouves.size()))
		var grille := GridContainer.new()
		grille.columns = colonnes
		grille.add_theme_constant_override("h_separation", ECART)
		grille.add_theme_constant_override("v_separation", ECART)
		_liste.add_child(grille)
		for bonus in trouves:
			var carte := _creer_carte(bonus, largeur_carte)
			grille.add_child(carte)
			carte.animer_apparition(mini(rang, RANG_MAX_ANIME), ECART_APPARITION)
			rang += 1


# Le titre d'un groupe : « 🔥 Feu · 5 », de la couleur de l'élément, avec un trait dessous.
func _titre_famille(famille: String, nombre: int) -> Control:
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 2)
	var titre := Label.new()
	titre.theme_type_variation = &"Section"
	titre.text = "%s · %d" % [_titre_de(famille), nombre]
	var couleur := _couleur_de(famille)
	titre.add_theme_color_override("font_color", couleur.lerp(Color.WHITE, 0.15))
	boite.add_child(titre)
	var souligne := ColorRect.new()
	souligne.custom_minimum_size.y = 2
	souligne.color = Color(couleur, 0.55)
	boite.add_child(souligne)
	return boite


func _creer_carte(bonus: Bonus, largeur: float) -> CarteChoix:
	var carte := CarteChoix.new()
	carte.custom_minimum_size.x = largeur
	carte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carte.remplir(
		bonus.categorie().to_upper(), bonus.icone_affichee(), bonus.nom, bonus.description,
		bonus.couleur
	)
	carte.rendre_compacte()
	if bonus == bonus_choisi:
		carte.choisie = true
		carte_choisie = carte
	carte.pressed.connect(_quand_carte_touchee.bind(carte, bonus))
	return carte


# 1re fois : la carte est choisie (cadre lumineux) ; 2e fois de suite : on la prend.
func _quand_carte_touchee(carte: CarteChoix, bonus: Bonus) -> void:
	if bonus == bonus_choisi:
		_prendre()
		return
	if carte_choisie != null and is_instance_valid(carte_choisie):
		carte_choisie.choisie = false
	carte_choisie = carte
	bonus_choisi = bonus
	carte.choisie = true
	carte.celebrer()
	_mettre_a_jour_bouton()


func _mettre_a_jour_bouton() -> void:
	_bouton_prendre.disabled = bonus_choisi == null
	if bonus_choisi == null:
		_bouton_prendre.text = "Touche un objet"
	else:
		_bouton_prendre.text = "Prendre %s" % bonus_choisi.nom_avec_icone()


func _prendre() -> void:
	if bonus_choisi != null:
		_fermer(bonus_choisi)


# La liste se ferme, puis on prévient qui l'a ouverte. Le jeu reprend à la fin de l'image
# (pour que l'appui sur le bouton ne déclenche rien d'autre), si c'est nous qui l'avions arrêté.
func _fermer(pris: Bonus) -> void:
	if not visible:
		return
	visible = false
	var a_appeler := rappel
	rappel = Callable()
	if a_appeler.is_valid():
		a_appeler.call(pris)
	if a_mis_en_pause and not visible:
		a_mis_en_pause = false
		get_tree().set_deferred("paused", false)


# Le focus (clavier, manette) : sur la 1re carte (sinon sur « Plus tard »).
func _donner_le_focus() -> void:
	var cible: Control = _bouton_plus_tard
	for groupe in _liste.get_children():
		if groupe is GridContainer and groupe.get_child_count() > 0:
			cible = groupe.get_child(0) as Control
			break
	cible.grab_focus.call_deferred(Ecran.tactile)
