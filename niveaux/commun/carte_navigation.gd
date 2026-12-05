# carte_navigation.gd
# La « carte de navigation » d'un lieu (salle, bac à sable) : la surface où l'on peut
# marcher, calculée à partir du sol, des murs et des obstacles (piliers...).
# Les ennemis l'utilisent pour trouver un chemin vers le joueur en contournant les
# obstacles, au lieu de foncer tout droit dans un pilier (voir Ennemi.direction_vers).
# Elle se calcule toute seule à son arrivée dans la scène, à partir des formes de
# collision des StaticBody3D de son parent (et de leurs enfants).
# Le calcul prend du temps : depuis l'étape 210, la carte d'un plan de salle est calculée
# une seule fois, puis gardée et réutilisée la prochaine fois qu'on tombe sur ce plan.
class_name CarteNavigation
extends NavigationRegion3D

# Les cartes déjà calculées : chemin du plan (fichier .tscn du lieu) -> NavigationMesh.
# « static » : partagé par toutes les cartes, et gardé pendant toute la séance de jeu.
static var cartes_calculees: Dictionary = {}

## Rayon d'un ennemi « moyen » : la carte garde cette distance avec les murs et les obstacles.
@export var rayon_ennemi: float = 0.5
## Hauteur d'un ennemi (les passages plus bas sont ignorés).
@export var hauteur_ennemi: float = 1.8


func _ready() -> void:
	var lieu := get_parent()
	if lieu == null:
		return
	# Ce plan a déjà sa carte ? On la reprend telle quelle. (Le lieu ne reçoit ses murs et
	# obstacles que de son fichier : même plan = même carte. Les portes, coffres et
	# personnages arrivent après ce calcul et n'en font pas partie.)
	var cle := "%s %.2f %.2f" % [lieu.scene_file_path, rayon_ennemi, hauteur_ennemi]
	var deja_la := not lieu.scene_file_path.is_empty() and cartes_calculees.has(cle)
	if deja_la:
		navigation_mesh = cartes_calculees[cle] as NavigationMesh
		return
	var maillage := NavigationMesh.new()
	# On lit les formes de collision des corps immobiles (sol, murs, piliers).
	maillage.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	maillage.agent_radius = rayon_ennemi
	maillage.agent_height = hauteur_ennemi
	maillage.agent_max_climb = 0.25
	# La taille des « cases » de la carte : la même que celle de la carte du monde (0,25 m).
	maillage.cell_size = 0.25
	maillage.cell_height = 0.25
	# 1. lire la géométrie du lieu ; 2. calculer la surface où l'on peut marcher.
	# (Tout se fait tout de suite, sans « thread » : la version web n'en a pas.)
	var geometrie := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(maillage, geometrie, lieu)
	NavigationServer3D.bake_from_source_geometry_data(maillage, geometrie)
	navigation_mesh = maillage
	if not lieu.scene_file_path.is_empty():
		cartes_calculees[cle] = maillage
