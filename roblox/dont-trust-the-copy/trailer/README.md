# Bande-annonce et Short

Deux films : la bande-annonce (16:9, 2 min 35) et le Short (9:16, 30 s), en français ou en anglais.

Les images sont calculées par `film/`, à partir des vrais décors, monstres et animations du jeu. **Ce ne sont pas des captures de Roblox Studio** : la lumière et les personnages diffèrent un peu de ce qu'on voit en jouant.

| Dossier | Rôle |
|---|---|
| `film/shots.js` | tous les plans : caméra, lumière, mouvement |
| `film/run.js` | `node run.js SORTIE plan 30 1920 1080` calcule un plan ; `all.sh` les calcule tous |
| `film/scenes.tar.xz` | décors et scènes du monstre exportés du jeu (`film/` et `view/`, à placer côte à côte ; `view/` attend aussi `three.module.js` et les textures) |
| `cut/edl.py` | le montage : ordre des plans, durées, textes FR et EN |
| `cut/mix.py` | la musique et les bruitages : `python3 mix.py long` ou `short` |
| `cut/cut.py` | étalonnage, textes, export : `python3 cut.py long fr` |
| `cut/final.sh`, `cut/check.py` | version à mettre en ligne ; mesure du calage des cris |
| `cut/sons.py`, `cut/find.py` | recherche et téléchargement des sons libres |

Tempo 120 : une demi-seconde par temps, les coupes tombent dessus. Niveau final −14 LUFS.
Dans chaque scène du monstre, le visage surgit 4,33 s après le début et reste 0,87 s : c'est là que tombe le cri.

Pour remplacer un plan par une vraie capture, déposer un fichier du même nom dans `film/H` (ou `film/V`) et relancer `cut.py`.
Les sons sont listés dans `SONS.md`.
