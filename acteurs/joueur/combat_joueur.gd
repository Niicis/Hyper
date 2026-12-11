# combat_joueur.gd
# Gère les attaques du joueur avec l'arme équipée :
# - appui court sur « attaque » : coup suivant du combo (1, 2, 3, puis on recommence) ;
# - appui long puis relâcher : attaque chargée ;
# - bouton « attaque_speciale » : attaque spéciale, avec un temps de recharge.
# Les valeurs (dégâts, portée...) ne sont pas ici : elles sont dans le fichier
# de l'arme (donnees/armes/epee.tres, jet.tres...). Ce script ne fait que les appliquer.
# Une attaque peut frapper au corps à corps (épée), lancer des projectiles (shurikens,
# kunai...) ou poser un objet au sol (piège) : c'est son fichier qui le dit.
class_name CombatJoueur
extends Node3D

## Émis quand une attaque part (le modèle 3D du héros joue alors son geste).
signal attaque_lancee(attaque: Attaque)
## Émis quand l'arme est (re)chargée : au départ, ou après un choix chez le maître d'armes.
signal arme_chargee(arme: Arme)
## Émis quand le coup part vraiment (début de sa phase active) : sa partie du set et sa place
## dans le combo (1, 2, 3 ; 0 hors combo). Écouté par l'état Plasma (le rayon du 3e coup).
signal frappe_lancee(attaque: Attaque, partie: int, numero: int)

# Les phases d'une attaque. C'est une « machine à états » : on est toujours
# dans un seul état à la fois, et on passe de l'un à l'autre selon des règles.
# LIBRE : pas d'attaque en cours.
# PREPARATION : l'élan avant le coup.
# ACTIVE : le moment où le coup touche.
# RECUPERATION : le temps de se remettre en garde.
enum Etat { LIBRE, PREPARATION, ACTIVE, RECUPERATION }

# Le joueur frappe les nœuds du groupe « ennemis ».
const GROUPE_CIBLES: StringName = &"ennemis"
# Angle de l'épée au repos (tenue sur le côté droit), en degrés.
const ANGLE_REPOS: float = -70.0
const COULEUR_CHARGE: Color = Color(1.0, 0.55, 0.1)
# La couleur des soins (chiffres verts, éclat de la Potion).
const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)
const COULEUR_RAPPEL: Color = Color(0.8, 0.8, 0.85)
# Hauteur (m) d'où partent les projectiles, et distance devant le joueur.
const HAUTEUR_TIR: float = 1.1
const DISTANCE_TIR: float = 0.7
# La Traversée : l'ennemi traversé est cherché dans ce cône devant soi (en degrés), et on
# atterrit à cette distance (m) au-delà de son bord.
const ANGLE_TRAVERSEE: float = 120.0
const DISTANCE_DERRIERE: float = 0.9
# La Danse des ombres : un ennemi est marqué quand la ruée passe à moins de cette distance (m) de
# son bord ; la marque est plantée à cette hauteur (m) sur lui.
const DISTANCE_MARQUE: float = 0.9
const HAUTEUR_MARQUE: float = 1.0
# Tourbillon de vent : l'attraction commence après ce temps de charge (s), pour ne pas tirer
# les ennemis à chaque coup du combo ; elle s'arrête à cette distance (m) du joueur.
const DEBUT_ATTRACTION: float = 0.15
const DISTANCE_MIN_ATTRACTION: float = 1.3
# Aide à la visée de l'attaque chargée (comme celle des commandes tactiles) : portée minimale,
# part de la portée du tir, et poussée du joystick au-delà de laquelle on vise soi-même.
const PORTEE_VISEE_CHARGEE: float = 7.0
const PART_PORTEE_TIR: float = 0.85
const SEUIL_DIRECTION_VISEE: float = 0.2

## L'arme utilisée si rien n'a été choisi chez le maître d'armes.
@export var arme: Arme
## La liste des armes, pour retrouver celle choisie chez le maître d'armes.
@export var catalogue: CatalogueArmes

# L'arme d'origine (le fichier), gardée pour la progression et la sauvegarde.
# « arme », elle, devient une copie que la partie peut modifier (bonus d'éléments).
var arme_originale: Arme = null

var etat: Etat = Etat.LIBRE
var attaque_en_cours: Attaque = null
# La partie du set de l'attaque en cours, et sa place dans le combo (1, 2, 3 ; 0 hors combo).
# Les objets en ont besoin (ex. « le 3e coup du combo enflamme »).
var partie_en_cours: Arme.Partie = Arme.Partie.COMBO
var numero_coup: int = 0
var temps_dans_etat: float = 0.0
# Numéro du prochain coup du combo (0 = premier coup).
var index_combo: int = 0
var temps_depuis_attaque: float = 0.0
# Vrai si l'attaque en cours peut être enchaînée tout de suite avec la suivante.
var peut_enchainer: bool = false
# Vrai si le joueur a appuyé sur « attaque » pendant une attaque (on s'en souvient).
var demande_suivante: bool = false
var en_charge: bool = false
var charge: float = 0.0
var recharge_speciale: float = 0.0
# Spéciale qui se recharge en coups (la Potion, étape 214) : coups de l'arme qui touchent un
# ennemi qu'il faut encore donner avant qu'elle soit prête (0 = prête).
var coups_avant_speciale: int = 0
# Les cibles déjà touchées par la frappe en cours (une seule fois chacune).
var cibles_touchees: Array[Node3D] = []
# La frappe en cours (0, puis 1... pour un coup à plusieurs frappes, ex. la Double entaille).
var frappe_en_cours: int = 0
# Vrai dès que l'attaque en cours a touché quelque chose (même lors d'une frappe précédente).
var attaque_a_touche: bool = false
# Les dégâts de l'attaque en cours sont multipliés par ce nombre (objets : la Force...).
var multiplicateur_degats: float = 1.0
# La Traversée (un coup qui roule à travers un ennemi) : en cours ?, direction et longueur de
# la roulade, et les corps qu'on traverse (exceptions de collision, à retirer à la fin).
var traversee_en_cours: bool = false
var direction_traversee: Vector3 = Vector3.ZERO
var distance_traversee: float = 0.0
var corps_traverses: Array[PhysicsBody3D] = []
# L'ennemi visé par la Traversée en cours (la Danse des ombres se retourne vers lui à la fin).
var cible_traversee: Node3D = null
# La Danse des ombres (une ruée qui traverse tout, réglage « Traverse Tout ») : les ennemis déjà
# marqués pendant la ruée, le « lancer » partagé par leurs marques (une seule utilisation de
# l'arme comptée), et la fumée laissée derrière soi.
var ennemis_marques: Array[Node3D] = []
var lancer_marques: Dictionary = {}
var trainee_traversee: CPUParticles3D = null
# Vrai pendant cette ruée : le héros devient une ombre (le joueur pose un voile sombre).
var en_ombre: bool = false
# La Substitution (spéciale de l'arme de jet) : l'attaque qui l'a préparée (sa bûche, ses dégâts),
# et la force de ses dégâts (les objets du joueur, comme pour une autre attaque). Voir Substitution.
var attaque_substitution: Attaque = null
var multiplicateur_substitution: float = 1.0
var materiau_lame := StandardMaterial3D.new()
# Vrai quand le héros a un modèle 3D qui tient sa propre arme : la lame n'est plus
# qu'une traînée lumineuse, visible seulement quand le coup balaie ou pendant la charge.
var lame_en_trainee: bool = false

