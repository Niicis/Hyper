# ambiance_monde.gd
# L'ambiance lumineuse d'un monde : la couleur et la direction du soleil (ou de la lune),
# la couleur des zones à l'ombre, la brume, le halo autour de ce qui brille, les couleurs
# de l'image, la vignette (bords de l'écran assombris) et ce qui flotte dans l'air.
# La partie l'applique à l'entrée du monde (appliquer), puis à chaque salle (decorer).
# Pour changer l'ambiance d'un monde : ouvrir son fichier dans donnees/ambiances/.
class_name AmbianceMonde
extends Resource

@export_group("Soleil")
## Couleur et force de la lumière du soleil (ou de la lune).
@export var couleur_soleil: Color = Color(1, 1, 1)
@export_range(0.0, 3.0, 0.05) var energie_soleil: float = 1.0
## Hauteur du soleil au-dessus de l'horizon (degrés) : bas = longues ombres.
@export_range(10.0, 90.0, 1.0) var hauteur_soleil: float = 55.0
## D'où vient le soleil, vu de dessus (degrés) : négatif = de la gauche, positif = de la droite.
@export_range(-180.0, 180.0, 1.0) var direction_soleil: float = -35.0

@export_group("Ombres")
## La lumière des zones à l'ombre (la « lumière ambiante ») : sa couleur teinte les ombres.
@export var couleur_ombres: Color = Color(0.5, 0.55, 0.7)
@export_range(0.0, 2.0, 0.05) var energie_ombres: float = 0.6

@export_group("Brume")
@export var couleur_brume: Color = Color(0.7, 0.75, 0.8)
## Brume qui s'épaissit avec la distance (0 = aucune).
@export_range(0.0, 0.1, 0.001) var densite_brume: float = 0.0
## Brume au ras du sol (0 = aucune) : elle s'épaissit sous la hauteur_brume (m).
@export_range(0.0, 1.0, 0.01) var brume_au_sol: float = 0.0
@export_range(0.0, 5.0, 0.1) var hauteur_brume: float = 1.0

@export_group("Halo")
## Force du halo autour de ce qui brille (flammes, cristaux). 0 = pas de halo.
@export_range(0.0, 2.0, 0.05) var halo: float = 0.6
## Luminosité à partir de laquelle une chose a un halo (plus bas = plus de choses).
@export_range(0.5, 3.0, 0.05) var seuil_halo: float = 1.0

@export_group("Couleurs de l'image")
@export_range(0.5, 2.0, 0.05) var exposition: float = 1.0
@export_range(0.0, 2.0, 0.05) var saturation: float = 1.0
@export_range(0.5, 1.5, 0.05) var contraste: float = 1.0

@export_group("Vignette")
## Les bords de l'écran assombris, d'une couleur. Force 0 = pas de vignette.
@export var couleur_vignette: Color = Color(0, 0, 0)
@export_range(0.0, 1.0, 0.05) var force_vignette: float = 0.3

@export_group("Particules")
## Ce qui flotte dans l'air de chaque salle (poussière, neige, feux follets...).
## Une scène dont la racine est un ParticulesAmbiance. Vide = rien.
@export var particules: PackedScene


# Applique l'ambiance du monde : la lumière du lieu, le soleil et la vignette.
func appliquer(
	environnement: WorldEnvironment, soleil: DirectionalLight3D, vignette: Vignette
) -> void:
	if environnement != null and environnement.environment != null:
		environnement.environment = environnement_regle(environnement.environment)
	if soleil != null:
		soleil.light_color = couleur_soleil
		soleil.light_energy = energie_soleil
		# Tourné vers le bas de « hauteur_soleil » degrés, puis autour de la verticale.
		soleil.rotation_degrees = Vector3(-hauteur_soleil, direction_soleil, 0.0)
	if vignette != null:
		vignette.regler(couleur_vignette, force_vignette)


# Une copie de cet environnement (le ciel est gardé) avec les réglages de l'ambiance.
# Une copie : on ne modifie pas le fichier du monde, partagé.
func environnement_regle(source: Environment) -> Environment:
	var reglage := source.duplicate() as Environment
	# Les zones à l'ombre sont éclairées par une couleur choisie (et non par le ciel).
	reglage.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	reglage.ambient_light_color = couleur_ombres
	reglage.ambient_light_energy = energie_ombres
	reglage.fog_enabled = densite_brume > 0.0 or brume_au_sol > 0.0
	reglage.fog_light_color = couleur_brume
	reglage.fog_density = densite_brume
	reglage.fog_height = hauteur_brume
	reglage.fog_height_density = brume_au_sol
	# Le ciel visible derrière les murs prend la couleur de la brume : un fond uni.
	reglage.fog_sky_affect = 1.0
	# Le halo (« glow ») : ce qui est plus lumineux que le seuil déborde un peu autour.
	reglage.glow_enabled = halo > 0.0
	reglage.glow_intensity = halo
	reglage.glow_hdr_threshold = seuil_halo
	reglage.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	reglage.tonemap_exposure = exposition
	reglage.adjustment_enabled = true
	reglage.adjustment_saturation = saturation
	reglage.adjustment_contrast = contraste
	return reglage


# Pose ce qui flotte dans l'air de cette salle (avant son entrée dans la scène),
# sur toute la surface de son sol.
func decorer(salle: Node3D) -> void:
	if particules == null:
		return
	var sol := ConstructeurDecor.boite_du_sol(salle)
	if sol.size == Vector3.ZERO:
		return
	var nuee := particules.instantiate()
	var ambiance := nuee as ParticulesAmbiance
	if ambiance != null:
		ambiance.adapter(sol)
	salle.add_child(nuee)
