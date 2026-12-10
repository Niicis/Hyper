# hud.gd
# L'interface affichée par-dessus le jeu (« HUD ») :
# - en haut à gauche : vie, expérience, or, éléments de l'arme et objets ;
# - en bas à gauche : l'aide des commandes ; en bas à droite : le sort et sa recharge
#   (au tactile, ces deux-là sont remplacés par les commandes tactiles) ;
# - l'écran de choix, qui sert à trois choses : choisir 1 bonus parmi 3 (niveau ;
#   on peut aussi le « vendre » : prendre de l'or à la place),
#   1 trésor parmi 3 (coffre), ou acheter des objets (boutique du Shopper) ;
# - l'écran de fin de partie (« Tu es mort » ou « Victoire ! ») avec le tableau
#   des statistiques (rempli par tableau_fin.gd) et le bouton de retour au hub ;
# - l'écran de pause (Échap, Start ou le bouton tactile « II ») et ses options.
# Tout se réorganise quand la forme de l'écran change (autoload Ecran) : sur un écran
# étroit (téléphone debout), les cartes et les colonnes s'empilent les unes sous les autres.
class_name Hud
extends CanvasLayer

# Les trois usages de l'écran de choix.
# ELEMENT : la 1re étape d'une montée de niveau (choisir un élément) ; NIVEAU : la 2e
# (choisir une amélioration de cet élément).
# SORT : aux niveaux 10 et 20, l'amélioration du sort à la place du choix habituel.
enum ModeChoix { NIVEAU, TRESOR, BOUTIQUE, ELEMENT, SORT }

# Temps (s) entre la mort et l'apparition de l'écran (pour voir le personnage tomber).
const DELAI_ECRAN_MORT: float = 1.2
# Nombre de bonus (ou de trésors) proposés à chaque fois.
const NOMBRE_DE_CHOIX: int = 3
# Montée de niveau : nombre d'éléments proposés à la 1re étape.
const NOMBRE_D_ELEMENTS: int = 2
# La carte « Élément neutre » (ancienne carte « Élément neutre » : bonus simples et cumulables, vie,
# dégâts...), à côté des éléments. Son nom, son emoji et sa couleur : Bonus.NOM_NEUTRE...
# Tous les combien de niveaux le sort peut s'améliorer (10 : aux niveaux 10 et 20).
const NIVEAUX_PAR_AMELIORATION_SORT: int = 10
# Relances (nouveau tirage des cartes, niveaux et trésors) permises pendant une partie.
const RELANCES_PAR_PARTIE: int = 3
# Temps (s) pendant lequel on ne peut pas encore choisir, à l'ouverture de l'écran de choix :
# un coup d'attaque donné juste avant (en tapant vite) ne prend pas une carte par erreur.
const DELAI_AVANT_CHOIX: float = 0.7
# Pendant ce temps, les cartes apparaissent en fondu, à partir de cette opacité.
const OPACITE_CARTES_DEPART: float = 0.25
const COULEUR_MORT: Color = Color(0.95, 0.2, 0.2)
const COULEUR_VICTOIRE: Color = Color(1, 0.85, 0.3)
const COULEUR_TEXTE: Color = Color(0.91, 0.875, 0.8)
# Le bouton « abandonner » du menu Pause (il faut appuyer deux fois pour confirmer).
const TEXTE_ABANDON: String = "Abandonner la partie"
const TEXTE_ABANDON_CONFIRMER: String = "Sûr ? Appuie encore pour abandonner"
# La couleur habituelle des annonces (jaune doré), et leur taille habituelle.
const COULEUR_ANNONCE: Color = Color(1, 0.85, 0.35)
const TAILLE_ANNONCE: int = 24
# Or gagné en « vendant » le bonus d'un niveau : 10 × le niveau atteint.
const OR_PAR_NIVEAU_VENDU: int = 10
# Or gagné en « vendant » le trésor d'un coffre : 10 × le niveau du joueur.
const OR_PAR_NIVEAU_TRESOR: int = 10
# Essence donnée par un coffre qui n'a aucun trésor à proposer.
const ESSENCE_COFFRE_VIDE: int = 10
# Place de l'annonce : sur un écran large, entre la vie et le bord droit ;
# sur un écran étroit, plus bas (sous la vie et le message du lieu).
const MARGE_ANNONCE_LARGE: float = 340.0
const HAUT_ANNONCE_LARGE: float = 90.0
const HAUT_ANNONCE_ETROIT: float = 340.0
# Largeur du menu Pause, au plus ; et la place prise par les marges (panneau + écran).
const LARGEUR_PAUSE_MAX: float = 520.0
const MARGES_PAUSE: float = 92.0

## La liste des bonus proposés quand on monte de niveau.
@export var catalogue: CatalogueBonus

var joueur: Joueur = null
# L'animation de l'annonce en cours (pour l'arrêter si une autre arrive).
var animation_annonce: Tween = null
# Niveaux gagnés dont le bonus n'a pas encore été choisi.
var niveaux_en_attente: int = 0
# Récompenses de boss (3 bonus généraux au choix) pas encore choisies.
var generaux_en_attente: int = 0
# Améliorations offertes (comme une montée de niveau, ex. le Frère de sang) pas encore choisies,
# et le titre de leur écran de choix.
var cadeaux_en_attente: int = 0
var titre_cadeaux: String = ""
# Le titre de l'écran des bonus généraux en attente (boss vaincu, Super bingo de la Loterie).
var titre_generaux: String = ""
# Des cartes précises à proposer (l'évolution de Buddy, étape 224) : chaque case = [titre,
# sous-titre, cartes]. Pendant ce choix (« cartes_imposees »), ni or ni relance.
var cartes_en_attente: Array = []
var cartes_imposees: bool = false
var choix_en_cours: bool = false
# Vrai si le menu Pause a été ouvert depuis l'écran de choix (étape 193) : en le fermant, on
# revient au choix (le jeu reste arrêté).
var pause_sur_choix: bool = false
var mode_choix: ModeChoix = ModeChoix.NIVEAU
# Les offres affichées (la boutique les réaffiche après chaque achat).
var offres_affichees: Array[Bonus] = []
# Les éléments proposés (1re étape de la montée de niveau).
var elements_affiches: Array[Element] = []
# L'élément choisi à la 1re étape (pour relancer les améliorations de cet élément) ; null sinon.
var element_choisi: Element = null
# Les combinaisons élémentaires déjà annoncées pendant cette partie.
var combinaisons_annoncees: Array[Element] = []
# Les cartes « proposées d'office » (Bonus.propose_d_office, ex. Buddy) déjà montrées.
var cartes_d_office_vues: Array[Bonus] = []
# 1re étape : la carte « Élément neutre » est-elle proposée ? 2e étape : a-t-elle été choisie ?
var general_propose: bool = false
var general_choisi: bool = false
# Le catalogue du coffre ouvert (pour relancer les trésors).
var catalogue_tresor_actuel: CatalogueBonus = null
# Le catalogue du marchand ouvert (pour relancer la boutique, étape 213).
var catalogue_boutique: CatalogueBonus = null
# Relances qu'il reste (le HUD est recréé à chaque partie : on repart à 3).
var relances_restantes: int = RELANCES_PAR_PARTIE
# Temps restant avant de pouvoir choisir (0 = on peut choisir).
var temps_avant_choix: float = 0.0

