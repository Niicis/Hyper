# portail.gd
# Un portail : quand le joueur entre dedans, il change de lieu
# (commencer une partie depuis le hub, ou revenir au hub).
# Area3D : une zone invisible qui détecte ce qui entre et sort,
# sans bloquer le passage.
class_name Portail
extends Area3D

# Où mène le portail.
enum Destination { PARTIE, HUB }

@export var destination: Destination = Destination.PARTIE
## Texte affiché au-dessus du portail.
@export var texte: String = "Commencer une partie"
## Si faux, le portail reste éteint jusqu'à ce qu'on l'active (fin de salle).
@export var actif_au_depart: bool = true

var actif: bool = false

@onready var etiquette: Label3D = $Etiquette


func _ready() -> void:
	etiquette.text = texte
	# Le signal « body_entered » est émis quand un corps physique entre dans la zone.
	body_entered.connect(_quand_un_corps_entre)
	if actif_au_depart:
		activer()
	else:
		desactiver()


func activer() -> void:
	actif = true
	visible = true


func desactiver() -> void:
	actif = false
	visible = false


func _quand_un_corps_entre(corps: Node3D) -> void:
	# On ne réagit qu'au joueur, et seulement si le portail est allumé.
	if not actif or not corps.is_in_group(&"joueur"):
		return
	actif = false  # une seule fois
	match destination:
		Destination.PARTIE:
			Jeu.commencer_partie()
		Destination.HUB:
			Jeu.aller_au_hub()
