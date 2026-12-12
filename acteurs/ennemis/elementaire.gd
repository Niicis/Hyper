# elementaire.gd
# Un élémentaire : un ennemi lié à un élément (feu, foudre...).
# - Il est immunisé contre son élément (son statut ne lui fait rien).
# - Ses coups posent son élément sur le joueur.
# - Il prend la couleur de son élément et brille un peu.
# Une seule scène de base (elementaire.tscn) ; chaque variante (elementaire_feu.tscn...)
# est une « scène héritée » qui ne change que le réglage « Element » (et sa chevelure).
# Modèle (étape 327, choisi par Nicolas) : un corps de roche qui flotte, sans jambes (une queue
# d'énergie), un cœur lumineux, deux poings qui flottent à part et frappent, et une chevelure de
# son élément (flammes, éclairs). Formes faites par outils/modeles/construire_effets.py.
class_name Elementaire
extends Ennemi

## L'élément de cet élémentaire.
@export var element: Element
## Sa chevelure (forme de modeles/effets/), aux couleurs de son élément ; vide = pas de chevelure.
@export var cheveux: Mesh

# Le temps qui passe (il flotte), et la place de repos de chaque poing.
var temps_visuel: float = 0.0
var places_poings: Array[Vector3] = []

@onready var poings: Array[Node3D] = [$Corps/PoingGauche, $Corps/PoingDroit]


func _ready() -> void:
	# super() : d'abord tout ce que fait l'ennemi de base à son arrivée.
	super()
	temps_visuel = randf() * TAU
	for poing in poings:
		places_poings.append(poing.position)
		# Les poings sont de la même roche que le corps (même couleur, même transparence).
		(poing as MeshInstance3D).material_override = materiau
	($Corps/Cheveux as MeshInstance3D).mesh = cheveux
	if element == null:
		return
	# Sa propre copie de l'attaque, imprégnée de son élément.
	attaque = attaque.copier()
	var elements_attaque: Array[Element] = [element]
	attaque.elements = elements_attaque
	# Sa propre liste d'immunités (on ne modifie pas celle des autres).
	immunites = immunites.duplicate()
	if not element in immunites:
		immunites.append(element)
	couleur = element.couleur.darkened(0.35)
	materiau.emission_enabled = true
	materiau.emission = element.couleur
	materiau.emission_energy_multiplier = 0.5
	_habiller_l_energie(element.couleur)


# La queue, le cœur, les yeux et la chevelure brillent de la couleur de l'élément.
func _habiller_l_energie(teinte: Color) -> void:
	var energie := StandardMaterial3D.new()
	energie.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	energie.albedo_color = teinte.lightened(0.15)
	var vive := StandardMaterial3D.new()
	vive.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vive.albedo_color = teinte.lightened(0.6)
	for chemin: String in ["Corps/Queue", "Corps/Cheveux"]:
		(get_node(chemin) as MeshInstance3D).material_override = energie
	for chemin: String in ["Corps/Coeur", "Corps/Yeux/OeilGauche", "Corps/Yeux/OeilDroit"]:
		(get_node(chemin) as MeshInstance3D).material_override = vive


# Pur décor : il flotte de haut en bas ; ses poings flottent aussi, reculent pendant qu'il prépare
# son coup et partent en avant (vers -Z) quand il frappe.
func _process(delta: float) -> void:
	temps_visuel += delta
	corps.position.y = sin(temps_visuel * 2.0) * 0.1
	for i in poings.size():
		var voulue := places_poings[i] + Vector3(0.0, sin(temps_visuel * 2.6 + i * 1.7) * 0.06, 0.0)
		if etat == Etat.PREPARATION:
			voulue += Vector3(0.0, 0.1, 0.3)
		elif etat == Etat.ACTIVE:
			voulue += Vector3(-signf(places_poings[i].x) * 0.3, -0.1, -0.75)
		poings[i].position = poings[i].position.lerp(voulue, minf(1.0, delta * 14.0))
