# explosion_calcinee.gd
# L'explosion d'un Squelette calciné, juste après sa mort (Volcan, étape 238).
# C'est une frappe annoncée au sol (FrappeAuSol) :
# - un disque orange au sol se remplit pendant « delai » secondes : c'est le signal pour
#   s'éloigner (ou rouler : la roulade rend invulnérable) ;
# - puis il explose : il blesse le joueur et ses alliés (Buddy) qui sont dessus, ET les autres
#   ennemis. Le joueur peut s'en servir : achever le squelette au milieu de ses amis.
# Elle n'a pas de « source » : elle n'est pas dans le groupe des effets de son squelette (elle
# doit survivre à sa mort) ; ses dégâts contre le joueur sont multipliés par « multiplicateur ».
class_name ExplosionCalcinee
extends FrappeAuSol

## Dégâts contre les autres ennemis.
var degats_ennemis: float = 0.0
## Le joueur qui a vaincu le squelette : un ennemi vaincu par l'explosion compte pour lui
## (expérience, or). null si personne.
var vainqueur: Joueur = null


func _frapper() -> void:
	# Le joueur et ses alliés (voir FrappeAuSol).
	super()
	# Les autres ennemis (et les autres Squelettes calcinés : ils explosent à leur tour).
	if attaque == null or degats_ennemis <= 0.0:
		return
	var lanceur: Node3D = vainqueur if is_instance_valid(vainqueur) else null
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi == null or not _peut_toucher(ennemi):
			continue
		var coup := attaque.creer_coup(lanceur, _sens_vers(ennemi))
		coup.degats = degats_ennemis
		ennemi.recevoir_coup(coup)
