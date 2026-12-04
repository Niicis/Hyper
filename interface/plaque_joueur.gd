class_name PlaqueJoueur
extends Control
## En haut à gauche de l'écran : le niveau du joueur dans un médaillon (entouré d'un
## anneau qui se remplit avec l'expérience), sa barre de vie, son or et son Essence.
## Tout est dessiné dans _draw() (style Grimoire : fond sombre, bordures dorées).
## Les changements sont animés : la vie perdue laisse une traînée claire qui descend
## un peu après, un soin fait briller la barre en vert, la barre bat quand il reste peu
## de vie, le médaillon brille à chaque niveau, et l'or et l'Essence « sautent ».
## Le HUD l'appelle avec brancher(joueur).

## Le médaillon du niveau : son centre, son rayon, et l'épaisseur de l'anneau d'expérience.
const CENTRE_MEDAILLON: Vector2 = Vector2(38.0, 38.0)
const RAYON_MEDAILLON: float = 28.0
const EPAISSEUR_ANNEAU: float = 6.0
## La barre de vie (son côté gauche passe sous le médaillon).
const CADRE_VIE: Rect2 = Rect2(50.0, 20.0, 262.0, 28.0)
## La ligne de l'or et de l'Essence : où elle commence, et le bas des lettres.
const DEBUT_RESSOURCES: float = 74.0
const LIGNE_RESSOURCES: float = 80.0
const TAILLE_RESSOURCES: int = 20
const ECART_RESSOURCES: float = 26.0

const COULEUR_FOND: Color = Color(0.07, 0.06, 0.09, 0.9)
const COULEUR_OR_CADRE: Color = Color(0.72, 0.57, 0.25)
const COULEUR_DORE: Color = Color(0.95, 0.81, 0.42)
const COULEUR_VIE: Color = Color(0.8, 0.13, 0.15)
const COULEUR_VIE_BASSE: Color = Color(1.0, 0.3, 0.25)
const COULEUR_TRAINEE: Color = Color(1.0, 0.86, 0.6)
const COULEUR_SOIN: Color = Color(0.45, 1.0, 0.5)
const COULEUR_EXPERIENCE: Color = Color(0.66, 0.45, 1.0)
const COULEUR_OR: Color = Color(1.0, 0.82, 0.3)
const COULEUR_ESSENCE: Color = Color(0.45, 0.85, 1.0)
const COULEUR_CONTOUR: Color = Color(0.03, 0.02, 0.04, 0.9)
## Vie basse : la barre bat en dessous de cette part de la vie.
const PART_VIE_BASSE: float = 0.3
## La traînée de la vie perdue attend un peu, puis descend à cette vitesse (part par seconde).
const ATTENTE_TRAINEE: float = 0.35
const VITESSE_TRAINEE: float = 0.7

var joueur: Joueur = null

var _vie: float = 1.0
var _vie_max: float = 1.0
## Les parts de vie dessinées (0 → 1) : la barre et la traînée claire derrière.
var _part_vie: float = 1.0
var _part_trainee: float = 1.0
var _attente_trainee: float = 0.0
var _lueur_soin: float = 0.0
var _niveau: int = 1
var _avancement: float = 0.0
var _avancement_dessine: float = 0.0
var _eclat_niveau: float = 0.0
var _or: int = 0
var _essence: int = 0
var _saut_or: float = 0.0
var _saut_essence: float = 0.0
## Le temps qui passe (en temps réel), pour les battements et les animations.
var _temps: float = 0.0
var _dernier_instant: float = 0.0
## Les boîtes dessinées (fond et remplissage de la barre de vie).
var _boite_fond: StyleBoxFlat = StyleBoxFlat.new()
var _boite_plein: StyleBoxFlat = StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(320.0, 92.0)
	_boite_fond.bg_color = COULEUR_FOND
	_boite_fond.set_border_width_all(2)
	_boite_fond.border_color = COULEUR_OR_CADRE
	_boite_fond.set_corner_radius_all(6)
	_boite_fond.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	_boite_fond.shadow_size = 4
	_boite_plein.set_corner_radius_all(4)
	Progression.essence_changee.connect(_quand_essence_change)
	_essence = Progression.essence()
	_dernier_instant = Time.get_ticks_msec() / 1000.0


## Écoute la vie, l'expérience et l'or de ce joueur.
func brancher(nouveau_joueur: Joueur) -> void:
	joueur = nouveau_joueur
	var points_de_vie := joueur.points_de_vie
	points_de_vie.points_changes.connect(_quand_vie_change)
	_vie = points_de_vie.actuels
	_vie_max = maxf(points_de_vie.maximum, 1.0)
	_part_vie = _vie / _vie_max
	_part_trainee = _part_vie
	var experience := joueur.experience
	experience.experience_changee.connect(_quand_experience_change)
	experience.niveau_gagne.connect(_quand_niveau_gagne)
	_niveau = experience.niveau
	_avancement = experience.actuelle / maxf(experience.necessaire(), 1.0)
	_avancement_dessine = _avancement
	joueur.or_change.connect(_quand_or_change)
	_or = joueur.or_possede
	queue_redraw()


