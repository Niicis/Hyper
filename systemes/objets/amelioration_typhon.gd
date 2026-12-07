# amelioration_typhon.gd
# Amélioration « Typhon mystique » (élément combiné Njord = Eau + Vent, étape 168).
# Quand le joueur lance son sort (n'importe lequel) et qu'il y a au moins une orbe d'eau
# sur le terrain, toutes les orbes d'eau sont attirées vers lui et tourbillonnent autour de lui.
# Pendant ce temps, elles sont indestructibles, ne s'évaporent pas, et chacune frappe chaque
# ennemi qu'elle croise (au plus une fois par tour).
# Durée : 3 s + 1 s par Vent arrière que le joueur porte au lancer, puis +1 s à chaque
# nouveau Vent arrière qu'il reçoit pendant le typhon.
# Ce fichier ne contient que les RÉGLAGES : l'effet lui-même est le nœud TyphonMystique
# (acteurs/effets/typhon_mystique.gd), ajouté au joueur quand il prend la carte.
# Typhon mystique 2 et 3 (étape 229) sont des cartes de cette même classe, aux réglages plus
# forts : la DERNIÈRE carte prise règle le typhon (comme Kirin 2). Elles reprennent donc aussi
# les réglages des cartes d'avant.
class_name AmeliorationTyphon
extends Amelioration

## Durée (s) du typhon, sans Vent arrière.
@export var duree_de_base: float = 3.0
## Le statut qui le prolonge (Vent arrière) : +« secondes_par_statut » par cumul porté au
## lancer, puis à chaque fois que le joueur le reçoit de nouveau.
@export var statut_prolongeant: Statut
@export var secondes_par_statut: float = 1.0
## Le coup porté par chaque orbe à un ennemi, une fois par tour (5 dégâts depuis l'étape 229,
## 10 avec Typhon mystique 3). Sans recul :
## sinon chaque coup donnerait un Vent arrière, et le typhon ne finirait jamais.
@export var attaque: Attaque
## Distance (m) des orbes au joueur quand elles tournent.
@export var rayon: float = 2.0
## Nombre de tours par seconde.
@export var tours_par_seconde: float = 1.0
## Typhon mystique 2 : les orbes tournent plus vite, de cette part par cumul du statut
## « statut_prolongeant » (Vent arrière) que le joueur porte (0,15 = +15 % par cumul).
@export var acceleration_par_statut: float = 0.0
## Typhon mystique 3 : la taille des orbes d'eau du joueur (1,5 = 50 % plus grosses), toujours,
## pas seulement pendant le typhon (voir OrbeEau._ready).
@export var taille_orbes: float = 1.0


func appliquer(joueur: Joueur) -> void:
	# super() : la carte est rangée avec les objets du joueur (inventaire).
	super(joueur)
	TyphonMystique.ajouter(joueur, self)
