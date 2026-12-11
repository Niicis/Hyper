# corps_serpent.gd
# Le CORPS d'un serpent de braise (Volcan, étape 254) : une file d'anneaux (AnneauSerpent) qui
# suivent la TRACE de la tête, comme les wagons d'un train suivent la locomotive.
# - La tête note sa position à chaque pas (suivre) : on garde la liste de ses positions
#   récentes, la plus récente en premier.
# - Chaque anneau est posé sur cette trace, à « ecart » mètres du précédent (placer).
# - Quand la tête plonge sous la lave, sa position notée est SOUS le sol : les anneaux la
#   suivent et s'enfoncent à leur tour, puis ressortent par où elle est ressortie.
# - Les anneaux brûlent ceux qui les touchent (bruler_au_contact) : on peut passer à travers
#   le corps, mais en roulant (la roulade rend invulnérable).
# Utilisé par le Serpent des braises (le boss) et par le Serpenteau (le petit, après la
# division). Seul le serveur (ou le jeu seul) s'en sert : en coop, les téléphones reçoivent
# la position de chaque anneau comme celle de n'importe quel ennemi.
class_name CorpsSerpent
extends RefCounted

# Un point est ajouté à la trace quand la tête a bougé d'au moins ce pas (m).
const PAS_TRACE: float = 0.15
# On vérifie le contact des anneaux toutes les ... secondes, et une même cible n'est brûlée
# qu'une fois toutes les ... millisecondes.
const INTERVALLE_CONTACT: float = 0.1
const ATTENTE_CONTACT_MS: int = 700
# Un héros touche un anneau s'il est à moins de son rayon + cette marge (m), vu de dessus.
const MARGE_CONTACT: float = 0.35
# Deux coups du même attaquant sur le corps à moins de ce temps (ms) ne comptent qu'une fois.
const ECART_COUPS_CORPS_MS: int = 120
const COULEUR_FOUDRE := Color(0.75, 0.85, 1.0)

var tete: Ennemi = null
var anneaux: Array[AnneauSerpent] = []
var ecart: float = 1.0
# Les positions récentes de la tête (la plus récente en premier).
var trace: Array[Vector3] = []
var temps_avant_contact: float = 0.0
# Cible (son identifiant) -> le moment (ms) où elle a été brûlée pour la dernière fois.
var derniers_contacts: Dictionary = {}


# Fabrique « nombre » anneaux derrière la tête, du plus gros au plus fin (de « taille_debut »
# à « taille_fin »). « petit » : les anneaux du Serpenteau (les téléphones les distinguent).
func creer(
	nouvelle_tete: Ennemi, scene: PackedScene, nombre: int, nouvel_ecart: float,
	taille_debut: float, taille_fin: float, petit: bool
) -> void:
	tete = nouvelle_tete
	ecart = nouvel_ecart
	# La trace de départ : une ligne droite derrière la tête... ou vers le milieu de la salle,
	# pour que le corps ne naisse pas dans un mur (une tête qui apparaît dos au mur).
	var derriere := tete.global_transform.basis.z
	var sol := Salle.limites_du_sol(tete, 0.0)
	if sol.has_area():
		var milieu := sol.get_center()
		var vers_milieu := Vector3(milieu.x - tete.global_position.x, 0.0,
			milieu.y - tete.global_position.z)
		if vers_milieu.length() > 1.0:
			derriere = vers_milieu
	derriere.y = 0.0
	derriere = derriere.normalized() if derriere.length() > 0.01 else Vector3.BACK
	trace.clear()
	var longueur := ecart * (nombre + 1)
	var pas := 0.0
	while pas <= longueur:
		trace.append(tete.global_position + derriere * pas)
		pas += PAS_TRACE * 2.0
	for i in nombre:
		var anneau := scene.instantiate() as AnneauSerpent
		if anneau == null:
			continue
		var part := float(i) / maxf(nombre - 1, 1)
		anneau.taille = lerpf(taille_debut, taille_fin, part)
		anneau.du_petit = petit
		anneau.tete = tete
		anneau.multiplicateur_degats = tete.multiplicateur_degats
		anneau.add_to_group(&"invocations")
		tete.get_parent().add_child(anneau)
		# La tête ne bute pas contre son propre corps (le 1er anneau la touche presque).
		tete.add_collision_exception_with(anneau)
		anneau.add_collision_exception_with(tete)
		anneau.global_position = tete.global_position + derriere * ecart * (i + 1)
		anneau.reset_physics_interpolation()
		anneaux.append(anneau)


