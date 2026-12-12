# menu_armes.gd
# Le menu du maître d'armes, en deux onglets.
# Onglet « Armes » :
# - en haut, les armes du jeu (la « classe » : celle marquée « équipée » est celle
#   avec laquelle on part en partie) et l'avancement de celle qu'on regarde ;
#   « Partir avec cette arme » l'équipe (choix sauvegardé) ;
# - au milieu, les 3 emplacements du combo ;
# - en bas, tous les coups de l'arme (débloqués ou encore verrouillés).
# On choisit un emplacement, puis un coup débloqué pour l'y placer. Un coup déjà
# dans le combo change simplement de place (pas de doublon). « Retirer le coup »
# vide l'emplacement choisi (le combo garde toujours au moins un coup).
# Onglet « Sorts » : tous les sorts du jeu (ce qu'ils font, leurs dégâts) ; on y
# choisit son sort de départ.
# Chaque changement est sauvegardé tout de suite.
# Une arme ou un sort pas encore débloqué chez la Collectionneuse est affiché
# « verrouillé » : on peut le regarder, mais pas le choisir.
# Sur un écran étroit (téléphone debout), le menu est moins large et les coups
# sont sur une seule colonne ; s'il est trop haut, on le fait défiler du doigt.
class_name MenuArmes
extends CanvasLayer

const COULEUR_CHOISIE: Color = Color(1, 0.85, 0.35)
const COULEUR_VERROUILLE: Color = Color(0.55, 0.55, 0.6)
# Ce qu'on montre à la place du nom d'un coup jamais obtenu (étape 328).
const COUP_SECRET: String = "???"
const TEXTE_AIDE: String = "Choisis un emplacement du combo, puis un coup débloqué pour l'y placer."
const TEXTE_AIDE_SORTS: String = "Choisis le sort avec lequel tu commences chaque partie."
# Largeur du contenu du menu, au plus ; et la place prise par les marges (panneau + écran).
const LARGEUR_MAX: float = 720.0
const MARGES: float = 88.0

## La liste des armes à afficher.
@export var catalogue: CatalogueArmes
## La liste des sorts à afficher.
@export var catalogue_sorts: CatalogueSorts

var arme: Arme = null
# Le combo en cours de modification : 3 cases, chacune une Attaque ou null (vide).
var combo_edite: Array = []
var emplacement_choisi: int = 0
# La largeur du contenu, adaptée à l'écran.
var largeur_contenu: float = LARGEUR_MAX
# Onglet « Sorts » : le sous-onglet ouvert (l'élément dont on voit les sorts ; null = « Neutre »).
var element_affiche: Element = null
var sous_onglet_choisi: bool = false
# Les coups débloqués que le joueur n'avait pas encore vus (marqués « Nouveau » dans ce menu).
var coups_nouveaux := PackedStringArray()

@onready var boite: VBoxContainer = $Defilement/Centre/Panneau/Boite
@onready var bouton_onglet_armes: Button = $Defilement/Centre/Panneau/Boite/Onglets/BoutonArmes
@onready var bouton_onglet_sorts: Button = $Defilement/Centre/Panneau/Boite/Onglets/BoutonSorts
@onready var page_armes: VBoxContainer = $Defilement/Centre/Panneau/Boite/PageArmes
@onready var page_sorts: VBoxContainer = $Defilement/Centre/Panneau/Boite/PageSorts
@onready var boite_sorts: VBoxContainer = $Defilement/Centre/Panneau/Boite/PageSorts/Sorts
@onready var boite_armes: HBoxContainer = $Defilement/Centre/Panneau/Boite/PageArmes/Armes
@onready var infos_arme: Label = $Defilement/Centre/Panneau/Boite/PageArmes/InfosArme
@onready var barre_progression: ProgressBar = \
	$Defilement/Centre/Panneau/Boite/PageArmes/BarreProgression
