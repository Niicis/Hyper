# Construit les ornements des tenues du héros (étape 235) : de petits modèles .glb à poser sur
# la tête du chevalier (DescriptionModele.objet_tete), faits ici en code (aucun téléchargement).
#   - aureole.glb   : une auréole d'or au-dessus du casque (Paladin d'ivoire) ;
#   - cornes.glb    : deux cornes recourbées sur les côtés du casque (Chef de clan) ;
#   - plumet.glb    : une longue plume turquoise plantée à l'arrière du casque (Nomade des sables) ;
#   - crete.glb     : une crête rouge, de l'avant à l'arrière du casque (Légionnaire de bronze) ;
#   - couronne.glb  : une couronne d'argent sur la tête nue (Prince de la nuit) ;
#   - masque_ninja.glb : le masque qui couvre le bas du visage du voleur à capuche, le col de
#     l'écharpe et son nœud dans le dos (Ninja de l'ombre, étape 242). Le masque épouse la forme
#     du visage : il est calculé en lançant des rayons sur la tête de modeles/kaykit/voleur_capuche.glb.
#     (Les longs pans de l'écharpe, qui flottent, sont faits en code : EcharpeFlottante.)
# Usage : python3 outils/modeles/construire_tenues.py <dossier du projet>
# Les formes sont dessinées dans le repère de l'os « head » du chevalier KayKit : le dessus du
# casque est à y = 1,22, ses côtés à x = ±0,55, le visage regarde vers +Z ; le dessus des
# cheveux (tête nue) est vers y = 1,0. Chaque ornement suit donc la tête pendant les animations.
# Les couleurs des tenues (textures repeintes) sont dans repeindre_textures.py.
import math
import os
import sys

import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, '..', 'decor'))
from preparer_modele import ecrire_glb  # noqa: E402


def lineaire(srgb):
    # Les couleurs des matériaux glTF sont « linéaires » : on convertit depuis le sRGB.
    c = np.array(srgb)
    return [float(x) for x in np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)]


# --- Formes de base ----------------------------------------------------------------------------

def _anneaux(chemin, rayons, cotes, aplatir=(1.0, 1.0), ferme=False):
    """Un tube qui suit un chemin (liste de points), avec un rayon par point.
    aplatir = (largeur, épaisseur) de la section. Renvoie une liste de triangles."""
    chemin = np.array(chemin, float)
    n = len(chemin)
    cercles = []
    for i in range(n):
        if ferme:
            avant, apres = chemin[(i - 1) % n], chemin[(i + 1) % n]
        else:
            avant, apres = chemin[max(i - 1, 0)], chemin[min(i + 1, n - 1)]
        t = apres - avant
        t /= np.linalg.norm(t)
        # Deux directions perpendiculaires au chemin, pour dessiner le cercle.
        haut = np.array([0.0, 1.0, 0.0]) if abs(t[1]) < 0.9 else np.array([1.0, 0.0, 0.0])
        a = np.cross(t, haut)
        a /= np.linalg.norm(a)
        b = np.cross(t, a)
        cercle = []
        for k in range(cotes):
            ang = 2 * math.pi * k / cotes
            cercle.append(chemin[i] + rayons[i] * (math.cos(ang) * a * aplatir[0]
                                                   + math.sin(ang) * b * aplatir[1]))
        cercles.append(cercle)
    triangles = []
    tours = n if ferme else n - 1
    for i in range(tours):
        c0, c1 = cercles[i], cercles[(i + 1) % n]
        for k in range(cotes):
            p0, p1 = c0[k], c0[(k + 1) % cotes]
            q0, q1 = c1[k], c1[(k + 1) % cotes]
            # Sens des triangles : ils doivent « regarder » vers l'extérieur (Godot ne dessine
            # pas l'arrière des faces).
            triangles += [[p0, p1, q0], [p1, q1, q0]]
    if not ferme:
        # Fermer les deux bouts (s'ils ont un rayon) : le début regarde vers l'arrière du
        # chemin, la fin vers l'avant.
        for i in (0, n - 1):
            if rayons[i] > 1e-4:
                centre = chemin[i]
                for k in range(cotes):
                    a, b = cercles[i][k], cercles[i][(k + 1) % cotes]
                    triangles.append([centre, b, a] if i == 0 else [centre, a, b])
    return triangles


def _orienter(triangle, dehors):
    """Retourne le triangle si sa face « regarde » vers l'intérieur (dehors = la direction
    de l'extérieur à cet endroit)."""
    a, b, c = (np.array(p, float) for p in triangle)
    if np.dot(np.cross(b - a, c - a), dehors) < 0:
        return [a, c, b]
    return [a, b, c]


