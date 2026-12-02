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

const COULEUR_SECTION: Color = Color(0.45, 0.85, 1.0)
const COULEUR_DEBLOQUE: Color = Color(0.55, 0.9, 0.55)
const COULEUR_TROP_CHER: Color = Color(0.55, 0.55, 0.6)
const COULEUR_MYSTERE: Color = Color(0.75, 0.65, 0.95)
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
	_rafraichir.call_deferred(TEXTE_AIDE)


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
# Appelée avec call_deferred : on ne supprime pas un bouton au moment même où il
# signale qu'on vient de cliquer dessus.
func _rafraichir(message: String) -> void:
	texte_essence.text = "Ton Essence : %d" % Progression.essence()
	for enfant in liste.get_children():
		liste.remove_child(enfant)
		enfant.queue_free()
	var premier: Button = null
	for section in ["Armes", "Sorts", "Objets"]:
		var deblocages := _deblocages_de_la_section(section)
		if deblocages.is_empty():
			continue
		var titre := Label.new()
		titre.text = section
		titre.add_theme_font_size_override("font_size", 22)
		titre.add_theme_color_override("font_color", COULEUR_SECTION)
		liste.add_child(titre)
		for deblocage in deblocages:
			var bouton := _creer_bouton(deblocage)
			liste.add_child(bouton)
			if premier == null and not bouton.disabled:
				premier = bouton
	aide.text = message
	# Le focus : on peut tout faire au clavier ou à la manette.
	if premier != null:
		premier.grab_focus.call_deferred()
	else:
		bouton_fermer.grab_focus.call_deferred()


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


# Un bouton par chose à débloquer : son nom, son prix (ou « débloqué »), sa description.
func _creer_bouton(deblocage: Deblocage) -> Button:
	var contenu := deblocage.contenu
	# get() lit une propriété par son nom : armes, sorts et objets ont tous un « nom »
	# et une « description ». Sorts et objets ont aussi un emoji (nom_avec_icone).
	var nom: String = str(contenu.get("nom"))
	if contenu.has_method("nom_avec_icone"):
		nom = str(contenu.call("nom_avec_icone"))
	var description: String = str(contenu.get("description"))
	var bouton := Button.new()
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bouton.custom_minimum_size = Vector2(largeur_contenu, 70)
	bouton.add_theme_font_size_override("font_size", 16)
	if Progression.est_debloque_contenu(contenu):
		bouton.text = "%s   (débloqué)\n%s" % [nom, description]
		bouton.disabled = true
		bouton.add_theme_color_override("font_disabled_color", COULEUR_DEBLOQUE)
		return bouton
	# Exploit pas encore réussi : la chose reste un mystère, on montre seulement l'exploit.
	if not Exploits.est_reussi(deblocage.exploit):
		var exploit := deblocage.exploit
		bouton.text = "🗝 ???   (exploit à réussir)\n🏆 %s : %s" % [
			exploit.texte_complet(), Exploits.texte_progression(exploit)
		]
		bouton.disabled = true
		bouton.add_theme_color_override("font_disabled_color", COULEUR_MYSTERE)
		return bouton
	# Exploit tout juste réussi : marqué ✨.
	if deblocage.exploit != null and deblocage.exploit.resource_path in exploits_nouveaux:
		nom = "✨ " + nom
	if Progression.essence() < deblocage.prix:
		bouton.text = "%s   %d Essence (pas assez)\n%s" % [nom, deblocage.prix, description]
		bouton.disabled = true
		bouton.add_theme_color_override("font_disabled_color", COULEUR_TROP_CHER)
	else:
		bouton.text = "%s   %d Essence\n%s" % [nom, deblocage.prix, description]
		bouton.pressed.connect(_debloquer.bind(deblocage))
	return bouton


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
	_rafraichir.call_deferred(message % nom)
