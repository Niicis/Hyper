# clairiere.gd
# Le hub : une clairière ronde en ruines (étape 202). Ce script construit son décor au
# lancement : l'herbe, la place pavée autour de la statue, les chemins de pierres vers
# chaque personnage, le cercle de colonnes brisées, les arbres et les rochers du bord, et
# à côté de chaque personnage un décor qui dit ce qu'il fait (armes du maître d'armes,
# étagères de fioles de la Collectionneuse, malles du Voyageur...).
# Les pièces viennent des kits du décor des salles (fiche donnees/decors/hub.tres),
# posées par ConstructeurDecor. Une bordure invisible empêche de sortir de la clairière.
# Le décor d'un personnage suit sa place : on peut le déplacer dans l'éditeur.
class_name Clairiere
extends Node3D

## Rayon (m) de la place pavée autour de la statue.
const RAYON_PLACE: float = 4.6
## Rayon (m) du cercle de colonnes, et nombre de places autour du cercle.
const RAYON_COLONNES: float = 12.4
const PLACES_COLONNES: int = 24
## Écart (m) entre deux pierres d'un chemin.
const PAS_CHEMIN: float = 1.6
## Le sud (vers la caméra) : de -SUD à +SUD degrés autour de l'axe z. Là, seulement des
## choses basses, pour ne jamais cacher le héros.
const SUD: float = 70.0
## Les pièces tirées au hasard (répéter un nom = plus fréquent).
const DALLES_BORD: Array[String] = [
	"dalle_cassee_a", "dalle_cassee_b", "dalle_herbes_a", "dalle_herbes_b", "dalle"
]
const DALLES_CASSEES: Array[String] = ["dalle_cassee_a", "dalle_cassee_b"]
const PIERRES_CHEMIN: Array[String] = ["chemin_a", "chemin_b", "chemin_c", "chemin_d"]
const GRANDS_ARBRES: Array[String] = [
	"sapin_or_grand", "sapin_roux_grand", "sapin_or_moyen", "sapin_roux_moyen",
	"sapin_or_grand", "sapin_roux_grand", "arbre_mort_grand"
]
const PETITS_ARBRES: Array[String] = ["sapin_or_petit", "sapin_roux_petit", "arbre_mort_petit"]
const ARBRES_MOYENS: Array[String] = [
	"sapin_or_moyen", "sapin_roux_moyen", "sapin_or_petit", "sapin_roux_petit"
]
## Les teintes de l'herbe (de la plus sombre à la plus claire) et la taille de son image.
const TEINTES_HERBE: Array[Color] = [
	Color(0.36, 0.47, 0.2), Color(0.42, 0.54, 0.22), Color(0.5, 0.6, 0.26)
]
const TAILLE_HERBE: int = 64

## Les pièces 3D du décor (les kits) et ce qui y brille.
@export var decor: DecorMonde
## L'ambiance lumineuse (soleil, ombres, brume, couleurs, feuilles qui tombent).
@export var ambiance: AmbianceMonde
@export var environnement: WorldEnvironment
@export var soleil: DirectionalLight3D
@export var vignette: Vignette
## Le sol d'herbe : il reçoit une image d'herbe dessinée par ce script.
@export var herbe: MeshInstance3D
## Rayon (m) de la partie où l'on marche (une bordure invisible l'entoure).
@export var rayon: float = 13.0
## Le même nombre donne toujours la même clairière (arbres, pierres, dalles...).
@export var graine: int = 202

@export_group("Personnages")
## Chaque personnage reçoit son décor à côté de lui, et un chemin de pierres jusqu'à lui.
@export var maitre_armes: Node3D
@export var collectionneuse: Node3D
@export var voyageur: Node3D
@export var zango: Node3D
@export var mannequin: Node3D
@export var portail_partie: Node3D
@export var portail_essai: Node3D

var constructeur: ConstructeurDecor = null
var hasard := RandomNumberGenerator.new()
# Les collisions du décor (colonnes, meubles, bordure) : un seul corps, plusieurs formes.
var obstacles: StaticBody3D = null
# Les places déjà prises au sol (x, z, rayon) : rien d'autre n'y est posé.
var places_prises: Array[Vector3] = []


