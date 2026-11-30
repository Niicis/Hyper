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


# Quand le joueur vient de vaincre un ennemi.
func quand_ennemi_vaincu(_joueur: Joueur, _ennemi: Node3D) -> void:
	pass


# Au début d'une roulade.
func debut_roulade(_joueur: Joueur) -> void:
	pass


# À chaque pas de physique pendant une roulade.
func pendant_roulade(_joueur: Joueur, _delta: float) -> void:
	pass
