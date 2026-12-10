# partie.gd
# Le chef d'orchestre d'une partie (une « run »). Elle traverse plusieurs MONDES
# (les Ruines, puis le Glacier...), décrits par des fichiers Monde (donnees/mondes/) :
# - chaque monde commence par sa première salle (combat, fontaine...) ;
# - quand une salle est terminée, 2 portes s'ouvrent, chacune annonçant le type
#   de la salle suivante (combat, combat difficile, fontaine de soin, trésor) ;
# - après le nombre de salles prévu, une seule porte mène au boss du monde ;
# - le boss vaincu, un portail mène au monde suivant ; après le dernier monde, c'est la victoire.
# Le joueur, la caméra et le HUD restent les mêmes d'une salle (et d'un monde) à l'autre :
# seul le décor change. Ainsi, le niveau, l'expérience, l'or et les objets suivent le joueur.
extends Node3D

# L'annonce de M le Maudit : en rouge, en grand.
const COULEUR_MAUDIT: Color = Color(1.0, 0.15, 0.15)
const TAILLE_ANNONCE_MAUDIT: int = 40
## Nombre de derniers plans de salle qu'on évite de reprendre (s'il en reste d'autres).
const PLANS_A_EVITER: int = 4
# Le rideau noir entre deux salles (étape 211) : fondu au noir, puis retour (secondes).
const DUREE_FERMETURE: float = 0.15
const DUREE_OUVERTURE: float = 0.25
const DUREE_OUVERTURE_MONDE: float = 0.4

## Les mondes de la partie, dans l'ordre.
@export var mondes: Array[Monde] = []
## La scène du portail utilisé comme porte.
@export var scene_portail: PackedScene
## Le coffre des salles au trésor.
@export var scene_coffre: PackedScene
## Le coffre posé après le boss d'un monde (sauf le dernier) : un bonus général au choix
## (niveaux/commun/coffre_statistique.tscn).
@export var scene_coffre_boss: PackedScene
## Le Shopper, qui apparaît parfois à la fin d'une salle (jamais chez le mini-boss).
@export var scene_shopper: PackedScene
## Chance (de 0 à 1) que le Shopper apparaisse à la fin d'une salle.
@export_range(0.0, 1.0) var chance_boutique: float = 0.3
## Le Shopper du marché noir (étape 196) : il vend des améliorations (300 or l'une).
@export var scene_marche_noir: PackedScene
## Chance qu'il apparaisse à la fin d'une salle (10 fois moins que le Shopper).
@export_range(0.0, 1.0) var chance_marche_noir: float = 0.03

## Essence donnée en plus quand on gagne la partie (mini-boss vaincu).
@export var prime_victoire: int = 25
@export_group("Difficulté qui monte pendant la partie")
## Les PV des ennemis augmentent de ce pourcentage (0,05 = 5 %) pour chaque salle déjà traversée
## depuis le début de la partie (en plus du multiplicateur du monde). Pas les boss.
@export var bonus_vie_par_salle: float = 0.05
## Les dégâts des ennemis augmentent de ce pourcentage (0,04 = 4 %) pour chaque salle déjà
## traversée (boss compris). Étape 247 (demande du 08/12/2026) : 4 % au lieu de 3 %, et la hausse
## ACCÉLÈRE ensuite, comme la courbe d'expérience (voir « Croissance Degats Par Salle »).
## Zango le dit dans son bestiaire.
@export var bonus_degats_par_salle: float = 0.04
## Après « Salle Debut Croissance Degats » salles traversées, les dégâts sont en plus multipliés
## par (1 + ce nombre) à chaque salle (0,03 = × 1,03 par salle, et ça se cumule).
## Exemple : 20 salles traversées : × 2,2 ; 40 : × 5,8 (avant l'étape 247 : × 1,6 et × 2,2).
@export var croissance_degats_par_salle: float = 0.03
@export var salle_debut_croissance_degats: int = 13
## Un ennemi de plus par vague toutes les « N » salles traversées (0 = jamais). Pas chez les boss.
@export var salles_par_ennemi_en_plus: int = 4
## Ennemis d'élite (étape 248, demande du 09/12/2026 : trop d'ennemis à partir du monde 3) : à
## partir de ce monde (1 = le premier), chaque groupe de « Ennemis Par Elite » ennemis en plus
## d'une vague devient UN élite (voir Elite). 0 = jamais.
@export var monde_debut_elites: int = 3
@export var ennemis_par_elite: int = 3
@export_group("")

