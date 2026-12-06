# Assemble plusieurs pièces glTF (KayKit) en un seul « kit » .glb : un nœud par pièce,
# nommé en français, avec un seul matériau (texture externe). Ajoute aussi des pièces
# faites ici (cristaux de glace), la flamme des torches murales, celles des bougies,
# et des repères « lumiere_N » (nœuds vides) là où le jeu allume une lumière.
import sys, os, json, math, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lire_glb import lire
from preparer_modele import ecrire_glb, depuis_gltf
import numpy as np

TYPES = {5126: ('f', 4), 5123: ('H', 2), 5125: ('I', 4), 5121: ('B', 1)}
NB = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}

def charger(chemin):
    if chemin.endswith('.gltf'):
        return depuis_gltf(chemin)
    return lire(chemin)

def lire_acc(js, b, i):
    a = js['accessors'][i]; bv = js['bufferViews'][a['bufferView']]
    f, s = TYPES[a['componentType']]; n = NB[a['type']]
    off = bv.get('byteOffset', 0) + a.get('byteOffset', 0); stride = bv.get('byteStride', s * n)
    assert stride == s * n
    return np.frombuffer(b, dtype=np.dtype('<' + f), count=a['count'] * n, offset=off).reshape(a['count'], n).copy()

class Kit:
    def __init__(self, uri_texture, source_materiau):
        self.js = {'asset': {'version': '2.0', 'generator': 'kit_decor.py'}, 'scene': 0,
                   'scenes': [{'nodes': []}], 'nodes': [], 'meshes': [], 'accessors': [],
                   'bufferViews': [], 'buffers': [{'byteLength': 0}]}
        self.bin = bytearray()
        js, _ = charger(source_materiau)
        mat = dict(js['materials'][0]); mat['name'] = 'materiau_kit'
        self.js['materials'] = [mat]
        self.js['images'] = [{'uri': uri_texture, 'name': 'palette'}]
        self.js['textures'] = [{'source': 0}]
        if js.get('samplers'):
            self.js['samplers'] = [js['samplers'][js['textures'][0].get('sampler', 0)]]
            self.js['textures'][0]['sampler'] = 0

    def ajouter_tableau(self, arr, type_gl, comp, cible):
        arr = np.ascontiguousarray(arr)
        while len(self.bin) % 4: self.bin.append(0)
        off = len(self.bin); donnees = arr.astype('<f4' if comp == 5126 else ('<u4' if comp == 5125 else '<u2')).tobytes()
        self.bin += donnees
        self.js['bufferViews'].append({'buffer': 0, 'byteOffset': off, 'byteLength': len(donnees), 'target': cible})
        a = {'bufferView': len(self.js['bufferViews']) - 1, 'componentType': comp, 'count': int(arr.shape[0]), 'type': type_gl}
        if type_gl == 'VEC3' and comp == 5126:
            a['min'] = [float(x) for x in arr.min(0)]; a['max'] = [float(x) for x in arr.max(0)]
        self.js['accessors'].append(a)
        return len(self.js['accessors']) - 1

    def ajouter_maillage(self, nom, prims):
        """prims : liste de (positions, normales, uvs, indices)."""
        primitives = []
        for pos, nor, uv, idx in prims:
            p = {'attributes': {'POSITION': self.ajouter_tableau(pos, 'VEC3', 5126, 34962),
                                'NORMAL': self.ajouter_tableau(nor, 'VEC3', 5126, 34962),
                                'TEXCOORD_0': self.ajouter_tableau(uv, 'VEC2', 5126, 34962)},
                 'indices': self.ajouter_tableau(idx.reshape(-1), 'SCALAR', 5125 if idx.max() > 65535 else 5123, 34963),
                 'material': 0}
            primitives.append(p)
        self.js['meshes'].append({'name': nom, 'primitives': primitives})
        return len(self.js['meshes']) - 1

    def prims_de(self, chemin, filtre_uv=None, decalage=(0, 0, 0)):
        """Toutes les formes d'un fichier source, transformations appliquées (repère de la pièce)."""
        js, b = charger(chemin)
        prims = []
        def visiter(i, M):
            n = js['nodes'][i]
            T = np.eye(4)
            if 'matrix' in n: T = np.array(n['matrix']).reshape(4, 4).T
            else:
                R = np.eye(4)
                if 'rotation' in n:
                    x, y, z, w = n['rotation']
                    R[:3, :3] = [[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]]
                S = np.diag(list(n.get('scale', [1, 1, 1])) + [1])
                Tr = np.eye(4); Tr[:3, 3] = n.get('translation', [0, 0, 0])
                T = Tr @ R @ S
            M2 = M @ T
            if 'mesh' in n:
                for p in js['meshes'][n['mesh']]['primitives']:
                    pos = lire_acc(js, b, p['attributes']['POSITION']).astype(float)
                    nor = lire_acc(js, b, p['attributes']['NORMAL']).astype(float)
                    uv = lire_acc(js, b, p['attributes']['TEXCOORD_0']).astype(float)
                    idx = lire_acc(js, b, p['indices']).reshape(-1, 3).astype(np.int64)
                    pos = (M2 @ np.c_[pos, np.ones(len(pos))].T).T[:, :3] + np.array(decalage)
                    nor = (np.linalg.inv(M2[:3, :3]).T @ nor.T).T
                    nor /= np.maximum(np.linalg.norm(nor, axis=1)[:, None], 1e-9)
                    if filtre_uv is not None:
                        garde = np.array([filtre_uv(uv[t].mean(0)) for t in idx])
                        idx = idx[garde]
                        if len(idx) == 0: continue
                    prims.append((pos, nor, uv, idx))
            for e in n.get('children', []): visiter(e, M2)
        for r in js['scenes'][js.get('scene', 0)]['nodes']:
            visiter(r, np.eye(4))
        return prims

    def piece(self, nom, prims, decalage=(0, 0, 0), lumieres=()):
        """Une pièce = un nœud racine nommé, avec son maillage (toutes les formes fusionnées).
        lumieres : liste de (position dans la pièce, taille) ; chacune devient un nœud vide
        « lumiere_N » enfant de la pièce, dont l'échelle dit la taille de la lumière."""
        # fusion des formes en une seule (un seul matériau dans le kit)
        P, N, U, I = [], [], [], []
        base = 0
        for pos, nor, uv, idx in prims:
            P.append(pos); N.append(nor); U.append(uv); I.append(idx + base); base += len(pos)
        m = self.ajouter_maillage(nom, [(np.vstack(P), np.vstack(N), np.vstack(U), np.vstack(I))])
        noeud = {'name': nom, 'mesh': m}
        if any(decalage): noeud['translation'] = [float(x) for x in decalage]
        enfants = []
        for k, (position, taille) in enumerate(lumieres):
            self.js['nodes'].append({'name': f'lumiere_{k + 1}', 'translation': [float(x) for x in position],
                                     'scale': [float(taille)] * 3})
            enfants.append(len(self.js['nodes']) - 1)
        if enfants: noeud['children'] = enfants
        self.js['nodes'].append(noeud)
        self.js['scenes'][0]['nodes'].append(len(self.js['nodes']) - 1)

    def ecrire(self, sortie):
        self.js['buffers'][0]['byteLength'] = len(self.bin)
        ecrire_glb(self.js, bytes(self.bin), sortie)

