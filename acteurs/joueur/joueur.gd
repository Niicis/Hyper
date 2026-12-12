# joueur.gd
# Le personnage contrôlé par le joueur : il se déplace, se tourne dans la
# direction où il marche (c'est là qu'il attaque), encaisse les coups et
# peut mourir. Ses capacités sont dans ses nœuds enfants :
# « Combat » (les attaques) et « Roulade » (l'esquive).

# class_name donne un nom à ce type de nœud : les autres scripts peuvent
# écrire « Joueur » pour parler de lui.
class_name Joueur
# CharacterBody3D : un corps physique pensé pour les personnages.
# Il ne tombe pas et ne rebondit pas tout seul : c'est notre code qui
# décide de sa vitesse, et Godot gère les collisions (murs, obstacles).
extends CharacterBody3D

# Émis quand l'or change, quand un objet est ajouté, quand un bonus est appliqué.
signal or_change(total: int)
signal bonus_ajoute

# Vitesse à laquelle le recul (après un coup reçu) s'arrête.
const FREINAGE_RECUL: float = 25.0
## Le joueur qui marche contre un ennemi le pousse à cette part de sa vitesse (étape 230)...
const PART_POUSSEE: float = 0.5
## ... sans dépasser cette vitesse (m/s) : une poussée légère, même en roulade.
const POUSSEE_MAX: float = 3.0
const COULEUR_BLESSE: Color = Color(1.0, 0.35, 0.35)
const COULEUR_ANTI_SOIN: Color = Color(0.75, 0.35, 1.0)
# Hauteur (m) du point autour duquel le modèle tourne pendant une vraie roulade (Souplesse).
const HAUTEUR_PIVOT_ROULADE: float = 0.8
# Hauteur (m) du saut périlleux d'une attaque (Parchemin explosif), au milieu du saut.
const HAUTEUR_SAUT_PERILLEUX: float = 1.1
# Le voile du héros devenu ombre (ruée de la Danse des ombres).
const COULEUR_OMBRE: Color = Color(0.1, 0.04, 0.18, 0.8)
# Le voile du héros caché (Invisible, après une Substitution) : pâle, comme une silhouette de
# fumée ; il palpite doucement.
const COULEUR_CACHE: Color = Color(0.78, 0.84, 0.95, 0.72)
## Après le choix d'une montée de niveau : tant de secondes sans subir de dégâts (étape 249).
const PROTECTION_APRES_NIVEAU: float = 0.5
# Sur le verglas (étape 253) : la marche rattrape la direction voulue à cette vitesse (m/s par
# seconde) multipliée par l'adhérence des statuts (Verglas : 0,1).
const ACCELERATION_GLISSADE: float = 60.0

## Vitesse de déplacement, en mètres par seconde.
@export var vitesse: float = 6.0
## Rapidité avec laquelle le personnage se tourne (essaie 3 puis 30 pour comparer).
@export var vitesse_rotation: float = 12.0
@export var couleur: Color = Color(0.2, 0.45, 0.9)
## Le modèle 3D animé du héros (vide, ou fichier introuvable = la capsule bleue).
@export var modele: DescriptionModele

# Ces variables sont réglées par le combat et la roulade :
# 1 = vitesse normale, 0 = immobile.
var facteur_vitesse: float = 1.0
# Faux pendant qu'un coup frappe ou pendant une roulade : on garde la même direction.
var peut_tourner: bool = true
# Vitesse imposée (l'estoc fait bondir en avant, la roulade fait rouler...).
var elan: Vector3 = Vector3.ZERO
# Vrai pendant la roulade : les coups ennemis ne nous font rien.
var invulnerable: bool = false
# Secondes de protection restantes (aucun dégât, ni coup ni statut), réglées par le HUD après
# le choix d'une montée de niveau (voir PROTECTION_APRES_NIVEAU).
var protection_restante: float = 0.0

