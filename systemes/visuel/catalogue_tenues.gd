# catalogue_tenues.gd
# La liste des tenues du héros proposées chez Zango le Dozo (onglet « Sapologie »), dans
# l'ordre d'affichage. La première est la tenue de base (celle du départ).
class_name CatalogueTenues
extends Resource

@export var tenues: Array[Tenue] = []


# La tenue portée en ce moment : celle choisie (Options.tenue), sinon la première (de base).
func portee() -> Tenue:
	var choisie := Tenue.choisie()
	for tenue in tenues:
		if choisie != null and tenue.resource_path == choisie.resource_path:
			return tenue
	return tenues[0] if not tenues.is_empty() else null
