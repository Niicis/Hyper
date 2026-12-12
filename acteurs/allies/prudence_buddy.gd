# prudence_buddy.gd
# La PRUDENCE de Buddy (étape 247, demande du 08/12/2026) : quand il n'a plus beaucoup de vie,
# il continue à se battre, mais avec plus d'attention :
# - un ennemi tout près va frapper (il prépare ou porte son attaque) : Buddy s'écarte (il recule ;
#   contre un tireur qui le vise, il fait un pas de côté), puis revient frapper quand l'ennemi
#   a fini son attaque (il « récupère » : c'est le bon moment) ;
# - après son combo, il recule un peu au lieu de rester collé à l'ennemi, et sa pause dure plus
#   longtemps ;
# - il choisit plutôt un ennemi déjà blessé (pour l'achever), et évite celui qui attaque.
# Il redevient hardi quand sa vie remonte (soin du Fouet de l'Osa, retour après un K.O....).
# Ce petit script ne bouge pas Buddy lui-même : il lui dit QUOI faire (où aller, qui viser).
# « RefCounted » : un simple objet de données (pas un nœud de la scène).
class_name PrudenceBuddy
extends RefCounted

## Sous cette part de sa vie (0,35 = 35 %), il devient prudent ; au-dessus de la 2e, il redevient
## hardi (deux seuils différents : il ne change pas d'avis à chaque petit coup).
const PART_VIE_PRUDENT: float = 0.35
const PART_VIE_HARDI: float = 0.55
## Marge (m) ajoutée à la portée de l'attaque d'un ennemi : en deçà, Buddy s'écarte.
const MARGE_MENACE: float = 1.5
## Il ne regarde pas les attaques des ennemis plus loin que ça (m).
const DISTANCE_MENACE_MAX: float = 7.0
## Un tireur qui le vise compte comme une menace jusqu'à cette distance (m).
const DISTANCE_TIREUR: float = 12.0
## Il s'écarte de cette distance (m) à chaque fois.
const DISTANCE_FUITE: float = 3.0
## Pendant sa pause après un combo, il se tient à cette distance (m) de l'ennemi.
const DISTANCE_ATTENTE: float = 2.8
## Sa pause après un combo est multipliée par ce nombre.
const FACTEUR_PAUSE: float = 1.8
## Choix de la cible : un ennemi qui attaque compte comme s'il était plus loin de ce nombre de
## mètres ; un ennemi en pleine forme, de ce nombre de mètres × sa part de vie.
const DETOUR_ENNEMI_QUI_ATTAQUE: float = 5.0
const DETOUR_ENNEMI_EN_FORME: float = 4.0
const COULEUR: Color = Color(0.6, 0.85, 1.0)

## Vrai quand Buddy est prudent.
var active: bool = false


# À chaque image : devient-il prudent (vie basse), ou redevient-il hardi (vie remontée) ?
func mettre_a_jour(buddy: Buddy) -> void:
	var part := buddy.vie / maxf(buddy.vie_max, 1.0)
	if not active and part < PART_VIE_PRUDENT:
		active = true
		ChiffreDegats.afficher_texte(buddy, "Prudence !", COULEUR)
	elif active and part > PART_VIE_HARDI:
		active = false


# L'ennemi le plus proche qui va frapper Buddy (il prépare ou porte une attaque qui peut
# l'atteindre) ; null s'il n'y en a pas.
func menace(buddy: Buddy) -> Ennemi:
	var plus_proche: Ennemi = null
	var distance_min := INF
	for noeud in buddy.get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi == null or not _va_frapper(ennemi):
			continue
		var distance := buddy.global_position.distance_to(ennemi.global_position)
		if distance < _portee_dangereuse(ennemi, buddy) and distance < distance_min:
			plus_proche = ennemi
			distance_min = distance
	return plus_proche


# Le point où il se met à l'abri de cet ennemi : en reculant (à l'opposé de l'ennemi) ; contre
# un tireur, en s'écartant sur le côté (hors de sa ligne de tir), du côté du joueur.
func point_d_abri(buddy: Buddy, danger: Ennemi) -> Vector3:
	var fuite := buddy.global_position - danger.global_position
	fuite.y = 0.0
	if fuite.length() < 0.01:
		fuite = Vector3.BACK
	fuite = fuite.normalized()
	if _est_un_tireur(danger):
		# cross() : une direction à angle droit (sur le côté), d'un côté ou de l'autre.
		var cote := fuite.cross(Vector3.UP)
		var vers_joueur := buddy.joueur.global_position - buddy.global_position
		fuite = cote if cote.dot(vers_joueur) >= 0.0 else -cote
	return buddy.global_position + fuite * DISTANCE_FUITE


# Pour choisir sa cible (le plus petit score gagne) : la distance, et s'il est prudent, un
# détour pour un ennemi qui attaque ou en pleine forme (il préfère achever un blessé).
func score_cible(ennemi: Ennemi, distance: float) -> float:
	if not active:
		return distance
	var score := distance
	if _va_frapper(ennemi):
		score += DETOUR_ENNEMI_QUI_ATTAQUE
	var vie := ennemi.points_de_vie
	if vie != null:
		score += DETOUR_ENNEMI_EN_FORME * clampf(vie.actuels / maxf(vie.maximum, 1.0), 0.0, 1.0)
	return score


# L'ennemi prépare ou porte son attaque.
func _va_frapper(ennemi: Ennemi) -> bool:
	if ennemi.attaque_en_cours == null:
		return false
	return ennemi.etat == Ennemi.Etat.PREPARATION or ennemi.etat == Ennemi.Etat.ACTIVE


# Jusqu'où l'attaque en cours de cet ennemi est dangereuse pour Buddy (0 = pas du tout) :
# un tireur, seulement s'il le vise ; sinon, la portée de son coup (ou de son explosion).
func _portee_dangereuse(ennemi: Ennemi, buddy: Buddy) -> float:
	if _est_un_tireur(ennemi):
		return DISTANCE_TIREUR if ennemi.cible == buddy else 0.0
	var attaque := ennemi.attaque_en_cours
	var portee := maxf(attaque.portee, attaque.rayon_explosion) + MARGE_MENACE
	return minf(portee, DISTANCE_MENACE_MAX)


func _est_un_tireur(ennemi: Ennemi) -> bool:
	return ennemi.attaque_en_cours != null and ennemi.attaque_en_cours.scene_projectile != null