def _profil_extrude(points, epaisseur):
    """Un profil plat (points (z, y), dans l'ordre du tour) épaissi en x de ±epaisseur / 2."""
    triangles = []
    e = epaisseur / 2.0
    pts = [np.array(p, float) for p in points]
    centre = sum(pts) / len(pts)
    n = len(pts)
    # Le sens du tour (aire signée) dit de quel côté de chaque bord se trouve l'extérieur.
    aire = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))
    sens = 1.0 if aire > 0 else -1.0
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]
        # Les deux faces plates : l'une regarde vers -x, l'autre vers +x.
        for x in (-e, e):
            tri = [[x, centre[1], centre[0]], [x, a[1], a[0]], [x, b[1], b[0]]]
            triangles.append(_orienter(tri, np.array([x, 0.0, 0.0])))
        # Le bord, entre a et b : il regarde vers l'extérieur du profil.
        dz, dy = b[0] - a[0], b[1] - a[1]
        dehors = np.array([0.0, -dz * sens, dy * sens])
        for tri in ([[-e, a[1], a[0]], [e, a[1], a[0]], [e, b[1], b[0]]],
                    [[-e, a[1], a[0]], [e, b[1], b[0]], [-e, b[1], b[0]]]):
            triangles.append(_orienter(tri, dehors))
    return triangles


def _tourner_x(triangles, angle, centre):
    c, s = math.cos(angle), math.sin(angle)
    R = np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
    centre = np.array(centre)
    return [[R @ (np.array(p) - centre) + centre for p in tri] for tri in triangles]


# --- Les ornements -----------------------------------------------------------------------------

def aureole():
    # Un anneau d'or qui flotte au-dessus du casque, un peu penché vers l'arrière.
    centre = np.array([0.0, 1.55, -0.08])
    chemin = [centre + 0.40 * np.array([math.cos(a), 0.0, math.sin(a)])
              for a in np.linspace(0, 2 * math.pi, 20, endpoint=False)]
    triangles = _anneaux(chemin, [0.05] * 20, 6, ferme=True)
    return {'or': _tourner_x(triangles, math.radians(-18), centre)}


def cornes():
    # Deux cornes qui sortent des côtés du casque, partent vers l'extérieur puis montent.
    triangles = []
    for cote in (-1.0, 1.0):
        chemin = [(0.46 * cote, 0.70, -0.04), (0.66 * cote, 0.78, -0.02),
                  (0.82 * cote, 0.92, 0.00), (0.92 * cote, 1.12, 0.03),
                  (0.94 * cote, 1.32, 0.06), (0.90 * cote, 1.48, 0.08)]
        rayons = [0.15, 0.135, 0.11, 0.08, 0.045, 0.0]
        triangles += _anneaux(chemin, rayons, 7)
    return {'corne': triangles}


def plumet():
    # Une longue plume plantée en haut, à l'arrière du casque, qui part vers le haut et
    # retombe vers l'arrière ; une petite bague dorée la tient.
    # La plume est large de gauche à droite (on la voit bien de dos, comme la caméra) et fine
    # dans l'autre sens.
    chemin = [(0.0, 1.05, -0.30), (0.0, 1.30, -0.38), (0.0, 1.55, -0.52),
              (0.0, 1.76, -0.74), (0.0, 1.88, -0.98), (0.0, 1.90, -1.18)]
    rayons = [0.07, 0.20, 0.26, 0.24, 0.16, 0.0]
    plume = _anneaux(chemin, rayons, 8, aplatir=(1.0, 0.3))
    bague = _anneaux([(0.0, 1.06, -0.29), (0.0, 1.20, -0.33)], [0.09, 0.09], 8)
    return {'plume': plume, 'or': bague}


def crete():
    # Une crête de crin rouge sur le dessus du casque, de l'avant vers l'arrière (comme un
    # casque de légionnaire). Le bas suit l'arrondi du casque ; le haut fait une belle courbe.
    profil = []
    zs = np.linspace(0.42, -0.62, 14)
    for z in zs:   # le dessus, de l'avant vers l'arrière
        t = (0.42 - z) / 1.04
        hauteur = 0.16 + 0.34 * math.sin(math.pi * min(t * 1.15, 1.0))
        profil.append((z, 1.18 - 0.75 * z * z + hauteur))
    for z in zs[::-1]:   # le bas, de l'arrière vers l'avant (un peu dans le casque)
        profil.append((z, 1.14 - 0.75 * z * z))
    return {'crin': _profil_extrude(profil, 0.16)}


