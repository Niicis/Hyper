# objet_arc_elementaire.gd
# Effet déclenché : quand un coup du joueur touche un ennemi chargé d'un statut
# (ex. les charges de foudre), un arc part vers l'ennemi le plus proche de lui et
# lui inflige des dégâts : « degats_par_cumul » par cumul.
# Exemple : l'« Arc électrique » (donnees/objets/arc_electrique.tres).
# L'arc ne pose pas de statut et ne déclenche pas d'autres objets (pas de réaction en chaîne).
class_name ObjetArcElementaire
extends Objet

## L'élément dont on compte les cumuls (ex. la foudre).
@export var element: Element
## Dégâts infligés par cumul.
@export var degats_par_cumul: float = 1.0
## Distance maximale (m) jusqu'à l'ennemi visé par l'arc.
@export var portee: float = 8.0


func quand_coup_porte(joueur: Joueur, ennemi: Ennemi, _coup: Coup) -> void:
	if element == null or element.statut == null:
		return
	var cumuls := ennemi.statuts.cumuls_de(element.statut)
	if cumuls <= 0:
		return
	var voisin := ennemi_le_plus_proche(ennemi, portee)
	if voisin == null:
		return
	# Des dégâts « de statut » : ni étourdissement, ni recul, ni nouveau déclenchement d'objet.
	# Une amélioration peut renforcer ces éclairs (ex. Haute tension : la foudre).
	var bonus := float(joueur.multiplicateurs_statuts.get(element.statut.tag, 1.0))
	voisin.subir_degats_statut(cumuls * degats_par_cumul * bonus, element.statut, joueur)
	var hauteur := Vector3(0.0, 1.0, 0.0)
	TraitLumineux.tracer(
		ennemi.get_parent(), ennemi.global_position + hauteur, voisin.global_position + hauteur,
		element.couleur
	)
