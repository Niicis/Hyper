# amelioration_kirin.gd
# Amélioration « Kirin » (élément combiné Aquafulgur = Eau + Foudre, étape 171).
# Les orbes d'eau du joueur ne disparaissent plus au premier contact : elles ont 3 vies.
# Chaque contact (le joueur qui la ramasse : soin ; un monstre qui la touche : dégâts) enlève
# 1 vie et donne 1 charge de foudre à l'orbe. À 3 charges (donc au 3e contact), elle lance un
# éclair sur un ennemi au hasard (30 dégâts et 1 charge de foudre), puis disparaît.
# Ce fichier ne contient que les RÉGLAGES : c'est l'orbe (acteurs/effets/orbe_eau.gd) qui regarde
# si son joueur a cette carte et qui fait le travail.
class_name AmeliorationKirin
extends Amelioration

## Nombre de contacts que l'orbe supporte avant de disparaître.
@export var vies: int = 3
## Charges de foudre nécessaires pour lancer un éclair.
@export var charges_pour_eclair: int = 3
## Pause (s) après un contact : l'orbe ne réagit plus pendant ce temps (sinon le joueur qui
## reste dessus lui enlèverait ses 3 vies en 3 images).
@export var pause_apres_contact: float = 1.0
## L'attaque de l'éclair (donnees/attaques/eclair.tres : 30 dégâts et la foudre).
@export var attaque_eclair: Attaque
