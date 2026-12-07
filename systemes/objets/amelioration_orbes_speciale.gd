# amelioration_orbes_speciale.gd
# Amélioration : chaque fois que la spéciale du joueur part (l'Estoc, la Potion...), des orbes
# apparaissent en cercle autour de lui.
# Exemple : « Source de Njord » (étape 229, demande du 07/12/2026) : 3 orbes d'eau. Elles sont
# comme toutes les orbes d'eau : le joueur les ramasse (soin), un ennemi qui les touche est
# blessé, et le Typhon mystique les fait tourner.
class_name AmeliorationOrbesSpeciale
extends Amelioration

## L'orbe qui apparaît (ex. l'orbe d'eau).
@export var scene_orbe: PackedScene
## Combien d'orbes, réparties en cercle autour du joueur.
@export var nombre_orbes: int = 3
## Distance (m) des orbes au joueur.
@export var distance: float = 1.6


func appliquer(joueur: Joueur) -> void:
	# super() : la carte est rangée avec les objets du joueur (inventaire).
	super(joueur)
	# Une seule fois par joueur (le bac à sable peut redonner la carte).
	var cle := StringName("orbes_speciale_" + resource_path.get_file().get_basename())
	if joueur.has_meta(cle):
		return
	joueur.set_meta(cle, true)
	# Le signal « frappe_lancee » part quand un coup de l'arme commence vraiment (après sa
	# préparation). bind(joueur) : le joueur est ajouté aux valeurs envoyées par le signal.
	joueur.combat.frappe_lancee.connect(_quand_frappe.bind(joueur))


func _quand_frappe(_attaque: Attaque, partie: int, _numero: int, joueur: Joueur) -> void:
	if partie != Arme.Partie.SPECIALE or scene_orbe == null or not is_instance_valid(joueur):
		return
	var carte := joueur.get_world_3d().navigation_map
	var a_une_carte := NavigationServer3D.map_get_iteration_id(carte) > 0
	# Un angle de départ au hasard, puis les orbes régulièrement autour du joueur.
	var depart := randf() * TAU
	for i in nombre_orbes:
		var angle := depart + TAU * i / float(maxi(nombre_orbes, 1))
		var point := joueur.global_position + Vector3(cos(angle), 0.0, sin(angle)) * distance
		# Pas dans un mur : le point le plus proche où l'on peut marcher.
		if a_une_carte:
			point = NavigationServer3D.map_get_closest_point(carte, point)
		var orbe := scene_orbe.instantiate() as Node3D
		orbe.set("lanceur", joueur)
		joueur.get_parent().add_child(orbe)
		orbe.global_position = Vector3(point.x, 0.0, point.z)
