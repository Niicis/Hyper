# panneau_nouveautes.gd
# Le panneau en bois devant la statue du hub (étape 222, demande du 07/12/2026) : il affiche
# le numéro de la dernière mise à jour ; en s'approchant et en appuyant sur « interagir »
# (E ou B), on lit le résumé de ce qui a changé. On peut remonter aux mises à jour d'avant.
# Les textes sont dans la fiche donnees/mises_a_jour.tres (NotesMisesAJour).
class_name PanneauNouveautes
extends StaticBody3D

## Toutes les mises à jour (donnees/mises_a_jour.tres).
@export var notes: NotesMisesAJour
## La boîte de dialogue (interface/boite_dialogue.tscn).
@export var scene_dialogue: PackedScene

var dialogue: BoiteDialogue = null
# Les mises à jour, de la plus récente à la plus ancienne, et celle qu'on lit.
var liste: Array[MiseAJour] = []
var index_lu: int = 0

@onready var interaction: Interactif = $Interaction
@onready var titre: Label3D = $Titre


func _ready() -> void:
	# Le contour du style toon sur chaque planche (celui des boîtes).
	for planche in $Bois.get_children():
		(planche as MeshInstance3D).material_overlay = StyleToon.contour_boite()
	if notes != null:
		liste = notes.dans_l_ordre()
	if not liste.is_empty():
		titre.text = "NOUVEAUTÉS\nMise à jour n° %d" % liste[0].numero
	interaction.interagi.connect(_lire.bind(0))


# Montre la mise à jour numéro « index » de la liste (0 = la plus récente).
func _lire(index: int) -> void:
	if liste.is_empty() or scene_dialogue == null:
		return
	index_lu = clampi(index, 0, liste.size() - 1)
	var mise_a_jour := liste[index_lu]
	var message := mise_a_jour.resume
	if mise_a_jour.date != "":
		message = "Le %s :\n\n%s" % [mise_a_jour.date, message]
	var choix := PackedStringArray()
	if index_lu + 1 < liste.size():
		choix.append("Mise à jour d'avant (n° %d)" % liste[index_lu + 1].numero)
	if index_lu > 0:
		choix.append("Mise à jour suivante (n° %d)" % liste[index_lu - 1].numero)
	choix.append("Fermer")
	if dialogue == null:
		dialogue = scene_dialogue.instantiate() as BoiteDialogue
		add_child(dialogue)
	dialogue.montrer("Mise à jour n° %d" % mise_a_jour.numero, message, choix, _quand_choisi)


# Les boutons : « d'avant » (s'il y en a une), « suivante » (si on n'est pas sur la dernière),
# puis « Fermer ». On retrouve lequel a été choisi d'après son texte.
func _quand_choisi(index: int) -> void:
	var boutons: Array[int] = []
	if index_lu + 1 < liste.size():
		boutons.append(index_lu + 1)
	if index_lu > 0:
		boutons.append(index_lu - 1)
	if index < boutons.size():
		_lire(boutons[index])
