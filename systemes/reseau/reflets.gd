# reflets.gd
# Coop (étape 322) : les « reflets ». Les effets durables d'un joueur (nuage de Kirin, Typhon
# mystique, épée de Damoclès, tornade de feu, zones au sol, rayon du Plasma) se voient chez les
# autres joueurs. Le téléphone du joueur décrit leurs formes 3D simples (sphère, cylindre,
# anneau..., avec leurs couleurs), puis envoie leur position 15 fois par seconde ; les autres
# affichent une copie qui bouge pareil, SANS aucun effet de jeu. Les éclairs (TraitLumineux) sont
# partagés à part : chaque éclair tracé est retracé. C'est un enfant de l'autoload Reseau («
# /root/Reseau/Reflets », même chemin partout pour les @rpc).
class_name RefletsReseau
extends Node

# Ses propriétés de matériau recopiées (le reste garde sa valeur par défaut).
const PROPRIETES_MATERIAU: Array[String] = [
	"albedo_color", "emission_enabled", "emission", "emission_energy_multiplier", "transparency",
	"shading_mode", "cull_mode", "billboard_mode", "no_depth_test", "blend_mode",
]

# Téléphone : nos effets (numéro -> nœud) et le nombre de formes déjà décrites pour chacun.
var mes_effets: Dictionary = {}
var formes_decrites: Dictionary = {}
# Téléphone : les reflets des effets des autres (« joueur:numéro » -> nœud) et leur dernière
# nouvelle.
var reflets: Dictionary = {}
var nouvelles: Dictionary = {}
# Vrai pendant qu'on retrace l'éclair d'un autre (pour ne pas le renvoyer).
var copie_en_cours: bool = false


func _ready() -> void:
	get_tree().node_added.connect(_noeud_ajoute)


static func _est_un_effet(noeud: Node) -> bool:
	# (Le cercle d'apparition : seulement celui de Buddy ; ceux des ennemis existent déjà chez chacun.)
	var cercle_de_buddy := noeud is CercleApparition and noeud.get_parent() is Buddy
	return noeud is NuageKirin or noeud is TyphonMystique or noeud is EpeeDamocles \
		or noeud is TornadeFeu or noeud is ZoneElement or noeud is RayonPlasma \
		or noeud is DisqueExplosion or noeud is EtatSupersub or cercle_de_buddy


func _noeud_ajoute(noeud: Node) -> void:
	if Reseau.est_connecte() and _est_un_effet(noeud) and not noeud.has_meta(&"reflet"):
		mes_effets[noeud.get_instance_id()] = noeud


# --- Téléphone qui possède les effets : description puis positions -------------------------

func envoyer() -> void:
	var lieu := Reseau._lieu()
	for numero: int in mes_effets.keys():
		var effet: Variant = mes_effets[numero]
		if not is_instance_valid(effet) or not (effet as Node).is_inside_tree():
			mes_effets.erase(numero)
			formes_decrites.erase(numero)
			_fin.rpc(numero)
			continue
		var formes := _formes(effet as Node)
		if int(formes_decrites.get(numero, -1)) != formes.size():
			formes_decrites[numero] = formes.size()
			_description.rpc(lieu, numero, _decrire(formes))
		var etat: Array = []
		for forme in formes:
			var mesh_instance := forme as MeshInstance3D
			etat.append([mesh_instance.global_transform, mesh_instance.is_visible_in_tree(),
					_couleur(mesh_instance)])
		_positions.rpc(lieu, numero, etat)
	_nettoyer()


# Les formes simples d'un effet (les maillages faits en code : sphère, cylindre, boîte...).
func _formes(effet: Node) -> Array[Node]:
	var formes: Array[Node] = []
	var candidats: Array[Node] = effet.find_children("*", "MeshInstance3D", true, false)
	if effet is MeshInstance3D:
		candidats.push_front(effet)
	for noeud in candidats:
		var mesh_instance := noeud as MeshInstance3D
		if mesh_instance.mesh is PrimitiveMesh:
			formes.append(mesh_instance)
	return formes


func _decrire(formes: Array[Node]) -> Array:
	var description: Array = []
	for noeud in formes:
		var mesh_instance := noeud as MeshInstance3D
		var proprietes := {}
		for propriete in mesh_instance.mesh.get_property_list():
			var nom: String = propriete["name"]
			var type: int = propriete["type"]
			var stockee := int(propriete["usage"]) & PROPERTY_USAGE_STORAGE != 0
			if stockee and type != TYPE_OBJECT and nom != "resource_name" and nom != "resource_path":
				proprietes[nom] = mesh_instance.mesh.get(nom)
		var materiau := {}
		var vrai := _materiau(mesh_instance)
		if vrai != null:
			for nom in PROPRIETES_MATERIAU:
				materiau[nom] = vrai.get(nom)
		description.append([mesh_instance.mesh.get_class(), proprietes, materiau])
	return description


