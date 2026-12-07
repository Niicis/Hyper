# zone_trainee.gd
# Une traînée au sol en UN seul morceau (étape 227) : une longue bande droite, coupée là où il
# n'y a pas de sol (dans un mur, hors de la salle).
# Elle remplace la file de petites zones rondes que laissait le rayon du Blaster : une vingtaine
# de zones par rayon (chacune avec sa forme de collision, son dessin transparent et son calcul à
# chaque image), qui restaient 10 s et s'empilaient d'un rayon à l'autre : le jeu ralentissait.
# Elle fait tout comme une ZoneElement (élément posé sur les ennemis qui sont dessus, joueur
# prévenu, elle pâlit puis disparaît) : seule sa forme change.
# Son repère : X = en travers, Z = le long de la traînée (elle part de 0 vers +Z).
# À régler AVANT de l'ajouter : « largeur » et « troncons ».
class_name ZoneTrainee
extends ZoneElement

## Hauteur (m) de la zone qui touche les ennemis (comme une zone ronde).
const HAUTEUR: float = 1.6

# Réglés par celui qui crée la traînée, avant de l'ajouter.
var largeur: float = 1.6
# Les morceaux de la traînée : pour chacun, x = début et y = fin (m, le long de la traînée).
var troncons: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	# super() : ce que fait toute zone (groupe, matériau transparent de la couleur de l'élément).
	super()
	forme.mesh = _dessin_de_la_bande()
	_poser_les_collisions()


# Le dessin : un rectangle plat par morceau, tous dans UN seul dessin (un seul matériau).
func _dessin_de_la_bande() -> ArrayMesh:
	var points := PackedVector3Array()
	var normales := PackedVector3Array()
	var indices := PackedInt32Array()
	var demi := largeur * 0.5
	for troncon in troncons:
		var premier := points.size()
		points.append(Vector3(-demi, 0.0, troncon.x))
		points.append(Vector3(demi, 0.0, troncon.x))
		points.append(Vector3(demi, 0.0, troncon.y))
		points.append(Vector3(-demi, 0.0, troncon.y))
		for _i in 4:
			normales.append(Vector3.UP)
		# Deux triangles, dans le sens des aiguilles d'une montre vu d'en haut (la face visible).
		for decalage: int in [0, 1, 2, 0, 2, 3]:
			indices.append(premier + decalage)
	var donnees: Array = []
	donnees.resize(Mesh.ARRAY_MAX)
	donnees[Mesh.ARRAY_VERTEX] = points
	donnees[Mesh.ARRAY_NORMAL] = normales
	donnees[Mesh.ARRAY_INDEX] = indices
	var dessin := ArrayMesh.new()
	if not points.is_empty():
		dessin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, donnees)
	return dessin


# Une boîte de collision par morceau (la 1re reprend le nœud « Collision » de la scène).
func _poser_les_collisions() -> void:
	for index in troncons.size():
		var troncon := troncons[index]
		var boite := BoxShape3D.new()
		boite.size = Vector3(largeur, HAUTEUR, maxf(troncon.y - troncon.x, 0.1))
		var noeud := collision
		if index > 0:
			noeud = CollisionShape3D.new()
			add_child(noeud)
		noeud.shape = boite
		noeud.position = Vector3(0.0, HAUTEUR * 0.5, (troncon.x + troncon.y) * 0.5)


# La moitié de la largeur (une traînée n'a pas de vrai rayon).
func rayon() -> float:
	return largeur * 0.5


# Ce point est-il sur la traînée ? (vu de dessus : on ignore la hauteur)
func contient(point: Vector3) -> bool:
	var dans_le_repere := to_local(point)
	if absf(dans_le_repere.x) > largeur * 0.5:
		return false
	for troncon in troncons:
		if dans_le_repere.z >= troncon.x and dans_le_repere.z <= troncon.y:
			return true
	return false
