# FOOTBALL ULTIMATE — V21

Jeu de football multijoueur Roblox (Luau).
- **Étape 1** : terrain, deux équipes, ballon physique, sprint/endurance, tir chargé, passe assistée,
  buts, chrono, tableau des scores, HUD PC / mobile / manette.
- **Étape 2** : ragdoll physique (R15 et R6), tacles glissés, plongeons et arrêts, chocs entre joueurs,
  ballon qui renverse, têtes, reprises de volée, célébrations physiques.
- **Étape 3** : 10 attributs à répartir (budget commun), fiche joueur complète, note de match /10,
  XP et 100 niveaux, homme du match, historique, sauvegarde DataStore avec verrou de session.
- **V21** (version de test) : sons et huit produits Robux reliés, vrais prix lus sur Roblox, achats en tête de la boutique et bouton + à côté des pièces.
- **V20** (version de test, scènes validées) : scènes à caméra verrouillée de la bande-annonce (`SceneDefinitions`, `SceneManager`, `Scenes`) : tunnel, duel feu et foudre, dernier tir au ralenti, buteur, vainqueurs ; égalité en Match 5 contre 5 = tirs au but.
- **V19** : menus simplifiés et unifiés (`UIKit`), JOUER en un clic, écran de match allégé, stades aux matières lisses.
- **V18** : lumière, ciel et couleurs de chaque stade repris de la bande-annonce (`LightingLooks`), plus aucun match de nuit.
- **V17** : carte de joueur 3D, attributs plus sensibles en jeu, bilan de fin de match (`MatchSummary`), passes réussies comptées.
- **V16** : météo au choix avant le match (ou « Hasard »), orage, neige, pluie, brouillard refaits.
- **V15** : sons réels et 23 musiques, trois par stade, qui montent avec le match ; 10 fichiers à importer.
- **V14** : corps arrondi original pour tous, visages vivants, mouvements calculés ; caméra
  verrouillée derrière le joueur, 5 touches, tir aidé vers le but. À venir : stades, scènes.
- **V13** (version de test) : tout le monde démarre chauve en tenue de base, la monnaie s'appelle « pièces », deux entraînements
  (face au but avec 0 à 4 défenseurs ; parcours à construire avec 9 obstacles), un grand stade original par mode.
- **V12** (version de test) : joueurs ordinateur qui complètent les équipes, carrière pro (de 17 ans à la retraite, 3 divisions,
  transferts, actions décisives ou matchs entiers), clubs de pros de 20 membres avec championnat et coupe du week-end entre
  serveurs, 3 missions par jour, pass de saison de 30 paliers, menu dans un vestiaire 3D, musique et célébrations originales.
- **V11** (version de test) : ballon verrouillé au pied, caméra de match (1re / 3e personne, dirigée ou non sur le ballon),
  lob et ras de terre à la visée, aperçu de trajectoire, 8 équipes de villes, arbitre et assistants visibles, hors-jeu en
  5 contre 5, tacle debout dans le dos sanctionné, énergie en Robux, effets de match, 15 sons originaux, corps affinés.
- **V10** : 32 nations et 8 collections de tenues, 8 touches, dribbles, tacle debout, frappe à effet, gestes spéciaux,
  coiffures, barbes et looks (pièces ou Robux). Menu : 5 contre 5 et Entraînement ; les autres formats décrits plus bas
  restent dans le code mais ne sont plus proposés (ils serviront aux compétitions entre clubs).
- **Étape 4** : 10 modes, 11 avec le mode Arbitre (Match rapide, 1v1, 2v2, 4v4, 5v5, Classé, Pro League, Tirs au but, Entraînement,
  Free Play), matchmaking entre serveurs (MemoryStore + serveurs réservés), cote Elo, prolongation,
  tirs au but, forfait, terrain adapté à chaque mode.
- **Étape 5** : 17 rangs compétitifs (Bronze III → Légende), saisons automatiques de 8 semaines avec
  réinitialisation douce et récompenses, 100 niveaux de récompenses cosmétiques + pièces, plaque de nom,
  traînée de ballon personnalisée, classements mondial / amis / serveur, historique des saisons.
- **Étape 6** : menu principal (modes de jeu, personnage, boutique, inventaire, classement, statistiques, paramètres),
  tenue de football construite par code (maillot, short, chaussettes, chaussures, numéro, nom, accessoires,
  teinte des cheveux, animations), aperçu 3D, inventaire sauvegardé, boutique en pièces + packs Robux optionnels,
  paramètres sauvegardés, spectateur dans le menu.