## Les événements de salle possibles (ex. la maison de monstres), tirés en entrant dans
## une salle de combat (pas celle du boss, ni la fontaine).
@export var evenements: Array[EvenementSalle] = []
## Les salles spéciales (coffre-fort de Midas, Parieur...) : chacune remplace parfois une
## porte, avec sa « Chance Speciale ».
@export var types_speciaux: Array[TypeSalle] = []
## La Loterie (étape 200) : une fois par monde, à un moment tiré au hasard, elle remplace une
## porte, et revient tant qu'on n'y est pas entré. Au dernier choix avant le boss, si on ne l'a
## toujours pas visitée, c'est la seule porte.
@export var type_loterie: TypeSalle
## L'antichambre (étape 249) : la salle d'entrée, avant la 1re salle du 1er monde, avec Para et
## Doxe (donnees/salles/antichambre.tres). Pas d'ennemis ; elle ne compte pas dans les salles.
## Vide = on entre tout de suite dans le donjon.
@export var type_antichambre: TypeSalle
@export_group("M le Maudit (embuscade au départ d'une salle)")
## Le boss qui surgit parfois quand on touche une porte pour partir.
@export var scene_maudit: PackedScene
## Chance qu'il surgisse quand on touche une porte (0,0125 = une fois sur 80 ;
## une fois sur 20 avant l'étape 173, sur 40 à l'étape 173).
## Jamais dans la salle du boss.
@export_range(0.0, 1.0) var chance_maudit: float = 0.0125
## Son butin en plus du coffre au trésor (étape 198) : un trésor de Midas (au milieu) et un
## coffre de statistique (scene_coffre_boss).
@export var scene_coffre_midas: PackedScene
@export_group("")

@export_group("Nœuds de la scène")
@export var joueur: Joueur
@export var camera: CameraSuiveuse
@export var hud: Hud
@export var conteneur_salle: Node3D
@export var message: Label
@export var environnement: WorldEnvironment
@export var soleil: DirectionalLight3D
@export var vignette: Vignette

# Le monde actuel et sa place dans la liste (0 = le premier).
var index_monde: int = 0
var monde: Monde = null
# Numéro de la salle actuelle dans ce monde (1 = la première).
var numero_salle: int = 0
# Les salles déjà traversées depuis le début de la partie (tous mondes confondus).
var salles_traversees: int = 0
var salle_actuelle: Salle = null
var type_actuel: TypeSalle = null
# L'événement de la salle actuelle (maison de monstres...), ou null.
var evenement_actuel: EvenementSalle = null
# Les types de salle derrière les portes de la salle actuelle, et ces portes (pour les
# rouvrir après M le Maudit).
var types_portes: Array[TypeSalle] = []
var portes: Array[Portail] = []
# M le Maudit a-t-il déjà eu sa chance dans cette salle ? Et M lui-même (null sinon).
var maudit_tente: bool = false
var maudit: Ennemi = null
# Le tirage au hasard des portes et des plans de salle.
var hasard := RandomNumberGenerator.new()
# Les derniers plans de salle vus : on évite de les reprendre tout de suite (étape 201).
var plans_recents: Array[PackedScene] = []
# La Loterie : à partir de quelle salle terminée elle est proposée, et si on y est déjà allé
# dans ce monde.
var salle_loterie: int = 0
var loterie_visitee: bool = false
# L'écran noir des changements de salle et de monde (construit en code, voir rideau.gd).
var rideau: Rideau = null
# Vrai pendant un changement de salle ou de monde : on ne part pas deux fois.
var changement_en_cours: bool = false


func _ready() -> void:
	# Le groupe « partie » : un personnage de la salle (le Parieur) peut nous trouver.
	add_to_group(&"partie")
	hasard.randomize()
	# Coop : la même graine pour tous les joueurs, donc les mêmes salles et les mêmes portes.
	if Reseau.graine != 0:
		hasard.seed = Reseau.graine
		Reseau.graine = 0
	Jeu.en_partie = true
	# Coop, sur le serveur : son propre héros ne joue pas (ni vu, ni visé, ni bousculé).
	if Reseau.est_serveur() and joueur != null:
		joueur.remove_from_group(&"joueur")
		joueur.visible = false
		joueur.collision_layer = 0
		joueur.process_mode = Node.PROCESS_MODE_DISABLED
	Statistiques.commencer(mondes[0].nombre_salles)
	rideau = Rideau.new()
	add_child(rideau)
	# On attend que toute la scène soit prête avant de construire la première salle.
	_entrer_dans_monde.call_deferred(0)