# « @onready » : la valeur est récupérée quand le nœud est prêt.
# get_parent() : le nœud au-dessus de nous dans l'arbre de la scène (le Joueur).
@onready var joueur: Joueur = get_parent() as Joueur
# « $Nom » : raccourci pour trouver un nœud enfant par son nom.
@onready var pivot_epee: Node3D = $PivotEpee
@onready var lame: MeshInstance3D = $PivotEpee/Lame
@onready var visuel_arc: VisuelArc = $VisuelArc


func _ready() -> void:
	# L'arme choisie chez le maître d'armes (sauvegardée), sinon celle de la scène.
	if catalogue != null and not catalogue.armes.is_empty():
		arme = Progression.arme_choisie(catalogue)
	arme_originale = arme
	charger_arme()
	lame.material_override = materiau_lame
	pivot_epee.rotation.y = deg_to_rad(ANGLE_REPOS)


# Change d'arme (choix chez le maître d'armes) : le joueur du hub peut l'essayer tout de suite.
func equiper_arme(nouvelle_arme: Arme) -> void:
	interrompre()
	arme_originale = nouvelle_arme
	recharge_speciale = 0.0
	charger_arme()


# La forme de l'arme tenue en main (une longue lame pour l'épée, un kunai pour l'arme de jet).
func _appliquer_apparence() -> void:
	var forme := BoxMesh.new()
	forme.size = arme.taille_lame
	lame.mesh = forme
	# La lame part de la main : son centre est à la moitié de sa longueur, devant.
	lame.position.z = -(arme.taille_lame.z / 2.0 + 0.3)


# Prépare l'arme utilisée : une copie de l'arme d'origine, avec le combo choisi
# chez le maître d'armes. On travaille sur une copie : les bonus de la partie la
# modifient sans toucher au fichier d'origine (tout repart de zéro à la partie suivante).
func charger_arme() -> void:
	if arme_originale == null:
		return
	arme = arme_originale.copier()
	# La spéciale choisie chez le maître d'armes (sinon celle de base : l'Estoc pour l'épée).
	arme.equiper_speciale(arme_originale.speciale_choisie())
	coups_avant_speciale = 0
	var combo: Array[Attaque] = []
	for attaque in Progression.combo_choisi(arme_originale):
		combo.append(attaque.copier())
	if not combo.is_empty():
		arme.combo = combo
	index_combo = 0
	_appliquer_apparence()
	arme_chargee.emit(arme)


func _physics_process(delta: float) -> void:
	if arme == null:
		return
	recharge_speciale = maxf(recharge_speciale - delta, 0.0)
	# Pendant une roulade ou une fois mort, on ignore les boutons d'attaque.
	if joueur.peut_agir():
		_lire_commandes(delta)
	else:
		en_charge = false
	_avancer_attaque(delta)
	_mettre_a_jour_visuel()


func _lire_commandes(delta: float) -> void:
	# Attaque spéciale (étape 248) : à tout moment, dès que sa recharge est finie. Elle coupe
	# net le coup en cours (combo, attaque chargée, même avant qu'il ait frappé) et la fin
	# d'un sort.
	if Input.is_action_just_pressed("attaque_speciale"):
		if _speciale_prete():
			_lancer_speciale()
			return
		if coups_avant_speciale > 0:
			# Une spéciale qui se recharge en coups (la Potion) : on rappelle combien il en manque.
			var texte := "Encore %d coup%s" % [coups_avant_speciale, "s" if coups_avant_speciale > 1 else ""]
			ChiffreDegats.afficher_texte(joueur, texte, COULEUR_RAPPEL)

	if Input.is_action_just_pressed("attaque"):
		if etat == Etat.LIBRE:
			# On commence à « charger ». C'est au relâchement qu'on saura si
			# c'était un appui court (combo) ou un appui long (attaque chargée).
			en_charge = true
			charge = 0.0
			# Trop longtemps sans attaquer : le combo repart du premier coup.
			if temps_depuis_attaque > arme.delai_enchainement:
				index_combo = 0
		else:
			# Appui pendant une attaque : on s'en souvient pour enchaîner ensuite.
			demande_suivante = true

	if en_charge:
		charge += delta * joueur.facteur_vitesse_attaque
		if not Input.is_action_pressed("attaque"):
			# Le bouton vient d'être relâché.
			en_charge = false
			if charge >= _duree_charge() and arme.attaque_chargee != null:
				index_combo = 0
				_viser_pour_la_chargee(arme.attaque_chargee)
				_lancer(arme.attaque_chargee, false, Arme.Partie.CHARGEE)
			else:
				_lancer_coup_du_combo()
	if en_charge:
		_attirer_pendant_charge()


