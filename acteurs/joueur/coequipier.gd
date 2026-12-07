# coequipier.gd
# Le héros d'un autre joueur, vu dans notre hub (coop, étape 302). Il ne fait que suivre les
# positions reçues par l'autoload Reseau, en glissant doucement de l'une à l'autre.
# Il disparaît s'il ne reçoit plus rien (l'autre est parti en partie ou s'est déconnecté).
class_name Coequipier
extends Node3D

const FICHE: DescriptionModele = preload("res://donnees/modeles/chevalier.tres")
const DELAI_DISPARITION: float = 1.5
const COULEUR_NOM: Color = Color(0.55, 0.85, 1.0)

var cible: Vector3 = Vector3.ZERO
var angle_cible: float = 0.0
var vitesse: float = 0.0
var sans_nouvelles: float = 0.0
var anime: ModeleAnime = null
var etiquette: Label3D = null
var nom: String = ""
# À terre (0 PV en coop) : il est couché ; rester à côté de lui le relève (voir Reseau).
var a_terre: bool = false


static func creer(parent: Node, lieu: Vector3) -> Coequipier:
	var coequipier := Coequipier.new()
	coequipier.name = "Coequipier"
	coequipier.cible = lieu
	parent.add_child(coequipier)
	coequipier.global_position = lieu
	return coequipier


func _ready() -> void:
	anime = ModeleAnime.creer(self, FICHE)
	etiquette = Label3D.new()
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiquette.no_depth_test = true
	etiquette.font_size = 28
	etiquette.outline_size = 8
	etiquette.pixel_size = 0.01
	etiquette.modulate = COULEUR_NOM
	etiquette.position.y = 2.3
	add_child(etiquette)


func recevoir(lieu: Vector3, angle: float, nouvelle_vitesse: float, nouveau_nom: String) -> void:
	cible = lieu
	angle_cible = angle
	vitesse = nouvelle_vitesse
	sans_nouvelles = 0.0
	nom = nouveau_nom
	if not a_terre:
		etiquette.text = nom + ("\n(en pause)" if en_pause else "")


func mettre_a_terre(oui: bool) -> void:
	if oui == a_terre:
		return
	a_terre = oui
	if anime != null:
		if a_terre:
			anime.mourir()
		else:
			anime.est_mort = false
			anime.arreter_action()
	etiquette.text = nom + ("\nÀ terre : reste à côté pour le relever" if a_terre else "")


var en_pause: bool = false
var fiche_actuelle: String = ""
var arme_actuelle: String = ""


# Son modèle (le héros qu'il a choisi) et l'arme qu'il tient, envoyés par son téléphone.
func habiller(chemin_fiche: String, arme: String) -> void:
	if chemin_fiche != fiche_actuelle and not chemin_fiche.is_empty():
		var fiche := load(chemin_fiche) as DescriptionModele
		if fiche != null:
			fiche_actuelle = chemin_fiche
			if anime != null:
				anime.queue_free()
			anime = ModeleAnime.creer(self, fiche)
			arme_actuelle = ""
	if anime != null and arme != arme_actuelle:
		arme_actuelle = arme
		anime.montrer_objets(arme)


var auras: Dictionary = {}


# Les auras de ses statuts (Surcharge, Plasma, Aspiration...) : seulement l'image. Une aura qui agit
# (l'Aspiration attire les ennemis) ne doit pas agir une 2e fois ici : sa force est mise à zéro.
func montrer_auras(chemins: PackedStringArray) -> void:
	for chemin: String in auras.keys():
		if not chemin in chemins:
			if is_instance_valid(auras[chemin]):
				(auras[chemin] as Node).queue_free()
			auras.erase(chemin)
	for chemin in chemins:
		if auras.has(chemin):
			continue
		var statut := load(chemin) as Statut
		if statut == null or statut.scene_pendant == null:
			continue
		var aura := statut.scene_pendant.instantiate()
		if "vitesse" in aura:
			aura.set("vitesse", 0.0)
		add_child(aura)
		auras[chemin] = aura


# Ses gestes : une attaque (numéro du geste, durée), une roulade ou un sort (leur durée).
func jouer(nom_geste: String, chemin: String, valeur: float) -> void:
	if anime == null or a_terre:
		return
	match nom_geste:
		"attaque":
			# « chemin » est ici le numéro du geste (coup d'épée, estoc...).
			anime.jouer_action(anime.description.animation_du_geste(int(chemin) as Attaque.Geste), valeur)
		"roulade":
			anime.jouer_action(anime.description.anim_roulade, valeur)
		"sort":
			anime.jouer_action(anime.description.anim_sort, valeur)


# Un joueur en pause (menu, choix de carte) : les ennemis l'attendent ; on l'affiche sous son nom.
func mettre_en_pause(oui: bool) -> void:
	if oui == en_pause or a_terre:
		return
	en_pause = oui
	etiquette.text = nom + ("\n(en pause)" if en_pause else "")


# part : de 0 à 1, l'avancée de la relève (affichée au-dessus de lui).
func montrer_releve(part: float) -> void:
	if not a_terre:
		return
	if part <= 0.0:
		etiquette.text = nom + "\nÀ terre : reste à côté pour le relever"
	else:
		etiquette.text = nom + "\nRelève : %d %%" % roundi(part * 100.0)


func _process(delta: float) -> void:
	sans_nouvelles += delta
	if sans_nouvelles > DELAI_DISPARITION:
		queue_free()
		return
	# On rattrape la dernière position reçue (15 par seconde) sans saccade.
	var poids := 1.0 - exp(-12.0 * delta)
	global_position = global_position.lerp(cible, poids)
	rotation.y = lerp_angle(rotation.y, angle_cible, poids)
	if anime != null:
		anime.mettre_a_jour(delta, vitesse)
