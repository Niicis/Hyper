# Construit, avec Blender, les formes des modèles choisis le 12/12/2026 (étape 327) :
#   boule de feu et son explosion, goutte d'eau (Torrent), tourbillon de l'orbe d'eau, élémentaire,
#   spectre (robe à capuche) et arbre de compétence du hub.
# Chaque forme est écrite en .obj SANS matériau dans modeles/effets/ : le jeu lui met ses propres
# matériaux (shader de feu, style toon, couleur de l'élément...).
# Repères : on dessine dans Blender (Z = haut, -Y = vers l'arrière) ; l'export donne le repère de
# Godot (Y = haut, l'avant d'un projectile = -Z, sa traînée part donc vers +Z).
# Usage (sur la machine de Nicolas, où Blender est installé) :
#   blender -b --factory-startup --python outils/modeles/construire_effets.py -- <dossier du projet>
import math
import os
import random
import sys

import bpy
from mathutils import Vector

PROJET = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.getcwd()
DOSSIER = os.path.join(PROJET, "modeles", "effets")
os.makedirs(DOSSIER, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
BRUIT = bpy.data.textures.new("Bruit", type="CLOUDS")
BRUIT.noise_scale = 0.35


# ---------------------------------------------------------------- formes de base
def lisser(o, niveau=1, bosses=0.0):
    """Surface lisse (subdivision + ombrage doux), avec de légères bosses si « bosses » > 0."""
    if bosses > 0.0:
        d = o.modifiers.new("Bosses", "DISPLACE")
        d.texture = BRUIT
        d.strength = bosses
        d.texture_coords = "GLOBAL"
    if niveau > 0:
        s = o.modifiers.new("Lisse", "SUBSURF")
        s.levels = s.render_levels = niveau
    for face in o.data.polygons:
        face.use_smooth = True
    return o


def boule(rayon, lieu, echelle=(1, 1, 1), segments=16, anneaux=10, niveau=1, bosses=0.0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=anneaux, radius=rayon, location=lieu)
    o = bpy.context.object
    o.scale = echelle
    return lisser(o, niveau, bosses)


def tore(grand, petit, lieu, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=grand, minor_radius=petit, location=lieu, rotation=rotation,
                                     major_segments=24, minor_segments=8)
    return lisser(bpy.context.object, 0)


def tube(points, rayon, rayon_bout=None):
    """Un tube qui suit des points (bras, branches, éclairs), converti en maillage."""
    courbe = bpy.data.curves.new("Tube", type="CURVE")
    courbe.dimensions = "3D"
    courbe.bevel_depth = rayon
    courbe.bevel_resolution = 2
    ligne = courbe.splines.new("POLY")
    ligne.points.add(len(points) - 1)
    for i, p in enumerate(points):
        ligne.points[i].co = (*p, 1)
        if rayon_bout is not None:
            ligne.points[i].radius = 1.0 + (rayon_bout / rayon - 1.0) * i / (len(points) - 1)
    courbe.use_fill_caps = True
    o = bpy.data.objects.new("Tube", courbe)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.convert(target="MESH")
    return lisser(o, 0)


def flamme(base, direction, longueur, largeur, onde=0.12, graine=0, bosses=0.03, pointe=1.4, niveau=1):
    """Une langue de flamme (ou une goutte) : ronde à la base, pointue au bout, qui ondule en S."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=14, radius=1.0)
    o = bpy.context.object
    h = random.Random(graine)
    sens, phase = h.choice((-1, 1)), h.uniform(0, 1.5)
    for v in o.data.vertices:
        t = (v.co.z + 1) / 2
        f = 1.0 if t < 0.25 else (1 - (t - 0.25) / 0.75) ** pointe
        v.co.x = v.co.x * largeur * f + sens * onde * longueur * t * math.sin(t * math.pi * 1.6 + phase)
        v.co.y *= largeur * f
        v.co.z = t ** 1.25 * longueur
    o.location = base
    o.rotation_euler = Vector(direction).to_track_quat("Z", "Y").to_euler()
    return lisser(o, niveau, bosses * largeur)


def ecrire(nom, objets):
    """Réunit les objets en une seule forme et l'écrit en .obj (repère de Godot)."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objets:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objets[0]
    bpy.ops.object.convert(target="MESH")  # applique bosses et subdivision
    if len(objets) > 1:
        bpy.ops.object.join()
    o = bpy.context.object
    o.name = nom
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.wm.obj_export(filepath=os.path.join(DOSSIER, nom + ".obj"), export_selected_objects=True,
                          export_materials=False, export_uv=False, export_normals=True,
                          export_triangulated_mesh=True, forward_axis="NEGATIVE_Z", up_axis="Y")
    print("ECRIT", nom, len(o.data.vertices), "sommets")
    bpy.data.objects.remove(o)


r = random.Random(3)

# ---------------------------------------------------------------- boule de feu (vole vers +Y Blender)
# La tête = l'avant arrondi d'une grande flamme en goutte ; des flammes plus fines naissent dedans et
# partent vers l'arrière en ondulant. Tête d'environ 0,3 m de rayon (comme l'ancienne boule).
E = 0.75
pieces = [flamme((0, 0.4 * E, 0), (0, -1, 0.12), 2.1 * E, 0.42 * E, 0.06, 99)]
for i in range(8):
    a = i / 8 * math.tau
    dx, dz = math.cos(a) * 0.16 * E, math.sin(a) * 0.16 * E + 0.03 * E
    longueur = (r.uniform(1.6, 2.3) if abs(dx) < 0.1 * E else r.uniform(1.1, 1.5)) * E
    pieces.append(flamme((dx, -0.05 * E, dz), (dx / E * 2.2, -1, 0.15 + dz / E * 1.8), longueur,
                         r.uniform(0.11, 0.15) * E, r.uniform(0.08, 0.2), i))
ecrire("boule_de_feu", pieces)

# ---------------------------------------------------------------- explosion de feu (rayon d'environ 1 m)
pieces = []
for i in range(7):
    a = i / 7 * math.tau
    pieces.append(boule(0.55, (math.cos(a) * 0.5, math.sin(a) * 0.32, math.sin(a * 2) * 0.15), bosses=0.05))
pieces.append(boule(0.85, (0, 0, 0.1), segments=20, anneaux=12, bosses=0.08))
for i in range(12):
    a = i / 12 * math.tau + r.uniform(-0.2, 0.2)
    pieces.append(flamme((math.cos(a) * 0.3, math.sin(a) * 0.2, 0.1), (math.cos(a), math.sin(a) * 0.6,
                         r.uniform(0.9, 1.8)), r.uniform(1.2, 1.7), 0.5, r.uniform(0.08, 0.2), 20 + i))
ecrire("explosion_feu", pieces)

# ---------------------------------------------------------------- goutte d'eau (projectile du Torrent)
# Avant bien rond, pointe fine vers l'arrière.
ecrire("goutte_eau", [flamme((0, 0.22, 0), (0, -1, 0), 0.8, 0.26, 0.0, 1, bosses=0.0, pointe=1.6)])

# ---------------------------------------------------------------- tourbillon dans l'orbe d'eau
ecrire("orbe_tourbillon", [tore(0.2 - i * 0.045, 0.028, (0, 0, -0.12 + i * 0.11), (0.3, 0.2 * i, 0))
                           for i in range(3)])

# ---------------------------------------------------------------- élémentaire (pieds au sol, ~2 m)
# Corps : torse et tête de roche (bosselés mais lisses) et deux épaules qui flottent.
pieces = [boule(0.46, (0, 0, 1.2), (1.1, 0.85, 0.95), bosses=0.06),
          boule(0.27, (0, 0.04, 1.78), bosses=0.04)]
for c in (-1, 1):
    pieces.append(boule(0.18, (c * 0.62, 0, 1.45), bosses=0.04))
ecrire("elementaire_corps", pieces)
# Un poing (le jeu en pose deux, qui flottent et frappent).
ecrire("elementaire_poing", [boule(0.2, (0, 0, 0), (1, 1.1, 0.95), bosses=0.04)])
# Queue d'énergie à la place des jambes (pointe en bas).
ecrire("elementaire_queue", [flamme((0, 0, 0.95), (0, 0, -1), 0.85, 0.34, 0.1, 5, bosses=0.0)])
# Chevelure de feu : des flammes qui montent.
pieces = []
for i in range(7):
    a = (i - 3) * 0.28
    pieces.append(flamme((math.sin(a) * 0.2, 0.03, 1.95), (math.sin(a) * 0.9, 0.15, 1), 0.45 + 0.2 *
                         (3 - abs(i - 3)) / 3, 0.09, 0.15, 30 + i))
ecrire("elementaire_flammes", pieces)
# Chevelure de foudre : des éclairs en zigzag.
pieces = []
for i in range(5):
    a = (i - 2) * 0.4
    pieces.append(tube([(math.sin(a) * 0.16, 0, 1.92), (math.sin(a) * 0.28 + 0.07, 0, 2.08),
                        (math.sin(a) * 0.24 - 0.05, 0, 2.2), (math.sin(a) * 0.4, 0, 2.4)], 0.035, 0.012))
ecrire("elementaire_eclairs", pieces)

# ---------------------------------------------------------------- spectre : robe à capuche (~2,2 m)
# Le visage regarde vers -Y Blender (= +Z Godot, l'avant d'un ennemi dans ce jeu est son -Z local :
# voir plus bas, on le tourne d'un demi-tour à l'export).
pieces = []
bpy.ops.mesh.primitive_cone_add(vertices=16, radius1=0.48, radius2=0.22, depth=1.35, location=(0, 0.08, 1.05),
                                rotation=(math.radians(-12), 0, 0))
pieces.append(lisser(bpy.context.object, 1))
for i in range(7):  # la traîne effilochée
    a = i / 7 * math.tau
    pieces.append(flamme((math.cos(a) * 0.36, 0.2 + math.sin(a) * 0.32, 0.55), (math.cos(a) * 0.3, 0.2, -1),
                         0.45, 0.13, 0.15, 50 + i, bosses=0.0, niveau=0))
pieces.append(boule(0.34, (0, -0.04, 1.8), (1, 1, 1.15)))  # la capuche
for c in (-1, 1):
    pieces.append(tube([(c * 0.26, 0, 1.58), (c * 0.56, -0.22, 1.36), (c * 0.7, -0.4, 1.18)], 0.06, 0.045))
    for d in range(3):  # les griffes
        pieces.append(flamme((c * 0.72 + (d - 1) * 0.045, -0.44, 1.15), (0, -0.5, -1), 0.2, 0.025, 0.0,
                             60 + d, bosses=0.0, pointe=1.0, niveau=0))
for o in pieces:  # demi-tour : le visage vers +Y Blender = -Z Godot (l'avant de l'ennemi)
    o.rotation_euler.z += math.pi
    o.location = Vector((-o.location.x, -o.location.y, o.location.z))
ecrire("spectre_corps", pieces)
# La chaîne brisée, qui pend de la main droite (dans le repère après le demi-tour).
ecrire("spectre_chaine", [tore(0.055, 0.016, (-0.72 - i * 0.045, 0.42, 1.12 - i * 0.09),
                                (0, math.radians(90 * (i % 2)), 0)) for i in range(5)])

# ---------------------------------------------------------------- arbre de compétence du hub (~4,5 m)
pieces = [tube([(0, 0, -0.1), (0.1, 0, 0.8), (-0.1, 0.05, 1.6), (0.05, 0, 2.3)], 0.35, 0.26)]
for i in range(6):  # racines
    a = i / 6 * math.tau
    pieces.append(tube([(0, 0, 0.3), (math.cos(a) * 0.6, math.sin(a) * 0.6, 0.1),
                        (math.cos(a) * 1.0, math.sin(a) * 1.0, 0.0)], 0.13, 0.05))
BOUTS = []
for i in range(5):  # branches (une orbe de compétence pend au bout de chacune)
    a = i / 5 * math.tau + 0.3
    fin = (math.cos(a) * 1.4, math.sin(a) * 0.9, 2.9 + r.uniform(-0.2, 0.4))
    pieces.append(tube([(0, 0, 2.2), (math.cos(a) * 0.7, math.sin(a) * 0.45, 2.6), fin], 0.1, 0.05))
    BOUTS.append(fin)
ecrire("arbre_tronc", pieces)
pieces = [boule(0.65, (b[0], b[1], b[2] + 0.35), bosses=0.06) for b in BOUTS]
pieces.append(boule(0.9, (0, 0, 3.5), bosses=0.08))
ecrire("arbre_feuillage", pieces)
pieces = []
for i in range(8):  # cercle de pierres runiques
    a = i / 8 * math.tau
    pieces.append(boule(0.22, (math.cos(a) * 2.0, math.sin(a) * 2.0, 0.2), (0.7, 0.5, 1.2), segments=8, anneaux=6))
    pieces[-1].rotation_euler.z = a + math.pi / 2
ecrire("arbre_pierres", pieces)
# Où pendent les orbes (repère de Godot : x, y = hauteur, z = -y Blender), à recopier dans la scène.
print("BOUTS", [(round(b[0], 2), round(b[2] - 0.65, 2), round(-b[1], 2)) for b in BOUTS])
