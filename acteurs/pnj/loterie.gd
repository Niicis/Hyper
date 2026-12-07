# loterie.gd
# La salle de la Loterie (étape 200, demande du 05/12/2026) : un forain et sa grande roue.
# Elle apparaît une fois par monde (voir partie.gd, « type_loterie »). Le joueur a UN tirage
# gratuit : il parle au forain, la roue tourne, puis s'arrête sur un lot :
# - un bonus général (Vigueur, Puissance, Agilité ou Concentration), 1 à 3 fois ;
# - 2 niveaux (les montées de niveau habituelles, avec leurs choix) ;
# - 300 pièces d'or ;
# - un trésor de Midas (le coffre apparaît à la place de la roue) ;
# - le « Super bingo » : 5 améliorations générales à choisir, l'une après l'autre (étape 213) ;
# - « Choix supplémentaire » : 3 relances de la boutique du Shopper, pour cette partie ;
# - « Carte de fidélité » : les objets du Shopper coûtent 30 % moins cher, pour cette partie.
# Après le tirage, la roue disparaît.
extends Node3D

# Les sortes de lots de la roue.
enum Lot { BONUS, NIVEAUX, OR, MIDAS, SUPER_BINGO, RELANCES, FIDELITE }

const TITRE: String = "Le forain"
## Les couleurs des parts de la roue (une par lot, dans l'ordre).
const COULEURS: Array[Color] = [
	Color(0.88, 0.16, 0.16), Color(0.98, 0.74, 0.12), Color(0.16, 0.45, 0.88),
	Color(0.2, 0.68, 0.3), Color(0.6, 0.26, 0.78), Color(0.96, 0.5, 0.1), Color(0.1, 0.66, 0.68),
	Color(0.9, 0.35, 0.6), Color(0.45, 0.78, 0.18), Color(0.3, 0.3, 0.85), Color(0.85, 0.6, 0.35),
]
const COULEUR_ANNONCE: Color = Color(1.0, 0.82, 0.3)

## Les bonus généraux de la roue (une part chacun) : Vigueur, Puissance, Agilité, Concentration.
@export var bonus_generaux: Array[Bonus] = []
## Un bonus général tombe de 1 à ce nombre de fois.
@export var prises_max_bonus: int = 3
## Niveaux gagnés avec la part « niveaux ».
@export var nombre_niveaux: int = 2
## Pièces d'or de la part « or ».
@export var or_gagne: int = 300
## « Super bingo » : nombre d'améliorations générales à choisir.
@export var nombre_bingo: int = 5
## « Choix supplémentaire » : relances de la boutique du Shopper gagnées (pour la partie).
@export var relances_boutique: int = 3
## « Carte de fidélité » : part du prix en moins chez le Shopper (0,3 = -30 %), pour la partie.
## Une 2e carte réduit encore les prix (-30 % du nouveau prix).
@export_range(0.0, 0.9) var reduction_fidelite: float = 0.3
## Le trésor de Midas (niveaux/commun/coffre_midas.tscn).
@export var scene_coffre_midas: PackedScene
## La boîte de dialogue (interface/boite_dialogue.tscn).
@export var scene_dialogue: PackedScene
## Le modèle 3D du forain : le mage, en costume rouge et or (donnees/modeles/forain.tres).
@export var modele: DescriptionModele

# Les lots de la roue : { "genre", "bonus", "icone", "texte", "nom", "couleur" }.
var lots: Array[Dictionary] = []
var dialogue: BoiteDialogue = null
var anime: ModeleAnime = null
var tirage_fait: bool = false
# L'heure (en secondes) pour faire flotter les ballons.
var temps: float = 0.0

@onready var roue: RoueLoterie = $Roue
@onready var interaction: Interactif = $Forain/Interaction
@onready var ballons: Node3D = $Ballons


func _ready() -> void:
	_preparer_lots()
	roue.remplir(lots)
	interaction.interagi.connect(_parler)
	# Le modèle 3D se pose dans le nœud « Modele » ; la forme simple est alors cachée.
	var support := $Forain/Modele as Node3D
	anime = ModeleAnime.creer(support, modele)
	if anime != null:
		for enfant in support.get_children():
			if enfant != anime:
				(enfant as Node3D).visible = false


func _process(delta: float) -> void:
	if anime != null:
		anime.mettre_a_jour(delta, 0.0)
	# Les ballons montent et descendent doucement.
	temps += delta
	if ballons != null:
		ballons.position.y = sin(temps * 1.6) * 0.08