var est_mort: bool = false
# Salle d'essai : si vrai, le joueur ne perd plus de points de vie.
var invincible: bool = false
# Les bonus choisis pendant cette partie (pour ne pas les reproposer).
var bonus_obtenus: Array[Bonus] = []
# Les objets possédés pendant cette partie.
var objets: Array[Objet] = []
# Les coups élémentaires comptés pour les orbes : { élément -> nombre }.
var coups_par_element: Dictionary = {}
# Multiplie la durée des malus que le joueur pose sur les ennemis (objet Sablier ensorcelé).
var facteur_duree_statuts: float = 1.0
# Multiplie en plus la durée des étourdissements (statuts qui immobilisent ; Marteau sonnant).
var facteur_duree_etourdissements: float = 1.0
# Améliorations de dégâts ciblés (AmeliorationDegats) : { catégorie d'attaque -> multiplicateur }
# (ex. &"eau" : gouttes et orbes) et { tag d'un statut -> multiplicateur } (ex. &"brulure").
var multiplicateurs_categories: Dictionary = {}
var multiplicateurs_statuts: Dictionary = {}
# Cumuls en plus au maximum de certains malus : { tag du statut -> nombre en plus }
# (ex. { &"brulure": 5 } avec la Chandelle infernale : 15 brûlures au lieu de 10).
var cumuls_max_en_plus: Dictionary = {}
# Bonus généraux de la montée de niveau (BonusGeneral), cumulés pendant la partie :
# les dégâts des coups de l'arme sont multipliés par facteur_degats (1,16 = +16 %),
# la vitesse de marche augmente de bonus_vitesse (0,12 = +12 %),
# et les recharges (spéciale, sort) sont multipliées par facteur_recharge (0,85 = 15 % de moins).
var facteur_degats: float = 1.0
# Bonus général « Maîtrise élémentaire » : les sorts et les effets indirects des éléments
# (brûlure, gouttes, orbes, éclats...) font plus de dégâts (1,15 = +15 %).
var facteur_degats_indirects: float = 1.0
var bonus_vitesse: float = 0.0
var facteur_recharge: float = 1.0
# Bonus généraux « Peau dure », « Cadence » et « Charge rapide » : les dégâts
# subis sont multipliés par facteur_degats_subis (0,92 = 8 % de moins) ; le combo va plus vite
# (bonus_vitesse_combo : 0,1 = +10 %) ; le temps de charge est multiplié par facteur_charge ;
# l'or ramassé est multiplié par facteur_or (1,25 = +25 % ; c'était le bonus « Avarice »,
# supprimé à l'étape 169 : le réglage BonusGeneral.bonus_or reste disponible).
var facteur_degats_subis: float = 1.0
var bonus_vitesse_combo: float = 0.0
var facteur_charge: float = 1.0
var facteur_or: float = 1.0
# Boutique du Shopper, pour cette partie (lots de la Loterie, étape 213) : relances des offres
# (« Choix supplémentaire » : +3) et prix multipliés par ce facteur (« Carte de fidélité » : 0,7).
var relances_boutique: int = 0
var facteur_prix_boutique: float = 1.0
# Améliorations élémentaires : les ennemis qui portent ces statuts frappent moins fort
# ({ tag -> part en moins }, ex. { &"mouille": 0.15 } : Eau lourde) ; les coups du joueur font
# plus de dégâts selon les cumuls d'un statut sur l'ennemi ({ Statut -> bonus par cumul },
# ex. charges de foudre : 0,03 = +3 % par charge : Champ électrique).
var reductions_selon_statut: Dictionary = {}
var bonus_degats_par_cumul: Dictionary = {}
# Les coups du joueur font plus de dégâts aux ennemis qui portent ce statut
# ({ tag -> multiplicateur }, ex. { &"etourdi": 2.0 } : objet Coup de grâce, étape 175).
var multiplicateurs_contre_statut: Dictionary = {}
# Part de la vitesse de déplacement gagnée en vitesse d'attaque (objet Transformateur : 0,1).
var part_vitesse_en_vitesse_attaque: float = 0.0
# Les éléments que les coups de l'ARME ne posent plus, et dont ils ne laissent plus la zone
# (le Blaster, étape 223 : le feu ne brûle plus). Les sorts et les autres coups les gardent.
var elements_retires_de_l_arme: Array[Element] = []
# La vitesse d'attaque du joueur (1 = normale) : ses statuts (Surcharge...) et l'objet
# Transformateur (ex. 30 % plus rapide que la normale -> 1,3 × 10 % = +13 % de vitesse d'attaque).
# C'est une propriété : on la lit comme une variable, mais elle est recalculée à chaque lecture.
var facteur_vitesse_attaque: float:
	get:
		var facteur := statuts.facteur_vitesse_attaque()
		if part_vitesse_en_vitesse_attaque > 0.0:
			facteur *= 1.0 + part_vitesse_en_vitesse_attaque * _facteur_vitesse_deplacement()
		return facteur