@onready var bouton_equiper: Button = $Defilement/Centre/Panneau/Boite/PageArmes/BoutonEquiper
@onready var boite_emplacements: HBoxContainer = \
	$Defilement/Centre/Panneau/Boite/PageArmes/Emplacements
@onready var boite_coups: GridContainer = $Defilement/Centre/Panneau/Boite/PageArmes/Coups
@onready var boite_speciales: GridContainer = \
	$Defilement/Centre/Panneau/Boite/PageArmes/Speciales
@onready var aide: Label = $Defilement/Centre/Panneau/Boite/Aide
@onready var bouton_retirer: Button = $Defilement/Centre/Panneau/Boite/Actions/BoutonRetirer
@onready var bouton_fermer: Button = $Defilement/Centre/Panneau/Boite/Actions/BoutonFermer


func _ready() -> void:
	visible = false
	bouton_retirer.pressed.connect(_retirer_coup)
	bouton_fermer.pressed.connect(fermer)
	bouton_equiper.pressed.connect(_equiper)
	bouton_onglet_armes.pressed.connect(_montrer_onglet.bind(false))
	bouton_onglet_sorts.pressed.connect(_montrer_onglet.bind(true))
	Ecran.disposition_changee.connect(_adapter_a_l_ecran)


func est_ouvert() -> bool:
	return visible


func ouvrir() -> void:
	if catalogue == null or catalogue.armes.is_empty():
		return
	_adapter_a_l_ecran()
	# Pause : le hub s'arrête, sauf ce menu (réglé sur « Process > Mode : Always »).
	get_tree().paused = true
	visible = true
	# Les nouveaux coups sont marqués « Nouveau » pendant ce passage, puis comptent comme vus
	# (l'icône ⚔ du HUD et le « ! » au-dessus du maître d'armes disparaissent).
	coups_nouveaux = Progression.nouveaux_coups(true)
	_montrer_onglet(false)
	# On ouvre sur l'arme équipée.
	_choisir_arme(Progression.arme_choisie(catalogue))


func fermer() -> void:
	visible = false
	# À la fin de l'image : la touche utilisée pour fermer ne déclenche rien d'autre.
	get_tree().set_deferred("paused", false)


# Échap (ou B sur la manette) ferme aussi le menu.
func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		fermer()
		get_viewport().set_input_as_handled()


# Largeur du menu : 720 pixels, ou moins si l'écran est étroit.
func _adapter_a_l_ecran() -> void:
	largeur_contenu = minf(LARGEUR_MAX, Ecran.largeur() - MARGES)
	boite.custom_minimum_size.x = largeur_contenu
	boite_coups.columns = 1 if Ecran.est_etroit() else 2
	boite_speciales.columns = boite_coups.columns
	if visible:
		_montrer_onglet(page_sorts.visible)


# Affiche l'onglet « Armes » (sorts = false) ou l'onglet « Sorts » (sorts = true).
func _montrer_onglet(sorts: bool) -> void:
	page_armes.visible = not sorts
	page_sorts.visible = sorts
	bouton_retirer.visible = not sorts
	_colorer(bouton_onglet_armes, not sorts)
	_colorer(bouton_onglet_sorts, sorts)
	if sorts:
		_rafraichir_sorts.call_deferred(TEXTE_AIDE_SORTS)
	elif arme != null:
		_rafraichir.call_deferred(TEXTE_AIDE)


# L'onglet ouvert a son texte doré ; l'autre reprend la couleur du thème.
func _colorer(bouton: Button, choisi: bool) -> void:
	for nom in ["font_color", "font_focus_color"]:
		if choisi:
			bouton.add_theme_color_override(nom, COULEUR_CHOISIE)
		else:
			bouton.remove_theme_color_override(nom)


