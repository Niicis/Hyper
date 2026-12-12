# dame_cierges.gd
# La Dame aux Cierges, second boss de la Crypte (étape 252). Quand elle arrive, la salle
# S'ASSOMBRIT (ObscuriteSalle) : seuls ses cierges (CiergeDame, de grands chandeliers en cercle)
# font des cercles de lumière au sol. Hors de la lumière, le héros reçoit le malus TÉNÈBRES (des
# dégâts tant qu'il y reste).
# 1. SOUFFLE GLACÉ : un cône de givre devant elle (Gelure) qui ÉTEINT les cierges qu'il touche.
# 2. PLUIE DE CIRE : des gouttes de cire tombent (cercles annoncés), sur le héros et sur les
#    cercles de lumière ; elles laissent des flaques qui collent aux pieds (CireAuSol).
# 3. DANSE DES FLAMMES : elle devient une flamme et file de cierge en cierge (elle les rallume),
#    en laissant une traînée de feu (CireAuSol enflammée) ; elle brûle ce qu'elle traverse.
# 4. COUP DE CHANDELIER (de près) : l'attaque « balayage » du boss.
# À la moitié de sa vie, elle s'énerve : TOUS les cierges s'éteignent ; il ne reste que sa propre
# lueur autour d'elle (il faut se battre tout près d'elle) ; sa danse AVALE les flammes au lieu
# de les rallumer.
# Synergies : un coup de FEU (une Brûlure posée sur elle) rallume le cierge éteint le plus proche
# du héros ; l'EAU (Mouillé) éteint ses cires et ses flammes, et la coupe en pleine danse (sonnée).
# Coop : l'état des cierges part avec l'état des ennemis (etat_special / recevoir_etat_special) ;
# chaque téléphone pose les Ténèbres sur son propre héros.
class_name DameCierges
extends Boss

const COULEUR_LUEUR := Color(0.78, 0.82, 1.0)
const COULEUR_FLAMME := Color(1.0, 0.62, 0.2)
# Les Ténèbres sont vérifiées toutes les INTERVALLE_TENEBRES secondes.
const INTERVALLE_TENEBRES: float = 0.25
# Les cierges ne sont pas posés plus près que cela (m) des bords du sol.
const MARGE_CIERGES: float = 1.5
# Un coup de feu ne rallume qu'un cierge par seconde ; l'eau n'éteint la cire qu'une fois
# par seconde.
const RECHARGE_SYNERGIE: float = 1.0
# Les bits de etat_special() : 8 cierges au plus, puis « en flamme », puis le compte de l'eau.
const CIERGES_MAX: int = 8
const BIT_FLAMME: int = 8
const DECALAGE_EXTINCTIONS: int = 9
# Étape 268 : seuls LUMIERES_MAX cierges (allumés, les plus proches du héros) ont une vraie
# lumière ; le choix est refait toutes les INTERVALLE_LUMIERES secondes.
const LUMIERES_MAX: int = 2
const INTERVALLE_LUMIERES: float = 0.3

@export_group("Cierges et Ténèbres")
@export var nombre_cierges: int = 6
## Distance (m) entre le centre du sol et les cierges.
@export var distance_cierges: float = 6.5
## Le rayon (m) du cercle de lumière d'un cierge.
@export var rayon_lumiere: float = 3.2
## Le malus posé au héros hors de la lumière (des dégâts dans le temps).
@export var statut_tenebres: Statut
## Temps (s) avant les premières Ténèbres (le temps de voir les cierges).
@export var attente_tenebres: float = 3.0
## La part de la lumière de la salle qui reste quand elle l'assombrit (0,12 = 12 %).
@export_range(0.0, 1.0) var part_lumiere: float = 0.12
## Énervée : le rayon (m) de sa propre lueur (la seule lumière qui reste).
@export var rayon_lueur: float = 3.6
## Le feu (une Brûlure sur elle rallume un cierge) et l'eau (Mouillée : sa cire s'éteint).
@export var element_feu: Element
@export var element_eau: Element
## Mouillée pendant sa danse : elle est sonnée (ce statut) pendant « duree_sonnee » secondes.
@export var statut_sonnee: Statut
@export var duree_sonnee: float = 2.0

