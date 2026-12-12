# statuts.gd
# Un composant à ajouter à un personnage pour qu'il puisse porter des statuts
# (brûlure, charges de foudre, étourdi...). Il :
# - compte les durées et les cumuls ;
# - inflige les dégâts dans le temps ;
# - dit au personnage s'il est immobilisé ou ralenti ;
# - affiche le nom de chaque statut au-dessus de sa tête.
class_name Statuts
extends Node3D

# Un statut vient d'être posé (ou renouvelé) sur ce personnage. Écouté par le Typhon
# mystique (chaque nouveau Vent arrière du joueur le prolonge).
signal statut_applique(statut: Statut)

# Les dégâts dans le temps tombent toutes les secondes.
const INTERVALLE_DEGATS: float = 1.0
# Écart vertical entre deux textes de statut.
const ECART_TEXTES: float = 0.35


# Une « classe interne » : un petit paquet de variables qui décrit
# UN statut actif sur ce personnage (lequel, depuis quand, combien de cumuls...).
class StatutActif:
	var statut: Statut
	var source: Node3D
	# L'élément à l'origine du statut (pour les statistiques), ou null.
	var element: Element
	var temps_restant: float = 0.0
	var cumuls: int = 0
	var temps_avant_degats: float = 0.0
	# Temps avant de perdre un cumul (statuts qui s'usent, voir Statut.perte_cumul_intervalle).
	var temps_avant_perte: float = 0.0
	var etiquette: Label3D
	# L'effet posé sur le porteur pendant le statut (voir Statut.scene_pendant), ou null.
	var effet: Node
	# Coop : sur le serveur, la force des dégâts du joueur qui l'a posé (ses bonus) ; sur un
	# téléphone, quand il a été posé ici (pour ne pas l'effacer avant que le serveur le connaisse).
	var facteur_source: float = 1.0
	var pose_le: int = 0


## Multiplie le nombre de cumuls nécessaires pour déclencher un autre statut
## (ex. 4 : il faut 20 charges de foudre au lieu de 5 pour être étourdi).
## Sans effet sur les cumuls qui ne déclenchent rien (la brûlure reste à 10 au plus).
@export var multiplicateur_cumuls: int = 1
## Hauteur du premier texte au-dessus du personnage.
@export var hauteur_textes: float = 2.3
## Écrire le nom des statuts au-dessus de la tête ? Faux pour le héros : ses bonus et malus sont
## des carrés de couleur en haut à gauche de l'écran (StatutsHeros, étape 249).
@export var textes_au_dessus: bool = true

# Les statuts actifs, rangés par tag : { tag -> StatutActif }.
var actifs: Dictionary = {}
# Les statuts auxquels cet ENNEMI résiste encore (voir Statut.resistance_apres) :
# { tag -> secondes restantes }. Ex. 10 s sans pouvoir être étourdi de nouveau.
var resistances: Dictionary = {}


