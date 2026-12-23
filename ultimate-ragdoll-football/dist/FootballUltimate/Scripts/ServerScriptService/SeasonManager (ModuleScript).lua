--[[
	SeasonManager (ModuleScript) — ServerScriptService/SeasonManager
	Missions du jour et pass de saison : avance à chaque fin de match, récompenses réclamées par le joueur
	(ClaimReward) et vérifiées ici. Toutes les règles sont dans SeasonDefinitions.
	Le pass payant s'achète avec un Developer Product (ShopManager → grantPremium), valable une saison.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SeasonDefinitions = require(ReplicatedStorage.Modules.SeasonDefinitions)

local SeasonManager = {}

local deps -- { Remotes, Security, DataManager, MatchManager }

local function refreshData(player)
	deps.DataManager.update(player, function(data)
		SeasonDefinitions.refresh(data, os.time(), player.UserId)
	end)
end

local function onClaim(player, kind, index)
	if not deps.Security.allow(player, "ClaimReward", 2, 5) then
		return
	end
	if not deps.DataManager.getData(player) then
		return
	end
	if kind == "Mission" then
		if typeof(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > SeasonDefinitions.MissionsPerDay then
			deps.Security.flag(player, "ClaimReward: mission invalide")
			return
		end
		local ok = false
		deps.DataManager.update(player, function(data)
			SeasonDefinitions.refresh(data, os.time(), player.UserId)
			ok = SeasonDefinitions.claimMission(data, index, player.UserId)
		end)
		if ok then
			deps.Remotes.notify(player, "RewardClaimed", {
				text = string.format("+%d crédits", SeasonDefinitions.MissionCredits),
			})
		end
	elseif kind == "Pass" then
		local given = {}
		deps.DataManager.update(player, function(data)
			SeasonDefinitions.refresh(data, os.time(), player.UserId)
			given = SeasonDefinitions.claimPass(data)
		end)
		if #given > 0 then
			deps.Remotes.notify(player, "RewardClaimed", { text = table.concat(given, " · ") })
		end
	else
		deps.Security.flag(player, "ClaimReward: type invalide")
	end
end

local function onMatchEnd(mode, info)
	for _, report in info.reports do
		if report.eligible and report.player.Parent then
			local done = {}
			deps.DataManager.update(report.player, function(data)
				done = SeasonDefinitions.recordMatch(data, os.time(), report.player.UserId, {
					result = report.result,
					rating = info.note or report.rating,
					counters = report.entry.counters,
					career = mode.career == true,
					weight = math.clamp(mode.xpMultiplier or 1, 0, 1),
				})
			end)
			for _, text in done do
				deps.Remotes.notify(report.player, "MissionDone", { text = text })
			end
		end
	end
end

function SeasonManager.init(dependencies)
	deps = dependencies
	deps.Remotes.ClaimReward.OnServerEvent:Connect(onClaim)
	deps.DataManager.onLoaded(refreshData)
	deps.MatchManager.onMatchEnd(onMatchEnd)
	-- Changement de jour pendant une longue session
	task.spawn(function()
		local day = SeasonDefinitions.day(os.time())
		while true do
			task.wait(30)
			local today = SeasonDefinitions.day(os.time())
			if today ~= day then
				day = today
				for _, player in game:GetService("Players"):GetPlayers() do
					refreshData(player)
				end
			end
		end
	end)
end

return SeasonManager