def case_uv(col, lig):
    return lambda uv: int(min(uv[0], 0.9999) * 8) == col and int(min(uv[1], 0.9999) * 4) == lig

# --- formes faites ici ---------------------------------------------------------------

def cristal(rayon, hauteur, pointe, centre, incl_x, incl_z, tour, u, v_bas, v_haut, cotes=6):
    """Un cristal : prisme à 6 côtés + pointe, faces plates (normales par face)."""
    angles = [tour + 2 * math.pi * k / cotes for k in range(cotes)]
    bas = [(rayon * math.cos(a), 0.0, rayon * math.sin(a)) for a in angles]
    haut = [(rayon * 0.85 * math.cos(a), hauteur, rayon * 0.85 * math.sin(a)) for a in angles]
    sommet = (0.0, hauteur + pointe, 0.0)
    tris = []  # (p0, p1, p2, v0, v1, v2)
    for k in range(cotes):
        k2 = (k + 1) % cotes
        tris.append((bas[k], haut[k2], bas[k2], v_bas, v_haut, v_bas))
        tris.append((bas[k], haut[k], haut[k2], v_bas, v_haut, v_haut))
        tris.append((haut[k], sommet, haut[k2], v_haut, v_haut - 0.02, v_haut))
    # inclinaison puis placement
    cx, sx = math.cos(incl_x), math.sin(incl_x); cz, sz = math.cos(incl_z), math.sin(incl_z)
    Rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]); Rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    R = Rz @ Rx
    P, N, U = [], [], []
    for p0, p1, p2, v0, v1, v2 in tris:
        q = [R @ np.array(p) + np.array(centre) for p in (p0, p1, p2)]
        n = np.cross(q[1] - q[0], q[2] - q[0]); n /= np.linalg.norm(n)
        P += q; N += [n, n, n]; U += [(u, v0), (u, v1), (u, v2)]
    P = np.array(P); N = np.array(N); U = np.array(U)
    # orientation : normales vers l'extérieur (on retourne si besoin)
    for t in range(0, len(P), 3):
        milieu = P[t:t + 3].mean(0); axe = R @ np.array([0, 1, 0])
        dehors = milieu - (np.array(centre) + axe * np.dot(milieu - np.array(centre), axe))
        if np.dot(N[t], dehors) < 0 and abs(np.dot(N[t], axe)) < 0.9:
            P[[t + 1, t + 2]] = P[[t + 2, t + 1]]; U[[t + 1, t + 2]] = U[[t + 2, t + 1]]; N[t:t + 3] *= -1
    idx = np.arange(len(P)).reshape(-1, 3)
    return (P, N, U, idx)

