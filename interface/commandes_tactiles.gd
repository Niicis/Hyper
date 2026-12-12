# commandes_tactiles.gd
# Les commandes au doigt (téléphone, tablette), dessinées par-dessus le jeu :
# - à gauche, un joystick « flottant » : il apparaît là où l'on pose le pouce,
#   et le personnage marche dans la direction où l'on glisse ;
# - à droite, les boutons : Attaque (maintenir puis relâcher = attaque chargée),
#   Spéciale et Sort (pendant leur recharge : une part sombre qui diminue et les
#   secondes restantes), Roulade, et un bouton pour interagir,
#   affiché seulement à côté d'un personnage, d'un coffre, du pupitre... ;
# - en haut à droite, le bouton Pause.
# Contrôle à une main (étape 258, choisi par défaut, option du menu Pause) : plus de bouton
# Attaque ni Roulade, un seul doigt glisse, touche et balaie partout (voir GestesUneMain).
# Ces commandes « appuient » sur les mêmes actions que le clavier et la manette
# (Input.action_press) : le reste du jeu ne voit aucune différence.
# Elles ne s'affichent qu'en mode tactile (voir l'autoload Ecran), et jamais
# pendant une pause (menus, choix d'un bonus...).
class_name CommandesTactiles
extends Control

signal pause_demandee

# Joystick : rayon du grand cercle et du petit rond qui suit le pouce (pixels d'interface).
const RAYON_JOYSTICK: float = 90.0
const RAYON_POUCE: float = 42.0
# Le joystick ne se pose pas tout en haut de l'écran (vie, or...).
const HAUT_RESERVE: float = 130.0
# Position du joystick « au repos » (une simple indication), depuis le coin bas-gauche.
const REPOS_JOYSTICK: Vector2 = Vector2(140.0, -190.0)
# Aide à la visée : distance (m) jusqu'à laquelle on cherche un ennemi
# (plus loin avec une arme à distance : presque toute sa portée de tir).
const PORTEE_VISEE_ATTAQUE: float = 7.0
const PART_PORTEE_TIR: float = 0.85
const PORTEE_VISEE_SORT: float = 14.0
# Le joystick doit être poussé au moins de cette part pour « diriger » le personnage.
const SEUIL_DIRECTION: float = 0.2

const COULEUR_TEXTE: Color = Color(1, 1, 1, 0.95)
const COULEUR_CONTOUR_TEXTE: Color = Color(0, 0, 0, 0.8)
const COULEUR_RECHARGE: Color = Color(0, 0, 0, 0.6)
# Quand le sort redevient prêt, un anneau de lumière s'élargit autour de son bouton
# pendant cette durée (en secondes).
const DUREE_ECLAT_SORT: float = 0.45

# À une main : où vont les boutons Spéciale et Sort (à droite, l'un au-dessus de l'autre),
# et l'aide écrite en bas de l'écran avant le premier geste.
const SPECIALE_UNE_MAIN: Vector2 = Vector2(-85.0, -150.0)
const SORT_UNE_MAIN: Vector2 = Vector2(-85.0, -290.0)
const SPECIALE_BOUTONS: Vector2 = Vector2(-215.0, -265.0)
const SORT_BOUTONS: Vector2 = Vector2(-85.0, -310.0)
const AIDE_UNE_MAIN: String = "Glisse : marcher   •   Touche : attaquer   •   Balaie : esquiver"
const HAUTEUR_AIDE: float = 70.0

# Les 4 actions de déplacement, dans l'ordre : droite, gauche, bas, haut.
const ACTIONS_DEPLACEMENT: Array[StringName] = [
	&"deplacement_droite", &"deplacement_gauche", &"deplacement_bas", &"deplacement_haut"
]


# Un bouton rond de l'écran. (« class » à l'intérieur d'un script : une petite
# fiche qui regroupe les informations d'un bouton.)
class BoutonTactile:
	# L'action appuyée (vide pour le bouton Pause, qui envoie un signal à la place).
	var action: StringName
	var texte: String
	# Position du centre depuis le coin bas-droit de l'écran (ou haut-droit si « en_haut »).
	var decalage: Vector2
	var rayon: float
	var couleur: Color
	var en_haut: bool
	var visible: bool = true
	# Le numéro du doigt qui l'appuie (-1 : aucun).
	var doigt: int = -1
	# Le centre à l'écran, recalculé à chaque image.
	var centre: Vector2 = Vector2.ZERO

	func _init(
		p_action: StringName, p_texte: String, p_decalage: Vector2, p_rayon: float,
		p_couleur: Color, p_en_haut: bool = false
	) -> void:
		action = p_action
		texte = p_texte
		decalage = p_decalage
		rayon = p_rayon
		couleur = p_couleur
		en_haut = p_en_haut

	func contient(point: Vector2) -> bool:
		# Un peu plus grand que le dessin : plus facile à toucher.
		return visible and point.distance_to(centre) <= rayon * 1.15


