# collectionneuse.gd
# La Collectionneuse, un personnage (PNJ) du hub. Quand on lui parle (E ou B, ou le
# bouton tactile), elle ouvre son menu : on y dépense l'Essence pour débloquer des
# armes, des sorts et des objets.
extends StaticBody3D

@onready var interaction: Interactif = $Interaction
@onready var menu: MenuCollection = $MenuCollection
# Le « ! » au-dessus d'elle : un exploit réussi n'a pas encore été vu dans son menu.
@onready var nouveaute: Label3D = $Nouveaute


func _ready() -> void:
	interaction.interagi.connect(menu.ouvrir)
	Exploits.nouveautes_changees.connect(_mettre_a_jour_nouveaute)
	_mettre_a_jour_nouveaute()


func _mettre_a_jour_nouveaute() -> void:
	nouveaute.visible = not Exploits.nouveaux().is_empty()
