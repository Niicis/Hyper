# modele_anime.gd
# Un modèle 3D animé (le héros, un ennemi), créé d'après sa fiche (DescriptionModele).
# Il s'occupe de tout ce qui se voit :
# - le style toon (ombres en aplats, contour sombre) sur ses matériaux ;
# - ses animations : repos, marche ou course selon la vitesse, et des « actions »
#   jouées une fois (attaque, roulade, coup reçu, sort...), puis retour aux déplacements ;
# - un voile de couleur par-dessus (rouge quand il est touché, blanc pour un flash...).
# Le personnage lui donne seulement des ordres : mettre_a_jour(), jouer_action(), mourir()...
class_name ModeleAnime
extends Node3D

## Durée (s) du fondu entre deux animations (pour passer de l'une à l'autre en douceur).
const FONDU: float = 0.12
## Pendant une roulade (pivoter_en_avant), le modèle se ramasse en boule : au milieu du tour,
## il ne fait plus que 70 % de sa taille (sa tête ne passe pas sous le sol).
const TAILLE_EN_BOULE: float = 0.7

# Les fichiers de modèles déjà chargés (chemin -> PackedScene). Sans cette mémoire, Godot
# oublierait un modèle dès que le dernier ennemi qui l'utilise disparaît, et devrait le relire
# (un petit à-coup) à chaque nouvelle vague.
static var _scenes_chargees: Dictionary = {}

# La fiche de ce modèle.
var description: DescriptionModele
# Le lecteur d'animations du modèle (AnimationPlayer), s'il en a un.
var lecteur: AnimationPlayer = null
# Toutes les formes du modèle (corps, tête, épée...), pour leur poser le voile.
var formes: Array[MeshInstance3D] = []
# Les matériaux du modèle, copiés rien que pour lui (le teinter ne touche pas les autres).
var materiaux: Array[BaseMaterial3D] = []
# Le voile de couleur posé par-dessus le modèle (material_overlay), et s'il est posé.
var materiau_voile := StandardMaterial3D.new()
var voile_pose: bool = false
# L'action en cours (attaque, roulade...) et le temps qu'il lui reste. Vide = aucune.
var action: String = ""
var temps_action: float = 0.0
var est_mort: bool = false
# Sa taille normale (pour le faire grandir quand il apparaît, ou rétrécir quand il meurt).
var echelle_normale: Vector3 = Vector3.ONE
# Le modèle chargé (le fichier .glb), seul enfant de ce nœud : c'est lui qui tourne en roulade.
var instance_modele: Node3D = null
# Les objets d'arme faits d'une SCÈNE (ex. le kunai de l'arme de jet), accrochés à la main
# droite la première fois qu'ils sont montrés : chemin de la scène -> l'objet.
var objets_en_main: Dictionary = {}
# La course « bras en arrière » (si la fiche la demande), posée sur le squelette.
var bras_en_arriere: CourseBrasEnArriere = null


# Crée le modèle décrit par cette fiche et l'ajoute sous « parent ».
# Renvoie null si la fiche est vide ou si le fichier ne se charge pas : le personnage
# garde alors sa forme simple.
static func creer(parent: Node3D, fiche: DescriptionModele) -> ModeleAnime:
	if fiche == null:
		return null
	var scene := _charger(fiche.fichier)
	if scene == null:
		return null
	var instance := scene.instantiate() as Node3D
	if instance == null:
		return null
	var modele := ModeleAnime.new()
	modele.name = "Modele"
	modele.description = fiche
	modele.add_child(instance)
	parent.add_child(modele)
	modele._preparer(instance)
	return modele


# Charge un fichier de modèle (une seule fois : ensuite, il est gardé en mémoire).
# Renvoie null si le chemin est vide ou si le fichier ne se charge pas.
static func _charger(fichier: String) -> PackedScene:
	if fichier.is_empty():
		return null
	if not _scenes_chargees.has(fichier):
		if not ResourceLoader.exists(fichier):
			return null
		_scenes_chargees[fichier] = load(fichier) as PackedScene
	return _scenes_chargees[fichier] as PackedScene


