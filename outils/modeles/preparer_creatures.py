# Prépare les modèles des créatures du Glacier (étape 197), à partir de deux modèles libres :
#   - le renard « Fox » (exemples glTF de Khronos) -> le loup des glaces et le loup alpha ;
#   - le robot « RobotExpressive » (Quaternius) -> le golem de glace.
# Usage : python3 outils/modeles/preparer_creatures.py <dossier des téléchargements> <dossier du projet>
# Le dossier des téléchargements doit contenir Fox.glb et RobotExpressive.glb.
# Ce que fait le script :
#   - met les modèles en MÈTRES (le renard est en centimètres ; le robot a une échelle 100
#     cachée dans son squelette, qui grossirait 100 fois le contour du style toon) ;
#   - garde seulement les animations utiles ;
#   - repeint : la texture du renard (gris-bleu glacé, yeux lumineux), les couleurs du robot
#     (bleu glace, blanc givré, bleu nuit).
import os
import struct
import sys

import numpy as np
from PIL import Image
import io

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, '..', 'decor'))
from lire_glb import lire  # noqa: E402
from preparer_modele import preparer, ecrire_glb  # noqa: E402

TELECHARGEMENTS = sys.argv[1]
PROJET = sys.argv[2]
SORTIE = os.path.join(PROJET, 'modeles', 'creatures')
os.makedirs(SORTIE, exist_ok=True)


# --- Outils de lecture/écriture des nombres du binaire ---------------------------------------

def _vue_flottants(js, binaire, index):
    # Les nombres (float) d'un accessor, sous forme de tableau numpy (lignes = éléments).
    acc = js['accessors'][index]
    assert acc['componentType'] == 5126 and 'sparse' not in acc
    taille = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[acc['type']]
    vue = js['bufferViews'][acc['bufferView']]
    debut = vue.get('byteOffset', 0) + acc.get('byteOffset', 0)
    pas = vue.get('byteStride', 4 * taille)
    lignes = []
    for i in range(acc['count']):
        lignes.append(struct.unpack_from('<%df' % taille, binaire, debut + i * pas))
    return np.array(lignes, dtype=np.float64), debut, pas, taille


def _ecrire_flottants(js, binaire, index, valeurs):
    _, debut, pas, taille = _vue_flottants(js, binaire, index)
    for i, ligne in enumerate(valeurs):
        struct.pack_into('<%df' % taille, binaire, debut + i * pas, *[float(x) for x in ligne])
    acc = js['accessors'][index]
    if 'min' in acc:
        acc['min'] = [float(x) for x in valeurs.min(axis=0)]
        acc['max'] = [float(x) for x in valeurs.max(axis=0)]


def _sous_arbre(js, racine):
    noeuds, pile = set(), list(js['nodes'][racine].get('children', []))
    while pile:
        i = pile.pop()
        noeuds.add(i)
        pile.extend(js['nodes'][i].get('children', []))
    return noeuds


def changer_unite(js, binaire, facteur, noeuds):
    # Multiplie toutes les longueurs par « facteur » : positions des formes (et de leurs
    # expressions), déplacements des nœuds donnés, déplacements animés, et la partie
    # « déplacement » des matrices du squelette (inverseBindMatrices).
    # Le modèle garde ainsi la même allure, à une autre taille.
    positions = set()
    for m in js['meshes']:
        for p in m['primitives']:
            positions.add(p['attributes']['POSITION'])
            for cible in p.get('targets', []):
                if 'POSITION' in cible:
                    positions.add(cible['POSITION'])
    for index in positions:
        valeurs = _vue_flottants(js, binaire, index)[0]
        _ecrire_flottants(js, binaire, index, valeurs * facteur)
    for i in noeuds:
        n = js['nodes'][i]
        if 'translation' in n:
            n['translation'] = [x * facteur for x in n['translation']]
    sorties = set()
    for a in js.get('animations', []):
        for canal in a['channels']:
            if canal['target']['path'] == 'translation' and canal['target'].get('node') in noeuds:
                sorties.add(a['samplers'][canal['sampler']]['output'])
    for index in sorties:
        valeurs = _vue_flottants(js, binaire, index)[0]
        _ecrire_flottants(js, binaire, index, valeurs * facteur)
    for peau in js.get('skins', []):
        if 'inverseBindMatrices' not in peau:
            continue
        index = peau['inverseBindMatrices']
        valeurs = _vue_flottants(js, binaire, index)[0]
        valeurs[:, 12:15] *= facteur   # colonne du déplacement (matrices rangées par colonnes)
        _ecrire_flottants(js, binaire, index, valeurs)


