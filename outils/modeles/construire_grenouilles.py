# Construit les 3 grenouilles de Buddy (étape 265, demande du 11/12/2026) : quand le héros porte
# la tenue « Ninja de l'ombre », Buddy est une grenouille, une par niveau :
#   - grenouille_verte.glb  : niveau 1, une grenouille verte toute simple ;
#   - grenouille_orange.glb : niveau 2, orange, avec un grand shuriken sur le dos (tenu par une
#     sangle en bandoulière) ;
#   - grenouille_rouge.glb  : niveau 3, rouge, avec une écharpe bleue nouée au cou et deux katanas
#     croisés dans le dos.
# Tout est fait ici en code (aucun téléchargement) : on garde le SQUELETTE et les ANIMATIONS du
# chevalier KayKit (modeles/kaykit/chevalier.glb, licence CC0), et on remplace ses formes par
# celles de la grenouille. Chaque morceau (tête, yeux, ventre, bras, pattes...) est « collé » à
# un os (poids 1, ou un mélange de deux os pour le ventre) : la grenouille marche, frappe et
# saute avec les mêmes animations que Buddy.
# Les formes sont dessinées dans la pose de repos du chevalier (bras à l'horizontale, en « T »),
# en mètres du fichier (le chevalier mesure 2,3 : la fiche du modèle le réduit) ; le visage
# regarde vers +Z, la gauche du personnage est vers +X.
# Les couleurs sont celles des matériaux (pas d'image) ; le jeu les passe en style toon.
# Usage : python3 outils/modeles/construire_grenouilles.py <dossier du projet> [--apercu <dossier>]
import copy
import math
import os
import struct
import sys

import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, '..', 'decor'))
from lire_glb import lire  # noqa: E402
from preparer_modele import ecrire_glb, preparer  # noqa: E402


def lineaire(srgb):
    # Les couleurs des matériaux glTF sont « linéaires » : on convertit depuis le sRGB.
    c = np.array(srgb)
    return [float(x) for x in np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)]


def rotation(axe, angle):
    """Matrice 3 × 3 qui tourne de « angle » (radians) autour de l'axe 'x', 'y' ou 'z'."""
    c, s = math.cos(angle), math.sin(angle)
    if axe == 'x':
        return np.array([[1, 0, 0], [0, c, -s], [0, s, c]], float)
    if axe == 'y':
        return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], float)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]], float)


def vers(direction):
    """Matrice qui tourne l'axe +Y vers « direction » (pour orienter une forme)."""
    d = np.array(direction, float)
    d /= np.linalg.norm(d)
    y = np.array([0.0, 1.0, 0.0])
    v = np.cross(y, d)
    c = float(np.dot(y, d))
    if np.linalg.norm(v) < 1e-9:
        return np.eye(3) if c > 0 else rotation('x', math.pi)
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + k + k @ k * (1.0 / (1.0 + c))


# --- Formes de base : (positions, normales, triangles) ---------------------------------------

def ellipsoide(centre, rayons, tourner=None, cotes=18, etages=12):
    """Une boule étirée (rayons x, y, z), tournée par la matrice « tourner »."""
    r = np.array(rayons, float)
    pos, nor = [], []
    for i in range(etages + 1):
        phi = math.pi * i / etages
        for j in range(cotes + 1):
            th = 2 * math.pi * j / cotes
            u = np.array([math.sin(phi) * math.cos(th), math.cos(phi), math.sin(phi) * math.sin(th)])
            pos.append(u * r)
            n = u / r
            nor.append(n / np.linalg.norm(n))
    tri = []
    for i in range(etages):
        for j in range(cotes):
            a = i * (cotes + 1) + j
            b = a + cotes + 1
            tri += [[a, a + 1, b], [a + 1, b + 1, b]]
    return _placer(np.array(pos), np.array(nor), np.array(tri), centre, tourner)