func _preparer(instance: Node3D) -> void:
	instance_modele = instance
	echelle_normale = Vector3.ONE * description.echelle
	scale = echelle_normale
	if description.demi_tour:
		rotation.y = PI
	_attacher(instance, description.objet_main_droite, description.os_main_droite)
	_attacher(instance, description.objet_main_gauche, description.os_main_gauche)
	_attacher(instance, description.objet_tete, description.os_tete)
	_preparer_materiaux(instance)
	# Le voile : une couleur qui ne tient pas compte de la lumière, transparente.
	materiau_voile.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau_voile.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Posé plus tard (voiler) : on le montre tout de suite au gardien des shaders (étape 210).
	GardeMateriaux.garder(materiau_voile)
	lecteur = instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if lecteur == null:
		return
	if description.course_bras_en_arriere:
		bras_en_arriere = CourseBrasEnArriere.creer(instance)
	# Les animations de déplacement tournent en boucle (les autres se jouent une fois).
	for nom in [description.anim_repos, description.anim_marche, description.anim_course]:
		if lecteur.has_animation(nom):
			lecteur.get_animation(nom).loop_mode = Animation.LOOP_LINEAR
	_jouer(description.anim_repos, 1.0)


# Ajoute un objet à part (une épée, un bouclier, des oreilles...) sur un os du squelette
# (une main, la tête) : un BoneAttachment3D suit cet os pendant les animations, et l'objet
# avec lui. Renvoie l'objet ajouté (null si rien n'a pu être ajouté).
func _attacher(instance: Node3D, fichier: String, nom_os: String) -> Node3D:
	var scene := _charger(fichier)
	var squelettes := instance.find_children("*", "Skeleton3D", true, false)
	if scene == null or squelettes.is_empty():
		return null
	var squelette := squelettes[0] as Skeleton3D
	if squelette.find_bone(nom_os) < 0:
		return null
	var attache := BoneAttachment3D.new()
	attache.bone_name = nom_os
	squelette.add_child(attache)
	var objet := scene.instantiate() as Node3D
	attache.add_child(objet)
	return objet


# Chaque matériau du modèle est copié une fois (avec l'autre image des couleurs, s'il y en
# a une), passé en style toon avec un contour, puis posé sur toutes les formes qui l'utilisaient.
func _preparer_materiaux(instance: Node3D) -> void:
	# Le contour est gonflé dans la taille du fichier : on compense l'échelle du modèle
	# pour garder la même épaisseur à l'écran que les autres personnages.
	var epaisseur := StyleToon.EPAISSEUR_CONTOUR / maxf(description.echelle, 0.01)
	# Une autre image des couleurs (modèle repeint), si la fiche en donne une.
	var image: Texture2D = null
	if not description.texture.is_empty() and ResourceLoader.exists(description.texture):
		image = load(description.texture) as Texture2D
	var copies: Dictionary = {}
	for trouve in instance.find_children("*", "MeshInstance3D", true, false):
		var forme := trouve as MeshInstance3D
		if forme.mesh == null:
			continue
		formes.append(forme)
		for index in forme.mesh.get_surface_count():
			var source := forme.get_active_material(index) as BaseMaterial3D
			if source == null:
				continue
			if not copies.has(source):
				var copie := source.duplicate() as BaseMaterial3D
				if image != null and copie.albedo_texture != null:
					copie.albedo_texture = image
				StyleToon.habiller(copie, epaisseur)
				copies[source] = copie
				materiaux.append(copie)
			forme.set_surface_override_material(index, copies[source] as BaseMaterial3D)


# Montre ou cache les objets du modèle selon l'arme tenue (identifiant de l'arme, ou vide).
func montrer_objets(identifiant_arme: String) -> void:
	for nom in description.objets_caches:
		_montrer(nom, false)
	for identifiant in description.objets_des_armes:
		_montrer(str(description.objets_des_armes[identifiant]), identifiant == identifiant_arme)
	# Deux armes peuvent tenir le même objet : on remontre à la fin celui de l'arme du moment.
	if description.objets_des_armes.has(identifiant_arme):
		_montrer(str(description.objets_des_armes[identifiant_arme]), true)


