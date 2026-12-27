# Bande-annonce et Short

`make.py` monte les deux vidéos et fabrique la bande-son (originale, sans aucun son du commerce).
Un plan sans rush affiche une image provisoire. Les rushes se déclarent dans `rushes/plans.json` :

    { "couloir": ["prologue.mp4", 3.5], "cri1": ["monstre.mp4", 12.2, 0.9] }

fichier, seconde de départ et, si on veut le son du jeu, son volume.

    python3 trailer/make.py --rushes rushes --out sortie --lang fr

## Plans à filmer

| Fichier | Quoi filmer | Plans |
|---|---|---|
| 1 | Menu ☰, « prologue », en entier | reveil, couloir, visage |
| 2 | Marche lente, lumières allumées, sur les 3 maps | chalet, ecole, hopital |
| 3 | Le moment de la coupure | coupure |
| 4 | Menu ☰, boutons rouges : les 5 scènes | transfo1, transfo2, cri1, cri2 |
| 5 | Le monstre qui rôde, puis te poursuit | rode, poursuite, fuite |
| 6 | Caché dans l'armoire, sans bouger | armoire, souffle |
| 7 | Une mission à deux ouverte | duo |
| 8 | Un procès entier, les deux copies côte à côte | proces, question, reponse, vote |