# En haut à gauche : niveau, vie, or et Essence (voir PlaqueJoueur).
@onready var plaque: PlaqueJoueur = $Plaque
@onready var aide: Label = $Aide
# En bas à droite : le sort et sa recharge (voir IconeSort ; au tactile, sur son bouton).
@onready var conteneur_sort: IconeSort = $Sort
@onready var commandes_tactiles: CommandesTactiles = $CommandesTactiles
@onready var ecran_niveau: Control = $EcranNiveau
@onready var titre_niveau: Label = $EcranNiveau/Defilement/Centre/Boite/Titre
@onready var sous_titre_choix: Label = $EcranNiveau/Defilement/Centre/Boite/SousTitre
@onready var cartes: BoxContainer = $EcranNiveau/Defilement/Centre/Boite/Cartes
@onready var bouton_partir: Button = $EcranNiveau/Defilement/Centre/Boite/BoutonPartir
@onready var bouton_vendre: Button = $EcranNiveau/Defilement/Centre/Boite/BoutonVendre
@onready var bouton_relancer: Button = $EcranNiveau/Defilement/Centre/Boite/BoutonRelancer
@onready var bouton_menu_pause: Button = $EcranNiveau/BoutonMenuPause
@onready var annonce: Label = $Annonce
@onready var ecran_fin: Control = $EcranFin
@onready var titre_fin: Label = $EcranFin/Defilement/Centre/Boite/Titre
@onready var colonnes: BoxContainer = $EcranFin/Defilement/Centre/Boite/Panneau/Colonnes
@onready var colonne_gauche: VBoxContainer = \
	$EcranFin/Defilement/Centre/Boite/Panneau/Colonnes/Gauche
@onready var colonne_droite: VBoxContainer = \
	$EcranFin/Defilement/Centre/Boite/Panneau/Colonnes/Droite
@onready var bouton_hub: Button = $EcranFin/Defilement/Centre/Boite/BoutonHub
@onready var ecran_pause: Control = $EcranPause
@onready var boite_pause: VBoxContainer = $EcranPause/Defilement/Centre/Panneau/Boite
@onready var texte_lieu: Label = $EcranPause/Defilement/Centre/Panneau/Boite/TexteLieu
@onready var inventaire: Inventaire = $EcranPause/Defilement/Centre/Panneau/Boite/Onglets
# Les réglages sont dans l'onglet « Options » du menu Pause (étape 167).
@onready var case_aide_visee: CheckButton = \
	$EcranPause/Defilement/Centre/Panneau/Boite/Onglets/Options/Liste/CaseAideVisee
@onready var case_visee_sorts: CheckButton = \
	$EcranPause/Defilement/Centre/Panneau/Boite/Onglets/Options/Liste/CaseViseeSorts
@onready var case_tremblement: CheckButton = \
	$EcranPause/Defilement/Centre/Panneau/Boite/Onglets/Options/Liste/CaseTremblement
@onready var case_lumieres: CheckButton = \
	$EcranPause/Defilement/Centre/Panneau/Boite/Onglets/Options/Liste/CaseLumieres
@onready var case_compteur: CheckButton = \
	$EcranPause/Defilement/Centre/Panneau/Boite/Onglets/Options/Liste/CaseCompteur
@onready var bouton_reprendre: Button = \
	$EcranPause/Defilement/Centre/Panneau/Boite/BoutonReprendre
@onready var bouton_abandonner: Button = \
	$EcranPause/Defilement/Centre/Panneau/Boite/BoutonAbandonner


func _ready() -> void:
	# Le groupe « hud » permet au Shopper et au coffre de nous trouver.
	add_to_group(&"hud")
	ecran_fin.visible = false
	ecran_niveau.visible = false
	annonce.visible = false
	ecran_pause.visible = false
	bouton_hub.pressed.connect(_quand_bouton_hub_appuye)
	bouton_partir.pressed.connect(_partir_boutique)
	bouton_vendre.pressed.connect(_prendre_or)
	bouton_relancer.pressed.connect(_relancer)
	bouton_menu_pause.pressed.connect(ouvrir_pause)
	bouton_reprendre.pressed.connect(fermer_pause)
	bouton_abandonner.pressed.connect(_abandonner)
	case_aide_visee.toggled.connect(Options.definir_aide_visee)
	case_visee_sorts.toggled.connect(Options.definir_visee_auto_sorts)
	case_tremblement.toggled.connect(Options.definir_tremblement_ecran)
	case_lumieres.toggled.connect(Options.definir_lumieres_torches)
	case_compteur.toggled.connect(Options.definir_compteur_images)
	commandes_tactiles.pause_demandee.connect(ouvrir_pause)
	# La forme de l'écran ou la façon de jouer change : on réorganise l'affichage.
	Ecran.disposition_changee.connect(_adapter_a_l_ecran)
	_adapter_a_l_ecran()
	# call_deferred : on attend que toute la scène soit prête (le joueur compris)
	# avant d'aller chercher ses composants.
	_brancher_joueur.call_deferred()


func _brancher_joueur() -> void:
	joueur = get_tree().get_first_node_in_group(&"joueur") as Joueur
	if joueur == null:
		push_warning("HUD : aucun joueur trouvé dans la scène.")
		return
	# On écoute les signaux du joueur et de ses composants.
	joueur.points_de_vie.mort.connect(_quand_joueur_meurt)
	joueur.experience.niveau_gagne.connect(_quand_niveau_gagne)
	# La plaque (vie, niveau, or, Essence) et le sort se mettent à jour d'eux-mêmes.
	plaque.brancher(joueur)
	conteneur_sort.brancher(joueur.lanceur_sort)


