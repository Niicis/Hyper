# constructeur_plein_air.gd
# Le décor d'une salle « en plein air » (étape 221 : les Ruines, monde 1). Comme
# ConstructeurDecor (dont il reprend tout le travail), mais :
# - le sol est une prairie : une grande étendue d'herbe (bien plus large que la salle),
#   avec une place pavée au centre, quelques autres coins pavés, des dalles perdues dans
#   l'herbe, des chemins de pierres plates et des touffes d'herbe ;
# - les murs du fond et des côtés sont en ruine : des hauteurs inégales, des pans effondrés,
#   des colonnes, du lierre qui pend ;
# - dehors, des arbres derrière les murs du fond et des côtés. Au sud (vers la caméra) et
#   partout où un grand arbre cacherait une partie de la salle, seulement des plantes basses.
# Les collisions restent les boîtes du plan : le jeu ne change pas, seulement l'allure.
class_name ConstructeurPleinAir
extends ConstructeurDecor

## Les teintes de l'herbe (de la plus sombre à la plus claire) et la taille de son image.
const TEINTES_HERBE: Array[Color] = [
	Color(0.36, 0.47, 0.2), Color(0.42, 0.54, 0.22), Color(0.5, 0.6, 0.26)
]
const TAILLE_HERBE: int = 64
## Le dessus des dalles au-dessus de l'herbe (m) : au centre des coins pavés, toute la pierre
## se voit ; au bord, elles sont enfoncées et l'herbe pousse dans leurs creux.
const HAUTEUR_DALLES: float = 0.05
const HAUTEUR_DALLES_BORD: float = 0.01
## Une dalle est au bord d'un coin pavé à moins de 0,8 m de son bord (dedans) ou 0,6 m (dehors).
const BORD_DEDANS: float = 0.8
const BORD_DEHORS: float = 0.6
## Chance d'une dalle au bord, et d'une dalle perdue dans l'herbe (par place de dalle).
const CHANCE_DALLE_BORD: float = 0.75
const CHANCE_DALLE_PERDUE: float = 0.04
## L'herbe dépasse la salle de tant de mètres de chaque côté (la caméra voit loin au nord).
const MARGE_HERBE: float = 40.0
## Écart (m) entre deux pierres d'un chemin.
const PAS_CHEMIN: float = 1.6
## Jusqu'où (m) on plante autour de la salle : au nord, sur les côtés, au sud.
const DEHORS_NORD: float = 20.0
const DEHORS_COTES: float = 14.0
const DEHORS_SUD: float = 8.0
## Distance au sol (m) : rien à moins de MARGE_MUR (les murs), pas d'arbre à moins de
## MARGE_ARBRE, des plantes basses jusqu'à PLANTES_MAX, une ombre seulement jusqu'à OMBRE_MAX.
const MARGE_MUR: float = 1.6
const MARGE_ARBRE: float = 2.3
const PLANTES_MAX: float = 7.0
const OMBRE_MAX: float = 7.0
## Chance d'une plante basse (là où il n'y a pas d'arbre), et d'un trou entre les arbres.
const CHANCE_PLANTE: float = 0.45
const CHANCE_CLAIRIERE: float = 0.12
## Vu de la caméra (de haut et du sud), un grand arbre cache le sol jusqu'à tant de mètres
## au nord de son pied, et sur tant de mètres de chaque côté.
const ARBRE_CACHE_NORD: float = 6.5
const ARBRE_CACHE_COTE: float = 2.6

# L'herbe des salles : la même image pour toutes (faite une seule fois).
static var _herbe_des_salles: StandardMaterial3D = null

# Les coins pavés (x, z, rayon), le milieu de chaque dalle posée (x, z),
# les portes et le point de départ (dans la salle).
var coins: Array[Vector3] = []
var dalles_posees: Array[Vector2] = []
var portes: Array[Vector3] = []
var depart: Node3D = null
# Les pièces de mur (4 m dans le kit) sont mises à cette échelle (hauteur des murs / 4 m) :
# le lierre, fait pour elles, aussi.
var echelle_kit: float = 1.0


