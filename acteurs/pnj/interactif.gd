# interactif.gd
# Un point d'interaction réutilisable (scène interaction.tscn) : quand le joueur
# est à côté, une invite s'affiche (« E ou B : ... ») ; quand il appuie sur
# « interagir », le signal « interagi » est émis. On l'ajoute comme enfant d'un
# PNJ, d'un coffre, d'un pupitre..., qui écoute ce signal.
class_name Interactif
extends Node3D

signal interagi

## Le texte de l'invite (ex. « E ou B : acheter »).
@export var texte_invite: String = "E ou B : parler"
## Si faux, l'interaction est désactivée (ex. un coffre déjà ouvert).
@export var actif: bool = true

var joueur_proche: bool = false

@onready var zone: Area3D = $ZoneDialogue
@onready var invite: Label3D = $Invite


func _ready() -> void:
	invite.text = texte_invite
	invite.visible = false
	zone.body_entered.connect(_quand_un_corps_entre)
	zone.body_exited.connect(_quand_un_corps_sort)


# Quand un menu est ouvert, le jeu est en pause : cette fonction ne tourne plus.
func _process(_delta: float) -> void:
	invite.visible = joueur_proche and actif
	if joueur_proche and actif and Input.is_action_just_pressed("interagir"):
		interagi.emit()


func _quand_un_corps_entre(corps: Node3D) -> void:
	if corps is Joueur:
		joueur_proche = true


func _quand_un_corps_sort(corps: Node3D) -> void:
	if corps is Joueur:
		joueur_proche = false
