# Les polices du jeu

## Police des emojis

`emoji.ttf` : une petite partie de la police **Noto Color Emoji** (Google, licence SIL Open Font
License 1.1, voir `OFL.txt`), avec seulement quelques dizaines d'emojis utiles au jeu (feu, vent,
foudre, armes, potions, trésors...). La police entière pèse plus de 10 Mo : trop lourd pour la
version web.

Pourquoi une police ? Dans un navigateur (version web, iPhone), Godot ne peut pas utiliser les emojis
du système : sans cette police, ils s'afficheraient comme des carrés vides. L'autoload `Ecran`
l'ajoute en « police de secours » de la police par défaut au démarrage.

Emojis inclus :
🔥💨⚡❄🧊🌀🌪💧🌊☠🦠💀🗡⚔🏹🛡🪓🔪🔨🪄🔮💎💰🪙🏆👑💍📿🧪⚗🍀🌿🌱🍄🌙⭐🌟✨☀🌩💥🎯❤💚💙💜🩸⏳⌛🔋🧲🪶🦴👢🧤🎒🗝🕯📜💣🧨🌋🪨🐉🕸🦇👁🌑🌞🧿⛓🪤🩹⚙🎰🔄🎫

Pour en ajouter : prendre la police complète (paquet Ubuntu `fonts-noto-color-emoji`), puis
`pyftsubset NotoColorEmoji.ttf --unicodes-file=codes.txt --output-file=emoji.ttf --no-layout-closure`
(outil `fonttools`), avec dans `codes.txt` les points de code de TOUS les emojis voulus (anciens et
nouveaux), sans le sélecteur U+FE0F. N'écrire les emojis dans les données que sans U+FE0F.

## Polices du thème Grimoire (étape 187)

- `titres.ttf` (« Hyper Titres ») : tirée de **Cinzel** (Natanael Gama, licence SIL Open Font License 1.1,
  voir `OFL_cinzel.txt`), en gras. Lettres gravées dans la pierre, pour les titres et les boutons principaux.
- `texte.ttf` et `texte_gras.ttf` (« Hyper Texte ») : tirées de **Alegreya** (Huerta Tipográfica, licence
  SIL Open Font License 1.1, voir `OFL_alegreya.txt`). Une écriture de livre ancien, pour tout le texte.

Elles ont été préparées par `outils/polices/preparer_polices.py` (avec `fonttools`) : une seule graisse,
seulement les lettres latines (accents compris), des chiffres « alignés » (tous de la même hauteur) et,
pour Alegreya, un dessin **agrandi de 16 %** : à la même taille, elle est aussi lisible que la police
d'avant. Comme elles sont modifiées, la licence leur demande un autre nom (« Hyper ... »).

Elles sont utilisées par le thème `interface/theme_grimoire.tres` (avec la police des emojis en secours).