# Réorganise l'interface selon l'écran (large ou étroit) et le mode (tactile ou non).
func _adapter_a_l_ecran() -> void:
	var etroit := Ecran.est_etroit()
	# Au tactile, l'aide du clavier est inutile, et le sort est affiché sur son bouton.
	aide.visible = not Ecran.tactile
	conteneur_sort.visible = not Ecran.tactile
	var marge := 16.0 if etroit else MARGE_ANNONCE_LARGE
	var haut := HAUT_ANNONCE_ETROIT if etroit else HAUT_ANNONCE_LARGE
	annonce.set_anchor_and_offset(SIDE_LEFT, 0.0, marge)
	annonce.set_anchor_and_offset(SIDE_RIGHT, 1.0, -marge)
	annonce.set_anchor_and_offset(SIDE_TOP, 0.0, haut)
	annonce.set_anchor_and_offset(SIDE_BOTTOM, 0.0, haut + 70.0)
	# Écran étroit : les cartes et les colonnes du tableau s'empilent (« vertical »).
	cartes.vertical = etroit
	colonnes.vertical = etroit
	# Titres en lettres gravées (thème Grimoire), larges : plus petits sur un écran étroit.
	titre_niveau.add_theme_font_size_override("font_size", 44 if etroit else 60)
	titre_fin.add_theme_font_size_override("font_size", 40 if etroit else 60)
	# Le menu Pause (et son inventaire) prend la largeur de l'écran, sans dépasser.
	boite_pause.custom_minimum_size.x = minf(LARGEUR_PAUSE_MAX, Ecran.largeur() - MARGES_PAUSE)
	if ecran_niveau.visible:
		_remplir_cartes()


# (Le HUD continue de tourner pendant la pause : l'attente de l'écran de choix avance.)
func _process(delta: float) -> void:
	if temps_avant_choix > 0.0:
		temps_avant_choix = maxf(temps_avant_choix - delta, 0.0)
		_montrer_attente_choix()
		if temps_avant_choix <= 0.0:
			_donner_focus()


# --- Annonces ------------------------------------------------------------------

# Pour les autres nœuds du jeu (ex. le mini-boss qui s'énerve).
# « taille » : la taille du texte (0 = la taille habituelle ; plus grand pour M le Maudit).
func annoncer(texte: String, couleur: Color = COULEUR_ANNONCE, taille: int = 0) -> void:
	_annoncer(texte, couleur)
	annonce.add_theme_font_size_override("font_size", taille if taille > 0 else TAILLE_ANNONCE)


# Affiche un message en haut de l'écran pendant quelques secondes, puis l'efface.
# (La couleur : jaune d'habitude ; rouge pour la maison de monstres.)
func _annoncer(texte: String, couleur: Color = COULEUR_ANNONCE) -> void:
	if animation_annonce != null:
		animation_annonce.kill()
	annonce.text = texte
	annonce.add_theme_color_override("font_color", couleur)
	annonce.add_theme_font_size_override("font_size", TAILLE_ANNONCE)
	annonce.modulate.a = 1.0
	annonce.visible = true
	animation_annonce = create_tween()
	animation_annonce.tween_interval(3.5)
	animation_annonce.tween_property(annonce, "modulate:a", 0.0, 0.6)
	animation_annonce.tween_callback(annonce.hide)


# --- Écran de choix : niveau, trésor, boutique ----------------------------------------

func _quand_niveau_gagne(_niveau: int) -> void:
	# (Coop : à terre, le niveau est gardé ; il sera proposé une fois relevé, voir Reseau.)
	if joueur.est_mort:
		if Reseau.en_coop():
			niveaux_en_attente += 1
		return
	niveaux_en_attente += 1
	if not choix_en_cours:
		_proposer_niveau()


# Une montée de niveau se fait en deux étapes :
# 1. choisir un élément parmi 2 tirés au hasard (ceux qui ont encore des bonus à prendre),
#    ou la carte « Élément neutre » ;
# 2. choisir 1 amélioration parmi 3 de cet élément (voir _choisir_element),
#    ou 1 bonus général parmi 3 (voir _choisir_general).
func _proposer_niveau() -> void:
	niveaux_en_attente -= 1
	if catalogue == null:
		return
	var titre := "Niveau %d !" % joueur.experience.niveau
	# Niveaux 10, 20 : l'amélioration du sort (s'il en a encore une), à la place du reste.
	var niveau_du_sort := joueur.experience.niveau % NIVEAUX_PAR_AMELIORATION_SORT == 0
	if niveau_du_sort and joueur.lanceur_sort.peut_ameliorer():
		var aucun_bonus: Array[Bonus] = []
		_afficher_choix(ModeChoix.SORT, titre, "Amélioration de ton sort", aucun_bonus)
		return
	_proposer_amelioration(titre)


# Appelée par un personnage (le Frère de sang) : « nombre » améliorations au choix, chacune
# comme une montée de niveau (élément ou Neutre, puis 1 bonus parmi 3), sans gagner de niveau
# et sans l'amélioration du sort. Elles attendent leur tour si un autre choix est ouvert.
func offrir_ameliorations(nombre: int, titre: String) -> void:
	if joueur == null or joueur.est_mort:
		return
	cadeaux_en_attente += nombre
	titre_cadeaux = titre
	# (S'il n'y a plus rien à proposer, _proposer_cadeau n'ouvre rien : on passe au suivant.)
	while cadeaux_en_attente > 0 and not choix_en_cours:
		_proposer_cadeau()


func _proposer_cadeau() -> void:
	cadeaux_en_attente -= 1
	if catalogue == null:
		return
	_proposer_amelioration(titre_cadeaux)


