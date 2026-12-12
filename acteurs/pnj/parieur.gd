# parieur.gd
# Le Parieur, le personnage de la salle du même nom. Il propose une partie de
# pierre-feuille-ciseaux (choix du 01/12/2026) :
# - le joueur gagne : il prend 1 trésor... ou tente le QUITTE OU DOUBLE : il rejoue ; s'il gagne
#   encore, 2 trésors ; s'il perd, 3 mini-boss surgissent (vaincus : 2 trésors) ;
# - le Parieur gagne : 2 mini-boss surgissent. Une fois vaincus, le Parieur propose une REVANCHE
#   (gagnée : 2 trésors ; perdue : 3 mini-boss, puis 2 trésors), ou de partir sans rien.
# Égalité : on rejoue. Pendant les combats, les portes de la salle disparaissent, et les
# personnages de la salle aussi (lui, et un marchand s'il y en a un) : ils reviennent quand les
# mini-boss sont vaincus (étape 249, demande du 10/12/2026).
# Pierre bat Ciseaux, Ciseaux bat Feuille, Feuille bat Pierre.
# Coop (étape 324) : UN pari pour l'équipe. Le premier qui lui parle le « réserve » (Reseau) ; les
# autres voient « joue avec ... ». Les mini-boss surgissent sur le serveur (donc chez tous), et les
# trésors gagnés vont à CHAQUE joueur (chacun voit apparaître ses coffres).
class_name Parieur
extends StaticBody3D

# Où en est-on avec le Parieur ?
enum Etape { ACCUEIL, REVANCHE, COMBAT, FINI }
# Ce qui se joue dans la manche en cours : la PREMIERE (perdue : 2 mini-boss ; gagnée :
# quitte ou double), ou une manche DOUBLE (gagnée : 2 trésors ; perdue : 3 mini-boss).
enum Enjeu { PREMIERE, DOUBLE }

const COUPS: Array[String] = ["Pierre", "Feuille", "Ciseaux"]
const COULEUR_COMBAT: Color = Color(1.0, 0.2, 0.15)
const COULEUR_GAIN: Color = Color(1.0, 0.85, 0.35)
## La bouffée qui accompagne un personnage qui disparaît ou revient.
const COULEUR_BOUFFEE: Color = Color(0.75, 0.6, 1.0)
const META_ACTIF: StringName = &"interaction_active_avant_combat"

## Les mini-boss qui peuvent surgir (tirés au hasard, sans doublon s'il y en a assez).
@export var mini_boss: Array[PackedScene] = []
## Le coffre au trésor qu'il donne.
@export var scene_coffre: PackedScene
## La boîte de dialogue (interface/boite_dialogue.tscn).
@export var scene_dialogue: PackedScene

var etape: Etape = Etape.ACCUEIL
var enjeu: Enjeu = Enjeu.PREMIERE
var dialogue: BoiteDialogue = null
# Le combat en cours : combien de mini-boss au départ, combien encore debout.
var taille_combat: int = 0
var adversaires_restants: int = 0
# Coop : c'est nous qui jouons avec lui (le serveur nous l'a réservé) ; son nom de départ.
var joue_en_coop: bool = false
var nom_de_base: String = ""

@onready var interaction: Interactif = $Interaction
@onready var nom: Label3D = $Nom


func _ready() -> void:
	add_to_group(&"parieurs")
	nom_de_base = nom.text
	interaction.interagi.connect(_parler)


func _parler() -> void:
	# Coop : on demande d'abord au serveur de nous le réserver (réponse : quand_reserve).
	if Reseau.en_coop() and not joue_en_coop:
		Reseau.reserver_parieur(true)
		return
	match etape:
		Etape.ACCUEIL:
			var message := "Une partie de pierre-feuille-ciseaux ?\n" \
				+ "Si tu gagnes : un trésor... ou quitte ou double.\n" \
				+ "Si tu perds : deux de mes amis vont s'occuper de toi."
			_montrer("Le Parieur", message, PackedStringArray(["Jouer", "Non merci"]), _quand_accueil)
		Etape.REVANCHE:
			var message := "Pas mal... Une revanche ?\n" \
				+ "Si tu gagnes : 2 trésors. Si tu perds : 3 de mes amis."
			var choix := PackedStringArray(["Rejouer", "Partir sans rien"])
			_montrer("Le Parieur", message, choix, _quand_revanche)


func _quand_accueil(choix: int) -> void:
	if choix == 0:
		enjeu = Enjeu.PREMIERE
		_proposer_coup("")
	else:
		_liberer()


func _quand_revanche(choix: int) -> void:
	if choix == 0:
		enjeu = Enjeu.DOUBLE
		_proposer_coup("")
	else:
		_finir_pour_tous("À la prochaine !")


# « avant » : un texte affiché avant la question (le résultat d'une égalité...).
func _proposer_coup(avant: String) -> void:
	_montrer("Pierre, feuille, ciseaux", avant + "Que joues-tu ?", PackedStringArray(COUPS), _jouer)


