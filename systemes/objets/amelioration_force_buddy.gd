# amelioration_force_buddy.gd
# Carte « Complicité » de l'élément neutre (étape 270, demande du 11/12/2026) : Buddy gagne
# « part_par_niveau » (0,5 %) d'attaque par niveau neutre ⭐ du joueur (niveau 40 : + 20 %).
# Elle n'est proposée qu'à partir du niveau neutre 25, et il faut avoir pris la carte « Buddy ! »
# (prérequis écrits dans la fiche donnees/bonus/complicite.tres).
# Buddy la lit dans facteur_degats() (via AmeliorationBuddy.force()) : ses coups, ses sorts et
# ses pouvoirs suivent.
class_name AmeliorationForceBuddy
extends Amelioration

## L'attaque en plus de Buddy par niveau neutre du joueur (0,005 = + 0,5 %).
@export var part_par_niveau: float = 0.005


# Le multiplicateur des dégâts de Buddy donné par cette carte (1 si le joueur ne l'a pas).
# « static » : AmeliorationForceBuddy.facteur(joueur).
static func facteur(joueur: Joueur) -> float:
	var part := 0.0
	for objet in joueur.objets:
		var carte := objet as AmeliorationForceBuddy
		if carte != null:
			part += carte.part_par_niveau
	if part <= 0.0:
		return 1.0
	return 1.0 + part * Bonus.niveau_neutre(joueur)
