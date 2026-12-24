--[[
	Main (Script) — ServerScriptService/Main
	Point d'entrée unique du serveur. Ordre d'initialisation (dépendances) :
	  Mode → Terrain → Équipes → Stats / Classement / Données → Mouvement → Ragdoll → Ballon
	  → Tirs au but → Match → Matchmaking → Actions
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- Personne n'apparaît avant que le stade existe (un serveur réservé lit d'abord sa configuration)
Players.CharacterAutoLoads = false

local BodyRig = require(ReplicatedStorage.Modules.BodyRig)
local Remotes = require(ReplicatedStorage.Modules.Remotes)

local server = script.Parent
local SecurityManager = require(server.SecurityManager)
local ModeManager = require(server.ModeManager)
local FieldBuilder = require(server.FieldBuilder)
local StadiumManager = require(server.StadiumManager)
local WeatherManager = require(server.WeatherManager)
local TeamManager = require(server.TeamManager)
local PlayerAttributes = require(server.PlayerAttributes)
local DataManager = require(server.DataManager)
local PlayerStats = require(server.PlayerStats)
local RankingManager = require(server.RankingManager)
local ProgressionManager = require(server.ProgressionManager)
local LeaderboardManager = require(server.LeaderboardManager)
local MovementManager = require(server.MovementManager)
local RagdollManager = require(server.RagdollManager)
local BallManager = require(server.BallManager)
local PenaltyRules = require(server.PenaltyRules)
local MatchManager = require(server.MatchManager)
local MatchmakingManager = require(server.MatchmakingManager)
local ActionManager = require(server.ActionManager)
local AppearanceManager = require(server.AppearanceManager)
local ShopManager = require(server.ShopManager)
local MenuManager = require(server.MenuManager)
local GoalkeeperManager = require(server.GoalkeeperManager)
local RefereeManager = require(server.RefereeManager)
local NationManager = require(server.NationManager)
local SkillManager = require(server.SkillManager)
local EnergyManager = require(server.EnergyManager)
local RefereeBody = require(server.RefereeBody)
local BotManager = require(server.BotManager)
local MomentRules = require(server.MomentRules)
local CareerManager = require(server.CareerManager)
local TrainingManager = require(server.TrainingManager)
local ClubManager = require(server.ClubManager)
local SeasonManager = require(server.SeasonManager)
local SceneManager = require(server.SceneManager)

-- Le corps des joueurs : formes arrondies assemblées une fois, puis utilisé à chaque apparition
BodyRig.prepare()
local starter = BodyRig.create("StarterCharacter")
starter.Parent = game:GetService("StarterPlayer")

-- Groupes de collision (l'arbitre traverse joueurs et ballon) : avant le ballon et les personnages
RefereeManager.setupCollisionGroups()

-- Groupes de sons : le volume est réglé par chaque joueur dans RÉGLAGES (côté client)
local SoundService = game:GetService("SoundService")
for _, name in { "URF_SFX", "URF_Music" } do
	if not SoundService:FindFirstChild(name) then
		local group = Instance.new("SoundGroup")
		group.Name = name
		group.Parent = SoundService
	end
end

-- 1. Mode du serveur (public, réservé par le matchmaking, ou Studio) puis terrain adapté
local mode = ModeManager.resolveInitialMode()
StadiumManager.init({ FieldBuilder = FieldBuilder })
local field = StadiumManager.setup(mode)

-- 2. Joueurs, profils, statistiques
TeamManager.init()
-- PlayerStats et RankingManager s'abonnent à DataManager avant que les profils ne se chargent
PlayerStats.init({
	PlayerAttributes = PlayerAttributes,
	DataManager = DataManager,
	TeamManager = TeamManager,
	Remotes = Remotes,
})
RankingManager.init({ DataManager = DataManager, Remotes = Remotes })
-- Après RankingManager : la saison est à jour avant de calculer le rang affiché
ProgressionManager.init({ Remotes = Remotes, Security = SecurityManager, DataManager = DataManager })
-- En dernier : les valeurs envoyées au classement incluent les stats du match en cours au départ
LeaderboardManager.init({ Remotes = Remotes, Security = SecurityManager, DataManager = DataManager })
AppearanceManager.init({
	Remotes = Remotes,
	Security = SecurityManager,
	DataManager = DataManager,
	TeamManager = TeamManager,
})
NationManager.init({
	TeamManager = TeamManager,
	DataManager = DataManager,
	AppearanceManager = AppearanceManager,
})
ShopManager.init({ Remotes = Remotes, Security = SecurityManager, DataManager = DataManager })
MenuManager.init({
	Remotes = Remotes,
	Security = SecurityManager,
	TeamManager = TeamManager,
	DataManager = DataManager,
	ModeManager = ModeManager,
})
DataManager.init(Remotes, SecurityManager, PlayerAttributes)

WeatherManager.init({
	Remotes = Remotes,
	Security = SecurityManager,
	DataManager = DataManager,
	StadiumManager = StadiumManager,
})

-- 3. Gameplay
MovementManager.init(Remotes, SecurityManager, PlayerAttributes)
RagdollManager.init()
BallManager.init(field, Remotes, SecurityManager, TeamManager, RagdollManager, PlayerAttributes)
RunService.Heartbeat:Connect(BallManager.step)
BallManager.setTrailProvider(ProgressionManager.getTrailColors)
StadiumManager.attachBall(BallManager)
SceneManager.init({ Remotes = Remotes, Security = SecurityManager })
PenaltyRules.init({
	SceneManager = SceneManager,
	BallManager = BallManager,
	MovementManager = MovementManager,
	RagdollManager = RagdollManager,
	TeamManager = TeamManager,
	GoalkeeperManager = GoalkeeperManager,
})

-- 4. Match et matchmaking
MatchManager.init({
	SceneManager = SceneManager,
	ActionManager = ActionManager,
	Remotes = Remotes,
	BallManager = BallManager,
	TeamManager = TeamManager,
	MovementManager = MovementManager,
	PlayerStats = PlayerStats,
	RagdollManager = RagdollManager,
	RankingManager = RankingManager,
	ModeManager = ModeManager,
	PenaltyRules = PenaltyRules,
	FieldBuilder = FieldBuilder,
	StadiumManager = StadiumManager,
	NationManager = NationManager,
	MatchmakingManager = MatchmakingManager,
	RefereeManager = RefereeManager,
	GoalkeeperManager = GoalkeeperManager,
	BotManager = BotManager,
	MomentRules = MomentRules,
	TrainingManager = TrainingManager,
	Field = field,
})

-- Gardiens et arbitrage (lisent ReplicatedStorage.MatchState, créé par MatchManager)
GoalkeeperManager.init({
	Remotes = Remotes,
	Security = SecurityManager,
	TeamManager = TeamManager,
	BallManager = BallManager,
	RagdollManager = RagdollManager,
	PlayerAttributes = PlayerAttributes,
	PlayerStats = PlayerStats,
})
RunService.Heartbeat:Connect(GoalkeeperManager.step)
RefereeManager.init({
	Remotes = Remotes,
	Security = SecurityManager,
	TeamManager = TeamManager,
	BallManager = BallManager,
	PlayerStats = PlayerStats,
	GoalkeeperManager = GoalkeeperManager,
	ModeManager = ModeManager,
	onSendOff = function(player)
		if TeamManager.isBot(player) then
			BotManager.sendOff(player)
		else
			MenuManager.sendOff(player)
		end
	end,
	onBecomeReferee = MenuManager.enterAsReferee,
})
MatchmakingManager.init({
	Remotes = Remotes,
	Security = SecurityManager,
	ModeManager = ModeManager,
	DataManager = DataManager,
	RankingManager = RankingManager,
})

SkillManager.init({
	Remotes = Remotes,
	BallManager = BallManager,
	MovementManager = MovementManager,
	RagdollManager = RagdollManager,
	TeamManager = TeamManager,
	PlayerStats = PlayerStats,
	PlayerAttributes = PlayerAttributes,
	DataManager = DataManager,
	RefereeManager = RefereeManager,
})
EnergyManager.init({
	Remotes = Remotes,
	Security = SecurityManager,
	DataManager = DataManager,
	MovementManager = MovementManager,
	ModeManager = ModeManager,
	RagdollManager = RagdollManager,
})
RefereeBody.init({
	BallManager = BallManager,
	ModeManager = ModeManager,
})

-- Après MatchManager : ActionManager lit ReplicatedStorage.MatchState
ActionManager.init({
	DataManager = DataManager,
	Remotes = Remotes,
	Security = SecurityManager,
	RagdollManager = RagdollManager,
	BallManager = BallManager,
	MovementManager = MovementManager,
	TeamManager = TeamManager,
	PlayerStats = PlayerStats,
	PlayerAttributes = PlayerAttributes,
	ProgressionManager = ProgressionManager,
	RefereeManager = RefereeManager,
	GoalkeeperManager = GoalkeeperManager,
	SkillManager = SkillManager,
	TrainingManager = TrainingManager,
})
RunService.Heartbeat:Connect(ActionManager.step)
TrainingManager.init({
	Security = SecurityManager,
	BallManager = BallManager,
	BotManager = BotManager,
	TeamManager = TeamManager,
})

-- Joueurs ordinateur : en dernier, ils utilisent tout ce qui précède
BotManager.init({
	TeamManager = TeamManager,
	BallManager = BallManager,
	RagdollManager = RagdollManager,
	MovementManager = MovementManager,
	PlayerAttributes = PlayerAttributes,
	AppearanceManager = AppearanceManager,
	ProgressionManager = ProgressionManager,
	GoalkeeperManager = GoalkeeperManager,
	ActionManager = ActionManager,
	PenaltyRules = PenaltyRules,
	ModeManager = ModeManager,
})

MomentRules.init({
	BallManager = BallManager,
	MovementManager = MovementManager,
	RagdollManager = RagdollManager,
	TeamManager = TeamManager,
	GoalkeeperManager = GoalkeeperManager,
	BotManager = BotManager,
	RefereeManager = RefereeManager,
	PlayerStats = PlayerStats,
})
CareerManager.init({
	Remotes = Remotes,
	Security = SecurityManager,
	DataManager = DataManager,
	ModeManager = ModeManager,
	MatchmakingManager = MatchmakingManager,
	MenuManager = MenuManager,
	MatchManager = MatchManager,
	NationManager = NationManager,
	BotManager = BotManager,
	TeamManager = TeamManager,
	PlayerAttributes = PlayerAttributes,
})

ClubManager.init({
	Remotes = Remotes,
	Security = SecurityManager,
	DataManager = DataManager,
	ModeManager = ModeManager,
	MatchmakingManager = MatchmakingManager,
	MenuManager = MenuManager,
	MatchManager = MatchManager,
	NationManager = NationManager,
	BotManager = BotManager,
})
MatchmakingManager.setClubMatchmaker(ClubManager.formMatches)
SeasonManager.init({
	Remotes = Remotes,
	Security = SecurityManager,
	DataManager = DataManager,
	MatchManager = MatchManager,
})

-- 5. Le stade est prêt : apparition des joueurs (menu principal, ou terrain sur un serveur de match)
MenuManager.start()

print(string.format("[URF] Serveur prêt — Football Ultimate V20 — mode : %s", mode.name))
