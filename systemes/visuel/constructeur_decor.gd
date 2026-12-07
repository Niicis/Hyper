# constructeur_decor.gd
# Construit le décor d'une salle d'après la fiche DecorMonde du monde : il pose des pièces 3D
# (dalles, murs, piliers, tonneaux...) par-dessus les boîtes du plan de salle, puis cache
# ces boîtes. Elles gardent leurs collisions : le jeu ne change pas, seulement l'allure.
# Pour aller vite, toutes les copies d'une même pièce sont dessinées d'un coup
# (MultiMeshInstance3D : une seule forme, répétée à plusieurs endroits).
# Les flammes du décor (repères « lumiere_N » des pièces) sont allumées à la fin : LueurDecor.
class_name ConstructeurDecor
extends RefCounted

## Rayon (m) laissé libre autour des portes, du point de départ et du centre de la salle
## (coffre, fontaine, marchand...) : aucun objet n'y est posé.
const RAYON_PORTE: float = 2.8
const RAYON_DEPART: float = 1.5
const RAYON_CENTRE: float = 2.5
## Nombre d'essais pour trouver une place libre à un objet (sinon, il n'est pas posé).
const ESSAIS: int = 10
## Un obstacle plus long que 2,5 fois sa largeur est un muret (sinon, un pilier).
const RAPPORT_MURET: float = 2.5
## Écart minimal (m) entre deux vraies lumières de flamme (sinon, une seule suffit).
const ECART_LUMIERES: float = 4.0

# Les pièces déjà lues (nom -> PieceDecor), et les kits déjà lus (chemin -> vrai).
static var _pieces: Dictionary = {}
static var _kits_lus: Dictionary = {}
# Les matériaux déjà préparés (clé en texte -> matériau), partagés entre les salles.
static var _materiaux: Dictionary = {}

var decor: DecorMonde
var salle: Node3D
var hasard := RandomNumberGenerator.new()
# Les copies à poser, groupées par forme et par ombre ([Mesh, ombre] -> Array de Transform3D),
# et leur matériau. Une même forme peut avoir des copies avec ombre et d'autres sans
# (ex. les arbres proches et les arbres lointains).
var copies: Dictionary = {}
var materiaux_des_formes: Dictionary = {}
# Le centre du sol principal (au niveau du sol). Le sol vu de dessus (x, z) : un rectangle
# par morceau (« Forme », puis « Forme2 », « Forme3 »... des salles en croix, en T...).
var centre := Vector3.ZERO
var sols: Array[Rect2] = []
# Les murs du fond et des côtés (pas celui du bas de l'écran) : on y pose les objets.
var murs_du_fond: Array[BandeDecor] = []
# Les places prises au sol (x, z, rayon), et les obstacles vus de dessus.
var places_prises: Array[Vector3] = []
var obstacles: Array[Rect2] = []
# Les flammes posées (place dans la salle ; l'échelle = la taille de la lumière).
var flammes: Array[Transform3D] = []


func _init(fiche: DecorMonde, lieu: Node3D) -> void:
	decor = fiche
	salle = lieu
	hasard.randomize()


# Construit tout le décor de la salle. Rien ne change si les pièces ne se chargent pas.
func construire() -> void:
	_lire_kit(decor.kit)
	_lire_kit(decor.kit_en_plus)
	if not _habiller_sol():
		return
	_habiller_murs()
	_habiller_obstacles()
	_reserver_les_places()
	_poser_les_accroches()
	_poser_les_objets_au_sol()
	_eparpiller()
	_allumer_les_flammes(_creer_les_formes())


# Une pièce d'un kit : ses formes (avec leur place dans la pièce) et la boîte qui l'entoure.
class PieceDecor:
	var kit: String = ""
	var formes: Array[Mesh] = []
	var places: Array[Transform3D] = []
	var boite := AABB()
	## Les repères de lumière de la pièce (flammes), avec leur place dans la pièce.
	var lumieres: Array[Transform3D] = []


# Une « bande » : un mur ou un obstacle du plan, vu comme une longue boîte posée au sol.
class BandeDecor:
	## Le milieu du bas de la boîte (au niveau du sol).
	var bas := Vector3.ZERO
	## La direction de sa longueur, et celle vers l'intérieur de la salle (ou vers la caméra).
	var le_long := Vector3.RIGHT
	var normale := Vector3.BACK
	var longueur: float = 1.0
	var epaisseur: float = 1.0
	var hauteur: float = 1.0


