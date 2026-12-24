--[[
	SceneManager (ModuleScript) — ServerScriptService/SceneManager
	Les scènes à caméra verrouillée (SceneDefinitions). Le serveur donne le départ, attend la fin et décide si on passe :
	  - une scène est annoncée à tous, avec ce qu'il faut pour cadrer (identifiants, noms), rien de plus ;
	  - SkipScene : un joueur demande à passer. La scène s'arrête quand tous les vrais joueurs sur le terrain l'ont demandé.
	Aucune règle du match ne dépend du client : sans réponse, la scène dure simplement son temps prévu.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SceneDefinitions = require(ReplicatedStorage.Modules.SceneDefinitions)

local SceneManager = {}

local deps -- { Remotes, Security }
local current = nil -- { skips = { [player] = true } }

local function everyoneSkipped(scene)
	local count = 0
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("InGame") == true then
			count += 1
			if not scene.skips[player] then
				return false
			end
		end
	end
	return count > 0
end

-- Attend la fin de la scène. shouldStop() : arrêt immédiat (changement de mode, plus personne)
function SceneManager.play(name, payload, shouldStop)
	local message = table.clone(payload or {})
	message.name = name
	message.duration = SceneDefinitions.duration(name)
	local scene = { skips = {} }
	current = scene
	deps.Remotes.MatchNotify:FireAllClients("Scene", message)
	local start = os.clock()
	while os.clock() - start < message.duration do
		task.wait(0.1)
		if everyoneSkipped(scene) or (shouldStop and shouldStop()) then
			break
		end
	end
	current = nil
	SceneManager.finish()
end

function SceneManager.finish()
	deps.Remotes.MatchNotify:FireAllClients("SceneEnd", {})
end

function SceneManager.init(dependencies)
	deps = dependencies
	deps.Remotes.SkipScene.OnServerEvent:Connect(function(player)
		if deps.Security.allow(player, "SkipScene", 1, 2) and current and player:GetAttribute("InGame") == true then
			current.skips[player] = true
		end
	end)
end

return SceneManager