# Tourbillon de vent (étape 160) : pendant qu'on charge l'attaque chargée (bouton maintenu un
# peu, pas un simple appui du combo), les ennemis proches glissent vers le joueur.
func _attirer_pendant_charge() -> void:
	var chargee := arme.attaque_chargee
	if chargee == null or chargee.attraction_pendant_charge <= 0.0 or charge < DEBUT_ATTRACTION:
		return
	for noeud in get_tree().get_nodes_in_group(GROUPE_CIBLES):
		var ennemi := noeud as Ennemi
		if ennemi == null or not ennemi.peut_etre_touche():
			continue
		var vers_joueur := joueur.global_position - ennemi.global_position
		vers_joueur.y = 0.0
		var distance := vers_joueur.length()
		# Trop loin, ou déjà tout près du joueur : on ne le tire pas.
		if distance > chargee.rayon_attraction_charge or distance < DISTANCE_MIN_ATTRACTION:
			continue
		var vitesse := chargee.attraction_pendant_charge * (1.0 - ennemi.resistance_recul)
		# (Sans effacer un recul plus fort, s'il vient d'être frappé.)
		if ennemi.recul.length() < vitesse:
			ennemi.recul = vers_joueur / distance * vitesse


# Aide à la visée (étape 248, écran tactile) : une attaque chargée qui lance un projectile (le
# Kunai explosif de l'arme de jet) part vers l'ennemi le plus proche quand on la lâche, si on ne
# dirige pas le héros à ce moment-là (pendant la charge, il a pu se tourner en marchant).
func _viser_pour_la_chargee(attaque: Attaque) -> void:
	if not Options.aide_visee or not Ecran.tactile or attaque.scene_projectile == null:
		return
	if joueur.direction_commandes().length() > SEUIL_DIRECTION_VISEE:
		return
	joueur.viser_ennemi_proche(maxf(PORTEE_VISEE_CHARGEE, attaque.portee_projectile * PART_PORTEE_TIR))


func _speciale_prete() -> bool:
	return recharge_speciale <= 0.0 and coups_avant_speciale <= 0 and arme.attaque_speciale != null


func _lancer_speciale() -> void:
	en_charge = false
	demande_suivante = false
	index_combo = 0
	# Une Traversée en cours (Danse des ombres du combo) est rangée : invulnérabilité et
	# collisions redeviennent normales avant que la spéciale parte.
	_finir_traversee()
	# Recharge en coups qui touchent (la Potion) ou en secondes (l'Estoc...).
	if arme.coups_recharge_speciale > 0:
		coups_avant_speciale = _coups_recharge_speciale()
	else:
		recharge_speciale = _duree_recharge_speciale()
	# Si un coup du combo se terminait, on le coupe net (comme la roulade).
	joueur.elan = Vector3.ZERO
	joueur.peut_tourner = true
	_lancer(arme.attaque_speciale, false, Arme.Partie.SPECIALE)


func _lancer_coup_du_combo() -> void:
	if arme.combo.is_empty():
		return
	# « % » donne le reste de la division : après le dernier coup, on revient à 0.
	index_combo = index_combo % arme.combo.size()
	var attaque: Attaque = arme.combo[index_combo]
	numero_coup = index_combo + 1
	index_combo = (index_combo + 1) % arme.combo.size()
	# On peut enchaîner rapidement, sauf après le dernier coup du combo.
	_lancer(attaque, index_combo != 0, Arme.Partie.COMBO)


func _lancer(attaque: Attaque, enchainable: bool, partie: Arme.Partie) -> void:
	Statistiques.noter_attaque_lancee(partie)
	partie_en_cours = partie
	if partie != Arme.Partie.COMBO:
		numero_coup = 0
	attaque_en_cours = attaque
	peut_enchainer = enchainable
	demande_suivante = false
	cibles_touchees.clear()
	frappe_en_cours = 0
	attaque_a_touche = false
	# Les objets du joueur peuvent renforcer toute cette attaque (ex. la Force). Une attaque
	# sans dégâts (la Potion) ne dépense pas la Force.
	multiplicateur_degats = 1.0
	if attaque.degats > 0.0:
		multiplicateur_degats = Objet.multiplicateur_attaque_lancee(joueur, false)
	joueur.facteur_vitesse = attaque.facteur_deplacement
	_changer_etat(Etat.PREPARATION)
	attaque_lancee.emit(attaque)
	if attaque.traverse_la_cible:
		_commencer_traversee(attaque)


func _changer_etat(nouvel_etat: Etat) -> void:
	etat = nouvel_etat
	temps_dans_etat = 0.0


