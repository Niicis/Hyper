# catalogue_armes.gd
# La liste de toutes les armes du jeu. Le maître d'armes du hub les affiche toutes.
# Ajouter une arme au jeu = créer son fichier .tres, puis l'ajouter à cette liste
# (fichier donnees/armes/catalogue.tres).
class_name CatalogueArmes
extends Resource

@export var armes: Array[Arme] = []
