# reseau.gd
# Autoload « Reseau » : la coop en ligne (étape 302, premier essai).
# Le PC B fait tourner le jeu sans écran comme SERVEUR (« -- --serveur ») ; chaque téléphone s'y
# connecte comme CLIENT avec l'adresse https du relais (Cloudflare Tunnel), en WebSocket.
# Chacun envoie la position de son héros et voit celui des autres qui sont au même endroit (hub, ou
# même salle de la partie) : `Coequipier`. Les messages passent par le serveur, qui les renvoie
# aux autres (server_relay). L'HÔTE = le premier connecté : lui seul lance la partie et choisit les
# portes ; tout le monde le suit, avec la même graine de hasard (mêmes salles pour tous).
# Étape 304 : en partie, seul le SERVEUR fait apparaître et calcule les ennemis ; il les vise sur des
# doublures des joueurs (`JoueurDistant`) et envoie leur état 15 fois par seconde aux téléphones,
# qui montrent des MIROIRS (étape 308 : de vrais `Ennemi` avec `miroir` = vrai, qui ne pensent pas ;
# leurs dégâts, statuts, étourdissements et reculs partent au serveur ; ainsi tous les bonus du joueur
# marchent dessus comme en solo). La fin de la salle vient aussi du serveur.
# Étape 306 (partie complète) : les coups reçus par une doublure sont renvoyés au téléphone ; un
# joueur à 0 PV tombe À TERRE, un allié reste 3 s à côté pour le relever (30 % de vie) ; toute
# l'équipe à terre = partie perdue. Chaque ennemi vaincu donne son expérience et son or à TOUS.
# Les tirs ennemis (`ProjectileDistant`) sont montrés.
# Étape 307 : un joueur en pause (menu ou choix de carte) met les ennemis du serveur en pause ; les
# effets posés par les ennemis (onde de choc, zones de M, éclairs) sont recréés sur chaque téléphone,
# qui calcule leurs coups sur son héros (sur le serveur, l'onde ne touche personne) ; M le Maudit.
# Étape 310 : vérification de version à la connexion (`auth_callback` de SceneMultiplayer, avant tout
# RPC : deux versions différentes ne se comprendraient pas) ; un joueur en pause fige TOUT le monde
# (« En pause : ... ») ; les autres joueurs montrent leur modèle, leur arme, leurs attaques, roulades et
# sorts (`_action`, `_apparence`).
# Étape 322 : le Buddy de chaque joueur se voit chez les autres (`_etat_buddy` → `Coequipier` en mode Buddy)
# et a sa doublure sur le serveur (groupe « allies ») : les ennemis le visent, ses coups reçus vont au vrai.
# Étape 312 : les sorts des alliés se voient (leurs projectiles `_tirs_allies`, leurs effets ponctuels
# `_effet_allie`) ; le lieu envoyé contient le PLAN de la salle : un téléphone qui n'a pas la même salle que
# le serveur est repéré (message à l'écran, ligne « DÉSYNCHRO » dans le journal du serveur).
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
# Deux serveurs sur le PC B (étape 320) : l'OFFICIEL suit la version de Noé, celui d'ESSAI la copie de
# Nicolas (niicis.github.io). Chaque version web lit l'adresse de « son » serveur.
const ADRESSE_ESSAI: String = "https://api.github.com/repos/Niicis/Hyper/contents/relais.txt?ref=relais"
const ADRESSE_OFFICIELLE: String = "https://api.github.com/repos/Niicis/Hyper/contents/officiel.txt?ref=relais"
const SITE_ESSAI: String = "niicis.github.io"

var adresse: String = ""
var pseudo: String = ""
var etat: String = "Pas connecté"
var temps_envoi: float = 0.0
# Identifiant du joueur distant -> son Coequipier dans le hub.
var coequipiers: Dictionary = {}
# L'identifiant réseau de l'hôte (0 = personne). Sur le serveur : les joueurs dans l'ordre d'arrivée.
var hote: int = 0
var arrivees: Array[int] = []
# Graine du hasard de la partie à venir (0 = hasard normal), lue par Partie._ready().
var graine: int = 0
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
# son image ; reculs à envoyer au serveur (numéro -> vitesse) ; dernière fois qu'on a vu chaque miroir.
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


func _ready() -> void:
	# On rejoint depuis le menu Pause : le jeu est alors en pause, mais le réseau doit continuer.
	process_mode = Node.PROCESS_MODE_ALWAYS
	reflets = RefletsReseau.new()
	reflets.name = "Reflets"
	add_child(reflets)
	_charger()
	multiplayer.connected_to_server.connect(_changer_etat.bind("Connecté !"))
	multiplayer.connection_failed.connect(_changer_etat.bind("Connexion impossible"))
	multiplayer.server_disconnected.connect(_quand_serveur_perdu)
	multiplayer.peer_disconnected.connect(_quand_joueur_parti)
	# Vérification de la version, à la connexion, avant tout autre message.
	var scene_multi := multiplayer as SceneMultiplayer
	scene_multi.auth_callback = _verifier_version
	scene_multi.peer_authenticating.connect(_envoyer_version)
	scene_multi.peer_authentication_failed.connect(func(_id: int) -> void:
		if not version_refusee:
			_changer_etat("Connexion refusée"))
	get_tree().node_added.connect(_noeud_ajoute)
	if OS.get_cmdline_user_args().has("--serveur"):
		_demarrer_serveur()


func _demarrer_serveur() -> void:
	# « -- --serveur --port 8911 » : un autre port (les essais ne gênent pas le vrai serveur).
	var arguments := OS.get_cmdline_user_args()
	var port := PORT
	var i := arguments.find("--port")
	if i >= 0 and i + 1 < arguments.size():
		port = int(arguments[i + 1])
	var pair := WebSocketMultiplayerPeer.new()
	var erreur := pair.create_server(port)
	if erreur != OK:
		print("SERVEUR impossible de démarrer sur le port %d (erreur %d)" % [port, erreur])
		return
	multiplayer.multiplayer_peer = pair
	multiplayer.peer_connected.connect(_serveur_joueur_arrive)
	multiplayer.peer_disconnected.connect(_serveur_joueur_parti)
	print("SERVEUR prêt sur le port ", port)


# Notre version : « numéro de la dernière mise à jour | messages ». Le numéro (panneau du hub) change
# à chaque modification du jeu : un serveur pas à jour ferait une autre partie que les téléphones.
# Les messages : la liste des @rpc de ce script et VERSION_COOP.
func _version() -> PackedByteArray:
	var config: Dictionary = (get_script() as Script).get_rpc_config()
	return ("%d|%s-%d" % [_numero_mise_a_jour(), VERSION_COOP, str(config.keys()).hash()]).to_utf8_buffer()


func _numero_mise_a_jour() -> int:
	var notes := load("res://donnees/mises_a_jour.tres") as NotesMisesAJour
	if notes == null or notes.mises_a_jour.is_empty():
		return 0
	return notes.mises_a_jour.back().numero


# Le téléphone envoie sa version au serveur dès la connexion.
func _envoyer_version(id: int) -> void:
	if not est_serveur():
		(multiplayer as SceneMultiplayer).send_auth(id, _version())


# Serveur : la version reçue est la sienne ? Sinon, il prévient le téléphone et le refuse.
# Téléphone : le serveur a accepté (« ok ») ou refusé (« version »).
func _verifier_version(id: int, donnees: PackedByteArray) -> void:
	var scene_multi := multiplayer as SceneMultiplayer
	if est_serveur():
		if donnees == _version():
			scene_multi.send_auth(id, "ok".to_utf8_buffer())
			scene_multi.complete_auth(id)
		else:
			print("SERVEUR version refusée : ", donnees.get_string_from_utf8())
			scene_multi.send_auth(id, ("version|%d" % _numero_mise_a_jour()).to_utf8_buffer())
			get_tree().create_timer(1.0).timeout.connect(scene_multi.disconnect_peer.bind(id))
		return
	if donnees.get_string_from_utf8() == "ok":
		scene_multi.complete_auth(id)
	else:
		version_refusee = true
		# Le serveur dit son numéro de mise à jour : qui est en retard ?
		var morceaux := donnees.get_string_from_utf8().split("|")
		var numero_serveur := int(morceaux[1]) if morceaux.size() > 1 else 0
		if numero_serveur > _numero_mise_a_jour():
			_changer_etat("Ton jeu n'est pas à jour (n°%d, le serveur a le n°%d) : ferme et rouvre la page du jeu." \
				% [_numero_mise_a_jour(), numero_serveur])
		elif numero_serveur > 0 and numero_serveur < _numero_mise_a_jour():
			_changer_etat("Le serveur n'est pas encore à jour (n°%d, toi n°%d) : il se met à jour, réessaie dans quelques minutes." \
				% [numero_serveur, _numero_mise_a_jour()])
		else:
			_changer_etat("Version différente du serveur : ferme et rouvre la page du jeu.")


func _serveur_joueur_arrive(id: int) -> void:
	print("SERVEUR joueur arrivé : ", id)
	arrivees.append(id)
	_serveur_annoncer_hote()


func _serveur_joueur_parti(id: int) -> void:
	print("SERVEUR joueur parti : ", id)
	arrivees.erase(id)
	joueurs_occupes.erase(id)
	joueurs_en_pause.erase(id)
	noms.erase(id)
	_serveur_annoncer_hote()


# L'hôte est le joueur arrivé le premier (s'il part, c'est le suivant).
func _serveur_annoncer_hote() -> void:
	hote = arrivees[0] if not arrivees.is_empty() else 0
	_definir_hote.rpc(hote)