# --- Lecture des kits -------------------------------------------------------------------

# Lit un kit (une seule fois) : chaque enfant de sa racine est une pièce, appelée par son nom.
static func _lire_kit(chemin: String) -> void:
	if chemin.is_empty() or _kits_lus.has(chemin):
		return
	_kits_lus[chemin] = true
	if not ResourceLoader.exists(chemin):
		return
	var scene := load(chemin) as PackedScene
	if scene == null:
		return
	var racine := scene.instantiate()
	for enfant in racine.get_children():
		var noeud := enfant as Node3D
		if noeud == null:
			continue
		var piece := PieceDecor.new()
		piece.kit = chemin
		_lire_formes(noeud, noeud.transform, piece)
		if not piece.formes.is_empty():
			_pieces[String(noeud.name)] = piece
	# Les formes (Mesh) sont gardées par les pièces : la scène lue peut disparaître.
	racine.free()


# Note les formes de ce nœud et de ses enfants, avec leur place dans la pièce
# (et les repères de lumière : des nœuds vides appelés « lumiere_1 », « lumiere_2 »...).
static func _lire_formes(noeud: Node3D, place: Transform3D, piece: PieceDecor) -> void:
	if String(noeud.name).begins_with("lumiere"):
		piece.lumieres.append(place)
	var forme := noeud as MeshInstance3D
	if forme != null and forme.mesh != null:
		var boite := place * forme.mesh.get_aabb()
		piece.boite = boite if piece.formes.is_empty() else piece.boite.merge(boite)
		piece.formes.append(forme.mesh)
		piece.places.append(place)
	for enfant in noeud.get_children():
		var sous := enfant as Node3D
		if sous != null:
			_lire_formes(sous, place * sous.transform, piece)


static func _piece(nom: String) -> PieceDecor:
	return _pieces.get(nom) as PieceDecor


# Une pièce tirée au hasard dans cette liste de noms (null si aucune n'existe).
func _piece_au_hasard(noms: PackedStringArray) -> PieceDecor:
	if noms.is_empty():
		return null
	var piece := _piece(noms[hasard.randi_range(0, noms.size() - 1)])
	if piece == null:
		# Un nom inconnu : on prend la première pièce de la liste qui existe.
		for nom in noms:
			piece = _piece(nom)
			if piece != null:
				break
	return piece


# --- Sol, murs, obstacles ---------------------------------------------------------------

# Le sol : des dalles tirées au hasard, tournées d'un quart de tour au hasard, en damier.
# Le sol principal (« Forme ») donne le centre de la salle ; les autres morceaux (« Forme2 »...)
# sont pavés de la même façon. Renvoie faux si la salle n'a pas de sol en boîte ou pas de dalle.
func _habiller_sol() -> bool:
	var forme := salle.get_node_or_null(^"Sol/Forme") as MeshInstance3D
	if forme == null or not forme.mesh is BoxMesh or _piece_au_hasard(decor.dalles) == null:
		return false
	var dessus := _paver(forme)
	centre = Vector3(sols[0].get_center().x, dessus, sols[0].get_center().y)
	for enfant in forme.get_parent().get_children():
		var morceau := enfant as MeshInstance3D
		if morceau != null and morceau != forme and String(morceau.name).begins_with("Forme"):
			if morceau.mesh is BoxMesh:
				_paver(morceau)
	return true


# Pave un morceau du sol (une boîte) et le note dans « sols ». Renvoie la hauteur de son dessus.
func _paver(morceau: MeshInstance3D) -> float:
	var dessus := _mesurer(morceau)
	var coin := sols[-1].position
	var largeur := sols[-1].size.x
	var profondeur := sols[-1].size.y
	var cote := maxf(_piece_au_hasard(decor.dalles).boite.size.x, 0.5)
	var nombre_x := maxi(1, roundi(largeur / cote))
	var nombre_z := maxi(1, roundi(profondeur / cote))
	var pas := Vector2(largeur / nombre_x, profondeur / nombre_z)
	for i in nombre_x:
		for j in nombre_z:
			var dalle := _piece_au_hasard(decor.dalles)
			var x := coin.x + (i + 0.5) * pas.x
			var z := coin.y + (j + 0.5) * pas.y
			var tour := Basis(Vector3.UP, hasard.randi_range(0, 3) * PI / 2.0)
			var base := tour * Basis.from_scale(Vector3(pas.x / cote, 1.0, pas.y / cote))
			# Le dessus de chaque dalle est au niveau du sol (y = 0 dans le kit).
			_ajouter(dalle, Transform3D(base, Vector3(x, dessus, z)), false, false)
	morceau.visible = false
	return dessus


