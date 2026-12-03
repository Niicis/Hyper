# Réduit un modèle glTF : garde seulement certaines animations, met la texture dans un
# fichier à part (uri), et reconstruit le binaire avec seulement les données utiles.
import json, struct, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from lire_glb import lire

def aligner(n):
    return (n + 3) & ~3

def ecrire_glb(js, binaire, sortie):
    jb = json.dumps(js, separators=(',', ':'), ensure_ascii=False).encode()
    jb += b' ' * (aligner(len(jb)) - len(jb))
    binaire = bytes(binaire) + b'\0' * (aligner(len(binaire)) - len(binaire))
    total = 12 + 8 + len(jb) + 8 + len(binaire)
    with open(sortie, 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, total))
        f.write(struct.pack('<I4s', len(jb), b'JSON')); f.write(jb)
        f.write(struct.pack('<I4s', len(binaire), b'BIN\0')); f.write(binaire)

def preparer(js, binaire, garder, uri_texture):
    if 'animations' in js:
        js['animations'] = [a for a in js['animations'] if a['name'] in garder]
        if not js['animations']:
            del js['animations']
    for im in js.get('images', []):
        im.pop('bufferView', None); im.pop('mimeType', None)
        im['uri'] = uri_texture
    utiles = set()
    for m in js.get('meshes', []):
        for p in m['primitives']:
            utiles.update(p['attributes'].values())
            if 'indices' in p: utiles.add(p['indices'])
            for t in p.get('targets', []): utiles.update(t.values())
    for s in js.get('skins', []):
        if 'inverseBindMatrices' in s: utiles.add(s['inverseBindMatrices'])
    for a in js.get('animations', []):
        for e in a['samplers']: utiles.add(e['input']); utiles.add(e['output'])
    carte_acc, accs = {}, []
    for i, acc in enumerate(js['accessors']):
        if i in utiles:
            assert 'sparse' not in acc
            carte_acc[i] = len(accs); accs.append(acc)
    vues_utiles = sorted({a['bufferView'] for a in accs if 'bufferView' in a})
    carte_vue, vues, nouveau = {}, [], bytearray()
    for i in vues_utiles:
        v = dict(js['bufferViews'][i]); debut = v.get('byteOffset', 0)
        while len(nouveau) % 4: nouveau.append(0)
        morceau = binaire[debut:debut + v['byteLength']]
        v['byteOffset'] = len(nouveau); v['buffer'] = 0
        nouveau += morceau
        carte_vue[i] = len(vues); vues.append(v)
    for a in accs:
        if 'bufferView' in a: a['bufferView'] = carte_vue[a['bufferView']]
    for m in js.get('meshes', []):
        for p in m['primitives']:
            p['attributes'] = {k: carte_acc[v] for k, v in p['attributes'].items()}
            if 'indices' in p: p['indices'] = carte_acc[p['indices']]
            if 'targets' in p: p['targets'] = [{k: carte_acc[v] for k, v in t.items()} for t in p['targets']]
    for s in js.get('skins', []):
        if 'inverseBindMatrices' in s: s['inverseBindMatrices'] = carte_acc[s['inverseBindMatrices']]
    for a in js.get('animations', []):
        for e in a['samplers']: e['input'] = carte_acc[e['input']]; e['output'] = carte_acc[e['output']]
    js['accessors'], js['bufferViews'] = accs, vues
    js['buffers'] = [{'byteLength': len(nouveau)}]
    return js, nouveau

def depuis_gltf(chemin):
    js = json.load(open(chemin))
    binaire = open(os.path.join(os.path.dirname(chemin), js['buffers'][0]['uri']), 'rb').read()
    del js['buffers'][0]['uri']
    return js, binaire
