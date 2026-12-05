# rideau.gd
# Le « rideau » : un écran noir posé par-dessus tout le jeu (étape 211).
# - Entre deux salles, il se ferme (fondu au noir) le temps de construire la salle suivante,
#   puis se rouvre : on ne voit plus le petit arrêt pendant la construction.
# - À l'entrée d'un monde, il reste fermé avec « Chargement… » pendant le préchauffage
#   (voir GardeMateriaux.prechauffer) : les shaders se fabriquent à l'abri des regards.
# Tout est construit en code ; il est caché tant qu'on ne s'en sert pas.
class_name Rideau
extends CanvasLayer

# Au-dessus de toute l'interface du jeu.
const COUCHE: int = 90

var fond := ColorRect.new()
var texte := Label.new()
var fondu: Tween = null


func _init() -> void:
	layer = COUCHE
	visible = false
	# Le fondu continue même quand le jeu est en pause.
	process_mode = Node.PROCESS_MODE_ALWAYS
	fond.color = Color.BLACK
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Le rideau fermé arrête les clics (on ne clique pas « à travers »).
	fond.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fond)
	texte.text = "Chargement…"
	texte.theme_type_variation = &"SousTitre"
	texte.set_anchors_preset(Control.PRESET_FULL_RECT)
	texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texte.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texte.visible = false
	fond.add_child(texte)


# Ferme le rideau tout de suite (écran noir), avec ou sans le texte « Chargement… ».
func fermer_tout_de_suite(avec_texte: bool) -> void:
	_arreter_fondu()
	texte.visible = avec_texte
	fond.modulate.a = 1.0
	visible = true


# Ferme le rideau en « duree » secondes (fondu au noir).
# « await rideau.fermer(...) » attend qu'il soit tout noir.
func fermer(duree: float) -> void:
	_arreter_fondu()
	texte.visible = false
	visible = true
	fondu = _nouveau_fondu(1.0, duree)
	# Un minuteur plutôt que la fin du fondu : il se termine toujours, même si le fondu
	# est arrêté entre-temps (sinon, celui qui attend resterait bloqué).
	await get_tree().create_timer(duree, true, false, true).timeout


# Rouvre le rideau en « duree » secondes (le noir s'efface), puis le cache.
func ouvrir(duree: float) -> void:
	_arreter_fondu()
	fondu = _nouveau_fondu(0.0, duree)
	fondu.tween_callback(_cacher)


func _nouveau_fondu(opacite: float, duree: float) -> Tween:
	var tween := create_tween()
	# En temps réel : le ralenti du jeu (Ressenti) ne ralentit pas le rideau.
	tween.set_ignore_time_scale(true)
	tween.tween_property(fond, "modulate:a", opacite, maxf(duree, 0.01))
	return tween


func _arreter_fondu() -> void:
	if fondu != null and fondu.is_valid():
		fondu.kill()
	fondu = null


func _cacher() -> void:
	visible = false
	texte.visible = false
