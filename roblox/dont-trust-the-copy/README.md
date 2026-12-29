# Don't Trust The Copy — prototype Roblox

Horreur sociale, 1 à 12 joueurs, complétés par des bots.

## Tester
1. Télécharger `DontTrustTheCopy.rbxlx`, l'ouvrir dans Roblox Studio, puis **Play** (F5).
2. La map est construite au lancement : le chalet n'apparaît pas tant qu'on n'a pas appuyé sur Play.
3. Pour choisir son rôle à la prochaine partie : le menu (touche `P`), ligne de test DÉTECTIVE, MÉDIUM, GARDE, TUEUR, BÊTE, DOUBLE, COPIÉ, HASARD (Studio uniquement).
4. Avatars en R15 (réglage par défaut des nouvelles expériences).

Touches du Double : `F` attaquer, `R` saboter, `G` bloquer une porte, `T` faux cri.
Touches de la Bête : `R` se transformer, `F` attraper, `G` bondir, `T` hurler, `V` plafond.
Touches du Tueur : `F` attaquer, `G` piège, `T` poupée maudite (boutons tactiles sur mobile).
Pouvoir du Détective, du Médium et du Garde : `H`, une fois par nuit, pendant la chasse.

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
- `src/server/Themes.luau` : les trois maps · `src/server/Props.luau` : les meubles · `src/client/Terror.luau` : apparitions et screamer
- `src/server/Shop.luau` : achats en Robux
- `src/server/Bots.luau`, `src/server/MapBuilder.luau`, `src/client/Main.client.luau`

Reconstruire : `rojo build -o DontTrustTheCopy.rbxlx` · Tests : `sh tests/run.sh`

## Avant la sortie
- **Robux** : créer les game passes et produits dans le Creator Hub, puis coller leurs identifiants dans `Config` (`VipPassId`, `CoinPacks`, `passId` des effets). À 0, l'article reste caché.
- **Serveurs privés** : à activer dans les réglages de l'expérience, sur le Creator Hub.
- **Taille du serveur** : 12 joueurs maximum.
- **Questionnaire de maturité** : déclarer la peur forte, les sursauts, le sang et la décapitation.

## Version 2.7.1 : la partie va jusqu'au bout
- **Le bug** : un monstre aveugle (toujours le cas en mode difficile) remplaçait la fonction `World:look` par un texte. La partie plantait après le procès : retour à l'accueil, ni chasse finale, ni scène de fin. `tests/run.sh` refuse désormais ce genre d'erreur.
- **Une panne se voit** : message rouge dans Studio, message aux joueurs. Trois essais pour charger un personnage.
- **Le son des épreuves** : on entend ses pas venir, puis plus rien, puis le cri. La musique se tait dans le noir et quand il flaire. Nuit 1 : il peut se jeter sur la salle à la fin (`Stare.LungeChance`).
- **L'accueil** : musique de terreur, sans air sifflé ni boîte à musique.

## Version 2.7 : de l'horreur, et une vraie fin

- **Trois nuits, trois procès, toujours** : démasquer le Double les nuits 1 et 2 le blesse (`War.Wound`), et il s'enfuit. Les rôles et les pouvoirs ne changent jamais ; seul le visage volé change. Il reste toujours de quoi tenir un procès (`Reserve`).
- **La dernière chasse** (`src/server/War.luau`, `src/client/War.luau`, `Config.War`) : Double démasqué au troisième procès → les morts reviennent, les humains ont un fusil (clic, R2), le Double et son complice restent des monstres. F frappe, R fond dans le décor. Balles illimitées. Un camp meurt, ou le jour se lève et les humains gagnent. Pas démasqué : le Double gagne.
- **Au dernier vote, les morts votent aussi**.
- **Le générateur** rallume la maison pour la nuit ; le monstre ne voit plus qu'à `PoweredSight` studs. Il ne met plus fin à la partie.
- **Les épreuves** (`Finals.luau`), sans jauge : nuit 1 « ne te retourne pas » (le monstre tourne la tête des suspects), nuit 2 « le noir » (les corps se tordent, la lumière trahit), nuit 3 « ne respire plus ». Le Test du miroir et le détecteur n'existent plus.
- **La vue** (`View.luau`) : un fantôme voit aussi par ses propres yeux, et de dos la souris tourne la caméra sans clic droit. J : joueur suivant.
- **Ambiance** : la salle du procès est une cave à deux ampoules, les noms sont petits et ne se lisent que de près, les emotes ont disparu. Fin du Double : « il te fixe dans le noir ».
- **Équilibrage** : en simulation, les humains gagnent environ une partie sur trois.
- **Questionnaire de maturité Roblox** : déclarer aussi les armes à feu, en plus du sang.

