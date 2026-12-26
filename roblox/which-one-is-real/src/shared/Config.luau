-- Tous les réglages du jeu sont ici : change une valeur, relance, teste.
return {
	-- TEST DANS STUDIO UNIQUEMENT : "DOUBLE", "TARGET" (le vrai copié), "WITNESS" ou nil (hasard)
	ForceRole = nil :: string?,

	MaxParticipants = 8,
	MinParticipants = 5, -- complété par des bots s'il manque des joueurs
	MaxNights = 3,
	FusesPerParticipant = 4, -- fusibles à poser pour s'échapper = ce nombre x participants

	-- Durées en secondes
	LobbyTime = 12,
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

	-- Bots
	BotWalkSpeed = 14,
	BotRealCorrect = 0.85, -- chance qu'un vrai bot réponde juste
	BotDoubleCorrect = 0.6, -- chance qu'un Double bot réponde juste
	BotVoteSmart = 0.6, -- chance qu'un bot vote selon les réponses
	BotFuseChance = 0.45,

	Totems = { "🦊", "🐸", "🦉", "🐺", "🐙", "🦄", "🐝", "🦈" },
	Rooms = { "Salon", "Cuisine", "Chambre", "Atelier" },
	BotNames = { "Léo", "Zoé", "Max", "Nina", "Tom", "Lina", "Hugo", "Emma" },

	-- Sons fournis avec Roblox (à remplacer par de vrais sons d'horreur)
	Sounds = {
		blackout = "rbxasset://sounds/bass.wav",
		kill = "rbxasset://sounds/uuhhh.mp3",
		fuse = "rbxasset://sounds/electronicpingshort.wav",
		reveal = "rbxasset://sounds/bass.wav",
	},
}
