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

# --- lueurs : ce qui brille dans le noir (flammes, cristaux) ----------------------------
# Une texture « de lueur » est noire, sauf les cases qui brillent (leurs couleurs × force).
# Le jeu l'utilise comme lumière émise par le matériau (emission_texture).
def lueurs(A, cases, chemin, col=COL, lig=LIG):
    B = np.zeros_like(A)
    for (c, l), force in cases.items():
        B[l * lig:(l + 1) * lig, c * col:(c + 1) * col] = A[l * lig:(l + 1) * lig, c * col:(c + 1) * col] * force
    sauver(B, chemin)

lueurs(A, {(7, 2): 1.0}, SORTIE_D + '/lueurs_donjon.png')                         # flammes
lueurs(glacier, {(7, 2): 1.0, (5, 1): 0.55}, SORTIE_D + '/lueurs_glacier.png')   # + cristaux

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
    # Le hub (étape 202) : ruines, armes, malles, étagères...
    ('colonne_cassee', 'column'), ('pilier_armes', 'pillar_decorated'), ('eboulis_grand', 'rubble_large'),
    ('eboulis', 'rubble_half'), ('armes_murales', 'sword_shield'), ('armes_murales_or', 'sword_shield_gold'),
    ('malle', 'trunk_large_A'), ('petite_malle', 'trunk_medium_B'), ('etageres', 'shelves'),
    ('etagere_bougies', 'shelf_small_candles'), ('bouteille_verte', 'bottle_A_labeled_green'),
    ('bouteille_brune', 'bottle_B_brown'), ('tas_pieces', 'coin_stack_large'),
    ('pieces_moyen', 'coin_stack_medium'), ('petite_table', 'table_small_decorated_A'),
    ('caisses_tonneaux', 'box_stacked'), ('tabouret', 'stool'), ('mur_ruine', 'wall_half'),
    ('muret_ruine', 'barrier_colum_half'),
]
for nom, src in PIECES:
    # Les dalles : le dessus de la pierre (y = 0,05 dans le pack) ramené à y = 0 (le niveau du sol).
    sol = nom.startswith('dalle') or nom.startswith('terre')
    kit.piece(nom, kit.prims_de(source(src)), decalage=(0, -0.05, 0) if sol else (0, 0, 0))
# Torche murale : la torche accrochée + la flamme de la torche allumée, posée sur sa cage.
# (Pièces faites pour des murs de 4 m : la torche est accrochée à 2,3 m.)
# Un repère « lumiere_1 » au cœur de la flamme : le jeu y allume la lumière de la torche.
feu = kit.prims_de(source('torch_lit'), case_uv(7, 2), decalage=(0, 0.032, 0.303))
mini, maxi = boite(feu)
kit.piece('torche_murale', kit.prims_de(source('torch_mounted')) + feu, decalage=(0, 2.3, 0),
          lumieres=[((mini + maxi) / 2, 1.0)])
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
# Étape 221 : un petit tas de pierres (l'éboulis en petit), à poser tel quel au sol.
kit.piece('eboulis_petit', mettre_a_l_echelle(kit.prims_de(source('rubble_half')), 0.3))
kit.ecrire(SORTIE_D + '/pieces_donjon.glb')
shutil.copy(PACKS + '/KayKit-Dungeon-Remastered-1.0/LICENSE.txt' if os.path.exists(PACKS + '/KayKit-Dungeon-Remastered-1.0/LICENSE.txt') else D + '/../../LICENSE.txt', SORTIE_D + '/LICENCE_donjon.txt')

# --- kit du cimetière (Halloween Bits) ----------------------------------------------
th = Image.open(H + '/halloweenbits_texture.png').convert('RGB')
# Lueur : la case orange (colonne 2, ligne 3) = le verre de la lanterne et nos flammes.
TH = np.asarray(th).astype(float) / 255.0
lueurs(TH, {(2, 3): 0.8}, SORTIE_H + '/lueurs_cimetiere.png')
# Étape 221 (ruines en plein air) : des verts peints dans des cases grises inutilisées de
# la ligne 3 : sapins verts (3, 3), lierre (4, 3), herbe (5, 3), feuillage des arbres (6, 3).
# Une case peinte va du clair (en haut) au sombre (en bas) ; celle des sapins garde les
# nuances de la case d'origine des sapins jaunes (1, 1).
CH, LH = TH.shape[1] // 8, TH.shape[0] // 4
def degrade(B, case, sombre, clair, source=None):
    c, l = case
    if source is None:
        t = np.linspace(1.0, 0.0, LH)[:, None] * np.ones((1, CH))
    else:
        zone = TH[source[1] * LH:(source[1] + 1) * LH, source[0] * CH:(source[0] + 1) * CH]
        lum = zone @ np.array([0.299, 0.587, 0.114])
        t = (lum - lum.min()) / max(lum.max() - lum.min(), 1e-6)
    s = np.array(sombre); cl = np.array(clair)
    B[l * LH:(l + 1) * LH, c * CH:(c + 1) * CH] = s + (cl - s) * t[..., None]
