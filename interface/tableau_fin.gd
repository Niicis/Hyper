# tableau_fin.gd
# Le tableau des statistiques de l'écran de fin de partie (« Tu es mort », « Victoire ! ») :
# deux colonnes remplies avec les chiffres de la partie (autoload Statistiques).
# Ses fonctions sont « static » : on les appelle sur la classe, sans créer d'objet :
# TableauFin.remplir(colonne_gauche, colonne_droite, joueur). (Sorti de hud.gd, trop long.)
class_name TableauFin
extends RefCounted

const COULEUR_SECTION: Color = Color(1, 0.85, 0.35)
const COULEUR_TEXTE: Color = Color(0.91, 0.875, 0.8)
const COULEUR_ESSENCE: Color = Color(0.45, 0.85, 1.0)
# Au-delà de ce nombre de lettres, la valeur d'une ligne peut passer à la ligne.
const LONGUEUR_AVANT_RETOUR: int = 24


# Remplit les deux colonnes du tableau avec les statistiques de la partie.
static func remplir(
	colonne_gauche: VBoxContainer, colonne_droite: VBoxContainer, joueur: Joueur
) -> void:
	_vider(colonne_gauche)
	_vider(colonne_droite)

	# Colonne de gauche : résumé, combat, records.
	_ajouter_section(colonne_gauche, "Résumé")
	_ajouter_ligne(colonne_gauche, "Durée", _formater_duree(Statistiques.duree))
	# Ex. « Glacier · salle 3 / 6 », ou « Glacier · boss ».
	var salle := "salle %d / %d" % [Statistiques.salle_atteinte, Statistiques.nombre_salles]
	if Statistiques.boss_atteint:
		salle = "boss"
	var lieu := "%s · %s" % [Statistiques.monde_atteint, salle]
	# Mort : on dit aussi dans quelle salle (ex. « Combat difficile · Maison de monstres »).
	if joueur.est_mort:
		_ajouter_ligne(colonne_gauche, "Mort dans", lieu)
		if not Statistiques.nom_salle_atteinte.is_empty():
			_ajouter_ligne(colonne_gauche, "Salle", Statistiques.nom_salle_atteinte)
	else:
		_ajouter_ligne(colonne_gauche, "Atteint", lieu)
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
	var elements := _elements_choisis(joueur)
	var niveau_neutre := Bonus.niveau_neutre(joueur)
	if elements.is_empty() and niveau_neutre == 0:
		_ajouter_ligne(colonne_droite, "Aucun élément choisi", "")
	for element in elements:
		# Ex. « Feu · niv. 7 » (le niveau de l'élément : ses cartes et objets ; étape 167).
		var nom := "%s · niv. %d" % [element.nom, Bonus.niveau_element(joueur, element)]
		_ajouter_ligne(colonne_droite, nom, _decrire_element(element), element.couleur)
	if niveau_neutre > 0:
		# L'élément neutre (étape 219) : ses cartes prises (Vigueur, Puissance...).
		var nom_neutre := "%s · niv. %d" % [Bonus.NOM_NEUTRE, niveau_neutre]
		_ajouter_ligne(colonne_droite, nom_neutre, "", Bonus.COULEUR_NEUTRE)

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


# Les éléments du joueur (chacun une seule fois, dans l'ordre où il les a eus) : ceux de ses
# cartes d'élément et de ses améliorations, et la famille de ses objets. Ce sont ceux qui ont
# un niveau (voir Bonus.niveau_element).
static func _elements_choisis(joueur: Joueur) -> Array[Element]:
	var liste: Array[Element] = []
	for bonus in joueur.bonus_obtenus:
		var element := bonus.element_du_bonus()
		if element == null and bonus is Objet:
			element = (bonus as Objet).famille
		if element != null and not element in liste:
			liste.append(element)
	return liste


# Ex. « 165 dégâts · 33 × Brûlure », « 0 dégâts · 85 × Foudre · 12 × Étourdi »,
# ou pour un élément sans statut (le vent) : « 40 coups ».
static func _decrire_element(element: Element) -> String:
	var infos := Statistiques.infos_element(element)
	if element.statut == null:
		return "%d coups" % infos["poses"]
	var texte := "%d dégâts" % roundi(infos["degats"])
	if element.statut != null:
		texte += " · %d × %s" % [infos["poses"], element.statut.nom]
		if element.statut.statut_au_max != null:
			texte += " · %d × %s" % [infos["declenchements"], element.statut.statut_au_max.nom]
	return texte


static func _attaque_la_plus_utilisee() -> String:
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
static func _formater_duree(secondes: float) -> String:
	var minutes := floori(secondes / 60.0)
	var reste := floori(secondes) - minutes * 60
	return "%d min %02d s" % [minutes, reste]


static func _vider(colonne: VBoxContainer) -> void:
	for enfant in colonne.get_children():
		colonne.remove_child(enfant)
		enfant.queue_free()


# Un titre de section (doré), avec un peu d'espace au-dessus sauf en haut de colonne.
static func _ajouter_section(colonne: VBoxContainer, titre: String) -> void:
	var etiquette := Label.new()
	etiquette.text = titre
	etiquette.theme_type_variation = &"Section"
	etiquette.add_theme_font_size_override("font_size", 21)
	if colonne.get_child_count() > 0:
		etiquette.custom_minimum_size.y = 40
		etiquette.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	colonne.add_child(etiquette)


# Une ligne du tableau : le nom à gauche, la valeur à droite.
static func _ajouter_ligne(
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
	# Un long texte (ex. le nom d'une salle avec son événement) passe à la ligne au lieu de
	# sortir de l'écran : il prend plus de place que le nom, et se coupe entre les mots.
	if valeur.length() > LONGUEUR_AVANT_RETOUR:
		etiquette_valeur.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		etiquette_valeur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		etiquette_valeur.size_flags_stretch_ratio = 2.0
	ligne.add_child(etiquette_nom)
	ligne.add_child(etiquette_valeur)
	colonne.add_child(ligne)