# Pose (ou renouvelle) un statut. « source » : qui l'a posé (pour l'expérience).
# « element » : l'élément qui l'a posé, s'il y en a un (pour les statistiques).
# « nombre_cumuls » et « duree_en_plus » : renforts apportés par les objets du joueur.
func appliquer(
	statut: Statut, source: Node3D, element: Element = null,
	nombre_cumuls: int = 1, duree_en_plus: float = 0.0
) -> void:
	if statut == null:
		return
	# Un ennemi étourdi il y a peu « résiste » : pas de nouvel étourdissement
	# (voir Statut.resistance_apres).
	if _resiste(statut):
		ChiffreDegats.afficher_texte(get_parent() as Node3D, "Résiste", statut.couleur)
		return
	# Un malus posé par le joueur sur un ennemi : ses objets peuvent réagir (ex. la Sangsue).
	var porteur := get_parent()
	if is_instance_valid(source) and source is Joueur and porteur is Ennemi:
		(source as Joueur).notifier_statut_pose(porteur as Ennemi, statut)
	var actif := actifs.get(statut.tag) as StatutActif
	if actif == null:
		actif = StatutActif.new()
		actif.statut = statut
		actif.temps_avant_degats = INTERVALLE_DEGATS
		if _a_une_etiquette(statut):
			actif.etiquette = _creer_etiquette(statut.couleur)
		actifs[statut.tag] = actif
		# Un effet qui accompagne le statut (ex. l'Aspiration) : posé sur le porteur.
		if statut.scene_pendant != null:
			actif.effet = statut.scene_pendant.instantiate()
			porteur.add_child(actif.effet)
	actif.source = source
	actif.element = element
	actif.pose_le = Time.get_ticks_msec()
	actif.temps_restant = (statut.duree + duree_en_plus) * _facteur_duree(source, statut)
	# Un statut qui s'use (la Fureur) : chaque cumul gagné relance le compte à rebours. Il faut
	# donc attendre « perte_cumul_intervalle » secondes (3 s) après le dernier gain pour perdre
	# un cumul, puis encore 3 s pour le suivant... (jamais plus d'1 cumul perdu toutes les 3 s).
	actif.temps_avant_perte = statut.perte_cumul_intervalle
	var maximum := _cumuls_max_pour(statut, source)
	var cumuls_avant := actif.cumuls
	actif.cumuls = mini(actif.cumuls + maxi(nombre_cumuls, 1), maximum)
	# Un ennemi qu'on étourdit : il résistera aux étourdissements pendant 10 s après celui-ci.
	if statut.resistance_apres > 0.0 and porteur is Ennemi:
		resistances[statut.tag] = actif.temps_restant + statut.resistance_apres
	# Le maximum vient d'être atteint (ex. 10 brûlures, 5 charges de foudre) : les objets du
	# joueur peuvent réagir (ex. la Combustion, la Réaction en chaîne).
	var vient_d_atteindre := actif.cumuls >= maximum and cumuls_avant < maximum and maximum > 1
	if vient_d_atteindre and is_instance_valid(source) and source is Joueur and porteur is Ennemi:
		Objet.notifier_cumuls_max(source as Joueur, porteur as Ennemi, statut)
	# Maximum de cumuls atteint : les cumuls disparaissent et déclenchent un autre statut.
	if statut.statut_au_max != null and actif.cumuls >= maximum:
		_retirer(statut.tag)
		if source is Joueur and not _resiste(statut.statut_au_max):
			Statistiques.noter_declenchement(element)
		appliquer(statut.statut_au_max, source, element)
	# Ou bien le statut « éclate » (mouillé : des gouttes partent vers les ennemis proches).
	elif statut.scene_eclatement != null and actif.cumuls >= maximum:
		_eclater(actif)
		_retirer(statut.tag)
	_mettre_a_jour_textes()
	statut_applique.emit(statut)
	# Coop : tout statut posé sur un ennemi miroir est aussi posé sur le vrai, au serveur (avec la
	# durée et la force des dégâts calculées ici, bonus du joueur compris) : les statuts des
	# ennemis sont COMMUNS à tous les joueurs (le serveur les additionne et les renvoie à tous).
	if porteur is Ennemi and (porteur as Ennemi).miroir:
		var facteur := 1.0
		if is_instance_valid(source) and source is Joueur:
			facteur = (source as Joueur).facteur_degats_indirects \
				* float((source as Joueur).multiplicateurs_statuts.get(statut.tag, 1.0))
		var duree_totale := (statut.duree + duree_en_plus) * _facteur_duree(source, statut)
		Reseau.envoyer_statut(porteur as Ennemi, statut, element, nombre_cumuls,
			duree_totale - statut.duree, facteur)


# Les malus posés par le joueur sur un ennemi peuvent durer plus longtemps :
# - les étourdissements (statuts qui immobilisent) : objet Marteau sonnant, × 2 ;
# - les autres malus : objet Sablier ensorcelé, × 2 (depuis l'étape 174, il n'allonge plus
#   les étourdissements).
# Les autres statuts gardent leur durée normale.
func _facteur_duree(source: Node3D, statut: Statut) -> float:
	if not (is_instance_valid(source) and source is Joueur and get_parent() is Ennemi):
		return 1.0
	var joueur := source as Joueur
	if statut.immobilise:
		return joueur.facteur_duree_etourdissements
	return joueur.facteur_duree_statuts


# Le maximum de cumuls de ce statut, posé par cette source : un objet du joueur peut
# l'augmenter (ex. la Chandelle infernale : brûlure +5).
# « source » n'est pas typée : celui qui a posé le statut a pu disparaître depuis (ennemi effacé
# au changement de salle), et un objet effacé passé à un paramètre typé fait planter le script.
func _cumuls_max_pour(statut: Statut, source: Variant) -> int:
	var maximum := cumuls_max_de(statut)
	if is_instance_valid(source) and source is Joueur and get_parent() is Ennemi:
		var en_plus := (source as Joueur).cumuls_max_en_plus
		maximum += int(en_plus.get(statut.tag, 0))
	return maximum


