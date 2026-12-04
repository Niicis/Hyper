class_name CarteChoix
extends PanelContainer
## Une carte de l'écran de choix (montée de niveau, trésor, boutique) : la catégorie,
## un médaillon rond avec l'emoji, le nom, la description et des lignes en plus.
## Aussi utilisée en liste : Collectionneuse, maître d'armes (coups, sorts), menu Pause
## (« choisissable » faux : une fiche à lire ; « rendre_compacte() » : plus petite).
## Elle apparaît en fondu en grossissant, grossit un peu quand on la survole (ou
## qu'elle a le focus, au clavier ou à la manette), et un reflet de lumière la traverse.
## Elle envoie « pressed » quand on la choisit (clic, toucher, Espace ou A).
## Son apparence vient du thème Grimoire : variations Carte, CarteActive, CarteEteinte
## (le cadre), CarteCategorie, CarteNom, CarteTexte et CartePrix (les textes).

## Envoyé quand on choisit la carte (jamais quand elle est éteinte).
signal pressed

## Taille du médaillon rond de l'emoji (en pixels), et dans une carte compacte.
const TAILLE_MEDAILLON: float = 54.0
const TAILLE_MEDAILLON_COMPACTE: float = 40.0
## Hauteur du bandeau de couleur, en haut de la carte.
const HAUTEUR_BANDEAU: float = 6.0
## Arrondi des coins du cadre (le même que dans le thème).
const ARRONDI: int = 6
## Au-delà de ce déplacement (en pixels) entre l'appui et le relâchement,
## c'est un glissement (pour faire défiler la liste), pas un choix.
const DEPLACEMENT_MAX: float = 16.0
## Grossissement de la carte survolée ou sélectionnée, et au plus fort d'une « fête ».
const ECHELLE_ACTIVE: float = 1.035
const ECHELLE_FETE: float = 1.08
## Taille de départ de la carte quand elle apparaît.
const ECHELLE_DEPART: float = 0.86
## Durées des animations (en secondes, en temps réel : voir set_ignore_time_scale).
const DUREE_APPARITION: float = 0.34
const ECART_APPARITION: float = 0.09
const DUREE_SURVOL: float = 0.12
const DUREE_REFLET: float = 0.6
## Le reflet de lumière : sa largeur (en pixels) et sa couleur (très transparente).
const LARGEUR_REFLET: float = 70.0
const COULEUR_REFLET: Color = Color(1.0, 0.95, 0.8, 0.09)
## Le fin filet doré à l'intérieur du cadre.
const COULEUR_FILET: Color = Color(0.72, 0.57, 0.25, 0.35)
## Teinte d'une carte éteinte (déjà achetée, pas assez d'or).
const TEINTE_ETEINTE: Color = Color(0.62, 0.6, 0.66)

## Vrai : la carte ne peut pas être choisie (elle est grisée).
var disabled: bool = false:
	set(valeur):
		disabled = valeur
		_mettre_a_jour_apparence()
## Faux : la carte n'est qu'une fiche à lire (pas grisée, mais ni survol, ni focus, ni choix).
var choisissable: bool = true:
	set(valeur):
		choisissable = valeur
		focus_mode = Control.FOCUS_ALL if valeur else Control.FOCUS_NONE
		_mettre_a_jour_apparence()
## Vrai : la carte est « la choisie » (arme équipée, sort de départ...) : cadre lumineux.
var choisie: bool = false:
	set(valeur):
		choisie = valeur
		_mettre_a_jour_apparence()
## Couleur principale de la carte (élément, sort...) et 2e couleur (élément combiné).
var couleur: Color = Color.WHITE
var couleur_bis: Color = Color(0, 0, 0, 0)

var _boite: VBoxContainer = VBoxContainer.new()
var _categorie: Label = Label.new()
var _medaillon: PanelContainer = PanelContainer.new()
var _icone: Label = Label.new()
var _nom: Label = Label.new()
var _texte: Label = Label.new()
var _lignes: VBoxContainer = VBoxContainer.new()
## Un appui (clic ou toucher) a commencé sur la carte, et où.
var _appui: bool = false
var _position_appui: Vector2 = Vector2.ZERO
var _survolee: bool = false
var _active: bool = false
var _anim_echelle: Tween
var _anim_reflet: Tween
## Avancement du reflet qui traverse la carte (0 → 1) ; -1 = pas de reflet.
var _reflet: float = -1.0
## Le cadre lumineux (survol, focus), avec une lueur de la couleur de la carte.
var _style_actif: StyleBoxFlat
## Les morceaux du bandeau de couleur (un seul, ou deux pour un élément combiné).
var _bandeaux: Array[StyleBoxFlat] = []
var _filet: StyleBoxFlat = StyleBoxFlat.new()