def amas(liste, u=(5 + 0.5) / 8, v_bas=0.47, v_haut=0.28):
    return [cristal(r, h, p, c, ix, iz, t, u, v_bas, v_haut) for (r, h, p, c, ix, iz, t) in liste]


def boite(prims):
    """La boîte (min, max) qui entoure ces formes."""
    P = np.vstack([p[0] for p in prims])
    return P.min(0), P.max(0)

def flamme(centre, rayon, hauteur, u, v_bas, v_haut, cotes=6):
    """Une petite flamme : une goutte à 6 côtés (pointe en haut), faces plates.
    centre = le bas de la flamme (sur la mèche)."""
    c = np.array(centre, float)
    angles = [2 * math.pi * k / cotes for k in range(cotes)]
    bas = c + np.array([0, -hauteur * 0.08, 0])
    anneau = [c + np.array([rayon * math.cos(a), hauteur * 0.3, rayon * math.sin(a)]) for a in angles]
    pointe = c + np.array([0, hauteur, 0])
    P, N, U = [], [], []
    for k in range(cotes):
        a, b = anneau[k], anneau[(k + 1) % cotes]
        for tri, vs in (((bas, b, a), (v_bas, v_bas, v_bas)), ((a, b, pointe), (v_bas, v_bas, v_haut))):
            n = np.cross(tri[1] - tri[0], tri[2] - tri[0]); n /= np.linalg.norm(n)
            milieu = (tri[0] + tri[1] + tri[2]) / 3 - c; milieu[1] = 0
            if np.dot(n, milieu) < 0:  # normales vers l'extérieur
                tri = (tri[0], tri[2], tri[1]); vs = (vs[0], vs[2], vs[1]); n = -n
            P += list(tri); N += [n, n, n]; U += [(u, v) for v in vs]
    P = np.array(P); return (P, np.array(N), np.array(U), np.arange(len(P)).reshape(-1, 3))

