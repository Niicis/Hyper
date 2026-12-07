# decor_monde.gd
# Le décor des salles d'un monde : les dalles du sol, les murs, les piliers et les objets
# posés le long des murs (tonneaux, torches, tombes...). Ce sont des pièces 3D rangées
# dans des « kits » (un fichier .glb = plein de pièces, chacune appelée par son nom).
# Le décor ne fait que se voir : les collisions restent les boîtes du plan de salle,
# donc le jeu ne change pas, seulement l'allure. Si un fichier manque, la salle garde
# ses boîtes simples. Le travail de construction est fait par ConstructeurDecor.
class_name DecorMonde
extends Resource

## Le kit principal (.glb) : ses pièces prennent les couleurs de la palette du monde.
@export_file("*.glb") var kit: String = "res://modeles/kaykit/donjon/pieces_donjon.glb"
## La palette du monde (.png) : elle remplace la texture du kit principal
## (les mêmes pièces, d'autres couleurs). Vide = les couleurs d'origine.
@export_file("*.png") var palette: String = ""
## Un kit en plus (.glb), dont les pièces gardent leurs couleurs (ex. le cimetière de la Crypte).
@export_file("*.glb") var kit_en_plus: String = ""

@export_group("Sol")
## Les dalles du sol (pièces de 2 m sur 2 m), tirées au hasard (répéter un nom = plus fréquent).
@export var dalles: PackedStringArray = []

@export_group("Murs")
## Les pièces de mur (4 m de large), tirées au hasard pour le mur du fond et ceux des côtés.
@export var murs: PackedStringArray = []
## Hauteur des murs à l'écran (m). Seulement l'allure : ce sont les boîtes du plan qui bloquent.
@export var hauteur_murs: float = 3.0
## Le mur du bas de l'écran (entre la caméra et le héros) : un muret bas, pour qu'il ne cache rien.
@export var mur_devant: String = "muret"
@export var hauteur_mur_devant: float = 1.0

@export_group("Obstacles")
## La pièce des obstacles à peu près carrés (piliers) : étirée à la taille de l'obstacle.
@export var pilier: String = "pilier"
## Si cette liste n'est pas vide, les obstacles carrés prennent une de ses pièces au hasard
## (au lieu de « pilier »).
@export var piliers: PackedStringArray = []
## Hauteur des piliers à l'écran, par rapport à leur boîte (1 = la même). Seulement l'allure :
## la boîte du plan bloque toujours. Étape 233 : 1,4 au Glacier (des murs, pas du décor).
@export var facteur_hauteur_piliers: float = 1.0
## Une pièce posée en plus au pied de chaque pilier (vide = rien). Étape 233 : au Glacier,
## « pilier_glace » (des cristaux) autour d'une colonne gelée.
@export var habillage_piliers: String = ""
## La taille de cet habillage par rapport à la boîte du pilier (largeur, hauteur, profondeur).
@export var echelle_habillage_piliers: Vector3 = Vector3(1.3, 0.95, 1.3)
## La pièce des obstacles longs (murets) : répétée sur leur longueur.
@export var muret: String = "muret"

@export_group("Objets")
## Les objets posés au sol le long des murs (tonneaux, caisses, tombes...), tirés au hasard.
@export var objets_au_sol: PackedStringArray = []
## Combien d'objets au sol pour 10 m de mur.
@export var objets_par_10_m: float = 1.5
## Les objets accrochés aux murs (torches, bannières), tirés au hasard.
@export var objets_aux_murs: PackedStringArray = []
## Combien d'objets accrochés pour 10 m de mur.
@export var accroches_par_10_m: float = 1.2
## De petits objets éparpillés sur le sol (os, crânes...), qu'on peut traverser.
@export var objets_epars: PackedStringArray = []
@export var nombre_epars: int = 0

