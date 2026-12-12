# nuage_kirin.gd
# Le NUAGE NOIR de l'amélioration Kirin (étape 216). Ce nœud est ajouté au joueur quand il prend
# la carte (AmeliorationKirin.appliquer) ; il flotte au-dessus de lui et le suit en douceur.
# - Il SE CHARGE (FORMATION) : les orbes d'eau du joueur s'envolent vers lui (voir OrbeEau) ;
#   chaque orbe arrivée le fait grossir (le nombre d'orbes est écrit au milieu du nuage). Toutes
#   les « orbes_par_eclair » orbes, il lance un ÉCLAIR classique sur l'ennemi le plus proche.
# - PLEIN (« orbes_max »), il PLEUT (PLUIE) pendant « duree_pluie » secondes (le temps qui reste
#   est écrit au milieu) : le joueur est soigné toutes les « intervalle_pluie » secondes, et
#   toutes les « intervalle_foudroiements » secondes il FOUDROIE : un gros éclair bleu tombe là
#   où il touchera le plus d'ennemis (large zone).
#   S'il n'y a aucun ennemi à toucher, un éclair ou un foudroiement attend le prochain ennemi.
# - Après la pluie, il se dissipe. Il faut ensuite attendre « delai_entre_nuages » secondes
#   avant qu'un nouveau nuage puisse se former (pendant ce temps, les orbes restent au sol).
# Le nuage suit le joueur d'une salle à l'autre : c'est un enfant du joueur, mais « top_level »
# (il se place lui-même dans le monde au lieu de bouger avec le joueur).
class_name NuageKirin
extends Node3D

# PRET : pas de nuage, le prochain peut se former. FORMATION : le nuage existe et grossit.
# PLUIE : il est plein, il pleut. DISSIPATION : il disparaît. ATTENTE : le délai avant un nouveau
# nuage.
enum Etat { PRET, FORMATION, PLUIE, DISSIPATION, ATTENTE }

const NOM_NOEUD: String = "NuageKirin"
# Le nuage est un peu TRANSPARENT (alpha 0,55, étape 236) : on voit le terrain à travers.
# Bleu-gris clair depuis l'étape 327 (modèle choisi par Nicolas, avant : presque noir).
const COULEUR_NUAGE: Color = Color(0.38, 0.44, 0.62, 0.55)
const COULEUR_FOUDRE: Color = Color(0.35, 0.65, 1.0)
const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)
const COULEUR_PLUIE: Color = Color(0.6, 0.8, 1.0, 0.5)
# Sa place par rapport au joueur : au-dessus de lui, et un peu vers le haut de l'écran (-z),
# pour ne jamais cacher le joueur à la caméra (qui le regarde depuis le bas de l'écran).
# Étape 236 : plus haut, pour mieux voir le terrain autour du joueur. Téléphone debout
# (portrait) : la caméra voit bien plus haut, le nuage monte donc à 8 m (et 2,5 m vers le
# haut de l'écran) ; écran large : 6 m (plus haut, il sortirait de l'écran).
const DECALAGE: Vector3 = Vector3(0.0, 6.0, -0.6)
const DECALAGE_PORTRAIT: Vector3 = Vector3(0.0, 8.0, -2.5)
# Rapidité avec laquelle il suit le joueur (petit = il traîne derrière lui).
const DOUCEUR: float = 2.5
# Plus loin que ça (le joueur est passé dans une autre salle), il le rejoint d'un coup.
const DISTANCE_SAUT: float = 10.0
# Sa taille : TAILLE_DEPART + TAILLE_PAR_ORBE par orbe (35 orbes : 2,25 ; 50 orbes : 3).
const TAILLE_DEPART: float = 0.5
const TAILLE_PAR_ORBE: float = 0.05
const DUREE_DISSIPATION: float = 1.5
# Temps minimal (s) entre deux éclairs ou deux foudroiements (s'il en a plusieurs à lancer).
const INTERVALLE_FOUDROIEMENTS: float = 0.6
# Les « bouffées » (des boules) qui forment le nuage : x, y, z et rayon, en mètres, à la taille 1.
const BOUFFEES: Array = [
	Vector4(0.0, 0.15, 0.0, 0.65),
	Vector4(-0.7, 0.0, 0.1, 0.5),
	Vector4(0.75, 0.05, -0.05, 0.55),
	Vector4(-1.2, -0.1, -0.1, 0.38),
	Vector4(1.3, -0.08, 0.1, 0.38),
	Vector4(0.3, 0.4, -0.2, 0.45),
	Vector4(-0.35, 0.35, 0.15, 0.42),
	Vector4(0.1, -0.15, 0.35, 0.45),
	Vector4(-0.2, -0.1, -0.35, 0.45),
]