def couronne():
    # Une couronne d'argent posée sur la tête nue : un bandeau à 10 côtés, 5 pointes, et une
    # pierre violette devant.
    centre_y, rayon = 0.95, 0.40
    triangles = []
    cotes = 10
    bas, haut = centre_y - 0.06, centre_y + 0.08
    coins = [(rayon * math.cos(2 * math.pi * k / cotes), rayon * math.sin(2 * math.pi * k / cotes))
             for k in range(cotes)]
    for k in range(cotes):
        (x0, z0), (x1, z1) = coins[k], coins[(k + 1) % cotes]
        a, b = np.array([x0, bas, z0]), np.array([x1, bas, z1])
        c, d = np.array([x1 * 1.08, haut, z1 * 1.08]), np.array([x0 * 1.08, haut, z0 * 1.08])
        # Les deux faces (le bandeau est fin : on le voit de dedans et de dehors).
        triangles += [[a, b, c], [a, c, d], [a, c, b], [a, d, c]]
        if k % 2 == 0:   # une pointe sur un côté sur deux
            sommet = (c + d) / 2.0 * np.array([1.04, 1.0, 1.04]) + np.array([0, 0.16, 0])
            triangles += [[d, c, sommet], [c, d, sommet]]
    pierre = _anneaux([(0.0, centre_y + 0.01, rayon * 1.06), (0.0, centre_y + 0.01, rayon * 1.06 + 0.05)],
                      [0.05, 0.03], 6)
    return {'argent': triangles, 'pierre': pierre}


def _tete_du_voleur():
    """Les triangles de la tête du voleur à capuche, dans le repère de l'os « head »."""
    sys.path.insert(0, os.path.join(ICI, '..', 'decor'))
    from lire_glb import lire
    js, binaire = lire(os.path.join(PROJET, 'modeles', 'kaykit', 'voleur_capuche.glb'))

    def tableau(index, colonnes):
        acc = js['accessors'][index]
        vue = js['bufferViews'][acc['bufferView']]
        types = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}
        debut = vue.get('byteOffset', 0) + acc.get('byteOffset', 0)
        return np.frombuffer(binaire, dtype=types[acc['componentType']],
                             count=acc['count'] * colonnes, offset=debut).reshape(-1, colonnes)

    noeuds = js['nodes']
    parents = {e: i for i, n in enumerate(noeuds) for e in n.get('children', [])}
    # Hauteur de l'os « head » au repos : la somme des hauteurs de ses parents.
    i = next(k for k, n in enumerate(noeuds) if n.get('name') == 'head')
    hauteur = 0.0
    while i is not None:
        hauteur += noeuds[i].get('translation', [0, 0, 0])[1]
        i = parents.get(i)
    tete = next(n for n in noeuds if n.get('name') == 'Rogue_Head_Hooded')
    forme = js['meshes'][tete['mesh']]['primitives'][0]
    points = tableau(forme['attributes']['POSITION'], 3).astype(float) - np.array([0, hauteur, 0])
    indices = tableau(forme['indices'], 1).reshape(-1, 3)
    return points[indices]


def _rayon_le_plus_loin(triangles, origine, direction):
    """Distance du point le plus loin où le rayon sort de la tête (None : il ne la touche pas)."""
    a, b, c = triangles[:, 0], triangles[:, 1], triangles[:, 2]
    e1, e2 = b - a, c - a
    p = np.cross(direction, e2)
    det = np.einsum('ij,ij->i', e1, p)
    ok = np.abs(det) > 1e-9
    inv = np.where(ok, 1.0 / np.where(ok, det, 1.0), 0.0)
    t_vec = origine - a
    u = np.einsum('ij,ij->i', t_vec, p) * inv
    q = np.cross(t_vec, e1)
    v = np.einsum('j,ij->i', direction, q) * inv
    t = np.einsum('ij,ij->i', e2, q) * inv
    touche = ok & (u >= 0) & (v >= 0) & (u + v <= 1) & (t > 0)
    return float(t[touche].max()) if touche.any() else None


