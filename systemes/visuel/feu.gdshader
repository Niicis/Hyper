// feu.gdshader (étape 327)
// Du feu qui brille par lui-même (sans lumière ni ombre), pour la boule de feu et son explosion.
// - Couleur : le CENTRE (la partie tournée vers la caméra) est jaune presque blanc, les BORDS
//   orange puis rouge ; le long de « axe », le côté « froid » (bout des flammes) tire vers le rouge.
// - Mouvement : les sommets ondulent avec le temps, de plus en plus vers le côté froid
//   (les flammes dansent, la tête bouge à peine).
// Marche avec le rendu « Compatibility » du web (pas de texture, que des calculs simples).
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

// L'axe le long duquel la chaleur change (repère du modèle), et où il est chaud / froid.
uniform vec3 axe = vec3(0.0, 0.0, 1.0);
uniform float cote_chaud = 0.0;
uniform float cote_froid = 1.5;
// Ondulation des flammes (en mètres) et sa vitesse.
uniform float ondulation = 0.06;
uniform float vitesse = 7.0;
// Les couleurs, de la plus froide à la plus chaude.
uniform vec3 rouge : source_color = vec3(0.5, 0.04, 0.01);
uniform vec3 orange_fonce : source_color = vec3(0.9, 0.2, 0.02);
uniform vec3 orange_vif : source_color = vec3(1.0, 0.45, 0.04);
uniform vec3 jaune : source_color = vec3(1.0, 0.72, 0.15);
uniform vec3 jaune_pale : source_color = vec3(1.0, 0.9, 0.45);
uniform vec3 blanc_chaud : source_color = vec3(1.0, 1.0, 0.85);

varying float part_chaude;

void vertex() {
	float le_long = dot(VERTEX, axe);
	float froid = clamp((le_long - cote_chaud) / (cote_froid - cote_chaud), 0.0, 1.0);
	part_chaude = 1.0 - froid;
	float vague = TIME * vitesse + le_long * 4.0;
	vec3 cote = normalize(cross(axe, vec3(0.31, 0.83, 0.47)));
	vec3 autre = cross(axe, cote);
	VERTEX += (cote * sin(vague + VERTEX.x * 3.0) + autre * 0.7 * sin(vague * 1.3 + VERTEX.y * 5.0))
		* ondulation * froid;
}

// Les 6 couleurs placées comme dans l'aperçu Blender (0 ; 0,18 ; 0,36 ; 0,55 ; 0,72 ; 0,88).
vec3 couleur_de(float chaleur) {
	if (chaleur < 0.18) return mix(rouge, orange_fonce, chaleur / 0.18);
	if (chaleur < 0.36) return mix(orange_fonce, orange_vif, (chaleur - 0.18) / 0.18);
	if (chaleur < 0.55) return mix(orange_vif, jaune, (chaleur - 0.36) / 0.19);
	if (chaleur < 0.72) return mix(jaune, jaune_pale, (chaleur - 0.55) / 0.17);
	return mix(jaune_pale, blanc_chaud, clamp((chaleur - 0.72) / 0.16, 0.0, 1.0));
}

void fragment() {
	// 1 au centre (face à la caméra), 0 sur les bords.
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float chaleur = pow(face, 0.8) * mix(0.12, 1.0, part_chaude);
	ALBEDO = couleur_de(chaleur);
}
