# Vidéos à placer dans `clips/` (film de 3 min)

- Nom du fichier = numéro : `10.mp4`. Départ à un instant précis : `10@372.mp4` (372 s).
- Plusieurs vidéos par moment, c'est mieux : `10_a@372.mp4`, `10_b@410.mp4`. La durée est partagée entre elles.
- « Repère » : instant **approximatif**, déduit des vignettes publiques de YouTube (prises vers 25, 50 et 75 % de la vidéo). À ajuster à l'œil.
- **Chaque partie est un mini-edit « smooth reverse » en 3 temps** : `10_1_but.mp4` (il marque), `10_2_trophee.mp4` (ils lèvent le trophée), `10_3_ensemble.mp4` (tous ensemble). Pour un match sans trophée : but, joie, équipe réunie.

| N° | Durée | Moment | Vidéo | Repère |
|---|---|---|---|---|
| 01 | 6 s | PSG–OM, Ramos 90e+4 | https://youtu.be/f_tcfxeWas0 (Ligue 1) | |
| **02** | 11 s | **Trophée des Champions** | https://youtu.be/VMsSwI2uLFU (PSG, Inside) | plutôt vers la fin |
| 03 | 8 s | PSG 5-0 OM | https://youtu.be/0cq8ncLayCg (PSG) | |
| 04 | 8 s | Chelsea 5-2 puis 3-0 | https://youtu.be/wHh23Ez4AwI et https://youtu.be/dZIYeXy94W4 (PSG) | |
| 05 | 8 s | Liverpool 0-2 PSG | https://youtu.be/ga2KdaLkI8k (Liverpool FC) | |
| 06 | 10 s | PSG 5-4 Bayern | https://youtu.be/AvAuHdq0JHY (PSG) | |
| 07 | 6 s | Bayern 1-1, en finale | https://youtu.be/6g2eTtSt690 (PSG) | |
| **08** | 13 s | **Champions de France** | https://youtu.be/LJE1KqVG-O0 (PSG) | médailles et sourires vers 3:00 |
| 09 | 11 s | Finale, tirs au but | https://youtu.be/bIqf8kF2Kvw (PSG, The Movie) | joie vers 29:00 |
| **10** | 19 s | **Levée de la Ligue des Champions** | https://youtu.be/p5jV_72aZPk (Stan Sport) | médailles vers 6:10, levée après |
| 11 | 12 s | Paris en fête | https://youtu.be/ObAqX3fKyZY (PSG) | trophée levé vers 41:00 |
| **12** | 11 s | **Supercoupe d'Europe** | https://youtu.be/pjFSf1SDzTk (PSG, The Movie) | plutôt vers la fin |
| 13 | 7 s | Man City 2-4 PSG | https://youtu.be/GiK8cwvu9BE (Man City) | |
| 14 | 7 s | PSG 4-2 Barça | https://youtu.be/n3yZSGT-2Cc (PSG) | |
| **15** | 12 s | **Coupe Intercontinentale** | https://youtu.be/Wz3MCbKWu7Y (beIN Sports) | groupe avec la coupe vers 13:00 |
| **16** | 15 s | **Tous ensemble** | https://youtu.be/46vl_25iKDg (beIN Sports) | trophée levé vers 16:45 et 25:10 |
| **17** | 12 s | **Final** | https://youtu.be/ObAqX3fKyZY (PSG) | vers 41:00 |

## Version actuelle du film
Le film utilise de vraies vidéos filmées (Mixkit et Coverr, licences libres), rangées dans `bibliotheque/` ; le détail est dans `bibliotheque/SOURCES.csv`.
Ce sont des images d'illustration : on n'y voit ni les joueurs du PSG, ni les vrais matchs.
L'ordre des plans est dans `selection.json` (`clip@début*mesures`). Dès qu'une vidéo est posée dans `clips/` avec le bon numéro (ex. `10_2_trophee@12.mp4`), elle remplace les images d'illustration de cette partie.
Les vidéos et les sons ne sont pas dans Git : liens de téléchargement dans `SOURCES.csv`.
