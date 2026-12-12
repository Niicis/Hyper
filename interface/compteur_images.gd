# compteur_images.gd
# Petit texte en haut à gauche : le nombre d'images par seconde et la plus longue image
# des dernières 0,5 s (en millisecondes). Une image de plus de 50 ms se sent : c'est un à-coup.
# 2e ligne (étape 257, pour comprendre un crash sur téléphone) : le nombre de nœuds du jeu, de
# dessins par image (« draw calls ») et la mémoire de la carte graphique (textures, formes).
# Visible seulement si l'option « Images par seconde » est cochée (menu Pause > Options).
class_name CompteurImages
extends Label

# Toutes les combien de secondes on met le texte à jour.
const INTERVALLE: float = 0.5

var images: int = 0
var pire_image_ms: float = 0.0
var debut_us: int = 0
var image_precedente_us: int = 0


func _ready() -> void:
	Options.options_changees.connect(_suivre_l_option)
	_suivre_l_option()


func _suivre_l_option() -> void:
	visible = Options.compteur_images
	set_process(visible)
	debut_us = Time.get_ticks_usec()
	image_precedente_us = debut_us
	images = 0
	pire_image_ms = 0.0


# On mesure en temps réel (Time) : le « delta » de _process ralentit avec Engine.time_scale
# (Ressenti).
func _process(_delta: float) -> void:
	var maintenant := Time.get_ticks_usec()
	pire_image_ms = maxf(pire_image_ms, (maintenant - image_precedente_us) / 1000.0)
	image_precedente_us = maintenant
	images += 1
	var ecoule := (maintenant - debut_us) / 1000000.0
	if ecoule < INTERVALLE:
		return
	text = "%d images/s · pire %d ms\n%d nœuds · %d dessins · %d Mo vidéo" % [
		roundi(images / ecoule), roundi(pire_image_ms),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
	]
	# Rouge si on a senti un à-coup, jaune si c'est juste un peu lent.
	if pire_image_ms > 50.0:
		modulate = Color(1, 0.4, 0.4)
	elif pire_image_ms > 25.0:
		modulate = Color(1, 0.9, 0.4)
	else:
		modulate = Color.WHITE
	debut_us = maintenant
	images = 0
	pire_image_ms = 0.0
