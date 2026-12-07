# Construit le décor du 4e monde, le VOLCAN (étape 237) :
# - la palette des pièces du donjon aux couleurs du volcan (basalte sombre, bois calciné) :
#   modeles/kaykit/donjon/palette_volcan.png, et ce qui y brille : lueurs_volcan.png ;
# - un petit kit de pièces faites ici (cristaux de magma, flaques de lave, rochers, braseros,
#   fumerolles, obsidienne, dalles fissurées de lave) : modeles/kaykit/volcan/pieces_volcan.glb, avec sa texture
#   texture_volcan.png (une grille de 8 × 4 cases de couleur) et ses lueurs lueurs_volcan.png.
# Lancer : python3 outils/decor/construire_volcan.py <dossier des packs> <dossier du projet>
# (il faut le pack « KayKit Dungeon Remastered 1.0 », comme pour construire_kits.py).
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit_decor import *
from PIL import Image
import numpy as np

PACKS = sys.argv[1]
PROJET = sys.argv[2]
D = PACKS + '/KayKit-Dungeon-Remastered-1.0/addons/kaykit_dungeon_remastered/Assets/gltf'
SORTIE_D = PROJET + '/modeles/kaykit/donjon'
SORTIE_V = PROJET + '/modeles/kaykit/volcan'
os.makedirs(SORTIE_V, exist_ok=True)


def sauver(A, chemin, taille=512):
    Image.fromarray((np.clip(A, 0, 1) * 255).astype(np.uint8)).resize((taille, taille), Image.BILINEAR).save(chemin, optimize=True)


# --- 1. la palette du donjon aux couleurs du volcan ----------------------------------
tex = Image.open(D + '/../texture/dungeon_texture.png').convert('RGB')
A = np.asarray(tex).astype(float) / 255.0
COL, LIG = A.shape[1] // 8, A.shape[0] // 4


def repeindre(A, cases):
    """Chaque case (colonne, ligne) reçoit un dégradé entre une couleur sombre et une claire,
    qui suit les reliefs de la case d'origine (sa luminosité)."""
    B = A.copy()
    for (c, l), (sombre, clair) in cases.items():
        zone = A[l * LIG:(l + 1) * LIG, c * COL:(c + 1) * COL]
        lum = zone @ np.array([0.299, 0.587, 0.114])
        t = (lum - lum.min()) / max(lum.max() - lum.min(), 1e-6)
        s = np.array(sombre); cl = np.array(clair)
        B[l * LIG:(l + 1) * LIG, c * COL:(c + 1) * COL] = s + (cl - s) * t[..., None]
    return B


volcan = repeindre(A, {
    (0, 0): ((0.07, 0.05, 0.05), (0.17, 0.12, 0.11)),   # haut des murs : presque noir
    (1, 0): ((0.17, 0.10, 0.09), (0.36, 0.22, 0.17)),   # pierre des murs : basalte rougeâtre
    (5, 0): ((0.13, 0.09, 0.08), (0.33, 0.24, 0.20)),   # dalles du sol : basalte chaud
    (6, 0): ((0.16, 0.13, 0.12), (0.34, 0.30, 0.28)),   # terre : cendres
    (2, 0): ((0.10, 0.07, 0.06), (0.25, 0.16, 0.12)),   # bois : calciné
    (4, 0): ((0.09, 0.06, 0.05), (0.22, 0.14, 0.10)),
    (7, 0): ((0.08, 0.06, 0.05), (0.19, 0.14, 0.12)),
})
sauver(volcan, SORTIE_D + '/palette_volcan.png')
# Ce qui brille dans les pièces du donjon : les flammes des torches (case 7, 2).
lueurs_d = np.zeros_like(volcan)
lueurs_d[2 * LIG:3 * LIG, 7 * COL:8 * COL] = volcan[2 * LIG:3 * LIG, 7 * COL:8 * COL]
sauver(lueurs_d, SORTIE_D + '/lueurs_volcan.png')

