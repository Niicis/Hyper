# objet_soin_victoire.gd
# Effet déclenché : chaque ennemi vaincu rend quelques points de vie au joueur.
class_name ObjetSoinVictoire
extends Objet

const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)

## Points de vie rendus par ennemi vaincu.
@export var soin: float = 4.0


func quand_ennemi_vaincu(joueur: Joueur, _ennemi: Node3D) -> void:
	var rendu := joueur.soigner(soin)
	if rendu > 0.0:
		ChiffreDegats.afficher(joueur, rendu, COULEUR_SOIN)
