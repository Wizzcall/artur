# FOOTBALL ULTIMATE — Installation dans Roblox Studio

Ce dossier contient :

| Élément | Rôle |
|---|---|
| `FootballUltimate.rbxl` | **Le jeu complet**, généré par Rojo (outil officiel) : double-clic pour l'ouvrir dans Roblox Studio |
| `FootballUltimate.rbxlx` | Le même jeu au format texte (secours si le `.rbxl` ne s'ouvre pas) |
| `Scripts/` | Les 112 scripts rangés comme dans l'Explorer de Studio (méthode manuelle / secours) |
| `Publication/` | Kit de mise en ligne : check-list, titres, descriptions FR/EN, bande-annonce, plan YouTube |
| `Sons/` | 16 sons originaux (sifflets, foule, ballon, musique du menu…) à importer dans Roblox : voir « Sons » |
| `INSTALLATION.md` | Ce guide |

---

## MÉTHODE 1 — Ouvrir le fichier du jeu (recommandée, 2 minutes)

1. **Décompresser** le fichier `.zip` (clic droit → *Extraire tout*). Ne pas travailler depuis l'intérieur du zip.
2. **Double-cliquer** sur `FootballUltimate.rbxl` : Roblox Studio s'ouvre directement sur le jeu
   (connecte-toi si Studio le demande).
   Si le double-clic n'ouvre pas Studio : ouvrir Studio → **Fichier → Ouvrir depuis un fichier…**
   (*File → Open from File…*, `Ctrl + O`) → choisir `FootballUltimate.rbxl`
   (en dernier recours : `FootballUltimate.rbxlx`).
3. Rien à copier, rien à créer : les 112 scripts, les interfaces et les réglages sont déjà en place.
4. Dans l'**Explorer**, tu dois voir `ServerScriptService` (Main + 39 modules), `StarterGui` (15 interfaces),
   `ReplicatedStorage → Modules`, `StarterPlayer → StarterPlayerScripts`.
5. L'espace 3D est vide : **c'est normal**. Le stade est construit automatiquement quand le jeu démarre.
6. Vérifier que la fenêtre **Output** est visible : onglet **Affichage (View) → Output**.
7. Cliquer sur **▶ Play** (`F5`).
   - Dans *Output* doit apparaître : `[URF] Serveur prêt — Football Ultimate V21 — mode : Match 5 contre 5`
   - Le **menu principal** s'affiche (ton joueur en tenue dans le vestiaire 3D).
   - Cliquer **JOUER → 5 CONTRE 5** : tu apparais sur le terrain avec ta tenue.
   - **Tous les tests ci-dessous commencent par cette étape.**
   - Un avertissement jaune `[DataManager] Sauvegarde désactivée` est **normal** tant que l'étape 10 n'est pas faite.
8. Arrêter le test (bouton **Stop** ■), puis enregistrer **sur Roblox** :
   **Fichier → Publier sur Roblox sous…** (*File → Publish to Roblox As…*) → *Créer une nouvelle expérience*,
   nom : `Football Ultimate` → **Créer**.
9. **Paramètres du jeu → Places** (ou *Basic Info*) : régler **Max Players = 10** (5 contre 5 en Match 5 contre 5).
   Le nombre minimum de joueurs est désormais automatique : 1 dans Studio, celui du mode sur les vrais serveurs.
10. **Activer la sauvegarde (DataStore)** — uniquement possible une fois le jeu publié (étape 8) :
    **Accueil (Home) → Paramètres du jeu (Game Settings) → Sécurité (Security)** →
    activer **« Enable Studio Access to API Services »** → **Enregistrer**.
    Sans ça, le jeu fonctionne mais en **mode invité** : rien n'est sauvegardé (la fiche l'indique en orange).
    Sur les vrais serveurs Roblox (jeu publié), la sauvegarde marche toujours, quel que soit ce réglage.
11. Le matchmaking entre serveurs (MemoryStore + téléportation) ne fonctionne **que dans le jeu publié** :
    voir « Test du matchmaking réel » plus bas.

> Si Studio affiche un avertissement en ouvrant le fichier, choisir *Ouvrir quand même* : le fichier ne contient que des scripts et aucun modèle externe.

---

## MÉTHODE 2 — Copier-coller manuel (si la méthode 1 échoue)

1. Studio → **Nouveau → Baseplate**.
2. Dans l'**Explorer**, créer chaque objet (clic droit sur le parent → **Insérer un objet / Insert Object**),
   en respectant **exactement** le nom et le type indiqué entre parenthèses dans `Scripts/` :