@export_group("Souffle glacé")
## Le cône de givre (l'Attaque : sa portée et son angle éteignent aussi les cierges).
@export var attaque_souffle: Attaque
@export var scene_souffle: PackedScene
@export var distance_souffle: float = 7.0
@export var recharge_souffle: float = 6.0

@export_group("Pluie de cire")
## La pluie (une Attaque : ses dégâts sont ceux de CHAQUE goutte).
@export var attaque_pluie: Attaque
@export var statut_cire: Statut
@export var nombre_gouttes: int = 6
@export var gouttes_en_plus_colere: int = 3
@export var rayon_goutte: float = 1.3
## Temps (s) entre l'apparition du cercle d'une goutte et sa chute.
@export var delai_goutte: float = 1.2
@export var duree_flaque: float = 6.0
@export var recharge_pluie: float = 8.0

@export_group("Danse des flammes")
## La danse (une Attaque : ses dégâts sont ceux du contact de la flamme ; sa phase active est
## coupée quand la danse est finie).
@export var attaque_danse: Attaque
@export var sauts_danse: int = 3
@export var vitesse_danse: float = 13.0
## Temps (s) posée sur un cierge entre deux sauts.
@export var pause_danse: float = 0.3
## Distance (m) entre deux flammes de la traînée (1,5 depuis l'étape 268 : 1,1 posait beaucoup
## de flammes, et le jeu ramait ; les flammes se touchent encore).
@export var ecart_flammes: float = 1.5
@export var rayon_flamme: float = 0.8
@export var duree_flammes: float = 4.0
@export var recharge_danse: float = 12.0

var cierges: Array[CiergeDame] = []
var temps_avant_souffle: float = 3.0
var temps_avant_pluie: float = 5.0
var temps_avant_danse: float = 9.0
var temps_avant_tenebres: float = 0.0
var temps_avant_rallumage: float = 0.0
var temps_avant_extinction: float = 0.0
var temps_avant_lumieres: float = 0.0
# Combien de fois l'eau a éteint sa cire (les téléphones éteignent aussi leurs copies).
var extinctions: int = 0
var en_flamme: bool = false
var sauts_restants: int = 0
var cierge_vise: CiergeDame = null
var temps_pause: float = 0.0
var dernier_point_trainee: Vector3 = Vector3.ZERO
var forme_flamme: Node3D = null
var lueur: OmniLight3D = null
var cercle_lueur: MeshInstance3D = null
var heros_traverses: Array[PhysicsBody3D] = []


func _ready() -> void:
	super()
	temps_avant_tenebres = attente_tenebres
	_creer_la_forme_de_flamme()
	_creer_la_lueur()
	_allumer_son_chandelier()
	# Les synergies se décident là où elle pense (seule, ou sur le serveur en coop).
	if not miroir:
		statuts.statut_applique.connect(_quand_statut_recu)
	_preparer_la_salle.call_deferred()


func _exit_tree() -> void:
	# Retirée sans être vaincue (salle d'essai, vérification) : la salle retrouve sa lumière.
	ObscuriteSalle.eclaircir(self, 0.0)
	for cierge in cierges:
		if is_instance_valid(cierge):
			cierge.queue_free()


func _physics_process(delta: float) -> void:
	# Les Ténèbres sont posées par chaque appareil sur SON héros (aussi par un miroir en coop) ;
	# les vraies lumières suivent aussi SON héros.
	_poser_les_tenebres(delta)
	temps_avant_lumieres -= delta
	if temps_avant_lumieres <= 0.0:
		temps_avant_lumieres = INTERVALLE_LUMIERES
		_choisir_les_lumieres()
	# Coop : un miroir ne pense pas (ses attaques viennent du serveur).
	if miroir or etat == Etat.MORT:
		super(delta)
		return
	temps_avant_souffle = maxf(temps_avant_souffle - delta, 0.0)
	temps_avant_pluie = maxf(temps_avant_pluie - delta, 0.0)
	temps_avant_danse = maxf(temps_avant_danse - delta, 0.0)
	temps_avant_rallumage = maxf(temps_avant_rallumage - delta, 0.0)
	temps_avant_extinction = maxf(temps_avant_extinction - delta, 0.0)
	if en_flamme:
		_danser(delta)
	super(delta)


