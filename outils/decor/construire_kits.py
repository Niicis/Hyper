# Construit les kits de décor du jeu (pièces KayKit, licence CC0) et les palettes des mondes.
import sys, os, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit_decor import *
from PIL import Image
import numpy as np

PACKS = sys.argv[1]
PROJET = sys.argv[2]
D = PACKS + '/KayKit-Dungeon-Remastered-1.0/addons/kaykit_dungeon_remastered/Assets/gltf'
H = PACKS + '/KayKit-Halloween-Bits-1.0/addons/kaykit_halloween_bits/Assets/gltf'
SORTIE_D = PROJET + '/modeles/kaykit/donjon'
SORTIE_H = PROJET + '/modeles/kaykit/cimetiere'
os.makedirs(SORTIE_D, exist_ok=True); os.makedirs(SORTIE_H, exist_ok=True)

# --- palettes ------------------------------------------------------------------------
tex = Image.open(D + '/../texture/dungeon_texture.png').convert('RGB')
A = np.asarray(tex).astype(float) / 255.0
COL, LIG = 128, 256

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

sauver(A, SORTIE_D + '/palette_donjon.png')
glacier = repeindre(A, {
    (0, 0): ((0.16, 0.26, 0.42), (0.30, 0.44, 0.62)),   # pierre sombre (haut des murs)
    (1, 0): ((0.50, 0.68, 0.84), (0.82, 0.92, 0.99)),   # pierre des murs : glace
    (5, 0): ((0.28, 0.38, 0.52), (0.44, 0.55, 0.68)),   # dalles du sol
    (2, 0): ((0.40, 0.46, 0.56), (0.62, 0.70, 0.80)),   # bois : givré
    (4, 0): ((0.32, 0.38, 0.48), (0.52, 0.60, 0.70)),
    (7, 0): ((0.22, 0.27, 0.36), (0.38, 0.45, 0.55)),
    (5, 1): ((0.45, 0.80, 0.95), (0.88, 0.98, 1.00)),   # cristaux
})
sauver(glacier, SORTIE_D + '/palette_glacier.png')
crypte = repeindre(A, {
    (0, 0): ((0.17, 0.15, 0.21), (0.28, 0.25, 0.33)),
    (1, 0): ((0.26, 0.24, 0.32), (0.44, 0.41, 0.50)),   # pierre violacée
    (5, 0): ((0.26, 0.28, 0.29), (0.42, 0.44, 0.43)),   # dalles ardoise
    (2, 0): ((0.24, 0.17, 0.14), (0.40, 0.29, 0.23)),
    (4, 0): ((0.20, 0.14, 0.12), (0.34, 0.25, 0.20)),
    (7, 0): ((0.13, 0.10, 0.10), (0.24, 0.19, 0.17)),
})
sauver(crypte, SORTIE_D + '/palette_crypte.png')

# --- kit du donjon -------------------------------------------------------------------
kit = Kit('palette_donjon.png', D + '/wall.gltf.glb')
def source(n): return f'{D}/{n}.gltf.glb'
PIECES = [
    ('dalle', 'floor_tile_small'), ('dalle_cassee_a', 'floor_tile_small_broken_A'),
    ('dalle_cassee_b', 'floor_tile_small_broken_B'), ('dalle_herbes_a', 'floor_tile_small_weeds_A'),
    ('dalle_herbes_b', 'floor_tile_small_weeds_B'), ('terre_a', 'floor_dirt_small_A'),
    ('terre_b', 'floor_dirt_small_B'), ('terre_c', 'floor_dirt_small_C'),
    ('mur', 'wall'), ('mur_abime', 'wall_broken'), ('mur_arche', 'wall_arched'),
    ('mur_fenetre', 'wall_window_closed'), ('muret', 'barrier_column'), ('pilier', 'pillar'),
    ('tonneau', 'barrel_small'), ('gros_tonneau', 'barrel_large'), ('tonneaux', 'barrel_small_stack'),
    ('caisse', 'box_small'), ('grosse_caisse', 'box_large'), ('caisses', 'crates_stacked'),
    ('bougies', 'candle_triple'),
    ('banniere_rouge', 'banner_patternA_red'), ('banniere_fine_rouge', 'banner_thin_red'),
    ('banniere_bleue', 'banner_patternC_blue'), ('banniere_fine_bleue', 'banner_thin_blue'),
    ('banniere_verte', 'banner_thin_green'),
]
for nom, src in PIECES:
    # Les dalles : le dessus de la pierre (y = 0,05 dans le pack) ramené à y = 0 (le niveau du sol).
    sol = nom.startswith('dalle') or nom.startswith('terre')
    kit.piece(nom, kit.prims_de(source(src)), decalage=(0, -0.05, 0) if sol else (0, 0, 0))
