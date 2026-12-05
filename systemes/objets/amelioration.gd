# amelioration.gd
# Une amélioration de niveau : un effet passif, comme un objet, mais proposé sur les
# cartes de niveau (pas dans les coffres ni chez le Shopper). Elle peut exiger un élément :
# elle n'est proposée que si le joueur a déjà cet élément sur une partie de son arme
# (ex. le Ressac demande l'eau).
class_name Amelioration
extends Objet

## L'élément qu'il faut déjà avoir sur son arme (vide = aucun).
@export var element_requis: Element


# Son élément : celui qu'il demande sur l'arme.
func element_du_bonus() -> Element:
	return element_requis


func categorie() -> String:
	return "Amélioration"


func est_disponible(joueur: Joueur) -> bool:
	# super() : d'abord la règle de tout objet (on ne l'a pas déjà).
	return super(joueur) and a_l_element_requis(joueur)


# Le joueur a-t-il l'élément demandé sur une partie de son arme ? (Vrai s'il n'en faut pas.)
func a_l_element_requis(joueur: Joueur) -> bool:
	if element_requis == null:
		return true
	# Un élément combiné (Vents ardents) : il suffit que la combinaison soit débloquée
	# (ses cartes posent le feu et le vent, jamais « Vents ardents » lui-même).
	if element_requis.est_combine():
		return Bonus.combinaison_debloquee(joueur, element_requis)
	for partie in Arme.Partie.values():
		if element_requis in joueur.combat.arme.elements_de_la_partie(partie):
			return true
	return false


# Crochet : la salle vient d'être terminée (tous les ennemis vaincus). Ne fait rien ici ;
# ex. Combativité (AmeliorationSoinFinSalle) y soigne le joueur.
func quand_salle_terminee(_joueur: Joueur) -> void:
	pass


# La partie prévient les améliorations du joueur que la salle est terminée.
# « static » : on l'appelle sur la classe, Amelioration.notifier_salle_terminee(joueur).
static func notifier_salle_terminee(joueur: Joueur) -> void:
	for objet in joueur.objets:
		if objet is Amelioration:
			(objet as Amelioration).quand_salle_terminee(joueur)