func _ready() -> void:
	hasard.seed = graine
	if ambiance != null:
		ambiance.appliquer(environnement, soleil, vignette)
		_faire_tomber_les_feuilles()
	_peindre_l_herbe()
	obstacles = StaticBody3D.new()
	obstacles.name = "Obstacles"
	add_child(obstacles)
	_poser_la_bordure()
	if decor == null:
		return
	constructeur = ConstructeurDecor.new(decor, self)
	_decorer_les_personnages()
	_paver_la_place()
	_tracer_les_chemins()
	_dresser_les_colonnes()
	_planter_la_foret()
	constructeur.terminer()


# --- Le sol et la bordure ----------------------------------------------------------------

# Une image d'herbe faite ici (pas de fichier à importer) : trois verts en vagues,
# avec un peu de hasard et quelques fleurs. Elle se répète sur tout le sol.
func _peindre_l_herbe() -> void:
	if herbe == null:
		return
	var image := Image.create_empty(TAILLE_HERBE, TAILLE_HERBE, false, Image.FORMAT_RGB8)
	for y in TAILLE_HERBE:
		for x in TAILLE_HERBE:
			var vague := sin(TAU * (2.0 * x + y) / TAILLE_HERBE)
			vague += 0.7 * sin(TAU * (x - 3.0 * y) / TAILLE_HERBE)
			vague += hasard.randf_range(-0.7, 0.7)
			var rang := clampi(roundi(vague * 0.55 + 1.0), 0, TEINTES_HERBE.size() - 1)
			image.set_pixel(x, y, TEINTES_HERBE[rang])
	for i in 14:
		var fleur := Color(1.0, 0.86, 0.35) if i % 2 == 0 else Color(0.96, 0.94, 0.86)
		var coin := Vector2i(
			hasard.randi_range(0, TAILLE_HERBE - 2), hasard.randi_range(0, TAILLE_HERBE - 2)
		)
		image.fill_rect(Rect2i(coin, Vector2i(2, 2)), fleur)
	image.generate_mipmaps()
	var materiau := StandardMaterial3D.new()
	materiau.albedo_texture = ImageTexture.create_from_image(image)
	# « triplanar » : l'image est plaquée vue de dessus, répétée tous les 1 / 0,15 m.
	materiau.uv1_triplanar = true
	materiau.uv1_scale = Vector3.ONE * 0.15
	StyleToon.rendre_toon(materiau)
	herbe.material_override = materiau


# Un anneau de murs invisibles tout autour de la partie où l'on marche.
func _poser_la_bordure() -> void:
	var nombre := 36
	var distance := rayon + 0.6
	var largeur := TAU * distance / nombre + 0.4
	for i in nombre:
		var angle := TAU * i / nombre
		var forme := BoxShape3D.new()
		forme.size = Vector3(largeur, 4.0, 1.0)
		var lieu := Vector3(sin(angle), 2.0, cos(angle)) * Vector3(distance, 1.0, distance)
		_ajouter_collision(forme, Transform3D(Basis(Vector3.UP, angle), lieu))


# Des feuilles d'automne qui tombent doucement sur toute la clairière.
func _faire_tomber_les_feuilles() -> void:
	if ambiance.particules == null:
		return
	var feuilles := ambiance.particules.instantiate()
	var nuee := feuilles as ParticulesAmbiance
	if nuee != null:
		var cote := 2.0 * rayon + 4.0
		nuee.adapter(AABB(Vector3(-cote / 2.0, -0.1, -cote / 2.0), Vector3(cote, 0.1, cote)))
	add_child(feuilles)


# --- Le décor de chaque personnage -------------------------------------------------------

func _decorer_les_personnages() -> void:
	if maitre_armes != null:
		_decorer_maitre_armes(_lieu_de(maitre_armes))
	if collectionneuse != null:
		_decorer_collectionneuse(_lieu_de(collectionneuse))
	if voyageur != null:
		_decorer_voyageur(_lieu_de(voyageur))
	if zango != null:
		_decorer_zango(_lieu_de(zango))
	if mannequin != null:
		_decorer_mannequin(_lieu_de(mannequin))
	if portail_partie != null:
		_decorer_portail_partie(_lieu_de(portail_partie))
	if portail_essai != null:
		_decorer_portail_essai(_lieu_de(portail_essai))


