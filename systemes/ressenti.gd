# ressenti.gd
# Autoload « Ressenti » : les petits effets qui donnent du poids aux coups (« game feel ») :
# - la MICRO-PAUSE : le jeu se fige une fraction de seconde quand un coup touche ;
# - le RALENTI : un instant au ralenti quand une salle est vidée (dernier ennemi, boss) ;
# - le TREMBLEMENT de l'écran (s'il est coché dans le menu Pause : Options.tremblement_ecran).
# (Le flash blanc des ennemis touchés est dans ennemi.gd.)
# Le temps du jeu est ralenti avec Engine.time_scale (1 = normal, 0,3 = trois fois plus lent).
# Les durées sont comptées en temps RÉEL (Time.get_ticks_msec), pas en temps du jeu.
extends Node

# Pendant une micro-pause, le jeu va 20 fois moins vite (presque figé).
const ECHELLE_MICRO_PAUSE: float = 0.05
# Depuis l'étape 106, la micro-pause et le tremblement dépendent des DÉGÂTS du coup :
# rien en dessous du seuil, puis de plus en plus fort jusqu'aux dégâts « très gros ».
# Coups du joueur sur un ennemi :
const DEGATS_SEUIL: float = 12.0
const DEGATS_TRES_GROS: float = 100.0
const MICRO_PAUSE_MAX: float = 0.07
const TREMBLEMENT_MAX: float = 0.35
# Coups reçus par le joueur :
const DEGATS_RECUS_SEUIL: float = 5.0
const DEGATS_RECUS_TRES_GROS: float = 45.0
const MICRO_PAUSE_RECUE_MAX: float = 0.06
const TREMBLEMENT_RECU_MAX: float = 0.45
# Pas deux micro-pauses à moins de 0,12 s d'écart (coups multiples, projectiles...).
const INTERVALLE_MICRO_PAUSES: int = 120
const TREMBLEMENT_EXPLOSION: float = 0.2
# Le ralenti de fin de salle : le jeu à 30 % de sa vitesse pendant 0,9 s.
const FACTEUR_RALENTI_FINAL: float = 0.3
const DUREE_RALENTI_FINAL: float = 0.9
# Touché très souvent (un rayon qui frappe 4 fois par seconde) : au plus un effet tous les 0,4 s.
const INTERVALLE_JOUEUR_TOUCHE: int = 400

# Les moments (en millisecondes, temps réel) où la micro-pause et le ralenti s'arrêtent.
var fin_micro_pause: int = 0
var fin_ralenti: int = 0
var facteur_ralenti: float = 1.0
var dernier_coup_recu: int = -100000
var derniere_micro_pause: int = -100000


func _ready() -> void:
	# Il continue de compter même quand le jeu est en pause (écran de choix...).
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	_appliquer()


# Un coup du joueur touche un ennemi : plus il fait de dégâts, plus le jeu se fige et plus
# l'écran tremble (rien pour les petits coups).
func quand_coup_porte(coup: Coup) -> void:
	var force := _force_selon_degats(coup.degats, DEGATS_SEUIL, DEGATS_TRES_GROS)
	# Certaines attaques secouent moins (ex. l'Éclair : Attaque.facteur_ressenti).
	if coup.attaque != null:
		force *= coup.attaque.facteur_ressenti
	if force <= 0.0:
		return
	_micro_pause_espacee(MICRO_PAUSE_MAX * force)
	secouer(TREMBLEMENT_MAX * force)


# Le joueur est touché : pareil, selon les dégâts reçus.
func quand_joueur_touche(degats: float) -> void:
	var maintenant := Time.get_ticks_msec()
	if maintenant - dernier_coup_recu < INTERVALLE_JOUEUR_TOUCHE:
		return
	dernier_coup_recu = maintenant
	var force := _force_selon_degats(degats, DEGATS_RECUS_SEUIL, DEGATS_RECUS_TRES_GROS)
	if force <= 0.0:
		return
	_micro_pause_espacee(MICRO_PAUSE_RECUE_MAX * force)
	secouer(TREMBLEMENT_RECU_MAX * force)


# De 0 (dégâts sous le seuil) à 1 (dégâts très gros ou plus).
func _force_selon_degats(degats: float, seuil: float, tres_gros: float) -> float:
	return clampf((degats - seuil) / (tres_gros - seuil), 0.0, 1.0)


func _micro_pause_espacee(duree: float) -> void:
	var maintenant := Time.get_ticks_msec()
	if maintenant - derniere_micro_pause < INTERVALLE_MICRO_PAUSES:
		return
	derniere_micro_pause = maintenant
	micro_pause(duree)


# Une explosion (boule de feu, kunai explosif...).
func quand_explosion() -> void:
	secouer(TREMBLEMENT_EXPLOSION)


# La salle est vidée (dernier ennemi, mini-boss ou boss vaincu).
func ralenti_final() -> void:
	ralenti(FACTEUR_RALENTI_FINAL, DUREE_RALENTI_FINAL)


func micro_pause(duree: float) -> void:
	fin_micro_pause = maxi(fin_micro_pause, Time.get_ticks_msec() + int(duree * 1000.0))
	_appliquer()


func ralenti(facteur: float, duree: float) -> void:
	facteur_ralenti = facteur
	fin_ralenti = maxi(fin_ralenti, Time.get_ticks_msec() + int(duree * 1000.0))
	_appliquer()


# Secoue la caméra (si l'option est cochée et si c'est une caméra qui sait trembler).
func secouer(force: float) -> void:
	if not Options.tremblement_ecran:
		return
	var camera := get_viewport().get_camera_3d()
	if camera is CameraSuiveuse:
		(camera as CameraSuiveuse).secouer(force)


# La vitesse du jeu : normale, ralentie, ou presque figée (la plus lente l'emporte).
func _appliquer() -> void:
	var maintenant := Time.get_ticks_msec()
	var echelle := 1.0
	if maintenant < fin_ralenti:
		echelle = facteur_ralenti
	if maintenant < fin_micro_pause:
		echelle = minf(echelle, ECHELLE_MICRO_PAUSE)
	Engine.time_scale = echelle
