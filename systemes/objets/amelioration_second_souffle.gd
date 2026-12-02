# amelioration_second_souffle.gd
# Amélioration « Second souffle » : la première fois, dans chaque salle, que les points de vie
# du joueur passent sous un seuil (30 %), il regagne d'un coup des points de vie (25).
# Dans la salle d'essai (pas de salle), elle se recharge quand on remonte au-dessus du seuil.
class_name AmeliorationSecondSouffle
extends Amelioration

const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)
# On note sur le joueur la salle où l'effet a déjà servi (pas sur la ressource, qui est
# partagée d'une partie à l'autre).
const META_SALLE: StringName = &"second_souffle_salle"

## Sous cette part de ses points de vie (0,3 = 30 %), le joueur se soigne.
@export_range(0.05, 0.9) var seuil: float = 0.3
## Points de vie rendus.
@export var soin: float = 25.0


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	# Le signal « points_changes » est émis à chaque dégât et à chaque soin.
	# bind(joueur) ajoute le joueur à la fin des valeurs reçues par la fonction.
	joueur.points_de_vie.points_changes.connect(_quand_points_changes.bind(joueur))


func _quand_points_changes(actuels: float, maximum: float, joueur: Joueur) -> void:
	var salle := _salle_actuelle(joueur)
	if actuels > maximum * seuil:
		# Salle d'essai : de nouveau prêt une fois remonté au-dessus du seuil.
		if salle == 0:
			joueur.remove_meta(META_SALLE)
		return
	# Mort, ou déjà utilisé dans cette salle : rien.
	if actuels <= 0.0 or joueur.get_meta(META_SALLE, -1) == salle:
		return
	joueur.set_meta(META_SALLE, salle)
	var rendu := joueur.soigner(soin)
	ChiffreDegats.afficher_texte(joueur, "Second souffle +%d" % roundi(rendu), COULEUR_SOIN)


# Un numéro propre à la salle en cours (0 hors d'une salle, ex. la salle d'essai).
func _salle_actuelle(joueur: Joueur) -> int:
	var salle := joueur.get_tree().get_first_node_in_group(Salle.GROUPE)
	return salle.get_instance_id() if salle != null else 0
