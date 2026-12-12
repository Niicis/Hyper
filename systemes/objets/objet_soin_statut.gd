# objet_soin_statut.gd
# Effet déclenché : chaque malus (statut) que le joueur pose sur un ennemi lui rend
# des points de vie, et aussi (si coché) chaque fois qu'un malus « agit », c'est-à-dire
# inflige des dégâts dans le temps (ex. chaque petit coup de la brûlure).
# Étape 255 : la Sangsue ne coche plus « aussi_quand_il_agit », et un malus posé par une ZONE au
# sol (flammes, traînée de la Tempête de fuego...) ne soigne pas : seulement les malus des coups.
# Exemple : la « Sangsue » (donnees/objets/sangsue.tres).
class_name ObjetSoinStatut
extends Objet

const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)

## Points de vie rendus à chaque malus posé.
@export var soin_par_statut: float = 1.0
## Les statuts qui comptent (laisser vide : tous les statuts).
@export var statuts_concernes: Array[Statut] = []
## Si coché : soigne aussi chaque fois qu'un malus inflige ses dégâts (brûlure...).
@export var aussi_quand_il_agit: bool = true


func quand_statut_pose(joueur: Joueur, _ennemi: Ennemi, statut: Statut) -> void:
	# Posé par une zone au sol (un effet, pas un coup) : pas de soin.
	if ZoneElement.pose_en_cours:
		return
	_soigner(joueur, statut)


func quand_statut_agit(joueur: Joueur, _ennemi: Ennemi, statut: Statut, _degats: float) -> void:
	if aussi_quand_il_agit:
		_soigner(joueur, statut)


func _soigner(joueur: Joueur, statut: Statut) -> void:
	if not statuts_concernes.is_empty() and not statut in statuts_concernes:
		return
	# Déjà au maximum de points de vie : rien à soigner (et pas de chiffre affiché).
	if joueur.points_de_vie.actuels >= joueur.points_de_vie.maximum:
		return
	var rendu := joueur.soigner(soin_par_statut)
	if rendu > 0.0:
		ChiffreDegats.afficher(joueur, rendu, COULEUR_SOIN)
