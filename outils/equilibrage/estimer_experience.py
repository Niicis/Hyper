# estimer_experience.py
# Estime le niveau du joueur à la fin de chaque monde (étape 232), pour régler la courbe
# d'expérience (systemes/progression/experience.gd). Ce n'est qu'une ESTIMATION : une partie
# « moyenne » (types de salle tirés selon leur poids), sans événements, M le Maudit ni salles
# spéciales. Les mondes 4 et 5 n'existent pas encore : ils sont supposés comme la Crypte.
# Lancer : python3 outils/equilibrage/estimer_experience.py
# Les chiffres ci-dessous viennent des fichiers du jeu (à mettre à jour s'ils changent).

# Poids des types de salle (donnees/salles/*.tres) et leurs vagues.
POIDS = {"combat": 5.0, "difficile": 3.0, "dore": 1.5, "tresor": 2.0, "fontaine": 2.0}
# Partie.salles_par_ennemi_en_plus (4) : +1 ennemi par vague toutes les 4 salles, 5 au plus.
SALLES_PAR_ENNEMI_EN_PLUS = 4
ENNEMIS_EN_PLUS_MAX = 5
# (nom, nombre de salles, 1re salle = fontaine ?, XP moyenne d'un ennemi, Monde.multiplicateur_experience,
# XP du boss)
MONDES = [
	("Ruines", 8, False, 11.5, 1.0, 100.0),
	("Glacier", 11, True, 12.3, 1.5, 150.0),
	("Crypte", 11, True, 11.5, 2.0, 180.0),
	("Monde 4 (à créer)", 11, True, 12.0, 2.5, 200.0),
	("Monde 5 (à créer)", 11, True, 12.0, 3.0, 220.0),
]
# La courbe (Experience) : 20 × niveau, puis × (1 + CROISSANCE) par niveau après DEBUT.
CROISSANCE = 0.1
DEBUT = 13


def xp_salle(numero, xp_ennemi, multiplicateur):
	en_plus = min(numero // SALLES_PAR_ENNEMI_EN_PLUS, ENNEMIS_EN_PLUS_MAX)
	ennemis = {
		"combat": 2 + 3 + 2 * en_plus,
		"difficile": (3 + 3 + 4 + 3 * en_plus) * 1.5,  # TypeSalle.multiplicateur_experience
		"dore": 2 + 3 + 2 * en_plus,
		"tresor": 2 + 3 + 2 * en_plus,
		"fontaine": 0,
	}
	moyenne = sum(POIDS[t] * ennemis[t] for t in POIDS) / sum(POIDS.values())
	return moyenne * xp_ennemi * multiplicateur


def cout(niveau, croissance=CROISSANCE):
	return 20.0 * niveau * (1.0 + croissance) ** max(niveau - DEBUT, 0)


def niveau_atteint(experience, croissance=CROISSANCE):
	niveau = 1
	while experience >= cout(niveau, croissance):
		experience -= cout(niveau, croissance)
		niveau += 1
	return niveau + experience / cout(niveau, croissance)


def main():
	numero = 0
	total = 0.0
	for nom, salles, fontaine, xp_ennemi, multiplicateur, boss in MONDES:
		for i in range(salles):
			if i == 0 and fontaine:
				pass
			elif numero == 0:
				total += 5 * xp_ennemi * multiplicateur  # 1re salle : un combat
			else:
				total += xp_salle(numero, xp_ennemi, multiplicateur)
			numero += 1
		total += boss * multiplicateur
		numero += 1
		avant = niveau_atteint(total, 0.0)
		apres = niveau_atteint(total)
		print("%-18s XP cumulée %6.0f   niveau (ancienne courbe) %5.1f   niveau %5.1f" % (nom, total, avant, apres))


main()
