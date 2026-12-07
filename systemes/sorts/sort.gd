# sort.gd
# Un sort : une attaque spéciale lancée avec le bouton « sort » (L, molette, RB),
# puis un temps de recharge. Le joueur a un seul sort à la fois.
# L'effet du sort est décrit par une Attaque : une zone devant soi (comme un coup
# d'épée), ou un projectile si l'attaque a une « Scene Projectile ».
# Un sort d'amélioration (ex. Surcharge) n'a pas d'attaque : il pose un statut
# sur le joueur lui-même (« Statut Lanceur »), par exemple plus de vitesse.
# Ajouter un sort = créer un fichier .tres dans donnees/sorts/.
class_name Sort
extends Resource

@export var nom: String = "Sort"
## Ce que fait le sort, en une ou deux phrases (affiché chez le maître d'armes).
@export_multiline var description: String = ""
@export var couleur: Color = Color(1, 1, 1)
## Son « image » : un emoji (ex. 🔥), qui doit faire partie de la police des emojis.
@export var icone: String = ""
## L'effet du sort (dégâts, zone, éléments, projectile...). Vide pour un sort d'amélioration.
@export var attaque: Attaque
## Sort d'amélioration : le statut posé sur le joueur qui lance le sort.
@export var statut_lanceur: Statut
## Soin du lanceur à chaque lancer : une part de sa vie maximum (0,1 = 10 % ; 0 = pas de soin).
## Ex. le Fouet de l'Osa (sort neutre, étape 219).
@export_range(0.0, 1.0, 0.01) var part_soin_lanceur: float = 0.0
## Le statut et le soin du lanceur sont AUSSI donnés à tous les alliés présents (Buddy...),
## chacun soigné d'une part de SA vie maximum (Fouet de l'Osa, étape 234).
@export var aux_allies: bool = false
## Sort de zone : après le sort, des « échos » frappent encore devant le joueur, un toutes les
## « Intervalle Echos » secondes (ex. Bourrasque niv. 2 : 2 échos, 1 par seconde),
## avec « Attaque Echo ».
@export var echos: int = 0
@export var intervalle_echos: float = 1.0
@export var attaque_echo: Attaque
## Orbes d'eau posées par le sort (ex. Torrent niv. 2) : derrière le lanceur au lancer, et autour
## de l'ennemi touché.
@export var scene_orbe: PackedScene
@export var orbes_derriere: int = 0
@export var orbes_autour_cible: int = 0
## Torrent niv. 3 : ce nombre de secondes après le lancer, toutes les orbes d'eau explosent,
## chacune en « Projectiles Par Orbe » gouttes (0 = jamais).
@export var explosion_orbes_apres: float = 0.0
@export var projectiles_par_orbe: int = 3
## Sort d'amélioration : chaque ennemi vaincu pendant l'effet le prolonge de ce nombre de
## secondes (ex. Surcharge niv. 2 : 1 s).
@export var prolongation_par_victoire: float = 0.0
## Temps (s) avant de pouvoir relancer le sort (pour récupérer une utilisation).
@export var recharge: float = 4.0
## Nombre d'utilisations d'affilée avant de devoir attendre ; elles reviennent une par une.
@export var utilisations: int = 1
## Si coché : le sort se lance aussi pendant une roulade, une attaque ou une spéciale, sans
## les couper (ex. la Bourrasque). Jamais quand le joueur est étourdi.
@export var lancable_a_tout_moment: bool = false
## Son élément, pour le ranger chez le maître d'armes. Vide = l'élément de son attaque.
@export var element: Element
## Sort de zone : le dessin montré à chaque fois qu'il frappe devant le joueur (une scène
## SouffleVent, ex. les traits de vent de la Bourrasque). Vide = seulement la zone au sol.
@export var scene_souffle: PackedScene

@export_group("Niveaux")
## Son niveau (1, 2 ou 3). Chaque niveau est un fichier à part (ex. boule_de_feu_2.tres).
@export var niveau: int = 1
## La version améliorée (le niveau suivant), proposée aux niveaux 10 et 20 du joueur.
## Vide = c'est le niveau le plus haut.
@export var niveau_suivant: Sort
## Ce que ce niveau apporte (écrit sur la carte d'amélioration du sort).
@export_multiline var description_amelioration: String = ""


# La version de ce sort à ce niveau (en suivant les « niveau suivant »), sans dépasser le max.
func version_au_niveau(niveau_voulu: int) -> Sort:
	var version := self
	while version.niveau < niveau_voulu and version.niveau_suivant != null:
		version = version.niveau_suivant
	return version


# Le nom avec son emoji, et son niveau s'il dépasse 1 : « 🔥 Boule de feu niv. 2 ».
func nom_avec_niveau() -> String:
	if niveau <= 1:
		return nom_avec_icone()
	return "%s niv. %d" % [nom_avec_icone(), niveau]


# L'élément du sort : celui qu'on a choisi, sinon le premier de son attaque (null s'il n'en a pas).
func element_du_sort() -> Element:
	if element != null:
		return element
	if attaque != null and not attaque.elements.is_empty():
		return attaque.elements[0]
	return null


# Un sort offensif touche les ennemis (boule de feu, bourrasque...). Un sort
# d'amélioration (Surcharge) n'a pas d'attaque : il pose un statut sur le joueur.
func est_offensif() -> bool:
	return attaque != null


# Le nom précédé de son emoji : « 🔥 Boule de feu ».
func nom_avec_icone() -> String:
	return nom if icone.is_empty() else "%s %s" % [icone, nom]
