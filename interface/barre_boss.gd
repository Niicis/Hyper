class_name BarreBoss
extends Control
## La grande barre de vie d'un BOSS DE MONDE et de M le Maudit (étape 249, demande du 10/12/2026),
## en haut de l'écran, au milieu (juste sous la plaque du héros sur un écran étroit, en portrait).
## Étape 250 : montée (portrait), décalée à droite des carrés des statuts du héros (StatutsHeros)
## sur un grand écran, et plus jamais montée sans boss (au lancement, elle se vidait toute seule
## et ressemblait à une barre de chargement).
## Son nom au-dessus, la vie perdue laisse une traînée claire, et la barre passe au rouge vif
## (et bat) quand le boss entre en colère. Elle se vide puis s'efface quand il tombe.
## Nœud du HUD ; elle cherche elle-même le boss à montrer, toutes les INTERVALLE_RECHERCHE s :
## - un ennemi du groupe GROUPE (ex. un boss posé avec le menu des outils de la salle d'essai) ;
## - M le Maudit ;
## - un Boss dans la salle du boss du monde (pas ses invocations), même en coop (miroirs).
## Tout est dessiné dans _draw() (style de la plaque du héros : fond sombre, bordure dorée).

const GROUPE: StringName = &"barre_boss"
const INTERVALLE_RECHERCHE: float = 0.3
const HAUTEUR: float = 54.0
const LARGEUR_LARGE: float = 460.0
const HAUT_LARGE: float = 14.0
## Grand écran : elle commence au moins ici, pour laisser la place aux carrés des statuts
## du héros (StatutsHeros, à droite de sa barre de vie : 8 carrés au moins).
const GAUCHE_MIN_LARGE: float = \
	StatutsHeros.GAUCHE + 8.0 * (StatutsHeros.COTE + StatutsHeros.ECART) + 16.0
## Écran étroit : juste sous la plaque du héros (et sous la ligne des images par seconde si elle
## est affichée).
const HAUT_ETROIT: float = 110.0
const HAUT_ETROIT_SOUS_COMPTEUR: float = 136.0
const MARGE_ETROIT: float = 16.0
## À droite, sur un écran tactile : la place du bouton Pause (rond « II » en haut à droite).
const MARGE_DROITE_TACTILE: float = 84.0
const HAUTEUR_NOM: float = 22.0
const ATTENTE_TRAINEE: float = 0.35
const VITESSE_TRAINEE: float = 0.6
const DUREE_APPARITION: float = 0.35

const COULEUR_FOND: Color = Color(0.07, 0.06, 0.09, 0.9)
const COULEUR_OR_CADRE: Color = Color(0.72, 0.57, 0.25)
const COULEUR_NOM: Color = Color(0.95, 0.81, 0.42)
const COULEUR_VIE: Color = Color(0.62, 0.1, 0.14)
const COULEUR_COLERE: Color = Color(1.0, 0.18, 0.1)
const COULEUR_TRAINEE: Color = Color(1.0, 0.86, 0.6)
const COULEUR_CONTOUR: Color = Color(0.03, 0.02, 0.04, 0.9)

var boss: Ennemi = null
var _nom: String = ""
# Vides au départ : sans boss, rien à montrer (pleines, elles faisaient apparaître la barre).
var _part_vie: float = 0.0
var _part_trainee: float = 0.0
var _attente_trainee: float = 0.0
var _en_colere: bool = false
## 0 = cachée, 1 = toute visible (elle apparaît et s'efface en douceur).
var _apparition: float = 0.0
var _avant_recherche: float = 0.0
var _temps: float = 0.0
var _dernier_instant: float = 0.0
var _boite_fond: StyleBoxFlat = StyleBoxFlat.new()
var _boite_plein: StyleBoxFlat = StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boite_fond.bg_color = COULEUR_FOND
	_boite_fond.set_border_width_all(2)
	_boite_fond.border_color = COULEUR_OR_CADRE
	_boite_fond.set_corner_radius_all(6)
	_boite_fond.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	_boite_fond.shadow_size = 4
	_boite_plein.set_corner_radius_all(4)
	_dernier_instant = Time.get_ticks_msec() / 1000.0
	# Différé : la nouvelle taille de l'écran est alors bien connue.
	Ecran.disposition_changee.connect(_se_placer, CONNECT_DEFERRED)
	Options.options_changees.connect(_se_placer)
	_se_placer()
	visible = false


# En haut au milieu (un peu à droite s'il le faut, pour les carrés des statuts du héros) ;
# sur un écran étroit, toute la largeur, juste sous la plaque du héros.
func _se_placer() -> void:
	var largeur_ecran := Ecran.largeur()
	var gauche := largeur_ecran / 2.0 - LARGEUR_LARGE / 2.0
	var haut := HAUT_LARGE
	var droite := largeur_ecran - MARGE_ETROIT
	if Ecran.tactile:
		droite = largeur_ecran - MARGE_DROITE_TACTILE
	if Ecran.est_etroit():
		gauche = MARGE_ETROIT
		droite = largeur_ecran - MARGE_ETROIT
		haut = HAUT_ETROIT_SOUS_COMPTEUR if Options.compteur_images else HAUT_ETROIT
	else:
		gauche = maxf(gauche, GAUCHE_MIN_LARGE)
		droite = minf(gauche + LARGEUR_LARGE, droite)
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(gauche, haut)
	size = Vector2(maxf(droite - gauche, 100.0), HAUTEUR)


