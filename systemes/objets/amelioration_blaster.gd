# amelioration_blaster.gd
# Amélioration « Blaster » (élément combiné Plasma = Feu + Foudre, étape 223, demande du
# 07/12/2026).
# - Dès qu'il la prend : les coups de son ARME (combo, attaque chargée, spéciale) ne posent plus
#   de Brûlure et ne laissent plus de zone de flammes au sol (les sorts, eux, gardent le feu).
# - Chaque ennemi que le joueur étourdit lui donne 1 charge de plasma (affichée au-dessus de
#   lui) ; un boss étourdi en donne 2 (étape 227). Les charges ne se perdent jamais.
# - À 5 charges, il entre dans l'ÉTAT Plasma pendant 7 s : +25 % de vitesse de déplacement et
#   d'attaque, et le 3e coup de son combo lance un rayon d'énergie (jaune au bord rouge), tout
#   droit devant lui et très loin : 200 dégâts (400 sur un boss, étape 227) et 5 Brûlures à
#   chaque ennemi touché, et une traînée de feu au sol qui reste 10 s.
# - L'état ne peut revenir que 10 s après sa fin.
# Ce fichier contient les RÉGLAGES et reçoit les crochets ; l'état lui-même est le nœud
# EtatPlasma (acteurs/effets/etat_plasma.gd), ajouté au joueur quand il prend la carte.
class_name AmeliorationBlaster
extends Amelioration

## L'élément que les coups de l'arme ne posent plus (le feu : plus de Brûlure, plus de zone).
@export var element_retire: Element
## Le statut qui donne une charge quand le joueur le pose sur un ennemi (Étourdi).
@export var statut_declencheur: Statut
## Le statut qui compte les charges sur le joueur (« Plasma », 5 au plus).
@export var statut_charges: Statut
## Charges gagnées quand l'ennemi étourdi est un boss (boss de monde, mini-boss, M le Maudit).
@export var charges_si_boss: int = 2
## Le statut posé sur le joueur pendant l'état (7 s, +25 % de vitesse et de vitesse d'attaque).
@export var statut_etat: Statut
## Temps (s) après la fin de l'état avant qu'il puisse revenir.
@export var delai_reactivation: float = 10.0

@export_group("Rayon")
## Le coup du combo qui lance le rayon pendant l'état (3 = le 3e).
@export var numero_coup_rayon: int = 3
## Le rayon : ses dégâts (66,5), sa longueur (portée), sa largeur (largeur_rectangle), son élément.
@export var attaque_rayon: Attaque
## Les dégâts du rayon sont multipliés par ça contre un boss (mini-boss et M le Maudit compris).
## (Étape 248 : × 1,34 au lieu de × 2, et le rayon passe de 200 à 133 dégâts ; étape 249 : 66,5 ;
## étape 274 : × 1, plus de bonus contre les boss.)
@export var facteur_degats_boss: float = 1.0
## Les Brûlures posées par le rayon sur chaque ennemi touché.
@export var cumuls_brulure_rayon: int = 5
## La traînée de feu laissée au sol tout le long du rayon (une scène ZoneTrainee, d'un seul
## morceau : voir acteurs/effets/zone_trainee.gd).
@export var scene_zone_rayon: PackedScene
## Combien de temps (s) la traînée de feu reste au sol.
@export var duree_zone_rayon: float = 10.0
## Tous les combien de mètres on vérifie qu'il y a du sol sous la traînée (elle s'arrête dans
## les murs et hors de la salle).
@export var ecart_zones_rayon: float = 0.8


func appliquer(joueur: Joueur) -> void:
	# super() : la carte est rangée avec les objets du joueur (inventaire).
	super(joueur)
	if element_retire != null and not element_retire in joueur.elements_retires_de_l_arme:
		joueur.elements_retires_de_l_arme.append(element_retire)
	EtatPlasma.ajouter(joueur, self)


func quand_statut_pose(joueur: Joueur, ennemi: Ennemi, statut: Statut) -> void:
	if statut_declencheur == null or statut.tag != statut_declencheur.tag:
		return
	var etat := EtatPlasma.de(joueur)
	if etat != null:
		var nombre := charges_si_boss if ennemi is Boss else 1
		# Plus tard (fin de l'image) : on est en pleine pose de l'étourdissement.
		etat.gagner_charge.call_deferred(nombre)
