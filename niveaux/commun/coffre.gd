# coffre.gd
# Le coffre d'une salle au trésor : il apparaît quand les ennemis sont vaincus.
# En l'ouvrant (E ou B), on choisit 1 trésor parmi 3 (sorts et objets). Une seule fois.
# Le coffre de statistique (coffre_statistique.tscn) est le même coffre, avec un autre
# catalogue (les bonus généraux) et d'autres couleurs. Le trésor de Midas
# (coffre_midas.tscn) propose TOUS les trésors du catalogue, en cartes rangées par élément
# (ListeMidas, étape 263).
# Son allure (étape 194) : le nœud « Modele » (ModeleCoffre) pose un vrai coffre 3D ; les
# boîtes Caisse et Couvercle ne servent plus que si ce modèle ne se charge pas.
extends StaticBody3D

const COULEUR_OUVERT: Color = Color(0.35, 0.3, 0.25)

## Les trésors possibles (sorts et objets).
@export var catalogue: CatalogueBonus
## Le titre et le sous-titre de l'écran de choix.
@export var titre: String = "Trésor !"
@export var sous_titre: String = "Choisis un trésor"
## Si coché : on peut choisir n'importe quel trésor du catalogue (pas encore possédé), dans
## une liste, au lieu de 3 tirés au hasard (le trésor de Midas).
@export var tout_proposer: bool = false
## La boîte de dialogue du coffre vide du trésor de Midas (interface/boite_dialogue.tscn).
@export var scene_dialogue: PackedScene

var ouvert: bool = false
# La liste des trésors (trésor de Midas), et la boîte de dialogue (coffre vide).
var liste: ListeMidas = null
var dialogue: BoiteDialogue = null

@onready var interaction: Interactif = $Interaction
@onready var couvercle: MeshInstance3D = $Couvercle
@onready var etiquette: Label3D = $Etiquette
@onready var modele: ModeleCoffre = get_node_or_null("Modele") as ModeleCoffre


func _ready() -> void:
	# (Coop : les portails attendent que chacun ait ouvert ses coffres, voir Reseau.)
	add_to_group(&"coffres")
	interaction.interagi.connect(_ouvrir)
	# Le vrai coffre 3D remplace les deux boîtes (gardées s'il ne s'est pas construit).
	if modele != null and modele.construit:
		($Caisse as Node3D).visible = false
		couvercle.visible = false


func _ouvrir() -> void:
	if tout_proposer:
		_ouvrir_liste()
		return
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if ouvert or hud == null or catalogue == null:
		return
	_marquer_ouvert()
	hud.ouvrir_tresor(catalogue, titre, sous_titre)


# Le coffre est ouvert : on ne peut plus s'en servir ; le couvercle bascule vers l'arrière
# (animé par le modèle 3D ; sans lui, la boîte du couvercle pivote et devient terne).
func _marquer_ouvert() -> void:
	ouvert = true
	interaction.actif = false
	etiquette.text = "Coffre ouvert"
	if modele != null:
		modele.ouvrir()
		if modele.construit:
			return
	var materiau := StandardMaterial3D.new()
	materiau.albedo_color = COULEUR_OUVERT
	couvercle.material_override = materiau
	couvercle.rotation.x = -1.1


# Le trésor de Midas : la liste de tous les trésors (débloqués, pas encore possédés).
# « Plus tard » referme la liste : le coffre reste fermé, on peut revenir.
func _ouvrir_liste() -> void:
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if ouvert or joueur == null or catalogue == null or scene_dialogue == null:
		return
	var aucun: Array[Bonus] = []
	var offres := catalogue.disponibles_pour(aucun, joueur)
	if offres.is_empty():
		_coffre_vide(joueur)
		return
	if liste == null:
		liste = ListeMidas.new()
		add_child(liste)
	liste.montrer(titre, sous_titre, offres, _quand_tresor_choisi)


# Rien à proposer : comme un coffre normal, de l'Essence à la place. On dit pourquoi : aucun objet
# débloqué chez la Collectionneuse, ou tous les objets débloqués sont déjà à nous.
func _coffre_vide(joueur: Joueur) -> void:
	var debloques := 0
	for bonus in catalogue.bonus:
		if bonus != null and Progression.est_debloque_contenu(bonus.contenu_a_debloquer()):
			debloques += 1
	var raison := "Tu as déjà tous les trésors débloqués !" if debloques > 0 \
		else "Aucun trésor débloqué : achète des objets chez la Collectionneuse."
	if dialogue == null:
		dialogue = scene_dialogue.instantiate() as BoiteDialogue
		add_child(dialogue)
	joueur.gagner_essence(Hud.ESSENCE_COFFRE_VIDE)
	_marquer_ouvert()
	var texte := "%s\n+%d Essence à la place." % [raison, Hud.ESSENCE_COFFRE_VIDE]
	dialogue.montrer(titre, texte, PackedStringArray(["OK"]), func(_index: int) -> void: pass)


# « pris » : l'objet choisi dans la liste, ou null (« Plus tard » : le coffre reste fermé).
func _quand_tresor_choisi(pris: Bonus) -> void:
	if pris == null:
		return
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Joueur
	if joueur == null:
		return
	joueur.appliquer_bonus(pris)
	_marquer_ouvert()
