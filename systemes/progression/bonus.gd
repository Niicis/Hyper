# bonus.gd
# Un bonus proposé au joueur quand il monte de niveau.
# C'est une classe « de base » : elle décrit ce que tous les bonus ont en commun
# (un nom, une description, une couleur). Chaque sorte de bonus est une classe
# « fille » qui précise ce qu'il fait dans appliquer() (voir bonus_element.gd).
class_name Bonus
extends Resource

@export var nom: String = "Bonus"
@export_multiline var description: String = ""
@export var couleur: Color = Color(1, 1, 1)


# Applique le bonus au joueur. Les classes filles remplacent cette fonction.
func appliquer(_joueur: Joueur) -> void:
	push_warning("Le bonus « %s » ne fait rien : appliquer() n'est pas défini." % nom)