# Points de vie rendus EN PLUS à chaque soin reçu (objet « Baume du guérisseur »).
var soin_en_plus: float = 0.0
# PV en plus rendus par chaque orbe d'eau ramassée (amélioration Ressac 2 : +1).
var soin_orbes_en_plus: float = 0.0
# L'or de la partie (il repart à zéro à chaque partie).
var or_possede: int = 0
# Vitesse due à un coup reçu ; elle diminue toute seule.
var recul: Vector3 = Vector3.ZERO
var temps_flash: float = 0.0
# Le dernier rappel « Anti-soin » affiché (millisecondes).
var dernier_rappel_anti_soin: int = -100000
var materiau := StandardMaterial3D.new()
# Le modèle 3D animé (null = on garde la capsule), et s'il roulait à l'image d'avant.
var modele_anime: ModeleAnime = null
# La fiche du modèle écrite dans la scène (la tenue de base) ; « modele » devient celle de la
# tenue choisie chez Zango (étape 235).
var modele_de_base: DescriptionModele = null
var roulait: bool = false
# La marche gardée d'une image à l'autre (sur le verglas, elle change lentement : on glisse).
var marche_glissee: Vector3 = Vector3.ZERO
# Vrai si le modèle faisait un saut périlleux à l'image d'avant (pour le remettre droit après).
var sautait: bool = false

@onready var points_de_vie: PointsDeVie = $PointsDeVie
@onready var corps: MeshInstance3D = $Corps
@onready var combat: CombatJoueur = $Combat
@onready var roulade: Roulade = $Roulade
@onready var experience: Experience = $Experience
@onready var statuts: Statuts = $Statuts
@onready var lanceur_sort: LanceurSort = $LanceurSort


func _ready() -> void:
	# Un matériau rien qu'à nous, pour pouvoir changer de couleur quand on est touché.
	corps.material_override = materiau
	# Style toon : ombres en aplats et contour sombre (voir StyleToon).
	StyleToon.habiller(materiau)
	points_de_vie.mort.connect(_mourir)
	_creer_modele()


# _physics_process() est appelée à chaque « pas » du moteur physique
# (60 fois par seconde, très régulièrement). On y met tout ce qui touche
# aux mouvements et aux collisions.
func _physics_process(delta: float) -> void:
	# 1. Lire les commandes (plus aucune une fois mort, ou pendant un étourdissement).
	var direction := Vector3.ZERO
	if not est_mort and not statuts.est_immobilise():
		direction = direction_commandes()

	# 2. Vitesse horizontale = notre marche + l'élan (attaque, roulade) + le recul d'un coup reçu.
	# Les statuts peuvent ralentir la marche.
	var vitesse_marche := vitesse * _facteur_vitesse_deplacement() * facteur_vitesse
	var marche := _glisser(direction * vitesse_marche, delta)
	velocity.x = marche.x + elan.x + recul.x
	velocity.z = marche.z + elan.z + recul.z
	# move_toward() rapproche le recul de zéro : il s'éteint en douceur.
	recul = recul.move_toward(Vector3.ZERO, FREINAGE_RECUL * delta)
	protection_restante = maxf(protection_restante - delta, 0.0)

	# 3. Gravité : si on n'est pas au sol, on accélère vers le bas.
	# get_gravity() donne la gravité du monde (9,8 m/s² vers le bas).
	if not is_on_floor():
		velocity += get_gravity() * delta

	# 4. Se tourner vers la direction de marche (seulement si on bouge,
	# sinon le personnage garde sa dernière orientation).
	if direction.length() > 0.1 and peut_tourner:
		# Dans Godot, l'« avant » d'un objet est son axe -Z.
		# atan2() calcule l'angle qui fait pointer l'avant vers « direction ».
		var angle_cible: float = atan2(-direction.x, -direction.z)
		# lerp_angle() rapproche doucement l'angle actuel de l'angle voulu,
		# par le plus court chemin : le personnage pivote au lieu de sauter.
		var poids: float = clampf(vitesse_rotation * delta, 0.0, 1.0)
		rotation.y = lerp_angle(rotation.y, angle_cible, poids)

	# 5. Appliquer le mouvement. move_and_slide() déplace le corps selon
	# « velocity » et le fait glisser le long des murs au lieu de s'y bloquer.
	var mouvement_voulu := Vector3(velocity.x, 0.0, velocity.z)
	move_and_slide()
	# 5 bis. Les ennemis heurtés sont poussés doucement : encerclé, on n'est jamais bloqué.
	_pousser_les_ennemis(mouvement_voulu)

	# 6. Couleur : rouge juste après un coup reçu, plus claire pendant l'invulnérabilité,
	# teintée par les statuts (orange en brûlure, jaune quand on est étourdi...).
	temps_flash = maxf(temps_flash - delta, 0.0)
	var teinte := statuts.couleur_dominante()
	if temps_flash > 0.0:
		materiau.albedo_color = COULEUR_BLESSE
	elif invulnerable or protection_restante > 0.0:
		materiau.albedo_color = couleur.lightened(0.5)
	elif teinte.a > 0.0:
		materiau.albedo_color = couleur.lerp(teinte, 0.5)
	else:
		materiau.albedo_color = couleur
	if modele_anime != null:
		_animer_modele(delta, teinte)


