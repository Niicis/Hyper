# reseau_base.gd
# Coop en ligne, 1er étage de l'autoload « Reseau » : ses réglages, ce qu'il retient, et les petites
# questions qu'on lui pose (est-on en coop ? connecté ? hôte ?). Reseau est découpé en étages qui
# héritent les uns des autres (base -> ennemis -> alliés -> reseau.gd), chaque fichier restant sous
# les 1000 lignes de gdlint ; c'est toujours UN seul nœud, donc les @rpc et les appels « Reseau.… »
# ne changent pas.
class_name ReseauBase
extends Node

signal etat_change(texte: String)

const PORT: int = 8910
const CHEMIN: String = "user://coop.cfg"
# Positions envoyées 15 fois par seconde.
const INTERVALLE_ENVOI: float = 1.0 / 15.0
# Le PC B écrit l'adresse de son tunnel dans ce fichier (branche « relais » de la copie GitHub) :
# le jeu la lit tout seul quand on laisse le champ adresse vide.
# Relever un allié : rester à moins de DISTANCE_RELEVE pendant DUREE_RELEVE secondes.
const DISTANCE_RELEVE: float = 1.8
const DUREE_RELEVE: float = 3.0
const PART_VIE_RELEVE: float = 0.3
# À plusieurs, chaque joueur en plus donne aux ennemis +100 % de vie (× 2 à deux, × 3 à trois ;
# +50 % avant le 07/12/2026) et 1 ennemi de plus par vague.
const VIE_PAR_JOUEUR_EN_PLUS: float = 1.0
# Version du jeu en réseau : à changer si les messages changent sans changer la liste des @rpc.
const VERSION_COOP: String = "243"
# Deux serveurs sur le PC B (étape 320) : l'OFFICIEL suit la version de Noé, celui d'ESSAI la copie
# de Nicolas (niicis.github.io). Chaque version web lit l'adresse de « son » serveur.
const DEPOT_RELAIS: String = "https://api.github.com/repos/Niicis/Hyper/contents/"
const ADRESSE_ESSAI: String = DEPOT_RELAIS + "relais.txt?ref=relais"
const ADRESSE_OFFICIELLE: String = DEPOT_RELAIS + "officiel.txt?ref=relais"
const SITE_ESSAI: String = "niicis.github.io"

var adresse: String = ""
var pseudo: String = ""
var etat: String = "Pas connecté"
var temps_envoi: float = 0.0
# Identifiant du joueur distant -> son Coequipier dans le hub.
var coequipiers: Dictionary = {}
# L'identifiant réseau de l'hôte (0 = personne). Sur le serveur : les joueurs dans l'ordre
# d'arrivée.
var hote: int = 0
var arrivees: Array[int] = []
# Graine du hasard de la partie à venir (0 = hasard normal), lue par Partie._ready().
var graine: int = 0
# Ce que chaque joueur fait pour l'équipe (cérémonie des meilleurs, étape 248) : voir BilanCoop.
var bilan := BilanCoop.new()
# Serveur : identifiant du joueur -> sa doublure (JoueurDistant) ; numéro donné au prochain ennemi.
var doublures: Dictionary = {}
var doublures_buddy: Dictionary = {}
# Téléphone : identifiant du joueur -> la copie de son Buddy.
var buddies: Dictionary = {}
# Orbes d'eau partagées : nos orbes (numéro -> orbe), les copies de celles des autres
# (identifiant du joueur -> {numéro -> OrbeDistante}) ; serveur : les orbes déjà ramassées.
var mes_orbes: Dictionary = {}
var orbes_allies: Dictionary = {}
var orbes_prises: Dictionary = {}
var prochain_id_ennemi: int = 0
# Serveur : numéro réseau -> vrai ennemi (pour lui appliquer les coups des joueurs).
var ennemis_par_id: Dictionary = {}
# Téléphone : numéro d'ennemi -> son miroir (un vrai Ennemi, `Ennemi.miroir`) ; numéro de tir ->
# son image ; reculs à envoyer au serveur (numéro -> vitesse) ; dernière fois qu'on a vu chaque
# miroir.
var miroirs: Dictionary = {}
var reculs_a_envoyer: Dictionary = {}
var miroirs_vus: Dictionary = {}
var tirs: Dictionary = {}
# Vrai quand toute l'équipe est à terre : le HUD montre alors l'écran de mort.
var partie_perdue: bool = false
# Téléphone : temps passé à côté de chaque allié à terre (pour le relever).
var temps_releve: Dictionary = {}
# Serveur : défaite déjà annoncée pour cette partie.
var defaite_annoncee: bool = false
# Serveur : identifiant du joueur -> vrai s'il est en pause (menu ou choix de carte) ; son pseudo.
var joueurs_en_pause: Dictionary = {}
var noms: Dictionary = {}
# Téléphone : notre jeu est figé parce qu'un AUTRE joueur est en pause (et le message affiché).
var pause_imposee: bool = false
var message_pause: Label = null
# Téléphone : le héros dont on écoute les attaques et les sorts, sa roulade, son apparence envoyée.
var joueur_ecoute: Joueur = null
var roulait: bool = false
var temps_apparence: float = 0.0
# Vrai si le serveur nous a refusés (autre version) : le message reste affiché.
var version_refusee: bool = false
var buddy_envoye: bool = false
# Les reflets des effets durables des joueurs (voir reflets.gd).
var reflets: RefletsReseau = null
var orbes_envoyees: bool = false
# Étape 319 : les portails attendent que chacun ait fini (coffres ouverts, menus fermés).
# Serveur : identifiant -> occupé ? ; téléphone : les pseudos de ceux qu'on attend.
var joueurs_occupes: Dictionary = {}
var attendus: PackedStringArray = PackedStringArray()
# Téléphone : les auras de notre héros déjà envoyées (chemins des statuts).
var auras_envoyees: PackedStringArray = PackedStringArray()
# Téléphone : les images des tirs des autres joueurs (identifiant du joueur -> {numéro -> image}) ;
# serveur : les désynchros déjà notées (pour ne pas remplir le journal).
var tirs_allies: Dictionary = {}
var desynchros_notees: Dictionary = {}
var avertissement_desynchro: float = 0.0
# Serveur : depuis combien de temps chaque ennemi est hors du sol (filet de sécurité, voir
# _serveur_surveiller_le_sol), et le temps avant la prochaine vérification.
var hors_du_sol: Dictionary = {}
var temps_surveillance: float = 0.0


