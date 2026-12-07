# roi_cendres.gd
# Le Roi des cendres, boss du Volcan (étape 239) : un barbare géant d'obsidienne et de lave,
# armé d'un marteau de forge. Il hérite du boss (Boss) et choisit lui-même ses attaques :
# 1. MARTEAU DE FORGE (proche) : il frappe le sol devant lui (une bande au sol). Une FISSURE
#    DE LAVE reste quelques secondes et brûle qui marche dessus (FissureLave). C'est l'attaque
#    « balayage » du boss.
# 2. PLUIE DE MÉTÉORES : des cercles rouges au sol, un sous le joueur ; les météores tombent
#    un peu plus tard (MeteoreVolcan) et laissent des ROCHERS qui restent quelques secondes :
#    des murs qui arrêtent les projectiles... et sa charge.
# 3. CHARGE DU TITAN (loin) : il fonce en ligne droite. S'il heurte un mur ou un rocher, il
#    est SONNÉ 2 s : le moment de frapper ! C'est l'attaque « charge » du boss.
# 4. SOUFFLE ARDENT : un cône de flammes devant lui, qui pose beaucoup de Brûlures.
# À la moitié de sa vie, il s'énerve (seconde phase, voir Boss) : plus rapide.
class_name RoiDesCendres
extends Boss

# Le Marteau de forge : les flammes de l'impact (les mêmes que l'impact de la boule de feu).
const SCENE_IMPACT: PackedScene = preload("res://acteurs/effets/sorts/impact_feu.tscn")
# Le marteau frappe le sol à cette distance (m) devant lui.
const DISTANCE_IMPACT: float = 2.5
# Distances (m) entre deux météores, et entre un météore et lui (au moins).
const ECART_MIN_METEORES: float = 3.4
const ECART_MIN_ROI: float = 2.2

@export_group("Fissure du marteau")
## L'élément de la fissure (le feu : elle pose des Brûlures).
@export var element_fissure: Element
@export var longueur_fissure: float = 6.0
@export var largeur_fissure: float = 1.6
@export var duree_fissure: float = 6.0
## La fissure part à cette distance (m) devant lui.
@export var depart_fissure: float = 1.0

@export_group("Pluie de météores")
## La pluie (une Attaque : ses dégâts et ses éléments sont ceux de CHAQUE météore ;
## sa portée est 0, elle ne frappe rien elle-même).
@export var attaque_meteores: Attaque
@export var nombre_meteores: int = 5
## Rayon (m) du cercle de chaque météore.
@export var rayon_meteore: float = 1.6
## Temps (s) entre l'apparition d'un cercle et la chute de son météore.
@export var delai_meteore: float = 1.5
## Les cercles apparaissent l'un après l'autre, avec cet écart (s).
@export var ecart_meteores: float = 0.15
## Les autres météores tombent autour du joueur, à cette distance (m) au plus.
@export var dispersion_meteores: float = 6.5
## Durée (s) des rochers laissés par les météores.
@export var duree_rochers: float = 8.0
@export var recharge_meteores: float = 13.0

@export_group("Charge du titan")
## Le statut posé s'il heurte un mur ou un rocher en chargeant (Sonné : il ne bouge plus).
@export var statut_sonne: Statut
## Durée (s) pendant laquelle il est sonné.
@export var duree_sonne: float = 2.0

@export_group("Souffle ardent")
## Le souffle (un cône : sa portée, son angle ; « Cumuls En Plus » = Brûlures en plus posées).
@export var attaque_souffle: Attaque
## Le dessin du souffle (souffle_feu.tscn).
@export var scene_souffle: PackedScene
## Il souffle quand le joueur est à moins de cette distance.
@export var distance_souffle: float = 6.0
@export var recharge_souffle: float = 7.0

var temps_avant_meteores: float = 5.0
var temps_avant_souffle: float = 3.0
# Vrai pendant sa charge (pour savoir s'il heurte un mur).
var en_charge: bool = false


func _physics_process(delta: float) -> void:
	temps_avant_meteores = maxf(temps_avant_meteores - delta, 0.0)
	temps_avant_souffle = maxf(temps_avant_souffle - delta, 0.0)
	super(delta)
	_verifier_charge()


