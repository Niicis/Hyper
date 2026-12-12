# amelioration_kirin.gd
# Amélioration « Kirin » (élément combiné Aquafulgur = Eau + Foudre ; refaite à l'étape 216,
# puis à l'étape 255). Les orbes d'eau du joueur s'envolent et s'accumulent dans un énorme
# NUAGE NOIR au-dessus de lui, qui grossit avec chaque orbe. Deux temps :
# 1. Il SE CHARGE : il ne pleut pas encore ; toutes les « orbes_par_eclair » orbes (5), il lance
#    un ÉCLAIR classique (30 dégâts + 1 charge de foudre) sur l'ennemi le plus proche du joueur.
# 2. PLEIN (35 orbes ; Kirin 2 : 50), il PLEUT pendant « duree_pluie » secondes (35 ; Kirin 2 :
#    50) : le joueur est soigné toutes les 2 s, et toutes les 5 s le nuage FOUDROIE (un gros
#    éclair bleu dans une large zone). Puis il se dissipe.
# Un nouveau nuage ne peut commencer à se former que 30 s après la fin du précédent : pendant
# ce temps, les orbes d'eau restent au sol, normales (soin ou dégâts au contact).
# Kirin 2 est une 2e carte de la même sorte, aux réglages plus forts : c'est la DERNIÈRE carte
# Kirin prise qui règle le nuage.
# Ce fichier ne contient que les RÉGLAGES : le nuage lui-même est le nœud NuageKirin
# (acteurs/effets/nuage_kirin.gd), ajouté au joueur quand il prend la carte.
class_name AmeliorationKirin
extends Amelioration

@export_group("Le nuage")
## Nombre d'orbes que le nuage peut contenir. Plein, il se met à pleuvoir.
@export var orbes_max: int = 35
## Temps (s) d'attente après la fin d'un nuage, avant qu'un nouveau puisse se former.
@export var delai_entre_nuages: float = 30.0

@export_group("Les éclairs (pendant qu'il se charge)")
## Un éclair toutes les ... orbes reçues.
@export var orbes_par_eclair: int = 5
## L'attaque de l'éclair (donnees/attaques/eclair.tres : 30 dégâts, la foudre).
@export var attaque_eclair: Attaque

@export_group("La pluie (une fois plein)")
## Temps (s) pendant lequel il pleut, une fois le nuage plein.
@export var duree_pluie: float = 35.0
## PV rendus au joueur à chaque soin de la pluie.
@export var soin_pluie: float = 5.0
## Temps (s) entre deux soins de la pluie.
@export var intervalle_pluie: float = 2.0
## Temps (s) entre deux foudroiements, pendant la pluie.
@export var intervalle_foudroiements: float = 5.0
## L'attaque d'un foudroiement (donnees/attaques/foudroiement.tres : la foudre, sans recul).
@export var attaque_foudroiement: Attaque
## Dégâts de chaque foudroiement (remplacent ceux de l'attaque).
@export var degats_foudroiement: float = 100.0
## Rayon (m) de la zone touchée autour du point où tombe l'éclair.
@export var rayon_foudroiement: float = 3.5


func appliquer(joueur: Joueur) -> void:
	# super() : la carte est rangée avec les objets du joueur (inventaire).
	super(joueur)
	NuageKirin.ajouter(joueur, self)