def _lum(rgb):
    return rgb @ np.array([0.299, 0.587, 0.114])


def _degrade(lum, paliers):
    # paliers : [(luminance, (r, g, b)), ...] triés : la couleur suit la luminance d'origine.
    cles = np.array([p[0] for p in paliers])
    sortie = np.zeros(lum.shape + (3,))
    for canal in range(3):
        sortie[..., canal] = np.interp(lum, cles, [p[1][canal] for p in paliers])
    return sortie


def repeindre_renard(image, paliers, yeux, chemin):
    # Repeint la texture du renard : chaque couleur suit sa luminance d'origine (orange, blanc,
    # brun des pattes, nez noir), sauf le fond olive (qui sert aussi aux YEUX) : il prend la
    # couleur des yeux.
    A = np.asarray(image.convert('RGB').resize((256, 256), Image.LANCZOS)).astype(float) / 255.0
    lum = _lum(A)
    couleur = _degrade(lum, paliers)
    # Le fond olive : rouge à peine plus fort que le vert (le brun et l'orange : bien plus).
    rapport = A[..., 0] / np.maximum(A[..., 1], 1e-3)
    olive = np.clip((1.3 - rapport) / 0.2, 0.0, 1.0) * (lum < 0.4)
    couleur = couleur * (1.0 - olive[..., None]) + np.array(yeux) * olive[..., None]
    Image.fromarray((np.clip(couleur, 0, 1) * 255).astype(np.uint8), 'RGB').save(chemin, optimize=True)
    print(os.path.relpath(chemin, PROJET), 'écrit')


def lineaire(srgb):
    # Les couleurs des matériaux glTF sont « linéaires » : on convertit depuis le sRGB
    # (les couleurs telles qu'on les choisit à l'écran).
    c = np.array(srgb)
    return [float(x) for x in np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)]


# --- Le loup (renard repeint) ------------------------------------------------------------------

def preparer_loup():
    js, binaire = lire(os.path.join(TELECHARGEMENTS, 'Fox.glb'))
    binaire = bytearray(binaire)
    # La texture est dans le fichier : on la lit avant de la remplacer par un fichier à part.
    vue = js['bufferViews'][js['images'][0]['bufferView']]
    debut = vue.get('byteOffset', 0)
    image = Image.open(io.BytesIO(bytes(binaire[debut:debut + vue['byteLength']])))
    repeindre_renard(image, [
        (0.10, (0.04, 0.06, 0.11)),   # nez noir
        (0.22, (0.20, 0.27, 0.40)),   # pattes brunes -> bleu acier sombre
        (0.60, (0.62, 0.72, 0.85)),   # pelage orange -> gris-bleu clair
        (0.98, (0.94, 0.97, 1.00)),   # blanc -> blanc bleuté
    ], (0.45, 0.95, 1.00), os.path.join(SORTIE, 'loup_glace_texture.png'))
    repeindre_renard(image, [
        (0.10, (0.02, 0.02, 0.04)),
        (0.22, (0.08, 0.09, 0.14)),   # pattes -> presque noires
        (0.60, (0.28, 0.32, 0.43)),   # pelage -> gris ardoise sombre
        (0.98, (0.78, 0.84, 0.94)),   # ventre -> gris clair bleuté
    ], (1.00, 0.62, 0.12), os.path.join(SORTIE, 'loup_alpha_texture.png'))
    # Centimètres -> mètres (tout le modèle).
    changer_unite(js, binaire, 0.01, set(range(len(js['nodes']))))
    js['materials'][0]['name'] = 'pelage'
    js, binaire = preparer(js, binaire, {'Survey', 'Walk', 'Run'}, 'loup_glace_texture.png')
    ecrire_glb(js, binaire, os.path.join(SORTIE, 'loup.glb'))
    print('modeles/creatures/loup.glb écrit')


# --- Le golem (robot repeint) ------------------------------------------------------------------

def preparer_golem():
    js, binaire = lire(os.path.join(TELECHARGEMENTS, 'RobotExpressive.glb'))
    binaire = bytearray(binaire)
    # L'échelle 100 cachée : le nœud « RobotArmature » et les mains (formes déformées par le
    # squelette) sont grossis 100 fois. On remet ces échelles à 1 et on grossit à la place
    # les formes et les déplacements : même allure, mais un contour toon à la bonne épaisseur.
    armature = next(i for i, n in enumerate(js['nodes']) if n.get('name') == 'RobotArmature')
    js['nodes'][armature]['scale'] = [1, 1, 1]
    for n in js['nodes']:
        if 'skin' in n:
            n['scale'] = [1, 1, 1]
    changer_unite(js, binaire, 100.0, _sous_arbre(js, armature))
    couleurs = {
        'Main': (0.55, 0.80, 1.00),    # orange -> bleu glace
        'Grey': (0.86, 0.94, 1.00),    # gris -> blanc givré
        'Black': (0.10, 0.16, 0.32),   # noir -> bleu nuit
    }
    for m in js['materials']:
        if m['name'] in couleurs:
            m['pbrMetallicRoughness']['baseColorFactor'] = lineaire(couleurs[m['name']]) + [1.0]
    garder = {'Idle', 'Walking', 'Running', 'Punch', 'Death', 'Jump'}
    js, binaire = preparer(js, binaire, garder, '')
    ecrire_glb(js, binaire, os.path.join(SORTIE, 'golem.glb'))
    print('modeles/creatures/golem.glb écrit')


