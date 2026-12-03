# vignette.gd
# La vignette : les bords de l'écran doucement assombris (d'une couleur), pour attirer
# l'œil vers le centre et donner de l'ambiance. Dessinée par-dessus le monde 3D, mais
# sous l'interface (couche -1). Réglée par l'ambiance du monde (AmbianceMonde).
class_name Vignette
extends CanvasLayer

@onready var voile: ColorRect = $Voile


# Règle la couleur et la force de la vignette (force 0 = pas de vignette).
func regler(couleur: Color, force: float) -> void:
	var materiau := voile.material as ShaderMaterial
	if materiau == null:
		return
	materiau.set_shader_parameter(&"couleur", couleur)
	materiau.set_shader_parameter(&"force", force)
	voile.visible = force > 0.0
