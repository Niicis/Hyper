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
# À la moitié de sa vie, il s'énerve (seconde phase, étape 240) : plus rapide, et il a
# 3 attaques de plus :
# 5. MARÉE DE LAVE : la moitié de la salle où est le joueur devient rouge, puis lave (MareeLave).
# 6. GEYSERS EN SPIRALE : des colonnes de feu jaillissent l'une après l'autre en spirale autour
#    de lui (GeyserFeu).
# 7. CŒUR EN FUSION : il se couvre d'un BOUCLIER DE BASALTE (presque aucun dégât) et appelle 3
#    Squelettes calcinés (l'invocation du boss). Seule l'EXPLOSION d'un Squelette calciné près de
#    lui brise le bouclier (ExplosionCalcinee appelle briser_bouclier()) : il est alors sonné.
#    Tant qu'il est protégé, il ne bouge pas ; il rappelle des squelettes s'il n'en reste plus.
# Ses « grandes » attaques (météores, marée, geysers, cœur) sont espacées d'au moins
# « pause_grandes_attaques » secondes.
class_name RoiDesCendres
extends Boss

# Le Marteau de forge : les flammes de l'impact (les mêmes que l'impact de la boule de feu).
const SCENE_IMPACT: PackedScene = preload("res://acteurs/effets/sorts/impact_feu.tscn")
# Le marteau frappe le sol à cette distance (m) devant lui.
const DISTANCE_IMPACT: float = 2.5
# Distances (m) entre deux météores, et entre un météore et lui (au moins).
const ECART_MIN_METEORES: float = 3.4
const ECART_MIN_ROI: float = 2.2
const COULEUR_BOUCLIER := Color(0.95, 0.55, 0.3)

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

@export_group("Rythme")
## Temps (s) minimum entre deux « grandes » attaques (météores, marée, geysers, cœur).
@export var pause_grandes_attaques: float = 3.0

@export_group("Marée de lave (seconde phase)")
## La marée (une Attaque : ses dégâts sont ceux de chaque passage de la lave, toutes les 0,5 s ;
## sa portée est 0).
@export var attaque_maree: Attaque
## Temps (s) pendant lequel la moitié de la salle clignote en rouge, avant la lave.
@export var duree_annonce_maree: float = 2.0
@export var duree_maree: float = 6.0
@export var recharge_maree: float = 16.0

@export_group("Geysers en spirale (seconde phase)")
## Les geysers (une Attaque : ses dégâts sont ceux de CHAQUE geyser ; sa portée est 0).
@export var attaque_geysers: Attaque
@export var nombre_geysers: int = 16
@export var rayon_geyser: float = 1.1
## Temps (s) entre l'apparition du cercle d'un geyser et son jaillissement.
@export var delai_geyser: float = 0.7
## Temps (s) entre deux geysers de la spirale.
@export var ecart_geysers: float = 0.1
## La spirale : le premier geyser à cette distance (m) de lui, chaque suivant un peu plus loin
## et un peu plus loin autour de lui (en degrés).
@export var distance_premier_geyser: float = 1.8
@export var pas_distance_geysers: float = 0.5
@export var pas_angle_geysers: float = 40.0
@export var recharge_geysers: float = 11.0

@export_group("Cœur en fusion (seconde phase)")
## Le cœur en fusion est l'« invocation » du boss (Attaque Invocation, Creatures, Nombre
## Invocations). Pendant le bouclier, les dégâts reçus sont multipliés par ce nombre.
@export_range(0.0, 1.0) var facteur_degats_bouclier: float = 0.1
## Le bouclier se fissure tout seul après ce temps (s), au cas où.
@export var duree_max_bouclier: float = 25.0
## S'il ne reste aucun squelette pendant ce temps (s), il en rappelle.
@export var delai_nouvel_appel: float = 3.0
@export var recharge_coeur: float = 40.0