func _avancer_attaque(delta: float) -> void:
	if etat == Etat.LIBRE:
		temps_depuis_attaque += delta
		return
	# Une vitesse d'attaque plus grande (sort Surcharge, Transformateur...) fait passer les
	# phases plus vite.
	var vitesse_attaque := joueur.facteur_vitesse_attaque
	# Le bonus général « Cadence » accélère les coups du combo.
	if partie_en_cours == Arme.Partie.COMBO:
		vitesse_attaque *= 1.0 + joueur.bonus_vitesse_combo
	temps_dans_etat += delta * vitesse_attaque
	var attaque := attaque_en_cours
	match etat:
		Etat.PREPARATION:
			if traversee_en_cours:
				_rouler_pendant_traversee(attaque, vitesse_attaque)
			if temps_dans_etat >= attaque.duree_preparation:
				if traversee_en_cours:
					_retourner_apres_traversee()
				# Le coup part : on fige l'orientation pendant qu'il frappe.
				joueur.peut_tourner = false
				_changer_etat(Etat.ACTIVE)
				frappe_lancee.emit(attaque, partie_en_cours, numero_coup)
				# La Potion : soin, statuts sur le joueur, zone sous ses pieds.
				_effets_sur_le_lanceur(attaque)
				# Un éclair sur les ennemis déjà marqués (Tourbillon de foudre).
				if attaque.element_eclair != null:
					_frapper_les_ennemis_marques(attaque.element_eclair)
				# Une attaque à distance part une seule fois, au début du coup.
				if attaque.scene_projectile != null:
					_lancer_projectiles(attaque)
				if attaque.scene_posee != null:
					_poser_objet(attaque)
		Etat.ACTIVE:
			if attaque.avancee != 0.0:
				# Vitesse = distance / temps : on parcourt « avancee » mètres pendant le coup
				# (négative : on recule, ex. la Retraite tranchante).
				# (× vitesse d'attaque : le coup va plus vite mais parcourt la même distance.)
				var vitesse_elan := attaque.avancee / maxf(attaque.duree_active, 0.01) * vitesse_attaque
				joueur.elan = joueur.direction_regard() * vitesse_elan
			if attaque.est_au_corps_a_corps():
				_passer_a_la_frappe_suivante(attaque)
				_toucher_les_cibles()
			if temps_dans_etat >= attaque.duree_active:
				joueur.elan = Vector3.ZERO
				joueur.peut_tourner = true
				_finir_traversee()
				_changer_etat(Etat.RECUPERATION)
		Etat.RECUPERATION:
			if demande_suivante and peut_enchainer:
				_lancer_coup_du_combo()
			elif temps_dans_etat >= attaque.duree_recuperation:
				_terminer_attaque()


func _terminer_attaque() -> void:
	_finir_traversee()
	_changer_etat(Etat.LIBRE)
	attaque_en_cours = null
	joueur.facteur_vitesse = 1.0
	temps_depuis_attaque = 0.0
	if demande_suivante:
		demande_suivante = false
		_lancer_coup_du_combo()


# Un coup à plusieurs frappes (la Double entaille) : le moment où il touche est coupé en
# parts égales. À chaque nouvelle frappe, les cibles peuvent être touchées à nouveau.
func _passer_a_la_frappe_suivante(attaque: Attaque) -> void:
	var frappes := maxi(attaque.nombre_frappes, 1)
	var frappe := mini(int(_progression(attaque.duree_active) * frappes), frappes - 1)
	if frappe != frappe_en_cours:
		frappe_en_cours = frappe
		cibles_touchees.clear()


func _toucher_les_cibles() -> void:
	# Un coup sans portée (la Potion seule) ne frappe personne.
	if attaque_en_cours.portee <= 0.0:
		return
	var direction := joueur.direction_regard()
	# La zone peut être agrandie par un statut du joueur (Surcharge : × 2).
	var echelle := _echelle_zone()
	# Une attaque qui dissipe les projectiles ennemis (réglage « Annule Projectiles »).
	if attaque_en_cours.annule_projectiles:
		attaque_en_cours.annuler_projectiles(joueur, direction, &"joueur", echelle)
	for cible in attaque_en_cours.trouver_cibles(joueur, direction, GROUPE_CIBLES, echelle):
		# Chaque cible n'est touchée qu'une fois par attaque.
		if cible in cibles_touchees:
			continue
		# Première cible touchée par cette attaque, pendant une partie : l'arme
		# compte une utilisation de plus (le mannequin du hub ne compte pas).
		if not attaque_a_touche and Jeu.en_partie and cible is Ennemi:
			Progression.ajouter_utilisation(arme_originale)
			Statistiques.noter_utilisation_arme()
		# Le Tourbillon de feu (et toute attaque réglée ainsi) laisse une zone au sol,
		# mais seulement s'il touche (au premier ennemi ou mannequin touché).
		if not attaque_a_touche and attaque_en_cours.laisse_zone_element:
			_laisser_zones(attaque_en_cours)
		attaque_a_touche = true
		cibles_touchees.append(cible)
		# Si la cible sait recevoir un coup, on le lui envoie (après passage par nos objets).
		if cible.has_method("recevoir_coup"):
			var vers_cible := cible.global_position - joueur.global_position
			var coup := attaque_en_cours.creer_coup(joueur, vers_cible)
			coup.degats *= multiplicateur_degats
			joueur.preparer_coup(coup, partie_en_cours, numero_coup)
			cible.call("recevoir_coup", coup)
	# Les tornades de feu dans la zone sont poussées comme les ennemis (une fois par attaque).
	for tornade in attaque_en_cours.trouver_cibles(joueur, direction, TornadeFeu.GROUPE, echelle):
		if not tornade in cibles_touchees:
			cibles_touchees.append(tornade)
			(tornade as TornadeFeu).pousser(joueur, attaque_en_cours, partie_en_cours, numero_coup)
	# Les effets au sol qu'on peut frapper : les murs de glace de la Valseuse de givre (étape 253,
	# 3 coups les brisent), les mares de lave du Serpent des braises (étape 254, l'eau les durcit).
	var groupe_frappables := FrappeAuSol.GROUPE_FRAPPABLES
	for effet in attaque_en_cours.trouver_cibles(joueur, direction, groupe_frappables, echelle):
		if not effet in cibles_touchees:
			cibles_touchees.append(effet)
			effet.call("frapper", attaque_en_cours)


# Lance les projectiles de l'attaque (en éventail s'il y en a plusieurs).
func _lancer_projectiles(attaque: Attaque) -> void:
	# Un « lancer » partagé par tous les projectiles de ce coup : l'arme ne compte
	# qu'une utilisation, même si plusieurs projectiles touchent, et un ennemi touché par
	# plusieurs d'entre eux ne reçoit qu'une fois les effets (statuts, cumuls, objets).
	var lancer := {"compte": false}
	var depart := joueur.global_position + Vector3(0.0, HAUTEUR_TIR, 0.0)
	for direction in attaque.directions_projectiles(joueur.direction_regard()):
		var projectile := attaque.scene_projectile.instantiate() as Projectile
		_preparer_projectile(projectile, attaque, lancer)
		projectile.direction = direction
		# On l'ajoute à la salle (pas au joueur : il ne doit pas suivre ses mouvements).
		joueur.get_parent().add_child(projectile)
		projectile.global_position = depart + direction * DISTANCE_TIR
		projectile.reset_physics_interpolation()


