# Prépare les polices du thème Grimoire : une graisse fixe, les caractères latins,
# chiffres alignés (Alegreya), et Alegreya agrandie (unitsPerEm plus petit).
import sys
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
from fontTools import subset

ENTREE, SORTIE = sys.argv[1], sys.argv[2]
UNICODES = list(range(0x20, 0x7F)) + list(range(0xA0, 0x180)) + [
    0x192, 0x2C6, 0x2DC, 0x2013, 0x2014, 0x2018, 0x2019, 0x201A, 0x201C, 0x201D, 0x201E,
    0x2020, 0x2021, 0x2022, 0x2026, 0x2030, 0x2039, 0x203A, 0x20AC, 0x2122, 0x2212,
    0x2190, 0x2191, 0x2192, 0x2193,
]


def preparer(source, graisse, cible, famille, style, agrandir=1.0, chiffres_alignes=False):
    police = TTFont(source)
    police = instancer.instantiateVariableFont(police, {"wght": graisse})
    if chiffres_alignes and "GSUB" in police:
        # Les chiffres « alignés » (lnum) remplacent les chiffres « elzéviriens » par défaut.
        gsub = police["GSUB"].table
        cmap = police.getBestCmap()
        for rec in gsub.FeatureList.FeatureRecord:
            if rec.FeatureTag != "lnum":
                continue
            for index in rec.Feature.LookupListIndex:
                for table in gsub.LookupList.Lookup[index].SubTable:
                    t = table.ExtSubTable if hasattr(table, "ExtSubTable") else table
                    mapping = getattr(t, "mapping", None)
                    if not mapping:
                        continue
                    for table_cmap in police["cmap"].tables:
                        for code in range(0x30, 0x3A):
                            glyphe = table_cmap.cmap.get(code)
                            if glyphe in mapping:
                                table_cmap.cmap[code] = mapping[glyphe]
    options = subset.Options()
    options.layout_features = ["kern", "liga", "mark", "mkmk", "ccmp", "locl"]
    options.hinting = False
    options.name_IDs = ["*"]
    options.notdef_outline = True
    sous = subset.Subsetter(options)
    sous.populate(unicodes=UNICODES)
    sous.subset(police)
    if agrandir != 1.0:
        # Même dessin, mais une « unité » plus grande : le texte s'affiche plus gros.
        police["head"].unitsPerEm = round(police["head"].unitsPerEm / agrandir)
    # Nouveau nom (police modifiée : licence OFL).
    noms = police["name"]
    for ident in (16, 17, 21, 22, 25):
        noms.removeNames(nameID=ident)
    complet = famille + " " + style
    for ident, valeur in ((1, famille), (2, style), (3, complet), (4, complet),
                          (6, complet.replace(" ", "-"))):
        noms.setName(valeur, ident, 3, 1, 0x409)
        noms.setName(valeur, ident, 1, 0, 0)
    police.save(cible)
    print(cible, police["head"].unitsPerEm)


preparer(ENTREE + "/Alegreya.ttf", 500, SORTIE + "/texte.ttf", "Hyper Texte", "Regular", 1.16, True)
preparer(ENTREE + "/Alegreya.ttf", 700, SORTIE + "/texte_gras.ttf", "Hyper Texte", "Bold", 1.16, True)
preparer(ENTREE + "/Cinzel.ttf", 700, SORTIE + "/titres.ttf", "Hyper Titres", "Bold")