# Les animations avancent en temps réel : le jeu peut être ralenti (Ressenti) ou en pause.
func _process(_delta: float) -> void:
	var maintenant := Time.get_ticks_msec() / 1000.0
	var dt := clampf(maintenant - _dernier_instant, 0.0, 0.1)
	_dernier_instant = maintenant
	_temps += dt
	var cible := clampf(_vie / _vie_max, 0.0, 1.0)
	# La barre rejoint vite la vraie valeur ; la traînée attend, puis descend doucement.
	_part_vie = lerpf(_part_vie, cible, minf(dt * 14.0, 1.0))
	if _attente_trainee > 0.0:
		_attente_trainee -= dt
	else:
		_part_trainee = move_toward(_part_trainee, _part_vie, dt * VITESSE_TRAINEE)
	_part_trainee = maxf(_part_trainee, _part_vie)
	_avancement_dessine = lerpf(_avancement_dessine, _avancement, minf(dt * 8.0, 1.0))
	_lueur_soin = maxf(_lueur_soin - dt * 1.8, 0.0)
	_eclat_niveau = maxf(_eclat_niveau - dt * 1.2, 0.0)
	_saut_or = maxf(_saut_or - dt * 4.0, 0.0)
	_saut_essence = maxf(_saut_essence - dt * 4.0, 0.0)
	queue_redraw()


func _quand_vie_change(actuels: float, maximum: float) -> void:
	if actuels < _vie:
		# Vie perdue : la traînée claire reste un instant à l'ancienne valeur.
		_attente_trainee = ATTENTE_TRAINEE
	elif actuels > _vie:
		_lueur_soin = 1.0
	_vie = actuels
	_vie_max = maxf(maximum, 1.0)


func _quand_experience_change(actuelle: float, necessaire: float, niveau: int) -> void:
	if niveau != _niveau:
		# Nouveau niveau : l'anneau repart de zéro.
		_avancement_dessine = 0.0
	_niveau = niveau
	_avancement = clampf(actuelle / maxf(necessaire, 1.0), 0.0, 1.0)


func _quand_niveau_gagne(_nouveau_niveau: int) -> void:
	_eclat_niveau = 1.0


func _quand_or_change(total: int) -> void:
	if total > _or:
		_saut_or = 1.0
	_or = total


func _quand_essence_change(total: int) -> void:
	if total > _essence:
		_saut_essence = 1.0
	_essence = total


func _draw() -> void:
	_dessiner_vie()
	_dessiner_medaillon()
	var x := DEBUT_RESSOURCES
	x = _dessiner_ressource(x, "🪙", str(_or), COULEUR_OR, _saut_or)
	x = _dessiner_ressource(
		x + ECART_RESSOURCES, "💎", str(_essence), COULEUR_ESSENCE, _saut_essence
	)


# La barre de vie : fond sombre à bordure dorée, traînée claire, remplissage rouge
# (avec un reflet en haut), lueur verte d'un soin, et le nombre de points au milieu.
func _dessiner_vie() -> void:
	var vie_basse := _part_vie <= PART_VIE_BASSE and _vie > 0.0
	# Vie basse : la bordure bat entre l'or et le rouge.
	var battement := 0.5 + 0.5 * sin(_temps * 7.0) if vie_basse else 0.0
	_boite_fond.border_color = COULEUR_OR_CADRE.lerp(COULEUR_VIE_BASSE, battement)
	draw_style_box(_boite_fond, CADRE_VIE)
	var interieur := CADRE_VIE.grow(-3.0)
	if _part_trainee > 0.001:
		_dessiner_remplissage(interieur, _part_trainee, COULEUR_TRAINEE)
	if _part_vie > 0.001:
		var couleur := COULEUR_VIE.lerp(COULEUR_VIE_BASSE, battement * 0.6)
		couleur = couleur.lerp(COULEUR_SOIN, _lueur_soin * 0.7)
		var rempli := _dessiner_remplissage(interieur, _part_vie, couleur)
		# Le reflet : une bande claire sur le haut de la barre.
		draw_rect(Rect2(rempli.position, Vector2(rempli.size.x, 5.0)), Color(1.0, 1.0, 1.0, 0.16))
	# Le nombre de points de vie, au milieu de la partie visible de la barre.
	var texte := "%d / %d" % [roundi(_vie), roundi(_vie_max)]
	var police := get_theme_font("font", &"Button")
	var gauche := _debut_visible()
	var base := Vector2(gauche, CADRE_VIE.end.y - 8.0)
	_ecrire(police, base, texte, CADRE_VIE.end.x - gauche, 18, Color.WHITE,
		HORIZONTAL_ALIGNMENT_CENTER)


