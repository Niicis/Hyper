# objet_soin_statut.gd
# Effet déclenché : chaque malus (statut) que le joueur pose sur un ennemi lui rend
# des points de vie. Exemple : la « Sangsue » (donnees/objets/sangsue.tres).
class_name ObjetSoinStatut
extends Objet

const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)

## Points de vie rendus à chaque malus posé.
@export var soin_par_statut: float = 1.0
## Les statuts qui comptent (laisser vide : tous les statuts).
@export var statuts_concernes: Array[Statut] = []


func quand_statut_pose(joueur: Joueur, _ennemi: Ennemi, statut: Statut) -> void:
	if not statuts_concernes.is_empty() and not statut in statuts_concernes:
		return
	# Déjà au maximum de points de vie : rien à soigner (et pas de chiffre affiché).
	if joueur.points_de_vie.actuels >= joueur.points_de_vie.maximum:
		return
	joueur.soigner(soin_par_statut)
	ChiffreDegats.afficher(joueur, soin_par_statut, COULEUR_SOIN)
