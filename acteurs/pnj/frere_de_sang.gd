# frere_de_sang.gd
# Le Frère de sang, le personnage de la salle du même nom (salle spéciale rare, comme le
# Parieur). Il ressemble au joueur, mais tout noir, avec une cape rouge. Un PACTE DE SANG
# (étape 326, demande du 12/12/2026) : une amélioration (choisie comme une montée de niveau :
# un élément ou « Neutre », puis 1 bonus parmi 3, sans gagner de niveau) contre une part des
# PV max, prise sur la vie actuelle : 10 % la 1re fois, puis 5 % de plus à chaque pacte
# (15 %, 20 %...). Autant de fois qu'on veut, tant qu'il reste au moins 1 PV après avoir payé.
extends StaticBody3D

## Prix du 1er pacte, et ce qu'il gagne à chaque pacte (en part des PV max).
const PART_PREMIER_PACTE: float = 0.10
const PART_EN_PLUS_PAR_PACTE: float = 0.05
const TITRE: String = "Le Frère de sang"
## L'animation jouée quand on accepte son pacte (celle du chevalier KayKit : bras levé).
const ANIMATION_PACTE: String = "Cheer"

## La boîte de dialogue (interface/boite_dialogue.tscn).
@export var scene_dialogue: PackedScene
## Son modèle 3D (étape 195) : le chevalier du héros, repeint en noir avec une cape rouge
## (donnees/modeles/frere_de_sang.tres). Sans modèle, il garde sa forme simple (capsule).
@export var modele: DescriptionModele

var dialogue: BoiteDialogue = null
var pactes: int = 0
var pacte_propose: bool = false
var anime: ModeleAnime = null

@onready var interaction: Interactif = $Interaction


func _ready() -> void:
	interaction.interagi.connect(_parler)
	# Le modèle 3D se pose dans le nœud « Modele » (tourné vers le joueur) ; la forme simple
	# (capsule, cape, lame) est alors cachée.
	var support := $Modele as Node3D
	anime = ModeleAnime.creer(support, modele)
	if anime != null:
		for enfant in support.get_children():
			if enfant != anime:
				(enfant as Node3D).visible = false


func _process(delta: float) -> void:
	# Il reste immobile : son animation de repos (et ses gestes, puis le retour au repos).
	if anime != null:
		anime.mettre_a_jour(delta, 0.0)


func _parler() -> void:
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if joueur == null or scene_dialogue == null:
		return
	if dialogue == null:
		dialogue = scene_dialogue.instantiate() as BoiteDialogue
		add_child(dialogue)
	var cout := _cout(joueur)
	var message := "Tu me ressembles, voyageur... Nous sommes du même sang.\n" \
		+ "Une amélioration contre %d PV de ton sang (%d %% de ta vie max)." % [
			cout, roundi(_part_du_pacte() * 100.0)]
	if pactes > 0:
		message = "Encore ? Le prix monte : %d PV (%d %% de ta vie max)." % [
			cout, roundi(_part_du_pacte() * 100.0)]
	var choix := PackedStringArray(["Accepter (-%d PV)" % cout, "Partir"])
	pacte_propose = true
	if not _reste_des_ameliorations(joueur):
		message = "Tu as déjà tout ce que je pourrais t'offrir..."
		choix = PackedStringArray(["Partir"])
		pacte_propose = false
	elif joueur.points_de_vie.actuels - cout < 1.0:
		message += "\nTu n'as plus assez de sang à donner. Reviens soigné."
		choix = PackedStringArray(["Partir"])
		pacte_propose = false
	dialogue.montrer(TITRE, message, choix, _quand_choisi)


# La part des PV max que coûte le prochain pacte (10 %, 15 %, 20 %...).
func _part_du_pacte() -> float:
	return PART_PREMIER_PACTE + PART_EN_PLUS_PAR_PACTE * pactes


func _cout(joueur: Joueur) -> int:
	return ceili(joueur.points_de_vie.maximum * _part_du_pacte())


func _quand_choisi(choix: int) -> void:
	if not pacte_propose or choix != 0:
		return
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if joueur == null:
		return
	var cout := _cout(joueur)
	if joueur.points_de_vie.actuels - cout < 1.0:
		return
	# Le prix est payé directement en vie (ni protection, ni esquive : ce n'est pas un coup).
	joueur.points_de_vie.subir_degats(cout)
	ChiffreDegats.afficher(joueur, cout, Color(0.85, 0.1, 0.1))
	pactes += 1
	# Il lève son épée, satisfait du pacte.
	if anime != null:
		anime.jouer_action(ANIMATION_PACTE)
	# La boîte de dialogue relance le jeu à la fin de cette image : on attend l'image suivante
	# pour ouvrir l'écran de choix (sinon il serait aussitôt « dépausé »).
	await get_tree().process_frame
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if hud != null:
		hud.offrir_ameliorations(1, TITRE)


# Reste-t-il une amélioration à proposer ? (Sinon, il ne prend pas de sang pour rien.)
func _reste_des_ameliorations(joueur: Joueur) -> bool:
	var hud := joueur.get_tree().get_first_node_in_group(&"hud") as Hud
	if hud == null or hud.catalogue == null:
		return false
	return not hud.catalogue.disponibles_pour(joueur.bonus_obtenus, joueur).is_empty()
