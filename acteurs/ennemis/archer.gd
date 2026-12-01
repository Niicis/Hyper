# archer.gd
# Un archer : il garde ses distances. Trop près, il recule (sans foncer dans un mur) ;
# trop loin, ou caché par un pilier, il s'approche ; à bonne distance et s'il te voit,
# il vise (une ligne rouge s'affiche au sol) puis tire une flèche. Après chaque tir, il
# court se cacher derrière un mur ou un pilier proche, puis ressort (voir duree_abri).
# Fragile : il faut aller le chercher.
# Il hérite de l'ennemi de base et ne remplace que sa façon de se déplacer,
# de choisir son attaque et de frapper (tirer au lieu de toucher au corps à corps).
class_name Archer
extends Ennemi

## En dessous de cette distance, il recule.
@export var distance_min: float = 4.5
## Au-dessus de cette distance, il s'approche.
@export var distance_max: float = 9.0
## Temps (s) minimum entre deux tirs.
@export var recharge_tir: float = 1.5

var temps_avant_tir: float = 1.0


func _physics_process(delta: float) -> void:
	temps_avant_tir = maxf(temps_avant_tir - delta, 0.0)
	# super() : on exécute ensuite tout le comportement normal de l'ennemi.
	super(delta)


# Garde ses distances au lieu de foncer sur le joueur.
func _poursuivre(delta: float) -> Vector3:
	if cible == null:
		return Vector3.ZERO
	var vers_cible := cible.global_position - global_position
	vers_cible.y = 0.0
	var distance := vers_cible.length()
	_tourner_vers_cible(delta)
	var choix := _choisir_attaque(distance)
	if choix != null:
		attaque_en_cours = choix
		_changer_etat(Etat.PREPARATION)
		return Vector3.ZERO
	if temps_a_l_abri > 0.0:
		# Il vient de tirer : il se cache derrière un obstacle (voir Ennemi._commencer_abri).
		return _vitesse_vers_abri(delta)
	if distance < distance_min:
		# Il recule, en évitant les murs et les piliers.
		return _direction_de_fuite(cible.global_position) * vitesse
	if distance > distance_max or not _voit_la_cible():
		# Trop loin, ou un pilier le cache : il s'approche en contournant les obstacles.
		return direction_vers(cible.global_position, delta) * vitesse
	return Vector3.ZERO  # bonne distance : il attend de pouvoir tirer


# Il tire quand le joueur est à bonne distance et que son arc est prêt.
func _choisir_attaque(distance: float) -> Attaque:
	var bonne_distance := distance >= distance_min - 1.0 and distance <= distance_max + 1.0
	if attaque != null and bonne_distance and temps_avant_tir <= 0.0 and _voit_la_cible():
		return attaque
	return null


# Au moment où le coup part : la flèche est tirée.
func _debut_attaque_active() -> void:
	temps_avant_tir = recharge_tir
	if attaque_en_cours.scene_projectile == null:
		return
	var fleche := attaque_en_cours.scene_projectile.instantiate() as Projectile
	fleche.attaque = attaque_en_cours
	fleche.source = self
	fleche.direction = direction_regard()
	# On l'ajoute à la salle (pas à l'archer) : elle continue sa route s'il meurt.
	get_parent().add_child(fleche)
	fleche.global_position = global_position + Vector3(0.0, 1.1, 0.0) + direction_regard() * 0.6
	# Puis il ira se mettre à l'abri.
	_commencer_abri()


# Pas de coup au corps à corps : c'est la flèche qui touche.
func _toucher_les_cibles() -> void:
	pass