## Une image d'herbe faite ici (pas de fichier à importer) : trois verts en vagues, avec un
## peu de hasard et quelques fleurs, répétée sur tout le sol. Sert aussi au hub (Clairiere).
static func materiau_herbe(hasard_herbe: RandomNumberGenerator) -> StandardMaterial3D:
	var image := Image.create_empty(TAILLE_HERBE, TAILLE_HERBE, false, Image.FORMAT_RGB8)
	for y in TAILLE_HERBE:
		for x in TAILLE_HERBE:
			var vague := sin(TAU * (2.0 * x + y) / TAILLE_HERBE)
			vague += 0.7 * sin(TAU * (x - 3.0 * y) / TAILLE_HERBE)
			vague += hasard_herbe.randf_range(-0.7, 0.7)
			var rang := clampi(roundi(vague * 0.55 + 1.0), 0, TEINTES_HERBE.size() - 1)
			image.set_pixel(x, y, TEINTES_HERBE[rang])
	for i in 14:
		var fleur := Color(1.0, 0.86, 0.35) if i % 2 == 0 else Color(0.96, 0.94, 0.86)
		var coin := Vector2i(
			hasard_herbe.randi_range(0, TAILLE_HERBE - 2),
			hasard_herbe.randi_range(0, TAILLE_HERBE - 2)
		)
		image.fill_rect(Rect2i(coin, Vector2i(2, 2)), fleur)
	image.generate_mipmaps()
	var materiau := StandardMaterial3D.new()
	materiau.albedo_texture = ImageTexture.create_from_image(image)
	# « triplanar » : l'image est plaquée vue de dessus, répétée tous les 1 / 0,15 m.
	materiau.uv1_triplanar = true
	materiau.uv1_scale = Vector3.ONE * 0.15
	StyleToon.rendre_toon(materiau)
	return materiau


func construire() -> void:
	_lire_kit(decor.kit)
	_lire_kit(decor.kit_en_plus)
	echelle_kit = decor.hauteur_murs / _hauteur_des_murs_du_kit()
	if not _habiller_sol():
		return
	_habiller_murs()
	_habiller_obstacles()
	_reserver_les_places()
	_tracer_les_chemins()
	_poser_les_accroches()
	_poser_les_objets_au_sol()
	_eparpiller()
	_semer_les_touffes()
	_planter_le_dehors()
	_allumer_les_flammes(_creer_les_formes())


# --- Le sol ------------------------------------------------------------------------------

# Le sol : les boîtes du plan sont cachées, une grande étendue d'herbe les remplace, avec
# des coins pavés. Renvoie faux si la salle n'a pas de sol en boîte ou pas de dalle.
func _habiller_sol() -> bool:
	var forme := salle.get_node_or_null(^"Sol/Forme") as MeshInstance3D
	if forme == null or not forme.mesh is BoxMesh or _piece_au_hasard(decor.dalles) == null:
		return false
	# Le sol principal d'abord (il donne le centre), puis les autres morceaux.
	var morceaux: Array[MeshInstance3D] = [forme]
	for enfant in forme.get_parent().get_children():
		var morceau := enfant as MeshInstance3D
		if morceau != null and morceau != forme and String(morceau.name).begins_with("Forme"):
			if morceau.mesh is BoxMesh:
				morceaux.append(morceau)
	var dessus: Array[float] = []
	for morceau in morceaux:
		dessus.append(_mesurer(morceau))
		morceau.visible = false
	centre = Vector3(sols[0].get_center().x, dessus[0], sols[0].get_center().y)
	_noter_les_portes()
	_choisir_les_coins_pavees()
	for i in sols.size():
		_paver_les_coins(sols[i], dessus[i])
	_etendre_l_herbe()
	return true


# Les portes et le point de départ : ni colonne ni pan effondré devant, et un chemin
# de pierres part de chacun.
func _noter_les_portes() -> void:
	var liste := salle.get_node_or_null(^"PointsPortes")
	if liste != null:
		for repere in liste.get_children():
			if repere is Node3D:
				portes.append(_place_dans_salle(repere as Node3D).origin)
	depart = salle.get_node_or_null(^"PointDepart") as Node3D


