# reseau.gd
# Autoload « Reseau » : la coop en ligne (étape 229, premier essai).
# Le PC B fait tourner le jeu sans écran comme SERVEUR (« -- --serveur ») ; chaque téléphone s'y
# connecte comme CLIENT avec l'adresse https du relais (Cloudflare Tunnel), en WebSocket.
# Chacun envoie la position de son héros et voit celui des autres qui sont au même endroit (hub, ou
# même salle de la partie) : `Coequipier`. Les messages passent par le serveur, qui les renvoie
# aux autres (server_relay). L'HÔTE = le premier connecté : lui seul lance la partie et choisit les
# portes ; tout le monde le suit, avec la même graine de hasard (mêmes salles pour tous).
# Étape 231 : en partie, seul le SERVEUR fait apparaître et calcule les ennemis ; il les vise sur des
# doublures des joueurs (`JoueurDistant`) et envoie leur état 15 fois par seconde aux téléphones,
# qui montrent des pantins (`EnnemiDistant`). La fin de la salle vient aussi du serveur.
extends Node

signal etat_change(texte: String)

const PORT: int = 8910
const CHEMIN: String = "user://coop.cfg"
# Positions envoyées 15 fois par seconde.
const INTERVALLE_ENVOI: float = 1.0 / 15.0
# Le PC B écrit l'adresse de son tunnel dans ce fichier (branche « relais » de la copie GitHub) :
# le jeu la lit tout seul quand on laisse le champ adresse vide.
const ADRESSE_AUTO: String = "https://api.github.com/repos/Niicis/Hyper/contents/relais.txt?ref=relais"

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
var prochain_id_ennemi: int = 0
# Serveur : numéro réseau -> vrai ennemi (pour lui appliquer les coups des joueurs).
var ennemis_par_id: Dictionary = {}
# Téléphone : numéro d'ennemi -> son pantin (EnnemiDistant).
var pantins: Dictionary = {}


func _ready() -> void:
	# On rejoint depuis le menu Pause : le jeu est alors en pause, mais le réseau doit continuer.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_charger()
	multiplayer.connected_to_server.connect(_changer_etat.bind("Connecté !"))
	multiplayer.connection_failed.connect(_changer_etat.bind("Connexion impossible"))
	multiplayer.server_disconnected.connect(_quand_serveur_perdu)
	multiplayer.peer_disconnected.connect(_quand_joueur_parti)
	if OS.get_cmdline_user_args().has("--serveur"):
		_demarrer_serveur()


func _demarrer_serveur() -> void:
	var pair := WebSocketMultiplayerPeer.new()
	var erreur := pair.create_server(PORT)
	if erreur != OK:
		print("SERVEUR impossible de démarrer sur le port %d (erreur %d)" % [PORT, erreur])
		return
	multiplayer.multiplayer_peer = pair
	multiplayer.peer_connected.connect(_serveur_joueur_arrive)
	multiplayer.peer_disconnected.connect(_serveur_joueur_parti)
	print("SERVEUR prêt sur le port ", PORT)


func _serveur_joueur_arrive(id: int) -> void:
	print("SERVEUR joueur arrivé : ", id)
	arrivees.append(id)
	_serveur_annoncer_hote()


func _serveur_joueur_parti(id: int) -> void:
	print("SERVEUR joueur parti : ", id)
	arrivees.erase(id)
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


func _lire_adresse_auto() -> String:
	var requete := HTTPRequest.new()
	add_child(requete)
	requete.request(ADRESSE_AUTO, ["Accept: application/vnd.github.raw"])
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
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Node3D
	if joueur == null or _lieu().is_empty():
		return
	var vitesse := 0.0
	if joueur is CharacterBody3D:
		var v := (joueur as CharacterBody3D).velocity
		vitesse = Vector2(v.x, v.z).length()
	_recevoir_position.rpc(joueur.global_position, joueur.rotation.y, vitesse, pseudo, _lieu())


# Reçu des autres joueurs (renvoyé par le serveur). « unreliable_ordered » : rapide, et une
# position perdue n'est pas grave, la suivante arrive aussitôt.
@rpc("any_peer", "call_remote", "unreliable_ordered")
func _recevoir_position(lieu: Vector3, angle: float, vitesse: float, nom: String, endroit: String) -> void:
	# On ne montre que les joueurs au même endroit que nous (hub, ou même salle de la partie).
	if endroit != _lieu():
		return
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server():
		_serveur_placer_doublure(id, lieu, angle)
		return
	var coequipier := _coequipier(id)
	if coequipier == null:
		coequipier = Coequipier.creer(get_tree().current_scene, lieu)
		coequipiers[id] = coequipier
	coequipier.recevoir(lieu, angle, vitesse, nom if not nom.is_empty() else "Joueur %d" % (id % 1000))


