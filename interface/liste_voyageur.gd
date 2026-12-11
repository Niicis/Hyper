# liste_voyageur.gd
# La liste du Voyageur D.D (étape 272, demande du 11/12/2026) : la MÊME présentation que le
# trésor de Midas (ListeMidas : cartes rangées par élément, pastilles en haut), mais pour
# RETIRER des objets de ses parties (jusqu'à ObjetsRetires.MAXIMUM, voir ObjetsRetires).
# Toucher une carte retire l'objet (cadre lumineux, « ✖ RETIRÉ ») ; la toucher encore le
# remet. « Terminé » (ou Échap) ferme la liste.
# Un objet dont l'exploit n'est pas réussi reste un mystère (« 🗝 ??? ») : on ne voit ni son
# nom ni son élément ; ces objets sont rangés à part, à la fin (« 🗝 Mystères »).
class_name ListeVoyageur
extends ListeMidas

const TITRE: String = "Le voyageur D.D"
const MYSTERES: String = "🗝 Mystères"
const COULEUR_MYSTERE := Color(0.6, 0.6, 0.66)
const AIDE: String = "Touche un objet pour ne plus le trouver dans tes parties (encore une fois " \
	+ "pour le remettre)."
# Le rang d'un objet : débloqué ; exploit réussi mais pas encore acheté chez la
# Collectionneuse ; mystère (exploit à réussir).
const RANG_DEBLOQUE: int = 0
const RANG_A_ACHETER: int = 1
const RANG_MYSTERE: int = 2

# Un message montré une fois au-dessus du compte (ex. « remets-en un d'abord »).
var message: String = ""


# Ouvre la liste avec ces objets (le catalogue des trésors).
func montrer_les_objets(objets: Array[Bonus]) -> void:
	message = ""
	montrer(TITRE, "", objets, Callable())


# 0 : débloqué ; 1 : à acheter chez la Collectionneuse ; 2 : mystère (exploit à réussir).
func _rang(bonus: Bonus) -> int:
	var contenu := bonus.contenu_a_debloquer()
	if Progression.est_debloque_contenu(contenu):
		return RANG_DEBLOQUE
	var deblocage: Deblocage = null
	if Progression.collection != null:
		deblocage = Progression.collection.deblocage_de(contenu)
	if deblocage != null and not Exploits.est_reussi(deblocage.exploit):
		return RANG_MYSTERE
	return RANG_A_ACHETER


# Les mystères à la fin ; les autres comme chez Midas (par élément, puis par nom).
func _avant_dans_la_liste(a: Bonus, b: Bonus) -> bool:
	var mystere_a := _rang(a) == RANG_MYSTERE
	var mystere_b := _rang(b) == RANG_MYSTERE
	if mystere_a != mystere_b:
		return mystere_b
	return Objet.avant(a, b)


# Sous le titre : le message (s'il y en a un), l'aide, et le compte des objets retirés.
func _texte_du_sous_titre(_texte_sous_titre: String) -> String:
	var compte := "Retirés : %d / %d" % [ObjetsRetires.liste().size(), ObjetsRetires.MAXIMUM]
	return "%s%s\n%s" % [message, AIDE, compte]


func _famille_de(bonus: Bonus) -> String:
	if _rang(bonus) == RANG_MYSTERE:
		return MYSTERES
	return super(bonus)


func _titre_de(famille: String) -> String:
	if famille == MYSTERES:
		return famille
	return super(famille)


func _couleur_de(famille: String) -> Color:
	if famille == MYSTERES:
		return COULEUR_MYSTERE
	return super(famille)


func _creer_carte(bonus: Bonus, largeur: float) -> CarteChoix:
	var carte := CarteChoix.new()
	carte.custom_minimum_size.x = largeur
	carte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carte.rendre_compacte()
	_habiller_carte(carte, bonus)
	carte.pressed.connect(_quand_carte_touchee.bind(carte, bonus))
	return carte


# Ce que montre la carte : le mystère, l'objet retiré (cadre lumineux), ou l'objet.
func _habiller_carte(carte: CarteChoix, bonus: Bonus) -> void:
	var retire := ObjetsRetires.est_retire(bonus)
	var rang_objet := _rang(bonus)
	if rang_objet == RANG_MYSTERE and not retire:
		carte.remplir("MYSTÈRE", "🗝", "???",
			"Réussis son exploit, puis débloque-le chez la Collectionneuse.", COULEUR_MYSTERE)
	elif retire:
		carte.remplir("✖ RETIRÉ", bonus.icone_affichee(), bonus.nom,
			"Tu ne le trouveras plus dans tes parties. Touche-le pour le remettre.", bonus.couleur)
	else:
		var categorie := bonus.categorie().to_upper()
		if rang_objet == RANG_A_ACHETER:
			categorie = "À DÉBLOQUER (COLLECTIONNEUSE)"
		carte.remplir(categorie, bonus.icone_affichee(), bonus.nom, bonus.description,
			bonus.couleur)
	carte.choisie = retire


# Toucher une carte : l'objet est retiré, ou remis (pas un mystère, ni un 6e objet).
func _quand_carte_touchee(carte: CarteChoix, bonus: Bonus) -> void:
	message = ""
	if _rang(bonus) == RANG_MYSTERE and not ObjetsRetires.est_retire(bonus):
		message = "Cet objet est encore un mystère : réussis d'abord son exploit.\n"
	elif ObjetsRetires.basculer(bonus):
		_habiller_carte(carte, bonus)
		carte.celebrer()
	else:
		message = "Tu en as déjà retiré %d : remets-en un d'abord.\n" % ObjetsRetires.MAXIMUM
	_sous_titre.text = _texte_du_sous_titre("")


# Pas de bouton « Prendre » ici : seulement « Terminé ».
func _mettre_a_jour_bouton() -> void:
	_bouton_prendre.visible = false
	_bouton_plus_tard.text = "Terminé"
