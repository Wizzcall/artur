# FOOTBALL ULTIMATE — Kit de publication

Tout ce qu'il faut pour mettre le jeu en ligne et le lancer sur YouTube.
Rien ici ne promet de vues ou de joueurs : ce sont des choix éprouvés pour maximiser clics et rétention.

---

## 1. Check-list technique AVANT de publier

| ✔ | Élément | Où | Valeur attendue |
|---|---|---|---|
| ☐ | XP de test remise à la normale | `ReplicatedStorage → Modules → Config` | `Progression.XP.MatchPlayed = 50` |
| ☐ | Tous les tests de `INSTALLATION.md` passés | Studio | aucune ligne rouge dans *Output* |
| ☐ | Nombre de joueurs par serveur | Paramètres du jeu → Places | **Max Players = 10** |
| ☐ | Accès API (sauvegarde + matchmaking) | Paramètres du jeu → Sécurité | *Enable Studio Access to API Services* activé |
| ☐ | Éclairage | `Lighting → Technology` | **Future** (déjà réglé dans le fichier) |
| ☐ | Sons libres de droits | `Config.Sounds` | 15 sons originaux du dossier `Sons/`, à importer (INSTALLATION.md) |
| ☐ | Énergie, pièces et lots en Robux (optionnel) | Monétisation → Developer Products | identifiants collés dans `Config.Shop` (tableau des prix dans INSTALLATION.md) |
| ☐ | Appareils | Studio → Test → Device | téléphone, tablette, console : boutons lisibles, rien ne déborde |
| ☐ | Performances mobile | appareil réel, Qualité des effets BAS puis MOYEN | ≥ 30 images/s sur un téléphone milieu de gamme |
| ☐ | Questionnaire de maturité | Paramètres du jeu → Questionnaire | répondre honnêtement (contacts physiques type « ragdoll », pas de sang) |
| ☐ | Matchmaking | 2 comptes, jeu publié | 1 contre 1 → même serveur en ~10 s, retour au lobby en fin de match |

Conseil : publier d'abord **en privé** (ou pour ton groupe), jouer 1 semaine avec 5-10 testeurs, corriger,
puis passer en **Public**.

---

## 2. Fiche du jeu sur Roblox

### Titre (choisir un seul, max ~50 caractères visibles)
1. **Football Ultimate ⚽** — nom de travail retenu
2. Football Ultimate : 5 contre 5
3. ⚽ Football Ultimate — Dribbles, tacles et buts

> À savoir : « Ultimate Football » était l'ancien nom de NFL Universe Football (football américain, très connu sur
> Roblox), et « TPS: Ultimate Soccer » existe aussi. Recherche web simple, pas une vérification juridique.
> Les mises à jour peuvent ajouter un tag court entre crochets ([SAISON 2], [NEIGE]) pour relancer l'intérêt.

### Description (FR)
```
⚽ FOOTBALL ULTIMATE — le foot où chaque tacle envoie valser !

🔥 Physique ragdoll : tacles glissés, plongeons, têtes, reprises de volée, chocs à pleine course
🏆 Matchs 5 contre 5, 10 joueurs maximum, entre 32 pays
🕺 4 dribbles gratuits, d'autres à débloquer, tacles debout ou glissés, frappes à effet
⚡ Un geste spécial selon ton style : super retourné, ultra vitesse, super défenseur
💇 Coiffures, barbes et looks complets
🟨 Vrai arbitrage : tacles, charges, mains, hors-jeu, cartons, coups francs, penalties — ou deviens l'ARBITRE !
🧤 Joue gardien : arrête, attrape et relance le ballon
📈 100 niveaux, 17 rangs (Bronze → Légende), saisons de 8 semaines avec récompenses
🎽 Personnalise ta tenue : motifs, couleurs, chaussures néon/chrome/or, numéro, accessoires, animations
🏟️ 7 grands stades + météo : pluie, orage, neige, brouillard… et un public qui réagit à chaque occasion
⚖️ Équitable : tout le monde a le même budget d'attributs, la boutique est 100 % cosmétique

🎮 PC · Mobile · Console
Commandes PC : flèches ou ZQSD = se diriger · Espace (maintenir) = tir · E = passe · A = dribble · F = tacle · Maj = sprint · M = menu

👍 Like le jeu et rejoins le groupe pour les nouveaux stades et les saisons !
```

