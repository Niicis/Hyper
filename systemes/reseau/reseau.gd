# reseau.gd
# Autoload « Reseau » : la coop en ligne (étape 302, premier essai).
# Le PC B fait tourner le jeu sans écran comme SERVEUR (« -- --serveur ») ; chaque téléphone s'y
# connecte comme CLIENT avec l'adresse https du relais (Cloudflare Tunnel), en WebSocket.
# Chacun envoie la position de son héros et voit celui des autres qui sont au même endroit (hub, ou
# même salle de la partie) : `Coequipier`. Les messages passent par le serveur, qui les renvoie
# aux autres (server_relay). L'HÔTE = le premier connecté : lui seul lance la partie et choisit les
# portes ; tout le monde le suit, avec la même graine de hasard (mêmes salles pour tous).
# Étape 304 : en partie, seul le SERVEUR fait apparaître et calcule les ennemis ; il les vise sur
# des doublures des joueurs (`JoueurDistant`) et envoie leur état 15 fois par seconde aux
# téléphones, qui montrent des MIROIRS (étape 308 : de vrais `Ennemi` avec `miroir` = vrai, qui ne
# pensent pas ; leurs dégâts, statuts, étourdissements et reculs partent au serveur ; ainsi tous les
# bonus du joueur marchent dessus comme en solo). La fin de la salle vient aussi du serveur.
# Étape 306 (partie complète) : les coups reçus par une doublure sont renvoyés au téléphone ; un
# joueur à 0 PV tombe À TERRE, un allié reste 3 s à côté pour le relever (30 % de vie) ; toute
# l'équipe à terre = partie perdue. Chaque ennemi vaincu donne son expérience et son or à TOUS.
# Les tirs ennemis (`ProjectileDistant`) sont montrés.
# Étape 307 : un joueur en pause (menu ou choix de carte) met les ennemis du serveur en pause ; les
# effets posés par les ennemis (onde de choc, zones de M, éclairs) sont recréés sur chaque
# téléphone, qui calcule leurs coups sur son héros (sur le serveur, l'onde ne touche personne) ; M
# le Maudit. Étape 310 : vérification de version à la connexion (`auth_callback` de
# SceneMultiplayer, avant tout RPC : deux versions différentes ne se comprendraient pas) ; un joueur
# en pause fige TOUT le monde (« En pause : ... ») ; les autres joueurs montrent leur modèle, leur
# arme, leurs attaques, roulades et sorts (`_action`, `_apparence`).
# Étape 322 : le Buddy de chaque joueur se voit chez les autres (`_etat_buddy` → `Coequipier` en
# mode Buddy) et a sa doublure sur le serveur (groupe « allies ») : les ennemis le visent, ses coups
# reçus vont au vrai. Étape 312 : les sorts des alliés se voient (leurs projectiles `_tirs_allies`,
# leurs effets ponctuels `_effet_allie`) ; le lieu envoyé contient le PLAN de la salle : un
# téléphone qui n'a pas la même salle que le serveur est repéré (message à l'écran,
# ligne « DÉSYNCHRO » dans le journal du serveur).
extends ReseauAllies


func _ready() -> void:
	# On rejoint depuis le menu Pause : le jeu est alors en pause, mais le réseau doit continuer.
	process_mode = Node.PROCESS_MODE_ALWAYS
	reflets = RefletsReseau.new()
	reflets.name = "Reflets"
	add_child(reflets)
	_charger()
	# Étape 248 : le bilan de chacun pour la cérémonie des meilleurs (et le Fouet aux coéquipiers).
	bilan.name = BilanCoop.NOM
	add_child(bilan)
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


