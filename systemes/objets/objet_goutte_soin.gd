# objet_goutte_soin.gd
# Objet : à chaque soin reçu par le joueur (orbe d'eau, Sangsue, Coupe du vainqueur...),
# une goutte d'eau jaillit de lui et file vers l'ennemi le plus proche.
# Exemple : la « Source vive » (donnees/objets/source_vive.tres).
# La goutte est celle du statut Mouillé (sa « Scene Eclatement » et son « Attaque Eclatement »).
class_name ObjetGoutteSoin
extends Objet

## Le statut dont on reprend la goutte (Mouillé).
@export var statut: Statut
## L'ennemi visé doit être à moins de cette distance (sinon, pas de goutte).
@export var portee: float = 15.0
## Temps minimum (s) entre deux gouttes : un soin très fréquent (la Sangsue, à chaque
## brûlure) n'en crée pas des dizaines.
@export var intervalle_min: float = 0.3

# Le moment de la dernière goutte (en millisecondes depuis le lancement du jeu).
var derniere_goutte: int = -100000


func quand_soigne(joueur: Joueur, _montant: float) -> void:
	if statut == null or statut.scene_eclatement == null or statut.attaque_eclatement == null:
		return
	var maintenant := Time.get_ticks_msec()
	if maintenant - derniere_goutte < int(intervalle_min * 1000.0):
		return
	var cible := ennemi_le_plus_proche(joueur, portee)
	if cible == null:
		return
	derniere_goutte = maintenant
	# call_deferred : le soin arrive souvent pendant un calcul de collisions (une orbe
	# ramassée) ; on ajoute la goutte juste après, quand c'est permis.
	_lancer_goutte.call_deferred(joueur, cible)


func _lancer_goutte(joueur: Joueur, cible: Ennemi) -> void:
	if not is_instance_valid(joueur) or not is_instance_valid(cible):
		return
	var goutte := statut.scene_eclatement.instantiate() as ProjectileChercheur
	goutte.attaque = statut.attaque_eclatement
	goutte.source = joueur
	goutte.groupe_cibles = &"ennemis"
	goutte.delai = statut.delai_eclatement
	goutte.cible = cible
	joueur.get_parent().add_child(goutte)
	# Elle jaillit au-dessus du joueur, flotte un instant, puis fonce sur l'ennemi.
	goutte.global_position = joueur.global_position + Vector3(0.0, 1.6, 0.0)
	goutte.reset_physics_interpolation()