# Entre dans un monde : son décor (ciel, lumière), puis sa première salle.
# Tout se passe derrière l'écran noir « Chargement… » (rideau), le temps du préchauffage.
func _entrer_dans_monde(index: int) -> void:
	changement_en_cours = true
	rideau.fermer_tout_de_suite(true)
	# On laisse le jeu afficher l'écran noir avant le gros du travail.
	await get_tree().process_frame
	index_monde = index
	monde = mondes[index]
	numero_salle = 0
	# La Loterie sera proposée à la fin d'une salle tirée au hasard (pas la dernière avant le boss).
	loterie_visitee = false
	salle_loterie = hasard.randi_range(1, maxi(1, monde.nombre_salles - 1))
	Statistiques.noter_monde(monde.nom, monde.nombre_salles)
	if monde.environnement != null and environnement != null:
		environnement.environment = monde.environnement
	if soleil != null:
		soleil.light_color = monde.couleur_lumiere
	# L'ambiance lumineuse du monde (soleil, ombres, brume, halo, vignette).
	if monde.ambiance != null:
		monde.ambiance.appliquer(environnement, soleil, vignette)
	elif vignette != null:
		vignette.regler(Color.BLACK, 0.0)
	# Au tout début de la partie, on passe d'abord par l'antichambre (Para et Doxe).
	if index == 0 and type_antichambre != null:
		_entrer_dans_salle(type_antichambre)
	else:
		_entrer_dans_salle(monde.type_premiere_salle)
	# Ce qu'on prépare : le monde (ses salles, ses ennemis...), le catalogue des bonus (sorts,
	# éléments, objets...), l'arme du joueur, et les scènes de la partie (coffres, portail...).
	var sources: Array[Resource] = [monde, scene_portail, scene_coffre, scene_coffre_boss]
	sources.append_array([scene_coffre_midas, scene_maudit, scene_shopper, scene_marche_noir])
	sources.append_array(types_speciaux)
	sources.append_array(evenements)
	if index == 0 and type_antichambre != null:
		sources.append(type_antichambre)
	if hud != null:
		sources.append(hud.catalogue)
	if joueur != null and joueur.combat != null:
		sources.append(joueur.combat.arme)
	await _finir_le_changement(_modeles_du_monde(), DUREE_OUVERTURE_MONDE, sources)


# Passe dans la salle suivante : fondu au noir, construction de la salle, retour.
func _changer_de_salle(type: TypeSalle) -> void:
	changement_en_cours = true
	await rideau.fermer(DUREE_FERMETURE)
	_entrer_dans_salle(type)
	var aucun_modele: Array[DescriptionModele] = []
	var aucune_source: Array[Resource] = []
	await _finir_le_changement(aucun_modele, DUREE_OUVERTURE, aucune_source)


# La nouvelle salle est construite derrière l'écran noir : on prépare les shaders
# (GardeMateriaux.prechauffer, rapide s'il n'y a rien de nouveau), on laisse le jeu dessiner
# une image de la salle à l'abri des regards, puis on rouvre le rideau. Les vagues d'ennemis
# attendent jusque-là (Salle.en_attente).
func _finir_le_changement(
	modeles: Array[DescriptionModele], duree_ouverture: float, sources: Array[Resource]
) -> void:
	var salle := salle_actuelle
	salle.en_attente = true
	await GardeMateriaux.prechauffer(camera, modeles, sources)
	await get_tree().process_frame
	if is_instance_valid(salle):
		salle.en_attente = false
	changement_en_cours = false
	rideau.ouvrir(duree_ouverture)


# Les modèles 3D des ennemis de ce monde (salles, boss, mini-boss, M le Maudit, et les
# créatures qu'ils invoquent), préparés derrière l'écran « Chargement… ».
func _modeles_du_monde() -> Array[DescriptionModele]:
	var scenes: Array[PackedScene] = [monde.mini_boss, scene_maudit]
	var types: Array[TypeSalle] = [monde.type_premiere_salle, monde.type_boss]
	types.append_array(monde.types_au_choix)
	for type in types:
		if type != null:
			scenes.append_array(type.ennemis)
	var modeles: Array[DescriptionModele] = []
	var vues: Array[PackedScene] = []
	# La liste grandit pendant la boucle (les créatures invoquées) : on avance avec un numéro.
	var index := 0
	while index < scenes.size():
		var scene := scenes[index]
		index += 1
		if scene == null or vues.has(scene):
			continue
		vues.append(scene)
		# instantiate() sans add_child : on lit les réglages de l'ennemi, sans le faire jouer.
		var noeud := scene.instantiate()
		if noeud is Ennemi:
			var fiche := (noeud as Ennemi).modele
			if fiche != null and not modeles.has(fiche):
				modeles.append(fiche)
			# Les créatures qu'il invoque (un boss, un nécromancien) ont leur modèle aussi.
			var creatures: Variant = noeud.get("creatures")
			if creatures is Array:
				for creature: Variant in creatures:
					if creature is PackedScene:
						scenes.append(creature)
			var squelette: Variant = noeud.get("scene_squelette")
			if squelette is PackedScene:
				scenes.append(squelette)
		# free() : détruit tout de suite ce nœud qui n'est pas entré dans le jeu.
		noeud.free()
	return modeles