static func _materiau(mesh_instance: MeshInstance3D) -> BaseMaterial3D:
	var materiau := mesh_instance.material_override as BaseMaterial3D
	if materiau == null and mesh_instance.mesh is PrimitiveMesh:
		materiau = (mesh_instance.mesh as PrimitiveMesh).material as BaseMaterial3D
	if materiau == null:
		materiau = mesh_instance.get_surface_override_material(0) as BaseMaterial3D
	return materiau


static func _couleur(mesh_instance: MeshInstance3D) -> Color:
	var materiau := _materiau(mesh_instance)
	return materiau.albedo_color if materiau != null else Color.WHITE


# --- Les autres téléphones : les reflets ----------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func _description(lieu: String, numero: int, description: Array) -> void:
	if multiplayer.is_server() or lieu != Reseau._lieu():
		return
	var cle := "%d:%d" % [multiplayer.get_remote_sender_id(), numero]
	if is_instance_valid(reflets.get(cle)):
		(reflets[cle] as Node).queue_free()
	var racine := Node3D.new()
	racine.name = "Reflet"
	racine.set_meta(&"reflet", true)
	for donnees: Array in description:
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.top_level = true
		var mesh := ClassDB.instantiate(str(donnees[0])) as PrimitiveMesh
		if mesh != null:
			var proprietes := donnees[1] as Dictionary
			for nom: String in proprietes.keys():
				mesh.set(nom, proprietes[nom])
			mesh_instance.mesh = mesh
		var materiau := StandardMaterial3D.new()
		var reglages := donnees[2] as Dictionary
		for nom: String in reglages.keys():
			materiau.set(nom, reglages[nom])
		mesh_instance.material_override = materiau
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		racine.add_child(mesh_instance)
	get_tree().current_scene.add_child(racine)
	reflets[cle] = racine
	nouvelles[cle] = Time.get_ticks_msec()


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _positions(lieu: String, numero: int, etat: Array) -> void:
	var cle := "%d:%d" % [multiplayer.get_remote_sender_id(), numero]
	var racine: Variant = reflets.get(cle)
	if multiplayer.is_server() or lieu != Reseau._lieu() or not is_instance_valid(racine):
		return
	nouvelles[cle] = Time.get_ticks_msec()
	var formes := (racine as Node).get_children()
	for i in mini(formes.size(), etat.size()):
		var mesh_instance := formes[i] as MeshInstance3D
		var donnees := etat[i] as Array
		mesh_instance.global_transform = donnees[0] as Transform3D
		mesh_instance.visible = bool(donnees[1])
		(mesh_instance.material_override as StandardMaterial3D).albedo_color = donnees[2] as Color


@rpc("any_peer", "call_remote", "reliable")
func _fin(numero: int) -> void:
	var cle := "%d:%d" % [multiplayer.get_remote_sender_id(), numero]
	if is_instance_valid(reflets.get(cle)):
		(reflets[cle] as Node).queue_free()
	reflets.erase(cle)


# Un reflet sans nouvelles depuis 1 s (autre salle, joueur parti) disparaît.
func _nettoyer() -> void:
	var maintenant := Time.get_ticks_msec()
	for cle: String in reflets.keys():
		if maintenant - int(nouvelles.get(cle, 0)) > 1000:
			if is_instance_valid(reflets[cle]):
				(reflets[cle] as Node).queue_free()
			reflets.erase(cle)


# --- Éclairs ----------------------------------------------------------------------------

## Appelé par TraitLumineux quand NOTRE jeu trace un trait (« sorte » : tracer, eclair,
## petit_eclair).
func partager_trait(sorte: String, depart: Vector3, arrivee: Vector3, couleur: Color) -> void:
	if Reseau.est_connecte() and not copie_en_cours:
		_trait.rpc(Reseau._lieu(), sorte, depart, arrivee, couleur)


@rpc("any_peer", "call_remote", "unreliable")
func _trait(lieu: String, sorte: String, depart: Vector3, arrivee: Vector3, couleur: Color) -> void:
	var scene := get_tree().current_scene
	if multiplayer.is_server() or lieu != Reseau._lieu() or scene == null:
		return
	copie_en_cours = true
	match sorte:
		"tracer":
			TraitLumineux.tracer(scene, depart, arrivee, couleur)
		"eclair":
			TraitLumineux.eclair(scene, depart, arrivee, couleur)
		_:
			TraitLumineux.petit_eclair(scene, depart, arrivee, couleur)
	copie_en_cours = false