# --- 2. la texture du kit du volcan : 8 × 4 cases, chacune un dégradé du clair (en haut)
# au sombre (en bas) ---------------------------------------------------------------------
TAILLE = 512
CW, LH = TAILLE // 8, TAILLE // 4
BASALTE = (0, 0)
ROCHE_ROUGE = (1, 0)
CENDRE = (2, 0)
OBSIDIENNE = (3, 0)
FLAMME = (4, 1)
MAGMA = (5, 1)
LAVE = (6, 1)
BRAISE = (7, 1)
# Une copie de la case des dalles de la palette du volcan (mêmes couleurs, mêmes reliefs) :
# les dalles fissurées y prennent leurs couleurs, comme les dalles ordinaires.
DALLE = (0, 2)
CASES = {
    BASALTE: ((0.08, 0.07, 0.07), (0.27, 0.23, 0.21)),
    ROCHE_ROUGE: ((0.20, 0.08, 0.05), (0.44, 0.19, 0.11)),
    CENDRE: ((0.22, 0.21, 0.20), (0.52, 0.50, 0.47)),
    OBSIDIENNE: ((0.04, 0.03, 0.07), (0.22, 0.17, 0.32)),
    FLAMME: ((1.00, 0.40, 0.04), (1.00, 0.93, 0.55)),
    MAGMA: ((0.80, 0.20, 0.02), (1.00, 0.72, 0.22)),
    LAVE: ((0.88, 0.28, 0.02), (1.00, 0.84, 0.35)),
    BRAISE: ((0.45, 0.08, 0.02), (0.95, 0.38, 0.06)),
}
T = np.zeros((TAILLE, TAILLE, 3)) + 0.5
for (c, l), (sombre, clair) in CASES.items():
    t = np.linspace(0.0, 1.0, LH)[:, None, None] * np.ones((1, CW, 1))
    T[l * LH:(l + 1) * LH, c * CW:(c + 1) * CW] = np.array(clair) + (np.array(sombre) - np.array(clair)) * t
case_dalle = Image.fromarray((np.clip(volcan[0:LIG, 5 * COL:6 * COL], 0, 1) * 255).astype(np.uint8))
T[2 * LH:3 * LH, 0:CW] = np.asarray(case_dalle.resize((CW, LH), Image.BILINEAR)).astype(float) / 255.0
sauver(T, SORTIE_V + '/texture_volcan.png', TAILLE)
# Ce qui brille : la lave, le magma, les flammes (fort) et les braises (un peu).
L = np.zeros_like(T)
for case, force in ((FLAMME, 1.0), (MAGMA, 0.9), (LAVE, 1.0), (BRAISE, 0.6)):
    c, l = case
    L[l * LH:(l + 1) * LH, c * CW:(c + 1) * CW] = T[l * LH:(l + 1) * LH, c * CW:(c + 1) * CW] * force
sauver(L, SORTIE_V + '/lueurs_volcan.png', TAILLE)


def u_de(case):
    return (case[0] + 0.5) / 8


def v_de(case, haut, bas):
    """v entre le haut (0) et le bas (1) d'une case."""
    return (case[1] + 0.12 + 0.76 * haut) / 4, (case[1] + 0.12 + 0.76 * bas) / 4


# --- 3. les pièces ----------------------------------------------------------------------
kit = Kit('texture_volcan.png', D + '/wall.gltf.glb')
H = np.random.default_rng(237)


def cristaux(liste, case):
    v_haut, v_bas = v_de(case, 0.1, 0.9)
    return [cristal(r, h, p, c, ix, iz, t, u_de(case), v_bas, v_haut) for (r, h, p, c, ix, iz, t) in liste]


