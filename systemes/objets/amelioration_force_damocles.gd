# amelioration_force_damocles.gd
# Carte « Épée de Damoclès 2 » de l'élément neutre (étape 276, demande du 11/12/2026) : les
# épées de Damoclès font « part_par_niveau » (1 %) de dégâts en plus par niveau neutre ⭐ du
# joueur (niveau 30 : + 30 %). Il faut la carte « Épée de Damoclès » et le niveau neutre 20
# (prérequis écrits dans la fiche donnees/bonus/epee_de_damocles_2.tres).
# Toutes les épées du joueur suivent, aussi celles de Buddy (évolution Puissance) :
# EpeeDamocles.suspendre() lit facteur() au moment où l'épée apparaît.
class_name AmeliorationForceDamocles
extends Amelioration

## Les dégâts en plus des épées par niveau neutre du joueur (0,01 = + 1 %).
@export var part_par_niveau: float = 0.01


# Le multiplicateur des dégâts des épées de Damoclès donné par cette carte (1 sans elle).
# « static » : AmeliorationForceDamocles.facteur(joueur).
static func facteur(joueur: Joueur) -> float:
	if not is_instance_valid(joueur):
		return 1.0
	var part := 0.0
	for objet in joueur.objets:
		var carte := objet as AmeliorationForceDamocles
		if carte != null:
			part += carte.part_par_niveau
	if part <= 0.0:
		return 1.0
	return 1.0 + part * Bonus.niveau_neutre(joueur)
