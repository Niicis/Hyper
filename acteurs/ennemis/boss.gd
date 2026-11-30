# boss.gd
# Le mini-boss de fin de partie. Il « hérite » de l'ennemi de base
# (extends Ennemi) : il poursuit, prépare, frappe, porte des statuts... comme lui.
# Ce qui change, c'est qu'il a plusieurs attaques et qu'il choisit selon la distance :
# - proche : un balayage circulaire tout autour de lui ;
# - loin : une charge en ligne droite (avec un temps de recharge entre deux charges).
# À la moitié de sa vie, il S'ÉNERVE (sa seconde phase) : il change de couleur, va et
# frappe plus vite, et gagne des attaques (selon les réglages de sa scène) :
# - l'onde de choc : un anneau qui s'élargit autour de lui (à éviter) ;
# - l'invocation : il fait apparaître des créatures du bestiaire ;
# - le bond : un cercle apparaît sous le joueur, puis le boss saute et retombe dedans
#   (le loup-garou du Glacier).
# Le reste de sa différence est dans sa scène (boss.tscn) : plus grand, beaucoup
# de points de vie, pas interrompu par les coups, et 4 fois plus de cumuls
# nécessaires pour l'étourdir (réglage « Multiplicateur Cumuls » de ses Statuts).
class_name Boss
extends Ennemi

## Attaque utilisée quand le joueur est proche.
@export var attaque_balayage: Attaque
## Attaque utilisée quand le joueur est loin.
@export var attaque_charge: Attaque
## En dessous de cette distance, il balaie.
@export var distance_balayage: float = 3.0
## Au-dessus de cette distance, il peut charger.
@export var distance_charge_min: float = 5.0
## Temps (s) minimum entre deux charges.
@export var recharge_charge: float = 4.0

@export_group("Colère (à la moitié de sa vie)")
## Son nom dans l'annonce « ... s'énerve ! ».
@export var nom_annonce: String = "Le mini-boss"
## Part de sa vie en dessous de laquelle il s'énerve (0,5 = la moitié ; 0 = jamais).
@export_range(0.0, 1.0) var seuil_colere: float = 0.5
## Une fois énervé, il se déplace et attaque ce nombre de fois plus vite (1,25 = 25 % plus vite).
@export var acceleration_colere: float = 1.25
## Sa couleur une fois énervé.
@export var couleur_colere: Color = Color(0.9, 0.12, 0.08)
## Une lueur une fois énervé (ex. des reflets rouges). Son alpha règle sa force (0 = aucune lueur).
@export var lueur_colere: Color = Color(0, 0, 0, 0)
## L'onde de choc (une Attaque qui pose la scène onde_de_choc.tscn).
@export var attaque_onde: Attaque
## Il lance l'onde quand le joueur est à moins de cette distance.
@export var distance_onde: float = 7.0
@export var recharge_onde: float = 7.0
## L'invocation (une Attaque sans dégâts : sa préparation montre un cercle au sol).
@export var attaque_invocation: Attaque
## Les créatures qu'il peut invoquer (tirées au hasard).
@export var creatures: Array[PackedScene] = []
@export var nombre_invocations: int = 2
@export var recharge_invocation: float = 12.0
## Si coché : il peut invoquer dès le début du combat (sinon, seulement une fois énervé).
@export var invocation_des_le_debut: bool = false
## Au plus ce nombre de créatures invoquées en même temps.
@export var invocations_max: int = 4
## Le bond (une Attaque : sa « portée » est le rayon du cercle où il retombe, angle 360°).
## Seulement une fois énervé.
@export var attaque_bond: Attaque
## Il bondit seulement si le joueur est au moins à cette distance.
@export var distance_bond_min: float = 4.0
@export var recharge_bond: float = 6.0
## Hauteur du saut (m), pour l'effet visuel.
@export var hauteur_bond: float = 3.0

var temps_avant_charge: float = 2.0
var en_colere: bool = false
var temps_avant_onde: float = 0.0
var temps_avant_invocation: float = 0.0
var temps_avant_bond: float = 0.0
# Le bond : d'où il part, où il retombe, et le cercle affiché au sol.
var depart_bond: Vector3 = Vector3.ZERO
var point_bond: Vector3 = Vector3.ZERO
var marque_bond: MeshInstance3D = null
var materiau_marque: StandardMaterial3D = null
# La hauteur normale de son corps (il monte pendant le bond).
var hauteur_corps: float = 0.0


func _ready() -> void:
	super()
	points_de_vie.points_changes.connect(_quand_points_changent)
	hauteur_corps = corps.position.y
	# Il laisse quelques secondes avant sa première invocation.
	if invocation_des_le_debut:
		temps_avant_invocation = 6.0


