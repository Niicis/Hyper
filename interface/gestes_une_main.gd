# gestes_une_main.gd
# Le contrôle à une main (étape 258, demande du 11/12/2026). Sans bouton Attaque ni bouton
# Roulade, un seul doigt fait tout, n'importe où sur l'écran (sauf sur les boutons qui restent :
# Spéciale, Sort, Parler et Pause) :
# - toucher puis lever le doigt -> une attaque (le coup suivant du combo) ;
# - rester appuyé sans bouger -> l'attaque chargée, qui part quand on lève le doigt ;
# - glisser le doigt -> le héros marche (le joystick apparaît là où le doigt s'est posé) ;
# - balayer (glisser vite puis lever d'un coup) -> une roulade dans ce sens.
# Pendant une attaque chargée, on peut glisser pour marcher : elle part au lever du doigt.
# Les « appuis » passent par les mêmes actions que les boutons (Input.action_press) : le reste
# du jeu ne voit aucune différence. Option « Contrôle à une main » du menu Pause (Options).
class_name GestesUneMain
extends RefCounted

## Le doigt doit bouger d'au moins tant de pixels pour que ce ne soit plus un simple toucher.
const SEUIL_GLISSE: float = 24.0
## Après tant de secondes sans bouger, le toucher devient une attaque chargée (glisser ensuite
## fait marcher sans l'annuler).
const DUREE_AVANT_CHARGE: float = 0.25
## Un balayage : le doigt levé au plus tant de secondes après s'être posé, après avoir parcouru
## au moins tant de pixels.
const DUREE_BALAYAGE_MAX: float = 0.3
const DISTANCE_BALAYAGE: float = 70.0
## Un appui bref (toucher = attaque, balayage = roulade) est relâché après tant d'images de
## physique : le jeu (qui lit les commandes en physique) doit l'avoir vu appuyé.
const IMAGES_APPUI_BREF: int = 2

## Le doigt a-t-il déjà fait un geste depuis le lancement du jeu ? (L'aide en bas de l'écran
## disparaît alors.)
static var deja_utilise: bool = false


# Un doigt posé sur l'écran, en dehors des boutons.
class Geste:
	var doigt: int
	var depart: Vector2
	var point: Vector2
	# Le moment où il s'est posé (secondes, temps réel : le jeu peut être ralenti).
	var debut: float
	# Il a bougé de plus que SEUIL_GLISSE : ce n'est plus un toucher.
	var glisse: bool = false
	# Il tient l'action « attaque » (attaque chargée en cours).
	var charge: bool = false

	func _init(p_doigt: int, p_point: Vector2) -> void:
		doigt = p_doigt
		depart = p_point
		point = p_point
		debut = GestesUneMain.maintenant()

	func duree() -> float:
		return GestesUneMain.maintenant() - debut


# Les commandes tactiles (le joystick, l'aide à la visée).
var commandes: CommandesTactiles
# Les doigts posés : numéro du doigt -> Geste.
var gestes: Dictionary = {}
# Les appuis brefs à relâcher : [action, numéro de l'image de physique où la relâcher].
var appuis_brefs: Array[Array] = []
# Une roulade a mis sa direction dans le joystick : on la retire avec l'appui de l'esquive.
var direction_a_retirer: bool = false


func _init(p_commandes: CommandesTactiles) -> void:
	commandes = p_commandes


static func maintenant() -> float:
	return Time.get_ticks_msec() / 1000.0


func poser(doigt: int, point: Vector2) -> void:
	gestes[doigt] = Geste.new(doigt, point)
	deja_utilise = true


func glisser(doigt: int, point: Vector2) -> void:
	var geste := gestes.get(doigt) as Geste
	if geste == null:
		return
	geste.point = point
	if not geste.glisse and point.distance_to(geste.depart) > SEUIL_GLISSE:
		geste.glisse = true
		# Le joystick apparaît là où le doigt s'est posé (s'il n'est pas déjà tenu par un autre).
		if commandes.doigt_joystick == -1:
			commandes.prendre_joystick(doigt, geste.depart)
	if commandes.doigt_joystick == doigt:
		commandes.bouger_pouce(point)


func lever(doigt: int) -> void:
	var geste := gestes.get(doigt) as Geste
	if geste == null:
		return
	gestes.erase(doigt)
	var tenait_le_joystick := commandes.doigt_joystick == doigt
	if tenait_le_joystick:
		commandes.lacher_joystick()
	if geste.charge:
		# L'attaque chargée part (ou un simple coup, si on n'a pas tenu assez longtemps).
		Input.action_release(&"attaque")
		return
	if not geste.glisse:
		# Un simple toucher : un coup du combo.
		commandes.viser_avant(&"attaque")
		_appui_bref(&"attaque")
		return
	var trajet := geste.point - geste.depart
	if geste.duree() <= DUREE_BALAYAGE_MAX and trajet.length() >= DISTANCE_BALAYAGE:
		# Un balayage : roulade dans ce sens (direction donnée par le joystick un instant).
		commandes.diriger(trajet.normalized())
		direction_a_retirer = true
		_appui_bref(&"esquive")


# Appelée à chaque image : les touchers tenus deviennent des attaques chargées, et les appuis
# brefs sont relâchés.
func mettre_a_jour() -> void:
	for geste: Geste in gestes.values():
		if geste.glisse or geste.charge or geste.duree() < DUREE_AVANT_CHARGE:
			continue
		if _attaque_tenue():
			continue
		geste.charge = true
		commandes.viser_avant(&"attaque")
		Input.action_press(&"attaque")
	var image := Engine.get_physics_frames()
	for appui in appuis_brefs.duplicate():
		if image < int(appui[1]):
			continue
		appuis_brefs.erase(appui)
		var action: StringName = appui[0]
		Input.action_release(action)
		if action == &"esquive" and direction_a_retirer:
			direction_a_retirer = false
			# On rend au joystick la direction d'un autre doigt qui le tiendrait, sinon rien.
			if commandes.doigt_joystick == -1:
				commandes.diriger(Vector2.ZERO)
			else:
				commandes.bouger_pouce(commandes.position_pouce)


func tout_relacher() -> void:
	for geste: Geste in gestes.values():
		if geste.charge:
			Input.action_release(&"attaque")
	gestes.clear()
	for appui in appuis_brefs:
		Input.action_release(appui[0] as StringName)
	appuis_brefs.clear()
	direction_a_retirer = false


func _appui_bref(action: StringName) -> void:
	Input.action_press(action)
	appuis_brefs.append([action, Engine.get_physics_frames() + IMAGES_APPUI_BREF])


# Un doigt tient déjà l'attaque (une seule attaque chargée à la fois).
func _attaque_tenue() -> bool:
	for geste: Geste in gestes.values():
		if geste.charge:
			return true
	return false
