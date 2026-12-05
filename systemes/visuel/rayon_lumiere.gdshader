// rayon_lumiere.gdshader
// Un rayon de lumière qui monte du sol (au-dessus du trésor de Midas), posé sur un cylindre
// ouvert : brillant en bas, il s'efface en montant, et sur les bords du cylindre (là où on
// le voit de côté). « blend_add » : sa couleur s'ajoute à ce qu'il y a derrière.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// La couleur du rayon (sa transparence = sa force) et la hauteur du cylindre (en mètres).
uniform vec4 couleur : source_color = vec4(1.0, 0.8, 0.35, 0.3);
uniform float hauteur = 4.0;

// 1 en bas du rayon, 0 en haut (calculé pour chaque sommet, puis mélangé entre eux).
varying float bas;

void vertex() {
	// Le cylindre est centré sur son milieu : VERTEX.y va de -hauteur/2 à +hauteur/2.
	bas = clamp(0.5 - VERTEX.y / hauteur, 0.0, 1.0);
}

void fragment() {
	// face = 1 quand on regarde la surface de face, 0 quand on la voit de côté (les bords).
	float face = abs(dot(NORMAL, VIEW));
	// Un léger scintillement qui monte le long du rayon.
	float scintille = 0.85 + 0.15 * sin(TIME * 2.5 + bas * 8.0);
	ALBEDO = couleur.rgb;
	ALPHA = couleur.a * bas * bas * face * face * scintille;
}
