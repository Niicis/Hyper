# speciale_arme.gd
# Une AUTRE attaque spéciale qu'on peut choisir pour une arme chez le maître d'armes
# (étape 214, demande du 05/12/2026), ex. la Potion de l'épée.
# La spéciale « de base » de l'arme (l'Estoc de l'épée) reste réglée dans l'arme elle-même
# (Arme.attaque_speciale...) : voir Arme.speciale_de_base().
class_name SpecialeArme
extends Resource

## La sorte de spéciale : vide = une attaque (comme l'Estoc) ; « potion » = une potion.
## Les cartes d'élément de la spéciale (montée de niveau) dépendent de cette sorte.
@export var sorte: StringName = &""
## Emoji affiché chez le maître d'armes (ex. 🧪 pour la Potion).
@export var icone: String = ""
## Ce qu'elle fait (affiché chez le maître d'armes). Vide = les chiffres de son attaque.
@export_multiline var description: String = ""
## L'attaque lancée avec le bouton « attaque_speciale ».
@export var attaque: Attaque
## Recharge en secondes (utilisée si « Coups Pour Recharge » vaut 0).
@export var recharge: float = 2.5
## Recharge en COUPS : la spéciale est de nouveau prête après ce nombre de coups de l'arme
## (combo et attaque chargée) qui touchent un ennemi. 0 = recharge en secondes (la Potion,
## depuis l'étape 225 : 120 s).
@export var coups_pour_recharge: int = 0
## Si coché : elle peut couper un coup du combo (voir Arme.speciale_coupe_combo).
@export var coupe_combo: bool = false


# Le texte de sa recharge, ex. « Recharge : 2,5 s », « Recharge : 2 min »,
# « Recharge : 1 min 30 s » ou « Recharge : 50 coups qui touchent ».
func texte_recharge() -> String:
	if coups_pour_recharge > 0:
		return "Recharge : %d coups qui touchent un ennemi" % coups_pour_recharge
	# Une minute ou plus : en minutes (« 2 min »), avec les secondes qui restent (« 1 min 30 s »).
	if recharge >= 60.0:
		var total := roundi(recharge)
		var minutes := total / 60
		var reste := total % 60
		if reste == 0:
			return "Recharge : %d min" % minutes
		return "Recharge : %d min %d s" % [minutes, reste]
	var secondes := str(roundi(recharge)) if is_equal_approx(recharge, roundf(recharge)) \
		else ("%.1f" % recharge).replace(".", ",")
	return "Recharge : %s s" % secondes