# Ses attaques, de la plus importante à la moins importante.
func _choisir_attaque(distance: float) -> Attaque:
	if attaque_danse != null and temps_avant_danse <= 0.0 and cierges.size() >= 2:
		temps_avant_danse = recharge_danse
		return attaque_danse
	if attaque_souffle != null and distance <= distance_souffle and temps_avant_souffle <= 0.0:
		temps_avant_souffle = recharge_souffle
		return attaque_souffle
	if attaque_pluie != null and temps_avant_pluie <= 0.0:
		temps_avant_pluie = recharge_pluie
		return attaque_pluie
	if attaque_balayage != null and distance <= distance_balayage:
		return attaque_balayage
	return null


func _debut_attaque_active() -> void:
	if attaque_en_cours == attaque_souffle and attaque_souffle != null:
		_souffler()
	elif attaque_en_cours == attaque_pluie and attaque_pluie != null:
		_faire_pleuvoir_la_cire()
	elif attaque_en_cours == attaque_danse and attaque_danse != null:
		_commencer_la_danse()
	else:
		super()


# La pluie ne touche rien elle-même (ce sont ses gouttes).
func _toucher_les_cibles() -> void:
	if attaque_pluie != null and attaque_en_cours == attaque_pluie:
		return
	super()


# Pas de zone autour d'elle pendant la pluie (les cercles sont au sol), ni pendant qu'elle se
# prépare à danser.
func _mettre_a_jour_visuel() -> void:
	super()
	var pluie := attaque_pluie != null and attaque_en_cours == attaque_pluie
	var avant_danse := attaque_danse != null and attaque_en_cours == attaque_danse \
		and etat == Etat.PREPARATION
	if (pluie and (etat == Etat.PREPARATION or etat == Etat.ACTIVE)) or avant_danse:
		visuel_arc.cacher()


# Quitter la danse (finie, sonnée, vaincue) : elle reprend sa forme.
func _changer_etat(nouvel_etat: Etat) -> void:
	if en_flamme and nouvel_etat != Etat.ACTIVE:
		_quitter_la_forme_de_flamme()
	super(nouvel_etat)


# (En pleine danse, elle continue : ses prochains cierges, elle en avalera la flamme.)
func _s_enerver() -> void:
	super()
	attaque_souffle = _accelerer(attaque_souffle)
	attaque_pluie = _accelerer(attaque_pluie)
	attaque_danse = _accelerer(attaque_danse)
	vitesse_danse *= acceleration_colere
	for cierge in cierges:
		if is_instance_valid(cierge):
			cierge.eteindre(true)
	# (Ses lumières suivent l'option « Lumières des torches » : décochée, le jeu est plus léger.)
	lueur.visible = Options.lumieres_torches
	cercle_lueur.visible = true
	ChiffreDegats.afficher_texte(self, "Plus de lumière !", COULEUR_LUEUR)


func _mourir() -> void:
	if en_flamme:
		_quitter_la_forme_de_flamme()
	super()
	# La lumière revient : les cierges se rallument, puis disparaissent avec elle.
	ObscuriteSalle.eclaircir(self, 2.0)
	for cierge in cierges:
		if is_instance_valid(cierge):
			cierge.allumer(true)


# --- Coop : l'état des cierges --------------------------------------------------------

# Un nombre qui résume ce que les téléphones doivent voir : quels cierges sont allumés, si elle
# danse en flamme, et combien de fois l'eau a éteint sa cire.
func etat_special() -> int:
	var code := 0
	for i in mini(cierges.size(), CIERGES_MAX):
		if is_instance_valid(cierges[i]) and cierges[i].allume:
			code |= 1 << i
	if en_flamme:
		code |= 1 << BIT_FLAMME
	code |= (extinctions % 64) << DECALAGE_EXTINCTIONS
	return code


