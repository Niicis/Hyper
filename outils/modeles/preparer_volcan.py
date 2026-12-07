# Prépare les modèles des créatures du Volcan (étape 238), à partir des fichiers DÉJÀ dans le
# projet (aucun téléchargement) :
#   - le Molosse de lave : la texture du loup des glaces, repeinte (pelage de basalte, poitrail
#     et bout de la queue en lave, yeux de braise) -> modeles/creatures/loup_lave_texture.png ;
#   - le Titan de magma (mini-boss) : le golem (robot) avec d'autres couleurs : corps de basalte,
#     pièces claires en lave qui brille (« émission »), visage noir
#     -> modeles/creatures/golem_magma.glb ;
#   - le marteau de forge du Roi des cendres (boss, étape 239), fait de boîtes et de prismes :
#     manche de bois brûlé, tête d'obsidienne cerclée de lave qui brille
#     -> modeles/creatures/marteau_forge.glb (tenu dans la main droite, manche le long de +Y,
#     comme la hache à deux mains du barbare).
# Le pyromancien et le squelette calciné sont repeints par repeindre_textures.py.
# Usage : python3 outils/modeles/preparer_volcan.py <dossier du projet>
import copy
import os
import sys

import numpy as np
from PIL import Image

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, '..', 'decor'))
from lire_glb import lire  # noqa: E402
from preparer_modele import ecrire_glb  # noqa: E402

PROJET = sys.argv[1]
CREATURES = os.path.join(PROJET, 'modeles', 'creatures')


def lineaire(srgb):
    # Les couleurs des matériaux glTF sont « linéaires » : on convertit depuis le sRGB
    # (les couleurs telles qu'on les choisit à l'écran).
    c = np.array(srgb)
    return [float(x) for x in np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)]


# --- Le Molosse de lave (loup des glaces repeint) ---------------------------------------------

def preparer_molosse():
    A = np.asarray(Image.open(os.path.join(CREATURES, 'loup_glace_texture.png')).convert('RGB'))
    A = A.astype(float) / 255.0
    lum = A @ np.array([0.299, 0.587, 0.114])
    # Chaque couleur suit sa luminance d'origine : nez, pattes, pelage, blanc du poitrail.
    paliers = [
        (0.06, (0.03, 0.02, 0.02)),   # nez -> noir
        (0.26, (0.10, 0.07, 0.06)),   # pattes -> presque noires
        (0.71, (0.26, 0.18, 0.15)),   # pelage gris-bleu -> basalte
        (0.97, (1.00, 0.52, 0.12)),   # poitrail et bout de la queue -> lave
    ]
    cles = [p[0] for p in paliers]
    couleur = np.zeros_like(A)
    for canal in range(3):
        couleur[..., canal] = np.interp(lum, cles, [p[1][canal] for p in paliers])
    # Les yeux (cyan : beaucoup plus de vert que de rouge) deviennent des braises.
    yeux = np.clip((A[..., 1] - A[..., 0] - 0.25) / 0.1, 0.0, 1.0)
    couleur = couleur * (1.0 - yeux[..., None]) + np.array((1.0, 0.62, 0.10)) * yeux[..., None]
    sortie = os.path.join(CREATURES, 'loup_lave_texture.png')
    Image.fromarray((np.clip(couleur, 0, 1) * 255).astype(np.uint8), 'RGB').save(sortie, optimize=True)
    print('modeles/creatures/loup_lave_texture.png écrit')


# --- Le Titan de magma (golem repeint) --------------------------------------------------------

def preparer_titan():
    js, binaire = lire(os.path.join(CREATURES, 'golem.glb'))
    js = copy.deepcopy(js)
    couleurs = {
        'Main': (0.24, 0.15, 0.12),    # corps -> basalte
        'Grey': (1.00, 0.46, 0.10),    # pièces claires -> lave
        'Black': (0.07, 0.03, 0.02),   # visage -> noir de suie
    }
    for m in js['materials']:
        if m['name'] in couleurs:
            m['pbrMetallicRoughness']['baseColorFactor'] = lineaire(couleurs[m['name']]) + [1.0]
    # La lave brille toute seule (même dans l'ombre).
    for m in js['materials']:
        if m['name'] == 'Grey':
            m['emissiveFactor'] = lineaire((1.00, 0.40, 0.06))
            m['name'] = 'Lave'
        elif m['name'] == 'Main':
            m['name'] = 'Basalte'
        elif m['name'] == 'Black':
            m['name'] = 'Suie'
    ecrire_glb(js, binaire, os.path.join(CREATURES, 'golem_magma.glb'))
    print('modeles/creatures/golem_magma.glb écrit')


# --- Le marteau de forge du Roi des cendres --------------------------------------------------

def _vers_dehors(triangles, centre):
    # Chaque triangle est tourné pour que sa face regarde vers l'extérieur de la pièce
    # (la pièce est « convexe » : l'extérieur, c'est loin de son centre).
    resultat = []
    for a, b, c in triangles:
        a, b, c = np.array(a), np.array(b), np.array(c)
        normale = np.cross(b - a, c - a)
        if np.dot(normale, (a + b + c) / 3.0 - centre) < 0.0:
            b, c = c, b
        resultat.append((a, b, c))
    return resultat


