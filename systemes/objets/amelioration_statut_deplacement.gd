# amelioration_statut_deplacement.gd
# Amélioration : chaque ennemi que le joueur déplace (repoussé ou attiré) pose un statut,
# sur le joueur et/ou sur cet ennemi.
# Exemples : « Vent arrière » (le joueur va plus vite), « Coupe-vent » (l'ennemi est Fragilisé).
# Étape 255 : le statut du joueur peut ne venir que tous les N ennemis déplacés (Vent arrière : 5).
class_name AmeliorationStatutDeplacement
extends Amelioration

## Le statut reçu par le joueur (vide = aucun). Ex. Vent arrière.
@export var statut_joueur: Statut
## Le statut posé sur l'ennemi déplacé (vide = aucun). Ex. Fragilisé.
@export var statut_ennemi: Statut
## Le joueur reçoit son statut une fois tous les ... ennemis déplacés (1 = à chacun).
@export var deplacements_par_statut_joueur: int = 1


func quand_ennemi_deplace(joueur: Joueur, ennemi: Ennemi) -> void:
	if statut_joueur != null and _assez_de_deplacements(joueur):
		joueur.statuts.appliquer(statut_joueur, joueur)
	if statut_ennemi != null and ennemi.etat != Ennemi.Etat.MORT:
		ennemi.statuts.appliquer(statut_ennemi, joueur)


# Compte les ennemis déplacés : vrai tous les « deplacements_par_statut_joueur ». Le compte est
# noté sur le joueur (pas sur la carte, partagée d'une partie à l'autre), sous un nom propre à
# cette carte (ex. « deplaces_vent_arriere »).
func _assez_de_deplacements(joueur: Joueur) -> bool:
	if deplacements_par_statut_joueur <= 1:
		return true
	var cle := StringName("deplaces_" + resource_path.get_file().get_basename())
	var nombre: int = int(joueur.get_meta(cle, 0)) + 1
	if nombre < deplacements_par_statut_joueur:
		joueur.set_meta(cle, nombre)
		return false
	joueur.set_meta(cle, 0)
	return true
