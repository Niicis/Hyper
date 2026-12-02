# hud.gd
# L'interface affichée par-dessus le jeu (« HUD ») :
# - en haut à gauche : vie, expérience, or, éléments de l'arme et objets ;
# - en bas à gauche : l'aide des commandes ; en bas à droite : le sort et sa recharge
#   (au tactile, ces deux-là sont remplacés par les commandes tactiles) ;
# - l'écran de choix, qui sert à trois choses : choisir 1 bonus parmi 3 (niveau ;
#   on peut aussi le « vendre » : prendre de l'or à la place),
#   1 trésor parmi 3 (coffre), ou acheter des objets (boutique du Shopper) ;
# - l'écran de fin de partie (« Tu es mort » ou « Victoire ! ») avec le tableau
#   des statistiques et le bouton de retour au hub ;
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
# La carte « Général » (bonus simples et cumulables : vie, dégâts...), à côté des éléments.
const ICONE_GENERAL: String = "⭐"
const COULEUR_GENERAL: Color = Color(0.95, 0.88, 0.65)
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
const COULEUR_SECTION: Color = Color(1, 0.85, 0.35)
const COULEUR_TEXTE: Color = Color(0.9, 0.9, 0.95)
const COULEUR_GRISEE: Color = Color(0.5, 0.5, 0.55)
const COULEUR_ESSENCE: Color = Color(0.45, 0.85, 1.0)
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
var choix_en_cours: bool = false
var mode_choix: ModeChoix = ModeChoix.NIVEAU
# Les offres affichées (la boutique les réaffiche après chaque achat).
var offres_affichees: Array[Bonus] = []
# Les éléments proposés (1re étape de la montée de niveau).
var elements_affiches: Array[Element] = []
# L'élément choisi à la 1re étape (pour relancer les améliorations de cet élément) ; null sinon.
var element_choisi: Element = null
# 1re étape : la carte « Général » est-elle proposée ? 2e étape : a-t-elle été choisie ?
var general_propose: bool = false
var general_choisi: bool = false
# Le catalogue du coffre ouvert (pour relancer les trésors).
var catalogue_tresor_actuel: CatalogueBonus = null
# Relances qu'il reste (le HUD est recréé à chaque partie : on repart à 3).
var relances_restantes: int = RELANCES_PAR_PARTIE
# Temps restant avant de pouvoir choisir (0 = on peut choisir).
var temps_avant_choix: float = 0.0

@onready var barre_vie: ProgressBar = $BarreVie
@onready var texte_vie: Label = $BarreVie/TexteVie
@onready var barre_experience: ProgressBar = $BarreExperience
@onready var texte_niveau: Label = $BarreExperience/TexteNiveau
@onready var texte_or: Label = $TexteOr
@onready var texte_essence: Label = $TexteEssence
@onready var aide: Label = $Aide
@onready var conteneur_sort: VBoxContainer = $Sort
@onready var texte_sort: Label = $Sort/TexteSort
@onready var barre_sort: ProgressBar = $Sort/BarreSort
@onready var commandes_tactiles: CommandesTactiles = $CommandesTactiles
@onready var ecran_niveau: Control = $EcranNiveau
@onready var titre_niveau: Label = $EcranNiveau/Defilement/Centre/Boite/Titre
@onready var sous_titre_choix: Label = $EcranNiveau/Defilement/Centre/Boite/SousTitre
@onready var cartes: BoxContainer = $EcranNiveau/Defilement/Centre/Boite/Cartes
@onready var bouton_partir: Button = $EcranNiveau/Defilement/Centre/Boite/BoutonPartir
@onready var bouton_vendre: Button = $EcranNiveau/Defilement/Centre/Boite/BoutonVendre
@onready var bouton_relancer: Button = $EcranNiveau/Defilement/Centre/Boite/BoutonRelancer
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
@onready var case_aide_visee: CheckButton = \
	$EcranPause/Defilement/Centre/Panneau/Boite/CaseAideVisee
