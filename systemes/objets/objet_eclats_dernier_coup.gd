# objet_eclats_dernier_coup.gd
# Objet : quand le DERNIER coup du combo touche un ennemi, des projectiles d'un statut
# jaillissent de lui (pour chaque ennemi touché) et filent vers les ennemis les plus proches.
# Exemple : l'« Anneau des marées » (donnees/objets/anneau_des_marees.tres) : 3 gouttes d'eau.
# Le statut sert de modèle (sa « Scene Eclatement » et son « Attaque Eclatement ») : l'ennemi
# n'a pas besoin de le porter.
class_name ObjetEclatsDernierCoup
extends Objet

## Le statut dont on reprend les projectiles (ex. Mouillé : ses gouttes).
@export var statut: Statut
## Nombre de projectiles par ennemi touché.
@export var nombre: int = 3


func quand_coup_porte(joueur: Joueur, ennemi: Ennemi, coup: Coup) -> void:
	if statut == null or coup.partie != Arme.Partie.COMBO:
		return
	if coup.numero < joueur.combat.arme.combo.size():
		return
	ennemi.statuts.lancer_eclats(statut, joueur, nombre)