# La direction demandée par le joueur (clavier ou stick), en 3D.
func direction_commandes() -> Vector3:
	# Input.get_vector() combine 4 actions (définies dans Projet >
	# Paramètres du projet, onglet « Input Map ») en une seule flèche 2D :
	# x va de -1 (gauche) à 1 (droite), y de -1 (haut) à 1 (bas).
	var entree: Vector2 = Input.get_vector(
		"deplacement_gauche", "deplacement_droite", "deplacement_haut", "deplacement_bas"
	)
	# La caméra ne tourne jamais, donc :
	# droite de l'écran = axe X du monde, haut de l'écran = axe -Z du monde.
	return Vector3(entree.x, 0.0, entree.y)


# Direction dans laquelle le personnage regarde (c'est là qu'il attaque).
func direction_regard() -> Vector3:
	return -global_transform.basis.z


# Arrête net ce qui était en cours (roulade, attaque, recul après un coup reçu).
# Appelée quand on change de salle : on repart proprement depuis l'entrée.
func arreter_actions() -> void:
	roulade.arreter()
	combat.interrompre()
	elan = Vector3.ZERO
	recul = Vector3.ZERO
	velocity = Vector3.ZERO


# Aide à la visée (commandes tactiles) : le personnage se tourne d'un coup vers
# l'ennemi le plus proche, s'il y en a un à moins de « portee » mètres.
# Rien ne se passe pendant qu'un coup frappe ou qu'on roule (on ne peut pas tourner).
func viser_ennemi_proche(portee: float) -> void:
	if est_mort or not peut_tourner or statuts.est_immobilise():
		return
	var cible: Node3D = null
	var distance_min := portee
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Node3D
		if ennemi == null:
			continue
		# On compare les distances « au sol » (sans tenir compte de la hauteur).
		var ecart := ennemi.global_position - global_position
		ecart.y = 0.0
		if ecart.length() < distance_min:
			distance_min = ecart.length()
			cible = ennemi
	if cible == null:
		return
	var direction := cible.global_position - global_position
	rotation.y = atan2(-direction.x, -direction.z)


# Le joueur peut-il attaquer ? (pas mort, pas en pleine roulade, pas étourdi)
func peut_agir() -> bool:
	return not est_mort and not roulade.en_cours and not statuts.est_immobilise()


# Le joueur peut-il être touché ? (les flèches traversent un joueur qui roule)
func peut_etre_touche() -> bool:
	return not est_mort and not invulnerable and protection_restante <= 0.0


# Applique un bonus (carte de niveau, trésor, achat), et s'en souvient.
func appliquer_bonus(bonus: Bonus) -> void:
	bonus.appliquer(self)
	bonus_obtenus.append(bonus)
	bonus_ajoute.emit()


func ajouter_objet(objet: Objet) -> void:
	if not objet in objets:
		objets.append(objet)


func gagner_or(montant: int) -> void:
	or_possede += montant
	Statistiques.noter_or(montant)
	or_change.emit(or_possede)


# Compte les coups d'un élément qui touchent : tous les « coups_par_orbe » coups,
# une orbe de cet élément apparaît entre l'ennemi touché et le joueur (l'eau).
func noter_coup_element(element: Element, cible: Node3D) -> void:
	if element.scene_orbe == null:
		return
	var nombre: int = coups_par_element.get(element, 0) + 1
	if nombre >= element.coups_par_orbe:
		nombre = 0
		creer_orbe(element.scene_orbe, cible)
	coups_par_element[element] = nombre


# Fait apparaître une orbe (d'eau...) entre l'ennemi « cible » et le joueur.
func creer_orbe(scene_orbe: PackedScene, cible: Node3D) -> void:
	var orbe := scene_orbe.instantiate() as Node3D
	orbe.set("lanceur", self)
	var vers_joueur := global_position - cible.global_position
	vers_joueur.y = 0.0
	var ecart := minf(1.5, vers_joueur.length() * 0.5)
	var position_orbe := cible.global_position + vers_joueur.normalized() * ecart
	cible.get_parent().add_child(orbe)
	orbe.global_position = Vector3(position_orbe.x, 0.0, position_orbe.z)