@onready var case_tremblement: CheckButton = \
	$EcranPause/Defilement/Centre/Panneau/Boite/CaseTremblement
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
	bouton_reprendre.pressed.connect(fermer_pause)
	bouton_abandonner.pressed.connect(_abandonner)
	case_aide_visee.toggled.connect(Options.definir_aide_visee)
	case_tremblement.toggled.connect(Options.definir_tremblement_ecran)
	commandes_tactiles.pause_demandee.connect(ouvrir_pause)
	Progression.coup_debloque.connect(_quand_coup_debloque)
	Progression.essence_changee.connect(_afficher_essence)
	_afficher_essence(Progression.essence())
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
	var points_de_vie := joueur.points_de_vie
	points_de_vie.points_changes.connect(_afficher_vie)
	points_de_vie.mort.connect(_quand_joueur_meurt)
	_afficher_vie(points_de_vie.actuels, points_de_vie.maximum)
	var experience := joueur.experience
	experience.experience_changee.connect(_afficher_experience)
	experience.niveau_gagne.connect(_quand_niveau_gagne)
	_afficher_experience(experience.actuelle, experience.necessaire(), experience.niveau)
	joueur.or_change.connect(_afficher_or)
	_afficher_or(joueur.or_possede)
	joueur.lanceur_sort.sort_change.connect(_afficher_sort)
	_afficher_sort(joueur.lanceur_sort.sort)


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
	titre_niveau.add_theme_font_size_override("font_size", 44 if etroit else 60)
	# Le menu Pause (et son inventaire) prend la largeur de l'écran, sans dépasser.
	boite_pause.custom_minimum_size.x = minf(LARGEUR_PAUSE_MAX, Ecran.largeur() - MARGES_PAUSE)
	if ecran_niveau.visible:
		_remplir_cartes()


# La recharge du sort se lit à chaque image.
# (Le HUD continue de tourner pendant la pause : l'attente de l'écran de choix avance.)
func _process(delta: float) -> void:
	if joueur != null and joueur.lanceur_sort.sort != null:
		barre_sort.value = joueur.lanceur_sort.progression_recharge()
	if temps_avant_choix > 0.0:
		temps_avant_choix = maxf(temps_avant_choix - delta, 0.0)
		_montrer_attente_choix()
		if temps_avant_choix <= 0.0:
			_donner_focus()


func _afficher_vie(actuels: float, maximum: float) -> void:
	barre_vie.max_value = maximum
	barre_vie.value = actuels
	# « %d / %d » : les deux %d sont remplacés par les deux nombres du tableau.
	texte_vie.text = "%d / %d" % [roundi(actuels), roundi(maximum)]


func _afficher_experience(actuelle: float, necessaire: float, niveau: int) -> void:
	barre_experience.max_value = necessaire
	barre_experience.value = actuelle
	texte_niveau.text = "Niveau %d   %d / %d" % [niveau, roundi(actuelle), roundi(necessaire)]


func _afficher_or(total: int) -> void:
	texte_or.text = "Or : %d" % total


func _afficher_essence(total: int) -> void:
	texte_essence.text = "Essence : %d" % total


func _afficher_sort(sort: Sort) -> void:
	if sort == null:
		texte_sort.text = "Aucun sort"
		return
	var nom := sort.nom_avec_niveau()
	# Le nombre d'utilisations d'affilée (objets compris, ex. Parchemin d'écho).
	var utilisations := joueur.lanceur_sort.charges_max()
	if utilisations > 1:
		nom += " ×%d" % utilisations
	texte_sort.text = "Sort : %s   (L, molette ou RB)" % nom
	texte_sort.add_theme_color_override("font_color", sort.couleur)


# --- Annonces ------------------------------------------------------------------

