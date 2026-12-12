# spectre.gd (étape 328)
# Le Spectre de la Crypte : un fantôme en robe à capuche (modèle de l'étape 327). Son corps est une
# seule forme : on l'anime en entier, comme une marionnette (pur décor, rien ne change au combat) :
# - il flotte et ondule doucement ;
# - quand il prépare son coup, il se CABRE (monte et se penche en arrière, griffes levées) ;
# - quand il frappe, il PLONGE en avant, penché vers sa cible.
class_name Spectre
extends Ennemi

# Hauteur de vol (m) et ondulation ; cabré : de combien il monte et se penche (radians).
const HAUTEUR_VOL: float = 0.12
const ONDULATION: float = 0.08
const MONTEE_CABRE: float = 0.3
const PENCHE_CABRE: float = 0.35
const PENCHE_PLONGEON: float = -0.55
const AVANCEE_PLONGEON: float = 0.5
# Vitesse à laquelle il rejoint sa pose (plus grand = plus vif).
const VIVACITE: float = 12.0

var temps_visuel: float = 0.0


func _ready() -> void:
	super()
	temps_visuel = randf() * TAU


func _process(delta: float) -> void:
	temps_visuel += delta
	var place := Vector3(0.0, HAUTEUR_VOL + sin(temps_visuel * 1.8) * ONDULATION, 0.0)
	var penche := sin(temps_visuel * 1.1) * 0.05
	if etat == Etat.PREPARATION:
		place.y += MONTEE_CABRE
		penche = PENCHE_CABRE
	elif etat == Etat.ACTIVE:
		place.z = -AVANCEE_PLONGEON  # l'avant d'un ennemi est vers -Z
		penche = PENCHE_PLONGEON
	var suivi := minf(1.0, delta * VIVACITE)
	corps.position = corps.position.lerp(place, suivi)
	corps.rotation.x = lerpf(corps.rotation.x, penche, suivi)
