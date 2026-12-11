# objet_duree_bonus_sorts.gd
# Objet NEUTRE (étape 271, demande du 11/12/2026) : les BONUS donnés par les sorts neutres du
# joueur (Fouet de l'Osa : sur lui et sur ses alliés) et par les sorts de Buddy durent
# « multiplicateur » fois plus longtemps (1,5 = 50 % de plus : 7 s -> 10,5 s).
# Les sorts appellent duree_en_plus() au moment de poser leur statut (LanceurSort, PouvoirsBuddy).
# (En coop, le bonus reçu par un coéquipier garde sa durée normale.)
# Fichier : donnees/objets/sablier_complice.tres.
class_name ObjetDureeBonusSorts
extends Objet

## La durée des bonus de ces sorts est multipliée par ce nombre (1,5 = 50 % plus longue).
@export var multiplicateur: float = 1.5


# Le temps (s) à ajouter au statut « statut » d'un tel sort, si le joueur a cet objet (0 sinon).
# « static » : ObjetDureeBonusSorts.duree_en_plus(joueur, statut).
static func duree_en_plus(joueur: Joueur, statut: Statut) -> float:
	if joueur == null or statut == null:
		return 0.0
	var facteur := 1.0
	for objet in joueur.objets:
		var sablier := objet as ObjetDureeBonusSorts
		if sablier != null:
			facteur *= sablier.multiplicateur
	return statut.duree * (facteur - 1.0)