func _quand_coup_debloque(_arme: Arme, attaque: Attaque) -> void:
	var texte := "Nouveau coup débloqué : %s !" % attaque.nom
	_annoncer(texte + "\nÉquipe-le chez le maître d'armes, dans le hub.")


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
	if joueur.est_mort:
		return
	niveaux_en_attente += 1
	if not choix_en_cours:
		_proposer_niveau()


# Une montée de niveau se fait en deux étapes :
# 1. choisir un élément parmi 2 tirés au hasard (ceux qui ont encore des bonus à prendre),
#    ou la carte « Général » ;
# 2. choisir 1 amélioration parmi 3 de cet élément (voir _choisir_element),
#    ou 1 bonus général parmi 3 (voir _choisir_general).
func _proposer_niveau() -> void:
	niveaux_en_attente -= 1
	if catalogue == null:
		return
	element_choisi = null
	general_choisi = false
	var titre := "Niveau %d !" % joueur.experience.niveau
	# Niveaux 10, 20 : l'amélioration du sort (s'il en a encore une), à la place du reste.
	var niveau_du_sort := joueur.experience.niveau % NIVEAUX_PAR_AMELIORATION_SORT == 0
	if niveau_du_sort and joueur.lanceur_sort.peut_ameliorer():
		var aucun_bonus: Array[Bonus] = []
		_afficher_choix(ModeChoix.SORT, titre, "Amélioration de ton sort", aucun_bonus)
		return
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
	elements_affiches = elements.slice(0, NOMBRE_D_ELEMENTS)
	general_propose = not _bonus_generaux().is_empty()
	var aucun: Array[Bonus] = []
	_afficher_choix(ModeChoix.ELEMENT, titre, "Choisis un élément", aucun)


# Les éléments qui ont encore au moins un bonus disponible pour le joueur.
func _elements_proposables() -> Array[Element]:
	var elements: Array[Element] = []
	for bonus in catalogue.disponibles_pour(joueur.bonus_obtenus, joueur):
		var element := _element_du_bonus(bonus)
		if element != null and not element in elements:
			elements.append(element)
	return elements


# L'élément d'un bonus de niveau : celui qu'il pose (bonus d'élément) ou celui qu'il
# demande (amélioration) ; null s'il n'en a pas (ex. Allonge).
func _element_du_bonus(bonus: Bonus) -> Element:
	if bonus is BonusElement:
		return (bonus as BonusElement).element
	if bonus is Amelioration:
		return (bonus as Amelioration).element_requis
	return null


# Jusqu'à 3 bonus de cet élément, tirés au hasard. S'il en manque, on complète avec les
# bonus qui n'ont pas d'élément (ex. Allonge ; pas les bonus généraux, qui ont leur carte).
# « a_eviter » : ceux qu'on préfère ne pas reproposer (une relance).
func _bonus_de_l_element(element: Element, a_eviter: Array = []) -> Array[Bonus]:
	var de_l_element: Array[Bonus] = []
	var sans_element: Array[Bonus] = []
	for bonus in catalogue.disponibles_pour(joueur.bonus_obtenus, joueur):
		var son_element := _element_du_bonus(bonus)
		if son_element == element:
			de_l_element.append(bonus)
		elif son_element == null and not bonus.est_general():
			sans_element.append(bonus)
	_melanger_en_evitant(de_l_element, a_eviter)
	_melanger_en_evitant(sans_element, a_eviter)
	var offres := de_l_element.slice(0, NOMBRE_DE_CHOIX)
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
	return generaux.slice(0, NOMBRE_DE_CHOIX)


# 1re étape : la carte « Général » choisie : on propose 3 bonus généraux (2e étape).
func _choisir_general() -> void:
	if not _choix_possible():
		return
	_afficher_bonus_generaux.call_deferred()