# Laisse au sol, autour du joueur, la zone de chaque élément de l'attaque qui en a une
# (ex. le feu : une zone qui brûle les ennemis qui s'y trouvent).
# « duree » : combien de temps elle reste (0 = la durée normale de la zone).
func _laisser_zones(attaque: Attaque, duree: float = 0.0) -> void:
	for element in attaque.elements:
		# Un élément retiré de l'arme (le feu avec le Blaster) ne laisse plus sa zone.
		if element.scene_zone == null or element in joueur.elements_retires_de_l_arme:
			continue
		var zone := element.scene_zone.instantiate() as ZoneElement
		zone.element = element
		zone.source = joueur
		if duree > 0.0:
			zone.duree = duree
		joueur.get_parent().add_child(zone)
		zone.global_position = Vector3(joueur.global_position.x, 0.02, joueur.global_position.z)


# Pose l'objet de l'attaque (un piège...) aux pieds du joueur.
func _poser_objet(attaque: Attaque) -> void:
	var objet := attaque.scene_posee.instantiate() as Projectile
	_preparer_projectile(objet, attaque, {"compte": false})
	joueur.get_parent().add_child(objet)
	objet.global_position = joueur.global_position
	objet.reset_physics_interpolation()


func _preparer_projectile(projectile: Projectile, attaque: Attaque, lancer: Dictionary) -> void:
	# Pendant la Surcharge, les projectiles (et les pièges) de l'arme sont 2 fois plus gros :
	# leur forme de collision grandit avec eux.
	projectile.scale = Vector3.ONE * _echelle_zone()
	projectile.attaque = attaque
	projectile.source = joueur
	projectile.groupe_cibles = GROUPE_CIBLES
	projectile.partie = partie_en_cours
	projectile.numero = numero_coup
	projectile.multiplicateur_degats = multiplicateur_degats
	# bind() : quand le projectile appellera cette fonction avec la cible touchée,
	# elle recevra aussi « lancer » (pour ne compter qu'une utilisation par lancer).
	projectile.quand_cible_touchee = _quand_projectile_touche.bind(lancer)
	# Le projectile garde aussi le lancer : un ennemi touché par plusieurs projectiles de ce coup
	# ne reçoit ses effets (statuts, cumuls, objets) qu'une fois (étape 247).
	projectile.lancer = lancer


# Un de nos projectiles a touché une cible : la première fois, pendant une partie,
# l'arme compte une utilisation de plus (comme un coup d'épée qui touche).
func _quand_projectile_touche(cible: Node3D, lancer: Dictionary) -> void:
	if lancer["compte"] or not Jeu.en_partie or not (cible is Ennemi):
		return
	lancer["compte"] = true
	Progression.ajouter_utilisation(arme_originale)
	Statistiques.noter_utilisation_arme()


# Un de nos coups vient de toucher un ennemi (appelé par le joueur, même si le coup l'a vaincu).
# Une spéciale réglée ainsi (« Recharge Rendue Si Victoire », ex. l'Estoc de foudre) qui
# achève l'ennemi est prête aussitôt.
func quand_coup_porte(ennemi: Ennemi, coup: Coup) -> void:
	compter_coup_pour_la_speciale(coup)
	if coup.partie != Arme.Partie.SPECIALE or coup.attaque == null:
		return
	if not coup.attaque.recharge_rendue_si_victoire or ennemi.etat != Ennemi.Etat.MORT:
		return
	if recharge_speciale > 0.0:
		recharge_speciale = 0.0
		ChiffreDegats.afficher_texte(joueur, "Spéciale prête !", coup.attaque.couleur_affichee())


# Une spéciale qui se recharge en coups (la Potion) : chaque coup de l'arme (combo ou attaque
# chargée, projectiles compris) qui touche un ennemi la rapproche d'être prête. (Appelée aussi
# par le mannequin du hub.)
func compter_coup_pour_la_speciale(coup: Coup) -> void:
	if coups_avant_speciale <= 0:
		return
	if coup.partie != Arme.Partie.COMBO and coup.partie != Arme.Partie.CHARGEE:
		return
	coups_avant_speciale -= 1
	if coups_avant_speciale == 0 and arme.attaque_speciale != null:
		var speciale := arme.attaque_speciale
		ChiffreDegats.afficher_texte(joueur, "%s prête !" % speciale.nom, speciale.couleur_affichee())


# Ce que fait au joueur une attaque réglée pour cela (la Potion, étapes 214-215), au moment où
# elle part : des points de vie rendus, des statuts posés sur lui (Régénération, Célérité...),
# et la zone de ses éléments sous ses pieds (Potion de feu).
func _effets_sur_le_lanceur(attaque: Attaque) -> void:
	if attaque.soin_lanceur > 0.0:
		var rendu := joueur.soigner(attaque.soin_lanceur)
		if rendu > 0.0:
			ChiffreDegats.afficher(joueur, rendu, COULEUR_SOIN)
		EffetPonctuel.creer(
			LanceurSort.SCENE_ECLAT_LANCER, joueur.get_parent(),
			joueur.global_position + Vector3(0.0, 1.0, 0.0), 1.5, COULEUR_SOIN
		)
	for statut in attaque.statuts_lanceur:
		if statut != null:
			joueur.statuts.appliquer(statut, joueur)
	if attaque.duree_zone_lanceur > 0.0:
		_laisser_zones(attaque, attaque.duree_zone_lanceur)
	# Substitution : le joueur est prêt à esquiver le prochain coup (voir Substitution.tenter).
	if attaque.statut_substitution != null:
		attaque_substitution = attaque
		multiplicateur_substitution = multiplicateur_degats
		joueur.statuts.appliquer(attaque.statut_substitution, joueur)