- **Étape 7** : 5 stades (classique, professionnel, urbain, nocturne, international), public animé,
  écrans géants, projecteurs, éclairage dynamique, 6 météos avec effets visuels et léger effet sur le ballon,
  ambiance sonore, jeu de lumières sur les buts, réglage de qualité des effets.
- **Finition** : tests automatisés de la logique (Luau réel), tutoriel des nouveaux joueurs, optimisations
  mobile, corrections, kit de publication (descriptions, bande-annonce, plan YouTube).
- **Fautes, gardiens, mode Arbitre** : 5 fautes détectées par le serveur (tacle irrégulier, charge, main,
  hors-jeu, obstruction du gardien), cartons et expulsions, coups francs, penalties, sorties de but ;
  rôle de gardien (prise en main, relance, plongeon renforcé) ; 11ᵉ mode « Arbitre » avec un arbitre joueur.

> **Pour installer le jeu dans Studio : `dist/FootballUltimate.zip`** → voir `INSTALLATION.md`.
> Le fichier `FootballUltimate.rbxlx` s'ouvre directement avec *Fichier → Ouvrir depuis un fichier*.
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
| `ServerScriptService/DataManager` | ModuleScript | `src/ServerScriptService/DataManager.luau` |
| `ServerScriptService/PlayerAttributes` | ModuleScript | `src/ServerScriptService/PlayerAttributes.luau` |
| `ReplicatedStorage/Modules/StatsDefinitions` | ModuleScript | `src/ReplicatedStorage/Modules/StatsDefinitions.luau` |
| `StarterGui/StatisticsUI` | **ScreenGui** — `ResetOnSpawn = false`, `IgnoreGuiInset = true`, `DisplayOrder = 5` | — |
| `StarterGui/StatisticsUI/StatsPanel` | **LocalScript** | `src/StarterGui/StatisticsUI/StatsPanel.client.luau` |
| `ReplicatedStorage/Modules/ModeDefinitions` | ModuleScript | `src/ReplicatedStorage/Modules/ModeDefinitions.luau` |
| `ServerScriptService/ModeManager` | ModuleScript | `src/ServerScriptService/ModeManager.luau` |
| `ServerScriptService/MatchmakingManager` | ModuleScript | `src/ServerScriptService/MatchmakingManager.luau` |
| `ServerScriptService/RankingManager` | ModuleScript | `src/ServerScriptService/RankingManager.luau` |
| `ServerScriptService/PenaltyRules` | ModuleScript | `src/ServerScriptService/PenaltyRules.luau` |
| `StarterGui/PlayUI` | **ScreenGui** — `ResetOnSpawn = false`, `IgnoreGuiInset = true`, `DisplayOrder = 6` | — |
| `StarterGui/PlayUI/PlayMenu` | **LocalScript** | `src/StarterGui/PlayUI/PlayMenu.client.luau` |
| `ReplicatedStorage/Modules/ProgressionDefinitions` | ModuleScript | `src/ReplicatedStorage/Modules/ProgressionDefinitions.luau` |
| `ServerScriptService/ProgressionManager` | ModuleScript | `src/ServerScriptService/ProgressionManager.luau` |
| `ServerScriptService/LeaderboardManager` | ModuleScript | `src/ServerScriptService/LeaderboardManager.luau` |
| `StarterGui/LeaderboardUI` | **ScreenGui** — `ResetOnSpawn = false`, `IgnoreGuiInset = true`, `DisplayOrder = 7` | — |
| `StarterGui/LeaderboardUI/LeaderboardPanel` | **LocalScript** | `src/StarterGui/LeaderboardUI/LeaderboardPanel.client.luau` |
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
| `Workspace/SpawnPoints` | SpawnLocations domicile / extérieur | FieldBuilder |
| `Workspace/Football/Ball` | ballon (propriété réseau serveur) | BallManager |
| `ReplicatedStorage/RemoteEvents` | `KickBall`, `SetSprint`, `BodyAction`, `CareerAction`, `ClubAction`, `ClaimReward`, `MatchNotify`, `ProfileRequest`, `ProfileSync`, `SaveBuild`, `QueueJoin`, `QueueLeave`, `QueueStatus`, `TrainingAction`, `LeaderboardRequest`, `LeaderboardData`, `EquipItem`, `EnterGame`, `LeaveGame`, `SaveAppearance`, `BuyItem`, `SaveSettings`, `DebugEnvironment` (Studio uniquement) | Remotes |
| `ReplicatedStorage/MatchState` | attributs `State`, `TimeLeft`, `ScoreHome`, `ScoreAway`, `Message`, `KickoffTeam` | MatchManager |
| `Teams` | domicile (attaque → +X), extérieur (attaque → −X) | TeamManager |

