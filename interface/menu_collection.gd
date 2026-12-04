# menu_collection.gd
# Le menu de la Collectionneuse, un personnage du hub. On y dépense l'Essence
# (la monnaie permanente) pour débloquer des armes, des sorts et des objets.
# Ce qui est débloqué peut ensuite apparaître en partie (coffres, Shopper) ou
# être choisi chez le maître d'armes (arme, sort de départ).
# La liste et les prix viennent du fichier donnees/collection/catalogue.tres
# (via l'autoload Progression) : ajouter quelque chose à débloquer = l'y ajouter.
# Une chose peut demander un exploit (Deblocage.exploit) : tant qu'il n'est pas réussi,
# elle s'affiche « ??? » avec l'exploit et la progression (autoload Exploits).
class_name MenuCollection
extends CanvasLayer

# Couleur des cartes « ??? » (exploit à réussir), et des cartes d'armes.
const COULEUR_MYSTERE: Color = Color(0.75, 0.65, 0.95)
const COULEUR_ARME: Color = Color(0.82, 0.84, 0.9)
# Les cartes apparaissent l'une après l'autre, à ce rythme (en secondes) ; au-delà de
# RANG_MAX_ANIME, les suivantes arrivent toutes ensemble (sinon ce serait trop long).
const ECART_APPARITION: float = 0.035
const RANG_MAX_ANIME: int = 12
# Largeur du contenu du menu, au plus ; et la place prise par les marges (panneau + écran).
const LARGEUR_MAX: float = 720.0
const MARGES: float = 88.0
const TEXTE_AIDE: String = (
	"Dépense ton Essence pour débloquer de nouvelles choses. Les « ??? » demandent"
	+ " d'abord un exploit, réussi en jouant (toutes parties confondues)."
)

var largeur_contenu: float = LARGEUR_MAX
# Les exploits réussis depuis la dernière visite (chemins de leurs fichiers) : marqués ✨.
var exploits_nouveaux := PackedStringArray()

@onready var defilement: ScrollContainer = $Defilement
@onready var boite: VBoxContainer = $Defilement/Centre/Panneau/Boite
@onready var texte_essence: Label = $Defilement/Centre/Panneau/Boite/TexteEssence
@onready var liste: VBoxContainer = $Defilement/Centre/Panneau/Boite/Liste
@onready var aide: Label = $Defilement/Centre/Panneau/Boite/Aide
@onready var bouton_fermer: Button = $Defilement/Centre/Panneau/Boite/BoutonFermer


func _ready() -> void:
	visible = false
	bouton_fermer.pressed.connect(fermer)
	Ecran.disposition_changee.connect(_adapter_a_l_ecran)


func est_ouvert() -> bool:
	return visible


func ouvrir() -> void:
	_adapter_a_l_ecran()
	# Pause : le hub s'arrête, sauf ce menu (réglé sur « Process > Mode : Always »).
	get_tree().paused = true
	visible = true
	# Les exploits réussis depuis la dernière visite : on les marque ✨, puis ils sont « vus ».
	exploits_nouveaux = Exploits.nouveaux(true)
	_rafraichir.call_deferred(TEXTE_AIDE, true)


func fermer() -> void:
	visible = false
	# À la fin de l'image : la touche utilisée pour fermer ne déclenche rien d'autre.
	get_tree().set_deferred("paused", false)


# Échap (ou B sur la manette) ferme aussi le menu.
func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		fermer()
		get_viewport().set_input_as_handled()


func _adapter_a_l_ecran() -> void:
	largeur_contenu = minf(LARGEUR_MAX, Ecran.largeur() - MARGES)
	boite.custom_minimum_size.x = largeur_contenu
	if visible:
		_rafraichir.call_deferred(aide.text)


# Reconstruit la liste, rangée en trois sections : armes, sorts, objets.
# « animer » : les cartes apparaissent l'une après l'autre (à l'ouverture du menu).
# « a_feter » : ce qu'on vient de débloquer ; sa carte fait une petite fête.
# Appelée avec call_deferred : on ne supprime pas une carte au moment même où elle
# signale qu'on vient de la choisir.
func _rafraichir(message: String, animer := false, a_feter: Resource = null) -> void:
	texte_essence.text = "💎 Ton Essence : %d" % Progression.essence()
	for enfant in liste.get_children():
		liste.remove_child(enfant)
		enfant.queue_free()
	var premier: CarteChoix = null
	var carte_a_feter: CarteChoix = null
	var rang := 0
	for section in ["Armes", "Sorts", "Objets"]:
		var deblocages := _deblocages_de_la_section(section)
		if deblocages.is_empty():
			continue
		var titre := Label.new()
		titre.text = section
		titre.theme_type_variation = &"Section"
		titre.add_theme_font_size_override("font_size", 22)
		liste.add_child(titre)
		for deblocage in deblocages:
			var carte := _creer_carte(deblocage)
			liste.add_child(carte)
			if animer:
				carte.animer_apparition(mini(rang, RANG_MAX_ANIME), ECART_APPARITION)
			rang += 1
			if premier == null and carte.choisissable and not carte.disabled:
				premier = carte
			if a_feter != null and deblocage.contenu == a_feter:
				carte_a_feter = carte
	aide.text = message
	# Le focus : on peut tout faire au clavier ou à la manette.
	if premier != null:
		premier.grab_focus.call_deferred(Ecran.tactile)
	else:
		bouton_fermer.grab_focus.call_deferred()
	if carte_a_feter != null:
		_feter.call_deferred(carte_a_feter)