# Ses attaques, de la plus importante à la moins importante.
func _choisir_attaque(distance: float) -> Attaque:
	if attaque_meteores != null and cible != null and temps_avant_meteores <= 0.0:
		temps_avant_meteores = recharge_meteores
		return attaque_meteores
	if attaque_charge != null and distance >= distance_charge_min and temps_avant_charge <= 0.0:
		temps_avant_charge = recharge_charge
		return attaque_charge
	if attaque_souffle != null and distance <= distance_souffle and temps_avant_souffle <= 0.0:
		temps_avant_souffle = recharge_souffle
		return attaque_souffle
	if attaque_balayage != null and distance <= distance_balayage:
		return attaque_balayage
	return null


# Au moment où l'attaque part.
func _debut_attaque_active() -> void:
	if attaque_en_cours == attaque_meteores and attaque_meteores != null:
		_faire_pleuvoir()
	elif attaque_en_cours == attaque_charge and attaque_charge != null:
		en_charge = true
	elif attaque_en_cours == attaque_souffle and attaque_souffle != null:
		var origine := global_position + direction_regard() * 0.8
		SouffleVent.afficher(scene_souffle, get_parent(), origine, direction_regard(), attaque_souffle)
	elif attaque_en_cours == attaque_balayage and attaque_balayage != null:
		_frapper_le_sol()
	else:
		super()


# La pluie de météores ne touche rien elle-même. Le souffle pose des Brûlures en plus.
func _toucher_les_cibles() -> void:
	if attaque_en_cours == attaque_meteores:
		return
	var deja_touches := cibles_touchees.size()
	super()
	if attaque_en_cours == attaque_souffle and attaque_souffle != null:
		_bruler_les_touches(deja_touches)


# Pendant la pluie de météores, pas de zone autour de lui : les cercles sont au sol.
func _mettre_a_jour_visuel() -> void:
	super()
	var pluie := attaque_meteores != null and attaque_en_cours == attaque_meteores
	if pluie and (etat == Etat.PREPARATION or etat == Etat.ACTIVE):
		visuel_arc.cacher()


# Énervé : ses autres attaques aussi deviennent plus rapides.
func _s_enerver() -> void:
	super()
	attaque_meteores = _accelerer(attaque_meteores)
	attaque_souffle = _accelerer(attaque_souffle)


# --- Marteau de forge -------------------------------------------------------------------


# Le marteau touche le sol : des flammes, l'écran tremble, et une fissure de lave s'ouvre.
func _frapper_le_sol() -> void:
	var devant := direction_regard()
	devant.y = 0.0
	devant = devant.normalized() if devant.length() > 0.01 else Vector3.FORWARD
	EffetPonctuel.creer(SCENE_IMPACT, get_parent(), global_position + devant * DISTANCE_IMPACT, 1.4)
	Ressenti.quand_explosion()
	if element_fissure == null:
		return
	var fissure := FissureLave.new()
	fissure.source = self
	fissure.element = element_fissure
	fissure.longueur = longueur_fissure
	fissure.largeur = largeur_fissure
	fissure.duree = duree_fissure
	# Dans la salle (pas dans le Roi), tournée vers l'avant (son axe -Z suit « devant »).
	var depart := global_position + devant * depart_fissure
	fissure.top_level = true
	fissure.transform = Transform3D(Basis.looking_at(devant, Vector3.UP), depart)
	get_parent().add_child(fissure)


# --- Pluie de météores -----------------------------------------------------------------


