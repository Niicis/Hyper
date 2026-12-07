# mise_a_jour.gd
# Une mise à jour du jeu, lue sur le panneau en bois du hub (étape 222) : son numéro, sa date
# et un résumé de ce qui a changé. Toutes les mises à jour sont rangées dans la fiche
# donnees/mises_a_jour.tres (NotesMisesAJour) : à chaque nouvelle mise à jour, on y en ajoute une.
class_name MiseAJour
extends Resource

## Le numéro de la mise à jour (1, 2, 3...), écrit en haut du message.
@export var numero: int = 1
## Sa date, écrite telle quelle (ex. « 07/12/2026 »).
@export var date: String = ""
## Le résumé : une ligne par nouveauté (commencer chaque ligne par « • »).
@export_multiline var resume: String = ""