## Version 2.6 : le mode difficile
- **Deux monstres** : le Double ET son complice, s'ils sont joués, se transforment avec R et redeviennent humains avec R (`Round:canTurn`). Chacun a son point `Prowler`, les deux peuvent être monstres en même temps. Pour le Double, saboter passe sur V, et l'ancienne scène où il restait figé n'existe plus que pour les bots et le mode normal.
- **On se voit** : la caméra montre la transformation de face (`Beast.Turn`), puis repasse derrière. La Bête n'est plus aveugle ; ceux qui font du bruit sont en rouge à travers les murs.
- **Corrigé** : le complice perdait ses boutons de monstre dès la nuit 2 ; l'attaque du Double éteignait aussi celle de la Bête.
- **Morts** : une de plus par nuit (`Beast.More`), mais il reste toujours `Beast.Reserve` humains avant la dernière nuit. Repue, la Bête blesse (`Round:maul`) : la victime lâche tout et perd sa lampe.
- **Plus dur** : `FusesHard`, `HardStalker`. En simulation, les humains gagnent environ 25 % des parties difficiles.
- **Alliés** : le Double et son complice ne peuvent jamais se blesser, et le monstre automatique les ignore. Quand on est la Bête, l'allié est en bleu.
- **Écran de fin** : il dit pourquoi la partie s'arrête (`end.why.*`).

## Version 2.5 : un procès par nuit
Réglé dans `Config.Trials`. Chaque procès s'ouvre sur son nom, dans son décor (`World:court`), et finit par sa propre épreuve (`src/server/Finals.luau`, `src/client/Finals.luau`) puis sa propre mise à mort (`World:sentence`).
- **Nuit 1, l'interrogatoire** : salle nue, 2 questions. Épreuve « la suite » : refaire des signes dans l'ordre ; le Double les voit moins d'une seconde. Le condamné tombe à travers le sol.
- **Nuit 2, la machine** : 2 questions, puis les votants choisissent la troisième entre deux (`Round:cross`). Épreuve « le détecteur » : garder son aiguille au milieu ; elle saute plus fort chez le Double. Le condamné est arraché vers le plafond.
- **Nuit 3, l'abattoir** : 3 questions, le Test du miroir, puis « ne respire plus » : le monstre est dans la salle et se penche sur chacun ; le Double est prévenu en retard. Le condamné disparaît dans le noir.
- Une épreuve donne un indice, jamais une preuve : les tests vérifient qu'elle désigne plus souvent le Double que le vrai, sans être sûre.

## Version 2.4 : attrapé, c'est mort
- **Caméra** (`View.luau`) : on sort de la première personne avec N, la molette ou le bouton à l'écran, et on y revient de la même façon.
- **Attrapé** (`Round:caught`) : plus de sous-sol. Le monstre tue sur place, avec une mort au hasard parmi `head`, `ceiling`, `floor`, `twist` (la nuque) et `rush` (la charge) ; `closet` si on était caché. Une mort de monstre par nuit, deux à partir de `Hungry` humains. Il ignore les deux copies : le procès a toujours lieu. La protection du Garde sauve une fois. La transformation du Double finit aussi par une mort, et lui coûte son attaque.
- **Fantômes** (`World:_ghost`, `Ghosts.luau`) : les morts marchent dans la maison, traversent portes et vivants, ne se voient et ne s'entendent qu'entre eux.
- **La Bête** : R pour se transformer, R pour redevenir humaine, sans minuterie. Elle enfonce les portes en courant dedans, même verrouillées, et tue à la première prise, même dans une armoire. Nouveau corps `fiend` dans `Creature` : noir, quatre pattes d'os dans le dos.
- **Sons** : les huit « cris » étaient des effets musicaux. Ce sont maintenant de vrais cris de créatures, avec des basses qui ne saturent plus. Dès qu'on entend le monstre, il hurle (`Sfx.howl`) ; plus de murmures ni de souffles. Musiques plus sombres et plus fortes.
- **Sang** (`Blood.luau`) : giclures, mains, mots, flaques et traînées dans chaque pièce ; chaque mort laisse les siennes. `Config.Blood = false` enlève tout.
- **Équilibrage** : en simulation, les humains gagnent environ 65 % des parties à 8, et 50 % en mode difficile (`FusesPerParticipant`, `FusesHard`).