# Le nombre de cumuls maximum de ce statut SUR CE personnage (qui peut être plus résistant).
func cumuls_max_de(statut: Statut) -> int:
	if statut.cumuls_max <= 1:
		return 1
	if statut.cumuls_max_joueur > 0 and get_parent() is Joueur:
		return mini(statut.cumuls_max, statut.cumuls_max_joueur)
	if statut.statut_au_max == null:
		return statut.cumuls_max
	return statut.cumuls_max * maxi(multiplicateur_cumuls, 1)


# Le nombre de cumuls de ce statut en ce moment (0 s'il n'est pas actif).
func cumuls_de(statut: Statut) -> int:
	if statut == null:
		return 0
	var actif := actifs.get(statut.tag) as StatutActif
	return actif.cumuls if actif != null else 0


# Les coups reçus par le porteur sont multipliés par ce nombre (ex. Fragilisé : × 1,2).
func facteur_degats_recus() -> float:
	var facteur := 1.0
	for valeur in actifs.values():
		facteur *= 1.0 + (valeur as StatutActif).statut.degats_recus_en_plus
	return facteur


# La part de sa vitesse de déplacement que le porteur gagne en dégâts (ex. la Surcharge : 0,1).
func degats_selon_vitesse() -> float:
	var total := 0.0
	for valeur in actifs.values():
		total += (valeur as StatutActif).statut.degats_selon_vitesse
	return total


# Les éléments que les statuts actifs ajoutent aux coups du porteur (ex. la Surcharge :
# la foudre) : { Element -> cumuls }.
func elements_des_coups() -> Dictionary:
	var elements := {}
	for valeur in actifs.values():
		var actif := valeur as StatutActif
		var element := actif.statut.element_des_coups
		if element != null:
			elements[element] = elements.get(element, 0) + actif.statut.cumuls_element_des_coups
	return elements


# Un statut empêche-t-il les soins ? (« Anti-soin »)
func bloque_les_soins() -> bool:
	for valeur in actifs.values():
		var actif := valeur as StatutActif
		if actif.statut.bloque_soins:
			return true
	return false


func a_le_statut(tag: StringName) -> bool:
	return actifs.has(tag)


func est_immobilise() -> bool:
	for valeur in actifs.values():
		var actif := valeur as StatutActif
		if actif.statut.immobilise:
			return true
	return false


# Qui a posé le statut qui immobilise ce personnage (null s'il n'est pas immobilisé).
func _source_immobilisation() -> Node3D:
	for valeur in actifs.values():
		var actif := valeur as StatutActif
		if actif.statut.immobilise and is_instance_valid(actif.source):
			return actif.source
	return null


# Le produit d'un facteur de tous les statuts (1 = normal), en comptant les cumuls si le statut
# le demande. « propriete » : le nom du facteur dans Statut (ex. &"facteur_vitesse_roulade").
func produit(propriete: StringName) -> float:
	var facteur := 1.0
	for valeur in actifs.values():
		var actif := valeur as StatutActif
		facteur *= _selon_cumuls(float(actif.statut.get(propriete)), actif)
	return facteur


# Multiplicateur de vitesse d'attaque : le produit de tous les statuts (1 = normale).
func facteur_vitesse_attaque() -> float:
	var facteur := 1.0
	for valeur in actifs.values():
		var actif := valeur as StatutActif
		facteur *= _selon_cumuls(actif.statut.facteur_vitesse_attaque, actif)
	return facteur


# Un facteur de vitesse, compté une fois par cumul si le statut le demande
# (« vitesse_par_cumul ») : 1,15 avec 3 cumuls donne 1 + 0,15 × 3 = 1,45.
func _selon_cumuls(facteur: float, actif: StatutActif) -> float:
	if not actif.statut.vitesse_par_cumul:
		return facteur
	return 1.0 + (facteur - 1.0) * actif.cumuls


# La couleur du statut le plus important (transparente s'il n'y en a aucun).
func couleur_dominante() -> Color:
	var couleur := Color(0, 0, 0, 0)
	for valeur in actifs.values():
		var actif := valeur as StatutActif
		if actif.statut.immobilise:
			return actif.statut.couleur
		couleur = actif.statut.couleur
	return couleur


# À la mort du porteur : les statuts qui savent éclater éclatent (avec leurs cumuls).
func eclater_tout() -> void:
	for valeur in actifs.values():
		var actif := valeur as StatutActif
		if actif.statut.scene_eclatement != null and actif.cumuls > 0:
			_eclater(actif)


