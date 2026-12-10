# amelioration_evolution_buddy.gd
# Une ÉVOLUTION de Buddy (étape 224, demande du 07/12/2026). Au niveau neutre 14, Buddy propose
# lui-même d'évoluer : la ou les cartes proposées sont celles de la carte neutre que le joueur
# a prise le plus souvent (Puissance, Vigueur, Agilité ou Concentration ; en cas d'égalité,
# toutes les égales ; s'il n'en a pris aucune, les 4).
# Chaque évolution donne à Buddy son 2e coup (la Toupie), un nouveau modèle, et un pouvoir :
# - Puissance : il tournoie 3 s (50 dégâts toutes les 0,5 s), toutes les 8 s ; et tous les
#   5 coups qui touchent, une épée de Damoclès au-dessus de l'ennemi ;
# - Vigueur : il soigne le joueur de 30 % de sa vie quand il passe sous 50 % (toutes les 30 s
#   au plus) ;
# - Agilité : il lance le Fouet de l'Osa, qui le renforce, lui et le joueur ; et +2 Fureur
#   tous les 5 coups qui touchent ;
# - Concentration : il lance Torrent et Boule de feu (5 s de recharge chacun) ; et +2 Fureur
#   tous les 5 coups qui touchent.
# Ces cartes ne sont JAMAIS tirées au hasard (voir prerequis_remplis) : c'est Buddy qui les
# propose (Buddy._verifier_evolution). Le bac à sable peut les donner directement.
# Ce fichier ne contient que les RÉGLAGES ; les pouvoirs sont dans PouvoirsBuddy
# (acteurs/allies/pouvoirs_buddy.gd).
class_name AmeliorationEvolutionBuddy
extends Amelioration

@export_group("Évolution")
## Le nom de Buddy évolué, écrit au-dessus de sa tête (ex. « Buddy Puissance »).
@export var titre_buddy: String = "Buddy"
## La carte neutre qui mène à cette évolution (celle que le joueur a prise le plus).
@export var carte_neutre: Bonus
## Son nouveau modèle 3D.
@export var modele: DescriptionModele
## Les coups de son combo qu'il a au moins, une fois évolué (2 : le Bond griffu et la Toupie).
@export var coups_minimum: int = 2
## Son aura au niveau 3 (étape 249, voir AuraBuddy) : sa forme et sa couleur.
@export_enum("Flammes", "Vie", "Vent", "Arcanes") var style_aura: int = 3
@export var couleur_aura: Color = Color(1.0, 0.85, 0.4)

@export_group("Tournoiement (Puissance)")
## Le tournoiement : ses dégâts (50, fixes) et sa zone autour de Buddy. Vide = pas de tournoiement.
@export var attaque_tournoiement: Attaque
@export var duree_tournoiement: float = 3.0
@export var intervalle_tournoiement: float = 0.5
## Temps (s) entre la fin d'un tournoiement et le début du suivant, au plus tôt.
@export var recharge_tournoiement: float = 8.0
## Tous les combien de coups qui touchent une épée de Damoclès (0 = jamais).
@export var coups_pour_damocles: int = 0
@export var degats_damocles: float = 100.0
@export var delai_damocles: float = 3.0

@export_group("Soin (Vigueur)")
## Part de la vie maximum du joueur rendue (0 = pas de soin).
@export var part_soin_joueur: float = 0.0
## Il soigne quand la vie du joueur passe sous cette part de son maximum.
@export var seuil_vie_joueur: float = 0.5
@export var recharge_soin: float = 30.0

@export_group("Sorts (Agilité, Concentration)")
## Les sorts qu'il lance (le Fouet de l'Osa ; Torrent et Boule de feu). Un sort qui a un
## « statut_lanceur » le pose sur Buddy ET sur le joueur.
@export var sorts: Array[Sort] = []
## Recharge de chaque sort POUR LUI (0 = celle écrite dans le sort, ex. 30 s pour le Fouet).
@export var recharge_sorts: float = 0.0
## Le statut gagné en frappant (la Fureur) : « cumuls_fureur » cumuls tous les
## « coups_pour_fureur » coups qui touchent (vide = rien).
@export var statut_fureur: Statut
@export var coups_pour_fureur: int = 5
@export var cumuls_fureur: int = 2


func appliquer(joueur: Joueur) -> void:
	# super() : la carte est rangée avec les objets du joueur (inventaire).
	super(joueur)
	var buddy := Buddy.de(joueur)
	if buddy != null:
		buddy.evoluer(self)


# On ne la donne que si le joueur a Buddy, et qu'il n'a pas encore évolué.
func est_disponible(joueur: Joueur) -> bool:
	var buddy := Buddy.de(joueur)
	# super() : d'abord la règle de toute amélioration (on ne l'a pas déjà).
	return super(joueur) and buddy != null and buddy.evolution == null


# Jamais tirée au hasard dans une montée de niveau : Buddy la propose lui-même, au bon moment.
func prerequis_remplis(_joueur: Joueur) -> bool:
	return false

