# reseau_allies.gd
# Coop en ligne, 3e étage de « Reseau » (voir reseau_base.gd) : ce qu'un joueur montre aux AUTRES et
# partage avec eux : gestes, tirs, effets, auras, Buddy, orbes d'eau, sorts pour les alliés, tirs
# ennemis dissipés.
class_name ReseauAllies
extends ReseauEnnemis

# Serveur : qui joue avec le Parieur, par lieu (id du joueur, 0 = personne), et combien de ses
# mini-boss sont encore debout.
var parieur_pris: Dictionary = {}
var parieur_restants: int = 0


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
		fiche.resource_path if fiche != null else "", buddy.etat == Buddy.Etat.KO, buddy._taille(),
		action)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _etat_buddy(endroit: String, lieu: Vector3, angle: float, vitesse: float, fiche: String,
		ko: bool,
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
	c.recevoir(lieu, angle, vitesse,
			"Buddy (%s)" % (proprietaire.nom if proprietaire != null else "?"))
	c.habiller(fiche, "")
	c.visible = not ko
	c.scale = Vector3.ONE * taille
	if c.anime != null and action != c.get_meta(&"action", "") and not action.is_empty():
		c.anime.jouer_action(action, 0.5, true)
	c.set_meta(&"action", action)


# --- Orbes d'eau partagées ------------------------------------------------------------------


# Nos orbes : [numéro, scène, position, ramassable par les autres ?]. Ramassable : armée, ni en vol
# vers notre nuage de Kirin, ni capturée par notre Typhon (ceux-là restent à nous).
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


# Une orbe a été ramassée : celui qui l'a prise est soigné (avec ses bonus) ; son créateur la
# retire.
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
func partager_dissipation(origine: Vector3, direction: Vector3, attaque: Attaque,
		echelle: float) -> void:
	if est_connecte():
		_serveur_dissiper.rpc_id(1, origine, direction,
			Vector4(attaque.portee, attaque.angle, attaque.largeur_rectangle,
					echelle), attaque.couleur_affichee())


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


# Un coéquipier a lancé un sort « aux alliés » : notre héros et notre Buddy reçoivent son statut et
# son soin.
@rpc("any_peer", "call_remote", "reliable")
func _sort_allie(endroit: String, chemin: String) -> void:
	var joueur := _joueur()
	var sort := load(chemin) as Sort
	if multiplayer.is_server() or endroit != _lieu() or joueur == null or joueur.est_mort \
			or sort == null:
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
		_effet_allie.rpc(_lieu(), effet.scene_file_path, effet.global_position, effet.taille,
				effet.teinte)


@rpc("any_peer", "call_remote", "unreliable")
func _effet_allie(endroit: String, chemin: String, lieu: Vector3, taille: float,
		teinte: Color) -> void:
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


# --- Le Parieur (étape 324) : un pari pour toute l'équipe ------------------------------------


# Téléphone : réserver le Parieur (oui) ou le rendre (non). Le serveur répond à tous.
func reserver_parieur(oui: bool) -> void:
	if est_connecte():
		_serveur_reserver_parieur.rpc_id(1, _lieu(), oui)


# Téléphone : le résultat de notre pari, pour les autres (et pour le serveur s'il y a combat).
func partager_parieur(sorte: StringName, nombre: int, annonce: String, fin: String) -> void:
	if est_connecte():
		_parieur_resultat.rpc(_lieu(), sorte, nombre, annonce, fin)


@rpc("any_peer", "call_remote", "reliable")
func _serveur_reserver_parieur(endroit: String, oui: bool) -> void:
	if not est_serveur():
		return
	var id := multiplayer.get_remote_sender_id()
	var actuel := int(parieur_pris.get(endroit, 0))
	if oui and actuel == 0:
		parieur_pris[endroit] = id
	elif not oui and actuel == id:
		parieur_pris[endroit] = 0
	var qui := int(parieur_pris.get(endroit, 0))
	_parieur_reserve.rpc(endroit, qui, str(noms.get(qui, "")))


# Serveur : un joueur part : s'il jouait avec le Parieur, il est libéré.
func _serveur_liberer_parieur_de(id: int) -> void:
	for endroit: String in parieur_pris.keys():
		if int(parieur_pris[endroit]) == id:
			parieur_pris[endroit] = 0
			_parieur_reserve.rpc(endroit, 0, "")


@rpc("authority", "call_remote", "reliable")
func _parieur_reserve(endroit: String, qui: int, nom_joueur: String) -> void:
	var parieur := _parieur_ici(endroit)
	if parieur != null:
		parieur.quand_reserve(qui == multiplayer.get_unique_id(), qui != 0, nom_joueur)


@rpc("any_peer", "call_remote", "reliable")
func _parieur_resultat(endroit: String, sorte: StringName, nombre: int, annonce: String,
		fin: String) -> void:
	var parieur := _parieur_ici(endroit)
	if parieur == null:
		return
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server():
		if sorte == &"combat":
			_serveur_combat_parieur(parieur, nombre, id)
		return
	var coequipier := _coequipier(id)
	var qui := coequipier.nom if coequipier != null else "un coéquipier"
	parieur.appliquer_resultat(sorte, nombre, "Pari de %s : %s" % [qui, annonce], fin)


# Serveur : les mini-boss surgissent loin de celui qui a perdu le pari ; vaincus, on le dit à tous.
func _serveur_combat_parieur(parieur: Parieur, nombre: int, id: int) -> void:
	var doublure := doublures.get(id) as Node3D
	var depart := doublure.global_position if doublure != null else parieur.global_position
	var endroit := _lieu()
	var surgis := parieur.faire_surgir(nombre, depart)
	parieur_restants = surgis.size()
	for ennemi in surgis:
		ennemi.points_de_vie.mort.connect(_serveur_parieur_adversaire_tombe.bind(endroit))
	if surgis.is_empty():
		_serveur_parieur_adversaire_tombe(endroit)


func _serveur_parieur_adversaire_tombe(endroit: String) -> void:
	parieur_restants -= 1
	if parieur_restants > 0:
		return
	parieur_pris[endroit] = 0
	_parieur_combat_fini.rpc(endroit)


@rpc("authority", "call_remote", "reliable")
func _parieur_combat_fini(endroit: String) -> void:
	var parieur := _parieur_ici(endroit)
	if parieur != null:
		parieur.combat_fini()


func _parieur_ici(endroit: String) -> Parieur:
	if endroit != _lieu():
		return null
	return get_tree().get_first_node_in_group(&"parieurs") as Parieur
