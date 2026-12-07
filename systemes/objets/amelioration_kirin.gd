# amelioration_kirin.gd
# Amélioration « Kirin » (élément combiné Aquafulgur = Eau + Foudre ; refaite à l'étape 216).
# Les orbes d'eau du joueur s'envolent et s'accumulent dans un énorme NUAGE NOIR au-dessus de
# lui, qui grossit avec chaque orbe :
# - dès 10 orbes, il pleut : le joueur est soigné de 5 PV toutes les 2 secondes jusqu'à la fin
#   du nuage ;
# - à 15 orbes, puis toutes les 5 orbes (20, 25, 30, 35), le nuage FOUDROIE les ennemis :
#   un gros éclair bleu de 100 dégâts dans une large zone ;
# - à 35 orbes (son maximum), après son dernier foudroiement, il se dissipe.
# Un nouveau nuage ne peut commencer à se former que 30 s après la fin du précédent : pendant
# ce temps, les orbes d'eau restent au sol, normales (soin ou dégâts au contact).
# Kirin 2 est une 2e carte de la même sorte, aux réglages plus forts (50 orbes au plus, donc
# 8 foudroiements, de 150 dégâts ; pluie de 10 PV toutes les 2 secondes) : c'est la DERNIÈRE
# carte Kirin prise qui règle le nuage.
# Étape 236 : dégâts et soins divisés par 2 (avant : 200 / 300 dégâts, 5 / 10 PV par seconde).
# Ce fichier ne contient que les RÉGLAGES : le nuage lui-même est le nœud NuageKirin
# (acteurs/effets/nuage_kirin.gd), ajouté au joueur quand il prend la carte.
class_name AmeliorationKirin
extends Amelioration

@export_group("Le nuage")
## Nombre d'orbes que le nuage peut contenir. Il se dissipe quand il les a toutes
## (après son dernier foudroiement).
@export var orbes_max: int = 35
## Temps (s) d'attente après la fin d'un nuage, avant qu'un nouveau puisse se former.
@export var delai_entre_nuages: float = 30.0

@export_group("La pluie")
## Nombre d'orbes à partir duquel il pleut.
@export var orbes_pour_pluie: int = 10
## PV rendus au joueur à chaque soin de la pluie, tant qu'il pleut.
@export var soin_pluie: float = 5.0
## Temps (s) entre deux soins de la pluie.
@export var intervalle_pluie: float = 2.0

@export_group("Les foudroiements")
## Nombre d'orbes du 1er foudroiement ; puis un foudroiement toutes les
## « orbes_entre_foudroiements » orbes.
@export var orbes_premier_foudroiement: int = 15
@export var orbes_entre_foudroiements: int = 5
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
