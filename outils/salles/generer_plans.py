# Génère les plans de salle (niveaux/salles/*.tscn) à partir d'une courte description :
# - le sol : un ou plusieurs rectangles (le 1er = le sol principal « Sol/Forme » + « Sol/Collision » ;
#   les autres = « Forme2 »/« Collision2 »..., sans se chevaucher) ;
# - les murs sont CALCULÉS tout autour du sol (des boîtes de 1 m d'épaisseur, 2 m de haut) :
#   on découpe le sol en cases de 1 m, et chaque bord de case qui touche le vide reçoit un mur ;
# - les obstacles (piliers, murets), le point de départ, les points d'apparition, les portes.
# Le décor du monde (ConstructeurDecor) habille ensuite ces boîtes avec les pièces des kits.
# Usage : python3 outils/salles/generer_plans.py <dossier du projet> [--apercu <dossier>]
# (l'aperçu dessine chaque plan vu de dessus dans une image PNG, pour vérifier).
import os
import random
import re
import sys

PROJET = sys.argv[1]
APERCU = sys.argv[sys.argv.index('--apercu') + 1] if '--apercu' in sys.argv else None
DOSSIER = os.path.join(PROJET, 'niveaux', 'salles')
UID_SCRIPT_SALLE = 'uid://dje0utqldqisj'
EPAISSEUR = 1.0
HAUTEUR_MUR = 2.0


def nouvel_uid():
    # Format de Godot : base 34 (lettres a à y, puis chiffres 0 à 8), entier aléatoire de 63 bits.
    chiffres = 'abcdefghijklmnopqrstuvwxy012345678'
    n = random.getrandbits(63)
    texte = ''
    while True:
        texte = chiffres[n % 34] + texte
        n //= 34
        if n == 0:
            break
    return 'uid://' + texte


def uid_existant(chemin):
    # On garde l'uid d'un plan déjà généré (sinon les fichiers qui l'utilisent ne le trouvent plus).
    if os.path.exists(chemin):
        premiere = open(chemin, encoding='utf-8').readline()
        trouve = re.search(r'uid="(uid://[a-y0-8]+)"', premiere)
        if trouve:
            return trouve.group(1)
    return nouvel_uid()


# --- Les murs autour du sol ------------------------------------------------------------

def cases_du_sol(sols):
    cases = set()
    for (x0, z0, x1, z1) in sols:
        for i in range(x0, x1):
            for j in range(z0, z1):
                cases.add((i, j))
    return cases


def segments(cases):
    # Les bords entre une case du sol et le vide, regroupés en segments droits.
    # Chaque segment : (côté, ligne, début, fin). Côté : 'N' (le vide est au nord, z plus petit),
    # 'S', 'O' (ouest, x plus petit), 'E'.
    bords = {}
    for (i, j) in cases:
        if (i, j - 1) not in cases:
            bords.setdefault(('N', j), []).append(i)
        if (i, j + 1) not in cases:
            bords.setdefault(('S', j + 1), []).append(i)
        if (i - 1, j) not in cases:
            bords.setdefault(('O', i), []).append(j)
        if (i + 1, j) not in cases:
            bords.setdefault(('E', i + 1), []).append(j)
    resultat = []
    for (cote, ligne), positions in bords.items():
        positions.sort()
        debut = positions[0]
        precedent = debut
        for p in positions[1:] + [None]:
            if p is None or p != precedent + 1:
                resultat.append((cote, ligne, debut, precedent + 1))
                debut = p
            precedent = p if p is not None else precedent
    return resultat


def murs(cases):
    # Une boîte par segment, à l'extérieur du sol. Les murs nord et sud sont prolongés de
    # l'épaisseur aux coins « saillants » (pour fermer les coins).
    boites = []
    for (cote, ligne, a, b) in segments(cases):
        if cote in ('N', 'S'):
            rangee = ligne if cote == 'N' else ligne - 1   # la rangée de cases du sol
            gauche = a - (EPAISSEUR if (a - 1, rangee) not in cases else 0.0)
            droite = b + (EPAISSEUR if (b, rangee) not in cases else 0.0)
            z = ligne - EPAISSEUR / 2.0 if cote == 'N' else ligne + EPAISSEUR / 2.0
            boites.append(((gauche + droite) / 2.0, z, droite - gauche, EPAISSEUR))
        else:
            x = ligne - EPAISSEUR / 2.0 if cote == 'O' else ligne + EPAISSEUR / 2.0
            boites.append((x, (a + b) / 2.0, EPAISSEUR, b - a))
    # Toujours dans le même ordre (fichiers stables d'une génération à l'autre).
    boites.sort(key=lambda m: (round(m[1], 2), round(m[0], 2)))
    return boites


