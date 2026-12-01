--[[
	Main (Script) — ServerScriptService/Main
	Point d'entrée unique du serveur. Initialise les modules dans l'ordre des dépendances :
	  Remotes → Field → Teams → Stats → Movement → Ball → Match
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
local BallManager = require(server.BallManager)
local MatchManager = require(server.MatchManager)

local field = FieldBuilder.build()

TeamManager.init()
PlayerStats.init()
MovementManager.init(Remotes, SecurityManager)
BallManager.init(field, Remotes, SecurityManager, TeamManager)

RunService.Heartbeat:Connect(BallManager.step)

MatchManager.init({
	Remotes = Remotes,
	BallManager = BallManager,
	TeamManager = TeamManager,
	MovementManager = MovementManager,
	PlayerStats = PlayerStats,
	Field = field,
})

print("[URF] Serveur prêt — Ultimate Ragdoll Football V1")
