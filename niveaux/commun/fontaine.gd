# fontaine.gd
# Une fontaine de soin : quand le joueur entre dedans, elle lui rend une
# partie de ses points de vie, une seule fois, puis elle s'éteint.
extends Area3D

## Groupe de toutes les fontaines (M le Maudit ne surgit pas dans leur salle).
const GROUPE: StringName = &"fontaines"
const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)
const COULEUR_VIDE: Color = Color(0.35, 0.35, 0.4)

## Part des points de vie maximum rendue (0,5 = la moitié).
@export_range(0.0, 1.0) var part_soignee: float = 0.5

var utilisee: bool = false
var materiau_eau := StandardMaterial3D.new()

@onready var eau: MeshInstance3D = $Eau
@onready var etiquette: Label3D = $Etiquette


func _ready() -> void:
	add_to_group(GROUPE)
	materiau_eau.albedo_color = COULEUR_SOIN
	materiau_eau.emission_enabled = true
	materiau_eau.emission = COULEUR_SOIN
	eau.material_override = materiau_eau
	body_entered.connect(_quand_un_corps_entre)


func _quand_un_corps_entre(corps: Node3D) -> void:
	if utilisee or not corps is Joueur:
		return
	var joueur := corps as Joueur
	if joueur.est_mort:
		return
	utilisee = true
	var montant := joueur.points_de_vie.maximum * part_soignee
	var rendu := joueur.soigner(montant, true)
	if rendu > 0.0:
		ChiffreDegats.afficher(joueur, rendu, COULEUR_SOIN)
	# La fontaine est vide : elle change de couleur.
	materiau_eau.albedo_color = COULEUR_VIDE
	materiau_eau.emission_enabled = false
	etiquette.text = "Fontaine vide"
