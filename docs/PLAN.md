# Plan du projet : Hyper

Roguelike 3D fantasy, combat en temps réel, caméra vue de dessus inclinée.
Le cœur du jeu : **les synergies** entre sorts, objets, éléments, ennemis et terrain.

Chaque jalon se termine par un critère simple : « c'est fini quand… ».
On avance par petites étapes testables, avec un commit git à chaque étape qui marche.

---

## Jalon 0 : Installation
- Installer Godot 4.7.2, récupérer le projet, le lancer.
- **C'est fini quand** le projet s'ouvre et se lance dans Godot.

## Jalon 1 : Prototype jouable
1. ~~Installer Godot et créer le projet~~ (étape 1)
2. ~~Un personnage (capsule) qui se déplace dans une salle 3D avec des murs ; la caméra le suit.~~ (étape 2)
3. ~~Une première arme (l'épée) et son set d'attaques décrits en données, un ennemi qui poursuit le joueur et l'attaque.~~ (étape 3)
4. ~~Points de vie du joueur à l'écran, mort (« Tu es mort »), retour au hub de démarrage, roulade.~~ (étape 4)
5. ~~Le socle du système d'effets (éléments, statuts en fichiers de données), le feu et la foudre, l'expérience et les bonus de niveau.~~ (étape 5)
   La réaction entre le feu et la foudre est reportée au peaufinage (voir `docs/PEAUFINAGE.md`).
- **C'est fini quand** on joue 2 minutes, on meurt, on recommence, et on voit une réaction entre deux éléments.

## Jalon 2 : La boucle roguelike
- ~~Des salles faites à la main (5 plans), enchaînées au hasard ; 2 portes au choix quand la salle est vidée.~~ (étape 6)
- ~~Types de salle : combat, combat difficile, fontaine de soin.~~ (étape 6)
- ~~Une partie : 6 salles puis un mini-boss (2 attaques). Victoire ou mort = retour au hub.~~ (étape 6)
- ~~Récompenses : le choix d'1 bonus parmi 3 se fait à chaque niveau (décidé à l'étape 5).~~
- ~~Tableau de statistiques à la fin de chaque partie (mort ou victoire).~~ (étape 7)
- Une « graine » aléatoire (seed) pour rejouer la même partie : **abandonnée** (décision du 29/11/2026).
- **C'est fini quand** une partie complète dure 10 à 15 minutes et change à chaque fois.

## Jalon 3 : Les synergies (le cœur du jeu)
- ~~Nouveaux ennemis : l'archer (tirs annoncés par une ligne au sol) et les élémentaires de feu et de
  foudre (immunisés contre leur élément, leurs coups le posent sur le joueur).~~ (étape 8)
- ~~Nouvel élément : le vent (gros recul), avec ses 3 bonus.~~ (étape 8)
- Le joueur peut maintenant porter des statuts (brûlure, foudre, étourdi). (étape 8)
- ~~L'évolution des armes : l'utilisation débloque de nouveaux coups de combo ; le maître d'armes du hub
  affiche l'avancement et permet de composer son combo (3 coups). Progression sauvegardée.~~ (étape 9)
- ~~L'épée : 7 nouveaux coups à débloquer (Percée, Marque élémentaire, Onde tranchante, Double
  entaille, Retraite tranchante, Coup de pommeau, Traversée) ; Revers et Fauchage retirés.~~ (étapes 129 à 136)
- ~~Une deuxième arme (= une autre classe) : l'arme de jet (shurikens, kunai, piège), choisie chez le
  maître d'armes.~~ (étape 14) D'autres armes pourront suivre.
- ~~Sorts (Boule de feu, Bourrasque) et objets (7, en 3 catégories), en fichiers de données ; or, salles
  au trésor, Shopper ; sort de départ et fiche des sorts chez le maître d'armes.~~ (étape 10)
- ~~Une salle d'essai (« bac à sable »), reliée au hub, pour tester les combinaisons.~~ (étape 11)
- Reportés au peaufinage (`docs/PEAUFINAGE.md`) : les réactions entre éléments et le terrain réactif.
- **C'est fini quand** on ajoute un nouvel élément, un nouvel ennemi ou un nouvel objet en créant des
  fichiers de données, sans réécrire le code existant.
  **Atteint** après l'étape 14 (arme de jet validée en jeu).

