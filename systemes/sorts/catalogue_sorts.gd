# catalogue_sorts.gd
# La liste de tous les sorts du jeu (affichée chez le maître d'armes, où l'on
# choisit son sort de départ). Fichier : donnees/sorts/catalogue.tres.
class_name CatalogueSorts
extends Resource

@export var sorts: Array[Sort] = []
