# reaction_elementaire.gd
# Une RÉACTION ÉLÉMENTAIRE : quand un coup d'un élément touche un ennemi qui porte beaucoup
# de cumuls d'un certain statut, ces cumuls sont CONSOMMÉS (retirés) et un effet apparaît
# à cet endroit. Ex. la Tempête de fuego (étapes 157 et 159) : un coup de VENT sur un ennemi
# qui a 10 Brûlures ou plus fait naître une tornade de feu.
# Elle n'agit que si le joueur a la carte qui la donne (AmeliorationReaction, ex. la carte
# « Tempête de fuego » des Vents ardents). Une nouvelle réaction = un nouveau fichier .tres
# (dans donnees/reactions/) et sa carte.
class_name ReactionElementaire
extends Resource

## Son nom, écrit au-dessus de l'ennemi quand elle a lieu.
@export var nom: String = "Réaction"
## L'élément dont les coups la déclenchent (ex. le vent).
@export var element_declencheur: Element
## Le statut qu'il faut sur l'ennemi (ex. la Brûlure).
@export var statut_requis: Statut
## À partir de combien de cumuls de ce statut la réaction a lieu.
@export var cumuls_requis: int = 10
## L'effet qui apparaît (ex. tornade_feu.tscn). Sa racine doit avoir une fonction
## preparer(joueur, duree, degats_par_seconde, statut, taille) (voir tornade_feu.gd).
@export var scene_effet: PackedScene
## Durée de l'effet : nombre de cumuls consommés × cette valeur (en secondes).
@export var duree_par_cumul: float = 0.5
## Dégâts de l'effet à chaque seconde : nombre de cumuls consommés × cette valeur.
@export var degats_par_cumul: float = 10.0
## Temps (s) pendant lequel l'ennemi qui l'a déclenchée ne peut plus la déclencher (0 = aucun).
## Ex. Tempête de fuego : 10 s (étape 255).
@export var delai_par_ennemi: float = 0.0


# Essaie de déclencher la réaction sur « cible », que « coup » vient de toucher.
# Seuls les coups du joueur la déclenchent. Renvoie vrai si elle a eu lieu.
func essayer(cible: Ennemi, coup: Coup) -> bool:
	if statut_requis == null or scene_effet == null or not coup.source is Joueur:
		return false
	var cumuls := cible.statuts.cumuls_de(statut_requis)
	if cumuls < cumuls_requis:
		return false
	# Cet ennemi l'a déclenchée il y a peu : pas encore (ses cumuls restent sur lui).
	var cle := _cle_du_delai()
	var maintenant := Time.get_ticks_msec()
	if maintenant < int(cible.get_meta(cle, 0)):
		return false
	if delai_par_ennemi > 0.0:
		cible.set_meta(cle, maintenant + int(delai_par_ennemi * 1000.0))
	var joueur := coup.source as Joueur
	# Les cumuls sont consommés.
	cible.statuts.retirer(statut_requis.tag)
	# Comme les autres dégâts dans le temps, ils profitent de « Maîtrise élémentaire ».
	var degats := cumuls * degats_par_cumul * joueur.facteur_degats_indirects
	var effet := scene_effet.instantiate() as Node3D
	# Sa taille est proportionnelle aux cumuls consommés : 1 pour « cumuls_requis » (10 brûlures),
	# 1,5 pour 15 (avec la Chandelle infernale)...
	var taille := float(cumuls) / float(maxi(cumuls_requis, 1))
	effet.call("preparer", joueur, cumuls * duree_par_cumul, degats, statut_requis, taille)
	# Posé dans la salle (comme l'ennemi), au point d'impact, au sol (à la hauteur des pieds
	# du joueur : un ennemi volant, comme le corbeau, est plus haut).
	cible.get_parent().add_child(effet)
	var pied := cible.global_position
	effet.global_position = Vector3(pied.x, joueur.global_position.y, pied.z)
	ChiffreDegats.afficher_texte(cible, nom + " !", statut_requis.couleur, 60)
	Ressenti.quand_explosion()
	return true


# Le nom sous lequel l'ennemi note jusqu'à quand il ne peut plus la déclencher (une par réaction,
# ex. « reaction_tempete_de_fuego »).
func _cle_du_delai() -> StringName:
	return StringName("reaction_" + resource_path.get_file().get_basename())