VERTS = TH.copy()
degrade(VERTS, (3, 3), (0.10, 0.27, 0.17), (0.26, 0.50, 0.26), source=(1, 1))
degrade(VERTS, (4, 3), (0.12, 0.29, 0.11), (0.34, 0.58, 0.20))
degrade(VERTS, (5, 3), (0.36, 0.48, 0.15), (0.64, 0.72, 0.30))
degrade(VERTS, (6, 3), (0.18, 0.36, 0.13), (0.46, 0.66, 0.24))
sauver(VERTS, SORTIE_H + '/texture_cimetiere.png')
U_FLAMME = 0.31                     # au milieu de la case orange
est_meche = lambda uv: 0.88 <= uv[0] <= 0.96 and 0.40 <= uv[1] <= 0.45
est_verre = lambda uv: 0.25 <= uv[0] <= 0.375 and uv[1] >= 0.75
kit2 = Kit('texture_cimetiere.png', H + '/gravestone.gltf')
# Les bougies du pack sont éteintes : on pose une petite flamme sur chaque mèche,
# et un repère de lumière au-dessus du groupe de flammes (taille = force de la lumière).
BOUGIES = {'crane_bougie': 0.6, 'bougies_cimetiere': 0.6, 'autel': 0.7}
for nom, src in [('pierre_tombale', 'gravestone'), ('tombe', 'grave_A'), ('stele_a', 'gravemarker_A'),
                 ('stele_b', 'gravemarker_B'), ('cercueil', 'coffin'), ('os_a', 'bone_A'), ('os_b', 'bone_B'),
                 ('os_c', 'bone_C'), ('crane', 'skull'), ('crane_bougie', 'skull_candle'),
                 ('bougies_cimetiere', 'candle_triple'), ('lanterne', 'lantern_standing'),
                 ('autel', 'shrine_candles'), ('cage_thoracique', 'ribcage'),
                 # Le hub (étape 202) : la clairière (arbres, arche, chemins, lanternes...).
                 ('sapin_or_grand', 'tree_pine_yellow_large'), ('sapin_or_moyen', 'tree_pine_yellow_medium'),
                 ('sapin_or_petit', 'tree_pine_yellow_small'), ('sapin_roux_grand', 'tree_pine_orange_large'),
                 ('sapin_roux_moyen', 'tree_pine_orange_medium'), ('sapin_roux_petit', 'tree_pine_orange_small'),
                 ('arbre_mort_grand', 'tree_dead_large'), ('arbre_mort_moyen', 'tree_dead_medium'),
                 ('arbre_mort_petit', 'tree_dead_small'), ('arche', 'arch'), ('banc', 'bench'),
                 ('poteau_lanterne', 'post_lantern'), ('poteau_crane', 'post_skull'),
                 ('chemin_a', 'path_A'), ('chemin_b', 'path_B'), ('chemin_c', 'path_C'), ('chemin_d', 'path_D'),
                 ('cloture_cassee', 'fence_broken'), ('sanctuaire', 'shrine'), ('plaque', 'plaque')]:
    js, _ = charger(f'{H}/{src}.gltf')
    assert len(js.get('materials', [])) == 1, src
    prims = kit2.prims_de(f'{H}/{src}.gltf')
    lumieres = []
    if nom in BOUGIES:
        hauts = []
        for x, y, z, largeur in meches(prims, est_meche):
            prims.append(flamme((x, y - 0.005, z), largeur * 0.85, largeur * 2.7, U_FLAMME, 0.78, 0.97))
            hauts.append((x, y + largeur * 1.2, z))
        lumieres = [(np.mean(hauts, axis=0), BOUGIES[nom])]
    elif nom in ('lanterne', 'poteau_lanterne'):
        mini, maxi = boite(kit2.prims_de(f'{H}/{src}.gltf', est_verre))
        lumieres = [((mini + maxi) / 2, 0.7)]
    kit2.piece(nom, prims, lumieres=lumieres)
# Étape 221 : la végétation des ruines en plein air (faite ici, voir kit_decor.py).
for taille, anglais in (('grand', 'large'), ('moyen', 'medium'), ('petit', 'small')):
    sapin = kit2.prims_de(f'{H}/tree_pine_yellow_{anglais}.gltf')
    kit2.piece(f'sapin_vert_{taille}', changer_de_case(sapin, (1, 1), (3, 3)))
kit2.piece('arbre_feuillu_a', arbre_feuillu(11, (6, 3), (7, 1), 1.0))
kit2.piece('arbre_feuillu_b', arbre_feuillu(12, (6, 3), (7, 1), 0.8))
kit2.piece('buisson_a', buisson(21, (6, 3), 1.0))
kit2.piece('buisson_b', buisson(22, (4, 3), 0.75))
kit2.piece('touffe_a', touffe(31, (5, 3)))
kit2.piece('touffe_b', touffe(32, (5, 3), brins=5, hauteur=0.3))
# Le lierre pend du haut des murs (repère : haut de la face avant du mur, voir lierre()).
kit2.piece('lierre_a', lierre(41, (4, 3), brins=5, largeur=1.8, longueur=2.4))
kit2.piece('lierre_b', lierre(42, (4, 3), brins=3, largeur=1.0, longueur=2.8))
kit2.piece('lierre_c', lierre(43, (4, 3), brins=4, largeur=1.4, longueur=1.4))
kit2.ecrire(SORTIE_H + '/pieces_cimetiere.glb')
shutil.copy(PACKS + '/KayKit-Halloween-Bits-1.0/addons/kaykit_halloween_bits/Assets/LICENSE.txt', SORTIE_H + '/LICENCE_cimetiere.txt')
print('kits construits')
