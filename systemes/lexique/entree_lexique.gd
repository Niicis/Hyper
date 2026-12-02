# entree_lexique.gd
# Une entrée du Lexique (menu Pause, onglet « Lexique ») : une catégorie, un titre et un texte.
# Les entrées sont rangées dans donnees/lexique.tres. À chaque nouveauté du jeu (élément,
# salle, personnage, statut...), on y ajoute une entrée.
class_name EntreeLexique
extends Resource

## La catégorie où ranger l'entrée (ex. « Salles »). Les catégories s'affichent dans l'ordre
## de leur première entrée.
@export var categorie: String = "Les bases"
@export var titre: String = ""
## Un emoji devant le titre (facultatif ; il doit faire partie de la police des emojis).
@export var icone: String = ""
@export_multiline var texte: String = ""