func _entrer_dans_salle(type: TypeSalle) -> void:
	# L'antichambre ne compte pas : la 1re salle du donjon reste la « salle 1 ».
	var compte := type != type_antichambre
	if compte:
		numero_salle += 1
	type_actuel = type
	maudit_tente = false
	if type == type_loterie:
		loterie_visitee = true
	portes.clear()
	# 1. On retire l'ancienne salle (avec ses portes), et les pièges posés par le joueur.
	for ancienne in conteneur_salle.get_children():
		conteneur_salle.remove_child(ancienne)
		ancienne.queue_free()
	# call_group : appelle queue_free() sur chaque nœud du groupe « pieges » (et « orbes »).
	get_tree().call_group(&"pieges", "queue_free")
	get_tree().call_group(&"orbes", "queue_free")
	# Les zones au sol posées par le joueur (traînées de feu du Plasma, des Bottes de braise, du
	# Tourbillon...) et les Tempêtes de fuego : elles sont posées à côté du héros, pas dans la
	# salle, et restaient dans la salle suivante jusqu'à leur fin (étape 248).
	get_tree().call_group(ZoneElement.GROUPE, "queue_free")
	get_tree().call_group(TornadeFeu.GROUPE, "queue_free")
	# 2. On fabrique la nouvelle à partir d'un des plans possibles, tiré au hasard.
	var plan := _tirer_plan(type)
	salle_actuelle = plan.instantiate() as Salle
	salle_actuelle.type = type
	salle_actuelle.salle_du_boss = type == monde.type_boss
	# Les ennemis des mondes suivants sont plus solides, et la difficulté monte à chaque salle
	# traversée : plus de PV, des vagues plus nombreuses (pas chez les boss), et des coups un peu
	# plus forts (boss compris).
	var progression := salles_traversees
	if compte:
		salles_traversees += 1
	salle_actuelle.multiplicateur_vie = monde.multiplicateur_vie_ennemis \
		* (1.0 + bonus_vie_par_salle * progression)
	salle_actuelle.multiplicateur_degats = _multiplicateur_degats_apres(progression)
	salle_actuelle.multiplicateur_experience = monde.multiplicateur_experience
	if type != monde.type_boss and salles_par_ennemi_en_plus > 0:
		# floori : on arrondit vers le bas (0 à 4 salles : 0 ; 5 à 9 : 1...).
		salle_actuelle.ennemis_en_plus_par_vague = floori(progression / float(salles_par_ennemi_en_plus))
		if monde_debut_elites > 0 and index_monde + 1 >= monde_debut_elites:
			salle_actuelle.ennemis_par_elite = ennemis_par_elite
	# Un événement de salle ? (une maison de monstres, une fois sur vingt...)
	evenement_actuel = _tirer_evenement(type)
	salle_actuelle.evenement = evenement_actuel
	if compte:
		Statistiques.noter_salle(numero_salle, type == monde.type_boss, _nom_salle())
	if evenement_actuel != null and evenement_actuel.avec_mini_boss:
		salle_actuelle.mini_boss = monde.mini_boss
	# Coop (serveur) : la salle est plus dure à plusieurs.
	Reseau.serveur_renforcer_salle(salle_actuelle)
	# Les couleurs du monde (le Glacier : sol et murs de glace...).
	monde.habiller(salle_actuelle)
	conteneur_salle.add_child(salle_actuelle)
	salle_actuelle.vague_lancee.connect(_quand_vague_lancee)
	salle_actuelle.mini_boss_apparu.connect(_quand_mini_boss_apparu)
	salle_actuelle.terminee.connect(_quand_salle_terminee)
	# Un personnage au milieu de la salle (ex. le Parieur).
	if type.scene_pnj != null:
		var pnj := type.scene_pnj.instantiate() as Node3D
		salle_actuelle.add_child(pnj)
		var sol := Salle.limites_du_sol(salle_actuelle.point_depart, 0.0)
		var centre := sol.get_center() if sol.has_area() else Vector2.ZERO
		pnj.global_position = Vector3(centre.x, 0.0, centre.y)
	# 3. On place le joueur à l'entrée, et la caméra le rejoint d'un coup.
	joueur.global_position = salle_actuelle.point_depart.global_position
	# Une roulade ou une attaque commencée dans l'ancienne salle ne continue pas ici.
	joueur.arreter_actions()
	joueur.rotation.y = 0.0
	joueur.reset_physics_interpolation()
	camera.recentrer()
	_afficher(_titre_salle())
	# L'événement s'annonce en grand, dans sa couleur (rouge pour la maison de monstres).
	if evenement_actuel != null:
		hud.annoncer(evenement_actuel.annonce, evenement_actuel.couleur)