# Le maître d'armes : un pilier chargé d'armes, un pan de mur avec des armes dorées
# accrochées, un tonneau et une caisse (son atelier).
func _decorer_maitre_armes(p: Vector3) -> void:
	_poser_objet("pilier_armes", p + Vector3(1.7, 0.0, -1.2), 0.0, 0.75, 0.8)
	_poser("mur_ruine", p + Vector3(-2.3, 0.0, -1.6), 0.0, 0.75)
	_bloquer_boite(p + Vector3(-1.55, 0.0, -1.6), Vector3(1.5, 3.0, 0.75))
	_poser("armes_murales_or", p + Vector3(-1.55, 1.7, -1.16), 0.0, 0.75)
	_poser_objet("tonneau", p + Vector3(-1.6, 0.0, -0.3), 20.0, 0.85, 0.45)
	_poser_objet("caisse", p + Vector3(1.5, 0.0, 0.5), 25.0, 0.7, 0.45)
	_reserver(p, 3.0)


# La Collectionneuse : un pan de mur avec des étagères pleines de fioles, des tas de
# pièces et une petite malle (sa boutique de curiosités).
func _decorer_collectionneuse(p: Vector3) -> void:
	var taille_mur := 0.85
	var mur := p + Vector3(-1.2, 0.0, -1.6)
	_poser("mur_ruine", mur, 0.0, taille_mur)
	_bloquer_boite(mur + Vector3(taille_mur, 0.0, 0.0), Vector3(1.7, 3.0, 0.85))
	# Les étagères, accrochées contre la face avant du mur (leur dos est à z = 0,25).
	var face := mur.z + 0.5 * taille_mur
	var taille_etageres := 0.75
	var milieu := Vector3(mur.x + taille_mur, 0.0, face - 0.25 * taille_etageres)
	_poser("etageres", milieu, 0.0, taille_etageres)
	# Les fioles, sur la planche du bas (1,2 m dans le kit) et sur le dessus (2,7 m).
	var bas := 1.2 * taille_etageres
	var haut := 2.7 * taille_etageres
	var fioles := [
		["bouteille_verte", -0.5, bas], ["bouteille_brune", -0.15, bas],
		["bouteille_verte", 0.45, bas], ["bouteille_brune", -0.35, haut],
		["bouteille_verte", 0.2, haut],
	]
	for fiole: Array in fioles:
		var lieu := Vector3(milieu.x + float(fiole[1]), float(fiole[2]), face + 0.18)
		_poser(str(fiole[0]), lieu, hasard.randf_range(0.0, 360.0), 0.55)
	_poser_objet("tas_pieces", p + Vector3(1.4, 0.0, -0.6), 0.0, 0.55, 0.45)
	_poser("pieces_moyen", p + Vector3(1.2, 0.0, 0.5), 40.0, 0.6)
	_poser_objet("petite_malle", p + Vector3(-1.5, 0.0, 0.2), 30.0, 0.9, 0.45)
	_reserver(p, 3.0)


# Le Voyageur : ses bagages (une malle, une petite malle dessus, des caisses et des
# tonneaux) et une lanterne posée par terre.
func _decorer_voyageur(p: Vector3) -> void:
	_poser_objet("malle", p + Vector3(-1.0, 0.0, -1.3), 70.0, 0.9, 0.75)
	_poser("petite_malle", p + Vector3(-1.0, 0.9, -1.3), 50.0, 0.75)
	_poser_objet("caisses_tonneaux", p + Vector3(-1.5, 0.0, 1.4), 100.0, 0.5, 0.9)
	_poser_objet("lanterne", p + Vector3(1.1, 0.0, -0.9), 0.0, 1.0, 0.25)
	_reserver(p, 3.0)


# Zango le Dozo, gardien du bestiaire : des trophées de monstres (crâne sur un poteau,
# cage thoracique, os) et un autel aux bougies.
func _decorer_zango(p: Vector3) -> void:
	_poser_objet("autel", p + Vector3(0.2, 0.0, -1.5), 0.0, 0.8, 0.5)
	_poser_objet("poteau_crane", p + Vector3(1.5, 0.0, -0.3), 150.0, 1.0, 0.3)
	# Ces pièces descendent sous leur origine : on les remonte pour les poser sur le sol.
	_poser_objet("cage_thoracique", p + Vector3(-1.4, 0.39 * 0.9, 0.5), 35.0, 0.9, 0.45)
	_poser("crane", p + Vector3(-0.9, 0.0, 1.4), -25.0, 0.5)
	_poser("os_a", p + Vector3(1.2, 0.14 * 0.8, 1.0), 60.0, 0.8)
	_poser("os_c", p + Vector3(-1.9, 0.14 * 0.8, -0.5), 15.0, 0.8)
	_poser("os_b", p + Vector3(0.6, 0.09, 1.6), -40.0, 1.0)
	_reserver(p, 3.0)