# L'écran de choix d'une montée de niveau (sans le sort), avec ce titre en haut.
func _proposer_amelioration(titre: String) -> void:
	element_choisi = null
	general_choisi = false
	var elements := _elements_proposables()
	if elements.is_empty():
		# Plus aucun élément à améliorer : les autres bonus (ex. Allonge), comme avant.
		var offres := catalogue.tirer(NOMBRE_DE_CHOIX, joueur.bonus_obtenus, joueur)
		if offres.is_empty():
			# Plus aucun bonus disponible : on ne bloque pas le jeu.
			return
		element_choisi = null
		_afficher_choix(ModeChoix.NIVEAU, titre, "Choisis un bonus", offres)
		return
	elements.shuffle()
	_mettre_en_avant_les_combinaisons(elements)
	elements_affiches = elements.slice(0, NOMBRE_D_ELEMENTS)
	general_propose = not _bonus_generaux().is_empty()
	var aucun: Array[Bonus] = []
	_afficher_choix(ModeChoix.ELEMENT, titre, "Choisis un élément", aucun)


# Une combinaison élémentaire qui vient d'être débloquée (ex. Vents ardents, étape 158) est
# proposée tout de suite, en premier, avec une annonce ; ensuite elle est tirée au hasard,
# comme les autres éléments.
func _mettre_en_avant_les_combinaisons(elements: Array[Element]) -> void:
	for element in elements.duplicate():
		if element.est_combine() and not element in combinaisons_annoncees:
			combinaisons_annoncees.append(element)
			elements.erase(element)
			elements.push_front(element)
			annoncer("Combinaison élémentaire : %s !" % element.nom_avec_icone(), element.couleur)


# Les éléments qui ont encore au moins un bonus disponible pour le joueur.
func _elements_proposables() -> Array[Element]:
	var elements: Array[Element] = []
	for bonus in catalogue.disponibles_pour(joueur.bonus_obtenus, joueur):
		var element := bonus.element_du_bonus()
		if element != null and not element in elements:
			elements.append(element)
	return elements


# Jusqu'à 3 bonus de cet élément, tirés au hasard. S'il en manque, on complète avec les
# bonus qui n'ont pas d'élément (ex. Allonge ; pas les bonus généraux, qui ont leur carte).
# « a_eviter » : ceux qu'on préfère ne pas reproposer (une relance).
func _bonus_de_l_element(element: Element, a_eviter: Array = []) -> Array[Bonus]:
	var de_l_element: Array[Bonus] = []
	var sans_element: Array[Bonus] = []
	for bonus in catalogue.disponibles_pour(joueur.bonus_obtenus, joueur):
		var son_element := bonus.element_du_bonus()
		if son_element == element:
			de_l_element.append(bonus)
		elif son_element == null and not bonus.est_general():
			sans_element.append(bonus)
	_melanger_en_evitant(de_l_element, a_eviter)
	_placer_les_cartes_d_office(de_l_element)
	_melanger_en_evitant(sans_element, a_eviter)
	var offres := de_l_element.slice(0, NOMBRE_DE_CHOIX)
	# Un élément aux « cartes seules » (Aquafulgur) : on ne complète pas.
	if element.cartes_seules:
		return offres
	for bonus in sans_element:
		if offres.size() >= NOMBRE_DE_CHOIX:
			break
		offres.append(bonus)
	return offres


# 1re étape choisie : on propose les améliorations de cet élément (2e étape).
func _choisir_element(element: Element) -> void:
	if not _choix_possible():
		return
	# call_deferred : on ne remplace pas les cartes pendant que l'une d'elles signale le clic.
	_afficher_bonus_de_l_element.call_deferred(element)


func _afficher_bonus_de_l_element(element: Element) -> void:
	element_choisi = element
	general_choisi = false
	var offres := _bonus_de_l_element(element)
	if offres.is_empty():
		_fermer_choix()
		return
	var sous_titre := "Choisis une amélioration : %s" % element.nom_avec_icone()
	_afficher_choix(ModeChoix.NIVEAU, titre_niveau.text, sous_titre, offres)


# Jusqu'à 3 bonus généraux (vie, dégâts...), tirés au hasard ; « a_eviter » : voir plus haut.
func _bonus_generaux(a_eviter: Array = []) -> Array[Bonus]:
	var generaux: Array[Bonus] = []
	for bonus in catalogue.disponibles_pour(joueur.bonus_obtenus, joueur):
		if bonus.est_general():
			generaux.append(bonus)
	_melanger_en_evitant(generaux, a_eviter)
	_placer_les_cartes_d_office(generaux)
	return generaux.slice(0, NOMBRE_DE_CHOIX)


# Une carte « proposée d'office » (ex. Buddy) jamais montrée pendant la partie : elle passe
# parmi les 3 premières, à une place au hasard. _afficher_choix la note « vue » : ensuite,
# elle sort au hasard comme les autres.
func _placer_les_cartes_d_office(cartes: Array[Bonus]) -> void:
	for i in cartes.size():
		var carte := cartes[i]
		if carte.propose_d_office and not carte in cartes_d_office_vues:
			if i >= NOMBRE_DE_CHOIX:
				cartes.remove_at(i)
				cartes.insert(randi() % NOMBRE_DE_CHOIX, carte)
			return


# 1re étape : la carte « Élément neutre » choisie : on propose 3 bonus généraux (2e étape).
func _choisir_general() -> void:
	if not _choix_possible():
		return
	_afficher_bonus_generaux.call_deferred()


# « titre » : vide = celui de la montée de niveau en cours.
func _afficher_bonus_generaux(titre: String = "") -> void:
	element_choisi = null
	general_choisi = true
	var sous_titre := "Choisis une amélioration : %s %s" % [Bonus.ICONE_NEUTRE, Bonus.NOM_NEUTRE]
	var en_haut := titre if not titre.is_empty() else titre_niveau.text
	_afficher_choix(ModeChoix.NIVEAU, en_haut, sous_titre, _bonus_generaux())


# Appelée par la partie après un boss ou un mini-boss vaincu : 3 bonus généraux au choix,
# comme la carte « Élément neutre » d'une montée de niveau. Si un autre choix est ouvert (le
# niveau gagné en même temps), elle attend son tour.
# « nombre » : combien de choix à la suite (5 : « Super bingo » de la Loterie, étape 213).
func offrir_bonus_general(nombre: int = 1, titre: String = "Victoire sur le boss !") -> void:
	if joueur == null or joueur.est_mort:
		return
	generaux_en_attente += nombre
	titre_generaux = titre
	# (S'il n'y a plus rien à proposer, _proposer_general n'ouvre rien : on passe au suivant.)
	while generaux_en_attente > 0 and not choix_en_cours:
		_proposer_general()