var temps_avant_meteores: float = 5.0
var temps_avant_souffle: float = 3.0
var temps_avant_maree: float = 0.0
var temps_avant_geysers: float = 0.0
var temps_avant_coeur: float = 0.0
var temps_avant_grande_attaque: float = 0.0
# Vrai pendant sa charge (pour savoir s'il heurte un mur).
var en_charge: bool = false
# Le Cœur en fusion : le bouclier est-il là, depuis combien de temps, et depuis combien de
# temps n'y a-t-il plus de squelette ?
var bouclier_actif: bool = false
var temps_bouclier: float = 0.0
var temps_sans_squelette: float = 0.0
var temps_avant_texte_bouclier: float = 0.0
var bouclier_visuel: Node3D = null
var materiau_bouclier := StandardMaterial3D.new()
var materiau_lueur_bouclier := StandardMaterial3D.new()


func _ready() -> void:
	super()
	_creer_bouclier_visuel()


func _physics_process(delta: float) -> void:
	# Coop : un miroir ne pense pas (ses attaques, invocations, téléportations... viennent du serveur).
	if miroir:
		super(delta)
		return
	temps_avant_meteores = maxf(temps_avant_meteores - delta, 0.0)
	temps_avant_souffle = maxf(temps_avant_souffle - delta, 0.0)
	temps_avant_maree = maxf(temps_avant_maree - delta, 0.0)
	temps_avant_geysers = maxf(temps_avant_geysers - delta, 0.0)
	temps_avant_coeur = maxf(temps_avant_coeur - delta, 0.0)
	temps_avant_grande_attaque = maxf(temps_avant_grande_attaque - delta, 0.0)
	super(delta)
	_verifier_charge()
	_mettre_a_jour_bouclier(delta)


# Ses attaques, de la plus importante à la moins importante.
func _choisir_attaque(distance: float) -> Attaque:
	var grande := _choisir_grande_attaque()
	if grande != null:
		temps_avant_grande_attaque = pause_grandes_attaques
		return grande
	# (Protégé par son bouclier, il ne bouge pas : pas de charge.)
	var peut_charger := attaque_charge != null and not bouclier_actif
	if peut_charger and distance >= distance_charge_min and temps_avant_charge <= 0.0:
		temps_avant_charge = recharge_charge
		return attaque_charge
	if attaque_souffle != null and distance <= distance_souffle and temps_avant_souffle <= 0.0:
		temps_avant_souffle = recharge_souffle
		return attaque_souffle
	if attaque_balayage != null and distance <= distance_balayage:
		return attaque_balayage
	return null


# Ses grandes attaques : le cœur en fusion, la marée et les geysers (seconde phase, pas pendant
# le bouclier), puis la pluie de météores.
func _choisir_grande_attaque() -> Attaque:
	if cible == null or temps_avant_grande_attaque > 0.0:
		return null
	if en_colere and not bouclier_actif:
		if attaque_invocation != null and not creatures.is_empty() and temps_avant_coeur <= 0.0:
			temps_avant_coeur = recharge_coeur
			return attaque_invocation
		if attaque_maree != null and temps_avant_maree <= 0.0:
			temps_avant_maree = recharge_maree
			return attaque_maree
		if attaque_geysers != null and temps_avant_geysers <= 0.0:
			temps_avant_geysers = recharge_geysers
			return attaque_geysers
	if attaque_meteores != null and temps_avant_meteores <= 0.0:
		temps_avant_meteores = recharge_meteores
		return attaque_meteores
	return null


# Protégé par son bouclier, il reste sur place (il se tourne et attaque quand même).
func _poursuivre(delta: float) -> Vector3:
	var vitesse_voulue := super(delta)
	return Vector3.ZERO if bouclier_actif else vitesse_voulue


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
	elif attaque_en_cours == attaque_maree and attaque_maree != null:
		_lancer_maree()
	elif attaque_en_cours == attaque_geysers and attaque_geysers != null:
		_lancer_geysers()
	elif attaque_en_cours == attaque_invocation and attaque_invocation != null:
		_invoquer()
		_couvrir_de_basalte()
	else:
		super()


# La pluie de météores, la marée et les geysers ne touchent rien eux-mêmes (ce sont leurs
# effets au sol). Le souffle pose des Brûlures en plus.
func _toucher_les_cibles() -> void:
	if _attaque_a_distance(attaque_en_cours):
		return
	var deja_touches := cibles_touchees.size()
	super()
	if attaque_en_cours == attaque_souffle and attaque_souffle != null:
		_bruler_les_touches(deja_touches)


