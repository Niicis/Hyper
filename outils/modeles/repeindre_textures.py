# Repeint des textures de personnages KayKit (même modèle, autres couleurs).
# Usage : python3 outils/modeles/repeindre_textures.py <dossier du projet>
# Une texture KayKit est une grille de 8 x 4 cases (une couleur en dégradé par case) ; chaque
# case repeinte reçoit une couleur sombre (bas du dégradé) et une couleur claire (haut).
# Les cases (colonne, ligne) utilisées par chaque partie d'un modèle se lisent avec
# outils/decor/lire_glb.py et les coordonnées de texture (UV) des formes.
import sys
from PIL import Image
import numpy as np

PROJET = sys.argv[1]
K = PROJET + '/modeles/kaykit/'


def repeindre(source, sortie, cases):
    image = Image.open(K + source).convert('RGBA')
    A = np.asarray(image).astype(float) / 255.0
    L, H = A.shape[1] // 8, A.shape[0] // 4   # largeur et hauteur d'une case
    B = A.copy()
    for (c, l), (sombre, clair) in cases.items():
        zone = A[l * H:(l + 1) * H, c * L:(c + 1) * L, :3]
        lum = zone @ np.array([0.299, 0.587, 0.114])
        t = (lum - lum.min()) / max(lum.max() - lum.min(), 1e-6)
        s = np.array(sombre); cl = np.array(clair)
        B[l * H:(l + 1) * H, c * L:(c + 1) * L, :3] = s + (cl - s) * t[..., None]
    Image.fromarray((np.clip(B, 0, 1) * 255).astype(np.uint8), 'RGBA').save(K + sortie, optimize=True)
    print(sortie, 'écrit')


# Le Frère de sang (étape 195) : le chevalier du héros, armure noire, cape rouge sang.
repeindre('chevalier_texture.png', 'chevalier_noir_texture.png', {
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
})

# Le Shopper du marché noir (étape 196) : le voleur à capuche, en violet sombre et or.
repeindre('voleur_texture.png', 'voleur_noir_texture.png', {
    (1, 1): ((0.06, 0.03, 0.10), (0.26, 0.14, 0.36)),   # capuche et cape -> violet presque noir
    (0, 1): ((0.10, 0.05, 0.16), (0.34, 0.18, 0.46)),   # tunique -> violet sombre
    (5, 2): ((0.08, 0.05, 0.12), (0.26, 0.18, 0.32)),   # bandes des bras
    (6, 0): ((0.06, 0.04, 0.06), (0.20, 0.15, 0.18)),   # cuir -> brun noir
    (5, 0): ((0.06, 0.04, 0.06), (0.20, 0.15, 0.18)),
    (3, 0): ((0.62, 0.40, 0.08), (1.00, 0.86, 0.40)),   # boucle -> or
    (3, 2): ((0.04, 0.03, 0.06), (0.16, 0.12, 0.20)),   # jambes -> noires
    (7, 1): ((0.03, 0.02, 0.04), (0.12, 0.10, 0.14)),   # bottes -> noires
    (1, 0): ((0.04, 0.03, 0.05), (0.14, 0.12, 0.16)),   # cheveux -> noirs
})

# Le Loup-garou, boss du Glacier (étape 197) : le barbare couvert d'une fourrure sombre,
# des yeux jaunes qui brillent, des haillons bleu nuit et du givre.
repeindre('barbare_texture.png', 'barbare_loup_texture.png', {
    (0, 0): ((0.20, 0.17, 0.19), (0.42, 0.37, 0.40)),   # peau -> fourrure gris-brun
    (1, 0): ((0.06, 0.05, 0.07), (0.22, 0.19, 0.22)),   # cheveux et barbe -> fourrure noire
    (2, 0): ((0.95, 0.62, 0.05), (1.00, 0.92, 0.35)),   # yeux -> jaunes, lumineux
    (6, 0): ((0.12, 0.08, 0.07), (0.28, 0.19, 0.16)),   # cuir -> cuir sombre
    (5, 1): ((0.12, 0.08, 0.07), (0.28, 0.19, 0.16)),
    (0, 1): ((0.08, 0.11, 0.18), (0.22, 0.30, 0.44)),   # tissu bleu -> haillons bleu nuit
    (1, 1): ((0.08, 0.11, 0.18), (0.22, 0.30, 0.44)),
    (2, 1): ((0.60, 0.70, 0.82), (0.90, 0.95, 1.00)),   # bordures claires -> givre
    (3, 0): ((0.14, 0.15, 0.18), (0.36, 0.38, 0.44)),   # métal -> fer noirci
    (7, 0): ((0.08, 0.07, 0.08), (0.22, 0.19, 0.21)),   # cuir foncé, cape -> presque noir
    (7, 1): ((0.10, 0.09, 0.11), (0.26, 0.23, 0.26)),   # bottes
    (3, 2): ((0.10, 0.09, 0.11), (0.30, 0.26, 0.29)),   # jambes -> fourrure sombre
    (7, 2): ((0.20, 0.17, 0.19), (0.42, 0.37, 0.40)),   # bandes des bras -> fourrure
})

