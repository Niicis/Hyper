# voyageur.gd
# Le Voyageur D.D, un personnage du hub. Il liste tous les objets du jeu (ceux des trésors) :
# le joueur peut en choisir jusqu'à 3 à RETIRER de ses parties (on ne les trouve plus nulle
# part). On peut changer sa sélection quand on veut. Voir ObjetsRetires.
extends StaticBody3D

## Les objets listés (le catalogue des trésors).
@export var catalogue: CatalogueBonus
## La boîte de dialogue (interface/boite_dialogue.tscn).
@export var scene_dialogue: PackedScene

var dialogue: BoiteDialogue = null
# Les objets affichés, dans l'ordre des boutons.
var objets: Array[Bonus] = []

@onready var interaction: Interactif = $Interaction


func _ready() -> void:
	interaction.interagi.connect(_montrer.bind(""))


# « avant » : un petit message en tête (ex. « Tu en as déjà retiré 3 »).
func _montrer(avant: String) -> void:
	if catalogue == null or scene_dialogue == null:
		return
	if dialogue == null:
		dialogue = scene_dialogue.instantiate() as BoiteDialogue
		add_child(dialogue)
	objets.clear()
	for bonus in catalogue.bonus:
		if bonus != null:
			objets.append(bonus)
	# Rangés par famille (Feu, Eau, Vent, Foudre, Neutre), puis par nom.
	objets.sort_custom(func(a: Bonus, b: Bonus) -> bool: return Objet.avant(a, b))
	var choix := PackedStringArray()
	for bonus in objets:
		var texte := bonus.nom_avec_icone()
		if bonus is Objet:
			texte = "%s · %s" % [(bonus as Objet).nom_famille(), texte]
		if ObjetsRetires.est_retire(bonus):
			texte = "✖ RETIRÉ : %s" % texte
		elif not Progression.est_debloque_contenu(bonus.contenu_a_debloquer()):
			texte += "  (pas encore débloqué)"
		choix.append(texte)
	choix.append("Terminé")
	var message := avant + "Choisis jusqu'à %d objets que tu ne veux plus jamais trouver " \
		% ObjetsRetires.MAXIMUM + "(coffres, Shopper, trésor de Midas). Touche-le encore pour " \
		+ "le remettre.\nRetirés : %d / %d" % [ObjetsRetires.liste().size(), ObjetsRetires.MAXIMUM]
	dialogue.montrer("Le voyageur D.D", message, choix, _quand_choisi)


func _quand_choisi(index: int) -> void:
	if index >= objets.size():
		return
	if ObjetsRetires.basculer(objets[index]):
		_montrer("")
	else:
		_montrer("Tu en as déjà retiré %d : remets-en un d'abord.\n\n" % ObjetsRetires.MAXIMUM)
