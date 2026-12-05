# menu_collection.gd
# Le menu de la Collectionneuse, un personnage du hub. On y dépense l'Essence
# (la monnaie permanente) pour débloquer des armes, des sorts et des objets.
# Ce qui est débloqué peut ensuite apparaître en partie (coffres, Shopper) ou
# être choisi chez le maître d'armes (arme, sort de départ).
# La liste et les prix viennent du fichier donnees/collection/catalogue.tres
# (via l'autoload Progression) : ajouter quelque chose à débloquer = l'y ajouter.
# Une chose peut demander un exploit (Deblocage.exploit) : tant qu'il n'est pas réussi,
# elle s'affiche « ??? » avec l'exploit et la progression (autoload Exploits).
# Rangement (étape 206) : un onglet par sorte (Armes, Sorts, Objets), puis, pour les sorts
# et les objets, un sous-onglet par élément (Feu, Eau, Vent, Foudre, Neutre). Dans chacun,
# les cartes sont groupées : à débloquer, exploits à réussir, déjà débloquées (plus petites).
# Étape 207 : un premier onglet « À acheter » réunit tout ce qu'on peut acheter (exploit
# réussi, pas encore débloqué), rangé par sorte puis par prix, sans sous-onglets.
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
# La place prise par le cadre des onglets autour des cartes (marges + bordure).
const MARGES_CADRE: float = 22.0
const TEXTE_AIDE: String = (
	"Dépense ton Essence pour débloquer de nouvelles choses. Les « ??? » demandent"
	+ " d'abord un exploit, réussi en jouant (toutes parties confondues)."
)
# L'onglet de tout ce qu'on peut acheter, toutes sortes confondues.
const SECTION_ACHATS: String = "À acheter"
# Les onglets, dans l'ordre ; et le titre des groupes de cartes, selon leur rang (_rang()).
const SECTIONS: Array[String] = [SECTION_ACHATS, "Armes", "Sorts", "Objets"]
const TITRES_GROUPES: Array[String] = ["À débloquer", "Exploits à réussir", "Déjà débloqués"]
# Dans « À acheter », ce qu'on vient d'acheter reste visible en bas, sous ce titre.
const TITRE_TOUT_JUSTE: String = "Tout juste débloqués"

var largeur_contenu: float = LARGEUR_MAX
# Les exploits réussis depuis la dernière visite (chemins de leurs fichiers) : marqués ✨.
var exploits_nouveaux := PackedStringArray()
# L'onglet affiché (« À acheter », « Armes », « Sorts » ou « Objets ») et le sous-onglet
# (nom d'un élément : « Feu »... ; vide pour les armes et « À acheter »). Vide à l'ouverture :
# on choisit le plus intéressant.
var section_choisie: String = ""
var element_choisi: String = ""
# Ce qui reçoit le focus après le prochain affichage : « onglet », « sous_onglet », ou vide
# (la première carte).
var focus_voulu: String = ""
# Les boutons d'onglets (section -> Button). Un « ButtonGroup » : un seul enfoncé à la fois.
var boutons_onglets: Dictionary = {}
# Ce qu'on a débloqué depuis l'ouverture du menu (gardé dans « À acheter », pour le voir).
var debloques_cette_visite: Array[Resource] = []
var groupe_onglets := ButtonGroup.new()
var groupe_sous_onglets := ButtonGroup.new()

@onready var defilement: ScrollContainer = $Defilement
@onready var boite: VBoxContainer = $Defilement/Centre/Panneau/Boite
@onready var texte_essence: Label = $Defilement/Centre/Panneau/Boite/TexteEssence
@onready var onglets: HBoxContainer = $Defilement/Centre/Panneau/Boite/Onglets
@onready var cadre_contenu: VBoxContainer = $Defilement/Centre/Panneau/Boite/Cadre/Contenu
@onready var sous_onglets := cadre_contenu.get_node(^"SousOnglets") as HFlowContainer
@onready var liste := cadre_contenu.get_node(^"Liste") as VBoxContainer
@onready var aide: Label = $Defilement/Centre/Panneau/Boite/Aide
@onready var bouton_fermer: Button = $Defilement/Centre/Panneau/Boite/BoutonFermer


func _ready() -> void:
	visible = false
	bouton_fermer.pressed.connect(fermer)
	Ecran.disposition_changee.connect(_adapter_a_l_ecran)
	for section in SECTIONS:
		var bouton := _creer_onglet(section, &"Onglet", groupe_onglets)
		bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bouton.pressed.connect(_choisir_section.bind(section))
		onglets.add_child(bouton)
		boutons_onglets[section] = bouton


func est_ouvert() -> bool:
	return visible


