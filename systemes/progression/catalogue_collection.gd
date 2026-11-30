# catalogue_collection.gd
# La liste de tout ce que la Collectionneuse peut débloquer (fichier
# donnees/collection/catalogue.tres). Ajouter une arme, un sort ou un objet
# à débloquer = l'ajouter à cette liste avec son prix.
class_name CatalogueCollection
extends Resource

@export var deblocages: Array[Deblocage] = []


# Le déblocage de ce contenu, ou null s'il n'est pas dans la liste (gratuit).
func deblocage_de(contenu: Resource) -> Deblocage:
	for deblocage in deblocages:
		if deblocage != null and deblocage.contenu == contenu:
			return deblocage
	return null
