# goutte_essence.gd
# Les gouttes d'Essence lâchées par un ennemi vaincu, pendant une partie.
# L'Essence est la monnaie PERMANENTE : on la garde après la partie (même en
# mourant) et on la dépense chez la Collectionneuse, dans le hub.
# « extends PieceOr » : elle vole vers le joueur comme une pièce d'or ; seules
# sa forme et ce qu'elle rapporte changent.
class_name GoutteEssence
extends PieceOr

const COULEUR_ESSENCE: Color = Color(0.45, 0.85, 1.0)


# GoutteEssence.repandre(ennemi, joueur, 2) crée la goutte et la fait voler.
static func repandre(depuis: Node3D, joueur_cible: Joueur, montant_essence: int) -> void:
	if montant_essence <= 0 or joueur_cible == null:
		return
	PieceOr.faire_voler(GoutteEssence.new(), depuis, joueur_cible, montant_essence)


# Une petite boule lumineuse bleue.
func fabriquer_forme() -> Mesh:
	var forme := SphereMesh.new()
	forme.radius = 0.15
	forme.height = 0.3
	var materiau := StandardMaterial3D.new()
	materiau.albedo_color = COULEUR_ESSENCE
	materiau.emission_enabled = true
	materiau.emission = COULEUR_ESSENCE
	materiau.emission_energy_multiplier = 2.0
	forme.material = materiau
	return forme


func encaisser() -> void:
	joueur.gagner_essence(montant)
	ChiffreDegats.afficher_texte(joueur, "+%d essence" % montant, COULEUR_ESSENCE)
