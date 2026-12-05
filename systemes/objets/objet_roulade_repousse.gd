# objet_roulade_repousse.gd
# Objet de roulade : les ennemis que le joueur traverse en roulant sont repoussés
# sur les côtés (une seule fois chacun par roulade). La roulade peut aussi aller plus loin
# (ex. la « Roulade tempête » : 1,5 fois plus loin, depuis l'étape 203).
class_name ObjetRouladeRepousse
extends Objet

## Force de la poussée.
@export var force: float = 12.0
## Distance (m) à laquelle un ennemi est repoussé.
@export var rayon: float = 1.6
## La distance de la roulade est multipliée par ce nombre (1 = inchangée).
@export var multiplicateur_distance: float = 1.0
## La durée de la roulade est multipliée par ce nombre : en roulant un peu plus longtemps,
## elle ne va pas trop vite (1 = inchangée).
@export var multiplicateur_duree: float = 1.0


func appliquer(joueur: Joueur) -> void:
	# super() : d'abord ce que fait tout objet (il rejoint la liste des objets du joueur).
	super(joueur)
	joueur.roulade.distance *= multiplicateur_distance
	joueur.roulade.duree *= multiplicateur_duree


func pendant_roulade(joueur: Joueur, _delta: float) -> void:
	for noeud in joueur.get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi == null or ennemi in joueur.roulade.deja_touches:
			continue
		var ecart := ennemi.global_position - joueur.global_position
		ecart.y = 0.0
		if ecart.length() <= rayon:
			joueur.roulade.deja_touches.append(ennemi)
			ennemi.repousser(ecart.normalized() * force, joueur)
