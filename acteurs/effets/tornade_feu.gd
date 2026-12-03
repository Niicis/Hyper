# tornade_feu.gd
# La Tornade de fuego : une tornade de feu qui tourbillonne sur place et brûle, à chaque
# seconde, les ennemis qui s'y trouvent. Elle naît d'une réaction élémentaire (un coup de
# VENT sur un ennemi qui a 10 Brûlures ou plus : voir reaction_elementaire.gd).
# Les attaques du joueur qui déplacent les ennemis (Bourrasque, combo du vent...) la
# poussent aussi, ou l'attirent. Avec « Tempête de fuego 2 », elle laisse une traînée de feu.
# Son dessin (un entonnoir, des anneaux et des flammes qui tournent) est fabriqué ici, en code.
class_name TornadeFeu
extends Node3D

# Toutes les tornades (les attaques du joueur les cherchent dans ce groupe pour les pousser).
const GROUPE: StringName = &"tornades"
# Le rayon de son dessin (vu de dessus), pour une tornade de taille normale.
const RAYON: float = 1.6
# Elle brûle les ennemis dans un rayon 50 % plus grand que son dessin (étape 166).
const AGRANDISSEMENT_ZONE: float = 1.5
const HAUTEUR: float = 3.2
# Temps (s) entre deux fois où elle brûle (les premiers dégâts sont tout de suite).
const INTERVALLE: float = 1.0
# Une poussée ralentit comme le recul d'un ennemi (voir Ennemi.FREINAGE_RECUL).
const FREINAGE: float = 20.0
# Elle reste à cette distance (m) des bords du sol.
const MARGE_MURS: float = 1.0
# Dernier moment (s) : elle rétrécit et s'efface.
const DUREE_DISPARITION: float = 0.4
const NOMBRE_ANNEAUX: int = 5
const NOMBRE_FLAMMES: int = 8
const COULEUR_BAS: Color = Color(1.0, 0.85, 0.3)
const COULEUR_HAUT: Color = Color(1.0, 0.3, 0.08)

var source: Joueur = null
# Le statut dont elle reprend la couleur des chiffres de dégâts (la Brûlure).
var statut: Statut = null
var duree: float = 5.0
var degats_par_seconde: float = 100.0
# Sa taille (1 = normale) : proportionnelle aux brûlures consommées (10 -> 1 ; 15 -> 1,5).
var taille: float = 1.0
var temps_restant: float = 0.0
var temps_avant_degats: float = 0.0
var temps: float = 0.0
# Sa vitesse quand une attaque la pousse ; elle ralentit peu à peu.
var recul: Vector3 = Vector3.ZERO
# Le rectangle du sol où elle doit rester (vide si on ne le trouve pas).
var sol: Rect2 = Rect2()
var anneaux: Array[MeshInstance3D] = []
var flammes: Array[MeshInstance3D] = []
var materiaux: Array[StandardMaterial3D] = []
var entonnoir: MeshInstance3D = null
# La carte « Tempête de fuego 2 » du joueur, s'il l'a (sinon : pas de traînée).
var trainee: AmeliorationTraineeTornade = null
var trace_posee: bool = false
var derniere_trace: Vector3 = Vector3.ZERO


# Appelée par la réaction élémentaire, avant de l'ajouter à la salle.
func preparer(
	lanceur: Joueur, secondes: float, degats: float, statut_couleur: Statut, sa_taille: float
) -> void:
	source = lanceur
	duree = secondes
	degats_par_seconde = degats
	statut = statut_couleur
	taille = maxf(sa_taille, 0.1)


func _ready() -> void:
	add_to_group(GROUPE)
	temps_restant = duree
	sol = Salle.limites_du_sol(self, MARGE_MURS)
	_construire()
	if is_instance_valid(source):
		for objet in source.objets:
			if objet is AmeliorationTraineeTornade:
				trainee = objet as AmeliorationTraineeTornade


# L'entonnoir (un cône, pointe en bas), des anneaux de plus en plus larges en montant,
# et de petites flammes qui tournent autour.
func _construire() -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = RAYON * 0.85
	cone.bottom_radius = 0.2
	cone.height = HAUTEUR
	entonnoir = _ajouter_forme(cone, Vector3(0.0, HAUTEUR / 2.0, 0.0), COULEUR_HAUT, 0.3)
	for i in NOMBRE_ANNEAUX:
		var t := float(i) / float(NOMBRE_ANNEAUX - 1)
		var anneau := TorusMesh.new()
		anneau.inner_radius = lerpf(0.25, RAYON * 0.8, t)
		anneau.outer_radius = anneau.inner_radius + lerpf(0.1, 0.22, t)
		var hauteur := lerpf(0.25, HAUTEUR - 0.2, t)
		var couleur := COULEUR_BAS.lerp(COULEUR_HAUT, t)
		anneaux.append(_ajouter_forme(anneau, Vector3(0.0, hauteur, 0.0), couleur, 0.75))
	for i in NOMBRE_FLAMMES:
		var flamme := BoxMesh.new()
		flamme.size = Vector3(0.16, 0.3, 0.16)
		flammes.append(_ajouter_forme(flamme, Vector3.ZERO, COULEUR_BAS, 0.9))


# Ajoute une forme semi-transparente, sans lumière ni ombre (bien visible partout).
func _ajouter_forme(
	forme: PrimitiveMesh, position_locale: Vector3, couleur: Color, opacite: float
) -> MeshInstance3D:
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# On voit aussi l'intérieur du cône.
	materiau.cull_mode = BaseMaterial3D.CULL_DISABLED
	materiau.albedo_color = Color(couleur, opacite)
	materiaux.append(materiau)
	forme.material = materiau
	var morceau := MeshInstance3D.new()
	morceau.mesh = forme
	morceau.position = position_locale
	morceau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(morceau)
	return morceau