# Un projectile par cumul, autour du porteur (voir lancer_eclats).
func _eclater(actif: StatutActif) -> void:
	# Coop : sur le serveur, l'éclatement est fait par le téléphone qui pose le dernier cumul.
	if get_parent() is Ennemi and Reseau.est_serveur():
		return
	if actif.source is Joueur:
		Exploits.ajouter(Exploits.cle("eclatements_", actif.element))
	lancer_eclats(actif.statut, actif.source, actif.cumuls)


# Les statuts actifs en ce moment (leur « tag », ex. &"mouille").
func tags_actifs() -> Array[StringName]:
	var tags: Array[StringName] = []
	for cle in actifs.keys():
		tags.append(StringName(cle))
	return tags


# Fait jaillir « nombre » projectiles du statut (ex. des gouttes d'eau), autour du porteur ;
# après un court délai, chacun part vers l'un des ennemis les plus proches (le 1er vers le
# plus proche, le 2e vers le suivant...). Utilisé quand un statut éclate, et par des objets
# (Fiole d'averse).
func lancer_eclats(statut: Statut, source_eclats: Node3D, nombre: int) -> void:
	var porteur := get_parent() as Node3D
	if porteur == null or statut.scene_eclatement == null or statut.attaque_eclatement == null:
		return
	var groupe := &"ennemis" if porteur is Ennemi else &"joueur"
	var cibles := _les_plus_proches(porteur, groupe)
	# Personne d'autre : les gouttes retombent sur le porteur lui-même (s'il est encore là).
	if cibles.is_empty() and porteur.is_in_group(groupe):
		cibles.append(porteur)
	var source: Node3D = source_eclats if is_instance_valid(source_eclats) else null
	for i in nombre:
		var projectile := statut.scene_eclatement.instantiate() as ProjectileChercheur
		projectile.attaque = statut.attaque_eclatement
		projectile.source = source
		projectile.groupe_cibles = groupe
		projectile.delai = statut.delai_eclatement
		projectile.ignore = porteur
		if not cibles.is_empty():
			projectile.cible = cibles[i % cibles.size()]
			if projectile.cible == porteur:
				projectile.ignore = null
		porteur.get_parent().add_child(projectile)
		# En cercle au-dessus du porteur.
		var angle := TAU * i / float(nombre)
		var autour := Vector3(cos(angle) * 0.8, 1.6, sin(angle) * 0.8)
		projectile.global_position = porteur.global_position + autour
		projectile.reset_physics_interpolation()


# Les autres membres du groupe, du plus proche au plus lointain.
func _les_plus_proches(porteur: Node3D, groupe: StringName) -> Array[Node3D]:
	var liste: Array[Node3D] = []
	for noeud in get_tree().get_nodes_in_group(groupe):
		var autre := noeud as Node3D
		if autre != null and autre != porteur:
			liste.append(autre)
	# sort_custom : trier avec notre propre règle (ici, la distance au porteur).
	liste.sort_custom(_plus_proche.bind(porteur.global_position))
	return liste


# Vrai si « a » est plus près du « centre » que « b » (règle de tri).
func _plus_proche(a: Node3D, b: Node3D, centre: Vector3) -> bool:
	return a.global_position.distance_to(centre) < b.global_position.distance_to(centre)


# Retire tous les statuts (par exemple à la mort du personnage).
func vider() -> void:
	for tag in actifs.keys():
		_retirer(tag)


# Vrai si l'ennemi résiste encore à ce statut (un étourdissement reçu il y a peu).
func _resiste(statut: Statut) -> bool:
	return (
		statut.resistance_apres > 0.0
		and float(resistances.get(statut.tag, 0.0)) > 0.0
		and get_parent() is Ennemi
	)


