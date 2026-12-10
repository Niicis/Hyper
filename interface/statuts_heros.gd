class_name StatutsHeros
extends Control
## Les bonus et malus du HÉROS, en petits carrés de couleur (étape 249, demande du 10/12/2026),
## en haut, À DROITE DE LA BARRE DE VIE du héros (étape 250 ; avant : sous les images par seconde) :
## - 1re ligne : les BONUS (Fureur, Vent arrière, Régénération...) ;
## - 2e ligne : les MALUS (Brûlure, Gelure, Étourdi, Anti-soin...), voir Statut.est_un_malus().
## S'il y en a trop pour la place (bouton Pause du tactile, barre des boss), une ligne continue
## en dessous (les bonus d'abord, puis les malus).
## Chaque carré a la couleur du statut ; le nombre de cumuls est écrit dessus (s'il y en a
## plusieurs) ; il se vide par le haut avec le temps qui reste, et clignote juste avant la fin.
## (Avant, leurs noms étaient écrits au-dessus de la tête du héros : Statuts.textes_au_dessus.)
## Nœud du HUD : il trouve lui-même le héros (groupe « joueur »). Tout est dessiné dans _draw().

const COTE: float = 16.0
const ECART: float = 4.0
## Où il se place : juste à droite de la barre de vie de la plaque du héros (PlaqueJoueur :
## plaque à 12 px du bord, barre de vie de x = 50 à 312 et de y = 20 à 48 dans la plaque),
## les deux lignes centrées sur la hauteur de la barre.
const GAUCHE: float = 12.0 + 312.0 + 8.0
const HAUT: float = 12.0 + 34.0 - COTE - ECART / 2.0
## Marge à droite de l'écran ; sur un écran tactile, la place du bouton Pause (rond « II »).
const MARGE_DROITE: float = 12.0
const MARGE_DROITE_TACTILE: float = 84.0
## Il clignote quand il reste moins de tant de secondes.
const FIN_PROCHE: float = 1.0
const COULEUR_CADRE: Color = Color(0.03, 0.02, 0.04, 0.9)

var joueur: Joueur = null
var _temps: float = 0.0
## La barre des boss du HUD (sur un grand écran, elle est sur la même hauteur : on s'arrête avant).
var _barre_boss: Control = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barre_boss = get_parent().get_node_or_null(^"BarreBoss") as Control
	# Différé : la nouvelle taille de l'écran est alors bien connue.
	Ecran.disposition_changee.connect(_se_placer, CONNECT_DEFERRED)
	_se_placer()


func _se_placer() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(GAUCHE, HAUT)
	size = Vector2(maxf(_fin_de_ligne() - GAUCHE, COTE), COTE * 4.0 + ECART * 3.0)


# Jusqu'où une ligne de carrés peut aller (x à l'écran).
func _fin_de_ligne() -> float:
	var marge := MARGE_DROITE_TACTILE if Ecran.tactile else MARGE_DROITE
	var fin := Ecran.largeur() - marge
	# La barre des boss, quand elle est montrée à la même hauteur (grand écran).
	if _barre_boss != null and _barre_boss.visible and _barre_boss.position.y < HAUT + COTE * 2.0:
		fin = minf(fin, _barre_boss.position.x - ECART * 2.0)
	return fin


# Combien de carrés tiennent sur une ligne (au moins un).
func _carres_par_ligne() -> int:
	return maxi(floori((_fin_de_ligne() - GAUCHE + ECART) / (COTE + ECART)), 1)


func _process(_delta: float) -> void:
	_temps = Time.get_ticks_msec() / 1000.0
	if not is_instance_valid(joueur):
		joueur = _trouver_le_heros()
	queue_redraw()


# Le héros de ce joueur (pas une doublure de coéquipier : elles ne sont pas des Joueur).
func _trouver_le_heros() -> Joueur:
	for noeud in get_tree().get_nodes_in_group(&"joueur"):
		if noeud is Joueur:
			return noeud as Joueur
	return null


func _draw() -> void:
	if not is_instance_valid(joueur) or joueur.statuts == null:
		return
	var police := get_theme_font("font", &"Button")
	var bonus: Array[Statuts.StatutActif] = []
	var malus: Array[Statuts.StatutActif] = []
	for valeur: Variant in joueur.statuts.actifs.values():
		var actif := valeur as Statuts.StatutActif
		if actif == null or actif.statut == null:
			continue
		if actif.statut.est_un_malus():
			malus.append(actif)
		else:
			bonus.append(actif)
	var par_ligne := _carres_par_ligne()
	# Les malus commencent sur la ligne qui suit la dernière ligne des bonus (la 2e en général).
	var lignes_bonus := maxi(ceili(bonus.size() / float(par_ligne)), 1)
	_dessiner_les_carres(bonus, 0, par_ligne, police)
	_dessiner_les_carres(malus, lignes_bonus, par_ligne, police)


# Une suite de carrés, à partir de la ligne « premiere_ligne », « par_ligne » par ligne.
func _dessiner_les_carres(
	liste: Array[Statuts.StatutActif], premiere_ligne: int, par_ligne: int, police: Font
) -> void:
	for rang in liste.size():
		var ligne := premiere_ligne + floori(rang / float(par_ligne))
		var coin := Vector2((rang % par_ligne) * (COTE + ECART), ligne * (COTE + ECART))
		_dessiner_carre(Rect2(coin, Vector2.ONE * COTE), liste[rang], police)


func _dessiner_carre(carre: Rect2, actif: Statuts.StatutActif, police: Font) -> void:
	var couleur := actif.statut.couleur
	# Bientôt fini : il clignote.
	if actif.temps_restant < FIN_PROCHE and sin(_temps * 18.0) < 0.0:
		couleur.a = 0.35
	draw_rect(carre.grow(1.5), COULEUR_CADRE)
	draw_rect(carre, Color(couleur.darkened(0.6), couleur.a))
	# La part de temps restant : le carré se vide par le haut.
	var duree := maxf(actif.statut.duree, actif.temps_restant)
	var part := clampf(actif.temps_restant / maxf(duree, 0.01), 0.0, 1.0)
	var hauteur := carre.size.y * part
	draw_rect(Rect2(carre.position.x, carre.end.y - hauteur, carre.size.x, hauteur), couleur)
	if actif.statut.cumuls_max > 1 and actif.cumuls > 1:
		var base := Vector2(carre.position.x, carre.end.y - 3.0)
		var texte := str(actif.cumuls)
		draw_string_outline(police, base, texte, HORIZONTAL_ALIGNMENT_CENTER, carre.size.x, 12, 4,
			COULEUR_CADRE)
		draw_string(police, base, texte, HORIZONTAL_ALIGNMENT_CENTER, carre.size.x, 12, Color.WHITE)