## Version 2.3 : la Bête
- **Monstre aveugle** (`Blind`, `BlindNight` dans `Config`) : la nuit 2 toujours, la nuit 3 une fois sur deux, il remplace le traqueur. Il n'entend que ceux qui marchent normalement. Figé ou à pas de loup, on n'existe pas pour lui.
- **Mode difficile** : bouton au vote de la map, il faut la moitié des joueurs. Le Double reste un clone ; le Tueur devient la Bête, donnée à un vrai joueur s'il en reste un. Sinon, un bot garde les pouvoirs du Tueur et le monstre aveugle rôde seul.
- **La Bête** (`src/server/Beast.luau`, `src/client/Beast.luau`) : humaine le jour et au procès, monstre 25 s pendant la chasse. Aveugle elle aussi : seuls ceux qui font du bruit lui apparaissent. Elle attrape, bondit, hurle, marche au plafond. Première prise : au sous-sol. Deuxième, sur la même personne : la mort, une fois par nuit.
- **Trois morts de plus** (`DEATHS` dans `Terror.luau`) : le plafond, le sol, et l'armoire si on est tué caché. Au hasard avec la tête arrachée.
- **La tête roule** (`World:dropHead`) : on la ramasse et on la lance. Le bruit attire le monstre qui rôde.
- **Fin** (`Finale.luau`) : si le Double gagne, il danse avec ton avatar. Puis le ralenti de la honte repasse la première tête perdue de la partie.
- **Équilibrage** : en simulation (joueurs simulés, votes au hasard), les humains gagnent environ 60 % des parties à 8, et 36 % en mode difficile.

## Version 2.2 : il t'arrache la tête
- **Tué** (`Terror.grab`, option `rip`) : il hurle, tire de plus en plus fort, ça lâche. Tu es la tête : il te tient à bout de bras et ton corps tombe en dessous. Le corps est une copie du personnage, remontée par ses points d'attache (`assemble`), car un mort tombe en morceaux.
- **Quand** : seulement quand un coupable te tue. Attrapé par le traqueur, il te traîne toujours ; éliminé par un vote, screamer simple.
- **Sang** : sombre, quelques gouttes. `Blood = false` dans `Config` garde la scène sans une goutte.
- **Surprise** : six fois sur dix, une attaque n'est plus annoncée par le noir ni le souffle. Nouvelle apparition `ambush` : rien, puis lui.
- **Questionnaire de maturité** : à refaire. Déclarer la décapitation et le sang.

## Version 2.1 : un seul screamer, dans le noir
- **Screamer** (`Terror.grab`) : noir, respiration, puis ses yeux et sa bouche contre la caméra pendant `FACE` secondes (2,5). Le cri commence et s'arrête avec l'image. Le même pour les apparitions, la mort, la poupée, le Double et les codes.
- **Attrapé** : il te traîne ensuite par les pieds dans un couloir, jusqu'au sous-sol.
- **De pire en pire** : `DreadNight` règle l'attente entre deux apparitions pour chaque nuit. Pendant le calme, des bruits seulement.
- **Où** : dans le dos et au plafond, trois fois plus souvent que le reste. Il bouge par saccades.
- **Cris** : beaucoup plus graves (`BANKS` dans `Sfx.luau`). `Mouth.luau` est mesuré à ces vitesses : le refaire si elles changent.
- **Vue** (`View.luau`) : à la première personne pendant la partie, Alt gauche rend le curseur. Réglable dans le menu, avec une option casque Bluetooth.
- **Plus sombre** : `NightAmbient`, `HuntNight`, `NightOutdoor`.
- **Musique** : elle ne se coupe plus pendant la montée de peur, et une troisième nappe entre au dernier quart.

