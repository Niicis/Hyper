# carte_navigation.gd
# La « carte de navigation » d'un lieu (salle, bac à sable) : la surface où l'on peut
# marcher, calculée à partir du sol, des murs et des obstacles (piliers...).
# Les ennemis l'utilisent pour trouver un chemin vers le joueur en contournant les
# obstacles, au lieu de foncer tout droit dans un pilier (voir Ennemi.direction_vers).
# Elle se calcule toute seule à son arrivée dans la scène, à partir des formes de
# collision des StaticBody3D de son parent (et de leurs enfants).
class_name CarteNavigation
extends NavigationRegion3D

## Rayon d'un ennemi « moyen » : la carte garde cette distance avec les murs et les obstacles.
@export var rayon_ennemi: float = 0.5
## Hauteur d'un ennemi (les passages plus bas sont ignorés).
@export var hauteur_ennemi: float = 1.8


func _ready() -> void:
	var lieu := get_parent()
	if lieu == null:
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