# Un éclair tombe du ciel sur chaque ennemi qui porte déjà l'élément (à n'importe quelle
# distance) et lui en pose 1 cumul de plus (ex. le Tourbillon de foudre).
func _frapper_les_ennemis_marques(element: Element) -> void:
	if element.statut == null:
		return
	for noeud in joueur.get_tree().get_nodes_in_group(GROUPE_CIBLES):
		var ennemi := noeud as Ennemi
		if ennemi == null or ennemi.statuts.cumuls_de(element.statut) <= 0:
			continue
		ennemi.appliquer_element(element, joueur)
		var pied := ennemi.global_position
		TraitLumineux.eclair(
			ennemi.get_parent(), pied + Vector3(0.0, 7.0, 0.0), pied + Vector3(0.0, 0.3, 0.0),
			element.couleur
		)


# Le saut périlleux du coup en cours (réglage « Saut Perilleux » de l'attaque, ex. le Parchemin
# explosif) : de 0 (il commence) à 1 (il retombe), ou -1 s'il n'y en a pas en ce moment.
# Lu par le joueur pour faire tourner son modèle.
func avancee_saut_perilleux() -> float:
	if etat != Etat.ACTIVE or attaque_en_cours == null or not attaque_en_cours.saut_perilleux:
		return -1.0
	return _progression(attaque_en_cours.duree_active)


# De 0 (vient d'être lancée) à 1 (prête) : la recharge de l'attaque spéciale, pour l'affichage.
func progression_recharge_speciale() -> float:
	if arme == null:
		return 1.0
	if arme.coups_recharge_speciale > 0:
		return clampf(1.0 - float(coups_avant_speciale) / _coups_recharge_speciale(), 0.0, 1.0)
	if arme.recharge_speciale <= 0.0:
		return 1.0
	return clampf(1.0 - recharge_speciale / _duree_recharge_speciale(), 0.0, 1.0)


# La recharge de la spéciale, raccourcie par les bonus généraux « recharge ».
# Le temps qu'il faut maintenir le bouton (plus court avec le bonus « Charge rapide »).
func _duree_charge() -> float:
	return arme.duree_charge * joueur.facteur_charge


func _duree_recharge_speciale() -> float:
	return arme.recharge_speciale * joueur.facteur_recharge


# Les coups qui touchent nécessaires (la Potion : 25), moins avec les bonus « recharge ».
func _coups_recharge_speciale() -> int:
	return maxi(ceili(arme.coups_recharge_speciale * joueur.facteur_recharge), 1)


# Distance de tir du combo (0 pour une arme de corps à corps) : sert à l'aide à la visée.
func portee_de_tir() -> float:
	if arme == null or arme.combo.is_empty() or arme.combo[0].scene_projectile == null:
		return 0.0
	return arme.combo[0].portee_projectile


func _mettre_a_jour_visuel() -> void:
	# La lame chauffe (devient orange) pendant la charge.
	var progression_charge := 0.0
	if en_charge:
		progression_charge = clampf(charge / maxf(_duree_charge(), 0.01), 0.0, 1.0)
	# Au repos, la lame prend la couleur de l'élément du combo (s'il y en a un, même sur un
	# seul de ses coups : le dernier élément ajouté).
	var couleur_repos := arme.couleur_lame
	var elements_combo := arme.elements_de_la_partie(Arme.Partie.COMBO)
	if not elements_combo.is_empty():
		couleur_repos = arme.couleur_lame.lerp(elements_combo.back().couleur, 0.7)
	materiau_lame.albedo_color = couleur_repos.lerp(COULEUR_CHARGE, progression_charge)
	if lame_en_trainee:
		materiau_lame.albedo_color.a = 0.45
		lame.visible = en_charge or etat == Etat.ACTIVE

	# La zone au sol (seulement pour les coups au corps à corps) : celle de l'attaque
	# chargée quand elle est prête, celle du coup en cours pendant qu'il frappe.
	# Pendant la Surcharge : zone 2 fois plus grande, et elle s'illumine de petits éclairs
	# quand le coup frappe. La lame (ou sa traînée) s'allonge aussi pendant l'attaque.
	var echelle := _echelle_zone()
	var chargee := arme.attaque_chargee
	var charge_prete := en_charge and progression_charge >= 1.0 and chargee != null
	var coup_actif := (
		not charge_prete and etat == Etat.ACTIVE and attaque_en_cours.est_au_corps_a_corps()
	)
	visuel_arc.electrifier(_couleur_eclairs_zone() if coup_actif else Color.TRANSPARENT)
	if charge_prete:
		if chargee.est_au_corps_a_corps():
			visuel_arc.montrer(chargee, 0.15, false, echelle)
		else:
			visuel_arc.cacher()
	elif coup_actif:
		visuel_arc.montrer(attaque_en_cours, 0.45, false, echelle)
	else:
		visuel_arc.cacher()
	var echelle_lame := echelle if attaque_en_cours != null or en_charge else 1.0
	pivot_epee.scale = Vector3(echelle_lame, 1.0, echelle_lame)

	# L'épée : au repos sur le côté, puis elle balaie l'arc de l'attaque.
	var angle_epee := deg_to_rad(ANGLE_REPOS)
	if attaque_en_cours != null:
		var demi_angle := deg_to_rad(attaque_en_cours.angle) / 2.0
		var debut := demi_angle
		var fin := -demi_angle
		if attaque_en_cours.balayage_inverse:
			debut = -demi_angle
			fin = demi_angle
		match etat:
			Etat.PREPARATION:
				var avancement := _progression(attaque_en_cours.duree_preparation)
				angle_epee = lerpf(deg_to_rad(ANGLE_REPOS), debut, avancement)
			Etat.ACTIVE:
				# Plusieurs frappes : la lame fait l'aller, puis le retour...
				var frappes := maxi(attaque_en_cours.nombre_frappes, 1)
				var part := _progression(attaque_en_cours.duree_active) * frappes
				var frappe := mini(int(part), frappes - 1)
				if frappe % 2 == 0:
					angle_epee = lerpf(debut, fin, part - frappe)
				else:
					angle_epee = lerpf(fin, debut, part - frappe)
			Etat.RECUPERATION:
				# Après un nombre pair de frappes, la lame est revenue à son point de départ.
				angle_epee = fin if maxi(attaque_en_cours.nombre_frappes, 1) % 2 == 1 else debut
	pivot_epee.rotation.y = angle_epee