# Note un morceau du sol (une boîte) dans « sols », vu de dessus. Renvoie la hauteur de son dessus.
func _mesurer(morceau: MeshInstance3D) -> float:
	var taille := (morceau.mesh as BoxMesh).size
	var place := _place_dans_salle(morceau)
	var largeur := taille.x * place.basis.x.length()
	var profondeur := taille.z * place.basis.z.length()
	var coin := Vector2(place.origin.x - largeur / 2.0, place.origin.z - profondeur / 2.0)
	sols.append(Rect2(coin, Vector2(largeur, profondeur)))
	return place.origin.y + taille.y * place.basis.y.length() / 2.0


# Les murs : des pièces de mur côte à côte, hautes sur le fond et les côtés,
# et un muret bas pour le mur du bas de l'écran (qui est entre la caméra et le héros).
func _habiller_murs() -> void:
	var murs := salle.get_node_or_null(^"Murs")
	if murs == null:
		return
	for corps in murs.get_children():
		var forme := corps.get_node_or_null(^"Forme") as MeshInstance3D
		var bande := _bande(forme, true)
		if bande == null:
			continue
		# Le mur du bas de l'écran : sa face intérieure regarde vers le fond (-Z).
		var devant := bande.normale.z < -0.7
		var noms := decor.murs
		var hauteur := decor.hauteur_murs
		if devant:
			noms = PackedStringArray([decor.mur_devant])
			hauteur = decor.hauteur_mur_devant
		else:
			murs_du_fond.append(bande)
		if _poser_le_long(bande, noms, hauteur):
			forme.visible = false


# Les obstacles : un pilier étiré à leur taille, ou des murets s'ils sont longs.
func _habiller_obstacles() -> void:
	var liste := salle.get_node_or_null(^"Obstacles")
	if liste == null:
		return
	for corps in liste.get_children():
		var forme := corps.get_node_or_null(^"Forme") as MeshInstance3D
		var bande := _bande(forme, false)
		if bande == null:
			continue
		obstacles.append(_vu_de_dessus(bande))
		var pose := false
		if bande.longueur >= bande.epaisseur * RAPPORT_MURET:
			pose = _poser_le_long(bande, PackedStringArray([decor.muret]), bande.hauteur)
		elif _piece_du_pilier() != null:
			_poser_le_pilier(bande)
			pose = true
		if pose:
			forme.visible = false


# Un pilier : sa pièce étirée à la taille de l'obstacle (plus haute selon le monde), et son
# habillage autour du pied s'il en a un (étape 233 : cristaux autour des colonnes du Glacier).
func _poser_le_pilier(bande: BandeDecor) -> void:
	var axes := Basis(bande.le_long, Vector3.UP, bande.normale)
	var hauteur := bande.hauteur * decor.facteur_hauteur_piliers
	var dimensions := Vector3(bande.longueur, hauteur, bande.epaisseur)
	_poser_etiree(_piece_du_pilier(), bande.bas, axes, dimensions)
	var habillage := _piece(decor.habillage_piliers)
	if habillage == null:
		return
	# Tourné d'un demi-tour une fois sur deux, pour que les piliers ne soient pas tous pareils.
	if hasard.randf() < 0.5:
		axes = axes * Basis(Vector3.UP, PI)
	var taille := Vector3(bande.longueur, bande.hauteur, bande.epaisseur)
	_poser_etiree(habillage, bande.bas, axes, taille * decor.echelle_habillage_piliers)


# La pièce d'un obstacle carré : une des « piliers » au hasard, sinon « pilier ».
func _piece_du_pilier() -> PieceDecor:
	if not decor.piliers.is_empty():
		return _piece_au_hasard(decor.piliers)
	return _piece(decor.pilier)