# L'Esprit du blizzard (étape 197) : le mage en blanc et bleu glace, la peau pâle, des yeux
# et un bâton qui brillent comme la glace.
repeindre('mage_texture.png', 'mage_glace_texture.png', {
    (0, 1): ((0.58, 0.70, 0.86), (0.90, 0.96, 1.00)),   # robe violette -> blanc bleuté
    (1, 1): ((0.58, 0.70, 0.86), (0.90, 0.96, 1.00)),
    (7, 1): ((0.28, 0.42, 0.64), (0.55, 0.72, 0.90)),   # violet foncé -> bleu glace
    (2, 1): ((0.10, 0.30, 0.60), (0.35, 0.62, 0.92)),   # cape rose -> bleu profond
    (5, 0): ((0.55, 0.80, 0.95), (0.85, 0.97, 1.00)),   # bordures orange -> argent bleuté
    (3, 0): ((0.52, 0.60, 0.72), (0.85, 0.90, 0.97)),   # métal -> argent
    (4, 0): ((0.52, 0.60, 0.72), (0.85, 0.90, 0.97)),
    (0, 0): ((0.60, 0.70, 0.84), (0.86, 0.92, 1.00)),   # peau -> pâle, bleutée
    (7, 2): ((0.60, 0.70, 0.84), (0.86, 0.92, 1.00)),   # mains
    (1, 0): ((0.76, 0.84, 0.95), (0.96, 0.98, 1.00)),   # cheveux -> blancs
    (2, 0): ((0.20, 0.70, 1.00), (0.65, 0.95, 1.00)),   # yeux -> bleu glace lumineux
    (2, 2): ((0.35, 0.80, 1.00), (0.78, 0.97, 1.00)),   # pierres -> glace
    (6, 2): ((0.40, 0.85, 1.00), (0.82, 0.98, 1.00)),   # pierre du bâton -> glace
    (3, 2): ((0.28, 0.38, 0.54), (0.50, 0.62, 0.78)),   # jambes -> gris-bleu
    (3, 1): ((0.52, 0.60, 0.72), (0.85, 0.90, 0.97)),   # métal du bâton -> argent
    (5, 1): ((0.42, 0.50, 0.62), (0.70, 0.78, 0.88)),   # bois du bâton -> bois givré
})

# Le forain de la Loterie (étape 200) : le mage en costume de fête, rouge vif et or, avec des
# bordures crème, comme un présentateur de foire.
repeindre('mage_texture.png', 'mage_forain_texture.png', {
    (0, 1): ((0.45, 0.04, 0.06), (0.92, 0.16, 0.16)),   # robe violette -> rouge vif
    (1, 1): ((0.45, 0.04, 0.06), (0.92, 0.16, 0.16)),
    (7, 1): ((0.26, 0.03, 0.06), (0.56, 0.08, 0.12)),   # violet foncé -> bordeaux
    (2, 1): ((0.70, 0.44, 0.05), (1.00, 0.86, 0.32)),   # cape rose -> or
    (5, 0): ((0.82, 0.76, 0.62), (1.00, 0.97, 0.88)),   # bordures orange -> crème
    (3, 2): ((0.10, 0.08, 0.10), (0.28, 0.24, 0.28)),   # jambes -> pantalon noir
    (2, 0): ((0.15, 0.10, 0.05), (0.40, 0.28, 0.12)),   # yeux -> bruns
})

# La statue du héros, au milieu du hub (étape 202) : le chevalier tout en or.
# Toutes les cases deviennent dorées (des reliefs gardés par le dégradé de chaque case) ;
# la cape et le tabard un peu plus foncés, la peau (le visage) un peu plus claire.
OR = ((0.42, 0.27, 0.05), (1.00, 0.86, 0.42))
statue = {(c, l): OR for c in range(8) for l in range(4)}
statue[(0, 1)] = ((0.34, 0.19, 0.03), (0.80, 0.56, 0.15))   # cape
statue[(1, 1)] = ((0.34, 0.19, 0.03), (0.80, 0.56, 0.15))   # tabard
statue[(0, 0)] = ((0.60, 0.44, 0.12), (1.00, 0.90, 0.55))   # peau
repeindre('chevalier_texture.png', 'chevalier_or_texture.png', statue)

