# amelioration_roulade_renfort.gd
# Une carte qui RENFORCE une amélioration de roulade déjà prise (étape 176).
# Exemple : « Pas de l'éclair 2 » renforce le « Pas de l'éclair » : la charge touche un ennemi
# de plus, fait 15 dégâts de plus, compte comme un projectile, et va 2 fois plus loin.
# Cette carte ne fait rien seule : c'est l'amélioration renforcée (AmeliorationRoulade) qui
# lit ses réglages dans les objets du joueur, à chaque roulade.
class_name AmeliorationRouladeRenfort
extends Amelioration

## L'amélioration de roulade renforcée (ex. le Pas de l'éclair). (Type « Amelioration » et pas
## « AmeliorationRoulade » : deux scripts qui se citent l'un l'autre gênent Godot à la fermeture.)
@export var renforce: Amelioration
## Ennemis touchés en plus par la charge.
@export var cibles_en_plus: int = 1
## Dégâts en plus de la charge.
@export var degats_en_plus: float = 15.0
## La portée de la charge est multipliée par ce nombre (2 = deux fois plus loin).
@export var facteur_portee: float = 2.0
## Si coché : la charge compte comme un projectile (les objets des projectiles la renforcent,
## ex. la Lentille du mage).
@export var comme_projectile: bool = true
