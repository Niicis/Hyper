# objet_vitesse_attaque.gd
# Objet : le joueur gagne une part de sa vitesse de déplacement en vitesse d'attaque.
# Exemple : le « Transformateur » (donnees/objets/transformateur.tres, étape 180) : 10 % de
# sa vitesse actuelle (vitesse normale -> +10 % ; 30 % plus rapide que la normale -> +13 %).
# La part est rangée chez le joueur (Joueur.part_vitesse_en_vitesse_attaque) et lue à chaque
# instant par Joueur.facteur_vitesse_attaque : elle suit donc les bonus de vitesse du moment.
class_name ObjetVitesseAttaque
extends Objet

## Part de la vitesse de déplacement gagnée en vitesse d'attaque (0,1 = 10 %).
@export var part_de_la_vitesse: float = 0.1


func appliquer(joueur: Joueur) -> void:
	super(joueur)
	joueur.part_vitesse_en_vitesse_attaque += part_de_la_vitesse