func _physics_process(delta: float) -> void:
	# Les résistances s'usent avec le temps.
	for tag in resistances.keys():
		resistances[tag] = float(resistances[tag]) - delta
		if float(resistances[tag]) <= 0.0:
			resistances.erase(tag)
	if actifs.is_empty():
		return
	# Statistiques : le temps passé par les ennemis à être étourdis par un élément du joueur.
	if _source_immobilisation() is Joueur:
		Statistiques.noter_etourdissement(delta)
	# Les textes ne sont réécrits que si un cumul ou un statut a changé (étape 249 : les
	# réécrire à chaque image, pour chaque ennemi, coûtait du temps).
	var change := false
	# keys() donne une copie de la liste : on peut retirer des statuts pendant la boucle.
	for tag in actifs.keys():
		var actif := actifs.get(tag) as StatutActif
		if actif == null:
			continue  # déjà retiré (le personnage est peut-être mort entre-temps)
		var cumuls_avant := actif.cumuls
		actif.temps_restant -= delta
		if actif.statut.degats_par_seconde > 0.0 or actif.statut.soin_par_seconde > 0.0:
			actif.temps_avant_degats -= delta
			if actif.temps_avant_degats <= 0.0:
				actif.temps_avant_degats += INTERVALLE_DEGATS
				if actif.statut.degats_par_seconde > 0.0:
					_infliger_degats(actif)
				if actif.statut.soin_par_seconde > 0.0:
					_soigner_porteur(actif)
		if actif.temps_restant <= 0.0 or _perd_un_cumul(actif, delta):
			_retirer(tag)
			change = true
		elif actif.cumuls != cumuls_avant:
			change = true
	if change:
		_mettre_a_jour_textes()


# Un statut qui s'use (la Fureur) perd 1 cumul toutes les « perte_cumul_intervalle »
# secondes. Renvoie vrai quand il n'en reste plus (le statut doit alors disparaître).
func _perd_un_cumul(actif: StatutActif, delta: float) -> bool:
	var intervalle := actif.statut.perte_cumul_intervalle
	if intervalle <= 0.0:
		return false
	actif.temps_avant_perte -= delta
	if actif.temps_avant_perte <= 0.0:
		actif.temps_avant_perte = intervalle
		actif.cumuls -= 1
	return actif.cumuls <= 0


func _infliger_degats(actif: StatutActif) -> void:
	# Le personnage qui porte ce composant (notre parent) encaisse les dégâts.
	var porteur := get_parent()
	# Coop : les dégâts des malus des ennemis sont comptés UNE fois, par le serveur (avec la force du
	# joueur qui les a posés) ; un miroir ne fait que les afficher et prévenir les objets du joueur.
	if porteur is Ennemi and (Reseau.est_serveur() or (porteur as Ennemi).miroir):
		_degats_en_coop(actif, porteur as Ennemi)
		return
	if porteur.has_method("subir_degats_statut"):
		var montant := actif.statut.degats_par_seconde * INTERVALLE_DEGATS
		# Certains statuts (la brûlure) font plus mal à chaque cumul.
		if actif.statut.degats_par_cumul:
			montant *= actif.cumuls
		if is_instance_valid(actif.source) and actif.source is Joueur:
			# Le bonus « Maîtrise élémentaire » renforce aussi les dégâts dans le temps.
			var joueur := actif.source as Joueur
			montant *= joueur.facteur_degats_indirects
			# Une amélioration peut renforcer ce statut (ex. Fournaise : la brûlure).
			montant *= float(joueur.multiplicateurs_statuts.get(actif.statut.tag, 1.0))
			Statistiques.noter_degats_element(actif.element, montant)
		# Celui qui a posé le statut a pu disparaître (un objet effacé fait planter l'appel).
		var source: Node3D = actif.source if is_instance_valid(actif.source) else null
		porteur.call("subir_degats_statut", montant, actif.statut, source)
		# Un malus du joueur qui agit sur un ennemi : ses objets peuvent réagir (ex. la Sangsue).
		if is_instance_valid(actif.source) and actif.source is Joueur and porteur is Ennemi:
			Objet.notifier_statut_agit(actif.source as Joueur, porteur as Ennemi, actif.statut, montant)


func _degats_en_coop(actif: StatutActif, ennemi: Ennemi) -> void:
	var montant := actif.statut.degats_par_seconde * INTERVALLE_DEGATS
	if actif.statut.degats_par_cumul:
		montant *= actif.cumuls
	if Reseau.est_serveur():
		var source: Node3D = actif.source if is_instance_valid(actif.source) else null
		ennemi.subir_degats_statut(montant * actif.facteur_source, actif.statut, source)
		return
	if is_instance_valid(actif.source) and actif.source is Joueur:
		var joueur := actif.source as Joueur
		var facteur_statut := float(joueur.multiplicateurs_statuts.get(actif.statut.tag, 1.0))
		montant *= joueur.facteur_degats_indirects * facteur_statut
		Objet.notifier_statut_agit(joueur, ennemi, actif.statut, montant)
	ChiffreDegats.afficher(ennemi, montant, actif.statut.couleur)


