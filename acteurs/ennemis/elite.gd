# elite.gd
# Les ennemis d'ÉLITE (étape 248, demande du 09/12/2026 : moins d'ennemis à partir du monde 3,
# mais des salles toujours difficiles). À partir du 3e monde, chaque groupe de 3 ennemis « en
# plus » d'une vague devient UN élite (voir Salle._lancer_vague) : plus grand, doré, avec un
# anneau d'or au sol ; 3 fois plus de PV, des coups 30 % plus forts, et 3 fois plus d'expérience
# et d'or (autant que les 3 ennemis qu'il remplace).
# Ici, rien que des fonctions « static » (pas de nœud), pour ne pas alourdir ennemi.gd :
# - rendre_elite() : appelée par la salle AVANT d'ajouter l'ennemi (ses chiffres changent) ;
# - habiller() : appelée par Ennemi._ready() (sa taille et ses couleurs). En coop, le miroir
#   d'un élite (sur les téléphones) est marqué avant son ajout : il est habillé de la même façon.
class_name Elite
extends RefCounted

# La marque (meta) posée sur un ennemi d'élite.
const META: StringName = &"elite"
const FACTEUR_VIE: float = 3.0
const FACTEUR_DEGATS: float = 1.3
const FACTEUR_RECOMPENSES: float = 3.0
# Il est 30 % plus grand (son corps ou son modèle ; pas sa forme de collision).
const TAILLE: float = 1.3
const COULEUR: Color = Color(1.0, 0.78, 0.25)
# La lueur dorée de son modèle (ou de son corps simple).
const FORCE_LUEUR: float = 0.45
# L'anneau d'or à ses pieds : rayons intérieur et extérieur (m), hauteur au-dessus du sol.
const RAYON_ANNEAU: float = 0.75
const EPAISSEUR_ANNEAU: float = 0.12
const HAUTEUR_ANNEAU: float = 0.05


static func est_elite(ennemi: Node) -> bool:
	return ennemi != null and ennemi.has_meta(META)


# Avant add_child : plus de PV (le maximum est rempli à l'ajout), des coups plus forts, et
# plus d'expérience et d'or.
static func rendre_elite(ennemi: Ennemi) -> void:
	ennemi.set_meta(META, true)
	ennemi.renforcer_vie(FACTEUR_VIE)
	ennemi.multiplicateur_degats *= FACTEUR_DEGATS
	ennemi.experience_donnee *= FACTEUR_RECOMPENSES
	ennemi.or_donne = roundi(ennemi.or_donne * FACTEUR_RECOMPENSES)


# Dans Ennemi._ready() (après la création de son modèle, avant son apparition) : rien si ce
# n'est pas un élite. Sinon il grandit, brille d'or, et un anneau d'or est posé à ses pieds.
static func habiller(ennemi: Ennemi) -> void:
	if not est_elite(ennemi):
		return
	ennemi.echelle_corps *= TAILLE
	ennemi.corps.scale = ennemi.echelle_corps
	if ennemi.modele_anime != null:
		ennemi.modele_anime.echelle_normale *= TAILLE
		ennemi.modele_anime.scale = ennemi.modele_anime.echelle_normale
		ennemi.modele_anime.faire_briller(COULEUR, FORCE_LUEUR)
	else:
		ennemi.materiau.emission_enabled = true
		ennemi.materiau.emission = COULEUR
		ennemi.materiau.emission_energy_multiplier = FORCE_LUEUR
	ennemi.add_child(_anneau())


# Un anneau plat (un tore aplati), doré, qui ne reçoit pas d'ombre ni de lumière.
static func _anneau() -> MeshInstance3D:
	var tore := TorusMesh.new()
	tore.inner_radius = RAYON_ANNEAU - EPAISSEUR_ANNEAU
	tore.outer_radius = RAYON_ANNEAU
	tore.rings = 32
	tore.ring_segments = 6
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.albedo_color = Color(COULEUR, 0.8)
	# Un matériau créé pendant le jeu : on le garde, pour ne pas recompiler son shader (à-coup).
	GardeMateriaux.garder(materiau)
	var anneau := MeshInstance3D.new()
	anneau.name = "AnneauElite"
	anneau.mesh = tore
	anneau.material_override = materiau
	anneau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anneau.scale = Vector3(TAILLE, 0.3, TAILLE)
	anneau.position = Vector3(0.0, HAUTEUR_ANNEAU, 0.0)
	return anneau