func _afficher_bonus_generaux() -> void:
	element_choisi = null
	general_choisi = true
	var sous_titre := "Choisis une amélioration : %s Général" % ICONE_GENERAL
	_afficher_choix(ModeChoix.NIVEAU, titre_niveau.text, sous_titre, _bonus_generaux())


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
func ouvrir_boutique(offres: Array[Bonus]) -> void:
	if joueur == null or choix_en_cours:
		return
	_afficher_choix(ModeChoix.BOUTIQUE, "Boutique du Shopper", "", offres)


func _afficher_choix(
	mode: ModeChoix, titre: String, sous_titre: String, offres: Array[Bonus]
) -> void:
	mode_choix = mode
	offres_affichees = offres
	choix_en_cours = true
	# Pause : tout s'arrête, sauf ce HUD (réglé sur « Process > Mode : Always »).
	get_tree().paused = true
	titre_niveau.text = titre
	sous_titre_choix.text = sous_titre
	# La boutique a un bouton « Partir » : on peut acheter plusieurs objets, ou aucun.
	bouton_partir.visible = mode == ModeChoix.BOUTIQUE
	# Montée de niveau ou coffre : on peut prendre de l'or au lieu du bonus ou du trésor.
	bouton_vendre.visible = mode != ModeChoix.BOUTIQUE
	bouton_vendre.text = "Prendre de l'or à la place (+%d or)" % _or_de_vente()
	# Relancer : pour les niveaux et les trésors (pas la boutique), tant qu'il en reste.
	bouton_relancer.visible = mode != ModeChoix.BOUTIQUE and mode != ModeChoix.SORT
	bouton_relancer.disabled = relances_restantes <= 0
	if relances_restantes > 0:
		bouton_relancer.text = "Relancer (%d restante%s)" % [
			relances_restantes, "s" if relances_restantes > 1 else ""
		]
	else:
		bouton_relancer.text = "Plus de relance"
	# On ne peut pas choisir tout de suite (voir DELAI_AVANT_CHOIX). Aucun bouton n'a
	# le focus pendant ce temps : Espace ou A ne choisissent rien non plus.
	temps_avant_choix = DELAI_AVANT_CHOIX
	get_viewport().gui_release_focus()
	_montrer_attente_choix()
	ecran_niveau.visible = true
	_remplir_cartes()


func _choix_possible() -> bool:
	return temps_avant_choix <= 0.0


# Les cartes et les boutons passent du transparent à l'opaque pendant l'attente.
func _montrer_attente_choix() -> void:
	var avancement := 1.0 - temps_avant_choix / DELAI_AVANT_CHOIX
	var opacite := lerpf(OPACITE_CARTES_DEPART, 1.0, avancement)
	for controle: Control in [cartes, bouton_vendre, bouton_partir, bouton_relancer]:
		controle.modulate.a = opacite


# (Re)crée une carte par offre.
func _remplir_cartes() -> void:
	for ancienne in cartes.get_children():
		cartes.remove_child(ancienne)
		ancienne.queue_free()
	if mode_choix == ModeChoix.BOUTIQUE:
		sous_titre_choix.text = "Ton or : %d" % joueur.or_possede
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
	if _choix_possible():
		_donner_focus()


# La première carte possible reçoit le « focus » : on peut choisir au clavier ou à la manette.
func _donner_focus() -> void:
	for carte in cartes.get_children():
		var bouton := carte as Button
		if bouton != null and not bouton.disabled:
			bouton.grab_focus.call_deferred()
			return
	if bouton_partir.visible:
		bouton_partir.grab_focus.call_deferred()


