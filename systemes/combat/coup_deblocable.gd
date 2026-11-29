# coup_deblocable.gd
# Un coup de combo qu'une arme peut débloquer : l'attaque elle-même, et le
# nombre d'utilisations de l'arme qu'il faut atteindre pour l'obtenir.
# Une fois débloqué, on peut le placer dans son combo chez le maître d'armes.
class_name CoupDeblocable
extends Resource

## L'attaque (un fichier .tres de donnees/armes/<arme>/).
@export var attaque: Attaque
## Utilisations de l'arme nécessaires pour débloquer ce coup (0 = disponible dès le départ).
@export var utilisations_requises: int = 0
