# amelioration_degats.gd
# Amélioration de niveau : certains dégâts d'un élément sont plus forts.
# - « categorie_attaques » : les coups des attaques de cette catégorie (ex. &"eau" : les gouttes
#   et les orbes d'eau ; réglage « Categorie » des Attaques) ;
# - « statut » : les dégâts de ce statut (ex. la brûlure dans le temps, ou les éclairs de l'Arc
#   électrique pour les charges de foudre ; aussi la Combustion et la Tempête de fuego) ;
# - « element_des_coups » : les coups du joueur qui portent cet élément (Fournaise : tous les
#   coups de feu, donc aussi ceux des cartes des Vents ardents, qui posent le feu ; étape 164) ;
# - « element_des_sorts » : les coups des SORTS du joueur qui portent cet élément (Marée haute :
#   le Torrent ; demande du 04/12/2026).
# Exemples : Marée haute (eau), Fournaise (feu), Haute tension (foudre), donnees/bonus/.
# Elle peut être prise plusieurs fois (« prises_max », 3 ; demande du 02/12/2026) : chaque prise
# AJOUTE +20 % (1,2 puis 1,4 puis 1,6). Ensuite, elle n'est plus proposée.
class_name AmeliorationDegats
extends Amelioration

@export var categorie_attaques: StringName = &""
@export var statut: Statut
## Les coups du joueur qui portent cet élément sont aussi renforcés (vide = aucun).
@export var element_des_coups: Element
## Les coups des sorts du joueur qui portent cet élément sont aussi renforcés (vide = aucun).
@export var element_des_sorts: Element
## Les dégâts concernés sont multipliés par ce nombre (1,2 = +20 %).
@export var multiplicateur: float = 1.2
## Combien de fois on peut la prendre pendant une partie.
@export var prises_max: int = 3


func appliquer(joueur: Joueur) -> void:
	# super() : elle rejoint les objets du joueur (une seule fois, même reprise).
	super(joueur)
	# Chaque prise ajoute « multiplicateur - 1 » (+20 %) à ce qu'on avait déjà.
	var en_plus := multiplicateur - 1.0
	if categorie_attaques != &"":
		var actuel: float = joueur.multiplicateurs_categories.get(categorie_attaques, 1.0)
		joueur.multiplicateurs_categories[categorie_attaques] = actuel + en_plus
	if statut != null:
		var actuel_statut: float = joueur.multiplicateurs_statuts.get(statut.tag, 1.0)
		joueur.multiplicateurs_statuts[statut.tag] = actuel_statut + en_plus


# Le catalogue ne l'écarte pas parce qu'on l'a déjà : c'est est_disponible() qui compte les prises.
func est_cumulable() -> bool:
	return true


# Proposée tant qu'on l'a prise moins de « prises_max » fois (et qu'on a l'élément demandé).
func est_disponible(joueur: Joueur) -> bool:
	return joueur.bonus_obtenus.count(self) < prises_max and a_l_element_requis(joueur)


# Un coup du joueur qui porte « element_des_coups », ou un coup de sort qui porte
# « element_des_sorts » : +20 % par prise (comme pour le statut).
func modifier_coup(joueur: Joueur, coup: Coup, _partie: int, _numero: int) -> void:
	if not _renforce_le_coup(coup):
		return
	var prises := joueur.bonus_obtenus.count(self)
	coup.degats *= 1.0 + (multiplicateur - 1.0) * prises


func _renforce_le_coup(coup: Coup) -> bool:
	if element_des_coups != null and element_des_coups in coup.elements:
		return true
	if element_des_sorts == null or not coup.par_sort or not element_des_sorts in coup.elements:
		return false
	# Un sort déjà renforcé par sa catégorie (ex. une catégorie « eau ») ne l'est pas deux fois.
	return categorie_attaques == &"" or coup.attaque == null \
		or coup.attaque.categorie != categorie_attaques