# Le mannequin d'entraînement : une clôture d'enclos, des tonneaux et un tabouret.
func _decorer_mannequin(p: Vector3) -> void:
	_poser("cloture_cassee", p + Vector3(1.5, 0.0, 0.0), 90.0, 0.7)
	_bloquer_boite(p + Vector3(1.5, 0.0, 0.0), Vector3(2.8, 1.5, 0.35), 90.0)
	_poser_objet("tonneaux", p + Vector3(0.3, 0.0, -1.7), 0.0, 0.7, 0.6)
	_poser("tabouret", p + Vector3(-1.2, 0.0, -1.0), 20.0, 1.0)
	_reserver(p, 2.8)


# Le portail des parties : une grande arche de pierre, entre deux poteaux à lanterne.
func _decorer_portail_partie(p: Vector3) -> void:
	_poser("arche", p + Vector3(0.0, 0.0, -0.5), 0.0, 1.0)
	_bloquer_rond(p + Vector3(-1.85, 0.0, -0.5), 0.35, 4.0)
	_bloquer_rond(p + Vector3(1.85, 0.0, -0.5), 0.35, 4.0)
	# Le bras de chaque poteau (vers +z dans le kit) tourné vers l'arche.
	_poser_objet("poteau_lanterne", p + Vector3(3.0, 0.0, 0.2), -90.0, 1.0, 0.3)
	_poser_objet("poteau_lanterne", p + Vector3(-3.0, 0.0, 0.2), 90.0, 1.0, 0.3)
	_reserver(p, 3.8)


# Le portail de la salle d'essai : un coin pour souffler (un banc, un tonneau, une caisse).
func _decorer_portail_essai(p: Vector3) -> void:
	_poser("banc", p + Vector3(-1.8, 0.0, -0.2), 90.0, 0.9)
	_bloquer_boite(p + Vector3(-1.8, 0.0, -0.2), Vector3(1.8, 0.5, 0.7), 90.0)
	_poser_objet("tonneau", p + Vector3(-1.2, 0.0, -1.6), 0.0, 0.85, 0.45)
	_poser_objet("caisse", p + Vector3(1.3, 0.0, -1.4), 15.0, 0.7, 0.45)
	_reserver(p, 2.8)


# --- La place, les chemins, les colonnes et la forêt --------------------------------------

# La place pavée autour de la statue : des dalles de 2 m, plus abîmées vers le bord.
func _paver_la_place() -> void:
	for i in range(-2, 3):
		for j in range(-2, 3):
			# Un peu au-dessus de l'herbe, pour qu'elles ne se mélangent pas à l'écran.
			var lieu := Vector3(i * 2.0, 0.02, j * 2.0)
			var distance := Vector2(lieu.x, lieu.z).length()
			if distance > RAYON_PLACE:
				continue
			var nom := "dalle"
			if distance > 3.0:
				nom = DALLES_BORD[hasard.randi() % DALLES_BORD.size()]
			elif hasard.randf() < 0.25:
				nom = DALLES_CASSEES[hasard.randi() % DALLES_CASSEES.size()]
			_poser(nom, lieu, 90.0 * hasard.randi_range(0, 3), 1.0, false)
	_reserver(Vector3.ZERO, RAYON_PLACE + 0.5)


# Un chemin de pierres plates de la place jusqu'à chaque personnage, et un vers le sud
# (d'où l'on arrive dans la clairière).
func _tracer_les_chemins() -> void:
	for pnj: Node3D in [
		maitre_armes, collectionneuse, voyageur, zango, mannequin, portail_partie, portail_essai
	]:
		if pnj != null:
			_tracer_chemin(_lieu_de(pnj), 1.4)
	_tracer_chemin(Vector3(0.0, 0.0, rayon), 0.0)