@rpc("authority", "call_remote", "reliable")
func _definir_hote(id: int) -> void:
	hote = id
	_changer_etat("Connecté ! " + ("Tu es l'hôte." if est_hote() else "L'hôte lance la partie."))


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


# Appelé par Jeu.commencer_partie() : vrai si c'est le réseau qui s'en occupe (coop).
func demander_depart() -> bool:
	if not est_connecte():
		return false
	if est_hote():
		_serveur_depart.rpc_id(1, randi() + 1)
	else:
		_annoncer("Seul l'hôte peut lancer la partie")
	return true


# Appelé par la partie quand on franchit une porte (chemin du type de salle ; vide = portail
# du monde suivant) : vrai si c'est le réseau qui s'en occupe (coop).
func demander_porte(chemin_type: String) -> bool:
	if not est_connecte():
		return false
	if est_hote():
		_serveur_porte.rpc_id(1, chemin_type, randi() + 1)
	else:
		_annoncer("C'est l'hôte qui choisit la porte")
	return true


@rpc("any_peer", "call_remote", "reliable")
func _serveur_depart(nouvelle_graine: int) -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == hote:
		_partir.rpc(nouvelle_graine)
		# Le serveur joue aussi la partie : c'est lui qui calcule les ennemis.
		_partir(nouvelle_graine)


@rpc("any_peer", "call_remote", "reliable")
func _serveur_porte(chemin_type: String, nouvelle_graine: int) -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == hote:
		_suivre_porte.rpc(chemin_type, nouvelle_graine)
		_suivre_porte(chemin_type, nouvelle_graine)


@rpc("authority", "call_remote", "reliable")
func _partir(nouvelle_graine: int) -> void:
	graine = nouvelle_graine
	partie_perdue = false
	defaite_annoncee = false
	temps_releve.clear()
	Jeu.lancer_partie()


@rpc("authority", "call_remote", "reliable")
func _suivre_porte(chemin_type: String, nouvelle_graine: int) -> void:
	var partie := get_tree().get_first_node_in_group(&"partie")
	if partie != null:
		partie.suivre_porte(chemin_type, nouvelle_graine)


func _annoncer(texte: String) -> void:
	var hud := get_tree().get_first_node_in_group(&"hud")
	if hud != null:
		hud.annoncer(texte)


# Se connecter au relais. « texte » peut être « xxx.trycloudflare.com », une adresse complète,
# ou vide : l'adresse est alors lue dans le fichier publié par le PC B.
func rejoindre(texte: String, nouveau_pseudo: String) -> void:
	adresse = texte.strip_edges()
	pseudo = nouveau_pseudo.strip_edges().left(16)
	version_refusee = false
	_sauvegarder()
	quitter()
	var url := adresse
	if url.is_empty():
		_changer_etat("Recherche du serveur…")
		url = await _lire_adresse_auto()
		if url.is_empty():
			_changer_etat("Serveur introuvable (le PC B est-il allumé ?)")
			return
	for debut: String in ["https://", "http://", "wss://", "ws://"]:
		url = url.trim_prefix(debut)
	url = url.trim_suffix("/")
	# Une adresse locale (essai sur le PC) se joint sans chiffrement, les autres en wss.
	var locale := url.begins_with("localhost") or url.begins_with("127.")
	url = ("ws://" if locale else "wss://") + url
	var pair := WebSocketMultiplayerPeer.new()
	if pair.create_client(url) != OK:
		_changer_etat("Adresse invalide")
		return
	multiplayer.multiplayer_peer = pair
	_changer_etat("Connexion…")


# Sur la copie de Nicolas (site d'essai) : le serveur d'essai ; partout ailleurs : l'officiel.
func _adresse_du_serveur() -> String:
	if OS.has_feature("web"):
		var site: Variant = JavaScriptBridge.eval("window.location.hostname")
		if str(site) == SITE_ESSAI:
			return ADRESSE_ESSAI
	return ADRESSE_OFFICIELLE


func _lire_adresse_auto() -> String:
	var requete := HTTPRequest.new()
	add_child(requete)
	requete.request(_adresse_du_serveur(), ["Accept: application/vnd.github.raw"])
	var resultat: Array = await requete.request_completed
	requete.queue_free()
	if int(resultat[0]) != HTTPRequest.RESULT_SUCCESS or int(resultat[1]) != 200:
		return ""
	return (resultat[3] as PackedByteArray).get_string_from_utf8().strip_edges()


func quitter() -> void:
	if multiplayer.multiplayer_peer is WebSocketMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_effacer_coequipiers()
	hote = 0
	if pause_imposee:
		pause_imposee = false
		get_tree().paused = false
	_montrer_message_pause("")
	_changer_etat("Pas connecté")


func est_connecte() -> bool:
	var pair := multiplayer.multiplayer_peer
	return pair is WebSocketMultiplayerPeer and not multiplayer.is_server() \
		and pair.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _process(delta: float) -> void:
	if not en_coop():
		return
	temps_envoi += delta
	if temps_envoi < INTERVALLE_ENVOI:
		return
	temps_envoi = 0.0
	if est_serveur():
		_serveur_envoyer_ennemis()
		return
	_envoyer_reculs()
	_envoyer_tirs_allies()
	# Le héros de la scène (pas le groupe « joueur » : à terre, il le quitte, mais on doit
	# continuer d'envoyer sa position pour que les autres le voient et le relèvent).
	var scene := get_tree().current_scene
	var joueur := scene.get_node_or_null(^"Joueur") as Node3D if scene != null else null
	if joueur == null or _lieu().is_empty():
		return
	var vitesse := 0.0
	if joueur is CharacterBody3D:
		var v := (joueur as CharacterBody3D).velocity
		vitesse = Vector2(v.x, v.z).length()
	var mort: bool = joueur.get("est_mort") == true
	var touchable: bool = joueur.has_method("peut_etre_touche") and joueur.call("peut_etre_touche")
	_recevoir_position.rpc(joueur.global_position, joueur.rotation.y, vitesse, pseudo, _lieu(),
		touchable, mort, get_tree().paused and not pause_imposee, _suis_occupe(mort))
	if not mort:
		_relever_les_allies(joueur, INTERVALLE_ENVOI)
	if joueur is Joueur:
		_envoyer_gestes(joueur as Joueur)
		_appliquer_attente(joueur as Joueur)
		_envoyer_buddy(joueur as Joueur)
		_envoyer_orbes(joueur as Joueur)
		reflets.envoyer()


# Reçu des autres joueurs (renvoyé par le serveur). « unreliable_ordered » : rapide, et une
# position perdue n'est pas grave, la suivante arrive aussitôt.
@rpc("any_peer", "call_remote", "unreliable_ordered")
func _recevoir_position(lieu: Vector3, angle: float, vitesse: float, nom: String, endroit: String,
		touchable: bool, a_terre: bool, en_pause: bool, occupe: bool) -> void:
	# On ne montre que les joueurs au même endroit que nous (hub, ou même salle de la partie).
	if endroit != _lieu():
		if multiplayer.is_server():
			_serveur_noter_desynchro(multiplayer.get_remote_sender_id(), endroit)
		return
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server():
		_serveur_placer_doublure(id, lieu, angle, touchable, a_terre)
		joueurs_en_pause[id] = en_pause
		joueurs_occupes[id] = occupe
		noms[id] = nom
		return
	var coequipier := _coequipier(id)
	if coequipier == null:
		coequipier = Coequipier.creer(get_tree().current_scene, lieu)
		coequipiers[id] = coequipier
	coequipier.recevoir(lieu, angle, vitesse, nom if not nom.is_empty() else "Joueur %d" % (id % 1000))
	coequipier.mettre_a_terre(a_terre)
	coequipier.mettre_en_pause(en_pause)


# Même monde et même numéro de salle, mais pas le même plan : le téléphone n'a pas la même salle que
# nous. On le note dans le journal (une fois) et on le dit à ce téléphone.
func _serveur_noter_desynchro(id: int, endroit: String) -> void:
	var a_nous := _lieu().rsplit(":", true, 1)
	var a_lui := endroit.rsplit(":", true, 1)
	if a_nous.size() < 2 or a_lui.size() < 2 or a_nous[0] != a_lui[0]:
		return
	var cle := "%d %s" % [id, endroit]
	if not desynchros_notees.has(cle):
		desynchros_notees[cle] = true
		print("SERVEUR DÉSYNCHRO joueur %d (%s) : il a %s, le serveur a %s" % [id, noms.get(id, ""), endroit, _lieu()])
	_salle_differente.rpc_id(id)


@rpc("authority", "call_remote", "unreliable_ordered")
func _salle_differente() -> void:
	if Time.get_ticks_msec() / 1000.0 - avertissement_desynchro > 10.0:
		avertissement_desynchro = Time.get_ticks_msec() / 1000.0
		_annoncer("Salle différente du serveur : préviens Nicolas (bug de coop)")


# --- Serveur : doublures des joueurs et état des ennemis --------------------------------

func _serveur_placer_doublure(id: int, lieu: Vector3, angle: float, touchable: bool, a_terre: bool) -> void:
	var partie := get_tree().get_first_node_in_group(&"partie")
	if partie == null:
		return
	var doublure: Variant = doublures.get(id)
	if not is_instance_valid(doublure):
		doublure = JoueurDistant.creer(partie, id, lieu)
		doublures[id] = doublure
	(doublure as JoueurDistant).placer(lieu, angle, touchable, a_terre)
	_serveur_verifier_defaite()


