# mannequin.gd
# Un mannequin d'entraînement : il encaisse les coups sans jamais tomber,
# affiche chaque dégât et le total de la dernière série de coups.
# Pratique pour tester (et plus tard équilibrer) les armes.
extends StaticBody3D

# Temps (s) sans coup au bout duquel le total repart à zéro.
const DELAI_REMISE_A_ZERO: float = 1.5

@export var couleur: Color = Color(0.6, 0.45, 0.25)

var total: float = 0.0
var temps_sans_coup: float = 0.0
var temps_flash: float = 0.0
var materiau := StandardMaterial3D.new()

@onready var corps: MeshInstance3D = $Corps
@onready var etiquette_total: Label3D = $Total


func _ready() -> void:
	corps.material_override = materiau
	StyleToon.habiller(materiau)
	etiquette_total.text = ""


func _process(delta: float) -> void:
	temps_flash = maxf(temps_flash - delta, 0.0)
	materiau.albedo_color = Color.WHITE if temps_flash > 0.0 else couleur
	temps_sans_coup += delta
	if temps_sans_coup > DELAI_REMISE_A_ZERO:
		total = 0.0
		etiquette_total.text = ""


func recevoir_coup(coup: Coup) -> void:
	ChiffreDegats.afficher(self, coup.degats, Color(1.0, 0.9, 0.4))
	temps_flash = 0.12
	# Comme sur un ennemi : micro-pause (et tremblement pour un gros coup).
	Ressenti.quand_coup_porte(coup)
	# Une spéciale qui se recharge en coups (la Potion) se recharge aussi sur le mannequin :
	# on peut l'essayer au hub.
	# (Pas un 2e projectile du même lancer qui le touche : un seul coup compte, étape 247.)
	if coup.source is Joueur and not coup.effets_deja_poses:
		(coup.source as Joueur).combat.compter_coup_pour_la_speciale(coup)
	total += coup.degats
	temps_sans_coup = 0.0
	# « %d » est remplacé par le nombre : "Total : 40".
	etiquette_total.text = "Total : %d" % roundi(total)
