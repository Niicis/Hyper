# objet_degats_deplacement.gd
# Objet : chaque ennemi que le joueur DÉPLACE (repoussé ou attiré par le vent, la Bourrasque,
# la Roulade tempête, ou un coup très fort) subit des dégâts en plus.
# Exemple : l'« Aimant brutal » (donnees/objets/aimant_brutal.tres) : 20 dégâts.
class_name ObjetDegatsDeplacement
extends Objet

## Dégâts infligés à l'ennemi déplacé.
@export var degats: float = 20.0


func quand_ennemi_deplace(joueur: Joueur, ennemi: Ennemi) -> void:
	# call_deferred : le coup part juste après celui qui l'a déplacé (pas au milieu).
	_frapper.call_deferred(joueur, ennemi)


func _frapper(joueur: Joueur, ennemi: Ennemi) -> void:
	if not is_instance_valid(joueur) or not is_instance_valid(ennemi):
		return
	if ennemi.etat == Ennemi.Etat.MORT:
		return
	# Un petit coup sans recul ni élément : il ne déplace pas, donc il ne relance rien.
	var coup := Coup.new()
	coup.source = joueur
	coup.degats = degats
	coup.direction = ennemi.global_position - joueur.global_position
	coup.interrompt = false
	ennemi.recevoir_coup(coup)
