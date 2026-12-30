# Passe la Ligne ! (nom provisoire)

Une personne est tirée au sort pour attraper ; les autres traversent trois fois la piste jusqu'à la ligne.

Avant chaque traversée, un coureur tiré au sort choisit : **héros** (il traverse seul d'abord, +30 pièces s'il passe, puis les autres partent) ou **poulet** (tout le monde part en même temps). Sans réponse : poulet.

- Construire : `rojo build -o Traversee.rbxlx`
- Tester : `lune run tests/simulation` (ajouter `apercu <dossier>` pour exporter les cartes)
- Cartes (`src/server/Carte.luau`) : six lieux d'hiver sans obstacle (`Config.Lieux`), les joueurs votent entre trois avant chaque partie
- `assets/Modeles.rbxm` : cinq immeubles du pack gratuit officiel Roblox « Modular Building Kit - Modern City » (13168370735), sans aucun script. Pour refaire l'extraction : `lune run tools/extraire <dossier>`.
- Minuit : compte à rebours à l'heure locale du joueur, bouquet final et « Bonne année » ; l'année affichée se calcule toute seule. La version de Noël est dans l'historique git (a7a8fa7).
- Boutique (`Config.Rayons`) : les armes et les objets sont nos créations, dessinées pièce par pièce dans `Inventions.luau`. Ailes, chapeaux et costumes sont des accessoires créés par Roblox (numéros du catalogue).
- Objets de coureur : `usages` par manche, `duree` ; le kit de soin s'utilise dans les `DelaiSoin` secondes après avoir été touché. L'objet choisi vaut pour toute la manche.
- Pouvoirs : épée (`portee`, `gel`, `recharge`, `elan`), ailes (`force`, `recharge`), chapeau (`bonus` % de pièces, `boucliers` par manche), traînée (`depart` % d'accélération). Tout se règle dans `Config.luau`. Le serveur seul décide des coups d'épée et des boucliers.
- Lobby (`src/server/Hub.luau`) : place enneigée avec boutique, roue, armes exclusives, portail et trois classements mondiaux (`Classement.luau` : temps de jeu, manches gagnées, coureurs attrapés ; relus toutes les 2 minutes)
- Roue (`Config.Roue`) : un tour offert toutes les 20 h, puis 150 pièces gagnées en jouant, jamais de Robux. Infini : 0,001 %.
- Armes à 99 Robux (`Config.Rayons`, dernier rayon) : créer trois passes dans l'expérience, puis mettre leurs numéros dans `pass`. Tant que `pass = 0`, le jeu affiche « Bientôt ».
