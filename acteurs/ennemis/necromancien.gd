# necromancien.gd
# Le nécromancien (Crypte) : il n'attaque pas lui-même. Il garde ses distances (il fuit
# quand le joueur s'approche) et relève des squelettes, 2 au plus en même temps.
# Quand il est vaincu, ses squelettes s'effondrent : il faut l'abattre en premier.
class_name Necromancien
extends Ennemi

## Son « attaque » : relever des squelettes (sans dégâts ; sa préparation montre un cercle).
@export var attaque_invocation: Attaque
## La scène des squelettes qu'il relève.
@export var scene_squelette: PackedScene
## Au plus ce nombre de squelettes à lui en même temps.
@export var squelettes_max: int = 2
## Temps (s) entre deux invocations.
@export var recharge_invocation: float = 6.0
## Plus près que ça, il fuit ; plus loin que la distance idéale, il se rapproche.
@export var distance_fuite: float = 5.0
@export var distance_ideale: float = 9.0

var temps_avant_invocation: float = 1.5
# Ses squelettes sont dans un groupe à son nom (un nœud qui disparaît quitte ses groupes
# tout seul : le compte est toujours juste).
var groupe_squelettes: StringName = &""


func _ready() -> void:
	super()
	# get_instance_id() : un numéro unique pour chaque nœud du jeu.
	groupe_squelettes = StringName("squelettes_%d" % get_instance_id())


func _physics_process(delta: float) -> void:
	temps_avant_invocation = maxf(temps_avant_invocation - delta, 0.0)
	super(delta)


# Au lieu de foncer sur le joueur : il garde ses distances.
func _poursuivre(delta: float) -> Vector3:
	if cible == null:
		return Vector3.ZERO
	var vers_cible := cible.global_position - global_position
	vers_cible.y = 0.0
	_tourner_vers_cible(delta)
	var choix := _choisir_attaque(vers_cible.length())
	if choix != null:
		attaque_en_cours = choix
		_changer_etat(Etat.PREPARATION)
		return Vector3.ZERO
	var distance := vers_cible.length()
	if temps_a_l_abri > 0.0:
		# Il vient de relever ses squelettes : il se cache derrière un obstacle.
		return _vitesse_vers_abri(delta)
	if distance < distance_fuite:
		# Trop près : il recule (en continuant de regarder le joueur), sans foncer dans un mur.
		return _direction_de_fuite(cible.global_position) * vitesse
	if distance > distance_ideale:
		return direction_vers(cible.global_position, delta) * vitesse
	return Vector3.ZERO


# Sa seule « attaque » : relever des squelettes, s'il en manque et si c'est rechargé.
func _choisir_attaque(_distance: float) -> Attaque:
	if attaque_invocation == null or scene_squelette == null or temps_avant_invocation > 0.0:
		return null
	if _nombre_squelettes() >= squelettes_max:
		return null
	temps_avant_invocation = recharge_invocation
	return attaque_invocation


func _nombre_squelettes() -> int:
	return get_tree().get_nodes_in_group(groupe_squelettes).size()


# Au moment où l'invocation part : les squelettes sortent de terre à côté de lui.
func _debut_attaque_active() -> void:
	if attaque_en_cours != attaque_invocation:
		return
	var cote := global_transform.basis.x.normalized()
	var a_relever := squelettes_max - _nombre_squelettes()
	for i in a_relever:
		var squelette := scene_squelette.instantiate() as Ennemi
		# Comme les créatures des boss : pas d'Essence (on pourrait en gagner sans fin).
		squelette.essence_donnee = 0
		# Ni expérience (étape 65).
		squelette.experience_donnee = 0.0
		squelette.renforcer_vie(multiplicateur_vie_invocations)
		squelette.multiplicateur_degats = multiplicateur_degats
		squelette.add_to_group(groupe_squelettes)
		get_parent().add_child(squelette)
		var sens := 1.0 if i % 2 == 0 else -1.0
		squelette.global_position = _au_sol_le_plus_proche(global_position + cote * sens * 1.8)
		squelette.reset_physics_interpolation()
	ChiffreDegats.afficher_texte(self, "Relève-toi !", attaque_invocation.couleur)
	# Puis il va se mettre à l'abri (voir Ennemi._commencer_abri).
	_commencer_abri()


# Il ne frappe pas lui-même.
func _toucher_les_cibles() -> void:
	pass


# Vaincu : ses squelettes s'effondrent avec lui.
func _mourir() -> void:
	super()
	for noeud in get_tree().get_nodes_in_group(groupe_squelettes):
		var squelette := noeud as Ennemi
		if squelette != null:
			squelette.s_effondrer()