var bouton_attaque := BoutonTactile.new(
	&"attaque", "Attaque", Vector2(-105.0, -150.0), 68.0, Color(0.95, 0.4, 0.35)
)
var bouton_roulade := BoutonTactile.new(
	&"esquive", "Roulade", Vector2(-255.0, -110.0), 46.0, Color(0.45, 0.75, 1.0)
)
var bouton_speciale := BoutonTactile.new(
	&"attaque_speciale", "Spéciale", SPECIALE_BOUTONS, 46.0, Color(1.0, 0.8, 0.35)
)
var bouton_sort := BoutonTactile.new(
	&"sort", "Sort", SORT_BOUTONS, 46.0, Color(0.75, 0.55, 1.0)
)
var bouton_interagir := BoutonTactile.new(
	&"interagir", "Parler", Vector2(-200.0, -420.0), 50.0, Color(0.5, 1.0, 0.65)
)
var bouton_pause := BoutonTactile.new(
	&"", "II", Vector2(-44.0, 44.0), 30.0, Color(0.85, 0.85, 0.9), true
)
var boutons: Array[BoutonTactile] = [
	bouton_attaque, bouton_roulade, bouton_speciale, bouton_sort, bouton_interagir, bouton_pause
]

# Le joystick : le doigt qui le tient (-1 : aucun), son centre, la position du pouce.
var doigt_joystick: int = -1
var centre_joystick: Vector2 = Vector2.ZERO
var position_pouce: Vector2 = Vector2.ZERO
# La force donnée à chaque action de déplacement (pour ne relâcher que ce qu'on a appuyé).
var forces_deplacement: Dictionary = {}
var joueur: Joueur = null
# L'anneau de lumière du sort prêt (1 -> 0), et l'état du sort à l'image précédente.
var eclat_sort: float = 0.0
var sort_pret: bool = true
var dernier_instant: float = 0.0
# Les gestes du contrôle à une main.
var gestes: GestesUneMain = null


func _ready() -> void:
	# Ce calque ne bloque jamais les clics : les menus en dessous restent utilisables.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	gestes = GestesUneMain.new(self)


# Appelée quand ce nœud quitte le jeu (on change de scène : hub -> partie...).
# Les appuis faits avec Input.action_press() ne s'effacent pas tout seuls : sans ça,
# une direction tenue au moment de franchir un portail resterait « appuyée » dans la
# scène suivante, et le personnage partirait tout seul dans ce sens.
func _exit_tree() -> void:
	_tout_relacher()


func _process(_delta: float) -> void:
	var actives := Ecran.tactile and not get_tree().paused
	if not actives:
		if visible:
			# Pause ou retour au clavier : on relâche tout (sinon le personnage
			# continuerait à marcher tout seul à la reprise).
			_tout_relacher()
			visible = false
		return
	visible = true
	joueur = get_tree().get_first_node_in_group(&"joueur") as Joueur
	_mettre_a_jour_boutons()
	if _une_main():
		gestes.mettre_a_jour()
	# L'anneau du sort prêt s'efface en temps réel (le jeu peut être ralenti : Ressenti).
	var maintenant := Time.get_ticks_msec() / 1000.0
	var ecoule := clampf(maintenant - dernier_instant, 0.0, 0.1)
	dernier_instant = maintenant
	eclat_sort = maxf(eclat_sort - ecoule / DUREE_ECLAT_SORT, 0.0)
	queue_redraw()