# Appelée par Buddy (étape 224) : choisir 1 carte parmi CELLES-CI (pas de tirage, ni d'or à la
# place, ni de relance). Elle attend son tour si un autre choix est ouvert.
func offrir_cartes(offres: Array[Bonus], titre: String, sous_titre: String) -> void:
	if joueur == null or joueur.est_mort or offres.is_empty():
		return
	cartes_en_attente.append([titre, sous_titre, offres])
	if not choix_en_cours:
		_proposer_cartes()


func _proposer_cartes() -> void:
	var offre: Array = cartes_en_attente.pop_front()
	var cartes: Array[Bonus] = []
	cartes.assign(offre[2])
	element_choisi = null
	general_choisi = false
	cartes_imposees = true
	_afficher_choix(ModeChoix.NIVEAU, offre[0], offre[1], cartes)


func _proposer_general() -> void:
	generaux_en_attente -= 1
	if catalogue == null or _bonus_generaux().is_empty():
		return
	_afficher_bonus_generaux(titre_generaux)


# Appelée par un coffre : choisir 1 trésor parmi 3 (sorts et objets).
# « titre » et « sous_titre » : ceux du coffre (ex. le coffre de statistique).
func ouvrir_tresor(
	catalogue_tresor: CatalogueBonus,
	titre: String = "Trésor !",
	sous_titre: String = "Choisis un trésor"
) -> void:
	if joueur == null or choix_en_cours:
		return
	var aucun: Array[Bonus] = []
	catalogue_tresor_actuel = catalogue_tresor
	var offres := catalogue_tresor.tirer(NOMBRE_DE_CHOIX, aucun, joueur)
	if offres.is_empty():
		# Aucun trésor à proposer (rien de débloqué, ou tout est déjà à toi) :
		# le coffre donne de l'Essence à la place.
		joueur.gagner_essence(ESSENCE_COFFRE_VIDE)
		var texte := "Aucun trésor débloqué dans ce coffre : +%d Essence à la place."
		_annoncer(texte % ESSENCE_COFFRE_VIDE)
		return
	_afficher_choix(ModeChoix.TRESOR, titre, sous_titre, offres)


# Appelée par le Shopper : ses objets, à acheter avec de l'or.
# « catalogue_du_marchand » : pour tirer d'autres objets si le joueur relance la boutique
# (lot « Choix supplémentaire » de la Loterie). ATTENTION : « offres » est la liste du
# marchand lui-même ; une relance la remplit avec les nouveaux objets (il les garde).
func ouvrir_boutique(offres: Array[Bonus], catalogue_du_marchand: CatalogueBonus = null) -> void:
	if joueur == null or choix_en_cours:
		return
	catalogue_boutique = catalogue_du_marchand
	_afficher_choix(ModeChoix.BOUTIQUE, "Boutique du Shopper", "", offres)


# Le prix d'un objet de la boutique, avec la réduction de la « Carte de fidélité ».
func _prix_boutique(bonus: Bonus) -> int:
	if not bonus is Objet:
		return 0
	return roundi((bonus as Objet).prix * joueur.facteur_prix_boutique)


# Les relances qu'il reste pour cet écran : celles de la boutique (Loterie), ou les 3 de la partie.
func _relances_du_mode() -> int:
	if mode_choix == ModeChoix.BOUTIQUE:
		return joueur.relances_boutique if catalogue_boutique != null else 0
	return relances_restantes


func _afficher_choix(
	mode: ModeChoix, titre: String, sous_titre: String, offres: Array[Bonus]
) -> void:
	mode_choix = mode
	offres_affichees = offres
	choix_en_cours = true
	for offre in offres:
		if offre.propose_d_office and not offre in cartes_d_office_vues:
			cartes_d_office_vues.append(offre)
	# Pause : tout s'arrête, sauf ce HUD (réglé sur « Process > Mode : Always »). En coop, une fois
	# la salle finie (coffres, personnages...), pas de pause : voir Reseau.choix_sans_pause().
	if not Reseau.choix_sans_pause():
		get_tree().paused = true
	titre_niveau.text = titre
	sous_titre_choix.text = sous_titre
	# La boutique a un bouton « Partir » : on peut acheter plusieurs objets, ou aucun.
	bouton_partir.visible = mode == ModeChoix.BOUTIQUE
	# Montée de niveau ou coffre : on peut prendre de l'or au lieu du bonus ou du trésor.
	bouton_vendre.visible = mode != ModeChoix.BOUTIQUE and not cartes_imposees
	bouton_vendre.text = "Prendre de l'or à la place (+%d or)" % _or_de_vente()
	# Relancer : pour les niveaux et les trésors, tant qu'il en reste ; pour la boutique,
	# seulement avec les relances gagnées à la Loterie (« Choix supplémentaire »).
	var relances := _relances_du_mode()
	bouton_relancer.visible = mode != ModeChoix.SORT and not cartes_imposees \
		and (mode != ModeChoix.BOUTIQUE or relances > 0)
	bouton_relancer.disabled = relances <= 0
	if relances > 0:
		bouton_relancer.text = "🔄 Relancer (%d restante%s)" % [relances, "s" if relances > 1 else ""]
	else:
		bouton_relancer.text = "Plus de relance"
	# On ne peut pas choisir tout de suite (voir DELAI_AVANT_CHOIX). Aucun bouton n'a
	# le focus pendant ce temps : Espace ou A ne choisissent rien non plus.
	temps_avant_choix = DELAI_AVANT_CHOIX
	get_viewport().gui_release_focus()
	_montrer_attente_choix()
	ecran_niveau.visible = true
	_remplir_cartes(true)


func _choix_possible() -> bool:
	return temps_avant_choix <= 0.0


# Les cartes et les boutons passent du transparent à l'opaque pendant l'attente.
func _montrer_attente_choix() -> void:
	var avancement := 1.0 - temps_avant_choix / DELAI_AVANT_CHOIX
	var opacite := lerpf(OPACITE_CARTES_DEPART, 1.0, avancement)
	for controle: Control in [cartes, bouton_vendre, bouton_partir, bouton_relancer]:
		controle.modulate.a = opacite