def tube(chemin, rayons, cotes=14, aplatir=(1.0, 1.0)):
    """Un tube qui suit un chemin (liste de points), avec un rayon par point (bouts ouverts :
    on les cache avec une boule). aplatir = (largeur, épaisseur) de la section."""
    chemin = np.array(chemin, float)
    n = len(chemin)
    pos, nor = [], []
    for i in range(n):
        t = chemin[min(i + 1, n - 1)] - chemin[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        haut = np.array([0.0, 1.0, 0.0]) if abs(t[1]) < 0.9 else np.array([1.0, 0.0, 0.0])
        a = np.cross(t, haut)
        a /= np.linalg.norm(a)
        b = np.cross(t, a)
        for k in range(cotes + 1):
            ang = 2 * math.pi * k / cotes
            ca, sa = math.cos(ang), math.sin(ang)
            pos.append(chemin[i] + rayons[i] * (ca * a * aplatir[0] + sa * b * aplatir[1]))
            nn = ca * a / aplatir[0] + sa * b / aplatir[1]
            nor.append(nn / np.linalg.norm(nn))
    tri = []
    for i in range(n - 1):
        for k in range(cotes):
            p = i * (cotes + 1) + k
            q = p + cotes + 1
            tri += [[p, p + 1, q], [p + 1, q + 1, q]]
    return np.array(pos), np.array(nor), np.array(tri)


def prisme(contour, epaisseur, centre, tourner=None):
    """Une forme plate (contour dans le plan XY, autour de 0) épaissie le long de Z, aux faces
    bien nettes (une normale par face)."""
    contour = np.array(contour, float)
    m = len(contour)
    pos, nor, tri = [], [], []
    for cote, signe in ((epaisseur / 2, 1.0), (-epaisseur / 2, -1.0)):
        debut = len(pos)
        pos.append([0.0, 0.0, cote])
        nor.append([0.0, 0.0, signe])
        for x, y in contour:
            pos.append([x, y, cote])
            nor.append([0.0, 0.0, signe])
        for k in range(m):
            tri.append([debut, debut + 1 + k, debut + 1 + (k + 1) % m])
    for k in range(m):
        a, b = contour[k], contour[(k + 1) % m]
        bord = np.array([b[1] - a[1], -(b[0] - a[0]), 0.0])
        bord /= np.linalg.norm(bord)
        debut = len(pos)
        for x, y, z in ((a[0], a[1], epaisseur / 2), (b[0], b[1], epaisseur / 2),
                        (b[0], b[1], -epaisseur / 2), (a[0], a[1], -epaisseur / 2)):
            pos.append([x, y, z])
            nor.append(bord)
        tri += [[debut, debut + 1, debut + 2], [debut, debut + 2, debut + 3]]
    return _placer(np.array(pos), np.array(nor), np.array(tri), centre, tourner)


def disque(rayon, epaisseur, centre, axe, cotes=20):
    """Un disque (cylindre plat) de cet axe."""
    contour = [(rayon * math.cos(2 * math.pi * k / cotes), rayon * math.sin(2 * math.pi * k / cotes))
               for k in range(cotes)]
    # Le prisme est épaissi le long de Z : on tourne Z vers l'axe voulu.
    tourner = vers(axe) @ rotation('x', -math.pi / 2)
    return prisme(contour, epaisseur, centre, tourner)


def _placer(pos, nor, tri, centre, tourner):
    if tourner is not None:
        pos = pos @ np.array(tourner).T
        nor = nor @ np.array(tourner).T
    return pos + np.array(centre, float), nor, tri


# --- Le modèle : des parties (une par couleur), chaque sommet collé à un ou deux os ------------

class Grenouille:
    def __init__(self, os_repos, couleurs):
        self.os_repos = os_repos      # nom de l'os -> (numéro dans la peau, position de repos)
        self.couleurs = couleurs      # nom de la matière -> couleur sRGB
        self.parties = {}             # matière -> listes de positions, normales, os, poids...

    def ajouter(self, matiere, forme, os):
        """« os » : le nom d'un os, ou une fonction position -> [(os, poids), ...]."""
        pos, nor, tri = forme
        partie = self.parties.setdefault(matiere, {'P': [], 'N': [], 'J': [], 'W': [], 'T': []})
        debut = len(partie['P'])
        for p in pos:
            liens = [(os, 1.0)] if isinstance(os, str) else os(p)
            joints = [self.os_repos[nom][0] for nom, _ in liens] + [0] * (4 - len(liens))
            poids = [w for _, w in liens] + [0.0] * (4 - len(liens))
            total = sum(poids)
            partie['J'].append(joints)
            partie['W'].append([w / total for w in poids])
        partie['P'] += [list(p) for p in pos]
        partie['N'] += [list(n) for n in nor]
        # Chaque triangle doit « regarder » vers l'extérieur (Godot ne dessine pas l'arrière des
        # faces) : on le retourne s'il regarde à l'opposé des normales de ses sommets.
        for a, b, c in tri:
            geo = np.cross(pos[b] - pos[a], pos[c] - pos[a])
            if np.dot(geo, nor[a] + nor[b] + nor[c]) < 0:
                b, c = c, b
            partie['T'].append([debut + a, debut + b, debut + c])


def melange_tronc(p):
    """Le ventre suit les hanches en bas, la poitrine en haut, et un mélange entre les deux."""
    y = p[1]
    etapes = [(0.55, 'hips'), (0.78, 'spine'), (1.02, 'chest')]
    if y <= etapes[0][0]:
        return [(etapes[0][1], 1.0)]
    for (y0, a), (y1, b) in zip(etapes, etapes[1:]):
        if y <= y1:
            t = (y - y0) / (y1 - y0)
            return [(a, 1.0 - t), (b, t)]
    return [(etapes[-1][1], 1.0)]


TETE = ((0.0, 1.60, 0.03), (0.60, 0.40, 0.50))
TRONC = ((0.0, 0.86, 0.0), (0.40, 0.48, 0.36))


def sur_la_surface(boule, direction, retrait=0.0):
    """Le point de la surface d'une boule étirée dans cette direction, et la normale là-bas."""
    centre, rayons = np.array(boule[0]), np.array(boule[1])
    d = np.array(direction, float)
    d /= np.linalg.norm(d)
    s = 1.0 / np.linalg.norm(d / rayons)
    point = centre + d * s
    normale = (point - centre) / rayons ** 2
    normale /= np.linalg.norm(normale)
    return point - normale * retrait, normale


def tache(g, matiere, boule, direction, taille, os, epaisseur=0.025):
    point, normale = sur_la_surface(boule, direction, 0.006)
    g.ajouter(matiere, ellipsoide(point, (taille, epaisseur, taille), vers(normale), 12, 6), os)


def corps(g):
    """Tout ce que les 3 grenouilles ont en commun."""
    # La tête : large et plate, des yeux ronds sur le dessus, un grand sourire.
    g.ajouter('peau', ellipsoide(*TETE, None, 32, 20), 'head')
    for cote in (1, -1):
        x = 0.28 * cote
        g.ajouter('peau', ellipsoide((x, 1.93, 0.10), (0.19, 0.19, 0.19)), 'head')
        g.ajouter('oeil', ellipsoide((x, 1.96, 0.19), (0.145, 0.145, 0.145)), 'head')
        g.ajouter('pupille', ellipsoide((x, 1.975, 0.322), (0.068, 0.08, 0.032)), 'head')
        g.ajouter('oeil', ellipsoide((x + 0.03 * cote, 2.01, 0.352), (0.022, 0.022, 0.012)), 'head')
        tache(g, 'joue', TETE, (0.86 * cote, 0.02, 0.5), 0.08, 'head', 0.02)
        tache(g, 'bouche', TETE, (0.11 * cote, 0.30, 1.0), 0.022, 'head', 0.012)
    # Le sourire : un petit tube qui suit le devant de la tête, relevé aux coins.
    chemin = []
    (cx, cy, cz), (rx, ry, rz) = TETE
    for k in range(17):
        th = -1.05 + 2.1 * k / 16
        y = 1.49 + 0.06 * (th / 1.05) ** 2
        etale = math.sqrt(max(1.0 - ((y - cy) / ry) ** 2, 0.0)) * 1.004
        chemin.append((cx + rx * etale * math.sin(th), y, cz + rz * etale * math.cos(th)))
    g.ajouter('bouche', tube(chemin, [0.021] * len(chemin), 8), 'head')
    for bout in (chemin[0], chemin[-1]):
        g.ajouter('bouche', ellipsoide(bout, (0.021, 0.021, 0.021), None, 8, 6), 'head')
    # Le corps tout rond, et son ventre clair.
    g.ajouter('peau', ellipsoide(*TRONC, None, 28, 18), melange_tronc)
    g.ajouter('ventre', ellipsoide((0.0, 0.80, 0.11), (0.32, 0.38, 0.28), None, 24, 16),
              melange_tronc)
    for cote, s in ((1, '.l'), (-1, '.r')):
        _bras(g, cote, s)
        _patte(g, cote, s)


def _bras(g, cote, s):
    x = lambda v: v * cote  # noqa: E731
    g.ajouter('peau', ellipsoide((x(0.23), 1.107, 0.0), (0.105, 0.105, 0.105)), 'upperarm' + s)
    g.ajouter('peau', tube([(x(0.23), 1.107, 0), (x(0.454), 1.107, 0)], [0.088, 0.082]),
              'upperarm' + s)
    g.ajouter('peau', ellipsoide((x(0.454), 1.107, 0.0), (0.083, 0.083, 0.083)), 'lowerarm' + s)
    g.ajouter('peau', tube([(x(0.454), 1.107, 0), (x(0.72), 1.107, 0)], [0.08, 0.07]),
              'lowerarm' + s)
    # La main : une paume plate et trois doigts au bout tout rond.
    g.ajouter('peau', ellipsoide((x(0.79), 1.105, 0.0), (0.095, 0.05, 0.105)), 'hand' + s)
    for dz in (-0.075, 0.0, 0.075):
        bout = (x(0.93), 1.105, dz * 1.25)
        g.ajouter('peau', tube([(x(0.80), 1.105, dz), bout], [0.028, 0.026], 8), 'hand' + s)
        g.ajouter('peau', ellipsoide(bout, (0.043, 0.036, 0.043), None, 12, 8), 'hand' + s)


def _patte(g, cote, s):
    x = lambda v: v * cote  # noqa: E731
    # Grosse cuisse, mollet, et un large pied palmé avec trois orteils ronds.
    g.ajouter('peau', ellipsoide((x(0.18), 0.43, 0.02), (0.155, 0.175, 0.16)), 'upperleg' + s)
    g.ajouter('peau', ellipsoide((x(0.172), 0.295, 0.01), (0.1, 0.1, 0.1)), 'lowerleg' + s)
    g.ajouter('peau', tube([(x(0.172), 0.30, 0.01), (x(0.172), 0.15, -0.02)], [0.095, 0.085]),
              'lowerleg' + s)
    g.ajouter('peau', ellipsoide((x(0.18), 0.06, 0.10), (0.15, 0.06, 0.22)), 'foot' + s)
    for dx, dz in ((-0.1, 0.29), (0.0, 0.33), (0.1, 0.29)):
        g.ajouter('peau', ellipsoide((x(0.18 + dx), 0.045, dz), (0.055, 0.042, 0.055), None, 12, 8),
                  'toes' + s)


def taches(g):
    """Quelques taches plus foncées sur la tête et le dos (orange et rouge)."""
    for direction, taille in (((0.35, 0.8, -0.45), 0.07), ((-0.42, 0.7, -0.5), 0.055),
                              ((0.0, 0.85, -0.55), 0.05), ((-0.15, 0.9, 0.25), 0.04),
                              ((0.5, 0.55, 0.1), 0.045)):
        tache(g, 'tache', TETE, direction, taille, 'head')
    for direction, taille in (((0.3, 0.35, -0.9), 0.06), ((-0.35, 0.0, -0.95), 0.07),
                              ((0.1, -0.3, -1.0), 0.05), ((0.85, 0.1, -0.4), 0.045)):
        tache(g, 'tache', TRONC, direction, taille, melange_tronc)


def shuriken(g):
    """La grenouille orange : un grand shuriken à 4 pointes sur le dos, et sa sangle."""
    contour = []
    for k in range(4):
        a = math.pi / 2 * k
        # Chaque pointe est un peu recourbée (comme une lame qui tourne).
        contour.append((0.42 * math.cos(a), 0.42 * math.sin(a)))
        contour.append((0.17 * math.cos(a + 0.55), 0.17 * math.sin(a + 0.55)))
        contour.append((0.12 * math.cos(a + math.pi / 4), 0.12 * math.sin(a + math.pi / 4)))
    tourner = rotation('x', -0.25) @ rotation('z', 0.3)
    centre = (0.0, 1.0, -0.43)
    g.ajouter('acier', prisme(contour, 0.05, centre, tourner), 'chest')
    axe = tourner @ np.array([0.0, 0.0, 1.0])
    g.ajouter('acier_sombre', disque(0.085, 0.07, centre, axe), 'chest')
    g.ajouter('acier', disque(0.04, 0.085, centre, axe, 12), 'chest')
    # La sangle en bandoulière : elle passe sur l'épaule gauche et sous le bras droit.
    pencher = rotation('z', -0.62)
    chemin = []
    for k in range(41):
        t = 2 * math.pi * k / 40
        d = pencher @ np.array([math.cos(t), 0.0, math.sin(t)])
        point, _ = sur_la_surface(((0.0, 0.92, 0.0), (0.40, 0.48, 0.36)), d)
        chemin.append(point + d * 0.018)
    g.ajouter('sangle', tube(chemin, [0.035] * len(chemin), 8, (1.0, 0.45)), melange_tronc)


def katanas(g):
    """La grenouille rouge : deux katanas croisés dans le dos, poignées au-dessus des épaules."""
    for cote, z in ((1, -0.44), (-1, -0.50)):
        garde = np.array([-0.28 * cote, 1.30, z])
        bas = np.array([0.36 * cote, 0.50, z])
        d = (bas - garde) / np.linalg.norm(bas - garde)
        travers = np.cross(d, (0.0, 0.0, 1.0))
        # Le fourreau, très légèrement courbé, terminé par un embout doré.
        chemin = [garde + (bas - garde) * t + travers * 0.05 * math.sin(math.pi * t)
                  for t in np.linspace(0.0, 1.0, 10)]
        g.ajouter('fourreau', tube(chemin, [0.05] * 10, 10, (1.0, 0.62)), 'chest')
        g.ajouter('or', ellipsoide(chemin[-1], (0.052, 0.052, 0.052), None, 12, 8), 'chest')
        # La garde (un disque doré), la poignée claire et ses trois bandes sombres, le pommeau.
        g.ajouter('or', disque(0.09, 0.03, garde - d * 0.01, d), 'chest')
        bout = garde - d * 0.34
        g.ajouter('poignee', tube([garde - d * 0.02, bout], [0.04, 0.038], 10), 'chest')
        for t in (0.09, 0.18, 0.27):
            g.ajouter('fourreau', disque(0.043, 0.025, garde - d * t, d, 12), 'chest')
        g.ajouter('or', ellipsoide(bout, (0.045, 0.045, 0.045), None, 12, 8), 'chest')


def echarpe(g):
    """La grenouille rouge : une écharpe bleue autour du cou, nouée dans le dos, deux pans qui
    pendent et s'écartent."""
    chemin = []
    for k in range(41):
        t = 2 * math.pi * k / 40
        chemin.append((0.32 * math.cos(t), 1.205 + 0.02 * math.sin(2 * t), 0.30 * math.sin(t)))
    g.ajouter('echarpe', tube(chemin, [0.1] * len(chemin), 12, (0.85, 1.0)), 'chest')
    noeud = (0.13, 1.17, -0.33)
    g.ajouter('echarpe_sombre', ellipsoide(noeud, (0.1, 0.085, 0.08)), 'chest')
    for fin, bout in (((0.42, 0.80, -0.47), (0.50, 0.70, -0.43)),
                      ((0.18, 0.74, -0.52), (0.20, 0.63, -0.50))):
        pan = [np.array(noeud) + (np.array(fin) - np.array(noeud)) * t
               + np.array([0.0, 0.0, -0.06]) * math.sin(math.pi * t) for t in np.linspace(0, 1, 8)]
        pan.append(np.array(bout))
        largeurs = list(np.linspace(0.06, 0.085, 9))
        # Le pan est large de côté (vu de dos) et fin d'avant en arrière.
        g.ajouter('echarpe', tube(pan, largeurs, 10, (0.3, 1.0)), 'chest')


GRENOUILLES = {
    'grenouille_verte': ({
        'peau': (0.36, 0.74, 0.25), 'ventre': (0.87, 0.94, 0.6), 'oeil': (0.98, 0.98, 0.94),
        'pupille': (0.06, 0.06, 0.08), 'bouche': (0.13, 0.27, 0.09), 'joue': (1.0, 0.6, 0.62),
    }, []),
    'grenouille_orange': ({
        'peau': (1.0, 0.56, 0.12), 'ventre': (1.0, 0.9, 0.62), 'oeil': (0.98, 0.98, 0.94),
        'pupille': (0.06, 0.06, 0.08), 'bouche': (0.42, 0.16, 0.04), 'joue': (1.0, 0.45, 0.4),
        'tache': (0.82, 0.33, 0.05), 'acier': (0.74, 0.77, 0.82), 'acier_sombre': (0.26, 0.27, 0.32),
        'sangle': (0.42, 0.25, 0.12),
    }, [taches, shuriken]),
    'grenouille_rouge': ({
        'peau': (0.86, 0.17, 0.14), 'ventre': (1.0, 0.8, 0.64), 'oeil': (0.98, 0.98, 0.94),
        'pupille': (0.06, 0.06, 0.08), 'bouche': (0.34, 0.05, 0.05), 'joue': (1.0, 0.5, 0.5),
        'tache': (0.58, 0.07, 0.07), 'echarpe': (0.16, 0.42, 0.95), 'echarpe_sombre': (0.1, 0.28, 0.75),
        'fourreau': (0.1, 0.09, 0.15), 'or': (0.93, 0.74, 0.22), 'poignee': (0.93, 0.9, 0.84),
    }, [taches, echarpe, katanas]),
}


# --- Lecture du squelette et écriture du fichier -------------------------------------------------

def lire_accesseur(js, binaire, index):
    acc = js['accessors'][index]
    vue = js['bufferViews'][acc['bufferView']]
    nombre = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[acc['type']]
    sorte = {5126: 'f', 5123: 'H', 5121: 'B', 5125: 'I'}[acc['componentType']]
    taille = struct.calcsize(sorte) * nombre
    debut = vue.get('byteOffset', 0) + acc.get('byteOffset', 0)
    pas = vue.get('byteStride', 0) or taille
    return np.array([struct.unpack('<' + sorte * nombre, binaire[debut + pas * k:debut + pas * k + taille])
                     for k in range(acc['count'])])


def os_au_repos(js, binaire):
    """Nom de chaque os -> (son numéro dans la peau, sa position dans la pose de repos)."""
    peau = js['skins'][0]
    inverses = lire_accesseur(js, binaire, peau['inverseBindMatrices'])
    resultat = {}
    for k, noeud in enumerate(peau['joints']):
        globale = np.linalg.inv(inverses[k].reshape(4, 4).T)
        resultat[js['nodes'][noeud]['name']] = (k, globale[:3, 3])
    return resultat


def ajouter_donnees(js, binaire, valeurs, sorte, type_acc, cible=None, bornes=False):
    while len(binaire) % 4:
        binaire.append(0)
    vue = {'buffer': 0, 'byteOffset': len(binaire), 'byteLength': valeurs.nbytes}
    if cible is not None:
        vue['target'] = cible
    js['bufferViews'].append(vue)
    acc = {'bufferView': len(js['bufferViews']) - 1, 'componentType': sorte,
           'count': len(valeurs), 'type': type_acc}
    if bornes:
        acc['min'] = [float(x) for x in valeurs.min(axis=0)]
        acc['max'] = [float(x) for x in valeurs.max(axis=0)]
    js['accessors'].append(acc)
    binaire += valeurs.tobytes()
    return len(js['accessors']) - 1


def construire(nom, couleurs, extras, source):
    js, binaire = lire(source)
    js = copy.deepcopy(js)
    g = Grenouille(os_au_repos(js, binaire), couleurs)
    corps(g)
    for ajout in extras:
        ajout(g)
    # On retire les formes, matériaux et images du chevalier (ses nœuds vides restent : les
    # animations s'en servent), puis on ne garde du binaire que le squelette et les animations.
    for noeud in js['nodes']:
        noeud.pop('mesh', None)
        noeud.pop('skin', None)
    for cle in ('meshes', 'materials', 'textures', 'images', 'samplers'):
        js.pop(cle, None)
    js['meshes'] = []
    js, binaire = preparer(js, binaire, [a['name'] for a in js.get('animations', [])], '')
    binaire = bytearray(binaire)
    js['materials'] = []
    forme = {'name': nom, 'primitives': []}
    for matiere, partie in g.parties.items():
        attributs = {
            'POSITION': ajouter_donnees(js, binaire, np.array(partie['P'], '<f4'), 5126, 'VEC3',
                                        34962, True),
            'NORMAL': ajouter_donnees(js, binaire, np.array(partie['N'], '<f4'), 5126, 'VEC3', 34962),
            'JOINTS_0': ajouter_donnees(js, binaire, np.array(partie['J'], 'u1'), 5121, 'VEC4',
                                        34962),
            'WEIGHTS_0': ajouter_donnees(js, binaire, np.array(partie['W'], '<f4'), 5126, 'VEC4',
                                         34962),
        }
        # Moins de 65 536 sommets par couleur : des numéros sur 2 octets suffisent.
        assert len(partie['P']) < 65536
        indices = ajouter_donnees(js, binaire, np.array(partie['T'], '<u2').reshape(-1), 5123,
                                  'SCALAR', 34963)
        js['materials'].append({'name': matiere, 'pbrMetallicRoughness': {
            'baseColorFactor': lineaire(couleurs[matiere]) + [1.0], 'metallicFactor': 0.0,
            'roughnessFactor': 0.6}})
        forme['primitives'].append({'attributes': attributs, 'indices': indices,
                                    'material': len(js['materials']) - 1})
    js['meshes'].append(forme)
    js['nodes'].append({'name': 'Grenouille', 'mesh': 0, 'skin': 0})
    racine = js['scenes'][0]['nodes'][0]
    js['nodes'][racine].setdefault('children', []).append(len(js['nodes']) - 1)
    js['buffers'] = [{'byteLength': len(binaire)}]
    js['asset'] = {'version': '2.0', 'generator': 'construire_grenouilles.py'}
    return js, binaire, g


if __name__ == '__main__':
    PROJET = sys.argv[1]
    SOURCE = os.path.join(PROJET, 'modeles', 'kaykit', 'chevalier.glb')
    SORTIE = os.path.join(PROJET, 'modeles', 'creatures')
    for nom, (couleurs, extras) in GRENOUILLES.items():
        js, binaire, g = construire(nom, couleurs, extras, SOURCE)
        chemin = os.path.join(SORTIE, nom + '.glb')
        ecrire_glb(js, binaire, chemin)
        sommets = sum(len(p['P']) for p in g.parties.values())
        print('modeles/creatures/%s.glb écrit (%d sommets, %d Ko)'
              % (nom, sommets, os.path.getsize(chemin) // 1024))
