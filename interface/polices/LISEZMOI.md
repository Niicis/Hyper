# Police des emojis

`emoji.ttf` : une petite partie de la police **Noto Color Emoji** (Google, licence SIL Open Font
License 1.1, voir `OFL.txt`), avec seulement quelques dizaines d'emojis utiles au jeu (feu, vent,
foudre, armes, potions, trésors...). La police entière pèse plus de 10 Mo : trop lourd pour la
version web.

Pourquoi une police ? Dans un navigateur (version web, iPhone), Godot ne peut pas utiliser les emojis
du système : sans cette police, ils s'afficheraient comme des carrés vides. L'autoload `Ecran`
l'ajoute en « police de secours » de la police par défaut au démarrage.

Emojis inclus :
🔥💨⚡❄🧊🌀🌪💧🌊☠🦠💀🗡⚔🏹🛡🪓🔪🔨🪄🔮💎💰🪙🏆👑💍📿🧪⚗🍀🌿🌱🍄🌙⭐🌟✨☀🌩💥🎯❤💚💙💜🩸⏳⌛🔋🧲🪶🦴👢🧤🎒🗝🕯📜💣🧨🌋🪨🐉🕸🦇👁🌑🌞🧿⛓🪤🩹⚙

Pour en ajouter : prendre la police complète (paquet Ubuntu `fonts-noto-color-emoji`), puis
`pyftsubset NotoColorEmoji.ttf --unicodes-file=codes.txt --output-file=emoji.ttf --no-layout-closure`
(outil `fonttools`), avec dans `codes.txt` les points de code de TOUS les emojis voulus (anciens et
nouveaux), sans le sélecteur U+FE0F. N'écrire les emojis dans les données que sans U+FE0F.
