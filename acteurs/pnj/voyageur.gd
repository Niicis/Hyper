# voyageur.gd
# Le Voyageur D.D, un personnage du hub. Il liste tous les objets du jeu (ceux des trésors) :
# le joueur peut en choisir jusqu'à 3 à RETIRER de ses parties (on ne les trouve plus nulle
# part). On peut changer sa sélection quand on veut. Voir ObjetsRetires.
# Comme chez la Collectionneuse, un objet dont l'exploit n'est pas réussi reste un mystère
# (« 🗝 ??? ») : on ne voit ni son nom ni sa famille.
extends StaticBody3D

# Rang d'un objet dans la liste : d'abord ceux qu'on a, puis ceux à acheter, puis les mystères.
const RANG_DEBLOQUE: int = 0
const RANG_A_ACHETER: int = 1
const RANG_MYSTERE: int = 2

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
	# Rangés : ceux qu'on a, puis ceux à acheter, puis les mystères ; et dans chaque groupe,
	# par famille (Feu, Eau, Vent, Foudre, Neutre), puis par nom.
	objets.sort_custom(_avant)
	var choix := PackedStringArray()
	for bonus in objets:
		choix.append(_texte_de(bonus))
	choix.append("Terminé")
	var message := avant + "Choisis jusqu'à %d objets que tu ne veux plus jamais trouver " \
		% ObjetsRetires.MAXIMUM + "(coffres, Shopper, trésor de Midas). Touche-le encore pour " \
		+ "le remettre.\nRetirés : %d / %d" % [ObjetsRetires.liste().size(), ObjetsRetires.MAXIMUM]
	dialogue.montrer("Le voyageur D.D", message, choix, _quand_choisi)


# Le texte du bouton d'un objet.
func _texte_de(bonus: Bonus) -> String:
	var rang := _rang(bonus)
	if rang == RANG_MYSTERE and not ObjetsRetires.est_retire(bonus):
		return "🗝 ???   (exploit à réussir)"
	var texte := bonus.nom_avec_icone()
	if bonus is Objet:
		texte = "%s · %s" % [(bonus as Objet).nom_famille(), texte]
	if ObjetsRetires.est_retire(bonus):
		return "✖ RETIRÉ : %s" % texte
	if rang == RANG_A_ACHETER:
		texte += "  (à débloquer chez la Collectionneuse)"
	return texte


# 0 : débloqué ; 1 : exploit réussi mais pas encore acheté ; 2 : mystère (exploit à réussir).
func _rang(bonus: Bonus) -> int:
	var contenu := bonus.contenu_a_debloquer()
	if Progression.est_debloque_contenu(contenu):
		return RANG_DEBLOQUE
	var deblocage: Deblocage = null
	if Progression.collection != null:
		deblocage = Progression.collection.deblocage_de(contenu)
	if deblocage != null and not Exploits.est_reussi(deblocage.exploit):
		return RANG_MYSTERE
	return RANG_A_ACHETER


# Règle de tri : d'abord le rang, puis l'ordre habituel des objets (famille, nom).
func _avant(a: Bonus, b: Bonus) -> bool:
	var rang_a := _rang(a)
	var rang_b := _rang(b)
	if rang_a != rang_b:
		return rang_a < rang_b
	return Objet.avant(a, b)


func _quand_choisi(index: int) -> void:
	if index >= objets.size():
		return
	var bonus := objets[index]
	# Un mystère : on ne peut pas le retirer (sauf pour le remettre, s'il l'était déjà).
	if _rang(bonus) == RANG_MYSTERE and not ObjetsRetires.est_retire(bonus):
		_montrer("Cet objet est encore un mystère : réussis son exploit, puis débloque-le "
			+ "chez la Collectionneuse.\n\n")
		return
	if ObjetsRetires.basculer(bonus):
		_montrer("")
	else:
		_montrer("Tu en as déjà retiré %d : remets-en un d'abord.\n\n" % ObjetsRetires.MAXIMUM)
