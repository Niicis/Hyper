# ecran.gd
# Autoload « Ecran » : il s'occupe de la forme de l'écran et de la façon de jouer.
# - « tactile » : vrai quand on joue au doigt (téléphone, tablette). Les commandes
#   tactiles s'affichent et l'aide du clavier se cache. Ça change tout seul : toucher
#   l'écran passe en mode tactile ; une touche du clavier, un clic de vraie souris ou
#   la manette repassent en mode classique.
# - « portrait » : vrai quand l'écran est plus haut que large (téléphone tenu debout).
# - la taille de l'interface : au tactile, tout est affiché plus gros.
# Quand l'un de ces réglages change, le signal « disposition_changee » prévient
# l'interface et la caméra, qui se réorganisent.
# Il ajoute aussi la police des emojis (icônes des sorts et des objets) aux polices
# du jeu : sans elle, la version web afficherait des carrés vides.
extends Node

signal disposition_changee

# Taille de référence du petit côté de l'écran, en « pixels d'interface ».
# Plus elle est petite, plus l'interface paraît grande à l'écran.
const COTE_COURT_CLASSIQUE: int = 720
const COTE_COURT_TACTILE: int = 540
# En dessous de cette largeur (en pixels d'interface), les menus passent sur une colonne.
const LARGEUR_ETROITE: float = 900.0
const POLICE_EMOJIS: String = "res://interface/polices/emoji.ttf"

var tactile: bool = false
var portrait: bool = false


func _ready() -> void:
	# Toujours actif, même quand le jeu est en pause (menus).
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ajouter_police_emojis()
	tactile = _appareil_tactile()
	# La fenêtre change de taille (on tourne le téléphone, on agrandit la fenêtre...).
	get_tree().root.size_changed.connect(_mettre_a_jour)
	_mettre_a_jour()


# Une « police de secours » : quand une police n'a pas un caractère (un emoji), Godot le
# cherche dans ses polices de secours. On l'ajoute à la police par défaut de Godot et à
# toutes celles du thème du jeu (interface/theme_grimoire.tres, qui les a déjà en principe).
func _ajouter_police_emojis() -> void:
	var emojis := load(POLICE_EMOJIS) as Font
	if emojis == null:
		return
	var polices: Array[Font] = [ThemeDB.fallback_font]
	var theme_du_jeu := ThemeDB.get_project_theme()
	if theme_du_jeu != null:
		polices.append(theme_du_jeu.default_font)
		for type in theme_du_jeu.get_font_type_list():
			for nom in theme_du_jeu.get_font_list(type):
				polices.append(theme_du_jeu.get_font(nom, type))
	for police in polices:
		if police == null or police == emojis or emojis in police.fallbacks:
			continue
		var secours := police.fallbacks
		secours.append(emojis)
		police.fallbacks = secours


# Au démarrage : sommes-nous sur un téléphone ou une tablette tactile ?
func _appareil_tactile() -> bool:
	if not DisplayServer.is_touchscreen_available():
		return false
	# « web_macos » avec un écran tactile : c'est un iPad (son navigateur se fait passer pour un Mac).
	for nom in ["mobile", "web_ios", "web_android", "web_macos"]:
		if OS.has_feature(nom):
			return true
	return false


# On regarde quel appareil vient de servir, pour changer de mode si besoin.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		definir_tactile(true)
		return
	var touche := event as InputEventKey
	if touche != null and touche.pressed:
		definir_tactile(false)
		return
	var bouton_manette := event as InputEventJoypadButton
	if bouton_manette != null and bouton_manette.pressed:
		definir_tactile(false)
		return
	var stick := event as InputEventJoypadMotion
	if stick != null and absf(stick.axis_value) > 0.5:
		definir_tactile(false)
		return
	var clic := event as InputEventMouseButton
	# Godot crée de « faux clics » à partir des touchers de l'écran (pour les boutons des
	# menus) : ils viennent de l'appareil n° -1 (InputEvent.DEVICE_ID_EMULATION).
	# Seul un clic de vraie souris fait quitter le mode tactile.
	if clic != null and clic.pressed and clic.device != InputEvent.DEVICE_ID_EMULATION:
		definir_tactile(false)


func definir_tactile(actif: bool) -> void:
	if tactile == actif:
		return
	tactile = actif
	_mettre_a_jour()


# Largeur de l'écran, en pixels d'interface.
func largeur() -> float:
	return get_tree().root.get_visible_rect().size.x


# Vrai si l'écran est trop étroit pour les menus « en largeur » (téléphone debout).
func est_etroit() -> bool:
	return largeur() < LARGEUR_ETROITE


# Choisit la taille de l'interface selon l'orientation et le mode, puis prévient tout le monde.
func _mettre_a_jour() -> void:
	var fenetre := get_tree().root
	var taille := fenetre.size
	portrait = taille.y > taille.x
	var cote_court := COTE_COURT_TACTILE if tactile else COTE_COURT_CLASSIQUE
	var cote_long := roundi(cote_court * 16.0 / 9.0)
	# « content_scale_size » : la taille de l'écran telle que l'interface la voit.
	# Godot agrandit ensuite le tout pour remplir la vraie fenêtre (réglage « expand » :
	# si la fenêtre est plus allongée, l'interface gagne de la place sur le côté long).
	var voulue := Vector2i(cote_court, cote_long) if portrait else Vector2i(cote_long, cote_court)
	if fenetre.content_scale_size != voulue:
		fenetre.content_scale_size = voulue
	disposition_changee.emit()