func recevoir_etat_special(code: int) -> void:
	for i in mini(cierges.size(), CIERGES_MAX):
		var cierge := cierges[i]
		if not is_instance_valid(cierge):
			continue
		var allume := (code & (1 << i)) != 0
		if allume and not cierge.allume:
			cierge.allumer(true)
		elif not allume and cierge.allume:
			cierge.eteindre(true)
	var flamme := (code & (1 << BIT_FLAMME)) != 0
	if flamme != en_flamme:
		en_flamme = flamme
		_montrer_la_flamme(flamme)
	var compte := (code >> DECALAGE_EXTINCTIONS) & 63
	if compte != extinctions:
		extinctions = compte
		_eteindre_toute_la_cire()


# --- La salle sombre et les Ténèbres --------------------------------------------------

func _preparer_la_salle() -> void:
	if not is_inside_tree() or etat == Etat.MORT:
		return
	_poser_les_cierges()
	ObscuriteSalle.assombrir(self, part_lumiere, 1.5)


# Les cierges, en cercle autour du centre du sol (au même endroit sur tous les appareils).
func _poser_les_cierges() -> void:
	var sol := Salle.limites_du_sol(self, MARGE_CIERGES)
	if not sol.has_area():
		sol = Rect2(global_position.x - 8.0, global_position.z - 8.0, 16.0, 16.0)
	var centre := sol.get_center()
	var rayon := minf(distance_cierges, minf(sol.size.x, sol.size.y) / 2.0)
	for i in nombre_cierges:
		var angle := TAU * (i + 0.5) / nombre_cierges
		var point := Vector3(centre.x + cos(angle) * rayon, global_position.y,
			centre.y + sin(angle) * rayon)
		var cierge := CiergeDame.new()
		cierge.rayon_lumiere = rayon_lumiere
		cierge.top_level = true
		cierge.position = _au_sol_le_plus_proche(point)
		get_parent().add_child(cierge)
		cierges.append(cierge)
	_choisir_les_lumieres()


# Ce point (vu de dessus) est-il éclairé : par un cierge allumé, ou par sa lueur (énervée) ?
func est_eclaire(point: Vector3) -> bool:
	for cierge in cierges:
		if is_instance_valid(cierge) and cierge.eclaire(point):
			return true
	if en_colere:
		var ecart := Vector2(point.x - global_position.x, point.z - global_position.z)
		return ecart.length() <= rayon_lueur
	return false


# Étape 268 : seuls les LUMIERES_MAX cierges allumés les plus proches du héros de cet appareil
# gardent leur vraie lumière (les autres : leur cercle au sol seulement). Avec les torches du
# décor, la Dame et sa flamme, il y avait jusqu'à 12 vraies lumières : le jeu ramait.
func _choisir_les_lumieres() -> void:
	var repere := global_position
	for noeud in get_tree().get_nodes_in_group(GROUPE_CIBLES):
		if noeud is Joueur:
			repere = (noeud as Joueur).global_position
			break
	var allumes: Array[CiergeDame] = []
	for cierge in cierges:
		if is_instance_valid(cierge):
			cierge.lumiere_permise = false
			if cierge.allume:
				allumes.append(cierge)
	# sort_custom : range la liste avec notre règle (le plus proche du héros d'abord).
	allumes.sort_custom(func(a: CiergeDame, b: CiergeDame) -> bool:
		return a.global_position.distance_squared_to(repere) \
			< b.global_position.distance_squared_to(repere))
	for i in mini(LUMIERES_MAX, allumes.size()):
		allumes[i].lumiere_permise = true


# Le héros de CET appareil, s'il est dans le noir, reçoit les Ténèbres.
func _poser_les_tenebres(delta: float) -> void:
	if statut_tenebres == null or etat == Etat.MORT or temps_apparition > 0.0:
		return
	temps_avant_tenebres -= delta
	if temps_avant_tenebres > 0.0 or cierges.is_empty():
		return
	temps_avant_tenebres = INTERVALLE_TENEBRES
	for noeud in get_tree().get_nodes_in_group(GROUPE_CIBLES):
		var heros := noeud as Joueur
		if heros != null and not est_eclaire(heros.global_position):
			heros.statuts.appliquer(statut_tenebres, self)


# --- Souffle glacé et pluie de cire ---------------------------------------------------

