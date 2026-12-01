--[[
	ModeManager (ModuleScript) — ServerScriptService/ModeManager
	Décide quel mode ce serveur fait tourner.

	  - Serveur public            → Match rapide
	  - Serveur réservé (matchmaking) → configuration écrite par le matchmaker dans MemoryStore
	    (mode + composition exacte des équipes). Le client ne peut pas choisir son équipe.
	  - Studio                    → Config.Matchmaking.StudioMode, puis changement à la volée
	    quand le testeur choisit un mode dans le menu JOUER.

	Publie ModeId / ModeName dans ReplicatedStorage.MatchState pour l'interface.
]]

local MemoryStoreService = game:GetService("MemoryStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Modules.Config)
local ModeDefinitions = require(ReplicatedStorage.Modules.ModeDefinitions)

local ModeManager = {}

ModeManager.ServerConfigMap = "URF_ServerConfig"

local currentMode = ModeDefinitions.get("QuickMatch")
local serverConfig = nil -- config du serveur réservé (nil sur un serveur public)
local fixedTeams = nil -- [userId] = "Home" | "Away"
local pendingSwitch = nil
local changedCallbacks = {}

function ModeManager.isStudio()
	return RunService:IsStudio()
end

-- Serveur réservé par le matchmaking (pas un serveur VIP payant)
function ModeManager.isReserved()
	return game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
end

local function publish()
	local state = ReplicatedStorage:FindFirstChild("MatchState")
	if state then
		state:SetAttribute("ModeId", currentMode.id)
		state:SetAttribute("ModeName", currentMode.name)
		state:SetAttribute("IsReserved", ModeManager.isReserved())
	end
end

local function readReservedConfig()
	local ok, map = pcall(function()
		return MemoryStoreService:GetHashMap(ModeManager.ServerConfigMap)
	end)
	if not ok then
		return nil
	end
	for _ = 1, 10 do
		local success, value = pcall(function()
			return map:GetAsync(game.PrivateServerId)
		end)
		if success and typeof(value) == "table" then
			return value
		end
		task.wait(1)
	end
	return nil
end

-- Appelé une fois au démarrage, AVANT la construction du terrain (peut attendre ~10 s)
function ModeManager.resolveInitialMode()
	if ModeManager.isStudio() then
		currentMode = ModeDefinitions.get(Config.Matchmaking.StudioMode) or ModeDefinitions.get("QuickMatch")
	elseif ModeManager.isReserved() then
		serverConfig = readReservedConfig()
		local mode = serverConfig and ModeDefinitions.get(serverConfig.mode)
		if mode then
			currentMode = mode
			if typeof(serverConfig.teams) == "table" then
				fixedTeams = {}
				for _, teamKey in { "Home", "Away", "Referee" } do
					for _, userId in serverConfig.teams[teamKey] or {} do
						fixedTeams[tonumber(userId)] = teamKey
					end
				end
			end
		else
			warn("[ModeManager] Configuration du serveur réservé introuvable : Match rapide par défaut")
			currentMode = ModeDefinitions.get("QuickMatch")
		end
	else
		currentMode = ModeDefinitions.get("QuickMatch")
	end
	publish()
	return currentMode
end

function ModeManager.get()
	return currentMode
end

function ModeManager.getServerConfig()
	return serverConfig
end

-- Composition imposée par le matchmaking : [userId] = teamKey, ou nil
function ModeManager.getFixedTeams()
	return fixedTeams
end

function ModeManager.getExpectedPlayerCount()
	if not fixedTeams then
		return 0
	end
	local count = 0
	for _, teamKey in fixedTeams do
		if teamKey ~= "Referee" then -- l'arbitre n'est pas un joueur d'équipe
			count += 1
		end
	end
	return count
end

-- Joueurs minimum pour lancer / continuer un match
function ModeManager.getMinPlayers()
	if ModeManager.isStudio() then
		return math.min(Config.Match.StudioMinPlayers, currentMode.minPlayers)
	end
	if fixedTeams then
		return 2 -- au moins un joueur par équipe ; le reste est géré par le forfait
	end
	return currentMode.minPlayers
end

-- Studio uniquement : demande de changement de mode (appliqué par MatchManager)
function ModeManager.requestLocalSwitch(modeId)
	local mode = ModeDefinitions.get(modeId)
	if not mode then
		return false
	end
	pendingSwitch = mode
	return true
end

function ModeManager.hasPendingSwitch()
	return pendingSwitch ~= nil
end

-- Appelé par MatchManager entre deux phases : applique le changement en attente
function ModeManager.consumePendingSwitch()
	local mode = pendingSwitch
	pendingSwitch = nil
	if mode then
		currentMode = mode
		publish()
		for _, callback in changedCallbacks do
			task.spawn(callback, mode)
		end
	end
	return mode
end

function ModeManager.onChanged(callback)
	table.insert(changedCallbacks, callback)
end

-- Après création de MatchState
function ModeManager.publish()
	publish()
end

return ModeManager
