# arrivee_buddy.gd
# L'ARRIVÉE de Buddy dans une nouvelle salle (étape 267, demande du 11/12/2026).
# Avant : au changement de salle, Buddy restait 0,3 s à sa place de l'ANCIENNE salle (qui, dans
# la nouvelle, tombe souvent près des portes, loin de l'entrée) : quand l'écran se rallumait
# vite, on le voyait arriver dans la salle avant le héros, puis sauter à côté de lui.
# Maintenant : dès que la salle change, il est caché, et il ne réapparaît (à côté du héros, avec
# son cercle doré) qu'une fois la salle prête, quand l'écran se rallume.
# « RefCounted » + fonctions « static » : un simple outil, sans nœud (buddy.gd est presque à
# 1000 lignes, la limite de gdlint).
class_name ArriveeBuddy
extends RefCounted


# Cache Buddy (lui et tout ce qu'il porte : modèle, barre, nom, arc de ses coups).
static func cacher(buddy: Buddy) -> void:
	buddy.visible = false
	buddy.velocity = Vector3.ZERO
	if buddy.visuel_arc != null:
		buddy.visuel_arc.cacher()


# Vrai tant que la partie change de salle (fondu au noir, construction, préparation des
# dessins) : Buddy attend, caché. Hors partie (salle d'essai), toujours faux.
static func changement_en_cours(noeud: Node) -> bool:
	var partie := noeud.get_tree().get_first_node_in_group(&"partie")
	return partie != null and bool(partie.get(&"changement_en_cours"))
