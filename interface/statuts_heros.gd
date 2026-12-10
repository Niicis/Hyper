class_name StatutsHeros
extends Control
## Les bonus et malus du HÉROS, en petits carrés de couleur (étape 249, demande du 10/12/2026),
## en haut à gauche, sous la ligne des images par seconde (CompteurImages) :
## - 1re ligne : les BONUS (Fureur, Vent arrière, Régénération...) ;
## - 2e ligne : les MALUS (Brûlure, Gelure, Étourdi, Anti-soin...), voir Statut.est_un_malus().
## Chaque carré a la couleur du statut ; le nombre de cumuls est écrit dessus (s'il y en a
## plusieurs) ; il se vide par le haut avec le temps qui reste, et clignote juste avant la fin.
## (Avant, leurs noms étaient écrits au-dessus de la tête du héros : Statuts.textes_au_dessus.)
## Nœud du HUD : il trouve lui-même le héros (groupe « joueur »). Tout est dessiné dans _draw().

const COTE: float = 16.0
const ECART: float = 4.0
## Où il se place : sous la ligne des images par seconde si elle est affichée, sinon à sa place.
const HAUT_SOUS_COMPTEUR: float = 136.0
const HAUT_SANS_COMPTEUR: float = 110.0
const GAUCHE: float = 12.0
## Il clignote quand il reste moins de tant de secondes.
const FIN_PROCHE: float = 1.0
const COULEUR_CADRE: Color = Color(0.03, 0.02, 0.04, 0.9)

var joueur: Joueur = null
var _temps: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Options.options_changees.connect(_se_placer)
	_se_placer()


func _se_placer() -> void:
	var haut := HAUT_SOUS_COMPTEUR if Options.compteur_images else HAUT_SANS_COMPTEUR
	position = Vector2(GAUCHE, haut)
	size = Vector2(320.0, COTE * 2.0 + ECART)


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
	var nombre_bonus := 0
	var nombre_malus := 0
	for valeur: Variant in joueur.statuts.actifs.values():
		var actif := valeur as Statuts.StatutActif
		if actif == null or actif.statut == null:
			continue
		var ligne := 0
		var rang := nombre_bonus
		if actif.statut.est_un_malus():
			ligne = 1
			rang = nombre_malus
			nombre_malus += 1
		else:
			nombre_bonus += 1
		var coin := Vector2(rang * (COTE + ECART), ligne * (COTE + ECART))
		_dessiner_carre(Rect2(coin, Vector2.ONE * COTE), actif, police)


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
