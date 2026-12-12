# trait_lumineux.gd
# Un trait de lumière entre deux points, qui s'efface très vite : la braise qui saute
# d'un ennemi à l'autre... TraitLumineux.tracer(parent, depart, arrivee, couleur)
# le crée et l'anime.
# TraitLumineux.eclair(parent, depart, arrivee, couleur) dessine un vrai ÉCLAIR : une ligne
# brisée en zigzag, avec un cœur presque blanc, un halo coloré, un éclat au point d'arrivée,
# et un petit clignotement.
# TraitLumineux.petit_eclair(parent, depart, arrivee, couleur) : un éclair plus fin et plus bref,
# sans éclat (la zone des coups qui grésille pendant la Surcharge, étape 209).
class_name TraitLumineux
extends MeshInstance3D

const EPAISSEUR: float = 0.08
const DUREE: float = 0.25
# L'éclair : nombre de morceaux du zigzag et écart maximal de chaque coude (en mètres).
const MORCEAUX_ECLAIR: int = 7
const ECART_ECLAIR: float = 0.35
const DUREE_ECLAIR: float = 0.45
const EPAISSEUR_HALO: float = 0.26
const EPAISSEUR_COEUR: float = 0.07
const RAYON_ECLAT: float = 0.4
# Les petits éclairs : moins de morceaux, plus fins, plus brefs.
const MORCEAUX_PETIT_ECLAIR: int = 4
const DUREE_PETIT_ECLAIR: float = 0.22
const EPAISSEUR_HALO_PETIT: float = 0.1
const EPAISSEUR_COEUR_PETIT: float = 0.035

# Les formes partagées par TOUS les traits (étape 249) : une boîte de 1 m, étirée à la taille
# de chaque morceau, et la boule de l'éclat. Avant, chaque morceau fabriquait sa propre forme
# (14 par éclair !), ce qui ralentissait le jeu pendant les sorts de foudre.
static var _boite: BoxMesh = null
static var _boule: SphereMesh = null

# Les deux matériaux d'un éclair (halo coloré, cœur presque blanc), pour l'animer.
var materiau_halo: StandardMaterial3D
var materiau_coeur: StandardMaterial3D


static func tracer(parent: Node, depart: Vector3, arrivee: Vector3, couleur: Color) -> void:
	# Coop : les autres joueurs voient aussi ce trait (voir RefletsReseau).
	Reseau.reflets.partager_trait("tracer", depart, arrivee, couleur)
	if parent == null or depart.distance_to(arrivee) < 0.01:
		return
	var trait_lumineux := TraitLumineux.new()
	trait_lumineux.top_level = true
	trait_lumineux.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(trait_lumineux)
	trait_lumineux.global_transform = Transform3D.IDENTITY
	var materiau := _materiau(couleur, false)
	trait_lumineux._ajouter_morceau(depart, arrivee, EPAISSEUR, materiau)
	var animation := trait_lumineux.create_tween()
	animation.tween_property(materiau, "albedo_color:a", 0.0, DUREE)
	animation.tween_callback(trait_lumineux.queue_free)


static func eclair(parent: Node, depart: Vector3, arrivee: Vector3, couleur: Color) -> void:
	# Coop : les autres joueurs voient aussi ce trait (voir RefletsReseau).
	Reseau.reflets.partager_trait("eclair", depart, arrivee, couleur)
	var ecart := minf(ECART_ECLAIR, depart.distance_to(arrivee) * 0.12)
	var epaisseurs := Vector2(EPAISSEUR_HALO, EPAISSEUR_COEUR)
	var racine := _zigzag(parent, depart, arrivee, couleur, MORCEAUX_ECLAIR, ecart, epaisseurs)
	if racine == null:
		return
	var halo := racine.materiau_halo
	var coeur := racine.materiau_coeur
	var lumiere_eclat := _materiau(Color(couleur, 0.8), true)
	var eclat := racine._ajouter_eclat(arrivee, lumiere_eclat)
	# L'animation : un clignotement rapide (s'éteint, se rallume), puis tout s'efface.
	var animation := racine.create_tween()
	animation.tween_property(coeur, "albedo_color:a", 0.2, 0.05)
	animation.parallel().tween_property(halo, "albedo_color:a", 0.15, 0.05)
	animation.tween_property(coeur, "albedo_color:a", 1.0, 0.05)
	animation.parallel().tween_property(halo, "albedo_color:a", 0.6, 0.05)
	var fin := DUREE_ECLAIR - 0.1
	animation.tween_property(coeur, "albedo_color:a", 0.0, fin)
	animation.parallel().tween_property(halo, "albedo_color:a", 0.0, fin)
	animation.parallel().tween_property(eclat, "scale", Vector3.ONE * 1.8, fin)
	animation.parallel().tween_property(lumiere_eclat, "albedo_color:a", 0.0, fin)
	animation.tween_callback(racine.queue_free)


