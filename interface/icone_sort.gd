class_name IconeSort
extends Control
## En bas à droite de l'écran (clavier, souris, manette) : le sort du joueur dans un
## médaillon rond, avec son emoji. Pendant la recharge, une part sombre diminue et les
## secondes restantes s'affichent ; quand le sort est de nouveau prêt, un anneau de
## lumière s'élargit. Avec plusieurs utilisations, un petit rond par utilisation.
## À gauche du médaillon : le nom du sort et les touches pour le lancer.
## (Au tactile, le sort est sur son bouton : voir CommandesTactiles.)
## Le HUD l'appelle avec brancher(lanceur).

const RAYON: float = 32.0
const TOUCHES: String = "L · molette · RB"
const COULEUR_FOND: Color = Color(0.07, 0.06, 0.09, 0.9)
const COULEUR_OR_CADRE: Color = Color(0.72, 0.57, 0.25)
const COULEUR_DORE: Color = Color(0.95, 0.81, 0.42)
const COULEUR_RECHARGE: Color = Color(0.0, 0.0, 0.0, 0.62)
const COULEUR_AIDE: Color = Color(0.78, 0.74, 0.66)
const COULEUR_CONTOUR: Color = Color(0.03, 0.02, 0.04, 0.9)
## Durée de l'anneau de lumière quand le sort redevient prêt (en secondes).
const DUREE_ECLAT: float = 0.45

var lanceur: LanceurSort = null

var _pret: bool = true
var _eclat: float = 0.0
var _dernier_instant: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dernier_instant = Time.get_ticks_msec() / 1000.0


func brancher(nouveau_lanceur: LanceurSort) -> void:
	lanceur = nouveau_lanceur
	_pret = _est_pret()


func _process(_delta: float) -> void:
	# En temps réel : le jeu peut être ralenti (Ressenti).
	var maintenant := Time.get_ticks_msec() / 1000.0
	var dt := clampf(maintenant - _dernier_instant, 0.0, 0.1)
	_dernier_instant = maintenant
	var pret := _est_pret()
	if pret and not _pret:
		_eclat = 1.0
	_pret = pret
	_eclat = maxf(_eclat - dt / DUREE_ECLAT, 0.0)
	queue_redraw()


func _est_pret() -> bool:
	return lanceur != null and lanceur.sort != null and lanceur.charges > 0


func _draw() -> void:
	var police := get_theme_font("font", &"Button")
	var centre := Vector2(size.x - RAYON - 6.0, size.y - RAYON - 6.0)
	if lanceur == null or lanceur.sort == null:
		_ecrire(police, Vector2(0.0, centre.y + 6.0), "Aucun sort", centre.x + RAYON, 18,
			COULEUR_AIDE, HORIZONTAL_ALIGNMENT_RIGHT)
		return
	var sort := lanceur.sort
	# L'anneau de lumière : il grandit et s'efface quand le sort redevient prêt.
	if _eclat > 0.0:
		var rayon_eclat := RAYON + (1.0 - _eclat) * 26.0
		draw_arc(centre, rayon_eclat, 0.0, TAU, 48, Color(sort.couleur, _eclat), 4.0, true)
	# Le médaillon : un disque sombre teinté de la couleur du sort, bordé d'or.
	draw_circle(centre, RAYON + 3.0, COULEUR_FOND)
	draw_circle(centre, RAYON, sort.couleur.darkened(0.7))
	draw_circle(centre, RAYON * 0.72, Color(sort.couleur.darkened(0.45), 0.6))
	var bordure := COULEUR_OR_CADRE.lerp(sort.couleur, 0.35)
	draw_arc(centre, RAYON, 0.0, TAU, 48, bordure.lerp(Color.WHITE, _eclat * 0.7), 2.5, true)
	# L'emoji du sort (sinon sa 1re lettre).
	var image := sort.icone if not sort.icone.is_empty() else sort.nom.left(1)
	draw_string(police, Vector2(centre.x - RAYON, centre.y + 11.0), image,
		HORIZONTAL_ALIGNMENT_CENTER, RAYON * 2.0, 30)
	if lanceur.charges <= 0:
		_dessiner_recharge(police, centre)
	_dessiner_charges(centre, sort.couleur)
	# À gauche : le nom (niveau et utilisations compris ; l'emoji est déjà dans le
	# médaillon), puis les touches.
	var nom := sort.nom if sort.niveau <= 1 else "%s niv. %d" % [sort.nom, sort.niveau]
	if lanceur.charges_max() > 1:
		nom += " ×%d" % lanceur.charges_max()
	var droite := centre.x - RAYON - 12.0
	_ecrire(police, Vector2(0.0, centre.y - 2.0), nom, droite, 20, sort.couleur.lerp(
		Color.WHITE, 0.25), HORIZONTAL_ALIGNMENT_RIGHT)
	_ecrire(get_theme_font("font"), Vector2(0.0, centre.y + 18.0), TOUCHES, droite, 14,
		COULEUR_AIDE, HORIZONTAL_ALIGNMENT_RIGHT)


# La recharge : une part sombre qui diminue (dans le sens des aiguilles d'une montre),
# et les secondes restantes au milieu.
func _dessiner_recharge(police: Font, centre: Vector2) -> void:
	var reste := 1.0 - lanceur.progression_recharge()
	if reste > 0.01:
		var points := PackedVector2Array([centre])
		var debut := -PI / 2.0
		for i in 33:
			points.append(centre + Vector2.from_angle(debut + TAU * reste * i / 32.0) * RAYON)
		draw_colored_polygon(points, COULEUR_RECHARGE)
	var secondes := lanceur.recharge_restante
	if secondes > 0.0:
		var texte := str(ceili(secondes)) if secondes >= 1.0 \
			else ("%.1f" % secondes).replace(".", ",")
		_ecrire(police, Vector2(centre.x - RAYON, centre.y + 8.0), texte, RAYON * 2.0, 22,
			Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


# Un petit rond par utilisation (plein si elle est prête), au-dessus du médaillon.
# Rien s'il n'y a qu'une seule utilisation.
func _dessiner_charges(centre: Vector2, couleur: Color) -> void:
	var nombre := lanceur.charges_max()
	if nombre <= 1:
		return
	var ecart := 14.0
	var depart_x := centre.x - ecart * (nombre - 1) / 2.0
	var y := centre.y - RAYON - 11.0
	for i in nombre:
		var point := Vector2(depart_x + ecart * i, y)
		draw_circle(point, 5.5, COULEUR_FOND)
		if i < lanceur.charges:
			draw_circle(point, 4.0, couleur.lerp(Color.WHITE, 0.2))
		else:
			draw_arc(point, 4.0, 0.0, TAU, 16, couleur, 1.5, true)


# Écrit un texte avec un contour sombre (pour bien le lire sur le jeu).
func _ecrire(police: Font, base: Vector2, texte: String, largeur: float, taille: int,
		couleur: Color, alignement := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string_outline(police, base, texte, alignement, largeur, taille, 5, COULEUR_CONTOUR)
	draw_string(police, base, texte, alignement, largeur, taille, couleur)