# Fabrique un bouton « carte » pour un bonus : son nom, sa description, sa couleur.
func _creer_carte(bonus: Bonus) -> Button:
	var carte := Button.new()
	# Écran large : cartes côte à côte ; écran étroit : cartes plus larges, l'une sous l'autre.
	if Ecran.est_etroit():
		carte.custom_minimum_size = Vector2(minf(440.0, Ecran.largeur() - 60.0), 130)
	else:
		carte.custom_minimum_size = Vector2(280, 190)
	# En haut, la catégorie en majuscules (SORT, OBJET, ÉLÉMENT), puis le nom et la description.
	var texte := "%s\n%s\n\n%s" % [
		bonus.categorie().to_upper(), bonus.nom_avec_icone(), bonus.description
	]
	if bonus is BonusSort and joueur.lanceur_sort.sort != null:
		texte += "\n(remplace : %s)" % joueur.lanceur_sort.sort.nom_avec_icone()
	if mode_choix == ModeChoix.BOUTIQUE:
		var prix := (bonus as Objet).prix if bonus is Objet else 0
		if not bonus.est_disponible(joueur):
			texte += "\n\nDéjà acheté"
			carte.disabled = true
		elif joueur.or_possede < prix:
			texte += "\n\nPrix : %d or (pas assez d'or)" % prix
			carte.disabled = true
		else:
			texte += "\n\nPrix : %d or" % prix
	carte.text = texte
	_styliser_carte(carte, bonus.couleur)
	return carte


# La carte d'un élément (1re étape de la montée de niveau) : son nom, ce qu'il fait,
# et combien d'améliorations il propose encore.
func _creer_carte_element(element: Element) -> Button:
	var carte := Button.new()
	if Ecran.est_etroit():
		carte.custom_minimum_size = Vector2(minf(440.0, Ecran.largeur() - 60.0), 130)
	else:
		carte.custom_minimum_size = Vector2(280, 190)
	var nombre := 0
	for bonus in catalogue.disponibles_pour(joueur.bonus_obtenus, joueur):
		if _element_du_bonus(bonus) == element:
			nombre += 1
	var reste := "1 amélioration possible" if nombre == 1 else "%d améliorations possibles" % nombre
	# (Ce que fait l'élément est expliqué dans le Lexique du menu Pause.)
	carte.text = "ÉLÉMENT\n%s\n\n%s" % [element.nom_avec_icone(), reste]
	_styliser_carte(carte, element.couleur)
	return carte


# La carte « Général » (1re étape de la montée de niveau), à côté des éléments.
func _creer_carte_generale() -> Button:
	var carte := Button.new()
	if Ecran.est_etroit():
		carte.custom_minimum_size = Vector2(minf(440.0, Ecran.largeur() - 60.0), 130)
	else:
		carte.custom_minimum_size = Vector2(280, 190)
	carte.text = "BONUS SIMPLES\n%s Général\n\n%s\n\n%s" % [
		ICONE_GENERAL, "Vie, dégâts, vitesse, recharge, portée...", "Souvent cumulables"
	]
	_styliser_carte(carte, COULEUR_GENERAL)
	return carte


# La carte de l'amélioration du sort : son prochain niveau et ce qu'il apporte.
func _creer_carte_sort(version: Sort) -> Button:
	var carte := Button.new()
	if Ecran.est_etroit():
		carte.custom_minimum_size = Vector2(minf(440.0, Ecran.largeur() - 60.0), 130)
	else:
		carte.custom_minimum_size = Vector2(320, 190)
	carte.text = "SORT — NIVEAU %d\n%s\n\n%s" % [
		version.niveau, version.nom_avec_icone(), version.description_amelioration
	]
	_styliser_carte(carte, version.couleur)
	return carte


func _choisir_amelioration_sort() -> void:
	if not _choix_possible():
		return
	joueur.lanceur_sort.ameliorer()
	_fermer_choix()