func _choisir_arme(nouvelle_arme: Arme) -> void:
	arme = nouvelle_arme
	combo_edite = []
	for attaque in Progression.combo_choisi(arme):
		combo_edite.append(attaque)
	while combo_edite.size() < Arme.TAILLE_COMBO_MAX:
		combo_edite.append(null)
	emplacement_choisi = 0
	_rafraichir.call_deferred(TEXTE_AIDE)


# « Partir avec cette arme » : elle devient l'arme équipée (sauvegardé), et le joueur
# du hub la reçoit tout de suite pour l'essayer sur le mannequin.
func _equiper() -> void:
	Progression.definir_arme_choisie(arme)
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if joueur != null:
		joueur.combat.equiper_arme(arme)
	_rafraichir.call_deferred("Tu pars maintenant avec : %s." % arme.nom)


func _choisir_emplacement(index: int) -> void:
	emplacement_choisi = index
	_rafraichir.call_deferred(TEXTE_AIDE)


# Place un coup dans l'emplacement choisi. S'il est déjà ailleurs dans le combo,
# les deux emplacements échangent leur contenu.
func _placer_coup(attaque: Attaque) -> void:
	var ancien_index := combo_edite.find(attaque)
	if ancien_index >= 0 and ancien_index != emplacement_choisi:
		combo_edite[ancien_index] = combo_edite[emplacement_choisi]
	combo_edite[emplacement_choisi] = attaque
	_enregistrer("%s est placé dans l'emplacement %d." % [attaque.nom, emplacement_choisi + 1])


func _retirer_coup() -> void:
	if combo_edite[emplacement_choisi] == null:
		_rafraichir.call_deferred("Cet emplacement est déjà vide.")
		return
	if _nombre_de_coups() <= 1:
		_rafraichir.call_deferred("Le combo doit garder au moins un coup.")
		return
	combo_edite[emplacement_choisi] = null
	_enregistrer("Emplacement %d vidé." % (emplacement_choisi + 1))


func _nombre_de_coups() -> int:
	var nombre := 0
	for attaque in combo_edite:
		if attaque != null:
			nombre += 1
	return nombre


# Sauvegarde le combo et le donne tout de suite au joueur du hub (pour l'essayer).
func _enregistrer(message: String) -> void:
	var combo: Array[Attaque] = []
	for attaque in combo_edite:
		if attaque != null:
			combo.append(attaque)
	Progression.definir_combo(arme, combo)
	_recharger_arme_du_joueur()
	_rafraichir.call_deferred(message)


# Le joueur du hub reçoit tout de suite le nouveau réglage, s'il porte cette arme.
func _recharger_arme_du_joueur() -> void:
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if joueur != null and joueur.combat.arme_originale == arme:
		joueur.combat.charger_arme()


# Choisit l'attaque spéciale de l'arme (étape 214) : sauvegardée, et essayable tout de suite.
func _choisir_speciale(speciale: SpecialeArme) -> void:
	arme.choisir_speciale(speciale)
	_recharger_arme_du_joueur()
	_rafraichir.call_deferred("Attaque spéciale choisie : %s." % speciale.attaque.nom)


# --- Affichage ----------------------------------------------------------------------

