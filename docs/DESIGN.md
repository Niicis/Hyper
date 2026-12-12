# Décisions de design

Nom du jeu (provisoire) : **Hyper**.

Ce qu'on a décidé ensemble, et ce qui reste à décider. On le met à jour à chaque décision.

---

## Décidé

### Caméra
- Vue de dessus inclinée, **fixe** : elle ne tourne jamais, elle suit le personnage en douceur.

### Ressenti des coups (étape 81, choix du 01/12/2026)
Autoload `Ressenti` (`systemes/ressenti.gd`) :
- **Micro-pause** (réglée à l'étape 106 : plus discrète, et selon les **dégâts du coup**) : le jeu presque
  figé (5 % de sa vitesse). Coups du joueur : rien en dessous de **12 dégâts**, puis de plus en plus long,
  jusqu'à **0,07 s** pour **100 dégâts** ou plus. Coups reçus : rien sous 5 dégâts, jusqu'à 0,06 s pour 45.
  Pas deux micro-pauses à moins de 0,12 s. Le tremblement suit la même règle.
- **Chiffres des dégâts** (étape 106) : plus le coup est gros, plus le chiffre est **grand** (taille normale
  jusqu'à 20, jusqu'à 2,2 fois plus grand pour 150 ou plus), pour les dégâts faits comme reçus.
- **Tremblement de l'écran** : aux gros coups, quand le joueur est touché (plus fort) et aux explosions.
  Option « Tremblement de l'écran » dans le menu Pause, onglet « Options » (cochée par défaut, sauvegardée).
- **Flash blanc** : un ennemi touché devient blanc 0,12 s, avec un voile blanc lumineux par-dessus.
- **Ralenti final** : quand le dernier ennemi d'une salle tombe (vague finale, mini-boss, boss), le jeu passe
  à **30 %** de sa vitesse pendant **0,9 s** (temps réel).

### Visée
- Le personnage attaque **dans la direction où il regarde**, c'est-à-dire là où il marche.
- Au tactile seulement : **aide à la visée** (voir ci-dessous), qu'on peut couper dans le menu Pause.
- **Visée automatique des sorts (étape 226, demande du 07/12/2026)** : partout (clavier, manette, doigt),
  un sort qui part devant (projectile ou zone) vise l'ennemi **le plus en face** du personnage : le plus
  petit angle avec son regard, **60° au plus de chaque côté**, **14 m au plus** (choix de la personne). Le
  personnage se tourne vers lui (sauf en pleine roulade). Aucun ennemi devant : le sort part tout droit.
  Option **« Visée automatique des sorts »** du menu Pause (Options), **cochée par défaut**
  (`Options.visee_auto_sorts`, `LanceurSort._direction_du_sort()`).

### Téléphone et commandes tactiles (étape 13)
- Sur téléphone, on joue **tenu à la verticale** (portrait) ; sur ordinateur, à l'horizontale.
  Le jeu s'adapte à la forme de l'écran : en portrait, la caméra regarde plus vers le bas et garde
  une largeur de vue fixe ; les menus passent sur une colonne et défilent au doigt.
- **Joystick flottant** sur la moitié gauche de l'écran : il apparaît là où l'on pose le pouce.
- Boutons à droite : **Attaque** (le plus gros ; maintenir puis relâcher = attaque chargée),
  **Spéciale**, **Roulade**, **Sort** (à la couleur du sort, son emoji dessus, nom en dessous).
  Pendant la recharge de la Spéciale et du Sort : une part sombre qui diminue et les secondes restantes.
- Bouton pour **interagir** seulement à côté de quelque chose ; il dit l'action (Parler, Acheter, Ouvrir…).
- **Contrôle à une main (étape 258, demande du 11/12/2026, choisi par défaut)** : plus de boutons Attaque ni
  Roulade ; un doigt posé n'importe où (sauf sur un bouton et tout en haut) : **toucher** = un coup du combo (au
  lever du doigt) ; **rester appuyé** 0,25 s sans bouger = l'attaque chargée commence (elle part au lever ; on peut
  glisser pour marcher pendant qu'elle se charge) ; **glisser** (plus de 24 px) = joystick qui apparaît là où le
  doigt s'est posé ; **balayer** (lever en moins de 0,3 s après au moins 70 px) = roulade dans ce sens, quel que
  soit le côté. Spéciale et Sort restent, l'un au-dessus de l'autre à droite. Petite aide écrite en bas de
  l'écran jusqu'au premier geste. Option « Contrôle à une main (tactile) » (Pause > Options) : décochée = les
  anciens boutons. Deux doigts marchent aussi (l'un marche, l'autre touche pour attaquer).
- **Aide à la visée** (activée par défaut) : si l'on attaque ou lance son sort sans diriger le joystick,
  le personnage se tourne vers l'ennemi le plus proche (à moins de 7 m pour l'arme, 14 m pour le sort).
  Option « Aide à la visée (tactile) » dans le menu Pause, onglet « Options », sauvegardée.
- **Menu Pause** : Échap, Start, ou le bouton « II » en haut à droite au tactile. Depuis l'étape 193
  (demande du 05/12/2026), il s'ouvre aussi **pendant le choix d'un bonus** (Échap, Start ou le bouton
  « II » en haut à droite, à la même place qu'en jeu depuis l'étape 203), pour consulter son inventaire ;
  en le fermant, on revient au choix.
  Un 3e onglet, **« Lexique »** (étape 116, 02/12/2026) : tout ce qu'il faut savoir, par catégories (les bases,
  éléments, statuts, salles, événements, personnages du hub, bonus et objets). Les éléments y sont expliqués à
  partir de leur fichier ; le reste est écrit dans `donnees/lexique.tres`, **complété à chaque nouveauté**.
  Un 4e onglet, **« Options »** (étape 167, demande du 03/12/2026) : l'aide à la visée et le tremblement de
  l'écran (avant, ces cases étaient sous les onglets).
  Section **« Image »** des Options (étape 245, demande du 08/12/2026) : deux curseurs, **Luminosité** et
  **Contraste**, de **50 % à 150 %** (pas de 5 %, 100 % = l'image normale), et un bouton **« Par défaut »**
  qui remet les deux à 100 %. Ils règlent l'image 3D (pas les menus), par-dessus l'ambiance de chaque monde
  (ils la multiplient), au hub, en partie et dans le bac à sable ; sauvegardés (`Options.luminosite`,
  `Options.contraste`, signal `image_changee`). Fait avec les « réglages de couleurs » de l'Environment de
  Godot (`EnvironnementReglable`), qui marchent aussi sur la version web.
  Pendant une partie, un bouton **« Abandonner la partie »** (étape 97) : au 1er appui il demande de confirmer
  (« Sûr ? Appuie encore pour abandonner »), au 2e l'écran de fin « **Partie abandonnée** » s'affiche, avec
  les statistiques, puis le retour au hub. L'Essence déjà gagnée est gardée.
  Il contient l'**inventaire**, en deux onglets :
  - **Améliorations** : les éléments de chaque partie de l'arme (combo, attaque chargée, spéciale),
    puis les améliorations choisies en montant de niveau (éléments, cartes « Amélioration »),
    avec leur description ;
  - **Objets** : les objets des coffres et du Shopper, avec leur description.
  Le sort n'y est pas : il est déjà affiché (bouton Sort, ou haut de l'écran).
  En haut, sous « Pause » : le **message du lieu** (« Salle 3 / 6 : Combat (vague 1 / 2) »,
  « Salle terminée ! Choisis ta prochaine salle. », l'accueil du hub...).
- Pour alléger l'écran de jeu, les éléments de l'arme, les objets et le message du lieu ne sont
  **plus écrits en jeu** : on les voit dans le menu Pause.
- Les commandes tactiles s'affichent dès qu'on touche l'écran (et d'emblée sur téléphone ou tablette) ;
  le clavier, une vraie souris ou la manette les cachent. Au tactile, toute l'interface est plus grande.

### Armes
- **Une arme = une classe** : l'arme définit la façon de jouer.
- Chaque arme possède **un seul set d'attaques**.
- Ce set **évolue** en fonction de l'utilisation de l'arme et d'autres facteurs, à définir plus tard.
- Le set d'attaques a trois parties :
  - **appui court** sur « attaque » : un **combo** de plusieurs coups enchaînés ;
  - **appui long** puis relâcher : une **attaque chargée** ;
  - **2e bouton** : une **attaque spéciale**, avec un temps de recharge.
- Technique : une arme et ses attaques sont des fichiers de données (`donnees/armes/*.tres`),
  pour pouvoir faire évoluer une attaque sans réécrire le code du joueur.
- **Étape 181 (demande du 03/12/2026) : tous les dégâts des armes +30 %** (chaque coup de l'épée et de l'arme
  de jet : combo, attaques chargées, spéciales ; ex. Taille 10 → 13, Tourbillon 30 → 39, Coup de pommeau 4 → 5,2).
  Les tableaux de dégâts plus bas donnent les chiffres d'avant ; le maître d'armes affiche les nouveaux.
- **Choix de l'arme** : chez le **maître d'armes**, bouton « Partir avec : … ». L'arme équipée est
  sauvegardée et utilisée à chaque partie (et tout de suite dans le hub, pour l'essayer).

### Première arme : l'épée (`donnees/armes/epee.tres`)
| Partie | Attaque | Dégâts | Description |
|---|---|---|---|
| Combo 1 | Taille | 10 | Coup en arc de gauche à droite |
| Combo 2 | Coup puissant | 20 | Arc plus large, fort recul, plus lent |
| Combo 3 | (vide) | | À remplir chez le maître d'armes avec un coup débloqué |
| Chargée | Tourbillon | 30 | Coup circulaire tout autour du personnage. **Depuis l'étape 161, il ne laisse plus de sol enflammé** (avant : avec le feu, une **zone de feu** de 2,6 m pendant 3 s, seulement s'il touchait, brûlure toutes les 2 s) |
| Spéciale | Estoc | 49,5 | Bond de 4 m vers l'avant, portée 3 m, recharge 2,5 s (étape 249, demande du 10/12/2026 : +17 dégâts et +1,4 m de portée ; avant : 32,5 et 1,6 m) |

**La spéciale part à tout moment (étape 248, demande du 09/12/2026)** : dès qu'elle est prête, elle part
tout de suite, même au milieu d'un coup du combo, de l'attaque chargée, d'une autre attaque ou pendant le geste
d'un sort (elle les coupe). Seule exception (choix fait sans demander) : **pas pendant une roulade**. Avant :
l'estoc pouvait seulement « couper le combo » (réglage « Spéciale coupe combo » de l'arme, retiré).

