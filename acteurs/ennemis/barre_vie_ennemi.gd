# barre_vie_ennemi.gd
# Une petite barre de vie au-dessus d'un ennemi (étape 325, demande du 12/12/2026) : fine et
# discrète, montrée seulement une fois l'ennemi touché (à pleine vie : rien, pour ne pas
# encombrer l'écran). Pas pour les boss qui ont déjà la grande barre en haut (BarreBoss).
# Posée par Ennemi._ready() : BarreVieEnnemi.ajouter(self).
class_name BarreVieEnnemi
extends Node3D

const LARGEUR: float = 0.7
const EPAISSEUR: float = 0.06
const BORD: float = 0.025
# Juste sous les noms des statuts (Statuts.hauteur_textes), qui s'empilent au-dessus.
const ECART_SOUS_LES_STATUTS: float = 0.3
const COULEUR_VIE: Color = Color(0.92, 0.2, 0.15)
const COULEUR_FOND: Color = Color(0.06, 0.04, 0.03, 0.75)

# Formes et matériaux partagés par toutes les barres (moins de travail pour la carte graphique).
static var _forme_fond: QuadMesh = null
static var _materiau_fond: StandardMaterial3D = null
static var _materiau_vie: StandardMaterial3D = null

var ennemi: Ennemi = null
var forme_vie: QuadMesh = null


static func ajouter(cible: Ennemi) -> void:
	var barre := BarreVieEnnemi.new()
	barre.name = "BarreVie"
	barre.ennemi = cible
	barre.position.y = cible.statuts.hauteur_textes - ECART_SOUS_LES_STATUTS
	barre.visible = false
	cible.add_child(barre)


func _ready() -> void:
	if _forme_fond == null:
		_forme_fond = QuadMesh.new()
		_forme_fond.size = Vector2(LARGEUR + 2.0 * BORD, EPAISSEUR + 2.0 * BORD)
		_materiau_fond = _materiau(COULEUR_FOND, 0)
		_materiau_vie = _materiau(COULEUR_VIE, 1)
	var fond := MeshInstance3D.new()
	fond.mesh = _forme_fond
	fond.material_override = _materiau_fond
	fond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fond)
	forme_vie = QuadMesh.new()
	forme_vie.size = Vector2(LARGEUR, EPAISSEUR)
	var vie := MeshInstance3D.new()
	vie.mesh = forme_vie
	vie.material_override = _materiau_vie
	vie.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(vie)
	ennemi.points_de_vie.points_changes.connect(_quand_vie_change)
	ennemi.points_de_vie.mort.connect(queue_free)


func _quand_vie_change(actuels: float, maximum: float) -> void:
	var part := clampf(actuels / maxf(maximum, 1.0), 0.0, 1.0)
	visible = part > 0.0 and part < 1.0 and not BarreBoss.montre_le_boss(ennemi)
	if not visible:
		return
	forme_vie.size.x = LARGEUR * part
	# La barre se vide vers la gauche : son centre glisse à gauche (comme celle de Buddy).
	forme_vie.center_offset.x = -LARGEUR * (1.0 - part) / 2.0


# Toujours face à la caméra, sans lumière, par-dessus le décor (« priorite » : la vie
# par-dessus le fond).
static func _materiau(couleur: Color, priorite: int) -> StandardMaterial3D:
	var materiau := StandardMaterial3D.new()
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	materiau.no_depth_test = true
	materiau.render_priority = priorite
	materiau.albedo_color = couleur
	return materiau
