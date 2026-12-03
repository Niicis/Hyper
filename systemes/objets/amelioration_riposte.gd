# amelioration_riposte.gd
# Amélioration : chaque fois qu'un ennemi touche le joueur (même de loin), il reçoit un élément
# (ex. il prend feu), et le joueur gagne un statut (ex. 1 cumul d'Épines).
# Exemple : « Doux foyer 2 » (donnees/bonus/doux_foyer_2.tres).
class_name AmeliorationRiposte
extends Amelioration

## L'élément posé sur l'ennemi qui frappe (ex. le feu : 1 brûlure).
@export var element_pose: Element
## Combien de cumuls de cet élément.
@export var cumuls: int = 1
## Le statut gagné par le joueur à chaque coup reçu (ex. Épines). Vide = aucun.
@export var statut_joueur: Statut


func quand_joueur_touche(joueur: Joueur, attaquant: Ennemi, _degats: float) -> void:
	if element_pose != null:
		attaquant.appliquer_element(element_pose, joueur, cumuls)
	if statut_joueur != null:
		joueur.statuts.appliquer(statut_joueur, joueur)
