-- Tous les réglages du jeu sont ici : change une valeur, relance, teste.
return {
	-- TEST DANS STUDIO UNIQUEMENT : "DOUBLE", "KILLER", "TARGET" (le vrai copié), "WITNESS" ou nil (hasard)
	ForceRole = nil :: string?,

	MaxParticipants = 12,
	MinParticipants = 8, -- complété par des bots s'il manque des joueurs
	MaxNights = 4,
	DoubleMasks = 2, -- il faut démasquer le Double ce nombre de fois pour le bannir
	BigGroup = 11, -- à partir de ce nombre de participants, deux victimes possibles par nuit
	FusesPerParticipant = 7, -- fusibles à poser pour s'échapper = ce nombre x participants

	FusesExtra = 8, -- fusibles en plus par participant au-delà de MinParticipants

	-- Durées en secondes
	LobbyTime = 20,
	CalmTime = 30,
	BlackoutTime = 5,
	HuntTime = 70,
	QuestionTime = 14,
	AnswerShowTime = 4,
	QuestionsPerTrial = 3,
	VoteTime = 20,
	RevealTime = 7,
	EndTime = 10,

	-- Pouvoirs du Double
	AttackRange = 9,
	AttackDelay = 10, -- aucune attaque pendant les premières secondes de la chasse
	SabotageCooldown = 20,
	SabotageDarkTime = 6,
	LockCooldown = 25,
	LockTime = 8,
	LockRange = 16,
	ScreamCooldown = 20,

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

	-- Secondes entre deux événements effrayants (hasard entre les deux valeurs)
	HauntDelay = { 5, 11 },
	ScreamerChance = 0.4, -- par nuit et par joueur
	HauntSounds = {
		sting = "rbxassetid://9047014318",
		slam = "rbxassetid://1837829565",
		creak = "rbxassetid://1837829564",
		whispers = "rbxassetid://9043347008",
		thunder = "rbxassetid://12222030",
		screamer = "rbxassetid://9043345728",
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

	-- BOUTIQUE ROBUX : crée les produits dans le Creator Hub, puis colle leurs identifiants.
	-- Tant qu'un identifiant vaut 0, l'article n'apparaît pas dans le jeu.
	VipPassId = 0, -- couronne et pseudo doré au lobby, pièces des parties doublées
	CoinPacks = {
		{ productId = 0, coins = 300 },
		{ productId = 0, coins = 1000 },
		{ productId = 0, coins = 3000 },
	},

	-- Catalogue officiel Roblox / APM, utilisable dans les jeux Roblox
	Sounds = {
		blackout = "rbxassetid://1841310199", -- coupure
		whispers = "rbxassetid://9043347008",
		door = "rbxassetid://1837829565",
		snap = "rbxassetid://1837829565",
		clue = "rbxassetid://9047014561",
		sabotage = "rbxassetid://12222030", -- tonnerre
		fuse = "rbxasset://sounds/electronicpingshort.wav",
		reveal = "rbxassetid://9043338333", -- choc
	},
	Scream = "rbxassetid://9043346594", -- même cri pour une vraie mort et un piège
	-- Musiques en boucle, selon la phase (jouées chez chaque joueur)
	Music = {
		CALM = { "rbxassetid://1837172508", 0.35 },
		HUNT = { "rbxassetid://9043365842", 0.7 },
		VOTE = { "rbxassetid://1835342630", 0.6 },
	},
}
