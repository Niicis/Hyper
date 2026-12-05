# amelioration_soin_fin_salle.gd
# Amélioration générale « Combativité » : des points de vie maximum en plus (30), et à la fin de
# chaque salle, le joueur regagne des points de vie (20).
# La partie prévient les améliorations à la fin d'une salle :
# Amelioration.notifier_salle_terminee().
class_name AmeliorationSoinFinSalle
extends Amelioration

const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)

## Points de vie maximum en plus (le joueur est aussi soigné d'autant tout de suite).
@export var vie_max: float = 30.0
## Points de vie rendus à la fin de chaque salle.
@export var soin_fin_salle: float = 20.0


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	if vie_max > 0.0:
		joueur.points_de_vie.maximum += vie_max
		joueur.soigner(vie_max)


func quand_salle_terminee(joueur: Joueur) -> void:
	var rendu := joueur.soigner(soin_fin_salle)
	if rendu > 0.0:
		ChiffreDegats.afficher_texte(joueur, "%s +%d" % [nom, roundi(rendu)], COULEUR_SOIN)
