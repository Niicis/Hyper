# objet_statut_sur_etourdissement.gd
# Objet : chaque fois que le joueur ÉTOURDIT un ennemi (un statut qui immobilise : à 5 charges
# de foudre, par exemple), il gagne lui-même un statut (un cumul de plus).
# Exemple : l'« Éclat de rage » (donnees/objets/eclat_de_rage.tres) : 1 cumul de Fureur
# (+15 % de vitesse de déplacement et d'attaque par cumul, 10 au plus, -1 cumul toutes les 3 s).
class_name ObjetStatutSurEtourdissement
extends Objet

## Le statut gagné par le joueur (ex. la Fureur).
@export var statut_gagne: Statut


func quand_statut_pose(joueur: Joueur, _ennemi: Ennemi, statut: Statut) -> void:
	if statut_gagne == null or not statut.immobilise:
		return
	joueur.statuts.appliquer(statut_gagne, joueur)
	ChiffreDegats.afficher_texte(joueur, "%s !" % statut_gagne.nom, statut_gagne.couleur)
