# objet_degats_contre_statut.gd
# Objet : tes coups font plus de dégâts aux ennemis qui portent un statut.
# Exemple : le « Coup de grâce » (donnees/objets/coup_de_grace.tres) : dégâts × 2 sur les
# ennemis étourdis (étape 175).
# Le multiplicateur est rangé chez le joueur (Joueur.multiplicateurs_contre_statut) et lu par
# l'ennemi touché (Ennemi._multiplicateur_degats_recus).
class_name ObjetDegatsContreStatut
extends Objet

## Le statut que l'ennemi doit porter (ex. Étourdi).
@export var statut: Statut
## Les dégâts des coups sont multipliés par ce nombre (2 = deux fois plus).
@export var multiplicateur: float = 2.0


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	if statut == null:
		return
	var avant := float(joueur.multiplicateurs_contre_statut.get(statut.tag, 1.0))
	joueur.multiplicateurs_contre_statut[statut.tag] = avant * multiplicateur
