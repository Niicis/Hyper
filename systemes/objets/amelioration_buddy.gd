# amelioration_buddy.gd
# Carte « Buddy ! » de l'élément neutre (étape 220, demande du 06/12/2026) : un petit chevalier
# allié, blanc et or, se bat à côté du joueur. Il demande le niveau neutre 7, et il ÉVOLUE avec
# le niveau neutre (paliers 7, 14 et 28 ; 21 avant l'étape 264) :
# - niveau 1 (dès la carte) : seulement le 1er coup de son combo, le Bond griffu ;
# - niveau 2 (niveau neutre 14) : + la Toupie, et il est plus solide et plus fort ;
# - niveau 3 (niveau neutre 28) : + l'Écrasement.
# Au niveau neutre 14, il propose aussi d'ÉVOLUER (étape 224) : voir « evolutions ».
# Il peut mourir : il revient 30 s plus tard, à côté du joueur.
# Cette carte ne contient que les RÉGLAGES ; Buddy lui-même est le nœud Buddy
# (acteurs/allies/buddy.gd), ajouté au joueur par appliquer().
class_name AmeliorationBuddy
extends Amelioration

@export_group("Buddy")
## Sa fiche de modèle 3D (le chevalier du héros, en petit, repeint en blanc et or).
@export var modele: DescriptionModele
## Son combo : 3 coups, dans l'ordre. Il n'a que les premiers tant qu'il n'a pas évolué.
@export var combo: Array[Attaque] = []
## Le niveau neutre qu'il faut pour chacun de ses niveaux (1, 2 puis 3).
@export var paliers: Array[int] = [7, 14, 28]
## Ses points de vie à chaque niveau.
@export var vie_par_niveau: Array[float] = [96.0, 144.0, 192.0]
## Ses dégâts à chaque niveau (1 = les dégâts écrits dans ses attaques).
@export var degats_par_niveau: Array[float] = [1.0, 1.25, 1.5]
## Sa taille à chaque niveau (il grandit quand il évolue).
@export var taille_par_niveau: Array[float] = [1.0, 1.15, 1.3]
## Temps (s) avant qu'il revienne, une fois vaincu.
@export var duree_retour: float = 30.0
## La part des caractéristiques du joueur qu'il gagne (étape 231) : 0,1 = 10 % de ses PV max
## (ajoutés à sa vie), et 10 % de ses bonus de dégâts, de vitesse, de vitesse d'attaque (Cadence)
## et de protection (Peau dure). Ex. : héros à 200 PV et +40 % de dégâts -> Buddy +20 PV, +4 %.
@export var part_du_joueur: float = 0.1
## Pour ses PV seulement (étape 264) : la part des PV max du joueur grandit de tant à chaque
## niveau de Buddy (0,1 : +10 % au niveau 2, +20 % au niveau 3).
@export var part_vie_en_plus_par_niveau: float = 0.1
## À son DERNIER niveau (niveau 3, niveau neutre 28), la part des PV max du joueur qu'il gagne
## (étape 274 : 90 %, au lieu de 45 % évolué). 0 = la règle des niveaux ci-dessus.
@export var part_vie_dernier_niveau: float = 0.9

@export_group("Évolution (étape 224)")
## Le niveau neutre où il propose d'évoluer.
@export var niveau_evolution: int = 14
## Ses 4 évolutions possibles (Puissance, Vigueur, Agilité, Concentration).
@export var evolutions: Array[AmeliorationEvolutionBuddy] = []
## Une fois évolué, la part des caractéristiques du joueur qu'il gagne (au lieu de part_du_joueur).
@export var part_du_joueur_evolue: float = 0.25


func appliquer(joueur: Joueur) -> void:
	# super() : la carte est rangée avec les objets du joueur (inventaire).
	super(joueur)
	Buddy.ajouter(joueur, self)


# La salle est terminée (étape 247) : Buddy saute de joie.
func quand_salle_terminee(joueur: Joueur) -> void:
	var buddy := Buddy.de(joueur)
	if buddy != null:
		buddy.feter()


# Le niveau de Buddy (1, 2 ou 3) pour le niveau neutre actuel du joueur : le dernier palier
# atteint (jamais plus que le nombre de coups de son combo).
func niveau_pour(joueur: Joueur) -> int:
	var niveau_neutre := Bonus.niveau_neutre(joueur)
	var niveau := 1
	for i in paliers.size():
		if niveau_neutre >= paliers[i]:
			niveau = i + 1
	return clampi(niveau, 1, maxi(combo.size(), 1))


# La part des PV max du joueur que Buddy ajoute à sa vie, à ce niveau : sa part des
# caractéristiques (10 %, 25 % une fois évolué) + 10 % par niveau au-dessus du 1er (étape 264).
# Ex. : évolué, au niveau 2 -> 25 % + 10 % = 35 %. À son dernier niveau : 90 % (étape 274).
func part_de_vie(part: float, niveau: int) -> float:
	var resultat := part + part_vie_en_plus_par_niveau * maxi(niveau - 1, 0)
	if niveau >= paliers.size() and part_vie_dernier_niveau > 0.0:
		resultat = maxf(resultat, part_vie_dernier_niveau)
	return resultat


# L'attaque en plus de Buddy donnée par la carte « Complicité » (étape 270 ; 1 sans elle), par
# l'objet Os du compagnon (étape 275) et par la carte Buddy Puissance 2 (étape 277 : × 2).
func force(joueur: Joueur) -> float:
	var facteur := AmeliorationForceBuddy.facteur(joueur) * renfort(joueur)
	return facteur * AmeliorationRueeBuddy.facteur(joueur)


# Le renfort des invocations (objet Os du compagnon, étape 275 : × 1,2 ; 1 sans lui), pour
# ses PV max, sa vitesse et sa vitesse d'attaque (ses dégâts passent par force()).
func renfort(joueur: Joueur) -> float:
	return ObjetRenfortInvocations.facteur(joueur)


# Sa vitesse de déplacement venue du joueur : « part » de son bonus de vitesse, × le renfort.
func vitesse(joueur: Joueur, part: float) -> float:
	if not is_instance_valid(joueur):
		return 1.0
	return (1.0 + part * joueur.bonus_vitesse) * renfort(joueur)


# Un réglage « par niveau » (vie, dégâts, taille) : la case de ce niveau, ou la dernière
# si la liste est plus courte. « static » : AmeliorationBuddy.selon_niveau(liste, 2, 1.0).
static func selon_niveau(liste: Array[float], niveau: int, defaut: float) -> float:
	if liste.is_empty():
		return defaut
	return liste[clampi(niveau - 1, 0, liste.size() - 1)]