# La tête est en « point » (sous le sol si elle plonge) : on le note, puis on pose les anneaux.
func suivre(point: Vector3) -> void:
	_oublier_les_anneaux_disparus()
	if trace.is_empty() or point.distance_to(trace[0]) >= PAS_TRACE:
		trace.push_front(point)
	_placer(point)


# Chaque anneau sur la trace, à « ecart » mètres du précédent (la distance est mesurée le long
# de la trace, en 3D : un anneau qui suit la tête sous le sol s'enfonce aussi).
func _placer(point_tete: Vector3) -> void:
	var index := 0
	var voulu := ecart
	var parcouru := 0.0
	var precedent := point_tete
	var dernier_utile := trace.size() - 1
	for n in trace.size():
		var point := trace[n]
		var morceau := precedent.distance_to(point)
		while index < anneaux.size() and parcouru + morceau >= voulu:
			var t := (voulu - parcouru) / maxf(morceau, 0.0001)
			_poser(anneaux[index], precedent.lerp(point, t), precedent)
			index += 1
			voulu += ecart
		parcouru += morceau
		precedent = point
		if index >= anneaux.size():
			dernier_utile = n
			break
	# (Trace trop courte : les derniers anneaux restent au bout.)
	while index < anneaux.size():
		_poser(anneaux[index], precedent, point_tete)
		index += 1
	# On oublie la partie de la trace qui ne sert plus (au-delà du dernier anneau).
	if trace.size() > dernier_utile + 2:
		trace.resize(dernier_utile + 2)


func _poser(anneau: AnneauSerpent, ici: Vector3, vers: Vector3) -> void:
	anneau.global_position = ici
	var sens := vers - ici
	sens.y = 0.0
	if sens.length() > 0.01:
		anneau.rotation.y = atan2(-sens.x, -sens.z)
	# Sous le sol (la tête a plongé) : il ne peut être ni vu, ni touché.
	anneau.mettre_sous_terre(ici.y < tete.global_position.y - AnneauSerpent.PROFONDEUR_CACHE)


# Les anneaux brûlent ceux qui les touchent (le joueur et ses alliés, sauf en roulade).
func bruler_au_contact(attaque_contact: Attaque, delta: float) -> void:
	temps_avant_contact -= delta
	if attaque_contact == null or temps_avant_contact > 0.0 or tete == null:
		return
	temps_avant_contact = INTERVALLE_CONTACT
	var maintenant := Time.get_ticks_msec()
	for groupe: StringName in [Ennemi.GROUPE_CIBLES, Ennemi.GROUPE_ALLIES]:
		for noeud in tete.get_tree().get_nodes_in_group(groupe):
			var cible := noeud as Node3D
			if cible == null or not cible.has_method("recevoir_coup"):
				continue
			if cible.has_method("peut_etre_touche") and not cible.call("peut_etre_touche"):
				continue
			var cle := cible.get_instance_id()
			if maintenant - int(derniers_contacts.get(cle, -100000)) < ATTENTE_CONTACT_MS:
				continue
			var anneau := anneau_touche(cible.global_position)
			if anneau == null:
				continue
			derniers_contacts[cle] = maintenant
			var sens := cible.global_position - anneau.global_position
			sens.y = 0.0
			var vers := sens.normalized() if sens.length() > 0.01 else Vector3.FORWARD
			var coup := attaque_contact.creer_coup(tete, vers)
			cible.call("recevoir_coup", coup)


# L'anneau (hors du sol) qui touche ce point, ou null.
func anneau_touche(point: Vector3) -> AnneauSerpent:
	for anneau in anneaux:
		if anneau.sous_terre:
			continue
		var ecart_plat := Vector2(point.x - anneau.global_position.x, point.z - anneau.global_position.z)
		var distance := ecart_plat.length()
		if distance <= anneau.rayon() + MARGE_CONTACT:
			return anneau
	return null