func _init() -> void:
	theme_type_variation = &"Carte"
	focus_mode = Control.FOCUS_ALL
	# « Pass » : la carte reçoit la souris, puis la laisse au ScrollContainer parent
	# (on peut faire défiler la liste en glissant le doigt sur une carte).
	mouse_filter = Control.MOUSE_FILTER_PASS
	_boite.add_theme_constant_override("separation", 6)
	add_child(_boite)
	_categorie.theme_type_variation = &"CarteCategorie"
	_categorie.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boite.add_child(_categorie)
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 12)
	_boite.add_child(ligne)
	_medaillon.custom_minimum_size = Vector2(TAILLE_MEDAILLON, TAILLE_MEDAILLON)
	_medaillon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ligne.add_child(_medaillon)
	_icone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_icone.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_icone.add_theme_font_size_override("font_size", 28)
	_medaillon.add_child(_icone)
	_nom.theme_type_variation = &"CarteNom"
	_nom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nom.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ligne.add_child(_nom)
	_texte.theme_type_variation = &"CarteTexte"
	_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boite.add_child(_texte)
	_lignes.add_theme_constant_override("separation", 2)
	_boite.add_child(_lignes)
	# Seule la carte reçoit la souris : ce qu'elle contient la laisse passer.
	for controle: Control in [_boite, ligne, _medaillon, _lignes]:
		controle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_filet.draw_center = false
	_filet.border_color = COULEUR_FILET
	_filet.set_border_width_all(1)
	_filet.set_corner_radius_all(ARRONDI - 2)


## Écrit le contenu de la carte. « icone » : un emoji (vide = pas de médaillon).
## « couleur_bis » (facultative) : la 2e couleur d'un élément combiné.
func remplir(
	categorie: String, icone: String, nom: String, texte: String,
	couleur_carte: Color, couleur_carte_bis: Color = Color(0, 0, 0, 0)
) -> void:
	couleur = couleur_carte
	couleur_bis = couleur_carte_bis
	_categorie.text = categorie
	# La catégorie prend la couleur de la carte, éclaircie pour bien se lire sur le fond sombre.
	_categorie.add_theme_color_override("font_color", couleur.lerp(Color.WHITE, 0.2))
	_nom.text = nom
	_texte.text = texte
	_texte.visible = not texte.is_empty()
	_icone.text = icone
	_medaillon.visible = not icone.is_empty()
	_categorie.visible = not categorie.is_empty()
	_habiller_medaillon()
	_preparer_bandeaux()
	_style_actif = null
	_mettre_a_jour_apparence()


## Ajoute une ligne sous la description (prérequis, prix...), avec une variation du thème.
func ajouter_ligne(texte: String, variation: StringName = &"Explication") -> void:
	var etiquette := Label.new()
	etiquette.theme_type_variation = variation
	etiquette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiquette.text = texte
	_lignes.add_child(etiquette)


## Ajoute une barre d'avancement (ex. un exploit : 37 sur 100), avec son texte à droite.
func ajouter_barre(valeur: float, maximum: float, texte: String) -> void:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)
	ligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var barre := ProgressBar.new()
	barre.max_value = maximum
	barre.value = valeur
	barre.show_percentage = false
	barre.custom_minimum_size.y = 10
	barre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ligne.add_child(barre)
	var etiquette := Label.new()
	etiquette.theme_type_variation = &"Explication"
	etiquette.text = texte
	ligne.add_child(etiquette)
	_lignes.add_child(ligne)


## Une carte plus petite, pour les longues listes (menu Pause, coups du maître d'armes).
func rendre_compacte() -> void:
	_medaillon.custom_minimum_size = Vector2.ONE * TAILLE_MEDAILLON_COMPACTE
	_icone.add_theme_font_size_override("font_size", 21)
	_nom.add_theme_font_size_override("font_size", 18)
	_texte.add_theme_font_size_override("font_size", 15)
	_boite.add_theme_constant_override("separation", 3)


