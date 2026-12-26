# Which One Is Real? — prototype Roblox

Horreur sociale, 1 à 8 joueurs (des bots complètent jusqu'à 5).

## Tester
1. Télécharger `WhichOneIsReal.rbxlx`, l'ouvrir dans Roblox Studio, puis **Play** (F5).
2. La map est construite au lancement : le chalet n'apparaît pas tant qu'on n'a pas appuyé sur Play.
3. Pour choisir son rôle : `ReplicatedStorage > Shared > Config`, `ForceRole = "DOUBLE"`, `"TARGET"` ou `"WITNESS"`.
4. Avatars en R15 (réglage par défaut des nouvelles expériences).

Touches du Double : `Q` attaquer, `R` saboter (boutons tactiles sur mobile).

## Code
- `src/shared/Config.luau` : tous les réglages
- `src/server/Round.luau` : déroulé et règles, sans API Roblox
- `src/server/World.luau` : avatars, lumières, fusibles, téléportations
- `src/server/Bots.luau`, `src/server/MapBuilder.luau`, `src/client/Main.client.luau`

Reconstruire : `rojo build -o WhichOneIsReal.rbxlx` · Tests : `luau tests/run.luau`