def masque_ninja():
    # Le masque : une bande de tissu qui suit le visage, du menton jusque sous les yeux (les yeux
    # du voleur sont entre y = 0,30 et 0,43), un peu plus haute sur les joues ; écartée de la peau
    # de « ECART ». Des deux côtés (dessus et dessous), avec un ourlet roulé en haut et en bas.
    tete = _tete_du_voleur()
    ECART = 0.035
    angles = np.radians(np.linspace(-78, 78, 27))
    lignes = 8
    grille = []
    for ligne in range(lignes):
        rang = []
        for angle in angles:
            cote = abs(angle) / math.radians(78)
            haut = 0.265 + 0.05 * cote * cote   # sous les yeux, plus haut sur les joues
            bas = -0.05 + 0.08 * cote          # sous le menton, plus haut sur les côtés
            y = bas + (haut - bas) * ligne / (lignes - 1)
            direction = np.array([math.sin(angle), 0.0, math.cos(angle)])
            origine = np.array([0.0, y, -0.05])
            distance = _rayon_le_plus_loin(tete, origine, direction)
            if distance is None:   # (sous le menton : on garde la distance de la ligne du dessus)
                distance = grille[-1][len(rang)][1] if grille else 0.4
            rang.append((origine + direction * (distance + ECART), distance))
        grille.append(rang)
    points = [[p for p, _ in rang] for rang in grille]
    triangles = []
    for i in range(lignes - 1):
        for k in range(len(angles) - 1):
            a, b = points[i][k], points[i][k + 1]
            c, d = points[i + 1][k + 1], points[i + 1][k]
            triangles += [[a, b, c], [a, c, d]]
    # L'autre côté (le dedans du masque), pour qu'il ne disparaisse sous aucun angle.
    triangles += [[t[0], t[2], t[1]] for t in triangles]
    # Les ourlets : un petit tube le long du bord du haut et du bord du bas.
    for rang in (points[0], points[-1]):
        triangles += _anneaux(rang, [0.022] * len(rang), 6)
    tissu = triangles
    # Le col de l'écharpe autour du cou (sous la tête) et son nœud dans le dos, d'où partent les
    # deux pans qui flottent (faits en code).
    col = []
    tour = [(0.40 * math.cos(a), 0.02 + 0.02 * math.cos(a), 0.36 * math.sin(a) - 0.02)
            for a in np.linspace(0, 2 * math.pi, 20, endpoint=False)]
    col += _anneaux(tour, [0.085] * 20, 8, ferme=True)
    col += _anneaux([(0.0, 0.03, -0.36), (0.0, 0.03, -0.47)], [0.09, 0.07], 8)
    for cote in (-1.0, 1.0):   # les deux boucles du nœud
        col += _anneaux([(0.0, 0.05, -0.42), (0.13 * cote, 0.11, -0.44), (0.2 * cote, 0.05, -0.43)],
                        [0.06, 0.07, 0.0], 7)
    return {'tissu': tissu, 'echarpe': col}


# Les couleurs (sRGB) des matériaux des ornements.
COULEURS = {
    'or': (1.00, 0.80, 0.30),
    'corne': (0.90, 0.84, 0.70),
    'plume': (0.18, 0.78, 0.74),
    'crin': (0.78, 0.10, 0.12),
    'argent': (0.84, 0.86, 0.94),
    'pierre': (0.62, 0.30, 0.95),
    'tissu': (0.15, 0.16, 0.25),
    'echarpe': (0.80, 0.10, 0.12),
}

ORNEMENTS = {
    'aureole': aureole,
    'cornes': cornes,
    'plumet': plumet,
    'crete': crete,
    'couronne': couronne,
    'masque_ninja': masque_ninja,
}


def ecrire(nom, parties, chemin):
    """Écrit un .glb : un nœud racine, une forme, un matériau (une couleur) par partie."""
    binaire = bytearray()
    js = {'asset': {'version': '2.0', 'generator': 'construire_tenues.py'},
          'scene': 0, 'scenes': [{'nodes': [0]}],
          'nodes': [{'name': nom.capitalize(), 'children': [1]}, {'name': 'Forme', 'mesh': 0}],
          'materials': [], 'meshes': [{'name': nom, 'primitives': []}],
          'accessors': [], 'bufferViews': [], 'buffers': []}
    for matiere, triangles in parties.items():
        tri = np.array(triangles, dtype=float)
        normales = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
        longueurs = np.linalg.norm(normales, axis=1)
        garder = longueurs > 1e-9
        tri, normales = tri[garder], normales[garder] / longueurs[garder][:, None]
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
        js['materials'].append({'name': matiere, 'pbrMetallicRoughness': {
            'baseColorFactor': lineaire(COULEURS[matiere]) + [1.0], 'metallicFactor': 0.0}})
        js['meshes'][0]['primitives'].append({'attributes': attributs,
                                              'material': len(js['materials']) - 1})
    js['buffers'] = [{'byteLength': len(binaire)}]
    ecrire_glb(js, binaire, chemin)


PROJET = sys.argv[1] if len(sys.argv) > 1 else '.'

if __name__ == '__main__':
    SORTIE = os.path.join(sys.argv[1], 'modeles', 'tenues')
    os.makedirs(SORTIE, exist_ok=True)
    for nom, fabrique in ORNEMENTS.items():
        ecrire(nom, fabrique(), os.path.join(SORTIE, nom + '.glb'))
        print('modeles/tenues/%s.glb écrit' % nom)