## Fait apparaître la carte : fondu et léger grossissement, puis un reflet de lumière.
## « rang » : sa place dans la liste (0 = la première) ; chaque carte arrive « ecart »
## secondes après la précédente.
func animer_apparition(rang: int, ecart: float = ECART_APPARITION) -> void:
	var attente := ecart * rang
	modulate.a = 0.0
	var fondu := create_tween().set_ignore_time_scale(true)
	fondu.tween_property(self, "modulate:a", 1.0, DUREE_APPARITION * 0.6) \
		.from(0.0).set_delay(attente)
	_animer_echelle(_echelle_de_repos(), DUREE_APPARITION, attente, true)
	_lancer_reflet(attente + DUREE_APPARITION * 0.5)


## Une petite fête (ex. on vient de débloquer cette chose) : la carte gonfle, puis un reflet.
func celebrer() -> void:
	if _anim_echelle != null:
		_anim_echelle.kill()
	_anim_echelle = create_tween().set_ignore_time_scale(true)
	_anim_echelle.tween_property(self, "scale", Vector2.ONE * ECHELLE_FETE, 0.14) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_anim_echelle.tween_property(self, "scale", Vector2.ONE * _echelle_de_repos(), 0.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_lancer_reflet(0.08)


func _gui_input(event: InputEvent) -> void:
	var clic := event as InputEventMouseButton
	if clic != null:
		if clic.button_index != MOUSE_BUTTON_LEFT:
			return
		if clic.pressed:
			_appui = true
			_position_appui = clic.global_position
		elif _appui:
			# Relâché sur la carte, sans avoir glissé : c'est un choix.
			_appui = false
			var glisse := clic.global_position.distance_to(_position_appui) > DEPLACEMENT_MAX
			if not glisse and Rect2(Vector2.ZERO, size).has_point(clic.position):
				_choisir()
		# Pas de accept_event() : le ScrollContainer parent doit aussi recevoir l'appui.
		return
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		accept_event()
		_choisir()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_ENTER_TREE:
			# Le thème du projet est bien trouvé une fois dans l'arbre des nœuds.
			_style_actif = null
			_mettre_a_jour_apparence()
		NOTIFICATION_MOUSE_ENTER:
			_survolee = true
			_mettre_a_jour_apparence()
		NOTIFICATION_MOUSE_EXIT:
			_survolee = false
			_mettre_a_jour_apparence()
		NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT:
			_mettre_a_jour_apparence()
		NOTIFICATION_SCROLL_BEGIN:
			# La liste défile sous le doigt : ce n'était pas un choix.
			_appui = false
		NOTIFICATION_RESIZED:
			# La carte grossit depuis son centre.
			pivot_offset = size / 2.0


func _draw() -> void:
	if size.x < 40.0 or size.y < 40.0:
		return
	# Le fin filet doré, à l'intérieur du cadre.
	var marge := 5.0
	var interieur := Rect2(
		Vector2(marge, HAUTEUR_BANDEAU + 3.0),
		size - Vector2(marge * 2.0, HAUTEUR_BANDEAU + 3.0 + marge)
	)
	draw_style_box(_filet, interieur)
	# Le bandeau de couleur, en haut (deux moitiés pour un élément combiné).
	var largeur := size.x / _bandeaux.size() if not _bandeaux.is_empty() else size.x
	for i in _bandeaux.size():
		draw_style_box(_bandeaux[i], Rect2(largeur * i, 0.0, largeur, HAUTEUR_BANDEAU))
	_dessiner_reflet()


# Le reflet : une bande de lumière en biais, qui traverse la carte de gauche à droite.
func _dessiner_reflet() -> void:
	if _reflet <= 0.0 or _reflet >= 1.0:
		return
	var pente := size.y * 0.45
	var x := lerpf(-LARGEUR_REFLET - pente, size.x, _reflet)
	var bande := PackedVector2Array([
		Vector2(x, size.y), Vector2(x + LARGEUR_REFLET, size.y),
		Vector2(x + LARGEUR_REFLET + pente, 0.0), Vector2(x + pente, 0.0),
	])
	var cadre := PackedVector2Array([
		Vector2(2.0, 2.0), Vector2(size.x - 2.0, 2.0),
		Vector2(size.x - 2.0, size.y - 2.0), Vector2(2.0, size.y - 2.0),
	])
	# On ne garde que la partie de la bande qui est sur la carte.
	for morceau: PackedVector2Array in Geometry2D.intersect_polygons(bande, cadre):
		draw_colored_polygon(morceau, COULEUR_REFLET)


func _choisir() -> void:
	if choisissable and not disabled:
		pressed.emit()


# Le cadre et la taille suivent l'état : normale, active (survol ou focus), choisie ou éteinte.
func _mettre_a_jour_apparence() -> void:
	# Au tactile, pas d'effet de survol (le doigt « survole » ce qu'il vient de toucher).
	# has_focus(true) : le focus donné sans le montrer (grab_focus(true)) ne compte pas.
	var survol := _survolee and not Ecran.tactile
	var focus_visible := has_focus(true)
	var active := choisissable and not disabled and (focus_visible or survol)
	# null : la carte garde le cadre de sa variation du thème (« Carte »).
	var cadre: StyleBox = null
	if disabled:
		# Éteinte mais sélectionnée à la manette : le cadre doré montre où l'on est.
		var variation := &"CarteActive" if focus_visible else &"CarteEteinte"
		cadre = get_theme_stylebox("panel", variation)
	elif active or choisie:
		cadre = _cadre_actif()
	if cadre != null:
		add_theme_stylebox_override("panel", cadre)
	else:
		remove_theme_stylebox_override("panel")
	var teinte := TEINTE_ETEINTE if disabled else Color.WHITE
	modulate = Color(teinte, modulate.a)
	var main := choisissable and not disabled
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if main else Control.CURSOR_ARROW
	if active != _active:
		_active = active
		# Devant ses voisines, pour que sa lueur ne passe pas dessous.
		z_index = 1 if active else 0
		_animer_echelle(_echelle_de_repos(), DUREE_SURVOL)
		if active:
			_lancer_reflet()


# La taille de la carte quand rien ne l'anime : un peu plus grande si elle est active.
func _echelle_de_repos() -> float:
	return ECHELLE_ACTIVE if _active else 1.0


# Le cadre lumineux du thème (« CarteActive »), avec une lueur de la couleur de la carte.
func _cadre_actif() -> StyleBox:
	if _style_actif == null:
		var style := get_theme_stylebox("panel", &"CarteActive")
		_style_actif = style.duplicate() as StyleBoxFlat
		if _style_actif == null:
			return style
		_style_actif.shadow_color = Color(couleur, 0.5)
	return _style_actif


# Le médaillon rond : un disque sombre teinté, bordé et entouré d'une lueur de la couleur.
func _habiller_medaillon() -> void:
	var disque := StyleBoxFlat.new()
	disque.bg_color = couleur.darkened(0.72)
	disque.border_color = couleur
	disque.set_border_width_all(2)
	# Un grand arrondi : la boîte le réduit d'elle-même à la moitié de sa taille (un disque).
	disque.set_corner_radius_all(64)
	disque.shadow_color = Color(couleur_bis if couleur_bis.a > 0.0 else couleur, 0.35)
	disque.shadow_size = 7
	_medaillon.add_theme_stylebox_override("panel", disque)


# Le bandeau du haut : un morceau de la couleur, ou deux pour un élément combiné.
# Ses coins du haut sont arrondis comme ceux du cadre.
func _preparer_bandeaux() -> void:
	_bandeaux.clear()
	var couleurs: Array[Color] = [couleur]
	if couleur_bis.a > 0.0:
		couleurs.append(couleur_bis)
	for i in couleurs.size():
		var morceau := StyleBoxFlat.new()
		morceau.bg_color = couleurs[i]
		if i == 0:
			morceau.corner_radius_top_left = ARRONDI
		if i == couleurs.size() - 1:
			morceau.corner_radius_top_right = ARRONDI
		_bandeaux.append(morceau)
	queue_redraw()


# Fait passer la carte à la taille « cible » (« depuis_petite » : en partant de petite).
func _animer_echelle(cible: float, duree: float, attente := 0.0, depuis_petite := false) -> void:
	if _anim_echelle != null:
		_anim_echelle.kill()
	_anim_echelle = create_tween().set_ignore_time_scale(true)
	var etape := _anim_echelle.tween_property(self, "scale", Vector2.ONE * cible, duree)
	etape.set_delay(attente).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if depuis_petite:
		etape.from(Vector2.ONE * ECHELLE_DEPART)


# Lance le reflet de lumière (après « attente » secondes).
func _lancer_reflet(attente := 0.0) -> void:
	if _anim_reflet != null:
		_anim_reflet.kill()
	_anim_reflet = create_tween().set_ignore_time_scale(true)
	_anim_reflet.tween_method(_placer_reflet, 0.0, 1.0, DUREE_REFLET) \
		.set_delay(attente).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_anim_reflet.tween_callback(_placer_reflet.bind(-1.0))


func _placer_reflet(avancement: float) -> void:
	_reflet = avancement
	queue_redraw()