# (Re)crée une carte par offre. « animer » : les cartes apparaissent l'une après l'autre.
func _remplir_cartes(animer := false) -> void:
	for ancienne in cartes.get_children():
		cartes.remove_child(ancienne)
		ancienne.queue_free()
	if mode_choix == ModeChoix.BOUTIQUE:
		sous_titre_choix.text = "Ton or : %d" % joueur.or_possede
		# Carte de fidélité (Loterie) : les prix affichés sont déjà réduits.
		if joueur.facteur_prix_boutique < 1.0:
			var reduction := roundi((1.0 - joueur.facteur_prix_boutique) * 100.0)
			sous_titre_choix.text += "   🎫 Prix -%d %%" % reduction
	if mode_choix == ModeChoix.ELEMENT:
		for element in elements_affiches:
			var carte_element := _creer_carte_element(element)
			cartes.add_child(carte_element)
			carte_element.pressed.connect(_choisir_element.bind(element))
		if general_propose:
			var carte_generale := _creer_carte_generale()
			cartes.add_child(carte_generale)
			carte_generale.pressed.connect(_choisir_general)
	if mode_choix == ModeChoix.SORT:
		var carte_sort := _creer_carte_sort(joueur.lanceur_sort.sort.niveau_suivant)
		cartes.add_child(carte_sort)
		carte_sort.pressed.connect(_choisir_amelioration_sort)
	# (À l'étape de l'élément, offres_affichees est vide : rien de plus.)
	for bonus in offres_affichees:
		var carte := _creer_carte(bonus)
		cartes.add_child(carte)
		# bind() : quand on clique, _choisir_bonus recevra ce bonus-là.
		carte.pressed.connect(_choisir_bonus.bind(bonus))
	if animer:
		for rang in cartes.get_child_count():
			(cartes.get_child(rang) as CarteChoix).animer_apparition(rang)
	if _choix_possible():
		_donner_focus()


# La première carte possible reçoit le « focus » : on peut choisir au clavier ou à la manette.
func _donner_focus() -> void:
	for carte in cartes.get_children():
		var carte_choix := carte as CarteChoix
		if carte_choix != null and not carte_choix.disabled:
			# Au tactile, le focus est donné sans être montré (pas de carte déjà en avant).
			carte_choix.grab_focus.call_deferred(Ecran.tactile)
			return
	if bouton_partir.visible:
		bouton_partir.grab_focus.call_deferred()


# Une carte vide (voir CarteChoix), à la taille de l'écran : sur un écran large,
# les cartes sont côte à côte ; sur un écran étroit, plus larges, l'une sous l'autre.
func _nouvelle_carte(largeur_ecran_large := 280.0) -> CarteChoix:
	var carte := CarteChoix.new()
	if Ecran.est_etroit():
		carte.custom_minimum_size = Vector2(minf(440.0, Ecran.largeur() - 60.0), 130)
	else:
		carte.custom_minimum_size = Vector2(largeur_ecran_large, 190)
	return carte


# La carte d'un bonus : sa catégorie (SORT, OBJET, AMÉLIORATION...), son emoji, son nom,
# sa description, et en dessous ses prérequis, ce qu'il remplace ou son prix.
func _creer_carte(bonus: Bonus) -> CarteChoix:
	var carte := _nouvelle_carte()
	# La carte d'un élément combiné (Vents ardents) a ses deux couleurs.
	var couleur_bis := Color(0, 0, 0, 0)
	if bonus.element_du_bonus() != null:
		couleur_bis = bonus.element_du_bonus().couleur_secondaire
	carte.remplir(
		bonus.categorie().to_upper(), bonus.icone_affichee(), bonus.nom, bonus.description,
		bonus.couleur, couleur_bis
	)
	if not bonus.texte_prerequis().is_empty():
		carte.ajouter_ligne("✨ Débloqué par : %s" % bonus.texte_prerequis())
	if bonus is BonusSort and joueur.lanceur_sort.sort != null:
		carte.ajouter_ligne("Remplace : %s" % joueur.lanceur_sort.sort.nom_avec_icone())
	if mode_choix == ModeChoix.BOUTIQUE:
		var prix := _prix_boutique(bonus)
		if not bonus.est_disponible(joueur):
			carte.ajouter_ligne("Déjà acheté", &"CartePrix")
			carte.disabled = true
		elif joueur.or_possede < prix:
			carte.ajouter_ligne("💰 %d or (pas assez d'or)" % prix, &"CartePrix")
			carte.disabled = true
		else:
			carte.ajouter_ligne("💰 %d or" % prix, &"CartePrix")
	return carte


# La carte d'un élément (1re étape de la montée de niveau) : son nom, combien
# d'améliorations il propose encore, et en bas son niveau (comme la carte neutre, étape 225).
# (Ce qu'il fait est expliqué dans le Lexique.)
func _creer_carte_element(element: Element) -> CarteChoix:
	var carte := _nouvelle_carte()
	var nombre := 0
	for bonus in catalogue.disponibles_pour(joueur.bonus_obtenus, joueur):
		if bonus.element_du_bonus() == element:
			nombre += 1
	var reste := "1 amélioration possible" if nombre == 1 else "%d améliorations possibles" % nombre
	var nom_categorie := "COMBINAISON ÉLÉMENTAIRE" if element.est_combine() else "ÉLÉMENT"
	carte.remplir(
		nom_categorie, element.icone, element.nom, reste, element.couleur,
		element.couleur_secondaire
	)
	carte.ajouter_ligne("Niveau %d" % Bonus.niveau_element(joueur, element))
	return carte


# La carte « Élément neutre » (1re étape de la montée de niveau), à côté des éléments.
# Ex. « ÉLÉMENT · ⭐ Neutre · niveau 4 ».
func _creer_carte_generale() -> CarteChoix:
	var carte := _nouvelle_carte()
	carte.remplir(
		"ÉLÉMENT", Bonus.ICONE_NEUTRE, Bonus.NOM_NEUTRE,
		"Vie, dégâts, vitesse, recharge, portée...", Bonus.COULEUR_NEUTRE
	)
	carte.ajouter_ligne("Niveau %d · souvent cumulables" % Bonus.niveau_neutre(joueur))
	return carte


# La carte de l'amélioration du sort : son prochain niveau et ce qu'il apporte.
func _creer_carte_sort(version: Sort) -> CarteChoix:
	var carte := _nouvelle_carte(320.0)
	carte.remplir(
		"SORT — NIVEAU %d" % version.niveau, version.icone, version.nom,
		version.description_amelioration, version.couleur
	)
	return carte