# Les réglages (la dernière carte Kirin prise).
var reglages: AmeliorationKirin
var joueur: Joueur
var etat: Etat = Etat.PRET
# Les orbes arrivées dans le nuage, et celles qui sont en route vers lui (leur place est gardée).
var orbes: int = 0
var orbes_en_vol: int = 0
# Les éclairs (pendant qu'il se charge) et les foudroiements (pendant la pluie) qui attendent
# un ennemi, et le temps avant de pouvoir lancer le suivant.
var eclairs_en_attente: int = 0
var foudroiements_en_attente: int = 0
var temps_avant_foudroiement: float = 0.0
# Pendant la pluie : le temps écoulé depuis le dernier soin, et depuis le dernier foudroiement.
var temps_soin: float = 0.0
var temps_foudroiement: float = 0.0
# Le temps qui reste : de la pluie, de la dissipation, puis de l'attente avant un nouveau nuage.
var temps_restant: float = 0.0
# La taille affichée (elle rejoint en douceur la taille voulue), et l'éclat après une foudre.
var taille: float = 0.0
var eclat: float = 0.0
var temps: float = 0.0

var corps: Node3D
var materiau: StandardMaterial3D
# L'attaque de l'éclair (pendant qu'il se charge), recopiée en BLEU (étape 327) ; « source_eclair »
# = l'attaque des réglages dont elle est la copie (une autre carte Kirin peut la changer).
var eclair_bleu: Attaque
var source_eclair: Attaque
var pluie: CPUParticles3D
var etiquette: Label3D


# Ajoute le nuage au joueur (une seule fois : une 2e carte Kirin change seulement ses réglages).
static func ajouter(le_joueur: Joueur, ses_reglages: AmeliorationKirin) -> void:
	var existant := de(le_joueur)
	if existant != null:
		existant.reglages = ses_reglages
		return
	var nuage := NuageKirin.new()
	nuage.name = NOM_NOEUD
	nuage.reglages = ses_reglages
	nuage.top_level = true
	le_joueur.add_child(nuage)


# Le nuage du joueur, ou null s'il n'a pas la carte Kirin.
static func de(le_joueur: Node) -> NuageKirin:
	if not is_instance_valid(le_joueur):
		return null
	return le_joueur.get_node_or_null(NodePath(NOM_NOEUD)) as NuageKirin


func _ready() -> void:
	joueur = get_parent() as Joueur
	_construire()
	visible = false
	global_position = _place_voulue()
	reset_physics_interpolation()


# Une orbe d'eau du joueur vient d'apparaître : le nuage l'accueille-t-il ? Si oui, sa place
# est gardée (l'orbe s'envole vers lui), et le nuage commence à se former s'il n'existait pas.
func accueillir_orbe() -> bool:
	if reglages == null or joueur == null or joueur.est_mort:
		return false
	if etat != Etat.PRET and etat != Etat.FORMATION:
		return false
	if orbes + orbes_en_vol >= reglages.orbes_max:
		return false
	if etat == Etat.PRET:
		_commencer_formation()
	orbes_en_vol += 1
	return true


# Une orbe arrive dans le nuage : il grossit ; c'est peut-être l'heure d'un éclair, ou de la
# pluie (il est plein).
func recevoir_orbe() -> void:
	orbes_en_vol = maxi(orbes_en_vol - 1, 0)
	if etat != Etat.FORMATION:
		return
	orbes += 1
	eclat = maxf(eclat, 0.3)
	if orbes % maxi(reglages.orbes_par_eclair, 1) == 0:
		eclairs_en_attente += 1
	etiquette.text = "%d / %d" % [orbes, reglages.orbes_max]
	if orbes >= reglages.orbes_max:
		_commencer_la_pluie()


# Une orbe en route a disparu avant d'arriver (changement de salle...) : sa place est libérée.
func orbe_perdue() -> void:
	orbes_en_vol = maxi(orbes_en_vol - 1, 0)


func _physics_process(delta: float) -> void:
	if reglages == null or joueur == null:
		return
	match etat:
		Etat.PRET:
			return
		Etat.ATTENTE:
			temps_restant -= delta
			if temps_restant <= 0.0:
				etat = Etat.PRET
			return
	temps += delta
	_suivre_le_joueur(delta)
	if etat == Etat.DISSIPATION:
		_dissiper(delta)
		return
	if joueur.est_mort:
		_commencer_dissipation()
		return
	_animer(delta)
	if etat == Etat.PLUIE:
		_faire_pleuvoir(delta)
	_mettre_a_jour_foudres(delta)


