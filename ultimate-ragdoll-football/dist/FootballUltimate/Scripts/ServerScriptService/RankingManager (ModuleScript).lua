--[[
	RankingManager (ModuleScript) — ServerScriptService/RankingManager
	Cote compétitive (MMR, système Elo) des modes classés (Classé, Pro League).

	  - Cote de départ : Config.Matchmaking.StartingMMR (1000)
	  - Calcul par équipe : moyenne des cotes, probabilité de victoire Elo,
	    même variation pour tous les membres d'une équipe
	  - Matchs de placement (10 premiers) : variation doublée pour trouver vite son niveau
	  - Abandon en cours de match classé = défaite comptée au départ du joueur
	Saisons (étape 5) : à la première connexion d'une nouvelle saison, la saison précédente est
	archivée (SeasonHistory), la cote est rapprochée de 1000 (réinitialisation douce de 50 %),
	les matchs de placement recommencent, et le joueur reçoit un titre + des crédits selon son pic.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Modules.Config)
local ProgressionDefinitions = require(ReplicatedStorage.Modules.ProgressionDefinitions)

local RankingManager = {}

local DataManager, Remotes

-- Match classé en cours : roster figé au coup d'envoi
local activeMatch = nil -- { mode, teams = { Home = { [player] = mmr }, Away = {...} }, settled = {} }

local function getRanked(data)
	data.Ranked = data.Ranked or {}
	local r = data.Ranked
	r.MMR = r.MMR or Config.Matchmaking.StartingMMR
	r.Matches = r.Matches or 0
	r.Wins = r.Wins or 0
	r.Losses = r.Losses or 0
	r.Draws = r.Draws or 0
	r.Peak = r.Peak or r.MMR
	r.Season = r.Season or 0
	data.RankedLifetime = data.RankedLifetime or { Matches = 0, Wins = 0, Losses = 0, Draws = 0 }
	data.SeasonHistory = data.SeasonHistory or {}
	return r
end

--[[
	Passage de saison (idempotent). Modifie data directement ; à appeler dans DataManager.update.
	Renvoie la récompense de fin de saison { season, rankName, title, credits } ou nil.
]]
function RankingManager.ensureSeason(data)
	local current = ProgressionDefinitions.getSeason(os.time())
	local r = getRanked(data)
	if r.Season == current then
		return nil
	end
	if r.Season == 0 then
		r.Season = current -- premier rattachement : rien à archiver
		return nil
	end

	local placed = r.Matches >= ProgressionDefinitions.PlacementMatches
	local peakRank = ProgressionDefinitions.getRank(r.Peak, r.Matches)
	table.insert(data.SeasonHistory, 1, {
		Season = r.Season,
		FinalMMR = r.MMR,
		Peak = r.Peak,
		PeakRank = peakRank.name,
		Matches = r.Matches,
		Wins = r.Wins,
		Losses = r.Losses,
		Draws = r.Draws,
	})
	while #data.SeasonHistory > 20 do
		table.remove(data.SeasonHistory)
	end

	local reward = nil
	if placed then
		local titleId = ProgressionDefinitions.seasonTitleId(r.Season, peakRank.group)
		ProgressionDefinitions.addItem(data, "Titles", titleId)
		local credits = ProgressionDefinitions.SeasonCredits[peakRank.group] or 0
		data.Credits = (data.Credits or 0) + credits
		reward = {
			season = r.Season,
			rankName = peakRank.name,
			title = ProgressionDefinitions.describe("Titles", titleId),
			credits = credits,
		}
	end

	-- Réinitialisation douce
	local start = ProgressionDefinitions.StartingMMR
	r.MMR = math.floor(start + (r.MMR - start) * ProgressionDefinitions.SeasonSoftReset + 0.5)
	r.Peak = r.MMR
	r.Matches, r.Wins, r.Losses, r.Draws = 0, 0, 0, 0
	r.Season = current
	return reward
end

-- Applique le passage de saison sur un joueur connecté et le prévient
local function checkSeason(player)
	local reward = nil
	DataManager.update(player, function(data)
		reward = RankingManager.ensureSeason(data)
	end)
	if reward and player.Parent then
		Remotes.MatchNotify:FireClient(player, "SeasonReward", reward)
	end
end

function RankingManager.getMMR(player)
	local data = DataManager.getData(player)
	return data and getRanked(data).MMR or Config.Matchmaking.StartingMMR
end

local function average(map)
	local sum, count = 0, 0
	for _, mmr in map do
		sum += mmr
		count += 1
	end
	return count > 0 and sum / count or Config.Matchmaking.StartingMMR
end

local function expectedScore(own, other)
	return 1 / (1 + 10 ^ ((other - own) / 400))
end

-- Applique le résultat à un joueur. score : 1 victoire, 0.5 nul, 0 défaite
local function settle(player, teamKey, score)
	if not activeMatch or activeMatch.settled[player] then
		return
	end
	activeMatch.settled[player] = true
	local own = average(activeMatch.teams[teamKey])
	local other = average(activeMatch.teams[teamKey == "Home" and "Away" or "Home"])
	local kFactor = activeMatch.mode.kFactor or 32

	checkSeason(player)
	local delta, newMMR = 0, nil
	DataManager.update(player, function(data)
		local r = getRanked(data)
		local k = r.Matches < ProgressionDefinitions.PlacementMatches and kFactor * 2 or kFactor
		delta = math.floor(k * (score - expectedScore(own, other)) + 0.5)
		r.MMR = math.max(0, r.MMR + delta)
		r.Peak = math.max(r.Peak, r.MMR)
		r.Matches += 1
		local lifetime = data.RankedLifetime
		lifetime.Matches += 1
		if score == 1 then
			r.Wins += 1
			lifetime.Wins += 1
		elseif score == 0 then
			r.Losses += 1
			lifetime.Losses += 1
		else
			r.Draws += 1
			lifetime.Draws += 1
		end
		newMMR = r.MMR
	end)
	if newMMR and player.Parent then
		Remotes.MatchNotify:FireClient(player, "RankedReport", {
			mmr = newMMR,
			delta = delta,
			placement = (DataManager.getData(player).Ranked.Matches or 0) <= ProgressionDefinitions.PlacementMatches,
		})
	end
end

function RankingManager.init(dependencies)
	DataManager = dependencies.DataManager
	Remotes = dependencies.Remotes

	-- Nouvelle saison détectée dès la connexion
	DataManager.onLoaded(function(player)
		checkSeason(player)
	end)

	-- Quitter un match classé en cours = défaite
	DataManager.onBeforeRelease(function(player)
		if not activeMatch then
			return
		end
		for _, teamKey in { "Home", "Away" } do
			if activeMatch.teams[teamKey][player] then
				settle(player, teamKey, 0)
			end
		end
	end)
end

-- Début d'un match classé : fige les équipes et les cotes
function RankingManager.beginMatch(mode, playersByTeam)
	if not mode.ranked then
		activeMatch = nil
		return
	end
	activeMatch = { mode = mode, teams = { Home = {}, Away = {} }, settled = {} }
	for _, teamKey in { "Home", "Away" } do
		for _, player in playersByTeam[teamKey] do
			activeMatch.teams[teamKey][player] = RankingManager.getMMR(player)
		end
	end
end

-- Ajoute un joueur arrivé en retard (avant la fin) au roster classé
function RankingManager.addLatePlayer(player, teamKey)
	if activeMatch and teamKey and not activeMatch.teams[teamKey][player] then
		activeMatch.teams[teamKey][player] = RankingManager.getMMR(player)
	end
end

-- Fin du match classé. winner = "Home" | "Away" | nil
function RankingManager.endMatch(winner)
	if not activeMatch then
		return
	end
	for _, teamKey in { "Home", "Away" } do
		for player in activeMatch.teams[teamKey] do
			if player.Parent then
				local score = winner == nil and 0.5 or (winner == teamKey and 1 or 0)
				settle(player, teamKey, score)
			end
		end
	end
	activeMatch = nil
end

function RankingManager.cancelMatch()
	activeMatch = nil
end

return RankingManager
