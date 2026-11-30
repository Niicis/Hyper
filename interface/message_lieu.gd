# message_lieu.gd
# Le message d'un lieu (hub, salle d'essai, partie) : « Salle 3 / 6 : Combat »,
# « Salle terminée ! Choisis ta prochaine salle. »...
# Pour alléger l'écran de jeu, il n'est PAS affiché pendant le jeu : le menu Pause
# (le HUD) va le chercher dans le groupe « message_lieu » et l'écrit en haut de l'inventaire.
# On garde un Label : son texte se change dans l'éditeur (hub, salle d'essai) ou par
# le code (partie.gd), comme avant.
class_name MessageLieu
extends Label

const GROUPE: StringName = &"message_lieu"


func _ready() -> void:
	add_to_group(GROUPE)
	visible = false