## Version 2.0 : la nuit, partout
- **Toujours la nuit** : les plafonniers sont morts pendant toute la partie. Restent la lune, les veilleuses et la lampe torche, allumée dès le début. Réglages `NightAmbient`, `HuntNight`, `NightOutdoor` dans `Config`.
- **Lampe torche** (`Torch.luau`) : elle suit le regard avec un léger retard, tremble et faiblit quand il approche.
- **On voit le monstre** (`Terror.luau`) : sept apparitions pendant le calme et la chasse, fréquence `TerrorChance` et `DreadRest`. Quatre gros plans quand il attrape ou quand on est tué.
- **Traqueur** (`Prowler.luau`) : presque sans lumière propre, un contour froid et ses yeux, démarche saccadée. Les lampes mortes s'allument par éclats sur son passage.
- **Cris synchronisés** : chaque cri part de son attaque (`Cues.luau`), et la mâchoire suit son volume mesuré (`Mouth.luau`). Refaire les deux si `Sounds.luau` change.
- **Musique** (`Music.luau`) : une deuxième nappe, `RISE`, grandit du début à la fin de chaque phase. Plus aucune piste avec des battements de cœur.
- **Fenêtres** (`Ui.window`) : barre de titre, vraie croix dessinée, contenu qui défile. Menu, missions, boutique, livre des rôles.
- **Mode film** : touche K, cache toute l'interface.

## Version 1.8 : douze améliorations

- **18 questions au procès** (`Questions.luau`) au lieu de 6 : la dernière porte, qui il a croisé, où il s'est réveillé… Le serveur note les faits pendant la chasse. Jamais deux « oui / non » parmi les trois premières.
- **Missions à deux** (`Duo.luau`, `Duet.luau`) : les quatre signes, le bon fil, les deux leviers. Celui qui lit peut mentir ; une erreur attire le monstre. Réussir donne `DuoFuses` fusibles au groupe.
- **Équilibrage** : en simulation (150 parties par taille, joueurs simulés), les humains gagnent 68 à 74 % des parties à 8 et 56 à 63 % à 12 (42 % avant).
- **Le Traqueur devant l'armoire** (`Stalker` dans `Config`, réglages `Sniff…`) : il s'arrête, souffle, gratte. Bouger ou sortir, c'est être pris.
- **Éliminés** : parier juste sur le Double au procès peut faire revenir au début de la nuit suivante (une fois par joueur, 1 retour par partie, 2 dans les grands groupes). Et on peut écrire sur la buée d'une vitre.
- **Premier réveil** (`Prologue.luau`) : une scène de 13 secondes, une seule fois, avant la toute première partie. À revoir dans Studio : menu, bouton « prologue ».
- **Tableaux** (`Portraits.luau`, `Paintings.luau`) : huit toiles du domaine public (Matejko, Le Greco, Böcklin, Whistler, Rubens et portraits du XVIIe siècle), republiées sur le Creator Store. Un personnage peint les remplace si elles ne chargent pas.
- **Décor** : givre et traces de mains sur les vitres, tapis usés et plissés, chaînes à vrais maillons.
- **Faux bruits de pas** : le son du sol réel. **Manette** (`Rumble.luau`) : vibrations quand il approche et quand il crie.

### Créer les badges

1. Sur create.roblox.com : ton jeu → *Engagement* → *Badges* → *Create a badge*. Vérifie le prix affiché avant de valider : Roblox n'offre qu'un nombre limité de badges gratuits par jour.
2. Copie le numéro du badge, colle-le dans `Badges` (`src/shared/Config.luau`), à la ligne du même nom.
3. Tant qu'un numéro vaut 0, le badge n'est pas donné. Dans Studio, un message dit lequel aurait été gagné.

`first` finir une partie · `survivor` gagner sans avoir été attrapé · `judge` deux bons votes · `liar` gagner en Double · `accomplice` gagner en Tueur · `back` revenir d'entre les morts · `duo` réussir une mission à deux · `breath` tenir dans l'armoire · deux badges secrets : `frame` et `code`.

## Version 1.7 : des surfaces en photo, un air net