# Le cône de givre (ses dégâts : _toucher_les_cibles) éteint les cierges qu'il couvre.
func _souffler() -> void:
	var direction := direction_regard()
	direction.y = 0.0
	SouffleVent.afficher(scene_souffle, get_parent(), global_position + direction * 0.8, direction,
		attaque_souffle)
	var eteints := 0
	for cierge in cierges:
		if not is_instance_valid(cierge) or not cierge.allume:
			continue
		var vers := cierge.global_position - global_position
		vers.y = 0.0
		if vers.length() > attaque_souffle.portee + rayon_lumiere * 0.3:
			continue
		var ecart := rad_to_deg(direction.angle_to(vers)) if vers.length() > 0.5 else 0.0
		if ecart <= attaque_souffle.angle / 2.0 + 10.0:
			cierge.eteindre(true)
			eteints += 1
	if eteints > 0:
		ChiffreDegats.afficher_texte(self, "Soufflés !", attaque_souffle.couleur)


# Des gouttes sur le héros, sur deux cercles de lumière, et autour du héros.
func _faire_pleuvoir_la_cire() -> void:
	var nombre := nombre_gouttes + (gouttes_en_plus_colere if en_colere else 0)
	var sol := Salle.limites_du_sol(self, 0.8)
	var heros := cible.global_position if cible != null else global_position
	var points: Array[Vector3] = [heros]
	var allumes: Array[CiergeDame] = []
	for cierge in cierges:
		if is_instance_valid(cierge) and cierge.allume:
			allumes.append(cierge)
	allumes.shuffle()
	for cierge in allumes.slice(0, 2):
		var decalage := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf() * rayon_lumiere * 0.6
		points.append(cierge.global_position + decalage)
	var essais := 0
	while points.size() < nombre and essais < nombre * 6:
		essais += 1
		var autour := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(1.5, 5.0)
		var point := heros + autour
		if sol.has_area() and not sol.has_point(Vector2(point.x, point.z)):
			continue
		if _trop_pres(point, points, rayon_goutte * 1.3):
			continue
		points.append(point)
	for i in points.size():
		var goutte := CireAuSol.new()
		goutte.attaque = attaque_pluie
		goutte.source = self
		goutte.rayon = rayon_goutte
		goutte.delai = delai_goutte
		goutte.attente = i * 0.12
		goutte.couleur = CireAuSol.COULEUR_CIRE
		goutte.duree_flaque = duree_flaque
		goutte.statut_flaque = statut_cire
		goutte.top_level = true
		goutte.position = Vector3(points[i].x, global_position.y, points[i].z)
		get_parent().add_child(goutte)
	ChiffreDegats.afficher_texte(self, "%s !" % attaque_pluie.nom, CireAuSol.COULEUR_CIRE)


func _trop_pres(point: Vector3, points: Array[Vector3], distance: float) -> bool:
	for autre in points:
		if Vector2(point.x - autre.x, point.z - autre.z).length() < distance:
			return true
	return false


# --- Danse des flammes ----------------------------------------------------------------

func _commencer_la_danse() -> void:
	en_flamme = true
	sauts_restants = sauts_danse + (1 if en_colere else 0)
	dernier_point_trainee = global_position
	cierge_vise = null
	_montrer_la_flamme(true)
	# Elle passe à travers les héros (une flamme).
	heros_traverses.clear()
	for noeud in get_tree().get_nodes_in_group(GROUPE_CIBLES):
		var corps_heros := noeud as PhysicsBody3D
		if corps_heros != null:
			add_collision_exception_with(corps_heros)
			heros_traverses.append(corps_heros)
	_viser_le_prochain_cierge()
	ChiffreDegats.afficher_texte(self, "%s !" % attaque_danse.nom, COULEUR_FLAMME)


# Le prochain cierge : le plus proche du héros (un peu au hasard), pas celui où elle est.
func _viser_le_prochain_cierge() -> void:
	var repere := cible.global_position if cible != null else global_position
	var meilleur: CiergeDame = null
	var meilleure_distance := INF
	for cierge in cierges:
		if not is_instance_valid(cierge) or cierge == cierge_vise:
			continue
		var distance := cierge.global_position.distance_to(repere) + randf() * 2.5
		if distance < meilleure_distance:
			meilleure_distance = distance
			meilleur = cierge
	cierge_vise = meilleur
	cibles_touchees.clear()
	if cierge_vise == null:
		_finir_la_danse()