# L'Essence est permanente : elle va tout de suite dans la progression (sauvegardée).
func gagner_essence(montant: int) -> void:
	Progression.ajouter_essence(montant)
	Statistiques.noter_essence(montant)


# Dépense de l'or s'il y en a assez ; renvoie vrai si l'achat a pu se faire.
func depenser_or(montant: int) -> bool:
	if or_possede < montant:
		return false
	or_possede -= montant
	or_change.emit(or_possede)
	return true


# --- Crochets des objets : le joueur prévient chacun de ses objets ------------------

# Juste avant qu'un de nos coups parte : les objets peuvent le modifier.
func preparer_coup(coup: Coup, partie: int, numero: int) -> void:
	coup.partie = partie
	coup.numero = numero
	coup.interrompt = _est_un_gros_coup(partie, numero)
	# Le bonus général « Puissance » compte pour les coups de l'ARME (corps à corps et arme de
	# jet : partie 0 ou plus) ; la « Maîtrise élémentaire », pour les sorts et les coups qui ne
	# viennent pas de l'arme (partie -1 : gouttes, orbes...).
	if coup.par_sort or partie < 0:
		coup.degats *= facteur_degats_indirects
	else:
		coup.degats *= facteur_degats
	if coup.attaque != null and coup.attaque.categorie != &"":
		coup.degats *= float(multiplicateurs_categories.get(coup.attaque.categorie, 1.0))
	# Les statuts du joueur peuvent réduire ses coups (Bouclier de feu : -30 %).
	coup.degats *= statuts.produit(&"facteur_degats_infliges")
	# Un statut peut changer la vitesse en dégâts (la Surcharge : 10 % de la vitesse de
	# déplacement ; ex. 30 % plus vite que la normale -> 1,3 × 10 % = +13 % de dégâts).
	var part_vitesse := statuts.degats_selon_vitesse()
	if part_vitesse > 0.0:
		coup.degats *= 1.0 + part_vitesse * _facteur_vitesse_deplacement()
	for objet in objets:
		objet.modifier_coup(self, coup, partie, numero)
	_ajouter_elements_des_statuts(coup)
	_appliquer_attraction(coup, partie, numero)
	_retirer_elements_de_l_arme(coup, partie)


# Les coups de l'arme (partie 0 ou plus, pas les sorts) perdent les éléments retirés par une
# amélioration (le Blaster : plus de brûlure). Le coup garde ses dégâts.
func _retirer_elements_de_l_arme(coup: Coup, partie: int) -> void:
	if partie < 0 or coup.par_sort:
		return
	for element in elements_retires_de_l_arme:
		coup.elements.erase(element)
		coup.cumuls_bonus.erase(element)


# Sur le verglas (statut à « adherence » < 1, étape 253) : la marche ne suit la direction voulue
# que lentement, on garde son élan (on glisse). Sinon elle la suit tout de suite.
func _glisser(marche_voulue: Vector3, delta: float) -> Vector3:
	var adherence := statuts.produit(&"adherence")
	if adherence >= 1.0 or est_mort:
		marche_glissee = marche_voulue
	else:
		var pas := ACCELERATION_GLISSADE * adherence * delta
		marche_glissee = marche_glissee.move_toward(marche_voulue, pas)
	return marche_glissee


# La vitesse de déplacement par rapport à la normale (1 = normale ; 1,3 = 30 % plus vite) :
# bonus « Agilité » et statuts (Surcharge, Fureur, Gelure...).
func _facteur_vitesse_deplacement() -> float:
	return (1.0 + bonus_vitesse) * statuts.produit(&"facteur_vitesse")


# Un statut du joueur peut ajouter un élément à tous ses coups (la Surcharge : la foudre).
# Si le coup porte déjà cet élément, il en pose des cumuls en plus.
func _ajouter_elements_des_statuts(coup: Coup) -> void:
	var en_plus := statuts.elements_des_coups()
	for cle: Variant in en_plus:
		var element := cle as Element
		var cumuls: int = en_plus[element]
		if element in coup.elements:
			coup.cumuls_bonus[element] = int(coup.cumuls_bonus.get(element, 0)) + cumuls
		else:
			coup.elements.append(element)
			if cumuls > 1:
				coup.cumuls_bonus[element] = int(coup.cumuls_bonus.get(element, 0)) + cumuls - 1