### Description (EN)
```
⚽ FOOTBALL ULTIMATE — football where every tackle sends players flying!

🔥 Ragdoll physics: slide tackles, dives, headers, volleys, full-speed collisions
🏆 5v5 matches, 10 players max, 32 countries
🕺 4 free skill moves, more to unlock, standing or sliding tackles, curve shots
⚡ A special move based on your style: super bicycle kick, ultra speed, super defender
💇 Hairstyles, beards and full looks
🟨 Real refereeing: fouls, cards, free kicks, penalties, offside — or be the REFEREE yourself!
🧤 Play goalkeeper: save, catch and throw the ball
📈 100 levels, 17 ranks (Bronze → Legend), 8-week seasons with rewards
🎽 Customize your kit: patterns, colors, neon/chrome/gold boots, number, accessories, emotes
🏟️ 5 stadiums + weather: rain, storm, snow, fog… and a crowd that reacts to every chance
⚖️ Fair play: same attribute budget for everyone, cosmetic-only shop

🎮 PC · Mobile · Console
```

- **Genre** : Sports · **Sous-genre** : Football / Soccer
- **Appareils** : Ordinateur, Téléphone, Tablette, Console

---

## 3. Visuels

### Fournis dans ce dossier (identité du jeu, utilisables immédiatement)
- Icône (512 × 512) et vignette (16:9) : **à faire en dernier**, à partir de vraies captures du jeu terminé.
- Régénérables : `python3 tools/make_publication_assets.py publication`

### À capturer dans le jeu (ce qui fait vraiment cliquer)
Roblox accepte plusieurs vignettes : mets la plus forte en premier, puis teste-les une semaine chacune
(Analytics → taux de clic par vignette).

| # | Plan | Réglages | Texte sur l'image (court !) |
|---|---|---|---|
| 1 | Tacle glissé : l'adversaire en ragdoll dans les airs, ballon au premier plan | Stade nocturne, projecteurs, caméra basse | **« TACLE ! »** |
| 2 | Plongeon du gardien, ballon juste au bout des gants | Stade international, pluie | **« ARRÊT ? »** |
| 3 | Célébration salto devant la tribune en délire | Stade pro, confettis du but | **« BUT ! »** |
| 4 | Vestiaire : 3 tenues différentes côte à côte (or, néon, rayures) | Menu PERSONNAGE, fond sombre | **« TA TENUE »** |
| 5 | Vue large du stade urbain la nuit, ville éclairée | Terrain urbain, fin de match | **« STREET FOOT »** |

Règles : 1 sujet, 1 émotion, 1 à 2 mots maximum, lisible en tout petit (la vignette est minuscule sur
mobile), visage/corps en action plutôt qu'une vue d'ensemble, tenues des deux pays bien reconnaissables.