# --- Serveur : doublures des joueurs et état des ennemis --------------------------------

func _serveur_placer_doublure(id: int, lieu: Vector3, angle: float) -> void:
	var partie := get_tree().get_first_node_in_group(&"partie")
	if partie == null:
		return
	var doublure: Variant = doublures.get(id)
	if not is_instance_valid(doublure):
		doublure = JoueurDistant.creer(partie, id, lieu)
		doublures[id] = doublure
	(doublure as JoueurDistant).placer(lieu, angle)


func _serveur_envoyer_ennemis() -> void:
	# shortcut: le serveur n'a personne pour fermer un écran de choix (coffre, bonus de boss) :
	# on retire la pause aussitôt. À remplacer quand les choix seront gérés par joueur.
	if get_tree().paused:
		get_tree().paused = false
	var endroit := _lieu()
	if not endroit.begins_with("partie"):
		return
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
		var part := vie.actuels / vie.maximum if vie != null and vie.maximum > 0.0 else 1.0
		var v := ennemi.velocity
		liste.append([ennemi.get_meta(&"id_reseau"), ennemi.scene_file_path, ennemi.global_position,
			ennemi.rotation.y, Vector2(v.x, v.z).length(), part])
	_etat_ennemis.rpc(endroit, liste)


# Téléphone : un coup du joueur sur un pantin, envoyé au serveur (ses éléments par chemin de fichier).
func envoyer_coup(id_ennemi: int, coup: Coup) -> void:
	if not est_connecte():
		return
	var elements := PackedStringArray()
	var cumuls := PackedInt32Array()
	for element in coup.elements:
		elements.append(element.resource_path)
		cumuls.append(int(coup.cumuls_bonus.get(element, 0)))
	_serveur_coup.rpc_id(1, id_ennemi, coup.degats, coup.recul, coup.direction, elements, cumuls,
		coup.interrompt)


@rpc("any_peer", "call_remote", "reliable")
func _serveur_coup(id_ennemi: int, degats: float, recul: float, direction: Vector3,
		elements: PackedStringArray, cumuls: PackedInt32Array, interrompt: bool) -> void:
	if not est_serveur():
		return
	var ennemi: Variant = ennemis_par_id.get(id_ennemi)
	if not is_instance_valid(ennemi):
		ennemis_par_id.erase(id_ennemi)
		return
	var vrai := ennemi as Ennemi
	var coup := Coup.new()
	var doublure: Variant = doublures.get(multiplayer.get_remote_sender_id())
	coup.source = doublure as Node3D if is_instance_valid(doublure) else null
	coup.degats = degats
	coup.recul = recul
	coup.direction = direction
	# Comme un coup du joueur : il interrompt l'ennemi qui prépare ou porte son attaque.
	var attaque_en_cours := vrai.etat == Ennemi.Etat.PREPARATION or vrai.etat == Ennemi.Etat.ACTIVE
	coup.interrompt = interrompt or attaque_en_cours
	for i in elements.size():
		var element := load(elements[i]) as Element
		if element != null:
			coup.elements.append(element)
			if cumuls[i] > 0:
				coup.cumuls_bonus[element] = cumuls[i]
	vrai.recevoir_coup(coup)


# Appelé par la partie du serveur quand sa salle est finie : les téléphones finissent la leur.
func serveur_salle_terminee() -> void:
	if est_serveur():
		_salle_terminee.rpc(_lieu())


# --- Téléphone : pantins des ennemis du serveur ---------------------------------------

@rpc("authority", "call_remote", "unreliable_ordered")
func _etat_ennemis(endroit: String, liste: Array) -> void:
	var partie := get_tree().get_first_node_in_group(&"partie")
	if endroit != _lieu() or partie == null:
		return
	var salle := partie.get("salle_actuelle") as Node
	if salle == null:
		return
	var vus := {}
	for donnees: Array in liste:
		var id := int(donnees[0])
		vus[id] = true
		var pantin: Variant = pantins.get(id)
		if not is_instance_valid(pantin):
			pantin = EnnemiDistant.creer(salle, id, str(donnees[1]), donnees[2] as Vector3)
			pantins[id] = pantin
		(pantin as EnnemiDistant).recevoir(donnees[2], float(donnees[3]), float(donnees[4]), float(donnees[5]))
	# Ceux que le serveur n'envoie plus sont vaincus.
	for id: int in pantins.keys():
		if not vus.has(id):
			if is_instance_valid(pantins[id]):
				(pantins[id] as Node).queue_free()
			pantins.erase(id)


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
		return "partie:%s:%s" % [scene.get("index_monde"), scene.get("numero_salle")]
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


func _quand_serveur_perdu() -> void:
	_effacer_coequipiers()
	_changer_etat("Déconnecté du serveur")


func _effacer_coequipiers() -> void:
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