# Reconstruit tout le menu (armes, avancement, emplacements, coups).
# Elle est appelée avec call_deferred : on ne supprime pas un bouton au moment
# même où il signale qu'on vient de cliquer dessus.
func _rafraichir(message: String) -> void:
	_vider(boite_armes)
	var equipee := Progression.arme_choisie(catalogue)
	for une_arme in catalogue.armes:
		var nom_affiche := une_arme.nom
		if une_arme == equipee:
			nom_affiche += "  (équipée)"
		elif not Progression.est_debloque_contenu(une_arme):
			nom_affiche += "  (verrouillée)"
		var bouton := _creer_bouton(nom_affiche, une_arme == arme)
		bouton.pressed.connect(_choisir_arme.bind(une_arme))
		boite_armes.add_child(bouton)
	# Le bouton pour l'équiper, seulement si on regarde une autre arme (débloquée) que celle équipée.
	var debloquee := Progression.est_debloque_contenu(arme)
	bouton_equiper.visible = arme != equipee and debloquee
	bouton_equiper.text = "Partir avec : %s" % arme.nom

	# Avancement de l'arme.
	var utilisations := Progression.utilisations(arme)
	var prochain := Progression.prochain_coup(arme)
	var texte := "%s · Niveau %d · %d utilisations" % [
		arme.nom, Progression.niveau(arme), utilisations
	]
	if prochain != null:
		# Le nom d'un coup jamais obtenu reste secret (étape 328) : on sait seulement quand il arrive.
		texte += "\nProchain coup : %s, à %d utilisations" % [
			COUP_SECRET, prochain.utilisations_requises
		]
		barre_progression.max_value = prochain.utilisations_requises
		barre_progression.value = utilisations
	else:
		texte += "\nTous les coups sont débloqués !"
		barre_progression.max_value = 1
		barre_progression.value = 1
	if not debloquee:
		texte += "\nVerrouillée : à débloquer chez la Collectionneuse (%d Essence)." % [
			Progression.prix_deblocage(arme)
		]
	infos_arme.text = texte

	# Les 3 emplacements du combo.
	var bouton_choisi: Control = null
	_vider(boite_emplacements)
	for index in combo_edite.size():
		var attaque: Attaque = combo_edite[index]
		var nom := attaque.nom if attaque != null else "(vide)"
		var bouton := _creer_bouton("%d · %s" % [index + 1, nom], index == emplacement_choisi)
		# Trois emplacements côte à côte, qui se partagent la largeur du menu.
		bouton.custom_minimum_size = Vector2(minf(200.0, (largeur_contenu - 24.0) / 3.0), 48)
		bouton.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bouton.pressed.connect(_choisir_emplacement.bind(index))
		boite_emplacements.add_child(bouton)
		if index == emplacement_choisi:
			bouton_choisi = bouton

	# Tous les coups de l'arme (sur 2 colonnes, ou 1 si l'écran est étroit),
	# en cartes compactes (voir CarteChoix).
	var largeur_coup := 350.0 if boite_coups.columns == 2 else largeur_contenu
	_vider(boite_coups)
	for coup in arme.coups:
		boite_coups.add_child(_creer_carte_coup(coup, largeur_coup))

	# Les attaques spéciales : celle de base (l'Estoc) et les autres (la Potion...).
	_vider(boite_speciales)
	var chemin_choisi := arme.speciale_choisie().resource_path
	for speciale in arme.speciales_possibles():
		var choisie := speciale.resource_path == chemin_choisi
		boite_speciales.add_child(_creer_carte_speciale(speciale, choisie, largeur_coup))

	aide.text = message
	# Le focus revient sur l'emplacement choisi : on peut tout faire au clavier ou à la manette.
	if bouton_choisi != null:
		bouton_choisi.grab_focus.call_deferred()


# --- Onglet « Sorts » ------------------------------------------------------------------

