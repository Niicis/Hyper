# deblocage.gd
# Une chose à débloquer chez la Collectionneuse, avec de l'Essence :
# une arme, un sort ou un objet, et son prix.
# Tant qu'elle n'est pas débloquée, elle n'apparaît pas en partie (coffres,
# Shopper), et on ne peut pas la choisir chez le maître d'armes.
# Ce qui n'est PAS dans la liste de la Collectionneuse est disponible dès le départ.
# Certaines choses demandent d'abord un exploit (voir exploit.gd).
class_name Deblocage
extends Resource

## L'arme, le sort ou l'objet à débloquer (un fichier .tres).
@export var contenu: Resource
## Son prix, en Essence.
@export var prix: int = 20
## L'exploit à réussir avant de pouvoir l'acheter (vide = achetable dès le départ).
## Tant qu'il n'est pas réussi, la Collectionneuse l'affiche « ??? ».
@export var exploit: Exploit