# Pose des pièces côte à côte sur toute la longueur de la bande, étirées pour la remplir.
# Renvoie faux si aucune de ces pièces n'existe.
func _poser_le_long(bande: BandeDecor, noms: PackedStringArray, hauteur: float) -> bool:
	var reference := _piece_au_hasard(noms)
	if reference == null:
		return false
	var nombre := maxi(1, roundi(bande.longueur / maxf(reference.boite.size.x, 0.5)))
	var pas := bande.longueur / nombre
	var axes := Basis(bande.le_long, Vector3.UP, bande.normale)
	for i in nombre:
		var milieu := bande.bas + bande.le_long * ((i + 0.5) * pas - bande.longueur / 2.0)
		var dimensions := Vector3(pas, hauteur, bande.epaisseur)
		_poser_etiree(_piece_au_hasard(noms), milieu, axes, dimensions)
	return true


# --- Objets -----------------------------------------------------------------------------

# Les portes, le point de départ et le centre de la salle restent libres.
func _reserver_les_places() -> void:
	var portes := salle.get_node_or_null(^"PointsPortes")
	if portes != null:
		for repere in portes.get_children():
			if repere is Node3D:
				var porte := _place_dans_salle(repere as Node3D).origin
				places_prises.append(Vector3(porte.x, porte.z, RAYON_PORTE))
	var depart := salle.get_node_or_null(^"PointDepart") as Node3D
	if depart != null:
		var point := _place_dans_salle(depart).origin
		places_prises.append(Vector3(point.x, point.z, RAYON_DEPART))
	places_prises.append(Vector3(centre.x, centre.z, RAYON_CENTRE))


# Les objets accrochés aux murs du fond et des côtés (torches, bannières), à peu près
# régulièrement. Ils sont faits pour des murs de la taille du kit : on les met à l'échelle.
func _poser_les_accroches() -> void:
	var mur := _piece_au_hasard(decor.murs)
	if mur == null:
		return
	var echelle := decor.hauteur_murs / maxf(mur.boite.size.y, 0.1)
	for bande in murs_du_fond:
		var nombre := roundi(bande.longueur / 10.0 * decor.accroches_par_10_m)
		for i in nombre:
			var piece := _piece_au_hasard(decor.objets_aux_murs)
			if piece == null:
				return
			var distance := ((i + 0.5) / nombre - 0.5) * bande.longueur
			distance += hasard.randf_range(-0.6, 0.6)
			# L'arrière de l'objet contre la face du mur, à sa hauteur prévue dans le kit.
			var base := Basis(bande.le_long, Vector3.UP, bande.normale).scaled(Vector3.ONE * echelle)
			var face := bande.bas + bande.normale * bande.epaisseur / 2.0 + bande.le_long * distance
			var origine := face - base * Vector3(0.0, 0.0, piece.boite.position.z)
			_ajouter(piece, Transform3D(base, origine), true, false)


# Les objets posés au sol contre les murs du fond et des côtés (tonneaux, tombes...).
func _poser_les_objets_au_sol() -> void:
	for bande in murs_du_fond:
		var nombre := roundi(bande.longueur / 10.0 * decor.objets_par_10_m)
		for _i in nombre:
			var piece := _piece_au_hasard(decor.objets_au_sol)
			if piece == null:
				return
			_poser_contre(piece, bande)


# Pose un objet au sol contre ce mur, tourné vers la salle (un peu de travers),
# à une place libre. S'il n'y en a pas, il n'est pas posé.
func _poser_contre(piece: PieceDecor, bande: BandeDecor) -> void:
	var rayon := Vector2(piece.boite.size.x, piece.boite.size.z).length() / 2.0
	var recul := piece.boite.size.z / 2.0 + 0.15
	var face := bande.bas + bande.normale * bande.epaisseur / 2.0
	for _essai in ESSAIS:
		var distance := hasard.randf_range(-0.5, 0.5) * maxf(bande.longueur - 2.0 * rayon, 0.0)
		var point := face + bande.le_long * distance + bande.normale * recul
		if not _est_libre(point, rayon):
			continue
		var axes := Basis(bande.le_long, Vector3.UP, bande.normale)
		axes = axes.rotated(Vector3.UP, hasard.randf_range(-0.35, 0.35))
		_poser_etiree(piece, point, axes, piece.boite.size)
		places_prises.append(Vector3(point.x, point.z, rayon))
		return


