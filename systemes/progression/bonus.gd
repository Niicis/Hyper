# bonus.gd
# Un bonus proposé au joueur quand il monte de niveau.
# C'est une classe « de base » : elle décrit ce que tous les bonus ont en commun
# (un nom, une description, une couleur). Chaque sorte de bonus est une classe
# « fille » qui précise ce qu'il fait dans appliquer() (voir bonus_element.gd).
class_name Bonus
extends Resource

## L'élément NEUTRE (étape 219, ancienne carte « Général ») : ce n'est pas un fichier Element,
## mais la carte des bonus simples (Vigueur, Puissance...) et des améliorations rangées avec eux.
const NOM_NEUTRE: String = "Neutre"
const ICONE_NEUTRE: String = "⭐"
const COULEUR_NEUTRE: Color = Color(0.95, 0.88, 0.65)

@export var nom: String = "Bonus"
@export_multiline var description: String = ""
@export var couleur: Color = Color(1, 1, 1)
## Son « image » : un emoji (ex. 🏆). Il doit faire partie de la police des emojis
## (voir interface/polices/LISEZMOI.md).
@export var icone: String = ""
## Si coché : ce bonus de niveau est rangé derrière la carte « Élément neutre » (avec les
## bonus simples), et non avec un élément. Ex. l'amélioration Allonge.
@export var dans_general: bool = false
## Si coché : la PREMIÈRE fois qu'il peut sortir pendant la partie (prérequis remplis), ce
## bonus est forcément parmi les cartes proposées. S'il n'est pas pris, il revient ensuite au
## hasard, comme les autres. Ex. Buddy, dès le niveau neutre 7 (demande du 07/12/2026).
@export var propose_d_office: bool = false

@export_group("Prérequis")
## Ce bonus n'est proposé qu'après avoir pris celui-ci pendant la partie (vide = aucun).
## Ex. Souplesse demande Agilité.
@export var bonus_requis: Bonus
## Combien de fois il faut avoir pris « bonus_requis » (ex. Souplesse : Agilité × 3).
@export var prises_requises: int = 1
## Ce bonus n'est proposé qu'à partir d'un certain NIVEAU de cet élément (vide = aucun).
## Le niveau d'un élément = le nombre de cartes de cet élément prises pendant la partie
## (bonus d'élément et améliorations ; voir niveau_element). Ex. Marée haute : Eau niveau 5.
@export var element_des_bonus_requis: Element
## Le niveau de cet élément qu'il faut avoir atteint.
@export var nombre_bonus_element_requis: int = 0
## Ce bonus n'est proposé qu'à partir de ce niveau de l'élément NEUTRE (0 = aucun).
## Le niveau neutre = le nombre de cartes neutres prises (voir niveau_neutre). Ex. Buddy : 7.
@export var niveau_neutre_requis: int = 0
## Bonus INCOMPATIBLES : si l'un d'eux a été pris, celui-ci n'est plus proposé, et
## inversement (il suffit de l'écrire d'un seul côté). Ex. Doux foyer : Combustion.
## (N'y mettre QUE des bonus : « Array[Resource] » et pas « Array[Bonus] », voir
## Element.composants.)
@export var bonus_incompatibles: Array[Resource] = []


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


# Ce bonus est-il proposé derrière la carte « Élément neutre » de la montée de niveau ?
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
	if bonus_requis != null and _prises_de(joueur, bonus_requis) < prises_requises:
		return false
	if element_des_bonus_requis != null:
		if niveau_element(joueur, element_des_bonus_requis) < nombre_bonus_element_requis:
			return false
	if niveau_neutre(joueur) < niveau_neutre_requis:
		return false
	# Incompatible avec un bonus déjà pris (dans un sens ou dans l'autre) : il faut choisir.
	for pris in joueur.bonus_obtenus:
		if pris in bonus_incompatibles or self in pris.bonus_incompatibles:
			return false
	return true


