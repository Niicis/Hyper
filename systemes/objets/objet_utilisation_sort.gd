# objet_utilisation_sort.gd
# Objet : le sort du joueur gagne des utilisations d'affilée (ex. le « Parchemin d'écho »,
# donnees/objets/parchemin_d_echo.tres : +1). Seulement pour les sorts OFFENSIFS
# (boule de feu, bourrasque, torrent...) : un sort d'amélioration (Surcharge) n'en profite pas.
# Si le joueur change de sort, le bonus suit : il vaut pour tout nouveau sort offensif.
class_name ObjetUtilisationSort
extends Objet

## Utilisations ajoutées aux sorts offensifs.
@export var utilisations: int = 1


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	joueur.lanceur_sort.ajouter_utilisations(utilisations)


# Proposé seulement si le sort actuel est offensif (sinon il ne servirait à rien).
func est_disponible(joueur: Joueur) -> bool:
	if not super(joueur):
		return false
	var sort := joueur.lanceur_sort.sort
	return sort != null and sort.est_offensif()