# Toute l'équipe à terre : la partie est perdue pour tout le monde.
func _serveur_verifier_defaite() -> void:
	if defaite_annoncee:
		return
	var presents := 0
	for doublure: Variant in doublures.values():
		if is_instance_valid(doublure):
			presents += 1
			if not (doublure as JoueurDistant).a_terre:
				return
	if presents > 0:
		defaite_annoncee = true
		_perdre_la_partie.rpc()


# Les coups reçus par une doublure, renvoyés à son téléphone (éléments par chemin de fichier).
func serveur_blesser(id: int, degats: float, coup: Coup, buddy: bool = false) -> void:
	if not id in multiplayer.get_peers():
		return
	if buddy:
		_buddy_blesse.rpc_id(id, degats)
		return
	var elements := PackedStringArray()
	for element in coup.elements:
		elements.append(element.resource_path)
	_etre_blesse.rpc_id(id, degats, coup.recul, coup.direction, elements)


func serveur_blesser_statut(id: int, montant: float, statut: Statut) -> void:
	if not id in multiplayer.get_peers():
		return
	_etre_blesse_par_statut.rpc_id(id, montant, statut.resource_path)


# Un ennemi vaincu sur le serveur : son expérience, son or et son Essence pour chaque joueur ; celui
# qui l'a vaincu fait aussi réagir ses objets (sur son miroir).
func serveur_ennemi_vaincu(ennemi: Ennemi) -> void:
	if not est_serveur():
		return
	var tueur := 0
	if is_instance_valid(ennemi.dernier_attaquant) and ennemi.dernier_attaquant is JoueurDistant:
		tueur = (ennemi.dernier_attaquant as JoueurDistant).id_reseau
	var id := int(ennemi.get_meta(&"id_reseau", 0))
	_ennemi_vaincu.rpc(_lieu(), id, tueur, ennemi.experience_donnee, ennemi.or_donne, ennemi.essence_donnee)


# Un effet posé par un ennemi apparaît sur le serveur : on le recrée sur les téléphones. L'onde de
# choc du serveur ne touche plus personne : chaque téléphone calcule celle qui touche son héros.
func _noeud_ajoute(noeud: Node) -> void:
	if est_connecte():
		# Un effet de NOTRE héros (sort, explosion...) : les autres joueurs le verront aussi.
		if noeud is EffetPonctuel and not noeud.has_meta(&"copie"):
			_envoyer_effet_allie.call_deferred(noeud)
		elif noeud is SouffleVent and not noeud.has_meta(&"copie"):
			_envoyer_souffle_allie.call_deferred(noeud)
		return
	if not est_serveur():
		return
	if noeud is OndeDeChoc:
		(noeud as OndeDeChoc).groupe_cibles = &"aucun"
	var cercle_seul := noeud is CercleApparition and not noeud.get_parent() is Ennemi
	var effet_volcan := noeud is FrappeAuSol or noeud is FissureLave or noeud is MareeLave
	if noeud is OndeDeChoc or noeud is ZoneMaudite or cercle_seul or effet_volcan:
		_serveur_annoncer_effet.call_deferred(noeud)


func _serveur_annoncer_effet(noeud: Node3D) -> void:
	if not is_instance_valid(noeud) or not noeud.is_inside_tree():
		return
	var d := {"lieu": noeud.global_position}
	var sorte := ""
	if noeud is OndeDeChoc:
		var onde := noeud as OndeDeChoc
		sorte = "onde"
		d["scene"] = onde.scene_file_path
		d["attaque"] = onde.attaque.resource_path if onde.attaque != null else ""
		d["facteur"] = Joueur._multiplicateur_de(onde.source)
		d["rayons"] = Vector4(onde.rayon_depart, onde.rayon_final, onde.duree, onde.epaisseur)
	elif noeud is ZoneMaudite:
		var zone := noeud as ZoneMaudite
		sorte = "zone"
		d["attaque"] = zone.attaque.resource_path if zone.attaque != null else ""
		d["statut"] = zone.statut_ralenti.resource_path if zone.statut_ralenti != null else ""
		d["facteur"] = Joueur._multiplicateur_de(zone.source)
		d["rayon"] = zone.rayon
		d["delai"] = zone.delai
		d["couleur"] = zone.couleur
	elif noeud is FrappeAuSol:
		# Frappe au sol, météore, explosion : le serveur calcule les coups (sur les doublures), les
		# téléphones n'en montrent qu'une copie sans dégâts (avertissement, impact, rocher).
		var frappe := noeud as FrappeAuSol
		sorte = "frappe"
		if noeud is MeteoreVolcan:
			sorte = "meteore"
		elif noeud is GeyserFeu:
			sorte = "geyser"
		d["reglages"] = Vector4(frappe.rayon, frappe.delai, frappe.attente, 1.0 if frappe.secousse else 0.0)
		d["couleur"] = frappe.couleur
		if noeud is MeteoreVolcan:
			d["rocher"] = Vector2((noeud as MeteoreVolcan).duree_rocher, (noeud as MeteoreVolcan).rayon_rocher)
	elif noeud is MareeLave:
		# La marée de lave : le serveur compte ses dégâts (doublures), le téléphone pose ses Brûlures.
		var maree := noeud as MareeLave
		sorte = "maree"
		d["zone"] = maree.zone
		d["element"] = maree.element.resource_path if maree.element != null else ""
		d["reglages"] = Vector3(maree.hauteur_sol, maree.duree_annonce, maree.duree)
	elif noeud is FissureLave:
		# La fissure de lave pose des Brûlures : chaque téléphone la calcule sur son héros.
		var fissure := noeud as FissureLave
		sorte = "fissure"
		d["ou"] = fissure.global_transform
		d["element"] = fissure.element.resource_path if fissure.element != null else ""
		d["reglages"] = Vector4(fissure.longueur, fissure.largeur, fissure.duree, fissure.intervalle)
		d["cumuls"] = fissure.cumuls
	else:
		var cercle := noeud as CercleApparition
		sorte = "cercle"
		d["couleur"] = cercle.couleur
		d["duree"] = cercle.duree
	_effet_pose.rpc(_lieu(), sorte, d)


# Appelé par la partie du serveur quand M le Maudit est vaincu : son butin chez chacun.
func serveur_maudit_vaincu(lieu: Vector3) -> void:
	if est_serveur():
		_maudit_vaincu.rpc(_lieu(), lieu)


# À plusieurs, la salle est plus dure (appelé par la partie du serveur, avant add_child).
func serveur_renforcer_salle(salle: Salle) -> void:
	if not est_serveur():
		return
	var en_plus := maxi(multiplayer.get_peers().size() - 1, 0)
	salle.multiplicateur_vie *= 1.0 + VIE_PAR_JOUEUR_EN_PLUS * en_plus
	if not salle.salle_du_boss:
		salle.ennemis_en_plus_par_vague += en_plus


func _serveur_envoyer_ennemis() -> void:
	# Les ennemis s'arrêtent quand un joueur est en pause (son menu, ou un choix de carte). Les
	# écrans de choix du héros caché du serveur, eux, ne comptent pas : personne ne les fermerait.
	var pause_voulue := false
	for id: int in joueurs_en_pause.keys():
		if id in multiplayer.get_peers() and joueurs_en_pause[id]:
			pause_voulue = true
	if get_tree().paused != pause_voulue:
		get_tree().paused = pause_voulue
	# Qui est en pause : chaque téléphone se fige pendant la pause d'un AUTRE joueur.
	var en_pause: Array = []
	for id: int in joueurs_en_pause.keys():
		if id in multiplayer.get_peers() and joueurs_en_pause[id]:
			en_pause.append([id, str(noms.get(id, ""))])
	_pause_equipe.rpc(en_pause)
	# Ceux qui n'ont pas fini (coffre pas ouvert, menu ouvert) : les portails les attendent.
	var occupes := PackedStringArray()
	for id: int in joueurs_occupes.keys():
		if id in multiplayer.get_peers() and joueurs_occupes[id]:
			occupes.append(str(noms.get(id, "")) if not str(noms.get(id, "")).is_empty() else "un joueur")
	_attente_portails.rpc(occupes)
	var endroit := _lieu()
	if not endroit.begins_with("partie"):
		return
	_serveur_surveiller_le_sol()
	var liste: Array = []
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi == null or ennemi.scene_file_path.is_empty():
			continue
		if not ennemi.has_meta(&"id_reseau"):
			prochain_id_ennemi += 1
			ennemi.set_meta(&"id_reseau", prochain_id_ennemi)
			ennemis_par_id[prochain_id_ennemi] = ennemi
		var vie := ennemi.points_de_vie
		# Pendant qu'il prépare ou porte son attaque, on envoie aussi l'attaque (sa zone s'affiche).
		var chemin_attaque := ""
		var menace := ennemi.etat == Ennemi.Etat.PREPARATION or ennemi.etat == Ennemi.Etat.ACTIVE
		if menace and ennemi.attaque_en_cours != null:
			chemin_attaque = ennemi.attaque_en_cours.resource_path
		# Ses statuts (communs à tous les joueurs) : [chemin, cumuls, temps restant].
		var statuts_vrai: Array = []
		for valeur in ennemi.statuts.actifs.values():
			var actif := valeur as Statuts.StatutActif
			statuts_vrai.append([actif.statut.resource_path, actif.cumuls, actif.temps_restant])
		# Le bouclier du Roi des cendres (il réduit les dégâts : les téléphones doivent le savoir).
		var bouclier: bool = ennemi.get("bouclier_actif") == true
		liste.append([ennemi.get_meta(&"id_reseau"), ennemi.scene_file_path, ennemi.global_position,
			ennemi.rotation.y, ennemi.velocity, vie.actuels, vie.maximum, int(ennemi.etat), chemin_attaque,
			statuts_vrai, bouclier])
	# Les tirs ennemis (vers les joueurs), pour qu'on les voie arriver.
	var projectiles: Array = []
	for noeud in get_tree().get_nodes_in_group(Projectile.GROUPE):
		var tir := noeud as Projectile
		if tir == null or tir.groupe_cibles != &"joueur" or tir.scene_file_path.is_empty():
			continue
		if not tir.has_meta(&"id_reseau"):
			prochain_id_ennemi += 1
			tir.set_meta(&"id_reseau", prochain_id_ennemi)
		projectiles.append([tir.get_meta(&"id_reseau"), tir.scene_file_path, tir.global_position,
			tir.rotation.y])
	_etat_ennemis.rpc(endroit, liste, projectiles)


