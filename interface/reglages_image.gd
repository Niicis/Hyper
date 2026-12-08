# reglages_image.gd
# Section « Image » de l'onglet Options du menu Pause (étape 245, demande du 08/12/2026) :
# un curseur pour la luminosité, un pour le contraste (de 50 % à 150 %), et un bouton
# « Par défaut » qui remet les deux à 100 %. Construite en code, comme la section Coop.
# Les valeurs sont gardées par l'autoload Options ; EnvironnementReglable les applique à l'image.
extends VBoxContainer

const MINIMUM: float = 0.5
const MAXIMUM: float = 1.5
const PAS: float = 0.05
# Hauteur d'un curseur : plus facile à attraper au doigt.
const HAUTEUR_CURSEUR: float = 36.0
const EXPLICATION: String = (
	"Baisse la luminosité si l'image est trop claire, et le contraste si les couleurs sont"
	+ " trop vives. 100 % = l'image normale du jeu."
)

var curseur_luminosite: HSlider = null
var curseur_contraste: HSlider = null
var valeur_luminosite: Label = null
var valeur_contraste: Label = null


func _ready() -> void:
	var titre := Label.new()
	titre.text = "Image"
	titre.theme_type_variation = &"Section"
	add_child(titre)
	valeur_luminosite = _ligne("Luminosité")
	curseur_luminosite = _curseur(Options.definir_luminosite)
	valeur_contraste = _ligne("Contraste")
	curseur_contraste = _curseur(Options.definir_contraste)
	var explication := Label.new()
	explication.text = EXPLICATION
	explication.theme_type_variation = &"Explication"
	explication.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(explication)
	var bouton := Button.new()
	bouton.text = "Par défaut"
	bouton.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bouton.pressed.connect(Options.remettre_image_par_defaut)
	add_child(bouton)
	Options.image_changee.connect(_afficher)
	_afficher()


# Une ligne « Luminosité ........ 100 % » : renvoie l'étiquette de la valeur.
func _ligne(nom: String) -> Label:
	var ligne := HBoxContainer.new()
	add_child(ligne)
	var etiquette := Label.new()
	etiquette.text = nom
	etiquette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(etiquette)
	var valeur := Label.new()
	ligne.add_child(valeur)
	return valeur


func _curseur(rappel: Callable) -> HSlider:
	var curseur := HSlider.new()
	curseur.min_value = MINIMUM
	curseur.max_value = MAXIMUM
	curseur.step = PAS
	curseur.custom_minimum_size.y = HAUTEUR_CURSEUR
	curseur.value_changed.connect(rappel)
	add_child(curseur)
	return curseur


# Remet les curseurs et les pourcentages sur les valeurs gardées (aussi après « Par défaut »).
func _afficher() -> void:
	curseur_luminosite.set_value_no_signal(Options.luminosite)
	curseur_contraste.set_value_no_signal(Options.contraste)
	valeur_luminosite.text = "%d %%" % roundi(Options.luminosite * 100.0)
	valeur_contraste.text = "%d %%" % roundi(Options.contraste * 100.0)