## 3. Commandes

| Action | PC (clavier seul) | Manette | Mobile |
|---|---|---|---|
| *Se diriger* : la caméra reste derrière le joueur et tourne avec lui ; arrière tenu = demi-tour | Flèches ou Z Q S D | Stick gauche | Joystick |
| **Tir** : maintenir = puissance, flèches = côté du but, relâcher | Espace (ou clic) | R2 | TIR |
| **Passe** (vise un coéquipier ; sans le ballon : la demander) | E | X / Carré | PASSE |
| **Dribble** + direction ; **maintenu, jauge pleine = geste spécial** ; après un but = fêter ; à l'entraînement = ballon à moi | A (Q en QWERTY) | Y / Triangle | DRIBBLE |
| **Tacle** : debout, ou glissé en sprintant ; gardien = plonger | F | B / Rond | TACLE |
| **Sprint** | Maj gauche | L3 (bascule) | SPRINT |
| *Énergie* (quand le bouton apparaît) | G ou le bouton | toucher le bouton | bouton ÉNERGIE |

Pas besoin de souris ni de pavé tactile : la souris reste libre. Pour regarder autour, clic droit maintenu, doigt sur la
droite de l'écran ou stick droit ; la caméra revient ensuite toute seule derrière le joueur. Le saut est automatique
(tirer quand un ballon haut arrive).
**Ballon verrouillé** : dès que tu le prends, il reste à ton pied jusqu'à ta frappe, un tacle ou une chute.
Tête et reprise de volée sont automatiques : tirer quand le ballon est en l'air. Le **MENU** (touche M ou bouton)
regroupe modes, profil, tenues, dribbles, boutique, classements et réglages. Le poste de gardien se choisit avec le
bouton « DEVENIR GARDIEN » en bas de l'écran.

**Geste spécial**, selon tes attributs les plus forts :

| Attributs dominants | Geste | Effet |
|---|---|---|
| Puissance, Précision, Détente | SUPER RETOURNÉ | retourné acrobatique, la frappe la plus puissante du jeu |
| Vitesse, Accélération, Contrôle, Endurance | ULTRA VITESSE | +40 % de vitesse pendant 4 s, sans fatigue |
| Défense, Équilibre | SUPER DÉFENSEUR | 6 s : impossible à renverser, tacles plus larges, dribbles contrés |
| (poste de gardien) | MUR INFRANCHISSABLE | 6 s : plongeons plus longs |

**Dribbles** : 4 gratuits (Grand pont, Crochet, Râteau, Roulette), 6 à acheter en pièces ou en Robux (Sombrero,
Élastique, Passement de jambes, Virgule, Toupie, Arc-en-ciel). Même coût et même esquive pour tous.

## 4. Architecture et dépendances

