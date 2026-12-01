# type_salle.gd
# Un type de salle (« Combat », « Combat difficile », « Fontaine de soin », « Mini-boss »).
# Il décrit ce qu'on trouve derrière une porte. C'est la partie (niveaux/partie.gd)
# qui tire les types proposés et fabrique la salle choisie.
# Ajouter un type de salle = créer un fichier .tres dans donnees/salles/.
class_name TypeSalle
extends Resource

@export var nom: String = "Salle"
## Texte court affiché au-dessus de la porte.
@export_multiline var description: String = ""
## Couleur de la porte.
@export var couleur: Color = Color(1, 1, 1)
## Les plans de salle possibles : l'un d'eux est tiré au hasard.
@export var plans: Array[PackedScene] = []

@export_group("Combat")
## Les ennemis qui peuvent apparaître dans les vagues (chacun est tiré au hasard).
## Plus un ennemi est présent de fois dans la liste, plus il est fréquent.
@export var ennemis: Array[PackedScene] = []
## Nombre d'ennemis de chaque vague (vide = pas de combat).
@export var vagues: Array[int] = []
## Multiplie l'expérience rapportée par chaque ennemi.
@export var multiplicateur_experience: float = 1.0
## Si vrai, un coffre (1 trésor parmi 3) apparaît quand les ennemis sont vaincus.
@export var contient_tresor: bool = false
## L'or lâché par les ennemis de cette salle est multiplié par ce nombre (ex. 2 : « Combat doré »).
@export var multiplicateur_or: float = 1.0
## Nombre de coffres au trésor (si « Contient Tresor » est coché).
@export var nombre_coffres: int = 1
## Un coffre spécial posé en plus, à la fin de la salle (ex. le trésor de Midas).
@export var coffre_en_plus: PackedScene
## Un personnage posé au milieu de la salle dès l'arrivée (ex. le Parieur).
@export var scene_pnj: PackedScene

@export_group("Tirage")
## Chance relative d'être proposé derrière une porte (0 = jamais tiré au hasard).
@export var poids: float = 1.0
## Salle SPÉCIALE (liste « Types Speciaux » de la partie) : au lieu d'être tirée au poids, elle
## remplace une des portes avec cette chance (0,05 = une fois sur vingt). Jamais la porte du boss.
@export_range(0.0, 1.0) var chance_speciale: float = 0.0