static func petit_eclair(parent: Node, depart: Vector3, arrivee: Vector3, couleur: Color) -> void:
	# Coop : les autres joueurs voient aussi ce trait (voir RefletsReseau).
	Reseau.reflets.partager_trait("petit_eclair", depart, arrivee, couleur)
	# Des coudes bien marqués (un quart de la longueur) : un petit éclair doit grésiller.
	var ecart := depart.distance_to(arrivee) * 0.25
	var epaisseurs := Vector2(EPAISSEUR_HALO_PETIT, EPAISSEUR_COEUR_PETIT)
	var racine := _zigzag(parent, depart, arrivee, couleur, MORCEAUX_PETIT_ECLAIR, ecart, epaisseurs)
	if racine == null:
		return
	# Il s'efface tout de suite, sans clignoter.
	var animation := racine.create_tween()
	var duree := DUREE_PETIT_ECLAIR
	animation.tween_property(racine.materiau_coeur, "albedo_color:a", 0.0, duree)
	animation.parallel().tween_property(racine.materiau_halo, "albedo_color:a", 0.0, duree)
	animation.tween_callback(racine.queue_free)


# Dessine la ligne brisée d'un éclair (sans l'animer) : « morceaux » morceaux, coudes décalés
# de « ecart » mètres au plus, épaisseurs du halo (x) et du cœur (y). Renvoie son nœud (null si
# rien à dessiner) ; ses matériaux sont dans materiau_halo et materiau_coeur.
static func _zigzag(parent: Node, depart: Vector3, arrivee: Vector3, couleur: Color,
		morceaux: int, ecart: float, epaisseurs: Vector2) -> TraitLumineux:
	var longueur := depart.distance_to(arrivee)
	if parent == null or longueur < 0.01:
		return null
	var racine := TraitLumineux.new()
	racine.top_level = true
	racine.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(racine)
	# La racine reste à l'origine : ses enfants sont placés directement en coordonnées du monde.
	racine.global_transform = Transform3D.IDENTITY
	# Deux directions perpendiculaires à l'éclair, pour décaler ses coudes de côté.
	var direction := (arrivee - depart) / longueur
	var cote := direction.cross(Vector3.UP)
	if cote.length() < 0.1:
		cote = direction.cross(Vector3.RIGHT)  # éclair vertical : on prend un autre repère
	cote = cote.normalized()
	var dessus := direction.cross(cote).normalized()
	# Les points du zigzag : départ, des coudes décalés au hasard, arrivée.
	var points: Array[Vector3] = [depart]
	for i in range(1, morceaux):
		var sur_la_ligne := depart.lerp(arrivee, float(i) / morceaux)
		points.append(
			sur_la_ligne + cote * randf_range(-ecart, ecart) + dessus * randf_range(-ecart, ecart)
		)
	points.append(arrivee)
	# Deux matériaux partagés par tous les morceaux : le halo (couleur de l'élément, qui
	# s'ajoute à la lumière derrière lui) et le cœur (presque blanc, visible à travers tout).
	var halo := _materiau(Color(couleur, 0.6), true)
	var coeur := _materiau(couleur.lerp(Color.WHITE, 0.75), false)
	coeur.no_depth_test = true
	for i in points.size() - 1:
		racine._ajouter_morceau(points[i], points[i + 1], epaisseurs.x, halo)
		racine._ajouter_morceau(points[i], points[i + 1], epaisseurs.y, coeur)
	racine.materiau_halo = halo
	racine.materiau_coeur = coeur
	return racine


# Un matériau lumineux (pas d'ombre, transparent). « additif » : sa couleur s'ajoute à ce qu'il
# y a derrière (comme une vraie lumière), ce qui le rend plus éclatant.
static func _materiau(couleur: Color, additif: bool) -> StandardMaterial3D:
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.albedo_color = couleur
	if additif:
		materiau.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return materiau


# Une boîte allongée entre deux points (un morceau du trait), ajoutée à ce nœud.
func _ajouter_morceau(depart: Vector3, arrivee: Vector3, epaisseur: float,
		materiau: StandardMaterial3D) -> void:
	var longueur := depart.distance_to(arrivee)
	if longueur < 0.01:
		return
	var morceau := MeshInstance3D.new()
	if _boite == null:
		_boite = BoxMesh.new()
	morceau.mesh = _boite
	# material_override : le matériau de ce trait, sans toucher à la forme partagée.
	morceau.material_override = materiau
	morceau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(morceau)
	# Au milieu des deux points, tourné de l'un vers l'autre (la boîte est allongée sur Z).
	# Pour un trait vertical, « le haut » de référence ne peut pas être UP : on prend RIGHT.
	var haut := Vector3.UP
	if absf((arrivee - depart).normalized().dot(Vector3.UP)) > 0.95:
		haut = Vector3.RIGHT
	morceau.position = (depart + arrivee) / 2.0
	# from_scale : la boîte de 1 m est étirée (épaisseur × épaisseur × longueur).
	morceau.basis = Basis.looking_at(arrivee - depart, haut) \
		* Basis.from_scale(Vector3(epaisseur, epaisseur, longueur))


# Une boule de lumière au point d'impact (elle grossit en s'effaçant).
func _ajouter_eclat(lieu: Vector3, materiau: StandardMaterial3D) -> MeshInstance3D:
	var eclat := MeshInstance3D.new()
	if _boule == null:
		_boule = SphereMesh.new()
		_boule.radius = RAYON_ECLAT
		_boule.height = RAYON_ECLAT * 2.0
	eclat.mesh = _boule
	eclat.material_override = materiau
	eclat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(eclat)
	eclat.position = lieu
	return eclat
