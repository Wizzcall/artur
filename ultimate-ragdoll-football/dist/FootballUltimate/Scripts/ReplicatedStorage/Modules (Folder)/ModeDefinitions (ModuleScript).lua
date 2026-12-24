--[[
	ModeDefinitions (ModuleScript) — ReplicatedStorage/Modules/ModeDefinitions
	Description des modes de jeu, partagée serveur / client.

	ruleset :
	  "Standard" → match chronométré (coup d'envoi, buts, fin du temps)
	  "Penalty"  → séance de tirs au but
	  "Free"     → pas de chrono ni de score officiel (Entraînement, Free Play)

	queue (comment on rejoint le mode dans le jeu publié) :
	  "Public"   → serveurs publics Roblox (Match rapide = l'expérience par défaut)
	  "Global"   → file d'attente partagée entre tous les serveurs → serveur réservé
	  "Solo"     → serveur réservé immédiat, seul
	  "Open"     → serveurs réservés partagés que l'on rejoint librement (Free Play)
	Dans Studio, choisir un mode le lance directement sur le serveur de test.
]]

local ModeDefinitions = {}

ModeDefinitions.FieldSizes = {
	Small = { Length = 150, Width = 96 },
	Medium = { Length = 190, Width = 120 },
	Large = { Length = 220, Width = 140 },
}

ModeDefinitions.Modes = {
	QuickMatch = {
		name = "Match 5 contre 5",
		short = "5 CONTRE 5",
		description = "Le match du serveur : 10 joueurs maximum. Des joueurs ordinateur complètent les équipes.",
		ruleset = "Standard",
		queue = "Public",
		teamSize = 5,
		minPlayers = 1,
		bots = true, -- places vides tenues par l'ordinateur
		duration = 300,
		shootoutTiebreak = true, -- égalité : 3 tirs au but par équipe, puis mort subite
		field = "Large",
		stadiums = { "Nova" },
		fouls = "Auto",
		offside = true, -- sifflé seulement si l'équipe adverse a au moins 3 joueurs
		countsStats = true,
		xpMultiplier = 1,
	},
	Duel1v1 = {
		name = "1 contre 1",
		short = "1V1",
		description = "Duel sur petit terrain. Technique et gestion de l'endurance.",
		ruleset = "Standard",
		queue = "Global",
		teamSize = 1,
		duration = 180,
		field = "Small",
		stadiums = { "Urban", "Classic", "Night" },
		fouls = "Auto",
		offside = false,
		countsStats = true,
		xpMultiplier = 1,
	},
	Team2v2 = {
		name = "2 contre 2",
		short = "2V2",
		description = "Petit terrain, jeu rapide, combinaisons à deux.",
		ruleset = "Standard",
		queue = "Global",
		teamSize = 2,
		duration = 210,
		field = "Small",
		stadiums = { "Urban", "Classic", "Night" },
		fouls = "Auto",
		offside = false,
		countsStats = true,
		xpMultiplier = 1,
	},
	Team4v4 = {
		name = "4 contre 4",
		short = "4V4",
		description = "Terrain moyen : le bon équilibre entre attaque et défense.",
		ruleset = "Standard",
		queue = "Global",
		teamSize = 4,
		duration = 240,
		field = "Medium",
		stadiums = { "Classic", "Night", "Urban", "Pro" },
		fouls = "Auto",
		offside = false,
		countsStats = true,
		xpMultiplier = 1,
	},
	Team5v5 = {
		name = "5 contre 5",
		short = "5V5",
		description = "Grand terrain, vrai jeu collectif, gardien conseillé.",
		ruleset = "Standard",
		queue = "Global",
		teamSize = 5,
		duration = 300,
		field = "Large",
		stadiums = { "Pro", "Night", "Classic", "International" },
		fouls = "Auto",
		offside = true,
		countsStats = true,
		xpMultiplier = 1,
	},
	Ranked = {
		name = "Classé",
		short = "CLASSÉ",
		description = "2 contre 2 compétitif. Adversaires de ton niveau (cote Elo). But en or en cas d'égalité.",
		ruleset = "Standard",
		queue = "Global",
		teamSize = 2,
		duration = 240,
		field = "Small",
		stadiums = { "Pro", "Night", "Urban" },
		fouls = "Auto",
		offside = false,
		ranked = true,
		kFactor = 32,
		goldenGoal = 120, -- prolongation (secondes) en cas d'égalité
		requirements = { level = 5 },
		countsStats = true,
		xpMultiplier = 1.2,
	},
	ProLeague = {
		name = "Pro League",
		short = "PRO",
		description = "5 contre 5 réservé à l'élite. Matchs longs, prolongation puis tirs au but.",
		ruleset = "Standard",
		queue = "Global",
		teamSize = 5,
		duration = 360,
		field = "Large",
		stadiums = { "International", "Pro" },
		fouls = "Auto",
		offside = true,
		ranked = true,
		kFactor = 24,
		goldenGoal = 120,
		shootoutTiebreak = true,
		requirements = { level = 20, mmr = 1400 },
		countsStats = true,
		xpMultiplier = 1.5,
	},
	Penalty = {
		name = "Tirs au but",
		short = "PENALTY",
		description = "Séance de tirs au but en 1 contre 1 : tireur puis gardien, 5 tirs chacun, puis mort subite.",
		ruleset = "Penalty",
		queue = "Global",
		teamSize = 1,
		rounds = 5,
		field = "Small",
		stadiums = { "Night", "International", "Urban" },
		fouls = "Off",
		offside = false,
		countsStats = false, -- résultat + XP, mais pas de buts/arrêts de carrière
		xpMultiplier = 0.5,
	},
	CareerMatch = {
		name = "Carrière : match entier",
		short = "CARRIÈRE",
		description = "Le match de ton calendrier, du coup d'envoi au coup de sifflet final.",
		ruleset = "Standard",
		queue = "Career",
		career = true,
		solo = true, -- un seul vrai joueur, côté Home ; l'ordinateur tient les autres places
		teamSize = 5,
		minPlayers = 1,
		bots = true,
		duration = 240,
		field = "Large",
		stadiums = { "Cauldron" },
		fouls = "Auto",
		offside = true,
		countsStats = false, -- la carrière a ses propres statistiques
		xpMultiplier = 0.6,
	},
	CareerMoments = {
		name = "Carrière : actions décisives",
		short = "CARRIÈRE",
		description = "Seulement les moments qui comptent : occasions, coups francs, duels.",
		ruleset = "Moments",
		queue = "Career",
		career = true,
		solo = true,
		teamSize = 5,
		minPlayers = 1,
		bots = true,
		duration = 0,
		field = "Large",
		stadiums = { "Volcano" },
		fouls = "Auto",
		offside = false,
		countsStats = false,
		xpMultiplier = 0.5,
	},
	ClubLeague = {
		name = "Championnat des clubs",
		short = "CLUBS",
		description = "Championnat entre clubs de pros.",
		ruleset = "Standard",
		queue = "Club",
		club = true,
		teamSize = 5,
		minPlayers = 1,
		bots = true,
		duration = 300,
		field = "Large",
		stadiums = { "Coliseum" },
		fouls = "Auto",
		offside = true,
		countsStats = true,
		xpMultiplier = 1,
	},
	ClubCup = {
		name = "Coupe du week-end",
		short = "CLUBS",
		description = "Coupe du week-end entre clubs de pros.",
		ruleset = "Standard",
		queue = "Club",
		club = true,
		teamSize = 5,
		minPlayers = 1,
		bots = true,
		duration = 300,
		goldenGoal = 60,
		shootoutTiebreak = true,
		field = "Large",
		stadiums = { "Crown" },
		fouls = "Auto",
		offside = true,
		countsStats = true,
		xpMultiplier = 1,
	},
	Training = {
		solo = true,
		name = "Entraînement face au but",
		short = "FACE AU BUT",
		description = "Un gardien dans le but. Ajoute de 0 à 4 défenseurs et choisis leur niveau, quand tu veux.",
		ruleset = "Free",
		queue = "Solo",
		training = "Goal", -- TrainingDefinitions
		teamSize = 5,
		minPlayers = 1,
		bots = true, -- nombre choisi par le joueur (TrainingManager)
		field = "Large",
		stadiums = { "Academy" },
		fouls = "Off",
		offside = false,
		countsStats = false,
		xpMultiplier = 0,
	},
	TrainingCourse = {
		solo = true,
		name = "Entraînement parcours",
		short = "PARCOURS",
		description = "Pose plots, mannequins, murs, haies, portes, tremplins et cibles, ou charge un parcours tout prêt.",
		ruleset = "Free",
		queue = "Solo",
		training = "Course", -- TrainingDefinitions
		teamSize = 5,
		minPlayers = 1,
		bots = true, -- nombre choisi par le joueur (TrainingManager)
		field = "Large",
		stadiums = { "Skyline" },
		fouls = "Off",
		offside = false,
		countsStats = false,
		xpMultiplier = 0,
	},
	Referee = {
		name = "Mode Arbitre",
		short = "ARBITRE",
		description = "3 contre 3 avec un arbitre joueur qui siffle les 5 fautes et sort les cartons. Hors-jeu actif.",
		ruleset = "Standard",
		queue = "Global",
		teamSize = 3,
		duration = 300,
		field = "Medium",
		stadiums = { "Pro", "Night", "Classic" },
		fouls = "Referee", -- les fautes détectées sont proposées à l'arbitre, qui décide
		offside = true,
		referee = true, -- un joueur en plus des équipes : l'arbitre
		countsStats = true,
		xpMultiplier = 1,
	},
	FreePlay = {
		name = "Free Play",
		short = "FREE",
		description = "Terrain libre partagé, sans chrono ni enjeu. Idéal pour s'amuser et s'entraîner à plusieurs.",
		ruleset = "Free",
		queue = "Open",
		teamSize = 8,
		minPlayers = 1,
		maxPlayers = 16,
		field = "Large",
		stadiums = { "Urban", "Classic", "Night" },
		fouls = "Off",
		offside = false,
		countsStats = false,
		xpMultiplier = 0,
	},
}

-- Modes proposés au joueur (le serveur refuse les autres)
ModeDefinitions.Menu = { "QuickMatch", "Training", "TrainingCourse" }

-- Tous les formats connus du serveur : ceux hors menu servent de base aux compétitions entre clubs
ModeDefinitions.Order = {
	"QuickMatch",
	"Ranked",
	"Duel1v1",
	"Team2v2",
	"Team4v4",
	"Team5v5",
	"ProLeague",
	"Penalty",
	"Referee",
	"Training",
	"TrainingCourse",
	"FreePlay",
	"CareerMatch",
	"CareerMoments",
	"ClubLeague",
	"ClubCup",
}

for id, mode in ModeDefinitions.Modes do
	mode.id = id
	mode.minPlayers = mode.minPlayers or mode.teamSize * 2
end

function ModeDefinitions.get(id)
	return ModeDefinitions.Modes[id]
end

--[[
	Vérifie si un profil peut accéder au mode.
	profile = { Level = n, MMR = n } ; renvoie (true) ou (false, raison)
]]
function ModeDefinitions.checkRequirements(mode, profile)
	local req = mode.requirements
	if not req then
		return true
	end
	if req.level and (profile.Level or 1) < req.level then
		return false, string.format("Niveau %d requis", req.level)
	end
	if req.mmr and (profile.MMR or 0) < req.mmr then
		return false, string.format("Cote %d requise (mode Classé)", req.mmr)
	end
	return true
end

return ModeDefinitions