func _tracer_chemin(vers: Vector3, arret: float) -> void:
	var direction := Vector3(vers.x, 0.0, vers.z)
	var longueur := direction.length() - arret
	direction = direction.normalized()
	var cote := Vector3(-direction.z, 0.0, direction.x)
	var distance := RAYON_PLACE + 0.6
	while distance <= longueur:
		var lieu := direction * distance + cote * hasard.randf_range(-0.25, 0.25)
		# Un peu enfoncées dans l'herbe : seul leur dessus dépasse.
		lieu.y = -0.06
		var nom := PIERRES_CHEMIN[hasard.randi() % PIERRES_CHEMIN.size()]
		_poser(nom, lieu, hasard.randf_range(0.0, 360.0), hasard.randf_range(0.75, 0.95), false)
		_reserver(lieu, 0.8)
		distance += PAS_CHEMIN


# Le cercle de colonnes en ruines : de hauts piliers au nord (derrière les personnages),
# des tronçons cassés et des murets bas au sud (vers la caméra). Pas de colonne là où il
# y a déjà quelque chose (personnages, chemins).
func _dresser_les_colonnes() -> void:
	for i in PLACES_COLONNES:
		var angle := (i + 0.5) * TAU / PLACES_COLONNES
		var radial := Vector3(sin(angle), 0.0, cos(angle))
		var lieu := radial * RAYON_COLONNES
		if not _est_libre(lieu, 0.8):
			continue
		_reserver(lieu, 1.4)
		if _au_sud(lieu):
			if i % 2 == 0:
				_poser_objet("colonne_cassee", lieu, hasard.randf_range(0.0, 90.0), 1.2, 0.45)
			else:
				# Un muret le long du cercle (il part de son origine vers +x dans le kit).
				var tangente := Vector3(cos(angle), 0.0, -sin(angle))
				_poser("muret_ruine", lieu - tangente * 1.0, rad_to_deg(angle), 1.0)
				_bloquer_boite(lieu, Vector3(2.4, 1.4, 0.7), rad_to_deg(angle))
		elif i % 3 == 1:
			# Un tronçon debout, et un morceau tombé à côté, couché le long du cercle.
			_poser_objet("colonne_cassee", lieu, hasard.randf_range(0.0, 90.0), 1.5, 0.55)
			var tangente := Vector3(cos(angle), 0.0, -sin(angle))
			var couche := Basis(radial, PI / 2.0).scaled(Vector3.ONE * 1.2)
			var bout := lieu + tangente * 0.9 + Vector3.UP * 0.35 * 1.2
			constructeur.poser("colonne_cassee", Transform3D(couche, bout))
		else:
			_poser_objet("pilier", lieu, 0.0, 0.8, 0.6)
			if i % 3 == 2:
				_poser("eboulis", lieu + radial * 0.4, hasard.randf_range(0.0, 360.0), 0.22)


# Les arbres et les rochers du bord. Au sud, rien de haut près de la clairière (ça
# cacherait le héros) : des rochers, et de petits arbres seulement plus loin.
func _planter_la_foret() -> void:
	# 1re rangée, juste derrière la bordure.
	for lieu in _places_en_cercle(14.2, 15.2, 3.0, 0.0):
		if _au_sud(lieu):
			_poser_rocher(lieu)
		else:
			_planter(GRANDS_ARBRES, lieu, 1.3, true)
	# 2e rangée, tout autour.
	for lieu in _places_en_cercle(16.4, 19.0, 3.4, 0.0):
		if _au_sud(lieu):
			var loin := lieu.normalized() * maxf(lieu.length(), 17.6)
			_planter(PETITS_ARBRES if loin.length() < 19.0 else ARBRES_MOYENS, loin, 1.0, true)
		else:
			_planter(GRANDS_ARBRES, lieu, 1.4, true)
	# 3e rangée, au nord seulement (le fond de l'écran), sans ombre (trop loin pour compter).
	for lieu in _places_en_cercle(20.0, 24.0, 4.2, SUD + 15.0):
		_planter(GRANDS_ARBRES, lieu, 1.6, false)


# Des places tirées autour du cercle, entre deux rayons, à peu près tous les « pas » mètres.
# Seulement hors du sud élargi de « hors_sud » degrés (0 = partout).
func _places_en_cercle(
	rayon_min: float, rayon_max: float, pas: float, hors_sud: float
) -> Array[Vector3]:
	var places: Array[Vector3] = []
	var nombre := ceili(TAU * (rayon_min + rayon_max) / 2.0 / pas)
	for i in nombre:
		var angle := (i + hasard.randf_range(-0.3, 0.3)) * TAU / nombre
		if hors_sud > 0.0 and absf(wrapf(rad_to_deg(angle), -180.0, 180.0)) < hors_sud:
			continue
		var distance := hasard.randf_range(rayon_min, rayon_max)
		places.append(Vector3(sin(angle), 0.0, cos(angle)) * distance)
	return places