func _place_voulue() -> Vector3:
	var decalage := DECALAGE_PORTRAIT if Ecran.portrait else DECALAGE
	return joueur.global_position + decalage


func _suivre_le_joueur(delta: float) -> void:
	var voulue := _place_voulue()
	if global_position.distance_to(voulue) > DISTANCE_SAUT:
		global_position = voulue
		reset_physics_interpolation()
		return
	global_position = global_position.lerp(voulue, minf(1.0, DOUCEUR * delta))


# Il grossit jusqu'à sa taille voulue, se balance un peu, et brille après une foudre.
func _animer(delta: float) -> void:
	var voulue := TAILLE_DEPART + TAILLE_PAR_ORBE * orbes
	taille = move_toward(taille, voulue, delta * 1.5)
	corps.scale = Vector3(taille, taille * 0.75, taille * 0.6)
	corps.position.y = sin(temps * 1.5) * 0.15
	corps.rotation.y = sin(temps * 0.3) * 0.15
	eclat = maxf(eclat - delta * 3.0, 0.0)
	materiau.emission_energy_multiplier = eclat * 2.5


# Le nuage est plein : la pluie commence (le temps qui reste est écrit au milieu du nuage).
func _commencer_la_pluie() -> void:
	etat = Etat.PLUIE
	temps_restant = reglages.duree_pluie
	temps_soin = 0.0
	temps_foudroiement = 0.0
	pluie.emitting = true
	ChiffreDegats.afficher_texte(joueur, "Pluie de Kirin", COULEUR_SOIN)


# La pluie : un soin toutes les « intervalle_pluie » secondes, un foudroiement toutes les
# « intervalle_foudroiements » secondes ; à la fin, le nuage se dissipe.
func _faire_pleuvoir(delta: float) -> void:
	temps_restant -= delta
	etiquette.text = "%d s" % ceili(maxf(temps_restant, 0.0))
	temps_foudroiement += delta
	var intervalle_foudre := maxf(reglages.intervalle_foudroiements, 0.5)
	while temps_foudroiement >= intervalle_foudre:
		temps_foudroiement -= intervalle_foudre
		foudroiements_en_attente += 1
	temps_soin += delta
	var intervalle := maxf(reglages.intervalle_pluie, 0.1)
	while temps_soin >= intervalle:
		temps_soin -= intervalle
		# Le « +PV » vert seulement si le joueur n'avait pas déjà toute sa vie.
		var blesse := joueur.points_de_vie.actuels < joueur.points_de_vie.maximum
		var rendu := joueur.soigner(reglages.soin_pluie)
		if blesse and rendu > 0.0:
			ChiffreDegats.afficher(joueur, rendu, COULEUR_SOIN)
	if temps_restant <= 0.0:
		_commencer_dissipation()


# Les éclairs et les foudroiements qui attendent : un à la fois, au plus toutes les
# INTERVALLE_FOUDROIEMENTS secondes (s'il n'y a personne à toucher, ils attendent).
func _mettre_a_jour_foudres(delta: float) -> void:
	temps_avant_foudroiement -= delta
	if temps_avant_foudroiement > 0.0:
		return
	if foudroiements_en_attente > 0 and _foudroyer():
		foudroiements_en_attente -= 1
		temps_avant_foudroiement = INTERVALLE_FOUDROIEMENTS
	elif eclairs_en_attente > 0 and _lancer_un_eclair():
		eclairs_en_attente -= 1
		temps_avant_foudroiement = INTERVALLE_FOUDROIEMENTS


# Un éclair classique (pendant qu'il se charge) : sur l'ennemi le plus proche du joueur.
# Renvoie faux s'il n'y a personne à toucher.
func _lancer_un_eclair() -> bool:
	var cible: Ennemi = null
	var meilleure_distance := INF
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi == null or not ennemi.peut_etre_touche():
			continue
		var distance := ennemi.global_position.distance_to(joueur.global_position)
		if distance < meilleure_distance:
			meilleure_distance = distance
			cible = ennemi
	if cible == null:
		return false
	eclat = 1.0
	Eclair.frapper(joueur, cible, _attaque_eclair_bleue(), global_position + Vector3(0.0, -0.5, 0.0))
	return true


# L'attaque de l'éclair des réglages, en bleu comme toute la foudre du nuage (copie faite une fois).
func _attaque_eclair_bleue() -> Attaque:
	if reglages.attaque_eclair != source_eclair:
		source_eclair = reglages.attaque_eclair
		eclair_bleu = null
		if source_eclair != null:
			eclair_bleu = source_eclair.copier()
			eclair_bleu.couleur = COULEUR_FOUDRE
	return eclair_bleu