# Coupe le corps : les anneaux à partir de « depuis » disparaissent (la division du serpent).
# Renvoie l'endroit où était le premier anneau coupé.
func couper(depuis: int) -> Vector3:
	_oublier_les_anneaux_disparus()
	var lieu := tete.global_position
	if depuis < anneaux.size():
		lieu = anneaux[depuis].global_position
	while anneaux.size() > depuis:
		var anneau: AnneauSerpent = anneaux.pop_back()
		anneau.s_effondrer()
	return lieu


# Tout le corps s'effondre (la tête est vaincue).
func effondrer() -> void:
	for anneau in anneaux:
		if is_instance_valid(anneau):
			anneau.s_effondrer()
	anneaux.clear()


func _oublier_les_anneaux_disparus() -> void:
	for i in range(anneaux.size() - 1, -1, -1):
		if not is_instance_valid(anneaux[i]) or anneaux[i].etat == Ennemi.Etat.MORT:
			anneaux.remove_at(i)


# --- Outils partagés par les deux têtes (le boss et le Serpenteau) ---------------------------

# Un coup porté au CORPS ne compte qu'une fois par attaquant toutes les ECART_COUPS_CORPS_MS
# (un coup large qui touche plusieurs anneaux, ou la tête et un anneau, ne compte qu'une fois).
# « registre » : attaquant -> moment (ms) de son dernier coup. Faux = le coup est ignoré.
static func accepter_coup(registre: Dictionary, coup: Coup, sur_le_corps: bool) -> bool:
	var cle := coup.source.get_instance_id() if is_instance_valid(coup.source) else 0
	var maintenant := Time.get_ticks_msec()
	if sur_le_corps and maintenant - int(registre.get(cle, -100000)) < ECART_COUPS_CORPS_MS:
		return false
	registre[cle] = maintenant
	return true


# Les anneaux d'une tête : ceux de son CorpsSerpent (seul, serveur), sinon (téléphone) les
# anneaux du bon serpent, du plus proche de la tête au plus loin.
static func anneaux_de(
	tete_cherchee: Ennemi, corps_connu: CorpsSerpent, petit: bool
) -> Array[AnneauSerpent]:
	var resultat: Array[AnneauSerpent] = []
	if corps_connu != null:
		corps_connu._oublier_les_anneaux_disparus()
		resultat.assign(corps_connu.anneaux)
		return resultat
	for noeud in tete_cherchee.get_tree().get_nodes_in_group(&"ennemis"):
		var anneau := noeud as AnneauSerpent
		if anneau != null and anneau.du_petit == petit:
			resultat.append(anneau)
	var depuis := tete_cherchee.global_position
	resultat.sort_custom(func(a: AnneauSerpent, b: AnneauSerpent) -> bool:
		var distance_a := a.global_position.distance_squared_to(depuis)
		return distance_a < b.global_position.distance_squared_to(depuis))
	return resultat


# La FOUDRE court le long du corps : un éclair d'anneau en anneau (ceux hors du sol), et la
# tête perd « degats_par_anneau » PV par anneau parcouru. Renvoie le nombre d'anneaux.
static func faire_courir_la_foudre(
	tete_touchee: Ennemi, anneaux_touches: Array[AnneauSerpent], degats_par_anneau: float
) -> int:
	var precedent := tete_touchee.global_position + Vector3.UP * 1.0
	var nombre := 0
	for anneau in anneaux_touches:
		if not is_instance_valid(anneau) or anneau.sous_terre:
			continue
		var ici := anneau.global_position + Vector3.UP * (AnneauSerpent.RAYON_DE_BASE * anneau.taille)
		TraitLumineux.eclair(tete_touchee.get_parent(), precedent, ici, COULEUR_FOUDRE)
		anneau.temps_flash = 0.15
		precedent = ici
		nombre += 1
	var montant := degats_par_anneau * nombre
	if montant > 0.0:
		ChiffreDegats.afficher(tete_touchee, montant, COULEUR_FOUDRE)
		ChiffreDegats.afficher_texte(tete_touchee, "Court-circuit !", COULEUR_FOUDRE)
		tete_touchee.points_de_vie.subir_degats(montant)
	return nombre
