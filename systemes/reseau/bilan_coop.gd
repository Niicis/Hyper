# bilan_coop.gd
# Ce que chaque joueur a fait pour l'équipe pendant une partie à plusieurs (étape 248, demande du
# 09/12/2026), pour la « cérémonie des meilleurs » qui suit l'écran de fin (interface/ceremonie.gd).
# Un nœud enfant de l'autoload Reseau (« Reseau/BilanCoop », même chemin chez tous : il peut donc
# recevoir des messages réseau @rpc). Accès : Reseau.bilan.
# - Compteurs de CE joueur : ennemis qu'il a vaincus, alliés qu'il a relevés, et son « soutien »
#   (PV soignés + POINTS_PAR_BONUS par bonus donné, à Buddy ou à un coéquipier). Ils ne comptent
#   que pendant une partie (Statistiques.partie_en_cours) et repartent de 0 à chaque nouvelle
#   partie (on les note avec la graine de la partie, Reseau.graine). Les dégâts infligés, eux,
#   sont déjà comptés par Statistiques.
# - Le Fouet de l'Osa d'un joueur soigne et renforce aussi ses coéquipiers proches (donner_soutien).
# - En fin de partie, chaque téléphone envoie son bilan aux autres (envoyer_mon_bilan) : la
#   cérémonie compare les bilans reçus.
# (Ces messages ne sont pas dans l'empreinte de version de Reseau, faite de ses seuls @rpc : la
# version vérifiée change quand même, avec le numéro de la mise à jour.)
class_name BilanCoop
extends Node

const NOM: String = "BilanCoop"
# Le Fouet de l'Osa atteint les coéquipiers à moins de tant de mètres.
const PORTEE_SOUTIEN: float = 10.0
# Un bonus (statut) donné à un allié vaut tant de points de soutien (un PV soigné vaut 1 point).
const POINTS_PAR_BONUS: float = 20.0
const COULEUR_SOIN: Color = Color(0.35, 1.0, 0.55)

# Nos compteurs, et la graine de la partie où ils ont été comptés.
var graine_comptee: int = -1
var vaincus: int = 0
var releves: int = 0
var soutien: float = 0.0
# Les bilans reçus (le nôtre compris) : identifiant du joueur -> Dictionary (voir _mon_bilan).
var bilans: Dictionary = {}


# --- Compteurs -----------------------------------------------------------------------------

func noter_vaincu() -> void:
	if _peut_compter():
		vaincus += 1


func noter_releve() -> void:
	if _peut_compter():
		releves += 1


func noter_soutien(points: float) -> void:
	if points > 0.0 and _peut_compter():
		soutien += points


# Vrai pendant une partie ; une nouvelle partie (autre graine) remet les compteurs à 0.
func _peut_compter() -> bool:
	if not Statistiques.partie_en_cours:
		return false
	if graine_comptee != Reseau.graine:
		graine_comptee = Reseau.graine
		vaincus = 0
		releves = 0
		soutien = 0.0
	return true


# --- Le Fouet de l'Osa aux coéquipiers ------------------------------------------------------

# Appelée par LanceurSort quand un sort « aux alliés » part : les coéquipiers à moins de
# PORTEE_SOUTIEN m reçoivent le même bonus et le même soin (une part de LEUR vie maximum).
func donner_soutien(statut: Statut, part_soin: float, lieu: Vector3) -> void:
	if not Reseau.est_connecte():
		return
	var chemin := statut.resource_path if statut != null else ""
	_soutien.rpc(chemin, part_soin, lieu, Reseau._lieu())


@rpc("any_peer", "call_remote", "reliable")
func _soutien(chemin_statut: String, part_soin: float, lieu: Vector3, endroit: String) -> void:
	if Reseau.est_serveur():
		return
	var joueur := Reseau._joueur()
	if joueur == null or joueur.est_mort or endroit != Reseau._lieu():
		return
	if joueur.global_position.distance_to(lieu) > PORTEE_SOUTIEN:
		return
	var points := 0.0
	var statut := load(chemin_statut) as Statut if not chemin_statut.is_empty() else null
	if statut != null:
		joueur.statuts.appliquer(statut, joueur)
		ChiffreDegats.afficher_texte(joueur, statut.nom, COULEUR_SOIN)
		points += POINTS_PAR_BONUS
	if part_soin > 0.0:
		var rendu := joueur.soigner(joueur.points_de_vie.maximum * part_soin)
		if rendu > 0.0:
			ChiffreDegats.afficher_texte(joueur, "+%d PV" % roundi(rendu), COULEUR_SOIN)
		points += rendu
	# Celui qui a lancé le sort compte ce soutien pour lui.
	if points > 0.0:
		_soutien_rendu.rpc_id(multiplayer.get_remote_sender_id(), points)


@rpc("any_peer", "call_remote", "reliable")
func _soutien_rendu(points: float) -> void:
	noter_soutien(points)


# --- Fin de partie : les bilans -------------------------------------------------------------

# Appelée par le HUD quand l'écran de fin s'affiche : on garde notre bilan et on l'envoie.
func envoyer_mon_bilan(joueur: Joueur) -> void:
	if not Reseau.est_connecte():
		return
	var bilan := _mon_bilan(joueur)
	bilans[multiplayer.get_unique_id()] = bilan
	_bilan.rpc(bilan)


@rpc("any_peer", "call_remote", "reliable")
func _bilan(bilan: Dictionary) -> void:
	if not Reseau.est_serveur():
		bilans[multiplayer.get_remote_sender_id()] = bilan


func _mon_bilan(joueur: Joueur) -> Dictionary:
	# Des compteurs d'une autre partie ne comptent pas.
	var a_jour := graine_comptee == Reseau.graine
	var fiche := ""
	var arme := ""
	if joueur != null:
		fiche = joueur.modele.resource_path if joueur.modele != null else ""
		arme = joueur.combat.arme.identifiant if joueur.combat.arme != null else ""
	return {
		"graine": Reseau.graine,
		"pseudo": Reseau.pseudo if not Reseau.pseudo.is_empty() else "Héros",
		"fiche": fiche,
		"arme": arme,
		"degats": Statistiques.degats_infliges,
		"vaincus": vaincus if a_jour else 0,
		"releves": releves if a_jour else 0,
		"soutien": soutien if a_jour else 0.0,
	}


# Les bilans de CETTE partie (ceux d'une ancienne partie sont ignorés).
func bilans_de_la_partie() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for valeur: Variant in bilans.values():
		var bilan := valeur as Dictionary
		if bilan != null and int(bilan.get("graine", -1)) == Reseau.graine:
			liste.append(bilan)
	return liste
