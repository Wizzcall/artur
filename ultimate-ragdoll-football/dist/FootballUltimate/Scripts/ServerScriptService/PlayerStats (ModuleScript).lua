--[[
	PlayerStats (ModuleScript) — ServerScriptService/PlayerStats
	Statistiques de match → carrière, entièrement côté serveur :
	  - compteurs du match en cours (buts, passes D., arrêts, tacles, tirs, CSC)
	  - classement Roblox (leaderstats) : Niv. (carrière) + Buts / Passes D. / Arrêts du match
	  - en fin de match : note /10, XP, homme du match, victoire/nul/défaite, historique
	  - écriture dans le profil via DataManager (sauvegardé dans le DataStore)

	Anti-farm : un match ne compte que s'il y a au moins un joueur dans chaque équipe
	(sauf dans Studio, pour pouvoir tester seul) et si le joueur en a joué une part suffisante.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Modules.Config)
local StatsDefinitions = require(ReplicatedStorage.Modules.StatsDefinitions)
local ProgressionDefinitions = require(ReplicatedStorage.Modules.ProgressionDefinitions)

local PlayerStats = {}

local DataManager, TeamManager, Remotes

-- Nom affiché (appels existants) → clé interne
local STAT_KEYS = {
	Buts = "Goals",
	["Passes D."] = "Assists",
	["Arrêts"] = "Saves",
	Tacles = "Tackles",
	Tirs = "Shots",
	CSC = "OwnGoals",
	Fautes = "Fouls",
	Jaunes = "Yellows",
	Rouges = "Reds",
}
local COUNTERS = { "Goals", "Assists", "Saves", "Tackles", "Shots", "OwnGoals", "Fouls", "Yellows", "Reds" }
local LEADERBOARD = { { "Niv.", nil }, { "Buts", "Goals" }, { "Passes D.", "Assists" }, { "Arrêts", "Saves" } }

local match = {
	active = false,
	startClock = 0,
	participants = {}, -- [player] = { teamKey, joinClock, counters }
}

local function newCounters()
	local counters = {}
	for _, key in COUNTERS do
		counters[key] = 0
	end
	return counters
end

local function setLeaderValue(player, name, value)
	local folder = player:FindFirstChild("leaderstats")
	local intValue = folder and folder:FindFirstChild(name)
	if intValue then
		intValue.Value = value
	end
end

local function refreshLeaderboard(player)
	local data = DataManager.getData(player)
	setLeaderValue(player, "Niv.", data and data.Level or 1)
	local entry = match.participants[player]
	for _, column in LEADERBOARD do
		if column[2] then
			setLeaderValue(player, column[1], entry and entry.counters[column[2]] or 0)
		end
	end
end

local function setupLeaderstats(player)
	if player:FindFirstChild("leaderstats") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	for _, column in LEADERBOARD do
		local value = Instance.new("IntValue")
		value.Name = column[1]
		value.Parent = folder
	end
	folder.Parent = player
	refreshLeaderboard(player)
end

local function matchIsValid()
	if RunService:IsStudio() then
		return true
	end
	return #TeamManager.getPlayers("Home") >= 1 and #TeamManager.getPlayers("Away") >= 1
end

local function addXP(data, amount)
	data.TotalXP += amount
	if data.Level >= StatsDefinitions.MaxLevel then
		data.XP = 0
		return false
	end
	data.XP += amount
	local leveledUp = false
	while data.Level < StatsDefinitions.MaxLevel and data.XP >= StatsDefinitions.xpToNext(data.Level) do
		data.XP -= StatsDefinitions.xpToNext(data.Level)
		data.Level += 1
		leveledUp = true
	end
	if data.Level >= StatsDefinitions.MaxLevel then
		data.XP = 0
	end
	return leveledUp
end

local function applyCounters(data, counters)
	for _, key in COUNTERS do
		data.Stats[key] += counters[key]
	end
end

local function computeRating(counters, result)
	local r = Config.Progression.Rating
	local rating = r.Base
		+ counters.Goals * r.Goal
		+ counters.Assists * r.Assist
		+ counters.Saves * r.Save
		+ counters.Tackles * r.Tackle
		+ counters.Shots * r.Shot
		+ counters.OwnGoals * r.OwnGoal
		+ counters.Fouls * r.Foul
		+ counters.Yellows * r.Yellow
		+ counters.Reds * r.Red
		+ (r[result] or 0)
	rating = math.clamp(rating, r.Min, r.Max)
	return math.floor(rating * 10 + 0.5) / 10
end

local function computeXP(counters, result, rating, isMotm)
	local x = Config.Progression.XP
	local xp = x.MatchPlayed
		+ (result == "Win" and x.Win or result == "Draw" and x.Draw or 0)
		+ counters.Goals * x.Goal
		+ counters.Assists * x.Assist
		+ counters.Saves * x.Save
		+ counters.Tackles * x.Tackle
		+ math.max(0, rating - 6) * x.RatingBonusPerPoint
		+ (isMotm and x.ManOfTheMatch or 0)
	return math.floor(math.min(xp, x.MaxPerMatch))
end

-- Enregistre les compteurs sans résultat (joueur parti, match interrompu)
local function commitPartial(player)
	local entry = match.participants[player]
	if not entry then
		return
	end
	match.participants[player] = nil
	if not matchIsValid() then
		return
	end
	DataManager.update(player, function(data)
		applyCounters(data, entry.counters)
	end)
end

---------------------------------------------------------------- API

function PlayerStats.init(dependencies)
	DataManager = dependencies.DataManager
	TeamManager = dependencies.TeamManager
	Remotes = dependencies.Remotes

	Players.PlayerAdded:Connect(setupLeaderstats)
	for _, player in Players:GetPlayers() do
		setupLeaderstats(player)
	end
	DataManager.onLoaded(function(player)
		refreshLeaderboard(player)
	end)
	-- Un joueur qui part en plein match garde ses buts / passes / arrêts
	DataManager.onBeforeRelease(commitPartial)
end

-- XP directe (arbitre en fin de match) ; renvoie true si un niveau est gagné
function PlayerStats.grantXP(player, amount)
	local leveledUp, rewards = false, {}
	local updated = DataManager.update(player, function(data)
		leveledUp = addXP(data, amount)
		rewards = ProgressionDefinitions.grantLevelRewards(data)
	end)
	if updated then
		refreshLeaderboard(player)
		Remotes.MatchNotify:FireClient(player, "MatchReport", {
			valid = true,
			eligible = true,
			result = "Draw",
			rating = 0,
			xp = amount,
			leveledUp = leveledUp,
			level = DataManager.getData(player).Level,
			referee = true,
			rewards = rewards,
			guest = DataManager.isGuest(player),
		})
	end
	return leveledUp
end

-- Ajoute 1 (ou amount) à une statistique du match en cours. Ignoré hors match.
function PlayerStats.increment(player, statName, amount)
	local key = STAT_KEYS[statName]
	if not key then
		warn("[PlayerStats] Statistique inconnue : " .. tostring(statName))
		return
	end
	local entry = match.active and match.participants[player]
	if not entry or not player.Parent then
		return
	end
	entry.counters[key] += amount or 1
	refreshLeaderboard(player)
end

-- Inscrit au match tous les joueurs actuellement dans une équipe
function PlayerStats.markParticipants()
	if not match.active then
		return
	end
	for _, player in Players:GetPlayers() do
		local teamKey = TeamManager.getTeamKey(player)
		if teamKey then
			local entry = match.participants[player]
			if entry then
				entry.teamKey = teamKey
			else
				match.participants[player] = { teamKey = teamKey, joinClock = os.clock(), counters = newCounters() }
			end
		end
	end
end

function PlayerStats.beginMatch()
	match.active = true
	match.startClock = os.clock()
	match.participants = {}
	PlayerStats.markParticipants()
	for _, player in Players:GetPlayers() do
		refreshLeaderboard(player)
	end
end

-- Match interrompu : buts/passes conservés, mais pas de match joué ni de résultat
function PlayerStats.abortMatch()
	for player in match.participants do
		commitPartial(player)
	end
	match.active = false
end

--[[
	Fin normale du match. winner = "Home" | "Away" | nil (nul)
	options = { modeId, countCounters (bool), xpMultiplier (number) }
	Renvoie la liste des rapports { player, teamKey, result, eligible, rating }.
]]
function PlayerStats.endMatch(scoreHome, scoreAway, winner, options)
	options = options or {}
	local countCounters = options.countCounters ~= false
	local xpMultiplier = options.xpMultiplier or 1
	if not match.active then
		return {}
	end
	match.active = false
	local valid = matchIsValid()
	local now = os.clock()
	local totalDuration = math.max(now - match.startClock, 1)

	-- 1. Résultat et note de chaque joueur éligible
	local reports = {}
	for player, entry in match.participants do
		if player.Parent then
			local teamKey = TeamManager.getTeamKey(player) or entry.teamKey
			local playedFraction = (now - entry.joinClock) / totalDuration
			local result = (winner == nil) and "Draw" or (winner == teamKey and "Win" or "Loss")
			table.insert(reports, {
				player = player,
				entry = entry,
				teamKey = teamKey,
				result = result,
				eligible = playedFraction >= Config.Progression.MinPlayedFraction,
				rating = computeRating(entry.counters, result),
			})
		end
	end

	-- 2. Homme du match : meilleure note parmi les éligibles (au moins 2 joueurs)
	local motm = nil
	local eligibleCount = 0
	for _, report in reports do
		if report.eligible then
			eligibleCount += 1
			if not motm or report.rating > motm.rating then
				motm = report
			end
		end
	end
	if eligibleCount < 2 then
		motm = nil
	end

	-- 3. Écriture dans les profils + rapport individuel
	for _, report in reports do
		local player, counters = report.player, report.entry.counters
		local isMotm = report == motm
		local xp = 0
		local leveledUp = false
		local newLevel = nil
		local rewards = {}
		local creditsGained = 0

		if valid then
			DataManager.update(player, function(data)
				if countCounters then
					applyCounters(data, counters)
				end
				if report.eligible then
					local s = data.Stats
					s.Matches += 1
					if report.result == "Win" then
						s.Wins += 1
					elseif report.result == "Loss" then
						s.Losses += 1
					else
						s.Draws += 1
					end
					s.RatingSum += report.rating
					s.RatingCount += 1
					s.BestRating = math.max(s.BestRating, report.rating)
					if isMotm then
						s.ManOfTheMatch += 1
					end

					local ownScore = report.teamKey == "Home" and scoreHome or scoreAway
					local otherScore = report.teamKey == "Home" and scoreAway or scoreHome
					table.insert(data.History, 1, {
						Time = os.time(),
						Result = report.result,
						For = ownScore,
						Against = otherScore,
						Goals = counters.Goals,
						Assists = counters.Assists,
						Saves = counters.Saves,
						Tackles = counters.Tackles,
						Rating = report.rating,
						Motm = isMotm,
						Build = data.Build,
						Mode = options.modeId,
					})
					while #data.History > Config.Data.HistorySize do
						table.remove(data.History)
					end

					xp = math.floor(computeXP(counters, report.result, report.rating, isMotm) * xpMultiplier)
					leveledUp = addXP(data, xp)
					newLevel = data.Level
					-- Récompenses cosmétiques + crédits des niveaux gagnés
					local creditsBefore = data.Credits or 0
					rewards = ProgressionDefinitions.grantLevelRewards(data)
					creditsGained = (data.Credits or 0) - creditsBefore
				end
			end)
		end

		refreshLeaderboard(player)
		Remotes.MatchNotify:FireClient(player, "MatchReport", {
			valid = valid,
			eligible = report.eligible,
			result = report.result,
			rating = report.rating,
			xp = xp,
			leveledUp = leveledUp,
			level = newLevel,
			motm = isMotm,
			guest = DataManager.isGuest(player),
			goals = counters.Goals,
			assists = counters.Assists,
			saves = counters.Saves,
			tackles = counters.Tackles,
			rewards = rewards,
			credits = creditsGained,
		})
	end

	if motm then
		Remotes.MatchNotify:FireAllClients("ManOfTheMatch", { player = motm.player.DisplayName, rating = motm.rating })
	end
	match.participants = {}
	return reports
end

return PlayerStats
