# Prépare les modèles des créatures du Volcan (étape 238), à partir des fichiers DÉJÀ dans le
# projet (aucun téléchargement) :
#   - le Molosse de lave : la texture du loup des glaces, repeinte (pelage de basalte, poitrail
#     et bout de la queue en lave, yeux de braise) -> modeles/creatures/loup_lave_texture.png ;
#   - le Titan de magma (mini-boss) : le golem (robot) avec d'autres couleurs : corps de basalte,
#     pièces claires en lave qui brille (« émission »), visage noir
#     -> modeles/creatures/golem_magma.glb.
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


preparer_molosse()
preparer_titan()
