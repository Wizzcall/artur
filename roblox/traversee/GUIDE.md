# Passe la Ligne ! (nom provisoire)

Une personne est tirée au sort pour attraper ; les autres traversent trois fois la piste jusqu'à la ligne.

Avant chaque traversée, un coureur tiré au sort choisit : **héros** (il traverse seul d'abord, +30 pièces s'il passe, puis les autres partent) ou **poulet** (tout le monde part en même temps). Sans réponse : poulet.

- Construire : `rojo build -o Traversee.rbxlx`
- Tester : `lune run tests/simulation` (ajouter `apercu <dossier>` pour exporter les cartes)
- Cartes (`src/server/Carte.luau`) : six lieux d'hiver sans obstacle (`Config.Lieux`), les joueurs votent entre trois avant chaque partie
- `assets/Modeles.rbxm` : cinq immeubles du pack gratuit officiel Roblox « Modular Building Kit - Modern City » (13168370735), sans aucun script. Pour refaire l'extraction : `lune run tools/extraire <dossier>`.
- Minuit : compte à rebours à l'heure locale du joueur, bouquet final et « Bonne année » ; l'année affichée se calcule toute seule. La version de Noël est dans l'historique git (a7a8fa7).
- Boutique (`Config.Rayons`) : les armes et les objets sont nos créations, dessinées pièce par pièce dans `Inventions.luau`. Ailes, chapeaux et costumes sont des accessoires créés par Roblox (numéros du catalogue).
- Rôles : seul l'attrapeur a FRAPPER (le coup touche à `portee` pas et ralentit `gel` secondes ceux qui sont autour) ; seuls les coureurs ont ESQUIVE.
- Objets de coureur : des consommables, achetés à l'unité (`Config.StockMax` = 9 de chaque), `usages` par manche au plus. Trois kits et une adrénaline offerts au départ. L'objet choisi vaut pour toute la manche.
- Butin (`Config.Butin`) : 16 pièces éparpillées à chaque traversée ; un fragment une traversée sur cinq, au milieu de la piste. Un héros qui passe gagne aussi un fragment. Les articles légendaires se paient en fragments (`fragments` dans `Config.Rayons`), jamais vendus en Robux.
- Danses (`Config.Rayons`) : animations créées par Roblox, au lobby (bouton DANSER) et sur la scène de victoire. Musiques : catalogue APM Music mis à disposition par Roblox pour les jeux Roblox. Cette licence ne couvre pas les vidéos publiées ailleurs (YouTube, TikTok) : y remplacer la musique.
- Ailes (`force`, `recharge`), chapeau (`bonus` % de pièces, `boucliers` par manche), traînée (`depart` % d'accélération). Le serveur seul décide des coups, des boucliers et du butin.
- Lobby (`src/server/Hub.luau`) : place enneigée avec boutique, roue, armes exclusives, portail et trois classements mondiaux (`Classement.luau` : temps de jeu, manches gagnées, coureurs attrapés ; relus toutes les 2 minutes)
- Roue (`Config.Roue`) : un tour offert toutes les 20 h, puis 150 pièces gagnées en jouant, jamais de Robux. Infini : 0,001 %.
- Armes à 99 Robux (`Config.Rayons`, dernier rayon) : créer trois passes dans l'expérience, puis mettre leurs numéros dans `pass`. Tant que `pass = 0`, le jeu affiche « Bientôt ».
- Publié sur l'expérience 10797488903, place 100979580051719 (Mamie est la place 9331314315 : ne jamais publier ce jeu dessus).
