# objet_statut_tous_les_coups.gd
# Objet : tous les « coups_necessaires » coups de l'arme qui touchent un ennemi, le JOUEUR
# reçoit un statut pendant « duree » secondes.
# Exemple : la « Lame ardente » (donnees/objets/lame_ardente.tres, refaite à l'étape 218) :
# tous les 6 coups, le Bouclier de feu pendant 3 s (dégâts directs reçus ET infligés -30 %,
# le même bouclier que celui de l'amélioration Doux foyer).
# Comme pour la Soif de sang, seuls les coups de l'ARME comptent (combo, attaque chargée,
# spéciale ; au corps à corps comme à distance), pas les sorts ni les effets des éléments.
# Un coup qui touche 3 ennemis compte 3 fois (comme la recharge de la Potion).
class_name ObjetStatutTousLesCoups
extends Objet

## Nombre de coups de l'arme qui touchent pour recevoir le statut.
@export var coups_necessaires: int = 6
## Le statut reçu par le joueur.
@export var statut: Statut
## Durée (s) du statut reçu (0 = la durée écrite dans le statut).
@export var duree: float = 3.0


func quand_coup_porte(joueur: Joueur, _ennemi: Ennemi, coup: Coup) -> void:
	# Partie -1 : un sort ou un effet d'élément : on ne compte pas.
	if statut == null or coup.partie < 0 or coup.par_sort:
		return
	# Le compte est noté sur le joueur (pas sur la ressource, partagée d'une partie à l'autre),
	# sous un nom propre à cet objet (ex. « coups_lame_ardente »).
	var cle := StringName("coups_" + resource_path.get_file().get_basename())
	var coups: int = int(joueur.get_meta(cle, 0)) + 1
	if coups < coups_necessaires:
		joueur.set_meta(cle, coups)
		return
	joueur.set_meta(cle, 0)
	# Le statut dure « duree » secondes : on ajoute ce qui manque à sa durée normale.
	var en_plus := maxf(duree - statut.duree, 0.0) if duree > 0.0 else 0.0
	joueur.statuts.appliquer(statut, joueur, null, 1, en_plus)
	ChiffreDegats.afficher_texte(joueur, statut.nom, statut.couleur)
