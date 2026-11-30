# amelioration_orbe_coup.gd
# Amélioration : chaque ennemi touché par une partie du set (ex. l'attaque chargée)
# laisse une orbe (ex. une orbe d'eau). Exemple : le « Ressac » (donnees/bonus/ressac.tres).
class_name AmeliorationOrbeCoup
extends Amelioration

## La partie du set dont les coups font apparaître une orbe.
@export var partie: Arme.Partie = Arme.Partie.CHARGEE
## L'orbe qui apparaît près de chaque ennemi touché.
@export var scene_orbe: PackedScene


func quand_coup_porte(joueur: Joueur, ennemi: Ennemi, coup: Coup) -> void:
	if scene_orbe == null or coup.partie != partie:
		return
	joueur.creer_orbe(scene_orbe, ennemi)