- **Plus de voile blanc.** Il venait de deux choses : une nappe de brume qui suivait la caméra en permanence et brillait dans le noir, et une atmosphère trop dense et trop pâle. Hors de l'événement « brouillard », l'air est maintenant net.
- **21 vraies matières** (`default.project.json`, `src/client/Materials.luau`) : papier peint, planchers, plâtre écaillé, carrelages, briques, dalles, tissu, cuir, métal, rouille. Photos libres de droits (CC0) d'ambientCG et de Poly Haven, republiées sur le Creator Store. Une photo qui ne charge pas est ignorée : la surface garde le matériau de Roblox. Le Diagnostic affiche « Textures photo : n sur n ».
- **Lumière** : flammes qui vacillent, étincelles dans la cheminée, lampe torche avec un faisceau serré et un halo faible.
- **Sous-sols** : murs et sols refaits, et une scène différente au centre de chaque map.

## Version 1.6 : retours du test de la 1.5
- **Monstre** : toutes les fausses apparitions sont supprimées, il n'en reste qu'un vrai. Cris préparés à l'avance, lancés avec l'image.
- **Métiers** (`Jobs.luau`, `Round:usePower`) : un pouvoir visible chacun, une carte qui l'explique, un livre des rôles dans le menu.
- **Fumée et froid** (`Weather.luau`) : mur de brume, fumée sous les portes, buée, voile froid au bord de l'écran. Le Traqueur aussi voit moins loin.
- **Objets et pièces** (`Props.luau`, `Stations.luau`, `MapBuilder.luau`) : tout le mobilier remodelé, météo juste derrière les vitres.
- **Fluidité** (`Detail.luau`) : les petits détails des pièces lointaines ne sont pas dessinés.
- **Croix** (`Ui.close`) : la même pour fermer chaque panneau.

