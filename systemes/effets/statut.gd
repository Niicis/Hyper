# statut.gd
# Un statut : un état temporaire posé sur une cible (brûlure, étourdi...).
# Tout est décrit par des données : ce script ne fait que les ranger.
# C'est le composant « Statuts » de chaque personnage qui les applique.
class_name Statut
extends Resource

@export var nom: String = "Statut"
## Étiquette (« tag ») qui identifie le statut. Plus tard, les réactions entre
## éléments s'appuieront dessus (« si la cible a le tag brulure... »).
@export var tag: StringName = &"statut"
@export var couleur: Color = Color(1, 1, 1)
## Durée en secondes. Un nouveau coup la remet au maximum.
@export var duree: float = 3.0
## Écrire son nom au-dessus de la tête du HÉROS (étape 260) : ses statuts ne sont plus écrits
## au-dessus de lui depuis l'étape 249 (petits carrés en haut de l'écran), sauf les bonus
## importants qui changent sa façon de jouer (Substitution, Plasma, Supersub, Surcharge...).
@export var montre_sur_le_heros: bool = false

@export_group("Effets")
## Dégâts infligés chaque seconde tant que le statut dure (0 = aucun).
@export var degats_par_seconde: float = 0.0
## Points de vie RENDUS par seconde au joueur qui porte ce statut (ex. Régénération de la
## Potion d'eau : 2). Comme les dégâts, ils arrivent une fois par seconde. Étape 215.
@export var soin_par_seconde: float = 0.0
## Si vrai, la cible ne peut plus bouger ni attaquer.
@export var immobilise: bool = false
## Après ce statut, un ENNEMI y « résiste » (ne peut plus le recevoir) pendant ce temps, en
## secondes, compté à partir de la fin du statut. Ex. Étourdi : 10. 0 = pas de résistance.
@export var resistance_apres: float = 0.0
## Si vrai, la cible ne peut plus être soignée (« Anti-soin », posé par M le Maudit).
@export var bloque_soins: bool = false
## Tant que ce statut dure, chaque coup du joueur qui le porte pose aussi cet élément
## (ou des cumuls en plus s'il le pose déjà). Ex. la Surcharge : 1 charge de foudre en plus.
@export var element_des_coups: Element
@export var cumuls_element_des_coups: int = 1
## Tant que ce statut est sur le joueur, ses coups gagnent cette part de sa VITESSE DE DÉPLACEMENT
## en dégâts (0.1 = 10 % : +10 % de dégâts à vitesse normale, +13 % s'il va 30 % plus vite...).
## Ex. la Surcharge.
@export var degats_selon_vitesse: float = 0.0
## Vitesse de déplacement : 1 = normale, 0,5 = moitié moins vite, 1,3 = 30 % plus vite.
@export_range(0.0, 3.0) var facteur_vitesse: float = 1.0
## Vitesse d'attaque (joueur) : 1 = normale, 1,3 = coups 30 % plus rapides.
@export_range(0.1, 3.0) var facteur_vitesse_attaque: float = 1.0
## Le porteur subit plus de dégâts des coups (0.2 = +20 %). Ex. « Fragilisé » (Coupe-vent).
@export var degats_recus_en_plus: float = 0.0
## Multiplie les dégâts DIRECTS (les coups, pas les brûlures...) infligés par le joueur qui le
## porte. Ex. Bouclier de feu : 0,7 (30 % de moins).
@export var facteur_degats_infliges: float = 1.0
## Part des dégâts directs reçus par le joueur qui est RENVOYÉE à l'ennemi qui l'a frappé,
## par cumul. Ex. Épines : 0,05 (5 % par cumul ; 10 cumuls = 50 %).
@export var renvoi_degats_par_cumul: float = 0.0
## Multiplie la vitesse de la roulade du joueur (ex. 1,05 : 5 % plus rapide, même distance).
@export_range(0.1, 3.0) var facteur_vitesse_roulade: float = 1.0
## Multiplie la taille de la zone touchée par les coups de l'ARME du joueur qui le porte
## (2 = deux fois plus grande : portée et largeur ; ses projectiles aussi). Ex. la Surcharge.
@export_range(0.1, 4.0) var facteur_zone_coups: float = 1.0
## L'adhérence au sol du joueur (étape 253, le Verglas) : 1 = normale ; plus petite, il GLISSE
## (sa marche change de direction lentement, il garde son élan).
@export_range(0.02, 1.0) var adherence: float = 1.0
## Si coché : pendant ce statut, la zone des coups du joueur s'illumine de petits éclairs
## (de la couleur du statut). Ex. la Surcharge.
@export var eclairs_zone_coups: bool = false
## Si coché : le porteur est CACHÉ, les ennemis ne le visent plus (ils l'oublient et ne le
## choisissent plus comme cible). Ex. « Invisible », après la Substitution de l'arme de jet.
@export var invisible: bool = false

@export_group("Cumuls")
## Nombre maximum de cumuls (« stacks »). 1 = pas de cumul.
@export var cumuls_max: int = 1
## Maximum de cumuls SUR LE HÉROS, s'il est plus petit (0 = comme cumuls_max). Ex. la Fureur :
## 10 pour le loup-garou, 3 pour le héros (étape 249).
@export var cumuls_max_joueur: int = 0
## Statut déclenché quand on atteint le maximum de cumuls (les cumuls disparaissent).
@export var statut_au_max: Statut
## Si coché : les dégâts par seconde sont multipliés par le nombre de cumuls
## (ex. brûlure à 5/s : 3 cumuls = 15 dégâts par seconde).
@export var degats_par_cumul: bool = false
## Si coché : les facteurs de vitesse (déplacement, attaque, roulade) s'ajoutent à chaque cumul
## (ex. 1,15 : +15 % par cumul ; 4 cumuls = +60 %). Ex. la Fureur du loup-garou.
@export var vitesse_par_cumul: bool = false
## Toutes les N secondes, il perd 1 cumul (0 = jamais). Ex. la Fureur : 1 cumul toutes les 3 s.
## Chaque cumul gagné relance ce compte à rebours (rien n'est perdu dans les N s qui
## suivent un gain).
@export var perte_cumul_intervalle: float = 0.0

@export_group("Effet pendant le statut")
## Si renseigné : cette scène est posée sur le porteur tant que le statut dure, puis retirée
## (étape 165). Ex. « Aspiration » : un tourbillon qui attire tout autour du monstre
## (acteurs/effets/aspiration.tscn).
@export var scene_pendant: PackedScene

@export_group("Éclatement")
## Si renseigné : au maximum de cumuls, ou quand son porteur meurt, le statut « éclate » :
## un projectile par cumul (cette scène), lancé vers les ennemis les plus proches.
## Ex. « Mouillé » : des gouttes d'eau.
@export var scene_eclatement: PackedScene
## Ce que font ces projectiles (dégâts, vitesse, portée).
@export var attaque_eclatement: Attaque
## Temps (s) pendant lequel les projectiles flottent avant de partir.
@export var delai_eclatement: float = 0.5


# Est-ce un MALUS (il gêne son porteur) ? Sinon c'est un bonus. Sert à ranger les statuts du
# héros en deux lignes de carrés de couleur (StatutsHeros, étape 249).
func est_un_malus() -> bool:
	return degats_par_seconde > 0.0 or immobilise or bloque_soins or facteur_vitesse < 1.0 \
		or facteur_vitesse_attaque < 1.0 or degats_recus_en_plus > 0.0 \
		or facteur_degats_infliges < 1.0 or facteur_vitesse_roulade < 1.0 or adherence < 1.0