# Les sorts sont rangés par élément, dans des sous-onglets (🔥 Feu, 💨 Vent, ⚡ Foudre,
# 💧 Eau...) : on ne voit que les sorts de l'onglet ouvert. Une ligne par sort : son nom,
# ce qu'il fait, ses chiffres. Cliquer le choisit comme sort de départ.
func _rafraichir_sorts(message: String) -> void:
	_vider(boite_sorts)
	aide.text = message
	if catalogue_sorts == null:
		return
	var depart := Progression.sort_de_depart(catalogue_sorts)
	var groupes := _sorts_par_element()
	if groupes.is_empty():
		return
	# La première fois : l'onglet de l'élément du sort de départ.
	if not sous_onglet_choisi:
		sous_onglet_choisi = true
		element_affiche = depart.element_du_sort() if depart != null else null
	var groupe_affiche: Dictionary = groupes[0]
	for groupe in groupes:
		if groupe["element"] == element_affiche:
			groupe_affiche = groupe
	element_affiche = groupe_affiche["element"] as Element
	# La rangée des sous-onglets (elle passe à la ligne sur un écran étroit).
	var rangee := HFlowContainer.new()
	rangee.add_theme_constant_override("h_separation", 8)
	rangee.add_theme_constant_override("v_separation", 8)
	boite_sorts.add_child(rangee)
	var bouton_a_selectionner: Control = null
	for groupe in groupes:
		var bouton_onglet := _creer_sous_onglet(groupe["element"] as Element)
		rangee.add_child(bouton_onglet)
		if groupe == groupe_affiche:
			bouton_a_selectionner = bouton_onglet
	# Les sorts de l'onglet ouvert.
	for sort: Sort in groupe_affiche["sorts"]:
		var carte := _creer_carte_sort(sort, depart)
		boite_sorts.add_child(carte)
		if sort == depart:
			bouton_a_selectionner = carte
	if bouton_a_selectionner != null:
		bouton_a_selectionner.grab_focus.call_deferred(Ecran.tactile)


# La carte d'un coup de l'arme : ce qu'il fait (dégâts, portée...) et son effet spécial.
# Dans le combo : cadre lumineux. Pas encore débloqué : grisée, SANS son nom (« ??? », étape 328 :
# on voit qu'il existe et quand il arrive, pas ce qu'il est).
func _creer_carte_coup(coup: CoupDeblocable, largeur: float) -> CarteChoix:
	var carte := CarteChoix.new()
	carte.custom_minimum_size.x = largeur
	carte.rendre_compacte()
	var attaque := coup.attaque
	if not Progression.est_debloque(arme, coup):
		carte.remplir(
			"VERROUILLÉ", "", COUP_SECRET,
			"Débloqué à %d utilisations" % coup.utilisations_requises, COULEUR_VERROUILLE
		)
		carte.disabled = true
		return carte
	var nom := attaque.nom
	if attaque.resource_path in coups_nouveaux:
		nom = "✨ " + nom
	var dans_le_combo := attaque in combo_edite
	carte.remplir(
		"DANS LE COMBO" if dans_le_combo else "COUP", "", nom, _decrire(attaque),
		COULEUR_CHOISIE if dans_le_combo else attaque.couleur_affichee()
	)
	if attaque.description != "":
		carte.ajouter_ligne(attaque.description)
	carte.choisie = dans_le_combo
	carte.pressed.connect(_placer_coup.bind(attaque))
	return carte


# La carte d'une attaque spéciale : ce qu'elle fait et sa recharge. Choisie : cadre lumineux.
func _creer_carte_speciale(speciale: SpecialeArme, choisie: bool, largeur: float) -> CarteChoix:
	var carte := CarteChoix.new()
	carte.custom_minimum_size.x = largeur
	carte.rendre_compacte()
	var attaque := speciale.attaque
	var texte := speciale.description if not speciale.description.is_empty() else _decrire(attaque)
	carte.remplir(
		"SPÉCIALE CHOISIE" if choisie else "SPÉCIALE", speciale.icone, attaque.nom, texte,
		COULEUR_CHOISIE if choisie else attaque.couleur_affichee()
	)
	if speciale.description.is_empty() and attaque.description != "":
		carte.ajouter_ligne(attaque.description)
	carte.ajouter_ligne(speciale.texte_recharge())
	carte.choisie = choisie
	carte.pressed.connect(_choisir_speciale.bind(speciale))
	return carte