# Les cercles des météores : un sous le joueur, les autres autour de lui (sur le sol de la
# salle, pas trop serrés, pas sur le Roi).
func _faire_pleuvoir() -> void:
	var sol := Salle.limites_du_sol(self, 1.2)
	var centre := cible.global_position if cible != null else global_position
	var points: Array[Vector3] = [_sur_le_sol(centre, sol)]
	var essais := 0
	while points.size() < nombre_meteores and essais < 80:
		essais += 1
		var angle := randf() * TAU
		var ecart := Vector3(cos(angle), 0.0, sin(angle)) * randf_range(2.5, dispersion_meteores)
		var point := _sur_le_sol(centre + ecart, sol)
		if _trop_pres(point, points):
			continue
		points.append(point)
	for i in points.size():
		var meteore := MeteoreVolcan.new()
		meteore.attaque = attaque_meteores
		meteore.source = self
		meteore.rayon = rayon_meteore
		meteore.delai = delai_meteore
		meteore.attente = i * ecart_meteores
		meteore.couleur = attaque_meteores.couleur
		meteore.duree_rocher = duree_rochers
		meteore.top_level = true
		meteore.position = points[i]
		get_parent().add_child(meteore)
	ChiffreDegats.afficher_texte(self, "%s !" % attaque_meteores.nom, attaque_meteores.couleur)


# Ce point, ramené sur le sol de la salle (à la hauteur de ses pieds).
func _sur_le_sol(point: Vector3, sol: Rect2) -> Vector3:
	var resultat := Vector3(point.x, global_position.y, point.z)
	if sol.has_area():
		resultat.x = clampf(resultat.x, sol.position.x, sol.end.x)
		resultat.z = clampf(resultat.z, sol.position.y, sol.end.y)
	return resultat


# Ce point est-il trop près d'un autre météore, ou du Roi ?
func _trop_pres(point: Vector3, points: Array[Vector3]) -> bool:
	if Vector2(point.x - global_position.x, point.z - global_position.z).length() < ECART_MIN_ROI:
		return true
	for autre in points:
		if Vector2(point.x - autre.x, point.z - autre.z).length() < ECART_MIN_METEORES:
			return true
	return false


# --- Charge du titan --------------------------------------------------------------------


# Après chaque pas de sa charge : a-t-il heurté un mur ou un rocher, en face ?
func _verifier_charge() -> void:
	if not en_charge:
		return
	# (La charge vient peut-être de finir : son dernier pas a eu lieu, on le vérifie aussi.)
	if etat != Etat.ACTIVE and etat != Etat.RECUPERATION:
		en_charge = false
		return
	if _heurte_un_mur():
		en_charge = false
		_s_assommer()
	elif etat != Etat.ACTIVE:
		en_charge = false


# Un mur, un obstacle ou un rocher (un corps qui ne bouge pas), qui lui barre la route.
# (Le joueur et les autres ennemis ne comptent pas.)
func _heurte_un_mur() -> bool:
	var devant := direction_regard()
	for i in get_slide_collision_count():
		var choc := get_slide_collision(i)
		if not (choc.get_collider() is StaticBody3D):
			continue
		var normale := choc.get_normal()
		if absf(normale.y) < 0.5 and normale.dot(devant) < -0.5:
			return true
	return false


# Il s'écrase contre le mur : sonné (il ne bouge plus) pendant « duree_sonne » secondes.
func _s_assommer() -> void:
	Ressenti.quand_explosion()
	ChiffreDegats.afficher_texte(self, "Assommé !", Color(1.0, 0.85, 0.35))
	if statut_sonne != null:
		statuts.appliquer(statut_sonne, null, null, 1, maxf(duree_sonne - statut_sonne.duree, 0.0))
	_changer_etat(Etat.ETOURDI)


# --- Souffle ardent ---------------------------------------------------------------------


# Les cibles que le souffle vient de toucher (depuis « depuis » dans la liste) reçoivent des
# Brûlures en plus (sauf en roulade).
func _bruler_les_touches(depuis: int) -> void:
	for i in range(depuis, cibles_touchees.size()):
		var touche := cibles_touchees[i]
		if not is_instance_valid(touche):
			continue
		if touche.has_method("peut_etre_touche") and not touche.call("peut_etre_touche"):
			continue
		var statuts_cible := touche.get("statuts") as Statuts
		if statuts_cible == null or attaque_souffle.cumuls_en_plus <= 0:
			continue
		for element in attaque_souffle.elements:
			statuts_cible.appliquer(element.statut, self, element, attaque_souffle.cumuls_en_plus)
