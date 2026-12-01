# objet.gd
# Un objet : un bonus passif gardé jusqu'à la fin de la partie. On le trouve dans
# les salles au trésor ou chez le Shopper (contre de l'or).
# C'est une sorte de Bonus (même nom, description, couleur). Chaque objet « écoute »
# certains moments du jeu grâce à des fonctions crochets, qui ne font rien ici :
# chaque type d'objet (une classe fille) remplace celles qui le concernent.
# Ajouter un objet d'un type existant = un fichier .tres dans donnees/objets/.
class_name Objet
extends Bonus

## Prix chez le Shopper, en pièces d'or.
@export var prix: int = 40


func appliquer(joueur: Joueur) -> void:
	joueur.ajouter_objet(self)


func categorie() -> String:
	return "Objet"


# Un objet ne se possède qu'une fois.
func est_disponible(joueur: Joueur) -> bool:
	return not self in joueur.objets


# --- Crochets ------------------------------------------------------------------------

# Juste avant qu'un coup du joueur parte vers une cible : l'objet peut le modifier.
# « partie » : la partie du set (Arme.Partie), ou -1 pour un sort.
# « numero » : la place du coup dans le combo (1, 2, 3), ou 0 hors combo.
func modifier_coup(_joueur: Joueur, _coup: Coup, _partie: int, _numero: int) -> void:
	pass


# Quand le joueur vient de vaincre un ennemi (ses statuts sont encore là).
func quand_ennemi_vaincu(_joueur: Joueur, _ennemi: Node3D) -> void:
	pass


# Juste après qu'un coup du joueur (épée, sort, projectile) a touché un ennemi
# (ses statuts, y compris ceux posés par ce coup, sont déjà là ; s'il vient d'être
# vaincu par ce coup, il n'en a plus). « coup.partie » dit de quelle partie du set il vient.
func quand_coup_porte(_joueur: Joueur, _ennemi: Ennemi, _coup: Coup) -> void:
	pass


# Quand le joueur vient de poser un statut (un malus : brûlure, charge de foudre,
# étourdissement...) sur un ennemi.
func quand_statut_pose(_joueur: Joueur, _ennemi: Ennemi, _statut: Statut) -> void:
	pass


# Quand un malus posé par le joueur « agit » sur un ennemi : il lui inflige des dégâts dans
# le temps (ex. chaque petit coup de la brûlure). « degats » : les dégâts de ce coup-là.
func quand_statut_agit(_joueur: Joueur, _ennemi: Ennemi, _statut: Statut, _degats: float) -> void:
	pass


# Quand un ennemi vient d'être DÉPLACÉ par le joueur : repoussé ou attiré par le vent
# (combo, Bourrasque...), poussé par la Roulade tempête, ou par un coup très fort.
func quand_ennemi_deplace(_joueur: Joueur, _ennemi: Ennemi) -> void:
	pass


# Quand le joueur reçoit un soin (« montant » : les PV rendus). Appelé par Joueur.soigner().
func quand_soigne(_joueur: Joueur, _montant: float) -> void:
	pass


# Quand le joueur se tient dans une zone au sol (ex. une zone de feu) ; appelé à chaque
# effet de la zone (environ toutes les 0,5 s).
func quand_dans_une_zone(_joueur: Joueur, _element: Element) -> void:
	pass


# Quand le joueur lance une attaque (arme) ou un sort offensif (« par_sort » vrai) : l'objet
# peut renforcer TOUS les coups de cette attaque, projectiles compris. Renvoie un
# multiplicateur de dégâts (1 = rien ; 1,9 = + 90 %). Ex. les Gantelets de force.
func quand_attaque_lancee(_joueur: Joueur, _par_sort: bool) -> float:
	return 1.0


# Au début d'une roulade.
func debut_roulade(_joueur: Joueur) -> void:
	pass


# À chaque pas de physique pendant une roulade.
func pendant_roulade(_joueur: Joueur, _delta: float) -> void:
	pass


# --- Outils pour les objets -------------------------------------------------------------

# Le joueur lance une attaque (par_sort faux) ou un sort offensif (par_sort vrai) : le
# multiplicateur de dégâts de tous les coups de cette attaque, donné par ses objets
# (ex. la Force des Gantelets). « static » : on l'appelle sur la classe,
# Objet.multiplicateur_attaque_lancee(joueur, false).
static func multiplicateur_attaque_lancee(joueur: Joueur, par_sort: bool) -> float:
	var multiplicateur := 1.0
	for objet in joueur.objets:
		multiplicateur *= objet.quand_attaque_lancee(joueur, par_sort)
	return multiplicateur


# Un malus du joueur vient d'infliger des dégâts à un ennemi : on prévient ses objets.
# (Appelé par le composant Statuts de l'ennemi.)
static func notifier_statut_agit(
	joueur: Joueur, ennemi: Ennemi, statut: Statut, degats: float
) -> void:
	for objet in joueur.objets:
		objet.quand_statut_agit(joueur, ennemi, statut, degats)


# Un ennemi vient d'être déplacé par le joueur : on prévient ses objets.
static func notifier_ennemi_deplace(joueur: Joueur, ennemi: Ennemi) -> void:
	for objet in joueur.objets:
		objet.quand_ennemi_deplace(joueur, ennemi)


# Le joueur est dans une zone de cet élément : on prévient ses objets.
static func notifier_joueur_dans_zone(joueur: Joueur, element: Element) -> void:
	for objet in joueur.objets:
		objet.quand_dans_une_zone(joueur, element)


# L'ennemi le plus proche de « depuis » (sans compter « exclu »), à moins de « portee » mètres.
func ennemi_le_plus_proche(depuis: Node3D, portee: float, exclu: Node3D = null) -> Ennemi:
	var meilleur: Ennemi = null
	var distance_min := portee
	for noeud in depuis.get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi == null or ennemi == exclu or ennemi == depuis:
			continue
		var ecart := ennemi.global_position - depuis.global_position
		ecart.y = 0.0
		if ecart.length() < distance_min:
			distance_min = ecart.length()
			meilleur = ennemi
	return meilleur
