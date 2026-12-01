# evenement_salle.gd
# Un « événement de salle » : une surprise qui peut tomber sur une salle de combat en
# y entrant (pas la salle du boss, ni la fontaine). Exemple : la « Maison de monstres »
# (donnees/evenements/maison_de_monstres.tres) : deux fois plus d'ennemis à chaque vague,
# puis le mini-boss du monde. La partie tire les événements (liste « Evenements » de
# niveaux/partie.tscn) ; ajouter un événement = créer un fichier .tres et l'y ajouter.
class_name EvenementSalle
extends Resource

@export var nom: String = "Événement"
## Le message affiché en grand quand l'événement commence.
@export_multiline var annonce: String = ""
## La couleur du message.
@export var couleur: Color = Color(1, 0.2, 0.15)
## Chance de tomber sur une salle de combat (0,1 = une fois sur dix).
@export_range(0.0, 1.0) var chance: float = 0.1
## Le nombre d'ennemis de chaque vague est multiplié par ce nombre.
@export var multiplicateur_vagues: float = 2.0
## Si coché : à la fin des vagues, le mini-boss du monde apparaît (réglage « Mini Boss » du Monde).
@export var avec_mini_boss: bool = true
## Coffres en plus à la fin, si la salle en a déjà un (salle au trésor).
@export var coffres_en_plus: int = 1
## Le coffre posé à la fin si la salle n'est PAS une salle au trésor (ex. un coffre au trésor,
## ou le coffre de statistique niveaux/commun/coffre_statistique.tscn) ; vide = aucun.
@export var coffre_sans_tresor: PackedScene