# La liste des lots : un par bonus général, puis les niveaux, l'or, le trésor de Midas,
# le Super bingo, les relances de la boutique et la carte de fidélité.
func _preparer_lots() -> void:
	for bonus in bonus_generaux:
		if bonus != null:
			lots.append({
				"genre": Lot.BONUS, "bonus": bonus, "icone": bonus.icone,
				"texte": "×1-%d" % prises_max_bonus, "nom": bonus.nom,
			})
	lots.append({
		"genre": Lot.NIVEAUX, "icone": "⭐", "texte": "+%d niv" % nombre_niveaux,
		"nom": "%d niveaux" % nombre_niveaux,
	})
	lots.append({
		"genre": Lot.OR, "icone": "🪙", "texte": str(or_gagne), "nom": "%d pièces d'or" % or_gagne,
	})
	if scene_coffre_midas != null:
		lots.append({
			"genre": Lot.MIDAS, "icone": "👑", "texte": "Midas", "nom": "Un trésor de Midas",
		})
	lots.append({
		"genre": Lot.SUPER_BINGO, "icone": "🎰", "texte": "Bingo",
		"nom": "SUPER BINGO : %d améliorations générales" % nombre_bingo,
	})
	lots.append({
		"genre": Lot.RELANCES, "icone": "🔄", "texte": "+%d" % relances_boutique,
		"nom": "Choix supplémentaire : %d relances chez le Shopper" % relances_boutique,
	})
	var pourcentage := roundi(reduction_fidelite * 100.0)
	lots.append({
		"genre": Lot.FIDELITE, "icone": "🎫", "texte": "-%d%%" % pourcentage,
		"nom": "Carte de fidélité : -%d %% chez le Shopper" % pourcentage,
	})
	for i in lots.size():
		lots[i]["couleur"] = COULEURS[i % COULEURS.size()]


func _parler() -> void:
	if tirage_fait or scene_dialogue == null:
		return
	if dialogue == null:
		dialogue = scene_dialogue.instantiate() as BoiteDialogue
		add_child(dialogue)
	var noms := PackedStringArray()
	for bonus in bonus_generaux:
		if bonus != null:
			noms.append(bonus.nom)
	var message := "Approchez, approchez ! Un tirage GRATUIT de la grande roue !\n" \
		+ "Un seul, et la roue s'en va...\n" \
		+ "À gagner : %s (1 à %d fois !), %d niveaux, %d 🪙, un trésor de Midas,\n" \
		% [", ".join(noms), prises_max_bonus, nombre_niveaux, or_gagne] \
		+ "le SUPER BINGO (%d améliorations générales !), %d relances chez le Shopper " \
		% [nombre_bingo, relances_boutique] \
		+ "ou une carte de fidélité (-%d %% chez le Shopper) !" % roundi(reduction_fidelite * 100.0)
	var choix := PackedStringArray(["Tourner la roue !", "Plus tard"])
	dialogue.montrer(TITRE, message, choix, _quand_choisi)


func _quand_choisi(choix: int) -> void:
	if choix != 0 or tirage_fait:
		return
	tirage_fait = true
	interaction.actif = false
	# Le forain lance la roue d'un grand geste.
	if anime != null:
		anime.jouer_action("Spellcast_Long")
	# La boîte de dialogue relance le jeu à la fin de cette image : on attend l'image suivante.
	await get_tree().process_frame
	var index := randi_range(0, lots.size() - 1)
	roue.tourner(index)
	await roue.arretee
	_donner_lot(lots[index])
	if anime != null:
		anime.jouer_action("Cheer")
	# Un instant pour voir le lot sous l'aiguille, puis la roue disparaît.
	await get_tree().create_timer(1.5, false).timeout
	var lieu := roue.global_position
	EffetPonctuel.creer(
		LanceurSort.SCENE_ECLAT_LANCER, get_parent(), lieu + Vector3(0.0, 1.5, 0.0), 3.0,
		RoueLoterie.COULEUR_OR
	)
	roue.disparaitre()
	# Le trésor de Midas apparaît à la place de la roue.
	if lots[index]["genre"] == Lot.MIDAS and scene_coffre_midas != null:
		var coffre := scene_coffre_midas.instantiate() as Node3D
		get_parent().add_child(coffre)
		coffre.global_position = lieu + Vector3(0.0, 0.0, 0.4)


# Le lot tiré : on le donne au joueur et on l'annonce en grand.
func _donner_lot(lot: Dictionary) -> void:
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if joueur == null:
		return
	var texte := "%s %s !" % [lot["icone"], lot["nom"]]
	match lot["genre"]:
		Lot.BONUS:
			var bonus := lot["bonus"] as Bonus
			var nombre := randi_range(1, prises_max_bonus)
			for i in nombre:
				joueur.appliquer_bonus(bonus)
			texte = "%s %s × %d !" % [bonus.icone, bonus.nom, nombre]
		Lot.NIVEAUX:
			# L'expérience des prochains niveaux : la jauge garde ce qu'elle avait déjà.
			var experience := joueur.experience
			var montant := 0.0
			for i in nombre_niveaux:
				montant += experience.necessaire_au_niveau(experience.niveau + i)
			experience.gagner(montant)
			# Coop : l'expérience est commune, les autres joueurs la reçoivent aussi.
			Reseau.partager_experience(montant)
		Lot.OR:
			joueur.gagner_or(or_gagne)
		Lot.MIDAS:
			texte = "👑 Un trésor de Midas !"
		Lot.SUPER_BINGO:
			if hud != null:
				hud.offrir_bonus_general(nombre_bingo, "🎰 Super bingo !")
		Lot.RELANCES:
			joueur.relances_boutique += relances_boutique
		Lot.FIDELITE:
			joueur.facteur_prix_boutique *= 1.0 - reduction_fidelite
	if hud != null:
		hud.annoncer("Loterie : " + texte, COULEUR_ANNONCE)