# Pendant la pluie de météores, la marée et les geysers, pas de zone autour de lui : leurs
# annonces sont au sol.
func _mettre_a_jour_visuel() -> void:
	super()
	var au_sol := _attaque_a_distance(attaque_en_cours)
	if au_sol and (etat == Etat.PREPARATION or etat == Etat.ACTIVE):
		visuel_arc.cacher()


# Une attaque qui frappe par ses effets au sol (météores, marée, geysers) ?
func _attaque_a_distance(attaque_testee: Attaque) -> bool:
	if attaque_testee == null:
		return false
	return attaque_testee in [attaque_meteores, attaque_maree, attaque_geysers]


# Énervé : ses autres attaques aussi deviennent plus rapides, et sa seconde phase commence
# par le Cœur en fusion.
func _s_enerver() -> void:
	super()
	attaque_meteores = _accelerer(attaque_meteores)
	attaque_souffle = _accelerer(attaque_souffle)
	temps_avant_coeur = 1.0
	temps_avant_grande_attaque = 0.0
	temps_avant_geysers = 6.0
	temps_avant_maree = 10.0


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


# Il s'écrase contre le mur (ou son bouclier se brise) : sonné (il ne bouge plus) pendant
# « duree_sonne » secondes.
func _s_assommer(texte: String = "Assommé !") -> void:
	Ressenti.quand_explosion()
	ChiffreDegats.afficher_texte(self, texte, Color(1.0, 0.85, 0.35))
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


# --- Marée de lave (seconde phase) ------------------------------------------------------


# La moitié de la salle où est le joueur (coupée en long ou en large, au hasard) : elle
# clignote en rouge, puis devient lave.
func _lancer_maree() -> void:
	var sol := Salle.limites_du_sol(self, 0.0)
	if not sol.has_area() or cible == null:
		return
	var centre := sol.get_center()
	var joueur := Vector2(cible.global_position.x, cible.global_position.z)
	var moitie := sol
	if randf() < 0.5:
		moitie.size.x /= 2.0
		if joueur.x >= centre.x:
			moitie.position.x = centre.x
	else:
		moitie.size.y /= 2.0
		if joueur.y >= centre.y:
			moitie.position.y = centre.y
	var maree := MareeLave.new()
	maree.source = self
	maree.element = element_fissure
	maree.zone = moitie
	maree.hauteur_sol = global_position.y
	maree.duree_annonce = duree_annonce_maree
	maree.duree = duree_maree
	maree.degats = attaque_maree.degats
	get_parent().add_child(maree)
	ChiffreDegats.afficher_texte(self, "%s !" % attaque_maree.nom, attaque_maree.couleur)


# --- Geysers en spirale (seconde phase) -------------------------------------------------


# Une spirale de geysers autour de lui, du plus proche au plus loin, l'un après l'autre
# (dans un sens ou dans l'autre, au hasard). Ceux qui tomberaient hors du sol sont oubliés.
func _lancer_geysers() -> void:
	var sol := Salle.limites_du_sol(self, 0.6)
	var depart := randf() * TAU
	var sens := 1.0 if randf() < 0.5 else -1.0
	for i in nombre_geysers:
		var angle := depart + sens * deg_to_rad(pas_angle_geysers) * i
		var distance := distance_premier_geyser + pas_distance_geysers * i
		var point := global_position + Vector3(cos(angle), 0.0, sin(angle)) * distance
		if sol.has_area() and not sol.has_point(Vector2(point.x, point.z)):
			continue
		var geyser := GeyserFeu.new()
		geyser.attaque = attaque_geysers
		geyser.source = self
		geyser.rayon = rayon_geyser
		geyser.delai = delai_geyser
		geyser.attente = i * ecart_geysers
		geyser.couleur = attaque_geysers.couleur
		geyser.top_level = true
		geyser.position = Vector3(point.x, global_position.y, point.z)
		get_parent().add_child(geyser)
	ChiffreDegats.afficher_texte(self, "%s !" % attaque_geysers.nom, attaque_geysers.couleur)