# La place pavée au centre (là où l'on pose le coffre, la fontaine, le marchand...),
# puis d'autres coins pavés plus petits, au hasard sur le sol.
func _choisir_les_coins_pavees() -> void:
	coins.append(Vector3(centre.x, centre.z, decor.rayon_place * hasard.randf_range(0.9, 1.1)))
	var aire := 0.0
	for morceau in sols:
		aire += morceau.get_area()
	for _i in roundi(aire / 100.0 * decor.coins_pavees_par_100_m2):
		var morceau := sols[hasard.randi_range(0, sols.size() - 1)].grow(-1.0)
		if not morceau.has_area():
			continue
		var x := hasard.randf_range(morceau.position.x, morceau.end.x)
		var z := hasard.randf_range(morceau.position.y, morceau.end.y)
		coins.append(Vector3(x, z, hasard.randf_range(1.6, 3.0)))


# Pave les coins pavés de ce morceau du sol (en damier de dalles de 2 m, comme une salle
# de donjon) ; ailleurs, l'herbe, avec çà et là une dalle perdue.
func _paver_les_coins(morceau: Rect2, dessus: float) -> void:
	var cote := maxf(_piece_au_hasard(decor.dalles).boite.size.x, 0.5)
	var nombre_x := maxi(1, roundi(morceau.size.x / cote))
	var nombre_z := maxi(1, roundi(morceau.size.y / cote))
	var pas := Vector2(morceau.size.x / nombre_x, morceau.size.y / nombre_z)
	for i in nombre_x:
		for j in nombre_z:
			var lieu := morceau.position + Vector2(i + 0.5, j + 0.5) * pas
			var ecart := _ecart_aux_coins(lieu)
			if ecart < -BORD_DEDANS:
				_poser_dalle(decor.dalles, lieu, pas / cote, dessus + HAUTEUR_DALLES)
			elif ecart < BORD_DEHORS:
				if hasard.randf() < CHANCE_DALLE_BORD:
					_poser_dalle(decor.dalles_bord, lieu, pas / cote, dessus + HAUTEUR_DALLES_BORD)
			elif hasard.randf() < CHANCE_DALLE_PERDUE:
				_poser_dalle_perdue(lieu, dessus)


# La distance (m) de ce point au bord du coin pavé le plus proche (négative dedans).
func _ecart_aux_coins(lieu: Vector2) -> float:
	var plus_petit := INF
	for coin in coins:
		plus_petit = minf(plus_petit, lieu.distance_to(Vector2(coin.x, coin.y)) - coin.z)
	return plus_petit


# Une dalle tirée dans cette liste, tournée d'un quart de tour au hasard, étirée pour
# remplir sa place (« etirement » en x et z), le dessus à cette hauteur.
func _poser_dalle(noms: PackedStringArray, lieu: Vector2, etirement: Vector2, haut: float) -> void:
	var dalle := _piece_au_hasard(noms)
	if dalle == null:
		return
	var tour := Basis(Vector3.UP, hasard.randi_range(0, 3) * PI / 2.0)
	var base := tour * Basis.from_scale(Vector3(etirement.x, 1.0, etirement.y))
	_ajouter(dalle, Transform3D(base, Vector3(lieu.x, haut, lieu.y)), false, false)
	dalles_posees.append(lieu)


# Une dalle cassée seule dans l'herbe, de travers et un peu plus petite.
func _poser_dalle_perdue(lieu: Vector2, dessus: float) -> void:
	var dalle := _piece_au_hasard(decor.dalles_bord)
	if dalle == null:
		return
	var base := Basis(Vector3.UP, hasard.randf_range(0.0, TAU)).scaled(Vector3.ONE * 0.85)
	var decale := Vector2(hasard.randf_range(-0.4, 0.4), hasard.randf_range(-0.4, 0.4))
	var place := Vector3(lieu.x + decale.x, dessus + HAUTEUR_DALLES_BORD, lieu.y + decale.y)
	_ajouter(dalle, Transform3D(base, place), false, false)


