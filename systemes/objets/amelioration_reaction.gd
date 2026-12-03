# amelioration_reaction.gd
# Amélioration qui donne au joueur une RÉACTION ÉLÉMENTAIRE (voir reaction_elementaire.gd).
# Ex. « Tempête de fuego » (Vents ardents) : un coup de vent sur un ennemi qui a 10 Brûlures
# ou plus fait naître une tornade de feu. Sans cette carte, la réaction n'a pas lieu.
# (C'est l'ennemi touché qui regarde les cartes du joueur : Ennemi._declencher_reactions.)
class_name AmeliorationReaction
extends Amelioration

## La réaction donnée (ex. donnees/reactions/tempete_de_fuego.tres).
@export var reaction: ReactionElementaire
