# Don't Trust The Copy — prototype Roblox

Horreur sociale, 1 à 12 joueurs, complétés par des bots.

## Tester
1. Télécharger `DontTrustTheCopy.rbxlx`, l'ouvrir dans Roblox Studio, puis **Play** (F5).
2. La map est construite au lancement : le chalet n'apparaît pas tant qu'on n'a pas appuyé sur Play.
3. Pour choisir son rôle : `ReplicatedStorage > Shared > Config`, `ForceRole = "DOUBLE"`, `"KILLER"`, `"TARGET"` ou `"WITNESS"`.
4. Avatars en R15 (réglage par défaut des nouvelles expériences).

Touches du Double : `F` attaquer, `R` saboter, `G` bloquer une porte, `T` faux cri.
Touches du Tueur : `F` attaquer, `G` piège, `T` poupée maudite (boutons tactiles sur mobile).

## Sauvegarde
Les pièces ne sont sauvegardées que si le jeu est publié. Pour tester la sauvegarde dans Studio :
Game Settings > Security > *Enable Studio Access to API Services*.

## Code
- `src/shared/Texts.luau` : tous les textes, anglais et français
- `src/server/Leaderboards.luau` : classements mondiaux · `src/client/Haunts.luau` : apparitions et jumpscares
- `src/server/Data.luau`, `src/server/Profile.luau` : pièces, sauvegarde, boutique
- `src/shared/Config.luau` : tous les réglages
- `src/server/Round.luau` : déroulé et règles, sans API Roblox
- `src/server/World.luau` : avatars, lumières, fusibles, téléportations
- `src/server/Themes.luau` : les trois maps · `src/server/Props.luau` : les meubles · `src/client/Screamer.luau` : visages des screamers
- `src/server/Shop.luau` : achats en Robux
- `src/server/Bots.luau`, `src/server/MapBuilder.luau`, `src/client/Main.client.luau`

Reconstruire : `rojo build -o DontTrustTheCopy.rbxlx` · Tests : `sh tests/run.sh`

## Avant la sortie
- **Robux** : créer les game passes et produits dans le Creator Hub, puis coller leurs identifiants dans `Config` (`VipPassId`, `CoinPacks`, `passId` des effets). À 0, l'article reste caché.
- **Serveurs privés** : à activer dans les réglages de l'expérience, sur le Creator Hub.
- **Taille du serveur** : 12 joueurs maximum.
- **Questionnaire de maturité** : déclarer la peur forte, les sursauts et la violence sans sang.

## Version 0.7
- **Le monstre** est sculpté par `tools/sculpt.py`, qui écrit les maillages dans `src/client/Flesh`. `src/client/Sculpt.luau` les charge au lancement, `src/shared/Creature.luau` les anime.
  **À importer une fois dans Studio** : `Monstre.glb` (Accueil > Importer 3D), puis laisser le modèle où il tombe : `Monsters.luau` le range au lancement. Marche sans compte vérifié. Il est créé par `tools/export_glb.py`.
  Sans cet import, le jeu essaie les maillages de `Flesh` (compte vérifié et réglage Allow Mesh / Image APIs), puis une version simple.
- **La transformation** : `Round:scare` (règles), `src/client/Mutation.luau` (mise en scène). Touche **V** pour le Double. Durées et distances dans `Config` (`ScareRange`, `SceneTime`…).
- **Screamers plein écran** : seulement à ta mort et avec la poupée maudite (`src/client/Screamer.luau`).
- **Missions** : une par nuit, un mini-jeu chacune (`src/client/MiniGames.luau`).
- `src/shared/Sounds.luau` : tous les sons. Un son te gêne ? Remplace son identifiant ici.
- Tes propres monstres : glisse un modèle avec un `Humanoid` et un `HumanoidRootPart` dans **ServerStorage > Monstres**.
- Fréquence des apparitions et des bruits : `HauntDelay`, `ScatterDelay` dans `Config`.