Comment capturer proprement : Studio → bouton **Play** → mettre le jeu en pause sur l'action, ou utiliser
la caméra libre (Maj + P en mode Play dans Studio), Qualité graphique au maximum, interface masquée
(Paramètres Roblox → masquer l'interface), puis capture d'écran 1920 × 1080.

---

## 4. Bande-annonce (vidéo de la page Roblox et de YouTube) — 30 secondes

| Temps | Image | Son |
|---|---|---|
| 0:00-0:02 | **Hook** : tacle au ralenti, la victime part en ragdoll vers la caméra | silence → impact |
| 0:02-0:05 | Titre « FOOTBALL ULTIMATE » sur le stade nocturne | drop musical |
| 0:05-0:12 | Montage rapide (1 plan / seconde) : tête, volée, plongeon, choc à pleine course, but | coupes sur le rythme |
| 0:12-0:16 | Public qui saute, lumières aux couleurs de l'équipe, « BUT ! » sur l'écran géant | clameur |
| 0:16-0:21 | Personnalisation : 3 tenues qui défilent, chaussures or | whoosh entre chaque |
| 0:21-0:25 | Les 7 grands stades + la météo (pluie, neige, orage) en fondu | ambiance |
| 0:25-0:28 | Écran Classé : rang Diamant, cote qui monte | montée musicale |
| 0:28-0:30 | Logo + « JOUE MAINTENANT » | coup de sifflet final |

Musique : uniquement des titres **libres de droits avec licence YouTube** (bibliothèque audio YouTube,
ou banque sous licence). Jamais de musique commerciale : la vidéo serait bloquée ou démonétisée.

---

## 5. Lancement YouTube

### Vidéo principale (devlog, 8-12 min) — structure
1. **0:00 Hook (≤ 10 s)** : le meilleur tacle ragdoll + « J'ai créé mon propre jeu de foot sur Roblox… »
2. **Promesse** : « et à la fin de la vidéo, je joue contre vous en Classé »
3. **Avant / après** : le terrain vide de l'étape 1 → le stade nocturne avec le public
4. **3 moments forts** du développement, un toutes les 2 minutes (ragdoll, matchmaking, météo)
5. **Match de la communauté** (le cœur de la rétention)
6. **Conclusion** : lien du jeu + « la saison 1 se termine le 26 janvier »

### Titres (curiosité, sans mensonge)
1. J'ai créé le jeu de FOOT le plus CHAOTIQUE de Roblox
2. J'ai codé un jeu de foot Roblox… et le ragdoll a tout cassé
3. Mon jeu de foot Roblox : 32 pays, 7 grands stades, 1 tacle légendaire
4. J'ai passé des semaines à créer ce jeu de foot Roblox (vous pouvez y jouer)
5. Le foot ragdoll, mais en CLASSÉ (mon propre jeu Roblox)

### Description YouTube (modèle)
```
⚽ Joue à FOOTBALL ULTIMATE : [lien du jeu Roblox]

Dans cette vidéo, je te montre comment j'ai créé mon propre jeu de foot ragdoll sur Roblox :
physique ragdoll, matchmaking classé, 7 grands stades, météo et personnalisation.

⏱️ Chapitres
0:00 Le tacle qui a tout lancé
0:45 Le terrain de départ
2:10 Le ragdoll (et ses bugs)
4:30 Le mode Classé et le matchmaking
6:20 Les stades et la météo
8:00 Match contre les abonnés
10:30 Où jouer

#Roblox #Football #RagdollFootball #RobloxFootball #GameDev
```

### Commentaire épinglé
```
⚽ Le jeu : [lien] — dis-moi ton rang après tes 10 matchs de placement 👇
Le meilleur tacle filmé par un abonné passera dans la prochaine vidéo !
```

### 12 idées de Shorts (9:16, < 30 s, hook dans la 1ʳᵉ seconde)
1. Le tacle le plus violent de la semaine (ralenti + impact)
2. « Ce gardien a plongé… dans le mauvais sens »
3. 1 seconde de chaque stade (7 grands stades en 5 s)
4. Je joue en Classé avec les chaussures en OR
5. Un but de la tête en mort subite aux tirs au but
6. Bronze vs Diamant : la différence
7. Le public qui fait la ola pendant mon but
8. Mon tir sous la NEIGE (le ballon s'arrête net)
9. « Le bug ragdoll le plus drôle de mon jeu »
10. Vestiaire : je te laisse choisir ma tenue (sondage en commentaire)
11. « Je suis l'ARBITRE : carton rouge ou pas ? » (vote en commentaire)
12. Le gardien qui attrape une frappe à bout portant

### Hashtags
`#Roblox #RobloxFootball #RagdollFootball #Football #GameDev #RobloxGames #Shorts`

---

## 6. Après le lancement : quoi surveiller (Roblox Analytics)

| Indicateur | Pourquoi | Action si faible |
|---|---|---|
| Rétention J1 / J7 | les joueurs reviennent-ils ? | tutoriel plus court, première victoire plus facile, récompense du jour |
| Durée moyenne de session | le cœur du jeu est-il amusant ? | matchs plus courts (3 min), plus de modes rapides |
| Taux de clic (vignette) | la vignette donne-t-elle envie ? | tester la vignette suivante 1 semaine |
| Joueurs par serveur | les matchs se remplissent-ils ? | mettre Match 5 contre 5 en avant, réduire `minPlayers` du Classé |
| Abandons en Classé | frustration ? | réduire la perte de cote en cas d'abandon d'un coéquipier |

Rythme conseillé : une petite mise à jour visible toutes les 2 semaines (nouvelle tenue, nouveau stade,
événement météo), et une vidéo ou un Short à chaque mise à jour.
