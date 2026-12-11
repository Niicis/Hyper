# anneau_serpent.gd
# Un ANNEAU du corps d'un serpent de braise (Volcan, étape 254) : une boule de roche fendue de
# lave. Il ne pense pas et ne bouge pas tout seul : le CorpsSerpent de sa tête le pose sur la
# trace qu'elle laisse.
# On peut le frapper : le coup est transmis à la TÊTE, plus faible (le corps est solide, voir
# SerpentBraises.recevoir_coup_du_corps). Il ne perd jamais de vie lui-même, et les malus qu'on
# lui pose ne lui font rien.
# Il ne bloque pas le héros (on passe à travers le corps), mais il BRÛLE au contact (le
# CorpsSerpent s'en occupe) : il faut rouler pour le traverser sans mal.
# Sous la lave (sa tête a plongé), il ne peut être ni vu, ni touché.
# Coop : chaque anneau est un ennemi comme un autre pour les téléphones (sa position vient du
# serveur) ; sa taille, « sous terre » et « du petit » partent avec etat_special().
class_name AnneauSerpent
extends Ennemi

# Un anneau dont la place est plus bas que le sol de ce nombre de mètres est « sous terre ».
const PROFONDEUR_CACHE: float = 0.6
# Le rayon (m) d'un anneau de taille 1.
const RAYON_DE_BASE: float = 0.6
# On vérifie toutes les ... secondes qu'aucun héros ne bute contre lui.
const INTERVALLE_EXCEPTIONS: float = 1.0
# etat_special() : bit 0 = sous terre, bit 1 = anneau du Serpenteau, bits 2 à 5 = la taille.
const BIT_SOUS_TERRE: int = 0
const BIT_PETIT: int = 1
const DECALAGE_TAILLE: int = 2
const TAILLE_MIN: float = 0.3
const PAS_TAILLE: float = 0.05

## Sa taille (1 = normale) : les anneaux sont de plus en plus fins vers la queue.
var taille: float = 1.0
## Vrai pour un anneau du Serpenteau (le petit serpent né de la division).
var du_petit: bool = false
## La tête qui le mène (null sur un téléphone : il la cherche, voir _trouver_la_tete).
var tete: Ennemi = null
var sous_terre: bool = false
var taille_appliquee: float = 1.0
var temps_avant_exceptions: float = 0.0
var hauteur_corps_base: float = 0.0
var hauteur_collision_base: float = 0.0
var rayon_collision_base: float = RAYON_DE_BASE


func _ready() -> void:
	hauteur_corps_base = corps.position.y
	hauteur_collision_base = collision.position.y
	var forme := collision.shape as SphereShape3D
	if forme != null:
		rayon_collision_base = forme.radius
		# Chaque anneau a sa propre forme (sa taille peut changer).
		collision.shape = forme.duplicate()
	_appliquer_taille(taille)
	super()
	resistance_recul = 1.0
	# Il ne s'annonce pas, ni n'affiche de textes au-dessus de lui.
	statuts.textes_au_dessus = false


func _physics_process(delta: float) -> void:
	if miroir:
		super(delta)
		_laisser_passer_les_heros(delta)
		return
	# Sa tête a disparu (salle d'essai vidée...) : il disparaît aussi.
	if not is_instance_valid(tete) or tete.etat == Etat.MORT:
		s_effondrer()
		return
	temps_flash = maxf(temps_flash - delta, 0.0)
	recul = Vector3.ZERO
	poussee_joueur = Vector3.ZERO
	_laisser_passer_les_heros(delta)
	_mettre_a_jour_visuel()


func rayon() -> float:
	return RAYON_DE_BASE * taille


func mettre_sous_terre(cache: bool) -> void:
	if sous_terre == cache:
		return
	sous_terre = cache
	visible = not cache