# Notre version : « numéro de la dernière mise à jour | messages ». Le numéro (panneau du hub)
# change à chaque modification du jeu : un serveur pas à jour ferait une autre partie que les
# téléphones. Les messages : la liste des @rpc de ce script et VERSION_COOP.
func _version() -> PackedByteArray:
	var config: Dictionary = (get_script() as Script).get_rpc_config()
	return ("%d|%s-%d" % [_numero_mise_a_jour(), VERSION_COOP,
			str(config.keys()).hash()]).to_utf8_buffer()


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
			_changer_etat(("Ton jeu n'est pas à jour (n°%d, le serveur a le n°%d) : "
					+ "ferme et rouvre la page du jeu.") \
				% [_numero_mise_a_jour(), numero_serveur])
		elif numero_serveur > 0 and numero_serveur < _numero_mise_a_jour():
			_changer_etat(("Le serveur n'est pas encore à jour (n°%d, toi n°%d) : il se met à jour, "
					+ "réessaie dans quelques minutes.") \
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
	_serveur_liberer_parieur_de(id)
	_serveur_annoncer_hote()


# L'hôte est le joueur arrivé le premier (s'il part, c'est le suivant).
func _serveur_annoncer_hote() -> void:
	hote = arrivees[0] if not arrivees.is_empty() else 0
	_definir_hote.rpc(hote)


@rpc("authority", "call_remote", "reliable")
func _definir_hote(id: int) -> void:
	hote = id
	_changer_etat("Connecté ! " + ("Tu es l'hôte." if est_hote() else "L'hôte lance la partie."))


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
		print("SERVEUR DÉSYNCHRO joueur %d (%s) : il a %s, le serveur a %s" % [id, noms.get(id, ""),
				endroit, _lieu()])
	_salle_differente.rpc_id(id)


@rpc("authority", "call_remote", "unreliable_ordered")
func _salle_differente() -> void:
	if Time.get_ticks_msec() / 1000.0 - avertissement_desynchro > 10.0:
		avertissement_desynchro = Time.get_ticks_msec() / 1000.0
		_annoncer("Salle différente du serveur : préviens Nicolas (bug de coop)")


# A-t-on encore quelque chose à faire avant de partir : un menu ouvert (choix, boutique, dialogue)
# ou, salle finie, un de nos coffres pas encore ouvert ? (À terre : on n'attend pas après nous.)
func _suis_occupe(mort: bool) -> bool:
	if mort:
		return false
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if hud != null and hud.ecran_niveau.visible:
		return true
	for sorte in ["BoiteDialogue", "ListeMidas"]:
		for boite in get_tree().root.find_children("*", sorte, true, false):
			if (boite as CanvasLayer).visible:
				return true
	var partie := get_tree().get_first_node_in_group(&"partie")
	var salle := partie.get("salle_actuelle") as Salle if partie != null else null
	if salle == null or not salle.est_terminee:
		return false
	for coffre in get_tree().get_nodes_in_group(&"coffres"):
		if salle.is_ancestor_of(coffre) and coffre.get("ouvert") == false:
			return true
	return false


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


# --- Téléphone : coups reçus, à terre, relevé, récompenses ------------------------------


# De l'expérience gagnée par un seul joueur (lot « niveaux » de la loterie) : les autres la
# reçoivent aussi, pour que les niveaux restent communs.
func partager_experience(montant: float) -> void:
	if est_connecte():
		_experience_partagee.rpc(montant)


@rpc("any_peer", "call_remote", "reliable")
func _experience_partagee(montant: float) -> void:
	var joueur := _joueur()
	if not multiplayer.is_server() and joueur != null:
		joueur.experience.gagner(montant)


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
			bilan.noter_releve()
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
# Les miroirs redeviennent de vrais ennemis (avec leur vie et leurs statuts) ; la salle se termine
# quand ils sont vaincus (ou lance ses vagues si elle n'en avait encore aucun) ; M le Maudit garde
# son butin ; à terre, plus personne ne peut nous relever : c'est la fin de la partie.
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
	var ecran_ouvert := hud != null and (hud.ecran_niveau.visible or hud.ecran_pause.visible
			or hud.ecran_fin.visible)
	for boite in get_tree().root.find_children("*", "BoiteDialogue", true, false):
		ecran_ouvert = ecran_ouvert or (boite as CanvasLayer).visible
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
