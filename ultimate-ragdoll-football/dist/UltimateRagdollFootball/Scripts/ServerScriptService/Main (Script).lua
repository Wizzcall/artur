--[[
	Main (Script) — ServerScriptService/Main
	Point d'entrée unique du serveur. Initialise les modules dans l'ordre des dépendances :
	  Remotes → Field → Teams → Stats → Movement → Ragdoll → Ball → Match → Actions
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Modules.Remotes)

local server = script.Parent
local SecurityManager = require(server.SecurityManager)
local FieldBuilder = require(server.FieldBuilder)
local TeamManager = require(server.TeamManager)
local PlayerStats = require(server.PlayerStats)
local MovementManager = require(server.MovementManager)
local RagdollManager = require(server.RagdollManager)
local BallManager = require(server.BallManager)
local MatchManager = require(server.MatchManager)
local ActionManager = require(server.ActionManager)

local field = FieldBuilder.build()

TeamManager.init()
PlayerStats.init()
MovementManager.init(Remotes, SecurityManager)
RagdollManager.init()
BallManager.init(field, Remotes, SecurityManager, TeamManager, RagdollManager)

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
})
RunService.Heartbeat:Connect(ActionManager.step)

print("[URF] Serveur prêt — Ultimate Ragdoll Football V2 (ragdoll)")
