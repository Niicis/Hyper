# amelioration_statut_deplacement.gd
# Amélioration : chaque ennemi que le joueur déplace (repoussé ou attiré) pose un statut,
# sur le joueur et/ou sur cet ennemi.
# Exemples : « Vent arrière » (le joueur va plus vite), « Coupe-vent » (l'ennemi est Fragilisé).
class_name AmeliorationStatutDeplacement
extends Amelioration

## Le statut reçu par le joueur (vide = aucun). Ex. Vent arrière.
@export var statut_joueur: Statut
## Le statut posé sur l'ennemi déplacé (vide = aucun). Ex. Fragilisé.
@export var statut_ennemi: Statut


func quand_ennemi_deplace(joueur: Joueur, ennemi: Ennemi) -> void:
	if statut_joueur != null:
		joueur.statuts.appliquer(statut_joueur, joueur)
	if statut_ennemi != null and ennemi.etat != Ennemi.Etat.MORT:
		ennemi.statuts.appliquer(statut_ennemi, joueur)
