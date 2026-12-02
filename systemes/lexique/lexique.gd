# lexique.gd
# Le Lexique du jeu (menu Pause, onglet « Lexique ») : tout ce qu'il faut savoir.
# - « elements » : les éléments du joueur, expliqués automatiquement (nom, emoji, description
#   de leur fichier) dans la catégorie « Éléments » ;
# - « entrees » : toutes les autres explications (EntreeLexique), écrites à la main.
# Fichier : donnees/lexique.tres. À COMPLÉTER à chaque nouveauté du jeu.
class_name Lexique
extends Resource

@export var elements: Array[Element] = []
@export var entrees: Array[EntreeLexique] = []
