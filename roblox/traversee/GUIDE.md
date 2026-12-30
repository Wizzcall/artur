# Passe la Ligne ! (nom provisoire)

Une personne est tirée au sort pour attraper ; les autres traversent trois fois la piste jusqu'à la ligne.

- Construire : `rojo build -o Traversee.rbxlx`
- Tester : `lune run tests/simulation` (ajouter `apercu <dossier>` pour exporter les cartes)
- Cartes (`src/server/Carte.luau`) : forêt, montagne, centre-ville, une par manche (`Config.Lieux`)
- `assets/Modeles.rbxm` vient des packs gratuits officiels de Roblox : « Forest Pack » 6432306802, « Modular Building Kit - Modern City » 13168370735 et le mobilier urbain du pack de ville. Aucun script n'en est conservé. Pour refaire l'extraction : `lune run tools/extraire <dossier>`.