# --- Cœur en fusion (seconde phase) -----------------------------------------------------


# Le bouclier se forme : presque aucun dégât, et il ne bouge plus.
func _couvrir_de_basalte() -> void:
	bouclier_actif = true
	temps_bouclier = 0.0
	temps_sans_squelette = 0.0
	bouclier_visuel.visible = true
	ChiffreDegats.afficher_texte(self, "Bouclier de basalte", COULEUR_BOUCLIER)


# Pendant le bouclier : il palpite, se fissure tout seul au bout d'un moment (au cas où), et
# le Roi rappelle des squelettes s'il n'en reste plus.
func _mettre_a_jour_bouclier(delta: float) -> void:
	if not bouclier_actif or etat == Etat.MORT:
		return
	temps_bouclier += delta
	temps_avant_texte_bouclier = maxf(temps_avant_texte_bouclier - delta, 0.0)
	materiau_lueur_bouclier.albedo_color.a = 0.12 + 0.08 * sin(temps_bouclier * 5.0)
	if temps_bouclier >= duree_max_bouclier:
		_retirer_bouclier()
		ChiffreDegats.afficher_texte(self, "Le bouclier se fissure", COULEUR_BOUCLIER)
		return
	if get_tree().get_nodes_in_group(&"invocations").is_empty():
		temps_sans_squelette += delta
		if temps_sans_squelette >= delai_nouvel_appel:
			temps_sans_squelette = 0.0
			_invoquer()
	else:
		temps_sans_squelette = 0.0


# L'explosion d'un Squelette calciné près de lui brise son bouclier (ExplosionCalcinee) :
# il est sonné un moment.
func briser_bouclier() -> void:
	if not bouclier_actif or etat == Etat.MORT:
		return
	_retirer_bouclier()
	EffetPonctuel.creer(SCENE_IMPACT, get_parent(), global_position + Vector3.UP, 2.0)
	_s_assommer("Bouclier brisé !")


func _retirer_bouclier() -> void:
	bouclier_actif = false
	bouclier_visuel.visible = false


# Protégé : les coups ne lui font presque rien (et il le dit, de temps en temps).
func _multiplicateur_degats_recus(coup: Coup) -> float:
	var facteur := super(coup)
	return facteur * facteur_degats_bouclier if bouclier_actif else facteur


func recevoir_coup(coup: Coup) -> void:
	var montrer := bouclier_actif and coup.source is Joueur and temps_avant_texte_bouclier <= 0.0
	if montrer and etat != Etat.MORT:
		temps_avant_texte_bouclier = 1.5
		ChiffreDegats.afficher_texte(self, "Protégé", COULEUR_BOUCLIER)
	super(coup)


# Les dégâts dans le temps (brûlures...) aussi sont réduits par le bouclier.
func subir_degats_statut(montant: float, statut: Statut, source: Node3D) -> void:
	super(montant * (facteur_degats_bouclier if bouclier_actif else 1.0), statut, source)


# Le dessin du bouclier : une coque de basalte un peu transparente, et une lueur de lave qui
# palpite autour. Caché tant qu'il n'y a pas de bouclier.
func _creer_bouclier_visuel() -> void:
	bouclier_visuel = Node3D.new()
	bouclier_visuel.position.y = 1.9
	bouclier_visuel.visible = false
	materiau_bouclier.albedo_color = Color(0.24, 0.16, 0.13, 0.6)
	materiau_bouclier.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	StyleToon.rendre_toon(materiau_bouclier)
	materiau_lueur_bouclier.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_lueur_bouclier.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_lueur_bouclier.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	materiau_lueur_bouclier.albedo_color = Color(1.0, 0.4, 0.08, 0.15)
	for reglage: Array in [[1.5, 3.8, materiau_bouclier], [1.65, 4.1, materiau_lueur_bouclier]]:
		var forme := SphereMesh.new()
		forme.radius = reglage[0]
		forme.height = reglage[1]
		forme.radial_segments = 10
		forme.rings = 6
		var coque := MeshInstance3D.new()
		coque.mesh = forme
		coque.material_override = reglage[2]
		coque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bouclier_visuel.add_child(coque)
	add_child(bouclier_visuel)
