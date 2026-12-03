// vignette.gdshader
// Assombrit les bords de l'écran : rien au centre, de plus en plus vers les coins.
shader_type canvas_item;

// La couleur des bords, et la force de l'assombrissement dans les coins (0 à 1).
uniform vec4 couleur : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float force : hint_range(0.0, 1.0) = 0.3;
// Distance au centre (0 = centre, 1 = coin) où l'assombrissement commence.
uniform float debut : hint_range(0.0, 1.0) = 0.4;

void fragment() {
	// UV : (0, 0) en haut à gauche, (1, 1) en bas à droite.
	vec2 ecart = (UV - vec2(0.5)) * 2.0;
	float distance_centre = length(ecart) / sqrt(2.0);
	float part = smoothstep(debut, 1.0, distance_centre) * force;
	COLOR = vec4(couleur.rgb, part);
}
