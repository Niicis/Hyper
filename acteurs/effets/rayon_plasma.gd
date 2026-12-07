# rayon_plasma.gd
# Le dessin du rayon d'énergie du Blaster (étape 223) : un long faisceau tout droit, jaune au
# centre et rouge sur les bords. Il jaillit d'un coup, brille un instant, puis s'amincit et
# s'efface. Fait en code (deux longues boîtes l'une dans l'autre) : aucun fichier à dessiner.
# RayonPlasma.creer(parent, depart, direction, longueur, largeur).
class_name RayonPlasma
extends Node3D

const COULEUR_COEUR: Color = Color(1.0, 0.95, 0.4)
const COULEUR_BORD: Color = Color(1.0, 0.22, 0.08)
## Le cœur jaune fait cette part de la largeur du rayon.
const PART_COEUR: float = 0.45
## Temps (s) : jaillir, rester plein, puis s'effacer.
const DUREE_JAILLIR: float = 0.06
const DUREE_PLEIN: float = 0.18
const DUREE_EFFACER: float = 0.4

var materiaux: Array[StandardMaterial3D] = []
var alphas: Array[float] = []


# Crée le rayon dans « parent » (la salle) : il part de « depart » vers « direction ».
static func creer(
	parent: Node, depart: Vector3, direction: Vector3, longueur: float, largeur: float
) -> RayonPlasma:
	var rayon := RayonPlasma.new()
	# Placé AVANT d'être ajouté : rien ne s'affiche ailleurs, même une image.
	rayon.top_level = true
	var devant := Vector3(direction.x, 0.0, direction.z).normalized()
	if devant.length() < 0.01:
		devant = Vector3.FORWARD
	# Le rayon regarde vers -Z (comme nos personnages) : -Z = « devant ».
	rayon.transform = Transform3D(Basis.looking_at(devant, Vector3.UP), depart)
	parent.add_child(rayon)
	rayon.construire(longueur, maxf(largeur, 0.3))
	return rayon


func construire(longueur: float, largeur: float) -> void:
	_ajouter_faisceau(longueur, largeur, COULEUR_BORD, 0.6)
	_ajouter_faisceau(longueur, largeur * PART_COEUR, COULEUR_COEUR, 0.95)
	# Il jaillit (fin puis large), brille, puis s'amincit en s'effaçant.
	scale = Vector3(0.2, 0.2, 1.0)
	var animation := create_tween()
	animation.tween_property(self, "scale", Vector3.ONE, DUREE_JAILLIR)
	animation.tween_interval(DUREE_PLEIN)
	animation.tween_property(self, "scale", Vector3(0.05, 0.05, 1.0), DUREE_EFFACER) \
		.set_ease(Tween.EASE_IN)
	animation.parallel().tween_method(_effacer, 1.0, 0.0, DUREE_EFFACER)
	animation.tween_callback(queue_free)


# Une longue boîte de cette largeur, de 0 à « longueur » devant (vers -Z).
func _ajouter_faisceau(longueur: float, largeur: float, couleur: Color, alpha: float) -> void:
	var boite := BoxMesh.new()
	boite.size = Vector3(largeur, largeur * 0.6, longueur)
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.albedo_color = Color(couleur, alpha)
	boite.material = materiau
	var faisceau := MeshInstance3D.new()
	faisceau.mesh = boite
	faisceau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	faisceau.position.z = -longueur / 2.0
	add_child(faisceau)
	materiaux.append(materiau)
	alphas.append(alpha)


# Rend le rayon plus transparent (1 = normal, 0 = invisible).
func _effacer(part: float) -> void:
	for i in materiaux.size():
		materiaux[i].albedo_color.a = alphas[i] * part