func _titre_salle() -> String:
	if type_actuel == type_antichambre:
		return "%s, avant %s" % [type_actuel.nom, monde.nom]
	if type_actuel == monde.type_boss:
		return "%s : %s !" % [monde.nom, type_actuel.nom]
	var titre := "%s · salle %d / %d : %s" % [
		monde.nom, numero_salle, monde.nombre_salles, type_actuel.nom
	]
	if evenement_actuel != null:
		titre += "  —  %s !" % evenement_actuel.nom
	return titre


# Le nom de la salle pour le tableau de fin : son type, et son événement s'il y en a un
# (ex. « Combat difficile · Maison de monstres »).
func _nom_salle() -> String:
	if evenement_actuel == null:
		return type_actuel.nom
	return "%s · %s" % [type_actuel.nom, evenement_actuel.nom]


# Un événement pour cette salle ? Seulement une salle de combat (avec des vagues),
# pas celle du boss. Chaque événement a sa chance (0,1 = une fois sur dix).
func _tirer_evenement(type: TypeSalle) -> EvenementSalle:
	if type == monde.type_boss or type.vagues.is_empty():
		return null
	for evenement in evenements:
		if hasard.randf() < evenement.chance:
			return evenement
	return null


# Le mini-boss de la maison de monstres surgit : on l'annonce (dans la couleur de l'événement).
func _quand_mini_boss_apparu(mini_boss: Ennemi) -> void:
	var nom := "Un mini-boss"
	if mini_boss is Boss:
		nom = (mini_boss as Boss).nom_annonce
	var couleur := evenement_actuel.couleur if evenement_actuel != null else Color(1, 0.2, 0.15)
	hud.annoncer("%s surgit !" % nom, couleur)
	_afficher("%s  —  %s surgit !" % [_titre_salle(), nom])
	mini_boss.points_de_vie.mort.connect(_quand_mini_boss_vaincu)


# Le mini-boss est vaincu : 3 bonus généraux au choix, comme à une montée de niveau.
# (call_deferred : pas au milieu du coup qui vient de le vaincre.)
func _quand_mini_boss_vaincu() -> void:
	hud.offrir_bonus_general.call_deferred()


func _quand_vague_lancee(numero: int, total: int) -> void:
	_afficher("%s   (vague %d / %d)" % [_titre_salle(), numero, total])


func _quand_salle_terminee() -> void:
	Reseau.serveur_salle_terminee()
	# Les améliorations qui agissent à la fin d'une salle (ex. Combativité : +20 PV).
	if not joueur.est_mort:
		Amelioration.notifier_salle_terminee(joueur)
	if type_actuel == monde.type_boss:
		if index_monde < mondes.size() - 1:
			# La récompense du boss : 3 bonus généraux au choix (en plus de son coffre).
			hud.offrir_bonus_general()
			_ouvrir_portail_monde_suivant()
		else:
			_afficher("Victoire !   Prime : +%d Essence" % prime_victoire)
			Progression.ajouter_essence(prime_victoire)
			Statistiques.noter_prime_victoire(prime_victoire)
			hud.afficher_victoire()
		return
	# L'antichambre : une seule porte, vers la 1re salle du donjon (ni trésor, ni boutique).
	if type_actuel == type_antichambre:
		_afficher("%s : la porte du donjon est ouverte." % _titre_salle())
		types_portes = [monde.type_premiere_salle]
		ouvrir_portes()
		return
	# Quels types derrière les portes ?
	var types: Array[TypeSalle] = []
	if numero_salle >= monde.nombre_salles:
		types.append(monde.type_boss)
		_afficher("Salle terminée ! %s t'attend." % monde.type_boss.nom)
	else:
		types = _tirer_types(2)
		_ajouter_salles_speciales(types)
		_proposer_loterie(types)
		_afficher("Salle terminée ! Choisis ta prochaine salle.")
	_placer_tresor_et_boutique(salle_actuelle.positions_portes())
	types_portes = types
	ouvrir_portes()


# Les salles spéciales (coffre-fort de Midas, Parieur) remplacent parfois une porte, chacune
# avec sa chance (« Chance Speciale »). Ce n'est jamais la porte du boss (pas appelée alors).
func _ajouter_salles_speciales(types: Array[TypeSalle]) -> void:
	var place := types.size() - 1
	for special in types_speciaux:
		if place < 0:
			return
		if special != null and not special in types and hasard.randf() < special.chance_speciale:
			types[place] = special
			place -= 1


# La Loterie remplace la dernière porte, une fois arrivé à la salle tirée au hasard, et tant
# qu'on n'y est pas entré. Au dernier choix avant le boss, c'est la seule porte : on la
# visite forcément une fois par monde.
func _proposer_loterie(types: Array[TypeSalle]) -> void:
	if type_loterie == null or loterie_visitee or numero_salle < salle_loterie or types.is_empty():
		return
	if numero_salle >= monde.nombre_salles - 1:
		types.clear()
		types.append(type_loterie)
	else:
		types[types.size() - 1] = type_loterie