AMAS_PETIT = [
    (0.16, 0.55, 0.18, (0, 0, 0), 0.10, 0.05, 0.2),
    (0.11, 0.32, 0.12, (0.22, 0, 0.08), 0.15, -0.45, 0.6),
    (0.10, 0.25, 0.10, (-0.18, 0, 0.12), -0.30, 0.40, 1.1),
    (0.08, 0.18, 0.08, (0.02, 0, -0.22), 0.45, 0.10, 0.4),
]
AMAS_PILIER = [
    (0.42, 1.55, 0.45, (0, 0, 0), 0.03, 0.02, 0.3),
    (0.26, 1.00, 0.28, (0.45, 0, 0.25), 0.20, -0.30, 0.9),
    (0.24, 0.85, 0.25, (-0.42, 0, 0.30), 0.25, 0.32, 0.1),
    (0.22, 0.75, 0.22, (0.10, 0, -0.48), -0.35, 0.10, 0.5),
    (0.18, 0.55, 0.18, (-0.38, 0, -0.32), -0.30, 0.35, 1.3),
]
# Cristaux de magma (ils brillent) et d'obsidienne (noirs), petits et en habillage de pilier.
kit.piece('cristaux_magma', cristaux(AMAS_PETIT, MAGMA))
kit.piece('pilier_magma', cristaux(AMAS_PILIER, MAGMA) + [boule((0, 0.05, 0), (0.75, 0.18, 0.75), BASALTE, H, bosse=0.2)])
kit.piece('obsidienne', cristaux([(r * 1.2, h * 1.3, p * 1.2, c, ix, iz, t) for (r, h, p, c, ix, iz, t) in AMAS_PETIT], OBSIDIENNE))


def rochers(graine, taille):
    """Un tas de 2 ou 3 rochers de basalte cabossés."""
    h = np.random.default_rng(graine)
    prims = [boule((0, 0.28 * taille, 0), np.array([0.55, 0.38, 0.48]) * taille, BASALTE, h, tour=h.uniform(0, 6), bosse=0.22)]
    for _ in range(h.integers(1, 3)):
        a = h.uniform(0, 2 * math.pi); d = h.uniform(0.45, 0.6) * taille; r = h.uniform(0.22, 0.32) * taille
        prims.append(boule((d * math.cos(a), r * 0.6, d * math.sin(a)), (r, r * 0.75, r), BASALTE, h, tour=h.uniform(0, 6), bosse=0.25))
    return prims


kit.piece('rochers_a', rochers(1, 1.0))
kit.piece('rochers_b', rochers(2, 0.8))
kit.piece('caillou_a', [boule((0, 0.08, 0), (0.16, 0.1, 0.13), BASALTE, H, bosse=0.25)])
kit.piece('caillou_b', [boule((0, 0.06, 0), (0.12, 0.08, 0.15), ROCHE_ROUGE, H, bosse=0.25)])


def flaque(graine, largeur, longueur):
    """Une flaque de lave au ras du sol (aplatie : 3 cm au-dessus du sol) et sa bordure de
    pierres sombres. Le joueur marche dessus sans dégât : c'est du décor."""
    h = np.random.default_rng(graine)
    prims = [boule((0, 0.0, 0), (largeur, 0.035, longueur), LAVE, h, tour=h.uniform(0, 6), bosse=0.08)]
    n = 9
    for k in range(n):
        a = 2 * math.pi * k / n + h.uniform(-0.2, 0.2)
        x = math.cos(a) * largeur * 0.98; z = math.sin(a) * longueur * 0.98
        r = h.uniform(0.12, 0.2)
        prims.append(boule((x, 0.02, z), (r, r * 0.45, r), BASALTE, h, tour=h.uniform(0, 6), bosse=0.2))
    return prims


kit.piece('flaque_lave_a', flaque(11, 0.9, 0.7))
kit.piece('flaque_lave_b', flaque(12, 0.6, 0.55))