def meches(prims, filtre_uv, ecart=0.06):
    """Le haut des mèches des bougies : les triangles dont l'UV passe le filtre, groupés
    par place (x, z). Renvoie une liste de (x, y du haut, z, largeur)."""
    groupes = []
    for pos, nor, uv, idx in prims:
        for t in idx:
            if not filtre_uv(uv[t].mean(0)): continue
            tri = pos[t]; c = tri.mean(0)
            for g in groupes:
                if math.hypot(g[0][0] - c[0], g[0][2] - c[2]) < ecart:
                    g[1].append(tri); break
            else:
                groupes.append((c, [tri]))
    res = []
    for c, tris in groupes:
        P = np.vstack(tris)
        res.append((P[:, 0].mean(), P[:, 1].max(), P[:, 2].mean(), max(np.ptp(P[:, 0]), np.ptp(P[:, 2]))))
    return res


# --- végétation faite ici (étape 221 : les ruines en plein air) -----------------------
# Des formes simples à facettes (style KayKit). La couleur vient d'une case de la texture :
# « u » au milieu de la case, « v » du haut (clair) au bas (sombre) de la case.

def _icosaedre():
    t = (1 + 5 ** 0.5) / 2
    P = np.array([(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t),
                  (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)], float)
    P /= np.linalg.norm(P, axis=1)[:, None]
    F = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6),
         (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10),
         (8, 6, 7), (9, 8, 1)]
    return P, F

def _octaedre():
    P = np.array([(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)], float)
    F = [(0, 2, 4), (4, 2, 1), (1, 2, 5), (5, 2, 0), (4, 3, 0), (1, 3, 4), (5, 3, 1), (0, 3, 5)]
    return P, F

def boule(centre, rayons, case, hasard, forme='ico', tour=0.0, bosse=0.12):
    """Une boule à facettes (feuillage, buisson, feuille) : un icosaèdre (20 faces) ou un
    octaèdre (8 faces), un peu cabossé, étiré par « rayons » (x, y, z), tourné de « tour »
    autour de la verticale. Couleur : la case (col, lig) de la texture, plus claire en haut."""
    P, F = _icosaedre() if forme == 'ico' else _octaedre()
    P = P * (1 + hasard.uniform(-bosse, bosse, (len(P), 1)))
    P = P * np.array(rayons, float)
    c, s = math.cos(tour), math.sin(tour)
    P = P @ np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]]).T + np.array(centre, float)
    col, lig = case
    u = (col + 0.5) / 8
    hauts = P[:, 1]; bas, haut = hauts.min(), hauts.max()
    def v_de(y):  # du clair (haut de la case) au sombre (bas de la case)
        t = (haut - y) / max(haut - bas, 1e-6)
        return (lig + 0.15 + 0.7 * t) / 4
    Q, N, U = [], [], []
    milieu = np.array(centre, float)
    for a, b, d in F:
        tri = [P[a], P[b], P[d]]
        n = np.cross(tri[1] - tri[0], tri[2] - tri[0]); n /= max(np.linalg.norm(n), 1e-9)
        if np.dot(n, (tri[0] + tri[1] + tri[2]) / 3 - milieu) < 0:
            tri = [tri[0], tri[2], tri[1]]; n = -n
        v = v_de((tri[0][1] + tri[1][1] + tri[2][1]) / 3)
        Q += tri; N += [n, n, n]; U += [(u, v)] * 3
    Q = np.array(Q)
    return (Q, np.array(N), np.array(U), np.arange(len(Q)).reshape(-1, 3))

