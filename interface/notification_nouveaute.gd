# notification_nouveaute.gd
# Une notification discrète, en haut à droite de l'écran, quand un nouveau coup d'arme est
# débloqué, ou quand un exploit est réussi : le texte s'affiche quelques secondes, puis
# s'efface. Il reste ensuite une petite icône (« ⚔ ! » pour un coup, « 🏆 ! » pour un exploit)
# tant que la nouveauté n'a pas été vue dans le hub (maître d'armes, Collectionneuse).
# Ce nœud écoute lui-même la Progression et les Exploits : le HUD n'a rien à faire.
extends VBoxContainer

## Temps (s) pendant lequel le nom du coup reste affiché, puis durée du fondu.
const DUREE_AFFICHAGE: float = 3.0
const DUREE_FONDU: float = 0.6
const COULEUR: Color = Color(1.0, 0.85, 0.35)

var bandeau := Label.new()
var icone := Label.new()
var animation: Tween = null


func _ready() -> void:
	# Les touchers et les clics passent au travers (pas de bouton ici).
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preparer(bandeau, 18)
	_preparer(icone, 24)
	bandeau.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bandeau.visible = false
	Progression.coup_debloque.connect(_quand_coup_debloque)
	Progression.nouveautes_changees.connect(_mettre_a_jour_icone)
	Exploits.exploit_reussi.connect(_quand_exploit_reussi)
	Exploits.nouveautes_changees.connect(_mettre_a_jour_icone)
	_mettre_a_jour_icone()


func _preparer(etiquette: Label, taille: int) -> void:
	etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	etiquette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiquette.add_theme_font_size_override("font_size", taille)
	etiquette.add_theme_color_override("font_color", COULEUR)
	etiquette.add_theme_color_override("font_outline_color", Color.BLACK)
	etiquette.add_theme_constant_override("outline_size", 6)
	add_child(etiquette)


# Le nom du nouveau coup, qui s'efface doucement après quelques secondes.
func _quand_coup_debloque(_arme: Arme, attaque: Attaque) -> void:
	_montrer("Nouveau coup : %s" % attaque.nom)


# Un exploit réussi : ce qu'il rend achetable chez la Collectionneuse.
func _quand_exploit_reussi(exploit: Exploit) -> void:
	var contenu := Progression.collection.contenu_de_l_exploit(exploit)
	var nom := str(contenu.get("nom")) if contenu != null else ""
	_montrer("🏆 Exploit réussi !\n%s chez la Collectionneuse" % nom)


func _montrer(texte: String) -> void:
	if animation != null:
		animation.kill()
	bandeau.text = texte
	bandeau.modulate.a = 1.0
	bandeau.visible = true
	animation = create_tween()
	animation.tween_interval(DUREE_AFFICHAGE)
	animation.tween_property(bandeau, "modulate:a", 0.0, DUREE_FONDU)
	animation.tween_callback(bandeau.hide)


# L'icône reste tant qu'un coup débloqué n'a pas été vu chez le maître d'armes (⚔), ou
# qu'un exploit réussi n'a pas été vu chez la Collectionneuse (🏆).
func _mettre_a_jour_icone() -> void:
	var morceaux := PackedStringArray()
	if not Progression.nouveaux_coups().is_empty():
		morceaux.append("⚔ !")
	if not Exploits.nouveaux().is_empty():
		morceaux.append("🏆 !")
	icone.text = "   ".join(morceaux)
	icone.visible = not morceaux.is_empty()
