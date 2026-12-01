--[[
	Main (Script) — ServerScriptService/Main
	Point d'entrée unique du serveur. Initialise les modules dans l'ordre des dépendances :
	  Remotes → Field → Teams → Stats/Data → Movement → Ragdoll → Ball → Match → Actions
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Modules.Remotes)

local server = script.Parent
local SecurityManager = require(server.SecurityManager)
local FieldBuilder = require(server.FieldBuilder)
local TeamManager = require(server.TeamManager)
local PlayerAttributes = require(server.PlayerAttributes)
local DataManager = require(server.DataManager)
local PlayerStats = require(server.PlayerStats)
local MovementManager = require(server.MovementManager)
local RagdollManager = require(server.RagdollManager)
local BallManager = require(server.BallManager)
local MatchManager = require(server.MatchManager)
local ActionManager = require(server.ActionManager)

local field = FieldBuilder.build()

TeamManager.init()
-- PlayerStats s'abonne aux événements de DataManager avant que les profils ne se chargent
PlayerStats.init({ DataManager = DataManager, TeamManager = TeamManager, Remotes = Remotes })
DataManager.init(Remotes, SecurityManager, PlayerAttributes)
MovementManager.init(Remotes, SecurityManager, PlayerAttributes)
RagdollManager.init()
BallManager.init(field, Remotes, SecurityManager, TeamManager, RagdollManager, PlayerAttributes)

RunService.Heartbeat:Connect(BallManager.step)

MatchManager.init({
	Remotes = Remotes,
	BallManager = BallManager,
	TeamManager = TeamManager,
	MovementManager = MovementManager,
	PlayerStats = PlayerStats,
	RagdollManager = RagdollManager,
	Field = field,
})

-- Après MatchManager : ActionManager lit ReplicatedStorage.MatchState
ActionManager.init({
	Remotes = Remotes,
	Security = SecurityManager,
	RagdollManager = RagdollManager,
	BallManager = BallManager,
	MovementManager = MovementManager,
	TeamManager = TeamManager,
	PlayerStats = PlayerStats,
	PlayerAttributes = PlayerAttributes,
})
RunService.Heartbeat:Connect(ActionManager.step)

print("[URF] Serveur prêt — Ultimate Ragdoll Football V3 (statistiques)")