# De petits objets éparpillés sur le sol (os, crânes...), tournés au hasard.
func _eparpiller() -> void:
	for _i in decor.nombre_epars:
		var piece := _piece_au_hasard(decor.objets_epars)
		if piece == null:
			return
		var rayon := Vector2(piece.boite.size.x, piece.boite.size.z).length() / 2.0
		for _essai in ESSAIS:
			# Un morceau du sol au hasard, sans ses bords (1,5 m) : loin des murs.
			var interieur := sols[hasard.randi_range(0, sols.size() - 1)].grow(-1.5)
			if not interieur.has_area():
				continue
			var x := hasard.randf_range(interieur.position.x, interieur.end.x)
			var z := hasard.randf_range(interieur.position.y, interieur.end.y)
			var point := Vector3(x, centre.y, z)
			if _est_libre(point, rayon):
				var axes := Basis(Vector3.UP, hasard.randf_range(0.0, TAU))
				_poser_etiree(piece, point, axes, piece.boite.size)
				places_prises.append(Vector3(point.x, point.z, rayon))
				break


# Vrai si un objet de ce rayon peut être posé là : sur le sol, loin des places prises
# et des obstacles.
func _est_libre(point: Vector3, rayon: float) -> bool:
	if not _sur_le_sol(point):
		return false
	for prise in places_prises:
		if Vector2(point.x - prise.x, point.z - prise.y).length() < rayon + prise.z:
			return false
	for obstacle in obstacles:
		if obstacle.grow(rayon + 0.2).has_point(Vector2(point.x, point.z)):
			return false
	return true


# --- Pour un lieu qui n'est pas une salle (le hub, étape 202) ---------------------------
# Pas de plan en boîtes : on pose soi-même chaque pièce (poser), puis on dessine tout
# d'un coup (terminer). Le centre du lieu est son origine (pour l'éclairage des flammes).

## Pose une pièce des kits (par son nom) à cette place, dans le repère du lieu.
## Renvoie faux si cette pièce n'existe pas.
func poser(nom: String, place: Transform3D, contour: bool = true, ombre: bool = true) -> bool:
	_lire_kit(decor.kit)
	_lire_kit(decor.kit_en_plus)
	var piece := _piece(nom)
	if piece == null:
		return false
	_ajouter(piece, place, contour, ombre)
	return true


## La boîte d'une pièce des kits (sa taille et sa place autour de son origine),
## vide si elle n'existe pas.
func boite_de(nom: String) -> AABB:
	_lire_kit(decor.kit)
	_lire_kit(decor.kit_en_plus)
	var piece := _piece(nom)
	return piece.boite if piece != null else AABB()


## Dessine toutes les pièces posées (nœud « Decor » du lieu) et allume leurs flammes.
func terminer() -> void:
	_allumer_les_flammes(_creer_les_formes())


# --- Outils -----------------------------------------------------------------------------

# La boîte qui entoure tout le sol d'une salle (tous ses morceaux « Forme », « Forme2 »...),
# dans le repère de la salle ; vide s'il n'y en a pas.
# Sert aussi à l'ambiance du monde (particules qui flottent au-dessus du sol).
static func boite_du_sol(lieu: Node3D) -> AABB:
	var sol := lieu.get_node_or_null(^"Sol")
	var boite := AABB()
	var trouvee := false
	if sol == null:
		return boite
	for enfant in sol.get_children():
		var forme := enfant as MeshInstance3D
		if forme == null or not String(forme.name).begins_with("Forme") or not forme.mesh is BoxMesh:
			continue
		var morceau := _place_dans(forme, lieu) * forme.mesh.get_aabb()
		boite = boite.merge(morceau) if trouvee else morceau
		trouvee = true
	return boite


# Vrai si ce point (vu de dessus) est sur un des morceaux du sol.
func _sur_le_sol(point: Vector3) -> bool:
	for morceau in sols:
		if morceau.has_point(Vector2(point.x, point.z)):
			return true
	return false


