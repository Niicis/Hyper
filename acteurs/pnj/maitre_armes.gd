# maitre_armes.gd
# Le maître d'armes, un personnage (PNJ) du hub. Quand le joueur est à côté de
# lui, un texte l'invite à parler ; avec le bouton « interagir » (E ou B),
# il ouvre le menu des armes : avancement de chaque arme et choix du combo.
extends StaticBody3D

var joueur_proche: bool = false

@onready var zone_dialogue: Area3D = $ZoneDialogue
@onready var invite: Label3D = $Invite
@onready var menu: MenuArmes = $MenuArmes


func _ready() -> void:
	invite.visible = false
	zone_dialogue.body_entered.connect(_quand_un_corps_entre)
	zone_dialogue.body_exited.connect(_quand_un_corps_sort)


# Quand le menu est ouvert, le jeu est en pause : cette fonction ne tourne plus.
func _process(_delta: float) -> void:
	if joueur_proche and not menu.est_ouvert() and Input.is_action_just_pressed("interagir"):
		menu.ouvrir()


func _quand_un_corps_entre(corps: Node3D) -> void:
	if corps is Joueur:
		joueur_proche = true
		invite.visible = true


func _quand_un_corps_sort(corps: Node3D) -> void:
	if corps is Joueur:
		joueur_proche = false
		invite.visible = false
