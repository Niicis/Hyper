# shopper.gd
# Le Shopper, un marchand qui apparaît parfois quand une salle est terminée
# (jamais chez le mini-boss). Il vend quelques objets contre de l'or.
# Ses offres sont tirées au hasard la première fois qu'on lui parle.
extends StaticBody3D

## Les objets qu'il peut vendre.
@export var catalogue: CatalogueBonus
## Nombre d'objets proposés.
@export var nombre_offres: int = 3

var offres: Array[Bonus] = []

@onready var interaction: Interactif = $Interaction


func _ready() -> void:
	interaction.interagi.connect(_ouvrir_boutique)


# Vrai s'il a au moins un objet à proposer (débloqué et pas encore possédé).
# (Appelée par la partie avant même de le placer dans la salle.)
func a_quelque_chose_a_vendre(joueur: Joueur) -> bool:
	if catalogue == null:
		return false
	var aucun: Array[Bonus] = []
	return not catalogue.tirer(1, aucun, joueur).is_empty()


func _ouvrir_boutique() -> void:
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if joueur == null or hud == null or catalogue == null:
		return
	if offres.is_empty():
		var aucun: Array[Bonus] = []
		offres = catalogue.tirer(nombre_offres, aucun, joueur)
	hud.ouvrir_boutique(offres, catalogue)