def boite(x0, x1, y0, y1, z0, z1):
    # Une boîte (12 triangles) entre ces limites.
    p = [np.array((x, y, z)) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    triangles = []
    for i, j, k, m in faces:
        triangles += [(p[i], p[j], p[k]), (p[i], p[k], p[m])]
    centre = np.array(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2))
    return _vers_dehors(triangles, centre)


def prisme(rayon, y0, y1, cotes):
    # Un prisme vertical (le manche) : « cotes » faces, de y0 à y1.
    angles = [2 * np.pi * i / cotes + np.pi / cotes for i in range(cotes)]
    bas = [np.array((rayon * np.cos(a), y0, rayon * np.sin(a))) for a in angles]
    haut = [np.array((rayon * np.cos(a), y1, rayon * np.sin(a))) for a in angles]
    triangles = []
    for i in range(cotes):
        j = (i + 1) % cotes
        triangles += [(bas[i], bas[j], haut[j]), (bas[i], haut[j], haut[i])]
        triangles += [(np.array((0, y0, 0)), bas[i], bas[j]), (np.array((0, y1, 0)), haut[i], haut[j])]
    return _vers_dehors(triangles, np.array((0.0, (y0 + y1) / 2, 0.0)))


def ecrire_objet(nom, parties, chemin):
    # Écrit un .glb sans texture : une forme par matière, avec sa couleur et sa lueur
    # (« émission » : la matière brille toute seule, comme la lave).
    binaire = bytearray()
    js = {'asset': {'version': '2.0', 'generator': 'preparer_volcan.py'},
          'scene': 0, 'scenes': [{'nodes': [0]}],
          'nodes': [{'name': nom, 'children': [1]}, {'name': 'Forme', 'mesh': 0}],
          'materials': [], 'meshes': [{'name': nom, 'primitives': []}],
          'accessors': [], 'bufferViews': [], 'buffers': []}
    for matiere, (couleur, lueur, triangles) in parties.items():
        tri = np.array([[np.array(p) for p in t] for t in triangles], dtype=float)
        normales = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
        normales /= np.linalg.norm(normales, axis=1)[:, None]
        positions = tri.reshape(-1, 3).astype('<f4')
        normales = np.repeat(normales, 3, axis=0).astype('<f4')
        attributs = {}
        for cle, valeurs in [('POSITION', positions), ('NORMAL', normales)]:
            js['bufferViews'].append({'buffer': 0, 'byteOffset': len(binaire),
                                      'byteLength': valeurs.nbytes})
            acc = {'bufferView': len(js['bufferViews']) - 1, 'componentType': 5126,
                   'count': len(valeurs), 'type': 'VEC3'}
            if cle == 'POSITION':
                acc['min'] = [float(x) for x in valeurs.min(axis=0)]
                acc['max'] = [float(x) for x in valeurs.max(axis=0)]
            js['accessors'].append(acc)
            attributs[cle] = len(js['accessors']) - 1
            binaire += valeurs.tobytes()
        materiau = {'name': matiere, 'pbrMetallicRoughness': {
            'baseColorFactor': lineaire(couleur) + [1.0], 'metallicFactor': 0.0}}
        if lueur is not None:
            materiau['emissiveFactor'] = lineaire(lueur)
        js['materials'].append(materiau)
        js['meshes'][0]['primitives'].append({'attributes': attributs,
                                              'material': len(js['materials']) - 1})
    js['buffers'] = [{'byteLength': len(binaire)}]
    ecrire_glb(js, binaire, chemin)


def preparer_marteau():
    # Repère de la main du barbare : le manche monte le long de +Y, la tête s'étend en X.
    bois = prisme(0.055, -0.40, 1.02, 8)
    fer = (boite(-0.40, 0.40, 1.00, 1.46, -0.22, 0.22)        # la tête
           + boite(-0.09, 0.09, -0.48, -0.36, -0.09, 0.09)    # le pommeau
           + boite(-0.085, 0.085, 0.88, 1.00, -0.085, 0.085))  # la bague sous la tête
    lave = (boite(-0.10, 0.10, 0.98, 1.48, -0.235, 0.235)     # le cercle de lave
            + boite(-0.44, -0.40, 1.05, 1.41, -0.17, 0.17)    # les deux faces de frappe,
            + boite(0.40, 0.44, 1.05, 1.41, -0.17, 0.17))     # chauffées au rouge
    ecrire_objet('MarteauForge', {
        'Bois': ((0.20, 0.12, 0.08), None, bois),
        'Obsidienne': ((0.10, 0.09, 0.12), None, fer),
        'Lave': ((1.00, 0.45, 0.08), (1.00, 0.38, 0.05), lave),
    }, os.path.join(CREATURES, 'marteau_forge.glb'))
    print('modeles/creatures/marteau_forge.glb écrit')


preparer_molosse()
preparer_titan()
preparer_marteau()