# --- Écriture du fichier .tscn -----------------------------------------------------------

def nombre(v):
    return ('%g' % v) if v != int(v) else ('%d' % v if abs(v) >= 1 or v == 0 else '%g' % v)


def vec(*valeurs):
    return ', '.join(nombre(float(v)) for v in valeurs)


def transform(x, y, z):
    return 'Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %s)' % vec(x, y, z)


def ecrire(plan):
    chemin = os.path.join(DOSSIER, plan['nom'] + '.tscn')
    uid = uid_existant(chemin)
    cases = cases_du_sol(plan['sols'])
    les_murs = murs(cases)
    # Les formes (une boîte et sa collision par taille différente), par catégorie.
    formes = {}

    def forme(categorie, taille):
        cle = (categorie, taille)
        if cle not in formes:
            formes[cle] = '%s_%d' % (categorie, len(formes) + 1)
        return formes[cle]

    sols = []
    for (x0, z0, x1, z1) in plan['sols']:
        sols.append(((x0 + x1) / 2.0, (z0 + z1) / 2.0, forme('sol', (x1 - x0, 1.0, z1 - z0))))
    boites_murs = [(x, z, forme('mur', (lx, HAUTEUR_MUR, lz))) for (x, z, lx, lz) in les_murs]
    obstacles = [(x, z, h, forme('obstacle', (lx, h, lz))) for (x, z, lx, lz, h) in plan['obstacles']]

    lignes = ['[gd_scene format=3 uid="%s"]' % uid, '',
              '[ext_resource type="Script" uid="%s" path="res://niveaux/commun/salle.gd" id="1_salle"]'
              % UID_SCRIPT_SALLE, '']
    couleurs = {'sol': '0.42, 0.38, 0.3', 'mur': '0.55, 0.53, 0.5', 'obstacle': '0.4, 0.38, 0.42'}
    for categorie, couleur in couleurs.items():
        lignes += ['[sub_resource type="StandardMaterial3D" id="Materiau_%s"]' % categorie,
                   'albedo_color = Color(%s, 1)' % couleur, '']
    for (categorie, taille), nom in formes.items():
        lignes += ['[sub_resource type="BoxMesh" id="Boite_%s"]' % nom,
                   'material = SubResource("Materiau_%s")' % categorie,
                   'size = Vector3(%s)' % vec(*taille), '',
                   '[sub_resource type="BoxShape3D" id="Collision_%s"]' % nom,
                   'size = Vector3(%s)' % vec(*taille), '']
    lignes += ['[node name="Salle" type="Node3D" node_paths=PackedStringArray('
               '"point_depart", "points_apparition", "points_portes")]',
               'script = ExtResource("1_salle")',
               'point_depart = NodePath("PointDepart")',
               'points_apparition = NodePath("PointsApparition")',
               'points_portes = NodePath("PointsPortes")', '',
               '[node name="Sol" type="StaticBody3D" parent="."]',
               'transform = %s' % transform(0, -0.5, 0), '']
    for n, (x, z, nom) in enumerate(sols):
        suffixe = '' if n == 0 else str(n + 1)
        lignes += ['[node name="Forme%s" type="MeshInstance3D" parent="Sol"]' % suffixe,
                   'transform = %s' % transform(x, 0, z),
                   'mesh = SubResource("Boite_%s")' % nom, '',
                   '[node name="Collision%s" type="CollisionShape3D" parent="Sol"]' % suffixe,
                   'transform = %s' % transform(x, 0, z),
                   'shape = SubResource("Collision_%s")' % nom, '']
    lignes += ['[node name="Murs" type="Node3D" parent="."]', '']
    for n, (x, z, nom) in enumerate(boites_murs):
        parent = 'Murs/Mur%d' % (n + 1)
        lignes += ['[node name="Mur%d" type="StaticBody3D" parent="Murs"]' % (n + 1),
                   'transform = %s' % transform(x, HAUTEUR_MUR / 2.0, z), '',
                   '[node name="Forme" type="MeshInstance3D" parent="%s"]' % parent,
                   'mesh = SubResource("Boite_%s")' % nom, '',
                   '[node name="Collision" type="CollisionShape3D" parent="%s"]' % parent,
                   'shape = SubResource("Collision_%s")' % nom, '']
    lignes += ['[node name="Obstacles" type="Node3D" parent="."]', '']
    for n, (x, z, h, nom) in enumerate(obstacles):
        parent = 'Obstacles/Obstacle%d' % (n + 1)
        lignes += ['[node name="Obstacle%d" type="StaticBody3D" parent="Obstacles"]' % (n + 1),
                   'transform = %s' % transform(x, h / 2.0, z), '',
                   '[node name="Forme" type="MeshInstance3D" parent="%s"]' % parent,
                   'mesh = SubResource("Boite_%s")' % nom, '',
                   '[node name="Collision" type="CollisionShape3D" parent="%s"]' % parent,
                   'shape = SubResource("Collision_%s")' % nom, '']
    x, z = plan['depart']
    lignes += ['[node name="PointDepart" type="Marker3D" parent="."]',
               'transform = %s' % transform(x, 0, z), '',
               '[node name="PointsApparition" type="Node3D" parent="."]', '']
    for n, (x, z) in enumerate(plan['apparitions']):
        lignes += ['[node name="Point%d" type="Marker3D" parent="PointsApparition"]' % (n + 1),
                   'transform = %s' % transform(x, 0, z), '']
    lignes += ['[node name="PointsPortes" type="Node3D" parent="."]', '']
    for n, (x, z) in enumerate(plan['portes']):
        lignes += ['[node name="Porte%d" type="Marker3D" parent="PointsPortes"]' % (n + 1),
                   'transform = %s' % transform(x, 0, z), '']
    open(chemin, 'w', encoding='utf-8').write('\n'.join(lignes).rstrip('\n') + '\n')
    print('%-28s %s  (%d murs, %d obstacles)' % (plan['nom'], uid, len(les_murs), len(obstacles)))
    verifier(plan, cases)
    if APERCU:
        dessiner(plan, cases, les_murs)
    return uid


