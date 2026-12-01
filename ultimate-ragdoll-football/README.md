# ULTIMATE RAGDOLL FOOTBALL — V2 (ragdoll)

Jeu de football multijoueur Roblox (Luau).
- **Étape 1** : terrain, deux équipes, ballon physique, sprint/endurance, tir chargé, passe assistée,
  buts, chrono, tableau des scores, HUD PC / mobile / manette.
- **Étape 2** : ragdoll physique (R15 et R6), tacles glissés, plongeons et arrêts, chocs entre joueurs,
  ballon qui renverse, têtes, reprises de volée, célébrations physiques.

> **Pour installer le jeu dans Studio : `dist/UltimateRagdollFootball.zip`** → voir `INSTALLATION.md`.
> Le fichier `UltimateRagdollFootball.rbxlx` s'ouvre directement avec *Fichier → Ouvrir depuis un fichier*.
> Pour régénérer ce dossier après une modification de `src/` : `python3 tools/build_place.py`.

Tout le stade est **généré par code** au lancement : aucun modèle ni asset à importer.

---

## 1. Installation

### Option A — Rojo (recommandé)
1. Installer Rojo (plugin Studio + CLI) : https://rojo.space
2. Dans ce dossier : `rojo serve`
3. Studio → nouveau place **Baseplate** → plugin Rojo → *Connect*.

### Option B — Copier-coller manuel
Créer exactement cette arborescence dans Studio (le nom des objets compte) :

| Objet Studio | Type | Fichier source |
|---|---|---|
| `ReplicatedStorage/Modules` | Folder | — |
| `ReplicatedStorage/Modules/Config` | ModuleScript | `src/ReplicatedStorage/Modules/Config.luau` |
| `ReplicatedStorage/Modules/Remotes` | ModuleScript | `src/ReplicatedStorage/Modules/Remotes.luau` |
| `ServerScriptService/Main` | **Script** | `src/ServerScriptService/Main.server.luau` |
| `ServerScriptService/SecurityManager` | ModuleScript | `src/ServerScriptService/SecurityManager.luau` |
| `ServerScriptService/FieldBuilder` | ModuleScript | `src/ServerScriptService/FieldBuilder.luau` |
| `ServerScriptService/TeamManager` | ModuleScript | `src/ServerScriptService/TeamManager.luau` |
| `ServerScriptService/PlayerStats` | ModuleScript | `src/ServerScriptService/PlayerStats.luau` |
| `ServerScriptService/MovementManager` | ModuleScript | `src/ServerScriptService/MovementManager.luau` |
| `ServerScriptService/BallManager` | ModuleScript | `src/ServerScriptService/BallManager.luau` |
| `ServerScriptService/MatchManager` | ModuleScript | `src/ServerScriptService/MatchManager.luau` |
| `ServerScriptService/RagdollManager` | ModuleScript | `src/ServerScriptService/RagdollManager.luau` |
| `ServerScriptService/ActionManager` | ModuleScript | `src/ServerScriptService/ActionManager.luau` |
| `StarterPlayer/StarterPlayerScripts/Controls` | **LocalScript** | `src/StarterPlayer/StarterPlayerScripts/Controls.client.luau` |
| `StarterPlayer/StarterPlayerScripts/BallFX` | **LocalScript** | `src/StarterPlayer/StarterPlayerScripts/BallFX.client.luau` |
| `StarterPlayer/StarterPlayerScripts/RagdollClient` | **LocalScript** | `src/StarterPlayer/StarterPlayerScripts/RagdollClient.client.luau` |
| `StarterGui/MatchHUD` | **ScreenGui** — `ResetOnSpawn = false`, `IgnoreGuiInset = true` | — |
| `StarterGui/MatchHUD/HUD` | **LocalScript** | `src/StarterGui/MatchHUD/HUD.client.luau` |

### Réglages Studio conseillés
- `Lighting > Technology` = **Future** (non modifiable par script).
- `StarterPlayer > EnableMouseLockOption` = **false** (Maj sert au sprint ; le script prend déjà la priorité sur la touche).
- Le `SpawnLocation` du template est désactivé automatiquement ; vous pouvez aussi le supprimer.

## 2. Objets créés automatiquement au lancement

| Emplacement | Contenu | Créé par |
|---|---|---|
| `Workspace/Stadiums/ClassicStadium` | pelouse rayée, lignes, 2 buts + filets, murs invisibles, plafond, panneaux, tribunes | FieldBuilder |
| `Workspace/MatchZones` | `GoalZone_PositiveX/NegativeX` (+ confettis) | FieldBuilder |
| `Workspace/SpawnPoints` | SpawnLocations AZUR / VOLCAN | FieldBuilder |
| `Workspace/Football/Ball` | ballon (propriété réseau serveur) | BallManager |
| `ReplicatedStorage/RemoteEvents` | `KickBall`, `SetSprint`, `BodyAction`, `MatchNotify` | Remotes |
| `ReplicatedStorage/MatchState` | attributs `State`, `TimeLeft`, `ScoreHome`, `ScoreAway`, `Message`, `KickoffTeam` | MatchManager |
| `Teams` | AZUR (attaque → +X), VOLCAN (attaque → −X) | TeamManager |