# Les portes de la salle disparaissent (M le Maudit, combat du Parieur...).
# ouvrir_portes() les fait revenir, avec les mêmes choix.
func retirer_portes() -> void:
	for porte in portes:
		if is_instance_valid(porte):
			porte.queue_free()
	portes.clear()


# On ouvre une porte par type (types_portes), aux repères prévus dans le plan de la salle.
func ouvrir_portes() -> void:
	portes.clear()
	var types := types_portes
	var positions := salle_actuelle.positions_portes()
	for i in mini(types.size(), positions.size()):
		var porte := scene_portail.instantiate() as Portail
		porte.destination = Portail.Destination.SALLE
		porte.texte = "%s\n%s" % [types[i].nom, types[i].description]
		if type_actuel == type_antichambre:
			porte.texte = "Vers le donjon\n%s" % monde.nom
		porte.couleur = types[i].couleur
		porte.delai_activation = 1.0
		salle_actuelle.add_child(porte)
		porte.global_position = positions[i]
		# bind() : chaque porte sait vers quel type de salle elle mène.
		porte.franchi.connect(_quand_porte_franchie.bind(types[i]))
		portes.append(porte)


# Le coffre (salle au trésor) et, parfois, le Shopper, entre les portes et l'entrée.
# Un plan de salle tiré au hasard parmi ceux du type, si possible pas un des derniers vus :
# les salles alternent (une salle en croix, puis une nef, puis une cour...).
func _tirer_plan(type: TypeSalle) -> PackedScene:
	var possibles: Array[PackedScene] = []
	for plan in type.plans:
		if not plans_recents.has(plan):
			possibles.append(plan)
	if possibles.is_empty():
		possibles.assign(type.plans)
	var plan := possibles[hasard.randi_range(0, possibles.size() - 1)]
	plans_recents.append(plan)
	if plans_recents.size() > PLANS_A_EVITER:
		plans_recents.pop_front()
	return plan


func _placer_tresor_et_boutique(positions_portes: Array[Vector3]) -> void:
	if positions_portes.is_empty():
		return
	# Le milieu des portes, puis on recule vers l'entrée (le sud de la salle).
	var milieu := Vector3.ZERO
	for position_porte in positions_portes:
		milieu += position_porte
	milieu /= positions_portes.size()
	if type_actuel.contient_tresor and scene_coffre != null:
		# Une maison de monstres dans une salle au trésor : un coffre de plus (côte à côte).
		# Le coffre spécial de la salle (trésor de Midas, plus grand, sur son socle) prend
		# la place du milieu, et les coffres s'écartent un peu plus pour lui faire de la place.
		var nombre := type_actuel.nombre_coffres
		if evenement_actuel != null:
			nombre += evenement_actuel.coffres_en_plus
		var ecart := 3.0
		if type_actuel.coffre_en_plus != null:
			nombre += 1
			ecart = 3.6
		for i in nombre:
			var scene := scene_coffre
			if i == floori(nombre / 2.0) and type_actuel.coffre_en_plus != null:
				scene = type_actuel.coffre_en_plus
			var coffre := scene.instantiate() as Node3D
			salle_actuelle.add_child(coffre)
			var decalage_x := (i - (nombre - 1) / 2.0) * ecart
			coffre.global_position = milieu + Vector3(decalage_x, 0.0, 3.5)
		if nombre > 1:
			_afficher("Salle terminée ! Ouvre les %d coffres, puis choisis ta prochaine salle." % nombre)
		else:
			_afficher("Salle terminée ! Ouvre le coffre, puis choisis ta prochaine salle.")
	elif evenement_actuel != null and evenement_actuel.coffre_sans_tresor != null:
		# Une maison de monstres ailleurs que dans une salle au trésor : son coffre à elle
		# (un coffre au trésor depuis l'étape 99 ; avant, le coffre de statistique).
		var coffre := evenement_actuel.coffre_sans_tresor.instantiate() as Node3D
		salle_actuelle.add_child(coffre)
		coffre.global_position = milieu + Vector3(0.0, 0.0, 3.5)
		_afficher("Salle terminée ! Ouvre le coffre, puis choisis ta prochaine salle.")
	# Pas de marchand dans la toute première salle de la partie (on n'a encore rien gagné).
	if index_monde == 0 and numero_salle == 1:
		return
	var shopper_venu := false
	if hasard.randf() < chance_boutique:
		shopper_venu = _placer_marchand(scene_shopper, milieu + Vector3(0.0, 0.0, 1.6))
		if shopper_venu:
			_afficher("Le Shopper est là ! Parle-lui pour acheter des objets.")
	# Le marché noir : à côté du Shopper s'il est là, sinon à sa place.
	if hasard.randf() < chance_marche_noir:
		var ecart := 2.5 if shopper_venu else 0.0
		if _placer_marchand(scene_marche_noir, milieu + Vector3(-ecart, 0.0, 1.6)):
			_afficher("Psst... Le marché noir est là ! Des améliorations, 300 or l'une.")


