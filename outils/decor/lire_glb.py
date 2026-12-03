import json, struct, sys
def lire(chemin):
    d = open(chemin, 'rb').read()
    magic, version, longueur = struct.unpack('<4sII', d[:12])
    pos = 12; morceaux = []
    while pos < len(d):
        l, t = struct.unpack('<II', d[pos:pos+8]); morceaux.append((t, d[pos+8:pos+8+l])); pos += 8 + l
    js = json.loads(morceaux[0][1]); binaire = morceaux[1][1] if len(morceaux) > 1 else b''
    return js, binaire
if __name__ == '__main__':
    js, b = lire(sys.argv[1])
    print('noeuds', len(js['nodes']), 'meshes', len(js.get('meshes', [])), 'anims', len(js.get('animations', [])), 'bin', len(b))
    print('scenes', js['scenes'])
    for i, n in enumerate(js['nodes']):
        if 'mesh' in n or 'skin' in n or n.get('name', '').lower().startswith(('handslot', 'head', 'root', 'character')):
            print(i, n.get('name'), 'mesh' if 'mesh' in n else '', 'skin' if 'skin' in n else '', n.get('translation'), n.get('scale'), 'enfants', n.get('children'))
    print([m.get('name') for m in js.get('materials', [])], [im.get('uri', im.get('name')) for im in js.get('images', [])])
    print(sorted(a['name'] for a in js.get('animations', [])))
