# arme.gd
# Décrit une arme et son set d'attaques. Dans Hyper, une arme = une classe :
# elle définit toute la façon de combattre.
# Le set d'attaques a trois parties :
# - un combo (appui court sur « attaque », plusieurs fois de suite) ;
# - une attaque chargée (maintenir « attaque » puis relâcher) ;
# - une attaque spéciale (bouton « attaque_speciale »), avec un temps de recharge.
# Plus tard, ce set évoluera selon l'utilisation de l'arme (voir docs/DESIGN.md).
class_name Arme
extends Resource

@export var nom: String = "Arme"

@export_group("Combo (appui court)")
## Les coups enchaînés en appuyant plusieurs fois sur « attaque ».
@export var combo: Array[Attaque] = []
## Temps (s) sans attaquer au bout duquel le combo repart du premier coup.
@export var delai_enchainement: float = 0.6

@export_group("Attaque chargée (appui long)")
## L'attaque lancée en relâchant le bouton après l'avoir maintenu.
@export var attaque_chargee: Attaque
## Temps (s) qu'il faut maintenir le bouton pour que l'attaque soit chargée.
@export var duree_charge: float = 0.45

@export_group("Attaque spéciale (2e bouton)")
## L'attaque lancée avec le bouton « attaque_speciale ».
@export var attaque_speciale: Attaque
## Temps (s) avant de pouvoir réutiliser l'attaque spéciale.
@export var recharge_speciale: float = 2.5