func _jouer(coup_joueur: int) -> void:
	var coup_parieur := randi_range(0, 2)
	var resume := "Tu joues %s, le Parieur joue %s : " % [COUPS[coup_joueur], COUPS[coup_parieur]]
	if coup_joueur == coup_parieur:
		_proposer_coup(resume + "égalité ! On rejoue.\n\n")
		return
	# (joueur - parieur + 3) % 3 vaut 1 quand le joueur gagne (Feuille 1 contre Pierre 0...).
	var gagne := (coup_joueur - coup_parieur + 3) % 3 == 1
	if enjeu == Enjeu.PREMIERE and gagne:
		var message := resume + "tu gagnes !\n" \
			+ "Tu prends ton trésor, ou tu tentes le quitte ou double ?\n" \
			+ "(Gagné : 2 trésors. Perdu : 3 mini-boss.)"
		var choix := PackedStringArray(["Prendre 1 trésor", "Quitte ou double"])
		_montrer("Gagné !", message, choix, _quand_quitte_ou_double)
	elif enjeu == Enjeu.PREMIERE:
		_lancer_combat(2, resume + "le Parieur gagne !")
	elif gagne:
		_gagner(2, resume + "tu gagnes 2 trésors !", "Bien joué...")
	else:
		_lancer_combat(3, resume + "le Parieur gagne !")


func _quand_quitte_ou_double(choix: int) -> void:
	if choix == 0:
		var annonce := "1 trésor pour chaque joueur !" if Reseau.en_coop() else ""
		_gagner(1, annonce, "Un plaisir.")
	else:
		enjeu = Enjeu.DOUBLE
		_proposer_coup("Quitte ou double !\n\n")


# Le Parieur a gagné : « nombre » mini-boss surgissent, et les portes disparaissent.
# En coop, c'est le serveur qui les fait surgir (chez tous) et qui dit quand ils sont vaincus.
func _lancer_combat(nombre: int, texte: String) -> void:
	_commencer_combat(nombre, texte)
	if Reseau.en_coop():
		Reseau.partager_parieur(&"combat", nombre, texte, "")
		return
	var joueur := get_tree().get_first_node_in_group(&"joueur") as Node3D
	for ennemi in faire_surgir(nombre, joueur.global_position if joueur != null else global_position):
		ennemi.points_de_vie.mort.connect(_quand_adversaire_tombe)
		adversaires_restants += 1


func _commencer_combat(nombre: int, texte: String) -> void:
	etape = Etape.COMBAT
	interaction.actif = false
	taille_combat = nombre
	adversaires_restants = 0
	_annoncer("%s\n%d mini-boss surgissent !" % [texte, nombre], COULEUR_COMBAT)
	var partie := get_tree().get_first_node_in_group(&"partie")
	if partie != null:
		partie.call("retirer_portes")
	_cacher_les_personnages(true)


# Fait surgir « nombre » mini-boss loin de « depart » (en coop : appelé sur le serveur).
func faire_surgir(nombre: int, depart: Vector3) -> Array[Ennemi]:
	var surgis: Array[Ennemi] = []
	var scenes := mini_boss.duplicate()
	scenes.shuffle()
	var positions := _positions_combat(nombre, depart)
	for i in mini(nombre, positions.size()):
		if scenes.is_empty():
			break
		var ennemi := (scenes[i % scenes.size()] as PackedScene).instantiate() as Ennemi
		# Ils frappent aussi fort que les ennemis de la salle (la difficulté monte), et ont
		# +20 % de PV comme tous les boss (étape 228).
		if get_parent() is Salle:
			ennemi.multiplicateur_degats = (get_parent() as Salle).multiplicateur_degats
			ennemi.renforcer_vie(Salle.FACTEUR_VIE_BOSS)
		get_parent().add_child(ennemi)
		ennemi.global_position = positions[i]
		ennemi.reset_physics_interpolation()
		surgis.append(ennemi)
	return surgis


# Où ils surgissent : les points d'apparition les plus loin du joueur (dans une salle), sinon
# en cercle autour du Parieur (bac à sable).
func _positions_combat(nombre: int, depart: Vector3) -> Array[Vector3]:
	if get_parent() is Salle:
		return (get_parent() as Salle).points_loin_de(depart, nombre)
	var positions: Array[Vector3] = []
	for i in nombre:
		positions.append(global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / nombre) * 6.0)
	return positions


func _quand_adversaire_tombe() -> void:
	adversaires_restants -= 1
	if adversaires_restants <= 0:
		combat_fini()


