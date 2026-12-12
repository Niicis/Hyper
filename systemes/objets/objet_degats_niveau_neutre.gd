# objet_degats_niveau_neutre.gd
# Objet NEUTRE (étape 269, demande du 11/12/2026) : les coups du joueur font « part_par_niveau »
# (1 %) de dégâts en plus par niveau de l'élément neutre ⭐ (Bonus.niveau_neutre : le nombre de
# cartes neutres prises). Ex. niveau neutre 20 : + 20 %. Il grandit donc au fil de la partie.
# Tous les coups du joueur : arme, sorts, projectiles (Joueur.preparer_coup appelle modifier_coup
# pour chacun d'eux). Fichier : donnees/objets/talisman_etoile.tres.
class_name ObjetDegatsNiveauNeutre
extends Objet

## Dégâts en plus par niveau neutre (0,01 = + 1 %).
@export var part_par_niveau: float = 0.01


func modifier_coup(joueur: Joueur, coup: Coup, _partie: int, _numero: int) -> void:
	coup.degats *= 1.0 + part_par_niveau * Bonus.niveau_neutre(joueur)
