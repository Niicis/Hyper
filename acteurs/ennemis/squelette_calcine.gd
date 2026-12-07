# squelette_calcine.gd
# Le Squelette calciné (Volcan, étape 238) : un squelette noirci par le feu, dont les coups
# brûlent. À sa mort, il EXPLOSE (voir ExplosionCalcinee) : un disque orange se remplit au
# sol, puis tout ce qui est dessus est touché : le joueur, ses alliés... et les autres ennemis.
# Il n'explose pas s'il « s'effondre » (son mini-boss est vaincu).
class_name SqueletteCalcine
extends Ennemi

@export_group("Explosion à sa mort")
## L'explosion contre le joueur et ses alliés (dégâts avant la difficulté de la salle, éléments).
@export var attaque_explosion: Attaque
## Rayon (m) de l'explosion.
@export var rayon_explosion: float = 2.5
## Temps (s) entre sa mort et l'explosion.
@export var delai_explosion: float = 1.1
## Dégâts contre les autres ennemis : cette part de ses points de vie maximum.
@export_range(0.0, 2.0) var part_vie_contre_ennemis: float = 0.5

# Vrai s'il s'effondre (pas d'explosion).
var effondre: bool = false


func s_effondrer() -> void:
	effondre = true
	super()


func _mourir() -> void:
	# Le joueur qui l'a vaincu (lu avant que la mort ne change quoi que ce soit).
	var vainqueur := _joueur_vainqueur()
	super()
	# (Un miroir de la coop n'explose pas : l'explosion du serveur est recopiée sur les téléphones.)
	if effondre or miroir or attaque_explosion == null or not is_inside_tree():
		return
	var explosion := ExplosionCalcinee.new()
	explosion.attaque = attaque_explosion
	explosion.multiplicateur = multiplicateur_degats * facteur_degats
	explosion.degats_ennemis = points_de_vie.maximum * part_vie_contre_ennemis
	explosion.vainqueur = vainqueur
	explosion.rayon = rayon_explosion
	explosion.delai = delai_explosion
	explosion.couleur = attaque_explosion.couleur
	# Dans la salle (pas dans le squelette, qui va disparaître). call_deferred : ajoutée un
	# tout petit peu plus tard, car la mort peut arriver pendant un calcul de la physique.
	get_parent().add_child.call_deferred(explosion)
	explosion.position = position