# --- Téléphone -> serveur : ce que le joueur fait aux miroirs ----------------------------

# Les dégâts d'un miroir (déjà calculés ici, avec tous les bonus du joueur) : retirés au vrai.
func envoyer_degats(montant: float, id_ennemi: int) -> void:
	if est_connecte():
		_serveur_degats.rpc_id(1, id_ennemi, montant)


func envoyer_statut(ennemi: Ennemi, statut: Statut, element: Element, cumuls: int, duree_en_plus: float,
		facteur: float) -> void:
	if est_connecte():
		var chemin_element := element.resource_path if element != null else ""
		_serveur_statut.rpc_id(1, int(ennemi.get_meta(&"id_reseau", 0)), statut.resource_path,
			chemin_element, cumuls, duree_en_plus, facteur)


func envoyer_etourdissement(ennemi: Ennemi) -> void:
	if est_connecte():
		_serveur_etourdir.rpc_id(1, int(ennemi.get_meta(&"id_reseau", 0)))


# Les reculs et poussées sont gardés, puis envoyés 15 fois par seconde (voir _process).
func envoyer_recul(ennemi: Ennemi, vitesse: Vector3) -> void:
	reculs_a_envoyer[int(ennemi.get_meta(&"id_reseau", 0))] = vitesse


# Une collision armée sur un miroir (Vent arrière, Œil du cyclone) : le serveur surveille le choc.
func envoyer_collision(ennemi: Ennemi, duree: float) -> void:
	if est_connecte():
		_serveur_armer_collision.rpc_id(1, int(ennemi.get_meta(&"id_reseau", 0)), duree)


@rpc("any_peer", "call_remote", "reliable")
func _serveur_armer_collision(id_ennemi: int, duree: float) -> void:
	var vrai := _vrai_ennemi(id_ennemi)
	if vrai != null:
		vrai.armer_collision(0.0, duree, null)
		vrai.set_meta(&"collision_de", multiplayer.get_remote_sender_id())


# --- Buddy : copie chez les autres, doublure sur le serveur --------------------------------

