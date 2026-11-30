# collectionneuse.gd
# La Collectionneuse, un personnage (PNJ) du hub. Quand on lui parle (E ou B, ou le
# bouton tactile), elle ouvre son menu : on y dépense l'Essence pour débloquer des
# armes, des sorts et des objets.
extends StaticBody3D

@onready var interaction: Interactif = $Interaction
@onready var menu: MenuCollection = $MenuCollection


func _ready() -> void:
	interaction.interagi.connect(menu.ouvrir)
