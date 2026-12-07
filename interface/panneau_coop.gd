# panneau_coop.gd
# Section « Coop (essai) » de l'onglet Options du menu Pause : pseudo, adresse du relais (facultative :
# vide, le jeu la trouve toute seule), bouton Rejoindre / Quitter et état de la connexion. Construite en code.
extends VBoxContainer

var champ_pseudo: LineEdit = null
var champ_adresse: LineEdit = null
var bouton: Button = null
var texte_etat: Label = null


func _ready() -> void:
	var titre := Label.new()
	titre.text = "Coop (essai)"
	titre.theme_type_variation = &"Section"
	add_child(titre)
	champ_pseudo = _champ("Ton pseudo", Reseau.pseudo)
	champ_adresse = _champ("Adresse (laisser vide : trouvée toute seule)", "")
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
	# Sur la version web, Safari n'ouvre pas le clavier du téléphone pour un champ de Godot :
	# on demande donc le texte avec la petite fenêtre du navigateur (prompt).
	if OS.has_feature("web"):
		champ.focus_entered.connect(_demander_au_navigateur.bind(champ, indication))
	return champ


func _demander_au_navigateur(champ: LineEdit, indication: String) -> void:
	champ.release_focus()
	var code := "prompt(%s, %s)" % [JSON.stringify(indication), JSON.stringify(champ.text)]
	var reponse: Variant = JavaScriptBridge.eval(code)
	# « Annuler » renvoie null : on garde alors l'ancien texte.
	if reponse is String:
		champ.text = reponse


func _quand_bouton_appuye() -> void:
	if Reseau.est_connecte():
		Reseau.quitter()
	else:
		Reseau.rejoindre(champ_adresse.text, champ_pseudo.text)


func _afficher_etat(texte: String) -> void:
	texte_etat.text = texte + "\nLes autres joueurs connectés apparaissent dans le hub."
	bouton.text = "Quitter" if Reseau.est_connecte() else "Rejoindre"