# Un élément qui attire sur le combo (le vent) : les coups avant le dernier rapprochent
# l'ennemi (un recul « à l'envers », vers le joueur) ; le dernier garde son gros recul.
func _appliquer_attraction(coup: Coup, partie: int, numero: int) -> void:
	if partie != Arme.Partie.COMBO or numero >= combat.arme.combo.size():
		return
	for element in coup.elements:
		if element.attraction_combo > 0.0:
			coup.recul = -element.attraction_combo
			return


# Seuls les gros coups interrompent l'attaque d'un ennemi : l'attaque chargée, la spéciale
# et le dernier coup du combo. Les autres coups (premiers coups du combo, sorts, orbes...)
# font leurs dégâts sans l'interrompre : on ne peut plus le « bloquer » en frappant sans arrêt.
func _est_un_gros_coup(partie: int, numero: int) -> bool:
	if partie == Arme.Partie.CHARGEE or partie == Arme.Partie.SPECIALE:
		return true
	return partie == Arme.Partie.COMBO and numero >= combat.arme.combo.size()


func notifier_ennemi_vaincu(ennemi: Node3D) -> void:
	for objet in objets:
		objet.quand_ennemi_vaincu(self, ennemi)
	# Le sort aussi peut réagir (ex. la Surcharge niv. 2 se prolonge).
	lanceur_sort.quand_ennemi_vaincu()


func notifier_coup_porte(ennemi: Ennemi, coup: Coup) -> void:
	# La spéciale qui achève un ennemi peut être prête aussitôt (Estoc de foudre).
	combat.quand_coup_porte(ennemi, coup)
	for objet in objets:
		objet.quand_coup_porte(self, ennemi, coup)


func notifier_statut_pose(ennemi: Ennemi, statut: Statut) -> void:
	for objet in objets:
		objet.quand_statut_pose(self, ennemi, statut)


# Rend des points de vie au joueur. Les soins des fontaines ne comptent pas
# dans les statistiques (« soins reçus hors fontaine »).
# Les objets peuvent ajouter des PV à chaque soin (soin_en_plus).
# Renvoie les PV rendus, ou 0 si le soin n'a pas eu lieu (mort, ou sous « Anti-soin ») : celui
# qui soigne n'affiche son « +PV » vert que si c'est plus que 0.
func soigner(montant: float, depuis_fontaine: bool = false) -> float:
	if est_mort:
		return 0.0
	if statuts.bloque_les_soins():
		# Un petit rappel (pas plus d'une fois par demi-seconde).
		var maintenant := Time.get_ticks_msec()
		if maintenant - dernier_rappel_anti_soin > 500:
			dernier_rappel_anti_soin = maintenant
			ChiffreDegats.afficher_texte(self, "Anti-soin", COULEUR_ANTI_SOIN)
		return 0.0
	var total := montant + soin_en_plus
	points_de_vie.soigner(total)
	if not depuis_fontaine:
		Statistiques.noter_soin(total)
	# Les objets peuvent réagir au soin (ex. la Source vive lance une goutte).
	for objet in objets:
		objet.quand_soigne(self, total)
	return total


# Appelée par une attaque ennemie qui nous touche.
func recevoir_coup(coup: Coup) -> void:
	if est_mort or invulnerable or invincible or protection_restante > 0.0:
		return
	# La Substitution (spéciale de l'arme de jet) : le coup est évité, une bûche explose à sa place.
	if Substitution.tenter(self, coup):
		return
	# Les ennemis frappent plus fort au fil de la partie (voir Partie.bonus_degats_par_salle).
	coup.degats *= Joueur._multiplicateur_de(coup.source) * facteur_degats_subis
	coup.degats *= _reduction_contre(coup.source)
	# Les statuts du joueur peuvent réduire les coups reçus (Bouclier de feu : -30 %).
	coup.degats *= statuts.facteur_degats_recus()
	Statistiques.noter_degats_subis(coup.degats)
	points_de_vie.subir_degats(coup.degats)
	ChiffreDegats.afficher(self, coup.degats, COULEUR_BLESSE)
	temps_flash = 0.15
	# Le modèle accuse le coup (sans couper une attaque ou une roulade en cours).
	if modele_anime != null:
		modele_anime.jouer_action(modele.anim_touche, 0.35, false)
	# Le coup se sent : micro-pause et tremblement de l'écran (voir Ressenti).
	Ressenti.quand_joueur_touche(coup.degats)
	var sens := Vector3(coup.direction.x, 0.0, coup.direction.z).normalized()
	recul = sens * coup.recul
	# Les éléments du coup (élémentaires) posent leur statut sur nous.
	if not est_mort:
		for element in coup.elements:
			statuts.appliquer(element.statut, coup.source, element)
	# Frappé par un ennemi (même de loin) : les Épines lui renvoient une part des dégâts, puis
	# nos objets réagissent (Doux foyer 2).
	if not est_mort and is_instance_valid(coup.source) and coup.source is Ennemi:
		var attaquant := coup.source as Ennemi
		_renvoyer_degats(attaquant, coup.degats)
		Objet.notifier_joueur_touche(self, attaquant, coup.degats)


