# personnage_antichambre.gd
# Ce que Para et Doxe (les personnages de l'antichambre, étape 249) ont en commun : leur
# modèle 3D, posé dans leur nœud « Modele » (la forme simple, une capsule, est alors cachée).
class_name PersonnageAntichambre
extends RefCounted


# Pose le modèle de cette fiche dans « support » ; renvoie null s'il n'y a pas de modèle
# (la capsule reste visible).
static func habiller(support: Node3D, fiche: DescriptionModele) -> ModeleAnime:
	var anime := ModeleAnime.creer(support, fiche)
	if anime != null:
		for enfant in support.get_children():
			if enfant != anime:
				(enfant as Node3D).visible = false
	return anime
