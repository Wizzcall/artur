--[[
	PlayerAttributes (ModuleScript) — ServerScriptService/PlayerAttributes
	Cache serveur des 10 attributs de chaque joueur, lu par les modules de gameplay
	(MovementManager, BallManager, ActionManager). Rempli par DataManager.
	Tant que le profil n'est pas chargé, le joueur a le profil "Équilibré".
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StatsDefinitions = require(ReplicatedStorage.Modules.StatsDefinitions)

local PlayerAttributes = {}

local DEFAULT = StatsDefinitions.defaultAttributes()
local cache = {} -- [player] = { Speed = 70, ... }

function PlayerAttributes.set(player, attributes)
	cache[player] = table.clone(attributes)
	-- Lus par StatsFX : un joueur rapide laisse un sillage en sprint, un gros frappeur une frappe plus lourde
	player:SetAttribute("Fast", attributes.Speed >= 80)
	player:SetAttribute("Strong", attributes.Power >= 80)
end

function PlayerAttributes.get(player)
	return cache[player] or DEFAULT
end

-- Effet en jeu : low à 40 points, high à 99 points
function PlayerAttributes.scale(player, id, low, high)
	return StatsDefinitions.scale(PlayerAttributes.get(player), id, low, high)
end

-- Effet réglé dans StatsDefinitions.Effects
function PlayerAttributes.effect(player, name)
	return StatsDefinitions.effect(PlayerAttributes.get(player), name)
end

Players.PlayerRemoving:Connect(function(player)
	cache[player] = nil
end)

return PlayerAttributes