# Torche murale : la torche accrochée + la flamme de la torche allumée, posée sur sa cage.
# (Pièces faites pour des murs de 4 m : la torche est accrochée à 2,3 m.)
flamme = kit.prims_de(source('torch_lit'), case_uv(7, 2), decalage=(0, 0.032, 0.303))
kit.piece('torche_murale', kit.prims_de(source('torch_mounted')) + flamme, decalage=(0, 2.3, 0))
# Cristaux de glace (faits ici) : un petit amas, et un gros amas qui sert de pilier.
kit.piece('cristaux_glace', amas([
    (0.16, 0.55, 0.18, (0, 0, 0), 0.10, 0.05, 0.2),
    (0.11, 0.32, 0.12, (0.22, 0, 0.08), 0.15, -0.45, 0.6),
    (0.10, 0.25, 0.10, (-0.18, 0, 0.12), -0.30, 0.40, 1.1),
    (0.08, 0.18, 0.08, (0.02, 0, -0.22), 0.45, 0.10, 0.4),
]))
kit.piece('pilier_glace', amas([
    (0.42, 1.55, 0.45, (0, 0, 0), 0.03, 0.02, 0.3),
    (0.26, 1.00, 0.28, (0.45, 0, 0.25), 0.20, -0.30, 0.9),
    (0.24, 0.85, 0.25, (-0.42, 0, 0.30), 0.25, 0.32, 0.1),
    (0.22, 0.75, 0.22, (0.10, 0, -0.48), -0.35, 0.10, 0.5),
    (0.18, 0.55, 0.18, (-0.38, 0, -0.32), -0.30, 0.35, 1.3),
]))
kit.ecrire(SORTIE_D + '/pieces_donjon.glb')
shutil.copy(PACKS + '/KayKit-Dungeon-Remastered-1.0/LICENSE.txt' if os.path.exists(PACKS + '/KayKit-Dungeon-Remastered-1.0/LICENSE.txt') else D + '/../../LICENSE.txt', SORTIE_D + '/LICENCE_donjon.txt')

# --- kit du cimetière (Halloween Bits) ----------------------------------------------
th = Image.open(H + '/halloweenbits_texture.png').convert('RGB')
th.resize((512, 512), Image.BILINEAR).save(SORTIE_H + '/texture_cimetiere.png', optimize=True)
kit2 = Kit('texture_cimetiere.png', H + '/gravestone.gltf')
for nom, src in [('pierre_tombale', 'gravestone'), ('tombe', 'grave_A'), ('stele_a', 'gravemarker_A'),
                 ('stele_b', 'gravemarker_B'), ('cercueil', 'coffin'), ('os_a', 'bone_A'), ('os_b', 'bone_B'),
                 ('os_c', 'bone_C'), ('crane', 'skull'), ('crane_bougie', 'skull_candle'),
                 ('bougies_cimetiere', 'candle_triple'), ('lanterne', 'lantern_standing'),
                 ('autel', 'shrine_candles'), ('cage_thoracique', 'ribcage')]:
    js, _ = charger(f'{H}/{src}.gltf')
    assert len(js.get('materials', [])) == 1, src
    kit2.piece(nom, kit2.prims_de(f'{H}/{src}.gltf'))
kit2.ecrire(SORTIE_H + '/pieces_cimetiere.glb')
shutil.copy(PACKS + '/KayKit-Halloween-Bits-1.0/addons/kaykit_halloween_bits/Assets/LICENSE.txt', SORTIE_H + '/LICENCE_cimetiere.txt')
print('kits construits')
