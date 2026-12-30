# Passe la Ligne ! (nom provisoire)

Une personne est tirée au sort pour attraper ; les autres traversent trois fois la piste jusqu'à la ligne.

- Construire : `rojo build -o Traversee.rbxlx`
- Tester : `lune run tests/simulation` (ajouter `apercu <dossier>` pour exporter les cartes)
- Cartes (`src/server/Carte.luau`) : six lieux (`Config.Lieux`), les joueurs votent entre trois avant chaque partie
- `assets/Modeles.rbxm` : cinq immeubles du pack gratuit officiel Roblox « Modular Building Kit - Modern City » (13168370735), sans aucun script. Pour refaire l'extraction : `lune run tools/extraire <dossier>`.