```
Main (Script)
 ├─ Remotes            (ReplicatedStorage) crée les RemoteEvents
 ├─ FieldBuilder       → construit stade, zones de but, spawns, éclairage
 ├─ TeamManager        → équipes, répartition, contour couleur d'équipe
 ├─ PlayerAttributes   → cache serveur des 10 attributs (lu par le gameplay)
 ├─ DataManager        → DataStore : chargement, verrou de session, sauvegardes, mode invité
 ├─ PlayerStats        → stats du match, note /10, XP, homme du match → profil (DataManager)
 ├─ MovementManager    → vitesse / sprint / endurance (Security)
 ├─ RagdollManager     → Motor6D ↔ BallSocketConstraint, colliders, propriété réseau serveur
 ├─ BallManager        → ballon, dribble, tirs, passes, têtes, volées (Security, TeamManager, Ragdoll)
 ├─ MatchManager       → machine à états du match (tous les modules ci-dessus)
 ├─ BotManager         → joueurs ordinateur : placement, passes, tirs, gardien
 ├─ CareerManager      → carrière pro (CareerDefinitions) ; MomentRules joue les actions décisives
 ├─ ClubManager        → clubs de pros : fiches, invitations, file entre serveurs, résultats (ClubDefinitions)
 ├─ SeasonManager      → missions du jour et pass de saison (SeasonDefinitions)
 └─ ActionManager      → tacles, plongeons/arrêts, chocs, célébrations (lit MatchState)
Clients : Controls (entrées) · RagdollClient (état Humanoid + caméra) · BallFX (ombre + traînée) · HUD · StatsPanel (profil)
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
| Célébration (C) | soi-même, hors temps de jeu | `Actions.Celebrate` |

Les coéquipiers ne peuvent pas se renverser entre eux (tacles et chocs), pour éviter le sabotage.

## 5 bis. Statistiques et sauvegarde (étape 3)

**Attributs** (40 à 99, **700 points pour tout le monde**) — effet réel en jeu, calculé par le serveur :

| Attribut | Effet (40 → 99) |
|---|---|
| Vitesse | marche ×0,94 → ×1,06 ; sprint ×0,93 → ×1,07 |
| Accélération | montée au sprint 15 → 60 studs/s² |
| Puissance | vitesse max de tir ×0,92 → ×1,08 |
| Précision | déviation du tir 5,5° → 0,6° (plus forte à pleine puissance) |
| Contrôle | dribble plus collant, rayon ±8 %, passes déviées 3,5° → 0,3° |
| Équilibre | seuil de chute (chocs, ballons) ×0,9 → ×1,2/1,25, durée au sol ×1,15 → ×0,8 |
| Détente | saut ×0,92 → ×1,1, têtes ×0,9 → ×1,12 |
| Endurance | consommation du sprint ×1,18 → ×0,84, récupération ×0,85 → ×1,18 |
| Défense | portée du tacle ×0,88 → ×1,14, coût du tacle ×1,15 → ×0,8 |
| Réflexes | plongeon plus rapide (×0,9 → ×1,12), portée d'arrêt ×0,85 → ×1,18, récupération plus courte |

Écarts volontairement modérés : un profil spécialisé change le style de jeu, il ne rend pas un joueur intouchable.
Les niveaux n'augmentent **pas** les attributs : la progression reste cosmétique (exigence d'équilibre compétitif).

**Fiche joueur** : niveau, XP, matchs, victoires, nuls, défaites, % victoires, note moyenne, meilleure note,
hommes du match, buts, passes D., arrêts, tacles, tirs, CSC, 10 derniers matchs.

**Note de match** (3 à 10) : 6 + 1 par but + 0,7 par passe D. + 0,5 par arrêt + 0,25 par tacle + 0,05 par tir
− 0,8 par CSC + 0,6 victoire / + 0,1 nul / − 0,4 défaite.
**XP** : 50 par match + 60 victoire / 25 nul + 25 par but, 15 par passe D., 12 par arrêt, 6 par tacle,
+ 20 par point de note au-dessus de 6, + 30 homme du match (max 450 par match).
**Courbe** : niveau 10 ≈ 10 matchs, niveau 50 ≈ 300 matchs, niveau 100 ≈ 1 100 à 1 900 matchs.

**Sauvegarde** : `UpdateAsync` uniquement, verrou de session (JobId), sauvegarde toutes les 2 min, à la déconnexion
et à la fermeture du serveur, champs manquants ajoutés automatiquement, mode invité si DataStore indisponible.

## 5 ter. Modes de jeu et matchmaking (étape 4)

| Mode | Format | Terrain | Accès (jeu publié) | Particularités |
|---|---|---|---|---|
| Match rapide | jusqu'à 5v5, 4 min | grand | serveurs publics (par défaut) | équipes rééquilibrées à chaque match |
| 1 contre 1 | 1v1, 3 min | petit | file mondiale | |
| 2 contre 2 | 2v2, 3:30 | petit | file mondiale | |
| 4 contre 4 | 4v4, 4 min | moyen | file mondiale | |
| 5 contre 5 | 5v5, 5 min | grand | file mondiale | |
| Classé | 2v2, 4 min | petit | file mondiale, niveau 5 | cote Elo, adversaires de niveau proche, but en or |
| Pro League | 5v5, 6 min | grand | niveau 20 + cote 1400 | but en or puis tirs au but, XP ×1,5 |
| Tirs au but | 1v1, 5 tirs + mort subite | petit | file mondiale | XP ×0,5, pas de buts de carrière |
| Entraînement | solo | grand | serveur privé immédiat | DRIBBLE = ballon, T = réglages, aucune stat |
| Free Play | jusqu'à 16 | grand | terrains ouverts partagés | sans chrono ni stat |

**Matchmaking** : une file MemoryStore par mode (entrées qui expirent si le serveur d'origine ne les
rafraîchit plus) ; un seul serveur forme les matchs à la fois (verrou distribué) ; modes classés : écart de cote
accepté de 150, +6 par seconde d'attente (max 700), équipes en serpent ; serveur réservé dont la composition
est écrite dans MemoryStore (jamais fournie par le client) ; retour automatique au lobby après le match.
**Cote** : Elo par moyenne d'équipe, K = 32 (Classé) / 24 (Pro League), doublé pendant 10 matchs de placement,
abandon = défaite. **Forfait** : une équipe vide pendant 20 s sur un serveur de matchmaking perd le match.

**Pourquoi le Classé est en 2v2** : un classé doit trouver des adversaires du même niveau rapidement.
Avec 4 joueurs par match au lieu de 10, les files se remplissent 2,5× plus vite quand le jeu a encore peu de joueurs.
Le format se change dans `ModeDefinitions` (`teamSize`).

## 5 quater. Progression (étape 5)

**Rangs** (cote de la saison, après 10 matchs de placement) : Bronze III (0) · II (800) · I (870) ·
Argent III (940) · II (1000) · I (1060) · Or III (1120) · II (1180) · I (1240) · Platine III (1300) · II (1360) · I (1420) ·
Diamant III (1480) · II (1550) · I (1620) · Élite (1700) · Légende (1850). Départ : 1000 = Argent II.

**Saisons** : saison 1 = 1er décembre 2026, puis toutes les 8 semaines, sans intervention.
Au premier passage d'un joueur dans la nouvelle saison : archivage (pic, cote finale, bilan), cote ramenée
à mi-chemin de 1000 (1400 → 1200), placement à refaire, **titre saisonnier** (ex. « Or · Saison 1 ») et
pièces selon le pic (150 Bronze → 1600 Légende). Les joueurs non placés ne reçoivent pas de récompense.

**Niveaux** : 50 pièces par niveau, +200 tous les 10 niveaux, +1000 au niveau 100 (7 950 pièces au total),
et 20 paliers d'objets : titres, traînées de ballon (visibles par tous quand tu frappes), couleurs de nom,
célébrations (Salto N5, Plongeon N18, Étoile N35). Rattrapage automatique pour les joueurs déjà avancés.
**Aucune récompense ne modifie le gameplay.** Les pièces serviront dans la BOUTIQUE (étape 6).

**Classements** : Cote (saison), Niveau (XP totale), Buts. Mondial = OrderedDataStore, top 50 mis en cache
2 min pour tout le serveur ; Amis = 40 amis max, budget DataStore protégé, cache 5 min ; Serveur = toujours
disponible. Écritures toutes les 2 min si la valeur a changé et au départ du joueur.

## 5 quinquies. Menu, personnalisation, boutique (étape 6)

**Menu principal** : affiché à l'arrivée ; le joueur est **spectateur** (sans équipe, personnage garé hors du stade)
jusqu'à 5 CONTRE 5. Il n'est compté ni dans le match ni dans les statistiques. Sur un serveur de
matchmaking, l'entrée est automatique. En jeu : MENU (M) → REPRENDRE / QUITTER LE MATCH.

**Tenue** (AppearanceBuilder, sans asset) : vêtements de l'avatar retirés, maillot **toujours à la couleur de
l'équipe** (lisibilité), motif (8), couleur secondaire (10), short (4), chaussettes (5), chaussures (7, dont néon /
chrome / or), numéro 1-99 et nom dessinés sur le torse, 6 accessoires (3 max), teinte des cheveux (sur les
coiffures compatibles), 7 animations (emotes standards de Roblox, touche DRIBBLE à l'échauffement). R15 et R6.

**Boutique** : 46 objets payants de 100 à 800 pièces, sélection du jour -25 % identique pour tous les serveurs
(graine = jour UTC), prix recalculé par le serveur, packs Robux optionnels avec reçus idempotents.

**Limites connues** : la teinte des cheveux ne s'applique qu'aux coiffures en `SpecialMesh` (beaucoup de coiffures
récentes sont des `MeshPart` non teintables) ; les motifs sont projetés sur le torse, donc légèrement déformés
sur certains avatars très stylisés.

## 5 sexies. Stades et ambiance (étape 7)

| Stade | Style | Gradins | Extras | Heure | Modes |
|---|---|---|---|---|---|
| Grand Stade Ultimate | deux anneaux, toit blanc lumineux | 27 | cube vidéo suspendu | 14 h | 5 contre 5 |
| Le Chaudron | quatre tribunes de brique | 21 | tours à horloge, pylônes | 14 h 36 → 16 h 48 | carrière, match entier |
| Le Volcan | cuvette de roche | 24 | cratère, lave, écrans | 15 h 24 | carrière, actions décisives |
| Le Colisée | pierre claire | 23 | arcade, colonnes, étendards | 14 h 48 → 16 h 48 | championnat des clubs |
| Le Palais d'Or | trois anneaux noir et or | 27 | couronne, trophées, faisceaux | 15 h 24 | coupe des clubs |
| L'Académie | campus | 14 | terrains annexes, lac, collines | 11 h | entraînement face au but |
| Le Toit du Monde | gratte-ciel | — | ville autour, arches de néon | 15 h 24 | entraînement parcours |
| Classique | tribunes | 6 | — | coucher de soleil pendant le match | Match rapide, 4v4, 5v5, Entraînement… |
| Professionnel | tribunes | 9 | toit, projecteurs, écrans | 14 h 30 | 4v4, 5v5, Classé, Pro League |
| Urbain | quartier | — | grillages, immeubles, lampadaires | 16 h → 17 h 12 | 1v1, 2v2, Classé, Free Play |
| Du soir | tribunes | 7 | projecteurs, écrans | 17 h 12 | 1v1, 2v2, 5v5, Tirs au but |
| International | tribunes | 11 | toit, drapeaux, projecteurs, écrans | 15 h 30 | 5v5, Pro League, Tirs au but |

**Météo** (tirée au sort selon le stade) : Dégagé, Nuageux, Pluie (ballon qui glisse, ×0,85 de freinage),
Orage (éclairs, ×0,8), Neige (pelouse blanchie, ×1,25), Brouillard. Effet identique pour les deux équipes.
**Projecteurs** : une SpotLight Roblox éclaire au plus 60 studs ; les lumières réelles sont donc en grille au-dessus
de la pelouse (12) et les pylônes des coins sont visuels. Allumés le soir ou par mauvais temps.
**Lumière et couleurs** (`LightingLooks`) : soleil, ombres, ciel et horizon réglés stade par stade ; la météo les
adapte. Pour éclaircir ou assombrir un stade, changer `brightness` et `shade` sur sa ligne.
**Public** : généré par chaque client sur les rangées de sièges (rien de répliqué), 500 / 1 300 / 2 400 supporters
max selon la qualité, animé en un seul appel `BulkMoveTo` à 15 images/s ; ola aléatoire ; joie de l'équipe qui marque.
**Un stade par mode** (`StadiumArchitect`) : les stades simples restent utilisés par les formats non proposés au menu.
Nouvelle météo après chaque match public.

## 5 septies. Finition

**Simulateur** (`tests/sim/`) : exécute les vrais scripts serveur et client hors de Studio, avec une horloge accélérée et des
services Roblox imités (`lune run tests/sim/quickmatch.luau 1 345`, `career.luau`, `clubs.luau`, `club_studio.luau`, `training.luau`). Il
trouve les erreurs de logique et de noms ; il ne remplace pas un essai dans Studio (physique, rendu et sons réels).

**Tests automatisés** (`tests/run_tests.luau`, 85 tests) : exécutés avec un vrai moteur Luau sur les VRAIS
modules de `src/` (seules les classes Roblox sont simulées) : attributs, courbe d'XP, rangs, saisons et passage
de saison, récompenses de niveau, tenues, paramètres, boutique et sélection du jour, cohérence modes / stades /
météos / terrains. Vérifiés par mutation (un bug introduit volontairement fait bien échouer les tests).
```
cargo run --release --manifest-path tools/luau-test-runner/Cargo.toml -- tests/run_tests.luau
```
Hors de portée de ces tests (Studio nécessaire) : physique, ragdoll, interface, DataStore, réseau.

**Tutoriel** : 5 étapes validées en observant le jeu (pas de bouton « suivant »), textes adaptés clavier /
manette / tactile, +150 pièces une seule fois (pas si passé), uniquement pour les joueurs sans match joué.

**Optimisations** : fenêtres des immeubles plafonnées (~1 300 éléments au lieu de ~3 800), caméra du menu
protégée contre la reprise par les scripts de caméra Roblox.

**Publication** : voir `publication/PUBLICATION.md`.

## 5 octies. Fautes, gardiens et mode Arbitre

| # | Faute | Détectée quand… | Carton | Reprise |
|---|---|---|---|---|
| 1 | Tacle irrégulier | tacle dans le dos (regard de la victime aligné avec le tacle), ou contact sans jouer le ballon (ballon à plus de 7 studs) | jaune si par derrière | coup franc / penalty dans la surface |
| 2 | Charge irrégulière | choc à pleine course, l'attaquant 1,6× plus rapide, la victime à plus de 8 studs du ballon | — | coup franc / penalty |
| 3 | Main | le ballon touche un bras ou une main au-dessus du sol (le gardien dans sa surface est autorisé) | rouge si elle empêche un but | coup franc / penalty |
| 4 | Hors-jeu | un coéquipier reçoit le ballon en étant devant le ballon et l'avant-dernier défenseur (5v5, Pro League, Arbitre) | — | coup franc (jamais penalty) |
| 5 | Obstruction du gardien | tacle ou charge sur le gardien dans sa surface | jaune | coup franc |

Cumul : 3ᵉ faute du match = jaune ; 2 jaunes = rouge = **exclu jusqu'à la fin du match** (même en matchmaking).
Coup franc : adversaires repoussés à 10 studs, l'équipe qui tire joue seule le ballon jusqu'à la première frappe (6 s max).
Penalty : tireur = victime, gardien désigné dans le but ; raté → sortie de but. Le chrono est arrêté pendant les reprises.
Note du match : −0,2 par faute, −0,5 par jaune, −1,5 par rouge ; fautes et cartons sauvegardés en carrière.

**Politique par mode** : arbitrage automatique (Match rapide, 1v1 à 5v5, Classé, Pro League), pas de fautes
(Entraînement, Free Play, Tirs au but), arbitre joueur (mode Arbitre).

**Gardien** (un par équipe, bouton DEVENIR GARDIEN, sinon désigné à partir de 3 joueurs : meilleurs Réflexes) : tenue verte
(domicile) / jaune (extérieur) + gants ; dans sa surface : prise en main (si le tir fait moins de 95 studs/s, et pas sur
une passe d'un coéquipier : règle de la passe en retrait), 6 s ballon en main puis PASSE = relance, TIR = dégagement
+15 %, plongeon +20 % de vitesse, +40 % de portée, récupération −20 %, main autorisée.

**Mode Arbitre** (3 contre 3 + 1 arbitre, 5 min, hors-jeu) : l'arbitre, en noir, traverse joueurs et ballon
(groupes de collision), siffle les 5 fautes (touches 1-5, X) avec le carton de son choix, et reçoit les fautes
détectées par le serveur à VALIDER ou IGNORER. Matchmaking : case « Je veux arbitrer », sinon le joueur de plus
haut niveau. Sans arbitre, l'arbitrage automatique prend le relais. L'arbitre gagne 80 XP par match.

## 6. Sécurité (serveur autoritaire)
- Ballon **toujours** possédé par le serveur (`SetNetworkOwner(nil)`) : un client ne peut pas le déplacer.
- `KickBall` : limite de débit (token bucket), contrôle des types / NaN / infini, cooldown,
  vérification de la distance joueur ↔ ballon **avec les positions serveur**, puissance bornée 0-1.
  La trajectoire finale est **calculée par le serveur** ; le client n'envoie qu'une direction et une puissance.
- `BodyAction` : liste blanche d'actions, état du match vérifié, cooldown et coût d'endurance serveur,
  impossible de tacler pendant un ragdoll ou pendant le coup d'envoi ; la direction du tacle vient du serveur.
- `SaveBuild` : revalidation complète (10 attributs exacts, entiers 40-99, total ≤ 700), refusé pendant le jeu,
  cooldown ; le nom d'un profil type n'est accepté que si les valeurs correspondent.
- XP, niveaux, notes, résultats : calculés uniquement par le serveur ; anti-farm (2 équipes requises hors Studio).
- `QueueJoin` : mode en liste blanche, conditions d'accès revérifiées sur le profil serveur, limite de débit ;
  équipes et serveur de match décidés uniquement par le serveur matchmaker.
- `TrainingAction` : uniquement en Entraînement / Free Play, cooldown serveur.
- `EquipItem` : catégorie en liste blanche, possession vérifiée sur le profil serveur.
- `LeaderboardRequest` : tableau / portée en liste blanche, limite de débit ; les valeurs publiées viennent du profil serveur.
- Célébrations : refusées par le serveur si elles ne sont pas débloquées.
- `SaveAppearance` : chaque objet doit exister et être possédé, 3 accessoires max, numéro entier 1-99.
- `BuyItem` : prix calculé par le serveur (remise du jour incluse), solde et possession revérifiés dans la même
  opération ; achats désactivés en mode invité. Robux : `ProcessReceipt` idempotent, accordé après sauvegarde.
- `EnterGame` / `LeaveGame` : équipe attribuée par le serveur, sortie impossible sur un serveur de matchmaking.
- `SaveSettings` : types et bornes revalidés.
- `DebugEnvironment` : ignoré par le serveur hors de Studio (`RunService:IsStudio()`).
- `CompleteTutorial` : récompense accordée une seule fois par profil, jamais si le tutoriel est passé.
- `RefereeCall` : accepté uniquement de l'arbitre désigné, faute et carton en liste blanche, pendant le jeu ;
  la reprise (coup franc / penalty) et sa position sont calculées par le serveur.
- `RequestRole` / `BecomeReferee` : un gardien par équipe, un arbitre uniquement en mode Arbitre et si la place est libre.
- Fautes : toutes détectées par le serveur avec ses propres positions ; le client ne peut ni provoquer ni annuler une faute.
- `SetSprint` : booléen uniquement ; l'endurance est calculée et décomptée côté serveur.
- Buts, scores, chrono, buteur/passeur, stats : exclusivement serveur.
- Données malformées répétées → expulsion (25 infractions). Les échecs de distance (lag) ne sont jamais sanctionnés.

## 7. Procédure de test

La procédure complète (étapes 1 et 2, solo et multijoueur) est dans **`INSTALLATION.md`**.
Rappel des points de l'étape 1 :

**Test solo** (`Config.Match.MinPlayers = 1`) — bouton *Play* :
1. Sortie : `[URF] Serveur prêt` ; aucun message d'erreur rouge.
2. Stade visible, vous apparaissez sur la bande latérale, contour coloré de votre équipe.
3. HUD : drapeau et nom des deux pays, score, `5:00`, « TU JOUES POUR … → / ← ».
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
- Sons et musiques : `audio/` (10 fichiers, fabriqués par `tools/sons/fabriquer.py`), à importer puis à renseigner dans `SoundIds`.

## 9. État actuel — honnêteté
- Code vérifié ici : **syntaxe Luau validée** (StyLua), **variables non définies / non utilisées** contrôlées (selene),
  fichier `.rbxlx` validé comme XML, relecture de la logique.
  Il **n'a pas pu être exécuté dans Roblox Studio** depuis cet environnement : suivez la procédure de test ci-dessus
  et renvoyez-moi toute erreur de la fenêtre *Output* (copier le texte rouge), je corrige.
- Les valeurs de physique sont un point de départ : elles se règlent en jeu.
- Les célébrations sont **physiques** (pas d'animations) : de vraies animations demandent des assets publiés sur ton compte.
- Noms de classes, propriétés et énumérations Roblox contrôlés par `tools/check_api.luau`.
- Pas encore dans la version Roblox : carrière, Pro Clubs entre serveurs.

## 10. Feuille de route
1. ✅ **V1 jouable** (ce dossier)
2. ✅ Ragdoll activable + tacles, plongeons, collisions joueur ↔ joueur, têtes et reprises de volée, célébrations
3. ✅ Statistiques (10 attributs) + fiche joueur + **DataManager** (DataStoreService, sessions verrouillées, retries)
4. ✅ Matchmaking et modes : 1v1, 2v2, 4v4, 5v5, Penalty, Entraînement, Free Play, Ranked, Pro League
5. ✅ Progression : XP, 100 niveaux, rangs, saisons, classements mondial / amis (OrderedDataStore)
6. ✅ Menu principal, inventaire, personnalisation, boutique (cosmétique uniquement)
7. ✅ Stades (pro, urbain, nocturne, international), public animé, météo, son
