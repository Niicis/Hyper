# amelioration_ruee_buddy.gd
# Carte « Buddy Puissance 2 » de l'élément neutre (étape 277, demande du 11/12/2026). Il faut
# l'évolution « Buddy Puissance » et le niveau neutre 28 (son dernier niveau) : prérequis écrits
# dans la fiche donnees/bonus/buddy_puissance_2.tres.
# - Les dégâts de Buddy sont multipliés par « facteur_degats » (2 : + 100 %) : ses coups, son
#   tournoiement et ses épées de Damoclès (via AmeliorationBuddy.force()).
# - Toutes les « recharge_ruee » s (20), quand un ennemi est assez près, il fonce tout droit
#   sur « longueur_ruee » m (5) et traverse tous les ennemis sur son passage : « degats_ruee »
#   (400) à chacun. La ruée elle-même est faite par RueeBuddy (acteurs/allies/ruee_buddy.gd).
# Cette carte ne contient que les RÉGLAGES.
class_name AmeliorationRueeBuddy
extends Amelioration

## Les dégâts de Buddy sont multipliés par ça (2 = + 100 %).
@export var facteur_degats: float = 2.0

@export_group("Ruée")
## Temps (s) entre deux ruées.
@export var recharge_ruee: float = 20.0
## Distance (m) de la ruée, tout droit (plus court si un mur l'arrête).
@export var longueur_ruee: float = 5.0
## Largeur (m) du couloir où les ennemis sont touchés.
@export var largeur_ruee: float = 1.6
## Durée (s) de la ruée.
@export var duree_ruee: float = 0.3
## Dégâts (fixes) à chaque ennemi traversé.
@export var degats_ruee: float = 400.0
## Recul des ennemis traversés.
@export var recul_ruee: float = 4.0


# La carte, si le joueur l'a (null sinon). « static » : AmeliorationRueeBuddy.de(joueur).
static func de(joueur: Joueur) -> AmeliorationRueeBuddy:
	if not is_instance_valid(joueur):
		return null
	for objet in joueur.objets:
		var carte := objet as AmeliorationRueeBuddy
		if carte != null:
			return carte
	return null


# Le multiplicateur des dégâts de Buddy donné par cette carte (1 sans elle).
static func facteur(joueur: Joueur) -> float:
	var carte := de(joueur)
	return carte.facteur_degats if carte != null else 1.0