# Buddy, le compagnon de l'élément neutre (étape 220) : un mini-chevalier blanc nacré et or,
# aux couleurs de la carte « ⭐ Neutre ». La peau et les cheveux restent ceux du héros.
repeindre('chevalier_texture.png', 'chevalier_buddy_texture.png', {
    (3, 0): ((0.55, 0.53, 0.50), (0.98, 0.97, 0.93)),   # armure (acier) -> blanc nacré
    (7, 0): ((0.42, 0.40, 0.37), (0.82, 0.80, 0.75)),   # armure sombre -> gris perle
    (4, 0): ((0.36, 0.34, 0.31), (0.70, 0.68, 0.63)),
    (7, 1): ((0.36, 0.34, 0.31), (0.70, 0.68, 0.63)),
    (2, 1): ((0.45, 0.43, 0.40), (0.86, 0.84, 0.79)),
    (6, 0): ((0.45, 0.34, 0.18), (0.80, 0.66, 0.42)),   # cuir -> cuir clair
    (0, 1): ((0.55, 0.36, 0.06), (1.00, 0.84, 0.36)),   # cape -> or
    (1, 1): ((0.55, 0.36, 0.06), (1.00, 0.84, 0.36)),   # tabard -> or
    (3, 1): ((0.50, 0.50, 0.52), (0.95, 0.95, 0.97)),   # épée et bouclier -> argent
    (5, 1): ((0.52, 0.34, 0.05), (1.00, 0.82, 0.30)),   # poignée, bord du bouclier -> or
    (6, 1): ((0.60, 0.40, 0.06), (1.00, 0.90, 0.45)),   # blason -> or clair
})

# Les 4 évolutions de Buddy (étape 224), au niveau neutre 14. Chacune garde un peu d'or
# (les couleurs de la carte « ⭐ Neutre ») et prend la couleur de sa carte neutre préférée.
# Puissance : un petit barbare berserker, rouge sang et or, cheveux de feu.
repeindre('barbare_texture.png', 'barbare_puissance_texture.png', {
    (0, 1): ((0.32, 0.02, 0.03), (0.80, 0.10, 0.08)),   # tissu bleu -> rouge sang
    (1, 1): ((0.32, 0.02, 0.03), (0.80, 0.10, 0.08)),
    (2, 1): ((0.60, 0.40, 0.06), (1.00, 0.86, 0.36)),   # bordures claires -> or
    (7, 0): ((0.20, 0.02, 0.03), (0.50, 0.06, 0.06)),   # cuir foncé, cape -> rouge sombre
    (6, 0): ((0.16, 0.09, 0.05), (0.40, 0.24, 0.12)),   # cuir -> brun foncé
    (5, 1): ((0.16, 0.09, 0.05), (0.40, 0.24, 0.12)),
    (3, 0): ((0.18, 0.17, 0.20), (0.62, 0.60, 0.64)),   # métal -> fer sombre
    (1, 0): ((0.55, 0.12, 0.02), (1.00, 0.45, 0.10)),   # cheveux et barbe -> roux flamboyant
    (7, 2): ((0.60, 0.40, 0.06), (1.00, 0.86, 0.36)),   # bandes des bras -> or
})

# Vigueur : un petit paladin guérisseur, armure blanche, cape et tabard vert émeraude.
repeindre('chevalier_texture.png', 'chevalier_vigueur_texture.png', {
    (3, 0): ((0.58, 0.60, 0.56), (0.98, 0.99, 0.96)),   # armure (acier) -> blanc
    (7, 0): ((0.38, 0.46, 0.40), (0.76, 0.84, 0.78)),   # armure sombre -> gris vert pâle
    (4, 0): ((0.32, 0.40, 0.34), (0.66, 0.74, 0.68)),
    (7, 1): ((0.32, 0.40, 0.34), (0.66, 0.74, 0.68)),
    (2, 1): ((0.40, 0.48, 0.42), (0.80, 0.88, 0.82)),
    (6, 0): ((0.40, 0.30, 0.16), (0.76, 0.62, 0.40)),   # cuir -> cuir clair
    (0, 1): ((0.02, 0.30, 0.16), (0.12, 0.78, 0.42)),   # cape -> vert émeraude
    (1, 1): ((0.02, 0.36, 0.20), (0.16, 0.86, 0.50)),   # tabard -> vert vif
    (3, 1): ((0.50, 0.52, 0.52), (0.95, 0.97, 0.96)),   # épée et bouclier -> argent
    (5, 1): ((0.52, 0.34, 0.05), (1.00, 0.82, 0.30)),   # poignée, bord du bouclier -> or
    (6, 1): ((0.10, 0.55, 0.30), (0.55, 1.00, 0.70)),   # blason -> vert lumineux
})