# Les Épines (et autres statuts qui renvoient des dégâts) : une part des dégâts reçus,
# rendue à l'attaquant (5 % par cumul d'Épines).
func _renvoyer_degats(attaquant: Ennemi, degats: float) -> void:
	for valeur in statuts.actifs.values():
		var actif := valeur as Statuts.StatutActif
		var part := actif.statut.renvoi_degats_par_cumul * actif.cumuls
		if part > 0.0 and attaquant.etat != Ennemi.Etat.MORT:
			attaquant.subir_degats_statut(degats * part, actif.statut, self)


# Appelée par le composant Statuts pour les dégâts dans le temps (brûlure...).
func subir_degats_statut(montant: float, statut: Statut, source: Node3D) -> void:
	if est_mort or invincible or protection_restante > 0.0:
		return
	montant *= Joueur._multiplicateur_de(source) * facteur_degats_subis
	Statistiques.noter_degats_subis(montant)
	points_de_vie.subir_degats(montant)
	ChiffreDegats.afficher(self, montant, statut.couleur)


# Un ennemi qui porte certains statuts frappe moins fort (ex. Eau lourde : mouillé, -15 %).
func _reduction_contre(source: Node3D) -> float:
	if reductions_selon_statut.is_empty() or not (is_instance_valid(source) and source is Ennemi):
		return 1.0
	var tags := (source as Ennemi).statuts.tags_actifs()
	var facteur := 1.0
	for tag: StringName in reductions_selon_statut:
		if tag in tags:
			facteur *= 1.0 - float(reductions_selon_statut[tag])
	return facteur


# Le multiplicateur de dégâts de celui qui nous frappe (1 si ce n'est pas un ennemi, ou s'il
# a disparu entre-temps : is_instance_valid vérifie qu'il existe encore) : la difficulté de la
# salle, fois son propre facteur (+20 % pour tous ; le double pour M le Maudit).
static func _multiplicateur_de(source: Node3D) -> float:
	if is_instance_valid(source) and source is Ennemi:
		var ennemi := source as Ennemi
		return ennemi.multiplicateur_degats * ennemi.facteur_degats
	return 1.0


# Appelée par le signal « mort » des points de vie.
func _mourir() -> void:
	est_mort = true
	# On quitte le groupe « joueur » : les ennemis arrêtent de nous viser.
	remove_from_group(&"joueur")
	roulade.arreter()
	combat.interrompre()
	statuts.vider()
	peut_tourner = false
	if modele_anime != null:
		modele_anime.mourir()
	# Le personnage bascule en avant et se couche au sol.
	var animation := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	animation.set_parallel(true)
	animation.tween_property(corps, "rotation:x", -PI / 2.0, 0.4)
	animation.tween_property(corps, "position:y", 0.45, 0.4)
	# L'écran « Tu es mort » est affiché par le HUD, qui écoute lui aussi ce signal.


# Le modèle 3D animé du héros : il remplace la capsule (cachée). S'il ne se charge pas,
# on garde la capsule : le jeu marche quand même.
func _creer_modele() -> void:
	# La tenue choisie chez Zango (étape 235) : sa fiche remplace celle de base.
	modele_de_base = modele
	modele = Tenue.modele_choisi(modele_de_base)
	modele_anime = ModeleAnime.creer(self, modele)
	if modele_anime == null:
		return
	corps.visible = false
	combat.passer_lame_en_trainee()
	_quand_arme_chargee(combat.arme)
	combat.arme_chargee.connect(_quand_arme_chargee)
	combat.attaque_lancee.connect(_quand_attaque_lancee)
	lanceur_sort.sort_lance.connect(_quand_sort_lance)
	Options.tenue_changee.connect(_changer_de_tenue)