# Place les boutons selon la taille de l'écran, et montre ou cache ceux qui dépendent du jeu.
func _mettre_a_jour_boutons() -> void:
	# À une main : ni Attaque ni Roulade (le doigt touche et balaie), Spéciale et Sort à droite.
	var une_main := _une_main()
	bouton_attaque.visible = not une_main
	bouton_roulade.visible = not une_main
	bouton_speciale.decalage = SPECIALE_UNE_MAIN if une_main else SPECIALE_BOUTONS
	bouton_sort.decalage = SORT_UNE_MAIN if une_main else SORT_BOUTONS
	for bouton in boutons:
		var coin := Vector2(size.x, 0.0) if bouton.en_haut else size
		bouton.centre = coin + bouton.decalage
	bouton_sort.visible = joueur != null and joueur.lanceur_sort.sort != null
	if bouton_sort.visible:
		var sort := joueur.lanceur_sort.sort
		bouton_sort.couleur = sort.couleur
		# Son emoji sur le bouton (sinon le mot « Sort ») ; rien pendant la recharge
		# (on y écrit alors les secondes restantes, voir _dessiner_recharge).
		bouton_sort.texte = sort.icone if not sort.icone.is_empty() else "Sort"
		var pret := joueur.lanceur_sort.charges > 0
		if not pret:
			bouton_sort.texte = ""
		elif not sort_pret:
			eclat_sort = 1.0
		sort_pret = pret
	if joueur != null:
		var en_recharge := joueur.combat.progression_recharge_speciale() < 1.0
		bouton_speciale.texte = "" if en_recharge else "Spéciale"
	# Le bouton pour interagir n'apparaît qu'à côté de quelque chose (coffre, PNJ...).
	var interaction := _interaction_proche()
	bouton_interagir.visible = interaction != null
	if interaction != null:
		bouton_interagir.texte = str(interaction.call("texte_action"))


# Le premier élément du groupe « interactifs » avec lequel on peut interagir maintenant.
func _interaction_proche() -> Node:
	for noeud in get_tree().get_nodes_in_group(&"interactifs"):
		if noeud.has_method("peut_interagir") and noeud.call("peut_interagir"):
			return noeud
	return null


func _une_main() -> bool:
	return Options.controle_une_main


# --- Les doigts ---------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	var toucher := event as InputEventScreenTouch
	if toucher != null and not Ecran.tactile:
		# Premier toucher depuis le clavier : il sert seulement à passer en mode tactile.
		Ecran.definir_tactile(true)
		return
	if not visible:
		return
	if toucher != null:
		var point := _vers_local(toucher.position)
		if toucher.pressed:
			_quand_doigt_pose(toucher.index, point)
		else:
			_quand_doigt_leve(toucher.index)
		return
	var glisse := event as InputEventScreenDrag
	if glisse != null:
		_quand_doigt_glisse(glisse.index, _vers_local(glisse.position))


