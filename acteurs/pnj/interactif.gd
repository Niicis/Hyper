# interactif.gd
# Un point d'interaction réutilisable (scène interaction.tscn) : quand le joueur
# est à côté, une invite s'affiche (« E ou B : ... ») ; quand il appuie sur
# « interagir », le signal « interagi » est émis. On l'ajoute comme enfant d'un
# PNJ, d'un coffre, d'un pupitre..., qui écoute ce signal.
# Au tactile, l'invite n'affiche que l'action (« Acheter »), qui est aussi
# écrite sur le bouton tactile pour interagir (groupe « interactifs »).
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
	# Le groupe « interactifs » permet aux commandes tactiles de savoir quand
	# afficher leur bouton pour interagir.
	add_to_group(&"interactifs")
	invite.text = texte_invite
	invite.visible = false
	zone.body_entered.connect(_quand_un_corps_entre)
	zone.body_exited.connect(_quand_un_corps_sort)


# Quand un menu est ouvert, le jeu est en pause : cette fonction ne tourne plus.
func _process(_delta: float) -> void:
	invite.visible = peut_interagir()
	var texte := texte_action() if Ecran.tactile else texte_invite
	if invite.text != texte:
		invite.text = texte
	if peut_interagir() and Input.is_action_just_pressed("interagir"):
		interagi.emit()


func peut_interagir() -> bool:
	return joueur_proche and actif


# L'action seule, pour le bouton tactile : « E ou B : acheter » -> « Acheter ».
func texte_action() -> String:
	return Interactif.extraire_action(texte_invite)


# « static » : une fonction qui n'a besoin d'aucun nœud ; d'autres scripts
# (le maître d'armes) peuvent l'appeler avec Interactif.extraire_action(...).
static func extraire_action(texte: String) -> String:
	var morceaux := texte.split(" : ")
	var action := morceaux[morceaux.size() - 1]
	# Première lettre en majuscule.
	return action.left(1).to_upper() + action.substr(1)


func _quand_un_corps_entre(corps: Node3D) -> void:
	if corps is Joueur:
		joueur_proche = true


func _quand_un_corps_sort(corps: Node3D) -> void:
	if corps is Joueur:
		joueur_proche = false
