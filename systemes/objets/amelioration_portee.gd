# amelioration_portee.gd
# Amélioration (carte de niveau) : une partie du set d'attaques porte plus loin.
# Exemple : l'« Allonge » (donnees/bonus/allonge.tres) : attaque chargée + 50 %, et
# (depuis le 07/12/2026) les coups du combo + 30 % (« multiplicateur_autres_attaques »).
# Au corps à corps, la zone touchée est plus grande (« portee ») ; pour un projectile,
# il va plus loin (« portee_projectile »).
class_name AmeliorationPortee
extends Amelioration

## La partie du set concernée (combo, attaque chargée, attaque spéciale).
@export var partie: Arme.Partie = Arme.Partie.CHARGEE
## La portée est multipliée par ce nombre (1,5 = 50 % plus loin).
@export var multiplicateur: float = 1.5
## Et la portée des coups du COMBO est multipliée par ce nombre (1 = rien ; 1,3 = 30 % plus
## loin). Sans effet si « partie » est déjà le combo.
@export var multiplicateur_autres_attaques: float = 1.0


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	# Le joueur a sa propre copie de l'arme : le fichier de l'arme ne change pas.
	for attaque in joueur.combat.arme.attaques_de_la_partie(partie):
		attaque.portee *= multiplicateur
		attaque.portee_projectile *= multiplicateur
	if partie == Arme.Partie.COMBO:
		return
	for attaque in joueur.combat.arme.attaques_de_la_partie(Arme.Partie.COMBO):
		attaque.portee *= multiplicateur_autres_attaques
		attaque.portee_projectile *= multiplicateur_autres_attaques
