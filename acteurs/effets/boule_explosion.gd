# boule_explosion.gd (étape 327)
# La boule de feu d'une explosion (enfant d'un EffetPonctuel, ex. impact_feu.tscn) : elle gonfle
# d'un coup, reste un instant en bouillonnant (le shader de feu fait danser ses flammes), puis se
# résorbe. Sa taille suit celle de l'effet (rayon de l'explosion).
class_name BouleExplosion
extends MeshInstance3D

## Durée (s) : gonfle, reste, se résorbe.
@export var duree_gonfle: float = 0.12
@export var duree_reste: float = 0.35
@export var duree_resorbe: float = 0.4
## Taille de la boule (× l'échelle de la scène) pour un effet à sa taille de référence.
@export var taille: float = 1.0


func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var facteur := 1.0
	var effet := get_parent() as EffetPonctuel
	if effet != null and effet.taille > 0.0:
		facteur = effet.taille / maxf(effet.taille_reference, 0.01)
	var pleine := Vector3.ONE * taille * facteur
	scale = pleine * 0.15
	rotation.y = randf() * TAU  # chaque explosion est un peu différente
	var animation := create_tween()
	animation.tween_property(self, "scale", pleine * 1.1, duree_gonfle) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	animation.tween_property(self, "scale", pleine * Vector3(1.0, 1.15, 1.0), duree_reste)
	animation.tween_property(self, "scale", pleine * 0.05, duree_resorbe).set_ease(Tween.EASE_IN)
	animation.tween_callback(hide)