func ouvrir() -> void:
	_adapter_a_l_ecran()
	# Pause : le hub s'arrête, sauf ce menu (réglé sur « Process > Mode : Always »).
	get_tree().paused = true
	visible = true
	# Les exploits réussis depuis la dernière visite : on les marque ✨, puis ils sont « vus ».
	exploits_nouveaux = Exploits.nouveaux(true)
	section_choisie = ""
	debloques_cette_visite.clear()
	focus_voulu = ""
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


# Reconstruit l'affichage : les onglets (avec ce qui est débloqué : « 12/32 »), les
# sous-onglets des éléments, puis les cartes de l'onglet et du sous-onglet choisis.
# « animer » : les cartes apparaissent l'une après l'autre (ouverture, changement d'onglet).
# « a_feter » : ce qu'on vient de débloquer ; sa carte fait une petite fête.
# Appelée avec call_deferred : on ne supprime pas une carte (ou un onglet) au moment même où
# elle signale qu'on vient de la choisir.
func _rafraichir(message: String, animer := false, a_feter: Resource = null) -> void:
	texte_essence.text = "💎 Ton Essence : %d" % Progression.essence()
	if section_choisie.is_empty():
		section_choisie = _section_de_depart()
		element_choisi = _element_de_depart(section_choisie)
	_mettre_a_jour_onglets()
	_remplir_sous_onglets()
	var carte_a_feter := _remplir_liste(animer, a_feter)
	aide.text = message
	_donner_le_focus()
	if carte_a_feter != null:
		_feter.call_deferred(carte_a_feter)


# Les onglets : cachés s'ils sont vides ; leur texte dit combien de choses sont débloquées
# (« À acheter » : combien on peut en acheter). Sur un écran étroit, le nombre passe à la
# ligne (« \n »), pour que les 4 onglets tiennent sur la largeur d'un téléphone.
func _mettre_a_jour_onglets() -> void:
	var separateur := "\n" if Ecran.est_etroit() else " "
	for section in SECTIONS:
		var bouton := boutons_onglets[section] as Button
		var deblocages := _deblocages_de_la_section(section)
		bouton.visible = not deblocages.is_empty()
		bouton.text = _texte_onglet(section, deblocages, separateur)
		bouton.set_pressed_no_signal(section == section_choisie)


# Les sous-onglets : un par élément de l'onglet choisi (aucun pour les armes).
func _remplir_sous_onglets() -> void:
	for enfant in sous_onglets.get_children():
		sous_onglets.remove_child(enfant)
		enfant.queue_free()
	var elements := _elements_de_la_section(section_choisie)
	sous_onglets.visible = elements.size() > 1 or (elements.size() == 1 and elements[0] != "")
	if not sous_onglets.visible:
		return
	var deblocages := _deblocages_de_la_section(section_choisie)
	for element in elements:
		var du_meme := deblocages.filter(func(d: Deblocage) -> bool: return _element_de(d) == element)
		var bouton := _creer_onglet(element, &"SousOnglet", groupe_sous_onglets)
		var titre := _titre_element(du_meme[0] as Deblocage)
		bouton.text = _texte_onglet(titre, du_meme)
		bouton.set_pressed_no_signal(element == element_choisi)
		bouton.pressed.connect(_choisir_element.bind(element))
		sous_onglets.add_child(bouton)


# Les cartes de l'onglet et du sous-onglet choisis, groupées (à débloquer, exploits à
# réussir, déjà débloquées ; dans « À acheter » : par sorte), chaque groupe sous son titre.
# Renvoie la carte à fêter (ou null).
func _remplir_liste(animer: bool, a_feter: Resource) -> CarteChoix:
	for enfant in liste.get_children():
		liste.remove_child(enfant)
		enfant.queue_free()
	var deblocages := _deblocages_affiches()
	var carte_a_feter: CarteChoix = null
	var groupe_actuel := ""
	for rang in deblocages.size():
		var deblocage := deblocages[rang]
		var groupe := _groupe(deblocage)
		if groupe != groupe_actuel:
			groupe_actuel = groupe
			var nombre := deblocages.filter(func(d: Deblocage) -> bool: return _groupe(d) == groupe).size()
			liste.add_child(_titre_groupe("%s (%d)" % [groupe, nombre]))
		var carte := _creer_carte(deblocage)
		# Déjà débloquée : une carte plus petite (il n'y a plus rien à faire avec).
		if _rang(deblocage) == 2:
			carte.rendre_compacte()
		liste.add_child(carte)
		if animer:
			carte.animer_apparition(mini(rang, RANG_MAX_ANIME), ECART_APPARITION)
		if a_feter != null and deblocage.contenu == a_feter:
			carte_a_feter = carte
	return carte_a_feter