```
ReplicatedStorage
 └─ Modules (Folder)
     ├─ Actors (ModuleScript)
     ├─ AppearanceBuilder (ModuleScript)
     ├─ CareerDefinitions (ModuleScript)
     ├─ ClubDefinitions (ModuleScript)
     ├─ Config (ModuleScript)
     ├─ CustomizationDefinitions (ModuleScript)
     ├─ ElementFX (ModuleScript)
     ├─ Fireworks (ModuleScript)
     ├─ FlagBuilder (ModuleScript)
     ├─ FoulDefinitions (ModuleScript)
     ├─ HairDefinitions (ModuleScript)
     ├─ KitAssets (ModuleScript)
     ├─ LockerRoom (ModuleScript)
     ├─ MatchCamera (ModuleScript)
     ├─ ModeDefinitions (ModuleScript)
     ├─ MomentDefinitions (ModuleScript)
     ├─ NationData (ModuleScript)
     ├─ Poses (ModuleScript)
     ├─ ProgressionDefinitions (ModuleScript)
     ├─ Remotes (ModuleScript)
     ├─ RobuxPrices (ModuleScript)
     ├─ SceneActor (ModuleScript)
     ├─ SceneDefinitions (ModuleScript)
     ├─ SeasonDefinitions (ModuleScript)
     ├─ SkillDefinitions (ModuleScript)
     ├─ SlowShot (ModuleScript)
     ├─ StadiumDefinitions (ModuleScript)
     ├─ LightingLooks (ModuleScript)
     ├─ StatsDefinitions (ModuleScript)
     ├─ TrainingDefinitions (ModuleScript)
     ├─ TeamIdentity (ModuleScript)
     ├─ Tunnel (ModuleScript)
     └─ UIKit (ModuleScript)

ServerScriptService
 ├─ ActionManager (ModuleScript)
 ├─ AppearanceManager (ModuleScript)
 ├─ BallManager (ModuleScript)
 ├─ BodyFactory (ModuleScript)
 ├─ BotBrain (ModuleScript)
 ├─ BotManager (ModuleScript)
 ├─ CareerManager (ModuleScript)
 ├─ ClubManager (ModuleScript)
 ├─ DataManager (ModuleScript)
 ├─ EnergyManager (ModuleScript)
 ├─ FieldBuilder (ModuleScript)
 ├─ GoalkeeperManager (ModuleScript)
 ├─ LeaderboardManager (ModuleScript)
 ├─ Main (Script)
 ├─ MatchmakingManager (ModuleScript)
 ├─ MatchManager (ModuleScript)
 ├─ MenuManager (ModuleScript)
 ├─ ModeManager (ModuleScript)
 ├─ MomentRules (ModuleScript)
 ├─ MovementManager (ModuleScript)
 ├─ NationManager (ModuleScript)
 ├─ PenaltyRules (ModuleScript)
 ├─ PlayerAttributes (ModuleScript)
 ├─ PlayerStats (ModuleScript)
 ├─ ProgressionManager (ModuleScript)
 ├─ RagdollManager (ModuleScript)
 ├─ RankingManager (ModuleScript)
 ├─ RefereeBody (ModuleScript)
 ├─ RefereeManager (ModuleScript)
 ├─ SceneManager (ModuleScript)
 ├─ SeasonManager (ModuleScript)
 ├─ SecurityManager (ModuleScript)
 ├─ ShopManager (ModuleScript)
 ├─ SkillManager (ModuleScript)
 ├─ StadiumArchitect (ModuleScript)
 ├─ StadiumDecor (ModuleScript)
 ├─ StadiumManager (ModuleScript)
 ├─ TeamManager (ModuleScript)
 └─ TrainingManager (ModuleScript)

StarterPlayer
 └─ StarterPlayerScripts
     ├─ BallFX (LocalScript)
     ├─ Controls (LocalScript)
     ├─ MatchFX (LocalScript)
     ├─ OutfitFX (LocalScript)
     ├─ RagdollClient (LocalScript)
     ├─ Scenes (LocalScript)
     ├─ SkillFX (LocalScript)
     └─ StadiumFX (LocalScript)

StarterGui
 ├─ CareerUI (ScreenGui)
 │   └─ CareerPanel (LocalScript)
 ├─ CharacterUI (ScreenGui)
 │   └─ CharacterPanel (LocalScript)
 ├─ ClubUI (ScreenGui)
 │   └─ ClubPanel (LocalScript)
 ├─ InventoryUI (ScreenGui)
 │   └─ InventoryPanel (LocalScript)
 ├─ LeaderboardUI (ScreenGui)
 │   └─ LeaderboardPanel (LocalScript)
 ├─ MainMenu (ScreenGui)
 │   └─ MainMenu (LocalScript)
 ├─ MatchHUD (ScreenGui)
 │   ├─ ControlsUI (LocalScript)
 │   └─ HUD (LocalScript)
 ├─ PlayUI (ScreenGui)
 │   └─ PlayMenu (LocalScript)
 ├─ RefereeUI (ScreenGui)
 │   └─ RefereePanel (LocalScript)
 ├─ SeasonUI (ScreenGui)
 │   └─ SeasonPanel (LocalScript)
 ├─ SettingsUI (ScreenGui)
 │   └─ SettingsPanel (LocalScript)
 ├─ ShopUI (ScreenGui)
 │   └─ ShopPanel (LocalScript)
 ├─ StatisticsUI (ScreenGui)
 │   └─ StatsPanel (LocalScript)
 ├─ TrainingUI (ScreenGui)
 │   └─ TrainingPanel (LocalScript)
 └─ TutorialUI (ScreenGui)
     └─ Tutorial (LocalScript)
```

