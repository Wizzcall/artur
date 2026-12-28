-- Tous les réglages du jeu sont ici : change une valeur, relance, teste.
return {
	Version = "1.8", -- affichée dans le diagnostic
	-- TEST DANS STUDIO UNIQUEMENT : "DOUBLE", "KILLER", "TARGET" (le vrai copié), "WITNESS", "DETECTIVE", "MEDIUM", "GUARD" ou nil (hasard)
	ForceRole = nil :: string?,
	-- TEST DANS STUDIO UNIQUEMENT : la scène du Double, "stand", "ceiling", "mirror", "door", "crawl" ou nil (hasard)
	ForceScene = nil :: string?,

	-- TEST DANS STUDIO UNIQUEMENT : l'événement de la nuit, "fog", "lock", "alarm", "thing" ou nil (hasard)
	ForceEvent = nil :: string?,

	MaxParticipants = 12,
	MinParticipants = 8, -- complété par des bots s'il manque des joueurs
	MaxNights = 3,
	DoubleMasks = 2, -- il faut démasquer le Double ce nombre de fois pour le bannir
	BigGroup = 11, -- à partir de ce nombre de participants, deux victimes possibles par nuit
	FusesPerParticipant = 8.4, -- fusibles à poser pour s'échapper = ce nombre x participants

	FusesExtra = 4, -- fusibles en plus par participant au-delà de MinParticipants

	-- Durées en secondes
	LobbyTime = 20,
	CalmTime = 30,
	BlackoutTime = 5,
	HuntTime = 75,
	QuestionTime = 12,
	AnswerShowTime = 4,
	QuestionsPerTrial = 2,

	-- Le Test du miroir : les deux suspects obéissent au même ordre, le Double l'apprend en retard
	MirrorTurns = 3,
	MirrorTime = 2.8, -- temps pour faire le geste
	MirrorLag = 0.7, -- retard du Double : plus petit = plus dur à démasquer
	MirrorGap = { 0.9, 2.2 }, -- attente imprévisible entre deux ordres
	BotMirrorTrust = 0.3, -- chance qu'un bot vote d'après le miroir
	VoteTime = 15,
	RevealTime = 7,
	EndTime = 21, -- scène de fin au ralenti (7,4 s), puis bilan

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
	SceneTime = 6.3, -- durée de la scène ; les deux joueurs sont figés
	SceneCry = 4, -- instant du cri dans la scène
	StunTime = 3.5, -- vision trouble et jambes lourdes au réveil
	BotScareChance = 0.5,
	TraceTime = 8, -- après la scène, le Double laisse des pas noirs pendant ce temps
	TraceLife = 10, -- chaque trace s'efface au bout de ce temps

	-- Obscurité pendant la chasse : 1 = comme pendant le calme, 0 = noir total
	HuntLight = 0.42, -- lampes du plafond
	HuntAmbient = 0.85, -- lumière générale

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
		From = 14, -- secondes de répit au début de la chasse
		Rest = { 16, 24 }, -- absence après une prise
		Clear = 34, -- distance souhaitée quand il apparaît (jamais moins de 18)
		Roam = 7, -- vitesses, en studs par seconde ; un joueur court à 16
		Seek = 13,
		Chase = { 15, 16.6, 17.6 }, -- nuit 1, 2, 3 : la première nuit on peut le semer à la course
		SightLit = 46, -- il voit une lampe allumée de loin…
		SightDark = 11, -- … et presque rien dans le noir
		Hear = 26, -- il entend courir à cette distance
		Quiet = 10, -- au-dessus de cette vitesse, on fait du bruit
		Near = 24, -- plus près que ça, il attaque tout de suite
		Calm = 12, -- après une poursuite ratée, il te laisse souffler
		Deaf = 7, -- après une fausse piste, il ignore les bruits de pas
		Shout = 0.9, -- il hurle avant de courir
		Lose = 3.2, -- hors de vue pendant ce temps, il te perd
		Tire = 13, -- durée maximale d'une poursuite
		Reach = 4.4,
		Drag = 20, -- caché sous ses yeux à cette distance : il t'en sort
		Sniff = 0.7, -- chance qu'il s'arrête devant l'armoire où quelqu'un se cache tout près
		SniffRange = 22,
		SniffTime = 4.5, -- il écoute : bouger ou sortir, c'est être pris
		Drift = 0.5, -- chance que sa ronde passe près de quelqu'un
	},
	-- LA NUIT DU MONSTRE : le mode sans Double ni procès, choisi au vote du lobby (src/server/Nightmare.luau)
	Nightmare = {
		Time = 210, -- jusqu'à l'aube
		TorchTime = 120, -- la pile tient bien plus longtemps : on doit le voir
		DarkTime = 5, -- attrapé : lampe morte pendant ce temps
		BelowTime = 18, -- resté plus longtemps que ça au sous-sol : il vient t'y chercher
		EndTime = 14,
		Pace = 0.55, -- attente entre deux apparitions, par rapport au jeu normal
		Lamp = 0.24, -- lampes du plafond, presque éteintes
		Moon = 2.1, -- la lune, elle, éclaire deux fois plus
		Ambient = Color3.fromRGB(37, 45, 66), -- une nuit bleue : sombre, mais on y voit
		Outdoor = Color3.fromRGB(34, 44, 74),
		-- Le Traqueur, en plus présent. Le reste vient de Stalker ci-dessous.
		Stalker = { From = 12, Rest = { 6, 10 }, Clear = 28, Roam = 8, SightDark = 18, Calm = 8, Drift = 0.8 },
	},

	DarkTime = 15, -- attrapé : aucune lampe pendant ce temps
	DarkSpark = 14, -- puis elle repart avec ces secondes de pile

	-- Lampe de poche : elle ne s'use que pendant la chasse, et revient pleine à chaque nuit
	TorchTime = 50,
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
	EmoteCooldown = 1.5,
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
	DreadRest = { 16, 28 }, -- répit : un petit événement de décor, rien de plus
	DreadBuild = { 6, 11 }, -- ça s'approche : pas, souffle, lampes, l'image s'assombrit
	DreadFalse = 0.3, -- parfois il ne se passe rien, et c'est pire
	HauntPerNight = 0.13, -- chaque nuit, les vagues se rapprochent de 13 %
	HauntCalmFactor = 1.4, -- répit plus long avant la coupure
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