# « nom » : un objet du fichier du modèle (ex. « 1H_Sword »), ou le chemin d'une scène
# (« res://... », ex. le kunai de l'arme de jet), accrochée à la main droite.
func _montrer(nom: String, visible_ou_non: bool) -> void:
	if nom.begins_with("res://"):
		_montrer_objet_en_main(nom, visible_ou_non)
		return
	var noeud := find_child(nom, true, false) as Node3D
	if noeud != null:
		noeud.visible = visible_ou_non


# Un objet d'arme fait d'une scène : il est accroché à la main droite la première fois qu'il
# faut le montrer, puis simplement montré ou caché.
func _montrer_objet_en_main(chemin: String, visible_ou_non: bool) -> void:
	var objet := objets_en_main.get(chemin) as Node3D
	if objet == null:
		if not visible_ou_non or instance_modele == null:
			return
		objet = _attacher(instance_modele, chemin, description.os_main_droite)
		if objet == null:
			return
		objets_en_main[chemin] = objet
	objet.visible = visible_ou_non


# À appeler à chaque image : repos, marche ou course selon la vitesse (m/s), sauf pendant
# une action. L'animation de marche/course est accélérée ou ralentie pour suivre la vitesse.
func mettre_a_jour(delta: float, vitesse: float) -> void:
	if bras_en_arriere != null and lecteur != null:
		var en_course := lecteur.current_animation == description.anim_course
		bras_en_arriere.suivre(delta, en_course and action.is_empty() and not est_mort)
	if lecteur == null or est_mort:
		return
	if not action.is_empty():
		temps_action -= delta
		if temps_action > 0.0:
			return
		action = ""
	var nom := description.anim_repos
	var rythme := 1.0
	if vitesse > 0.3:
		# Un grand modèle fait de grands pas : ses vitesses de référence grandissent avec lui.
		var marche := maxf(description.vitesse_marche * description.echelle, 0.1)
		var course := maxf(description.vitesse_course * description.echelle, 0.1)
		if vitesse < (marche + course) / 2.0:
			nom = description.anim_marche
			rythme = vitesse / marche
		else:
			nom = description.anim_course
			rythme = vitesse / course
	_jouer(nom, clampf(rythme, 0.5, 2.0))


# Joue une animation une fois (attaque, roulade, sort...), puis reprend les déplacements.
# duree > 0 : l'animation est accélérée ou ralentie pour durer ce temps-là.
# prioritaire = faux : ne coupe pas une autre action déjà en cours (ex. coup reçu).
func jouer_action(nom: String, duree: float = -1.0, prioritaire: bool = true) -> void:
	if lecteur == null or est_mort or nom.is_empty() or not lecteur.has_animation(nom):
		return
	if not prioritaire and not action.is_empty():
		return
	var longueur := lecteur.get_animation(nom).length
	var rythme := 1.0
	if duree > 0.0:
		rythme = clampf(longueur / duree, 0.4, 4.0)
	action = nom
	temps_action = longueur / rythme
	# La même animation qu'avant (2 coups pareils de suite) : on la reprend du début.
	var deja_en_cours := lecteur.current_animation == nom
	_jouer(nom, rythme)
	if deja_en_cours:
		lecteur.seek(0.0, true)


# Joue le geste de cette attaque, calé pour que le coup de l'animation tombe au moment
# où l'attaque touche (la fin de la préparation, plus la moitié de la phase active).
# vitesse_attaque > 1 : l'attaque va plus vite (les phases sont plus courtes).
func jouer_attaque(attaque: Attaque, vitesse_attaque: float = 1.0) -> void:
	if attaque == null:
		return
	var moment := attaque.duree_preparation + attaque.duree_active / 2.0
	var duree := moment / description.moment_du_coup / maxf(vitesse_attaque, 0.01)
	jouer_action(description.animation_du_geste(attaque.geste_reel()), duree)


# Il apparaît : son animation d'apparition (ex. un squelette qui sort de terre), sinon
# il grandit d'un coup (après un instant), comme les formes simples.
func apparaitre(duree: float) -> void:
	if lecteur != null and lecteur.has_animation(description.anim_apparition):
		jouer_action(description.anim_apparition, duree)
		return
	scale = echelle_normale * 0.05
	var animation := create_tween()
	animation.tween_interval(duree * 0.35)
	animation.tween_property(self, "scale", echelle_normale, duree * 0.65) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Fait briller le modèle de cette couleur (ex. un boss énervé). force = 0 : plus de lueur.