# Vrai si une dalle est posée à cet endroit (vu de dessus).
func _sur_une_dalle(lieu: Vector3) -> bool:
	for dalle in dalles_posees:
		if absf(lieu.x - dalle.x) < 1.1 and absf(lieu.z - dalle.y) < 1.1:
			return true
	return false


# La grande étendue d'herbe, sous toute la salle et bien au-delà (on la voit derrière
# les murs, entre les arbres). Elle ne fait pas d'ombre.
func _etendre_l_herbe() -> void:
	if _herbe_des_salles == null:
		var hasard_herbe := RandomNumberGenerator.new()
		hasard_herbe.seed = 221
		_herbe_des_salles = materiau_herbe(hasard_herbe)
	var boite := _boite_des_sols().grow(MARGE_HERBE)
	var plan := PlaneMesh.new()
	plan.size = boite.size
	var herbe := MeshInstance3D.new()
	herbe.name = "Herbe"
	herbe.mesh = plan
	herbe.position = Vector3(boite.get_center().x, centre.y, boite.get_center().y)
	herbe.material_override = _herbe_des_salles
	herbe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	salle.add_child(herbe)


# Un chemin de pierres plates de chaque porte (et du point de départ) vers le centre,
# jusqu'à la première dalle.
func _tracer_les_chemins() -> void:
	var departs: Array[Vector3] = []
	departs.append_array(portes)
	if depart != null:
		departs.append(_place_dans_salle(depart).origin)
	for debut in departs:
		var direction := Vector3(centre.x - debut.x, 0.0, centre.z - debut.z)
		var longueur := direction.length()
		if longueur < 0.1:
			continue
		direction /= longueur
		var cote := Vector3(-direction.z, 0.0, direction.x)
		var distance := 1.2
		while distance < longueur - 1.0:
			var lieu := debut + direction * distance + cote * hasard.randf_range(-0.25, 0.25)
			lieu.y = centre.y
			if _sur_une_dalle(lieu) or not _sur_le_sol(lieu):
				break
			var pierre := _piece_au_hasard(decor.pierres_chemin)
			if pierre == null:
				return
			# Un peu enfoncées dans l'herbe : seul leur dessus dépasse.
			var base := Basis(Vector3.UP, hasard.randf_range(0.0, TAU))
			base = base.scaled(Vector3.ONE * hasard.randf_range(0.75, 0.95))
			_ajouter(pierre, Transform3D(base, lieu + Vector3.DOWN * 0.06), false, false)
			places_prises.append(Vector3(lieu.x, lieu.z, 0.6))
			distance += PAS_CHEMIN


# Des touffes d'herbe dans l'herbe de la salle (pas sur les dalles), sans contour ni ombre.
func _semer_les_touffes() -> void:
	var aire := 0.0
	for morceau in sols:
		aire += morceau.get_area()
	for _i in roundi(aire / 10.0 * decor.touffes_par_10_m2):
		var touffe := _piece_au_hasard(decor.touffes)
		if touffe == null:
			return
		var morceau := sols[hasard.randi_range(0, sols.size() - 1)].grow(-0.3)
		if not morceau.has_area():
			continue
		var x := hasard.randf_range(morceau.position.x, morceau.end.x)
		var z := hasard.randf_range(morceau.position.y, morceau.end.y)
		var lieu := Vector3(x, centre.y, z)
		if _sur_une_dalle(lieu) or not _est_libre(lieu, 0.2):
			continue
		var base := Basis(Vector3.UP, hasard.randf_range(0.0, TAU))
		base = base.scaled(Vector3.ONE * hasard.randf_range(0.8, 1.3))
		_ajouter(touffe, Transform3D(base, lieu), false, false)


# --- Les murs en ruine -------------------------------------------------------------------

# Comme dans une salle de donjon (un muret bas en bas de l'écran), mais les murs du fond
# et des côtés sont en ruine.
func _habiller_murs() -> void:
	var murs := salle.get_node_or_null(^"Murs")
	if murs == null:
		return
	for corps in murs.get_children():
		var forme := corps.get_node_or_null(^"Forme") as MeshInstance3D
		var bande := _bande(forme, true)
		if bande == null:
			continue
		var pose := false
		if bande.normale.z < -0.7:
			var noms := PackedStringArray([decor.mur_devant])
			pose = _poser_le_long(bande, noms, decor.hauteur_mur_devant)
		else:
			murs_du_fond.append(bande)
			pose = _poser_les_ruines(bande)
		if pose:
			forme.visible = false


