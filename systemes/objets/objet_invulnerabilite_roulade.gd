# objet_invulnerabilite_roulade.gd
# Objet de roulade : le joueur reste invulnérable plus longtemps quand il roule
# (ex. le « Voile du zéphyr », étape 205 : +50 %). Normalement, on est invulnérable pendant
# les 80 % du début de la roulade ; avec +50 %, cela fait 120 % : on l'est pendant toute la
# roulade, et encore un court instant après.
class_name ObjetInvulnerabiliteRoulade
extends Objet

## La durée d'invulnérabilité de la roulade est multipliée par ce nombre (1,5 = +50 %).
@export var multiplicateur: float = 1.5


func appliquer(joueur: Joueur) -> void:
	# super() : d'abord ce que fait tout objet (il rejoint la liste des objets du joueur).
	super(joueur)
	joueur.roulade.facteur_invulnerabilite *= multiplicateur