func faire_briller(couleur: Color, force: float) -> void:
	for materiau in materiaux:
		materiau.emission_enabled = force > 0.0
		materiau.emission = couleur
		materiau.emission_energy_multiplier = force


# Arrête l'action en cours : il reprend tout de suite ses déplacements.
func arreter_action() -> void:
	action = ""
	temps_action = 0.0


# Fait tourner le modèle vers l'avant, autour d'un point à « hauteur » mètres du sol
# (ex. au niveau de la taille) : angle = 0 -> debout, TAU (un tour complet) -> debout aussi.
# Entre les deux, il se ramasse en boule (TAILLE_EN_BOULE). Sert à la roulade du joueur.
# Un angle NÉGATIF le fait tourner vers l'arrière (le saut périlleux du Parchemin explosif) ;
# « levee » : il est soulevé d'autant de mètres (un saut).
func pivoter_en_avant(angle: float, hauteur: float, levee: float = 0.0) -> void:
	if instance_modele == null:
		return
	if is_zero_approx(angle) and is_zero_approx(levee):
		instance_modele.transform = Transform3D.IDENTITY
		return
	# Le modèle regarde vers +Z dans son fichier (demi_tour) : « vers l'avant » = tourner
	# autour de l'axe X dans le sens positif (le haut du corps part vers +Z).
	var sens := 1.0 if description.demi_tour else -1.0
	# sin(angle / 2) : 0 au début, 1 au milieu du tour, 0 à la fin (absf : dans les deux sens).
	var taille := lerpf(1.0, TAILLE_EN_BOULE, absf(sin(angle / 2.0)))
	var base := Basis(Vector3.RIGHT, angle * sens).scaled(Vector3.ONE * taille)
	# Le point autour duquel il tourne, dans l'espace de ce nœud (qui a déjà l'échelle du modèle).
	var echelle := maxf(description.echelle, 0.01)
	var pivot := Vector3(0.0, hauteur / echelle, 0.0)
	var en_haut := Vector3(0.0, levee / echelle, 0.0)
	# Tourner autour du pivot = le ramener à l'origine, tourner, puis le remettre en place.
	instance_modele.transform = Transform3D(base, pivot - base * pivot + en_haut)


# Il tombe (animation de mort), et ne bouge plus.
func mourir() -> void:
	pivoter_en_avant(0.0, 0.0)
	# La course « bras en arrière » s'arrête net (sa pose ne se mélange pas à la chute).
	if bras_en_arriere != null:
		bras_en_arriere.suivre(1.0, false)
	if lecteur != null and lecteur.has_animation(description.anim_mort):
		lecteur.get_animation(description.anim_mort).loop_mode = Animation.LOOP_NONE
		_jouer(description.anim_mort, 1.0)
	est_mort = true


# Le personnage revient (ex. Buddy après un K.O., étape 273) : on GARDE ce modèle s'il a la
# même fiche, et il se relève (animation de repos). Refaire un modèle tout neuf coûte cher
# (une chute d'images). Renvoie faux s'il faut un modèle neuf (autre fiche) : celui-ci est retiré.
func ranimer(fiche: DescriptionModele) -> bool:
	if fiche != description:
		queue_free()
		return false
	est_mort = false
	action = ""
	temps_action = 0.0
	pivoter_en_avant(0.0, 0.0)
	if lecteur != null:
		_jouer(description.anim_repos, 1.0)
	return true


# Pose un voile de cette couleur par-dessus le modèle. Son alpha règle sa force
# (0 = aucun voile). Ex. Color(1, 0, 0, 0.5) : rouge à moitié.
func voiler(couleur: Color) -> void:
	var poser := couleur.a > 0.01
	if poser:
		materiau_voile.albedo_color = couleur
	if poser == voile_pose:
		return
	voile_pose = poser
	for forme in formes:
		forme.material_overlay = materiau_voile if poser else null


func _jouer(nom: String, rythme: float) -> void:
	if not lecteur.has_animation(nom):
		return
	lecteur.speed_scale = rythme
	if lecteur.current_animation != nom:
		lecteur.play(nom, FONDU)