@export_group("Lueurs")
## Ce qui brille dans le kit principal (flammes, cristaux) : une image noire, sauf les
## parties qui brillent (même dessin que la palette). Vide = rien ne brille.
@export_file("*.png") var lueurs: String = ""
## Pareil pour le kit en plus (ex. les bougies et la lanterne du cimetière).
@export_file("*.png") var lueurs_kit_en_plus: String = ""
## Force de cette lueur (plus fort = plus vif, avec un halo autour).
@export_range(0.0, 8.0, 0.1) var force_lueurs: float = 3.0

@export_group("Lumières des flammes")
## Les flammes du décor (torches, bougies) éclairent autour d'elles : couleur et force.
@export var couleur_lumieres: Color = Color(1.0, 0.62, 0.32)
@export_range(0.0, 8.0, 0.1) var energie_lumieres: float = 2.0
## Portée de la lumière d'une torche (m) ; celle d'une bougie est plus petite.
@export_range(1.0, 15.0, 0.5) var portee_lumieres: float = 6.0
## Nombre maximal de vraies lumières par salle (elles coûtent cher à dessiner).
## Les autres flammes n'ont que leur halo et une tache de lumière au sol.
@export_range(0, 8) var lumieres_max: int = 3

@export_group("Plein air")
## Vrai = des ruines à ciel ouvert (étape 221, monde 1) : un sol d'herbe avec des coins
## pavés, des murs en ruine (hauteurs inégales, pans effondrés, colonnes, lierre) et,
## dehors, une prairie avec des arbres (jamais au sud, pour ne pas cacher le héros).
## Construit par ConstructeurPleinAir. Faux = le sol tout pavé, comme dans un donjon.
@export var plein_air: bool = false
## Les dalles du bord des coins pavés (cassées), un peu enfoncées : l'herbe pousse dans leurs creux.
@export var dalles_bord: PackedStringArray = []
## Rayon (m) de la place pavée au centre de la salle.
@export var rayon_place: float = 3.8
## Combien d'autres coins pavés (plus petits) pour 100 m² de sol.
@export var coins_pavees_par_100_m2: float = 1.2
## Les pierres plates des chemins, des portes et du point de départ jusqu'à la place.
@export var pierres_chemin: PackedStringArray = []
## Murs en ruine : chaque pan perd au hasard jusqu'à cette part de sa hauteur (0,5 = la moitié).
@export_range(0.0, 0.9, 0.05) var variation_hauteur_murs: float = 0.0
## Les pans effondrés : des murs bas, avec cette chance par pan, à cette hauteur (m).
@export var murs_effondres: PackedStringArray = []
@export_range(0.0, 1.0, 0.05) var chance_effondre: float = 0.0
@export var hauteur_effondre: float = 1.0
## Des colonnes dans les murs du fond et des côtés, à peu près tous les « ecart_colonnes » m,
## larges de « largeur_colonnes » m (leur hauteur suit).
@export var colonnes_murs: PackedStringArray = []
@export var ecart_colonnes: float = 6.0
@export var largeur_colonnes: float = 1.0
## Le lierre qui pend du haut des murs, avec cette chance par pan de mur.
@export var lierres: PackedStringArray = []
@export_range(0.0, 1.0, 0.05) var chance_lierre: float = 0.0
## Des touffes d'herbe sur le sol (sans contour ni ombre), combien pour 10 m² de sol.
@export var touffes: PackedStringArray = []
@export var touffes_par_10_m2: float = 1.0
## Les arbres du dehors (derrière les murs du fond et des côtés), à peu près tous les
## « ecart_arbres » m.
@export var arbres: PackedStringArray = []
@export var ecart_arbres: float = 3.4
## Les plantes basses du dehors (buissons, pierres) : au sud, et là où un grand arbre
## cacherait une partie de la salle.
@export var plantes_basses: PackedStringArray = []


# Construit le décor de cette salle (à appeler avant son entrée dans la scène).
func construire(salle: Node) -> void:
	var lieu := salle as Node3D
	if lieu == null:
		return
	if plein_air:
		ConstructeurPleinAir.new(self, lieu).construire()
	else:
		ConstructeurDecor.new(self, lieu).construire()
