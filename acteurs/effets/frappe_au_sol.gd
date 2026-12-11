# frappe_au_sol.gd
# Une frappe ANNONCÉE au sol (Volcan, étape 239) :
# - un disque se remplit au sol pendant « delai » secondes : c'est le signal pour s'écarter
#   (ou rouler : la roulade rend invulnérable) ;
# - puis tout ce qui est dessus est touché : le joueur et ses alliés (Buddy).
# C'est la base de l'explosion du Squelette calciné et des météores du Roi des cendres.
# « attente » : le disque n'apparaît qu'après ce temps (pour des frappes l'une après l'autre).
# Avec une « source » (l'ennemi qui l'a lancée), elle est dans le groupe de ses effets : elle
# disparaît s'il est vaincu (Ennemi._effacer_ses_effets), et ses dégâts suivent les siens
# (la difficulté de la salle). Sans source, ses dégâts sont multipliés par « multiplicateur ».
# Tout est fabriqué par le code : aucun fichier à importer.
class_name FrappeAuSol
extends Node3D

# Une cible est « dessus » si elle est à moins de rayon + cette marge (la moitié d'un corps).
const MARGE_CORPS: float = 0.3
# Les effets au sol que les coups du JOUEUR peuvent toucher (étape 254) : CombatJoueur appelle
# leur fonction frapper(attaque) (murs de glace de la Valseuse, mares de lave du Serpent).
const GROUPE_FRAPPABLES: StringName = &"frappables_au_sol"
# Les flammes de la frappe (les mêmes que l'impact de la boule de feu).
const SCENE_IMPACT: PackedScene = preload("res://acteurs/effets/sorts/impact_feu.tscn")

# Les formes des disques, PARTAGÉES par toutes les frappes de même rayon (étape 268 : en
# fabriquer deux nouvelles à chaque frappe ralentissait le jeu quand il en tombe beaucoup,
# comme la traînée de flammes de la Dame aux Cierges). Clé : le rayon (au centimètre).
static var _formes_disques: Dictionary = {}

## La frappe contre le joueur et ses alliés (ses dégâts, ses éléments).
var attaque: Attaque = null
## L'ennemi qui l'a lancée (null : personne, ou il a déjà disparu).
var source: Ennemi = null
## Sans source : multiplicateur des dégâts (celui de l'ennemi, la difficulté de la salle).
var multiplicateur: float = 1.0
var rayon: float = 2.5
var delai: float = 1.1
## Temps (s) avant que le disque n'apparaisse.
var attente: float = 0.0
## Vrai : le disque (vide) est déjà montré pendant l'attente, et se remplit ensuite (étape 261 :
## toute la ligne des dalles de l'Écho des Ruines s'annonce d'un coup).
var visible_pendant_attente: bool = false
var couleur: Color = Color(1.0, 0.45, 0.1)
## Faut-il secouer l'écran au moment de la frappe ?
var secousse: bool = true
## Temps (s) pour s'effacer après la frappe.
var duree_effacement: float = 0.35
## L'effet de la frappe (des flammes par défaut ; null = aucun). Une sous-classe peut le changer
## dans son _init() (ex. la poussière des dalles de l'Écho des Ruines, étape 251).
var scene_impact: PackedScene = SCENE_IMPACT

var temps: float = 0.0
var a_frappe: bool = false
var materiau_disque := StandardMaterial3D.new()
var materiau_remplissage := StandardMaterial3D.new()
var disque: MeshInstance3D = null
var remplissage: MeshInstance3D = null


func _ready() -> void:
	if source != null:
		add_to_group(Ennemi.GROUPE_EFFETS)
	for materiau: StandardMaterial3D in [materiau_disque, materiau_remplissage]:
		materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_disque.albedo_color = Color(couleur.darkened(0.2), 0.3)
	materiau_remplissage.albedo_color = Color(couleur, 0.5)
	disque = _creer_disque(0.03, materiau_disque)
	remplissage = _creer_disque(0.05, materiau_remplissage)
	remplissage.scale = Vector3(0.01, 1.0, 0.01)
	# Caché tant que l'attente n'est pas finie (sauf « visible_pendant_attente »).
	visible = attente <= 0.0 or visible_pendant_attente


