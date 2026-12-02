# maitre_armes.gd
# Le maître d'armes, un personnage (PNJ) du hub. Quand le joueur est à côté de
# lui, un texte l'invite à parler ; avec le bouton « interagir » (E ou B, ou le
# bouton tactile), il ouvre le menu des armes : avancement de chaque arme et choix du combo.
# Un « ! » flotte au-dessus de lui tant qu'un coup débloqué n'a pas été vu dans son menu.
extends StaticBody3D

const TEXTE_INVITE: String = "E ou B : parler"

var joueur_proche: bool = false

@onready var zone_dialogue: Area3D = $ZoneDialogue
@onready var invite: Label3D = $Invite
@onready var menu: MenuArmes = $MenuArmes
@onready var nouveaute: Label3D = $Nouveaute


func _ready() -> void:
	# Le groupe « interactifs » : voir interactif.gd (bouton tactile pour interagir).
	add_to_group(&"interactifs")
	invite.visible = false
	zone_dialogue.body_entered.connect(_quand_un_corps_entre)
	zone_dialogue.body_exited.connect(_quand_un_corps_sort)
	Progression.nouveautes_changees.connect(_mettre_a_jour_nouveaute)
	_mettre_a_jour_nouveaute()


# Quand le menu est ouvert, le jeu est en pause : cette fonction ne tourne plus.
func _process(_delta: float) -> void:
	invite.visible = joueur_proche
	var texte := texte_action() if Ecran.tactile else TEXTE_INVITE
	if invite.text != texte:
		invite.text = texte
	if peut_interagir() and Input.is_action_just_pressed("interagir"):
		menu.ouvrir()


func _mettre_a_jour_nouveaute() -> void:
	nouveaute.visible = not Progression.nouveaux_coups().is_empty()


func peut_interagir() -> bool:
	return joueur_proche and not menu.est_ouvert()


func texte_action() -> String:
	return Interactif.extraire_action(TEXTE_INVITE)


func _quand_un_corps_entre(corps: Node3D) -> void:
	if corps is Joueur:
		joueur_proche = true


func _quand_un_corps_sort(corps: Node3D) -> void:
	if corps is Joueur:
		joueur_proche = false
