# vignette.gd
# La vignette : les bords de l'écran doucement assombris (d'une couleur), pour attirer
# l'œil vers le centre et donner de l'ambiance. Dessinée par-dessus le monde 3D, mais
# sous l'interface (couche -1). Réglée par l'ambiance du monde (AmbianceMonde).
class_name Vignette
extends CanvasLayer


# Règle la couleur et la force de la vignette (force 0 = pas de vignette).
# Le voile est cherché ICI, et pas dans une variable @onready : dans le hub, la Clairière
# appelle regler() AVANT que la vignette soit « prête » (Godot prépare les nœuds dans
# l'ordre de la scène, et la Clairière est au-dessus d'elle). Une variable @onready serait
# encore vide, et le jeu s'arrêtait sur une erreur quand on le lançait depuis l'éditeur.
func regler(couleur: Color, force: float) -> void:
	var voile := get_node_or_null(^"Voile") as ColorRect
	if voile == null:
		return
	var materiau := voile.material as ShaderMaterial
	if materiau == null:
		return
	materiau.set_shader_parameter(&"couleur", couleur)
	materiau.set_shader_parameter(&"force", force)
	voile.visible = force > 0.0
