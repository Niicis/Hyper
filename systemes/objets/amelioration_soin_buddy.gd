# amelioration_soin_buddy.gd
# Carte « Soins partagés » de l'élément neutre (étape 264, demande du 11/12/2026) : quand le
# joueur est soigné (fontaine, orbe d'eau, sort, objet...), Buddy l'est aussi, de 25 % de ce
# soin. Il faut avoir pris la carte « Buddy ! » (prérequis écrit dans la fiche .tres).
class_name AmeliorationSoinBuddy
extends Amelioration

## La part de chaque soin du joueur que Buddy reçoit aussi (0,25 = 25 %).
@export var part_soin: float = 0.25


# Le joueur vient d'être soigné de « montant » PV : Buddy reçoit sa part (s'il est là et debout).
func quand_soigne(joueur: Joueur, montant: float) -> void:
	var buddy := Buddy.de(joueur)
	if buddy != null and montant > 0.0:
		buddy.soigner(montant * part_soin)