# Pose un marchand (Shopper, marché noir) à cet endroit de la salle, s'il a quelque chose à
# vendre (sinon il ne vient pas). Renvoie vrai s'il est venu.
func _placer_marchand(scene: PackedScene, lieu: Vector3) -> bool:
	if scene == null:
		return false
	var marchand := scene.instantiate() as Node3D
	var a_vendre: bool = marchand.call("a_quelque_chose_a_vendre", joueur)
	if not a_vendre:
		marchand.free()
		return false
	salle_actuelle.add_child(marchand)
	marchand.global_position = lieu
	return true


# Le boss d'un monde est vaincu (et ce n'est pas le dernier monde) : un portail
# mène au monde suivant.
func _ouvrir_portail_monde_suivant() -> void:
	var suivant := mondes[index_monde + 1]
	var texte := "%s est vaincu ! Le portail mène au monde suivant : %s."
	_afficher(texte % [type_actuel.nom, suivant.nom])
	var positions := salle_actuelle.positions_portes()
	var porte := scene_portail.instantiate() as Portail
	porte.destination = Portail.Destination.SALLE
	porte.texte = "Vers : %s" % suivant.nom
	porte.couleur = Color(0.6, 0.9, 1.0)
	porte.delai_activation = 1.0
	salle_actuelle.add_child(porte)
	porte.global_position = positions[0] if not positions.is_empty() else Vector3(0.0, 0.0, -6.0)
	porte.franchi.connect(_quand_portail_monde_franchi)
	# La récompense du boss : un coffre de statistique (un bonus général au choix), devant le portail.
	if scene_coffre_boss != null:
		var coffre := scene_coffre_boss.instantiate() as Node3D
		salle_actuelle.add_child(coffre)
		coffre.global_position = porte.global_position + Vector3(0.0, 0.0, 3.5)
		_afficher(texte % [type_actuel.nom, suivant.nom] + " Ouvre d'abord son coffre !")


func _quand_portail_monde_franchi() -> void:
	if changement_en_cours or Reseau.demander_porte(""):
		return
	changement_en_cours = true
	# call_deferred : comme pour une porte (pas pendant le calcul de la physique).
	_entrer_dans_monde.call_deferred(index_monde + 1)


# Tire « nombre » types différents parmi ceux du monde, selon leur poids.
func _tirer_types(nombre: int) -> Array[TypeSalle]:
	var restants := monde.types_au_choix.duplicate()
	var tirage: Array[TypeSalle] = []
	for i in nombre:
		if restants.is_empty():
			break
		var poids := PackedFloat32Array()
		for type in restants:
			poids.append(type.poids)
		# rand_weighted() : un tirage où les types au poids élevé sortent plus souvent.
		var index := hasard.rand_weighted(poids)
		tirage.append(restants[index])
		restants.remove_at(index)
	return tirage


func _quand_porte_franchie(type: TypeSalle) -> void:
	# En coop, seul l'hôte choisit : le réseau renvoie son choix à tout le monde (suivre_porte).
	if changement_en_cours or Reseau.demander_porte(type.resource_path):
		return
	_partir_par_la_porte(type)


# Coop : l'hôte a franchi une porte (chemin du type de salle ; vide = portail du monde suivant).
# Tout le monde repart de la même graine : les salles suivantes sont les mêmes pour tous, même
# si chacun n'a pas fini la salle au même moment.
func suivre_porte(chemin_type: String, graine: int) -> void:
	while changement_en_cours:
		await get_tree().process_frame
	hasard.seed = graine
	if chemin_type.is_empty():
		changement_en_cours = true
		_entrer_dans_monde.call_deferred(index_monde + 1)
		return
	var type := load(chemin_type) as TypeSalle
	if type != null:
		_partir_par_la_porte(type)


func _partir_par_la_porte(type: TypeSalle) -> void:
	# Parfois, M le Maudit surgit au moment de partir.
	if _le_maudit_surgit():
		return
	changement_en_cours = true
	# call_deferred : on change de salle juste après, pas pendant le calcul de la physique
	# (on ne retire pas une zone de détection au moment même où elle détecte quelque chose).
	_changer_de_salle.call_deferred(type)


# --- M le Maudit : l'embuscade au départ d'une salle -----------------------------------