def prisme(bas, haut, rayon_bas, rayon_haut, case, cotes=6, tour=0.0):
    """Un tronc : un prisme à « cotes » côtés, du point « bas » au point « haut »."""
    bas = np.array(bas, float); haut = np.array(haut, float)
    col, lig = case; u = (col + 0.5) / 8
    angles = [tour + 2 * math.pi * k / cotes for k in range(cotes)]
    A = [bas + np.array([rayon_bas * math.cos(a), 0, rayon_bas * math.sin(a)]) for a in angles]
    B = [haut + np.array([rayon_haut * math.cos(a), 0, rayon_haut * math.sin(a)]) for a in angles]
    Q, N, U = [], [], []
    axe = (bas + haut) / 2
    for k in range(cotes):
        k2 = (k + 1) % cotes
        for tri, vs in (((A[k], B[k2], A[k2]), (0.8, 0.3, 0.8)), ((A[k], B[k], B[k2]), (0.8, 0.3, 0.3))):
            n = np.cross(tri[1] - tri[0], tri[2] - tri[0]); n /= np.linalg.norm(n)
            dehors = (tri[0] + tri[1] + tri[2]) / 3 - axe; dehors[1] = 0
            if np.dot(n, dehors) < 0:
                tri = (tri[0], tri[2], tri[1]); vs = (vs[0], vs[2], vs[1]); n = -n
            Q += list(tri); N += [n, n, n]; U += [(u, (lig + v) / 4) for v in vs]
    Q = np.array(Q)
    return (Q, np.array(N), np.array(U), np.arange(len(Q)).reshape(-1, 3))

def buisson(graine, case, largeur=1.0):
    """Un buisson : 3 à 5 boules de feuillage serrées (environ 1 m de large, 0,7 m de haut)."""
    h = np.random.default_rng(graine)
    prims = [boule((0, 0.32 * largeur, 0), np.array([0.46, 0.38, 0.42]) * largeur, case, h, tour=h.uniform(0, 6))]
    for k in range(h.integers(2, 5)):
        a = h.uniform(0, 2 * math.pi); d = h.uniform(0.28, 0.4) * largeur; r = h.uniform(0.26, 0.34) * largeur
        prims.append(boule((d * math.cos(a), r * 0.8, d * math.sin(a)), (r, r * 0.85, r), case, h, tour=h.uniform(0, 6)))
    return prims

def touffe(graine, case, brins=7, hauteur=0.4):
    """Une touffe d'herbe : quelques brins fins (petites pyramides à 3 faces), penchés."""
    h = np.random.default_rng(graine)
    col, lig = case; u = (col + 0.5) / 8
    Q, N, U = [], [], []
    for k in range(brins):
        a = 2 * math.pi * k / brins + h.uniform(-0.3, 0.3)
        pied = np.array([math.cos(a), 0, math.sin(a)]) * h.uniform(0.02, 0.12)
        haut = h.uniform(0.6, 1.0) * hauteur
        pointe = pied + np.array([math.cos(a), 0, math.sin(a)]) * haut * h.uniform(0.25, 0.55) + np.array([0, haut, 0])
        r = 0.035
        base = [pied + np.array([r * math.cos(a + b), 0, r * math.sin(a + b)]) for b in (0.0, 2.1, 4.2)]
        for i in range(3):
            tri = [base[i], base[(i + 1) % 3], pointe]
            n = np.cross(tri[1] - tri[0], tri[2] - tri[0]); n /= max(np.linalg.norm(n), 1e-9)
            dehors = (tri[0] + tri[1]) / 2 - pied; dehors[1] = 0
            if np.dot(n, dehors) < 0:
                tri = [tri[0], tri[2], tri[1]]; n = -n
            Q += tri; N += [n, n, n]
            U += [(u, (lig + 0.85) / 4) if p is not pointe else (u, (lig + 0.15) / 4) for p in tri]
    Q = np.array(Q)
    return [(Q, np.array(N), np.array(U), np.arange(len(Q)).reshape(-1, 3))]