3. Pour chaque script : double-clic → tout sélectionner (`Ctrl + A`) → coller le contenu du fichier `.lua` correspondant.
4. Sélectionner chaque ScreenGui → fenêtre *Properties* : `ResetOnSpawn` = **décoché**, `IgnoreGuiInset` = **coché**, et `DisplayOrder` :
   MatchHUD 0 · TutorialUI 3 · RefereeUI 3 · MainMenu 4 · StatisticsUI 5 · PlayUI 6 · LeaderboardUI 7 · CharacterUI 8 · InventoryUI 8 · ShopUI 8 · SettingsUI 9.
5. Sélectionner **Lighting** → `Technology` = **Future**.
6. Sélectionner **StarterPlayer** → `EnableMouseLockOption` = **décoché**.
7. Lancer **▶ Play**.

Les erreurs les plus fréquentes en méthode manuelle :
- Un **Script** créé à la place d'un **ModuleScript** (ou l'inverse) → `Attempted to call require with invalid argument`.
- Une faute dans un nom (`Modules`, `Config`…) → `X is not a valid member of …`.
- Le ModuleScript `Remotes` oublié → le jeu reste bloqué sans erreur (les clients attendent les RemoteEvents).

---

## Commandes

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

---

## Procédure de test complète

### Test solo (▶ Play)
| # | Action | Résultat attendu |
|---|---|---|
| 1 | Lancer | `[URF] Serveur prêt` dans Output, aucune ligne rouge |
| 2 | Attendre | Stade, contour coloré de l'équipe, HUD, compte à rebours 3-2-1-GO |
| 3 | Courir sur le ballon | Le ballon est poussé devant vous |
| 4 | Maintenir Espace, choisir le côté aux flèches, relâcher | Jauge, pointillés vers le but, tir |
| 5 | Espace quand le ballon retombe à hauteur de taille | « REPRISE DE VOLÉE ! » |
| 6 | Espace quand un ballon haut arrive | Saut automatique, « TÊTE ! » |
| 7 | F en courant | Glissade au sol ~1 s, puis on se relève debout ; le ballon proche est poussé |
| 8 | Gardien : F avec une direction | Plongeon latéral ; le ballon touché est dévié |
| 9 | Maintenir A (dribble) quand la jauge est pleine | Geste spécial |
| 10 | Marquer | Bannière BUT ! (+ « de la tête » / « en reprise de volée »), confettis, Buts +1 |
| 11 | Pendant la célébration : A (dribble) plusieurs fois | Glissade, salto, plongeon, étoile |
| 12 | Coup d'envoi suivant | Tout le monde est relevé et replacé |

### Test multijoueur (onglet **Test → Clients and Servers → 2 joueurs → Start**)
| # | Action | Résultat attendu |
|---|---|---|
| 1 | Les deux joueurs dans des équipes différentes | deux pays différents, tenues distinctes |
| 2 | Joueur 1 tacle (F) le joueur 2 | Joueur 2 renversé ~1,8 s, annonce « TACLE — Nom », Tacles +1 |
| 3 | Se percuter en sprintant l'un vers l'autre | Le plus lent tombe |
| 4 | Frappe pleine puissance dans le corps de l'adversaire | Il est renversé |
| 5 | Joueur 2 dans son but, joueur 1 tire, joueur 2 plonge (Q) | Ballon dévié, « ARRÊT — Nom », Arrêts +1 |
| 6 | Fenêtre *Server* → `Workspace > Football > Ball` | Le ballon n'appartient jamais à un client |

