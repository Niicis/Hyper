# reseau.gd
# Autoload « Reseau » : la coop en ligne (étape 226, premier essai).
# Le PC B fait tourner le jeu sans écran comme SERVEUR (« -- --serveur ») ; chaque téléphone s'y
# connecte comme CLIENT avec l'adresse https du relais (Cloudflare Tunnel), en WebSocket.
# Pour l'instant : chacun envoie la position de son héros dans le hub, et voit celui des autres
# (`Coequipier`). Les messages passent par le serveur, qui les renvoie aux autres (server_relay).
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
	multiplayer.peer_connected.connect(func(id: int) -> void: print("SERVEUR joueur arrivé : ", id))
	multiplayer.peer_disconnected.connect(func(id: int) -> void: print("SERVEUR joueur parti : ", id))
	print("SERVEUR prêt sur le port ", PORT)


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
	_changer_etat("Pas connecté")


func est_connecte() -> bool:
	var pair := multiplayer.multiplayer_peer
	return pair is WebSocketMultiplayerPeer and not multiplayer.is_server() \
		and pair.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _process(delta: float) -> void:
	if not est_connecte():
		return
	temps_envoi += delta
	if temps_envoi < INTERVALLE_ENVOI:
		return
	temps_envoi = 0.0
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Node3D
	if joueur == null or not _dans_le_hub():
		return
	var vitesse := 0.0
	if joueur is CharacterBody3D:
		var v := (joueur as CharacterBody3D).velocity
		vitesse = Vector2(v.x, v.z).length()
	_recevoir_position.rpc(joueur.global_position, joueur.rotation.y, vitesse, pseudo)


# Reçu des autres joueurs (renvoyé par le serveur). « unreliable_ordered » : rapide, et une
# position perdue n'est pas grave, la suivante arrive aussitôt.
@rpc("any_peer", "call_remote", "unreliable_ordered")
func _recevoir_position(lieu: Vector3, angle: float, vitesse: float, nom: String) -> void:
	if multiplayer.is_server() or not _dans_le_hub():
		return
	var id := multiplayer.get_remote_sender_id()
	var coequipier := _coequipier(id)
	if coequipier == null:
		coequipier = Coequipier.creer(get_tree().current_scene, lieu)
		coequipiers[id] = coequipier
	coequipier.recevoir(lieu, angle, vitesse, nom if not nom.is_empty() else "Joueur %d" % (id % 1000))


func _dans_le_hub() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path == Jeu.SCENE_HUB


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
