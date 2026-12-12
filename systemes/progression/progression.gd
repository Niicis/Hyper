# progression.gd
# La progression PERMANENTE du joueur, gardée d'une partie à l'autre et même
# après avoir fermé le jeu. C'est un « autoload » (accessible partout sous le
# nom « Progression »). Elle contient :
# - l'Essence (la monnaie permanente) et ce qui a été débloqué chez la Collectionneuse ;
# - l'arme et le sort de départ choisis chez le maître d'armes ;
# - la maîtrise des armes :
# - le nombre d'utilisations de chaque arme (un coup qui touche un ennemi en partie) ;
# - les coups débloqués (calculés à partir des utilisations) ;
# - le combo choisi chez le maître d'armes.
# Tout est enregistré dans un fichier sur l'appareil (« user:// » : un dossier
# réservé au jeu, différent sur PC, Mac, iPhone ou Android).
extends Node

# Émis quand une utilisation débloque un nouveau coup.
signal coup_debloque(arme: Arme, attaque: Attaque)
# Émis quand l'Essence change (gagnée ou dépensée).
signal essence_changee(total: int)
# Émis quand la liste des nouveautés à voir change (coup débloqué, ou vu chez le maître d'armes).
signal nouveautes_changees

const CHEMIN_SAUVEGARDE: String = "user://progression.cfg"
# La liste de ce qu'on peut débloquer chez la Collectionneuse (et leurs prix).
const CHEMIN_COLLECTION: String = "res://donnees/collection/catalogue.tres"
# La section de la sauvegarde où l'on note les coups débloqués pas encore vus.
const SECTION_NOUVEAUTES: String = "nouveautes"

# ConfigFile : un petit fichier texte rangé en sections, du style
# [epee]
# utilisations=42
var donnees := ConfigFile.new()
var collection: CatalogueCollection = null


func _ready() -> void:
	charger()
	collection = load(CHEMIN_COLLECTION) as CatalogueCollection


func charger() -> void:
	var erreur := donnees.load(CHEMIN_SAUVEGARDE)
	# La toute première fois, le fichier n'existe pas encore : on part de zéro.
	if erreur != OK and erreur != ERR_FILE_NOT_FOUND:
		push_warning("Progression : sauvegarde illisible (%s), on repart de zéro." % error_string(erreur))
		donnees = ConfigFile.new()


func sauvegarder() -> void:
	donnees.save(CHEMIN_SAUVEGARDE)


# On sauvegarde aussi quand on ferme le jeu (ordinateur) ou qu'il passe en arrière-plan (mobile).
func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_CLOSE_REQUEST or quoi == NOTIFICATION_APPLICATION_PAUSED:
		sauvegarder()


# --- Utilisations et coups débloqués ------------------------------------------

func utilisations(arme: Arme) -> int:
	return donnees.get_value(arme.identifiant, "utilisations", 0)


# Une utilisation de plus ; si elle débloque un coup, on le signale et on sauvegarde.
func ajouter_utilisation(arme: Arme) -> void:
	var avant := utilisations(arme)
	var apres := avant + 1
	donnees.set_value(arme.identifiant, "utilisations", apres)
	for coup in arme.coups:
		if coup.utilisations_requises > avant and coup.utilisations_requises <= apres:
			Statistiques.noter_coup_debloque(coup.attaque.nom)
			_noter_nouveau_coup(coup.attaque)
			sauvegarder()
			coup_debloque.emit(arme, coup.attaque)
			nouveautes_changees.emit()


# --- Nouveautés à voir (icône ⚔ du HUD, « ! » au-dessus du maître d'armes) -------

# Les coups débloqués que le joueur n'a pas encore vus chez le maître d'armes (chemins de leurs
# fichiers). Avec « marquer_vus » vrai, on les note comme vus (la liste se vide ensuite).
func nouveaux_coups(marquer_vus: bool = false) -> PackedStringArray:
	var liste: PackedStringArray = donnees.get_value(
		SECTION_NOUVEAUTES, "coups", PackedStringArray()
	)
	if marquer_vus and not liste.is_empty():
		donnees.set_value(SECTION_NOUVEAUTES, "coups", PackedStringArray())
		sauvegarder()
		nouveautes_changees.emit()
	return liste


func _noter_nouveau_coup(attaque: Attaque) -> void:
	var liste := nouveaux_coups()
	if not attaque.resource_path in liste:
		liste.append(attaque.resource_path)
	donnees.set_value(SECTION_NOUVEAUTES, "coups", liste)


func est_debloque(arme: Arme, coup: CoupDeblocable) -> bool:
	return coup.utilisations_requises <= utilisations(arme)


# Les attaques de combo déjà débloquées pour cette arme.
func coups_debloques(arme: Arme) -> Array[Attaque]:
	var resultat: Array[Attaque] = []
	for coup in arme.coups:
		if est_debloque(arme, coup):
			resultat.append(coup.attaque)
	return resultat


# Le prochain coup à débloquer (null si tous le sont).
func prochain_coup(arme: Arme) -> CoupDeblocable:
	var prochain: CoupDeblocable = null
	for coup in arme.coups:
		if not est_debloque(arme, coup):
			if prochain == null or coup.utilisations_requises < prochain.utilisations_requises:
				prochain = coup
	return prochain


