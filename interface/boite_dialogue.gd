# boite_dialogue.gd
# Une boîte de dialogue simple : un titre, un message, et des boutons de choix.
# Utilisée par le Parieur (pierre-feuille-ciseaux) et par le trésor de Midas.
# montrer(titre, message, choix, rappel) : le jeu se met en pause et la boîte s'affiche ;
# quand on appuie sur un bouton, elle se ferme et « rappel » est appelé avec le numéro du
# choix (0 pour le premier). Le rappel peut aussitôt remontrer la boîte (étape suivante).
# Sur un écran étroit, la boîte est moins large et on peut la faire défiler du doigt.
class_name BoiteDialogue
extends CanvasLayer

# Largeur du contenu, au plus ; et la place prise par les marges (panneau + écran).
const LARGEUR_MAX: float = 560.0
const MARGES: float = 80.0

# La fonction à appeler quand un choix est fait.
var rappel: Callable = Callable()

@onready var boite: VBoxContainer = $Defilement/Centre/Panneau/Boite
@onready var titre: Label = $Defilement/Centre/Panneau/Boite/Titre
@onready var message: Label = $Defilement/Centre/Panneau/Boite/Message
@onready var liste_choix: VBoxContainer = $Defilement/Centre/Panneau/Boite/Choix


func _ready() -> void:
	visible = false


func montrer(
	texte_titre: String, texte_message: String, choix: PackedStringArray, quand_choisi: Callable
) -> void:
	rappel = quand_choisi
	boite.custom_minimum_size.x = minf(LARGEUR_MAX, Ecran.largeur() - MARGES)
	titre.text = texte_titre
	message.text = texte_message
	for ancien in liste_choix.get_children():
		liste_choix.remove_child(ancien)
		ancien.queue_free()
	for i in choix.size():
		var bouton := Button.new()
		bouton.text = choix[i]
		bouton.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bouton.custom_minimum_size = Vector2(0, 48)
		bouton.add_theme_font_size_override("font_size", 19)
		# bind() : le bouton saura quel numéro de choix il est.
		bouton.pressed.connect(_choisir.bind(i))
		liste_choix.add_child(bouton)
	if not Reseau.choix_sans_pause():
		get_tree().paused = true
	visible = true
	if liste_choix.get_child_count() > 0:
		(liste_choix.get_child(0) as Button).grab_focus.call_deferred()


# Un choix est fait : la boîte se ferme, puis on prévient qui l'a ouverte. Si elle n'a pas
# été remontrée entre-temps, le jeu reprend (à la fin de l'image, pour que l'appui sur le
# bouton ne déclenche rien d'autre).
func _choisir(index: int) -> void:
	visible = false
	var a_appeler := rappel
	rappel = Callable()
	if a_appeler.is_valid():
		a_appeler.call(index)
	if not visible:
		get_tree().set_deferred("paused", false)