# Agilité : un petit voleur des bois, capuche vert feuille, bandes et boucle dorées.
repeindre('voleur_texture.png', 'voleur_agilite_texture.png', {
    (1, 1): ((0.06, 0.26, 0.08), (0.30, 0.70, 0.22)),   # capuche et cape -> vert feuille
    (0, 1): ((0.16, 0.36, 0.10), (0.56, 0.86, 0.34)),   # tunique -> vert clair
    (5, 2): ((0.60, 0.40, 0.06), (1.00, 0.86, 0.36)),   # bandes des bras -> or
    (6, 0): ((0.26, 0.16, 0.08), (0.56, 0.40, 0.22)),   # cuir -> brun clair
    (5, 0): ((0.26, 0.16, 0.08), (0.56, 0.40, 0.22)),
    (3, 0): ((0.62, 0.40, 0.08), (1.00, 0.86, 0.40)),   # boucle -> or
    (3, 2): ((0.06, 0.16, 0.06), (0.20, 0.40, 0.16)),   # jambes -> vert sombre
    (7, 1): ((0.14, 0.09, 0.05), (0.36, 0.24, 0.14)),   # bottes -> brunes
})

# Concentration : un petit mage, robe bleu roi, cape violette, bordures dorées et pierres
# bleu ciel qui brillent.
repeindre('mage_texture.png', 'mage_concentration_texture.png', {
    (0, 1): ((0.04, 0.10, 0.40), (0.20, 0.38, 0.95)),   # robe violette -> bleu roi
    (1, 1): ((0.04, 0.10, 0.40), (0.20, 0.38, 0.95)),
    (7, 1): ((0.06, 0.04, 0.22), (0.18, 0.14, 0.52)),   # violet foncé -> indigo
    (2, 1): ((0.24, 0.06, 0.42), (0.62, 0.30, 0.95)),   # cape rose -> violet
    (5, 0): ((0.60, 0.40, 0.06), (1.00, 0.86, 0.36)),   # bordures orange -> or
    (2, 2): ((0.10, 0.60, 0.95), (0.60, 0.95, 1.00)),   # pierres -> bleu ciel lumineux
    (6, 2): ((0.10, 0.60, 0.95), (0.60, 0.95, 1.00)),   # pierre du bâton -> bleu ciel
    (2, 0): ((0.10, 0.55, 1.00), (0.55, 0.90, 1.00)),   # yeux -> bleus, lumineux
})

