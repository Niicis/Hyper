# Repeint la texture du chevalier KayKit pour le Frère de sang : armure noire, cape rouge sang.
# Usage : python3 outils/modeles/repeindre_chevalier.py <dossier du projet>
# La texture KayKit est une grille de 8 x 4 cases (une couleur en dégradé par case) ; chaque
# case repeinte reçoit une couleur sombre (bas du dégradé) et une couleur claire (haut).
import sys
from PIL import Image
import numpy as np

PROJET = sys.argv[1]
source = Image.open(PROJET + '/modeles/kaykit/chevalier_texture.png').convert('RGBA')
A = np.asarray(source).astype(float) / 255.0
L, H = A.shape[1] // 8, A.shape[0] // 4   # largeur et hauteur d'une case

CASES = {
    (3, 0): ((0.05, 0.05, 0.07), (0.30, 0.29, 0.34)),   # armure (acier) -> acier noirci
    (7, 0): ((0.04, 0.04, 0.05), (0.20, 0.19, 0.23)),   # armure sombre
    (4, 0): ((0.03, 0.03, 0.04), (0.14, 0.13, 0.16)),
    (7, 1): ((0.03, 0.03, 0.04), (0.14, 0.13, 0.16)),
    (2, 1): ((0.06, 0.06, 0.08), (0.24, 0.23, 0.27)),
    (6, 0): ((0.10, 0.02, 0.03), (0.30, 0.06, 0.07)),   # cuir -> cuir rouge très sombre
    (0, 1): ((0.30, 0.00, 0.03), (0.78, 0.06, 0.09)),   # cape -> rouge sang
    (1, 1): ((0.35, 0.02, 0.05), (0.62, 0.08, 0.10)),   # tabard -> rouge
    (0, 0): ((0.52, 0.50, 0.54), (0.72, 0.70, 0.74)),   # peau -> blême
    (1, 0): ((0.05, 0.05, 0.06), (0.16, 0.15, 0.18)),   # cheveux -> noirs
    (3, 1): ((0.10, 0.09, 0.11), (0.40, 0.36, 0.40)),   # épée et bouclier -> métal noir
    (5, 1): ((0.25, 0.02, 0.03), (0.60, 0.05, 0.07)),   # poignée, bord du bouclier -> rouge
    (6, 1): ((0.30, 0.02, 0.04), (0.70, 0.08, 0.10)),   # blason -> rouge
}
B = A.copy()
for (c, l), (sombre, clair) in CASES.items():
    zone = A[l * H:(l + 1) * H, c * L:(c + 1) * L, :3]
    lum = zone @ np.array([0.299, 0.587, 0.114])
    t = (lum - lum.min()) / max(lum.max() - lum.min(), 1e-6)
    s = np.array(sombre); cl = np.array(clair)
    B[l * H:(l + 1) * H, c * L:(c + 1) * L, :3] = s + (cl - s) * t[..., None]
Image.fromarray((np.clip(B, 0, 1) * 255).astype(np.uint8), 'RGBA').save(
    PROJET + '/modeles/kaykit/chevalier_noir_texture.png', optimize=True)
print('chevalier_noir_texture.png écrit')