# La taille de la zone des coups de l'arme : 1 = normale ; × facteur_zone_coups des statuts
# du joueur (2 pendant la Surcharge, étape 209).
func _echelle_zone() -> float:
	return joueur.statuts.produit(&"facteur_zone_coups")


# La couleur des petits éclairs sur la zone des coups : celle du premier statut du joueur qui
# en demande (Statut.eclairs_zone_coups : la Surcharge) ; transparente sinon (pas d'éclairs).
func _couleur_eclairs_zone() -> Color:
	for valeur in joueur.statuts.actifs.values():
		var statut := (valeur as Statuts.StatutActif).statut
		if statut.eclairs_zone_coups:
			return Color(statut.couleur, 1.0)
	return Color.TRANSPARENT


# Le héros a un modèle 3D qui tient sa propre arme : la lame devient une traînée lumineuse
# (transparente, sans ombre), qu'on ne voit que pendant le coup ou la charge.
func passer_lame_en_trainee() -> void:
	lame_en_trainee = true
	materiau_lame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_lame.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lame.visible = false


# Vrai si on peut couper l'attaque en cours (pour une roulade) :
# quand on n'attaque pas, ou pendant la récupération. Pas pendant que le coup part.
func peut_etre_interrompu() -> bool:
	return etat == Etat.LIBRE or etat == Etat.RECUPERATION


# Arrête net l'attaque en cours, sans enchaîner (roulade, mort).
func interrompre() -> void:
	# Une spéciale coupée AVANT de frapper (une roulade pendant sa préparation) est rendue :
	# sinon la Potion, par exemple, serait perdue pour 2 minutes sans avoir soigné.
	if etat == Etat.PREPARATION and partie_en_cours == Arme.Partie.SPECIALE:
		recharge_speciale = 0.0
		coups_avant_speciale = 0
	en_charge = false
	demande_suivante = false
	joueur.elan = Vector3.ZERO
	joueur.peut_tourner = true
	if etat != Etat.LIBRE:
		_terminer_attaque()


# Où en est-on de l'état actuel : 0 = au début, 1 = à la fin.
func _progression(duree: float) -> float:
	return clampf(temps_dans_etat / maxf(duree, 0.001), 0.0, 1.0)


# --- La Traversée (réglage « Traverse La Cible » d'une attaque) ---

# Début du coup : on choisit l'ennemi à traverser (le plus proche devant soi), on se tourne
# vers lui, on devient invulnérable et on ne se cogne plus aux ennemis.
func _commencer_traversee(attaque: Attaque) -> void:
	# Par sécurité : une traversée précédente mal terminée est d'abord rangée.
	_finir_traversee()
	var devant := joueur.direction_regard()
	devant.y = 0.0
	direction_traversee = devant.normalized()
	distance_traversee = attaque.roulade_sans_cible
	var cible := _ennemi_a_traverser(attaque.portee_traversee)
	# Danse des ombres (étape 248) : personne devant ? L'ennemi le plus proche, où qu'il soit.
	if cible == null and attaque.traverse_tout:
		cible = _ennemi_a_traverser(attaque.portee_traversee, 360.0)
	cible_traversee = cible
	if cible != null:
		var vers_cible := cible.global_position - joueur.global_position
		vers_cible.y = 0.0
		direction_traversee = vers_cible.normalized()
		# On atterrit au-delà de l'ennemi : son centre, puis son rayon, puis un peu plus.
		distance_traversee = vers_cible.length() + _rayon_au_sol(cible) + DISTANCE_DERRIERE
	# Danse des ombres : toujours la même longueur, à travers tous les ennemis du chemin.
	if attaque.traverse_tout:
		distance_traversee = attaque.roulade_sans_cible
	joueur.rotation.y = atan2(-direction_traversee.x, -direction_traversee.z)
	joueur.peut_tourner = false
	joueur.invulnerable = true
	traversee_en_cours = true
	ennemis_marques.clear()
	lancer_marques = {"compte": false}
	en_ombre = attaque.traverse_tout
	_allumer_la_trainee_de_traversee(attaque)
	# Les « exceptions de collision » : le joueur et les ennemis se traversent (dans les deux
	# sens). Les murs, eux, arrêtent toujours la roulade.
	for noeud in joueur.get_tree().get_nodes_in_group(GROUPE_CIBLES):
		var corps := noeud as PhysicsBody3D
		if corps != null:
			joueur.add_collision_exception_with(corps)
			corps.add_collision_exception_with(joueur)
			corps_traverses.append(corps)


# Pendant la préparation du coup : la roulade (le corps fait un tour vers l'avant).
# Vitesse = distance / temps (× vitesse d'attaque : plus rapide, même distance).
func _rouler_pendant_traversee(attaque: Attaque, vitesse_attaque: float) -> void:
	var duree := maxf(attaque.duree_preparation, 0.01)
	joueur.elan = direction_traversee * (distance_traversee / duree * vitesse_attaque)
	# La Danse des ombres ne culbute pas (une ruée) : elle marque les ennemis qu'elle frôle.
	if attaque.traverse_tout:
		if attaque.scene_marque != null:
			_planter_les_marques(attaque, vitesse_attaque)
		return
	joueur.corps.rotation.x = -TAU * _progression(duree)


# Fin de la roulade : on s'arrête et on se retourne vers l'ennemi traversé, pour frapper.
func _retourner_apres_traversee() -> void:
	joueur.elan = Vector3.ZERO
	joueur.corps.rotation.x = 0.0
	# Danse des ombres (étape 248) : après la ruée, le héros se tourne vers sa cible (là où elle
	# est maintenant ; sans cible, il garde la direction de sa ruée).
	if attaque_en_cours != null and attaque_en_cours.traverse_tout:
		if is_instance_valid(cible_traversee):
			var vers_cible := cible_traversee.global_position - joueur.global_position
			if Vector2(vers_cible.x, vers_cible.z).length() > 0.1:
				joueur.rotation.y = atan2(-vers_cible.x, -vers_cible.z)
		return
	# Regarder vers « -direction » : l'inverse de l'angle de la roulade.
	joueur.rotation.y = atan2(direction_traversee.x, direction_traversee.z)