# Les mini-boss sont tous vaincus (en coop : le serveur le dit à tous).
func combat_fini() -> void:
	joue_en_coop = false
	var partie := get_tree().get_first_node_in_group(&"partie")
	if partie != null:
		partie.call("ouvrir_portes")
	_cacher_les_personnages(false)
	if taille_combat >= 3:
		_donner_tresors(2)
		var pour := "chaque joueur" if Reseau.en_coop() else "toi"
		_annoncer("Les mini-boss sont vaincus : 2 trésors pour %s !" % pour, COULEUR_GAIN)
		_terminer("Tu es redoutable...")
	else:
		etape = Etape.REVANCHE
		interaction.actif = true
		nom.text = "Le Parieur\n(une revanche ?)"
		_annoncer("Le Parieur te propose une revanche...", COULEUR_GAIN)


# Les coffres apparaissent devant lui, côte à côte.
func _donner_tresors(nombre: int) -> void:
	if scene_coffre == null:
		return
	for i in nombre:
		var coffre := scene_coffre.instantiate() as Node3D
		get_parent().add_child(coffre)
		var decalage_x := (i - (nombre - 1) / 2.0) * 2.5
		coffre.global_position = global_position + Vector3(decalage_x, 0.0, 2.5)


# Gagné sans combat : les trésors (en coop, chaque joueur reçoit les siens).
func _gagner(nombre: int, annonce: String, fin: String) -> void:
	_donner_tresors(nombre)
	if not annonce.is_empty():
		_annoncer(annonce, COULEUR_GAIN)
	_terminer(fin)
	if Reseau.en_coop():
		Reseau.partager_parieur(&"tresors", nombre, annonce, fin)


func _finir_pour_tous(fin: String) -> void:
	_terminer(fin)
	if Reseau.en_coop():
		Reseau.partager_parieur(&"fin", 0, "", fin)


# Coop : on n'avait finalement pas envie de jouer : le Parieur est libre pour les autres.
func _liberer() -> void:
	if joue_en_coop:
		joue_en_coop = false
		Reseau.reserver_parieur(false)


# Coop : le serveur dit qui joue avec lui (« pris » faux = personne).
func quand_reserve(a_moi: bool, pris: bool, nom_joueur: String) -> void:
	if etape == Etape.COMBAT or etape == Etape.FINI:
		return
	if a_moi:
		if not joue_en_coop:
			joue_en_coop = true
			_parler()
		return
	joue_en_coop = false
	interaction.actif = not pris
	if pris:
		nom.text = "Le Parieur\n(joue avec %s)" % nom_joueur
	else:
		nom.text = "Le Parieur\n(une revanche ?)" if etape == Etape.REVANCHE else nom_de_base


# Coop : ce qu'a donné le pari d'un coéquipier (« sorte » : combat, tresors ou fin).
func appliquer_resultat(sorte: StringName, nombre: int, annonce: String, fin: String) -> void:
	match sorte:
		&"combat":
			_commencer_combat(nombre, annonce)
		&"tresors":
			_donner_tresors(nombre)
			_annoncer(annonce, COULEUR_GAIN)
			_terminer(fin)
		&"fin":
			_terminer(fin)


# C'est fini avec lui : on ne peut plus lui parler.
func _terminer(texte: String) -> void:
	etape = Etape.FINI
	interaction.actif = false
	nom.text = "Le Parieur\n« %s »" % texte


func _montrer(titre: String, message: String, choix: PackedStringArray, rappel: Callable) -> void:
	if scene_dialogue == null:
		return
	if dialogue == null:
		dialogue = scene_dialogue.instantiate() as BoiteDialogue
		add_child(dialogue)
	dialogue.montrer(titre, message, choix, rappel)


func _annoncer(texte: String, couleur: Color) -> void:
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if hud != null:
		hud.annoncer(texte, couleur)


# Les personnages de la salle : lui, et ceux qui ont une interaction (un marchand...), pas les
# coffres. Cachés (ni vus, ni solides, ni à qui parler) pendant le combat, puis de retour.
func _cacher_les_personnages(cacher: bool) -> void:
	var personnages: Array[Node3D] = [self]
	for enfant in get_parent().get_children():
		if enfant != self and enfant is Node3D and enfant.has_node("Interaction") \
				and not enfant.is_in_group(&"coffres"):
			personnages.append(enfant as Node3D)
	for personnage in personnages:
		EffetPonctuel.creer(LanceurSort.SCENE_ECLAT_LANCER, get_parent(),
			personnage.global_position + Vector3.UP, 1.5, COULEUR_BOUFFEE)
		personnage.visible = not cacher
		# Désactivé, un corps solide sort aussi du monde physique (on passe au travers).
		personnage.process_mode = Node.PROCESS_MODE_DISABLED if cacher \
			else Node.PROCESS_MODE_INHERIT
		var son_interaction := personnage.get_node("Interaction") as Interactif
		if son_interaction == null or personnage == self:
			continue
		if cacher:
			son_interaction.set_meta(META_ACTIF, son_interaction.actif)
			son_interaction.actif = false
		else:
			son_interaction.actif = bool(son_interaction.get_meta(META_ACTIF, true))