# L'apparence commune des cartes : texte de la couleur donnée, cadre de la même couleur.
func _styliser_carte(carte: Button, couleur: Color) -> void:
	carte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	carte.add_theme_font_size_override("font_size", 17)
	carte.add_theme_color_override("font_color", couleur)
	carte.add_theme_color_override("font_hover_color", Color.WHITE)
	carte.add_theme_color_override("font_focus_color", Color.WHITE)
	carte.add_theme_color_override("font_disabled_color", COULEUR_GRISEE)
	# Un cadre de la couleur de la carte (une « StyleBox »).
	var cadre := StyleBoxFlat.new()
	cadre.bg_color = Color(0.1, 0.1, 0.13, 0.95)
	cadre.border_color = couleur
	cadre.set_border_width_all(3)
	cadre.set_corner_radius_all(10)
	cadre.set_content_margin_all(14)
	carte.add_theme_stylebox_override("normal", cadre)
	carte.add_theme_stylebox_override("disabled", cadre)
	# Survolée ou sélectionnée : le même cadre, un peu plus clair.
	var cadre_actif := cadre.duplicate() as StyleBoxFlat
	cadre_actif.bg_color = Color(0.2, 0.2, 0.26, 0.98)
	carte.add_theme_stylebox_override("hover", cadre_actif)
	carte.add_theme_stylebox_override("focus", cadre_actif)
	carte.add_theme_stylebox_override("pressed", cadre_actif)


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
		var prix := (bonus as Objet).prix if bonus is Objet else 0
		if not bonus.est_disponible(joueur) or not joueur.depenser_or(prix):
			return
		joueur.appliquer_bonus(bonus)
		# call_deferred : on ne supprime pas la carte pendant qu'elle signale le clic.
		_remplir_cartes.call_deferred()
		return
	joueur.appliquer_bonus(bonus)
	_fermer_choix()


# « Relancer » : un nouveau tirage des cartes affichées (3 relances par partie).
func _relancer() -> void:
	if not _choix_possible() or relances_restantes <= 0:
		return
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


func _fermer_choix() -> void:
	ecran_niveau.visible = false
	choix_en_cours = false
	# D'autres niveaux en attente ? On propose le bonus suivant ; sinon le jeu reprend.
	while niveaux_en_attente > 0 and not choix_en_cours:
		_proposer_niveau()
	if not choix_en_cours:
		# set_deferred : la pause s'arrête à la fin de l'image en cours. Ainsi, le
		# bouton utilisé pour choisir (Espace, A...) ne déclenche pas aussi une roulade.
		get_tree().set_deferred("paused", false)


# --- Fin de partie : mort ou victoire -------------------------------------------

func _quand_joueur_meurt() -> void:
	# On arrête tout de suite de compter les statistiques (et le chronomètre).
	Statistiques.terminer()
	ecran_niveau.visible = false
	choix_en_cours = false
	niveaux_en_attente = 0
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
	_remplir_tableau()
	# Pause : tout s'arrête, sauf ce HUD (réglé sur « Process > Mode : Always »).
	get_tree().paused = true
	ecran_fin.visible = true
	# Le bouton reçoit le « focus » : on peut le valider avec Entrée ou la manette.
	bouton_hub.grab_focus()


func _quand_bouton_hub_appuye() -> void:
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


# Pas de pause par-dessus un autre écran (choix d'un bonus, menu, fin de partie),
# ni une fois mort.
func _pause_possible() -> bool:
	var mort := joueur != null and joueur.est_mort
	return not get_tree().paused and not ecran_fin.visible and not mort


func ouvrir_pause() -> void:
	if not _pause_possible():
		return
	get_tree().paused = true
	# set_pressed_no_signal : on coche la case sans déclencher « toggled ».
	case_aide_visee.set_pressed_no_signal(Options.aide_visee)
	case_tremblement.set_pressed_no_signal(Options.tremblement_ecran)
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
	_afficher_fin("Partie abandonnée", COULEUR_TEXTE)


func fermer_pause() -> void:
	ecran_pause.visible = false
	# À la fin de l'image : la touche utilisée pour fermer ne déclenche rien d'autre.
	get_tree().set_deferred("paused", false)


# --- Inventaire (dans le menu Pause) ---------------------------------------------