func _planter(noms: Array[String], lieu: Vector3, place: float, ombre: bool) -> void:
	if not _est_libre(lieu, place):
		return
	_reserver(lieu, place)
	var nom := noms[hasard.randi() % noms.size()]
	var base := Basis(Vector3.UP, hasard.randf_range(0.0, TAU))
	base = base.scaled(Vector3.ONE * hasard.randf_range(0.85, 1.15))
	constructeur.poser(nom, Transform3D(base, lieu), true, ombre)


# Un rocher bas (un morceau d'éboulis, petit) ou un bout de muret en ruine.
func _poser_rocher(lieu: Vector3) -> void:
	if not _est_libre(lieu, 1.0):
		return
	_reserver(lieu, 1.0)
	if hasard.randf() < 0.3:
		_poser("muret_ruine", lieu, hasard.randf_range(0.0, 360.0), 0.8)
	else:
		# L'éboulis part de son origine vers +x : on le décale pour le centrer.
		var taille := hasard.randf_range(0.22, 0.36)
		var angle := hasard.randf_range(0.0, TAU)
		var decale := Vector3(cos(angle), 0.0, -sin(angle)) * 2.0 * taille
		_poser("eboulis", lieu - decale, rad_to_deg(angle), taille)


# --- Outils ------------------------------------------------------------------------------

# Pose une pièce des kits à ce lieu (dans la clairière), tournée de « angle » degrés
# autour de la verticale, à cette taille. Une pièce plate (« relief » faux : dalle, pierre
# de chemin) n'a ni contour ni ombre.
func _poser(
	nom: String, lieu: Vector3, angle: float = 0.0, taille: float = 1.0, relief: bool = true
) -> void:
	var base := Basis(Vector3.UP, deg_to_rad(angle)).scaled(Vector3.ONE * taille)
	constructeur.poser(nom, Transform3D(base, lieu), relief, relief)


# Pose une pièce qui bloque le passage (un cylindre de ce rayon, autour de son origine).
func _poser_objet(
	nom: String, lieu: Vector3, angle: float, taille: float, rayon_obstacle: float
) -> void:
	_poser(nom, lieu, angle, taille)
	_bloquer_rond(Vector3(lieu.x, 0.0, lieu.z), rayon_obstacle, 3.0)


func _bloquer_rond(lieu: Vector3, rayon_obstacle: float, hauteur: float) -> void:
	var forme := CylinderShape3D.new()
	forme.radius = rayon_obstacle
	forme.height = hauteur
	_ajouter_collision(forme, Transform3D(Basis(), lieu + Vector3.UP * hauteur / 2.0))


# Une boîte qui bloque le passage, posée sur le sol à ce lieu, tournée de « angle » degrés.
func _bloquer_boite(lieu: Vector3, taille: Vector3, angle: float = 0.0) -> void:
	var forme := BoxShape3D.new()
	forme.size = taille
	var place := Transform3D(Basis(Vector3.UP, deg_to_rad(angle)), lieu + Vector3.UP * taille.y / 2.0)
	_ajouter_collision(forme, place)


func _ajouter_collision(forme: Shape3D, place: Transform3D) -> void:
	var collision := CollisionShape3D.new()
	collision.shape = forme
	collision.transform = place
	obstacles.add_child(collision)


func _reserver(lieu: Vector3, rayon_place: float) -> void:
	places_prises.append(Vector3(lieu.x, lieu.z, rayon_place))


# Vrai si rien n'est déjà posé à moins de « rayon_place » (plus le rayon de l'autre chose).
func _est_libre(lieu: Vector3, rayon_place: float) -> bool:
	for prise in places_prises:
		if Vector2(lieu.x - prise.x, lieu.z - prise.y).length() < rayon_place + prise.z:
			return false
	return true


# Vrai si ce lieu est du côté de la caméra (le sud : z positif), dans l'angle SUD.
func _au_sud(lieu: Vector3) -> bool:
	return lieu.z > 0.0 and absf(rad_to_deg(atan2(lieu.x, lieu.z))) < SUD


# Le lieu d'un personnage dans la clairière (au niveau du sol).
func _lieu_de(pnj: Node3D) -> Vector3:
	var lieu := to_local(pnj.global_position)
	lieu.y = 0.0
	return lieu