# Le niveau d'avancement : 1 au départ, +1 par coup débloqué grâce à l'utilisation.
func niveau(arme: Arme) -> int:
	var resultat := 1
	for coup in arme.coups:
		if coup.utilisations_requises > 0 and est_debloque(arme, coup):
			resultat += 1
	return resultat


# --- Combo choisi chez le maître d'armes -----------------------------------------

# Le combo choisi (ou le combo de départ de l'arme si rien n'a été choisi).
func combo_choisi(arme: Arme) -> Array[Attaque]:
	var combo: Array[Attaque] = []
	var debloques := coups_debloques(arme)
	# Le combo est enregistré comme la liste des chemins des fichiers d'attaque.
	var chemins: Variant = donnees.get_value(arme.identifiant, "combo", PackedStringArray())
	for chemin in chemins:
		for attaque in debloques:
			if attaque.resource_path == chemin and not attaque in combo:
				combo.append(attaque)
	# Rien de choisi, ou un coup choisi qui n'existe plus (ex. Éventail et Salve, retirés à
	# l'étape 243) : on reprend le combo de départ de l'arme.
	if combo.is_empty() or combo.size() < chemins.size():
		combo.clear()
		combo.append_array(arme.combo)
	while combo.size() > Arme.TAILLE_COMBO_MAX:
		combo.pop_back()
	return combo


func definir_combo(arme: Arme, combo: Array[Attaque]) -> void:
	var chemins := PackedStringArray()
	for attaque in combo:
		chemins.append(attaque.resource_path)
	donnees.set_value(arme.identifiant, "combo", chemins)
	sauvegarder()


# --- Sort de départ (choisi chez le maître d'armes) -----------------------------------

# Le sort de départ choisi (le premier du catalogue si rien n'a été choisi).
func sort_de_depart(catalogue: CatalogueSorts) -> Sort:
	if catalogue.sorts.is_empty():
		return null
	var chemin: String = donnees.get_value("joueur", "sort_de_depart", "")
	for sort in catalogue.sorts:
		if sort.resource_path == chemin and est_debloque_contenu(sort):
			return sort
	# Sinon, le premier sort débloqué.
	for sort in catalogue.sorts:
		if est_debloque_contenu(sort):
			return sort
	return null


func definir_sort_de_depart(sort: Sort) -> void:
	donnees.set_value("joueur", "sort_de_depart", sort.resource_path)
	sauvegarder()


# --- Arme choisie (chez le maître d'armes) --------------------------------------------

# L'arme avec laquelle on part en partie (la première du catalogue si rien n'a été choisi).
# On l'enregistre par son identifiant, qui ne change jamais.
func arme_choisie(catalogue: CatalogueArmes) -> Arme:
	if catalogue.armes.is_empty():
		return null
	var identifiant: String = donnees.get_value("joueur", "arme", "")
	for arme in catalogue.armes:
		if arme.identifiant == identifiant and est_debloque_contenu(arme):
			return arme
	# Sinon, la première arme débloquée.
	for arme in catalogue.armes:
		if est_debloque_contenu(arme):
			return arme
	return catalogue.armes[0]


func definir_arme_choisie(arme: Arme) -> void:
	donnees.set_value("joueur", "arme", arme.identifiant)
	sauvegarder()


# --- Essence et Collectionneuse ---------------------------------------------------------

func essence() -> int:
	return donnees.get_value("joueur", "essence", 0)


# Un montant négatif en RETIRE (un achat chez Doxe, étape 249) ; jamais en dessous de 0.
func ajouter_essence(montant: int) -> void:
	if montant == 0:
		return
	donnees.set_value("joueur", "essence", maxi(essence() + montant, 0))
	essence_changee.emit(essence())


# Le prix de ce contenu chez la Collectionneuse (0 s'il est gratuit, hors de sa liste).
func prix_deblocage(contenu: Resource) -> int:
	var deblocage := _deblocage_de(contenu)
	return deblocage.prix if deblocage != null else 0


# Ce contenu (arme, sort, objet) peut-il être utilisé ? Vrai s'il est gratuit
# (pas dans la liste de la Collectionneuse) ou s'il a été débloqué.
# On le retrouve dans la sauvegarde par le chemin de son fichier (ne pas le déplacer).
func est_debloque_contenu(contenu: Resource) -> bool:
	if contenu == null or _deblocage_de(contenu) == null:
		return true
	return donnees.get_value("collection", contenu.resource_path, false)


# Débloque un contenu en payant son prix. Renvoie vrai si c'est fait.
func debloquer(contenu: Resource) -> bool:
	if est_debloque_contenu(contenu):
		return false
	var prix := prix_deblocage(contenu)
	if essence() < prix:
		return false
	# L'exploit demandé n'est pas encore réussi : pas d'achat.
	if not Exploits.est_reussi(_deblocage_de(contenu).exploit):
		return false
	donnees.set_value("joueur", "essence", essence() - prix)
	donnees.set_value("collection", contenu.resource_path, true)
	sauvegarder()
	essence_changee.emit(essence())
	return true


func _deblocage_de(contenu: Resource) -> Deblocage:
	if collection == null:
		return null
	return collection.deblocage_de(contenu)
