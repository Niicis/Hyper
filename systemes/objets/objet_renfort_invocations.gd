# objet_renfort_invocations.gd
# Objet NEUTRE (étape 275, demande du 11/12/2026) : les invocations du joueur (Buddy) ont
# « part » (20 %) de PV max, de dégâts, de vitesse de déplacement et de vitesse d'attaque en plus.
# Buddy le lit via ses réglages (AmeliorationBuddy.renfort(), force(), vitesse()) : ses coups,
# ses sorts et ses pouvoirs suivent. Fichier : donnees/objets/os_du_compagnon.tres.
class_name ObjetRenfortInvocations
extends Objet

## Les statistiques en plus des invocations (0,2 = + 20 %).
@export var part: float = 0.2


# Le multiplicateur des statistiques des invocations donné par cet objet (1 sans lui).
# « static » : ObjetRenfortInvocations.facteur(joueur).
static func facteur(joueur: Joueur) -> float:
	if not is_instance_valid(joueur):
		return 1.0
	var total := 0.0
	for objet in joueur.objets:
		var renfort := objet as ObjetRenfortInvocations
		if renfort != null:
			total += renfort.part
	return 1.0 + total