# Combien de fois le joueur a pris ce bonus. Une carte qui en remplace une autre compte comme
# elle (étape 215 : la Potion de vent compte comme l'Estoc de vent, voir BonusPotion.remplace).
static func _prises_de(joueur: Joueur, requis: Bonus) -> int:
	var prises := 0
	for pris in joueur.bonus_obtenus:
		if pris == requis or pris.bonus_remplace() == requis:
			prises += 1
	return prises


# La carte que celle-ci remplace (null le plus souvent ; une Potion élémentaire : l'Estoc du
# même élément). Les classes filles peuvent remplacer cette fonction.
func bonus_remplace() -> Bonus:
	return null


# Le nom de ce bonus dans la ligne « Débloqué par » d'une autre carte (ex. « 💨 Estoc de vent
# ou sa Potion »). Les classes filles peuvent remplacer cette fonction.
func nom_dans_prerequis() -> String:
	return nom_avec_icone()


# Le NIVEAU d'un élément pour le joueur : chaque carte de cet élément prise pendant la partie
# (Combo d'eau 1, 2, 3, Vague chargée, Ressac, chaque prise de Marée haute...) ajoute 1,
# et chaque OBJET de cette famille que le joueur possède aussi (étape 155 ; pas les
# améliorations, déjà comptées comme cartes).
# Affiché dans le menu Pause. « static » : Bonus.niveau_element(joueur, eau).
static func niveau_element(joueur: Joueur, element: Element) -> int:
	var niveau := 0
	for pris in joueur.bonus_obtenus:
		if pris.element_du_bonus() == element:
			niveau += 1
	for objet in joueur.objets:
		# (Une amélioration renvoie l'élément qu'elle demande : elle est déjà comptée plus haut.)
		if objet.element_du_bonus() == null and objet.famille == element:
			niveau += 1
	return niveau


# Le niveau de l'élément NEUTRE (étape 219) : le nombre de cartes prises derrière la carte
# « Élément neutre » (bonus simples, pris plusieurs fois = compté à chaque fois, et
# améliorations rangées avec eux). « static » : Bonus.niveau_neutre(joueur).
static func niveau_neutre(joueur: Joueur) -> int:
	var niveau := 0
	for pris in joueur.bonus_obtenus:
		if pris.est_general():
			niveau += 1
	return niveau


# Peut-on proposer cet élément au joueur ? Toujours pour un élément simple ; un élément
# COMBINÉ (Vents ardents) seulement s'il a atteint le niveau requis dans chacun de ses
# composants (Feu 10 et Vent 10). « static » : Bonus.combinaison_debloquee(joueur, element).
static func combinaison_debloquee(joueur: Joueur, element: Element) -> bool:
	for composant in element.composants:
		if niveau_element(joueur, composant as Element) < element.niveau_requis_composants:
			return false
	return true


# Le prérequis écrit pour le joueur (« 👢 Agilité × 3 », « 💧 Eau niveau 5 ») ;
# vide s'il n'y en a pas.
func texte_prerequis() -> String:
	var morceaux := PackedStringArray()
	if bonus_requis != null:
		var texte := bonus_requis.nom_dans_prerequis()
		if prises_requises > 1:
			texte += " × %d" % prises_requises
		morceaux.append(texte)
	if element_des_bonus_requis != null and nombre_bonus_element_requis > 0:
		# Ex. « 💧 Eau niveau 5 ».
		var element := element_des_bonus_requis.nom_avec_icone()
		morceaux.append("%s niveau %d" % [element, nombre_bonus_element_requis])
	if niveau_neutre_requis > 0:
		# Ex. « ⭐ Neutre niveau 7 ».
		morceaux.append("%s %s niveau %d" % [ICONE_NEUTRE, NOM_NEUTRE, niveau_neutre_requis])
	return ", ".join(morceaux)


# Peut-on proposer ce bonus au joueur ? (Un objet déjà possédé, ou le sort qu'il
# a déjà, ne sont pas proposés.) Les classes filles peuvent remplacer cette fonction.
func est_disponible(_joueur: Joueur) -> bool:
	return true