# La place d'un nœud dans le repère de la salle (la salle n'est pas encore dans la scène).
func _place_dans_salle(noeud: Node3D) -> Transform3D:
	return _place_dans(noeud, salle)


# La place d'un nœud dans le repère de ce lieu (un de ses parents).
static func _place_dans(noeud: Node3D, lieu: Node) -> Transform3D:
	var place := noeud.transform
	var parent := noeud.get_parent()
	while parent != null and parent != lieu:
		var parent_3d := parent as Node3D
		if parent_3d != null:
			place = parent_3d.transform * place
		parent = parent.get_parent()
	return place


# La bande d'une boîte du plan (null si ce n'est pas une boîte). Sa normale regarde
# le sol de la salle (pour un mur) ou la caméra (pour un obstacle).
func _bande(forme: MeshInstance3D, vers_le_centre: bool) -> BandeDecor:
	if forme == null or not forme.mesh is BoxMesh:
		return null
	var taille := (forme.mesh as BoxMesh).size
	var place := _place_dans_salle(forme)
	var bande := BandeDecor.new()
	var axe_long := place.basis.x
	bande.longueur = taille.x * place.basis.x.length()
	bande.epaisseur = taille.z * place.basis.z.length()
	if bande.epaisseur > bande.longueur:
		axe_long = place.basis.z
		var echange := bande.longueur
		bande.longueur = bande.epaisseur
		bande.epaisseur = echange
	bande.hauteur = taille.y * place.basis.y.length()
	bande.bas = place.origin - Vector3.UP * bande.hauteur / 2.0
	var normale := Vector3.UP.cross(axe_long).normalized()
	var cible := Vector3.BACK
	if vers_le_centre:
		cible = centre - bande.bas
		cible.y = 0.0
		# Un mur regarde le côté où il y a du sol : on tâte juste devant chacune de ses faces
		# (utile dans les salles en croix ou en T, où le centre peut être « derrière » un mur).
		var ecart := bande.epaisseur / 2.0 + 0.5
		var devant := _sur_le_sol(bande.bas + normale * ecart)
		if devant != _sur_le_sol(bande.bas - normale * ecart):
			cible = normale if devant else -normale
	if normale.dot(cible) < 0.0:
		normale = -normale
	bande.normale = normale
	bande.le_long = Vector3.UP.cross(normale)
	return bande


# La place qu'occupe une bande, vue de dessus (x, z).
func _vu_de_dessus(bande: BandeDecor) -> Rect2:
	var demi := bande.le_long.abs() * bande.longueur / 2.0
	demi += bande.normale.abs() * bande.epaisseur / 2.0
	return Rect2(bande.bas.x - demi.x, bande.bas.z - demi.z, demi.x * 2.0, demi.z * 2.0)


# Pose une pièce étirée pour remplir une boîte : « bas » = le milieu du bas de la boîte,
# « axes » = son orientation (largeur, hauteur, profondeur), « dimensions » = sa taille.
func _poser_etiree(piece: PieceDecor, bas: Vector3, axes: Basis, dimensions: Vector3) -> void:
	var taille := piece.boite.size
	var echelle := Vector3(
		dimensions.x / maxf(taille.x, 0.01),
		dimensions.y / maxf(taille.y, 0.01),
		dimensions.z / maxf(taille.z, 0.01)
	)
	var base := axes * Basis.from_scale(echelle)
	var dessous := piece.boite.get_center()
	dessous.y = piece.boite.position.y
	_ajouter(piece, Transform3D(base, bas - base * dessous), true, true)


# Ajoute une copie de cette pièce à cette place (dans le repère de la salle).
func _ajouter(piece: PieceDecor, place: Transform3D, contour: bool, ombre: bool) -> void:
	for i in piece.formes.size():
		var forme := piece.formes[i]
		# La clé : la forme et son ombre (un tableau sert de clé, comparé par son contenu).
		var cle := [forme, ombre]
		if not copies.has(cle):
			copies[cle] = []
			materiaux_des_formes[cle] = _materiau(forme, piece, contour)
		(copies[cle] as Array).append(place * piece.places[i])
	for repere in piece.lumieres:
		flammes.append(place * repere)


