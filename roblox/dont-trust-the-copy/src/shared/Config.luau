-- Tous les réglages du jeu sont ici : change une valeur, relance, teste.
return {
	Version = "2.7.1", -- affichée dans le diagnostic
	Blood = true, -- un peu de sang sombre quand il arrache la tête ; faux : la même scène, sans une goutte
	-- TEST DANS STUDIO UNIQUEMENT : "DOUBLE", "KILLER", "TARGET" (le vrai copié), "WITNESS", "DETECTIVE", "MEDIUM", "GUARD" ou nil (hasard)
	ForceRole = nil :: string?,
	-- TEST DANS STUDIO UNIQUEMENT : la scène du Double, "stand", "ceiling", "mirror", "door", "crawl" ou nil (hasard)
	ForceScene = nil :: string?,

	-- TEST DANS STUDIO UNIQUEMENT : l'événement de la nuit, "fog", "lock", "alarm", "thing" ou nil (hasard)
	ForceEvent = nil :: string?,

	MaxParticipants = 12,
	MinParticipants = 8, -- complété par des bots s'il manque des joueurs
	MaxNights = 3,
	Reserve = 2, -- humains que les monstres laissent toujours en vie avant la chasse finale
	BigGroup = 11, -- à partir de ce nombre de participants, deux victimes possibles par nuit
	FusesPerParticipant = 2.6, -- fusibles pour rallumer la maison pour la nuit = ce nombre x participants
	FusesHard = 3.2, -- la même chose en mode difficile
	PoweredSight = 18, -- maison rallumée : le monstre ne repère plus personne au-delà

	-- LA CHASSE FINALE, si le Double est démasqué au troisième procès (src/server/War.luau)
	War = {
		Ready = 5, -- le temps de comprendre et de lever son fusil
		Time = 200, -- puis le jour se lève, et le jour les tue
		Expose = 130, -- à partir de là, plus de camouflage : tout le monde voit les monstres
		Reload = 0.85, -- entre deux tirs ; les balles sont illimitées
		Range = 130,
		Width = 2.6, -- largeur d'un monstre pour une balle
		Life = 2, -- coups de griffe qu'un humain encaisse
		Toughness = 5, -- balles à mettre par humain présent, réparties entre les monstres
		Wound = 0.12, -- résistance perdue pour chaque démasquage des nuits 1 et 2
		ClawWait = 1.6,
		Camo = 8, -- durée du camouflage, puis attente
		CamoWait = 9,
		BotAim = 0.5, -- chance qu'un bot touche
	},

	-- Durées en secondes
	LobbyTime = 20,
	CalmTime = 30,
	BlackoutTime = 5,
	HuntTime = 75,
	QuestionTime = 12,
	AnswerShowTime = 4,
	OpeningTime = 4, -- le nom du procès s'affiche, la salle se dévoile

	-- UN PROCÈS PAR NUIT, de plus en plus lourd. questions : combien ; cross : les votants choisissent la dernière ;
	-- final : la dernière épreuve (src/server/Finals.luau) ; sentence : la mort du condamné
	Trials = {
		{ questions = 2, final = "stare", sentence = "floor" },
		{ questions = 2, cross = true, final = "dark", sentence = "ceiling" },
		{ questions = 3, final = "breath", sentence = "rush" },
	},
	CrossTime = 8,
	BotFinalTrust = 0.6, -- chance qu'un bot vote d'après la dernière épreuve
	-- Nuit 1, « ne te retourne pas ». Pull : force qui tourne la tête ; Push : ce que rend un appui ; Red : tête trop tournée
	Stare = { Time = 14, Lunge = 1.9, LungeChance = 0.7, Pull = 0.42, PullDouble = 0.54, Gap = { 1.1, 2.1 }, Slide = 0.5, Push = 0.15, Every = 0.1, Red = 0.6, BotSkill = 0.4 },
	-- Nuit 2, « le noir ». Bones : os à remettre à chaque coupure ; Doubt : écart minimal pour que ça compte
	Dark = { Turns = 4, Time = 3.2, Light = 2.4, Bones = 3, BonesDouble = 4, BotPace = { 0.5, 1 }, BotSkill = 0.88, Doubt = 0.3 },
	-- Nuit 3, le souffle. Warn : entre l'alerte et son museau ; Lag : retard du Double ; Air : apnée maximale ; Visits : par suspect
	Breath = { Visits = 2, Warn = 1.25, Lag = 0.5, Lean = 0.9, After = 1.1, Gap = { 0.8, 2 }, Air = 2.6, Tired = 1, BotFail = 0.12 },

	VoteTime = 15,
	RevealTime = 7,
	EndTime = 34, -- scène de fin (14,5 s au plus), pire mort de la partie (5 s), puis bilan

	-- Pouvoirs des métiers, une fois par nuit pendant la chasse (touche H)
	PowerRange = 15, -- Détective : distance du joueur suivi
	VisionTime = 8, -- Médium : le Traqueur visible à travers les murs
	DomeRange = 12, -- Garde : rayon et durée de la bulle
	DomeTime = 12,

	-- Pouvoirs du Double
	AttackRange = 9,
	AttackDelay = 10, -- aucune attaque pendant les premières secondes de la chasse
	SabotageCooldown = 20,
	SabotageDarkTime = 6,
	LockCooldown = 25,
	LockTime = 8,
	LockRange = 16,
	ScreamCooldown = 20,

	-- La transformation : le Double terrorise un joueur isolé, qui survit
	ScareRange = 18,
	ScareAlone = 38, -- personne d'autre ne doit être en vue à cette distance
	ScareCooldown = 25,
	SceneTime = 8.4, -- durée de la scène ; les deux joueurs sont figés
	SceneCry = 4.5, -- instant du cri dans la scène
	StunTime = 3.5, -- vision trouble et jambes lourdes au réveil
	BotScareChance = 0.5,
	TraceTime = 8, -- après la scène, le Double laisse des pas noirs pendant ce temps
	TraceLife = 10, -- chaque trace s'efface au bout de ce temps

	-- LA NUIT : les lampes du plafond sont mortes pendant toute la partie. Il reste la lune, les veilleuses, et ta lampe.
	-- Trop sombre ? Monte ces deux couleurs. Trop clair ? Baisse-les.
	NightAmbient = Color3.fromRGB(10, 13, 22), -- le calme
	HuntNight = Color3.fromRGB(5, 7, 13), -- la chasse
	NightOutdoor = Color3.fromRGB(13, 18, 32),
	TerrorChance = 0.95, -- chance qu'un sommet de peur montre le monstre (sinon : lampe qui meurt, pas dans ton dos)

	-- Sous-sol, passages secrets et événements
	HeavyFuse = 2, -- valeur du fusible lourd, un par nuit au sous-sol
	PassageTime = 2.4,
	PassageCooldown = 15,
	EventDelay = { 16, 34 }, -- secondes après le début de la chasse
	FogSight = 16, -- dans la fumée, le Traqueur ne voit pas plus loin
	EventTime = { fog = 24, lock = 7, alarm = 12, thing = 11 },
	ThingWarn = 4, -- temps pour quitter son chemin ou se cacher
	ThingRange = 6.5,

	-- LE TRAQUEUR : il rôde pendant la chasse, entend, voit et poursuit (src/server/Stalker.luau)
	Stalker = {
		From = 7, -- secondes de répit au début de la chasse
		RestNight = { 1.3, 1, 0.7 }, -- de pire en pire, nuit après nuit
		Rest = { 14, 19 }, -- absence après une mort
		Clear = 30, -- distance souhaitée quand il apparaît (jamais moins de 18)
		Roam = 7, -- vitesses, en studs par seconde ; un joueur court à 16
		Seek = 13,
		Chase = { 15, 16.6, 17.6 }, -- nuit 1, 2, 3 : la première nuit on peut le semer à la course
		SightLit = 46, -- il voit une lampe allumée de loin…
		SightDark = 15, -- … et presque rien dans le noir
		Hear = 26, -- il entend courir à cette distance
		Quiet = 10, -- au-dessus de cette vitesse, on fait du bruit
		Near = 24, -- plus près que ça, il attaque tout de suite
		Calm = 7, -- après une poursuite ratée, il te laisse souffler
		Deaf = 7, -- après une fausse piste, il ignore les bruits de pas
		Shout = 0.9, -- il hurle avant de courir
		Lose = 3.2, -- hors de vue pendant ce temps, il te perd
		Tire = 13, -- durée maximale d'une poursuite
		Reach = 4.4,
		Drag = 20, -- caché sous ses yeux à cette distance : il t'en sort
		Sniff = 0.7, -- chance qu'il s'arrête devant l'armoire où quelqu'un se cache tout près
		SniffRange = 22,
		SniffTime = 4.5, -- il écoute : bouger ou sortir, c'est être pris
		Drift = 0.8, -- chance que sa ronde passe près de quelqu'un
	},
	Hungry = 9, -- à partir de ce nombre d'humains, les monstres peuvent en tuer deux par nuit ; sinon un seul
	-- LE MONSTRE AVEUGLE : certaines nuits, c'est lui qui rôde. Il n'entend que ceux qui marchent normalement.
	BlindNight = { 0, 1, 0.5 }, -- chance qu'il remplace l'autre, nuit 1, 2, 3
	Blind = { -- ce qui change par rapport aux réglages au-dessus
		Blind = 22, -- il entend marcher : plus près que ça, il attaque…
		Hear = 40, -- … plus loin, il vient voir
		Lose = 1.3, -- plus un bruit pendant ce temps, et il t'a perdu
		Roam = 9,
	},
	BotLoud = 0.35, -- part du temps où il entend un bot marcher

	-- MODE DIFFICILE, voté au lobby : le complice du Double est une Bête, jouée par quelqu'un (src/server/Beast.luau)
	Beast = {
		From = 5, -- il se transforme quand il veut, mais ne tue personne pendant ces premières secondes
		Rest = 1.5, -- entre deux changements de forme
		Turn = 1.6, -- la transformation : il se redresse et hurle, puis il est libre
		More = 1, -- morts en plus par nuit, par rapport au mode normal
		Reserve = 3, -- humains qu'il doit laisser en vie avant la dernière nuit : sans eux, plus de procès
		Maul = 5, -- repu, il blesse au lieu de tuer : attente entre deux coups
		Reach = 7, -- distance pour attraper, et pendant un bond, et depuis le plafond
		LeapReach = 9.5,
		Drop = 9,
		Miss = 0.9, -- attente après un coup dans le vide, et après une prise
		Fed = 6,
		LeapWait = 6,
		EchoWait = 13,
		EchoRange = 75,
	},

	-- Mode difficile : le monstre que personne ne joue est plus rapide, entend plus loin et revient plus vite
	HardStalker = { From = 5, Rest = { 8, 12 }, Chase = { 16.4, 17.4, 18.2 }, Hear = 48, Lose = 2, Tire = 17 },

	-- Lampe de poche : elle ne s'use que pendant la chasse, et revient pleine à chaque nuit
	TorchTime = 65,
	BatteryPack = 20, -- secondes rendues par une pile
	Batteries = 5, -- piles présentes en même temps sur la map

	-- Le masque du Double glisse : un défaut visible un court instant pendant la chasse
	FlawDelay = { 13, 22 },
	FlawWarn = 1.6, -- le Double est prévenu juste avant : à lui de se détourner
	FlawTime = 1.4,

	-- Appareil photo : un seul par nuit, une seule photo, montrée à tous au procès
	PhotoRange = 45,
	PhotoTime = 8,
	BotPhotoTrust = 0.75, -- chance qu'un bot croie une photo compromettante

	-- Le Garde, les fantômes et les phrases
	GuardChoices = 4,
	HauntCooldown = 15,
	SayCooldown = 2.5,
	VoiceRange = 50, -- portée du vocal, si tu l'actives dans le Creator Hub

	-- Le Tueur, complice armé du Double
	KillerFrom = 8, -- présent à partir de ce nombre de participants
	TrapsPerNight = 2,
	DollsPerNight = 1,
	TrapRange = 2.4,
	DollRange = 9,
	TrapTime = 5,

	-- Cachettes
	HideTime = 8,
	HideCooldown = 18,
	BotHideChance = 0.12,

	-- Bots
	BotWalkSpeed = 16,
	BotRealCorrect = 0.85, -- chance qu'un vrai bot réponde juste
	BotDoubleCorrect = 0.75, -- chance qu'un Double bot réponde juste
	BotVoteSmart = 0.6, -- chance qu'un bot vote selon les réponses
	BotFuseChance = 0.45,
	BotDetectiveChance = 0.5, -- chance qu'un Détective bot utilise sa question à ce procès
	BotTrapChance = 0.12, -- à chaque décision du Double bot pendant la chasse

	-- La peur monte par vagues : répit, montée, silence, apparition (secondes, au hasard entre deux valeurs)
	DreadRest = { 8, 13 },
	DreadNight = { 1.7, 1, 0.4 }, -- de pire en pire : l'attente entre deux apparitions, nuit 1, 2, 3 -- répit : un petit événement de décor, rien de plus
	DreadBuild = { 4, 8 }, -- ça s'approche : pas, souffle, lampes, l'image s'assombrit
	DreadFalse = 0.1, -- parfois il ne se passe rien, et c'est pire
	HauntPerNight = 0.13, -- chaque nuit, les vagues se rapprochent de 13 %
	HauntCalmFactor = 1, -- répit plus long avant la coupure
	ScatterDelay = { 9, 18 }, -- bruitages du décor

	-- Portes
	DoorCloseTime = 9, -- une porte ouverte se referme seule
	GhostDoorDelay = { 14, 28 }, -- une porte bouge toute seule pendant la chasse

	-- Missions de la nuit : un vrai mini-jeu, réussi = des fusibles offerts au groupe
	TasksPerNight = 1,
	TaskFuses = 1,
	TaskMinTime = 3, -- plus rapide que ça, c'est de la triche
	BotTaskTime = 9,
	BotTaskChance = 0.25,

	-- Badges Roblox : colle ici le numéro de chacun, une fois créé sur le site (voir le README)
	Badges = {
		first = 0,
		survivor = 0,
		judge = 0,
		liar = 0,
		accomplice = 0,
		back = 0,
		duo = 0,
		breath = 0,
		frame = 0,
		code = 0,
	},

	-- Missions à deux : l'un sait, l'autre agit
	DuoFuses = 2, -- fusibles offerts au groupe
	DuoPullTime = 1.6, -- leviers : temps pour tirer tous les deux après le signal
	BotDuoLie = 0.35, -- chance qu'un bot complice transmette un faux symbole
	BotDuoWait = 14, -- secondes pendant lesquelles un bot attend son partenaire

	-- Modèles 3D de monstres en plus du monstre sculpté (vide : lui seul apparaît).
	-- Tu peux aussi glisser tes propres modèles dans ServerStorage > Monstres.
	MonsterAssets = {},
	-- Apparence des bots : tenues officielles Roblox
	BotOutfits = {
		131830047, 131929365, 2219390889, 2273580660, 1992514177, 1992500252, 4793835913, 131830049,
		131929363, 4886052516, 1545219396, 1545101850, 131830046, 131830048, 320899613,
	},

	Totems = { "🦊", "🐸", "🦉", "🐺", "🐙", "🦄", "🐝", "🦈", "🐢", "🦇", "🐧", "🦂" },
	Maps = { "cabin", "school", "hospital" },
	Words = { "word.raven", "word.candle", "word.mirror", "word.key", "word.doll", "word.bell", "word.moon", "word.rose" },
	BotNames = { "Leo", "Zoe", "Max", "Nina", "Tom", "Lina", "Hugo", "Emma" },

	-- Pièces gagnées à chaque partie
	Rewards = { played = 10, survived = 10, humansWin = 25, doubleWin = 40, goodVote = 10, kill = 10, goodBet = 10 },

	-- Effets joués quand le Double est démasqué, et en aura dans le lobby. Purement cosmétique.
	Effects = {
		{ id = "none", icon = "🚫", price = 0 },
		{ id = "ghost", icon = "👻", price = 100, color = Color3.fromRGB(200, 215, 255), texture = "smoke" },
		{ id = "frost", icon = "❄️", price = 200, color = Color3.fromRGB(120, 210, 255), texture = "sparkles" },
		{ id = "fire", icon = "🔥", price = 350, color = Color3.fromRGB(255, 120, 30), texture = "fire" },
		{ id = "cursed", icon = "👁", price = 600, color = Color3.fromRGB(190, 30, 255), texture = "fire" },
		{ id = "gold", icon = "👑", price = 1200, color = Color3.fromRGB(255, 205, 60), texture = "sparkles" },
		-- Exclusifs : vendus par game pass, invisibles tant que passId vaut 0
		{ id = "void", icon = "🌑", price = 0, passId = 0, color = Color3.fromRGB(60, 0, 90), texture = "smoke" },
		{ id = "storm", icon = "⚡", price = 0, passId = 0, color = Color3.fromRGB(255, 255, 150), texture = "sparkles" },
	},

	-- « Mon monstre » : débloqué au niveau `level`, ou acheté avant pour `price` pièces.
	-- Le look et le cri ne servent qu'au Double (et au Tueur, pour ses victimes).
	Looks = {
		{ id = "map", icon = "🏠", level = 1, price = 0 },
		{ id = "shadow", icon = "🌑", level = 3, price = 150 },
		{ id = "burnt", icon = "🔥", level = 6, price = 300 },
		{ id = "doll", icon = "🪆", level = 10, price = 500 },
		{ id = "toxic", icon = "☣️", level = 15, price = 800 },
		{ id = "gold", icon = "👑", level = 20, price = 2000 },
		-- Introuvables autrement qu'avec un code secret
		{ id = "void", icon = "🔮", secret = true, level = 0, price = 0 },
		{ id = "ivory", icon = "🤍", secret = true, level = 0, price = 0 },
	},
	Cries = {
		{ id = "wild", icon = "😱", level = 1, price = 0 },
		{ id = "deep", icon = "🕳", level = 2, price = 80 },
		{ id = "laugh", icon = "🤡", level = 5, price = 200 },
		{ id = "beast", icon = "🐺", level = 8, price = 350 },
		{ id = "shrill", icon = "🦇", level = 12, price = 500 },
	},

	-- CODES SECRETS : ce qu'un code peut déclencher. Les mots eux-mêmes ne sont JAMAIS écrits ici :
	-- tu les crées dans le jeu publié, au lobby, bouton « Code secret ».
	SecretTime = 30, -- durée d'un effet du lobby
	Secrets = {
		{ id = "visit", lobby = true },
		{ id = "stare", lobby = true },
		{ id = "name", lobby = true },
		{ id = "void", look = "void" },
		{ id = "ivory", look = "ivory" },
		{ id = "insider", title = "insider" },
		{ id = "coins", coins = 150 },
	},

	-- BOUTIQUE ROBUX : crée les produits dans le Creator Hub, puis colle leurs identifiants.
	-- Tant qu'un identifiant vaut 0, l'article n'apparaît pas dans le jeu.
	VipPassId = 0, -- couronne et pseudo doré au lobby, pièces des parties doublées
	CoinPacks = {
		{ productId = 0, coins = 300 },
		{ productId = 0, coins = 1000 },
		{ productId = 0, coins = 3000 },
	},
}