# Une autre tenue vient d'être choisie (chez Zango) : on refait le modèle 3D avec sa fiche.
# Le nouveau modèle est fait d'abord : s'il ne se charge pas, on garde l'ancien.
func _changer_de_tenue() -> void:
	var fiche := Tenue.modele_choisi(modele_de_base)
	if fiche == modele or modele_anime == null:
		return
	var nouveau := ModeleAnime.creer(self, fiche)
	if nouveau == null:
		return
	remove_child(modele_anime)
	modele_anime.queue_free()
	nouveau.name = "Modele"
	modele = fiche
	modele_anime = nouveau
	_quand_arme_chargee(combat.arme)
	# Le jeu est en pause (boîte de dialogue de Zango) : on fait avancer un peu l'animation de
	# repos, pour ne pas montrer le chevalier immobile, bras écartés, derrière la boîte.
	if nouveau.lecteur != null:
		nouveau.lecteur.advance(0.5)


# Les animations du modèle, à chaque image : roulade, déplacements, et un voile de couleur
# (rouge quand on est touché, clair quand on est invulnérable, teinte des statuts).
func _animer_modele(delta: float, teinte: Color) -> void:
	if roulade.en_cours and not roulait:
		modele_anime.jouer_action(modele.anim_roulade, roulade.duree_en_cours)
	elif roulait and not roulade.en_cours:
		modele_anime.arreter_action()
	roulait = roulade.en_cours
	modele_anime.mettre_a_jour(delta, Vector2(velocity.x, velocity.z).length())
	# Le saut périlleux arrière d'une attaque (Parchemin explosif) : un tour vers l'arrière, en l'air
	# (sin(PI × avancée) : 0 au départ, 1 au milieu, 0 à l'arrivée).
	var saut := combat.avancee_saut_perilleux()
	if saut >= 0.0:
		var levee := sin(PI * saut) * HAUTEUR_SAUT_PERILLEUX
		modele_anime.pivoter_en_avant(-TAU * saut, HAUTEUR_PIVOT_ROULADE, levee)
	# Avec Souplesse : une vraie roulade, un tour complet vers l'avant autour de la taille.
	elif roulade.roulade_complete:
		modele_anime.pivoter_en_avant(TAU * roulade.avancee(), HAUTEUR_PIVOT_ROULADE)
	elif sautait:
		modele_anime.pivoter_en_avant(0.0, 0.0)
	sautait = saut >= 0.0
	if temps_flash > 0.0:
		modele_anime.voiler(Color(COULEUR_BLESSE, 0.55))
	elif combat.en_ombre:
		modele_anime.voiler(COULEUR_OMBRE)
	elif Substitution.est_cache(self):
		var palpitation := 0.12 * sin(Time.get_ticks_msec() * 0.008)
		modele_anime.voiler(Color(COULEUR_CACHE, COULEUR_CACHE.a + palpitation))
	elif invulnerable or protection_restante > 0.0:
		modele_anime.voiler(Color(1.0, 1.0, 1.0, 0.3))
	elif teinte.a > 0.0:
		modele_anime.voiler(Color(teinte, 0.35))
	else:
		modele_anime.voiler(Color.TRANSPARENT)


# Le modèle tient l'objet de la nouvelle arme (l'épée...), ou rien.
func _quand_arme_chargee(arme: Arme) -> void:
	modele_anime.montrer_objets(arme.identifiant if arme != null else "")


func _quand_attaque_lancee(attaque: Attaque) -> void:
	modele_anime.jouer_attaque(attaque, facteur_vitesse_attaque)


func _quand_sort_lance(_sort: Sort) -> void:
	modele_anime.jouer_action(modele.anim_sort, 0.45)


# Chaque ennemi contre lequel le joueur vient de marcher (contacts du dernier move_and_slide)
# est poussé dans le sens de la marche, à une part de la vitesse du joueur (Ennemi.poussee_joueur).
func _pousser_les_ennemis(mouvement_voulu: Vector3) -> void:
	if mouvement_voulu.length() < 0.1:
		return
	for index in get_slide_collision_count():
		var contact := get_slide_collision(index)
		var ennemi := contact.get_collider() as Ennemi
		if ennemi == null or ennemi.etat == Ennemi.Etat.MORT:
			continue
		# La normale du contact pointe de l'ennemi vers le joueur : on pousse à l'opposé, à plat.
		var sens := -contact.get_normal()
		sens.y = 0.0
		if sens.length() < 0.01:
			continue
		sens = sens.normalized()
		# La part de la marche du joueur qui va vers l'ennemi (rien s'il s'en éloigne).
		var vers_lui := mouvement_voulu.dot(sens)
		if vers_lui <= 0.0:
			continue
		ennemi.poussee_joueur = sens * minf(vers_lui * PART_POUSSEE, POUSSEE_MAX)