func _physics_process(delta: float) -> void:
	temps += delta
	var ecoule := temps - attente
	if ecoule < 0.0:
		return
	visible = true
	if a_frappe:
		# Elle s'efface : de plus en plus transparente, un peu plus grande. (Un disque caché
		# par une sous-classe n'est plus retouché : changer un matériau à chaque image coûte.)
		var fin := clampf((ecoule - delai) / maxf(duree_effacement, 0.01), 0.0, 1.0)
		if remplissage.visible:
			materiau_remplissage.albedo_color.a = 0.85 * (1.0 - fin)
			remplissage.scale = Vector3.ONE * (1.0 + 0.3 * fin)
		if disque.visible:
			materiau_disque.albedo_color.a = 0.3 * (1.0 - fin)
		_pendant_l_effacement(fin)
		if fin >= 1.0:
			queue_free()
		return
	# Le disque intérieur grandit jusqu'à la frappe, et clignote de plus en plus vite.
	var avancement := clampf(ecoule / maxf(delai, 0.01), 0.0, 1.0)
	remplissage.scale = Vector3(avancement, 1.0, avancement)
	var clignotement := 0.5 + 0.5 * sin(ecoule * (8.0 + 20.0 * avancement))
	materiau_remplissage.albedo_color.a = 0.35 + 0.3 * clignotement
	_pendant_l_annonce(ecoule)
	if ecoule >= delai:
		_frapper()


# À remplacer : la teinte de l'effet de la frappe (transparent = ses couleurs d'origine).
func _teinte_impact() -> Color:
	return Color(0.0, 0.0, 0.0, 0.0)


# Coop (étape 251) : les réglages en plus d'une sous-classe, envoyés aux téléphones avec la
# copie de la frappe (Reseau recrée la même classe, puis appelle appliquer_reglages_coop()).
func reglages_coop() -> Dictionary:
	return {}


func appliquer_reglages_coop(_reglages: Dictionary) -> void:
	pass


# À remplacer : ce qui se passe pendant l'annonce (ex. le météore qui tombe du ciel).
# « ecoule » : le temps depuis l'apparition du disque.
func _pendant_l_annonce(_ecoule: float) -> void:
	pass


# À remplacer : ce qui se passe pendant l'effacement, après la frappe (ex. la colonne de feu
# d'un geyser). « fin » va de 0 (la frappe) à 1 (tout a disparu).
func _pendant_l_effacement(_fin: float) -> void:
	pass


# La frappe : des flammes, et le joueur et ses alliés qui sont dessus sont touchés.
func _frapper() -> void:
	a_frappe = true
	materiau_remplissage.albedo_color = Color(couleur.lightened(0.5), 0.85)
	if secousse:
		Ressenti.quand_explosion()
	if scene_impact != null:
		EffetPonctuel.creer(scene_impact, get_parent(), global_position, rayon, _teinte_impact())
	if attaque == null:
		return
	var lanceur: Ennemi = source if is_instance_valid(source) else null
	for groupe: StringName in [Ennemi.GROUPE_CIBLES, Ennemi.GROUPE_ALLIES]:
		for noeud in get_tree().get_nodes_in_group(groupe):
			var cible := noeud as Node3D
			if not _peut_toucher(cible):
				continue
			var coup := attaque.creer_coup(lanceur, _sens_vers(cible))
			# Avec un lanceur, le joueur applique lui-même son multiplicateur de dégâts.
			if lanceur == null:
				coup.degats *= multiplicateur
			cible.call("recevoir_coup", coup)


# Peut-elle toucher cette cible : sur le disque, et pas en roulade (ni intangible) ?
func _peut_toucher(cible: Node3D, marge: float = MARGE_CORPS) -> bool:
	if cible == null or not cible.has_method("recevoir_coup"):
		return false
	if cible.has_method("peut_etre_touche") and not cible.call("peut_etre_touche"):
		return false
	return _distance_a_plat(cible.global_position) <= rayon + marge


# La distance (vue de dessus, sans la hauteur) entre ce point et le centre de la frappe.
func _distance_a_plat(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


# La direction du recul : du centre de la frappe vers la cible.
func _sens_vers(cible: Node3D) -> Vector3:
	var sens := cible.global_position - global_position
	sens.y = 0.0
	return sens if sens.length() > 0.01 else Vector3.FORWARD


func _creer_disque(hauteur: float, materiau: Material) -> MeshInstance3D:
	var cle := snappedf(rayon, 0.01)
	var forme := _formes_disques.get(cle) as CylinderMesh
	if forme == null:
		forme = CylinderMesh.new()
		forme.top_radius = cle
		forme.bottom_radius = cle
		forme.height = 0.01
		# Un disque plat : 32 côtés suffisent (64 par défaut), et un seul anneau.
		forme.radial_segments = 32
		forme.rings = 1
		_formes_disques[cle] = forme
	var maillage := MeshInstance3D.new()
	maillage.mesh = forme
	maillage.material_override = materiau
	maillage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	maillage.position.y = hauteur
	add_child(maillage)
	return maillage
