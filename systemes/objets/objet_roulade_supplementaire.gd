# objet_roulade_supplementaire.gd
# Objet de roulade : le joueur peut faire une (ou plusieurs) roulade(s) de plus
# d'affilée avant de devoir attendre (voir les « charges » de roulade.gd).
# Exemple : la « Plume du vent » (donnees/objets/plume_du_vent.tres).
class_name ObjetRouladeSupplementaire
extends Objet

## Nombre de roulades en plus.
@export var roulades_en_plus: int = 1


func appliquer(joueur: Joueur) -> void:
	# super() : d'abord ce que fait tout objet (il rejoint la liste des objets du joueur).
	super(joueur)
	joueur.roulade.charges_max += roulades_en_plus
	joueur.roulade.charges += roulades_en_plus
