# objet_statut_combo.gd
# Objet : un coup précis du combo (ex. le 3e) pose un statut sur l'ennemi qu'il touche.
# Exemple : le « Siphon » (donnees/objets/siphon.tres, étape 165) : le 3e coup du combo donne
# l'Aspiration à l'ennemi touché (pendant 2 s, il attire tout autour de lui).
class_name ObjetStatutCombo
extends Objet

## La place du coup dans le combo (1 = le premier coup, 3 = le troisième).
@export var numero_du_coup: int = 3
## Le statut posé sur l'ennemi touché. Un statut qui immobilise n'est pas posé sur ceux qui
## résistent aux interruptions (boss, mini-boss...).
@export var statut: Statut


func quand_coup_porte(joueur: Joueur, ennemi: Ennemi, coup: Coup) -> void:
	if statut == null or coup.par_sort or coup.partie != Arme.Partie.COMBO:
		return
	if coup.numero != numero_du_coup or ennemi.etat == Ennemi.Etat.MORT:
		return
	if statut.immobilise and not ennemi.interrompu_par_les_coups:
		return
	ennemi.statuts.appliquer(statut, joueur)
