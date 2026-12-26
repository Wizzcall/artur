# Which One Is Real? — prototype Roblox

Horreur sociale, 1 à 8 joueurs (des bots complètent jusqu'à 5).

## Tester
1. Télécharger `WhichOneIsReal.rbxlx`, l'ouvrir dans Roblox Studio, puis **Play** (F5).
2. La map est construite au lancement : le chalet n'apparaît pas tant qu'on n'a pas appuyé sur Play.
3. Pour choisir son rôle : `ReplicatedStorage > Shared > Config`, `ForceRole = "DOUBLE"`, `"TARGET"` ou `"WITNESS"`.
4. Avatars en R15 (réglage par défaut des nouvelles expériences).

Touches du Double : `F` attaquer, `R` saboter, `G` bloquer une porte, `T` faux cri (boutons tactiles sur mobile).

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
- `src/server/Bots.luau`, `src/server/MapBuilder.luau`, `src/client/Main.client.luau`

Reconstruire : `rojo build -o WhichOneIsReal.rbxlx` · Tests : `sh tests/run.sh`