# Brasero : un pied de basalte, une vasque d'obsidienne, des braises et une flamme.
# Un repère « lumiere_1 » au-dessus de la flamme : le jeu y allume une lumière.
v_haut, v_bas = v_de(FLAMME, 0.05, 0.95)
brasero = [
    prisme((0, 0, 0), (0, 0.12, 0), 0.26, 0.22, BASALTE, cotes=8),
    prisme((0, 0.12, 0), (0, 0.72, 0), 0.1, 0.08, BASALTE, cotes=6),
    prisme((0, 0.72, 0), (0, 0.98, 0), 0.16, 0.4, OBSIDIENNE, cotes=8),
    boule((0, 0.95, 0), (0.34, 0.06, 0.34), BRAISE, H, bosse=0.15),
    flamme((0, 0.95, 0), 0.22, 0.62, u_de(FLAMME), v_bas, v_haut, cotes=7),
    flamme((0.12, 0.95, 0.05), 0.11, 0.38, u_de(FLAMME), v_bas, v_haut),
    flamme((-0.1, 0.95, -0.08), 0.1, 0.33, u_de(FLAMME), v_bas, v_haut),
]
kit.piece('brasero', brasero, lumieres=[((0, 1.3, 0), 1.0)])
# Fumerolle : un cône de roche dont le sommet rougeoie.
kit.piece('fumerolle', [
    prisme((0, 0, 0), (0, 0.55, 0), 0.55, 0.16, ROCHE_ROUGE, cotes=7, tour=0.3),
    boule((0, 0.56, 0), (0.15, 0.05, 0.15), MAGMA, H, bosse=0.1),
])


def fissure(points, largeur, case, hauteur=0.006):
    """Une fissure de lave posée à plat sur une dalle : une bande (largeur en m) qui suit
    une ligne brisée de points (x, z), juste au-dessus du sol, tournée vers le haut."""
    u = u_de(case)
    v, _ = v_de(case, 0.25, 0.25)
    P, N, U = [], [], []
    pts = [np.array([x, hauteur, z]) for x, z in points]
    for a, b in zip(pts[:-1], pts[1:]):
        d = b - a; d[1] = 0
        n = np.array([-d[2], 0, d[0]]) / max(np.linalg.norm(d), 1e-6) * largeur / 2
        q = [a - n, a + n, b + n, b - n]
        for tri in ((q[0], q[2], q[1]), (q[0], q[3], q[2])):
            t = list(tri)
            if np.cross(t[1] - t[0], t[2] - t[0])[1] < 0:
                t = [t[0], t[2], t[1]]
            P += t; N += [np.array([0, 1, 0])] * 3; U += [(u, v)] * 3
    P = np.array(P)
    return (P, np.array(N), np.array(U), np.arange(len(P)).reshape(-1, 3))


def dalle_fissuree(source, fissures):
    """Une dalle du donjon (2 × 2 m, dessus à y = 0) passée en basalte, avec des fissures de lave."""
    dalle = changer_de_case(kit.prims_de(f'{D}/{source}.gltf.glb', decalage=(0, -0.05, 0)), (5, 0), DALLE)
    return dalle + [fissure(f, l, LAVE) for f, l in fissures]


kit.piece('dalle_lave_a', dalle_fissuree('floor_tile_small', [
    ([(-0.95, -0.35), (-0.45, -0.2), (-0.1, 0.15), (0.35, 0.1), (0.7, 0.45), (0.95, 0.55)], 0.07),
    ([(-0.1, 0.15), (-0.2, 0.55), (-0.05, 0.95)], 0.05),
]))
kit.piece('dalle_lave_b', dalle_fissuree('floor_tile_small_broken_A', [
    ([(-0.6, -0.95), (-0.45, -0.5), (-0.55, -0.1), (-0.2, 0.3), (0.25, 0.4), (0.4, 0.8), (0.3, 0.95)], 0.06),
    ([(-0.2, 0.3), (0.3, -0.05), (0.95, -0.2)], 0.045),
]))
kit.ecrire(SORTIE_V + '/pieces_volcan.glb')
print('volcan construit')
