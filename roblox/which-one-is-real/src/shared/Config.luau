-- Tous les réglages du jeu sont ici : change une valeur, relance, teste.
return {
	-- TEST DANS STUDIO UNIQUEMENT : "DOUBLE", "TARGET" (le vrai copié), "WITNESS" ou nil (hasard)
	ForceRole = nil :: string?,

	MaxParticipants = 8,
	MinParticipants = 5, -- complété par des bots s'il manque des joueurs
	MaxNights = 3,
	FusesPerParticipant = 4, -- fusibles à poser pour s'échapper = ce nombre x participants

	-- Durées en secondes
	LobbyTime = 15,
	CalmTime = 25,
	BlackoutTime = 5,
	HuntTime = 45,
	QuestionTime = 12,
	AnswerShowTime = 4,
	QuestionsPerTrial = 2,
	VoteTime = 15,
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

	-- Bots
	BotWalkSpeed = 14,
	BotRealCorrect = 0.85, -- chance qu'un vrai bot réponde juste
	BotDoubleCorrect = 0.6, -- chance qu'un Double bot réponde juste
	BotVoteSmart = 0.6, -- chance qu'un bot vote selon les réponses
	BotFuseChance = 0.45,
	BotDetectiveChance = 0.5, -- chance qu'un Détective bot utilise sa question à ce procès
	BotTrapChance = 0.12, -- à chaque décision du Double bot pendant la chasse

	-- Secondes entre deux événements effrayants (hasard entre les deux valeurs)
	HauntDelay = { 7, 15 },
	HauntSounds = {
		sting = "rbxassetid://9047014318",
		slam = "rbxassetid://1837829565",
		creak = "rbxassetid://1837829564",
		whispers = "rbxassetid://9043347008",
	},

	Totems = { "🦊", "🐸", "🦉", "🐺", "🐙", "🦄", "🐝", "🦈" },
	Rooms = { "living", "kitchen", "bedroom", "workshop" },
	BotNames = { "Leo", "Zoe", "Max", "Nina", "Tom", "Lina", "Hugo", "Emma" },

	-- Pièces gagnées à chaque partie
	Rewards = { played = 10, survived = 10, humansWin = 25, doubleWin = 40, goodVote = 10, kill = 10 },

	-- Effets joués quand le Double est démasqué, et en aura dans le lobby. Purement cosmétique.
	Effects = {
		{ id = "none", icon = "🚫", price = 0 },
		{ id = "ghost", icon = "👻", price = 100, color = Color3.fromRGB(200, 215, 255), texture = "smoke" },
		{ id = "frost", icon = "❄️", price = 200, color = Color3.fromRGB(120, 210, 255), texture = "sparkles" },
		{ id = "fire", icon = "🔥", price = 350, color = Color3.fromRGB(255, 120, 30), texture = "fire" },
		{ id = "cursed", icon = "👁", price = 600, color = Color3.fromRGB(190, 30, 255), texture = "fire" },
		{ id = "gold", icon = "👑", price = 1200, color = Color3.fromRGB(255, 205, 60), texture = "sparkles" },
	},

	-- Catalogue officiel Roblox / APM, utilisable dans les jeux Roblox
	Sounds = {
		blackout = "rbxassetid://1841310199", -- coupure
		whispers = "rbxassetid://9043347008",
		door = "rbxassetid://1837829565",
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