func _danser(delta: float) -> void:
	if etat != Etat.ACTIVE:
		_quitter_la_forme_de_flamme()
		return
	poussee_joueur = Vector3.ZERO
	recul = Vector3.ZERO
	if temps_pause > 0.0:
		temps_pause -= delta
		if temps_pause <= 0.0:
			if sauts_restants > 0:
				_viser_le_prochain_cierge()
			else:
				_finir_la_danse()
		return
	if not is_instance_valid(cierge_vise):
		_finir_la_danse()
		return
	var arrivee := cierge_vise.global_position
	arrivee.y = global_position.y
	var vers := arrivee - global_position
	var pas := vitesse_danse * delta
	if vers.length() <= pas:
		global_position = arrivee
		_arriver_au_cierge()
	else:
		var sens := vers.normalized()
		global_position += sens * pas
		_regarder_vers(sens)
	_laisser_la_trainee()


# Posée sur un cierge : elle le rallume (énervée : elle en avale la flamme).
func _arriver_au_cierge() -> void:
	sauts_restants -= 1
	temps_pause = pause_danse
	if en_colere:
		cierge_vise.eteindre(true)
	else:
		cierge_vise.allumer(true)


func _laisser_la_trainee() -> void:
	var parcouru := global_position - dernier_point_trainee
	parcouru.y = 0.0
	if parcouru.length() < ecart_flammes:
		return
	dernier_point_trainee = global_position
	var flamme := CireAuSol.new()
	flamme.enflammee = true
	flamme.source = self
	flamme.element_feu = element_feu
	flamme.rayon = rayon_flamme
	flamme.delai = 0.12
	flamme.couleur = CireAuSol.COULEUR_FLAMME
	flamme.duree_flaque = duree_flammes
	flamme.top_level = true
	flamme.position = global_position
	get_parent().add_child(flamme)


func _finir_la_danse() -> void:
	if etat == Etat.ACTIVE:
		_changer_etat(Etat.RECUPERATION)
	else:
		_quitter_la_forme_de_flamme()


func _quitter_la_forme_de_flamme() -> void:
	en_flamme = false
	sauts_restants = 0
	cierge_vise = null
	temps_pause = 0.0
	_montrer_la_flamme(false)
	for corps_heros in heros_traverses:
		if is_instance_valid(corps_heros):
			remove_collision_exception_with(corps_heros)
	heros_traverses.clear()


# En flamme : son modèle disparaît, une grande flamme le remplace.
func _montrer_la_flamme(montrer: bool) -> void:
	if forme_flamme != null:
		forme_flamme.visible = montrer
	if modele_anime != null:
		modele_anime.visible = not montrer


# --- Synergies -------------------------------------------------------------------------

func _quand_statut_recu(statut: Statut) -> void:
	if etat == Etat.MORT:
		return
	if _est_le_statut_de(element_feu, statut):
		_rallumer_un_cierge()
	elif _est_le_statut_de(element_eau, statut):
		_eteindre_sa_cire()


func _est_le_statut_de(element: Element, statut: Statut) -> bool:
	return element != null and element.statut != null and element.statut.tag == statut.tag


# FEU : le cierge éteint le plus proche du héros qui l'a frappée se rallume.
func _rallumer_un_cierge() -> void:
	if temps_avant_rallumage > 0.0:
		return
	var repere := global_position
	if is_instance_valid(dernier_attaquant):
		repere = dernier_attaquant.global_position
	var meilleur: CiergeDame = null
	for cierge in cierges:
		if not is_instance_valid(cierge) or cierge.allume:
			continue
		var plus_proche := meilleur == null or cierge.global_position.distance_to(repere) \
			< meilleur.global_position.distance_to(repere)
		if plus_proche:
			meilleur = cierge
	if meilleur == null:
		return
	temps_avant_rallumage = RECHARGE_SYNERGIE
	meilleur.allumer(true)
	ChiffreDegats.afficher_texte(meilleur, "Rallumé !", element_feu.couleur)