func est_serveur() -> bool:
	return multiplayer.multiplayer_peer is WebSocketMultiplayerPeer and multiplayer.is_server()


# Coop (étape 319) : une fois la salle finie, les choix (coffres, personnages, boutique) ne mettent
# personne en pause ; le héros de celui qui choisit reste juste immobile.
func choix_sans_pause() -> bool:
	if not est_connecte():
		return false
	var partie := get_tree().get_first_node_in_group(&"partie")
	var salle := partie.get("salle_actuelle") as Salle if partie != null else null
	return salle != null and salle.est_terminee


# Vrai pour le serveur comme pour un téléphone connecté : la partie se joue alors à plusieurs.
func en_coop() -> bool:
	return est_serveur() or est_connecte()


# Un téléphone connecté : ses ennemis viennent du serveur (il ne les fait pas apparaître lui-même).
func ennemis_du_serveur() -> bool:
	return est_connecte()


func est_hote() -> bool:
	return est_connecte() and hote == multiplayer.get_unique_id()


func est_connecte() -> bool:
	var pair := multiplayer.multiplayer_peer
	return pair is WebSocketMultiplayerPeer and not multiplayer.is_server() \
		and pair.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _joueur() -> Joueur:
	var scene := get_tree().current_scene
	return scene.get_node_or_null(^"Joueur") as Joueur if scene != null else null


# Où est notre héros : « hub », « partie:<monde>:<salle> », ou vide (ailleurs : rien à envoyer).
func _lieu() -> String:
	var scene := get_tree().current_scene
	if scene == null:
		return ""
	if scene.scene_file_path == Jeu.SCENE_HUB:
		return "hub"
	if scene.is_in_group(&"partie"):
		var salle := scene.get("salle_actuelle") as Node
		var plan := salle.scene_file_path.get_file() if salle != null else ""
		return "partie:%s:%s:%s" % [scene.get("index_monde"), scene.get("numero_salle"), plan]
	return ""


# Le Coequipier de ce joueur, ou null. Il est effacé avec le hub quand on change de lieu :
# on vérifie qu'il existe encore AVANT de s'en servir (un objet effacé fait planter le script).
func _coequipier(id: int) -> Coequipier:
	var objet: Variant = coequipiers.get(id)
	if not is_instance_valid(objet):
		coequipiers.erase(id)
		return null
	return objet as Coequipier


func _changer_etat(texte: String) -> void:
	etat = texte
	etat_change.emit(texte)


func _charger() -> void:
	var fichier := ConfigFile.new()
	if fichier.load(CHEMIN) == OK:
		pseudo = str(fichier.get_value("coop", "pseudo", ""))


func _sauvegarder() -> void:
	var fichier := ConfigFile.new()
	fichier.set_value("coop", "pseudo", pseudo)
	fichier.save(CHEMIN)