# Un gros éclair bleu tombe sur l'ennemi qui a le plus d'ennemis autour de lui, et frappe tous
# ceux qui sont dans la zone. Renvoie faux s'il n'y a personne à foudroyer.
# (Pas de recul : il ne pousse pas les Tornades de fuego, inutile d'appeler TornadeFeu.pousser.)
func _foudroyer() -> bool:
	var cible := _meilleure_cible()
	if cible == null:
		return false
	var point := cible.global_position
	var parent := cible.get_parent()
	var rayon := reglages.rayon_foudroiement
	var depart := global_position + Vector3(0.0, -0.5, 0.0)
	# Un éclair principal et deux branches qui tombent dans la zone.
	TraitLumineux.eclair(parent, depart, point + Vector3(0.0, 0.3, 0.0), COULEUR_FOUDRE)
	for i in 2:
		var angle := randf() * TAU
		var cote := Vector3(cos(angle), 0.1, sin(angle)) * rayon * 0.7
		TraitLumineux.eclair(parent, depart, point + cote, COULEUR_FOUDRE)
	DisqueExplosion.afficher(parent, point, rayon, COULEUR_FOUDRE)
	Ressenti.quand_explosion()
	eclat = 1.0
	var attaque := reglages.attaque_foudroiement
	if attaque == null:
		return true
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi == null or not is_instance_valid(ennemi) or not ennemi.peut_etre_touche():
			continue
		if _distance_au_sol(ennemi.global_position, point) > rayon:
			continue
		var coup := attaque.creer_coup(joueur, ennemi.global_position - point)
		coup.degats = reglages.degats_foudroiement
		# Un coup du joueur (partie -1 : ni l'arme ni un sort) : ses bonus et objets comptent.
		joueur.preparer_coup(coup, -1, 0)
		ennemi.recevoir_coup(coup)
	return true


# L'ennemi qui a le plus d'ennemis dans la zone autour de lui (à égalité, le plus proche du
# joueur) ; null s'il n'y a aucun ennemi qu'on peut toucher.
func _meilleure_cible() -> Ennemi:
	var possibles: Array[Ennemi] = []
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi != null and ennemi.peut_etre_touche():
			possibles.append(ennemi)
	var rayon := reglages.rayon_foudroiement
	var meilleure: Ennemi = null
	var meilleur_score := -INF
	for ennemi in possibles:
		var voisins := 0
		for autre in possibles:
			if _distance_au_sol(ennemi.global_position, autre.global_position) <= rayon:
				voisins += 1
		var score := voisins * 1000.0 - ennemi.global_position.distance_to(joueur.global_position)
		if score > meilleur_score:
			meilleur_score = score
			meilleure = ennemi
	return meilleure


