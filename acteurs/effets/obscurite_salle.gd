# obscurite_salle.gd
# Assombrir la salle, puis lui rendre sa lumière (étape 252, la Dame aux Cierges).
# On baisse le soleil (DirectionalLight3D) et la lumière ambiante de l'environnement du lieu
# (WorldEnvironment), en douceur. Les valeurs d'avant sont gardées sur chaque objet (set_meta) :
# eclaircir() les remet. Les torches du décor, elles, restent allumées.
# « static » : on l'appelle sur la classe (ObscuriteSalle.assombrir(self, 0.12, 1.5)).
class_name ObscuriteSalle
extends RefCounted

# Ce qu'on assombrit : [type de nœud, propriété du nœud ou de son environnement].
const REGLAGES: Array[Array] = [
	["DirectionalLight3D", &"light_energy"],
	["WorldEnvironment", &"ambient_light_energy"],
	["WorldEnvironment", &"background_energy_multiplier"],
]
const PREFIXE_META: String = "avant_obscurite_"


# Toutes ces lumières passent à « part » de leur force (0,12 = 12 %) en « duree » secondes.
static func assombrir(noeud: Node, part: float, duree: float) -> void:
	for cible in _cibles(noeud):
		var objet := cible[0] as Object
		var propriete := cible[1] as StringName
		var cle := StringName(PREFIXE_META + propriete)
		if not objet.has_meta(cle):
			objet.set_meta(cle, objet.get(propriete))
		_aller_vers(noeud, objet, propriete, float(objet.get_meta(cle)) * part, duree)


# Elles retrouvent leur force d'avant (tout de suite si « duree » vaut 0).
static func eclaircir(noeud: Node, duree: float) -> void:
	for cible in _cibles(noeud):
		var objet := cible[0] as Object
		var propriete := cible[1] as StringName
		var cle := StringName(PREFIXE_META + propriete)
		if objet.has_meta(cle):
			_aller_vers(noeud, objet, propriete, float(objet.get_meta(cle)), duree)
			objet.remove_meta(cle)


# La salle est-elle assombrie en ce moment ?
static func est_assombrie(noeud: Node) -> bool:
	for cible in _cibles(noeud):
		if (cible[0] as Object).has_meta(StringName(PREFIXE_META + (cible[1] as StringName))):
			return true
	return false


static func _aller_vers(noeud: Node, objet: Object, propriete: StringName, valeur: float,
		duree: float) -> void:
	if duree <= 0.0 or not noeud.is_inside_tree():
		objet.set(propriete, valeur)
		return
	var animation := noeud.get_tree().create_tween()
	animation.tween_property(objet, NodePath(propriete), valeur, duree)


# [objet, propriété] pour chaque soleil et chaque environnement du lieu.
static func _cibles(noeud: Node) -> Array[Array]:
	var cibles: Array[Array] = []
	if not noeud.is_inside_tree() or noeud.get_tree().current_scene == null:
		return cibles
	var scene := noeud.get_tree().current_scene
	for reglage in REGLAGES:
		for trouve in scene.find_children("*", str(reglage[0]), true, false):
			var objet: Object = trouve
			if trouve is WorldEnvironment:
				objet = (trouve as WorldEnvironment).environment
			if objet != null:
				cibles.append([objet, reglage[1]])
	return cibles