**Attaque spéciale au choix (étape 214, demande du 05/12/2026)** : chez le maître d'armes, section
« Attaque spéciale (une au choix) », on choisit la spéciale de l'arme (sauvegardé, par arme) :
| Spéciale (épée) | Effet | Recharge |
|---|---|---|
| Estoc (de base) | bond de 4 m vers l'avant, 49,5 dégâts, portée 3 m (étape 249) | 2,5 s |
| 🧪 **Potion** | ne frappe pas : le héros boit une potion, **+50 PV** (éclat vert) | **1 min 30** depuis le 07/12/2026 (2 minutes depuis l'étape 225 ; avant : 50 coups qui touchent un ennemi ; 25 avant l'étape 216) |
- La recharge **en coups** compte les coups de l'arme (combo et attaque chargée, projectiles compris) qui
  touchent un ennemi ; **un coup = un ennemi touché** (un coup qui touche 3 ennemis compte 3). Les sorts,
  orbes et dégâts dans le temps ne comptent pas. Le mannequin du hub compte aussi (pour l'essayer).
  Les bonus « recharge » réduisent le nombre de coups (arrondi au-dessus).
- La Potion est prête en début de partie. « Potion prête ! » s'affiche quand elle se recharge ; appuyer
  trop tôt affiche « Encore N coups ». Au tactile, le bouton Spéciale affiche le nombre de coups qui manquent.
- La Potion est disponible **dès le départ** (pas de déblocage). L'arme de jet a deux spéciales : le Piège
  (de base) et la **Substitution** (étape 244), disponibles dès le départ. Le **Parchemin explosif** (étape 242)
  et la **Danse des ombres** (étape 243) ont d'abord été des spéciales ; depuis l'étape 245 (demande du
  08/12/2026) ce sont des **coups du combo** (voir plus bas). Une spéciale sauvegardée qui n'existe plus
  revient à la spéciale de base (le Piège).
- Données : `SpecialeArme` (`donnees/armes/epee/potion.tres`), liste `Arme.speciales`.

### Deuxième arme : l'arme de jet (`donnees/armes/jet.tres`)
Une arme à distance : shurikens et kunai lancés dans la direction où l'on regarde.
| Partie | Attaque | Dégâts | Description |
|---|---|---|---|
| Combo 1 | Deux shurikens | 2 × 3,9 | Deux shurikens en petit éventail |
| Combo 2 | Trois kunai | 3 × 3,25 | Trois kunai en éventail |
| Combo 3 | Shuriken géant | 11,7 | Plus lent, **traverse** les ennemis (touche chacun une fois) |
| Chargée | Kunai explosif | 36,4 | Un kunai qui **explose** à l'impact (rayon 2,5 m). Étape 248 : profite de l'**aide à la visée** (tactile), vers l'ennemi le plus proche à portée de tir |
| Spéciale | Piège à kunai | 45,5 | Posé au sol ; explose (2,6 m) quand un ennemi entre dans son cercle ; recharge 5 s |
| Spéciale (au choix) | Substitution | 50 | Voir plus bas ; recharge 15 s (10 s avant l'étape 246) |
| Coup (350 utilisations) | Parchemin explosif | 13 | Voir plus bas (spéciale à 91 avant l'étape 245) |
| Coup (450 utilisations) | Danse des ombres | 7,8 par kunai | Voir plus bas (spéciale à 39 avant l'étape 245) |

**Étape 247 (demande du 08/12/2026)** : les dégâts de **tous les coups du combo** sont **divisés par 2** (choix
« coups du combo seulement » : l'attaque chargée et les spéciales ne changent pas) : Lune revenante 7,15,
Kunai perforant 9,1, Shuriken explosif 10,4, Parchemin explosif 13, Danse des ombres 7,8 par kunai (valeurs
ci-dessus). Les **Grues de papier** passent à **7 dégâts** chacune (choix : 7, pas divisé par 2) et les grues
sont **plus grandes** (× 2,4 au lieu de × 1 : l'animation du pliage écrasait la taille × 1,5 réglée dans la
scène ; talisman × 1,6, traînée plus large).
**Plusieurs projectiles d'un même coup** (étape 247, choix « un seul par ennemi ») : un ennemi touché par
plusieurs projectiles du même lancer (Deux shurikens, Trois kunai, Grues, explosions des marques de la Danse
des ombres...) reçoit **tous les dégâts**, mais **une seule fois les effets** : statuts et cumuls des éléments,
réactions élémentaires, statut posé par le coup, effets des objets (`quand_coup_porte`, ennemi déplacé),
compteurs (orbes, Soif de sang, recharge en coups de la Potion...). Trois ennemis différents en reçoivent un
chacun, comme pour un coup d'épée. Le MÊME projectile qui retouche un ennemi (Lune revenante au retour) pose
de nouveau ses effets. Les sorts ne sont pas concernés.
**Surcharge et projectiles** (bug corrigé à l'étape 247) : le Shuriken géant agrandi × 2 touchait le **sol**
dès son lancer et disparaissait ; le sol (nœud `Sol`) ne compte plus comme un obstacle pour les projectiles.

Coups à débloquer : **Lune revenante** (30 utilisations, étape 243), **Kunai perforant**
(80 : très rapide, longue portée, traverse), **Grues de papier** (150, étape 243),
**Shuriken explosif** (250 : explose à l'impact), **Parchemin explosif** (350, étape 245) et **Danse des
ombres** (450, étape 245). Éventail (5 shurikens en large éventail) et Salve
(5 kunai serrés) ont été **retirés à l'étape 243** (demande du 08/12/2026) : un combo sauvegardé qui en
contenait un revient au combo de départ de l'arme. Une utilisation = un lancer dont au moins un
projectile touche un ennemi. Les pièges disparaissent au bout de 20 s, ou quand on change de salle.
Au tactile, l'aide à la visée cherche un ennemi jusqu'à presque toute la portée de tir.

**Parchemin explosif (étape 242, demande du 08/12/2026 ; coup du combo depuis l'étape 245, 350 utilisations)** :
d'abord une spéciale de l'arme de jet (recharge 10 s, 91 dégâts), devenue un coup du combo (26 dégâts, sans
recharge, recul 8). Le héros lance devant lui un parchemin qui **s'accroche au premier ennemi touché**, ou **tombe
au sol au bout de 5 m** (ou contre un mur). En même temps, le héros fait un **saut périlleux arrière** (il recule
d'environ 1,5 m ; seulement l'allure : pas d'invulnérabilité). Le parchemin **explose 2 secondes après s'être
accroché** (rayon **1,5 m**, 26 dégâts, flammes) ; un cercle au sol se remplit et clignote pour annoncer
l'explosion. Si l'ennemi meurt avant, le parchemin tombe au sol et explose quand même. Plusieurs parchemins
peuvent être collés au même ennemi.
Les parchemins disparaissent au changement de salle (groupe des pièges).

**Lune revenante (étape 243, coup du combo, 30 utilisations)** : un grand shuriken en croissant de lune
(14 dégâts) lancé à 9 m. Il **traverse** les ennemis à l'aller (chacun touché une fois) en ralentissant au
bout de sa course, fait demi-tour (tout de suite s'il heurte un mur) et **revient vers le héros** (il le suit
s'il bouge, passe au-dessus des murs, chaque ennemi peut être touché une 2e fois). Si le héros le
**rattrape** (le shuriken arrive à 1 m de lui), il gagne le statut **Lune rattrapée** : attaques **50 % plus
rapides pendant 2,5 s** (« Rattrapée ! » s'affiche). Au bout de 3 s de retour, il disparaît.

**Grues de papier (étape 243, coup du combo, 150 utilisations)** : trois talismans (9 dégâts chacun, 7 depuis l'étape 247) lancés
en éventail (70°). Chacun file tout droit 0,3 s en ralentissant, puis **se plie en grue de papier** qui
**chasse** l'ennemi le plus proche (jusqu'à 14 m) : elle vire peu à peu vers lui (320° par seconde au plus)
et vole par-dessus les murs. Les grues d'un même lancer se partagent les ennemis (un ennemi déjà chassé
compte comme 6 m plus loin). Sans ennemi, la grue va tout droit et disparaît au bout de 16 m (ou de 4 s).

**Danse des ombres (étape 243 ; coup du combo depuis l'étape 245, 450 utilisations)** : d'abord une spéciale
(recharge 12 s, 39 dégâts par kunai), devenue un coup du combo (15,6 dégâts par kunai, sans recharge ; un
coup ne peut être qu'une fois dans le combo : une ruée invincible au plus par tour de combo, comme la
Traversée de l'épée). le héros **devient une ombre** (voile sombre,
fumée violette derrière lui) et **fonce tout droit sur 6 m** en 0,3 s, **invincible**, à travers les ennemis
(vers l'ennemi le plus en face s'il y en a un, sinon droit devant ; les murs l'arrêtent). **Étape 248 (demande
du 09/12/2026)** : avant la ruée, il se **tourne vers sa cible** (l'ennemi le plus en face, sinon le plus proche
tout autour de lui) et, après la ruée, il se **retourne vers elle** (avant : il ne se retournait pas). Chaque ennemi frôlé (à moins de 0,9 m de son bord) reçoit un **kunai d'ombre** planté (une fois
par ennemi) ; tous les kunai **explosent ensemble 1 s après la fin de la ruée** (rayon 1,2 m, 15,6 dégâts
chacun ; des ennemis serrés peuvent prendre plusieurs explosions). Si un ennemi meurt avant, son kunai tombe
et explose quand même. Réglages : `Attaque.traverse_tout`, `scene_marque`, `delai_marques`, `scene_trainee`.

**Substitution (étape 244, demande du 08/12/2026, recharge 15 s depuis l'étape 246, 10 s avant)** : la technique des ninjas.
Le héros fait un signe (geste d'invocation) et des **feuilles tourbillonnent** autour de lui pendant **2 s**
(statut « Substitution »). Pendant ce temps, le **premier coup** qu'il reçoit (un coup ou un tir, pas les dégâts
dans le temps) **ne lui fait rien** :
- **un nuage de fumée** et une **bûche piégée** apparaissent là où il a été frappé ; la bûche **explose 0,3 s
  plus tard** (50 dégâts, rayon **2 m**, flammes ; le cercle au sol annonce la zone) ;
- le héros **réapparaît derrière l'ennemi qui l'a frappé** (de l'autre côté de lui, vu depuis l'endroit du
  coup, juste derrière son corps, toujours sur le sol où l'on marche), **tourné vers lui**, dans un 2e nuage ;
- **étape 274 (demande du 11/12/2026)** : le héros **récupère 10 PV** (chiffre vert ; `Attaque.soin_substitution`) ;
- (étapes 244 à 247 : il devenait aussi **Invisible pendant 1,5 s**, les ennemis ne le visaient plus ;
  **retiré à l'étape 248**, demande du 09/12/2026 : les ennemis le revoient tout de suite.)
Une seule substitution par spéciale lancée. Si l'attaquant est inconnu (tir d'un ennemi déjà vaincu, coop),
le héros réapparaît derrière l'ennemi le plus proche (12 m au plus) ; sans ennemi, il reste sur place.
Données : `donnees/armes/jet/substitution.tres` ; statut `substitution.tres` (2 s, aura de feuilles).
(`invisible.tres` et `Statut.invisible` restent dans le jeu, sans plus servir à la Substitution.)

**Allure des armes de jet (étape 242)** : shurikens à 4 lames avec un trou au milieu, kunai avec poignée
enroulée et anneau, shuriken géant à anneau rouge, kunai explosif avec un papier-sceau, traînées d'air ou
d'étincelles, piège = kunai planté la pointe en bas dans un cercle. Le héros tient un **kunai** en main
(au lieu de rien) quand l'arme de jet est équipée.

### Maîtrise des armes (progression permanente)
- Chaque arme compte ses **utilisations** : une attaque (combo, chargée ou spéciale) qui touche
  **au moins un ennemi pendant une partie** (le mannequin du hub ne compte pas).
- Les utilisations **débloquent de nouveaux coups de combo**. Pour l'épée :
  | Coup | Débloqué à | Description |
  |---|---|---|
  | Taille, Coup puissant | dès le départ | le combo d'origine (2 coups ; le 3e se choisit) |
  | Fente | 30 utilisations | estoc rapide, porte loin (2,6 m), arc étroit |
  | Moulinet | 80 | petit coup circulaire (360°), on peut bouger un peu |
  | Écrasement | 250 | lent mais 30 dégâts, gros recul |
  | Percée | 320 | estoc en ligne droite (4 m × 0,8 m) : touche **tous les ennemis alignés**, 11 dégâts, assez lent |
  | Marque élémentaire | 400 | coup faible (5 dégâts) qui pose **2 cumuls de plus** de chaque élément du combo (sans élément, il est mauvais : c'est un choix) |
  | Onde tranchante | 500 | la lame lance une **onde** qui traverse les ennemis sur 6 m (7 dégâts) ; elle porte les éléments du combo |
  | Double entaille | 600 | **2 frappes** rapides dans le même coup (2 × 6 dégâts) : 2 cumuls d'élément, et les objets « à chaque coup » agissent deux fois |
  | Retraite tranchante | 700 | frappe en arc (140°, 9 dégâts) en **reculant de 2,5 m** : frapper puis se mettre hors de portée |
  | Coup de pommeau | 850 | tout petit coup (4 dégâts, 1,5 m) qui **étourdit 1,5 s** (0,6 s avant l'étape 225) ; depuis l'étape 178, il étourdit aussi les boss, mini-boss et M le Maudit ; seul le golem de glace y reste insensible. Réveille l'Éclat de rage, doublé par le Marteau sonnant |
  | Traversée | 1000 | une **roulade invincible** à travers l'ennemi le plus proche devant soi (5 m, cône de 120°) : on passe à travers les ennemis et on atterrit **dans son dos**, puis on se retourne et on frappe (15 dégâts, arc de 140°). Sans ennemi devant : roulade de 3 m, puis la frappe vers l'arrière |
  Seuils volontairement rapides pour tester ; à ralentir au peaufinage.
- Le **niveau** d'une arme = 1 + le nombre de coups débloqués par l'utilisation.
- Un **combo contient au plus 3 coups, tous différents**.
- Le **maître d'armes**, un PNJ du hub (E ou B pour lui parler), liste toutes les armes et leur
  avancement, et permet de **placer** un coup débloqué dans un emplacement du combo (un coup déjà
  placé change de place) ou de **retirer** un coup (le combo garde au moins un coup).
- Seule l'utilisation fait progresser une arme (d'autres facteurs pourront s'ajouter plus tard).
- La progression est **sauvegardée sur l'appareil**, pour toujours (fichier `user://progression.cfg`).
- Un coup débloqué en partie est annoncé **discrètement** (étape 142, demande du 02/12/2026) : son nom
  s'affiche **en haut à droite** pendant 3 s puis s'efface ; il reste une **petite icône « ⚔ ! »** dans ce coin,
  et un **« ! » jaune flotte au-dessus du maître d'armes** dans le hub, tant que le coup n'a pas été vu dans
  son menu (il y est marqué ✨). Le coup est aussi rappelé dans le tableau de fin de partie.

### Sorts
- **Un seul sort à la fois**, lancé avec **L**, la **molette** ou **RB**, puis un temps de recharge.
  Il ne part pas pendant qu'un coup d'épée frappe, ni en roulade, ni étourdi ; il coupe la fin d'une attaque.
- Le **sort de départ** se choisit chez le **maître d'armes** (onglet « Sorts », choix sauvegardé).
  Les sorts y sont **rangés par élément** dans des **sous-onglets** (étape 63 ; des titres à l'étape 41) :
  🔥 Feu, 💨 Vent, ⚡ Foudre, 💧 Eau... ; on ne voit que les sorts de l'onglet ouvert (au départ, celui de
  l'élément du sort de départ). L'élément d'un sort = `Sort.element`, sinon celui de son attaque (Surcharge : Foudre).
  Cet onglet recense tous les sorts : ce qu'ils font et leurs chiffres.
- Depuis l'étape 91 (01/12/2026), **on ne trouve plus de sort dans les trésors** : le sort est celui choisi
  chez le maître d'armes pour toute la partie (avant : un trésor pouvait le remplacer). Au pupitre du bac à
  sable, les sorts restent dans la liste pour les tester.
| Sort | Effet | Recharge |
|---|---|---|
| 🔥 **Boule de feu** | Projectile qui explose à l'impact : **60 dégâts** (30 avant l'étape 208 : dégâts de tous les sorts doublés, demande du 05/12/2026 ; 20 avant l'étape 89) et brûlure dans un rayon de 2,5 m | **12 s** (4 avant l'étape 89) |
| 💨 **Bourrasque** | Cône de vent de 5 m devant soi (70°) : **32 dégâts** (16 avant l'étape 208, 8 avant l'étape 203 : dégâts doublés deux fois, demandes du 05/12/2026) et très fort recul. **Dissipe les projectiles ennemis** présents dans le cône. **Étape 155** : se lance **à tout moment**, même pendant une roulade, une attaque ou une spéciale, **sans les couper** (pas quand on est étourdi) | 5 s |
| 💧 **Torrent** | Jet d'eau : **30 dégâts** (15 avant l'étape 208, 10 avant l'étape 198) et **Mouillé**. **2 utilisations** d'affilée (elles reviennent une par une) | **7 s** (4 s avant l'étape 228) |
| 🌩 **Surcharge** | Sort d'amélioration (foudre) : **+30 % de vitesse de déplacement et d'attaque pendant 5 s** (le personnage prend une teinte violette). Depuis l'étape 102, pendant la Surcharge, **chaque coup pose 1 charge de foudre en plus** (ou la foudre, si le coup n'en avait pas). Depuis l'étape 127 (demande du 02/12/2026), **tous les coups gagnent 10 % de la vitesse de déplacement en dégâts** : dégâts × (1 + 0,1 × vitesse par rapport à la normale) ; ex. +30 % de vitesse → +13 % de dégâts (niveau 3 : +14 % ; plus avec l'Agilité ou la Fureur). **Étape 209** (demande du 05/12/2026), à tous les niveaux : la **zone touchée par les coups de l'arme est 2 fois plus grande** (portée et largeur ×2, même angle ; projectiles et pièges de l'arme 2 fois plus gros) ; quand un coup frappe, la zone au sol **s'illumine** (couleur de la Surcharge, clignote) et **crépite de petits éclairs**, et la lame (ou sa traînée) s'allonge pendant l'attaque. Pas les sorts | 16 s (12 avant l'étape 56) |
| 🌟 **Fouet de l'Osa** (étape 219, demande du 06/12/2026) | **Sort neutre** (sans élément, sous-onglet « ⭐ Neutre » du maître d'armes) d'amélioration : à chaque lancer, **soigne de 10 % de la vie maximum**, puis pendant **7 s** : **+10 % de vitesse d'attaque**, **+10 % de vitesse de déplacement**, **+10 % de dégâts** (statut « Fouet de l'Osa » : `facteur_vitesse_attaque`, `facteur_vitesse`, `facteur_degats_infliges` ; soin par `Sort.part_soin_lanceur`). Choix du 06/12/2026 : 7 s, 30 s de recharge. Pas encore de niveaux 2 et 3. **Étape 234 (demande du 07/12/2026, choix « Bonus et soin »)** : le bonus ET le soin vont aussi à **tous les alliés présents** (Buddy, pas s'il est K.O.), chacun soigné de 10 % de **sa** vie maximum (`Sort.aux_allies`) | **30 s** |
- **Images** : chaque sort et chaque objet a un **emoji** (cartes, menus, bouton tactile du sort).
- **Niveaux des sorts** (étapes 58 à 62, demandés le 30/11/2026) : niveau 2 au niveau 10 du joueur, niveau 3 au
  niveau 20 (voir « Amélioration du sort » plus bas).

  | Sort | Niveau 2 | Niveau 3 |
  |---|---|---|
  | 🔥 Boule de feu | **2 boules en plus tournent** autour de la première (1,1 m) | En plus : **explosion plus grande** (3,5 m au lieu de 2,5), **zone de feu** au sol (3 s), et chaque boule **se divise en 3 éclats** (24 dégâts depuis l'étape 208, 12 avant ; petite explosion) qui s'éloignent de la cible (ils ne se divisent pas) |
  | 🌩 Surcharge | Vitesse d'attaque **+40 %** (au lieu de 30) ; chaque ennemi vaincu pendant l'effet le **prolonge de 1 s** ; **+15 % de dégâts** (demande du 07/12/2026) | Attaque **+50 %**, déplacement **+40 %** ; chaque ennemi vaincu le **prolonge de 2 s** ; **+30 % de dégâts** (demande du 07/12/2026) |
  | 💨 Bourrasque | Vent sur **180°**, **200 %** des dégâts (64 depuis l'étape 208) ; puis le vent **souffle encore 2 fois** (1 par seconde, devant le joueur, 100 % = 32 dégâts, dissipe aussi les projectiles) | Vent sur **160°**, **300 %** (96) ; puis **3 souffles** (1 par seconde, 200 % = 64) |
  | 💧 Torrent | **2 cumuls** de Mouillé par jet ; **1 orbe d'eau derrière** le joueur au lancer, et **2 à côté de l'ennemi touché** | **4 cumuls** ; 1 orbe derrière, **3 autour** de l'ennemi touché ; **3 s après chaque lancer, toutes les orbes d'eau explosent**, chacune en **3 gouttes** (12 dégâts depuis l'étape 225) vers les ennemis les plus proches |

### Objets
- Passifs, gardés jusqu'à la fin de la partie (tout repart à zéro au hub). Un objet ne se possède qu'une fois.
- On les trouve dans les **trésors** et chez le **Shopper** (prix en or ci-dessous, **doublés** à l'étape 39).
**Familles d'objets** (étape 122, demandées le 02/12/2026) : chaque objet appartient à une famille, affichée
sur sa carte (« OBJET · FEU »), dans l'inventaire (un titre par famille) et chez le voyageur D.D :
- 🔥 **Feu** : Bottes de braise, Braise contagieuse, Braises tenaces, Chandelle infernale, Cœur de volcan,
  Écaille de dragon, Lame ardente ;
- 💧 **Eau** : Amulette des marées, Anneau des marées, Fiole d'averse, Source vive, Larme d'ondine ;
- 💨 **Vent** : Œil du cyclone, Roulade tempête, Plume du vent, Aimant brutal, Siphon, Voile du zéphyr ;
- ⚡ **Foudre** : Arc électrique, Conducteur, Boucle d'Enel, Mjölnir, Transformateur ;
- **Neutre** : Baguette vorace, Baume du guérisseur, Coupe du vainqueur, Éclat de rage, Gantelets de force,
  Lentille du mage, Marteau sonnant, Parchemin d'écho, Sablier ensorcelé, Sangsue, Coup de grâce, Talisman étoilé,
  Sablier complice, Os du compagnon.

| Objet | Catégorie | Effet | Prix |
|---|---|---|---|
| 🏆 Coupe du vainqueur | Effet déclenché | Chaque ennemi vaincu rend 4 PV | 80 |
| 🗡 Lame ardente (refaite à l'étape 218, demande du 06/12/2026) | Effet déclenché | **Tous les 6 coups de l'arme qui touchent** (combo, chargée, spéciale ; un coup qui touche 3 ennemis compte 3 fois), le joueur reçoit le **Bouclier de feu pendant 3 s** (le même que Doux foyer : dégâts directs reçus ET infligés -30 %). Choix du 06/12/2026 : 6 coups, 3 s, même bouclier. Avant l'étape 218 : le 3e coup du combo enflammait | 100 |
| 🦠 Braise contagieuse | Effet déclenché | Un ennemi qui meurt passe ses brûlures à l'ennemi le plus proche (8 m) | 80 |
| 🩸 Sangsue | Effet déclenché | Chaque malus posé sur un ennemi (brûlure, charge de foudre, étourdissement) rend **1 PV**, et (étape 54) **chaque dégât qu'un malus inflige ensuite** (chaque seconde de brûlure) rend aussi **1 PV** | 90 ; **étape 255 (demande du 11/12/2026)** : plus de soin quand un malus agit (`aussi_quand_il_agit` décoché), ni quand une **zone au sol** pose un malus (`ZoneElement.pose_en_cours`) : seulement les malus posés par les coups |
| ⚡ Arc électrique | Effet déclenché | Toucher un ennemi chargé de foudre : les **2 ennemis les plus proches** de lui subissent **5 dégâts** (étape 169 ; avant : le plus proche, 1 dégât par charge ; sans étourdir, sans réaction en chaîne) | 90 |
| 📿 Boucle d'Enel (étape 170, demande du 03/12/2026) | Effet déclenché | Chaque ennemi que le joueur **étourdit** lui donne **+10 % de vitesse d'attaque** pendant **5 s** (statut « Boucle d'Enel », **3 cumuls** au plus = +30 % ; chaque étourdissement relance les 5 s) | 80 |
| ☠ Coup de grâce (étape 175, demande du 03/12/2026) | Neutre | Les coups du joueur font **2 fois plus de dégâts** aux ennemis **étourdis** (statut Étourdi ; pas Sonné, ni les dégâts dans le temps) | 90 |
| 🌟 Talisman étoilé (étape 269, demande du 11/12/2026) | Neutre | Les coups du joueur (arme, sorts, projectiles) font **+1 % de dégâts par niveau neutre** ⭐ (nombre de cartes neutres prises : niveau 20 = +20 %) | 80 |
| ⌛ Sablier complice (étape 271, demande du 11/12/2026) | Neutre | Les **bonus** des sorts **neutres** du joueur (Fouet de l'Osa : sur lui et sur Buddy) et des **sorts de Buddy** durent **50 % plus longtemps** (7 s → 10,5 s). Les coéquipiers en coop gardent la durée normale | 80 |
| 🦴 Os du compagnon (étape 275, demande du 11/12/2026) | Neutre | Les **invocations** du joueur (Buddy) ont **+20 %** de PV max, de dégâts (coups, sorts et pouvoirs), de vitesse de déplacement et de vitesse d'attaque | 80 |
| 🌩 Mjölnir (étape 170, demande du 03/12/2026) | Effet déclenché | Chaque ennemi que le joueur **étourdit** reçoit **un éclair** (une fois par étourdissement) : **30 dégâts + 1 charge de foudre** (coup du joueur, partie -1 ; `donnees/attaques/eclair.tres`) | 90 |
| ⏳ Braises tenaces | Élémentaire | Brûlure +2 s | 70 |
| ⌛ Sablier ensorcelé | Élémentaire | Les malus posés sur les ennemis (brûlure, charges de foudre, mouillé) **durent deux fois plus longtemps** ; **pas les étourdissements** depuis l'étape 174 | 100 |
| 🔋 Conducteur | Élémentaire | 2 charges de foudre par coup au lieu d'1 | 90 |
| ⚙ Transformateur (étape 180, demande du 03/12/2026) | Foudre | Le joueur gagne **10 % de sa vitesse de déplacement actuelle en vitesse d'attaque** : +10 % à vitesse normale, +13 % s'il va 30 % plus vite (Agilité, Surcharge, Vent arrière...). Calculé à chaque instant (`Joueur.facteur_vitesse_attaque`) ; accélère les coups et la charge de l'attaque chargée | 90 |
| 🧿 Amulette des marées | Élémentaire | 2 cumuls de **Mouillé** par coup d'eau au lieu d'1 (les ennemis éclatent deux fois plus vite) | 90 |
| 🧪 Fiole d'averse | Effet déclenché | Quand une **attaque ou un sort** touche un ennemi **déjà mouillé** (avant le coup), **1 goutte d'eau** jaillit de lui vers l'ennemi le plus proche (12 dégâts depuis l'étape 225, 6 avant ; sur lui-même s'il est seul). Les gouttes ne déclenchent rien (pas de réaction en chaîne) | 90 |
| 🔮 Lentille du mage | Projectiles | Les **projectiles des sorts et des éléments** (boule de feu, torrent, gouttes d'eau du Mouillé...) font **+50 % de dégâts**. Pas ceux de l'arme (shurikens, kunai, pièges de l'arme de jet) | 90 |
| 🐉 Écaille de dragon | Zone | Dans une **zone de feu** (Bottes de braise, Boule de feu niv. 3, Tempête de fuego 2), le joueur regagne **1 PV toutes les 0,5 s** (une seule fois même dans plusieurs zones) | 90 |
| 🌋 Cœur de volcan | Zone | Dans une **zone de feu**, les **coups de feu** du joueur font **+20 % de dégâts** (pas la brûlure dans le temps) | 90 |
| 🔨 Marteau sonnant (étape 96) | Neutre | Les **étourdissements** que le joueur pose sur les ennemis durent **2 fois plus longtemps** (foudre : 3 s au lieu de 1,5 depuis l'étape 225 ; le Sablier ne les allonge plus depuis l'étape 174) | 90 |
| 🕯 Chandelle infernale (étape 96) | Feu | La **brûlure** que pose le joueur peut monter jusqu'à **15 cumuls** au lieu de 10 (**+5**, depuis l'étape 164 ; avant : 20 cumuls) | 90 |
| 💥 Éclat de rage (étape 104) | Effet déclenché | Chaque fois que le joueur **étourdit** un ennemi, il gagne **1 cumul de Fureur** (+15 % de vitesse de déplacement et d'attaque par cumul, 10 au plus, -1 cumul toutes les 3 s ; **3 au plus pour le héros** depuis l'étape 249, demande du 10/12/2026 : `Statut.cumuls_max_joueur`) | 90 |
| 🧲 Aimant brutal (étape 104) | Effet déclenché | Chaque ennemi **déplacé** par le joueur (repoussé ou attiré par le vent : combo, Bourrasque ; poussé par la Roulade tempête ; ou un coup de recul 14 ou plus) subit **20 dégâts** | 90 |
| 💍 Anneau des marées (étape 113) | Effet déclenché | Quand le **dernier coup du combo** touche un ennemi, **3 gouttes d'eau** jaillissent de lui (pour chaque ennemi touché) et filent vers les ennemis les plus proches | 90 |
| 💙 Source vive (étape 85) | Effet déclenché | À **chaque soin reçu** (orbe, Sangsue, Coupe, Vigueur...), une **goutte d'eau** jaillit du joueur et file vers l'ennemi le plus proche (12 dégâts depuis l'étape 225 ; 15 m au plus ; une goutte toutes les 0,3 s au plus) | 90 |
| 💧 Larme d'ondine (étape 199, demande du 05/12/2026) | Eau | **+50 PV maximum** (et 50 PV soignés tout de suite) | 90 |
| 🩹 Baume du guérisseur (étape 118) | Soin | **Chaque soin reçu rend 1 PV de plus** (orbes d'eau, fontaine, Coupe, Sangsue, Vigueur...) ; le « +PV » affiché en tient compte | 70 |
| 🪄 Baguette vorace | Sort | Chaque ennemi que le joueur **achève** retire de l'attente de son sort **10 % de la recharge totale** (ex. Boule de feu, 12 s : 1,2 s de moins ; étape 218, demande du 06/12/2026 ; 30 % de l'étape 90 à l'étape 217 ; avant : 1 utilisation rendue) | 90 |
| 📜 Parchemin d'écho | Sort | Les **sorts offensifs** ont **une utilisation de plus** (Torrent : 3 ; boule de feu, bourrasque : 2). Sans effet sur un sort d'amélioration (Surcharge) ; proposé seulement si le sort actuel est offensif | 90 |
| 🌑 Siphon (étape 165, demande du 03/12/2026) | Combo | Le **3e coup du combo** donne l'**Aspiration** (2 s) à l'ennemi touché | 70 |
| 🌀 Œil du cyclone | Élémentaire | (Vent : recul +50 % jusqu'à l'étape 164, retiré à la demande du 03/12/2026.) **Étape 155** : un ennemi que le joueur déplace et qui heurte aussitôt un mur ou un autre ennemi est **Sonné 0,5 s** (immobilisé ; à part de l'Étourdi : ni bloqué par sa résistance de 10 s, ni ne la déclenche) | 60 |
| 👢 Bottes de braise | Roulade | La roulade laisse une traînée de feu | 100 |
| 🌪 Roulade tempête | Roulade | La roulade va **1,5 fois plus loin** (6 m, en 0,42 s au lieu de 0,35 ; étape 203, demande du 05/12/2026 ; avant : 2 fois, 8 m en 0,49 s depuis l'étape 95) et repousse les ennemis traversés | 80 |
| 🧤 Gantelets de force | Roulade | Chaque roulade donne **1 cumul de Force** (10 au plus, perdus 5 s après le dernier gagné, affichés « Force 3/10 » au-dessus du joueur). **Chaque attaque de l'arme** (combo, chargée ou spéciale ; **pas les sorts**, étape 45) en dépense **un seul** (étape 64 ; avant : tous) : **+30 % de dégâts** sur tous ses coups (projectiles compris) | 90 |
| 🪶 Plume du vent | Roulade | **1 roulade de plus d'affilée** (2 roulades, puis elles reviennent une par une) | 90 |
| 💨 Voile du zéphyr (étape 205, demande du 05/12/2026) | Roulade (Vent) | L'**invulnérabilité de la roulade dure 50 % plus longtemps** : 80 % de la roulade normalement, 120 % avec l'objet (toute la roulade, puis encore 0,07 s après, pendant laquelle le héros reste blanchi). Disponible dès le départ jusqu'à l'étape 207 ; depuis, à débloquer chez la Collectionneuse (35 Essence) | 90 |

### Progression entre les parties : l'Essence et la Collectionneuse (étape 15)
- **L'Essence** est la monnaie **permanente**. Elle est lâchée par les ennemis vaincus **pendant une
  partie** : 1 par ennemi, 2 par élémentaire, 15 pour le mini-boss. Ce sont des gouttes bleues
  lumineuses, ramassées automatiquement comme l'or. Pas d'Essence dans la salle d'essai.
- **On garde toute l'Essence gagnée**, mort ou victoire, et une **victoire donne une prime de 25**.
- L'or reste la monnaie **de la partie** (Shopper) et repart à zéro.
- On la dépense chez **la Collectionneuse**, un nouveau personnage du hub, pour **débloquer** :
  | Contenu | Prix (Essence) |
  |---|---|
  | Arme de jet | 60 |
  | Sort Bourrasque | 30 |
  | Coupe du vainqueur | 15 |
  | Œil du cyclone, Roulade tempête | 20 |
  | Braises tenaces, Conducteur | 25 |
  | Bottes de braise, Lame ardente | 30 |
  | Braise contagieuse | 25 |
  | Arc électrique | 30 |
  | Plume du vent | 25 |
  | Sangsue | 30 |
  | Sort Torrent | 35 |
  | Sablier ensorcelé | 35 |
  | Amulette des marées | 30 |
  | Parchemin d'écho | 40 |
  | Lentille du mage | 35 |
  | Fiole d'averse | 35 |
  | Gantelets de force | 35 |
  | Baguette vorace | 40 |
  | Écaille de dragon, Cœur de volcan, Source vive, Marteau sonnant, Chandelle infernale, Éclat de rage, Aimant brutal, Anneau des marées, Baume du guérisseur | 35 |
  | Sort Surcharge | 40 |
  | Sort Fouet de l'Osa (étape 219 ; exploit : lancer 60 sorts) | 40 |
  | Siphon, Boucle d'Enel, Mjölnir, Coup de grâce, Transformateur | 35 |
  | Larme d'ondine, Voile du zéphyr (étape 207, demande du 05/12/2026) | 35 |
  | Talisman étoilé (étape 269), Sablier complice (étape 271), Os du compagnon (étape 275) : dès le départ | 35 |
- **Règle (demande du 05/12/2026)** : **chaque nouvelle arme, chaque nouveau sort et chaque nouvel objet
  est ajouté à la Collectionneuse** (`donnees/collection/catalogue.tres`), pour que ses onglets soient
  toujours complets. Seuls l'épée et la Boule de feu (le départ) n'y sont pas.
- **Au départ** : l'épée et le sort Boule de feu seulement, **aucun objet**. Les bonus d'éléments
  (cartes de niveau) restent tous disponibles.
- Ce qui n'est pas débloqué n'apparaît ni dans les coffres ni chez le Shopper, et ne peut pas être
  choisi chez le maître d'armes (affiché « verrouillé »).
- Un **coffre sans aucun trésor à proposer** donne **10 Essence** à la place. Le **Shopper ne vient pas**
  s'il n'a rien à vendre.
- L'Essence possédée s'affiche en haut de l'écran, à côté de l'or ; « Essence gagnée » apparaît
  dans le tableau de fin de partie.
- Liste et prix : `donnees/collection/catalogue.tres` (ce qui n'y est pas est gratuit).
- **Rangement du menu** (étape 206, demande du 05/12/2026 : plus lisible) : 3 **onglets** (Armes, Sorts,
  Objets), puis pour les sorts et les objets des **sous-onglets par élément** (🔥 Feu, 💧 Eau, 💨 Vent,
  ⚡ Foudre, Neutre ; seulement ceux qui ont quelque chose). Chaque onglet affiche « débloqués / en tout »
  (« Objets 12/32 », ✨ devant s'il cache un exploit tout juste réussi). Dans un sous-onglet, les cartes
  sont groupées sous des titres : **À débloquer**, **Exploits à réussir**, **Déjà débloqués** (cartes
  plus petites). À l'ouverture, le menu s'ouvre sur l'onglet et l'élément où l'on peut **acheter quelque
  chose tout de suite** (sinon où il reste quelque chose à débloquer). Choix faits sans demander : pas
  de sous-onglet « Tout », pas de sous-onglets pour les armes (une seule à débloquer).
- **Onglet « 💎 À acheter »** (étape 207, demande du 05/12/2026) : le **premier onglet** réunit tout ce
  qu'on peut acheter maintenant (exploit réussi, pas encore débloqué), armes, sorts et objets mélangés,
  **sans sous-onglets** : groupés par sorte (Armes, Sorts, Objets), du moins cher au plus cher. Son
  texte dit combien il y en a (« 💎 À acheter (5) ») ; caché s'il n'y a rien. Ce qu'on vient d'acheter
  y reste jusqu'à la fermeture du menu, en bas, sous « Tout juste débloqués » (pour voir sa carte faire
  la fête). Il s'ouvre en premier dès qu'il y a quelque chose à acheter. Sur un téléphone, le nombre de
  chaque onglet passe sous son titre, pour que les 4 onglets tiennent sur la largeur.
- **Les exploits** (étape 144, demande du 02/12/2026) : la plupart des choses de la Collectionneuse
  demandent d'abord un **exploit**. Choix du 02/12/2026 : les exploits se **cumulent d'une partie à
  l'autre** ; une fois réussi, la chose **s'achète toujours en Essence** ; avant, elle s'affiche en
  **mystère « 🗝 ??? »** (nom caché) avec l'exploit et la progression (« 37 / 100 »). Un exploit réussi
  affiche « 🏆 Exploit réussi ! » en haut à droite, la chose révélée est marquée ✨, et un « ! » flotte
  au-dessus de la Collectionneuse jusqu'à la prochaine visite. Rien ne compte hors d'une partie (hub,
  salle d'essai). Ce qui était déjà acheté reste acquis.
  | Chose | Exploit |
  |---|---|
  | Coupe du vainqueur, Œil du cyclone, Roulade tempête, Braises tenaces, Conducteur, Siphon, Boucle d'Enel, Mjölnir, Coup de grâce, Transformateur (35 Essence) | aucun (dès le départ) |
  | Arme de jet (Kunai explosif) | vaincre un boss ou un mini-boss |
  | Sort Bourrasque | repousser ou attirer 50 ennemis |
  | Sort Surcharge | poser 100 charges de foudre |
  | Sort Torrent | mouiller des ennemis 100 fois |
  | Lame ardente | enflammer des ennemis 100 fois |
  | Bottes de braise | faire 150 roulades |
  | Braise contagieuse | vaincre 30 ennemis en train de brûler |
  | Chandelle infernale | infliger 1000 dégâts de brûlure |
  | Écaille de dragon / Cœur de volcan | rester 60 s / 180 s dans une zone de feu |
  | Source vive | se soigner de 100 PV avec les orbes d'eau |
  | Fiole d'averse | mouiller des ennemis 250 fois |
  | Amulette des marées | faire éclater 30 ennemis mouillés |
  | Anneau des marées | ramasser 50 orbes d'eau |
  | Arc électrique | poser 250 charges de foudre |
  | Marteau sonnant | étourdir 50 ennemis avec la foudre |
  | Éclat de rage | garder des ennemis étourdis 120 s au total |
  | Plume du vent / Gantelets de force | faire 300 / 600 roulades |
  | Aimant brutal | repousser ou attirer 200 ennemis |
  | Sangsue | poser 300 malus |
  | Sablier ensorcelé | vaincre 300 ennemis |
  | Baume du guérisseur | être soigné de 300 PV (sans les fontaines) |
  | Parchemin d'écho / Baguette vorace | lancer 100 / 250 sorts |
  | Lentille du mage | infliger 1500 dégâts avec les sorts |
  Un fichier par exploit (`donnees/exploits/`) : texte, compteur, objectif, réglables dans l'Inspecteur.

### Le hub : le Voyageur D.D et Zango le Dozo (étape 115, 02/12/2026)
- **Le voyageur D.D** (capsule brune, sac à dos) liste tous les objets des trésors : on peut en **retirer
  jusqu'à 5** de ses parties (3 avant l'étape 198). Un objet retiré n'est plus proposé **nulle part** (coffres, Shopper, trésor de
  Midas). On peut changer sa sélection quand on veut ; elle est **sauvegardée** (section « voyageur »).
  **Étape 153** : comme chez la Collectionneuse, un objet dont l'**exploit n'est pas réussi** s'affiche
  « 🗝 ??? » (ni nom ni famille) et ne peut pas être retiré ; un objet dont l'exploit est réussi mais pas
  encore acheté montre son nom avec « (à débloquer chez la Collectionneuse) ». Ordre : objets débloqués,
  puis à acheter, puis les « ??? ».
  **Étape 272 (11/12/2026)** : même présentation que le **trésor de Midas** : cartes rangées par **élément**,
  pastilles en haut pour n'en voir qu'un, mystères à part (« 🗝 Mystères », à la fin). Toucher une carte retire
  l'objet (cadre lumineux, « ✖ RETIRÉ »), la toucher encore le remet ; compte « Retirés : n / 5 » sous le titre ;
  bouton « Terminé » (ou Échap). Plus de boîte de dialogue.
- **Zango le Dozo** (capsule verte, un livre) tient le **bestiaire** : tous les ennemis, avec leurs **PV**
  et l'**expérience** qu'ils rapportent, classés par **monde** (ennemis des salles, mini-boss, boss, et les
  créatures qu'ils invoquent), plus une page **« Partout »** (M le Maudit). Les PV affichés tiennent compte du
  multiplicateur du monde (pas des +5 % par salle). La liste est lue dans les mondes : un nouvel ennemi y
  apparaît tout seul (il faut seulement lui donner un « Nom Bestiaire »).
- **Sapologie** (étape 235, demande du 07/12/2026) : Zango a maintenant **deux onglets** (deux boutons sur sa
  première page) : **📜 Bestiaire** et **✨ Sapologie**. Dans la Sapologie, on change de **tenue**, **gratuitement**
  et quand on veut ; le choix est **sauvegardé** (réglages, `Options.tenue`) et gardé en partie. Choix du
  07/12/2026 : **« 5 chevaliers »** (le même chevalier, mêmes animations et même épée, repeint, avec une armure
  qui change : casque ou tête nue, cape ou non, forme du bouclier, ornement sur la tête) et **« thèmes libres »**
  (pas liés aux éléments). La tenue de départ reste.

  | Tenue | Couleurs | Armure |
  |---|---|---|
  | 🛡 Chevalier d'acier (départ) | acier, cape rouge | casque, cape, bouclier rond |
  | ✨ Paladin d'ivoire | ivoire et or, cape et blason bleu roi | casque + **auréole d'or**, cape, bouclier à blason |
  | 🪓 Chef de clan | fer sombre, fourrure et cuir bruns, cape vert mousse | casque + **cornes**, cape, bouclier rond |
  | 🪶 Nomade des sables | sable, terre cuite, turquoise, laiton | casque + **longue plume turquoise**, **sans cape**, bouclier carré |
  | ⚔ Légionnaire de bronze | bronze, tabard crème, cape cramoisie | casque + **crête rouge**, cape, grand bouclier carré |
  | 🌙 Prince de la nuit | acier bleu nuit, cape violette, argent | **tête nue** (cheveux sombres) + **couronne d'argent**, cape, bouclier à pointes |
  | 🌑 Ninja de l'ombre (étape 242) | bleu nuit, cuir sombre, écharpe rouge | **capuche** + **masque sur la bouche**, **longue écharpe rouge qui flotte** derrière lui (1,5 × la cape des autres), sans cape ni bouclier, dague (épée) ou kunai (jet) ; étape 249 : il **court penché en avant, les bras tendus vers l'arrière** (`CourseBrasEnArriere`) |

  Le Ninja (demande du 08/12/2026) n'est pas un chevalier : c'est le **voleur à capuche** du même kit (même
  squelette, mêmes animations), repeint, avec un masque construit pour suivre la forme du visage et une écharpe
  à deux pans animée en code (elle traîne derrière quand il court).
  Le noir à cape rouge reste au Frère de sang. Les tenues ne changent **rien au jeu** (seulement l'allure).
  **Buddy grenouille (étape 265, demande du 11/12/2026, choix « Une par niveau »)** : avec la tenue Ninja, Buddy
  devient une grenouille, une par niveau de Buddy : **verte** toute simple (niveau 1), **orange avec un shuriken
  dans le dos** (niveau 2, niveau neutre 14), **rouge avec une écharpe bleue et 2 katanas croisés dans le dos**
  (niveau 3, niveau neutre 28, géante). Elle remplace aussi le modèle de son évolution ; ses pouvoirs restent.
  Les grenouilles sont construites par un script (formes arrondies posées sur le squelette du chevalier : elles
  ont toutes ses animations). Fichiers : `Tenue.modeles_buddy`, `TenueBuddy`.
  Fichiers : `Tenue` (`donnees/tenues/*.tres`), catalogue `donnees/tenues/catalogue.tres` (ordre de la page).

### Or, Shopper et trésors
- **Liste du trésor de Midas** (étape 263, demande du 11/12/2026) : des cartes (comme chez la Collectionneuse),
  rangées par élément sous un titre de sa couleur ; pastilles « Tous », « 🔥 Feu »... pour n'en voir qu'un ;
  2 cartes par ligne sur grand écran. Toucher une carte la choisit (cadre lumineux), « Prendre » (ou la toucher
  une 2e fois) la prend : pas de choix par erreur en faisant défiler la liste du doigt. « Plus tard » / Échap.
- **Couleur d'un objet = couleur de son élément** (étape 262, demande du 11/12/2026) : Feu orange, Eau bleu, Vent
  vert d'eau, Foudre violet ; sans élément (neutre) : le doré pâle de l'élément neutre (`Bonus.COULEUR_NEUTRE`).
- L'écran de choix (niveau, trésor, boutique) n'accepte un choix qu'**après 0,7 s** (les cartes
  apparaissent en fondu) : on ne prend pas une carte par erreur en tapant vite pour attaquer.
- Chaque carte de choix (niveau, trésor, boutique) indique sa **catégorie** en haut : SORT, OBJET
  ou ÉLÉMENT.
- Chaque ennemi vaincu lâche de l'**or** (5 ; élémentaires 8 ; mini-boss 40), qui vole vers le joueur
  et est ramassé automatiquement. L'or appartient à la partie (remis à zéro au hub).
- Le **Shopper** (PNJ marchand) apparaît **au hasard** (30 % de chance ; **jamais dans la toute première
  salle** de la partie, étape 47) quand une salle est terminée,
  dans **toutes les salles sauf celle du mini-boss**. Il propose 3 objets ; on peut en acheter plusieurs.
- Le **Shopper du marché noir** (étape 196, demande du 05/12/2026) : un marchand encapuchonné (le voleur
  KayKit repeint en violet sombre, boucle dorée, lueur violette au sol). Il apparaît **10 fois plus
  rarement** que le Shopper (**3 %** de chance, mêmes salles, jamais dans la première salle), à côté du
  Shopper si celui-ci est là. Il vend des **améliorations de niveau** à **300 or l'une**, **autant qu'on
  veut** : chacune se choisit **comme une montée de niveau** (2 éléments ou « Général », puis 1 bonus parmi
  3, relance et « prendre de l'or » possibles), **sans gagner de niveau** et sans l'amélioration du sort
  (comme les cadeaux du Frère de sang). S'il ne reste plus aucun bonus à proposer, il ne vend rien (et ne
  vient pas). Pour le tester : bac à sable, pupitre → « Poser : Marche Noir ».
- **Salle au trésor** : un type de salle derrière les portes, avec des ennemis (2 vagues). Une fois
  vaincus, un **coffre** apparaît : on choisit **1 trésor parmi 3** (des objets ; plus de sorts depuis l'étape 91).
  Ou bien on prend de l'or à la place : bouton « Prendre de l'or à la place », **10 or × le niveau
  du joueur** (comme pour les niveaux).

### Salle d'essai (bac à sable)
- Reliée au hub par un portail (« Salle d'essai »), elle sert à tester sans contrainte.
- Trois mannequins, et un **pupitre** (E ou B) qui permet de : faire apparaître n'importe quel ennemi
  (ou vider la salle), obtenir n'importe quel bonus d'élément, sort ou objet, se soigner, devenir
  invincible, gagner un niveau, gagner 100 pièces d'or, tout réinitialiser.
- Rien n'y compte pour la progression (ni utilisations d'arme, ni statistiques).

### Défense : la roulade
- Bouton « esquive » (Espace, Maj ou A) : roulade de 4 m en 0,35 s dans la direction des commandes
  (droit devant si on ne touche à rien).
- Invulnérable pendant les 80 % premiers de la roulade ; 0,8 s d'attente avant la suivante.
- **Depuis l'étape 225 (demande du 07/12/2026)**, elle part **à tout moment**, même en pleine frappe : elle
  coupe net l'attaque en cours (avant : seulement pendant la récupération). Une **spéciale coupée avant de
  frapper** (pendant sa préparation) est **rendue** (la Potion n'est pas perdue pour 1 min 30).

### Pousser les ennemis (étape 230, demande du 07/12/2026)
- Le joueur qui marche (ou roule) contre un ennemi le **pousse doucement** : à la moitié de sa vitesse, au plus
  3 m/s. **Tous les ennemis**, boss, mini-boss et M le Maudit compris : encerclé, on n'est jamais bloqué.
- Pendant qu'il est poussé, l'ennemi qui le poursuit **n'avance plus vers le joueur** (sinon il avancerait plus
  vite qu'il n'est poussé) ; le reste de son mouvement est gardé. En pleine attaque (ruée, bond...), son élan
  n'est pas annulé : la poussée s'y ajoute seulement.
- Ce n'est pas un coup : ni dégât, ni interruption, ni objet « quand un ennemi est déplacé ».

### Vie, mort et hub
- Barre de points de vie en haut à gauche de l'écran.
- À la mort : le personnage s'effondre, le message **« Tu es mort »** s'affiche avec un bouton
  **Retour au hub**.
- Le **hub** est le lieu de départ : on s'y entraîne (mannequin) et un portail lance une partie.
- **Étape 202 (05/12/2026) : la clairière en ruines.** Le hub devient une **grande clairière ronde**
  (26 m de diamètre où l'on marche, au lieu d'une salle carrée de 14 m) : de l'herbe, des arbres d'automne
  (dorés, roux, quelques arbres morts) et des rochers tout autour, des feuilles qui tombent, une lumière
  d'après-midi dorée. Au centre, une **place pavée** et une **grande statue en or du héros** (le chevalier,
  épée levée, sur un socle de pierre à bandeau doré, plaque « Au héros qui revient toujours », étincelles
  dorées) ; elle devient **transparente** quand le héros passe derrière. Un **cercle de colonnes en ruines**
  (hauts piliers au nord, tronçons et murets bas au sud, côté caméra). Des **chemins de pierres** partent
  de la place vers chaque personnage. Chacun a **son décor** : le maître d'armes un pilier chargé d'armes
  et un mur aux armes dorées ; la Collectionneuse des étagères de fioles et des tas de pièces ; le Voyageur
  ses malles et une lanterne ; Zango un autel aux bougies, un crâne sur un poteau, des os ; le mannequin un
  enclos ; le portail des parties une **grande arche** entre deux lanternes ; la salle d'essai un banc.
  Placement : portail des parties au nord, Collectionneuse et maître d'armes de part et d'autre, Voyageur à
  l'ouest, mannequin à l'est, Zango et la salle d'essai au sud ; on arrive par le sud.
  Rien de haut au sud (entre la caméra et le héros) : seulement des rochers, des murets et de petits arbres.
- Une salle vidée de ses ennemis allume un portail de retour au hub (en attendant l'enchaînement
  de plusieurs salles, au jalon 2).

### Expérience et niveaux
- **+5 PV maximum à chaque niveau** (étape 242, demande du 08/12/2026) : le maximum monte de 5 et le héros
  récupère ces 5 PV (`Experience.vie_par_niveau`).
- Chaque ennemi vaincu rapporte **10 points d'expérience** à celui qui l'a terminé (dégâts de brûlure compris).
- Niveau 2 à 20 points, puis 40, 60… de plus à chaque niveau (environ 6 niveaux par partie au début du projet).
- **Courbe longue (étape 232, demande du 07/12/2026)** : pareille jusqu'au niveau 13 (20 × niveau), puis chaque
  niveau coûte **10 % de plus, cumulés** (× 1,1 au niveau 14, × 1,21 au 15... : `Experience.croissance_par_niveau`
  à partir de `niveau_debut_croissance`). But : **environ le niveau 30 à la fin du monde 5** (choix de la personne ;
  2 mondes restent à créer). Coûts : niveau 13 → 14 : 260 ; 14 → 15 : 308 ; 19 → 20 : 779 ; 29 → 30 : 2665
  (ancienne courbe : 580). XP totale pour le niveau 30 : environ **20 400** (8 700 avant).
  Estimation (moyenne des types de salle pondérée par leur poids, ennemis en plus compris, boss, sans les
  événements, M le Maudit ni les salles spéciales ; mondes 4 et 5 supposés à 11 salles, XP × 2,5 et × 3) :
  | Fin du monde | XP gagnée (cumul) | Niveau avant | Niveau après |
  |---|---|---|---|
  | 1. Ruines | ~780 | 9,4 | 9,4 |
  | 2. Glacier | ~3 500 | 19,3 | 18,2 |
  | 3. Crypte | ~8 000 | 28,8 | 23,5 |
  | 4. Volcan (étape 237) | ~13 800 | 37,7 | 27,2 |
  | 5. (à créer) | ~20 900 | 46,2 | 30,2 |
  À revoir quand les mondes 4 et 5 existeront (voir PEAUFINAGE). Le lot « Niveaux » de la Loterie suit la
  nouvelle courbe (`Experience.necessaire_au_niveau()`).
- À chaque niveau, le jeu se met en pause. Depuis l'étape 48, le choix se fait **en deux étapes** :
  1. **2 éléments tirés au hasard** (3 avant l'étape 53 ; parmi ceux qui ont encore des bonus à prendre), chacun sur une carte
     (emoji, nom, nombre d'améliorations possibles ; ce qu'il fait n'y est plus écrit depuis l'étape 111 :
     c'est dans le Lexique du menu Pause ; en bas, **son niveau** depuis l'étape 225, comme la carte neutre) :
     le joueur en choisit **1** ;
  2. **3 bonus de cet élément** tirés au hasard (ses bonus de combo / attaque chargée / spéciale, et ses
     cartes « Amélioration ») : il en choisit **1**. S'il en reste moins de 3, on complète avec les bonus
     sans élément (ex. Allonge).
  Quand plus aucun élément n'a de bonus, on revient à 3 bonus au hasard (ceux qui restent).
- **Élément neutre** (étape 219, demande du 06/12/2026) : la carte « ⭐ Général » s'appelle désormais
  **« ⭐ Neutre »** (catégorie « ÉLÉMENT », comme les autres). Le **niveau neutre** = le nombre de cartes
  prises derrière elle (chaque prise d'un bonus cumulable compte ; `Bonus.niveau_neutre()`), affiché sur la
  carte, dans le menu Pause et le tableau de fin. Une carte peut le demander (`Bonus.niveau_neutre_requis`,
  ex. Buddy : niveau 7). Les objets sans famille (« Neutre » chez la Collectionneuse) ne le comptent pas.
- **🛡 Buddy** (étape 220, demande du 06/12/2026) : carte « Buddy ! » de l'élément neutre (une seule prise),
  **demande le niveau neutre 7**. **Proposée d'office** (demande du 07/12/2026) : la PREMIÈRE fois qu'elle peut
  sortir (niveau neutre 7 atteint), la carte Buddy est forcément parmi les 3 cartes neutres proposées ; si le
  joueur ne la prend pas, elle revient ensuite au hasard comme les autres (`Bonus.propose_d_office`).
  Un **petit chevalier blanc et or** (le modèle du héros, en petit, repeint ;
  choix « Mini-chevalier ») se bat à côté du joueur, le suit d'une salle à l'autre et le rejoint s'il est
  à plus de 18 m. Il fonce sur l'ennemi le plus proche de lui **parmi ceux à moins de 10 m du joueur**.
  Il **attire les ennemis** (choix du 06/12/2026) : un ennemi vise Buddy s'il est **plus près de lui que du
  joueur (d'au moins 1 m)** ; ses coups et les tirs ennemis le touchent (avec le bonus de dégâts des salles).
  **Il évolue** avec le niveau neutre (paliers 7, 14, 28 ; le 3e était 21 avant l'étape 264) ; son combo « Bête de combat » (choix du 06/12/2026)
  ne contient que les coups débloqués :

  | Niveau de Buddy | Niveau neutre | Vie | Dégâts | Taille | Coups du combo |
  |---|---|---|---|---|---|
  | 1 | 7 (la carte) | 96 | ×1 | ×1 | **Bond griffu** : bondit sur l'ennemi (de 4,5 m) et le lacère de 3 griffures de lumière, 12 dégâts |
  | 2 | 14 | 144 | ×1,25 | ×1,15 | + **Toupie** : tourne sur lui-même, 2 frappes de 8 dégâts tout autour (2 m) |
  | 3 | 28 | 192 | ×1,5 | ×1,3 | + **Écrasement** : saute haut et retombe, onde de choc de 22 dégâts (2,6 m), gros recul, **étourdit 1 s** |

  Quand il évolue : annonce « Buddy évolue ! », éclat doré, vie rendue. Pause de 0,7 s entre deux combos.
  **Niveau 3** (étape 249, demande du 10/12/2026) : Buddy devient **géant, 1,5 fois la taille du héros** (barre de
  vie, nom et collision suivent), avec une **aura** selon son évolution (`AuraBuddy`) : flammes orange (Puissance),
  bulles vertes de vie (Vigueur), vent bleu clair qui tourne (Agilité), éclats violets d'arcanes (Concentration),
  éclats dorés sans évolution. Le 3e coup (Écrasement) venait déjà avec ce niveau.
  Seul l'Écrasement interrompt les ennemis. Ses victoires rapportent **expérience, or et Essence au joueur**
  (comme si le joueur les avait vaincus) ; ses coups ne déclenchent PAS les objets ni les éléments du joueur.
  **Vaincu**, il disparaît et **revient 30 s plus tard** à côté du joueur, avec toute sa vie.
  Choix faits sans demander : vie, dégâts et tailles ci-dessus ; barre de vie et « Buddy niv. N » au-dessus
  de sa tête ; il ne reçoit pas de recul ; il ne prend pas les dégâts des ondes de choc et zones des boss
  (seulement leurs coups et projectiles).

  **Part des caractéristiques du joueur** (étape 231, demande du 07/12/2026, choix « % des bonus du joueur ») :
  Buddy gagne **10 %** des caractéristiques du héros, **25 % une fois évolué** : 10 % de ses **PV max** ajoutés à sa
  vie (héros à 200 PV -> +20 PV ; un gain de PV max du héros est aussi rendu à Buddy), et 10 % de ses **bonus** de
  dégâts (héros à +40 % -> Buddy +4 %), de vitesse, de vitesse d'attaque (Cadence) et de protection (Peau dure).
  Seuls les bonus durables comptent (bonus neutres, objets), pas les statuts du moment.
  Réglages : `AmeliorationBuddy.part_du_joueur` (0,1) et `part_du_joueur_evolue` (0,25).
  **Étape 264 (demande du 11/12/2026, choix « +10 % par niveau »)** : pour les **PV seulement**, la part des PV max
  du héros gagne **+10 % à chaque niveau** de Buddy : niveau 1 = 10 %, niveau 2 = 20 % (35 % s'il a évolué),
  niveau 3 = 30 % (45 % évolué). Les autres caractéristiques gardent 10 % / 25 %.
  **Étape 274 (demande du 11/12/2026, choix « 90 % »)** : à son **dernier niveau** (niveau 3, niveau neutre 28),
  Buddy gagne **90 %** des PV max du héros (`AmeliorationBuddy.part_vie_dernier_niveau`).
  **Étape 266 (demande du 11/12/2026)** : ses PV de base + 20 % (96 / 144 / 192 au lieu de 80 / 120 / 160).
  **Étape 267** : au changement de salle, Buddy est caché et ne réapparaît (à côté du héros) qu'une fois
  la salle prête, quand l'écran se rallume ; on ne le voit plus arriver avant le héros.
  **Le 3e niveau** (2e évolution : géant, aura, Écrasement) arrive au **niveau neutre 28** (au lieu de 21).
- **💚 Soins partagés** (étape 264, demande du 11/12/2026) : carte neutre (une prise, il faut avoir Buddy) : à
  chaque soin du héros, Buddy est soigné de **25 %** de ce soin (pas s'il est K.O.). Chiffre « +N PV » sur Buddy.
- **⚔ Complicité** (étape 270, demande du 11/12/2026) : carte neutre (une prise, il faut avoir Buddy, proposée à partir
  du **niveau neutre 25**) : Buddy gagne **+0,5 % d'attaque par niveau neutre** du héros (niveau 30 : +15 % ; niveau
  40 : +20 %). Ses coups, ses sorts et ses pouvoirs suivent (`Buddy.facteur_degats()` ; le tournoiement et les épées de
  Damoclès de Buddy depuis l'étape 277).
- **🪓 Buddy Puissance 2** (étape 277, demande du 11/12/2026, choix « au dernier niveau ») : carte neutre (une prise ;
  il faut l'évolution **Buddy Puissance** et le **niveau neutre 28**, son dernier niveau) :
  - les dégâts de Buddy **× 2** (+100 %) : ses coups, son tournoiement, ses épées de Damoclès ;
  - **Ruée**, toutes les **20 s**, quand un ennemi est à moins de 5 m : « Ruée ! », il fonce **tout droit sur 5 m**
    en 0,3 s vers lui (s'arrête avant un mur) et **traverse** tous les ennemis du couloir (1,6 m de large) :
    **400 dégâts** (fixes) à chacun, petit recul ; traînée lumineuse orange. Les coups comptent pour ses épées de
    Damoclès.
- **Évolutions de Buddy** (étape 224, demande du 07/12/2026) : quand le joueur atteint le **niveau neutre 14**
  avec Buddy, un écran de choix « Buddy peut évoluer ! » s'ouvre (une seule fois, sans « or à la place » ni
  relance). Les cartes proposées : celle de la **carte neutre la plus prise** parmi Puissance, Vigueur,
  Agilité, Concentration ; **en cas d'égalité, toutes les égales** ; **si aucune n'a été prise, les 4**
  (choix faits sans demander). Chaque évolution donne au moins **le 2e coup du combo** (la Toupie), un
  **nouveau modèle** et un pouvoir ; la vie est rendue.

  | Évolution | Modèle | Pouvoir |
  |---|---|---|
  | 🪓 Buddy Puissance | petit barbare rouge sang et or, hache à deux mains | **Tournoiement** : 3 s, **50 dégâts toutes les 0,5 s** autour de lui (2,3 m), **toutes les 8 s** (choix du 07/12/2026) quand un ennemi est à moins de 3 m ; **tous les 5 coups qui touchent : épée de Damoclès** (100 dégâts 3 s plus tard) |
  | 💚 Buddy Vigueur | petit paladin blanc, cape émeraude, bouclier | **Soin** : quand le joueur passe **sous 50 % de vie** (choix du 07/12/2026), +**30 %** de sa vie max ; **30 s** de recharge |
  | 🪶 Buddy Agilité | petit voleur vert feuille aux deux dagues | **Fouet de l'Osa** (niveau 1, recharge 30 s) en combat : le statut (7 s, +10 % vitesse, vitesse d'attaque, dégâts) sur **Buddy ET le joueur**, Buddy se soigne de 10 % (et, depuis l'étape 234, le joueur aussi, de 10 % de sa vie maximum) ; **+2 Fureur tous les 5 coups qui touchent** |
  | 🔮 Buddy Concentration | petit mage bleu roi au bâton | **Torrent** et **Boule de feu** (niveau 1) vers son ennemi (à moins de 12 m), **5 s de recharge** chacun ; **+2 Fureur tous les 5 coups qui touchent** |

  « Ferveur » = la **Fureur** existante (choix du 07/12/2026) : +15 % de vitesse et de vitesse d'attaque
  **par cumul**, 10 au plus, 1 cumul perdu toutes les 3 s sans en gagner. Buddy porte maintenant des statuts
  (composant `Statuts`). Les dégâts du tournoiement sont fixes (50) ; ceux des sorts suivent ceux de Buddy.
  **Taille d'évolué (étape 247, demande du 08/12/2026)** : en évoluant, le nouveau modèle apparaît à la taille de
  l'ancien puis **grandit d'un coup** (0,6 s, petit rebond) jusqu'à être **un peu plus petit que le héros**
  (fiches `buddy_*.tres` : 0,7 à 0,74, le héros est à 0,82 ; il ne grandit plus avec son niveau ensuite). Sa barre
  de vie, son nom et ses statuts montent au-dessus de sa tête, et sa forme de collision grandit.
- **Prudence de Buddy** (étape 247, demande du 08/12/2026, « plus intelligent : vie basse, se battre avec plus de
  précaution, mais continuer à se battre » ; règles choisies sans demander) : sous **35 % de sa vie**, « Prudence ! »
  s'affiche et il devient prudent jusqu'à repasser **au-dessus de 55 %** (soin, retour après un K.O.) :
  - un ennemi tout près **prépare ou porte une attaque** qui peut l'atteindre (portée du coup ou de l'explosion
    + 1,5 m, 7 m au plus) : il **s'écarte** de 3 m (il recule) ; contre un **tireur qui le vise** (jusqu'à 12 m),
    il fait un **pas de côté**, du côté du joueur. Il revient frapper quand l'ennemi a fini (sa récupération) ;
  - après son combo, il **recule** à 2,8 m au lieu de rester collé, et sa **pause est × 1,8** (1,26 s) ;
  - pour choisir sa cible, il préfère un ennemi **déjà blessé** (à achever) et évite celui qui attaque.
  Code : `PrudenceBuddy` (`acteurs/allies/prudence_buddy.gd`).
- **Joie de Buddy** (étape 247, demande du 08/12/2026) : à la **fin de chaque salle**, dès qu'il a fini son coup,
  il se tourne vers le héros, fait **deux petits bonds** bras levés (animation « Cheer » des modèles KayKit),
  « Youpi ! » et un éclat doré (1,5 s ; il ne bouge pas pendant ce temps). Code : `FeteBuddy`
  (`acteurs/allies/fete_buddy.gd`), lancé par la carte (`AmeliorationBuddy.quand_salle_terminee`).
- **Bonus simples** (étape 72, choix du 01/12/2026) : à la 1re étape, à côté des 2 éléments, une 3e carte
  **« ⭐ Général »** (« ⭐ Neutre » depuis l'étape 219 ; toujours là) mène à 3 bonus généraux tirés parmi 4. Ils sont **cumulables sans
  limite** (on peut reprendre le même autant de fois qu'on veut ; l'inventaire affiche « ×3 ») :
  | Bonus | Effet (par prise) |
  |---|---|
  | ❤ Vigueur | **+15 PV max**, et soigne de 15 PV |
  | 🗡 Puissance | **+8 % de dégâts** aux coups de l'**arme** (corps à corps et arme de jet ; depuis l'étape 111, plus les sorts ni les effets des éléments) |
  | 👢 Agilité | **+6 % de vitesse** de déplacement |
  | ⏳ Concentration | recharge de la spéciale et du sort **8 % plus courte** (chaque prise réduit ce qui reste : 0,92 × 0,92…) |
  | 🌿 Souplesse (étape 119) | roulade **20 % plus rapide** (même distance en moins de temps) — **une seule fois** depuis l'étape 150 (avant : cumulable). Depuis l'étape 192 (demande du 04/12/2026), le héros esquive d'une **vraie roulade** : un tour complet vers l'avant, ramassé en boule (sans Souplesse : un pas d'esquive) |
  | 🌟 Maîtrise élémentaire (étape 103) | **+15 % de dégâts aux sorts** et aux **effets indirects des éléments** (brûlure et autres dégâts dans le temps, gouttes, orbes, éclats) — **3 fois au plus** depuis l'étape 218 (demande du 06/12/2026 ; avant : sans limite) |
  | 🛡 Peau dure (étape 145, après 3 Vigueur) | **8 % de dégâts subis en moins** (chaque prise réduit ce qui reste : 0,92 × 0,92…) |
  | 🔪 Cadence (étape 145 ; après **3 Agilité** depuis l'étape 218, 5 de l'étape 150 à 217) | coups du **combo 20 % plus rapides** — **une seule fois** (avant l'étape 150 : 10 % cumulables, après 2 Puissance) |
  | 🧨 Charge rapide (étape 145, après 1 Concentration) | **attaque chargée prête 25 % plus vite** — **une seule fois** |
  | ~~💰 Avarice~~ (étape 145, dès le départ ; **supprimée à l'étape 169**, demande du 03/12/2026) | ~~+25 % d'or ramassé — une seule fois~~ |
  | 💚 Second souffle (étape 146, après 5 Vigueur) | la **1re fois par salle** que la vie passe **sous 30 %**, **+25 PV** — une fois |
  | 🏹 Élan (étape 146, après **5 Agilité** depuis l'étape 218 ; avant : 3) | **après chaque roulade, +15 % de vitesse pendant 2 s** — une fois |
  | 🦇 Soif de sang (étape 179, après 5 Puissance ; demande du 03/12/2026) | **tous les 3 coups de l'arme qui touchent** (combo, chargée, spéciale ; un coup qui achève compte aussi), **+1 % de la vie max + 10 % des dégâts du coup** qui déclenche le soin. Sorts et effets des éléments ne comptent pas — une fois |
  | 🌱 Combativité (étape 199, après 2 Vigueur ; demande du 05/12/2026) | **+30 PV maximum** (et 30 PV soignés tout de suite) ; **à la fin de chaque salle** (tous les ennemis vaincus, boss compris ; aussi les salles sans combat), **+20 PV** — une fois |
  | 👁 Focus (étape 199, après 2 Concentration ; demande du 05/12/2026) | le sort gagne **une utilisation de plus** d'affilée (comme le Parchemin d'écho, et ils s'ajoutent) ; proposé seulement si le sort est **offensif** (pas la Surcharge) — une fois |
  | 🍀 Récupération (étape 146, après 5 Concentration) | chaque ennemi achevé **raccourcit de 1 s** l'attente de la **spéciale** — une fois |
  | ⚔ Épée de Damoclès (étape 147, après **7 Puissance** depuis l'étape 218 ; avant : 10) | au **3e coup de l'arme sur un même ennemi**, une épée apparaît au-dessus de lui ; **3 s plus tard elle tombe : 100 dégâts** (fixes). Puis le compte repart (une épée à la fois par ennemi). Sorts et effets des éléments ne comptent pas — une fois. Modèle (étape 153) : pointe, rainure sombre, garde dorée à boules, gemme rouge, poignée de cuir, pommeau |
  | ⚔ Épée de Damoclès 2 (étape 276, demande du 11/12/2026 ; après l'**Épée de Damoclès** + **niveau neutre 20**) | les épées de Damoclès font **+1 % de dégâts par niveau neutre** ⭐ (niveau 30 : 130 au lieu de 100). Aussi les épées de **Buddy** (évolution Puissance) — une fois |
  Dégâts et vitesse s'additionnent (+8 %, +16 %, +24 %…). Ils ne complètent pas les cartes d'un élément :
  ils ont leur propre carte. Une longue partie propose donc toujours quelque chose.
- **Amélioration du sort** (étape 58) : aux **niveaux 10 et 20**, à la place du choix d'élément, une seule
  carte « SORT — NIVEAU 2 » (puis 3) qui décrit ce que le niveau apporte (ou « Prendre de l'or à la place »).
  Chaque niveau d'un sort est un fichier à part (`Sort.niveau`, `niveau_suivant`, `description_amelioration`).
  Si l'on change de sort (trésor), le nouveau arrive **au même niveau** (choix du 30/11/2026). Au pupitre du
  bac à sable : bouton « Améliorer le sort ».
- **Relancer** (étape 57) : un petit bouton sous les cartes tire de nouvelles cartes (éléments, améliorations,
  ou trésors d'un coffre ; pas la boutique), en évitant celles qu'on vient de voir. **3 relances par partie**
  (le compteur est affiché sur le bouton ; il repart à 3 à chaque partie).
- Ou bien il **vend** l'amélioration (aux deux étapes) : bouton « Prendre de l'or à la place », qui rapporte
  **10 or × le niveau atteint** (niveau 2 : 20 or ; niveau 5 : 50 or). Les bonus non pris peuvent
  revenir aux niveaux suivants.
- Les bonus sont des **éléments sur une partie du set d'attaques** (combo, attaque chargée ou attaque
  spéciale), et des **améliorations** (carte « AMÉLIORATION ») proposées seulement si le joueur a déjà
  l'élément demandé sur son arme (étape 24) :
  | Amélioration | Demande | Effet |
  |---|---|---|
  | 🌊 Ressac | l'eau | Chaque ennemi touché par l'**attaque chargée** laisse une **orbe d'eau** |
  | 🌊 Ressac 2 (étape 152, après Ressac) | l'eau | Chaque **orbe d'eau ramassée** soigne de **1 PV de plus** |
  | ✨ Pas de l'éclair | la foudre | La roulade revient **30 % plus vite** ; chaque roulade lance un éclair (« Charge éclair ») sur l'ennemi le plus proche (10 m) : **1 charge de foudre** et, depuis l'étape 176, **15 dégâts** (coup du joueur, partie -1) |
  | ✨ Pas de l'éclair 2 (étape 176, après Pas de l'éclair) | la foudre | L'éclair de la roulade touche **1 ennemi de plus** (les 2 plus proches), fait **15 dégâts de plus** (30), **compte comme un projectile** (Lentille du mage...) et va **2 fois plus loin** (20 m). Carte `AmeliorationRouladeRenfort` |
  | 💎 Marée haute (étape 114) | l'eau | Les **gouttes** et les **orbes d'eau** font **+20 % de dégâts** ; depuis l'étape 192 (demande du 04/12/2026), les **sorts d'eau** aussi (le Torrent et ses éclats) |
  | ☀ Fournaise (étape 114) | le feu | **Tous les dégâts de feu** font **+20 %** (étape 164 ; avant : seulement la brûlure) : les coups qui portent le feu (cartes de feu et des Vents ardents, Boule de feu...), la brûlure, la Combustion et la Tempête de fuego |
  | 💜 Haute tension (étape 114) | la foudre | Les **éclairs** (Arc électrique) font **+20 % de dégâts** |
  | 💣 Combustion (étape 148, après Combo de feu) | le feu | Un ennemi qui **atteint le maximum de brûlures explose** : **20 dégâts** à lui et aux ennemis à 3,5 m, et ses voisins prennent **3 brûlures** (ils peuvent exploser à leur tour) — **incompatible avec Doux foyer** (étape 156) |
  | 🌞 Doux foyer (étape 156, après Tourbillon de feu) | le feu | « Tourbillon protecteur » : tant que le joueur se tient dans un **sol enflammé** (toute zone de feu : Bottes de braise, Boule de feu niv. 3, Tempête de fuego 2 ; le Tourbillon de feu n'en laisse plus depuis l'étape 161), il a le statut **Bouclier de feu** : les **dégâts directs** (les coups, pas la brûlure) qu'il **reçoit ET inflige** sont **réduits de 30 %**. Le bouclier dure encore 1 s après la sortie de la zone. **Incompatible avec Combustion** (dans les deux sens : il faut choisir une voie) |
  | 🪤 Doux foyer 2 (étape 156, après Doux foyer) | le feu | Chaque ennemi qui **touche le joueur** (même de loin, avec un projectile) **prend feu** : **1 brûlure par coup**. Et le joueur gagne **1 Épine** par coup reçu : chaque Épine **renvoie 5 %** des dégâts directs reçus à l'attaquant ; **10 au plus** (50 %) ; elles durent **5 s depuis la dernière gagnée**, puis **disparaissent toutes ensemble** |
  | ⚗ Eau lourde (étape 148, après Spéciale d'eau) | l'eau | Les ennemis **mouillés** te font **15 % de dégâts en moins** |
  | ⛓ Réaction en chaîne (étape 148, après Combo de foudre) | la foudre | Quand la foudre **étourdit** un ennemi, **2 charges** sautent sur l'ennemi le plus proche (8 m), qui peut être étourdi à son tour |
  | 🕸 Champ électrique (étape 148, après Tourbillon de foudre) | la foudre | Tes coups font **+3 % de dégâts par charge de foudre** sur l'ennemi |
  | 🪨 Collision (étape 149, après Tourbillon de vent) | le vent | Un ennemi **déplacé** (repoussé, attiré) qui **heurte un mur ou un autre ennemi** dans les 0,8 s suivantes, encore lancé, subit **10 dégâts** (une fois par déplacement) |
  | 💨 Vent arrière (étape 149, après Combo de vent ; **+ vent niveau 2** depuis l'étape 228) | le vent | Chaque ennemi **déplacé** te donne **+15 % de vitesse pendant 3 s** (2 s avant l'étape 228 ; 3 cumuls au plus : +45 %). **Étape 155** : pendant ce bonus, la **roulade** est aussi **5 % plus rapide par cumul** (+15 % au plus ; même distance, en moins de temps) . **Étape 255 (demande du 11/12/2026)** : **1 Vent arrière tous les 5 ennemis déplacés** (`deplacements_par_statut_joueur` = 5), au lieu de chaque ennemi |
  | 🪓 Coupe-vent (étape 149, après Estoc de vent) | le vent | Un ennemi **déplacé** est **Fragilisé** 2 s : il subit **20 % de dégâts en plus** (de toutes les sources du joueur) |
  | 🌀 Tourbillon de vent 2 (étape 160, après Tourbillon de vent) | le vent | Chaque ennemi **touché par l'attaque chargée de vent** est **Sonné 0,5 s** (immobile, sans résistance ensuite, comme avec l'Œil du cyclone) ; pas les boss, mini-boss ni golems de glace (qui résistent aux interruptions). **Étape 165** : il reçoit aussi l'**Aspiration** pendant 2 s (boss compris) |
  | ~~💨 Tourbillon de vent 3~~ (étape 160) | le vent | **Retiré à l'étape 228** (demande du 07/12/2026). Il donnait 1 Vent arrière par ennemi touché par l'attaque chargée de vent |
  | 💨 Combo de vent 3 (étape 228, après Combo de vent 2 **+ vent niveau 2**) | le vent | **Tous les 6 coups du combo de vent qui touchent**, le joueur gagne **1 Vent arrière** (un coup qui touche 3 ennemis compte 3 fois) |
  | 🎯 Allonge | rien | L'**attaque chargée** porte **50 % plus loin** (zone plus grande au corps à corps, projectiles qui vont plus loin), et depuis le 07/12/2026 les **coups du combo** portent **30 % plus loin** (pas la spéciale). Depuis l'étape 100, elle est **derrière la carte « Général »** (une seule fois) |
  Un bonus déjà pris n'est plus proposé, sauf **Marée haute, Fournaise et Haute tension** : depuis l'étape 128
  (demande du 02/12/2026), chacune peut être prise **3 fois** (+20 % par prise, qui s'additionnent : +20 %,
  +40 %, +60 %), puis elle n'est plus proposée.
- **Prérequis des améliorations** (étape 143, demande du 02/12/2026) : certaines améliorations ne sont
  **pas proposées dès le début de la partie**. Elles apparaissent quand le joueur a pris d'autres bonus
  pendant cette partie. Sur leur carte, une ligne « ✨ Débloqué par : … » le rappelle.
  | Amélioration | Proposée après |
  |---|---|
  | 🌿 Souplesse | 👢 Agilité × 3 |
  | 🛡 Peau dure | ❤ Vigueur × 3 |
  | 🔪 Cadence | 👢 Agilité × 3 (étape 218) |
  | 🧨 Charge rapide | ⏳ Concentration × 1 |
  | 💚 Second souffle | ❤ Vigueur × 5 |
  | 🏹 Élan | 👢 Agilité × 5 (étape 218) |
  | 🍀 Récupération | ⏳ Concentration × 5 |
  | 🌱 Combativité | ❤ Vigueur × 2 |
  | 👁 Focus | ⏳ Concentration × 2 |
  | ⚔ Épée de Damoclès | 🗡 Puissance × 7 (étape 218) |
  | ⚔ Épée de Damoclès 2 | ⚔ Épée de Damoclès + niveau neutre ⭐ 20 (étape 276) |
  | 🦇 Soif de sang | 🗡 Puissance × 5 |
  | 🎯 Allonge | 🗡 Puissance × 2 |
  | 🌟 Maîtrise élémentaire | ⏳ Concentration × 2 |
  | 🌊 Ressac | Vague chargée **+ 💧 Eau niveau 4** (étape 151) |
  | ✨ Pas de l'éclair | Estoc de foudre **+ ⚡ Foudre niveau 3** (étape 177 ; niveau 4 depuis l'étape 151) |
  | ✨ Pas de l'éclair 2 | Pas de l'éclair **+ ⚡ Foudre niveau 4** (étape 177) |
  | 💎 Marée haute | **💧 Eau niveau 3** (étape 173 ; niveau 5 depuis l'étape 151, avant : 2 bonus d'eau) |
  | ☀ Fournaise | **🔥 Feu niveau 5** (étape 151 ; avant : 2 bonus de feu) |
  | 💣 Combustion | Combo de feu 1 **+ 🔥 Feu niveau 4** (étape 151) |
  | ⚗ Eau lourde | **💧 Eau niveau 8** (étape 151 ; avant : Spéciale d'eau) |
  | ⛓ Réaction en chaîne | **⚡ Foudre niveau 8** (étape 151 ; avant : Combo de foudre) |
  | 🕸 Champ électrique | Tourbillon de foudre **+ ⚡ Foudre niveau 6** (étape 151) |
  | 🪨 Collision | Tourbillon de vent |
  | 💨 Vent arrière | Combo de vent **+ 💨 Vent niveau 2** (étape 228) |
  | 🪓 Coupe-vent | Estoc de vent |
  | 🌀 Tourbillon de vent 2 | Tourbillon de vent |
  | 💜 Haute tension | **⚡ Foudre niveau 5** (étape 151 ; avant : 2 bonus de foudre) |
  | Combo d'eau / de feu / de foudre 2 | le niveau 1 du même combo |
  | Combo d'eau / de feu / de foudre / de vent 3 | le niveau 2 du même combo **+ niveau 2 de cet élément** (étape 225 ; niveau 5 depuis l'étape 152 ; Combo de vent 3 depuis l'étape 228). Combo de vent 2 ne demande que Combo de vent |
  | 🌊 Ressac 2 | Ressac |
  | 🌞 Doux foyer | Tourbillon de feu **+ 🔥 Feu niveau 4** (étape 161) ; **pas si Combustion a été prise** (et Combustion n'est plus proposée après Doux foyer) |
  | 🪤 Doux foyer 2 | Doux foyer |
  Sont disponibles dès le départ : Vigueur, Puissance, Agilité, Concentration, et les 3 bonus de base de
  chaque élément (combo, attaque chargée, spéciale). Deux sortes de prérequis (réglages `Bonus`, groupe
  « Prérequis ») : un bonus précis pris N fois, ou un **niveau d'élément** (souple : valable pour toutes
  les armes futures).
- **Niveau d'élément** (étape 151, demande du 02/12/2026) : chaque carte d'un élément prise pendant la
  partie (bonus d'élément, chaque niveau du combo, amélioration, chaque prise de Marée haute...) augmente
  de 1 le **niveau** de cet élément. Il est affiché dans le **menu Pause** (onglet Améliorations,
  « Niveaux d'élément ») et débloque des améliorations (tableau ci-dessus). Le vent n'a pas encore de
  seuils (« ne touche pas encore à l'élément vent »). **Étape 155** : chaque **objet** possédé compte aussi
  **+1** dans le niveau de sa famille (ex. l'Écaille de dragon : +1 Feu ; pas les améliorations, déjà
  comptées comme cartes).
- **Combinaison élémentaire** (étape 158, demande du 03/12/2026) : quand le joueur atteint le **niveau 7
  dans deux éléments** (10 avant l'étape 192, 8 à l'étape 192, 7 depuis l'étape 193 : demande du 05/12/2026), il débloque leur **combinaison** : un **nouvel élément** aux **couleurs des deux**
  (cartes au cadre de la 1re couleur, texte et lueur de la 2e), proposé **en premier** à la montée de niveau
  suivante avec l'annonce « Combinaison élémentaire : ... ! », puis tiré au hasard comme les autres.
  Ses cartes posent **les deux éléments à la fois**. D'abord une seule (choix : commencer par
  Feu + Vent), puis **💧💨 Njord** (Eau + Vent, étape 168) **💧⚡ Aquafulgur** (Eau + Foudre, étape 171), **💨⚡ Supersub** (Vent + Foudre, étape 172) et **🔥⚡ Plasma** (Feu + Foudre, étape 223). Nommée **🔥💨 Vents ardents** à l'étape 159 (« Incendie » à l'étape 158) :
  | 🔥💨 Vents ardents (Feu niveau 7 + Vent niveau 7) | Effet |
  |---|---|
  | Combo ardent | **tous les coups** du combo portent le feu ET le vent (Brûlure ; les premiers attirent, le dernier repousse) ; le dernier pose **2 Brûlures** |
  | Tourbillon ardent | l'attaque chargée porte le feu ET le vent ; **2 Brûlures** |
  | Estoc ardent | la spéciale porte le feu ET le vent ; **2 Brûlures** |
  | 🌪 Tempête de fuego (étape 159) | donne la réaction **Tempête de fuego** (tornade de feu, voir « Réactions élémentaires ») ; **étape 255 (demande du 11/12/2026)** : **1re carte des Vents ardents, proposée seule** (Vents ardents a des « cartes seules », et ses Combo / Attaque chargée / Spéciale demandent Tempête de fuego) |
  | 🌋 Tempête de fuego 2 (après Tempête de fuego) | la tornade laisse une **traînée de feu** (zones de feu tous les 0,8 m) qui reste **toute la vie de la tornade et 2 s après** |
  | 💧💨 Njord (Eau niveau 7 + Vent niveau 7 ; étape 168, demande du 03/12/2026) | Effet |
  |---|---|
  | Combo de Njord | **tous les coups** du combo portent l'eau ET le vent (Mouillé ; les premiers attirent, le dernier repousse) ; le dernier pose **2 Mouillé** |
  | Tourbillon de Njord | l'attaque chargée porte l'eau ET le vent ; **2 Mouillé** |
  | Estoc de Njord | la spéciale porte l'eau ET le vent ; **2 Mouillé** |
  | 🌀 Typhon mystique | quand le joueur lance son sort (**n'importe lequel**) et qu'il y a **au moins une orbe d'eau** sur le terrain, **toutes** les orbes d'eau volent vers lui et **tourbillonnent** autour de lui (cercle de 2 m, 1 tour par seconde). Chaque orbe inflige **5 dégâts par tour** (20 avant l'étape 229) à chaque ennemi touché (au plus 1 coup par tour et par ennemi ; sans recul, sinon chaque coup donnerait un Vent arrière). Pendant le typhon, les orbes sont **indestructibles** : elles ne soignent pas, ne s'évaporent pas, n'explosent pas (Torrent 3). Durée : **3 s + 1 s par Vent arrière** porté au lancer, puis **+1 s à chaque nouveau Vent arrière** reçu. À la fin, les orbes restent où elles sont et reprennent leur vie normale (leur temps de vie était arrêté). Un sort relancé pendant le typhon y ajoute les nouvelles orbes |
  | 🌀 Typhon mystique 2 (étape 229, après Typhon mystique **+ Njord niveau 3**) | pendant le typhon, les orbes tournent **15 % plus vite par Vent arrière** porté par le joueur (+45 % avec 3) : plus de coups par seconde |
  | 🌀 Typhon mystique 3 (étape 229, après Typhon mystique 2 **+ Njord niveau 5**) | les orbes d'eau du joueur sont **50 % plus grosses** (toujours : dessin et zone qui touche) ; pendant le typhon, **10 dégâts par tour** au lieu de 5 |
  | 💧 Source de Njord (étape 229, après Typhon mystique) | chaque fois que la **spéciale part** (Estoc, Potion...), **3 orbes d'eau** apparaissent en cercle autour du joueur (1,6 m, sur le sol où l'on marche) |
  - **Étape 229** (demande du 07/12/2026) : Njord a des **« cartes seules »** (comme Aquafulgur) et **Typhon mystique est sa 1re carte, proposée seule** : Combo, Tourbillon et Estoc de Njord, Source de Njord et Typhon mystique 2 demandent Typhon mystique. Typhon 2 et 3 sont des `AmeliorationTyphon` aux réglages plus forts (la dernière carte prise règle le typhon, comme Kirin 2).
  | 💧⚡ Aquafulgur (Eau niveau 7 + Foudre niveau 7 ; étape 171, demande du 03/12/2026) | Effet |
  |---|---|
  | ~~Combo / Tourbillon / Estoc d'Aquafulgur~~ | **retirés à l'étape 204** (demande du 05/12/2026) : Aquafulgur n'a plus que Kirin et Kirin 2, **proposées seules** (pas de cartes sans élément pour compléter, `Element.cartes_seules`) : Kirin est donc le **premier et unique choix** la 1re fois qu'on choisit Aquafulgur |
  | 🐉 Kirin (refait à l'étape 216, demande du 06/12/2026) | les orbes d'eau du joueur **s'envolent** (après 0,3 s au sol) et forment au-dessus de lui un **énorme nuage noir** qui le suit (même d'une salle à l'autre) et **grossit avec chaque orbe** (**35 au plus** ; le nombre d'orbes est écrit au milieu du nuage). Dès **10 orbes** : **pluie** sur le terrain, **+5 PV toutes les 2 s** au joueur jusqu'à la fin du nuage. À **15 orbes, puis toutes les 5 orbes** (20, 25, 30, 35) : **foudroiement**, un gros éclair bleu qui tombe sur l'ennemi qui a **le plus d'ennemis autour de lui** (à égalité, le plus proche du joueur) : **100 dégâts** + 1 charge de foudre à **chaque ennemi dans 3,5 m** (coup du joueur : ses bonus comptent). **Après le 5e foudroiement** (à 35 orbes), le nuage **se dissipe**. Un nouveau nuage ne peut commencer à se former que **30 s après la fin** du précédent ; pendant ce temps (et quand le nuage est plein), les orbes restent **au sol, normales** (soin ou dégâts au contact). Choix du 06/12/2026 : éclairs à 15, 20, 25, 30, 35 (pas à 10) ; orbes normales pendant l'attente. Choix faits sans demander : un foudroiement sans ennemi à toucher **attend** le prochain ennemi ; 0,6 s au moins entre deux foudroiements ; une orbe en route ne soigne ni ne blesse, et le Typhon mystique ne la capture pas. Avant l'étape 216 : orbes noires à 3 vies qui lançaient un éclair de 30 dégâts au 3e contact. **Étape 236 (demande du 07/12/2026)** : dégâts et soins **divisés par 2** (avant : 200 dégâts, 5 PV par seconde) ; le nuage est **un peu transparent** (alpha 0,55, sans contour noir : on voit le terrain à travers) et **plus haut** (8 m au-dessus du joueur et 2,5 m vers le haut de l'écran sur un téléphone debout, 6 m sur un écran large ; 5,5 m avant) . **Étape 255 (demande du 11/12/2026), refait en DEUX TEMPS** : 1) **il se charge** : plus de pluie ; **toutes les 5 orbes**, un **éclair** classique (`eclair.tres`, 30 dégâts + 1 charge de foudre) sur l'ennemi le plus proche du joueur ; 2) **plein (35 orbes)**, **il pleut pendant 35 s** (le temps restant est écrit au milieu du nuage) : +5 PV toutes les 2 s et **un foudroiement toutes les 5 s** ; puis il se dissipe et le suivant attend 30 s. Un éclair ou un foudroiement sans ennemi à toucher attend le prochain ennemi |
  | 🐉 Kirin 2 (après Kirin ; refait à l'étape 216, demande du 06/12/2026) | le nuage peut contenir **50 orbes** (au lieu de 35 ; 45 à l'étape 216, 50 depuis l'étape 218), donc **8 foudroiements** (à 15, 20, ..., 50 orbes) avant de se dissiper ; foudroiements à **150 dégâts** (au lieu de 100) ; pluie à **10 PV toutes les 2 s** (au lieu de 5) (étape 236 : divisés par 2, avant 300 dégâts et 10 PV par seconde). (Avant l'étape 216 : chaque éclair du joueur passait par l'orbe d'eau la plus proche et la chargeait.) **Étape 255** : plein à 50 orbes, il pleut pendant **50 s** (au lieu de 35), foudroiements 150, pluie 10 PV. |
  | 💨⚡ Supersub (Vent niveau 7 + Foudre niveau 7 ; étape 172, demande du 03/12/2026) | Effet |
  |---|---|
  | Combo Supersub | **tous les coups** du combo portent le vent ET la foudre (charges ; les premiers attirent, le dernier repousse) ; le dernier pose **2 charges de foudre** |
  | Tourbillon Supersub | l'attaque chargée porte le vent ET la foudre ; **2 charges** |
  | Estoc Supersub | la spéciale porte le vent ET la foudre ; **2 charges** |
  | 🌙 Supersub | chaque ennemi **étourdi** par le joueur lui donne **1 cumul de Supersub** (statut sur le joueur, 10 au plus). À **10 cumuls** : **état Supersub** (anneau aux pieds du joueur). Pendant l'état, chaque ennemi touché par un coup de l'**arme** (combo, attaque chargée, spéciale ; pas les sorts ni les effets) reçoit une **lame**, en alternance : **lame d'éclair** (10 dégâts + 1 charge de foudre), puis **lame de vent** (10 dégâts, l'ennemi est **attiré** vers le joueur, 7 m/s). L'état **consomme 2 cumuls par seconde** (5 s) et s'arrête à 0 ; **pas de cumul gagné pendant l'état**. Choix du 03/12/2026 : coup 1 lame d'éclair, coup 2 lame de vent, etc. ; l'alternance se fait sur toutes les lames (pas par ennemi) |
  | 🔥⚡ Plasma (Feu niveau 7 + Foudre niveau 7 ; étape 223, demande du 07/12/2026, sur le modèle d'Aquafulgur : une carte, proposée seule) | Effet |
  |---|---|
  | 💥 Blaster | les coups de l'**arme** (combo, attaque chargée, spéciale) ne posent **plus de Brûlure** et ne laissent **plus de zone de feu** (les sorts gardent leur feu). Chaque ennemi **étourdi** par le joueur lui donne **1 charge de plasma** (**2** pour un boss, mini-boss et M le Maudit compris : étape 227) (statut sur le joueur, 5 au plus, **jamais perdues**). À **5 charges** : **état Plasma**, 7 s : **+25 %** de vitesse de déplacement et d'attaque, et le **3e coup du combo** lance un **rayon d'énergie** (jaune au bord rouge) tout droit, **28 m**, **1,6 m** de large : **66,5 dégâts + 5 Brûlures** à chaque ennemi touché (**même dégâts sur un boss** depuis l'étape 274, demande du 11/12/2026 ; avant : × 1,34 = 89 ; étape 249, demande du 10/12/2026 : dégâts ÷ 2 ; avant : 133, et 178 sur un boss ; étape 248, demande du 09/12/2026 : un tiers en moins, et un tiers de moins sur les boss ; avant : 200, et × 2 sur un boss = 400, étape 227), **traînée de feu** au sol pendant **10 s** (d'un seul morceau depuis l'étape 227, coupée dans les murs ; elle pose le feu 1 fois par seconde ; le rayon fige peu l'image : `facteur_ressenti` 0,3). L'état ne revient que **10 s après sa fin** |
  Choix faits sans demander (07/12/2026) : le rayon **traverse tout** (murs, ennemis) ; la traînée de feu =
  petites zones tous les 1,6 m, seulement sur le sol où l'on marche ; pas de charge gagnée PENDANT l'état,
  mais on en gagne pendant les 10 s d'attente ; si les 5 charges sont là à la fin de l'attente, l'état
  revient tout seul.
  Les améliorations d'un élément combiné (Tempête de fuego, Typhon mystique, Kirin, Supersub, Blaster) sont proposées dès que la
  combinaison est débloquée.
  Le « +1 Brûlure » du dernier coup est un ajout (sinon une carte n'apportait rien à un joueur qui a déjà
  le feu et le vent sur cette partie) : à confirmer. **Attention** : le vent n'a que **12 choses** en tout
  (cartes + objets) : il en faut 7 sur 12 pour le niveau 7 (voir `docs/PEAUFINAGE.md`).
  Le niveau demandé est un réglage de l'élément combiné (`niveau_requis_composants`).
- **Combo en 3 niveaux** (étape 151) pour l'**eau**, le **feu** et la **foudre** (pas encore le vent) :
  | Niveau | Effet |
  |---|---|
  | Combo d'eau 1 (feu 1, foudre 1) | le **dernier coup** du combo (le 3e à l'épée, le 4e à l'arme de jet) pose **1 cumul** (Mouillé, Brûlure, charge de foudre) |
  | Combo 2 (demande le 1) | le dernier coup pose **2 cumuls** |
  | Combo 3 (demande le 2) | **chaque coup** du combo pose 1 cumul (le dernier en pose toujours **2** : un niveau n'enlève rien) |
  Avant l'étape 151, une seule carte « Combo d'eau » mettait l'eau sur les 3 coups. Réglages
  `BonusElement.seulement_dernier_coup` et `cumuls_en_plus_dernier_coup` (→ `Attaque.cumuls_par_element`).
- **Tout repart à zéro à chaque partie** (niveau 1, aucun élément).

### Éléments
| Élément | Effet sur la cible touchée |
|---|---|
| **Feu** | **Brûlure** : chaque coup ajoute **1 cumul (10 au plus)** ; **1,5 dégât par seconde par cumul** (étape 140, divisé par 2 ; 3 entre les étapes 66 et 140, 5 avant : 3 cumuls = 4,5/s, 10 cumuls = 15/s), pendant 3 s (un nouveau coup relance les 3 s ; tous les cumuls partent ensemble à la fin). Le mini-boss aussi est limité à 10 cumuls. |
| **Eau** (étape 21) | **Mouillé** : 1 cumul par coup (**5 au plus**, s'efface après 4 s sans coup). À **5 cumuls**, ou quand un ennemi mouillé **meurt**, il lâche **une goutte par cumul** : elles flottent 0,5 s puis foncent sur les ennemis les plus proches (**12 dégâts** chacune depuis l'étape 225, 6 avant ; sur lui-même s'il est seul). **Tous les 5 coups d'eau**, une **orbe d'eau** apparaît entre l'ennemi touché et le joueur : le joueur qui la ramasse regagne **1 PV** (8 avant l'étape 40, 4 avant l'étape 83, 2 avant l'étape 152 ; **+1 avec Ressac 2**), l'ennemi qui la touche subit **36 dégâts** (12 avant l'étape 225). Elle n'est **active qu'1 s après son apparition** (elle grossit pendant ce temps) et s'évapore après **15 s** (10 avant l'étape 56). |
| **Vent** | **Gros recul** : chaque coup repousse l'ennemi bien plus loin (+10 de recul). Pas de statut. **Sur le combo** (étape 94) : les coups **avant le dernier attirent** l'ennemi vers le joueur (environ 1 m), le **dernier le repousse** (gros recul). **Étape 177** : avec la carte **Combo de vent**, le dernier coup **ne repousse plus** (`BonusElement.recul_dernier_coup` = 0) ; la nouvelle carte **Combo de vent 2** (après Combo de vent) le fait **repousser légèrement** (× 0,5). Les combos des combinaisons (Combo ardent, de Njord, Supersub) gardent leur gros recul, sauf si le joueur a aussi Combo de vent. |
| **Foudre** | **1 charge de foudre** par coup. À **5 charges**, la cible est **étourdie 1 s** (elle ne bouge plus et n'attaque plus) et les charges disparaissent. Les charges s'effacent après 4 s sans nouveau coup. **Résistance (étape 153)** : un ennemi étourdi ne peut plus l'être pendant **10 s après la fin** de son étourdissement (« Résiste » s'affiche ; les charges disparaissent quand même à 5). Vaut pour tout statut Étourdi (Coup de pommeau, Réaction en chaîne...), pas pour la courte interruption des gros coups, et pas pour le joueur. |
- Les éléments, les statuts et les bonus sont des fichiers de données (`donnees/elements/`,
  `donnees/statuts/`, `donnees/bonus/`).
- **Éclairs plus visibles (étape 153)** : les éclairs (Arc électrique, Réaction en chaîne, Pas de l'éclair,
  éclair du Tourbillon de foudre) sont des **zigzags** avec un cœur presque blanc visible à travers tout,
  un halo coloré, un éclat au point d'impact et un petit clignotement (0,45 s). La braise qui saute d'un
  ennemi à l'autre reste un trait simple.
- **Bonus de foudre renforcés (étape 141, demande du 02/12/2026)** :
  - **Estoc de foudre** (spéciale) : si la spéciale **achève un ennemi**, sa **recharge est rendue** (elle est
    prête aussitôt ; « Spéciale prête ! » s'affiche).
  - **Tourbillon de foudre** (attaque chargée) : quand elle part, un **éclair** tombe sur **tous les ennemis
    qui ont déjà au moins 1 charge de foudre**, à n'importe quelle distance, et leur ajoute **1 charge**
    (sans dégâts ; à 5 charges, l'ennemi est étourdi comme d'habitude).
- **Potions élémentaires (étape 215, demande du 05/12/2026)** : quand la spéciale choisie est la **Potion**,
  les cartes d'élément de la spéciale sont **remplacées** par des cartes « Potion » (les cartes de l'Estoc ne
  sont plus proposées, et inversement). La Potion rend toujours ses **50 PV**, puis :
  | Carte | Effet en plus quand on boit |
  |---|---|
  | 🔥 Potion de feu | une **zone de feu** sous le joueur pendant **10 s** (elle brûle les ennemis ; les objets de zone de feu marchent) |
  | 💧 Potion d'eau | **Régénération** : **2 PV par seconde** pendant **10 s** (20 PV en tout) |
  | ⚡ Potion de foudre | **Célérité** : **+20 % de vitesse de déplacement** pendant **5 s** |
  | 💨 Potion de vent | les ennemis à **4 m** autour du joueur sont **repoussés** (coup sans dégâts, qui porte le vent) |
  | Potion de Njord (eau + vent) | Régénération + poussée ; les ennemis repoussés sont **mouillés** (2 Mouillé) |
  | Potion Supersub (vent + foudre) | Célérité + poussée ; **2 charges de foudre** aux ennemis repoussés |
  | Potion ardente (feu + vent) | zone de feu + poussée ; **2 Brûlures** aux ennemis repoussés |
  - **Étape 228** (demande du 07/12/2026) : chaque carte Potion demande le **niveau 4 de son élément** (Potion de
    Njord : Njord niveau 4...). Avant, la carte de la spéciale n'est pas proposée du tout au joueur à la Potion.
  - Plusieurs cartes Potion se cumulent (ex. Potion d'eau + Potion de vent : Régénération + poussée qui mouille).
  - Elles comptent pour le **niveau d'élément** comme les cartes de l'Estoc. Une carte qui demande un Estoc
    (**Coupe-vent** : Estoc de vent ; **Pas de l'éclair** : Estoc de foudre) accepte aussi **sa Potion**
    (« Débloqué par : 💨 Estoc de vent ou sa Potion »).
  - Données : `BonusPotion` (`donnees/bonus/potion_*.tres`), statuts `regeneration.tres`, `celerite.tres`.
- **Réaction feu + foudre : aucune pour l'instant**, reportée au peaufinage (`docs/PEAUFINAGE.md`).
- **Réactions élémentaires (étape 157, demande du 03/12/2026)** : un coup d'un élément sur un ennemi qui porte
  beaucoup de cumuls d'un statut **consomme** ces cumuls et fait apparaître un effet. Toujours actives à
  l'étape 157 ; **depuis l'étape 159, il faut la CARTE** qui donne la réaction (`AmeliorationReaction`).
  - **🌪 Tempête de fuego** (vent sur feu ; « Tornade de fuego » à l'étape 157 ; carte des Vents ardents ; **étape 255** :
    **8 dégâts** par Brûlure consommée et par seconde au lieu de 10, et **l'ennemi qui l'a fait naître ne peut pas en refaire
    naître une pendant 10 s** : `ReactionElementaire.delai_par_ennemi`, ses Brûlures restent sur lui) : un coup de **vent** du joueur (attaque, sort, projectile) sur un
    ennemi qui a **10 Brûlures ou plus** retire toutes ses Brûlures ; une **tornade de feu** naît à cet
    endroit (même si ce coup l'achève). Elle dure **0,5 s par Brûlure consommée** et inflige, **chaque
    seconde** (dès son apparition), **10 dégâts par Brûlure consommée** (× Maîtrise élémentaire) aux ennemis
    à **2,4 m** (1,6 m avant l'étape 166 : la zone qui brûle est 50 % plus large que le dessin de la tornade).
    Depuis l'étape 166, sa **taille** (dessin et zone) est **proportionnelle aux Brûlures consommées** : normale
    pour 10, × 1,5 pour 15 (Chandelle infernale)... Ex. 10 Brûlures : 5 s, 100 dégâts par seconde. Elle ne bouge pas seule, mais les attaques du
    joueur qui **déplacent** les ennemis (Bourrasque et ses échos, coups de vent, gros reculs) la **poussent**
    de la même façon (les premiers coups du combo du vent l'**attirent**) ; elle reste sur le sol de la salle.
- **Tourbillon de vent (étape 160, demande du 03/12/2026)** : pendant qu'on **charge** l'attaque chargée
  (bouton maintenu plus de 0,15 s), les ennemis à **6 m** ou moins sont **attirés** vers le joueur
  (3,5 m/s, moins s'ils résistent au recul ; ils s'arrêtent à 1,3 m). Puis l'attaque les repousse.
  **Étape 173** : cette poussée est **divisée par 2** (recul de l'attaque + recul du vent, × 0,5 :
  `BonusElement.facteur_recul` → `Attaque.facteur_recul`).
- **Échos de la Bourrasque (étape 157)** : comme la Bourrasque se lance à tout moment, ses échos continuent
  pendant une roulade ou une attaque (ils n'attendent que si le joueur est étourdi).

**Aspiration** (statut, étape 165, demande du 03/12/2026) : pendant **2 s**, le monstre qui la porte devient un
tourbillon qui **attire tout ce qui est à 5 m autour de lui** : les **autres ennemis** (3 m/s depuis l'étape 174, 6 avant ; moins s'ils résistent
au recul ; ils s'arrêtent à 1,3 m), les **projectiles des ennemis** (déviés vers lui, puis **avalés** à 0,8 m) et
les **Tempêtes de fuego** (elles viennent sur lui). Il continue d'agir normalement. Anneaux vert pâle au sol qui
se resserrent (un peu plus transparents depuis l'étape 174, où l'aspiration est aussi **2 fois moins forte**, projectiles
compris ; encore plus discrets depuis l'étape 192 : environ 40 % de moins). Posée par **Tourbillon de vent 2** (attaque chargée de vent) et l'objet **🌑 Siphon** (3e coup du combo).

### Déroulement d'une partie
- Depuis le hub, le portail lance une partie, qui traverse **quatre mondes** (étapes 20, 36 et 237) :
  1. **Les Ruines** : **8 salles** (6 avant l'étape 212), puis le **mini-boss** ;
  2. le mini-boss vaincu, un **portail** mène au **Glacier** (sol gris-bleu, murs bleu sombre, piliers
     de glace pâle, ciel froid ; couleurs choisies pour bien voir la salle et les monstres) :
     on y arrive dans une **fontaine de soin**, puis **10 salles** (11 avant l'étape 274 ; fontaine comprise ; 6 avant l'étape 193, 7 avant l'étape 198, 9 avant l'étape 212, demandes du 05/12/2026) et le **boss du Glacier** ;
  3. le loup-garou vaincu, un portail mène à **la Crypte** (étape 36 : sol de pierre sombre, murs presque
     noirs, tombeaux de pierre pâle verdâtre, ciel violet et brume verte, lumière de lune verdâtre) :
     une fontaine, **9 salles** (11 avant l'étape 274, 6 avant l'étape 198, 9 avant l'étape 212) et le **Gardien de la Crypte**. Pas d'élément Ombre pour l'instant (choix du
     30/11/2026). Ennemis **de la Crypte** depuis l'étape 52 (corbeaux, spectres, nécromanciens) ;
     son boss est le **Vampire** (étape 55) ;
  4. le Vampire vaincu, un portail mène au **Volcan** (étape 237, demande du 07/12/2026 « crée le monde 4 avec
     la même méthode que les autres mondes » ; thème choisi sans demander, à changer si besoin : le feu, à
     l'opposé du Glacier) : basalte sombre, dalles **fissurées de lave** qui brillent, cristaux de magma (aussi
     autour du pied des piliers), flaques de lave **décoratives** (sans dégât), rochers, braseros, fumerolles,
     obsidienne ; ciel rouge sombre, brume rouge, **braises** qui montent. Une fontaine, **11 salles**, puis
     son **gardien**. **PV × 2,5** et **expérience × 2,5**. C'est maintenant le dernier monde : sa victoire
     termine la partie.
     Ennemis **du Volcan** (étape 238, choisis sans demander) : tous leurs coups portent le **feu** (Brûlure) ;
     - **Molosse de lave** (loup repeint basalte et lave) : rapide, bond + morsure ;
     - **Pyromancien** (mage repeint cendre et flammes) : tireur, **boules de lave** lentes qui **explosent**
       (rayon 1,8 m) sur le joueur ou sur un mur ;
     - **Squelette calciné** : à sa mort, un **disque orange** se remplit au sol (1,1 s), puis il **explose**
       (rayon 2,5 m) : joueur et alliés touchés (16 dégâts × la difficulté, sauf en roulade) ET **les autres
       ennemis** (50 % de ses PV max ; vaincus = comptés pour le joueur). Pas d'explosion s'il s'effondre
       (son mini-boss vaincu). Synergie voulue : l'achever au milieu des autres, réactions en chaîne ;
     - mini-boss **Titan de magma** (golem repeint : basalte, articulations de lave qui brillent) : Poing de
       magma (zone autour de lui), Ruée de lave ; énervé : **Séisme de magma** (onde de choc) et **Appel des
       cendres** (2 Squelettes calcinés, 3 au plus), dont l'explosion le blesse aussi.
     Boss **du Volcan : le Roi des cendres** (étape 239, attaques proposées puis validées le 07/12/2026, SANS le
     « Choc thermique » : refusé) : le barbare en géant (× 1,75) d'obsidienne et de lave, marteau de forge.
     **6 720 PV** (× 1,2 en partie ; 4 800 avant le 07/12/2026 : +40 %). Phase 1 (4 attaques) :
     - **Marteau de forge** (de près, bande de 2,2 m × 4,2 m devant lui, 26 dégâts) : une **fissure de lave**
       (6 m × 1,6 m) reste **6 s** et pose 1 Brûlure toutes les 0,5 s à qui est dessus (pas en roulade) ;
     - **Pluie de météores** (toutes les 13 s) : **5 cercles** (rayon 1,6 m), un sous le joueur, les autres
       autour ; météores **1,5 s** plus tard (20 dégâts) ; chacun laisse un **rocher de basalte** (vrai mur)
       **8 s**, sauf si quelqu'un est dessus. Les rochers arrêtent les projectiles (ceux du joueur aussi) ;
     - **Charge du titan** (de loin, 10 m, 28 dégâts) : s'il heurte un **mur ou un rocher** de face, il est
       **Sonné 2 s** (le statut Sonné prolongé) : la fenêtre pour frapper. Idée : se placer devant un rocher ;
     - **Souffle ardent** (cône de 70°, 6,5 m, 14 dégâts) : **5 Brûlures** d'un coup.
     Phase 2 (étape 240, à la moitié de sa vie : il s'énerve, × 1,2 de vitesse, et 3 attaques de plus) :
     - **Marée de lave** (toutes les 16 s) : la salle est coupée en deux (en long ou en large, au hasard) ; la
       moitié où est le joueur **clignote en rouge 2 s**, puis devient **lave 6 s** : 8 dégâts + 1 Brûlure
       toutes les 0,5 s (pas en roulade) ;
     - **Geysers en spirale** (toutes les 11 s) : **16 geysers** (rayon 1,1 m, 18 dégâts) en spirale autour de
       lui (premier à 1,8 m, chaque suivant + 0,5 m et + 40°), un cercle toutes les 0,1 s, jaillissement 0,7 s
       après son cercle : une colonne de feu ;
     - **Cœur en fusion** (la première de la phase 2, puis toutes les 40 s) : **bouclier de basalte** (dégâts
       reçus × 0,1, brûlures comprises ; il ne bouge plus, mais attaque encore) et **3 Squelettes calcinés**.
       Seule **l'explosion d'un Squelette calciné** près de lui (rayon de l'explosion + 1,2 m, son corps est
       large) **brise le bouclier** : il est **Sonné 2 s**, et reçoit tous les dégâts de cette explosion.
       Sans squelette pendant 3 s, il en rappelle ; le bouclier se fissure tout seul après 25 s (sécurité).
     Ses « grandes » attaques (météores, marée, geysers, cœur) sont espacées d'au moins 3 s.
  Le joueur garde tout d'un monde à l'autre (niveau, objets, or, sort).
- **Changement de salle** (étape 211, pour la fluidité) : court **fondu au noir** (0,15 s), la salle se
  construit à l'abri, puis l'écran revient (0,25 s) ; les vagues attendent la fin du fondu. À l'entrée
  d'un monde : écran noir **« Chargement… »** le temps de préparer les modèles et les shaders du monde.
- **Fluidité (étape 273, demande du 11/12/2026)** : la roue de la Loterie est dessinée en une seule image ; Buddy se
  relève sans recréer son modèle ; les épées de Damoclès partagent leurs formes ; au plus **14 effets de sort** à la
  fois (au-delà, l'effet en plus n'est pas montré : les dégâts restent) ; particules et textes 3D sans ombre ; ombres
  du hub jusqu'à 40 m (comme en partie).
- **Expérience selon le monde** (étape 198, demande du 05/12/2026) : les ennemis du Glacier donnent
  **+50 %** d'expérience (× 1,5), ceux de la Crypte **+100 %** (× 2), boss et M le Maudit compris
  (`Monde.multiplicateur_experience`). Zango le Dozo affiche l'expérience déjà multipliée.
  Les ennemis sont plus solides dans les mondes suivants (étape 39, `Monde.multiplicateur_vie_ennemis`) :
  **PV × 1,5** dans le Glacier, **× 2** dans la Crypte. Pas les boss (PV réglés à la main), mais bien les
  créatures qu'ils invoquent.
  **Étape 228** (demande du 07/12/2026) : en partie, les PV de **tous les ennemis** sont **× 1,1** (+10 %, créatures
  invoquées comprises) et ceux des **boss** (boss de monde, mini-boss, M le Maudit, mini-boss du Parieur) **× 1,2**
  (`Salle.FACTEUR_VIE_ENNEMIS` / `FACTEUR_VIE_BOSS`). Zango les affiche déjà multipliés. Pas dans le bac à sable.
  En plus, la **difficulté monte à chaque salle** de la partie (étape 67, réglages de la partie) :
  **+5 % de PV** par salle déjà traversée (3 % avant l'étape 70 ; en plus du monde ; ex. 20e salle : × 2), et
  **+1 ennemi par vague toutes les 4 salles** (5 avant l'étape 70 ; jusqu'à +5). Pas dans la salle du boss.
  **Ennemis d'élite (étape 248, demande du 09/12/2026 : « trop d'ennemis à partir du monde 3, mais les salles
  doivent rester difficiles » ; solution choisie par Noé parmi 3)** : à partir du **3e monde** (la Crypte), chaque
  groupe de **3 ennemis en plus** d'une vague (ceux ajoutés par la difficulté ci-dessus) devient **UN élite** :
  plus grand (× 1,3), lueur dorée et anneau d'or au sol, **PV × 3**, **dégâts +30 %**, **expérience et or × 3**
  (`Partie.monde_debut_elites` = 3, `ennemis_par_elite` = 3 ; ex. +5 ennemis = 1 élite + 2 ennemis). Jamais un
  boss ni un mini-boss. En coop, le serveur dit aux téléphones quels ennemis sont des élites. Chez Zango, le
  bestiaire de la Crypte et du Volcan le rappelle.
  Depuis l'étape 124 (demande du 02/12/2026), les **dégâts des ennemis** montent aussi, très doucement :
  **+2 % par salle déjà traversée** (boss, mini-boss, M le Maudit et créatures invoquées compris ; coups,
  projectiles, zones et dégâts dans le temps ; ex. 1er boss +12 %, 20e salle +40 %).
  **Étape 236 (demande du 07/12/2026, « augmente les dégâts de tous les ennemis de manière progressive »)** :
  **+3 % par salle** au lieu de +2 % (choix fait sans demander : la 1re salle ne change pas, l'écart grandit à
  mesure qu'on avance : 10e salle +30 % au lieu de +20 %, 20e +60 % au lieu de +40 %, 40e +120 % au lieu de +80 %).
  **Étape 247 (demande du 08/12/2026, « augmente les dégâts des monstres, courbe comme celle de l'XP », choix
  « Forte »)** : **+4 % par salle**, puis, après **13 salles traversées**, × **1,03 de plus à chaque salle**
  (ça se cumule), comme la courbe d'expérience (droite jusqu'au niveau 13, puis +10 % par niveau) :
  multiplicateur = (1 + 0,04 × salles) × 1,03^(salles − 13). Exemples : 10 salles × 1,4 (avant 1,3) ;
  20 salles × 2,2 (avant 1,6) ; 30 salles × 3,6 ; 40 salles × 5,8 (avant 2,2). Réglages de la partie :
  `bonus_degats_par_salle` (0,04), `croissance_degats_par_salle` (0,03), `salle_debut_croissance_degats` (13).
  La **victoire** (et sa prime d'Essence) arrive quand le boss du dernier monde est vaincu.
  Depuis l'étape 163 (demande du 03/12/2026) : **tous les ennemis font 20 % de dégâts en plus** (réglage
  « Facteur Degats » de chaque ennemi, 1,2 ; boss compris ; en plus de la difficulté qui monte), et **une vague
  qui n'est pas vaincue en 27 s** (7 s à l'étape 163, +10 s aux étapes 169 et 192) est rejointe par **la vague suivante** (s'il en reste une) : on ne peut plus
  prendre son temps.
- Mondes : `donnees/mondes/*.tres` (salles, boss, matériaux du décor, ciel, lumière).
- **Portes** (étape 82) : une porte reste **terne** pendant sa 1re seconde (elle ne marche pas encore), puis
  s'illumine. Si le joueur est déjà dessus quand elle s'allume, il doit y **rester 1 seconde** (un anneau
  se remplit au sol, « reste dessus ») ; s'il en sort, il pourra y revenir normalement.
- La 1re salle est un combat. Ensuite, quand une salle est terminée, **2 portes** s'ouvrent : chacune
  annonce le type de la salle suivante, le joueur choisit sa route. Après la 6e salle, une seule
  porte mène au mini-boss.
- Types de salle (`donnees/salles/`) :
  | Type | Contenu | Chance d'être proposé |
  |---|---|---|
  | Combat | 2 vagues (2 puis 3 ennemis) | élevée |
  | Combat difficile | 3 vagues (3, 3, 4 ennemis), expérience ×1,5 | moyenne |
  | Fontaine de soin | pas de combat, rend 50 % des PV (une fois) | faible |
  | Salle au trésor | 2 vagues, puis un coffre : 1 objet parmi 3 | faible |
  | Combat doré (étape 107 ; le Combat de sagesse, créé à l'étape 120, a été supprimé à l'étape 137) | des ennemis comme un combat normal (vagues de 2 et 3), qui lâchent **4 fois plus d'or** (2 fois avant l'étape 174, 3 fois avant l'étape 192) | poids 1,5 |
  | **Coffre-fort de Midas** (étape 108, salle spéciale) | pas de combat : **2 coffres au trésor** + le **trésor de Midas** (coffre doré : on choisit **n'importe quel objet** du catalogue des trésors, pas encore possédé, dans une liste ; « Plus tard » pour revenir) | **1 chance sur 40** de remplacer une porte (jamais la porte du boss ; 1 sur 20 avant l'étape 193) |
- Une fontaine compte comme une des salles du monde : c'est un choix entre se soigner et gagner de l'expérience.
- **Plans de salle** (étape 201, demande du 05/12/2026) : les salles de combat (normal, difficile, doré) et
  au trésor des **3 mondes** tirent au hasard l'un de **10 plans** (avant : 3 plans, piliers, couloirs et
  salle ouverte, gardés pour les salles spéciales) ; les **4 derniers plans vus** ne sont pas repris
  tout de suite (`Partie.PLANS_A_EVITER`), pour que les salles alternent. Formes variées mais qui restent
  **à peu près carrées ou rectangulaires** (choix de la personne, pour le gameplay) :
  | Plan | Forme |
  |---|---|
  | La cour | carré, 4 piliers en carré et 2 murets sur les côtés |
  | La galerie | large rectangle, 2 rangées de piliers |
  | La croix | rectangle avec une niche en haut (portes) et en bas (départ) |
  | Les alcôves | rectangle avec une niche de chaque côté |
  | L'équerre | grand rectangle + une aile en bas à droite (léger L) |
  | Les murets | carré, 4 murets en coin (abris) autour d'une place |
  | La nef | long rectangle vertical, 2 rangées de piliers |
  | L'éboulis | rectangle, blocs de pierre tombés çà et là |
  | Le T | large barre en haut (portes), tige en bas (départ) |
  | Le vestibule | rectangle + petite entrée en bas (départ) |
  Chaque monde les habille avec son propre décor (dalles, murs, objets : `Monde.decor`).
  Les **salles de boss** (Ruines, Glacier, Crypte) tirent l'une de **3 arènes** très aérées : l'arène
  carrée d'origine, **la grande cour** (piliers seulement près des murs) et **la grande croix** (coins
  rentrés) ; le milieu reste vide sur 6 m (la course du loup-garou tourne à 8 m du centre).
- Le joueur garde sa vie, son niveau et ses bonus d'une salle à l'autre ; tout repart à zéro au hub.
- Les **créatures invoquées** (par un boss ou un nécromancien) ne donnent **ni Essence ni expérience** (étape 65).
- Boss du dernier monde vaincu : écran **« Victoire ! »** puis retour au hub. Le tableau de fin indique
  le monde et la salle atteints (« Le Glacier · salle 3 / 6 »).

### Événements de salle : la maison de monstres (étape 44)
- En entrant dans une salle de **combat** (combat, combat difficile, salle au trésor ; **pas** la salle du
  boss ni la fontaine), la partie tire les événements : **1 chance sur 20** d'une **maison de monstres** (1 sur 10 avant l'étape 192).
- Elle s'annonce **en rouge** en grand (« MAISON DE MONSTRES ! ») et dans le menu Pause (titre de la salle).
- Chaque vague a **deux fois plus d'ennemis**. Après la dernière vague, le **mini-boss du monde** surgit
  (au point d'apparition le plus éloigné du joueur, annoncé en rouge) ; la salle est finie quand il est vaincu.
- Dans une **salle au trésor**, une maison de monstres donne **2 coffres** à la fin (étape 46).
- Ailleurs, elle donne un **coffre au trésor** (étape 99 ; de l'étape 75 à 98 : un coffre de statistique). Le
  coffre de statistique existe toujours (pupitre du bac à sable) : un coffre argent et bleu nuit,
  « Statistique », qui propose **3 bonus généraux** (Vigueur, Puissance, Agilité, Concentration) : on en
  choisit 1 (ou de l'or, ou une relance, comme un coffre au trésor). Dans une salle au trésor, pas de coffre de
  statistique : les 2 coffres au trésor restent.
- Mini-boss des maisons de monstres (scènes héritées de `boss.tscn`, 2 fois plus de cumuls pour
  l'étourdir, PV réglés à la main) :

  | Monde | Mini-boss | PV | Attaques |
  |---|---|---|---|
  | Ruines | **Champion des Ruines** (pierre bronze) | 450 | Balayage tout autour, charge. Pas de colère |
  | Glacier | **Loup alpha** (gris glacé, rapide) | 570 | Morsure (rectangle, 22), bond (7 m, 20), hurlement : 2 loups des glaces dès le début (3 au plus) |
  | Crypte | **Colosse d'os** (couleur d'os, lent) | 750 | Fauchage tout autour (25), charge ; à 50 % : lueur verte, plus rapide, **onde maudite** |
- Données : `donnees/evenements/*.tres` (`EvenementSalle` : chance, multiplicateur des vagues, mini-boss
  oui/non, annonce, couleur), liste « Evenements » de la partie ; `Monde.mini_boss`.

### M le Maudit : l'embuscade au départ (étape 88, choix du 01/12/2026)
- Quand le joueur touche une porte pour quitter une salle (n'importe laquelle sauf celle du boss, ni, depuis
  l'étape 192 (demande du 04/12/2026), une salle où se trouve une **fontaine**), il y a
  **1 chance sur 80** (1 sur 20 avant l'étape 173, 1 sur 40 à l'étape 173) que **M le Maudit** surgisse : les portes **disparaissent** et « **« M le Maudit » vous
  attaque !** » s'affiche **en grand et en rouge**. Une seule chance par salle.
- M (grande capsule violet sombre, qui luit) : **1000 PV** × le multiplicateur du monde et de la difficulté
  qui monte ; rapporte l'or et l'Essence d'un mini-boss, et **2 fois son expérience** (120, étape 110). Pas interrompu par les coups.
  Il garde ses distances (5 à 10 m) et choisit au hasard parmi ses attaques prêtes :
  | Attaque | Effet | Recharge |
  |---|---|---|
  | **Zones maudites** | 4 disques violets au sol (un sous le joueur, 3 au hasard), de 1,6 m de rayon : le joueur qui marche dessus est **ralenti de moitié** (Entrave) ; ils **explosent 3 s** après leur apparition (**20 dégâts** sur le joueur encore dessus) | 7 s |
  | **Rayon maudit** | après 1 s (couloir au sol), un **rayon continu pendant 3 s** (14 m, arrêté par les murs et les piliers), qui suit **lentement** le joueur (45°/s) : **5 dégâts toutes les 0,25 s** ; puis **2 s de repos** | 8 s |
  | **Téléportations** | **2 à 8 fois de suite** (5 avant l'étape 110 ; toutes les **0,6 s** : 0,3 s de l'étape 163 à l'étape 173), il disparaît et réapparaît ailleurs dans la salle (4 à 12 m du joueur), et lance à chaque fois une **boule d'énergie** sur le joueur (**12 dégâts**) | 9 s |
- Depuis l'étape 163 : **ses dégâts sont doublés** (« Facteur Degats » 2,4 = le double des autres ennemis ;
  les chiffres du tableau sont ceux d'avant ce doublement).
- **Toutes ses attaques posent l'Anti-soin** (élément « Malédiction ») : **aucun soin pendant 4 s**, renouvelé à
  chaque coup reçu (orbes, objets, fontaine : « Anti-soin » s'affiche à la place du « +PV »).
- Vaincu : un court ralenti, puis un **coffre au trésor** là où il est tombé, et **les portes reviennent**
  (les mêmes choix qu'avant). **Étape 198** (demande du 05/12/2026) : **trois coffres** côte à côte au lieu
  d'un : le coffre au trésor, un **trésor de Midas** (au milieu) et un **coffre de statistique**.
- Pour le tester : bac à sable (pupitre → Maudit), ou « Chance Maudit » à 1 dans `niveaux/partie.tscn`.

### La salle du Parieur (étape 109, choix du 01/12/2026)
- **Salle spéciale** : **1 chance sur 40** (1 sur 20 avant l'étape 193) de remplacer une porte (jamais celle du boss). Pas d'ennemis au départ ;
  au milieu, **le Parieur** (capsule violette, chapeau noir, un dé doré). Les portes sont ouvertes : on peut partir.
- Il propose une partie de **pierre-feuille-ciseaux** (Pierre bat Ciseaux, Ciseaux bat Feuille, Feuille bat
  Pierre ; égalité : on rejoue) :
  - **le joueur gagne** : il prend **1 trésor**, ou tente le **quitte ou double** : il rejoue ; gagné :
    **2 trésors** ; perdu : **3 mini-boss** surgissent (vaincus : **2 trésors**) ;
  - **le Parieur gagne** : **2 mini-boss** surgissent. Une fois vaincus, le Parieur propose une **revanche**
    (gagnée : **2 trésors** ; perdue : **3 mini-boss**, puis 2 trésors) ou de **partir sans rien**.
- Les mini-boss sont tirés au hasard parmi le Champion des Ruines, le Loup alpha et le Colosse d'os (sans
  doublon). Pendant leur combat, les **portes disparaissent** ; elles reviennent une fois tous vaincus. Depuis
  l'étape 249 (demande du 10/12/2026), le **Parieur et les autres personnages de la salle disparaissent** aussi
  dans un nuage pendant ce combat, et reviennent avec les portes.
- Pour le tester : bac à sable, pupitre → « Poser : Parieur ».
- En coop (08/12/2026) : un pari pour toute l'équipe, mini-boss chez tous, trésors pour chacun (voir Coop).

### La salle de la Loterie (étape 200, demande du 05/12/2026)
- **Une fois par monde**, garantie avant le boss du monde. En entrant dans un monde, on tire au hasard
  la salle terminée après laquelle elle est proposée (de la 1re à l'avant-dernière avant le boss) :
  elle **remplace la dernière porte**. Si le joueur ne la prend pas, elle **revient** au choix suivant ;
  au **dernier choix avant le boss**, si elle n'a toujours pas été visitée, c'est la **seule porte**.
  Elle compte comme une salle (dans les « salles / N » du monde).
- Pas d'ennemis : au milieu, **le forain** (le mage KayKit repeint en costume rouge et or, une baguette
  en main) et sa **grande roue** (estrade rouge bordée d'or, roue en bois, cercle doré, ampoules qui
  clignotent, aiguille rouge en haut, panneau « LA LOTERIE », trois ballons). La roue est un peu
  penchée vers l'arrière pour bien se voir avec la caméra vue de haut.
- **Un seul tirage gratuit** : on parle au forain (« Tourner la roue ! »), la roue fait 5 tours et
  ralentit (4,5 s) jusqu'à un lot (10 parts depuis l'étape 213, toutes aussi probables) :
  | Part | Lot |
  |---|---|
  | ❤ Vigueur / 🗡 Puissance / 👢 Agilité / ⏳ Concentration | ce bonus général, **1 à 3 fois** (au hasard) |
  | ⭐ +2 niv | **2 niveaux** (les montées de niveau habituelles ; la jauge garde ce qu'elle avait) |
  | 🪙 300 | **300 pièces d'or** |
  | 👑 Midas | un **trésor de Midas** (le coffre apparaît à la place de la roue) |
  | 🎰 Bingo | **Super bingo** : **5 améliorations générales**, choisies l'une après l'autre (3 cartes « Général » à chaque fois, comme après un boss) — étape 213 |
  | 🔄 +3 | **Choix supplémentaire** : **3 relances de la boutique** du Shopper, pour cette partie (bouton « 🔄 Relancer » dans la boutique : de nouveaux objets, à garder si on revient) — étape 213 |
  | 🎫 -30% | **Carte de fidélité** : les objets du Shopper coûtent **30 % moins cher** pour cette partie (une 2e carte réduit encore : -30 % du nouveau prix) — étape 213 |
- Le lot est annoncé en grand (« Loterie : ❤ Vigueur × 2 ! »), le forain lève les bras, puis la roue
  **disparaît** (elle rétrécit dans un éclat doré). Les portes sont ouvertes dès l'arrivée.
- Pour le tester : bac à sable, pupitre → « Poser : Loterie ».

### La salle du Frère de sang (étape 154, demande du 03/12/2026)
- **Salle spéciale rare**, comme le Parieur : **1 chance sur 40** (1 sur 20 avant l'étape 193) de remplacer une porte (jamais celle du
  boss). Pas d'ennemis ; au milieu, **le Frère de sang** : le même modèle que le joueur, mais **tout noir**,
  avec une **cape rouge** (et une lame sombre aux reflets rouges). Depuis l'étape 195 (demande du
  05/12/2026) : le **vrai modèle du héros** (le chevalier), repeint : armure d'acier noirci, cape et
  tabard rouge sang, visage blême, épée et bouclier noirs à bords rouges, avec une **lueur rouge** au sol.
  Il **lève le bras** quand on accepte son pacte.
- Quand on lui parle, il offre **3 améliorations** (2 avant l'étape 198). Chacune se choisit **comme une montée de niveau** :
  2 éléments ou la carte « Général », puis 1 bonus parmi 3 (relance et « prendre de l'or » possibles).
  On ne gagne **pas de niveau**, et il n'y a **jamais l'amélioration du sort**. Il ne les donne **qu'une
  fois** (on ne peut plus lui parler ensuite).
- **Pacte de sang (étape 326, demande du 12/12/2026, remplace les 3 améliorations offertes)** : chaque amélioration
  se PAIE en vie : **10 % des PV max** la 1re fois, puis **+5 %** à chaque pacte (15 %, 20 %...), pris sur la vie
  actuelle (les PV max ne baissent pas). **Autant de fois qu'on veut.** Il refuse s'il resterait moins de 1 PV (on ne
  peut pas mourir en payant), et s'il n'y a plus rien à proposer. Le prix repart à 10 % dans une autre salle.
- Pour le tester : bac à sable, pupitre → « Poser : Frere De Sang ».

### Fin de partie : le tableau de statistiques
Affiché après la mort **et** après la victoire, avant le retour au hub.
- **Résumé** : durée (les pauses ne comptent pas), salle atteinte, niveau atteint, ennemis vaincus.
  Après une **mort** (étape 192, demande du 04/12/2026) : « **Mort dans** » (monde, salle 3 / 6) et
  « **Salle** » = le nom de la salle où le joueur est tombé, avec son événement (ex. « Combat difficile ·
  Maison de monstres », « Combat doré · M le Maudit »).
- **Combat** : dégâts infligés (coups + brûlures), dégâts subis, soins reçus **hors fontaine**,
  temps passé par les ennemis à être étourdis **par un élément** (pas l'interruption à chaque coup).
- **Éléments** (ceux des bonus choisis ; depuis l'étape 167, aussi ceux des améliorations et la famille des
  objets) : le **niveau de l'élément** (« Feu · niv. 7 », étape 167, demande du 03/12/2026), les dégâts
  propres à l'élément (brûlure ; la foudre n'en fait pas) et ce qu'il a posé (ex. « 85 × Foudre · 12 × Étourdi »).
- **Records** : plus gros coup (et son attaque), attaque la plus utilisée (combo, chargée ou spéciale).
- **Bonus choisis** pendant la partie.
- La « graine » de partie est abandonnée.

### Coop : la cérémonie des meilleurs (étape 248, demande du 09/12/2026)
Après l'écran de fin d'une partie **à plusieurs**, le bouton devient « **La cérémonie !** » (choix de Noé : un
bouton sur l'écran de fin) : la cérémonie dure **10 s au plus** (bouton « Passer »), puis retour au hub.
**Étape 256 (demande du 11/12/2026)** : **20 s**, et **plus de suspense** : chaque prix apparaît avec « ? », les
pseudos de l'équipe **défilent** (machine à sous, de plus en plus lentement, 1,8 s) puis le gagnant tombe (le panneau
saute et brille, son chiffre **monte** de 0). Prix à 1 / 3,8 / 6,6 s. À 9,6 s : « **Et le MVP est...** » (points un à
un, titre qui **bat comme un cœur**, de plus en plus vite), les autres prix s'effacent un peu, les **projecteurs
balaient le sol** (ils cherchent), se posent sur le podium (12,8 → 13,5 s) ; le héros monte (1,5 s, 3 tours) ; à son
arrivée : son nom, un **éclair blanc**, les confettis et sa joie. Fondu à 18,8 s. La **caméra recule** (7,8 m au lieu
de 5,6) : le MVP est plus loin. Le bouton **« Passer »** est **en haut à droite** dès le début (il existait déjà, en
bas) : il ne ramène au hub **que ce joueur** (chacun a sa propre cérémonie).
- **💚 Le plus grand soutien** : le plus de « points de soutien » donnés aux alliés = **PV soignés** + **20 points
  par bonus** donné (Fouet de l'Osa sur Buddy ou un coéquipier). Pour qu'il y ait de quoi compter, le **Fouet de
  l'Osa** atteint aussi les **coéquipiers à moins de 10 m** (même bonus de 7 s, soin de 10 % de LEUR vie).
- **🩹 Le sauveteur** : le plus d'alliés relevés. **💀 Le chasseur** : le plus d'ennemis vaincus.
- **⭐ Le MVP** : le plus de **dégâts infligés** (ceux du tableau de fin). Son héros (sa tenue, son arme) **monte
  sur un podium en tournant**, sous **3 projecteurs** qui s'allument, avec une gerbe de **confettis** et des
  étincelles dorées, puis **fête sa victoire** (animation « Cheer »).
- Égalité : tous les gagnants sont nommés (« Léa et Tom ») ; tout le monde à 0 : « Personne cette fois-ci ».
- Chaque téléphone envoie son bilan aux autres quand l'écran de fin s'affiche (`BilanCoop`) ; un joueur parti
  avant la fin n'y figure pas.

### L'antichambre : Para et Doxe (étape 249, demande du 10/12/2026)
Après le portail du hub, on entre d'abord dans **l'antichambre** (`donnees/salles/antichambre.tres`, petit plan
`niveaux/salles/antichambre.tscn` de 12 m × 10 m depuis l'étape 250, porte juste derrière Para et Doxe) : **pas d'ennemis**, et elle **ne compte pas** dans les salles du monde (la salle suivante reste la
« salle 1 »), ni dans la difficulté, ni dans le tableau de fin. Ni trésor, ni boutique, ni M le Maudit ; **une seule
porte**, « Vers le donjon », vers la 1re salle du 1er monde. Deux personnages :
- **Para** (le mage, en bleu nuit et argent) : le héraut des boss. Pour l'instant il annonce qu'il présentera
  bientôt les nouveaux boss (la présentation elle-même est à faire : voir PEAUFINAGE).
- **Doxe** (le voleur à capuche, en bleu Essence) : choix de Noé, il **montre 2 objets** (tirés comme ceux du
  Shopper, parmi les objets débloqués que le joueur n'a pas) et en **vend UN seul**, pour **400 💎 Essence** (la
  monnaie permanente). L'objet va tout de suite dans le sac : on entre dans le donjon avec.

### Interface en combat (étape 249)
- **Barre de vie des boss** (choix de Noé : en haut de l'écran) : boss de monde et M le Maudit (en salle d'essai :
  tout boss) ; nom, vie avec la traînée des dégâts, pourcentage ; rouge vif et battante en colère. Étape 250 :
  montée (téléphone : juste sous la plaque du héros ; grand écran : en haut, décalée à droite des carrés des
  statuts) ; jamais montrée sans boss (au lancement, elle ressemblait à une barre de chargement).
- **Bonus et malus du héros** : petits carrés de couleur JUSTE À DROITE DE LA BARRE DE VIE du héros (étape 250 ;
  avant : sous la ligne des images par seconde), bonus sur la 1re ligne, malus sur la 2e (s'il y en a trop, une
  ligne de plus en dessous, avant le bouton Pause du tactile et la barre des boss) ; chaque carré se vide avec le temps qui reste, clignote sous 1 s et montre ses
  cumuls. Les textes au-dessus du héros sont retirés (ceux des ennemis restent).
  Étape 260 (demande du 11/12/2026) : SAUF les bonus importants, de nouveau écrits au-dessus de sa tête
  (`Statut.montre_sur_le_heros`) : Substitution, charges de Plasma et état Plasma, Supersub, Surcharge (1 à 3),
  Fouet de l'Osa.
- **0,5 s de protection** après le choix d'une montée de niveau (élément, carte, sort).
- **Textes courts (étape 259, demande du 11/12/2026)** : le joueur doit lire vite. Une carte dit l'effet et les
  chiffres utiles en une ou deux phrases (environ 150 caractères au plus) ; le détail des règles va dans le
  Lexique. Une porte : le nom de la salle + une ligne (« XP × 1,5 », « Or × 4 », « Un objet »...), rien pour un
  simple combat. Une annonce d'événement : son nom seul (« MAISON DE MONSTRES ! »). Les personnages disent
  l'essentiel en deux lignes.

### Mini-boss
- **Récompense du boss d'un monde** (étape 125, demande du 02/12/2026) : à sa mort, en plus du portail vers le
  monde suivant, un **coffre de statistique** apparaît devant le portail : **un bonus général au choix**
  parmi 3 (Vigueur, Puissance, Agilité, Concentration, Maîtrise élémentaire, Souplesse). Pas après le boss
  du dernier monde (c'est la victoire).
- **Choix « Général » après un boss** (étape 150, demande du 02/12/2026) : après chaque **boss de monde**
  (sauf le dernier : victoire), chaque **mini-boss** (maison de monstres) et **M le Maudit**, l'écran de
  choix s'ouvre aussitôt avec **3 bonus généraux au choix**, exactement comme la carte « ⭐ Général » d'une
  montée de niveau (mêmes prérequis ; relance et « prendre de l'or » possibles). C'est **en plus** de leur
  coffre. Si un niveau est gagné au même moment, les deux choix se suivent (`Hud.offrir_bonus_general()`,
  `generaux_en_attente`).
- **Boss et mini-boss vaincus** (étape 93) : toutes les créatures qu'ils ont invoquées **s'effondrent avec eux**.
  **Boss de monde** (étape 105) : sa mort **termine la salle** : tous les ennemis encore présents s'effondrent.
- **PV doublés à l'étape 84, puis +20 % à l'étape 123, puis encore +20 % à l'étape 152, puis -10 % à l'étape 161 sauf les boss de monde** (demande du 03/12/2026 : champion 1166, loup alpha 1478, colosse 1944, M le Maudit 1296 ; ennemi de base 104, archer 65, golem 311 ; boss de monde inchangés : boss des Ruines 2160, loup-garou 3888, Vampire 4320 ; **étape 174 : boss des Ruines -10 %, 1944 ; étape 181 : encore -20 %, 1555**) ; les chiffres plus bas peuvent être ceux d'avant.
- (Étape 70) Tous les boss et mini-boss ont **50 % de PV en plus** et se déplacent **environ 25 % plus vite**.
- Plus grand, **750 points de vie** (500 avant l'étape 70), rapporte 100 points d'expérience.
- **Pas interrompu par les coups** et presque pas repoussé.
- Peut être étourdi, mais il lui faut **4 fois plus de cumuls** (20 charges de foudre au lieu de 5).
- **Étape 178 (demande du 03/12/2026)** : les boss, mini-boss et M le Maudit peuvent aussi être étourdis par le
  **Coup de pommeau**. Étourdi, un boss **arrête net son attaque en cours** (préparation ou attaque : charge,
  ruée, nuée, rayon, téléportations...). Ce qui est déjà lancé (projectiles, onde de choc, créatures) continue.
- Deux attaques, annoncées au sol :
  - **Balayage** circulaire (20 dégâts) quand le joueur est proche ;
  - **Charge** en ligne droite sur 9 m (25 dégâts) quand le joueur est loin, au plus une toutes les 4 s.
    Pendant la préparation, le couloir de la charge s'affiche au sol.
- **Il s'énerve à la moitié de sa vie** (étape 16) : il devient rouge, un message s'affiche, il se
  déplace et attaque **25 % plus vite**, et gagne deux attaques :
  - **Onde de choc** (joueur à moins de 7 m, toutes les 7 s) : un anneau rouge s'élargit autour de lui
    jusqu'à 9 m (18 dégâts au passage) ; on l'évite en s'éloignant ou en roulant à travers ;
  - **Invocation** (toutes les **8 s** depuis l'étape 173, 12 s avant) : un cercle violet au sol, puis **2 créatures au hasard** du
    bestiaire (soldat, archer, élémentaires) apparaissent à ses côtés ; au plus 4 en même temps.
    Elles ne rapportent pas d'Essence ; il faut aussi les vaincre pour gagner.
- **Tourbillon de hache** (demande du 07/12/2026 : « un coup qui le rend plus difficile et plus intéressant » ;
  choisi sans demander, à revoir si besoin) : **dès le début du combat**, joueur à moins de 9 m, toutes les
  **12 s** (÷ 1,25 une fois énervé). Il se ramasse 0,9 s (zone rouge de 3 m autour de lui), puis **tourne sur
  lui-même 3 s** (animation de toupie du barbare) en **avançant vers le joueur à 3,5 m/s** (plus lent que le
  héros, 6 m/s : on peut le fuir ou rouler à travers) ; la zone touche **toutes les 0,5 s** (12 dégâts, recul).
  Puis il a le **TOURNIS 2 s** (« Tournis ! », il titube sur place) : il prend **+50 % de dégâts**. Pas accéléré
  quand il s'énerve (en coop, les téléphones reconnaissent l'attaque à son fichier). Seul le Boss des Ruines l'a :
  scène `acteurs/ennemis/boss_ruines.tscn` (héritée de `boss.tscn`, qui sert de base à 8 autres boss).

### Boss du Glacier : le loup-garou (étape 23)
- **PV doublés à l'étape 84, puis +20 % à l'étape 123, puis encore +20 % à l'étape 152, puis -10 % à l'étape 161 sauf les boss de monde** (demande du 03/12/2026 : champion 1166, loup alpha 1478, colosse 1944, M le Maudit 1296 ; ennemi de base 104, archer 65, golem 311 ; boss de monde inchangés : boss des Ruines 2160, loup-garou 3888, Vampire 4320) ; les chiffres plus bas peuvent être ceux d'avant.
- Énorme et velu (brun-gris), **1350 PV** (900 avant l'étape 70), rapporte 150 d'expérience, 60 or et **25 Essence**.
  Comme le mini-boss : pas interrompu par les coups, presque pas repoussé, 4 fois plus de cumuls
  pour l'étourdir.
- Trois attaques, annoncées au sol :
  - **Morsure** (joueur proche) : un **rectangle** large de 5 m et profond de 2,2 m devant lui, **35 dégâts** ;
  - **Souffle de givre** (joueur plus loin, toutes les 5 s) : un cône de 70° sur 7 m, 15 dégâts et Gelure ;
  - **Appel de la meute** (toutes les 14 s, dès le début du combat) : 2 **loups des glaces** apparaissent
    (4 au plus en même temps ; sans Essence ni expérience).
- **Seconde phase** (étape 37), à **50 % de sa vie**, comme le premier boss : annonce « Le loup-garou
  s'énerve ! », pelage **noir aux reflets rouges** (lueur), **40 % plus rapide** (déplacement et attaques ;
  25 % avant l'étape 39), il rappelle aussitôt sa meute (**3 loups** à la fois une fois énervé, au lieu de 2),
  et il gagne la **course du loup** (étape 38, à la place du Bond de l'étape 37), toutes les 9 s :
  - il **court en cercle** autour de l'arène (8 m du centre, 12 m/s, par-dessus les obstacles) et fait
    **demi-tour au hasard** (un essai toutes les 0,5 à 1,3 s, une chance sur deux) ;
  - il court un **temps tiré au hasard** (1 à 3 s), puis s'arrête dès que le joueur est sur la ligne qui
    traverse l'arène (au plus 4 s de course) ;
  - puis il **bondit en ligne droite** à travers l'arène, jusqu'au côté opposé (16 m en **0,35 s**), après
    **0,7 s** pendant lesquelles la ligne s'affiche au sol : **45 dégâts** et très gros recul sur toute
    la ligne (environ 2,5 m de large). Il faut sortir de la ligne sur le côté.
  - **Fureur** (étape 86, choix du 01/12/2026) : chaque fois qu'un de ses loups est vaincu, il gagne
    **1 cumul de Fureur** : **+15 % de vitesse de déplacement et d'attaque** par cumul (**10 au plus**,
    soit +150 %). Depuis l'étape 101, la Fureur **perd 1 cumul toutes les 3 s** (avant : jusqu'à la fin du combat) ; depuis l'étape 126, **chaque cumul gagné relance ces 3 s** (rien n'est perdu dans les 3 s qui suivent un gain), et le loup-garou gagne **2 cumuls par loup vaincu** (demande du 02/12/2026), puis de nouveau **1 seul** depuis l'étape 203 (demande du 05/12/2026 : deux fois moins). Il rougit et affiche « Fureur ! ». À double tranchant :
    tuer ses loups le rend plus dangereux.
  - son allure (étape 80, formes simples) : il court **penché en avant, par petits bonds** ; avant la ruée
    il se **ramasse** (tassé, de plus en plus penché) ; pendant le bond il s'**étire presque à
    l'horizontale** ; en retombant il s'**écrase** un instant puis reprend sa forme.
  - **Étape 248 (demande du 09/12/2026)** : il **enchaîne** la course et la ruée **de 1 à 3 fois de suite**
    (tiré au hasard à chaque fois) : après une ruée, il repart aussitôt en course. Le cercle reste autour du
    centre de l'arène (choix fait sans demander). La recharge de 9 s part après la dernière ruée.

### Boss de la Crypte : le Vampire (étape 55)
- **PV doublés à l'étape 84, puis +20 % à l'étape 123, puis encore +20 % à l'étape 152, puis -10 % à l'étape 161 sauf les boss de monde** (demande du 03/12/2026 : champion 1166, loup alpha 1478, colosse 1944, M le Maudit 1296 ; ennemi de base 104, archer 65, golem 311 ; boss de monde inchangés : boss des Ruines 2160, loup-garou 3888, Vampire 4320) ; les chiffres plus bas peuvent être ceux d'avant.
- **5 616 PV** depuis le 07/12/2026 (4 320 avant : +30 %, demande de Noé).
- Pâle, avec une cape rouge sombre ; **1500 PV** (1000 avant l'étape 70), rapporte 180 d'expérience, 70 or et **30 Essence**.
  Comme les autres boss : pas interrompu par les coups, presque pas repoussé.
- Trois attaques (choisies le 30/11/2026) :
  - **Morsure vampirique** (joueur proche, 2,6 m) : 30 dégâts ; **il se soigne d'autant** (vol de vie).
  - **Orbes de sang** (joueur à 5 m ou plus, toutes les 3,5 s) : **3 orbes en éventail** (12 dégâts
    chacune) ; chaque orbe qui touche **le soigne de 6 PV**.
  - **Nuée de chauves-souris** (joueur à 4 m ou plus, toutes les 7 s) : il se ramasse **0,25 s** (0,35 avant l'étape 98), puis devient
    une **nuée** (corps invisible, **intangible** ; 12 chauves-souris qui tournoient en battant des ailes, étape 73) qui file vers le joueur (**32 m/s** depuis l'étape 98, 22 avant ; 2 s au plus) et
    **réapparaît derrière ou à côté de lui** (1,8 m) ; il frappe aussitôt (« Griffes de la nuée »,
    25 dégâts, 0,4 s pour esquiver).
- **Seconde phase** à 50 % (« Le Vampire s'énerve ! ») : rouge sombre avec une lueur rouge, **30 % plus
  rapide**, et ses **téléportations** : une nuée toutes les **3,5 s**, et **deux nuées de suite** à
  chaque fois (nuée, frappe, nuée, frappe).
  Et (étape 71) la **Pluie de sang** : si le joueur est à **6 m ou plus** (toutes les 6 s), après 0,9 s de
  préparation (couloir au sol), **3 vagues de 5 orbes de sang** en éventail (70°), à 0,4 s d'intervalle ;
  il vise de nouveau à chaque vague et décale l'éventail une vague sur deux. 10 dégâts par orbe ; chacune
  qui touche le soigne de 3 PV.
  Et (étape 98, choix du 01/12/2026) :
  - l'**Appel des corbeaux** : après 0,8 s, il devient **intangible 3 s** (presque transparent) et fait
    venir **5 corbeaux** (ceux de la Crypte) autour de lui. Il les rappelle (toutes les 14 s au plus) quand
    il n'en reste **plus aucun**. Il le lance juste après s'être énervé.
  - le **Festin de sang** : s'il a perdu au moins 15 % de sa vie (toutes les 10 s au plus), il se
    **téléporte à côté d'un de ses corbeaux** et **se régénère de 20 PV par seconde**. Il ne s'arrête que
    quand sa **vie est pleine**, ou quand un **coup du joueur lui fait des dégâts** (« Festin interrompu ! » ;
    la brûlure dans le temps ne suffit pas, mais un étourdissement l'arrête aussi).
- Vaincu, ses corbeaux s'effondrent avec lui (étape 93).

### Deux boss par monde (étape 251, demande du 10/12/2026)
- Chaque monde a **deux boss** : la salle du boss (`Monde.type_boss`) en tire **un au hasard** dans sa liste
  `ennemis` (50/50, le même peut revenir deux fois de suite : choix par défaut, à revoir si Noé veut « jamais deux
  fois de suite »). La porte et le titre ne disent plus qui attend : « **Le boss** » + « Qui garde la sortie ? »
  (Ruines), « Qui règne sur la Crypte ? »... On découvre le boss en entrant (sa barre de vie dit son nom).
- Les 4 nouveaux boss ont été proposés le 10/12/2026 et validés tels quels (« Tous les boss sont incroyables »).

#### L'Écho des Ruines (Ruines, étape 251)
- Mage de pierre (mage KayKit repeint `mage_pierre_texture.png`, × 1,5), **1 450 PV**, combat **à distance** : il
  recule si le héros est à moins de 5 m, reste sur place jusqu'à 8 m.
- **Écho** : chaque Dalles levées et chaque Disque est **rejoué 1,5 s plus tard au même endroit** (dalles et disque
  bleu pâle, silhouette bleu pâle à l'endroit du lancer). Énervé (50 %) : **deux échos** (1,5 s et 3 s).
- **Dalles levées** (recharge 4,5 s) : 7 dalles en ligne vers le héros, 1,6 m d'écart, cercle de 0,9 m, 0,8 s
  d'annonce, 0,09 s entre deux dalles ; 18 dégâts chacune.
- **Disque ricochet** (recharge 7 s) : 9 m/s, **3 rebonds** sur les murs et piliers, traverse ce qu'il touche et peut
  retoucher après un rebond ; 14 dégâts.
- **Statues d'écho** : 3 statues autour de lui (5,5 m), **3 coups chacune** (chaque coup retire 1 point, les malus ne
  font rien) ; tant qu'elles tiennent, ses dalles et disques partent **aussi d'elles** (pas d'écho pour ceux des
  statues). Il n'en repose que quand **toutes** sont brisées (et pas avant 20 s).
- **Onde de pierre** (héros à 2,8 m ou moins) : 360°, 3,4 m, 12 dégâts, gros recul.
- **Cachette** (énervé) : s'il perd 6 % de sa vie en ~3 s (recharge 10 s), il prend la place de la statue la plus
  loin du héros (elle vole en éclats, sans rien rapporter).
- **Synergies** : un coup de **foudre** sur une statue → éclair vers les autres statues (1 point de moins chacune) et
  vers l'Écho (les dégâts du coup) ; la **Bourrasque** (toute attaque qui dissipe les projectiles) **renvoie** le disque
  vers lui, dégâts × 4 (coup du joueur : ses bonus comptent).

- **Étape 261 (demande du 11/12/2026)** : dégâts × 2 (`facteur_degats` 2,4 au lieu de 1,2). Attaques plus lisibles :
  toute la ligne des Dalles levées s'annonce d'un coup (cercles vides au bord lumineux, qui se remplissent l'un
  après l'autre), couleur orange ; trait de visée au sol (de lui et de chaque statue vers le héros) pendant la
  préparation des dalles et du disque ; disque plus gros, traînée bleue et marque au sol ; silhouette de l'écho
  plus opaque, avec un cercle au sol qui se remplit jusqu'à l'écho.
- **Étape 266 (demande du 11/12/2026)** : dégâts ÷ 2 (`facteur_degats` revenu à 1,2) ; les attaques restent lisibles.

#### La Dame aux Cierges (Crypte, étape 252)
- Dame en deuil (mage KayKit repeint `mage_cierges_texture.png`, × 1,45, sans chapeau ni bâton, un chandelier allumé
  à la main), **5 200 PV** (le Vampire : 5 616). Elle s'approche du héros (vitesse 2,6).
- **Salle sombre** : à son arrivée, soleil et lumière ambiante passent à **12 %** en 1,5 s (`ObscuriteSalle`), et
  reviennent à sa mort. **6 cierges** (`CiergeDame`, pas des ennemis : ni frappés, ni bloquants) en cercle à 6,5 m du
  centre du sol ; chacun allumé fait un **cercle de lumière de 3,2 m**.
- **Ténèbres** (malus, `tenebres.tres`) : hors de toute lumière, le héros le reçoit (vérifié 4 fois par seconde,
  après 3 s de répit au début) : **5 dégâts par seconde** (× sa difficulté), il dure 0,6 s après la sortie du noir.
- **Souffle glacé** (héros à 7 m ou moins, recharge 6 s) : cône de 7 m et 60°, 16 dégâts, Givre (Gelure) ; il
  **éteint** les cierges du cône.
- **Pluie de cire** (recharge 8 s) : 6 gouttes (9 énervée) : une sur le héros, une sur 2 cercles de lumière, les
  autres autour du héros ; cercle de 1,3 m, 1,2 s d'annonce, 14 dégâts ; puis une **flaque** de 6 s : malus **Cire
  collante** (vitesse × 0,5 tant qu'on marche dedans ; la roulade passe au-dessus).
- **Danse des flammes** (recharge 12 s, dès qu'il y a 2 cierges) : elle devient une flamme et fait **3 sauts** (4
  énervée) de cierge en cierge, à 13 m/s, 0,3 s posée sur chaque ; elle traverse le héros (contact : 18 dégâts, Feu)
  et laisse une **traînée de feu** (une flamme tous les 1,5 m depuis l'étape 268 (1,1 avant), 0,8 m de rayon, 4 s :
  une Brûlure toutes les 0,5 s).
  Chaque cierge atteint est **rallumé** (énervée : **éteint**, elle avale la flamme).
- **Coup de chandelier** (héros à 2,6 m ou moins) : 140°, 2,8 m, 22 dégâts.
- **Énervée** (50 %) : tous les cierges s'éteignent ; sa **lueur** (3,6 m autour d'elle) devient la seule lumière
  sûre ; attaques plus rapides.
- **Synergies** : chaque **Brûlure posée sur elle** (coup de feu) rallume le cierge éteint le plus proche du héros
  (1 par seconde au plus) ; **Mouillée** (eau) : toutes ses flaques et flammes s'éteignent (vapeur), et si elle
  danse, elle est **sonnée 2 s**.
- **Étape 268 (chutes d'images, demande du 11/12/2026)** : seuls les **2 cierges allumés les plus proches du héros**
  éclairent vraiment (une vraie lampe) ; les autres gardent leur cercle de lumière au sol (la règle des Ténèbres ne
  change pas). Le cercle au sol ne vacille plus (seule la flamme et sa lampe vacillent).

#### La Valseuse de givre (Glacier, étape 253)
- Patineuse de glace (voleur KayKit à capuche repeint `voleur_givre_texture.png`, × 1,35, sans armes), **3 900 PV**
  (le Loup-garou : 3 888). Elle s'approche du héros (vitesse 3,4).
- **Arabesque** (recharge 16 s) : elle glisse au centre du sol puis patine un **grand 8** (7 m × 3,5 m, le long du
  grand côté du sol) à 10 m/s ; contact 16 dégâts (Givre), une fois par boucle. Elle pose un **mur de glace**
  (`MurGlace`, 1,8 m de long, 1,8 m de haut) tous les 1,7 m, en travers de sa trace, sauf si un héros est tout près.
  Un mur dure **10 s**, bloque héros et projectiles (pas elle), se brise en **3 coups** (arme ou projectile du
  joueur) et **fond** au feu (coup de feu, zone de feu ou tornade de feu tout près).
- **Verglas** (recharge 10 s) : **3 plaques** de 2,4 m de rayon autour du héros (0,8 s d'annonce, 10 dégâts),
  qui durent **12 s** : malus **Verglas** (`Statut.adherence` 0,12 : le héros accélère et freine 8 fois moins vite,
  `Joueur._glisser()`). Elles fondent au feu.
- **Pluie de stalactites** (recharge 9 s) : **7 pics** (11 énervée) autour du héros, ombre de 1,2 m, 1,4 s
  d'annonce, 20 dégâts.
- **Galerie des glaces** (recharge 22 s, s'il n'y a plus de miroir) : **3 miroirs** (`MiroirGivre`, 3 coups chacun)
  en cercle à 6,5 m du centre. Tant qu'il en reste, **éclats** (recharge 4,5 s) : un éclat vers chaque miroir, qui
  **rebondit** vers le héros le plus proche (14 dégâts), plus un éclat direct. **Chaque miroir brisé la fait tomber :
  sonnée 2 s.**
- **Pirouette** (héros à 2,6 m ou moins) : 360°, 2,6 m, 20 dégâts, Givre.
- **Énervée** (50 %) : attaques plus rapides, arabesque plus rapide, **blizzard** : toutes les 8 s, 1 s d'annonce
  (flèche « Blizzard → » et neige), puis 2,5 s de vent qui pousse le héros à 3,6 m/s dans une des 4 directions.
- **Synergies** : **coup de feu** sur elle → sa glace (murs et verglas) fond dans 4,5 m autour du héros (1 fois
  par seconde au plus) ; **coup de vent** pendant l'arabesque → elle tombe, **sonnée 2 s** ; coup de vent quand
  elle est sur son propre verglas → recul × 2,5.

#### Le Serpent des braises (Volcan, étape 254)
- Formes simples (tête ronde à cornes, gueule de lave, collier de lave ; anneaux de roche ceinturés de lave).
  **7 200 PV** (le Roi des cendres : 6 720), vitesse 3,6. **Tête : dégâts × 2 ; corps : dégâts × 0,5** (un coup sur
  un anneau est transmis à la tête ; un coup large qui touche plusieurs anneaux ne compte qu'une fois).
- **Corps** : **10 anneaux** (`AnneauSerpent`, 1 m d'écart, de plus en plus fins) qui suivent la trace de la tête.
  On le traverse, mais il **brûle** au contact : 10 dégâts (Feu), une fois toutes les 0,7 s par cible ; pas en roulade.
- **Plongeon** (recharge 12 s, le 1er après 5 s) : une mare se forme là où il plonge ; il nage sous le sol ;
  la lave **bouillonne** sous le héros (cercle de 2,2 m) puis il **jaillit** (28 dégâts, Feu). Une mare reste.
- **Mares de lave** (`MareSerpent`, 12 s) : 1 Brûlure toutes les 0,5 s au héros qui est dedans (pas en roulade).
- **Anneau de feu** (recharge 16 s, héros à 10 m ou moins) : il rejoint un cercle de 3,6 m autour du héros
  (12 m/s), en fait le tour en **2,2 s** (contact 18 dégâts), puis tout l'intérieur **s'embrase** (26 dégâts).
  Il faut sortir avant, ou rouler par-dessus son corps.
- **Crachats de magma** (recharge 7 s, héros à 3 m ou plus) : **3 boules** (5 énervé) sur et autour du héros
  (cercles de 1,5 m, 16 dégâts), qui deviennent des mares.
- **Morsure** (héros à 2,6 m ou moins) : 100°, 2,8 m, 24 dégâts, Feu.
- **Énervé** (50 %) : attaques × 1,2 plus rapides, et il **se divise** : la moitié arrière de son corps devient le
  **Serpenteau** (`SerpenteauBraises`, 18 % des PV max du boss, 5 anneaux ; morsure 14, crachat 12 toutes les 7 s,
  mares de 8 s, contact 7). C'est une invocation : il s'effondre avec le boss.
- **Synergies** : **eau** : un coup d'eau du joueur sur une mare la **durcit** (obsidienne, ne brûle plus) ; Mouillé
  sur le serpent → les mares à 5 m autour de lui durcissent (1 fois par seconde au plus). S'il jaillit d'une mare
  durcie : **« Il se cogne ! »**, sonné 2,5 s. **Foudre** (coup du joueur) : un éclair court le long de tous ses
  anneaux hors du sol, **6 dégâts par anneau** (4 pour le Serpenteau), 1 fois par seconde au plus.

#### Vie des boss de monde (étape 255, demande du 11/12/2026)
- **+20 %** pour les 8 boss de monde : Boss des Ruines 1 866 (1 555, valeur de `boss.tscn` ; la vie est maintenant
  écrite dans `boss_ruines.tscn`), Écho des Ruines 1 740, Vampire 6 739, Dame aux Cierges 6 240, Loup-garou 4 666,
  Valseuse de givre 4 680, Roi des cendres 8 064, Serpent des braises 8 640. Les mini-boss ne changent pas.

### Ennemis
Les PV ci-dessous sont ceux de l'étape 123 (tous les PV des monstres doublés le 01/12/2026, puis +20 % le 02/12/2026, boss compris).

| Ennemi | PV | Comportement |
|---|---|---|
| **Ennemi de base** (rouge) | 96 | Fonce sur le joueur, coup de griffes annoncé au sol. |
| **Archer** (vert, fin) | 60 | Garde ses distances (recule sous 4,5 m **sans foncer dans un mur**, s'approche au-delà de 9 m **ou s'il ne te voit pas**). Tire une flèche (tige, pointe rouge, plumes) annoncée par une ligne rouge au sol, **seulement s'il te voit** (étape 79). Murs et piliers arrêtent les flèches ; une roulade les traverse. |
| **Élémentaire de feu / de foudre** (couleur de l'élément, brillant) | 120 | Corps à corps. **Immunisé** contre son élément (« Immunisé » s'affiche). Ses coups posent son élément **sur le joueur** (brûlure, ou charges de foudre puis étourdi). |
| **Mini-boss** | 1800 | Voir plus bas. |
- Les salles de combat mélangent les ennemis au hasard (l'ennemi de base reste le plus fréquent).

**Ennemis du Glacier** (étape 22) ; leur givre pose la **Gelure** sur le joueur (60 % de vitesse pendant 2 s) :
| Ennemi | PV | Comportement | Essence |
|---|---|---|---|
| **Loup des glaces** (corps allongé, gris clair) | 72 | Rapide ; à 4,5 m, il **bondit** de 4 m vers le joueur (couloir annoncé au sol). Après le bond, il reprend son souffle **1,6 s** (0,6 s avant l'étape 217, demande du 06/12/2026 : « ils attaquent trop rapidement ») : un bond toutes les **2,3 s** au plus (1,3 s avant). Vaut aussi pour les loups appelés par le loup alpha et le Loup-garou. | 2 |
| **Golem de glace** (gros bloc cyan) | 288 | Lent, ni interrompu par les coups ni presque repoussé ; **frappe le sol** tout autour de lui (2,8 m) et pose la Gelure. | 3 |
| **Esprit du blizzard** (mauve pâle, flottant) | 60 | Comme l'archer : garde ses distances et tire des **éclats de glace** qui posent la Gelure. | 2 |
- Salles du Glacier : loups (souvent), esprits, golems (plus rares).

**Ennemis de la Crypte** (étapes 49 à 52, choisis le 30/11/2026 ; PV avant le × 2 de la Crypte) :
| Ennemi | PV | Comportement | Essence |
|---|---|---|---|
| **Corbeau** (violet, ailes, vole à 1,5 m) | 48 | Vole vite (6,5 m/s), **au-dessus des piliers** (étape 74) ; à 5 m, il **s'immobilise** 0,6 s (couloir annoncé au sol), puis **pique** de 5,5 m (10 dégâts) ; il met ensuite **2 s** avant de repartir. | 2 |
| **Spectre** (bleu pâle, transparent, flotte) | 84 | Lent (2,8 m/s) ; **traverse les murs et les piliers**, sans jamais sortir de la salle (étape 74). Pendant la préparation de sa griffe (0,8 s, 14 dégâts), il est **intangible** : les coups et projectiles le traversent (« Intangible »). Il faut frapper juste après son attaque. À moitié repoussé. | 2 |
| **Nécromancien** (robe vert pâle) | 96 | N'attaque pas lui-même : **garde ses distances** (fuit à moins de 5 m, se rapproche au-delà de 9 m) et **relève des squelettes** (cercle vert pendant 1,4 s, toutes les 6 s, **2 au plus** à lui). Vaincu, **ses squelettes s'effondrent**. | 3 |
| **Squelette** (couleur d'os ; seulement relevé par le nécromancien) | 53 | Comme l'ennemi de base : coup d'épée (9 dégâts). PV renforcés comme ceux du monde ; pas d'Essence. | 0 |
- Salles de la Crypte (étape 52) : corbeaux (souvent), spectres, nécromanciens (plus rares).
- Le joueur peut porter des statuts : étourdi, il ne peut plus bouger, attaquer ni rouler.
- Avant de frapper, un ennemi **s'allume** et sa zone d'attaque apparaît au sol : le joueur peut esquiver.
- **Mort d'un ennemi** (étape 112, choix du 02/12/2026) : ses **projectiles encore en vol** (flèches, orbes de
  sang, boules...) et ses **effets au sol** (zones de M le Maudit, ondes de choc) **disparaissent** avec lui.
- **Apparition** (étape 78) : chaque ennemi (vagues, mini-boss, boss, créatures invoquées) « sort de terre »
  en **0,9 s** : un cercle de sa couleur se resserre au sol et son corps grandit. Pendant ce temps, il ne
  bouge pas, n'attaque pas et ne peut pas être touché. Les vagues apparaissent aux points situés à
  **au moins 5 m** du joueur (s'il y en a).
- **Se mettre à l'abri** (étape 87) : après chaque tir, l'**archer** et l'**esprit du blizzard** courent se
  cacher derrière le mur ou le pilier le plus proche (à moins de 6,5 m, d'où ils ne te voient plus, à plus de
  3 m de toi) et y restent **2,5 s** ; le **nécromancien** fait de même après avoir relevé ses squelettes
  (**3 s**). Sans abri possible, ils gardent leurs distances comme avant. Ils ressortent ensuite pour tirer.
- **Calcul de chemin** (étape 77) : chaque salle calcule à son arrivée la surface où l'on peut marcher
  (`CarteNavigation`) ; les ennemis qui marchent suivent un chemin qui contourne les piliers (recalculé
  4 fois par seconde). Spectres et corbeaux, qui passent à travers ou au-dessus, vont tout droit.
- Depuis l'étape 76 (choix du 01/12/2026), seuls les **gros coups** du joueur **interrompent** l'ennemi
  (étourdissement court) : l'**attaque chargée**, la **spéciale** et le **dernier coup du combo** (pour
  l'arme de jet : le 3e lancer). Les premiers coups du combo, les sorts, les orbes et les gouttes font leurs
  dégâts sans l'interrompre. Les boss et le golem ne sont jamais interrompus ; l'étourdissement de la
  foudre marche toujours.
- **Depuis l'étape 193** (demande du 05/12/2026) : **tout coup du joueur** (arme, sort, projectile, orbe,
  éclair...) qui touche un ennemi **pendant son attaque** (préparation ou frappe) l'**interrompt** (même
  court étourdissement). Les gros coups l'étourdissent toujours aussi hors attaque. Les dégâts dans le temps
  (brûlure...) n'interrompent pas. Toujours pas les **boss, mini-boss, M le Maudit** ni le **golem de glace**
  (choix du 05/12/2026 : il garde sa résistance).

### Direction artistique (étape 182, choix du 03/12/2026)
- **Style « toon » avec contour** (dessin animé) : la lumière en **aplats nets** (une partie éclairée,
  une partie à l'ombre, sans long dégradé, sans reflet brillant) et un **contour sombre** (presque noir,
  un peu violet, environ 2 pixels) autour des personnages, des murs et des obstacles. Pas de contour
  autour du sol, ni autour d'un ennemi transparent (spectre, vampire intangible).
- **Modèles 3D** : d'abord des modèles gratuits (licence CC0, pack « KayKit » de Kay Lousberg), puis ceux
  préparés par la personne dans Blender. Les formes simples (capsules) restent pour les créatures qui
  n'ont pas encore de modèle.
- **Le héros** (étape 183) : le Chevalier KayKit (épée à une main, bouclier rond, casque, cape). Il joue
  une animation par action : repos, marche/course (selon la vitesse), roulade, coup reçu, mort, sort, et un
  **geste** par coup (taille, balayage, estoc, tournoiement, lancer, écrasement), calé pour que le coup de
  l'animation tombe au moment où l'attaque touche. La lame de couleur (élément, charge) devient une
  **traînée lumineuse**, visible seulement pendant le coup et la charge. Avec l'arme de jet, il n'a rien
  en main (le pack n'a pas de shuriken).
- **Les ennemis** (étape 184, modèles KayKit provisoires) : ennemi de base = barbare (hache) ; archer =
  voleur à capuche (arbalète) ; squelette = squelette guerrier (épée) ; nécromancien = squelette mage
  (bâton) ; boss des Ruines = chef barbare géant (grande hache ; il pousse un cri de guerre pour appeler
  ses renforts) ; Champion des Ruines = squelette guerrier géant (épée et bouclier) ; Colosse d'os =
  squelette géant (hache) ; M le Maudit = mage géant (bâton). Les squelettes **sortent de terre** quand
  ils apparaissent et **s'effondrent en tas d'os** à leur mort. Les autres créatures (corbeau, spectre,
  élémentaires, Vampire) gardent leur forme simple en style toon, en attendant leurs modèles (Blender).
- **Les créatures du Glacier** (étape 197, choix du 05/12/2026) : **loup des glaces** = un loup à
  quatre pattes, pelage gris-bleu glacé, yeux bleus lumineux ; **loup alpha** (mini-boss) = le même loup,
  bien plus grand, pelage sombre, yeux ambre ; **golem de glace** = un robot de glace (bleu glace, blanc
  givré, bleu nuit), qui saute en apparaissant et garde sa résistance aux coups ; **esprit du blizzard**
  = un mage de glace (robe blanche et bleue, peau pâle, yeux et bâton de glace) ; **Loup-garou** (boss)
  = une bête **debout** (le barbare couvert de fourrure sombre, oreilles pointues, yeux jaunes), qui
  **hurle** (bras levés) pour appeler la meute. Les loups n'ont pas d'animation d'attaque : ils
  bondissent en courant.
- Lisibilité des ennemis avec un modèle : un **voile rouge** monte sur eux pendant qu'ils préparent leur
  coup (comme la couleur d'alerte des capsules), un voile de la couleur de leurs statuts, un **flash
  blanc** quand ils sont touchés ; un boss énervé **brille** de la couleur de sa colère.
- **Le décor des salles** (étape 185, pièces KayKit Dungeon et Halloween Bits) : sol en dalles de pierre
  de 2 m, murs en pierre de 3 m de haut au fond et sur les côtés, **muret bas** (1 m) pour le mur du bas
  de l'écran (il ne cache jamais le héros). Les objets décoratifs sont **le long des murs** (jamais devant
  une porte, au départ ni au centre de la salle) et ne bloquent rien ; seuls des os, plats, sont éparpillés
  au milieu (Crypte). Un monde = une palette de couleurs + ses objets : Ruines (pierre grise, herbes, terre,
  tonneaux, bannières rouges), Glacier (glace bleue, piliers et amas de cristaux, bannières bleues), Crypte
  (pierre violacée, ardoise, tombes, cercueils, crânes à bougies, bannières vertes), Volcan (étape 237 :
  basalte, dalles fissurées de lave, cristaux de magma, flaques de lave, rochers, braseros, fumerolles,
  obsidienne, cailloux ; kit à part `modeles/kaykit/volcan/pieces_volcan.glb`, fait en code par
  `outils/decor/construire_volcan.py`).
- **Piliers du Glacier (étape 233, demande du 07/12/2026)** : les obstacles carrés du Glacier étaient des amas de
  cristaux, pris pour du décor. Ce sont maintenant des **colonnes gelées pleines** (la colonne de pierre du kit,
  aux couleurs de glace), **1,4 fois plus hautes** que leur boîte (3,5 m, un peu plus que les murs), avec les
  **cristaux autour de leur pied** : on voit tout de suite que c'est un mur. Réglages `DecorMonde` :
  `facteur_hauteur_piliers`, `habillage_piliers`, `echelle_habillage_piliers`. Pas plus haut, pour ne pas trop
  cacher le héros quand il passe derrière.
- **Fontaine de soin (étape 233, demande du 07/12/2026 : « plus belle »)** : socle et bassin de pierre à 8 côtés
  (style toon) avec un rebord, eau verte qui brille en « respirant », **jet d'eau** au centre (gouttes qui
  montent et retombent), **étincelles de soin** qui s'élèvent, lueur verte au sol. Vide : eau grise, plus de
  jet ni d'étincelles. Construite en code (`niveaux/commun/fontaine.gd`).
- **L'ambiance lumineuse** (étape 186) : chaque monde a sa lumière. **Ruines** = fin d'après-midi (soleil
  doré et bas, longues ombres bleutées, brume chaude, poussière dorée ; **plein jour depuis l'étape 221**) ; **Glacier** = lumière froide et
  claire (ombres bleues, brume bleue, neige qui tombe) ; **Crypte** = clair de lune violet (brume au ras
  du sol, feux follets verts) ; **Volcan** (étape 237) = lumière orangée, ombres rouges, brume rouge sombre,
  halo fort sur la lave, **braises** qui montent (`niveaux/ambiances/braises.tscn`). Les flammes (torches, bougies, lanternes) **brillent** avec un halo qui
  vacille, et quelques-unes (3 ou 4 par salle, loin les unes des autres) **éclairent vraiment** autour
  d'elles : des îlots de lumière chaude dans une lumière froide. Les bords de l'écran sont doucement
  assombris (vignette teintée). Option « Lumières des torches » pour couper les vraies lumières.
- **Les menus : style « Grimoire »** (étape 187, choix du 03/12/2026 parmi 3 maquettes : Grimoire,
  Parchemin, Toon) : panneaux sombres (bleu nuit presque noir) à **bordure dorée**, titres en lettres
  gravées dorées (police Cinzel), texte couleur parchemin dans une écriture de livre ancien (Alegreya),
  boutons sombres à cadre doré (plus clair au survol, contour lumineux quand on les choisit à la manette).
  La couleur des éléments reste celle des cartes et des noms (feu orange, eau bleue...).
- **Les cartes de choix** (étape 188 ; montée de niveau, trésor, boutique, amélioration du sort) :
  cadre sombre à bordure dorée, **bandeau de la couleur** de l'élément en haut (deux moitiés pour une
  combinaison), catégorie en petites capitales de la même couleur, **médaillon rond** avec l'emoji,
  nom en lettres gravées, description, puis les lignes en plus (« Débloqué par », « Remplace », prix 💰).
  Elles **apparaissent l'une après l'autre** (fondu + elles grandissent), **grossissent un peu** et
  s'entourent d'une lueur de leur couleur quand on les survole (souris) ou qu'on les choisit au clavier
  ou à la manette, et un **reflet de lumière** les traverse. Au tactile : pas d'effet de survol, et on
  peut faire défiler la liste en glissant le doigt sur une carte (le toucher ne choisit que si le doigt
  n'a pas glissé). Carte éteinte (déjà achetée, pas assez d'or) : grisée.
- **Les listes en cartes** (étape 189) : chez la **Collectionneuse**, chaque chose à débloquer est une
  carte (ARME, SORT · FEU, OBJET · EAU...) avec son prix en 💎 Essence (grisée si pas assez),
  « Débloqué » en vert une fois achetée (elle fait alors une petite fête : elle gonfle et brille), et
  les « ??? » montrent l'exploit avec une **barre d'avancement**. Chez le **maître d'armes**, les coups
  et les sorts sont des cartes (les coups du combo et le sort de départ ont un cadre lumineux, ceux pas
  encore débloqués sont grisés). Dans le **menu Pause**, les améliorations et les objets sont de petites
  cartes à lire (emoji, nom, description).
- **L'interface en jeu** (étape 190) : en haut à gauche, une plaque : le **niveau** dans un médaillon
  doré entouré d'un **anneau violet** qui se remplit avec l'expérience (le médaillon brille à chaque
  niveau), la **barre de vie** rouge à bordure dorée (la vie perdue laisse une **traînée claire** qui
  descend un instant après ; un soin la fait briller en vert ; sous 30 % de vie, la bordure **bat** en
  rouge), puis l'**or** 🪙 et l'**Essence** 💎 (le nombre « saute » quand il augmente). En bas à droite
  (clavier, manette) : le **sort dans un médaillon** avec son emoji, une part sombre qui diminue pendant
  la recharge et les secondes restantes, un petit rond par utilisation, et un **anneau de lumière** quand
  il est de nouveau prêt (aussi sur le bouton du sort au tactile).
- **Les effets des sorts** (étape 191) : chaque sort lancé fait un **éclat** aux pieds du héros (un anneau
  de lumière qui s'élargit et des étincelles qui montent, de la couleur du sort). La **Boule de feu**
  brille d'un halo orange et laisse une **traînée de flammes** ; elle explose en **boule de flammes**
  (éclair blanc, flammes qui s'étalent, braises qui retombent, fumée sombre, une **onde** au sol jusqu'au
  bord de la zone touchée et une lueur orange). Le **Torrent** est une goutte allongée qui laisse des
  **gouttelettes** derrière elle et **éclabousse** en touchant (gouttes qui retombent, brume, onde bleue).
  La **Bourrasque** (et ses échos, plus légers) souffle des **traits de vent** qui filent jusqu'au bord
  du cône en se courbant, avec des bouffées de poussière. La **Surcharge** entoure le héros de **petits
  éclairs** qui crépitent, d'étincelles et d'une lueur violette qui bat à ses pieds, tant qu'elle dure.
  Les projectiles des ennemis gardent leur dessin.
- **Lumière plus douce** (étape 192, demande du 04/12/2026) : moins de halo (glow) dans les trois mondes,
  flammes des torches moins lumineuses (lumières −30 %, lueur des flammes et taches au sol plus discrètes).
- **Les coffres** (étape 194, demande du 05/12/2026) : de vrais coffres 3D (KayKit) en style toon, dont le
  couvercle **bascule vers l'arrière** à l'ouverture, avec un **jaillissement d'étincelles**. Tant qu'il est
  fermé, un coffre a une **lueur au sol** qui respire doucement et quelques étincelles qui montent.
  **Coffre au trésor** : bois brun cerclé de fer, lueur dorée discrète. **Trésor de Midas** : bien plus
  prestigieux : un coffre **plus grand**, **or et pourpre**, rempli de pièces, posé sur un **socle de
  marbre** à deux marches, entouré de **tas de pièces d'or**, sous un **rayon de lumière dorée**, avec une
  grande lueur et beaucoup d'étincelles ; il est **au milieu** des autres coffres de la salle (plus
  écartés). **Coffre de statistique** : argent et bleu nuit, lueur et étincelles bleutées.
- **Les Ruines en plein air** (étape 221, version A choisie le 06/12/2026, « comme le hub ») : le monde 1
  n'est plus un donjon mais des **ruines à ciel ouvert**, en plein jour. Le décor est posé tout seul sur
  chaque plan de salle (les 10 salles, l'arène du boss et les salles spéciales) :
  - le sol est une **prairie** (la même herbe que le hub, à perte de vue) : une **place pavée** au centre
    (là où sont le coffre, la fontaine, le marchand...), quelques autres **coins pavés**, des dalles
    cassées au bord (l'herbe pousse dans leurs creux), des **dalles perdues** dans l'herbe, des **chemins
    de pierres plates** de chaque porte jusqu'à la place, des touffes d'herbe ;
  - les **murs du fond et des côtés sont en ruine** : chaque pan a sa hauteur (jusqu'à moitié moins haut),
    des **pans effondrés** (1 m), des **colonnes** dans le mur (environ tous les 6 m, pas devant une porte),
    du **lierre** qui pend du haut des murs (un pan sur deux) ; le mur du bas de l'écran reste un **muret**
    bas ; les obstacles sont des **piliers ou des colonnes brisées** et des murets en ruine ;
  - **dehors**, une **forêt** derrière les murs du fond et des côtés (sapins verts, quelques sapins dorés et
    roux, arbres feuillus ronds), que l'on voit en haut de l'écran ; **jamais de grand arbre au sud** ni là
    où il cacherait une partie de la salle (vu de la caméra) : à la place, des buissons et des pierres ;
  - contre les murs, des **buissons**, des petits tas de pierres et des tronçons de colonne (plus de
    tonneaux ni de torches) ;
  - **lumière de jour** (comme le hub : soleil clair, ombres bleutées douces, brume légère), et des
    **feuilles qui tombent**. Le Glacier et la Crypte ne changent pas.
- **Coop en ligne (décidé le 07/12/2026 avec Noé, à faire)** : jusqu'à 3 joueurs (Noé, David, Nicolas),
  **chacun sur son appareil**, en ligne (une personne héberge la partie).
  - **Se retrouver** : l'hôte crée une partie et donne un **code** ; les autres rejoignent **son hub**, on se
    voit, puis on part ensemble.
  - **Expérience et niveaux communs** (l'équipe monte de niveau ensemble), mais chacun choisit **ses propres
    cartes** ; **le jeu continue** pendant les choix (pas de pause). **Or séparé** : chacun le sien.
  - **Coffres** : un coffre pour l'équipe, chacun choisit un trésor dans la même offre, **à tour de rôle**.
  - **Boutique** (Shopper, Marché noir...) : **des offres pour chacun**, payées avec son or.
  - **Portes** : **vote** (chacun se place devant une porte, la majorité l'emporte, l'hôte tranche en cas
    d'égalité).
  - **Mort** : le joueur **tombe à terre** ; un coéquipier reste quelques secondes à côté pour le **relever**.
    Si toute l'équipe est à terre : **partie perdue**.
  - **Difficulté** : un peu **plus d'ennemis** ET un peu **plus de vie** selon le nombre de joueurs.
    Réglé le 07/12/2026 (demande de Noé) : **+100 % de vie par joueur en plus** (× 2 à deux, × 3 à trois ;
    +50 % avant) et 1 ennemi de plus par vague (`Reseau.VIE_PAR_JOUEUR_EN_PLUS`).
  - **Progression permanente** (Essence, déblocages, maîtrise des armes) : **chacun la sienne**, gardée sur
    son appareil.
  - **Révisé le 07/12/2026 (après les premiers essais)** : les **portes** restent choisies par l'hôte seul
    (pas de vote) ; **un coffre par joueur** (pas de tour de rôle) ; **M le Maudit** apparaît aussi en coop ;
    les **ondes de choc** et autres effets des ennemis se voient **comme en solo** ; les ennemis font leurs
    **gestes d'attaque** ; **tous les bonus** doivent marcher en coop ; quand un joueur est **en pause** (menu
    ou choix de carte), **les ennemis s'arrêtent aussi** (remplace « le jeu continue pendant les choix »).
    Précisé après le 1er vrai test : **tout le monde est figé** (les autres joueurs ne peuvent plus bouger
    ni frapper), avec le message « En pause : <pseudo> ».
    Révisé le 07/12/2026 (3e essai) : une fois la salle FINIE, les choix (coffres, personnages, boutique)
    ne mettent plus personne en pause (le héros de celui qui choisit reste immobile) ; pendant un combat,
    montées de niveau et menu Pause figent toujours tout le monde. Les PORTAILS attendent que chaque joueur
    ait ouvert ses coffres et fermé ses menus (ils affichent « on attend : ... ») ; un joueur à terre n'est
    pas attendu. Un joueur à terre garde les niveaux gagnés et les choisit une fois relevé.
    Décidé le 07/12/2026 (4e essai) : tout ce qu'un joueur crée se VOIT chez les autres (Buddy, nuage de
    Kirin, Typhon, épée de Damoclès, tornades, zones, rayons, éclairs...). Les ORBES D'EAU sont communes :
    celui qui ramasse en profite (avec ses bonus), le nuage de Kirin n'aspire que celles de son joueur. Les
    ennemis visent et frappent les Buddy comme en solo. Zones et auras sont visibles mais n'agissent que pour
    leur joueur ; les sorts « aux alliés » (Fouet de l'Osa) profitent aussi aux autres joueurs.
    Décidé le 08/12/2026 : le PARIEUR, c'est UN pari pour l'équipe : le premier qui lui parle joue pour tout
    le monde (les autres voient « joue avec ... ») ; ses mini-boss apparaissent chez tous et se combattent
    ensemble ; TOUS les trésors gagnés (au jeu, ou après avoir vaincu les mini-boss) vont à CHAQUE joueur.

---

## À décider
- Ce qu'on trouvera dans le hub plus tard (personnages, améliorations, choix de l'arme…).
- D'autres facteurs d'évolution des armes (en plus de l'utilisation) : plus tard.
- Sujets reportés au peaufinage (réactions entre éléments, autres bonus, équilibrage…) :
  voir `docs/PEAUFINAGE.md`.