# --- Les oreilles du Loup-garou ----------------------------------------------------------------

def construire_oreilles():
    # Deux oreilles pointues (des pyramides) à poser sur la tête du barbare. Elles sont
    # dessinées dans le repère de l'os « head » du barbare KayKit (le dessus de la tête est à
    # y = 0,9 ; le visage regarde vers +Z) : le jeu les accroche à cet os (DescriptionModele.
    # objet_tete), elles suivent donc la tête pendant les animations.
    faces = {0: [], 1: []}   # matériau -> triangles (0 = fourrure, 1 = intérieur de l'oreille)
    for cote in (-1.0, 1.0):
        x_in, x_out, y0, z_av, z_ar = 0.16 * cote, 0.47 * cote, 0.80, 0.04, -0.17
        b0, b1 = np.array([x_in, y0, z_av]), np.array([x_out, y0, z_av])
        b2, b3 = np.array([x_out, y0, z_ar]), np.array([x_in, y0, z_ar])
        pointe = np.array([0.42 * cote, 1.32, -0.10])
        centre = (b0 + b1 + b2 + b3) / 4.0
        for (a, b), mat in [((b0, b1), 1), ((b1, b2), 0), ((b2, b3), 0), ((b3, b0), 0)]:
            tri = [a, b, pointe]
            normale = np.cross(b - a, pointe - a)
            # Le triangle doit « regarder » vers l'extérieur (sens des aiguilles inversé sinon).
            if np.dot(normale, (a + b + pointe) / 3.0 - centre) < 0:
                tri = [b, a, pointe]
                normale = -normale
            faces[mat].append((tri, normale / np.linalg.norm(normale)))
    binaire = bytearray()
    js = {'asset': {'version': '2.0', 'generator': 'preparer_creatures.py'},
          'scene': 0, 'scenes': [{'nodes': [0]}],
          'nodes': [{'name': 'OreillesLoup', 'children': [1]}, {'name': 'Oreilles', 'mesh': 0}],
          'materials': [
              {'name': 'fourrure', 'pbrMetallicRoughness': {
                  'baseColorFactor': lineaire((0.30, 0.26, 0.29)) + [1.0], 'metallicFactor': 0.0}},
              {'name': 'interieur', 'pbrMetallicRoughness': {
                  'baseColorFactor': lineaire((0.55, 0.30, 0.34)) + [1.0], 'metallicFactor': 0.0}}],
          'meshes': [{'name': 'Oreilles', 'primitives': []}],
          'accessors': [], 'bufferViews': [], 'buffers': []}
    for mat, triangles in faces.items():
        positions = np.array([p for tri, _ in triangles for p in tri], dtype='<f4')
        normales = np.array([n for _, n in triangles for _ in range(3)], dtype='<f4')
        attributs = {}
        for nom, valeurs in [('POSITION', positions), ('NORMAL', normales)]:
            js['bufferViews'].append({'buffer': 0, 'byteOffset': len(binaire),
                                      'byteLength': valeurs.nbytes})
            acc = {'bufferView': len(js['bufferViews']) - 1, 'componentType': 5126,
                   'count': len(valeurs), 'type': 'VEC3'}
            if nom == 'POSITION':
                acc['min'] = [float(x) for x in valeurs.min(axis=0)]
                acc['max'] = [float(x) for x in valeurs.max(axis=0)]
            js['accessors'].append(acc)
            attributs[nom] = len(js['accessors']) - 1
            binaire += valeurs.tobytes()
        js['meshes'][0]['primitives'].append({'attributes': attributs, 'material': mat})
    js['buffers'] = [{'byteLength': len(binaire)}]
    ecrire_glb(js, binaire, os.path.join(SORTIE, 'oreilles_loup.glb'))
    print('modeles/creatures/oreilles_loup.glb écrit')


preparer_loup()
preparer_golem()
construire_oreilles()
