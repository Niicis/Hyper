# orbe_eau.gd
# Une orbe d'eau posée au sol (élément Eau : elle apparaît tous les 5 coups d'eau).
# - Le joueur qui la ramasse est soigné.
# - Un ennemi qui la touche est blessé.
# Dans les deux cas, elle disparaît. Sinon, elle s'évapore au bout de quelques secondes,
# ou quand on change de salle (groupe « orbes »).
# Elle n'est active qu'une seconde après son apparition : pendant ce temps, elle grossit
# (elle est encore petite = on ne peut pas encore la prendre).
# Le Typhon mystique peut la « capturer » : elle tourne alors autour du joueur, sans pouvoir
# être ramassée, ni s'user, ni exploser, jusqu'à la fin du typhon.
class_name OrbeEau
extends Area3D

const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)

## Points de vie rendus au joueur qui la ramasse (8 avant l'étape 40, 4 avant l'étape 83,
## 2 avant l'étape 152). L'amélioration Ressac 2 en ajoute (Joueur.soin_orbes_en_plus).
@export var soin: float = 1.0
## Le coup reçu par l'ennemi qui la touche.
@export var attaque: Attaque
## Temps (s) avant qu'elle s'évapore (10 avant l'étape 56).
@export var duree_de_vie: float = 15.0
## Temps (s) avant qu'elle soit active (juste après son apparition).
@export var delai_armement: float = 1.0
## Sa taille à l'apparition (1 = sa taille normale, atteinte quand elle devient active).
@export var taille_depart: float = 0.4
## Pour son explosion (Torrent niv. 3) : le statut dont elle lance les gouttes (le Mouillé).
@export var statut_eclats: Statut

# Le joueur qui l'a créée (les ennemis blessés lui rapportent l'expérience...).
var lanceur: Node3D = null
var temps: float = 0.0
# Vrai pendant qu'un Typhon mystique la fait tourner : c'est lui qui la déplace et qui frappe
# avec elle. Elle est alors indestructible et ne s'évapore pas.
var capturee: bool = false

@onready var forme: Node3D = $Forme


func _ready() -> void:
	add_to_group(&"orbes")
	forme.scale = Vector3.ONE * taille_depart


func _physics_process(delta: float) -> void:
	if capturee:
		# Son temps de vie ne s'écoule pas ; elle est à sa taille normale, un peu plus haute.
		forme.scale = Vector3.ONE
		forme.position.y = 0.8
		return
	temps += delta
	# Elle flotte doucement de haut en bas.
	forme.position.y = 0.6 + sin(temps * 3.0) * 0.1
	if temps >= duree_de_vie:
		queue_free()
		return
	if temps < delai_armement:
		# Pas encore active : elle grossit jusqu'à sa taille normale.
		forme.scale = Vector3.ONE * lerpf(taille_depart, 1.0, temps / delai_armement)
		return
	forme.scale = Vector3.ONE
	for corps in get_overlapping_bodies():
		if corps is Joueur and not (corps as Joueur).est_mort:
			_soigner(corps as Joueur)
			return
		if corps is Ennemi and corps.is_in_group(&"ennemis"):
			_blesser(corps as Ennemi)
			return


func _soigner(joueur: Joueur) -> void:
	var rendu := joueur.soigner(soin + joueur.soin_orbes_en_plus)
	Exploits.ajouter("orbes_eau_ramassees")
	Exploits.ajouter("soins_orbes_eau", rendu)
	if rendu > 0.0:
		ChiffreDegats.afficher(joueur, rendu, COULEUR_SOIN)
	queue_free()


func _blesser(ennemi: Ennemi) -> void:
	if attaque != null:
		var source: Node3D = lanceur if is_instance_valid(lanceur) else null
		var coup := attaque.creer_coup(source, ennemi.global_position - global_position)
		# Un coup du joueur (partie -1 : ni l'arme ni un sort) : ses bonus et objets comptent.
		if source is Joueur:
			(source as Joueur).preparer_coup(coup, -1, 0)
		ennemi.recevoir_coup(coup)
	queue_free()


# Le Typhon mystique la prend : elle devient aussitôt active (si elle grossissait encore).
func capturer() -> void:
	capturee = true
	temps = maxf(temps, delai_armement)


# Fin du Typhon mystique : elle reprend sa vie normale, là où elle se trouve.
func liberer() -> void:
	capturee = false


# Elle explose (Torrent niv. 3) : « nombre » gouttes partent vers les ennemis les plus proches,
# puis elle disparaît.
func exploser(nombre: int) -> void:
	# Prise dans un Typhon mystique : indestructible, elle n'explose pas.
	if capturee:
		return
	var ok := statut_eclats != null and statut_eclats.scene_eclatement != null
	if not ok or statut_eclats.attaque_eclatement == null:
		queue_free()
		return
	var ennemis := get_tree().get_nodes_in_group(&"ennemis")
	# Du plus proche au plus lointain.
	ennemis.sort_custom(_plus_proche)
	for i in nombre:
		var goutte := statut_eclats.scene_eclatement.instantiate() as ProjectileChercheur
		goutte.attaque = statut_eclats.attaque_eclatement
		goutte.source = lanceur if is_instance_valid(lanceur) else null
		goutte.groupe_cibles = &"ennemis"
		goutte.delai = statut_eclats.delai_eclatement
		if not ennemis.is_empty():
			goutte.cible = ennemis[i % ennemis.size()] as Node3D
		get_parent().add_child(goutte)
		var angle := TAU * i / float(nombre)
		goutte.global_position = global_position + Vector3(cos(angle) * 0.5, 1.0, sin(angle) * 0.5)
		goutte.reset_physics_interpolation()
	queue_free()


func _plus_proche(a: Node, b: Node) -> bool:
	var distance_a := (a as Node3D).global_position.distance_to(global_position)
	var distance_b := (b as Node3D).global_position.distance_to(global_position)
	return distance_a < distance_b