func _physics_process(delta: float) -> void:
	temps_restant -= delta
	if temps_restant <= 0.0:
		queue_free()
		return
	temps += delta
	_animer()
	_avancer(delta)
	_laisser_trainee()
	temps_avant_degats -= delta
	if temps_avant_degats <= 0.0:
		temps_avant_degats += INTERVALLE
		_bruler()


# Les anneaux ondulent (chacun avec un décalage), les flammes montent en spirale,
# et la tornade rétrécit pendant ses derniers instants.
func _animer() -> void:
	for i in anneaux.size():
		var anneau := anneaux[i]
		var phase := temps * 7.0 + i * 0.9
		var ecart := 0.08 + 0.04 * i
		anneau.position.x = cos(phase) * ecart
		anneau.position.z = sin(phase) * ecart
	for i in flammes.size():
		# Chaque flamme monte du bas vers le haut en tournant, puis recommence.
		var montee := fmod(temps * 0.8 + float(i) / NOMBRE_FLAMMES, 1.0)
		var angle_flamme := temps * 9.0 + i * TAU / NOMBRE_FLAMMES
		var rayon := lerpf(0.3, RAYON * 0.9, montee)
		flammes[i].position = Vector3(
			cos(angle_flamme) * rayon, montee * HAUTEUR, sin(angle_flamme) * rayon
		)
		flammes[i].rotation.y = -angle_flamme
	entonnoir.rotation.y = temps * 5.0
	var echelle := clampf(temps_restant / DUREE_DISPARITION, 0.05, 1.0)
	# Elle apparaît aussi en grandissant très vite.
	echelle = minf(echelle, clampf(temps / 0.2, 0.05, 1.0))
	# Puis on la met à sa taille (selon le nombre de brûlures consommées).
	echelle *= taille
	scale = Vector3(echelle, echelle, echelle)


# Poussée par une attaque : elle glisse, ralentit, et reste sur le sol de la salle.
func _avancer(delta: float) -> void:
	if recul == Vector3.ZERO:
		return
	global_position += recul * delta
	recul = recul.move_toward(Vector3.ZERO, FREINAGE * delta)
	if sol.has_area():
		global_position.x = clampf(global_position.x, sol.position.x, sol.end.x)
		global_position.z = clampf(global_position.z, sol.position.y, sol.end.y)


# Tempête de fuego 2 : une zone de feu au départ, puis une à chaque fois que la tornade a
# avancé de « espacement » mètres. Chaque zone dure le reste de la vie de la tornade + 2 s.
func _laisser_trainee() -> void:
	if trainee == null or trainee.scene_zone == null:
		return
	if trace_posee and global_position.distance_to(derniere_trace) < trainee.espacement:
		return
	trace_posee = true
	derniere_trace = global_position
	var zone := trainee.scene_zone.instantiate() as ZoneElement
	zone.element = trainee.element_trainee
	zone.source = source if is_instance_valid(source) else null
	zone.duree = temps_restant + trainee.duree_apres
	get_parent().add_child(zone)
	zone.global_position = global_position + Vector3(0.0, 0.02, 0.0)


# Brûle chaque ennemi assez proche (dégâts « dans le temps » : ils ne l'interrompent pas).
# La zone : 50 % plus large que son dessin, et plus grande pour une plus grosse tornade.
func _bruler() -> void:
	var rayon_zone := RAYON * AGRANDISSEMENT_ZONE * taille
	var lanceur: Joueur = source if is_instance_valid(source) else null
	var degats := degats_par_seconde
	# Les améliorations de la brûlure (Fournaise) la renforcent aussi.
	if lanceur != null and statut != null:
		degats *= float(lanceur.multiplicateurs_statuts.get(statut.tag, 1.0))
	for noeud in get_tree().get_nodes_in_group(&"ennemis"):
		var ennemi := noeud as Ennemi
		if ennemi == null or not ennemi.peut_etre_touche():
			continue
		var ecart := ennemi.global_position - global_position
		ecart.y = 0.0
		if ecart.length() <= rayon_zone:
			ennemi.subir_degats_statut(degats, statut, lanceur)


# Une attaque du joueur qui la touche (appelé par son combat et ses sorts) : si cette attaque
# déplace les ennemis, elle la pousse de la même façon (même force, même direction) ; les
# premiers coups du combo du vent l'attirent vers le joueur, comme ils attirent les ennemis.
func pousser(joueur: Joueur, attaque: Attaque, partie: int, numero: int) -> void:
	var vers_tornade := global_position - joueur.global_position
	var coup := attaque.creer_coup(joueur, vers_tornade)
	var deplace := absf(coup.recul) >= Ennemi.RECUL_DEPLACEMENT
	# (La même règle que Joueur._appliquer_attraction.)
	var attire := partie == Arme.Partie.COMBO and numero < joueur.combat.arme.combo.size()
	for element in coup.elements:
		if element.recul_bonus > 0.0 or element.attraction_combo > 0.0:
			deplace = true
		if attire and element.attraction_combo > 0.0:
			coup.recul = -element.attraction_combo
	if not deplace:
		return
	var sens := Vector3(vers_tornade.x, 0.0, vers_tornade.z).normalized()
	recul = sens * coup.recul
