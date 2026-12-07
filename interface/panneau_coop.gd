# panneau_coop.gd
# Section « Coop (essai) » de l'onglet Options du menu Pause : pseudo, adresse du relais
# (facultative : vide, le jeu la trouve toute seule), bouton Rejoindre / Quitter et état de la
# connexion. Construite en code.
extends VBoxContainer

const LIGNES_CLAVIER: Array[String] = ["1234567890", "AZERTYUIOP", "QSDFGHJKLM", "WXCVBN-._"]

var champ_pseudo: LineEdit = null
var champ_adresse: LineEdit = null
var bouton: Button = null
var texte_etat: Label = null
# Clavier du jeu (écrans tactiles) : le champ en cours de saisie et les touches.
var clavier: VBoxContainer = null
var champ_actif: LineEdit = null
var majuscules: bool = true
var touches_lettres: Array[Button] = []


func _ready() -> void:
	var titre := Label.new()
	titre.text = "Coop (essai)"
	titre.theme_type_variation = &"Section"
	add_child(titre)
	champ_pseudo = _champ("Ton pseudo", Reseau.pseudo)
	champ_adresse = _champ("Adresse (laisser vide : trouvée toute seule)", "")
	_construire_clavier()
	bouton = Button.new()
	bouton.pressed.connect(_quand_bouton_appuye)
	add_child(bouton)
	texte_etat = Label.new()
	texte_etat.theme_type_variation = &"Explication"
	texte_etat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(texte_etat)
	Reseau.etat_change.connect(_afficher_etat)
	_afficher_etat(Reseau.etat)


func _champ(indication: String, valeur: String) -> LineEdit:
	var champ := LineEdit.new()
	champ.placeholder_text = indication
	champ.text = valeur
	add_child(champ)
	# Au doigt, le clavier du téléphone ne s'ouvre pas pour un champ de Godot (version web) :
	# on montre à la place le clavier du jeu, juste en dessous.
	champ.focus_entered.connect(_ouvrir_clavier.bind(champ))
	return champ


func _ouvrir_clavier(champ: LineEdit) -> void:
	if not Ecran.tactile:
		return
	champ.release_focus()
	champ_actif = champ
	clavier.visible = true
	move_child(clavier, champ.get_index() + 1)


func _construire_clavier() -> void:
	clavier = VBoxContainer.new()
	clavier.visible = false
	add_child(clavier)
	for ligne in LIGNES_CLAVIER:
		var rangee := HBoxContainer.new()
		rangee.alignment = BoxContainer.ALIGNMENT_CENTER
		clavier.add_child(rangee)
		for lettre in ligne:
			var touche := _touche(rangee, lettre)
			touche.pressed.connect(func() -> void: _taper(touche.text))
			if lettre >= "A" and lettre <= "Z":
				touches_lettres.append(touche)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	clavier.add_child(actions)
	_touche(actions, "Maj").pressed.connect(_changer_majuscules)
	_touche(actions, "Effacer").pressed.connect(_effacer)
	_touche(actions, "OK").pressed.connect(func() -> void: clavier.visible = false)


func _touche(rangee: HBoxContainer, texte: String) -> Button:
	var touche := Button.new()
	touche.text = texte
	touche.custom_minimum_size = Vector2(40 if texte.length() == 1 else 96, 44)
	touche.focus_mode = Control.FOCUS_NONE
	rangee.add_child(touche)
	return touche


func _taper(lettre: String) -> void:
	if champ_actif == null or champ_actif.text.length() >= (16 if champ_actif == champ_pseudo else 80):
		return
	champ_actif.text += lettre
	# Après la 1re lettre, on passe en minuscules (comme sur un téléphone).
	if majuscules and champ_actif == champ_pseudo:
		_changer_majuscules()


func _effacer() -> void:
	if champ_actif != null:
		champ_actif.text = champ_actif.text.left(-1)


func _changer_majuscules() -> void:
	majuscules = not majuscules
	for touche in touches_lettres:
		touche.text = touche.text.to_upper() if majuscules else touche.text.to_lower()


func _quand_bouton_appuye() -> void:
	if Reseau.est_connecte():
		Reseau.quitter()
	else:
		Reseau.rejoindre(champ_adresse.text, champ_pseudo.text)


func _afficher_etat(texte: String) -> void:
	texte_etat.text = texte + "\nLes autres joueurs connectés apparaissent dans le hub."
	bouton.text = "Quitter" if Reseau.est_connecte() else "Rejoindre"