# La distance entre deux points vus de dessus (sans compter la hauteur : un corbeau en vol
# est touché comme un ennemi au sol).
static func _distance_au_sol(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _commencer_formation() -> void:
	etat = Etat.FORMATION
	orbes = 0
	orbes_en_vol = 0
	eclairs_en_attente = 0
	foudroiements_en_attente = 0
	temps_soin = 0.0
	taille = 0.0
	_replacer_les_bouffees(1.0)
	materiau.albedo_color = COULEUR_NUAGE
	etiquette.text = "0 / %d" % reglages.orbes_max
	etiquette.visible = true
	global_position = _place_voulue()
	reset_physics_interpolation()
	visible = true


func _commencer_dissipation() -> void:
	etat = Etat.DISSIPATION
	temps_restant = DUREE_DISSIPATION
	pluie.emitting = false
	etiquette.visible = false


# Le nuage rétrécit et ses bouffées s'écartent, puis il disparaît : l'attente commence.
func _dissiper(delta: float) -> void:
	temps_restant -= delta
	var avancee := clampf(1.0 - temps_restant / DUREE_DISSIPATION, 0.0, 1.0)
	corps.scale = Vector3(taille, taille * 0.75, taille * 0.6) * (1.0 - avancee)
	_replacer_les_bouffees(1.0 + avancee)
	# Il s'efface en même temps.
	materiau.albedo_color.a = COULEUR_NUAGE.a * (1.0 - avancee)
	eclat = maxf(eclat - delta * 3.0, 0.0)
	materiau.emission_energy_multiplier = eclat * 2.5
	if temps_restant > 0.0:
		return
	visible = false
	orbes = 0
	eclairs_en_attente = 0
	foudroiements_en_attente = 0
	etat = Etat.ATTENTE
	temps_restant = reglages.delai_entre_nuages


# Place les bouffées, plus ou moins écartées du centre (1 = leur place normale).
func _replacer_les_bouffees(ecart: float) -> void:
	for i in corps.get_child_count():
		var valeurs: Vector4 = BOUFFEES[i]
		(corps.get_child(i) as Node3D).position = Vector3(valeurs.x, valeurs.y, valeurs.z) * ecart


# Construit le nuage (les bouffées), le compteur d'orbes et la pluie.
func _construire() -> void:
	corps = Node3D.new()
	add_child(corps)
	materiau = StandardMaterial3D.new()
	materiau.albedo_color = COULEUR_NUAGE
	# Transparent (le rendu « Compatibility » du web demande la transparence dans le matériau).
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# La lueur bleue (éteinte) qui s'allume un instant quand il foudroie.
	materiau.emission_enabled = true
	materiau.emission = COULEUR_FOUDRE
	materiau.emission_energy_multiplier = 0.0
	# Style toon SANS contour : la coque noire du contour se verrait à travers le nuage.
	StyleToon.rendre_toon(materiau)
	var boule := SphereMesh.new()
	boule.radius = 1.0
	boule.height = 2.0
	boule.radial_segments = 16
	boule.rings = 8
	for valeurs: Vector4 in BOUFFEES:
		var bouffee := MeshInstance3D.new()
		bouffee.mesh = boule
		bouffee.material_override = materiau
		bouffee.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bouffee.position = Vector3(valeurs.x, valeurs.y, valeurs.z)
		bouffee.scale = Vector3.ONE * valeurs.w
		corps.add_child(bouffee)
	_ajouter_les_cornes(corps.get_child(0) as Node3D)
	etiquette = Label3D.new()
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiquette.no_depth_test = true
	etiquette.font_size = 36
	etiquette.outline_size = 10
	etiquette.pixel_size = 0.01
	etiquette.modulate = COULEUR_FOUDRE
	add_child(etiquette)
	pluie = _creer_pluie()
	add_child(pluie)


# Deux petites cornes de Kirin en éclair bleu (étape 327), sur la bouffée du haut (elles suivent
# donc sa taille et son balancement) : chaque corne = 3 bâtons en zigzag.
func _ajouter_les_cornes(bouffee: Node3D) -> void:
	var materiau_corne := StandardMaterial3D.new()
	materiau_corne.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_corne.albedo_color = COULEUR_FOUDRE.lightened(0.35)
	for cote: float in [-1.0, 1.0]:
		var points: Array[Vector3] = [Vector3(cote * 0.35, 0.8, 0.0), Vector3(cote * 0.5, 1.15, 0.0),
			Vector3(cote * 0.36, 1.35, 0.0), Vector3(cote * 0.6, 1.8, 0.0)]
		for i in points.size() - 1:
			var direction := points[i + 1] - points[i]
			var baton := BoxMesh.new()
			baton.size = Vector3(0.09, direction.length() + 0.05, 0.09)
			var segment := MeshInstance3D.new()
			segment.mesh = baton
			segment.material_override = materiau_corne
			segment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			segment.basis = Basis(Quaternion(Vector3.UP, direction.normalized()))
			segment.position = (points[i] + points[i + 1]) * 0.5
			bouffee.add_child(segment)


# La pluie : des gouttes (de fins traits bleus) qui tombent d'une large zone sous le nuage.
# Réglée AVANT d'être ajoutée (un CPUParticles3D émet dès son entrée dans le jeu).
func _creer_pluie() -> CPUParticles3D:
	var particules := CPUParticles3D.new()
	particules.emitting = false
	particules.amount = 220
	particules.lifetime = 0.55
	# Les gouttes déjà tombées ne suivent pas le nuage.
	particules.local_coords = false
	particules.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particules.emission_box_extents = Vector3(7.0, 0.2, 6.0)
	particules.direction = Vector3.DOWN
	particules.spread = 2.0
	particules.gravity = Vector3(0.0, -9.8, 0.0)
	particules.initial_velocity_min = 9.0
	particules.initial_velocity_max = 11.0
	var goutte := BoxMesh.new()
	goutte.size = Vector3(0.03, 0.45, 0.03)
	var materiau_goutte := StandardMaterial3D.new()
	materiau_goutte.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_goutte.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau_goutte.albedo_color = COULEUR_PLUIE
	goutte.material = materiau_goutte
	particules.mesh = goutte
	particules.position = Vector3(0.0, -0.3, 0.0)
	return particules