func _physics_process(delta: float) -> void:
	temps_avant_charge = maxf(temps_avant_charge - delta, 0.0)
	temps_avant_onde = maxf(temps_avant_onde - delta, 0.0)
	temps_avant_invocation = maxf(temps_avant_invocation - delta, 0.0)
	temps_avant_bond = maxf(temps_avant_bond - delta, 0.0)
	# super() : on exécute ensuite tout le comportement normal de l'ennemi.
	super(delta)
	_mettre_a_jour_bond()


# On remplace le choix d'attaque de l'ennemi de base.
func _choisir_attaque(distance: float) -> Attaque:
	if (en_colere or invocation_des_le_debut) and _peut_invoquer():
		temps_avant_invocation = recharge_invocation
		return attaque_invocation
	if en_colere:
		if attaque_onde != null and distance <= distance_onde and temps_avant_onde <= 0.0:
			temps_avant_onde = recharge_onde
			return attaque_onde
		if _peut_bondir(distance):
			temps_avant_bond = recharge_bond
			_preparer_bond()
			return attaque_bond
	if attaque_balayage != null and distance <= distance_balayage:
		return attaque_balayage
	if attaque_charge != null and distance >= distance_charge_min and temps_avant_charge <= 0.0:
		temps_avant_charge = recharge_charge
		return attaque_charge
	return null


func _peut_invoquer() -> bool:
	if attaque_invocation == null or creatures.is_empty() or temps_avant_invocation > 0.0:
		return false
	# Les créatures invoquées sont dans le groupe « invocations » : un nœud qui
	# disparaît quitte ses groupes tout seul, le compte est donc toujours juste.
	return get_tree().get_nodes_in_group(&"invocations").size() < invocations_max


# Au moment où l'attaque part : le bond commence, l'onde est posée, ou les créatures apparaissent.
func _debut_attaque_active() -> void:
	if attaque_en_cours == attaque_bond:
		# Le bond commence : on note d'où il part (voir _mettre_a_jour_bond).
		depart_bond = global_position
	elif attaque_en_cours == attaque_invocation:
		_invoquer()
	elif attaque_en_cours.scene_posee != null:
		var objet := attaque_en_cours.scene_posee.instantiate() as Node3D
		# set() : l'onde de choc (comme un projectile) a besoin de son attaque et de son lanceur.
		objet.set("attaque", attaque_en_cours)
		objet.set("source", self)
		objet.set("groupe_cibles", GROUPE_CIBLES)
		get_parent().add_child(objet)
		objet.global_position = global_position


# Le balayage et la charge touchent au corps à corps ; l'onde et l'invocation, non.
# Le bond ne touche qu'à l'atterrissage (voir _atterrir).
func _toucher_les_cibles() -> void:
	if attaque_en_cours == attaque_invocation or attaque_en_cours == attaque_bond:
		return
	if not attaque_en_cours.est_au_corps_a_corps():
		return
	super()


# Fait apparaître des créatures de chaque côté de lui.
func _invoquer() -> void:
	var cote := global_transform.basis.x.normalized()
	for i in nombre_invocations:
		var scene: PackedScene = creatures.pick_random()
		var creature := scene.instantiate() as Ennemi
		# Les créatures invoquées ne rapportent pas d'Essence (sinon on pourrait en
		# gagner sans fin en faisant durer le combat).
		creature.essence_donnee = 0
		creature.add_to_group(&"invocations")
		get_parent().add_child(creature)
		# Une à droite, une à gauche, puis de nouveau à droite un peu plus loin...
		var sens := 1.0 if i % 2 == 0 else -1.0
		var distance := 2.5 + 1.0 * floorf(i / 2.0)
		creature.global_position = global_position + cote * sens * distance
		creature.reset_physics_interpolation()
	ChiffreDegats.afficher_texte(self, "%s !" % attaque_invocation.nom, attaque_invocation.couleur)


# Ses points de vie changent : passe-t-il sous la moitié ?
func _quand_points_changent(actuels: float, maximum: float) -> void:
	if not en_colere and actuels > 0.0 and actuels <= maximum * seuil_colere:
		_s_enerver()


func _s_enerver() -> void:
	en_colere = true
	couleur = couleur_colere
	vitesse *= acceleration_colere
	recharge_charge /= acceleration_colere
	# Ses attaques deviennent plus rapides : on travaille sur des copies (les fichiers
	# d'origine ne changent pas, et la prochaine partie le retrouvera calme).
	attaque_balayage = _accelerer(attaque_balayage)
	attaque_charge = _accelerer(attaque_charge)
	attaque_onde = _accelerer(attaque_onde)
	# Une lueur (le loup-garou : des reflets rouges sur son pelage noir).
	if lueur_colere.a > 0.0:
		materiau.emission_enabled = true
		materiau.emission = Color(lueur_colere, 1.0)
		materiau.emission_energy_multiplier = lueur_colere.a
	# Il invoque presque tout de suite, pour montrer qu'il s'est énervé.
	temps_avant_invocation = 1.0
	temps_avant_onde = 3.0
	temps_avant_bond = 2.0
	# Le texte « ÉNERVÉ ! » est écrit dans une couleur vive (la lueur, sinon sa couleur).
	var couleur_texte := Color(lueur_colere, 1.0) if lueur_colere.a > 0.0 else couleur_colere
	ChiffreDegats.afficher_texte(self, "ÉNERVÉ !", couleur_texte)
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if hud != null:
		hud.annoncer("%s s'énerve !" % nom_annonce)