# La carte de ce qu'on vient de débloquer : on la fait voir (la liste défile jusqu'à
# elle, une fois les cartes placées), et elle fait une petite fête.
func _feter(carte: CarteChoix) -> void:
	await get_tree().process_frame
	if is_instance_valid(carte) and carte.is_inside_tree():
		defilement.ensure_control_visible(carte)
		carte.celebrer()


func _deblocages_de_la_section(section: String) -> Array[Deblocage]:
	var resultat: Array[Deblocage] = []
	if Progression.collection == null:
		return resultat
	for deblocage in Progression.collection.deblocages:
		var contenu := deblocage.contenu
		var dans_la_section := (
			(section == "Armes" and contenu is Arme)
			or (section == "Sorts" and contenu is Sort)
			or (section == "Objets" and contenu is Objet)
		)
		if dans_la_section:
			resultat.append(deblocage)
	# D'abord ce qu'on peut acheter, puis les « ??? » (exploit à réussir), puis ce qui est débloqué.
	# sort_custom range la liste avec notre règle de comparaison.
	resultat.sort_custom(func(a: Deblocage, b: Deblocage) -> bool: return _rang(a) < _rang(b))
	return resultat


# 0 : achetable ; 1 : exploit à réussir ; 2 : déjà débloqué.
func _rang(deblocage: Deblocage) -> int:
	if Progression.est_debloque_contenu(deblocage.contenu):
		return 2
	if not Exploits.est_reussi(deblocage.exploit):
		return 1
	return 0


# La carte d'une chose à débloquer (voir CarteChoix) : sa sorte, son emoji, son nom,
# sa description, puis son prix (ou « Débloqué »). Une chose qui demande un exploit pas
# encore réussi reste un mystère (« ??? ») : on montre l'exploit et où on en est.
func _creer_carte(deblocage: Deblocage) -> CarteChoix:
	var contenu := deblocage.contenu
	var carte := CarteChoix.new()
	carte.custom_minimum_size.x = largeur_contenu
	var debloque := Progression.est_debloque_contenu(contenu)
	if not debloque and not Exploits.est_reussi(deblocage.exploit):
		var exploit := deblocage.exploit
		carte.remplir(
			"EXPLOIT À RÉUSSIR", "🗝", "???", "🏆 %s" % exploit.texte_complet(), COULEUR_MYSTERE
		)
		carte.ajouter_barre(
			Exploits.valeur(exploit.compteur), exploit.objectif, Exploits.texte_progression(exploit)
		)
		carte.choisissable = false
		return carte
	# get() lit une propriété par son nom : armes, sorts et objets ont tous un « nom »
	# et une « description ».
	var nom: String = str(contenu.get("nom"))
	# Exploit tout juste réussi : marqué ✨.
	if deblocage.exploit != null and deblocage.exploit.resource_path in exploits_nouveaux:
		nom = "✨ " + nom
	carte.remplir(
		_categorie(contenu), _icone(contenu), nom, str(contenu.get("description")),
		_couleur(contenu)
	)
	if debloque:
		carte.ajouter_ligne("Débloqué", &"CarteObtenue")
		carte.choisissable = false
	elif Progression.essence() < deblocage.prix:
		carte.ajouter_ligne("💎 %d Essence (pas assez)" % deblocage.prix, &"CartePrix")
		carte.disabled = true
	else:
		carte.ajouter_ligne("💎 %d Essence" % deblocage.prix, &"CartePrix")
		carte.pressed.connect(_debloquer.bind(deblocage))
	return carte


# La sorte de chose, en haut de la carte : « ARME », « SORT · FEU », « OBJET · EAU »...
func _categorie(contenu: Resource) -> String:
	if contenu is Arme:
		return "ARME"
	if contenu is Sort:
		var element := (contenu as Sort).element_du_sort()
		return "SORT" if element == null else "SORT · %s" % element.nom.to_upper()
	if contenu is Bonus:
		return (contenu as Bonus).categorie().to_upper()
	return ""


func _icone(contenu: Resource) -> String:
	if contenu is Arme:
		return "⚔"
	if contenu is Sort:
		return (contenu as Sort).icone
	if contenu is Bonus:
		return (contenu as Bonus).icone_affichee()
	return ""


func _couleur(contenu: Resource) -> Color:
	if contenu is Sort:
		return (contenu as Sort).couleur
	if contenu is Bonus:
		return (contenu as Bonus).couleur
	return COULEUR_ARME


func _debloquer(deblocage: Deblocage) -> void:
	var contenu := deblocage.contenu
	if not Progression.debloquer(contenu):
		return
	var nom := str(contenu.get("nom"))
	var message := "%s est débloqué ! Il peut maintenant apparaître dans les coffres"
	message += " et chez le Shopper."
	if contenu is Arme:
		message = "%s est débloquée ! Équipe-la chez le maître d'armes."
	elif contenu is Sort:
		message = "%s est débloqué ! Il peut apparaître dans les coffres, et tu peux le choisir"
		message += " comme sort de départ chez le maître d'armes."
	_rafraichir.call_deferred(message % nom, false, contenu)