# Les 5 tenues du héros (étape 235, choisies chez Zango, onglet « Sapologie ») : le même
# chevalier, d'autres couleurs. Les pièces d'armure (casque, cape, bouclier) et les ornements
# sur la tête sont dans les fiches donnees/modeles/chevalier_*.tres et construire_tenues.py.
# Paladin d'ivoire : armure ivoire et or, cape et blason bleu roi.
repeindre('chevalier_texture.png', 'chevalier_ivoire_texture.png', {
    (3, 0): ((0.62, 0.58, 0.50), (1.00, 0.97, 0.88)),   # armure (acier)
    (7, 0): ((0.50, 0.36, 0.10), (0.95, 0.80, 0.40)),   # armure sombre
    (4, 0): ((0.42, 0.30, 0.08), (0.85, 0.70, 0.32)),
    (7, 1): ((0.45, 0.32, 0.08), (0.85, 0.70, 0.32)),
    (2, 1): ((0.55, 0.50, 0.42), (0.90, 0.86, 0.76)),
    (6, 0): ((0.40, 0.28, 0.16), (0.72, 0.56, 0.36)),   # cuir
    (0, 1): ((0.06, 0.10, 0.35), (0.22, 0.38, 0.85)),   # cape
    (1, 1): ((0.70, 0.52, 0.12), (1.00, 0.90, 0.50)),   # tabard
    (3, 1): ((0.55, 0.56, 0.60), (0.97, 0.97, 1.00)),   # épée et bouclier
    (5, 1): ((0.55, 0.38, 0.06), (1.00, 0.84, 0.36)),   # poignée, bord du bouclier
    (6, 1): ((0.08, 0.14, 0.45), (0.25, 0.42, 0.90)),   # blason
})
# Chef de clan : fer sombre, fourrure et cuir bruns, cape vert mousse (casque à cornes).
repeindre('chevalier_texture.png', 'chevalier_clan_texture.png', {
    (3, 0): ((0.16, 0.17, 0.19), (0.50, 0.52, 0.55)),   # armure (acier)
    (7, 0): ((0.18, 0.11, 0.06), (0.45, 0.30, 0.18)),   # armure sombre
    (4, 0): ((0.18, 0.11, 0.06), (0.45, 0.30, 0.18)),
    (7, 1): ((0.18, 0.11, 0.06), (0.45, 0.30, 0.18)),
    (2, 1): ((0.22, 0.15, 0.09), (0.50, 0.36, 0.22)),
    (6, 0): ((0.30, 0.14, 0.06), (0.62, 0.34, 0.16)),   # cuir
    (0, 1): ((0.08, 0.18, 0.06), (0.30, 0.48, 0.20)),   # cape
    (1, 1): ((0.55, 0.45, 0.25), (0.85, 0.75, 0.50)),   # tabard
    (3, 1): ((0.25, 0.26, 0.28), (0.62, 0.64, 0.66)),   # épée et bouclier
    (5, 1): ((0.22, 0.12, 0.06), (0.48, 0.30, 0.16)),   # poignée, bord du bouclier
    (6, 1): ((0.08, 0.20, 0.08), (0.26, 0.46, 0.22)),   # blason
})
# Nomade des sables : armure couleur de sable, terre cuite et turquoise, laiton (sans cape).
repeindre('chevalier_texture.png', 'chevalier_sables_texture.png', {
    (3, 0): ((0.55, 0.44, 0.28), (0.95, 0.86, 0.66)),   # armure (acier)
    (7, 0): ((0.40, 0.16, 0.08), (0.78, 0.42, 0.24)),   # armure sombre
    (4, 0): ((0.40, 0.16, 0.08), (0.78, 0.42, 0.24)),
    (7, 1): ((0.40, 0.16, 0.08), (0.78, 0.42, 0.24)),
    (2, 1): ((0.40, 0.16, 0.08), (0.78, 0.42, 0.24)),
    (6, 0): ((0.36, 0.22, 0.10), (0.68, 0.48, 0.28)),   # cuir
    (0, 1): ((0.02, 0.32, 0.34), (0.20, 0.75, 0.72)),   # cape
    (1, 1): ((0.10, 0.50, 0.50), (0.50, 0.90, 0.85)),   # tabard
    (3, 1): ((0.48, 0.36, 0.14), (0.92, 0.80, 0.48)),   # épée et bouclier
    (5, 1): ((0.02, 0.36, 0.38), (0.25, 0.78, 0.75)),   # poignée, bord du bouclier
    (6, 1): ((0.42, 0.16, 0.08), (0.80, 0.42, 0.22)),   # blason
})
# Légionnaire de bronze : armure de bronze, cape et crête cramoisies, tabard crème.
repeindre('chevalier_texture.png', 'chevalier_bronze_texture.png', {
    (3, 0): ((0.36, 0.20, 0.07), (0.92, 0.62, 0.30)),   # armure (acier)
    (7, 0): ((0.22, 0.12, 0.05), (0.55, 0.34, 0.14)),   # armure sombre
    (4, 0): ((0.22, 0.12, 0.05), (0.55, 0.34, 0.14)),
    (7, 1): ((0.22, 0.12, 0.05), (0.55, 0.34, 0.14)),
    (2, 1): ((0.30, 0.17, 0.06), (0.70, 0.45, 0.20)),
    (6, 0): ((0.24, 0.12, 0.06), (0.52, 0.30, 0.14)),   # cuir
    (0, 1): ((0.32, 0.03, 0.05), (0.80, 0.12, 0.14)),   # cape
    (1, 1): ((0.70, 0.64, 0.52), (0.98, 0.95, 0.86)),   # tabard
    (3, 1): ((0.40, 0.22, 0.08), (0.95, 0.66, 0.32)),   # épée et bouclier
    (5, 1): ((0.30, 0.03, 0.05), (0.70, 0.10, 0.12)),   # poignée, bord du bouclier
    (6, 1): ((0.32, 0.03, 0.05), (0.78, 0.12, 0.14)),   # blason
})
# Prince de la nuit : acier bleu nuit, cape violette, argent ; tête nue aux cheveux sombres.
repeindre('chevalier_texture.png', 'chevalier_nuit_texture.png', {
    (3, 0): ((0.08, 0.10, 0.20), (0.36, 0.42, 0.62)),   # armure (acier)
    (7, 0): ((0.05, 0.06, 0.12), (0.20, 0.22, 0.36)),   # armure sombre
    (4, 0): ((0.05, 0.06, 0.12), (0.20, 0.22, 0.36)),
    (7, 1): ((0.05, 0.06, 0.12), (0.20, 0.22, 0.36)),
    (2, 1): ((0.07, 0.08, 0.16), (0.28, 0.30, 0.46)),
    (6, 0): ((0.12, 0.06, 0.16), (0.32, 0.20, 0.40)),   # cuir
    (0, 1): ((0.16, 0.04, 0.30), (0.50, 0.22, 0.80)),   # cape
    (1, 1): ((0.60, 0.62, 0.70), (0.95, 0.96, 1.00)),   # tabard
    (3, 1): ((0.55, 0.58, 0.68), (0.95, 0.97, 1.00)),   # épée et bouclier
    (5, 1): ((0.18, 0.06, 0.32), (0.52, 0.26, 0.80)),   # poignée, bord du bouclier
    (6, 1): ((0.30, 0.12, 0.50), (0.70, 0.48, 0.95)),   # blason
    (1, 0): ((0.05, 0.05, 0.10), (0.22, 0.22, 0.34)),   # cheveux
})