# Position de l'évènement -> position dans ce calque.
func _vers_local(point: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * point


func _quand_doigt_pose(doigt: int, point: Vector2) -> void:
	# D'abord les boutons...
	for bouton in boutons:
		if bouton.doigt == -1 and bouton.contient(point):
			bouton.doigt = doigt
			_appuyer(bouton)
			return
	# À une main : partout ailleurs (sauf tout en haut : vie, or...), le doigt fait les gestes.
	if _une_main():
		if point.y > HAUT_RESERVE:
			gestes.poser(doigt, point)
		return
	# ... sinon, la moitié gauche de l'écran fait apparaître le joystick.
	if doigt_joystick == -1 and point.x < size.x * 0.5 and point.y > HAUT_RESERVE:
		doigt_joystick = doigt
		centre_joystick = point
		position_pouce = point


func _quand_doigt_glisse(doigt: int, point: Vector2) -> void:
	if _une_main():
		gestes.glisser(doigt, point)
		return
	if doigt == doigt_joystick:
		bouger_pouce(point)


func _quand_doigt_leve(doigt: int) -> void:
	if _une_main():
		gestes.lever(doigt)
	elif doigt == doigt_joystick:
		lacher_joystick()
	for bouton in boutons:
		if bouton.doigt == doigt:
			bouton.doigt = -1
			if bouton.action != &"":
				Input.action_release(bouton.action)


func _appuyer(bouton: BoutonTactile) -> void:
	if bouton == bouton_pause:
		bouton.doigt = -1
		pause_demandee.emit()
		return
	viser_avant(bouton.action)
	Input.action_press(bouton.action)


# Aide à la visée : on attaque sans diriger le joystick -> vers l'ennemi le plus proche.
func viser_avant(action: StringName) -> void:
	if not Options.aide_visee or joueur == null or _joystick_dirige():
		return
	if action == &"attaque" or action == &"attaque_speciale":
		var portee_tir := joueur.combat.portee_de_tir() * PART_PORTEE_TIR
		joueur.viser_ennemi_proche(maxf(PORTEE_VISEE_ATTAQUE, portee_tir))
	elif action == &"sort":
		joueur.viser_ennemi_proche(PORTEE_VISEE_SORT)


# Le joystick apparaît sous ce doigt (centré sur ce point).
func prendre_joystick(doigt: int, centre: Vector2) -> void:
	doigt_joystick = doigt
	centre_joystick = centre
	position_pouce = centre


# Le pouce du joystick bouge : le héros marche dans ce sens.
func bouger_pouce(point: Vector2) -> void:
	# Si le pouce sort du cercle, le cercle le suit (on ne « perd » jamais le joystick).
	var ecart := point - centre_joystick
	if ecart.length() > RAYON_JOYSTICK:
		centre_joystick = point - ecart.normalized() * RAYON_JOYSTICK
	position_pouce = point
	diriger((position_pouce - centre_joystick) / RAYON_JOYSTICK)


func lacher_joystick() -> void:
	doigt_joystick = -1
	diriger(Vector2.ZERO)


func _joystick_dirige() -> bool:
	if doigt_joystick == -1:
		return false
	return (position_pouce - centre_joystick).length() > RAYON_JOYSTICK * SEUIL_DIRECTION


# Transforme la position du pouce en « appuis » sur les 4 actions de déplacement.
# Ex. pouce en haut à droite -> un peu « droite » et un peu « haut ».
func diriger(direction: Vector2) -> void:
	direction = direction.limit_length(1.0)
	var forces := [
		maxf(direction.x, 0.0), maxf(-direction.x, 0.0),
		maxf(direction.y, 0.0), maxf(-direction.y, 0.0)
	]
	for i in ACTIONS_DEPLACEMENT.size():
		var action := ACTIONS_DEPLACEMENT[i]
		var force: float = forces[i]
		if force > 0.0:
			Input.action_press(action, force)
			forces_deplacement[action] = force
		elif forces_deplacement.has(action):
			Input.action_release(action)
			forces_deplacement.erase(action)


func _tout_relacher() -> void:
	if gestes != null:
		gestes.tout_relacher()
	doigt_joystick = -1
	diriger(Vector2.ZERO)
	for bouton in boutons:
		if bouton.doigt != -1 and bouton.action != &"":
			Input.action_release(bouton.action)
		bouton.doigt = -1


# --- Dessin -------------------------------------------------------------------------

func _draw() -> void:
	_dessiner_joystick()
	for bouton in boutons:
		if bouton.visible:
			_dessiner_bouton(bouton)
	if joueur == null:
		return
	if bouton_roulade.visible:
		_dessiner_charges_roulade()
	# Les recharges : celle de l'attaque spéciale et celle du sort.
	# (Une spéciale qui se recharge en coups, la Potion : le nombre de coups qui manquent.)
	var coups := joueur.combat.coups_avant_speciale
	_dessiner_recharge(
		bouton_speciale, 1.0 - joueur.combat.progression_recharge_speciale(),
		joueur.combat.recharge_speciale, str(coups) if coups > 0 else ""
	)
	if bouton_sort.visible:
		var lanceur := joueur.lanceur_sort
		# La part sombre et les secondes : seulement quand plus aucune utilisation n'est prête.
		if lanceur.charges <= 0:
			_dessiner_recharge(
				bouton_sort, 1.0 - lanceur.progression_recharge(), lanceur.recharge_restante
			)
		_dessiner_charges(bouton_sort, lanceur.charges, lanceur.charges_max(), -1.0)
		if eclat_sort > 0.0:
			var rayon := bouton_sort.rayon + (1.0 - eclat_sort) * 26.0
			draw_arc(bouton_sort.centre, rayon, 0.0, TAU, 48, Color(bouton_sort.couleur, eclat_sort),
				4.0, true)
		# Le nom du sort, sous son bouton.
		var sort := lanceur.sort
		_ecrire(sort.nom, bouton_sort.centre + Vector2(0.0, bouton_sort.rayon + 16.0), 15, sort.couleur)


func _dessiner_joystick() -> void:
	if doigt_joystick == -1 and _une_main():
		# À une main : une petite aide en bas de l'écran, jusqu'au premier geste.
		if not GestesUneMain.deja_utilise:
			_ecrire(AIDE_UNE_MAIN, Vector2(size.x / 2.0, size.y - HAUTEUR_AIDE), 16,
				Color(1, 1, 1, 0.7), size.x - 32.0)
		return
	if doigt_joystick == -1:
		# Au repos : un cercle très léger, pour montrer où poser le pouce.
		var repos := Vector2(REPOS_JOYSTICK.x, size.y + REPOS_JOYSTICK.y)
		draw_circle(repos, RAYON_JOYSTICK, Color(1, 1, 1, 0.06))
		draw_arc(repos, RAYON_JOYSTICK, 0.0, TAU, 48, Color(1, 1, 1, 0.25), 3.0)
		_ecrire("Déplacer", repos, 18, Color(1, 1, 1, 0.45))
		return
	draw_circle(centre_joystick, RAYON_JOYSTICK, Color(0.1, 0.1, 0.14, 0.4))
	draw_arc(centre_joystick, RAYON_JOYSTICK, 0.0, TAU, 48, Color(1, 1, 1, 0.6), 3.0)
	draw_circle(position_pouce, RAYON_POUCE, Color(1, 1, 1, 0.55))


func _dessiner_bouton(bouton: BoutonTactile) -> void:
	var fond := bouton.couleur
	# Plus foncé au repos, plus vif quand il est appuyé.
	fond.a = 0.6 if bouton.doigt != -1 else 0.3
	draw_circle(bouton.centre, bouton.rayon, fond)
	var bord := bouton.couleur
	bord.a = 0.9
	draw_arc(bouton.centre, bouton.rayon, 0.0, TAU, 48, bord, 3.0)
	var taille_texte := 22 if bouton.rayon >= 60.0 else 17
	# L'emoji du sort : plus gros.
	if bouton == bouton_sort and bouton.texte != "Sort":
		taille_texte = 34
	_ecrire(bouton.texte, bouton.centre, taille_texte, COULEUR_TEXTE)


# Une recharge en cours : une part sombre qui diminue (« reste » : de 1 juste après
# l'utilisation à 0 quand c'est prêt), et les secondes restantes au milieu.
# « texte » : écrit à la place des secondes s'il n'est pas vide (ex. les coups qui manquent).
func _dessiner_recharge(
	bouton: BoutonTactile, reste: float, secondes: float, texte: String = ""
) -> void:
	if not bouton.visible or reste <= 0.01 or (secondes <= 0.0 and texte.is_empty()):
		return
	var centre := bouton.centre
	# Un « camembert » : le centre, puis des points le long de l'arc.
	var points := PackedVector2Array([centre])
	var debut := -PI / 2.0
	for i in 33:
		var angle := debut + TAU * reste * i / 32.0
		points.append(centre + Vector2.from_angle(angle) * bouton.rayon)
	draw_colored_polygon(points, COULEUR_RECHARGE)
	_ecrire(texte if not texte.is_empty() else _texte_secondes(secondes), centre, 24, COULEUR_TEXTE)


# Avec plusieurs roulades d'affilée (Plume du vent...) : un petit rond par roulade
# sous le bouton, plein si elle est disponible.
func _dessiner_charges_roulade() -> void:
	_dessiner_charges(bouton_roulade, joueur.roulade.charges, joueur.roulade.charges_max, 1.0)


# Un petit rond par utilisation (plein si elle est prête), sous le bouton (cote = 1)
# ou au-dessus (cote = -1). Rien s'il n'y a qu'une seule utilisation.
func _dessiner_charges(bouton: BoutonTactile, charges: int, charges_max: int, cote: float) -> void:
	if charges_max <= 1:
		return
	var ecart := 16.0
	var depart_x := bouton.centre.x - ecart * (charges_max - 1) / 2.0
	var y := bouton.centre.y + cote * (bouton.rayon + 12.0)
	for i in charges_max:
		var point := Vector2(depart_x + ecart * i, y)
		if i < charges:
			draw_circle(point, 5.0, bouton.couleur)
		else:
			draw_arc(point, 5.0, 0.0, TAU, 16, bouton.couleur, 2.0)


# 3.4 s -> « 4 » ; sous une seconde : 0.6 s -> « 0,6 ».
func _texte_secondes(secondes: float) -> String:
	# Une minute ou plus (la Potion : 2 min) : « 1:45 ».
	if secondes >= 60.0:
		var total := ceili(secondes)
		return "%d:%02d" % [floori(total / 60.0), total % 60]
	if secondes >= 1.0:
		return str(ceili(secondes))
	return ("%.1f" % secondes).replace(".", ",")


# Écrit un texte centré sur un point, avec un contour sombre pour bien le lire.
# « largeur » : la place donnée au texte (centré dedans).
func _ecrire(
	texte: String, centre: Vector2, taille: int, couleur: Color, largeur: float = 300.0
) -> void:
	var police := get_theme_default_font()
	# draw_string() place le texte par sa « ligne de base » (le bas des lettres).
	var depart := Vector2(centre.x - largeur / 2.0, centre.y + taille * 0.35)
	draw_string_outline(
		police, depart, texte, HORIZONTAL_ALIGNMENT_CENTER, largeur, taille, 5,
		COULEUR_CONTOUR_TEXTE
	)
	draw_string(police, depart, texte, HORIZONTAL_ALIGNMENT_CENTER, largeur, taille, couleur)
