# zango.gd
# Zango le Dozo, un personnage du hub. Deux onglets :
# - son BESTIAIRE liste tous les ennemis du jeu, avec leurs points de vie et l'expérience qu'ils
#   rapportent, classés par monde d'apparition ; et une catégorie « Partout » pour ceux qui
#   peuvent surgir n'importe où (M le Maudit...). Les listes sont lues dans les mondes (types de
#   salle, mini-boss, boss, et leurs invocations) : un nouvel ennemi ajouté à un monde apparaît
#   ici tout seul ;
# - la SAPOLOGIE (étape 235) : on y change de tenue, gratuitement (catalogue des tenues).
extends StaticBody3D

## Les mondes de la partie, dans l'ordre.
@export var mondes: Array[Monde] = []
## Les ennemis qui peuvent apparaître partout (hors monde).
@export var ennemis_partout: Array[PackedScene] = []
## Les tenues de la Sapologie (donnees/tenues/catalogue.tres).
@export var catalogue_tenues: CatalogueTenues
## La boîte de dialogue (interface/boite_dialogue.tscn).
@export var scene_dialogue: PackedScene

var dialogue: BoiteDialogue = null

@onready var interaction: Interactif = $Interaction


func _ready() -> void:
	interaction.interagi.connect(_montrer_accueil)


# La première page : les deux onglets, Bestiaire et Sapologie.
func _montrer_accueil() -> void:
	var choix := PackedStringArray(["📜 Bestiaire", "✨ Sapologie", "Fermer"])
	var message := "Bienvenue, voyageur ! Que veux-tu voir ?\n" \
		+ "📜 Bestiaire : tous les ennemis, monde par monde.\n" \
		+ "✨ Sapologie : change de tenue, gratuitement."
	_montrer("Zango le Dozo", message, choix, _quand_onglet_choisi)


func _quand_onglet_choisi(index: int) -> void:
	if index == 0:
		_montrer_sommaire()
	elif index == 1:
		_montrer_sapologie("")


func _montrer_sommaire() -> void:
	var choix := PackedStringArray()
	for monde in mondes:
		choix.append(monde.nom)
	choix.append("Partout (hors monde)")
	choix.append("Retour")
	choix.append("Fermer")
	var message := "Bienvenue dans mon bestiaire ! Choisis un monde.\n" \
		+ "PV = points de vie ; XP = expérience rapportée."
	_montrer("Zango le Dozo", message, choix, _quand_monde_choisi)


func _quand_monde_choisi(index: int) -> void:
	if index < mondes.size():
		var monde := mondes[index]
		var fois := monde.multiplicateur_vie_ennemis * Salle.FACTEUR_VIE_ENNEMIS
		var note := "Les ennemis ordinaires ont %s fois leurs PV de base ici, puis +5 %% par salle " \
			% String.num(fois, 2) + "traversée. Boss : PV fixes (déjà comptés). " \
			+ "Les dégâts de tous montent de 4 % par salle traversée, puis de plus en plus " \
			+ "vite après 13 salles (20 salles : × 2,2 ; 40 salles : × 5,8)."
		if monde.multiplicateur_experience != 1.0:
			note += " Ici, l'expérience est multipliée par %s (déjà comptée)." \
				% String.num(monde.multiplicateur_experience, 1)
		# Les élites (étape 248) : à partir du 3e monde.
		if index >= 2:
			note += " Ici, 3 ennemis en plus d'une vague forment un ÉLITE (doré, plus grand) : " \
				+ "PV × 3, coups +30 %, XP et or × 3."
		_montrer_liste(monde.nom, _scenes_du_monde(monde), monde.multiplicateur_vie_ennemis, note,
			monde.multiplicateur_experience)
	elif index == mondes.size():
		var note := "PV de base (× le multiplicateur du monde où il surgit). Les mini-boss des " \
			+ "trois mondes peuvent aussi surgir chez le Parieur."
		_montrer_liste("Partout", ennemis_partout, 1.0, note)
	elif index == mondes.size() + 1:
		_montrer_accueil()


