# reseau_ennemis.gd
# Coop en ligne, 2e étage de « Reseau » (voir reseau_base.gd) : les ENNEMIS. Sur le serveur :
# doublures des joueurs, vrais ennemis et leur état envoyé 15 fois par seconde, effets posés par les
# ennemis. Sur les téléphones : miroirs des ennemis, et ce que le joueur leur fait (dégâts, statuts,
# reculs...).
class_name ReseauEnnemis
extends ReseauBase


# --- Serveur : doublures des joueurs et état des ennemis --------------------------------


func _serveur_placer_doublure(id: int, lieu: Vector3, angle: float, touchable: bool,
		a_terre: bool) -> void:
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
	_ennemi_vaincu.rpc(_lieu(), id, tueur, ennemi.experience_donnee, ennemi.or_donne,
			ennemi.essence_donnee)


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
		d["reglages"] = Vector4(frappe.rayon, frappe.delai, frappe.attente,
				1.0 if frappe.secousse else 0.0)
		d["couleur"] = frappe.couleur
		# Étape 251 : la classe exacte (dalle, stalactite...) et ses réglages en plus.
		d["classe"] = (frappe.get_script() as Script).resource_path
		d["en_plus"] = frappe.reglages_coop()
		if noeud is MeteoreVolcan:
			d["rocher"] = Vector2((noeud as MeteoreVolcan).duree_rocher,
					(noeud as MeteoreVolcan).rayon_rocher)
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
		# L'état propre à un boss (étape 252 : les cierges de la Dame), résumé en un nombre.
		var special: int = int(ennemi.call("etat_special")) if ennemi.has_method("etat_special") else 0
		liste.append([ennemi.get_meta(&"id_reseau"), ennemi.scene_file_path, ennemi.global_position,
			ennemi.rotation.y, ennemi.velocity, vie.actuels, vie.maximum, int(ennemi.etat), chemin_attaque,
			statuts_vrai, bouclier, Elite.est_elite(ennemi), special])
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


func envoyer_statut(ennemi: Ennemi, statut: Statut, element: Element, cumuls: int,
		duree_en_plus: float,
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


# Appelé par un vrai ennemi du serveur qui vient de heurter un mur : vrai si un téléphone s'en
# charge.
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
		if ennemi == null or ennemi.temps_apparition > 0.0 or _au_dessus_du_sol(ennemi.global_position,
				boites):
			hors_du_sol.erase(ennemi)
			continue
		hors_du_sol[ennemi] = float(hors_du_sol.get(ennemi, 0.0)) + 1.0
		if float(hors_du_sol[ennemi]) < 2.0:
			continue
		hors_du_sol.erase(ennemi)
		var point := _point_le_plus_proche(salle, ennemi.global_position)
		print("SERVEUR HORS DU SOL %s %s : %s en %s (état %d, recul %s) -> ramené en %s" % [_lieu(),
			ennemi.scene_file_path.get_file(), ennemi.name,
			ennemi.global_position.snapped(Vector3.ONE * 0.1),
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
			# (Étape 248 : un ennemi d'élite est montré en élite : plus grand, doré.)
			var elite: bool = donnees.size() > 11 and donnees[11] == true
			miroir = _creer_miroir(salle, id, str(donnees[1]), donnees[2] as Vector3, elite)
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
func _creer_miroir(
	salle: Node, id: int, chemin_scene: String, lieu: Vector3, elite: bool = false
) -> Ennemi:
	var scene := load(chemin_scene) as PackedScene
	if scene == null:
		return null
	var miroir := scene.instantiate() as Ennemi
	if miroir == null:
		return null
	miroir.miroir = true
	if elite:
		miroir.set_meta(Elite.META, true)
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
	Statuts.synchroniser(miroir.statuts, d[9] as Array)
	if "bouclier_actif" in miroir and miroir.get("bouclier_actif") != d[10]:
		miroir.set("bouclier_actif", d[10])
		var visuel := miroir.get("bouclier_visuel") as Node3D
		if visuel != null:
			visuel.visible = bool(d[10])
	if d.size() > 12 and miroir.has_method("recevoir_etat_special"):
		miroir.call("recevoir_etat_special", int(d[12]))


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
		var chemin_statut := str(d["statut"])
		zone.statut_ralenti = load(chemin_statut) as Statut if not chemin_statut.is_empty() else null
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
		var frappe := _nouvelle_frappe(sorte, str(d.get("classe", "")))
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
		frappe.appliquer_reglages_coop(d.get("en_plus", {}) as Dictionary)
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


# La copie d'une frappe au sol : de la même classe que celle du serveur (étape 251 : dalles de
# l'Écho, stalactites...), sinon une frappe simple.
func _nouvelle_frappe(sorte: String, classe: String) -> FrappeAuSol:
	var script := load(classe) as Script if classe.begins_with("res://") else null
	if script != null:
		var copie := script.new() as FrappeAuSol
		if copie != null:
			return copie
	if sorte == "meteore":
		return MeteoreVolcan.new()
	if sorte == "geyser":
		return GeyserFeu.new()
	return FrappeAuSol.new()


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


@rpc("authority", "call_remote", "reliable")
func _salle_terminee(endroit: String) -> void:
	var partie := get_tree().get_first_node_in_group(&"partie")
	if endroit != _lieu() or partie == null:
		return
	var salle := partie.get("salle_actuelle") as Salle
	if salle != null:
		salle.terminer_a_distance()


@rpc("authority", "call_remote", "reliable")
func _perdre_la_partie() -> void:
	partie_perdue = true
	var hud := get_tree().get_first_node_in_group(&"hud")
	if hud != null and get_tree().get_first_node_in_group(&"partie") != null:
		hud.call("_quand_joueur_meurt")


@rpc("authority", "call_remote", "reliable")
func _ennemi_vaincu(endroit: String, id: int, tueur: int, experience: float, montant_or: int,
		essence: int) -> void:
	var joueur := _joueur()
	if joueur == null or endroit != _lieu():
		return
	if tueur == multiplayer.get_unique_id():
		bilan.noter_vaincu()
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


@rpc("authority", "call_remote", "reliable")
func _etre_blesse_par_statut(montant: float, chemin_statut: String) -> void:
	var joueur := _joueur()
	var statut := load(chemin_statut) as Statut
	if joueur != null and statut != null:
		joueur.subir_degats_statut(montant, statut, null)


@rpc("authority", "call_remote", "reliable")
func _etre_blesse(degats: float, recul: float, direction: Vector3,
		elements: PackedStringArray) -> void:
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


@rpc("authority", "call_remote", "unreliable_ordered")
func _attente_portails(occupes: PackedStringArray) -> void:
	attendus = occupes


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