def lierre(graine, case, brins, largeur, longueur, dessus=0.9):
    """Du lierre qui pend du haut d'un mur. Repère : y = 0 au haut du mur, z = 0 contre sa
    face avant (le lierre est devant, z > 0) ; il couvre aussi le dessus du mur (z < 0,
    sur « dessus » m) d'un tapis bosselé, et pend en « brins » jusqu'à « longueur » m plus bas.
    Ce sont des touffes de feuilles (boules aplaties) qui se chevauchent : vues de loin,
    des masses vertes. (Fait pour des murs de 4 m, comme les autres pièces accrochées.)"""
    h = np.random.default_rng(graine)
    prims = []
    # Sur le dessus du mur : de grosses touffes couchées, qui débordent un peu devant.
    for _ in range(max(2, int(largeur * 2.5))):
        r = h.uniform(0.28, 0.42)
        x = h.uniform(-largeur / 2 + 0.2, largeur / 2 - 0.2)
        z = h.uniform(-dessus + r * 0.6, 0.05)
        prims.append(boule((x, h.uniform(0.04, 0.12), z), (r, h.uniform(0.12, 0.2), r), case, h,
                           tour=h.uniform(0, 6)))
    # Les brins qui pendent : des touffes de plus en plus petites vers le bas.
    xs = np.linspace(-largeur / 2 + 0.2, largeur / 2 - 0.2, brins) + h.uniform(-0.12, 0.12, brins)
    for x0 in xs:
        fin = longueur * h.uniform(0.45, 1.0)
        y = -0.1
        x = x0
        while -y < fin:
            reste = 1.0 - (-y) / fin
            r = (0.14 + 0.12 * reste) * h.uniform(0.85, 1.15)
            x += h.uniform(-0.06, 0.06)
            prims.append(boule((x, y, 0.1), (r, r * 1.1, 0.09), case, h, forme='octa',
                               tour=h.uniform(-0.4, 0.4), bosse=0.15))
            y -= r * h.uniform(1.1, 1.5)
    return prims

def arbre_feuillu(graine, case_feuilles, case_tronc, taille=1.0):
    """Un arbre feuillu : un tronc à 6 côtés et une couronne de grosses boules de feuillage."""
    h = np.random.default_rng(graine)
    haut_tronc = 2.4 * taille
    prims = [prisme((0, 0, 0), (0, haut_tronc, 0), 0.26 * taille, 0.18 * taille, case_tronc, tour=h.uniform(0, 1))]
    prims.append(boule((0, haut_tronc + 0.9 * taille, 0), np.array([1.5, 1.25, 1.5]) * taille, case_feuilles, h,
                       tour=h.uniform(0, 6)))
    for k in range(3):
        a = 2 * math.pi * k / 3 + h.uniform(-0.4, 0.4); d = h.uniform(0.85, 1.1) * taille
        r = h.uniform(0.95, 1.15) * taille
        prims.append(boule((d * math.cos(a), haut_tronc + h.uniform(0.2, 0.7) * taille, d * math.sin(a)),
                           (r, r * 0.85, r), case_feuilles, h, tour=h.uniform(0, 6)))
    return prims

def changer_de_case(prims, de, vers):
    """Les mêmes formes, avec les faces d'une case de la texture passées dans une autre case
    (même place dans la case) : la même pièce, une autre couleur (ex. sapins verts)."""
    res = []
    for pos, nor, uv, idx in prims:
        uv = uv.copy()
        cases = np.floor(np.minimum(uv, 0.9999) * np.array([8, 4])).astype(int)
        dans = (cases[:, 0] == de[0]) & (cases[:, 1] == de[1])
        uv[dans] += np.array([(vers[0] - de[0]) / 8, (vers[1] - de[1]) / 4])
        res.append((pos, nor, uv, idx))
    return res

def mettre_a_l_echelle(prims, echelle):
    """Les mêmes formes, plus petites ou plus grandes (autour de l'origine)."""
    return [(pos * echelle, nor, uv, idx) for pos, nor, uv, idx in prims]