## Jalon 4 : Contrôles et premiers tests sur appareil
- ~~Version web automatique, publiée sur GitHub Pages à chaque mise à jour, pour jouer dans Safari
  sur iPhone (pas de Mac pour l'instant : pas d'application iPhone native).~~ (étape 12)
- ~~Clavier + souris, manette, écran tactile (joystick virtuel + boutons).~~ (étape 13)
- ~~Interface lisible sur petit écran (téléphone tenu debout), menu pause, premier réglage
  (aide à la visée).~~ (étape 13)
- Premier export natif sur téléphone : **reporté** (pas de Mac pour Xcode, pas de téléphone Android
  pour l'instant). On teste avec la version web ; l'application native viendra avec la publication.
- **C'est fini quand** la même partie se joue confortablement sur ordinateur et sur téléphone.
  **Atteint** : validé sur iPhone (version web) après l'étape 13 bis.

## Jalon 5 : Contenu et progression
- Boss, 2 ou 3 biomes, davantage d'ennemis, de sorts et d'objets.
  (Étapes 20 à 23 : deux mondes, les Ruines puis le Glacier ; l'élément Eau et le sort Torrent ;
  les ennemis du Glacier ; le loup-garou, boss du Glacier.)
  3e monde, **la Crypte** (sans nouvel élément pour l'instant) :
  - ~~la structure en trois mondes et le décor de la Crypte~~ (étape 36) ;
  - ~~les ennemis de la Crypte~~ (étapes 49 à 52 : corbeau, spectre, nécromancien et ses squelettes) ;
  - ~~le boss de la Crypte : le **Vampire**~~ (étape 55) ;
  - ~~des bonus de niveau simples (PV, dégâts, vitesse, recharge), pour qu'une longue partie propose
    toujours des cartes~~ (étape 72 : carte « Général », bonus cumulables).
  - L'élément Ombre : **reporté au peaufinage** (décision du 01/12/2026).
  4e monde, **le Volcan** (demande du 07/12/2026) :
  - [x] la structure (11 salles, PV et expérience × 2,5) et le décor du Volcan (étape 237) ;
  - [x] les ennemis du Volcan et son mini-boss (étape 238 : Molosse de lave, Pyromancien, Squelette calciné,
    Titan de magma) ;
  - [x] le boss du Volcan, le Roi des cendres : son modèle et ses 4 attaques (étape 239 : Marteau de forge
    et sa fissure de lave, Pluie de météores et ses rochers, Charge du titan qui l'assomme contre un mur,
    Souffle ardent) ;
  - [x] sa seconde phase : 3 attaques de plus (étape 240 : Marée de lave, Geysers en spirale, Cœur en fusion).
  (Étape 16 : 2 nouveaux objets, le mini-boss s'énerve, des emojis pour les sorts et objets.)
- ~~Progression entre les parties : l'Essence (monnaie permanente) et la Collectionneuse (débloquer
  armes, sorts et objets).~~ (étape 15)
- Progression à long terme (« grinding », demande du 02/12/2026) :
  - ~~des améliorations de niveau qui se débloquent pendant la partie (prérequis)~~ (étape 143) ;
  - ~~des exploits, additionnés d'une partie à l'autre, qui révèlent les achats de la
    Collectionneuse~~ (étape 144) ;
  - ~~de nouvelles améliorations générales et élémentaires, compatibles avec toutes les armes~~
    (étapes 145 à 149).
- Sauvegarde, statistiques, équilibrage.
- **C'est fini quand** le jeu est « complet » et donne envie d'y revenir.

## Jalon 6 : Habillage et peaufinage
- Modèles 3D simples (low-poly), animations, effets visuels, sons et musique, menus.
  - [x] Style toon avec contour : héros, ennemis, murs et obstacles (étape 182).
  - [x] Modèle 3D animé du héros (Chevalier KayKit, étape 183).
  - [x] Modèles 3D animés des ennemis humanoïdes (squelettes, barbares, voleur, mage : étape 184).
  - [x] Décor des salles : dalles, murs en pierre, piliers, objets, une allure par monde (étape 185).
  - [x] Ambiance lumineuse des mondes : soleil, ombres colorées, brume, flammes qui brillent et
    éclairent, particules dans l'air, vignette (étape 186).
  - [x] Style « Grimoire » de tous les menus : thème sombre et doré, polices Cinzel et Alegreya (étape 187).
  - [x] Cartes de choix animées (montée de niveau, trésor, boutique) : médaillon, bandeau de couleur,
    apparition, survol, reflet (étape 188).
  - [x] Collectionneuse, maître d'armes et inventaire du menu Pause en cartes (étape 189).
  - [x] Interface en jeu : médaillon du niveau, barre de vie animée, or et Essence, sort en médaillon
    avec recharge circulaire (étape 190).
  - [x] Effets visuels des sorts : éclat au lancer, traînées, explosion de flammes, éclaboussure,
    traits de vent, aura électrique (étape 191).
  - [ ] Décor du hub et de la salle d'essai.
  - [x] Monde 1 (les Ruines) en plein air : prairie et coins pavés, murs en ruine (colonnes, lierre, pans
    effondrés), forêt derrière les murs, lumière de jour (étape 221, version A).
  - [ ] Modèles des créatures (loups, golem, corbeau, spectre, élémentaires, Vampire...) : Blender.
- **Peaufinage** : on reprend ensemble **tous** les sujets mis de côté dans `docs/PEAUFINAGE.md`
  (réactions entre éléments, équilibrage, ressenti des coups…). On peut avancer cette étape si besoin.
  - ~~Sujets 39 à 53 (ennemis, apparition, calcul de chemin, archer, ressenti des coups, portes)~~
    (étapes 73 à 82, 01/12/2026). Reste : les sujets 1 à 38.
  - [x] Réglages du 04/12/2026 (étape 192) : M le Maudit jamais avec une fontaine, Combat doré ×4,
    Marée haute sur les sorts d'eau, combinaisons au niveau 8, aspiration et lumière plus discrètes,
    vraie roulade avec Souplesse, vagues 10 s plus tard, maisons de monstres 2 fois plus rares,
    salle de la mort dans le tableau de fin.
  - [x] Réglages du 05/12/2026 (étape 193) : combinaisons au niveau 7, salles spéciales 2 fois plus rares,
    ennemis interrompus à chaque coup pendant leur attaque, une salle de plus dans le Glacier, menu Pause
    pendant le choix d'un bonus.
  - [x] Vrais coffres 3D (étape 194) : trésor, statistique et trésor de Midas (grand, doré, sur un socle).
  - [x] Frère de sang = le chevalier du héros repeint en noir, cape rouge (étape 195).
  - [x] Shopper du marché noir : améliorations de niveau à 300 or (étape 196).
  - [x] Modèles 3D du Glacier (étape 197) : loup des glaces, loup alpha, golem de glace, esprit du
    blizzard et Loup-garou (debout, oreilles pointues).
  - [x] Réglages du 05/12/2026 (étape 198) : Torrent 15 dégâts, 5 objets retirables chez le Voyageur,
    expérience × 1,5 au Glacier et × 2 dans la Crypte, 9 salles dans ces deux mondes, 3 améliorations
    du Frère de sang, 3 coffres pour M le Maudit.
  - [x] Objet Larme d'ondine (+50 PV) et améliorations générales Combativité et Focus (étape 199).
  - [x] Salle de la Loterie : le forain et sa grande roue, une fois par monde (étape 200).
  - [x] 10 plans de salle variés (cour, galerie, croix, alcôves, équerre, murets, nef, éboulis, T,
    vestibule) dans les 3 mondes, et 2 nouvelles arènes de boss aérées (étape 201).
  - [x] Hub agrandi et rond : clairière en ruines, statue en or du héros, un décor propre à chaque
    personnage (étape 202).
  - [x] Statue du hub tournée vers la caméra ; panneau en bois des nouveautés devant elle (numéro et
    résumé de chaque mise à jour, `donnees/mises_a_jour.tres`) (étape 222).
  - [x] Élément combiné 🔥⚡ Plasma (Feu 7 + Foudre 7) et sa carte Blaster : charges de plasma, état
    Plasma, rayon d'énergie du 3e coup (étape 223).
  - [x] 4 évolutions de Buddy au niveau neutre 14 (Puissance, Vigueur, Agilité, Concentration), chacune
    avec son modèle et son pouvoir (étape 224).
  - [x] Réglages du 07/12/2026 (étape 225) : roulade à tout moment, Potion 2 min, Combo 3 = Combo 2 +
    niveau 2, orbes d'eau × 3, gouttes × 2, étourdissement 1,5 s, niveau sur les cartes d'élément.
  - [x] Visée automatique des sorts (ennemi le plus en face), option du menu Pause (étape 226).
  - [x] Blaster contre les boss (2 charges, rayon × 2) ; ralentissements du rayon corrigés (traînée d'un
    seul morceau, micro-pause plus douce) ; Buddy vérifié (étape 227).
  - [x] Réglages du 07/12/2026 (3) (étape 228) : Vent arrière (Combo de vent + vent 2, 3 s), Combo de vent 3,
    Tourbillon de vent 3 retiré, Potions niveau 4, Torrent 7 s, PV des ennemis +10 % et des boss +20 %.
  - [x] Njord (étape 229) : Typhon mystique seul au 1er choix, 5 dégâts ; Typhon mystique 2 et 3 ; Source de Njord.
  - [x] Le joueur pousse doucement les ennemis contre lesquels il marche, boss compris (étape 230).
  - [x] Buddy gagne 10 % des caractéristiques du joueur, 25 % une fois évolué (étape 231).
  - [x] Courbe d'expérience : pareille jusqu'au niveau 13, puis +10 % cumulés par niveau (≈ niveau 30 à la fin du
    monde 5) (étape 232).
  - [x] Piliers du Glacier en colonnes gelées plus hautes ; fontaines de soin plus belles (étape 233).
  - [x] Fouet de l'Osa : bonus et soin aussi pour tous les alliés présents (étape 234).
  - [x] 5 nouvelles tenues du héros et onglet « Sapologie » chez Zango pour en changer gratuitement (étape 235).
  - [x] Nuage de Kirin un peu transparent et plus haut ; ses dégâts et ses soins divisés par 2 ; dégâts des
    ennemis +3 % par salle traversée au lieu de +2 % (étape 236).
  - [x] Compteur d'images par seconde (option du menu Pause) pour mesurer la fluidité (étape 301).
  - [x] Réglages du 07/12/2026 (6) (étape 241) : Tourbillon de hache du Boss des Ruines (puis tournis), PV du
    Vampire +30 % et du Roi des cendres +40 %, vie des ennemis × 2 à deux en coop, Surcharge 2 et 3 +15 % / +30 %
    de dégâts, Potion 1 min 30, Allonge (combo 30 % plus loin), carte Buddy proposée d'office au niveau neutre 7.
  - [x] Lot du 08/12/2026 (étape 242) : +5 PV par montée de niveau, spéciale Parchemin explosif de l'arme de
    jet (saut périlleux arrière), projectiles de l'arme de jet redessinés et kunai tenu en main, tenue Ninja de
    l'ombre (masque, longue écharpe qui flotte). 6 nouveaux coups de l'arme de jet proposés (à choisir).
  - [x] Arme de jet (étape 243) : coups Lune revenante (boomerang, rattrapée = attaques plus rapides) et Grues
    de papier (chercheuses), spéciale Danse des ombres (ruée d'ombre, kunai qui explosent ensemble) ; Éventail
    et Salve retirés.
  - [x] Spéciale Substitution de l'arme de jet (étape 244) : 2 s pour esquiver un coup, bûche qui explose à sa
    place, réapparition derrière l'attaquant, Invisible 1,5 s (les ennemis ne visent plus le joueur).
  - [x] Étape 245 : Parchemin explosif (350 utilisations) et Danse des ombres (450) deviennent des coups du
    combo de l'arme de jet (dégâts baissés) ; Pause > Options > Image : curseurs Luminosité et Contraste
    (50 à 150 %) et bouton « Par défaut ».
  - [x] Étape 246 : recharge de la Substitution 15 s (au lieu de 10 s).
  - [x] Étape 247 : bug du Shuriken géant pendant la Surcharge, coups du jet ÷ 2 (grues à 7, plus grandes),
    un seul effet par ennemi pour les coups à plusieurs projectiles, dégâts des monstres plus forts (courbe
    comme l'XP), Buddy plus grand une fois évolué, prudent à vie basse, joyeux en fin de salle.
  - [x] Étape 248 : cérémonie des meilleurs en coop (soutien, sauveteur, chasseur, MVP sur un podium), Fouet de
    l'Osa aux coéquipiers, ennemis d'élite dès le 3e monde, spéciales à tout moment (sauf roulade), visée du
    kunai explosif, Substitution sans invisibilité, Danse des ombres tournée vers sa cible, cartes « Spéciale »
    et « Attaque chargée », Plasma −1/3, traces de feu effacées entre les salles, loup-garou 1 à 3 courses.
  - [x] Étape 249 : l'antichambre avant le donjon (Para, Doxe : 1 objet sur 2 pour 400 💎), barre de vie des
    boss de monde et de M le Maudit, carrés des bonus/malus du héros, 0,5 s de protection après une montée de
    niveau, Fureur 3 au plus pour le héros, Buddy géant avec une aura au niveau 3, personnages du Parieur cachés
    pendant les mini-boss, course « bras en arrière » du Ninja de l'ombre, Plasma ÷ 2, Estoc +17 dégâts et
    +1,4 m, moins de ralentissements (statue, changements de lieu, ombres, éclairs, chiffres de dégâts).
  - [x] Étape 250 : plus de fausse « barre de chargement » (barre des boss sans boss), barre des boss plus haute,
    carrés des bonus/malus à droite de la barre de vie du héros, antichambre plus petite ; 4 idées de second
    boss par monde proposées.
  - [x] Étape 251 : deux boss par monde (tirés au hasard, porte « Le boss ») ; nouveau boss des Ruines, l'Écho des
    Ruines (écho de ses attaques, dalles levées, disque ricochet, statues d'écho ; foudre et vent) ; chaque boss
    essayé automatiquement sur GitHub.
  - [x] Étape 252 : nouveau boss de la Crypte, la Dame aux Cierges (salle sombre, cierges et malus Ténèbres, souffle
    glacé, pluie de cire, danse des flammes ; feu et eau).
  - [x] Étape 253 : nouveau boss du Glacier, la Valseuse de givre (arabesque et murs de glace, verglas où l'on
    glisse, stalactites, miroirs et éclats qui rebondissent, blizzard ; feu et vent).
  - [x] Étape 254 : nouveau boss du Volcan, le Serpent des braises (corps en anneaux qui brûle, plongeon sous la
    lave, anneau de feu, crachats et mares de lave, division en Serpenteau ; eau et foudre).
  - [x] Étape 255 : réglages (Kirin en deux temps, Vent arrière tous les 5 ennemis, Sangsue, Tempête de fuego,
    Tempête de fuego proposée seule, vie des boss de monde +20 %).
  - [x] Étape 256 : cérémonie des meilleurs en 20 s, avec suspense (pseudos qui défilent, « Et le MVP est... »,
    projecteurs qui cherchent), MVP plus loin, bouton « Passer » en haut.
  - [x] Étape 257 : plantages après le monde 3 : traversée des 4 mondes dans la vérification GitHub (mémoire stable,
    pas de fuite), 2e ligne du compteur d'images (nœuds, dessins, mémoire vidéo), lumières de la Dame aux Cierges
    liées à l'option « Lumières des torches ».
  - [x] Étape 258 : contrôle à une main au doigt (toucher, rester appuyé, glisser, balayer) et option pour revenir
    aux boutons.
  - [x] Étape 259 : textes simplifiés (annonce de la maison de monstres, portes, ~50 cartes, messages des
    personnages et du menu Pause).
  - [x] Étape 260 : bonus importants de nouveau écrits au-dessus du héros (Substitution, Plasma, Supersub,
    Surcharge, Fouet de l'Osa).
  - [x] Étape 261 : l'Écho des Ruines frappe 2 fois plus fort ; ses attaques et leurs annonces se voient mieux.
  - [x] Étape 262 : couleur de chaque objet = couleur de son élément (23 objets recolorés).
  - [x] Étape 263 : trésor de Midas présenté en cartes rangées par élément (pastilles pour trier).
  - [x] Étape 264 : Buddy niveau 3 au niveau neutre 28, PV +10 % par niveau, carte « Soins partagés » (25 %).
  - [x] Étape 265 : avec la tenue Ninja, Buddy devient une grenouille (verte, orange + shuriken, rouge + écharpe et katanas).
  - [x] Étape 266 : cartes cumulables sans la phrase « autant de fois », PV de base de Buddy + 20 %, Écho des Ruines dégâts ÷ 2.
  - [x] Étape 267 : Buddy n'arrive plus dans la salle suivante avant le héros.
  - [x] Étape 268 : combat de la Dame aux Cierges plus fluide (2 vraies lampes de cierge au plus, flammes au sol plus légères).
  - [x] Étape 269 : objet neutre Talisman étoilé (+1 % de dégâts par niveau neutre).
  - [x] Étape 270 : carte neutre Complicité (niveau neutre 25) : Buddy +0,5 % d'attaque par niveau neutre.
  - [x] Étape 271 : objet neutre Sablier complice (bonus des sorts neutres et de Buddy + 50 % de durée).
  - [x] Étape 272 : le Voyageur D.D présente ses objets comme le trésor de Midas (cartes par élément, pastilles).
  - [x] Étape 273 : fluidité (roue de la Loterie, retour de Buddy, épée de Damoclès, effets nombreux, ombres).
  - [x] Étape 274 : réglages (Glacier 10 salles, Crypte 9, Substitution +10 PV, Blaster sans bonus contre les boss,
    Buddy 90 % des PV du héros à son dernier niveau).
  - [x] Étape 275 : objet neutre Os du compagnon (invocations + 20 % de PV, dégâts, vitesse, vitesse d'attaque).
  - [x] Étape 276 : carte neutre Épée de Damoclès 2 (+1 % de dégâts des épées par niveau neutre ; niveau neutre 20).
  - [x] Étape 277 : carte neutre Buddy Puissance 2 (dégâts × 2, ruée de 5 m toutes les 20 s : 400 dégâts).
  - [x] Réglages du 05/12/2026 (étape 203) : bouton Pause en haut à droite pendant les choix, Fureur du
    loup-garou divisée par 2, Bourrasque × 2 dégâts, Roulade tempête 1,5 fois plus loin.
  - [x] Aquafulgur réduit à Kirin (orbes noires et plus grosses, proposé seul) et Kirin 2 (les éclairs
    passent par une orbe, puis vers l'ennemi le plus proche) (étape 204).
  - [x] Objet vent Voile du zéphyr : invulnérabilité de la roulade +50 % (étape 205).
  - [x] Collectionneuse rangée en onglets (Armes, Sorts, Objets) et sous-onglets par élément (étape 206).
  - [x] Collectionneuse : onglet « À acheter », Voile du zéphyr et Larme d'ondine à débloquer (étape 207).
  - [x] Dégâts de tous les sorts doublés (étape 208).
  - [x] Surcharge : zone des coups de l'arme 2 fois plus grande, illuminée de petits éclairs (étape 209).
  - [x] 2 salles de plus dans chaque monde : Ruines 8, Glacier 11, Crypte 11 (étape 212).
  - [x] Loterie : 3 nouveaux lots, Super bingo, Choix supplémentaire, Carte de fidélité (étape 213).
  - [x] Maître d'armes : choix de l'attaque spéciale ; nouvelle spéciale de l'épée, la Potion (étape 214).
  - [x] Cartes d'élément de la spéciale adaptées à la Potion : 7 potions élémentaires (étape 215).
  - [ ] Un 2e niveau pour chaque Potion élémentaire (mis de côté le 06/12/2026 : propositions dans PEAUFINAGE.md).
  - [x] Potion : recharge en 50 coups (au lieu de 25). Kirin refait : les orbes d'eau forment un nuage noir
    (pluie qui soigne dès 10 orbes, foudroiements de 200 dégâts à 15, 20, 25, 30, 35 orbes, puis il se
    dissipe ; 30 s d'attente) ; Kirin 2 = nuage de 45 orbes, 300 dégâts, pluie de 10 PV/s (étape 216).
  - [x] Loups des glaces moins pressés : 1,6 s de récupération après le bond au lieu de 0,6 s (étape 217).
  - [ ] Image de l'écran « Chargement… » (à choisir plus tard : voir PEAUFINAGE.md).
  - [x] Réglages : Kirin 2 = nuage de 50 orbes ; Maîtrise élémentaire 3 fois au plus ; Cadence après 3 Agilité,
    Élan après 5, Épée de Damoclès après 7 Puissance ; Baguette vorace 10 % ; Lame ardente refaite (Bouclier de
    feu 3 s tous les 6 coups) (étape 218).
  - [x] Élément neutre (ancienne carte « Général », avec son niveau) et sort neutre Fouet de l'Osa (étape 219).
  - [x] Buddy : allié mini-chevalier de l'élément neutre (niveau 7), qui évolue aux niveaux neutres 14 et 21 (étape 220).
- Identité : nom définitif, logo, icône.
- **C'est fini quand** une personne qui découvre le jeu le trouve beau et agréable à manipuler.

## Jalon 6 bis : Coop en ligne (jusqu'à 3 joueurs, décidé le 07/12/2026 : voir DESIGN.md)
- [x] Premier essai : relais sur le PC B (jeu sans écran en serveur WebSocket + Cloudflare Tunnel), section
  « Coop (essai) » du menu Pause, les héros des autres joueurs visibles dans le hub (étape 302).
- [x] Partir ensemble : l'hôte (1er connecté) lance la partie et choisit les portes, tout le monde le suit,
  avec la même graine de hasard (mêmes salles) ; on se voit dans la salle (étape 303).
- [x] Mêmes ennemis pour tous : le serveur les calcule (doublures `JoueurDistant` des joueurs), les
  téléphones montrent des pantins (`EnnemiDistant`) ; fin de salle décidée par le serveur (étape 304).
- [x] Les coups des joueurs touchent les ennemis du serveur (étape 305).
- [x] Partie complète à plusieurs (étape 306) : coups des ennemis renvoyés au téléphone, à terre / relevé,
  défaite d'équipe, expérience et or partagés, zones d'attaque et tirs ennemis visibles, difficulté
  selon le nombre de joueurs.
- [x] Pause partagée (les ennemis s'arrêtent), M le Maudit, ondes de choc et effets de M recréés sur les
  téléphones, gestes d'attaque des pantins (étape 307).
- [x] Tous les bonus du joueur marchent sur les ennemis du serveur : les pantins deviennent de vrais ennemis
  « miroirs » sur chaque téléphone (étape 308).
- [x] Aspiration, attraction du Tourbillon de vent et collisions (Vent arrière, Œil du cyclone) en coop
  (étape 309).
- [x] Après le 1er vrai test : version vérifiée à la connexion, pause qui fige tout le monde, ennemis qui
  visent le joueur le plus proche, gestes et modèle des autres joueurs (étape 310).
- [x] Trésor de Midas sans rien à proposer : vraie raison + Essence, comme le coffre normal (étape 311).
- [x] Sorts des alliés visibles (geste, projectiles, effets), message de pause centré, alerte et journal si un
  téléphone n'a pas la même salle que le serveur (étape 312).
- [x] Souffle de Bourrasque et auras des alliés visibles ; filet de sécurité du serveur pour les ennemis hors
  de la salle (étape 313).
- [x] Bug des ennemis « dehors et invincibles » trouvé et corrigé : les doublures des joueurs déclenchaient
  les portails du serveur (étape 314).
- [x] Le Volcan de Noé en coop : frappes, météores, rochers, fissures, explosions (étape 315).
- [x] Statuts des ennemis communs à tous les joueurs, dégâts des malus comptés une fois (étape 316).
- [x] Seconde phase du Roi des cendres en coop (bouclier, marée de lave, geysers) ; comportements en plus des
  boss coupés sur les miroirs (étape 317).
- [x] Partie complète avec deux robots « réalistes » (marche, coffres, personnages, portails, pause, relève) ;
  correctifs : invocations posées sur le sol, expérience de la loterie partagée (étape 318).
- [x] Après le 3e essai : niveaux gardés à terre, pas de pause pour les coffres et personnages une fois la
  salle finie, portails qui attendent tout le monde (étape 319).
- [x] Deux serveurs (officiel = version de Noé, mis à jour tout seul ; essai = copie de Nicolas) et version
  vérifiée avec le numéro de mise à jour (étape 320).
- [x] Connexion au serveur perdue en pleine partie : on continue seul, normalement (étape 321).
- [x] Ce que crée chaque joueur se voit chez les autres (Buddy, orbes communes, reflets des effets, éclairs) ;
  Bourrasque et Aspiration sur les vrais tirs ennemis ; Fouet de l'Osa pour les coéquipiers (étape 322).
- [x] Parieur en coop : un pari pour l'équipe, mini-boss chez tous, trésors pour chacun ; correction : un
  dialogue ouvert bloquait l'envoi de la position du joueur (étape 324).
- [x] Découper `systemes/reseau/reseau.gd` en 4 étages, et code de la coop sans aucune remarque de gdlint (étape 323).
- [x] Petite barre de vie au-dessus des ennemis touchés ; plantage du 3e monde trouvé (chiffres de dégâts : une
  taille de police par montant = mémoire qui monte sans fin) et corrigé ; essai `--partie-auto` (étape 325).
- [x] Frère de sang : pacte de sang répétable (10 % des PV max, +5 % par pacte) au lieu de 3 améliorations offertes (étape 326).
- [x] Premiers modèles faits avec Blender (étape 327) : boule de feu et explosion (shader de feu), goutte du Torrent,
  orbe d'eau, nuage de Kirin (cornes, foudre bleue), élémentaires, Spectre, arbre de compétence du hub (décor).
- [x] Coups jamais obtenus secrets chez le maître d'armes (« ??? ») ; attaque animée du Spectre (étape 328).
- [ ] Le jeu accepte plusieurs héros (plus de « LE joueur » unique dans le code ; pauses, micro-pauses,
  HUD et caméra propres à chaque joueur), testé sur PC avec plusieurs fenêtres de Godot.
- [ ] Réseau : l'hôte calcule la partie, les autres envoient leurs gestes et reçoivent ce qui se passe.
- [ ] Règles de la coop : XP commune, or séparé, coffres à tour de rôle, boutiques individuelles, vote des
  portes, relever un coéquipier, difficulté selon le nombre de joueurs.
- [ ] Version web : serveur relais (WebSocket/WebRTC, adresse https), code de partie, hub commun.
- **C'est fini quand** Noé, David et Nicolas finissent une partie ensemble, chacun sur son iPhone.

## Jalon 6 ter : Arbre d'avancement (souhait de Noé du 09/12/2026, « à terme »)
Le joueur débloque le contenu du jeu (objets, améliorations, combinaisons) par un arbre d'avancement
permanent, visible dans le jeu, tiré de l'arborescence des cartes. Pistes, conseils et questions à trancher :
`docs/PEAUFINAGE.md` (partie « Essence et Collectionneuse »). À faire quand la liste du contenu sera à peu près
stable.
- [ ] Trancher les questions (ce qui est ouvert au départ, prérequis en partie gardés ou non, rôle de la
  Collectionneuse, coups des armes et tenues à part ou non, affichage sur téléphone).
- [ ] Les données de l'arbre (un nœud = contenus, prix, parents, exploit, place), en gardant les achats déjà faits.
- [ ] L'écran de l'arbre (téléphone debout) et son lieu dans le hub.
- **C'est fini quand** un nouveau joueur voit, dès sa 1re visite, ce qu'il peut débloquer ensuite et pourquoi.

## Jalon 7 : Optimisation et tests
- Performances sur téléphone (fluidité, batterie, chauffe), poids de l'application.
  - [x] Moins d'à-coups : les shaders déjà fabriqués sont gardés (gardien `GardeMateriaux`), et la carte
    de navigation d'un plan de salle n'est calculée qu'une fois (étape 210).
  - [x] Préchauffage à l'entrée d'un monde (écran « Chargement… ») et fondu au noir entre deux salles ;
    les sortes de matériaux vues sont notées pour être préparées dès la partie suivante (étape 211).
- Tests par d'autres joueurs : TestFlight (Apple), test fermé (Google Play).
- Accessibilité : taille du texte, éléments reconnaissables autrement que par la couleur.
- **C'est fini quand** le jeu tourne bien sur un téléphone moyen et que les testeurs n'ont plus de problème bloquant.

## Jalon 8 : Publication
- Comptes : Apple Developer (99 $ par an), Google Play Console (25 $ une fois).
- Fiches des stores : captures, description, classification d'âge, politique de confidentialité.
- App Store (iPhone, iPad, Mac), puis Google Play. Pour un nouveau compte personnel, Google demande
  aujourd'hui un test fermé avec une douzaine de testeurs pendant 14 jours avant la publication
  (règle à revérifier le moment venu).
- **C'est fini quand** le jeu est téléchargeable sur les stores.

---

## Architecture des synergies (aperçu)

Détaillée et discutée ensemble à l'étape 5. L'idée générale :
- **Tags** : de simples étiquettes posées sur les choses (« feu », « mouillé », « herbe », « inflammable »…).
- **Effets** : des fichiers de ressources (`.tres`). Un fichier = un effet (infliger des dégâts, poser un statut, créer une zone…).
- **Réactions** : des règles en données, du style « si une cible porte le tag A et reçoit B, alors déclencher C ».
- Ajouter une nouveauté = ajouter des fichiers de données (et parfois un petit script d'effet), sans toucher au reste.
