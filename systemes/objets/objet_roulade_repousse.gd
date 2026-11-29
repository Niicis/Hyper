# objet_roulade_repousse.gd
# Objet de roulade : les ennemis que le joueur traverse en roulant sont repoussés
# sur les côtés (une seule fois chacun par roulade).
class_name ObjetRouladeRepousse
extends Objet

## Force de la poussée.
@export var force: float = 12.0
## Distance (m) à laquelle un ennemi est repoussé.
@export var rayon: float = 1.6


func pendant_roulade(joueur: Joueur, _delta: float) -> void:
	for noeud in joueur.get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi == null or ennemi in joueur.roulade.deja_touches:
			continue
		var ecart := ennemi.global_position - joueur.global_position
		ecart.y = 0.0
		if ecart.length() <= rayon:
			joueur.roulade.deja_touches.append(ennemi)
			ennemi.repousser(ecart.normalized() * force)
