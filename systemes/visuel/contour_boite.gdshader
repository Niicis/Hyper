// contour_boite.gdshader
// Le contour d'une boîte (mur, obstacle), en style toon : la boîte redessinée un peu plus
// grande, d'une seule couleur, en ne montrant que ses faces de derrière (cull_front).
// Seul le bord qui dépasse autour de la vraie boîte se voit.
shader_type spatial;
// unshaded : pas de lumière, la couleur reste franche ; cull_front : faces de derrière.
render_mode unshaded, cull_front;

// L'épaisseur du contour (en mètres) et sa couleur (réglées par StyleToon).
uniform float epaisseur = 0.06;
uniform vec4 couleur : source_color = vec4(0.07, 0.05, 0.1, 1.0);

void vertex() {
	// Une boîte est centrée sur son milieu : sign(VERTEX) dit vers quel coin va chaque
	// sommet (-1 ou +1 sur chaque axe). On pousse chaque sommet de « epaisseur » vers
	// son coin : la boîte grandit de la même épaisseur de chaque côté, sans trou aux coins.
	VERTEX += sign(VERTEX) * epaisseur;
}

void fragment() {
	ALBEDO = couleur.rgb;
}