# Sous le titre « Pause » : le message du lieu (salle, vague, ce qu'il faut faire).
# Il n'est plus affiché pendant le jeu (voir message_lieu.gd).
func _afficher_lieu() -> void:
	var message := get_tree().get_first_node_in_group(MessageLieu.GROUPE) as Label
	texte_lieu.text = message.text if message != null else ""
	texte_lieu.visible = not texte_lieu.text.is_empty()


# --- Tableau des statistiques -----------------------------------------------------

# Remplit les deux colonnes du tableau avec les statistiques de la partie.
func _remplir_tableau() -> void:
	_vider(colonne_gauche)
	_vider(colonne_droite)

	# Colonne de gauche : résumé, combat, records.
	_ajouter_section(colonne_gauche, "Résumé")
	_ajouter_ligne(colonne_gauche, "Durée", _formater_duree(Statistiques.duree))
	# Ex. « Glacier · salle 3 / 6 », ou « Glacier · boss ».
	var salle := "salle %d / %d" % [Statistiques.salle_atteinte, Statistiques.nombre_salles]
	if Statistiques.boss_atteint:
		salle = "boss"
	_ajouter_ligne(colonne_gauche, "Atteint", "%s · %s" % [Statistiques.monde_atteint, salle])
	_ajouter_ligne(colonne_gauche, "Niveau atteint", str(joueur.experience.niveau))
	_ajouter_ligne(colonne_gauche, "Ennemis vaincus", str(Statistiques.ennemis_vaincus))
	_ajouter_ligne(colonne_gauche, "Or gagné", str(Statistiques.or_gagne))
	var essence := str(Statistiques.essence_gagnee)
	if Statistiques.prime_victoire > 0:
		essence += "  (dont prime %d)" % Statistiques.prime_victoire
	_ajouter_ligne(colonne_gauche, "Essence gagnée", essence, COULEUR_ESSENCE)

	_ajouter_section(colonne_gauche, "Combat")
	_ajouter_ligne(colonne_gauche, "Dégâts infligés", str(roundi(Statistiques.degats_infliges)))
	_ajouter_ligne(colonne_gauche, "Dégâts subis", str(roundi(Statistiques.degats_subis)))
	var soins := str(roundi(Statistiques.soins_recus))
	_ajouter_ligne(colonne_gauche, "Soins reçus (hors fontaine)", soins)
	var etourdi := "%.1f s" % Statistiques.temps_etourdissement
	_ajouter_ligne(colonne_gauche, "Ennemis étourdis (éléments)", etourdi)

	_ajouter_section(colonne_gauche, "Records")
	var gros_coup := "-"
	if Statistiques.plus_gros_coup > 0.0:
		gros_coup = "%d (%s)" % [roundi(Statistiques.plus_gros_coup), Statistiques.nom_plus_gros_coup]
	_ajouter_ligne(colonne_gauche, "Plus gros coup", gros_coup)
	_ajouter_ligne(colonne_gauche, "Attaque la plus utilisée", _attaque_la_plus_utilisee())

	# Colonne de droite : arme, éléments, bonus choisis.
	var arme := joueur.combat.arme_originale
	_ajouter_section(colonne_droite, "Arme : %s" % arme.nom)
	_ajouter_ligne(colonne_droite, "Utilisations gagnées", "+%d" % Statistiques.utilisations_arme)
	_ajouter_ligne(colonne_droite, "Niveau de l'arme", str(Progression.niveau(arme)))
	for nom_coup in Statistiques.coups_debloques:
		_ajouter_ligne(colonne_droite, "Nouveau coup : %s" % nom_coup, "", COULEUR_SECTION)

	_ajouter_section(colonne_droite, "Éléments")
	var elements := _elements_choisis()
	if elements.is_empty():
		_ajouter_ligne(colonne_droite, "Aucun élément choisi", "")
	for element in elements:
		_ajouter_ligne(colonne_droite, element.nom, _decrire_element(element), element.couleur)

	_ajouter_section(colonne_droite, "Bonus, sorts et objets")
	if joueur.bonus_obtenus.is_empty():
		_ajouter_ligne(colonne_droite, "Aucun", "")
	var deja_listes: Array[Bonus] = []
	for bonus in joueur.bonus_obtenus:
		if bonus in deja_listes:
			continue
		deja_listes.append(bonus)
		# Un bonus pris plusieurs fois (bonus général) : « ❤ Vigueur ×3 ».
		var nombre := joueur.bonus_obtenus.count(bonus)
		var nom := bonus.nom_avec_icone()
		if nombre > 1:
			nom += " ×%d" % nombre
		_ajouter_ligne(colonne_droite, nom, "", bonus.couleur)


