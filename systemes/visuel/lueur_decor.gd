# lueur_decor.gd
# Une flamme du décor qui éclaire (torche, bougies, lanterne), posée par ConstructeurDecor :
# - un halo doux autour de la flamme (une image ronde, toujours tournée vers la caméra) ;
# - une tache de lumière au sol, sous la flamme (une image ronde posée à plat) ;
# - pour quelques flammes, une vraie lumière (OmniLight3D) qui éclaire aussi le héros,
#   les ennemis et les murs. Elle coûte cher à dessiner : l'option « Lumières des torches »
#   du menu Pause peut l'éteindre (la tache au sol la remplace alors).
# Tout vacille doucement, comme une flamme.
class_name LueurDecor
extends Node3D

# L'image ronde (blanche au centre, transparente au bord) et les matériaux déjà faits,
# partagés par toutes les flammes.
static var _image_ronde: GradientTexture2D
static var _materiaux: Dictionary = {}

## Taille de la flamme (1 = une torche ; les bougies sont plus petites).
var taille: float = 1.0
var couleur := Color(1.0, 0.62, 0.32)
## Force et portée (m) de la vraie lumière d'une torche.
var energie: float = 2.0
var portee: float = 6.0
## Cette flamme a-t-elle une vraie lumière ?
var avec_lumiere: bool = false
## La direction (à plat) vers le centre de la salle, et la hauteur de la flamme au-dessus
## du sol : la tache de lumière tombe sous la flamme, un peu vers le centre.
var vers_le_centre := Vector3.BACK
var hauteur: float = 1.0

var halo: MeshInstance3D
var tache: MeshInstance3D
var lumiere: OmniLight3D
# Le vacillement : chaque flamme a son propre rythme (décalage au hasard).
var _temps: float = 0.0
var _decalage: float = 0.0


func _ready() -> void:
	_decalage = randf() * 100.0
	# Le halo : un carré toujours face à la caméra, dessiné par-dessus le reste.
	halo = MeshInstance3D.new()
	var carre := QuadMesh.new()
	carre.size = Vector2.ONE * 1.5 * taille
	halo.mesh = carre
	halo.material_override = _materiau(Color(couleur, 0.45), true)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	# La tache au sol : posée à plat juste au-dessus du sol, un peu vers le centre.
	tache = MeshInstance3D.new()
	var plaque := PlaneMesh.new()
	plaque.size = Vector2.ONE * 5.0 * taille
	tache.mesh = plaque
	tache.material_override = _materiau(Color(couleur, 0.3), false)
	tache.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var recul := clampf(hauteur * 0.6, 0.0, 1.2)
	tache.position = vers_le_centre * recul + Vector3.DOWN * (hauteur - 0.03)
	add_child(tache)
	if avec_lumiere:
		lumiere = OmniLight3D.new()
		lumiere.light_color = couleur
		lumiere.light_energy = energie * taille
		lumiere.omni_range = portee * taille
		# Atténuation 0 : la lumière garde sa force jusqu'au bord de sa portée, puis
		# s'efface doucement : une flaque de lumière nette, dans le style toon.
		lumiere.omni_attenuation = 0.0
		lumiere.light_specular = 0.0
		lumiere.shadow_enabled = false
		# Un peu devant la flamme : le mur juste derrière n'est pas brûlé de lumière.
		lumiere.position = vers_le_centre * 0.6
		add_child(lumiere)
	Options.options_changees.connect(_suivre_les_options)
	_suivre_les_options()


func _process(delta: float) -> void:
	# Trois vagues de rythmes différents : un vacillement irrégulier, comme une flamme.
	_temps += delta
	var t := _temps + _decalage
	var vague := sin(t * 7.3) * 0.5 + sin(t * 12.9 + 1.7) * 0.3 + sin(t * 23.1 + 4.2) * 0.2
	halo.scale = Vector3.ONE * (1.0 + vague * 0.07)
	tache.scale = Vector3.ONE * (1.0 + vague * 0.03)
	if lumiere != null:
		lumiere.light_energy = energie * taille * (1.0 + vague * 0.12)


# La vraie lumière suit l'option du menu Pause ; sans elle, la tache au sol la remplace.
func _suivre_les_options() -> void:
	var allumee := lumiere != null and Options.lumieres_torches
	if lumiere != null:
		lumiere.visible = allumee
	tache.visible = not allumee


# Un matériau qui ajoute de la lumière (mélange « ADD ») avec l'image ronde, sans ombrage.
# Le halo regarde toujours la caméra et passe devant le reste (comme un éblouissement).
static func _materiau(teinte: Color, est_halo: bool) -> StandardMaterial3D:
	var cle := "%s|%s" % [teinte, est_halo]
	if _materiaux.has(cle):
		return _materiaux[cle] as StandardMaterial3D
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	materiau.albedo_color = teinte
	materiau.albedo_texture = _image()
	materiau.disable_receive_shadows = true
	if est_halo:
		materiau.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		materiau.no_depth_test = true
	_materiaux[cle] = materiau
	return materiau


# L'image ronde : blanche au centre, de plus en plus transparente vers le bord.
static func _image() -> GradientTexture2D:
	if _image_ronde == null:
		var degrade := Gradient.new()
		degrade.set_color(0, Color(1, 1, 1, 1))
		degrade.set_color(1, Color(1, 1, 1, 0))
		degrade.add_point(0.3, Color(1, 1, 1, 0.45))
		_image_ronde = GradientTexture2D.new()
		_image_ronde.gradient = degrade
		_image_ronde.fill = GradientTexture2D.FILL_RADIAL
		_image_ronde.fill_from = Vector2(0.5, 0.5)
		_image_ronde.fill_to = Vector2(1.0, 0.5)
		_image_ronde.width = 64
		_image_ronde.height = 64
	return _image_ronde