def verifier(plan, cases):
    # Les repères doivent être sur le sol, hors des obstacles ; le centre (2,5 m) reste libre.
    def sur_le_sol(x, z):
        return (int(x // 1), int(z // 1)) in cases

    def dans_obstacle(x, z, marge):
        for (ox, oz, lx, lz, _h) in plan['obstacles']:
            if abs(x - ox) < lx / 2 + marge and abs(z - oz) < lz / 2 + marge:
                return True
        return False

    reperes = [('départ', plan['depart'])] + [('apparition', p) for p in plan['apparitions']] \
        + [('porte', p) for p in plan['portes']]
    for nom, (x, z) in reperes:
        if not sur_le_sol(x, z) or dans_obstacle(x, z, 0.8):
            raise SystemExit('%s : repère « %s » (%g, %g) mal placé' % (plan['nom'], nom, x, z))
    x0, z0, x1, z1 = plan['sols'][0]
    cx, cz = (x0 + x1) / 2.0, (z0 + z1) / 2.0
    if dans_obstacle(cx, cz, plan.get('centre_libre', 2.5)):
        raise SystemExit('%s : un obstacle encombre le centre' % plan['nom'])
    # Les coffres d'une salle au trésor (partie.gd) : jusqu'à 3, écartés de 3 m, 3,5 m au sud
    # du milieu des portes. Ils doivent tenir sur le sol, hors des obstacles.
    mx = sum(p[0] for p in plan['portes']) / len(plan['portes'])
    mz = sum(p[1] for p in plan['portes']) / len(plan['portes'])
    for dx in (-3.0, -1.5, 0.0, 1.5, 3.0):
        x, z = mx + dx, mz + 3.5
        if not sur_le_sol(x, z) or dans_obstacle(x, z, 0.9):
            raise SystemExit('%s : pas de place pour un coffre en (%g, %g)' % (plan['nom'], x, z))


def dessiner(plan, cases, les_murs):
    from PIL import Image, ImageDraw
    xs = [c[0] for c in cases]
    zs = [c[1] for c in cases]
    minx, minz = min(xs) - 2, min(zs) - 2
    maxx, maxz = max(xs) + 3, max(zs) + 3
    echelle = 16
    image = Image.new('RGB', ((maxx - minx) * echelle, (maxz - minz) * echelle), (25, 25, 35))
    d = ImageDraw.Draw(image)

    def p(x, z):
        return ((x - minx) * echelle, (z - minz) * echelle)

    def boite(x, z, lx, lz, couleur):
        a = p(x - lx / 2, z - lz / 2)
        b = p(x + lx / 2, z + lz / 2)
        d.rectangle([a, b], fill=couleur, outline=(0, 0, 0))

    for n, (x0, z0, x1, z1) in enumerate(plan['sols']):
        d.rectangle([p(x0, z0), p(x1, z1)], fill=(120, 110, 90) if n == 0 else (100, 110, 90))
    for (x, z, lx, lz) in les_murs:
        boite(x, z, lx, lz, (170, 165, 160))
    for (x, z, lx, lz, _h) in plan['obstacles']:
        boite(x, z, lx, lz, (90, 80, 110))
    for (x, z) in plan['apparitions']:
        d.ellipse([p(x - 0.4, z - 0.4), p(x + 0.4, z + 0.4)], fill=(220, 60, 60))
    for (x, z) in plan['portes']:
        d.ellipse([p(x - 0.6, z - 0.6), p(x + 0.6, z + 0.6)], fill=(80, 160, 255))
    x, z = plan['depart']
    d.ellipse([p(x - 0.5, z - 0.5), p(x + 0.5, z + 0.5)], fill=(80, 230, 120))
    os.makedirs(APERCU, exist_ok=True)
    image.save(os.path.join(APERCU, plan['nom'] + '.png'))


# --- Les plans ------------------------------------------------------------------------------
# x vers la droite, z vers le bas de l'écran (le sud). Le joueur entre au sud, les portes sont
# au nord. Sol : (x0, z0, x1, z1) en mètres entiers. Obstacle : (x, z, largeur, profondeur, hauteur).
# Le centre du sol principal reste libre (coffres, personnages, course des mini-boss).

PLANS = [
    {   # 1. La cour : un grand carré, quatre piliers autour d'une place, deux murets sur les côtés.
        'nom': 'salle_cour',
        'sols': [(-10, -10, 10, 10)],
        'obstacles': [(-5.5, -5.5, 1.6, 1.6, 2.5), (5.5, -5.5, 1.6, 1.6, 2.5),
                      (-5.5, 5.5, 1.6, 1.6, 2.5), (5.5, 5.5, 1.6, 1.6, 2.5),
                      (-8.5, 0, 1, 4, 1.2), (8.5, 0, 1, 4, 1.2)],
        'depart': (0, 8.5),
        'apparitions': [(-7.5, -8), (7.5, -8), (0, -7.5), (-7.5, 3.2), (7.5, 3.2), (-3, -3), (3, -3)],
        'portes': [(-3.5, -8.5), (3.5, -8.5)],
    },
    {   # 2. La galerie : une salle large et basse, avec deux rangées de colonnes.
        'nom': 'salle_galerie',
        'sols': [(-13, -7, 13, 7)],
        'obstacles': [(-9.5, -3, 1.2, 1.2, 2.5), (-5, -3, 1.2, 1.2, 2.5), (5, -3, 1.2, 1.2, 2.5),
                      (9.5, -3, 1.2, 1.2, 2.5), (-9.5, 3, 1.2, 1.2, 2.5), (-5, 3, 1.2, 1.2, 2.5),
                      (5, 3, 1.2, 1.2, 2.5), (9.5, 3, 1.2, 1.2, 2.5)],
        'depart': (0, 5.5),
        'apparitions': [(-11.5, -5.5), (11.5, -5.5), (-11.5, 5), (11.5, 5), (0, -5.5), (-7.2, 0),
                        (7.2, 0)],
        'portes': [(-3.5, -5.5), (3.5, -5.5)],
    },
    {   # 3. La croix : un carré aux quatre coins rentrés (une croix aux bras très larges).
        'nom': 'salle_croix',
        'sols': [(-10, -7, 10, 7), (-7, -10, 7, -7), (-7, 7, 7, 10)],
        'obstacles': [(-4.5, -4, 1.2, 1.2, 2.5), (4.5, -4, 1.2, 1.2, 2.5),
                      (-4.5, 4, 1.2, 1.2, 2.5), (4.5, 4, 1.2, 1.2, 2.5)],
        'depart': (0, 8.5),
        'apparitions': [(-8.5, -5.5), (8.5, -5.5), (-8.5, 5), (8.5, 5), (0, -8.5), (-6, 0), (6, 0)],
        'portes': [(-3.5, -8.5), (3.5, -8.5)],
    },
    {   # 4. Les alcôves : un rectangle, avec une niche de chaque côté (les ennemis en sortent).
        'nom': 'salle_alcoves',
        'sols': [(-11, -8, 11, 8), (-14, -3, -11, 3), (11, -3, 14, 3)],
        'obstacles': [(-6, -4, 1.5, 1.5, 2.5), (6, -4, 1.5, 1.5, 2.5),
                      (-6, 3.5, 4, 1, 1.2), (6, 3.5, 4, 1, 1.2)],
        'depart': (0, 6.5),
        'apparitions': [(-12.5, 0), (12.5, 0), (-9, -6.5), (9, -6.5), (0, -6.5), (-9.5, 6),
                        (9.5, 6)],
        'portes': [(-3.5, -6.5), (3.5, -6.5)],
    },
    {   # 5. L'équerre : un grand carré prolongé à droite (une forme en L très douce).
        'nom': 'salle_equerre',
        'sols': [(-11, -9, 6, 9), (6, -3, 12, 9)],
        'obstacles': [(-7.5, -3.5, 1.5, 1.5, 2.5), (8.5, 3.5, 1.2, 1.2, 2.5),
                      (-6.5, 4.5, 4, 1, 1.2), (3.5, -5.5, 1, 3, 1.2)],
        'depart': (-2.5, 7.5),
        'apparitions': [(-9.5, -7.5), (4.8, -8), (10.5, -1.5), (10.5, 7.5), (-9.5, 1.5),
                        (-2.5, -7.5), (3, 2)],
        'portes': [(-6, -7.5), (0.5, -7.5)],
    },
    {   # 6. Les quatre murets : un carré, quatre abris en coin autour d'une place centrale.
        'nom': 'salle_murets',
        'sols': [(-11, -11, 11, 11)],
        'obstacles': [(-6.5, -4.5, 4, 1, 1.2), (-4.5, -6.5, 1, 4, 1.2),
                      (6.5, -4.5, 4, 1, 1.2), (4.5, -6.5, 1, 4, 1.2),
                      (-6.5, 4.5, 4, 1, 1.2), (-4.5, 6.5, 1, 4, 1.2),
                      (6.5, 4.5, 4, 1, 1.2), (4.5, 6.5, 1, 4, 1.2)],
        'depart': (0, 9.5),
        'apparitions': [(-9, -9), (9, -9), (-9, 9), (9, 9), (0, -9), (-9, 0), (9, 0)],
        'portes': [(-2.5, -9.5), (2.5, -9.5)],
    },
    {   # 7. La nef : une salle haute et étroite (bien pour un téléphone tenu debout), avec des
        #    piliers de chaque côté.
        'nom': 'salle_nef',
        'sols': [(-7, -13, 7, 13)],
        'obstacles': [(-4.5, -8, 1.2, 1.2, 2.5), (4.5, -8, 1.2, 1.2, 2.5), (-4.5, -3, 1.2, 1.2, 2.5),
                      (4.5, -3, 1.2, 1.2, 2.5), (-4.5, 3, 1.2, 1.2, 2.5), (4.5, 3, 1.2, 1.2, 2.5),
                      (-4.5, 8, 1.2, 1.2, 2.5), (4.5, 8, 1.2, 1.2, 2.5)],
        'depart': (0, 11.5),
        'apparitions': [(-5.5, -11), (5.5, -11), (0, -9), (-5.5, -0.5), (5.5, -0.5), (0, -4.5),
                        (-5.5, 5.5), (5.5, 5.5)],
        'portes': [(-2.5, -11.5), (2.5, -11.5)],
        'centre_libre': 2.5,
    },
    {   # 8. L'éboulis : des blocs de pierre tombés çà et là, sans ordre.
        'nom': 'salle_eboulis',
        'sols': [(-11, -9, 11, 9)],
        'obstacles': [(-7, -4.5, 2, 1.5, 1.5), (-2.5, -6, 1, 1, 2.5), (6.5, -3.5, 1.5, 2.5, 2),
                      (8, 4, 1, 1, 2.5), (-7.5, 3.5, 3, 1, 1.2), (3.5, 5, 1.2, 1.2, 1.8)],
        'depart': (0, 7.5),
        'apparitions': [(-9.5, -7.5), (9.5, -7.5), (1, -5.5), (9.5, 0), (-9.5, 0), (-9.5, 7),
                        (-3.5, -1.5), (4, 0.5)],
        'portes': [(-5, -7.5), (2.5, -7.5)],
    },
    {   # 9. Le T : une large galerie au nord (les portes), et la salle où l'on entre au sud.
        'nom': 'salle_t',
        'sols': [(-12, -11, 12, -3), (-7, -3, 7, 10)],
        'obstacles': [(-5.5, -7, 1.2, 1.2, 2.5), (5.5, -7, 1.2, 1.2, 2.5),
                      (-4.5, 4, 1, 3, 1.2), (4.5, 4, 1, 3, 1.2)],
        'depart': (0, 8.5),
        'apparitions': [(-10.5, -9.5), (10.5, -9.5), (-10.5, -4.5), (10.5, -4.5), (0, -9.5),
                        (-5.5, -1), (5.5, -1)],
        'portes': [(-3.5, -9.5), (3.5, -9.5)],
    },
    {   # 10. Le vestibule : on entre par un couloir large, qui s'ouvre sur une grande salle.
        'nom': 'salle_vestibule',
        'sols': [(-10, -10, 10, 4), (-5, 4, 5, 10)],
        'obstacles': [(-6, -6.5, 1.5, 1.5, 2.5), (6, -6.5, 1.5, 1.5, 2.5),
                      (-6.5, 0.5, 1.5, 1.5, 2.5), (6.5, 0.5, 1.5, 1.5, 2.5)],
        'depart': (0, 8.5),
        'apparitions': [(-8.5, -8.5), (8.5, -8.5), (0, -8.5), (-8.5, 2.5), (8.5, 2.5), (-3.5, -4.5),
                        (3.5, -4.5)],
        'portes': [(-3.5, -8.5), (3.5, -8.5)],
    },
    {   # Salle de boss : la grande cour (très aérée, piliers seulement près des murs).
        'nom': 'arene_boss_cour',
        'sols': [(-14, -13, 14, 13)],
        'obstacles': [(-11, -9.5, 2, 2, 2.5), (11, -9.5, 2, 2, 2.5),
                      (-11, 9.5, 2, 2, 2.5), (11, 9.5, 2, 2, 2.5)],
        'depart': (0, 10),
        'apparitions': [(0, -6), (-8, -8), (8, -8), (-10, 0), (10, 0)],
        'portes': [(0, -10)],
        'centre_libre': 6,
    },
    {   # Salle de boss : la grande croix (coins rentrés, rien au milieu).
        'nom': 'arene_boss_croix',
        'sols': [(-13, -10, 13, 10), (-10, -13, 10, -10), (-10, 10, 10, 13)],
        'obstacles': [(-11, -8, 1.5, 1.5, 2.5), (11, -8, 1.5, 1.5, 2.5),
                      (-11, 8, 1.5, 1.5, 2.5), (11, 8, 1.5, 1.5, 2.5)],
        'depart': (0, 11),
        'apparitions': [(0, -6), (-8, -8), (8, -8), (-10, 0), (10, 0)],
        'portes': [(0, -11)],
        'centre_libre': 6,
    },
    {   # L'antichambre (étape 250) : une petite salle sans ennemis, avant le donjon. Para et Doxe
        # sont au milieu (acteurs/pnj/antichambre.tscn), la porte vers le donjon juste derrière eux.
        'nom': 'antichambre',
        'sols': [(-6, -5, 6, 5)],
        'obstacles': [],
        'depart': (0, 3.5),
        'apparitions': [(-4.5, -3.5), (4.5, -3.5), (-4.5, 3), (4.5, 3)],
        'portes': [(0, -3.5)],
    },
]

if __name__ == '__main__':
    for plan in PLANS:
        ecrire(plan)
