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

@export_group("Prérequis")
## Ce bonus n'est proposé qu'après avoir pris celui-ci pendant la partie (vide = aucun).
## Ex. Souplesse demande Agilité.
@export var bonus_requis: Bonus
## Combien de fois il faut avoir pris « bonus_requis » (ex. Souplesse : Agilité × 3).
@export var prises_requises: int = 1
## Ce bonus n'est proposé qu'après avoir pris des bonus de cet élément, peu importe
## lesquels (vide = aucun). Ex. Fournaise demande 2 bonus de feu.
@export var element_des_bonus_requis: Element
## Combien de bonus de cet élément il faut avoir pris.
@export var nombre_bonus_element_requis: int = 0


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


# L'élément de ce bonus de niveau : celui qu'il pose (bonus d'élément) ou celui qu'il
# demande (amélioration) ; null s'il n'en a pas (ex. Allonge). Les classes filles le remplacent.
func element_du_bonus() -> Element:
	return null


# Le joueur a-t-il pris, pendant cette partie, les bonus qu'il faut avant celui-ci ?
# (Voir le groupe « Prérequis » de l'Inspecteur.)
func prerequis_remplis(joueur: Joueur) -> bool:
	if bonus_requis != null and joueur.bonus_obtenus.count(bonus_requis) < prises_requises:
		return false
	if element_des_bonus_requis != null:
		var nombre := 0
		for pris in joueur.bonus_obtenus:
			if pris.element_du_bonus() == element_des_bonus_requis:
				nombre += 1
		if nombre < nombre_bonus_element_requis:
			return false
	return true


# Le prérequis écrit pour le joueur (« 🏃 Agilité × 3 ») ; vide s'il n'y en a pas.
func texte_prerequis() -> String:
	var morceaux := PackedStringArray()
	if bonus_requis != null:
		var texte := bonus_requis.nom_avec_icone()
		if prises_requises > 1:
			texte += " × %d" % prises_requises
		morceaux.append(texte)
	if element_des_bonus_requis != null and nombre_bonus_element_requis > 0:
		# « bonus » ne prend pas de « s » au pluriel.
		var element := element_des_bonus_requis.nom_avec_icone()
		morceaux.append("%d bonus %s" % [nombre_bonus_element_requis, element])
	return ", ".join(morceaux)


# Peut-on proposer ce bonus au joueur ? (Un objet déjà possédé, ou le sort qu'il
# a déjà, ne sont pas proposés.) Les classes filles peuvent remplacer cette fonction.
func est_disponible(_joueur: Joueur) -> bool:
	return true