# Un coup sur le corps : transmis à la tête (moins de dégâts, voir la tête).
func recevoir_coup(coup: Coup) -> void:
	if etat == Etat.MORT or sous_terre:
		return
	var maitre := _trouver_la_tete()
	if maitre == null or not maitre.has_method("recevoir_coup_du_corps"):
		return
	temps_flash = 0.12
	maitre.call("recevoir_coup_du_corps", coup)


# La roche ne brûle pas : les malus ne lui font rien.
func subir_degats_statut(_montant: float, _statut: Statut, _source: Node3D) -> void:
	pass


func peut_etre_touche() -> bool:
	return super() and not sous_terre


# Il s'effondre sans compter comme un ennemi vaincu (ni expérience, ni statistiques) : il
# n'est qu'un morceau du serpent.
func s_effondrer() -> void:
	if etat == Etat.MORT:
		return
	etat = Etat.MORT
	remove_from_group(&"ennemis")
	collision.set_deferred("disabled", true)
	var animation := create_tween()
	animation.tween_property(corps, "scale", echelle_corps * 0.01, 0.35)
	animation.tween_callback(queue_free)


func etat_special() -> int:
	var code := 0
	if sous_terre:
		code |= 1 << BIT_SOUS_TERRE
	if du_petit:
		code |= 1 << BIT_PETIT
	var cran := clampi(roundi((taille - TAILLE_MIN) / PAS_TAILLE), 0, 15)
	code |= cran << DECALAGE_TAILLE
	return code


func recevoir_etat_special(code: int) -> void:
	mettre_sous_terre((code & (1 << BIT_SOUS_TERRE)) != 0)
	du_petit = (code & (1 << BIT_PETIT)) != 0
	var nouvelle_taille := TAILLE_MIN + PAS_TAILLE * ((code >> DECALAGE_TAILLE) & 15)
	if absf(nouvelle_taille - taille_appliquee) > 0.01:
		taille = nouvelle_taille
		_appliquer_taille(taille)
		echelle_corps = corps.scale


# Le corps (la boule) et sa collision à sa taille, posés sur le sol.
func _appliquer_taille(nouvelle_taille: float) -> void:
	taille_appliquee = nouvelle_taille
	corps.scale = Vector3.ONE * nouvelle_taille
	corps.position.y = hauteur_corps_base * nouvelle_taille
	collision.position.y = hauteur_collision_base * nouvelle_taille
	var forme := collision.shape as SphereShape3D
	if forme != null:
		forme.radius = rayon_collision_base * nouvelle_taille


# Le héros passe à travers le corps (il s'y brûle, sauf en roulade) : aucun héros, aucun allié
# ne bute contre lui, ni sa propre tête.
func _laisser_passer_les_heros(delta: float) -> void:
	temps_avant_exceptions -= delta
	if temps_avant_exceptions > 0.0:
		return
	temps_avant_exceptions = INTERVALLE_EXCEPTIONS
	for groupe: StringName in [GROUPE_CIBLES, GROUPE_ALLIES]:
		for noeud in get_tree().get_nodes_in_group(groupe):
			var corps_heros := noeud as PhysicsBody3D
			if corps_heros != null:
				add_collision_exception_with(corps_heros)
	var maitre := _trouver_la_tete()
	if maitre != null:
		add_collision_exception_with(maitre)


# Sa tête : celle qui l'a créé (seul, serveur), sinon (téléphone) la tête du bon serpent la
# plus proche (cherchée à chaque fois : « du petit » arrive du serveur un peu après lui).
func _trouver_la_tete() -> Ennemi:
	if not miroir:
		return tete if is_instance_valid(tete) else null
	var meilleure: Ennemi = null
	var meilleure_distance := INF
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var candidate := noeud as Ennemi
		if candidate == null or not candidate.has_method("recevoir_coup_du_corps"):
			continue
		if bool(candidate.call("est_petit")) != du_petit:
			continue
		var distance := candidate.global_position.distance_to(global_position)
		if distance < meilleure_distance:
			meilleure = candidate
			meilleure_distance = distance
	return meilleure
