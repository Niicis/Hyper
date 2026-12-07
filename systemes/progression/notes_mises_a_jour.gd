# notes_mises_a_jour.gd
# La liste de toutes les mises à jour du jeu (donnees/mises_a_jour.tres), lue par le panneau en
# bois devant la statue du hub (étape 222). La plus récente est celle qui a le plus grand numéro.
class_name NotesMisesAJour
extends Resource

## Les mises à jour, dans n'importe quel ordre (elles sont triées par numéro).
@export var mises_a_jour: Array[MiseAJour] = []


# Les mises à jour, de la plus récente à la plus ancienne.
func dans_l_ordre() -> Array[MiseAJour]:
	var liste: Array[MiseAJour] = []
	for mise_a_jour in mises_a_jour:
		if mise_a_jour != null:
			liste.append(mise_a_jour)
	liste.sort_custom(func(a: MiseAJour, b: MiseAJour) -> bool: return a.numero > b.numero)
	return liste