# Les ennemis du Volcan (étape 238).
# Le Pyromancien : le mage en robe de cendre et de braise, cape de flammes, peau grise,
# yeux et pierres couleur de feu.
repeindre('mage_texture.png', 'mage_feu_texture.png', {
    (0, 1): ((0.16, 0.04, 0.03), (0.46, 0.10, 0.06)),   # robe violette -> rouge sombre
    (1, 1): ((0.16, 0.04, 0.03), (0.46, 0.10, 0.06)),
    (7, 1): ((0.05, 0.03, 0.03), (0.18, 0.08, 0.06)),   # violet foncé -> presque noir
    (2, 1): ((0.70, 0.22, 0.02), (1.00, 0.62, 0.12)),   # cape rose -> flammes
    (5, 0): ((0.60, 0.38, 0.05), (1.00, 0.82, 0.30)),   # bordures orange -> or
    (3, 0): ((0.22, 0.14, 0.08), (0.55, 0.38, 0.22)),   # métal -> bronze sombre
    (4, 0): ((0.22, 0.14, 0.08), (0.55, 0.38, 0.22)),
    (0, 0): ((0.36, 0.32, 0.30), (0.62, 0.56, 0.52)),   # peau -> grise, comme la cendre
    (7, 2): ((0.36, 0.32, 0.30), (0.62, 0.56, 0.52)),   # mains
    (1, 0): ((0.04, 0.03, 0.03), (0.16, 0.12, 0.10)),   # cheveux -> noirs
    (2, 0): ((1.00, 0.45, 0.05), (1.00, 0.85, 0.35)),   # yeux -> braises
    (2, 2): ((1.00, 0.35, 0.05), (1.00, 0.80, 0.30)),   # pierres -> feu
    (6, 2): ((1.00, 0.35, 0.05), (1.00, 0.80, 0.30)),   # pierre du bâton -> feu
    (3, 2): ((0.08, 0.05, 0.04), (0.24, 0.16, 0.12)),   # jambes -> charbon
    (3, 1): ((0.22, 0.14, 0.08), (0.55, 0.38, 0.22)),   # métal du bâton -> bronze
    (5, 1): ((0.10, 0.06, 0.04), (0.30, 0.18, 0.10)),   # bois du bâton -> bois brûlé
})

# Le Squelette calciné : des os noircis par le feu, une armure de fer brûlé, des haillons
# rouge braise et des yeux (et des pièces de casque) de magma.
repeindre('squelette_texture.png', 'squelette_calcine_texture.png', {
    (1, 1): ((0.07, 0.05, 0.04), (0.34, 0.24, 0.18)),   # os -> noircis
    (3, 0): ((0.08, 0.07, 0.07), (0.32, 0.28, 0.26)),   # armure -> fer brûlé
    (6, 0): ((0.10, 0.04, 0.02), (0.30, 0.12, 0.05)),   # cuir -> brûlé
    (7, 0): ((0.10, 0.04, 0.02), (0.30, 0.12, 0.05)),
    (2, 2): ((0.35, 0.05, 0.02), (0.85, 0.25, 0.05)),   # cape -> rouge braise
    (7, 3): ((1.00, 0.50, 0.05), (1.00, 0.90, 0.40)),   # yeux -> magma
    (4, 0): ((0.80, 0.25, 0.02), (1.00, 0.65, 0.15)),   # détails du casque -> magma
    (6, 2): ((0.80, 0.25, 0.02), (1.00, 0.65, 0.15)),
    (2, 0): ((0.80, 0.25, 0.02), (1.00, 0.65, 0.15)),
})

# Le Roi des cendres, boss du Volcan (étape 239) : le barbare en géant d'obsidienne et de lave.
# Peau de charbon, barbe et cheveux en flammes, yeux de braise, tissus en lave, cuir et métal
# d'obsidienne, bordures d'or terni.
repeindre('barbare_texture.png', 'barbare_cendres_texture.png', {
    (0, 0): ((0.16, 0.12, 0.12), (0.38, 0.30, 0.28)),   # peau -> charbon
    (1, 0): ((0.85, 0.30, 0.03), (1.00, 0.75, 0.20)),   # cheveux et barbe -> flammes
    (2, 0): ((1.00, 0.70, 0.10), (1.00, 0.95, 0.50)),   # yeux -> braise
    (6, 0): ((0.05, 0.04, 0.05), (0.20, 0.17, 0.20)),   # cuir -> obsidienne
    (5, 1): ((0.05, 0.04, 0.05), (0.20, 0.17, 0.20)),
    (7, 0): ((0.04, 0.03, 0.04), (0.16, 0.13, 0.15)),   # cuir foncé, cape -> noir
    (0, 1): ((0.55, 0.08, 0.02), (1.00, 0.42, 0.06)),   # tissu bleu -> lave
    (1, 1): ((0.55, 0.08, 0.02), (1.00, 0.42, 0.06)),
    (2, 1): ((0.60, 0.35, 0.05), (1.00, 0.75, 0.30)),   # bordures claires -> or terni
    (3, 0): ((0.06, 0.05, 0.07), (0.30, 0.28, 0.34)),   # métal -> obsidienne
    (7, 1): ((0.05, 0.04, 0.05), (0.18, 0.15, 0.17)),   # bottes -> noires
    (3, 2): ((0.08, 0.06, 0.06), (0.24, 0.19, 0.18)),   # jambes -> cendre sombre
    (7, 2): ((0.55, 0.08, 0.02), (1.00, 0.42, 0.06)),   # bandes des bras -> lave
})