# Les éléments apportés par les bonus choisis (chacun une seule fois).
func _elements_choisis() -> Array[Element]:
	var liste: Array[Element] = []
	for bonus in joueur.bonus_obtenus:
		if bonus is BonusElement:
			var element := (bonus as BonusElement).element
			if element != null and not element in liste:
				liste.append(element)
	return liste


# Ex. « 165 dégâts · 33 × Brûlure », « 0 dégâts · 85 × Foudre · 12 × Étourdi »,
# ou pour un élément sans statut (le vent) : « 40 coups ».
func _decrire_element(element: Element) -> String:
	var infos := Statistiques.infos_element(element)
	if element.statut == null:
		return "%d coups" % infos["poses"]
	var texte := "%d dégâts" % roundi(infos["degats"])
	if element.statut != null:
		texte += " · %d × %s" % [infos["poses"], element.statut.nom]
		if element.statut.statut_au_max != null:
			texte += " · %d × %s" % [infos["declenchements"], element.statut.statut_au_max.nom]
	return texte


func _attaque_la_plus_utilisee() -> String:
	var meilleure := -1
	var nombre_max := 0
	for partie in Statistiques.attaques_lancees:
		var nombre: int = Statistiques.attaques_lancees[partie]
		if nombre > nombre_max:
			nombre_max = nombre
			meilleure = partie
	if meilleure < 0:
		return "-"
	return "%s (%d fois)" % [Arme.NOMS_PARTIES[meilleure], nombre_max]


# 754 secondes -> « 12 min 34 s ».
func _formater_duree(secondes: float) -> String:
	var minutes := floori(secondes / 60.0)
	var reste := floori(secondes) - minutes * 60
	return "%d min %02d s" % [minutes, reste]


func _vider(colonne: VBoxContainer) -> void:
	for enfant in colonne.get_children():
		colonne.remove_child(enfant)
		enfant.queue_free()


# Un titre de section (doré), avec un peu d'espace au-dessus sauf en haut de colonne.
func _ajouter_section(colonne: VBoxContainer, titre: String) -> void:
	var etiquette := Label.new()
	etiquette.text = titre
	etiquette.add_theme_font_size_override("font_size", 21)
	etiquette.add_theme_color_override("font_color", COULEUR_SECTION)
	if colonne.get_child_count() > 0:
		etiquette.custom_minimum_size.y = 40
		etiquette.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	colonne.add_child(etiquette)


# Une ligne du tableau : le nom à gauche, la valeur à droite.
func _ajouter_ligne(
	colonne: VBoxContainer, nom: String, valeur: String, couleur: Color = COULEUR_TEXTE
) -> void:
	var ligne := HBoxContainer.new()
	var etiquette_nom := Label.new()
	etiquette_nom.text = nom
	etiquette_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiquette_nom.add_theme_font_size_override("font_size", 17)
	etiquette_nom.add_theme_color_override("font_color", couleur)
	var etiquette_valeur := Label.new()
	etiquette_valeur.text = valeur
	etiquette_valeur.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	etiquette_valeur.add_theme_font_size_override("font_size", 17)
	ligne.add_child(etiquette_nom)
	ligne.add_child(etiquette_valeur)
	colonne.add_child(ligne)