## 3. Commandes

| Action | PC | Manette | Mobile |
|---|---|---|---|
| Tir (maintenir = puissance) | Clic gauche | R2 | bouton TIR |
| Passe (vise un coéquipier dans un cône de 40°) | E | X / Carré | bouton PASSE |
| Sprint | Maj gauche (maintenir) | L3 (bascule) | bouton SPRINT (bascule) |
| Tacle glissé | F | B / Rond | bouton TACLE |
| Plongeon | Q | Y / Triangle | bouton PLONGER |
| Ragdoll / se relever | R | Croix bas | — |
| Célébration (hors jeu) | C | Croix haut | bouton FÊTE |
| Viser | caméra | stick droit | glisser l'écran |

Tête et reprise de volée sont automatiques : tirer quand le ballon est en l'air (au-dessus du bassin = tête).
Lever la caméra = frappe plus haute (lob). Un tir relâché 0,3 s avant d'atteindre le ballon part quand même (tampon d'entrée).

## 4. Architecture et dépendances

```
Main (Script)
 ├─ Remotes            (ReplicatedStorage) crée les RemoteEvents
 ├─ FieldBuilder       → construit stade, zones de but, spawns, éclairage
 ├─ TeamManager        → équipes, répartition, contour couleur d'équipe
 ├─ PlayerStats        → leaderstats de session (Buts, Passes D., Tirs)
 ├─ MovementManager    → vitesse / sprint / endurance (Security)
 ├─ RagdollManager     → Motor6D ↔ BallSocketConstraint, colliders, propriété réseau serveur
 ├─ BallManager        → ballon, dribble, tirs, passes, têtes, volées (Security, TeamManager, Ragdoll)
 ├─ MatchManager       → machine à états du match (tous les modules ci-dessus)
 └─ ActionManager      → tacles, plongeons/arrêts, chocs, célébrations (lit MatchState)
Clients : Controls (entrées) · RagdollClient (état Humanoid + caméra) · BallFX (ombre + traînée) · HUD
```

Machine à états : `Waiting → Kickoff → Playing → (Goal → Kickoff → Playing)* → FullTime → Waiting`.

## 5. Physique ragdoll (étape 2)
- Chaque Motor6D (sauf HumanoidRootPart ↔ torse) est désactivé et remplacé par une **BallSocketConstraint**
  avec limites d'angle par articulation (cou, épaules, coudes, hanches, genoux…).
- Des **colliders invisibles** sont soudés aux membres : le Humanoid ne peut pas couper leurs collisions,
  les membres ne traversent pas la pelouse. Des `NoCollisionConstraint` évitent les tremblements aux articulations.
- Pendant le ragdoll, **le serveur possède le corps** : impulsion identique pour tous, impossible à annuler
  par un tricheur, détection des tacles et des arrêts faite avec les vraies positions.
- À la fin : Motor6D réactivés, personnage redressé au-dessus du torse, propriété rendue au joueur.
  Tout ce que crée le ragdoll est détruit : aucun objet ne s'accumule.
- Durée maximale garantie (`Config.Ragdoll.MaxDuration`), relevé forcé de tous les joueurs à chaque coup d'envoi.

