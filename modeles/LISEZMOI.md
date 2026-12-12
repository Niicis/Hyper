# Modèles 3D du jeu

## D'où viennent-ils ?
- `kaykit/` : personnages des packs **KayKit** de **Kay Lousberg** (www.kaylousberg.com),
  sous licence **CC0** (domaine public : utilisables partout, même dans un jeu vendu, sans obligation
  de citer l'auteur ; on le cite quand même, par politesse). Licences d'origine : `kaykit/LICENCE_*.txt`.
  - « KayKit : Adventurers Character Pack 1.0 » : `chevalier.glb` (le héros), `barbare.glb` (ennemi de
    base, boss des Ruines), `voleur_capuche.glb` (archer), `mage.glb` (M le Maudit).
    `chevalier_noir_texture.png` : la texture du chevalier repeinte pour le Frère de sang (armure noire,
    cape rouge), et `voleur_noir_texture.png` : le voleur repeint en violet sombre pour le marché noir.
    Faites par `outils/modeles/repeindre_textures.py` ; une fiche les donne dans `texture`.
    Pour le Glacier (étape 197) : `barbare_loup_texture.png` (le Loup-garou : fourrure sombre, yeux
    jaunes) et `mage_glace_texture.png` (l'Esprit du blizzard : blanc et bleu glace).
    Pour les évolutions de Buddy (étape 224) : `barbare_puissance_texture.png`,
    `chevalier_vigueur_texture.png`, `voleur_agilite_texture.png` et `mage_concentration_texture.png`.
  - « KayKit Character Pack : Skeletons 1.0 » : `squelette_guerrier.glb` (squelette, Champion des
    Ruines), `squelette_mage.glb` (nécromancien), `squelette_sbire.glb` (Colosse d'os), et leurs armes à
    part : `lame_squelette.glb`, `hache_squelette.glb`, `baton_squelette.glb`, `bouclier_squelette.glb`
    (posées dans la main par la fiche : `objet_main_droite` / `objet_main_gauche`).

- `creatures/` (étape 197) : les créatures du Glacier, à partir de deux modèles libres (licences dans
  `creatures/LICENCE_*.txt`) :
  - `loup.glb` : le renard « Fox » des exemples glTF de Khronos (modèle CC0 de PixelMannen ; squelette
    et animations de tomkranis et conversion glTF d'AsoboStudio et scurest, **CC BY 4.0 : il faut les
    citer**, c'est fait dans `LICENCE_loup.txt`). Repeint en loup : `loup_glace_texture.png` (loup des
    glaces, yeux bleus) et `loup_alpha_texture.png` (loup alpha, plus sombre, yeux ambre).
  - `golem.glb` : le robot « RobotExpressive » de Quaternius (CC0), en couleurs de glace (sans texture :
    les couleurs sont dans ses matériaux).
  - `oreilles_loup.glb` : deux oreilles pointues faites pour le jeu, posées sur la tête du barbare
    (Loup-garou) par la fiche (`objet_tete`, os `head`).
  - Préparés par `outils/modeles/preparer_creatures.py` (mis en mètres, animations triées, repeints).
  - `grenouille_verte.glb`, `grenouille_orange.glb`, `grenouille_rouge.glb` (étape 265) : Buddy avec la tenue
    Ninja. Faites pour le jeu par `outils/modeles/construire_grenouilles.py` : des formes arrondies (sphères
    étirées, tubes) collées aux os du squelette du chevalier, dont elles gardent toutes les animations. Sans
    image : les couleurs sont dans les matériaux. Orange : shuriken dans le dos ; rouge : écharpe bleue et
    2 katanas.
    `golem.glb` et `oreilles_loup.glb` n'ont pas d'image (donc pas de coordonnées de texture) : leurs
    `.import` ont `meshes/ensure_tangents=false` (sinon Godot affiche « UVs are required to generate
    tangents »).
  - Volcan (étape 238), faits par `outils/modeles/preparer_volcan.py` depuis les fichiers déjà là (aucun
    téléchargement) : `loup_lave_texture.png` (Molosse de lave : basalte, poitrail de lave, yeux de braise)
    et `golem_magma.glb` (Titan de magma : le golem en basalte, ses pièces claires en lave qui brille
    grâce à l'« émission » du matériau ; `.import` comme `golem.glb`).
    Étape 239 : `marteau_forge.glb`, le marteau du Roi des cendres (boss du Volcan), fait de boîtes et
    d'un prisme par `preparer_volcan.py` (sans image, `.import` comme `golem.glb` ; tenu par l'os
    `handslot.r` du barbare, manche le long de +Y). Le Roi lui-même est le barbare repeint
    (`kaykit/barbare_cendres_texture.png`, par `repeindre_textures.py`).

- `tenues/` (étape 235) : les ornements des tenues du héros, faits en code par
  `outils/modeles/construire_tenues.py` (aucun téléchargement) et posés sur la tête du chevalier par la
  fiche (`objet_tete`, os `head`) : `aureole.glb`, `cornes.glb`, `plumet.glb`, `crete.glb`, `couronne.glb`.
  Sans image (couleurs dans les matériaux) : `.import` avec `meshes/ensure_tangents=false`. Les couleurs
  des tenues sont des textures repeintes du chevalier (`kaykit/chevalier_<tenue>_texture.png`,
  `outils/modeles/repeindre_textures.py`).

Ces modèles sont provisoires : ils seront remplacés par ceux faits dans Blender.

### Les pièces du décor (étape 185)
- `kaykit/donjon/pieces_donjon.glb` : un **kit** de pièces du pack « KayKit Dungeon Remastered 1.0 »
  (dalles, murs, muret, pilier, tonneaux, caisses, torche murale, bannières...) et des cristaux de glace
  faits pour le jeu. Chaque pièce porte un nom en français (`dalle`, `mur_abime`, `tonneau`...).
  Ses couleurs viennent d'une **palette** : `palette_donjon.png` (d'origine, Ruines), `palette_glacier.png`,
  `palette_crypte.png` (les mêmes cases, repeintes).
- `kaykit/cimetiere/pieces_cimetiere.glb` : un kit du pack « KayKit Halloween Bits 1.0 » (tombes,
  cercueil, os, crânes, bougies, lanterne, autel), avec sa texture `texture_cimetiere.png`.
- Chaque monde choisit ses pièces dans sa fiche de décor `donnees/decors/*.tres` (`DecorMonde`).
  Pour ajouter une pièce faite dans Blender : l'ajouter dans un kit (un objet = une pièce, avec son nom),
  puis écrire son nom dans une fiche de décor.
- **Les flammes** (étape 186) : une pièce qui porte une flamme (torche, bougies, lanterne) a un ou
  plusieurs objets vides nommés `lumiere_1`, `lumiere_2`... à l'endroit de la flamme (leur taille = la
  taille de la flamme). Le jeu y pose un halo qui vacille et, pour quelques-unes, une vraie lumière.
  Dans Blender : ajouter un « Empty » à cet endroit, enfant de la pièce, avec ce nom.
- **Ce qui brille** : `lueurs_donjon.png`, `lueurs_glacier.png`, `lueurs_cimetiere.png` ont la même
  disposition que les palettes : une case noire ne brille pas, une case en couleur brille de cette couleur.

### Les coffres (étape 194)
- `kaykit/donjon/coffres.glb` : le coffre du pack « KayKit Dungeon Remastered 1.0 » (`coffre` +
  `couvercle`, et `coffre_or` + `couvercle_or` rempli de pièces), un `socle` de pierre à deux marches et
  des tas de pièces (`pieces_petit`, `pieces_moyen`, `pieces_grand`). Le couvercle est rangé dans le
  repère de sa charnière (le jeu le fait basculer autour). Posé par `ModeleCoffre`
  (`systemes/visuel/modele_coffre.gd`).
- Palettes : `palette_donjon.png` (trésor : bois et fer), `palette_midas.png` (or, pourpre et marbre),
  `palette_statistique.png` (argent et bleu nuit).

## Comment ils ont été préparés
Les fichiers d'origine (.gltf) ont été allégés avant d'être ajoutés ici :
- seules les animations utilisées par le jeu sont gardées (repos, marche, course, roulade, coup reçu,
  mort, attaques, lancer, sort...) ;
- la texture est séparée du modèle (`*_texture.png`, réduite à 256 × 256 pixels).

## Ajouter un modèle (par exemple depuis Blender)
1. Exporter le modèle en **glTF binaire (.glb)** depuis Blender, avec ses animations.
2. Le mettre dans ce dossier `modeles/` (un sous-dossier par source). Godot crée alors un fichier
   `.import` à côté : **il faut le committer** avec le modèle.
3. Créer sa **fiche** dans `donnees/modeles/` (clic droit > Nouvelle ressource > `DescriptionModele`) :
   le fichier, la taille (`echelle`), les objets à cacher, et le **nom de chaque animation**.
4. Donner cette fiche au personnage (propriété `modele` du Joueur ou d'un ennemi, dans l'Inspecteur).

Si le fichier du modèle manque ou ne se charge pas, le personnage garde sa forme simple (sa capsule) :
le jeu marche quand même.

## `effets/` (étape 327)
Formes faites pour le jeu dans **Blender** par `outils/modeles/construire_effets.py` (sur le PC de Nicolas, où
Blender est installé : `blender -b --factory-startup --python outils/modeles/construire_effets.py -- <projet>`).
Des `.obj` SANS matériau (le jeu met les siens) : boule de feu, explosion de feu (shader `systemes/visuel/feu.gdshader`),
goutte d'eau (Torrent), tourbillon de l'orbe d'eau, élémentaire (corps, poing, queue, chevelures de flammes et
d'éclairs), spectre (corps à capuche, chaîne) et arbre de compétence (tronc, feuillage, pierres).
Leurs `.obj.import` ont `generate_tangents=false` (pas de coordonnées de texture).