# Une copie de l'attaque, avec des durées plus courtes. La distance d'une charge
# reste la même : elle est simplement parcourue plus vite.
func _accelerer(attaque_origine: Attaque) -> Attaque:
	if attaque_origine == null:
		return null
	var copie := attaque_origine.copier()
	copie.duree_preparation /= acceleration_colere
	copie.duree_active /= acceleration_colere
	copie.duree_recuperation /= acceleration_colere
	return copie


# --- Le bond (seconde phase du loup-garou) -------------------------------------

func _peut_bondir(distance: float) -> bool:
	return (
		en_colere and attaque_bond != null and cible != null
		and distance >= distance_bond_min and temps_avant_bond <= 0.0
	)


# Le bond est choisi : le point d'arrivée est là où se trouve le joueur MAINTENANT
# (il a le temps de s'en écarter), et un cercle s'affiche au sol à cet endroit.
func _preparer_bond() -> void:
	point_bond = Vector3(cible.global_position.x, global_position.y, cible.global_position.z)
	_retirer_marque_bond()
	var forme := CylinderMesh.new()
	# Le cercle montre exactement la zone touchée (le joueur compte un peu plus large).
	var rayon := attaque_bond.portee + Attaque.RAYON_CIBLE
	forme.top_radius = rayon
	forme.bottom_radius = rayon
	forme.height = 0.04
	materiau_marque = StandardMaterial3D.new()
	materiau_marque.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_marque.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_marque.albedo_color = Color(attaque_bond.couleur, 0.15)
	forme.material = materiau_marque
	marque_bond = MeshInstance3D.new()
	marque_bond.mesh = forme
	marque_bond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(marque_bond)
	marque_bond.global_position = point_bond + Vector3(0.0, 0.06, 0.0)
	marque_bond.reset_physics_interpolation()


# À chaque pas : le cercle se colore pendant la préparation, puis le boss vole en arc.
func _mettre_a_jour_bond() -> void:
	if attaque_bond == null or attaque_en_cours != attaque_bond:
		_retirer_marque_bond()
		return
	match etat:
		Etat.PREPARATION:
			var duree := maxf(attaque_bond.duree_preparation, 0.01)
			var avancement := clampf(temps_dans_etat / duree, 0.0, 1.0)
			if materiau_marque != null:
				materiau_marque.albedo_color.a = lerpf(0.15, 0.55, avancement)
		Etat.ACTIVE:
			# t va de 0 (départ) à 1 (arrivée) ; sin(PI * t) monte puis redescend.
			var t := clampf(temps_dans_etat / maxf(attaque_bond.duree_active, 0.01), 0.0, 1.0)
			var au_sol := depart_bond.lerp(point_bond, t)
			global_position = Vector3(au_sol.x, global_position.y, au_sol.z)
			corps.position.y = hauteur_corps + sin(PI * t) * hauteur_bond
		_:
			_retirer_marque_bond()


func _retirer_marque_bond() -> void:
	if is_instance_valid(marque_bond):
		marque_bond.queue_free()
	marque_bond = null
	materiau_marque = null



# Quand il quitte la phase « active » d'un bond, il retombe : dégâts dans le cercle.
func _changer_etat(nouvel_etat: Etat) -> void:
	var fin_de_bond := etat == Etat.ACTIVE and attaque_en_cours == attaque_bond \
		and attaque_bond != null and nouvel_etat != Etat.ACTIVE
	super(nouvel_etat)
	if fin_de_bond:
		_atterrir(nouvel_etat != Etat.MORT)


func _atterrir(avec_degats: bool) -> void:
	global_position = Vector3(point_bond.x, global_position.y, point_bond.z)
	corps.position.y = hauteur_corps
	reset_physics_interpolation()
	if avec_degats:
		for touche in attaque_bond.trouver_cibles(self, direction_regard(), GROUPE_CIBLES):
			if touche.has_method("recevoir_coup"):
				var vers_touche := touche.global_position - global_position
				touche.call("recevoir_coup", attaque_bond.creer_coup(self, vers_touche))
	# Le cercle s'illumine un instant, puis s'efface.
	if is_instance_valid(marque_bond) and materiau_marque != null:
		var marque := marque_bond
		materiau_marque.albedo_color.a = 0.8
		var animation := marque.create_tween()
		animation.tween_property(materiau_marque, "albedo_color:a", 0.0, 0.35)
		animation.tween_callback(marque.queue_free)
	marque_bond = null
	materiau_marque = null