# Le matériau d'une forme : celui du kit, en style toon (avec ou sans contour), aux
# couleurs de la palette du monde pour les pièces du kit principal, et qui brille là où
# l'image des lueurs n'est pas noire (flammes, cristaux).
func _materiau(forme: Mesh, piece: PieceDecor, contour: bool) -> Material:
	var source := forme.surface_get_material(0) as BaseMaterial3D
	var repeindre := piece.kit == decor.kit and not decor.palette.is_empty()
	var lueurs := decor.lueurs if piece.kit == decor.kit else decor.lueurs_kit_en_plus
	if not ResourceLoader.exists(lueurs):
		lueurs = ""
	var cle := "%d|%s|%s|%s|%s" % [
		source.get_instance_id() if source != null else 0,
		decor.palette if repeindre else "",
		contour,
		lueurs,
		decor.force_lueurs,
	]
	if _materiaux.has(cle):
		return _materiaux[cle] as Material
	var copie := StandardMaterial3D.new() as BaseMaterial3D
	if source != null:
		copie = source.duplicate() as BaseMaterial3D
	if repeindre and ResourceLoader.exists(decor.palette):
		copie.albedo_texture = load(decor.palette) as Texture2D
	if not lueurs.is_empty():
		# La lumière émise : blanche × l'image des lueurs (noire = rien) × la force.
		# « MULTIPLY » : la couleur est MULTIPLIÉE par l'image. Par défaut (« ADD »), Godot
		# l'ajoute : blanc + image = tout le décor brillait en blanc (bug corrigé après
		# l'étape 202).
		copie.emission_enabled = true
		copie.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		copie.emission = Color.WHITE
		copie.emission_texture = load(lueurs) as Texture2D
		copie.emission_energy_multiplier = decor.force_lueurs
	if contour:
		StyleToon.habiller(copie)
	else:
		StyleToon.rendre_toon(copie)
	_materiaux[cle] = copie
	return copie


# Crée un nœud « Decor » dans la salle, avec une MultiMeshInstance3D par forme.
func _creer_les_formes() -> Node3D:
	var conteneur := Node3D.new()
	conteneur.name = "Decor"
	salle.add_child(conteneur)
	for cle: Array in copies:
		var places: Array = copies[cle]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = cle[0] as Mesh
		multi.instance_count = places.size()
		for i in places.size():
			multi.set_instance_transform(i, places[i] as Transform3D)
		var dessin := MultiMeshInstance3D.new()
		dessin.multimesh = multi
		dessin.material_override = materiaux_des_formes[cle] as Material
		if not cle[1]:
			dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		conteneur.add_child(dessin)
	return conteneur


# --- Flammes ----------------------------------------------------------------------------

# Allume les flammes du décor : chacune a un halo et une tache de lumière au sol ;
# quelques-unes (au plus lumieres_max, bien écartées) ont une vraie lumière.
func _allumer_les_flammes(conteneur: Node3D) -> void:
	var allumees: Array[Vector3] = []
	var ordre := flammes.duplicate()
	ordre.shuffle()
	for flamme: Transform3D in ordre:
		var lueur := LueurDecor.new()
		lueur.position = flamme.origin
		lueur.taille = flamme.basis.get_scale().x
		lueur.couleur = decor.couleur_lumieres
		lueur.energie = decor.energie_lumieres
		lueur.portee = decor.portee_lumieres
		lueur.vers_le_centre = _vers_le_centre(flamme.origin)
		lueur.hauteur = flamme.origin.y - centre.y
		if allumees.size() < decor.lumieres_max and _loin_des_lumieres(flamme.origin, allumees):
			lueur.avec_lumiere = true
			allumees.append(flamme.origin)
		conteneur.add_child(lueur)


# La direction (à plat) de ce point vers le centre de la salle.
func _vers_le_centre(point: Vector3) -> Vector3:
	var direction := centre - point
	direction.y = 0.0
	return direction.normalized() if direction.length() > 0.01 else Vector3.BACK


# Vrai si ce point est assez loin des vraies lumières déjà allumées.
func _loin_des_lumieres(point: Vector3, allumees: Array[Vector3]) -> bool:
	for autre in allumees:
		if Vector2(point.x - autre.x, point.z - autre.z).length() < ECART_LUMIERES:
			return false
	return true