func _choisir_amelioration_sort() -> void:
	if not _choix_possible():
		return
	joueur.lanceur_sort.ameliorer()
	_fermer_choix()


# L'or rapporté en vendant le bonus de ce niveau, ou le trésor de ce coffre.
func _or_de_vente() -> int:
	if joueur == null:
		return 0
	var or_par_niveau := OR_PAR_NIVEAU_TRESOR if mode_choix == ModeChoix.TRESOR \
		else OR_PAR_NIVEAU_VENDU
	return or_par_niveau * joueur.experience.niveau


# « Prendre de l'or à la place » : pas de bonus pour ce niveau (ou pas de trésor pour
# ce coffre), mais de l'or. Ce qui était proposé n'est pas pris : ça pourra revenir plus tard.
func _prendre_or() -> void:
	if not _choix_possible():
		return
	var montant := _or_de_vente()
	joueur.gagner_or(montant)
	ChiffreDegats.afficher_texte(joueur, "+%d or" % montant, PieceOr.COULEUR_OR)
	_fermer_choix()


func _choisir_bonus(bonus: Bonus) -> void:
	if not _choix_possible():
		return
	if mode_choix == ModeChoix.BOUTIQUE:
		# Achat : on paie, on reçoit l'objet, et la boutique reste ouverte.
		var prix := _prix_boutique(bonus)
		if not bonus.est_disponible(joueur) or not joueur.depenser_or(prix):
			return
		joueur.appliquer_bonus(bonus)
		# call_deferred : on ne supprime pas la carte pendant qu'elle signale le clic.
		_remplir_cartes.call_deferred()
		return
	joueur.appliquer_bonus(bonus)
	_fermer_choix()


# « Relancer » : un nouveau tirage des cartes affichées (3 relances par partie ; la boutique
# a ses propres relances, gagnées à la Loterie).
func _relancer() -> void:
	if not _choix_possible() or _relances_du_mode() <= 0:
		return
	if mode_choix == ModeChoix.BOUTIQUE:
		joueur.relances_boutique -= 1
	else:
		relances_restantes -= 1
	# call_deferred : on ne remplace pas les cartes pendant que le bouton signale le clic.
	_effectuer_relance.call_deferred()


# On tire de nouvelles cartes, en évitant autant que possible celles qu'on vient de voir.
func _effectuer_relance() -> void:
	var titre := titre_niveau.text
	var sous_titre := sous_titre_choix.text
	match mode_choix:
		ModeChoix.ELEMENT:
			var elements := _elements_proposables()
			_melanger_en_evitant(elements, elements_affiches)
			elements_affiches = elements.slice(0, NOMBRE_D_ELEMENTS)
			var aucun: Array[Bonus] = []
			_afficher_choix(ModeChoix.ELEMENT, titre, sous_titre, aucun)
		ModeChoix.NIVEAU:
			var offres: Array[Bonus] = []
			if general_choisi:
				offres = _bonus_generaux(offres_affichees)
			elif element_choisi != null:
				offres = _bonus_de_l_element(element_choisi, offres_affichees)
			else:
				offres = catalogue.disponibles_pour(joueur.bonus_obtenus, joueur)
				_melanger_en_evitant(offres, offres_affichees)
				offres = offres.slice(0, NOMBRE_DE_CHOIX)
			_afficher_choix(ModeChoix.NIVEAU, titre, sous_titre, offres)
		ModeChoix.TRESOR:
			var aucun: Array[Bonus] = []
			var tresors := catalogue_tresor_actuel.disponibles_pour(aucun, joueur)
			_melanger_en_evitant(tresors, offres_affichees)
			_afficher_choix(ModeChoix.TRESOR, titre, sous_titre, tresors.slice(0, NOMBRE_DE_CHOIX))
		ModeChoix.BOUTIQUE:
			# D'autres objets du marchand (pas ceux déjà achetés, ni, si possible, ceux affichés).
			var aucun: Array[Bonus] = []
			var objets := catalogue_boutique.disponibles_pour(aucun, joueur)
			_melanger_en_evitant(objets, offres_affichees)
			var nombre := maxi(offres_affichees.size(), NOMBRE_DE_CHOIX)
			# assign() : on remplit la liste du marchand lui-même (voir ouvrir_boutique).
			offres_affichees.assign(objets.slice(0, nombre))
			_afficher_choix(ModeChoix.BOUTIQUE, titre, sous_titre, offres_affichees)


# Mélange la liste au hasard, puis met en premier ceux qui ne sont pas dans « a_eviter ».
func _melanger_en_evitant(liste: Array, a_eviter: Array) -> void:
	liste.shuffle()
	var nouveaux: Array = []
	var deja_vus: Array = []
	for element in liste:
		if element in a_eviter:
			deja_vus.append(element)
		else:
			nouveaux.append(element)
	liste.assign(nouveaux + deja_vus)


# « Partir » (boutique) : on referme, si l'attente du début est passée.
func _partir_boutique() -> void:
	if _choix_possible():
		_fermer_choix()


# Vrai s'il reste un niveau, une amélioration offerte ou une récompense de boss à choisir.
func _choix_en_attente() -> bool:
	return niveaux_en_attente > 0 or cadeaux_en_attente > 0 or generaux_en_attente > 0 \
		or not cartes_en_attente.is_empty()


func _fermer_choix() -> void:
	ecran_niveau.visible = false
	choix_en_cours = false
	cartes_imposees = false
	# D'autres niveaux (ou améliorations offertes, récompenses de boss) en attente ?
	# On propose le choix suivant ; sinon le jeu reprend.
	# (Coop : à terre, les niveaux attendent qu'on soit relevé, voir Reseau._etre_releve.)
	while _choix_en_attente() and not choix_en_cours and not (joueur.est_mort and Reseau.en_coop()):
		if niveaux_en_attente > 0:
			_proposer_niveau()
		elif cadeaux_en_attente > 0:
			_proposer_cadeau()
		elif generaux_en_attente > 0:
			_proposer_general()
		else:
			_proposer_cartes()
	if not choix_en_cours:
		# set_deferred : la pause s'arrête à la fin de l'image en cours. Ainsi, le
		# bouton utilisé pour choisir (Espace, A...) ne déclenche pas aussi une roulade.
		get_tree().set_deferred("paused", false)
		# Après une montée de niveau : 0,5 s sans dégâts pour reprendre ses esprits (étape 249).
		if mode_choix in [ModeChoix.NIVEAU, ModeChoix.ELEMENT, ModeChoix.SORT]:
			joueur.protection_restante = Joueur.PROTECTION_APRES_NIVEAU