# Une seule chance par salle (chance_maudit), jamais dans la salle du boss,
# ni dans une salle où se trouve une fontaine.
func _le_maudit_surgit() -> bool:
	if maudit_tente or scene_maudit == null or type_actuel == monde.type_boss \
		or type_actuel == type_antichambre:
		return false
	if _salle_a_une_fontaine():
		return false
	maudit_tente = true
	if hasard.randf() >= chance_maudit:
		return false
	_lancer_maudit.call_deferred()
	return true


# Vrai si une fontaine (groupe « fontaines », voir fontaine.gd) est dans la salle actuelle.
func _salle_a_une_fontaine() -> bool:
	for fontaine in get_tree().get_nodes_in_group(&"fontaines"):
		if salle_actuelle.is_ancestor_of(fontaine):
			return true
	return false


# Les portes disparaissent, l'annonce s'affiche en grand et en rouge, et M surgit loin du
# joueur. Ses PV suivent ceux des ennemis de la salle (monde, difficulté qui monte), + 20 %
# comme tous les boss (Salle.FACTEUR_VIE_BOSS).
func _lancer_maudit() -> void:
	retirer_portes()
	hud.annoncer("« M le Maudit » vous attaque !", COULEUR_MAUDIT, TAILLE_ANNONCE_MAUDIT)
	_afficher("%s  —  M le Maudit surgit !" % _titre_salle())
	Statistiques.noter_salle(numero_salle, false, "%s · M le Maudit" % _nom_salle())
	# Coop : sur un téléphone, M vient du serveur (il préviendra quand il est vaincu).
	if Reseau.ennemis_du_serveur():
		return
	maudit = scene_maudit.instantiate() as Ennemi
	maudit.renforcer_vie(salle_actuelle.multiplicateur_vie * Salle.FACTEUR_VIE_BOSS)
	maudit.multiplicateur_degats = salle_actuelle.multiplicateur_degats
	maudit.experience_donnee *= monde.multiplicateur_experience
	salle_actuelle.add_child(maudit)
	maudit.global_position = salle_actuelle.point_loin_de(joueur.global_position)
	maudit.reset_physics_interpolation()
	maudit.points_de_vie.mort.connect(_quand_maudit_vaincu)


# M est vaincu : un instant au ralenti, puis son coffre (là où il est tombé) et les portes.
func _quand_maudit_vaincu() -> void:
	Reseau.serveur_maudit_vaincu(maudit.global_position)
	recompenser_maudit(maudit.global_position)


# Son butin et les portes (appelée aussi en coop par le serveur, là où il est tombé).
func recompenser_maudit(lieu: Vector3) -> void:
	Ressenti.ralenti_final()
	await get_tree().create_timer(1.0).timeout
	if joueur.est_mort or not is_instance_valid(salle_actuelle):
		return
	# Son butin (étape 198) : un coffre au trésor, un trésor de Midas (au milieu) et un coffre
	# de statistique, côte à côte.
	var butin: Array[PackedScene] = []
	for scene: PackedScene in [scene_coffre, scene_coffre_midas, scene_coffre_boss]:
		if scene != null:
			butin.append(scene)
	var ecart := 3.6
	var demi_rangee := ecart * (butin.size() - 1) / 2.0
	# Pas collés à un mur : on les garde à 1,5 m des bords du sol (plus la demi-rangée).
	var sol := Salle.limites_du_sol(salle_actuelle.point_depart, 1.5)
	if sol.has_area():
		if sol.size.x > demi_rangee * 2.0:
			lieu.x = clampf(lieu.x, sol.position.x + demi_rangee, sol.end.x - demi_rangee)
		lieu.z = clampf(lieu.z, sol.position.y, sol.end.y)
	for i in butin.size():
		var coffre := butin[i].instantiate() as Node3D
		salle_actuelle.add_child(coffre)
		coffre.global_position = Vector3(lieu.x - demi_rangee + i * ecart, 0.0, lieu.z)
	ouvrir_portes()
	_afficher("M le Maudit est vaincu ! Ouvre ses coffres, puis choisis ta prochaine salle.")
	# Comme après un boss : 3 bonus généraux au choix.
	hud.offrir_bonus_general()


func _afficher(texte: String) -> void:
	if message != null:
		message.text = texte


# Multiplicateur des dégâts des ennemis après « progression » salles traversées (étape 247) : il
# monte en ligne droite, puis de plus en plus vite après « salle_debut_croissance_degats » salles :
# la même forme que la courbe d'expérience (Experience.necessaire_au_niveau).
# pow(a, b) = a multiplié b fois par lui-même ; maxi(x, 0) = x, mais jamais moins de 0.
func _multiplicateur_degats_apres(progression: int) -> float:
	var droite := 1.0 + bonus_degats_par_salle * progression
	var salles_en_plus := maxi(progression - salle_debut_croissance_degats, 0)
	return droite * pow(1.0 + croissance_degats_par_salle, salles_en_plus)
