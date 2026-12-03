# particules_ambiance.gd
# Ce qui flotte dans l'air d'une salle : poussière dorée, flocons de neige, feux follets...
# Des particules (CPUParticles3D : de petites images qui naissent, bougent et s'effacent),
# réglées dans leur scène (niveaux/ambiances/). AmbianceMonde les adapte à chaque salle :
# elles apparaissent au-dessus de tout le sol, plus nombreuses dans une grande salle.
class_name ParticulesAmbiance
extends CPUParticles3D

## Nombre de particules pour 100 m² de sol.
@export_range(1.0, 200.0, 1.0) var densite: float = 20.0
## Elles apparaissent entre ces deux hauteurs au-dessus du sol (m).
@export var hauteur_min: float = 0.3
@export var hauteur_max: float = 3.0


# Règle la zone d'apparition et le nombre de particules pour ce sol (une boîte).
func adapter(sol: AABB) -> void:
	var dessus := sol.position.y + sol.size.y
	var milieu := sol.get_center()
	position = Vector3(milieu.x, dessus + (hauteur_min + hauteur_max) / 2.0, milieu.z)
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	var epaisseur := (hauteur_max - hauteur_min) / 2.0
	emission_box_extents = Vector3(sol.size.x / 2.0, epaisseur, sol.size.z / 2.0)
	# La boîte où elles sont visibles (plus grande que celle où elles naissent : elles bougent).
	var marge := Vector3(2.0, 3.0, 2.0)
	visibility_aabb = AABB(-emission_box_extents - marge, (emission_box_extents + marge) * 2.0)
	amount = clampi(roundi(densite * sol.size.x * sol.size.z / 100.0), 4, 400)
	# Déjà en place à l'entrée de la salle (comme si elles flottaient depuis longtemps).
	preprocess = lifetime
