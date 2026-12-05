# objets_retires.gd
# Les objets que le joueur a RETIRÉS de ses parties chez le Voyageur D.D (hub) : jusqu'à 5
# (3 avant l'étape 198).
# Ils ne sont plus proposés nulle part (coffres, Shopper, trésor de Midas : voir
# CatalogueBonus.disponibles_pour). Sauvegardés avec la progression (section « voyageur »),
# par chemin du fichier de l'objet : ne pas déplacer ces fichiers.
# Fonctions « static » : on les appelle sur la classe (ObjetsRetires.est_retire(objet)).
class_name ObjetsRetires
extends RefCounted

const MAXIMUM: int = 5
const SECTION: String = "voyageur"
const CLE: String = "objets_retires"


static func liste() -> PackedStringArray:
	return Progression.donnees.get_value(SECTION, CLE, PackedStringArray())


static func est_retire(bonus: Bonus) -> bool:
	return bonus != null and bonus.resource_path in liste()


# Retire l'objet (ou le remet, s'il était retiré). Renvoie faux si on ne peut pas en retirer
# plus (déjà MAXIMUM).
static func basculer(bonus: Bonus) -> bool:
	var chemins := liste()
	var index := chemins.find(bonus.resource_path)
	if index >= 0:
		chemins.remove_at(index)
	elif chemins.size() >= MAXIMUM:
		return false
	else:
		chemins.append(bonus.resource_path)
	Progression.donnees.set_value(SECTION, CLE, chemins)
	Progression.sauvegarder()
	return true
