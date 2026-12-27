-- Les badges Roblox. Un badge se crée sur le site ; son numéro se colle dans Config.Badges.
-- Tant qu'il vaut 0, rien n'est donné (dans Studio, un message dit lequel aurait été gagné).
local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local Badges = {}

local given = {} -- [player] = { [id] = true } : une seule demande par visite

function Badges.give(player, id)
	local badge = Config.Badges[id]
	if not player or not badge then
		return
	end
	local mine = given[player] or {}
	given[player] = mine
	if mine[id] then
		return
	end
	mine[id] = true
	if badge == 0 then
		if RunService:IsStudio() then
			ReplicatedStorage.ToClient:FireClient(player, "toast", { text = { k = "toast.badge", name = { k = "badge." .. id } }, seconds = 4 })
		end
		return
	end
	task.spawn(function()
		local ok, message = pcall(BadgeService.AwardBadgeAsync, BadgeService, player.UserId, badge)
		if not ok then
			mine[id] = nil -- on retentera
			warn("Badge " .. id .. " : " .. tostring(message))
		end
	end)
end

Players.PlayerRemoving:Connect(function(player)
	given[player] = nil
end)

return Badges