# La tenue Ninja de l'ombre (étape 242) : le voleur à capuche en bleu nuit presque noir, bandes
# rouges aux bras (comme son écharpe), cuir et bottes noirs, boucle d'acier.
repeindre('voleur_texture.png', 'voleur_ninja_texture.png', {
    (1, 1): ((0.04, 0.05, 0.09), (0.17, 0.19, 0.30)),   # capuche -> bleu nuit
    (0, 1): ((0.06, 0.07, 0.11), (0.22, 0.24, 0.34)),   # tunique -> bleu nuit plus clair
    (5, 2): ((0.35, 0.03, 0.05), (0.80, 0.10, 0.12)),   # bandes des bras -> rouge
    (5, 0): ((0.05, 0.04, 0.05), (0.18, 0.15, 0.17)),   # cuir -> noir
    (6, 0): ((0.05, 0.04, 0.05), (0.18, 0.15, 0.17)),
    (3, 0): ((0.35, 0.37, 0.42), (0.80, 0.82, 0.88)),   # boucle -> acier
    (3, 2): ((0.05, 0.06, 0.10), (0.18, 0.20, 0.30)),   # jambes -> bleu nuit
    (7, 1): ((0.03, 0.03, 0.04), (0.12, 0.12, 0.15)),   # bottes -> noires
    (1, 0): ((0.03, 0.03, 0.04), (0.12, 0.11, 0.13)),   # cheveux -> noirs
})

# Para, le héraut de la salle d'entrée (étape 249) : le mage en bleu nuit et argent.
PARA = {
    (0, 1): ((0.03, 0.06, 0.16), (0.14, 0.24, 0.48)),   # robe violette -> bleu nuit
    (1, 1): ((0.03, 0.06, 0.16), (0.14, 0.24, 0.48)),
    (7, 1): ((0.02, 0.03, 0.08), (0.08, 0.12, 0.26)),   # violet foncé -> presque noir
    (2, 1): ((0.40, 0.42, 0.50), (0.86, 0.88, 0.95)),   # cape rose -> argent
    (5, 0): ((0.55, 0.58, 0.66), (0.95, 0.96, 1.00)),   # bordures orange -> argent clair
    (2, 2): ((0.70, 0.55, 0.10), (1.00, 0.90, 0.45)),   # pierres -> or
    (6, 2): ((0.70, 0.55, 0.10), (1.00, 0.90, 0.45)),   # pierre du bâton -> or
}
repeindre('mage_texture.png', 'mage_para_texture.png', PARA)

# Doxe, le marchand de la salle d'entrée (étape 249) : le voleur à capuche en bleu Essence.
DOXE = {
    (1, 1): ((0.03, 0.10, 0.22), (0.16, 0.42, 0.72)),   # capuche et cape -> bleu profond
    (0, 1): ((0.06, 0.24, 0.36), (0.30, 0.72, 0.92)),   # tunique -> bleu Essence
    (5, 2): ((0.05, 0.16, 0.26), (0.22, 0.50, 0.70)),   # bandes des bras
    (3, 0): ((0.40, 0.75, 0.95), (0.85, 0.98, 1.00)),   # boucle -> cristal
    (3, 2): ((0.04, 0.06, 0.10), (0.16, 0.20, 0.28)),   # jambes -> sombres
    (7, 1): ((0.03, 0.04, 0.06), (0.14, 0.16, 0.20)),   # bottes -> noires
}
repeindre('voleur_texture.png', 'voleur_doxe_texture.png', DOXE)