# Un mur en ruine : des pans côte à côte, chacun à sa hauteur (ou effondré), parfois avec
# du lierre ; une colonne à peu près tous les « ecart_colonnes » m. Renvoie faux si aucune
# pièce de mur n'existe.
func _poser_les_ruines(bande: BandeDecor) -> bool:
	var reference := _piece_au_hasard(decor.murs)
	if reference == null:
		return false
	var nombre := maxi(1, roundi(bande.longueur / maxf(reference.boite.size.x, 0.5)))
	var pas := bande.longueur / nombre
	var axes := Basis(bande.le_long, Vector3.UP, bande.normale)
	var depuis_colonne := 0.0
	for i in nombre:
		var milieu := bande.bas + bande.le_long * ((i + 0.5) * pas - bande.longueur / 2.0)
		var effondre := _piece_au_hasard(decor.murs_effondres)
		var tombe := hasard.randf() < decor.chance_effondre and not _pres_d_une_porte(milieu, 3.0)
		if effondre != null and tombe:
			var taille_pan := Vector3(pas, decor.hauteur_effondre, bande.epaisseur)
			_poser_etiree(effondre, milieu, axes, taille_pan)
		else:
			var hauteur := decor.hauteur_murs * (1.0 - decor.variation_hauteur_murs * hasard.randf())
			var taille_pan := Vector3(pas, hauteur, bande.epaisseur)
			_poser_etiree(_piece_au_hasard(decor.murs), milieu, axes, taille_pan)
			if hasard.randf() < decor.chance_lierre:
				_accrocher_du_lierre(bande, milieu, pas, hauteur)
		depuis_colonne += pas
		if i < nombre - 1 and depuis_colonne >= decor.ecart_colonnes:
			var joint := bande.bas + bande.le_long * ((i + 1) * pas - bande.longueur / 2.0)
			if _dresser_une_colonne(joint):
				depuis_colonne = 0.0
	return true


# Du lierre qui pend du haut de ce pan de mur (sur sa face vers la salle), sans descendre
# jusqu'au sol.
func _accrocher_du_lierre(bande: BandeDecor, milieu: Vector3, pas: float, hauteur: float) -> void:
	var lierre := _piece_au_hasard(decor.lierres)
	if lierre == null:
		return
	# Le lierre descend sous son origine (le haut du mur) : on le raccourcit si besoin.
	var longueur := maxf(-lierre.boite.position.y, 0.1)
	var etirement := minf(echelle_kit, (hauteur - 0.3) / longueur)
	if etirement < 0.2:
		return
	var decalage := hasard.randf_range(-1.0, 1.0) * maxf(pas / 2.0 - 0.9, 0.0)
	var axes := Basis(bande.le_long, Vector3.UP, bande.normale)
	var base := axes * Basis.from_scale(Vector3(echelle_kit, etirement, echelle_kit))
	var haut := milieu + bande.le_long * decalage + bande.normale * bande.epaisseur / 2.0
	haut += Vector3.UP * hauteur
	_ajouter(lierre, Transform3D(base, haut), true, false)


# Une colonne debout dans le mur, à cet endroit (sauf devant une porte).
# Renvoie vrai si elle est posée.
func _dresser_une_colonne(lieu: Vector3) -> bool:
	if _pres_d_une_porte(lieu, 2.5):
		return false
	var colonne := _piece_au_hasard(decor.colonnes_murs)
	if colonne == null:
		return false
	var largeur := decor.largeur_colonnes * hasard.randf_range(0.9, 1.1)
	var taille := colonne.boite.size * (largeur / maxf(colonne.boite.size.x, 0.1))
	var axes := Basis(Vector3.UP, hasard.randi_range(0, 3) * PI / 2.0)
	_poser_etiree(colonne, lieu, axes, taille)
	return true