# Le focus (clavier, manette) : sur l'onglet qu'on vient de choisir, ou sur la 1re carte
# qu'on peut prendre (sinon sur « Fermer »).
func _donner_le_focus() -> void:
	var cible: Control = bouton_fermer
	if focus_voulu == "onglet":
		cible = boutons_onglets[section_choisie] as Button
	elif focus_voulu == "sous_onglet":
		for bouton in sous_onglets.get_children():
			if (bouton as Button).button_pressed:
				cible = bouton as Button
	else:
		for enfant in liste.get_children():
			var carte := enfant as CarteChoix
			if carte != null and carte.choisissable and not carte.disabled:
				cible = carte
				break
	focus_voulu = ""
	cible.grab_focus.call_deferred(Ecran.tactile)


func _choisir_section(section: String) -> void:
	if section == section_choisie:
		return
	section_choisie = section
	element_choisi = _element_de_depart(section)
	focus_voulu = "onglet"
	_rafraichir.call_deferred(aide.text, true)


func _choisir_element(element: String) -> void:
	if element == element_choisi:
		return
	element_choisi = element
	focus_voulu = "sous_onglet"
	_rafraichir.call_deferred(aide.text, true)


# Un bouton d'onglet (« Onglet ») ou de sous-onglet (« SousOnglet », en forme de pastille).
func _creer_onglet(nom: String, variation: StringName, groupe: ButtonGroup) -> Button:
	var bouton := Button.new()
	bouton.name = nom if not nom.is_empty() else "Aucun"
	bouton.theme_type_variation = variation
	bouton.toggle_mode = true
	bouton.button_group = groupe
	return bouton


# « Objets 12/32 » : déjà débloqués / en tout ; ✨ devant s'il y a un exploit tout juste réussi.
# « 💎 À acheter (5) » : ce qu'on peut acheter. « separateur » : entre le titre et le nombre.
func _texte_onglet(titre: String, deblocages: Array, separateur := " ") -> String:
	var debloques := 0
	var nouveau := false
	for deblocage: Deblocage in deblocages:
		if Progression.est_debloque_contenu(deblocage.contenu):
			debloques += 1
		if deblocage.exploit != null and deblocage.exploit.resource_path in exploits_nouveaux:
			nouveau = true
	var texte := "%s%s%d/%d" % [titre, separateur, debloques, deblocages.size()]
	if titre == SECTION_ACHATS:
		texte = "💎 %s%s(%d)" % [titre, separateur, deblocages.size() - debloques]
	return "✨ " + texte if nouveau else texte


func _titre_groupe(texte: String) -> Label:
	var titre := Label.new()
	titre.text = texte
	titre.theme_type_variation = &"Section"
	return titre


# Ce qu'on affiche : l'onglet et le sous-onglet choisis (« À acheter » : tout l'onglet).
func _deblocages_affiches() -> Array[Deblocage]:
	var resultat: Array[Deblocage] = []
	for deblocage in _deblocages_de_la_section(section_choisie):
		if section_choisie == SECTION_ACHATS or _element_de(deblocage) == element_choisi:
			resultat.append(deblocage)
	return resultat


# Le groupe d'une carte (le titre au-dessus d'elle) : selon son rang (_rang()) ; dans
# « À acheter », selon sa sorte (Armes, Sorts, Objets), et ce qu'on vient d'acheter à part.
func _groupe(deblocage: Deblocage) -> String:
	var rang := _rang(deblocage)
	if section_choisie == SECTION_ACHATS:
		return TITRE_TOUT_JUSTE if rang == 2 else _sorte(deblocage)
	return TITRES_GROUPES[rang]


# La sorte d'une chose à débloquer : le nom de son onglet (« Armes », « Sorts », « Objets »).
func _sorte(deblocage: Deblocage) -> String:
	var contenu := deblocage.contenu
	if contenu is Arme:
		return "Armes"
	if contenu is Sort:
		return "Sorts"
	if contenu is Objet:
		return "Objets"
	return ""


# L'élément d'une chose à débloquer : celui d'un sort, la famille d'un objet (« Neutre »
# s'il n'en a pas) ; vide pour une arme.
func _element_de(deblocage: Deblocage) -> String:
	var contenu := deblocage.contenu
	if contenu is Sort:
		var element := (contenu as Sort).element_du_sort()
		return element.nom if element != null else "Neutre"
	if contenu is Objet:
		return (contenu as Objet).nom_famille()
	return ""


