# shuriken_revenant.gd
# La « Lune revenante », un coup de l'arme de jet (étape 243, demande du 08/12/2026) : un grand
# shuriken en croissant de lune qui revient comme un boomerang.
# - À l'ALLER, il traverse les ennemis (chacun n'est touché qu'une fois) et ralentit en arrivant
#   au bout de sa portée. Contre un mur ou un pilier, il fait demi-tour tout de suite.
# - Au RETOUR, il revient vers le joueur (il le suit s'il bouge) en passant au-dessus des murs,
#   et chaque ennemi peut être touché une seconde fois.
# - Si le joueur le RATTRAPE (il arrive sur lui), le joueur reçoit « Statut Rattrape » (la Lune
#   rattrapée : ses attaques vont plus vite pendant un court moment).
# « extends Projectile » : il en reprend les coups (dégâts, objets du joueur) et la traînée.
class_name ShurikenRevenant
extends Projectile

# Il reprend de la vitesse en revenant pendant ce temps (s).
const DUREE_ELAN_RETOUR: float = 0.4

## Le statut donné au joueur qui rattrape le shuriken (la Lune rattrapée).
@export var statut_rattrape: Statut
## Sa vitesse au bout de l'aller, en part de sa vitesse normale : il ralentit avant de revenir.
@export_range(0.05, 1.0) var vitesse_au_bout: float = 0.3
## Sa vitesse au retour, en part de sa vitesse normale.
@export var facteur_retour: float = 1.3
## Distance (m) à laquelle le joueur le rattrape.
@export var distance_rattrape: float = 1.0
## Durée (s) du retour au plus : ensuite, il disparaît (joueur trop loin...).
@export var duree_retour_max: float = 3.0

# Vrai quand il a fait demi-tour.
var revient: bool = false
var temps_retour: float = 0.0


# Remplace celle du Projectile : l'aller, puis le retour.
func _physics_process(delta: float) -> void:
	_allumer_la_trainee()
	_faire_tourner_la_forme(delta)
	if revient:
		_revenir(delta)
	else:
		_partir(delta)


func _partir(delta: float) -> void:
	# « avancement » : 0 au départ, 1 au bout de la portée. Il ralentit de plus en plus
	# (au carré : surtout à la fin), comme un boomerang qui va tourner.
	var avancement := clampf(distance_parcourue / maxf(attaque.portee_projectile, 0.1), 0.0, 1.0)
	var vitesse := attaque.vitesse_projectile * lerpf(1.0, vitesse_au_bout, avancement * avancement)
	var pas := vitesse * delta
	global_position += direction * pas
	distance_parcourue += pas
	if distance_parcourue >= attaque.portee_projectile:
		_faire_demi_tour()


func _faire_demi_tour() -> void:
	revient = true
	temps_retour = 0.0
	# Au retour, chaque ennemi peut être touché une seconde fois.
	deja_touches.clear()
	# Ceux sur lesquels il se trouve déjà ne « rentrent » pas de nouveau : on les touche ici.
	for corps in get_overlapping_bodies():
		_quand_un_corps_entre(corps)


func _revenir(delta: float) -> void:
	temps_retour += delta
	var joueur := source as Joueur
	if joueur == null or not is_instance_valid(joueur) or joueur.est_mort \
			or temps_retour >= duree_retour_max:
		_disparaitre()
		return
	var arrivee := joueur.global_position + Vector3(0.0, CombatJoueur.HAUTEUR_TIR, 0.0)
	var vers := arrivee - global_position
	if vers.length() <= distance_rattrape:
		_etre_rattrape(joueur)
		return
	direction = vers.normalized()
	var reprise := clampf(temps_retour / DUREE_ELAN_RETOUR, 0.0, 1.0)
	var elan := lerpf(vitesse_au_bout, facteur_retour, reprise)
	global_position += direction * attaque.vitesse_projectile * elan * delta


# Remplace celle du Projectile : il traverse les ennemis et ne s'arrête jamais sur eux.
func _quand_un_corps_entre(corps: Node3D) -> void:
	if corps == source or corps in deja_touches:
		return
	if _est_une_cible(corps):
		deja_touches.append(corps)
		_toucher(corps, direction)
	elif Projectile.est_un_obstacle(corps) and not revient:
		# Un mur, un pilier : demi-tour tout de suite (au retour, il passe au-dessus).
		_faire_demi_tour()


# Le joueur l'a rattrapé : il gagne la Lune rattrapée (attaques plus rapides).
func _etre_rattrape(joueur: Joueur) -> void:
	if statut_rattrape != null:
		joueur.statuts.appliquer(statut_rattrape, joueur)
		ChiffreDegats.afficher_texte(joueur, "Rattrapée !", attaque.couleur_affichee())
	_disparaitre()