# Le début de la partie visible de la barre de vie (à droite du médaillon, qui la couvre).
func _debut_visible() -> float:
	return CENTRE_MEDAILLON.x + RAYON_MEDAILLON + EPAISSEUR_ANNEAU + 2.0


# Remplit la barre jusqu'à « part » (0 → 1) de sa partie visible : la partie cachée
# sous le médaillon est toujours remplie. Renvoie le rectangle rempli.
func _dessiner_remplissage(interieur: Rect2, part: float, couleur: Color) -> Rect2:
	_boite_plein.bg_color = couleur
	var cache := _debut_visible() - interieur.position.x
	var largeur := cache + (interieur.size.x - cache) * part
	var rempli := Rect2(interieur.position, Vector2(largeur, interieur.size.y))
	draw_style_box(_boite_plein, rempli)
	return rempli


# Le médaillon du niveau : l'anneau d'expérience (violet), le disque sombre bordé d'or,
# le numéro du niveau, et un éclat qui grandit et s'efface à chaque nouveau niveau.
func _dessiner_medaillon() -> void:
	var centre := CENTRE_MEDAILLON
	var rayon_anneau := RAYON_MEDAILLON + EPAISSEUR_ANNEAU * 0.5 + 1.0
	if _eclat_niveau > 0.0:
		var grandi := rayon_anneau + (1.0 - _eclat_niveau) * 22.0
		draw_circle(centre, grandi, Color(COULEUR_DORE, _eclat_niveau * 0.35))
	draw_circle(centre, rayon_anneau + EPAISSEUR_ANNEAU * 0.5 + 1.0, COULEUR_FOND)
	draw_arc(centre, rayon_anneau, 0.0, TAU, 48, Color(0.2, 0.16, 0.28), EPAISSEUR_ANNEAU, true)
	if _avancement_dessine > 0.005:
		var debut := -PI / 2.0
		var fin := debut + TAU * _avancement_dessine
		var nombre_points := maxi(4, roundi(48 * _avancement_dessine))
		draw_arc(centre, rayon_anneau, debut, fin, nombre_points, COULEUR_EXPERIENCE,
			EPAISSEUR_ANNEAU, true)
	draw_circle(centre, RAYON_MEDAILLON, Color(0.11, 0.09, 0.15))
	draw_arc(centre, RAYON_MEDAILLON, 0.0, TAU, 48, COULEUR_OR_CADRE.lerp(Color.WHITE,
		_eclat_niveau * 0.6), 2.0, true)
	var police := get_theme_font("font", &"Titre")
	var taille := 26 if _niveau < 100 else 20
	var grossi := 1.0 + _eclat_niveau * 0.35
	draw_set_transform(centre, 0.0, Vector2(grossi, grossi))
	var base := Vector2(-RAYON_MEDAILLON, taille * 0.36)
	_ecrire(police, base, str(_niveau), RAYON_MEDAILLON * 2.0, taille, COULEUR_DORE,
		HORIZONTAL_ALIGNMENT_CENTER)
	draw_set_transform(Vector2.ZERO)


# Une ressource (or, Essence) : son emoji puis son nombre, qui « saute » quand il augmente.
# Renvoie la position x juste après le nombre.
func _dessiner_ressource(x: float, emoji: String, nombre: String, couleur: Color,
		saut: float) -> float:
	var police := get_theme_font("font", &"Button")
	var taille := TAILLE_RESSOURCES
	# L'emoji en couleurs (sans contour : il a déjà son dessin).
	draw_string(police, Vector2(x, LIGNE_RESSOURCES), emoji, HORIZONTAL_ALIGNMENT_LEFT, -1, taille)
	x += police.get_string_size(emoji, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x + 5.0
	var largeur := police.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	var grossi := 1.0 + saut * 0.3
	# Le nombre grossit depuis son milieu.
	var milieu := Vector2(x + largeur / 2.0, LIGNE_RESSOURCES - taille * 0.35)
	draw_set_transform(milieu, 0.0, Vector2(grossi, grossi))
	var base := Vector2(-largeur / 2.0, taille * 0.35)
	_ecrire(police, base, nombre, -1.0, taille, couleur.lerp(Color.WHITE, saut * 0.5))
	draw_set_transform(Vector2.ZERO)
	return x + largeur


# Écrit un texte avec un contour sombre (pour bien le lire sur le jeu).
func _ecrire(police: Font, base: Vector2, texte: String, largeur: float, taille: int,
		couleur: Color, alignement := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string_outline(police, base, texte, alignement, largeur, taille, 5, COULEUR_CONTOUR)
	draw_string(police, base, texte, alignement, largeur, taille, couleur)
