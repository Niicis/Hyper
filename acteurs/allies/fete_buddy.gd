# fete_buddy.gd
# La JOIE de Buddy à la fin d'une salle (étape 247, demande du 08/12/2026) : la salle terminée,
# dès qu'il a fini son coup en cours, il fait deux petits bonds face au joueur, bras levés
# (l'animation « Cheer » de son modèle), avec un « Youpi ! » et un éclat doré.
# Ce petit script garde l'état de la fête ; Buddy s'en sert (buddy.gd : feter(), _physics_process).
# « RefCounted » : un simple objet de données (pas un nœud de la scène).
class_name FeteBuddy
extends RefCounted

## Durée (s) de la fête, hauteur (m) de ses bonds, durée (s) d'une montée (ou d'une descente).
const DUREE: float = 1.5
const HAUTEUR_BONDS: float = 0.45
const DUREE_DEMI_BOND: float = 0.22
## L'animation jouée (elle existe dans les modèles KayKit : chevalier, barbare, mage, voleur).
const ANIMATION: String = "Cheer"

## La salle est finie : la fête commencera dès que Buddy sera libre.
var a_faire: bool = false
## Temps (s) qu'il reste à la fête en cours (0 = pas de fête).
var temps: float = 0.0
var bonds: Tween = null


# Vrai pendant la fête (Buddy ne bouge pas). Appelée seulement quand il ne frappe pas : elle
# commence alors, s'il n'y a plus aucun ennemi dans la salle.
func en_cours(buddy: Buddy, delta: float) -> bool:
	if temps > 0.0:
		temps -= delta
		return true
	if not a_faire:
		return false
	a_faire = false
	if _reste_des_ennemis(buddy):
		return false
	_commencer(buddy)
	return true


# Coupe la fête (K.O., nouvelle salle) : les bonds s'arrêtent, il reprend pied au sol.
func arreter(buddy: Buddy) -> void:
	temps = 0.0
	if bonds != null and bonds.is_valid():
		bonds.kill()
	bonds = null
	buddy.pivot.position.y = 0.0


# Reste-t-il un vrai ennemi (pas un mannequin d'entraînement, ni un ennemi qu'on retire) ?
func _reste_des_ennemis(buddy: Buddy) -> bool:
	for noeud in buddy.get_tree().get_nodes_in_group(&"ennemis"):
		if noeud is Ennemi and not noeud.is_queued_for_deletion():
			return true
	return false


func _commencer(buddy: Buddy) -> void:
	arreter(buddy)
	temps = DUREE
	buddy.cible = null
	buddy.regarder_vers(buddy.joueur.global_position - buddy.global_position)
	if buddy.modele_anime != null:
		buddy.modele_anime.jouer_action(ANIMATION, DUREE)
	ChiffreDegats.afficher_texte(buddy, "Youpi !", Buddy.COULEUR)
	EffetPonctuel.creer(
		LanceurSort.SCENE_ECLAT_LANCER, buddy.joueur.get_parent(), buddy.global_position, 1.0,
		Buddy.COULEUR
	)
	# Deux bonds : monter (en ralentissant), redescendre (en accélérant), deux fois.
	bonds = buddy.create_tween()
	for _bond in 2:
		bonds.tween_property(buddy.pivot, "position:y", HAUTEUR_BONDS, DUREE_DEMI_BOND) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		bonds.tween_property(buddy.pivot, "position:y", 0.0, DUREE_DEMI_BOND) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