# --- Fin de partie : mort ou victoire -------------------------------------------

func _quand_joueur_meurt() -> void:
	# Coop : on tombe à terre (un allié peut nous relever) ; la partie n'est perdue que si toute
	# l'équipe est à terre (Reseau rappelle alors cette fonction).
	if Reseau.en_coop() and not Reseau.partie_perdue:
		annoncer("À terre ! Un allié peut te relever")
		return
	# On arrête tout de suite de compter les statistiques (et le chronomètre).
	Statistiques.terminer()
	ecran_niveau.visible = false
	choix_en_cours = false
	niveaux_en_attente = 0
	generaux_en_attente = 0
	cadeaux_en_attente = 0
	cartes_en_attente.clear()
	# « await » : on attend que le minuteur se termine avant de continuer.
	await get_tree().create_timer(DELAI_ECRAN_MORT).timeout
	_afficher_fin("Tu es mort", COULEUR_MORT)


# Appelée par la partie quand le mini-boss est vaincu.
func afficher_victoire() -> void:
	Statistiques.terminer()
	# Un bonus est peut-être en train d'être choisi : on laisse d'abord finir ce choix.
	while choix_en_cours:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	_afficher_fin("Victoire !", COULEUR_VICTOIRE)


func _afficher_fin(titre: String, couleur: Color) -> void:
	if ecran_fin.visible:
		return
	# Si la pause était ouverte (victoire pendant la pause), l'écran de fin la remplace.
	ecran_pause.visible = false
	titre_fin.text = titre
	titre_fin.add_theme_color_override("font_color", couleur)
	TableauFin.remplir(colonne_gauche, colonne_droite, joueur)
	# Coop (étape 248) : on partage son bilan ; le bouton lance la cérémonie des meilleurs.
	if Reseau.est_connecte():
		Reseau.bilan.envoyer_mon_bilan(joueur)
		bouton_hub.text = "La cérémonie !"
	# Pause : tout s'arrête, sauf ce HUD (réglé sur « Process > Mode : Always »).
	get_tree().paused = true
	ecran_fin.visible = true
	# Le bouton reçoit le « focus » : on peut le valider avec Entrée ou la manette.
	bouton_hub.grab_focus()


func _quand_bouton_hub_appuye() -> void:
	# Coop (étape 248) : la cérémonie des meilleurs (interface/ceremonie.gd) ramène ensuite au hub.
	if Reseau.est_connecte() and Ceremonie.lancer(self, Reseau.bilan.bilans_de_la_partie()) != null:
		ecran_fin.visible = false
		return
	Jeu.aller_au_hub()


# --- Pause -------------------------------------------------------------------------

# Échap ou Start ouvre (ou ferme) la pause ; Échap ou B la ferment aussi.
# On ne marque l'appui « traité » que si on s'en est servi : sinon, un menu ouvert
# (maître d'armes, pupitre) doit encore pouvoir se fermer avec Échap.
func _unhandled_input(event: InputEvent) -> void:
	if ecran_pause.visible:
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			fermer_pause()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause") and _pause_possible():
		ouvrir_pause()
		get_viewport().set_input_as_handled()


# Pas de pause par-dessus un autre écran (menu, fin de partie), ni une fois mort. Seule
# exception : l'écran de choix d'un bonus (on peut consulter son inventaire avant de choisir).
func _pause_possible() -> bool:
	var mort := joueur != null and joueur.est_mort
	var libre := not get_tree().paused or ecran_niveau.visible
	return libre and not ecran_fin.visible and not mort


func ouvrir_pause() -> void:
	if not _pause_possible():
		return
	get_tree().paused = true
	# Ouvert depuis l'écran de choix : on le cache le temps de la pause (il revient ensuite).
	pause_sur_choix = ecran_niveau.visible
	ecran_niveau.visible = false
	# set_pressed_no_signal : on coche la case sans déclencher « toggled ».
	case_aide_visee.set_pressed_no_signal(Options.aide_visee)
	case_visee_sorts.set_pressed_no_signal(Options.visee_auto_sorts)
	case_tremblement.set_pressed_no_signal(Options.tremblement_ecran)
	case_lumieres.set_pressed_no_signal(Options.lumieres_torches)
	case_compteur.set_pressed_no_signal(Options.compteur_images)
	# Abandonner : seulement pendant une partie (pas au hub ni dans le bac à sable).
	bouton_abandonner.visible = Jeu.en_partie
	bouton_abandonner.text = TEXTE_ABANDON
	_afficher_lieu()
	inventaire.remplir(joueur)
	ecran_pause.visible = true
	bouton_reprendre.grab_focus()


# 1er appui : on demande de confirmer ; 2e appui : la partie s'arrête, avec l'écran de fin
# (statistiques, puis retour au hub). L'Essence déjà gagnée est gardée.
func _abandonner() -> void:
	if bouton_abandonner.text != TEXTE_ABANDON_CONFIRMER:
		bouton_abandonner.text = TEXTE_ABANDON_CONFIRMER
		return
	Statistiques.terminer()
	# Abandon depuis l'écran de choix : ce choix n'aura pas lieu.
	pause_sur_choix = false
	choix_en_cours = false
	_afficher_fin("Partie abandonnée", COULEUR_TEXTE)


func fermer_pause() -> void:
	ecran_pause.visible = false
	# Ouvert depuis l'écran de choix : on y revient, et le jeu reste arrêté.
	if pause_sur_choix:
		pause_sur_choix = false
		ecran_niveau.visible = true
		if _choix_possible():
			_donner_focus()
		return
	# À la fin de l'image : la touche utilisée pour fermer ne déclenche rien d'autre.
	get_tree().set_deferred("paused", false)


# --- Inventaire (dans le menu Pause) ---------------------------------------------

# Sous le titre « Pause » : le message du lieu (salle, vague, ce qu'il faut faire).
# Il n'est plus affiché pendant le jeu (voir message_lieu.gd).
func _afficher_lieu() -> void:
	var message := get_tree().get_first_node_in_group(MessageLieu.GROUPE) as Label
	texte_lieu.text = message.text if message != null else ""
	texte_lieu.visible = not texte_lieu.text.is_empty()