# Un sous-onglet : le nom de l'élément (avec son emoji), enfoncé et coloré s'il est ouvert.
func _creer_sous_onglet(element: Element) -> Button:
	var bouton := Button.new()
	# Sans élément : les sorts neutres (Fouet de l'Osa, étape 219).
	bouton.text = (
		element.nom_avec_icone() if element != null
		else "%s %s" % [Bonus.ICONE_NEUTRE, Bonus.NOM_NEUTRE]
	)
	bouton.custom_minimum_size = Vector2(110, 44)
	bouton.add_theme_font_size_override("font_size", 18)
	# toggle_mode : le bouton peut rester « enfoncé » (celui de l'onglet ouvert).
	bouton.toggle_mode = true
	bouton.button_pressed = element == element_affiche
	var couleur := COULEUR_CHOISIE
	if element != null:
		couleur = element.couleur
	if element != element_affiche:
		couleur = COULEUR_VERROUILLE
	bouton.add_theme_color_override("font_color", couleur)
	bouton.add_theme_color_override("font_pressed_color", couleur)
	bouton.add_theme_color_override("font_focus_color", couleur)
	bouton.pressed.connect(_ouvrir_sous_onglet.bind(element))
	return bouton


func _ouvrir_sous_onglet(element: Element) -> void:
	element_affiche = element
	# call_deferred : on ne recrée pas les boutons pendant que l'un d'eux signale le clic.
	_rafraichir_sorts.call_deferred(aide.text)


# Les sorts du catalogue rangés par élément, dans l'ordre où les éléments apparaissent :
# une liste de { "element": Element (ou null), "sorts": [Sort, ...] }.
func _sorts_par_element() -> Array[Dictionary]:
	var groupes: Array[Dictionary] = []
	for sort in catalogue_sorts.sorts:
		var element := sort.element_du_sort()
		var trouve: Dictionary = {}
		for groupe in groupes:
			if groupe["element"] == element:
				trouve = groupe
		if trouve.is_empty():
			trouve = {"element": element, "sorts": []}
			groupes.append(trouve)
		(trouve["sorts"] as Array).append(sort)
	return groupes


# La carte d'un sort (voir CarteChoix) : son nom, ce qu'il fait et ses chiffres.
# Le sort de départ a un cadre lumineux ; un sort verrouillé est grisé.
func _creer_carte_sort(sort: Sort, depart: Sort) -> CarteChoix:
	var carte := CarteChoix.new()
	carte.custom_minimum_size.x = largeur_contenu
	var debloque := Progression.est_debloque_contenu(sort)
	var categorie := "SORT DE DÉPART" if sort == depart else "SORT"
	if not debloque:
		categorie = "VERROUILLÉ"
	carte.remplir(categorie, sort.icone, sort.nom, sort.description, sort.couleur)
	carte.ajouter_ligne(_decrire_sort(sort))
	if not debloque:
		carte.ajouter_ligne("À débloquer chez la Collectionneuse.")
		carte.disabled = true
	carte.choisie = sort == depart
	carte.pressed.connect(_choisir_sort_de_depart.bind(sort))
	return carte


func _choisir_sort_de_depart(sort: Sort) -> void:
	Progression.definir_sort_de_depart(sort)
	# Le joueur du hub le reçoit tout de suite (pour l'essayer sur le mannequin).
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if joueur != null:
		joueur.lanceur_sort.equiper(sort)
	_rafraichir_sorts.call_deferred("%s sera ton sort de départ." % sort.nom)