## Version 1.5 : la version peur
- **Le Traqueur** (`Stalker.luau` décide, `World:startStalker` lui donne un corps, `Prowler.luau` l'affiche) : pendant la chasse, un monstre rôde. Il entend courir, voit les lampes, poursuit, et perd sa proie hors de vue. Réglages `Stalker` dans `Config`. Il traite le Double comme les autres.
- **Attrapé** (`Round:caught`) : pas de mort. Fusible perdu, lampe morte `DarkTime` secondes, réveil au sous-sol.
- **Marcher sans bruit** (`Sneak.luau`) : Ctrl, stick gauche ou bouton.
- **Sons** (`Sfx.luau`, `Cues.luau`) : chaque fichier est joué à partir du vrai cri, à puissance égalisée, sans répétition. `Cues.luau` est mesuré à partir des fichiers : le refaire si `Sounds.luau` change.
- **Cris** : 5 voix humaines (vraie mort et cri imité, même liste), 8 cris de monstre. `Sfx.roar` joue un hurlement avec son rugissement, basses gonflées, dans un groupe compressé.
- **Musique** (`Music.luau`) : une nappe, une couche de proximité, une couche de poursuite.
- **Miroir** : noir, un projecteur par suspect, ordres chuchotés, et il apparaît derrière eux.
- **Codes secrets** : effets effrayants (`visit`, `stare`, `name`) à la place des effets drôles.
- **Écran** : pendant la chasse, les textes s'effacent après 7 secondes.

## Version 1.4 : le Test du miroir et les codes secrets
- **Test du miroir** (`Round:mirror`, `Mirror.luau`) : après les questions, les deux suspects reçoivent trois ordres (saute, tourne, salue). Le Double les reçoit `MirrorLag` seconde plus tard. Réglages `Mirror…` dans `Config`.
- **Codes secrets** (`Secrets.luau` côté serveur, `Codes.luau` à l'écran) : le propriétaire du jeu les crée au lobby, bouton « Code secret », avec une récompense et une durée. Ils vivent dans la sauvegarde du jeu.
- **Ne jamais écrire un vrai code dans ce dépôt** : il est public.
- Récompenses possibles : liste `Secrets` de `Config`. Uniquement visuelles, jamais un avantage en partie.

## Version 1.3 : ce qui restait invisible
- **Monstre** (`Sculpt.luau`) : chaque maillage est vérifié au chargement. Refusé ou trop lent : la version simple le remplace, jamais du vide.
- **Fin et photos** : avatars détachés de leurs articulations, copie visible même en vue subjective, `WorldModel` dans les photos. Si la scène échoue, le texte de fin prend le relais.
- **Diagnostic** (`Doctor.luau`, menu **P** dans Studio) : état du monstre, de l'avatar et des sons, dernières erreurs, écoute de chaque son avec son nom.
- **Lumière de chasse** : `HuntLight`, `HuntAmbient`, lampe torche et exposition relevées.
- **Rythme** : `DreadAmbush` (sans annonce), `DreadTwice` (il revient), attentes plus courtes et plus irrégulières.
- **Règles** : carte de rôle au début, étapes de la nuit en haut de l'écran, 3 nuits plus courtes.
- **Bots** : ils se décoincent, se regroupent, fuient les cris, suivent leur cible et votent mieux.

## Version 1.2 : retours du premier test complet
- **La peur monte par vagues** (`Haunts.luau`, réglages `DreadRest`, `DreadBuild`, `DreadFalse`) : répit, montée (pas qui se rapprochent, bords de l'image qui s'assombrissent, lampes), silence, puis une apparition. Une fois sur cinq, rien.
- **Trois rencontres** : `statue` (il n'avance que si tu ne le regardes pas), `charge` (il galope à quatre pattes), `overhead` (il passe au plafond). Le monstre croisé est celui de la map.
- **Événements** (`Events.luau`) : silhouettes dans le brouillard, porte martelée, gyrophares et monstre qui approche à chaque éclat, sol qui tremble au passage de la chose.
- **Lumière** (`MapBuilder`, couleurs `moon` et `practical` dans `Themes`) : lune à travers les fenêtres, lampes inégales, veilleuses qui restent allumées pendant la chasse.
- **Sous-sol** (`Basement.masonry`) : piliers, voûtains, briques, dallage, chaînes, tuyaux, brume.
- **Interface** (`Ui.luau`) : une seule palette et un seul style pour tout le jeu.
- **Fin et photos** (`Faces.luau`) : chaque joueur garde une copie des avatars dès la première nuit. La scène de fin a son propre décor, et tout le monde a sa photo, bots compris.
- **Tester sans partie** : menu **P** dans Studio, quatre rangées de boutons (scènes, rencontres, événements, fin).

## Version 1.1 : nouveaux joueurs et partage
- **Aides en jouant** (`Tips.luau`) : une phrase au bon moment et une flèche vers le fusible puis le générateur, pendant les 3 premières parties. Réglable dans le menu **P**.
- **Mon monstre** (`Locker.luau`, listes `Looks` et `Cries` dans `Config`) : débloqué par le niveau, ou acheté plus tôt avec des pièces. Le premier clic montre, le deuxième achète.
- **Secret** : pendant la première nuit, la scène garde le monstre de la map. Le look choisi n'apparaît qu'une fois le Double connu de tous (ou à une victime éliminée).
- **Niveaux et titres** (`Levels.luau`) : l'expérience vient des parties, jamais des achats. Affichés au-dessus des têtes au lobby.
- **Scène de fin** (`Finale.luau`) : 6,5 s au ralenti dans la salle du procès. C'est une mise en scène avec le vrai avatar du Double, pas un enregistrement.
- **Bilan** (`Report.luau`) : niveau, chiffres, récompenses du groupe, photo de ta tête au moment de la peur. Le bouton « Partager » a été retiré : Roblox réserve aux 16 ans et plus les jeux qui partagent des images.
- **Tester sans partie** : menu **P** dans Studio, boutons `win`, `lose` et `report`.

## Version 1.0 : les maps
- **Sous-sol** (`Basement.luau`) : porte à l'est de la dernière pièce, escalier, deux salles propres à chaque map, une cachette dans chacune, des fusibles, et un **fusible lourd** par nuit qui compte `HeavyFuse`.
- **Passages secrets** (`Round:crawl`) : deux par map, un panneau bas à gauche de la porte nord. Rayures au sol et traces de doigts pour les repérer. `PassageTime` secondes intouchable, mais le panneau s'entend des deux côtés. Le Double peut les prendre.
- **Événements** (`Round:planEvent`) : un par nuit pendant la chasse, sans répétition avant d'avoir vu les quatre : brouillard, portes claquées, alarme, la chose qui traverse. Elle ne tue pas : elle vide la pile et fait lâcher le fusible, Double compris.
- **Tester un événement** : `ForceEvent = "fog"`, `"lock"`, `"alarm"` ou `"thing"` dans `Config`. La chose se revoit aussi depuis le menu **P**.

## Version 0.9.1 : corrections peur et écran
- **Scènes** : chacune a sa propre fin (de face, tête en bas depuis le plafond, à travers la vitre, dans ton dos, sur le côté). Le miroir et la porte reprennent les murs et le sol de la pièce où tu es.
- **Entre les scènes** (`Haunts.luau`) : la lampe tombe en panne, des pas te suivent, des yeux te fixent. Plus fréquent quand tu es seul et à chaque nuit (`HauntPerNight`).
- **Obscurité** : `HuntLight` et `HuntAmbient` dans `Config`.
- **Menu** (☰ ou touche **P**) : affiche ou cache les touches à l'écran, choix sauvegardé. Dans Studio seulement, il permet aussi de revoir chaque scène sans lancer de partie.

## Version 0.9 : les parties
- **Garde** (`Round:offerGuard`) : pendant le calme, protège un joueur parmi `GuardChoices`, jamais le même deux nuits de suite.
- **Petits défauts** (`World:flaw`) : pendant la chasse, le masque du Double glisse (yeux blancs, nuque cassée ou fumée noire). Il est prévenu `FlawWarn` secondes avant.
- **Appareil photo** (touche **C**) : un par nuit, une seule photo, montrée à tous avant les questions du procès.
- **Fantômes** : les éliminés claquent les portes, font clignoter les lampes et frappent aux murs (**1, 2, 3**) chez le joueur qu'ils regardent. Viser un suspect déplace l'effet chez quelqu'un d'autre.
- **Phrases rapides** (touche **B**) : huit phrases, traduites chez chaque joueur.
- **Vocal de proximité** (`Voice.luau`) : à activer dans le Creator Hub (Communication > Microphone). Les deux copies sont coupées jusqu'au verdict, car leur voix les trahirait.

## Version 0.8 : la peur
- **Cinq scènes** (`src/client/Mutation.luau`) : la transformation, le plafond, le miroir, la porte, il rampe. La transformation passe en premier, puis aucune ne revient avant que toutes soient passées.
  Pour en tester une : `Config`, `ForceScene = "ceiling"`, `"mirror"`, `"door"`, `"crawl"` ou `"stand"`, avec `ForceRole = "WITNESS"`. Sans effet hors de Studio.
- **Un look par map** (`Creature.luau`, table `DRESS`) : gelé au chalet, uniforme déchiré à l'école, bandages à l'hôpital.
- **Traces** : après la scène, le Double laisse des griffures et des pas noirs (`TraceTime`, `TraceLife`).
- **Lampe de poche** : touche **X**. S'use pendant la chasse, se recharge avec les piles vertes (`TorchTime`, `BatteryPack`, `Batteries`).

## Version 0.7
- **Le monstre** est sculpté par `tools/sculpt.py`, qui écrit les maillages dans `src/client/Flesh`. `src/client/Sculpt.luau` les charge au lancement, `src/shared/Creature.luau` les anime.
  Il est déjà intégré (`assets/MonstreSculpte.rbxmx`, maillages et textures hébergés sur le compte Roblox qui a importé `Monstre.glb`). Si `tools/export_glb.py` crée une nouvelle version, il faut la réimporter.
  Sans ce modèle, le jeu essaie les maillages de `Flesh` (compte vérifié et réglage Allow Mesh / Image APIs), puis une version simple.
- **La transformation** : `Round:scare` (règles), `src/client/Mutation.luau` (mise en scène). Touche **V** pour le Double. Durées et distances dans `Config` (`ScareRange`, `SceneTime`…).
- **Missions** : une par nuit, un mini-jeu chacune (`src/client/MiniGames.luau`).
- `src/shared/Sounds.luau` : tous les sons. Un son te gêne ? Remplace son identifiant ici.
- Tes propres monstres : glisse un modèle avec un `Humanoid` et un `HumanoidRootPart` dans **ServerStorage > Monstres**.
- Fréquence des apparitions et des bruits : `DreadRest`, `ScatterDelay` dans `Config`.