# Fin du coup (ou coup interrompu) : on redevient vulnérable et solide.
func _finir_traversee() -> void:
	if not traversee_en_cours:
		return
	traversee_en_cours = false
	en_ombre = false
	_eteindre_la_trainee_de_traversee()
	joueur.invulnerable = false
	joueur.corps.rotation.x = 0.0
	for corps in corps_traverses:
		# is_instance_valid() : l'ennemi a peut-être été vaincu (et supprimé) entre-temps.
		if is_instance_valid(corps):
			joueur.remove_collision_exception_with(corps)
			corps.remove_collision_exception_with(joueur)
	corps_traverses.clear()


# Danse des ombres : un objet (kunai d'ombre) est planté dans chaque ennemi que la ruée frôle,
# une fois chacun. Ils explosent tous ensemble « Delai Marques » secondes après la fin de la
# ruée : chacun attend le reste de la ruée, plus ce délai.
func _planter_les_marques(attaque: Attaque, vitesse_attaque: float) -> void:
	var reste := maxf(attaque.duree_preparation - temps_dans_etat, 0.0) / maxf(vitesse_attaque, 0.01)
	for noeud in joueur.get_tree().get_nodes_in_group(GROUPE_CIBLES):
		var ennemi := noeud as Node3D
		if ennemi == null or ennemi in ennemis_marques:
			continue
		if ennemi.has_method("peut_etre_touche") and not ennemi.call("peut_etre_touche"):
			continue
		var vers := ennemi.global_position - joueur.global_position
		vers.y = 0.0
		if vers.length() > _rayon_au_sol(ennemi) + DISTANCE_MARQUE:
			continue
		ennemis_marques.append(ennemi)
		var marque := attaque.scene_marque.instantiate() as ParcheminExplosif
		if marque == null:
			continue
		_preparer_projectile(marque, attaque, lancer_marques)
		joueur.get_parent().add_child(marque)
		marque.global_position = ennemi.global_position + Vector3(0.0, HAUTEUR_MARQUE, 0.0)
		marque.reset_physics_interpolation()
		marque.planter(ennemi, reste + attaque.delai_marques)


# Les particules laissées derrière soi pendant la ruée (fumée d'ombre), s'il y en a. Elles sont
# « dans le monde » (pas attachées au joueur) : celles déjà lancées restent où elles sont.
func _allumer_la_trainee_de_traversee(attaque: Attaque) -> void:
	_eteindre_la_trainee_de_traversee()
	if attaque.scene_trainee == null:
		return
	trainee_traversee = attaque.scene_trainee.instantiate() as CPUParticles3D
	if trainee_traversee == null:
		return
	# Placée AVANT d'entrer dans l'arbre : des particules naissent dès ce moment-là.
	trainee_traversee.position = Vector3(0.0, HAUTEUR_TIR * 0.8, 0.0)
	joueur.add_child(trainee_traversee)


# Fin de la ruée : la fumée arrête d'en lancer, et disparaît quand les dernières sont éteintes.
func _eteindre_la_trainee_de_traversee() -> void:
	var trainee := trainee_traversee
	trainee_traversee = null
	if not is_instance_valid(trainee):
		return
	trainee.emitting = false
	if joueur.get_parent() == null or not is_inside_tree():
		trainee.queue_free()
		return
	trainee.reparent(joueur.get_parent())
	get_tree().create_timer(trainee.lifetime).timeout.connect(trainee.queue_free)


# L'ennemi le plus proche devant soi (dans un cône de « angle_cone » degrés, ANGLE_TRAVERSEE par
# défaut ; 360 = tout autour), à moins de « portee » m.
func _ennemi_a_traverser(portee: float, angle_cone: float = ANGLE_TRAVERSEE) -> Node3D:
	var devant := joueur.direction_regard()
	devant.y = 0.0
	devant = devant.normalized()
	var meilleur: Node3D = null
	var distance_min := portee + Attaque.RAYON_CIBLE
	for noeud in joueur.get_tree().get_nodes_in_group(GROUPE_CIBLES):
		var ennemi := noeud as Node3D
		if ennemi == null:
			continue
		# Un ennemi qu'on ne peut pas toucher (spectre intangible...) ne compte pas.
		if ennemi.has_method("peut_etre_touche") and not ennemi.call("peut_etre_touche"):
			continue
		var vers := ennemi.global_position - joueur.global_position
		vers.y = 0.0
		var distance := vers.length()
		if distance < 0.01 or distance >= distance_min:
			continue
		if rad_to_deg(devant.angle_to(vers / distance)) <= angle_cone / 2.0:
			distance_min = distance
			meilleur = ennemi
	return meilleur


# Le rayon d'un ennemi au sol, lu dans sa forme de collision (nœud « Collision ») :
# un boss est plus large, on atterrit plus loin. 0,5 m si on ne trouve rien.
func _rayon_au_sol(corps: Node3D) -> float:
	var collision := corps.get_node_or_null("Collision") as CollisionShape3D
	if collision == null or collision.shape == null:
		return 0.5
	var echelle := collision.global_transform.basis.get_scale().x
	var forme := collision.shape
	if forme is CapsuleShape3D:
		return (forme as CapsuleShape3D).radius * echelle
	if forme is SphereShape3D:
		return (forme as SphereShape3D).radius * echelle
	if forme is CylinderShape3D:
		return (forme as CylinderShape3D).radius * echelle
	if forme is BoxShape3D:
		var taille := (forme as BoxShape3D).size
		return maxf(taille.x, taille.z) / 2.0 * echelle
	return 0.5