# Ex. « 20 dégâts · explosion de 2,5 m · Feu · recharge 4 s ».
func _decrire_sort(sort: Sort) -> String:
	var attaque := sort.attaque
	var morceaux := PackedStringArray()
	if attaque == null:
		# Sort d'amélioration : on décrit son statut.
		var statut := sort.statut_lanceur
		if statut != null:
			if statut.facteur_vitesse != 1.0:
				morceaux.append("déplacement %s" % _pourcentage(statut.facteur_vitesse))
			if statut.facteur_vitesse_attaque != 1.0:
				morceaux.append("attaque %s" % _pourcentage(statut.facteur_vitesse_attaque))
			morceaux.append("pendant %s s" % _nombre(statut.duree))
		morceaux.append("recharge %s s" % _nombre(sort.recharge))
		return " · ".join(morceaux)
	morceaux.append("%d dégâts" % roundi(attaque.degats))
	if attaque.scene_projectile != null and attaque.rayon_explosion > 0.0:
		morceaux.append("explosion de %s m" % _nombre(attaque.rayon_explosion))
	elif attaque.scene_projectile != null:
		morceaux.append("projectile")
	else:
		morceaux.append("portée %s m, arc %d°" % [_nombre(attaque.portee), roundi(attaque.angle)])
	for element in attaque.elements:
		morceaux.append(element.nom)
	if attaque.annule_projectiles:
		morceaux.append("dissipe les projectiles")
	if sort.utilisations > 1:
		morceaux.append("%d utilisations" % sort.utilisations)
	morceaux.append("recharge %s s" % _nombre(sort.recharge))
	return " · ".join(morceaux)


# 1.3 -> « +30 % » ; 0.5 -> « -50 % ».
func _pourcentage(facteur: float) -> String:
	var ecart := roundi((facteur - 1.0) * 100.0)
	return ("+%d %%" if ecart >= 0 else "%d %%") % ecart


# 2.5 -> « 2,5 » ; 4.0 -> « 4 ».
func _nombre(valeur: float) -> String:
	if is_equal_approx(valeur, roundf(valeur)):
		return str(roundi(valeur))
	return ("%.1f" % valeur).replace(".", ",")


# Ex. « 12 dégâts · portée 2,6 m · arc 35° », « 11 dégâts · ligne de 4 m », ou pour un lancer :
# « 3 × 5 dégâts · tir 13 m », « 18 dégâts · tir 14 m · traverse ».
func _decrire(attaque: Attaque) -> String:
	if attaque.scene_projectile != null:
		var texte := "%d dégâts" % roundi(attaque.degats)
		if attaque.nombre_projectiles > 1:
			texte = "%d × %d dégâts" % [attaque.nombre_projectiles, roundi(attaque.degats)]
		texte += " · tir %s m" % _nombre(attaque.portee_projectile)
		if attaque.perforant:
			texte += " · traverse"
		if attaque.rayon_explosion > 0.0:
			texte += " · explosion %s m" % _nombre(attaque.rayon_explosion)
		return texte
	# Une ruée qui plante un objet dans chaque ennemi frôlé (Danse des ombres).
	if attaque.traverse_tout:
		var distance := _nombre(attaque.roulade_sans_cible)
		var ruee := "%d dégâts · ruée %s m" % [roundi(attaque.degats), distance]
		if attaque.rayon_explosion > 0.0:
			ruee += " · explosion %s m" % _nombre(attaque.rayon_explosion)
		return ruee
	var portee := ("%.1f" % attaque.portee).replace(".", ",")
	var degats := "%d dégâts" % roundi(attaque.degats)
	# Plusieurs frappes (Double entaille) : « 2 × 6 dégâts ».
	if attaque.nombre_frappes > 1:
		degats = "%d × %d dégâts" % [attaque.nombre_frappes, roundi(attaque.degats)]
	if attaque.largeur_rectangle > 0.0:
		return "%s · ligne de %s m" % [degats, _nombre(attaque.portee)]
	return "%s · portée %s m · arc %d°" % [degats, portee, roundi(attaque.angle)]


func _creer_bouton(texte: String, choisi: bool) -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.add_theme_font_size_override("font_size", 18)
	if choisi:
		bouton.add_theme_color_override("font_color", COULEUR_CHOISIE)
		bouton.add_theme_color_override("font_focus_color", COULEUR_CHOISIE)
		bouton.add_theme_color_override("font_hover_color", COULEUR_CHOISIE)
	return bouton


func _vider(boite: Container) -> void:
	for enfant in boite.get_children():
		boite.remove_child(enfant)
		enfant.queue_free()