# L'Écho des Ruines, second boss des Ruines (étape 251) : le mage taillé dans la pierre des ruines,
# yeux et pierres d'un bleu pâle d'écho.
repeindre('mage_texture.png', 'mage_pierre_texture.png', {
    (0, 1): ((0.34, 0.33, 0.30), (0.66, 0.64, 0.59)),   # robe violette -> pierre grise
    (1, 1): ((0.34, 0.33, 0.30), (0.66, 0.64, 0.59)),
    (7, 1): ((0.20, 0.20, 0.19), (0.42, 0.41, 0.38)),   # violet foncé -> pierre sombre
    (2, 1): ((0.24, 0.32, 0.34), (0.48, 0.60, 0.62)),   # cape rose -> pierre bleutée (mousse)
    (5, 0): ((0.36, 0.62, 0.70), (0.70, 0.92, 1.00)),   # bordures orange -> bleu d'écho
    (3, 0): ((0.30, 0.28, 0.24), (0.58, 0.55, 0.48)),   # métal -> pierre ancienne
    (4, 0): ((0.30, 0.28, 0.24), (0.58, 0.55, 0.48)),
    (0, 0): ((0.48, 0.47, 0.44), (0.74, 0.72, 0.68)),   # peau -> pierre claire
    (7, 2): ((0.48, 0.47, 0.44), (0.74, 0.72, 0.68)),   # mains
    (1, 0): ((0.40, 0.39, 0.36), (0.62, 0.60, 0.56)),   # cheveux -> pierre
    (2, 0): ((0.35, 0.80, 1.00), (0.80, 0.97, 1.00)),   # yeux -> bleu d'écho lumineux
    (2, 2): ((0.35, 0.80, 1.00), (0.80, 0.97, 1.00)),   # pierres -> bleu d'écho
    (6, 2): ((0.35, 0.80, 1.00), (0.80, 0.97, 1.00)),   # pierre du bâton -> bleu d'écho
    (3, 2): ((0.22, 0.21, 0.20), (0.44, 0.42, 0.40)),   # jambes -> pierre sombre
})


# La Dame aux Cierges, second boss de la Crypte (étape 252) : la mage en robe de deuil noire et
# violette, voile couleur de cire, peau blême, cheveux blancs, bordures dorées de chandelle.
repeindre('mage_texture.png', 'mage_cierges_texture.png', {
    (0, 1): ((0.06, 0.04, 0.09), (0.24, 0.17, 0.32)),   # robe violette -> deuil noir-violet
    (1, 1): ((0.06, 0.04, 0.09), (0.24, 0.17, 0.32)),
    (7, 1): ((0.03, 0.02, 0.05), (0.14, 0.10, 0.20)),   # violet foncé -> presque noir
    (2, 1): ((0.62, 0.58, 0.48), (0.96, 0.92, 0.80)),   # cape rose -> voile couleur de cire
    (5, 0): ((0.62, 0.40, 0.12), (1.00, 0.80, 0.42)),   # bordures orange -> or de chandelle
    (3, 0): ((0.30, 0.26, 0.20), (0.62, 0.55, 0.42)),   # métal -> laiton terni
    (4, 0): ((0.30, 0.26, 0.20), (0.62, 0.55, 0.42)),
    (0, 0): ((0.62, 0.64, 0.70), (0.86, 0.88, 0.93)),   # peau -> blême
    (7, 2): ((0.62, 0.64, 0.70), (0.86, 0.88, 0.93)),   # mains
    (1, 0): ((0.78, 0.78, 0.82), (0.98, 0.98, 1.00)),   # cheveux -> blancs
    (2, 0): ((0.95, 0.70, 0.30), (1.00, 0.92, 0.60)),   # yeux -> or de flamme
    (2, 2): ((0.95, 0.70, 0.30), (1.00, 0.92, 0.60)),   # pierres -> or de flamme
    (3, 2): ((0.04, 0.03, 0.06), (0.18, 0.14, 0.24)),   # jambes -> noir-violet
})


# La Valseuse de givre, second boss du Glacier (étape 253) : la voleuse à capuche en patineuse :
# capuche et cape blanc givré, tunique bleu glace, bandes et boucle de cristal, bottes argent.
repeindre('voleur_texture.png', 'voleur_givre_texture.png', {
    (1, 1): ((0.62, 0.72, 0.82), (0.96, 0.98, 1.00)),   # capuche et cape -> blanc givré
    (0, 1): ((0.22, 0.44, 0.66), (0.58, 0.82, 0.98)),   # tunique -> bleu glace
    (5, 2): ((0.40, 0.72, 0.92), (0.82, 0.96, 1.00)),   # bandes des bras -> cristal
    (5, 0): ((0.30, 0.40, 0.52), (0.66, 0.78, 0.90)),   # cuir -> argent bleuté
    (6, 0): ((0.30, 0.40, 0.52), (0.66, 0.78, 0.90)),
    (3, 0): ((0.45, 0.80, 0.98), (0.88, 0.99, 1.00)),   # boucle -> cristal
    (3, 2): ((0.16, 0.30, 0.48), (0.42, 0.62, 0.84)),   # jambes -> bleu nuit glacé
    (7, 1): ((0.55, 0.62, 0.70), (0.92, 0.95, 1.00)),   # bottes -> patins d'argent
    (1, 0): ((0.80, 0.86, 0.92), (0.98, 0.99, 1.00)),   # cheveux -> blancs
    (0, 0): ((0.66, 0.72, 0.80), (0.90, 0.93, 0.98)),   # peau -> pâle et froide
})
