# combat_joueur.gd
# Gère les attaques du joueur avec l'arme équipée :
# - appui court sur « attaque » : coup suivant du combo (1, 2, 3, puis on recommence) ;
# - appui long puis relâcher : attaque chargée ;
# - bouton « attaque_speciale » : attaque spéciale, avec un temps de recharge.
# Les valeurs (dégâts, portée...) ne sont pas ici : elles sont dans le fichier
# de l'arme (donnees/armes/epee.tres). Ce script ne fait que les appliquer.
class_name CombatJoueur
extends Node3D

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
const COULEUR_LAME: Color = Color(0.8, 0.82, 0.86)
const COULEUR_CHARGE: Color = Color(1.0, 0.55, 0.1)

## L'arme équipée : un fichier de données (.tres).
@export var arme: Arme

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
# Les cibles déjà touchées par l'attaque en cours (une seule fois chacune).
var cibles_touchees: Array[Node3D] = []
var materiau_lame := StandardMaterial3D.new()

# « @onready » : la valeur est récupérée quand le nœud est prêt.
# get_parent() : le nœud au-dessus de nous dans l'arbre de la scène (le Joueur).
@onready var joueur: Joueur = get_parent() as Joueur
# « $Nom » : raccourci pour trouver un nœud enfant par son nom.
@onready var pivot_epee: Node3D = $PivotEpee
@onready var lame: MeshInstance3D = $PivotEpee/Lame
@onready var visuel_arc: VisuelArc = $VisuelArc


func _ready() -> void:
	arme_originale = arme
	charger_arme()
	lame.material_override = materiau_lame
	pivot_epee.rotation.y = deg_to_rad(ANGLE_REPOS)


# Prépare l'arme utilisée : une copie de l'arme d'origine, avec le combo choisi
# chez le maître d'armes. On travaille sur une copie : les bonus de la partie la
# modifient sans toucher au fichier d'origine (tout repart de zéro à la partie suivante).
func charger_arme() -> void:
	if arme_originale == null:
		return
	arme = arme_originale.copier()
	var combo: Array[Attaque] = []
	for attaque in Progression.combo_choisi(arme_originale):
		combo.append(attaque.copier())
	if not combo.is_empty():
		arme.combo = combo
	index_combo = 0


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
	# Attaque spéciale : seulement hors attaque, et si la recharge est finie.
	if Input.is_action_just_pressed("attaque_speciale"):
		if etat == Etat.LIBRE and recharge_speciale <= 0.0 and arme.attaque_speciale != null:
			en_charge = false
			index_combo = 0
			recharge_speciale = arme.recharge_speciale
			_lancer(arme.attaque_speciale, false, Arme.Partie.SPECIALE)
			return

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
		charge += delta
		if not Input.is_action_pressed("attaque"):
			# Le bouton vient d'être relâché.
			en_charge = false
			if charge >= arme.duree_charge and arme.attaque_chargee != null:
				index_combo = 0
				_lancer(arme.attaque_chargee, false, Arme.Partie.CHARGEE)
			else:
				_lancer_coup_du_combo()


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
	joueur.facteur_vitesse = attaque.facteur_deplacement
	_changer_etat(Etat.PREPARATION)


func _changer_etat(nouvel_etat: Etat) -> void:
	etat = nouvel_etat
	temps_dans_etat = 0.0


func _avancer_attaque(delta: float) -> void:
	if etat == Etat.LIBRE:
		temps_depuis_attaque += delta
		return
	temps_dans_etat += delta
	var attaque := attaque_en_cours
	match etat:
		Etat.PREPARATION:
			if temps_dans_etat >= attaque.duree_preparation:
				# Le coup part : on fige l'orientation pendant qu'il frappe.
				joueur.peut_tourner = false
				_changer_etat(Etat.ACTIVE)
		Etat.ACTIVE:
			if attaque.avancee > 0.0:
				# Vitesse = distance / temps : on parcourt « avancee » mètres pendant le coup.
				var vitesse_elan := attaque.avancee / maxf(attaque.duree_active, 0.01)
				joueur.elan = joueur.direction_regard() * vitesse_elan
			_toucher_les_cibles()
			if temps_dans_etat >= attaque.duree_active:
				joueur.elan = Vector3.ZERO
				joueur.peut_tourner = true
				_changer_etat(Etat.RECUPERATION)
		Etat.RECUPERATION:
			if demande_suivante and peut_enchainer:
				_lancer_coup_du_combo()
			elif temps_dans_etat >= attaque.duree_recuperation:
				_terminer_attaque()