## Coop (téléphone) : recopie les statuts du vrai ennemi (serveur) sur ce miroir : [chemin du
## statut, cumuls, temps restant] pour chacun. Sans réaction des objets (ils réagissent quand on
## pose soi-même). Un statut posé ici il y a moins de 0,6 s est gardé (le serveur ne le connaît
## peut-être pas encore). (static : statuts.gd est à 20 fonctions publiques, la limite de gdlint.)
static func synchroniser(statuts: Statuts, etat_serveur: Array) -> void:
	var vus := {}
	for donnees: Array in etat_serveur:
		var statut := load(str(donnees[0])) as Statut
		if statut == null:
			continue
		vus[statut.tag] = true
		var actif := statuts.actifs.get(statut.tag) as StatutActif
		if actif == null:
			actif = StatutActif.new()
			actif.statut = statut
			actif.temps_avant_degats = INTERVALLE_DEGATS
			if statuts._a_une_etiquette(statut):
				actif.etiquette = statuts._creer_etiquette(statut.couleur)
			statuts.actifs[statut.tag] = actif
		actif.cumuls = int(donnees[1])
		actif.temps_restant = float(donnees[2])
	for tag in statuts.actifs.keys():
		var actif := statuts.actifs[tag] as StatutActif
		if not vus.has(tag) and Time.get_ticks_msec() - actif.pose_le > 600:
			statuts._retirer(tag)
	statuts._mettre_a_jour_textes()


# Un statut qui soigne (Régénération) : le joueur qui le porte regagne des points de vie.
func _soigner_porteur(actif: StatutActif) -> void:
	var joueur := get_parent() as Joueur
	if joueur == null:
		return
	var rendu := joueur.soigner(actif.statut.soin_par_seconde * INTERVALLE_DEGATS)
	if rendu > 0.0:
		ChiffreDegats.afficher(joueur, rendu, actif.statut.couleur)


# Prolonge un statut actif de quelques secondes (ex. la Surcharge, à chaque ennemi vaincu).
func prolonger(tag: StringName, secondes: float) -> void:
	var actif := actifs.get(tag) as StatutActif
	if actif != null:
		actif.temps_restant += secondes


# Retire quelques cumuls d'un statut (ex. 1 cumul de Force, dépensé par une attaque) ;
# s'il n'en reste plus, le statut disparaît.
func retirer_cumuls(tag: StringName, nombre: int) -> void:
	var actif := actifs.get(tag) as StatutActif
	if actif == null:
		return
	actif.cumuls -= nombre
	if actif.cumuls <= 0:
		_retirer(tag)
	_mettre_a_jour_textes()


# Retire un statut tout de suite (ex. la Force, dépensée par une attaque).
func retirer(tag: StringName) -> void:
	_retirer(tag)
	_mettre_a_jour_textes()


func _retirer(tag: StringName) -> void:
	var actif := actifs.get(tag) as StatutActif
	if actif == null:
		return
	if is_instance_valid(actif.etiquette):
		actif.etiquette.queue_free()
	if is_instance_valid(actif.effet):
		actif.effet.queue_free()
	actifs.erase(tag)


# Ce statut a-t-il son nom écrit au-dessus du porteur ? Oui pour les ennemis ; pour le héros
# (textes_au_dessus faux), seulement les bonus importants (Statut.montre_sur_le_heros, étape 260).
func _a_une_etiquette(statut: Statut) -> bool:
	return textes_au_dessus or statut.montre_sur_le_heros


func _creer_etiquette(couleur: Color) -> Label3D:
	var etiquette := Label3D.new()
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiquette.no_depth_test = true
	etiquette.font_size = 30
	etiquette.outline_size = 8
	etiquette.pixel_size = 0.01
	etiquette.modulate = couleur
	add_child(etiquette)
	return etiquette


# Écrit le nom de chaque statut (et ses cumuls), empilés au-dessus de la tête.
# (Ceux qui n'ont pas d'étiquette sont sautés : la plupart de ceux du héros.)
func _mettre_a_jour_textes() -> void:
	var rang := 0
	for valeur in actifs.values():
		var actif := valeur as StatutActif
		if actif.etiquette == null:
			continue
		var texte := actif.statut.nom
		if actif.statut.cumuls_max > 1:
			texte += " %d/%d" % [actif.cumuls, _cumuls_max_pour(actif.statut, actif.source)]
		actif.etiquette.text = texte
		actif.etiquette.position = Vector3(0.0, hauteur_textes + ECART_TEXTES * rang, 0.0)
		rang += 1
