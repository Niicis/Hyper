# Construire les kits de décor

Ces scripts Python (pas utilisés par le jeu ; Godot ignore ce dossier grâce au fichier `outils/.gdignore`)
refont les kits de pièces du décor et les palettes des mondes :

- `modeles/kaykit/donjon/pieces_donjon.glb` + `palette_donjon.png`, `palette_glacier.png`, `palette_crypte.png`
- `modeles/kaykit/cimetiere/pieces_cimetiere.glb` + `texture_cimetiere.png`

Il faut les packs KayKit d'origine (licence CC0, Kay Lousberg) : « KayKit Dungeon Remastered 1.0 » et
« KayKit Halloween Bits 1.0 », rangés dans un dossier `packs/`. Puis (avec Python 3, numpy et Pillow) :

```
python3 outils/decor/construire_kits.py <dossier des packs> <dossier du projet>
```

- La liste `PIECES` (dans `construire_kits.py`) dit quelle pièce du pack devient quelle pièce du kit
  (nom en français). Les couleurs des mondes sont dans `repeindre(...)` : chaque case de la palette
  (colonne, ligne) reçoit une couleur sombre et une couleur claire.
- Les dalles sont décalées pour que leur dessus soit au niveau du sol (y = 0) ; la torche murale est la
  torche accrochée du pack + la flamme de la torche allumée ; les cristaux de glace sont faits ici.
- Flammes : `kit.piece(..., lumieres=[(position, taille), ...])` ajoute les repères `lumiere_N` ; les
  flammes des bougies du cimetière sont ajoutées ici (une par mèche, fonction `flamme`). La fonction
  `lueurs(...)` écrit les masques de ce qui brille (`lueurs_*.png`, même grille que les palettes).
- Les coffres (étape 194) : `python3 outils/decor/construire_coffres.py <dossier des packs> <dossier du projet>`
  écrit `modeles/kaykit/donjon/coffres.glb` et les palettes `palette_midas.png`, `palette_statistique.png`.
- Le Volcan (étape 237) : `python3 outils/decor/construire_volcan.py <dossier des packs> <dossier du projet>`
  écrit `palette_volcan.png` + `lueurs_volcan.png` (pièces du donjon) et le kit `modeles/kaykit/volcan/`
  (`pieces_volcan.glb`, `texture_volcan.png`, `lueurs_volcan.png` : pièces faites en code, dont les dalles
  fissurées de lave `dalle_lave_a` / `dalle_lave_b`).
- Après une reconstruction, ouvrir Godot : il réimporte les fichiers (committer les `.import` s'ils changent).
