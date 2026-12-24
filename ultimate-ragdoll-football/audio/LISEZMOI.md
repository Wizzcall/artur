# Mettre les sons dans le jeu

Dix fichiers à importer, dix numéros à coller au même endroit. Une seule fois.

## 1. Importer les fichiers
1. Ouvre `FootballUltimate.rbxl` dans Roblox Studio.
2. Menu du haut : **Affichage** (View) → **Gestionnaire d'éléments** (Asset Manager).
3. Clique sur **Importer** (Import) et choisis les 10 fichiers `.ogg` de ce dossier.
4. Attends la coche verte sur chacun. Roblox les vérifie : cela peut prendre un moment.

Si ton jeu appartient à un **groupe** Roblox, importe les sons dans ce groupe, pas sur ton compte.

## 2. Coller les numéros
1. Dans l'explorateur, à droite : **ReplicatedStorage → Modules → SoundIds**. Double-clique dessus.
2. Dans le gestionnaire d'éléments, dossier **Audio** : clic droit sur un son → **Copier l'identifiant** (Copy ID).
3. Colle-le entre les guillemets de la ligne qui porte **le même nom** que le fichier :

```lua
Effets = "1234567890",
```

4. Fais pareil pour les dix. Les lignes laissées vides restent muettes, le jeu marche quand même.
5. **Fichier → Enregistrer**, puis **Jouer** pour écouter.

| Fichier | Ce qu'on entend |
|---|---|
| Effets | frappes, tacles, sifflets, filet, but, public, tonnerre, feux d'artifice, boutons |
| Ambiances | foule, pluie, battements de cœur |
| MusiqueMenu | Le vestiaire · Le coup d'envoi |
| MusiqueNova (Grand Stade Ultimate) | Lumières · Carnaval · L'entrée des joueurs |
| MusiqueCauldron (Le Chaudron) | La fanfare du quartier · La montée · Coin de rue |
| MusiqueVolcano (Le Volcan) | La tribu · Lave · Tambours de guerre |
| MusiqueColiseum (Le Colisée) | Les trompes · La tribune · La légion |
| MusiqueCrown (Le Palais d'Or) | Palais d'or · Soir de gala · Le trophée |
| MusiqueAcademy (L'Académie) | Matin calme · Été · Bord de mer |
| MusiqueSkyline (Le Toit du Monde) | Néons · Funk des toits · Nuit blanche |

## Si un son reste muet
- Vérifie que le numéro est sur la bonne ligne.
- Vérifie que Roblox a fini de contrôler le fichier (create.roblox.com → Créations → Éléments de développement → Audio).
- Dans le jeu : **PARAMÈTRES** → volume des effets et de la musique.

## Droits
Les musiques sont des compositions originales, faites pour ce jeu.
- Instruments : MuseScore General SoundFont (licence MIT).
- Effets : SFX Kit by Wyzowl (CC0).
- Vraies foules, pluie et tonnerre : Freesound, base FSD50K (CC0), n° 369419, 410866, 189822, 113698, 130568, 380153, 17057, 427417.
