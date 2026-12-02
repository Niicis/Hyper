# amelioration_statut_roulade.gd
# Amélioration : après chaque roulade, le joueur reçoit un statut pendant quelques secondes.
# Exemple : « Élan » (donnees/statuts/elan.tres : +15 % de vitesse pendant 2 s).
class_name AmeliorationStatutRoulade
extends Amelioration

## Le statut reçu. Sa durée (dans son fichier) compte à partir de la FIN de la roulade.
@export var statut: Statut


func debut_roulade(joueur: Joueur) -> void:
	if statut == null:
		return
	# On ajoute la durée de la roulade : le statut dure encore « statut.duree » après elle.
	var duree_roulade := joueur.roulade.duree / maxf(joueur.roulade.rapidite, 0.01)
	joueur.statuts.appliquer(statut, joueur, null, 1, duree_roulade)
