# hud.gd
# L'interface affichée par-dessus le jeu (« HUD ») :
# - la barre de points de vie du joueur, en haut à gauche ;
# - l'aide des commandes, en bas à gauche ;
# - l'écran « Tu es mort » avec le bouton de retour au hub.
extends CanvasLayer

# Temps (s) entre la mort et l'apparition de l'écran (pour voir le personnage tomber).
const DELAI_ECRAN_MORT: float = 1.2

@onready var barre_vie: ProgressBar = $BarreVie
@onready var texte_vie: Label = $BarreVie/TexteVie
@onready var ecran_mort: Control = $EcranMort
@onready var bouton_hub: Button = $EcranMort/Centre/Boite/BoutonHub


func _ready() -> void:
	ecran_mort.visible = false
	bouton_hub.pressed.connect(_quand_bouton_hub_appuye)
	# call_deferred : on attend que toute la scène soit prête (le joueur compris)
	# avant d'aller chercher ses points de vie.
	_brancher_joueur.call_deferred()


func _brancher_joueur() -> void:
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if joueur == null:
		push_warning("HUD : aucun joueur trouvé dans la scène.")
		return
	var points_de_vie := joueur.points_de_vie
	# On écoute les signaux des points de vie du joueur.
	points_de_vie.points_changes.connect(_afficher_vie)
	points_de_vie.mort.connect(_quand_joueur_meurt)
	_afficher_vie(points_de_vie.actuels, points_de_vie.maximum)


func _afficher_vie(actuels: float, maximum: float) -> void:
	barre_vie.max_value = maximum
	barre_vie.value = actuels
	# « %d / %d » : les deux %d sont remplacés par les deux nombres du tableau.
	texte_vie.text = "%d / %d" % [roundi(actuels), roundi(maximum)]


func _quand_joueur_meurt() -> void:
	# « await » : on attend que le minuteur se termine avant de continuer.
	await get_tree().create_timer(DELAI_ECRAN_MORT).timeout
	# Pause : tout s'arrête, sauf ce HUD (réglé sur « Process > Mode : Always »).
	get_tree().paused = true
	ecran_mort.visible = true
	# Le bouton reçoit le « focus » : on peut le valider avec Entrée ou la manette.
	bouton_hub.grab_focus()


func _quand_bouton_hub_appuye() -> void:
	Jeu.aller_au_hub()
