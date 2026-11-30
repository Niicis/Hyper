# objet_eclats_sur_coup.gd
# Objet : quand une attaque (arme) ou un sort du joueur touche un ennemi qui porte déjà
# un statut, des projectiles de ce statut jaillissent de lui, comme quand il « éclate ».
# Exemple : la « Fiole d'averse » (donnees/objets/fiole_d_averse.tres) : toucher un ennemi
# MOUILLÉ fait jaillir 1 goutte d'eau, qui file vers l'ennemi le plus proche.
# Les gouttes elles-mêmes (et les autres effets des éléments) ne déclenchent rien :
# sinon, chaque goutte en créerait une autre, sans fin.
class_name ObjetEclatsSurCoup
extends Objet

## Le statut que l'ennemi doit avoir AVANT le coup (ex. Mouillé). Il doit pouvoir éclater
## (réglages « Scene Eclatement » et « Attaque Eclatement » du statut).
@export var statut: Statut
## Nombre de projectiles à chaque coup.
@export var nombre: int = 1


func quand_coup_porte(joueur: Joueur, ennemi: Ennemi, coup: Coup) -> void:
	if statut == null:
		return
	# Seulement les coups de l'arme (partie 0 ou plus) et les sorts.
	if coup.partie < 0 and not coup.par_sort:
		return
	if not statut.tag in coup.statuts_avant:
		return
	ennemi.statuts.lancer_eclats(statut, joueur, nombre)
