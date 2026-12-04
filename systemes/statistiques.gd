# statistiques.gd
# Les statistiques de la partie en cours. C'est un « autoload » (comme Jeu) :
# il existe en permanence et on l'appelle de partout sous le nom « Statistiques ».
# Pendant la partie, les différents scripts lui signalent ce qui se passe
# (Statistiques.noter_degats_subis(10)...) ; à la fin, le HUD affiche le tableau.
# Les fonctions « noter_... » ne font rien hors d'une partie (dans le hub, par exemple).
extends Node

var partie_en_cours: bool = false

# --- Résumé
## Durée de la partie en secondes (les pauses ne comptent pas).
var duree: float = 0.0
var salle_atteinte: int = 0
# Le monde atteint (son nom, et sa place : 1 = le premier).
var monde_atteint: String = ""
var numero_monde: int = 0
var nombre_salles: int = 0
var boss_atteint: bool = false
# Le nom de la dernière salle atteinte (ex. « Combat difficile · Maison de monstres ») :
# affiché dans le tableau de fin si le joueur y est mort.
var nom_salle_atteinte: String = ""
var ennemis_vaincus: int = 0
var or_gagne: int = 0
var essence_gagnee: int = 0
var prime_victoire: int = 0

# --- Combat
var degats_infliges: float = 0.0
var degats_subis: float = 0.0
## Soins reçus, sans compter les fontaines.
var soins_recus: float = 0.0
## Temps total (en secondes) passé par les ennemis à être étourdis par un élément.
var temps_etourdissement: float = 0.0

# --- Records
var plus_gros_coup: float = 0.0
var nom_plus_gros_coup: String = ""
## Nombre d'attaques lancées par partie du set : { Arme.Partie -> nombre }.
var attaques_lancees: Dictionary = {}

# --- Arme : utilisations gagnées et coups débloqués pendant la partie
var utilisations_arme: int = 0
var coups_debloques := PackedStringArray()

# --- Éléments : { Element -> { "degats": ..., "poses": ..., "declenchements": ... } }
var par_element: Dictionary = {}


# Remet tout à zéro au début d'une partie.
func commencer(salles: int) -> void:
	partie_en_cours = true
	duree = 0.0
	salle_atteinte = 0
	monde_atteint = ""
	numero_monde = 0
	nombre_salles = salles
	boss_atteint = false
	nom_salle_atteinte = ""
	ennemis_vaincus = 0
	or_gagne = 0
	essence_gagnee = 0
	prime_victoire = 0
	degats_infliges = 0.0
	degats_subis = 0.0
	soins_recus = 0.0
	temps_etourdissement = 0.0
	plus_gros_coup = 0.0
	nom_plus_gros_coup = ""
	attaques_lancees = {}
	utilisations_arme = 0
	coups_debloques = PackedStringArray()
	par_element = {}


# La partie est finie (mort ou victoire) : on arrête de compter.
func terminer() -> void:
	partie_en_cours = false
	Exploits.sauvegarder_si_besoin()


# Le chronomètre. Comme tout nœud normal, il s'arrête quand le jeu est en pause.
func _process(delta: float) -> void:
	if partie_en_cours:
		duree += delta


# On entre dans un nouveau monde (appelé par la partie).
func noter_monde(nom: String, salles: int) -> void:
	if not partie_en_cours:
		return
	monde_atteint = nom
	numero_monde += 1
	nombre_salles = salles
	salle_atteinte = 0
	boss_atteint = false
	nom_salle_atteinte = ""


# On entre dans une salle (ou elle change : M le Maudit surgit). « nom_salle » : son nom
# complet, avec son événement (vide = on garde le nom d'avant).
func noter_salle(numero: int, est_boss: bool, nom_salle: String = "") -> void:
	if not partie_en_cours:
		return
	salle_atteinte = numero
	boss_atteint = est_boss
	if not nom_salle.is_empty():
		nom_salle_atteinte = nom_salle
	# Les exploits sont sauvegardés à chaque salle (si le jeu est fermé en pleine partie).
	Exploits.sauvegarder_si_besoin()


# Un coup porté par le joueur à un ennemi.
func noter_coup_porte(coup: Coup) -> void:
	if not partie_en_cours:
		return
	degats_infliges += coup.degats
	if coup.par_sort:
		Exploits.ajouter("degats_sorts", coup.degats)
	if coup.degats > plus_gros_coup:
		plus_gros_coup = coup.degats
		nom_plus_gros_coup = coup.attaque.nom if coup.attaque != null else ""


# Des dégâts infligés par le joueur sans coup direct (brûlure...).
func noter_degats_infliges(montant: float) -> void:
	if partie_en_cours:
		degats_infliges += montant


func noter_degats_subis(montant: float) -> void:
	if partie_en_cours:
		degats_subis += montant


func noter_soin(montant: float) -> void:
	if partie_en_cours:
		soins_recus += montant
		Exploits.ajouter("soins_recus", montant)


func noter_etourdissement(secondes: float) -> void:
	if partie_en_cours:
		temps_etourdissement += secondes
		Exploits.ajouter("temps_etourdissement", secondes)


func noter_or(montant: int) -> void:
	if partie_en_cours:
		or_gagne += montant


# Pas de test « partie_en_cours » ici : l'Essence ne tombe qu'en partie, et celle du
# mini-boss arrive juste après la fin de la partie (elle doit compter quand même).
func noter_essence(montant: int) -> void:
	essence_gagnee += montant


# La prime de victoire compte aussi dans l'Essence gagnée.
func noter_prime_victoire(montant: int) -> void:
	prime_victoire += montant
	essence_gagnee += montant


func noter_ennemi_vaincu() -> void:
	if partie_en_cours:
		ennemis_vaincus += 1


func noter_attaque_lancee(partie: Arme.Partie) -> void:
	if partie_en_cours:
		attaques_lancees[partie] = attaques_lancees.get(partie, 0) + 1


func noter_utilisation_arme() -> void:
	if partie_en_cours:
		utilisations_arme += 1


func noter_coup_debloque(nom_coup: String) -> void:
	if partie_en_cours:
		coups_debloques.append(nom_coup)


# Un élément a posé son statut sur un ennemi.
func noter_statut_pose(element: Element) -> void:
	if partie_en_cours and element != null:
		var infos := infos_element(element)
		infos["poses"] += 1
		Exploits.ajouter("malus_poses")
		Exploits.ajouter(Exploits.cle("poses_", element))


# Les dégâts infligés par le statut d'un élément (la brûlure du feu...).
func noter_degats_element(element: Element, montant: float) -> void:
	if partie_en_cours and element != null:
		var infos := infos_element(element)
		infos["degats"] += montant
		Exploits.ajouter(Exploits.cle("degats_", element), montant)


# Le statut d'un élément a atteint son maximum de cumuls (5 charges de foudre -> étourdi).
func noter_declenchement(element: Element) -> void:
	if partie_en_cours and element != null:
		var infos := infos_element(element)
		infos["declenchements"] += 1
		Exploits.ajouter(Exploits.cle("declenchements_", element))


# Les compteurs d'un élément (créés à zéro la première fois).
func infos_element(element: Element) -> Dictionary:
	if not par_element.has(element):
		par_element[element] = {"degats": 0.0, "poses": 0, "declenchements": 0}
	return par_element[element]