# Vrai si une porte est à moins de « rayon » m de ce point (vu de dessus).
func _pres_d_une_porte(lieu: Vector3, rayon: float) -> bool:
	for porte in portes:
		if Vector2(lieu.x - porte.x, lieu.z - porte.z).length() < rayon:
			return true
	return false


# La hauteur des pièces de mur du kit (la plus haute de la liste), pour mettre le lierre
# à la bonne échelle.
func _hauteur_des_murs_du_kit() -> float:
	var hauteur := 0.0
	for nom in decor.murs:
		var piece := _piece(nom)
		if piece != null:
			hauteur = maxf(hauteur, piece.boite.size.y)
	return hauteur if hauteur > 0.1 else 4.0


# --- Le dehors ---------------------------------------------------------------------------

# Des arbres et des plantes basses tout autour de la salle (sur une grille un peu
# dérangée), plus loin au nord, que l'on voit en haut de l'écran.
func _planter_le_dehors() -> void:
	var boite := _boite_des_sols()
	var pas := maxf(decor.ecart_arbres, 1.0)
	var x := boite.position.x - DEHORS_COTES
	while x < boite.end.x + DEHORS_COTES:
		var z := boite.position.y - DEHORS_NORD
		while z < boite.end.y + DEHORS_SUD:
			var lieu := Vector3(x, centre.y, z)
			lieu += Vector3(hasard.randf_range(-1.1, 1.1), 0.0, hasard.randf_range(-1.1, 1.1))
			_planter(lieu, boite)
			z += pas
		x += pas


# Un arbre à ce lieu ; ou une plante basse au sud de la salle et là où l'arbre cacherait
# une partie du sol ; ou rien.
func _planter(lieu: Vector3, boite: Rect2) -> void:
	var distance := _distance_au_sol(lieu)
	if distance < MARGE_MUR:
		return
	if lieu.z > boite.end.y or _cacherait_le_sol(lieu):
		if distance < PLANTES_MAX and hasard.randf() < CHANCE_PLANTE:
			_poser_au_hasard(decor.plantes_basses, lieu, true)
		return
	if distance < MARGE_ARBRE or hasard.randf() < CHANCE_CLAIRIERE:
		return
	_poser_au_hasard(decor.arbres, lieu, distance < OMBRE_MAX)


# Une pièce de cette liste à ce lieu, tournée au hasard, un peu plus grande ou plus petite.
func _poser_au_hasard(noms: PackedStringArray, lieu: Vector3, ombre: bool) -> void:
	var piece := _piece_au_hasard(noms)
	if piece == null:
		return
	var base := Basis(Vector3.UP, hasard.randf_range(0.0, TAU))
	base = base.scaled(Vector3.ONE * hasard.randf_range(0.85, 1.2))
	_ajouter(piece, Transform3D(base, lieu), true, ombre)


# Vrai si un grand arbre planté ici cacherait une partie du sol (vu de la caméra, qui
# regarde depuis le sud et d'en haut, le haut d'un arbre se dessine au nord de son pied).
func _cacherait_le_sol(lieu: Vector3) -> bool:
	var zone := Rect2(
		lieu.x - ARBRE_CACHE_COTE, lieu.z - ARBRE_CACHE_NORD,
		2.0 * ARBRE_CACHE_COTE, ARBRE_CACHE_NORD + 1.0
	)
	for morceau in sols:
		if morceau.intersects(zone):
			return true
	return false


# La distance (m, vue de dessus) de ce point au morceau de sol le plus proche.
func _distance_au_sol(lieu: Vector3) -> float:
	var plus_pres := INF
	for morceau in sols:
		var dx := maxf(maxf(morceau.position.x - lieu.x, 0.0), lieu.x - morceau.end.x)
		var dz := maxf(maxf(morceau.position.y - lieu.z, 0.0), lieu.z - morceau.end.y)
		plus_pres = minf(plus_pres, Vector2(dx, dz).length())
	return plus_pres


# Le rectangle (vu de dessus) qui entoure tous les morceaux du sol.
func _boite_des_sols() -> Rect2:
	var boite := sols[0]
	for morceau in sols:
		boite = boite.merge(morceau)
	return boite