| Déclencheur | Qui tombe | Réglages |
|---|---|---|
| Tacle (F) | le tacleur glisse ; l'adversaire touché tombe 1,8 s | `Actions.Tackle` |
| Plongeon (Q) | le plongeur ; le ballon touché est dévié (arrêt compté s'il allait au but) | `Actions.Dive` |
| Choc à pleine course | le joueur le plus lent des deux adversaires | `Actions.Bump` |
| Ballon frappé > 100 studs/s | le joueur touché (sauf le tireur) | `Actions.BallKnock` |
| Touche R | soi-même (réappuyer pour se relever) | `Ragdoll` |
| Célébration (C) | soi-même, hors temps de jeu | `Actions.Celebrate` |

Les coéquipiers ne peuvent pas se renverser entre eux (tacles et chocs), pour éviter le sabotage.

## 6. Sécurité (serveur autoritaire)
- Ballon **toujours** possédé par le serveur (`SetNetworkOwner(nil)`) : un client ne peut pas le déplacer.
- `KickBall` : limite de débit (token bucket), contrôle des types / NaN / infini, cooldown,
  vérification de la distance joueur ↔ ballon **avec les positions serveur**, puissance bornée 0-1.
  La trajectoire finale est **calculée par le serveur** ; le client n'envoie qu'une direction et une puissance.
- `BodyAction` : liste blanche d'actions, état du match vérifié, cooldown et coût d'endurance serveur,
  impossible de tacler pendant un ragdoll ou pendant le coup d'envoi ; la direction du tacle vient du serveur.
- `SetSprint` : booléen uniquement ; l'endurance est calculée et décomptée côté serveur.
- Buts, scores, chrono, buteur/passeur, stats : exclusivement serveur.
- Données malformées répétées → expulsion (25 infractions). Les échecs de distance (lag) ne sont jamais sanctionnés.

## 7. Procédure de test

La procédure complète (étapes 1 et 2, solo et multijoueur) est dans **`INSTALLATION.md`**.
Rappel des points de l'étape 1 :

**Test solo** (`Config.Match.MinPlayers = 1`) — bouton *Play* :
1. Sortie : `[URF] Serveur prêt` ; aucun message d'erreur rouge.
2. Stade visible, vous apparaissez sur la bande latérale, contour coloré de votre équipe.
3. HUD : `AZUR 0 | 4:00 | 0 VOLCAN`, « TU JOUES POUR … → / ← ».
4. Compte à rebours 3-2-1-GO : vous êtes replacé et bloqué, puis libéré.
5. Courir sur le ballon → il est poussé devant vous (dribble).
6. Maintenir clic gauche → jauge PUISSANCE ; relâcher près du ballon → tir. Plus la jauge est pleine, plus c'est fort.
7. Maj → la jauge ENDURANCE baisse, vitesse augmentée ; à 0, le sprint s'arrête jusqu'à 15 %.
8. Marquer dans le but adverse → bannière **BUT !** + confettis, score +1, `Buts` +1 dans le classement,
   coup d'envoi pour l'équipe qui a encaissé. Marquer dans son propre but → « Contre son camp ».
9. Laisser le chrono à 0 (mettre `Config.Match.Duration = 20` pour aller vite) → bannière de fin, nouveau match 10 s plus tard.

**Test multijoueur** — onglet *Test* → *Clients and Servers* → 2 ou 4 joueurs → *Start* :
1. Les joueurs sont répartis dans les deux équipes.
2. Une passe (E) vers un coéquipier placé devant part vers lui ; un but marqué après cette passe donne `Passes D.` +1 au passeur.
3. Dans la fenêtre *Server*, vérifier que `Workspace.Football.Ball` n'a jamais de propriétaire client.
4. Fermer un client pendant un match avec `MinPlayers = 2` → « MATCH INTERROMPU », retour à l'échauffement.

**Test mobile** : *Test* → *Device* → un téléphone : boutons TIR / PASSE / SPRINT visibles, HUD lisible.

## 8. Réglages rapides (`Config.luau`)
- Ballon trop glissant → `Ball.GroundDrag` ↑ ; trop lourd en l'air → `Ball.GravityScale` ↓.
- Tirs trop forts → `Kick.Shot.MaxSpeed` ↓ ; trop hauts → `Kick.Shot.MaxLift` ↓.
- Dribble trop collant → `Dribble.Blend` ↓ ou `Dribble.Radius` ↓.
- Sons : renseigner `Config.Sounds` avec des sons **libres de droits** de la Creator Store (vide = silencieux).

## 9. État actuel — honnêteté
- Code vérifié ici : **syntaxe Luau validée** (StyLua), **variables non définies / non utilisées** contrôlées (selene),
  fichier `.rbxlx` validé comme XML, relecture de la logique.
  Il **n'a pas pu être exécuté dans Roblox Studio** depuis cet environnement : suivez la procédure de test ci-dessus
  et renvoyez-moi toute erreur de la fenêtre *Output* (copier le texte rouge), je corrige.
- Les valeurs de physique sont un point de départ : elles se règlent en jeu.
- Les célébrations sont **physiques** (pas d'animations) : de vraies animations demandent des assets publiés sur ton compte.
- Pas encore inclus : fautes / cartons, DataStore, modes, progression, personnalisation, menus.

## 10. Feuille de route
1. ✅ **V1 jouable** (ce dossier)
2. ✅ Ragdoll activable + tacles, plongeons, collisions joueur ↔ joueur, têtes et reprises de volée, célébrations
3. Statistiques (10 attributs) + fiche joueur + **DataManager** (DataStoreService, sessions verrouillées, retries)
4. Matchmaking et modes : 1v1, 2v2, 4v4, 5v5, Penalty, Entraînement, Free Play, Ranked, Pro League
5. Progression : XP, 100 niveaux, rangs, saisons, classements mondial / amis (OrderedDataStore)
6. Menu principal, inventaire, personnalisation, boutique (cosmétique uniquement)
7. Stades (pro, urbain, nocturne, international), public animé, météo, son