# Animée en temps réel (Engine.time_scale change avec le Ressenti des coups).
func _process(_delta: float) -> void:
	var instant := Time.get_ticks_msec() / 1000.0
	var pas := clampf(instant - _dernier_instant, 0.0, 0.1)
	_dernier_instant = instant
	_temps += pas
	_avant_recherche -= pas
	if _avant_recherche <= 0.0:
		_avant_recherche = INTERVALLE_RECHERCHE
		_chercher_le_boss()
	var vivant := is_instance_valid(boss) and not boss.points_de_vie.est_mort()
	if is_instance_valid(boss):
		var maximum := maxf(boss.points_de_vie.maximum, 1.0)
		_part_vie = clampf(boss.points_de_vie.actuels / maximum, 0.0, 1.0)
		_en_colere = boss is Boss and (boss as Boss).en_colere
	elif _apparition > 0.0:
		_part_vie = 0.0
	# La traînée claire attend un peu, puis rattrape la vie.
	if _part_trainee > _part_vie:
		_attente_trainee -= pas
		if _attente_trainee <= 0.0:
			_part_trainee = maxf(_part_trainee - VITESSE_TRAINEE * pas, _part_vie)
	else:
		_part_trainee = _part_vie
		_attente_trainee = ATTENTE_TRAINEE
	# Elle apparaît avec le boss ; une fois la traînée vidée (boss vaincu), elle s'efface.
	# Jamais sans boss : la traînée ne la garde que si elle était déjà montrée.
	var voulue := 1.0 if vivant or (_apparition > 0.0 and _part_trainee > 0.001) else 0.0
	_apparition = move_toward(_apparition, voulue, pas / DUREE_APPARITION)
	visible = _apparition > 0.0
	modulate.a = _apparition
	if visible:
		queue_redraw()


# Le boss à montrer : on garde celui qu'on a tant qu'il vit ; sinon on en cherche un nouveau.
func _chercher_le_boss() -> void:
	if is_instance_valid(boss) and not boss.points_de_vie.est_mort():
		return
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi != null and not ennemi.points_de_vie.est_mort() and _est_a_montrer(ennemi):
			boss = ennemi
			_nom = ennemi.nom_bestiaire
			if ennemi is Boss and (ennemi as Boss).nom_annonce != "":
				_nom = (ennemi as Boss).nom_annonce
			_part_vie = 1.0
			_part_trainee = 1.0
			return


func _est_a_montrer(ennemi: Ennemi) -> bool:
	return montre_le_boss(ennemi)


## Cet ennemi a-t-il droit à la grande barre ? (Lu aussi par BarreVieEnnemi : alors pas de
## petite barre au-dessus de lui.)
static func montre_le_boss(ennemi: Ennemi) -> bool:
	if ennemi.is_in_group(GROUPE) or ennemi is Maudit:
		return true
	if not ennemi is Boss or ennemi.is_in_group(&"invocations"):
		return false
	var salle := ennemi.get_tree().get_first_node_in_group(Salle.GROUPE) as Salle
	return salle != null and salle.salle_du_boss


func _draw() -> void:
	var police := get_theme_font("font", &"Button")
	# Le nom du boss, centré au-dessus de la barre.
	var base_nom := Vector2(0.0, HAUTEUR_NOM - 4.0)
	draw_string_outline(police, base_nom, _nom, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, 5,
		COULEUR_CONTOUR)
	draw_string(police, base_nom, _nom, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, COULEUR_NOM)
	# La barre : fond sombre bordé d'or (qui bat en rouge pendant la colère), traînée, vie.
	var cadre := Rect2(0.0, HAUTEUR_NOM + 2.0, size.x, HAUTEUR - HAUTEUR_NOM - 4.0)
	var battement := 0.5 + 0.5 * sin(_temps * 6.0) if _en_colere else 0.0
	_boite_fond.border_color = COULEUR_OR_CADRE.lerp(COULEUR_COLERE, battement)
	draw_style_box(_boite_fond, cadre)
	var interieur := cadre.grow(-3.0)
	if _part_trainee > 0.001:
		_remplir(interieur, _part_trainee, COULEUR_TRAINEE)
	if _part_vie > 0.001:
		var couleur := COULEUR_COLERE.lerp(Color.WHITE, battement * 0.15) if _en_colere \
			else COULEUR_VIE
		var rempli := _remplir(interieur, _part_vie, couleur)
		# Le reflet : une bande claire sur le haut de la barre.
		draw_rect(Rect2(rempli.position, Vector2(rempli.size.x, 4.0)), Color(1, 1, 1, 0.16))
	# Le pourcentage de vie restant, au milieu.
	var texte := "%d %%" % ceili(_part_vie * 100.0)
	var base := Vector2(0.0, cadre.end.y - 7.0)
	draw_string_outline(police, base, texte, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, 4,
		COULEUR_CONTOUR)
	draw_string(police, base, texte, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color.WHITE)


func _remplir(interieur: Rect2, part: float, couleur: Color) -> Rect2:
	_boite_plein.bg_color = couleur
	var rempli := Rect2(interieur.position, Vector2(interieur.size.x * part, interieur.size.y))
	draw_style_box(_boite_plein, rempli)
	return rempli