# Le titre d'un sous-onglet, avec l'emoji de l'élément : « 🔥 Feu », « Neutre ».
func _titre_element(deblocage: Deblocage) -> String:
	var contenu := deblocage.contenu
	if contenu is Sort:
		var element := (contenu as Sort).element_du_sort()
		if element != null and not element.icone.is_empty():
			return "%s %s" % [element.icone, element.nom]
	if contenu is Objet:
		return (contenu as Objet).titre_famille()
	return _element_de(deblocage)


# Les éléments présents dans un onglet, dans l'ordre habituel (Feu, Eau, Vent, Foudre, Neutre).
# « À acheter » n'a pas de sous-onglets : un seul « élément », vide.
func _elements_de_la_section(section: String) -> Array[String]:
	var elements: Array[String] = []
	if section == SECTION_ACHATS:
		elements.append("")
		return elements
	for deblocage in _deblocages_de_la_section(section):
		var element := _element_de(deblocage)
		if not element in elements:
			elements.append(element)
	elements.sort_custom(
		func(a: String, b: String) -> bool: return _rang_element(a) < _rang_element(b)
	)
	return elements


func _rang_element(element: String) -> int:
	var rang := Objet.ORDRE_FAMILLES.find(element)
	return rang if rang >= 0 else Objet.ORDRE_FAMILLES.size()


# À l'ouverture : l'onglet le plus intéressant (où l'on peut acheter quelque chose tout de
# suite ; sinon où il reste quelque chose à débloquer ; sinon le premier). À égalité, le
# premier : « À acheter » s'il y a quelque chose à acheter.
func _section_de_depart() -> String:
	var meilleure := SECTIONS[0]
	var meilleur_interet := -1
	for section in SECTIONS:
		var interet := _interet(_deblocages_de_la_section(section))
		if interet > meilleur_interet:
			meilleure = section
			meilleur_interet = interet
	return meilleure


# Pareil pour le sous-onglet d'un onglet (vide pour les armes).
func _element_de_depart(section: String) -> String:
	var deblocages := _deblocages_de_la_section(section)
	var meilleur := ""
	var meilleur_interet := -1
	for element in _elements_de_la_section(section):
		var du_meme := deblocages.filter(func(d: Deblocage) -> bool: return _element_de(d) == element)
		var interet := _interet(du_meme)
		if interet > meilleur_interet:
			meilleur = element
			meilleur_interet = interet
	return meilleur


# 2 : on peut acheter quelque chose tout de suite ; 1 : il reste quelque chose à débloquer ;
# 0 : tout est débloqué.
func _interet(deblocages: Array) -> int:
	var interet := 0
	for deblocage: Deblocage in deblocages:
		if _rang(deblocage) == 0 and Progression.essence() >= deblocage.prix:
			return 2
		if _rang(deblocage) < 2:
			interet = 1
	return interet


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
		if section == SECTION_ACHATS:
			# À acheter : exploit réussi et pas encore débloqué (ou tout juste débloqué).
			if _rang(deblocage) == 0 or deblocage.contenu in debloques_cette_visite:
				resultat.append(deblocage)
		elif _sorte(deblocage) == section:
			resultat.append(deblocage)
	# D'abord ce qu'on peut acheter, puis les « ??? » (exploit à réussir), puis ce qui est débloqué.
	# sort_custom range la liste avec notre règle de comparaison.
	if section == SECTION_ACHATS:
		resultat.sort_custom(_avant_dans_les_achats)
	else:
		resultat.sort_custom(func(a: Deblocage, b: Deblocage) -> bool: return _rang(a) < _rang(b))
	return resultat


# L'ordre de « À acheter » : ce qui est tout juste débloqué en dernier ; avant, les armes, puis
# les sorts, puis les objets ; dans chaque sorte, du moins cher au plus cher. Deux tableaux se
# comparent case par case : la 2e case ne compte que si les 1res sont égales, etc.
func _avant_dans_les_achats(a: Deblocage, b: Deblocage) -> bool:
	var cle_a := [_rang(a), SECTIONS.find(_sorte(a)), a.prix, str(a.contenu.get("nom"))]
	var cle_b := [_rang(b), SECTIONS.find(_sorte(b)), b.prix, str(b.contenu.get("nom"))]
	return cle_a < cle_b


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
	carte.custom_minimum_size.x = largeur_contenu - MARGES_CADRE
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
	debloques_cette_visite.append(contenu)
	var nom := str(contenu.get("nom"))
	var message := "%s est débloqué ! Il peut maintenant apparaître dans les coffres"
	message += " et chez le Shopper."
	if contenu is Arme:
		message = "%s est débloquée ! Équipe-la chez le maître d'armes."
	elif contenu is Sort:
		message = "%s est débloqué ! Il peut apparaître dans les coffres, et tu peux le choisir"
		message += " comme sort de départ chez le maître d'armes."
	_rafraichir.call_deferred(message % nom, false, contenu)
