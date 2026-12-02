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
## Son « image » : un emoji (ex. 🏆). Il doit faire partie de la police des emojis
## (voir interface/polices/LISEZMOI.md).
@export var icone: String = ""
## Si coché : ce bonus de niveau est rangé derrière la carte « Général » (avec les bonus
## simples), et non avec un élément. Ex. l'amélioration Allonge.
@export var dans_general: bool = false


# Applique le bonus au joueur. Les classes filles remplacent cette fonction.
func appliquer(_joueur: Joueur) -> void:
	push_warning("Le bonus « %s » ne fait rien : appliquer() n'est pas défini." % nom)


# L'emoji affiché (un trésor de sort reprend celui de son sort).
func icone_affichee() -> String:
	return icone


# Le nom précédé de son emoji : « 🏆 Coupe du vainqueur ».
func nom_avec_icone() -> String:
	var image := icone_affichee()
	return nom if image.is_empty() else "%s %s" % [image, nom]


# Ce qu'il faut avoir débloqué chez la Collectionneuse pour que ce bonus soit proposé
# (le bonus lui-même pour un objet ; le sort pour un trésor de sort).
func contenu_a_debloquer() -> Resource:
	return self


# La catégorie du bonus, écrite en haut des cartes de choix (« Sort », « Objet »...).
# Les classes filles remplacent cette fonction.
func categorie() -> String:
	return "Bonus"


# Ce bonus est-il proposé derrière la carte « Général » de la montée de niveau ?
# (Les bonus généraux : toujours ; les autres : si « dans_general » est coché.)
func est_general() -> bool:
	return dans_general


# Peut-on prendre ce bonus plusieurs fois pendant une partie ? Non, en général ;
# les bonus « généraux » (BonusGeneral : vie, dégâts...) remplacent cette fonction, et les
# AmeliorationDegats (3 fois au plus : leur est_disponible() compte les prises).
func est_cumulable() -> bool:
	return false


# Peut-on proposer ce bonus au joueur ? (Un objet déjà possédé, ou le sort qu'il
# a déjà, ne sont pas proposés.) Les classes filles peuvent remplacer cette fonction.
func est_disponible(_joueur: Joueur) -> bool:
	return true
