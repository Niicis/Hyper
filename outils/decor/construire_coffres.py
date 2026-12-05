# Construit le kit des coffres (pièces KayKit Dungeon, licence CC0) et leurs palettes.
# Usage : python3 construire_coffres.py <dossier des packs> <dossier du projet>
#
# Pièces du kit (un nœud racine par pièce, nom en français) :
# - coffre, couvercle : le coffre en bois cerclé de fer ;
# - coffre_or, couvercle_or : le même coffre, rempli de pièces d'or (trésor de Midas) ;
# - socle : une estrade de pierre à deux marches (trésor de Midas) ;
# - pieces_petit, pieces_moyen, pieces_grand : des tas de pièces d'or.
# Le couvercle est écrit dans le repère de sa CHARNIÈRE (à l'origine) : le jeu le pose à
# CHARNIERE (voir systemes/visuel/modele_coffre.gd) et le fait pivoter autour de l'axe X.
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit_decor import Kit, charger, lire_acc
from PIL import Image
import numpy as np

PACKS = sys.argv[1]
PROJET = sys.argv[2]
D = PACKS + '/KayKit-Dungeon-Remastered-1.0/addons/kaykit_dungeon_remastered/Assets/gltf'
SORTIE = PROJET + '/modeles/kaykit/donjon'
COL, LIG = 128, 256


# --- palettes : le coffre de Midas (or et pourpre sur marbre), le coffre de statistique ---
tex = Image.open(D + '/../texture/dungeon_texture.png').convert('RGB')
A = np.asarray(tex).astype(float) / 255.0

def repeindre(A, cases):
    B = A.copy()
    for (c, l), (sombre, clair) in cases.items():
        zone = A[l * LIG:(l + 1) * LIG, c * COL:(c + 1) * COL]
        lum = zone @ np.array([0.299, 0.587, 0.114])
        t = (lum - lum.min()) / max(lum.max() - lum.min(), 1e-6)
        s = np.array(sombre); cl = np.array(clair)
        B[l * LIG:(l + 1) * LIG, c * COL:(c + 1) * COL] = s + (cl - s) * t[..., None]
    return B

def sauver(A, chemin):
    Image.fromarray((np.clip(A, 0, 1) * 255).astype(np.uint8)).resize((512, 512), Image.BILINEAR).save(chemin, optimize=True)

sauver(repeindre(A, {
    (1, 0): ((0.62, 0.38, 0.06), (1.00, 0.88, 0.42)),   # fer -> or
    (4, 0): ((0.34, 0.04, 0.10), (0.68, 0.12, 0.20)),   # bois -> pourpre royal
    (5, 0): ((0.74, 0.70, 0.64), (0.98, 0.95, 0.89)),   # pierre du socle -> marbre
}), SORTIE + '/palette_midas.png')
sauver(repeindre(A, {
    (1, 0): ((0.58, 0.63, 0.72), (0.93, 0.96, 1.00)),   # fer -> argent
    (4, 0): ((0.10, 0.16, 0.32), (0.24, 0.36, 0.60)),   # bois -> bleu nuit
}), SORTIE + '/palette_statistique.png')


# --- formes ----------------------------------------------------------------------------
def maillage(chemin, numero):
    """Les formes d'UN maillage du fichier, dans son propre repère (sans transformation)."""
    js, b = charger(chemin)
    prims = []
    for p in js['meshes'][numero]['primitives']:
        pos = lire_acc(js, b, p['attributes']['POSITION']).astype(float)
        nor = lire_acc(js, b, p['attributes']['NORMAL']).astype(float)
        uv = lire_acc(js, b, p['attributes']['TEXCOORD_0']).astype(float)
        idx = lire_acc(js, b, p['indices']).reshape(-1, 3).astype(np.int64)
        prims.append((pos, nor, uv, idx))
    return prims

def transformer(prims, echelle, decalage):
    """Agrandit (chaque axe à part) puis déplace des formes ; les normales suivent."""
    e = np.array(echelle, dtype=float); d = np.array(decalage, dtype=float)
    res = []
    for pos, nor, uv, idx in prims:
        n = nor / e
        n /= np.maximum(np.linalg.norm(n, axis=1)[:, None], 1e-9)
        res.append((pos * e + d, n, uv, idx))
    return res

kit = Kit('palette_donjon.png', D + '/wall.gltf.glb')
# Dans chest.glb : maillage 1 = le coffre, maillage 0 = le couvercle (repère de la charnière).
kit.piece('coffre', maillage(D + '/chest.glb', 1))
kit.piece('couvercle', maillage(D + '/chest.glb', 0))
kit.piece('coffre_or', maillage(D + '/chest_gold.glb', 1))
kit.piece('couvercle_or', maillage(D + '/chest_gold.glb', 0))
# Le socle : deux dalles de pierre empilées (la dalle fait 4 m de côté, y de -0,1 à 0,05).
dalle = kit.prims_de(D + '/floor_tile_large.gltf.glb')
kit.piece('socle', transformer(dalle, (0.62, 2.0, 0.62), (0, 0.2, 0))
          + transformer(dalle, (0.47, 1.6, 0.47), (0, 0.46, 0)))
kit.piece('pieces_petit', kit.prims_de(D + '/coin_stack_small.gltf.glb'))
kit.piece('pieces_moyen', kit.prims_de(D + '/coin_stack_medium.gltf.glb'))
kit.piece('pieces_grand', kit.prims_de(D + '/coin_stack_large.gltf.glb'))
kit.ecrire(SORTIE + '/coffres.glb')
print('coffres.glb écrit')