func _envoyer_buddy(joueur: Joueur) -> void:
	var buddy := Buddy.de(joueur)
	if buddy == null:
		if buddy_envoye:
			buddy_envoye = false
			_etat_buddy.rpc(_lieu(), Vector3.ZERO, 0.0, 0.0, "", true, 1.0, "")
		return
	buddy_envoye = true
	var fiche := buddy._fiche_modele()
	var action := buddy.modele_anime.action if buddy.modele_anime != null else ""
	var v := buddy.velocity
	_etat_buddy.rpc(_lieu(), buddy.global_position, buddy.rotation.y, Vector2(v.x, v.z).length(),
		fiche.resource_path if fiche != null else "", buddy.etat == Buddy.Etat.KO, buddy._taille(), action)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _etat_buddy(endroit: String, lieu: Vector3, angle: float, vitesse: float, fiche: String, ko: bool,
		taille: float, action: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server():
		var partie := get_tree().get_first_node_in_group(&"partie")
		if partie == null or endroit != _lieu() or fiche.is_empty():
			return
		var doublure: Variant = doublures_buddy.get(id)
		if not is_instance_valid(doublure):
			doublure = JoueurDistant.creer(partie, id, lieu, true)
			doublures_buddy[id] = doublure
		(doublure as JoueurDistant).placer(lieu, angle, not ko, ko)
		return
	var copie: Variant = buddies.get(id)
	if fiche.is_empty() or endroit != _lieu():
		if is_instance_valid(copie):
			(copie as Node).queue_free()
		buddies.erase(id)
		return
	if not is_instance_valid(copie):
		copie = Coequipier.creer(get_tree().current_scene, lieu)
		buddies[id] = copie
	var c := copie as Coequipier
	var proprietaire := _coequipier(id)
	c.recevoir(lieu, angle, vitesse, "Buddy (%s)" % (proprietaire.nom if proprietaire != null else "?"))
	c.habiller(fiche, "")
	c.visible = not ko
	c.scale = Vector3.ONE * taille
	if c.anime != null and action != c.get_meta(&"action", "") and not action.is_empty():
		c.anime.jouer_action(action, 0.5, true)
	c.set_meta(&"action", action)


# --- Orbes d'eau partagées ------------------------------------------------------------------

# Nos orbes : [numéro, scène, position, ramassable par les autres ?]. Ramassable : armée, ni en vol vers
# notre nuage de Kirin, ni capturée par notre Typhon (ceux-là restent à nous).
func _envoyer_orbes(joueur: Joueur) -> void:
	var liste: Array = []
	mes_orbes.clear()
	for noeud in get_tree().get_nodes_in_group(&"orbes"):
		var orbe := noeud as OrbeEau
		if orbe == null or orbe.lanceur != joueur or orbe.scene_file_path.is_empty():
			continue
		var numero := orbe.get_instance_id()
		mes_orbes[numero] = orbe
		var armee := orbe.temps >= orbe.delai_armement and orbe.nuage == null and not orbe.capturee
		liste.append([numero, orbe.scene_file_path, orbe.global_position, armee, orbe.soin])
	if not liste.is_empty() or orbes_envoyees:
		_orbes_allies.rpc(_lieu(), liste)
	orbes_envoyees = not liste.is_empty()


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _orbes_allies(endroit: String, liste: Array) -> void:
	var partie := get_tree().get_first_node_in_group(&"partie")
	if multiplayer.is_server() or endroit != _lieu() or partie == null:
		return
	var salle := partie.get("salle_actuelle") as Node
	var qui := multiplayer.get_remote_sender_id()
	var copies: Dictionary = orbes_allies.get(qui, {})
	var vues := {}
	for donnees: Array in liste:
		var numero := int(donnees[0])
		vues[numero] = true
		var copie: Variant = copies.get(numero)
		if not is_instance_valid(copie):
			copie = OrbeDistante.creer(salle, str(donnees[1]), donnees[2] as Vector3, qui, numero)
			copies[numero] = copie
		(copie as OrbeDistante).recevoir(donnees[2] as Vector3, bool(donnees[3]))
		(copie as OrbeDistante).soin = float(donnees[4])
	_retirer_absents(copies, vues)
	orbes_allies[qui] = copies


func demander_orbe(proprietaire: int, numero: int) -> void:
	if est_connecte():
		_serveur_ramasser_orbe.rpc_id(1, proprietaire, numero)


# Serveur : le premier qui demande une orbe l'a ; tout le monde est prévenu.
@rpc("any_peer", "call_remote", "reliable")
func _serveur_ramasser_orbe(proprietaire: int, numero: int) -> void:
	var cle := "%d:%d" % [proprietaire, numero]
	if not est_serveur() or orbes_prises.has(cle):
		return
	orbes_prises[cle] = true
	_orbe_prise.rpc(proprietaire, numero, multiplayer.get_remote_sender_id())


# Une orbe a été ramassée : celui qui l'a prise est soigné (avec ses bonus) ; son créateur la retire.
@rpc("authority", "call_remote", "reliable")
func _orbe_prise(proprietaire: int, numero: int, preneur: int) -> void:
	var moi := multiplayer.get_unique_id()
	if proprietaire == moi:
		var orbe: Variant = mes_orbes.get(numero)
		if is_instance_valid(orbe):
			if preneur == moi:
				return
			(orbe as Node).queue_free()
		return
	var copies: Dictionary = orbes_allies.get(proprietaire, {})
	var copie: Variant = copies.get(numero)
	var soin := 1.0
	if is_instance_valid(copie):
		soin = (copie as OrbeDistante).soin
		(copie as Node).queue_free()
	copies.erase(numero)
	if preneur == moi:
		var joueur := _joueur()
		if joueur != null and not joueur.est_mort:
			var rendu := joueur.soigner(soin + joueur.soin_orbes_en_plus)
			Exploits.ajouter("orbes_eau_ramassees")
			Exploits.ajouter("soins_orbes_eau", rendu)
			if rendu > 0.0:
				ChiffreDegats.afficher(joueur, rendu, OrbeEau.COULEUR_SOIN)


# --- Tirs ennemis dissipés ou aspirés (Bourrasque, Aspiration) ------------------------------

# Notre attaque dissipe les tirs ennemis (Bourrasque) : le serveur fait pareil sur les vrais tirs.
# (L'attaque du héros est une copie, sans fichier : on envoie sa zone.)
func partager_dissipation(origine: Vector3, direction: Vector3, attaque: Attaque, echelle: float) -> void:
	if est_connecte():
		_serveur_dissiper.rpc_id(1, origine, direction,
			Vector4(attaque.portee, attaque.angle, attaque.largeur_rectangle, echelle), attaque.couleur_affichee())


@rpc("any_peer", "call_remote", "reliable")
func _serveur_dissiper(origine: Vector3, direction: Vector3, zone: Vector4, couleur: Color) -> void:
	if not est_serveur():
		return
	var attaque := Attaque.new()
	attaque.portee = zone.x
	attaque.angle = zone.y
	attaque.largeur_rectangle = zone.z
	attaque.couleur = couleur
	var repere := Node3D.new()
	get_tree().current_scene.add_child(repere)
	repere.global_position = origine
	for noeud in attaque.trouver_cibles(repere, direction, Projectile.GROUPE, zone.w):
		var tir := noeud as Projectile
		if tir != null and tir.groupe_cibles == &"joueur" and not tir.a_touche:
			tir.dissiper(couleur)
	repere.queue_free()


# Serveur : l'Aspiration d'un joueur dévie et avale les vrais tirs ennemis autour de sa doublure (sa
# force sur les ennemis est mise à zéro : son téléphone les attire déjà).
func _serveur_auras(id: int, chemins: PackedStringArray) -> void:
	var doublure: Variant = doublures.get(id)
	if not is_instance_valid(doublure):
		return
	var d := doublure as Node3D
	for enfant in d.get_children():
		if enfant.has_meta(&"aura") and not str(enfant.get_meta(&"aura")) in chemins:
			enfant.queue_free()
	for chemin in chemins:
		var deja := false
		for enfant in d.get_children():
			deja = deja or str(enfant.get_meta(&"aura", "")) == chemin
		var statut := load(chemin) as Statut
		if deja or statut == null or statut.scene_pendant == null:
			continue
		var aura := statut.scene_pendant.instantiate()
		if not aura is Aspiration:
			aura.free()
			continue
		aura.set("vitesse", 0.0)
		aura.set_meta(&"aura", chemin)
		d.add_child(aura)


# --- Sorts qui profitent aux alliés (Fouet de l'Osa) ------------------------------------------

func partager_sort_allies(sort: Sort) -> void:
	if est_connecte() and sort != null and not sort.resource_path.is_empty():
		_sort_allie.rpc(_lieu(), sort.resource_path)


# Un coéquipier a lancé un sort « aux alliés » : notre héros et notre Buddy reçoivent son statut et son soin.
@rpc("any_peer", "call_remote", "reliable")
func _sort_allie(endroit: String, chemin: String) -> void:
	var joueur := _joueur()
	var sort := load(chemin) as Sort
	if multiplayer.is_server() or endroit != _lieu() or joueur == null or joueur.est_mort or sort == null:
		return
	if sort.statut_lanceur != null:
		joueur.statuts.appliquer(sort.statut_lanceur, joueur)
		ChiffreDegats.afficher_texte(joueur, sort.statut_lanceur.nom, sort.couleur)
	if sort.part_soin_lanceur > 0.0:
		joueur.soigner(joueur.points_de_vie.maximum * sort.part_soin_lanceur)
	var buddy := Buddy.de(joueur)
	if buddy != null and buddy.peut_etre_touche():
		if sort.statut_lanceur != null:
			buddy.statuts.appliquer(sort.statut_lanceur, buddy)
		if sort.part_soin_lanceur > 0.0:
			buddy.soigner(buddy.vie_max * sort.part_soin_lanceur)


# Notre Buddy est touché (sa doublure du serveur a reçu un coup).
@rpc("authority", "call_remote", "reliable")
func _buddy_blesse(degats: float) -> void:
	var joueur := _joueur()
	var buddy := Buddy.de(joueur) if joueur != null else null
	if buddy != null:
		var coup := Coup.new()
		coup.degats = degats
		buddy.recevoir_coup(coup)


# Appelé par un vrai ennemi du serveur qui vient de heurter un mur : vrai si un téléphone s'en charge.
func serveur_signaler_collision(ennemi: Ennemi) -> bool:
	if not est_serveur() or not ennemi.has_meta(&"collision_de"):
		return false
	var id := int(ennemi.get_meta(&"collision_de"))
	ennemi.remove_meta(&"collision_de")
	if id in multiplayer.get_peers():
		_collision.rpc_id(id, int(ennemi.get_meta(&"id_reseau", 0)))
	return true


@rpc("authority", "call_remote", "reliable")
func _collision(id_ennemi: int) -> void:
	var miroir: Variant = miroirs.get(id_ennemi)
	if is_instance_valid(miroir) and (miroir as Ennemi).etat != Ennemi.Etat.MORT:
		(miroir as Ennemi)._subir_collision()


func _envoyer_reculs() -> void:
	for id: int in reculs_a_envoyer.keys():
		_serveur_recul.rpc_id(1, id, reculs_a_envoyer[id])
	reculs_a_envoyer.clear()


# Le vrai ennemi (serveur) visé par un message d'un téléphone, ou null ; son dernier attaquant
# devient la doublure de ce joueur (pour savoir qui l'a vaincu).
func _vrai_ennemi(id_ennemi: int) -> Ennemi:
	if not est_serveur():
		return null
	var ennemi: Variant = ennemis_par_id.get(id_ennemi)
	if not is_instance_valid(ennemi):
		ennemis_par_id.erase(id_ennemi)
		return null
	var vrai := ennemi as Ennemi
	if vrai.etat == Ennemi.Etat.MORT:
		return null
	var doublure: Variant = doublures.get(multiplayer.get_remote_sender_id())
	if is_instance_valid(doublure):
		vrai.dernier_attaquant = doublure as Node3D
	return vrai


@rpc("any_peer", "call_remote", "reliable")
func _serveur_degats(id_ennemi: int, montant: float) -> void:
	var vrai := _vrai_ennemi(id_ennemi)
	if vrai != null:
		vrai.points_de_vie.subir_degats(montant)


@rpc("any_peer", "call_remote", "reliable")
func _serveur_statut(id_ennemi: int, chemin_statut: String, chemin_element: String, cumuls: int,
		duree_en_plus: float, facteur: float) -> void:
	var vrai := _vrai_ennemi(id_ennemi)
	var statut := load(chemin_statut) as Statut
	if vrai != null and statut != null:
		var element := load(chemin_element) as Element if not chemin_element.is_empty() else null
		vrai.statuts.appliquer(statut, vrai.dernier_attaquant, element, cumuls, duree_en_plus)
		var actif := vrai.statuts.actifs.get(statut.tag) as Statuts.StatutActif
		if actif != null:
			actif.facteur_source = facteur


@rpc("any_peer", "call_remote", "reliable")
func _serveur_etourdir(id_ennemi: int) -> void:
	var vrai := _vrai_ennemi(id_ennemi)
	if vrai != null:
		vrai._changer_etat(Ennemi.Etat.ETOURDI)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _serveur_recul(id_ennemi: int, vitesse: Vector3) -> void:
	var vrai := _vrai_ennemi(id_ennemi)
	if vrai != null:
		vrai.recul = vitesse


# Filet de sécurité (bug « ennemis dehors et invincibles », cause pas encore trouvée) : chaque
# seconde, un ennemi qui n'est au-dessus d'aucune boîte du sol depuis 2 s est ramené au point
# d'apparition le plus proche, et le journal du serveur le note (ligne « HORS DU SOL »).
func _serveur_surveiller_le_sol() -> void:
	temps_surveillance -= INTERVALLE_ENVOI
	if temps_surveillance > 0.0:
		return
	temps_surveillance = 1.0
	var partie := get_tree().get_first_node_in_group(&"partie")
	var salle := partie.get("salle_actuelle") as Salle if partie != null else null
	if salle == null or salle.en_attente or not salle.has_node(^"Sol"):
		return
	var boites := salle.get_node(^"Sol").find_children("*", "CollisionShape3D", true, false)
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi == null or ennemi.temps_apparition > 0.0 or _au_dessus_du_sol(ennemi.global_position, boites):
			hors_du_sol.erase(ennemi)
			continue
		hors_du_sol[ennemi] = float(hors_du_sol.get(ennemi, 0.0)) + 1.0
		if float(hors_du_sol[ennemi]) < 2.0:
			continue
		hors_du_sol.erase(ennemi)
		var point := _point_le_plus_proche(salle, ennemi.global_position)
		print("SERVEUR HORS DU SOL %s %s : %s en %s (état %d, recul %s) -> ramené en %s" % [_lieu(),
			ennemi.scene_file_path.get_file(), ennemi.name, ennemi.global_position.snapped(Vector3.ONE * 0.1),
			ennemi.etat, ennemi.recul.snapped(Vector3.ONE * 0.1), point.snapped(Vector3.ONE * 0.1)])
		ennemi.global_position = point
		ennemi.recul = Vector3.ZERO


func _au_dessus_du_sol(lieu: Vector3, boites: Array[Node]) -> bool:
	if boites.is_empty():
		return true
	for noeud in boites:
		var forme := noeud as CollisionShape3D
		var boite := forme.shape as BoxShape3D if forme != null else null
		if boite == null:
			continue
		var local: Vector3 = forme.global_transform.affine_inverse() * lieu
		if absf(local.x) <= boite.size.x / 2.0 and absf(local.z) <= boite.size.z / 2.0:
			return true
	return false


func _point_le_plus_proche(salle: Salle, lieu: Vector3) -> Vector3:
	var meilleur := salle.point_depart.global_position if salle.point_depart != null else Vector3.ZERO
	if salle.points_apparition == null:
		return meilleur
	for repere in salle.points_apparition.get_children():
		var point := (repere as Node3D).global_position
		if point.distance_to(lieu) < meilleur.distance_to(lieu):
			meilleur = point
	return meilleur


# Appelé par la partie du serveur quand sa salle est finie : les téléphones finissent la leur.
func serveur_salle_terminee() -> void:
	if est_serveur():
		_salle_terminee.rpc(_lieu())


# --- Téléphone : miroirs des ennemis du serveur ---------------------------------------

@rpc("authority", "call_remote", "unreliable_ordered")
func _etat_ennemis(endroit: String, liste: Array, projectiles: Array) -> void:
	var partie := get_tree().get_first_node_in_group(&"partie")
	if endroit != _lieu() or partie == null:
		return
	var salle := partie.get("salle_actuelle") as Node
	if salle == null:
		return
	var maintenant := Time.get_ticks_msec()
	for donnees: Array in liste:
		var id := int(donnees[0])
		miroirs_vus[id] = maintenant
		var miroir: Variant = miroirs.get(id)
		if not is_instance_valid(miroir):
			miroir = _creer_miroir(salle, id, str(donnees[1]), donnees[2] as Vector3)
			if miroir == null:
				continue
			miroirs[id] = miroir
		_mettre_a_jour_miroir(miroir as Ennemi, donnees)
	# Un miroir que le serveur n'envoie plus depuis 2 s (parti sans être vaincu) : on le retire.
	for id: int in miroirs.keys():
		if maintenant - int(miroirs_vus.get(id, maintenant)) > 2000:
			if is_instance_valid(miroirs[id]):
				(miroirs[id] as Node).queue_free()
			miroirs.erase(id)
	var tirs_vus := {}
	for donnees: Array in projectiles:
		var id := int(donnees[0])
		tirs_vus[id] = true
		var image: Variant = tirs.get(id)
		if not is_instance_valid(image):
			image = ProjectileDistant.creer(salle, str(donnees[1]), donnees[2] as Vector3)
			tirs[id] = image
		(image as ProjectileDistant).recevoir(donnees[2], float(donnees[3]))
	_retirer_absents(tirs, tirs_vus)


# Un vrai ennemi de la même scène, en miroir : il ne pense pas, ses dégâts partent au serveur.
func _creer_miroir(salle: Node, id: int, chemin_scene: String, lieu: Vector3) -> Ennemi:
	var scene := load(chemin_scene) as PackedScene
	if scene == null:
		return null
	var miroir := scene.instantiate() as Ennemi
	if miroir == null:
		return null
	miroir.miroir = true
	miroir.set_meta(&"id_reseau", id)
	miroir.lieu_serveur = lieu
	salle.add_child(miroir)
	miroir.global_position = lieu
	miroir.points_de_vie.relais = envoyer_degats.bind(id)
	return miroir


func _mettre_a_jour_miroir(miroir: Ennemi, d: Array) -> void:
	miroir.lieu_serveur = d[2] as Vector3
	miroir.angle_serveur = float(d[3])
	miroir.vitesse_serveur = d[4] as Vector3
	var vie := miroir.points_de_vie
	if vie.actuels != float(d[5]) or vie.maximum != float(d[6]):
		vie.maximum = float(d[6])
		vie.actuels = float(d[5])
		vie.points_changes.emit(vie.actuels, vie.maximum)
	# Son état (préparation, attaque...) : la zone, la couleur d'alerte et le geste suivent tout seuls.
	var etat_serveur := int(d[7]) as Ennemi.Etat
	var chemin_attaque := str(d[8])
	if not chemin_attaque.is_empty():
		var attaque := load(chemin_attaque) as Attaque
		if attaque != null:
			miroir.attaque_en_cours = attaque
	var menace := etat_serveur == Ennemi.Etat.PREPARATION or etat_serveur == Ennemi.Etat.ACTIVE
	var attaque_prete := miroir.attaque_en_cours != null or not menace
	if etat_serveur != miroir.etat and etat_serveur != Ennemi.Etat.MORT and attaque_prete:
		miroir.etat = etat_serveur
		miroir.temps_dans_etat = 0.0
	miroir.statuts.synchroniser(d[9] as Array)
	if "bouclier_actif" in miroir and miroir.get("bouclier_actif") != d[10]:
		miroir.set("bouclier_actif", d[10])
		var visuel := miroir.get("bouclier_visuel") as Node3D
		if visuel != null:
			visuel.visible = bool(d[10])


func _retirer_absents(images: Dictionary, vus: Dictionary) -> void:
	for id: int in images.keys():
		if not vus.has(id):
			if is_instance_valid(images[id]):
				(images[id] as Node).queue_free()
			images.erase(id)


@rpc("authority", "call_remote", "reliable")
func _effet_pose(endroit: String, sorte: String, d: Dictionary) -> void:
	var partie := get_tree().get_first_node_in_group(&"partie")
	if endroit != _lieu() or partie == null:
		return
	var salle := partie.get("salle_actuelle") as Node3D
	if salle == null:
		return
	var effet: Node3D = null
	if sorte == "onde":
		var scene := load(str(d["scene"])) as PackedScene
		if scene == null:
			return
		var onde := scene.instantiate() as OndeDeChoc
		onde.attaque = _attaque_renforcee(str(d["attaque"]), float(d["facteur"]))
		var rayons := d["rayons"] as Vector4
		onde.rayon_depart = rayons.x
		onde.rayon_final = rayons.y
		onde.duree = rayons.z
		onde.epaisseur = rayons.w
		effet = onde
	elif sorte == "zone":
		var zone := ZoneMaudite.new()
		zone.attaque = _attaque_renforcee(str(d["attaque"]), float(d["facteur"]))
		zone.statut_ralenti = load(str(d["statut"])) as Statut if not str(d["statut"]).is_empty() else null
		zone.rayon = float(d["rayon"])
		zone.delai = float(d["delai"])
		zone.couleur = d["couleur"] as Color
		effet = zone
	elif sorte == "maree":
		var maree := MareeLave.new()
		maree.element = load(str(d["element"])) as Element if not str(d["element"]).is_empty() else null
		maree.zone = d["zone"] as Rect2
		var reglages_maree := d["reglages"] as Vector3
		maree.hauteur_sol = reglages_maree.x
		maree.duree_annonce = reglages_maree.y
		maree.duree = reglages_maree.z
		maree.degats = 0.0
		salle.add_child(maree)
		return
	elif sorte == "frappe" or sorte == "meteore" or sorte == "geyser":
		var frappe: FrappeAuSol = FrappeAuSol.new()
		if sorte == "meteore":
			frappe = MeteoreVolcan.new()
		elif sorte == "geyser":
			frappe = GeyserFeu.new()
		var reglages := d["reglages"] as Vector4
		frappe.rayon = reglages.x
		frappe.delai = reglages.y
		frappe.attente = reglages.z
		frappe.secousse = reglages.w > 0.5
		frappe.couleur = d["couleur"] as Color
		if sorte == "meteore":
			var rocher := d["rocher"] as Vector2
			(frappe as MeteoreVolcan).duree_rocher = rocher.x
			(frappe as MeteoreVolcan).rayon_rocher = rocher.y
		# (Sans attaque : la copie ne touche personne.)
		frappe.top_level = true
		frappe.position = d["lieu"] as Vector3
		salle.add_child(frappe)
		return
	elif sorte == "fissure":
		var fissure := FissureLave.new()
		fissure.element = load(str(d["element"])) as Element if not str(d["element"]).is_empty() else null
		var reglages := d["reglages"] as Vector4
		fissure.longueur = reglages.x
		fissure.largeur = reglages.y
		fissure.duree = reglages.z
		fissure.intervalle = reglages.w
		fissure.cumuls = int(d["cumuls"])
		fissure.top_level = true
		fissure.transform = d["ou"] as Transform3D
		salle.add_child(fissure)
		return
	else:
		effet = CercleApparition.creer(d["couleur"] as Color, float(d["duree"]))
	salle.add_child(effet)
	effet.global_position = d["lieu"] as Vector3


# Une copie de l'attaque, avec la force de l'ennemi qui l'a lancée (il n'existe que sur le serveur).
func _attaque_renforcee(chemin: String, facteur: float) -> Attaque:
	var attaque := load(chemin) as Attaque if not chemin.is_empty() else null
	if attaque == null:
		return null
	var copie := attaque.copier()
	copie.degats *= facteur
	return copie


@rpc("authority", "call_remote", "reliable")
func _maudit_vaincu(endroit: String, lieu: Vector3) -> void:
	var partie := get_tree().get_first_node_in_group(&"partie")
	if endroit == _lieu() and partie != null:
		partie.recompenser_maudit(lieu)


# Téléphone : la liste [identifiant, pseudo] des joueurs en pause. Si un AUTRE que nous y est, notre
# jeu se fige aussi (on ne bouge plus, on ne frappe plus), avec un message.
@rpc("authority", "call_remote", "unreliable_ordered")
func _pause_equipe(en_pause: Array) -> void:
	var autres := PackedStringArray()
	for donnees: Array in en_pause:
		if int(donnees[0]) != multiplayer.get_unique_id():
			autres.append(str(donnees[1]) if not str(donnees[1]).is_empty() else "un joueur")
	var figer := not autres.is_empty() and get_tree().get_first_node_in_group(&"partie") != null
	if figer and not pause_imposee and not get_tree().paused:
		pause_imposee = true
		get_tree().paused = true
	elif not figer and pause_imposee:
		pause_imposee = false
		get_tree().paused = false
	_montrer_message_pause("En pause : " + ", ".join(autres) if pause_imposee else "")


func _montrer_message_pause(texte: String) -> void:
	if message_pause == null:
		var calque := CanvasLayer.new()
		calque.layer = 50
		add_child(calque)
		message_pause = Label.new()
		message_pause.theme_type_variation = &"Titre"
		message_pause.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# Toute la largeur de l'écran, texte centré, un peu sous le haut.
		message_pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		message_pause.offset_top = 140.0
		message_pause.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		message_pause.add_theme_constant_override(&"outline_size", 8)
		message_pause.add_theme_color_override(&"font_outline_color", Color.BLACK)
		calque.add_child(message_pause)
	message_pause.text = texte
	message_pause.visible = not texte.is_empty()


# A-t-on encore quelque chose à faire avant de partir : un menu ouvert (choix, boutique, dialogue)
# ou, salle finie, un de nos coffres pas encore ouvert ? (À terre : on n'attend pas après nous.)
func _suis_occupe(mort: bool) -> bool:
	if mort:
		return false
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if hud != null and hud.ecran_niveau.visible:
		return true
	for boite in get_tree().root.find_children("*", "BoiteDialogue", true, false):
		if (boite as CanvasItem).visible:
			return true
	var partie := get_tree().get_first_node_in_group(&"partie")
	var salle := partie.get("salle_actuelle") as Salle if partie != null else null
	if salle == null or not salle.est_terminee:
		return false
	for coffre in get_tree().get_nodes_in_group(&"coffres"):
		if salle.is_ancestor_of(coffre) and coffre.get("ouvert") == false:
			return true
	return false


@rpc("authority", "call_remote", "unreliable_ordered")
func _attente_portails(occupes: PackedStringArray) -> void:
	attendus = occupes


# Les portails de la salle restent éteints tant qu'on attend quelqu'un (et disent qui) ; et notre
# héros reste immobile pendant un choix sans pause.
func _appliquer_attente(joueur: Joueur) -> void:
	var partie := get_tree().get_first_node_in_group(&"partie")
	var salle := partie.get("salle_actuelle") as Salle if partie != null else null
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	var en_menu := hud != null and hud.ecran_niveau.visible and not get_tree().paused
	joueur.process_mode = Node.PROCESS_MODE_DISABLED if en_menu else Node.PROCESS_MODE_INHERIT
	if salle == null:
		return
	for noeud in salle.find_children("*", "Portail", true, false):
		var portail := noeud as Portail
		if portail.franchi_deja:
			continue
		if not attendus.is_empty():
			portail.actif = false
			portail.set_meta(&"attente", true)
			portail.etiquette.text = "%s\n(on attend : %s)" % [portail.texte, ", ".join(attendus)]
		elif portail.has_meta(&"attente"):
			portail.remove_meta(&"attente")
			portail.actif = portail.temps_avant_actif <= 0.0
			portail.etiquette.text = portail.texte


# --- Téléphone : ce que les autres joueurs voient de notre héros ----------------------

# Branché sur notre héros (un nouveau à chaque lieu) : ses attaques et ses sorts sont envoyés.
func _ecouter_le_heros(joueur: Joueur) -> void:
	if joueur == joueur_ecoute:
		return
	joueur_ecoute = joueur
	roulait = false
	auras_envoyees = PackedStringArray(["?"])
	temps_apparence = 0.0
	# (Les attaques du héros sont des copies, sans fichier : on envoie leur geste et sa durée.)
	joueur.combat.attaque_lancee.connect(func(attaque: Attaque) -> void:
		var moment := attaque.duree_preparation + attaque.duree_active / 2.0
		var fiche := joueur.modele
		var coup_au := fiche.moment_du_coup if fiche != null else 0.5
		var duree := moment / coup_au / maxf(joueur.facteur_vitesse_attaque, 0.01)
		_action.rpc("attaque", str(int(attaque.geste_reel())), duree))
	joueur.lanceur_sort.sort_lance.connect(func(_sort: Sort) -> void: _action.rpc("sort", "", 0.45))


# Appelé à chaque envoi de position : la roulade, et l'apparence (modèle, arme) toutes les 2 s.
func _envoyer_gestes(joueur: Joueur) -> void:
	_ecouter_le_heros(joueur)
	_envoyer_auras(joueur)
	if joueur.roulade.en_cours and not roulait:
		_action.rpc("roulade", "", joueur.roulade.duree_en_cours)
	roulait = joueur.roulade.en_cours
	temps_apparence -= INTERVALLE_ENVOI
	if temps_apparence <= 0.0:
		temps_apparence = 2.0
		auras_envoyees = PackedStringArray(["?"])
		var fiche := joueur.modele.resource_path if joueur.modele != null else ""
		var arme := joueur.combat.arme.identifiant if joueur.combat.arme != null else ""
		_apparence.rpc(fiche, arme)


# Nos tirs (projectiles de notre arme et de nos sorts) : les autres joueurs en voient l'image.
func _envoyer_tirs_allies() -> void:
	var liste: Array = []
	for noeud in get_tree().get_nodes_in_group(Projectile.GROUPE):
		var tir := noeud as Projectile
		if tir == null or tir.groupe_cibles == &"joueur" or tir.scene_file_path.is_empty():
			continue
		liste.append([tir.get_instance_id(), tir.scene_file_path, tir.global_position, tir.rotation.y])
	var id := multiplayer.get_unique_id()
	if not liste.is_empty() or tirs_allies.has(-id):
		_tirs_allies.rpc(_lieu(), liste)
	# (-id : on se souvient d'avoir envoyé des tirs, pour envoyer une fois la liste vide à la fin.)
	if liste.is_empty():
		tirs_allies.erase(-id)
	else:
		tirs_allies[-id] = true


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _tirs_allies(endroit: String, liste: Array) -> void:
	var partie := get_tree().get_first_node_in_group(&"partie")
	if multiplayer.is_server() or endroit != _lieu() or partie == null:
		return
	var salle := partie.get("salle_actuelle") as Node
	var envoyeur := multiplayer.get_remote_sender_id()
	var images: Dictionary = tirs_allies.get(envoyeur, {})
	var vus := {}
	for donnees: Array in liste:
		var id := int(donnees[0])
		vus[id] = true
		var image: Variant = images.get(id)
		if not is_instance_valid(image):
			image = ProjectileDistant.creer(salle, str(donnees[1]), donnees[2] as Vector3)
			images[id] = image
		(image as ProjectileDistant).recevoir(donnees[2], float(donnees[3]))
	_retirer_absents(images, vus)
	tirs_allies[envoyeur] = images


func _envoyer_effet_allie(effet: EffetPonctuel) -> void:
	if is_instance_valid(effet) and not effet.scene_file_path.is_empty():
		_effet_allie.rpc(_lieu(), effet.scene_file_path, effet.global_position, effet.taille, effet.teinte)


@rpc("any_peer", "call_remote", "unreliable")
func _effet_allie(endroit: String, chemin: String, lieu: Vector3, taille: float, teinte: Color) -> void:
	var partie := get_tree().get_first_node_in_group(&"partie")
	if multiplayer.is_server() or endroit != _lieu() or partie == null:
		return
	var scene := load(chemin) as PackedScene
	if scene == null:
		return
	var effet := scene.instantiate() as EffetPonctuel
	if effet == null:
		return
	effet.set_meta(&"copie", true)
	effet.taille = taille
	effet.teinte = teinte
	effet.top_level = true
	effet.position = lieu
	partie.add_child(effet)


# Le souffle de la Bourrasque (un simple visuel) : recréé chez les autres joueurs.
func _envoyer_souffle_allie(souffle: SouffleVent) -> void:
	if is_instance_valid(souffle) and not souffle.scene_file_path.is_empty():
		var reglages := Vector3(souffle.portee, souffle.angle, souffle.intensite)
		_souffle_allie.rpc(_lieu(), souffle.scene_file_path, souffle.global_transform, reglages)


@rpc("any_peer", "call_remote", "unreliable")
func _souffle_allie(endroit: String, chemin: String, ou: Transform3D, reglages: Vector3) -> void:
	var partie := get_tree().get_first_node_in_group(&"partie")
	var scene := load(chemin) as PackedScene
	if multiplayer.is_server() or endroit != _lieu() or partie == null or scene == null:
		return
	var souffle := scene.instantiate() as SouffleVent
	if souffle == null:
		return
	souffle.set_meta(&"copie", true)
	souffle.portee = reglages.x
	souffle.angle = reglages.y
	souffle.intensite = reglages.z
	souffle.top_level = true
	souffle.transform = ou
	partie.add_child(souffle)


# Les statuts de notre héros qui posent une aura visible (Surcharge, Plasma, Aspiration) : envoyés
# quand la liste change, pour que les autres joueurs voient l'aura sur nous.
func _envoyer_auras(joueur: Joueur) -> void:
	var auras := PackedStringArray()
	for valeur in joueur.statuts.actifs.values():
		var actif := valeur as Statuts.StatutActif
		if actif.statut.scene_pendant != null:
			auras.append(actif.statut.resource_path)
	auras.sort()
	if auras != auras_envoyees:
		auras_envoyees = auras
		_auras.rpc(auras)


@rpc("any_peer", "call_remote", "reliable")
func _auras(chemins: PackedStringArray) -> void:
	if multiplayer.is_server():
		_serveur_auras(multiplayer.get_remote_sender_id(), chemins)
		return
	var coequipier := _coequipier(multiplayer.get_remote_sender_id())
	if coequipier != null:
		coequipier.montrer_auras(chemins)


@rpc("any_peer", "call_remote", "reliable")
func _action(nom: String, chemin: String, valeur: float) -> void:
	var coequipier := _coequipier(multiplayer.get_remote_sender_id())
	if coequipier != null:
		coequipier.jouer(nom, chemin, valeur)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _apparence(fiche: String, arme: String) -> void:
	var coequipier := _coequipier(multiplayer.get_remote_sender_id())
	if coequipier != null:
		coequipier.habiller(fiche, arme)


# --- Téléphone : coups reçus, à terre, relevé, récompenses ------------------------------

func _joueur() -> Joueur:
	var scene := get_tree().current_scene
	return scene.get_node_or_null(^"Joueur") as Joueur if scene != null else null


@rpc("authority", "call_remote", "reliable")
func _etre_blesse(degats: float, recul: float, direction: Vector3, elements: PackedStringArray) -> void:
	var joueur := _joueur()
	if joueur == null:
		return
	var coup := Coup.new()
	coup.degats = degats
	coup.recul = recul
	coup.direction = direction
	for chemin in elements:
		var element := load(chemin) as Element
		if element != null:
			coup.elements.append(element)
	joueur.recevoir_coup(coup)


@rpc("authority", "call_remote", "reliable")
func _etre_blesse_par_statut(montant: float, chemin_statut: String) -> void:
	var joueur := _joueur()
	var statut := load(chemin_statut) as Statut
	if joueur != null and statut != null:
		joueur.subir_degats_statut(montant, statut, null)


@rpc("authority", "call_remote", "reliable")
func _ennemi_vaincu(endroit: String, id: int, tueur: int, experience: float, montant_or: int,
		essence: int) -> void:
	var joueur := _joueur()
	if joueur == null or endroit != _lieu():
		return
	var miroir: Variant = miroirs.get(id)
	miroirs.erase(id)
	if is_instance_valid(miroir) and (miroir as Ennemi).etat != Ennemi.Etat.MORT:
		var vaincu := miroir as Ennemi
		# Celui qui l'a vaincu : ses objets réagissent (soin, orbes...), avant que les statuts du
		# miroir disparaissent. Puis le miroir tombe comme un vrai (sans récompense : elle suit).
		if tueur == multiplayer.get_unique_id() and not joueur.est_mort:
			joueur.notifier_ennemi_vaincu(vaincu)
		else:
			# (Ses statuts n'éclatent que chez celui qui l'a vaincu, pas chez chaque joueur.)
			vaincu.statuts.vider()
		vaincu.points_de_vie.relais = Callable()
		vaincu.points_de_vie.actuels = 0.0
		vaincu.points_de_vie.mort.emit()
	else:
		Statistiques.noter_ennemi_vaincu()
	# L'expérience est commune : on la reçoit même à terre (les niveaux restent les mêmes pour tous).
	joueur.experience.gagner(experience)
	if joueur.est_mort:
		return
	joueur.gagner_or(roundi(montant_or * joueur.facteur_or))
	if essence > 0:
		joueur.gagner_essence(essence)


# De l'expérience gagnée par un seul joueur (lot « niveaux » de la loterie) : les autres la reçoivent
# aussi, pour que les niveaux restent communs.
func partager_experience(montant: float) -> void:
	if est_connecte():
		_experience_partagee.rpc(montant)


@rpc("any_peer", "call_remote", "reliable")
func _experience_partagee(montant: float) -> void:
	var joueur := _joueur()
	if not multiplayer.is_server() and joueur != null:
		joueur.experience.gagner(montant)


@rpc("authority", "call_remote", "reliable")
func _perdre_la_partie() -> void:
	partie_perdue = true
	var hud := get_tree().get_first_node_in_group(&"hud")
	if hud != null and get_tree().get_first_node_in_group(&"partie") != null:
		hud.call("_quand_joueur_meurt")


# Rester à côté d'un allié à terre le relève (après DUREE_RELEVE secondes).
func _relever_les_allies(joueur: Node3D, duree: float) -> void:
	for id: int in coequipiers.keys():
		var allie := _coequipier(id)
		if allie == null or not allie.a_terre:
			temps_releve.erase(id)
			continue
		if allie.global_position.distance_to(joueur.global_position) > DISTANCE_RELEVE:
			temps_releve.erase(id)
			allie.montrer_releve(0.0)
			continue
		var temps: float = temps_releve.get(id, 0.0) + duree
		temps_releve[id] = temps
		allie.montrer_releve(temps / DUREE_RELEVE)
		if temps >= DUREE_RELEVE:
			temps_releve.erase(id)
			_serveur_relever.rpc_id(1, id)


@rpc("any_peer", "call_remote", "reliable")
func _serveur_relever(id: int) -> void:
	if est_serveur() and id in multiplayer.get_peers():
		_etre_releve.rpc_id(id)


# On nous relève : on se redresse avec une part de notre vie.
@rpc("authority", "call_remote", "reliable")
func _etre_releve() -> void:
	var joueur := _joueur()
	if joueur == null or not joueur.est_mort or partie_perdue:
		return
	joueur.est_mort = false
	joueur.peut_tourner = true
	joueur.add_to_group(&"joueur")
	var vie := joueur.points_de_vie
	vie.actuels = vie.maximum * PART_VIE_RELEVE
	vie.points_changes.emit(vie.actuels, vie.maximum)
	joueur.corps.rotation.x = 0.0
	joueur.corps.position.y = 0.9
	if joueur.modele_anime != null:
		joueur.modele_anime.est_mort = false
		joueur.modele_anime.arreter_action()
	_annoncer("Relevé !")
	# Les niveaux gagnés pendant qu'on était à terre : on les choisit maintenant.
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if hud != null and hud.niveaux_en_attente > 0 and not hud.choix_en_cours:
		hud._proposer_niveau()


@rpc("authority", "call_remote", "reliable")
func _salle_terminee(endroit: String) -> void:
	var partie := get_tree().get_first_node_in_group(&"partie")
	if endroit != _lieu() or partie == null:
		return
	var salle := partie.get("salle_actuelle") as Salle
	if salle != null:
		salle.terminer_a_distance()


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


func _quand_joueur_parti(id: int) -> void:
	var coequipier := _coequipier(id)
	if coequipier != null:
		coequipier.queue_free()
	coequipiers.erase(id)
	if is_instance_valid(buddies.get(id)):
		(buddies[id] as Node).queue_free()
	buddies.erase(id)


func _quand_serveur_perdu() -> void:
	_effacer_coequipiers()
	if not version_refusee:
		_changer_etat("Déconnecté du serveur")
	_continuer_seul()


# Étape 321 : la connexion au serveur est perdue en pleine partie : on continue SEUL, normalement.
# Les miroirs redeviennent de vrais ennemis (avec leur vie et leurs statuts) ; la salle se termine quand
# ils sont vaincus (ou lance ses vagues si elle n'en avait encore aucun) ; M le Maudit garde son butin ;
# à terre, plus personne ne peut nous relever : c'est la fin de la partie.
func _continuer_seul() -> void:
	if pause_imposee:
		pause_imposee = false
		get_tree().paused = false
	_montrer_message_pause("")
	attendus = PackedStringArray()
	partie_perdue = false
	for images: Variant in tirs_allies.values():
		if images is Dictionary:
			_retirer_absents(images as Dictionary, {})
	tirs_allies.clear()
	_retirer_absents(tirs, {})
	var partie := get_tree().get_first_node_in_group(&"partie")
	var salle := partie.get("salle_actuelle") as Salle if partie != null else null
	if partie == null or salle == null:
		miroirs.clear()
		return
	var restants := 0
	for id: int in miroirs.keys():
		var objet: Variant = miroirs[id]
		if not is_instance_valid(objet) or (objet as Ennemi).etat == Ennemi.Etat.MORT:
			continue
		var ennemi := objet as Ennemi
		ennemi.miroir = false
		ennemi.points_de_vie.relais = Callable()
		ennemi.global_position = ennemi.lieu_serveur
		# Il repart de zéro (un miroir ne connaît pas toujours l'attaque qu'il finissait).
		ennemi._changer_etat(Ennemi.Etat.POURSUITE)
		restants += 1
		if ennemi is Boss:
			(ennemi as Boss).fin_de_salle_a_sa_mort = salle.salle_du_boss
		if ennemi is Maudit:
			partie.set("maudit", ennemi)
			ennemi.points_de_vie.mort.connect(Callable(partie, "_quand_maudit_vaincu"))
	miroirs.clear()
	# Des ennemis en cours : ce sont les derniers de la salle (sinon, les vagues partent normalement).
	if restants > 0 and not salle.est_terminee:
		salle.vagues_lancees = salle.type.vagues.size() if salle.type != null else 0
		salle.mini_boss_lance = true
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	var joueur := _joueur()
	if joueur != null:
		joueur.process_mode = Node.PROCESS_MODE_INHERIT
	# Une pause qui venait de la coop (aucun écran ouvert chez nous) ne doit pas rester.
	var ecran_ouvert := hud != null and (hud.ecran_niveau.visible or hud.ecran_pause.visible or hud.ecran_fin.visible)
	for boite in get_tree().root.find_children("*", "BoiteDialogue", true, false):
		ecran_ouvert = ecran_ouvert or (boite as CanvasItem).visible
	if get_tree().paused and not ecran_ouvert:
		get_tree().paused = false
	if hud != null:
		hud.annoncer("Connexion au serveur perdue : tu continues seul")
		if joueur != null and joueur.est_mort:
			hud.call("_quand_joueur_meurt")


func _effacer_coequipiers() -> void:
	for copie: Variant in buddies.values():
		if is_instance_valid(copie):
			(copie as Node).queue_free()
	buddies.clear()
	for coequipier: Variant in coequipiers.values():
		if is_instance_valid(coequipier):
			(coequipier as Node).queue_free()
	coequipiers.clear()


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
