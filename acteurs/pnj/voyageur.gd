# voyageur.gd
# Le Voyageur D.D, un personnage du hub. Il montre tous les objets du jeu (ceux des trésors) :
# le joueur peut en choisir jusqu'à 5 à RETIRER de ses parties (on ne les trouve plus nulle
# part). On peut changer sa sélection quand on veut. Voir ObjetsRetires.
# Étape 272 (demande du 11/12/2026) : présentés comme le trésor de Midas (cartes rangées par
# élément, pastilles), dans une ListeVoyageur (interface/liste_voyageur.gd). Comme chez la
# Collectionneuse, un objet dont l'exploit n'est pas réussi reste un mystère (« 🗝 ??? »).
extends StaticBody3D

## Les objets listés (le catalogue des trésors).
@export var catalogue: CatalogueBonus

var liste: ListeVoyageur = null

@onready var interaction: Interactif = $Interaction


func _ready() -> void:
	interaction.interagi.connect(_montrer)


func _montrer() -> void:
	if catalogue == null:
		return
	if liste == null:
		liste = ListeVoyageur.new()
		add_child(liste)
	var objets: Array[Bonus] = []
	for bonus in catalogue.bonus:
		if bonus != null:
			objets.append(bonus)
	liste.montrer_les_objets(objets)
