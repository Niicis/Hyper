# orbe_eau.gd
# Une orbe d'eau posée au sol (élément Eau : elle apparaît tous les 5 coups d'eau).
# - Le joueur qui la ramasse est soigné.
# - Un ennemi qui la touche est blessé.
# Dans les deux cas, elle disparaît. Sinon, elle s'évapore au bout de quelques secondes,
# ou quand on change de salle (groupe « orbes »).
# Elle n'est active qu'une seconde après son apparition : pendant ce temps, elle grossit
# (elle est encore petite = on ne peut pas encore la prendre).
class_name OrbeEau
extends Area3D

const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)

## Points de vie rendus au joueur qui la ramasse (8 avant l'étape 40).
@export var soin: float = 4.0
## Le coup reçu par l'ennemi qui la touche.
@export var attaque: Attaque
## Temps (s) avant qu'elle s'évapore (10 avant l'étape 56).
@export var duree_de_vie: float = 15.0
## Temps (s) avant qu'elle soit active (juste après son apparition).
@export var delai_armement: float = 1.0
## Sa taille à l'apparition (1 = sa taille normale, atteinte quand elle devient active).
@export var taille_depart: float = 0.4

# Le joueur qui l'a créée (les ennemis blessés lui rapportent l'expérience...).
var lanceur: Node3D = null
var temps: float = 0.0

@onready var forme: Node3D = $Forme


func _ready() -> void:
	add_to_group(&"orbes")
	forme.scale = Vector3.ONE * taille_depart


func _physics_process(delta: float) -> void:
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
	joueur.soigner(soin)
	ChiffreDegats.afficher(joueur, soin, COULEUR_SOIN)
	queue_free()


func _blesser(ennemi: Ennemi) -> void:
	if attaque != null:
		var source: Node3D = lanceur if is_instance_valid(lanceur) else null
		ennemi.recevoir_coup(attaque.creer_coup(source, ennemi.global_position - global_position))
	queue_free()
