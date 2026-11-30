# objet_degats_projectiles.gd
# Objet : les projectiles du joueur font plus de dégâts (ex. la « Lentille du mage »,
# donnees/objets/lentille_du_mage.tres : + 50 %).
# Par défaut, seulement les projectiles qui ne viennent PAS directement de l'arme :
# ceux des sorts (boule de feu, torrent...) et des éléments (gouttes d'eau du Mouillé...).
# Les shurikens, kunai et pièges de l'arme de jet ne changent pas.
class_name ObjetDegatsProjectiles
extends Objet

## Les dégâts des projectiles concernés sont multipliés par ce nombre (1,5 = + 50 %).
@export var multiplicateur: float = 1.5
## Si coché : les projectiles de l'arme (arme de jet) sont aussi renforcés.
@export var aussi_ceux_de_l_arme: bool = false


func modifier_coup(_joueur: Joueur, coup: Coup, partie: int, _numero: int) -> void:
	if not coup.par_projectile:
		return
	# « partie » vaut -1 pour un sort ou un élément, 0 ou plus pour un coup de l'arme.
	if partie >= 0 and not aussi_ceux_de_l_arme:
		return
	coup.degats *= multiplicateur