# Une page du bestiaire : une ligne par ennemi.
func _montrer_liste(
	titre: String, scenes: Array[PackedScene], multiplicateur: float, note: String,
	multiplicateur_xp: float = 1.0
) -> void:
	var lignes := PackedStringArray()
	for scene in scenes:
		lignes.append(_ligne(scene, multiplicateur, multiplicateur_xp))
	var message := "\n".join(lignes) + "\n\n" + note
	_montrer(titre, message, PackedStringArray(["Retour", "Fermer"]), _quand_page_fermee)


func _quand_page_fermee(index: int) -> void:
	if index == 0:
		_montrer_sommaire()


# « Loup des glaces — PV 90 — XP 10 » (on fabrique l'ennemi un instant pour lire ses réglages).
# multiplicateur_xp : l'expérience du monde (Monde.multiplicateur_experience).
func _ligne(scene: PackedScene, multiplicateur: float, multiplicateur_xp: float) -> String:
	var ennemi := scene.instantiate() as Ennemi
	var pv: float = (ennemi.get_node("PointsDeVie") as PointsDeVie).maximum
	if ennemi is Boss:
		pv *= Salle.FACTEUR_VIE_BOSS
	else:
		pv *= multiplicateur * Salle.FACTEUR_VIE_ENNEMIS
	var xp := roundi(ennemi.experience_donnee * multiplicateur_xp)
	var ligne := "%s — PV %d — XP %d" % [ennemi.nom_bestiaire, roundi(pv), xp]
	ennemi.free()
	return ligne


# Tous les ennemis d'un monde, sans doublon : ceux des salles, le mini-boss, le boss, puis les
# créatures qu'ils invoquent (boss, nécromancien).
func _scenes_du_monde(monde: Monde) -> Array[PackedScene]:
	var scenes: Array[PackedScene] = []
	for type in monde.types_au_choix:
		for scene in type.ennemis:
			_ajouter(scenes, scene)
	_ajouter(scenes, monde.mini_boss)
	if monde.type_boss != null:
		for scene in monde.type_boss.ennemis:
			_ajouter(scenes, scene)
	for scene: PackedScene in scenes.duplicate():
		var ennemi: Node = scene.instantiate()
		if ennemi is Boss:
			for creature in (ennemi as Boss).creatures:
				_ajouter(scenes, creature)
		var squelette: Variant = ennemi.get("scene_squelette")
		if squelette is PackedScene:
			_ajouter(scenes, squelette as PackedScene)
		ennemi.free()
	return scenes


func _ajouter(scenes: Array[PackedScene], scene: PackedScene) -> void:
	if scene != null and not scene in scenes:
		scenes.append(scene)


# --- Sapologie (étape 235) -----------------------------------------------------------------

# La page des tenues : un bouton par tenue (celle qu'on porte est marquée), et leur description.
# « annonce » : une phrase en tête (ex. « Te voilà en ... ! »), vide à l'ouverture.
func _montrer_sapologie(annonce: String) -> void:
	if catalogue_tenues == null or catalogue_tenues.tenues.is_empty():
		_montrer_accueil()
		return
	var portee := catalogue_tenues.portee()
	var lignes := PackedStringArray()
	var choix := PackedStringArray()
	for tenue in catalogue_tenues.tenues:
		lignes.append("%s : %s" % [tenue.nom_avec_icone(), tenue.description])
		var texte := tenue.nom_avec_icone()
		if tenue == portee:
			texte += " (portée)"
		choix.append(texte)
	choix.append("Retour")
	choix.append("Fermer")
	var message := annonce + "Ici, tu changes de tenue quand tu veux : c'est gratuit !\n" \
		+ "Tu portes : %s.\n\n" % portee.nom_avec_icone() + "\n".join(lignes)
	_montrer("✨ Sapologie", message, choix, _quand_tenue_choisie)


func _quand_tenue_choisie(index: int) -> void:
	var tenues := catalogue_tenues.tenues
	if index < tenues.size():
		var tenue := tenues[index]
		Options.definir_tenue(tenue.resource_path)
		_montrer_sapologie("Te voilà en %s ! Ça te va très bien.\n\n" % tenue.nom)
	elif index == tenues.size():
		_montrer_accueil()


func _montrer(titre: String, message: String, choix: PackedStringArray, rappel: Callable) -> void:
	if scene_dialogue == null:
		return
	if dialogue == null:
		dialogue = scene_dialogue.instantiate() as BoiteDialogue
		add_child(dialogue)
	dialogue.montrer(titre, message, choix, rappel)