# EAU : toute sa cire s'éteint ; en pleine danse, la flamme est soufflée : elle est sonnée.
func _eteindre_sa_cire() -> void:
	if temps_avant_extinction > 0.0:
		return
	temps_avant_extinction = RECHARGE_SYNERGIE
	var eteintes := _eteindre_toute_la_cire()
	if en_flamme:
		extinctions += 1
		_changer_etat(Etat.ETOURDI)
		if statut_sonnee != null:
			statuts.appliquer(statut_sonnee, self, null, 1, maxf(duree_sonnee - statut_sonnee.duree, 0.0))
		ChiffreDegats.afficher_texte(self, "Éteinte !", element_eau.couleur)
	elif eteintes > 0:
		extinctions += 1
		ChiffreDegats.afficher_texte(self, "Cire éteinte !", element_eau.couleur)


func _eteindre_toute_la_cire() -> int:
	var nombre := 0
	for noeud in get_tree().get_nodes_in_group(CireAuSol.GROUPE):
		var cire := noeud as CireAuSol
		if cire != null and not cire.eteinte:
			cire.eteindre()
			nombre += 1
	return nombre


# --- Ce qui se voit -------------------------------------------------------------------

# Sa forme de flamme (cachée tant qu'elle ne danse pas).
func _creer_la_forme_de_flamme() -> void:
	forme_flamme = Node3D.new()
	forme_flamme.visible = false
	add_child(forme_flamme)
	var forme := QuadMesh.new()
	forme.size = Vector2(1.3, 2.2)
	forme.material = MateriauxEffets.materiau_lumineux(
		MateriauxEffets.image_ronde(), Color(COULEUR_FLAMME, 1.0), true, true
	)
	var grande := MeshInstance3D.new()
	grande.mesh = forme
	grande.position.y = 1.1
	grande.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	forme_flamme.add_child(grande)
	var lumiere := OmniLight3D.new()
	lumiere.light_color = COULEUR_FLAMME
	lumiere.light_energy = 2.0
	lumiere.omni_range = 4.0
	lumiere.position.y = 1.2
	lumiere.visible = Options.lumieres_torches
	forme_flamme.add_child(lumiere)


# Sa propre lueur (seulement énervée) : une lumière pâle et un cercle au sol, qui la suivent.
func _creer_la_lueur() -> void:
	lueur = OmniLight3D.new()
	lueur.light_color = COULEUR_LUEUR
	lueur.light_energy = 1.8
	lueur.omni_range = rayon_lueur + 1.0
	lueur.position.y = 2.4
	lueur.visible = false
	add_child(lueur)
	var forme := PlaneMesh.new()
	forme.size = Vector2(rayon_lueur * 2.0, rayon_lueur * 2.0)
	cercle_lueur = MeshInstance3D.new()
	cercle_lueur.mesh = forme
	cercle_lueur.material_override = MateriauxEffets.materiau_lumineux(
		MateriauxEffets.image_anneau(), Color(COULEUR_LUEUR, 0.45), true, false
	)
	cercle_lueur.position.y = 0.06
	cercle_lueur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cercle_lueur.visible = false
	add_child(cercle_lueur)


# La flamme du chandelier qu'elle tient à la main (posée après les matériaux du modèle).
func _allumer_son_chandelier() -> void:
	if modele_anime == null:
		return
	var repere := modele_anime.find_child("FlammeChandelier", true, false) as Node3D
	if repere == null:
		return
	var forme := QuadMesh.new()
	forme.size = Vector2(0.2, 0.32)
	forme.material = MateriauxEffets.materiau_lumineux(
		MateriauxEffets.image_ronde(), Color(1.0, 0.75, 0.35, 1.0), true, true
	)
	var flamme := MeshInstance3D.new()
	flamme.mesh = forme
	flamme.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	repere.add_child(flamme)
	var lumiere := OmniLight3D.new()
	lumiere.light_color = Color(1.0, 0.72, 0.4)
	lumiere.light_energy = 0.9
	lumiere.omni_range = 2.5
	lumiere.visible = Options.lumieres_torches
	repere.add_child(lumiere)