func _terminer_attaque() -> void:
	_changer_etat(Etat.LIBRE)
	attaque_en_cours = null
	joueur.facteur_vitesse = 1.0
	temps_depuis_attaque = 0.0
	if demande_suivante:
		demande_suivante = false
		_lancer_coup_du_combo()


func _toucher_les_cibles() -> void:
	var direction := joueur.direction_regard()
	for cible in attaque_en_cours.trouver_cibles(joueur, direction, GROUPE_CIBLES):
		# Chaque cible n'est touchée qu'une fois par attaque.
		if cible in cibles_touchees:
			continue
		# Première cible touchée par cette attaque, pendant une partie : l'arme
		# compte une utilisation de plus (le mannequin du hub ne compte pas).
		if cibles_touchees.is_empty() and Jeu.en_partie and cible is Ennemi:
			Progression.ajouter_utilisation(arme_originale)
			Statistiques.noter_utilisation_arme()
		cibles_touchees.append(cible)
		# Si la cible sait recevoir un coup, on le lui envoie (après passage par nos objets).
		if cible.has_method("recevoir_coup"):
			var vers_cible := cible.global_position - joueur.global_position
			var coup := attaque_en_cours.creer_coup(joueur, vers_cible)
			joueur.preparer_coup(coup, partie_en_cours, numero_coup)
			cible.call("recevoir_coup", coup)


func _mettre_a_jour_visuel() -> void:
	# La lame chauffe (devient orange) pendant la charge.
	var progression_charge := 0.0
	if en_charge:
		progression_charge = clampf(charge / maxf(arme.duree_charge, 0.01), 0.0, 1.0)
	# Au repos, la lame prend la couleur de l'élément du combo (s'il y en a un).
	var couleur_repos := COULEUR_LAME
	if not arme.combo.is_empty() and not arme.combo[0].elements.is_empty():
		couleur_repos = COULEUR_LAME.lerp(arme.combo[0].couleur_affichee(), 0.7)
	materiau_lame.albedo_color = couleur_repos.lerp(COULEUR_CHARGE, progression_charge)

	# La zone au sol : celle de l'attaque chargée quand elle est prête,
	# celle du coup en cours pendant qu'il frappe.
	if en_charge and progression_charge >= 1.0 and arme.attaque_chargee != null:
		visuel_arc.montrer(arme.attaque_chargee, 0.15)
	elif etat == Etat.ACTIVE:
		visuel_arc.montrer(attaque_en_cours, 0.45)
	else:
		visuel_arc.cacher()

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
				angle_epee = lerpf(debut, fin, _progression(attaque_en_cours.duree_active))
			Etat.RECUPERATION:
				angle_epee = fin
	pivot_epee.rotation.y = angle_epee


# Vrai si on peut couper l'attaque en cours (pour une roulade) :
# quand on n'attaque pas, ou pendant la récupération. Pas pendant que le coup part.
func peut_etre_interrompu() -> bool:
	return etat == Etat.LIBRE or etat == Etat.RECUPERATION


# Arrête net l'attaque en cours, sans enchaîner (roulade, mort).
func interrompre() -> void:
	en_charge = false
	demande_suivante = false
	joueur.elan = Vector3.ZERO
	joueur.peut_tourner = true
	if etat != Etat.LIBRE:
		_terminer_attaque()


# Où en est-on de l'état actuel : 0 = au début, 1 = à la fin.
func _progression(duree: float) -> float:
	return clampf(temps_dans_etat / maxf(duree, 0.001), 0.0, 1.0)