### Test des statistiques et de la sauvegarde (étape 3)
| # | Action | Résultat attendu |
|---|---|---|
| 1 | P (ou bouton PROFIL) | Fiche : niveau 1, 0 XP, profil Équilibré, stats à 0 |
| 2 | Onglet ATTRIBUTS → cliquer « Sprinteur » → ENREGISTRER (pendant l'échauffement ou un but) | « Profil « Sprinteur » enregistré » en vert |
| 3 | Pendant le jeu : ENREGISTRER | Refusé : « Modifiable hors match » |
| 4 | Retirer 5 points à un attribut puis +5 ailleurs | Points restants corrects, profil « Personnalisé » |
| 5 | Courir en sprint avec Sprinteur puis avec Gardien | Le Sprinteur est nettement plus rapide et accélère plus vite |
| 6 | Mettre `Match.Duration = 30`, jouer un match complet en marquant | Carte de fin : résultat, note /10, +XP ; la fiche se met à jour |
| 7 | Onglet HISTORIQUE | Le match apparaît avec score, buts, note |
| 8 | Avec la sauvegarde activée (étape 10) : Stop, puis Play | Niveau, XP, stats et attributs **conservés** |
| 9 | Sans la sauvegarde activée | Fiche en orange « Sauvegarde désactivée », le jeu fonctionne quand même |

Dans Studio, un match à une seule équipe compte (pour pouvoir tester seul).
**Sur les serveurs publiés, un match ne compte que s'il y a au moins un joueur dans chaque équipe** (anti-farm).

### Test des modes de jeu dans Studio (étape 4)
Dans Studio, la téléportation n'existe pas : **cliquer un mode dans le menu JOUER le lance directement**
sur le serveur de test (le terrain est reconstruit à la bonne taille, tout le monde réapparaît).
Les conditions d'accès (niveau, cote) sont ignorées dans Studio pour pouvoir tout tester.

| # | Mode (menu J) | Résultat attendu |
|---|---|---|
| 1 | — (au lancement) | HUD : « MATCH RAPIDE · ÉCHAUFFEMENT », grand terrain |
| 2 | 1 contre 1 | Bannière « 1 CONTRE 1 », petit terrain, chrono 3:00 |
| 3 | 4 contre 4 | Terrain moyen, chrono 4:00 |
| 4 | Classé, laisser finir le temps à 0-0 (`Duration` du mode à 30 dans `ModeDefinitions` pour aller vite) | « PROLONGATION · BUT EN OR » 2:00 ; marquer → fin immédiate ; message « COTE CLASSÉE : 10xx (+xx) · placement » |
| 5 | Pro League à égalité après prolongation | Séance de tirs au but en 3 tirs |
| 6 | Tirs au but | Ballon sur le point de penalty, compte à rebours, 8 s pour tirer, « BUT ! / RATÉ / ARRÊT » ; score « TIRS AU BUT · x - y » |
| 7 | Entraînement | « ENTRAÎNEMENT · DRIBBLE = ballon · T = réglages », chrono « LIBRE », A ramène le ballon, un but le relance devant la surface, aucune stat |
| 8 | Free Play | Idem, plusieurs joueurs, T limité à toutes les 4 s |
| 9 | Fiche (P) → Historique | Chaque match affiche son mode (1V1, CLASSÉ, PENALTY...) |
| 10 | Multijoueur 2 joueurs, Tirs au but | Le gardien ne peut pas avancer mais peut plonger (Q) ; seul le tireur peut frapper |

### Test de la progression (étape 5)
| # | Action | Résultat attendu |
|---|---|---|
| 1 | Lancer | Au-dessus de la tête : titre « Débutant » (doré), ton nom, « Niv. 1 · Non classé » |
| 2 | P → onglet RÉCOMPENSES | Route des niveaux (N2, N3, N5...), « MES COSMÉTIQUES · 0 pièces » |
| 3 | Jouer un match complet en Match 5 contre 5 (voir l'astuce sous le tableau pour aller vite) | Carte de fin : « NIVEAU 2 ATTEINT ! Couleurs de nom : Bleu ciel · +50 pièces » |
| 4 | RÉCOMPENSES → cliquer « Bleu ciel » | ✓ sur l'objet, ton nom devient bleu au-dessus de ta tête |
| 5 | Atteindre le niveau 5, équiper la traînée « Azur », frapper fort | La traînée du ballon devient bleue (pour tous les joueurs) |
| 6 | Niveau 5 : A pendant l'échauffement plusieurs fois | Glissade puis Salto (débloqué) ; avant le niveau 5, seulement Glissade |
| 7 | P → SAISON | « SAISON 1 · Fin dans 56 jour(s) », « PLACEMENT 0 / 10 » |
| 8 | Jouer 10 matchs Classé (mode Classé dans Studio) | Rang affiché (ex. « ARGENT II · 1012 ») + barre vers le rang suivant ; rang au-dessus de la tête |
| 9 | L → SERVEUR | Les joueurs présents, classés ; ta ligne surlignée |
| 10 | L → MONDIAL (sans accès API dans Studio) | Message « Classement mondial indisponible (accès API désactivé) » — normal |

Astuce pour tester vite les niveaux : dans `ReplicatedStorage → Modules → Config`, mettre temporairement
`Progression.XP.MatchPlayed = 2000` (puis remettre 50 !).

### Test du menu, de la personnalisation et de la boutique (étape 6)
| # | Action | Résultat attendu |
|---|---|---|
| 1 | Lancer | Menu principal : 7 boutons, carte joueur (avatar, niveau, rang, pièces), état du serveur en bas |
| 2 | JOUER → 5 CONTRE 5 | Tu apparais en tenue : maillot couleur d'équipe, short, chaussettes blanches, chaussures noires, numéro 10 devant et nom + 10 au dos |
| 3 | M → QUITTER LE MATCH | Retour au menu, tu n'es plus compté dans le match (« 0 joueur(s) sur le terrain ») |
| 4 | MON JOUEUR | Aperçu 3D qui tourne ; onglet NUMÉRO +1 → l'aperçu change ; ENREGISTRER → « Tenue enregistrée » ; en jeu, le dos affiche le nouveau numéro |
| 5 | MON JOUEUR → MAILLOT → « Rayures » | 🔒 400 pièces → message « disponible dans la BOUTIQUE » |
| 6 | Se donner des pièces pour tester : `Progression.XP.MatchPlayed = 2000`, jouer un match | Pièces gagnées (carte joueur) |
| 7 | BOUTIQUE → À LA UNE | 4 objets à -25 %, compte à rebours du renouvellement |
| 8 | BOUTIQUE → acheter « Rayures » | « Acheté : Rayures (-400 pièces) », solde mis à jour, l'objet passe en POSSÉDÉ |
| 9 | MON JOUEUR → MAILLOT → Rayures + COULEUR Blanc → ENREGISTRER | Maillot rayé en jeu, visible par tous |
| 10 | ACCESSOIRES : en choisir 4 | Refusé au 4ᵉ (« 3 accessoires maximum ») |
| 11 | MON JOUEUR → INVENTAIRE | Toutes les catégories avec compteur (ex. Titres 1/12) ; cliquer un titre l'équipe |
| 12 | RÉGLAGES → Champ de vision 90 → ENREGISTRER, Stop puis Play (sauvegarde activée) | Le réglage est conservé |
| 13 | RÉGLAGES → Sprint : BASCULE | Maj active / désactive le sprint au lieu de le maintenir |
| 14 | À l'échauffement, touche A (dribble), loin du ballon | Ton avatar fait « Salut » (animation par défaut) |
| 15 | Manette (ou émulateur Studio) | Menu navigable au pad, JOUER sélectionné automatiquement |

### Test des stades, de l'ambiance et de la météo (étape 7)
Dans Studio, le menu **JOUER** affiche deux boutons verts de test : **Test : stade suivant** et **Test : météo suivante**
(ils n'existent pas dans le jeu publié et le serveur les refuse hors Studio).

| # | Action | Résultat attendu |
|---|---|---|
| 1 | Lancer | Bannière / menu : nom du stade + météo (ex. « Grand Stade Ultimate (Pluie) ») |
| 2 | Test : stade suivant, jusqu'à « Stade classique » | Tribunes, coucher de soleil progressif pendant le match (ClockTime 14:48 → 16:48) |
| 3 | « Stade professionnel » | Grandes tribunes (9 gradins), toit, projecteurs, 2 écrans géants avec score et chrono en direct |
| 4 | « Terrain urbain » | Grillages, immeubles avec fenêtres allumées, mur « STREET FOOT », lampadaires allumés |
| 5 | « Stade du soir » | Ciel bleu du soir, projecteurs allumés, terrain bien éclairé |
| 6 | « Stade international » | 11 gradins, toit, drapeaux aux couleurs des équipes, écrans géants |
| 7 | Regarder les tribunes | Public aux couleurs des équipes qui bouge ; il s'agite quand le ballon approche d'un but |
| 8 | Marquer (stade avec projecteurs) | Supporters de l'équipe qui marque qui sautent, lumières qui clignotent à ses couleurs, « BUT ! » sur les écrans |
| 9 | Test : météo suivante → Pluie / Orage / Neige / Brouillard | Pluie qui tombe ; éclairs pendant l'orage ; neige + pelouse blanchie ; brouillard épais |
| 10 | Pluie : frapper, laisser rouler | Le ballon glisse plus loin ; sous la neige il s'arrête plus vite |
| 11 | RÉGLAGES → Qualité des effets BAS | Moins de public et de pluie (plus fluide sur mobile) |
| 12 | En Match 5 contre 5, laisser finir un match | Même stade (Grand Stade Ultimate), nouvelle météo pour le match suivant |

### Sons et musiques (10 fichiers, dossier `Sons/`)
Roblox n'accepte que des sons importés sur **ton** compte : c'est la seule étape que je ne peux pas faire à ta place.
1. Studio → **Affichage → Gestionnaire d'éléments** → **Importer** → choisir les 10 fichiers `.ogg` du dossier `Sons`.
2. Clic droit sur chaque son → **Copier l'identifiant**.
3. Le coller dans `ReplicatedStorage → Modules → SoundIds`, sur la ligne qui porte le même nom.

Le détail pas à pas est dans `Sons/LISEZMOI.md`. Une ligne vide reste muette, sans erreur.

### Test de la version 20 (scènes de la bande-annonce)
| # | Action | Résultat attendu |
|---|---|---|
| 1 | JOUER → 5 CONTRE 5 | Tunnel, stade, duel des capitaines (foudre puis feu), face à face, coup d'envoi (10,5 s) ; la caméra bouge seule |
| 2 | Pendant l'entrée : Entrée, ou le bouton PASSER | Coup d'envoi tout de suite quand tous les joueurs du match ont passé |
| 3 | Marquer | La caméra va sur le buteur 2,6 s, puis revient derrière ton joueur |
| 4 | Finir sur une égalité (`duration = 20` pour `QuickMatch` dans `ModeDefinitions` pour aller vite) | Tirs au but : 3 par équipe, puis mort subite |
| 5 | Le tir qui peut décider | « DERNIER TIR » : tireur, gardien, regard, ballon ; musique coupée, battements de cœur ; tir au ralenti |
| 6 | Match gagné | Les vainqueurs au centre, confettis et feux d'artifice, puis le bilan |
| 7 | Super retourné / Ultra vitesse (dribble maintenu, jauge pleine) | Flammes / éclairs autour du joueur |

### Test de la version 19 (menus, écran de match, stades)

| # | Action | Résultat attendu |
|---|---|---|
| 1 | Lancer | Menu : JOUER en doré, trois grands boutons, quatre petits ; niveau et pièces en haut à droite |
| 2 | Ouvrir puis fermer chaque fenêtre | Le menu s'efface derrière la fenêtre et revient à la fermeture |
| 3 | MON JOUEUR → INVENTAIRE ; PROFIL → CLASSEMENT | On passe d'une fenêtre à l'autre |
| 4 | JOUER → choisir la météo → 5 CONTRE 5 | Tu entres directement sur le terrain |
| 5 | Pendant le match | Score, chrono doré, trait doré sous ton équipe ; rien d'autre au milieu de l'écran |
| 6 | Coup franc, sortie de but | La phase s'affiche sous le score ; « DEVENIR GARDIEN » apparaît en bas |
| 7 | Bord du terrain | Panneaux à la couleur du stade avec « FOOTBALL ULTIMATE » ; pelouse à bandes fines |

### Test de la version 18 (lumière et couleurs)

| # | Action | Résultat attendu |
|---|---|---|
| 1 | Match 5 contre 5, météo « Dégagé » | Grand ciel bleu, pelouse verte bien claire, tribunes bleues lisibles |
| 2 | Carrière, match entier | Lumière chaude d'après-midi sur la brique |
| 3 | Carrière, actions décisives | Ciel violet et orange, roche brune visible, coulées de lave |
| 4 | Club : championnat puis coupe | Pierre claire et soleil doré ; puis ciel violet et or |
| 5 | Entraînement : face au but, puis parcours | Matin limpide ; puis ciel rose et tours colorées |
| 6 | Même stade sous l'orage puis la neige | Ciel plus gris, joueurs et ballon toujours bien visibles |

Trop clair ou trop sombre ? `ReplicatedStorage → Modules → LightingLooks` : `brightness` (soleil) et `shade` (ombres).

### Test de la version 17 (stats)
| # | Action | Résultat attendu |
|---|---|---|
| 1 | Menu principal | Ta carte de joueur flotte à côté de ton personnage |
| 2 | **PROFIL** → **ATTRIBUTS** → **Sprinteur** → **ENREGISTRER** | La note et les six chiffres changent aussitôt |
| 3 | Entrer sur le terrain et sprinter | Course nettement plus vive, traits blancs derrière toi |
| 4 | Recommencer avec **Buteur** et tirer fort | Frappe plus forte et plus précise, onde dorée |
| 5 | Finir un match | Bilan : homme du match, tableau des deux équipes, ta note et ton XP |

### Test de la version 16 (météo)
| # | Action | Résultat attendu |
|---|---|---|
| 1 | Menu → **JOUER** → case **Orage** → **5 CONTRE 5** | Pluie battante, éclairs, tonnerre, pelouse brillante |
| 2 | Pareil avec **Neige** | Flocons, pelouse blanche, lignes bleues, ballon orange qui roule moins loin |
| 3 | Changer de météo pendant un match | Rien ne change tout de suite : elle arrive au match suivant |
| 4 | Changer de météo pendant l'entraînement | Elle change aussitôt |
| 5 | **Hasard** | Une météo tirée au sort à chaque match |

À plusieurs, la météo la plus demandée par les joueurs sur le terrain est choisie.

### Test de la version 13 (chauves, pièces, entraînements, stades)
| # | Action | Résultat attendu |
|---|---|---|
| 1 | ▶ Play | Ton joueur, les joueurs ordinateur et les arbitres sont chauves, en tenue de base ; la monnaie s'appelle « pièces » |
| 2 | MON JOUEUR → COIFFURE | « Chauve » choisi ; « Crâne rasé » et « Celle de mon avatar » gratuits ; les autres à la boutique |
| 3 | JOUER → FACE AU BUT | L'Académie, un gardien dans le but d'en face, personne d'autre |
| 4 | Touche T, puis + et − | De 0 à 4 défenseurs apparaissent et repartent ; Facile / Normal / Difficile change leur niveau |
| 5 | Se faire prendre le ballon | Le défenseur ou le gardien te le renvoie ; A le ramène aussi devant toi |
| 6 | JOUER → PARCOURS, touche T | Le Toit du Monde, slalom déjà posé ; 9 obstacles à poser devant toi, 4 parcours tout prêts, 40 obstacles maximum |
| 7 | Ballon dans une porte, un anneau ou sur une cible | L'objet devient doré et le compteur monte |
| 8 | Panneau ouvert | La souris est libre et on peut continuer à courir pour choisir où poser |
| 9 | Lancer un match de carrière, une action décisive, un match de club | Le Chaudron, Le Volcan, Le Colisée : un stade différent à chaque fois (Le Palais d'Or pour la coupe) |
| 10 | RÉGLAGES → Qualité des effets | Si le jeu ralentit dans les grands stades : BAS réduit le public |

### Test de la version 12 (joueurs ordinateur, carrière, clubs, missions, vestiaire)
| # | Action | Résultat attendu |
|---|---|---|
| 1 | ▶ Play, sans rien toucher | Vestiaire 3D : ton joueur respire, casiers aux couleurs de ta tenue ; la vue suit un peu la souris |
| 2 | JOUER → 5 CONTRE 5 | Des joueurs ordinateur complètent les deux équipes ; le match commence même seul |
| 3 | Test 2 joueurs | Chaque vrai joueur prend la place d'un joueur ordinateur |
| 4 | CARRIÈRE PRO → nation, club, SIGNER | La semaine s'affiche : 2 activités, puis le match |
| 5 | ACTIONS DÉCISIVES | Une série de situations, une note à chaque fois, retour au menu avec le résultat |
| 6 | MATCH ENTIER | Match à 5 contre 5 |
| 7 | CLUB DE PROS → nom, sigle, maillot, CRÉER | Club créé (gratuit dans Studio) ; CHAMPIONNAT → JOUER lance un match contre l'ordinateur |
| 8 | Fin du match de club | Points et dernier match à jour dans la fiche du club |
| 9 | MISSIONS & PASS après un match | Progression des 3 missions, RÉCUPÉRER donne 50 pièces, le pass avance |
| 10 | Après un but, touche A plusieurs fois | « Poings levés » est offert ; les autres célébrations se gagnent (niveaux, pass) |

Entre vrais serveurs (invitations, clubs l'un contre l'autre), il faut le jeu publié et au moins 2 comptes : voir
« Test du matchmaking réel ». Les invitations se font avec le **nom d'utilisateur** exact du joueur.

### Test de la version 11 (ballon, caméra, arbitre, énergie)
| # | Action | Résultat attendu |
|---|---|---|
| 1 | Marcher sur le ballon, courir, tourner | Le ballon reste collé au pied, anneau jaune sous le joueur |
| 2 | Flèche gauche ou droite en courant, sans toucher la souris | Le joueur et la caméra tournent ensemble |
| 3 | Flèche arrière maintenue | Demi-tour, la caméra repasse derrière |
| 4 | Maintenir Espace près du but | La caméra se tourne vers le but |
| 5 | Bouger la souris | Elle reste libre, la caméra ne bouge pas |
| 6 | Match 5 contre 5 | Un arbitre suit le jeu, deux assistants avec drapeau sur les touches |
| 7 | Test 2 joueurs : tacle debout (F) dans le dos du porteur | Faute, l'arbitre vient, lève le bras |
| 8 | Test 2 joueurs : tacle glissé par derrière | L'arbitre montre le carton jaune, carton à l'écran |
| 9 | En match, sprinter jusqu'à moins de 70 d'endurance, touche G | Aura verte, endurance pleine, 3 → 2 en réserve ; 20 s d'attente, 3 par match |

### Test des fautes, des gardiens et du mode Arbitre
Pour les fautes il faut au moins 2 joueurs : **Test → Clients and Servers → 2 joueurs** (3 pour le mode Arbitre).

| # | Action | Résultat attendu |
|---|---|---|
| 1 | Tacler (F) un adversaire **dans le dos**, loin du ballon | « FAUTE ! Tacle irrégulier — Nom · 🟨 CARTON JAUNE · Coup franc … », chrono arrêté |
| 2 | Après la faute | « COUP FRANC » : ballon à l'endroit de la faute, adversaires à 10 studs, seule l'équipe qui tire peut frapper |
| 3 | Faute d'un défenseur dans sa surface | « PENALTY ! » : tireur = victime, gardien dans le but ; raté → « SORTIE DE BUT » |
| 4 | 2 cartons jaunes au même joueur | 🟥 « EXCLU » : il revient au menu et ne peut rentrer qu'au match suivant |
| 5 | Espace quand le ballon retombe à hauteur de taille | « REPRISE DE VOLÉE ! » |
| 6 | Percuter en sprint un adversaire à l'arrêt, loin du ballon | « FAUTE ! Charge irrégulière » |
| 7 | Bouton DEVENIR GARDIEN | Tenue verte / jaune + gants, « GARDIEN » sous ton nom et au-dessus de la tête |
| 8 | Gardien : tir adverse moyen dans la surface | Le gardien attrape le ballon, « BALLON EN MAIN (6 s) », E = relance, Espace = dégagement |
| 9 | Gardien : passe d'un coéquipier | Pas de prise en main (règle de la passe en retrait) |
| 10 | Tacler le gardien dans sa surface | « Obstruction du gardien » + carton jaune |
| 11 | JOUER → mode Arbitre (Studio), puis « 🟨 DEVENIR ARBITRE » | Tenue noire « ARBITRE », console en bas à gauche ; tu traverses joueurs et ballon |
| 12 | Arbitre : touche 3 (MAIN), carton jaune, X | La faute est sifflée « (arbitre) » avec le carton choisi |
| 13 | Arbitre : un joueur tacle par derrière | Une proposition apparaît à droite de la console : VALIDER / IGNORER ; rien n'est sifflé sans l'arbitre |
| 14 | L'arbitre retourne au menu (M → QUITTER LE MATCH) | « L'ARBITRE EST PARTI · ARBITRAGE AUTOMATIQUE » |
| 15 | 5v5 ou Pro League avec 3+ joueurs par équipe : passe vers un coéquipier derrière la défense | « HORS-JEU ! » |

### Test du tutoriel (finition)
| # | Action | Résultat attendu |
|---|---|---|
| 1 | Nouveau profil (ou `Data.StoreName` changé en test), JOUER → 5 CONTRE 5 | Carte « TUTORIEL 1/6 · SE DÉPLACER » sous le score |
| 2 | Bouger 2 s, sprinter ~1 s, frapper le ballon, tacler (F), ouvrir le menu (M) | Chaque étape se valide toute seule, barre de progression |
| 3 | Fin du tutoriel | « TUTORIEL TERMINÉ ! +150 pièces », pièces visibles sur la carte joueur |
| 4 | Relancer | Le tutoriel ne revient plus ; PASSER le termine sans récompense |
| 5 | Sur mobile / manette (émulateur Studio) | Les textes parlent des boutons TIR / DRIBBLE / TACLE ou des touches R2 / Y / B |

### Activer les achats en Robux (énergie, pièces, lots)
Seul le propriétaire du jeu peut créer des produits payants.
1. Jeu enregistré sur Roblox → create.roblox.com → ton expérience → **Monétisation → Produits pour développeurs**.
2. Créer les produits que tu veux vendre, **exactement au prix indiqué**, puis coller chaque identifiant (`productId`)
   dans `Config.Shop`. Un produit laissé à `productId = 0` n'apparaît pas en jeu : tu peux commencer par quelques-uns.
   Le jeu affiche le prix lu sur Roblox (`RobuxPrices`), même s'il varie selon le pays ; `robux` est le prix de secours.

| `EnergyPacks` | Prix | `CreditPacks` | Prix | `Bundles` (lots) | Prix |
|---|---|---|---|---|---|
| 1 énergie | 15 R$ | 500 pièces | 49 R$ | Tous les dribbles (6) | 349 R$ |
| 5 énergies | 65 R$ | 1 200 pièces | 109 R$ | Toutes les coiffures (10) | 599 R$ |
| 10 énergies | 130 R$ | 3 000 pièces | 249 R$ | Tous les looks (8) | 899 R$ |
| 25 énergies | 275 R$ | 6 000 pièces | 449 R$ | 4 tenues | 449 R$ |
| 50 énergies | 525 R$ | 15 000 pièces | 1 000 R$ | 4 tenues rares | 699 R$ |
| 100 énergies | 1 000 R$ | | | Les 8 tenues | 1 000 R$ |

Nouveaux produits de la version 12 (prix validés) :

| `Config.Shop` | Prix | Ce qu'il donne |
|---|---|---|
| `SeasonPass` | 499 R$ | La ligne payante du pass pour la saison en cours (8 semaines) : apparence et pièces |
| `ClubLicence` | 299 R$ | Une licence pour fonder un club de pros ; gardée si le nom choisi est refusé |

3. Les objets à l'unité (tenues, looks, coiffures, dribbles) ont leurs prix dans `Config.Shop.ItemProducts`.
4. La BOUTIQUE affiche alors en doré **ACHETER DES PIÈCES**, **ACHETER DE L'ÉNERGIE**, **PASS ET CLUB** et **LOTS**, et le bouton « ÉNERGIE + » propose le plus
   petit pack en match quand la réserve est vide.
5. Chaque achat n'est livré qu'une fois, et seulement après la sauvegarde du profil.

**À savoir** : l'énergie est le seul achat qui aide en match. Elle est donc limitée (3 par match, 20 s d'attente),
interdite en classé, et 3 sont offertes à chaque nouveau joueur. Réglages : `Config.Energy`.

### Test du matchmaking réel (jeu publié, 2 comptes)
1. Publier, activer *Enable Studio Access to API Services* (nécessaire aussi pour MemoryStore).
2. Ouvrir le jeu depuis le site Roblox sur **2 comptes** (ou 2 appareils).
3. Les deux : J → **1 contre 1** → barre « RECHERCHE · 1 contre 1 · 0:0x ».
4. En moins de ~10 s : « Match trouvé ! » → téléportation vers le même serveur de match, une équipe chacun.
5. Fin du match → « Retour au lobby dans 12 s » → retour sur un serveur public.
6. **Entraînement** : téléportation immédiate vers un terrain privé. **LOBBY** (sous JOUER) ramène au Match 5 contre 5.
7. **Free Play** : le 2ᵉ compte qui choisit Free Play rejoint le même terrain que le 1ᵉʳ.

**En cas de problème : copier les lignes rouges de la fenêtre Output et me les envoyer.**

---

## Réglages rapides (`ReplicatedStorage → Modules → Config`)

| Je veux… | Modifier |
|---|---|
| Un match plus court pour tester | `Match.Duration = 60` |
| Des tacles moins violents | `Actions.Tackle.VictimKnock` ↓, `VictimDuration` ↓ |
| Rester moins longtemps au sol | `Actions.*.Duration` ↓ |
| Moins de chutes en se percutant | `Actions.Bump.MinClosingSpeed` ↑ |
| Désactiver le ballon qui renverse | `Actions.BallKnock.MinSpeed = 999` |
| Des têtes plus puissantes | `Kick.Header.SpeedFactor` ↑ |
| Des joueurs ordinateur plus forts ou plus faibles | `setSkill` dans `MatchManager` (0 à 1) ; en club : `LEVELS` dans `ClubDefinitions` |
| D'autres missions ou récompenses de pass | `SeasonDefinitions` |
| Des sons | module `SoundIds` : voir « Sons et musiques » plus haut |
| Une caméra plus loin, plus haute, plus rapide | `Camera.Distance`, `Camera.Height`, `Camera.MouseSpeed` |
| Un ballon plus ou moins facile à prendre | `Dribble.Radius`, `Dribble.CaptureSpeed` |
| Des corps plus fins ou plus larges | `Body.BodyWidthScale`, `Body.BodyDepthScale` |
| Plus ou moins d'XP | `Progression.XP` |
| Changer le calcul de la note | `Progression.Rating` |
| Repartir de zéro pour tous les joueurs | changer `Data.StoreName` (ex. `URF_PlayerData_v2`) — irréversible |
| Modifier les profils types / le budget | `StatsDefinitions` (garder la même somme pour chaque profil) |
